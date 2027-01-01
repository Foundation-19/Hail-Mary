// The right-hand side of the F13 HUD: the chat, and the terminal that replaces the stat panel. Both are pages anchored to their
// monitor art. What they hold is here, and how the window is shared out is in f13_layout.dm.
#ifdef F13_HUD_V13

/// How many chat lines are held while the chat page loads
#define F13_CHAT_BACKLOG 200

/// How often the terminal is brought up to date
#define F13_UPDATE_INTERVAL (1 SECONDS)

#define F13_TEXT ""
#define F13_DIM "dim"
#define F13_AMBER "amber"
#define F13_GOOD "good"
#define F13_BADC "bad"

/client
	var/datum/f13_terminal/f13_terminal
	var/f13_chat_ready = FALSE
	/// chat lines waiting for the chat page to load
	var/list/f13_backlog

/// Adds lines to the chat page: one as text, or a list of them, which costs the same to send
/client/proc/f13_chat(html)
	if(f13_chat_ready)
		src << output(url_encode(json_encode(islist(html) ? html : list(html))), "outputwindow.f13_page:f13chat")
		return
	LAZYADD(f13_backlog, html)
	if(length(f13_backlog) > F13_CHAT_BACKLOG)
		f13_backlog.Cut(1, length(f13_backlog) - F13_CHAT_BACKLOG + 1)

/// Takes the chat page's settings, which come from the client, and keeps only what the page knows what to do with
/proc/f13_clean_chat_settings(json)
	if(!istext(json) || length(json) > 1000 || copytext(json, 1, 2) != "{")
		return null
	var/list/given = safe_json_decode(json)
	if(!islist(given))
		return null
	var/list/kept = list()
	if(isnum(given["size"]))
		kept["size"] = clamp(round(given["size"]), -4, 8)
	if(given["font"] in list("clean", "terminal"))
		kept["font"] = given["font"]
	var/static/regex/not_a_name = regex("\[^a-z]")
	if(istext(given["phosphor"]) && length(given["phosphor"]) <= 12 && !findtext(given["phosphor"], not_a_name)) // f13_look.js has what they are
		kept["phosphor"] = given["phosphor"]
	var/static/list/sliders = list("hue" = 359, "ink" = 359, "shade" = 100)
	for(var/slider in sliders)
		if(isnum(given[slider]))
			kept[slider] = clamp(round(given[slider]), 0, sliders[slider])
	for(var/flag in list("lines", "times", "stack"))
		if(!isnull(given[flag]))
			kept[flag] = !!given[flag]
	if(istext(given["words"]))
		kept["words"] = html_encode(copytext_char(given["words"], 1, 200))
	return json_encode(kept)

/datum/preferences/proc/set_f13_chat_settings(json)
	f13_chat_settings = f13_clean_chat_settings(json)
	addtimer(CALLBACK(src, PROC_REF(save_preferences)), 10 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/f13_terminal
	var/client/owner
	var/tab = "STAT"
	/// group -> chosen verb category
	var/list/chosen = list()
	/// key -> list(action, arg) for everything clickable on the terminal
	var/list/keys = list()
	var/terminal_ready = FALSE
	var/say_ready = FALSE
	/// The channel and text to open the line to type in with once its page has loaded
	var/list/say_waiting
	var/last_state
	/// Whether the chat page was last told it is put away
	var/last_shut
	/// The start of a message too long to arrive in one piece
	var/typed = ""
	var/next_update = 0

	var/static/list/tab_names = list("STAT", "DATA", "ACT", "TILE", "PRTY", "CHAR", "ADMN", "SET")
	var/static/list/group_by_category = list(
		"Server" = "DATA", "OOC" = "DATA", "Interview" = "DATA",
		"Profile" = "CHAR", "Faction" = "CHAR", "Tribe" = "CHAR", "Gang" = "CHAR",
		"Admin" = "ADMN", "Events" = "ADMN", "Fun" = "ADMN", "Game" = "ADMN", "Admin - Events" = "ADMN",
		"Debug" = "ADMN", "Mapping" = "ADMN", "Mentor" = "ADMN", "Event" = "ADMN", "Debug Stat Panel" = "ADMN",
		"Preferences" = "SET")

/datum/f13_terminal/New(client/C)
	owner = C
	attach()

/datum/f13_terminal/Destroy()
	if(owner)
		owner.screen -= grips
		owner.f13_terminal = null
	QDEL_LIST(grips)
	keys = null
	owner = null
	return ..()

// ---------------------------------------------------------------- contents

/// A line of the terminal: `wide` entries take a whole row, others half of one.
/proc/f13_item(text, action, arg, wide = FALSE, color = F13_TEXT, right)
	return list("text" = text, "action" = action, "arg" = arg, "wide" = wide, "color" = color, "right" = right)

/// A heading, which starts a new panel for the lines after it
/proc/f13_section(title)
	return list("section" = title)

/// Text without markup, for the page to show as it is
/proc/f13_plain(text)
	var/static/regex/tags = regex("<\[^>]*>", "g")
	return html_decode(tags.Replace("[text]", ""))

/// category -> list of verb names the client can use right now
/datum/f13_terminal/proc/verb_categories()
	var/list/categories = list()
	for(var/procpath/P as anything in (owner.verbs + owner.mob?.verbs))
		if(!P || P.hidden || !istext(P.category))
			continue
		var/list/names = categories[P.category]
		if(!names)
			names = list()
			categories[P.category] = names
		names |= P.name
	return categories

/datum/f13_terminal/proc/group_of(category)
	return group_by_category[category] || "ACT"

/// The sub-tabs of the open tab
/datum/f13_terminal/proc/subtabs(list/categories, list/spells)
	var/list/found = list()
	if(tab == "STAT" || tab == "TILE" || tab == "PRTY")
		return found
	if(tab == "ADMN" && !owner.holder)
		return found
	for(var/category in sortList(categories))
		if(group_of(category) == tab)
			found += category
	for(var/list/spell as anything in spells)
		if(group_of(spell[1]) == tab)
			found |= spell[1]
	if(tab == "ADMN")
		found |= "MC"
		found |= "Tickets"
		if(length(GLOB.sdql2_queries))
			found |= "SDQL2"
	return found

/datum/f13_terminal/proc/items(category, list/categories, list/spells)
	switch(tab)
		if("STAT")
			return status_items()
		if("TILE")
			return tile_items()
		if("PRTY")
			return party_items()
	if(tab == "ADMN")
		if(!owner.holder)
			return list(f13_item("Staff only.", wide = TRUE, color = F13_DIM))
		switch(category)
			if("MC")
				return mc_items()
			if("Tickets")
				return ticket_items()
			if("SDQL2")
				return sdql_items()
	. = list()
	if(tab == "SET")
		var/static/list/links = list("Set OOC status" = "setoocstatus", "Wiki" = "openwiki", "Changelog" = "Changelog", "Github" = "github", "Discord / Rules" = "discord")
		for(var/label in links)
			. += list(f13_item(label, "link", links[label], color = F13_AMBER))
	for(var/list/spell as anything in spells)
		if(spell[1] == category)
			. += list(f13_item(spell[3], "spell", spell[4], color = F13_AMBER, right = spell[2]))
	for(var/name in sortList(categories[category] || list()))
		. += list(f13_item(name, "verb", name))
	if(!length(.))
		. += list(f13_item("Nothing here.", wide = TRUE, color = F13_DIM))

/// A "Name: value" line, split so the values line up
/proc/f13_fact(line)
	var/colon = findtext(line, ": ")
	if(!colon)
		return f13_item(line, wide = TRUE)
	return f13_item(copytext(line, 1, colon), wide = TRUE, color = F13_DIM, right = copytext(line, colon + 2))

/datum/f13_terminal/proc/status_items()
	. = list()
	var/mob/M = owner.mob
	var/mob/living/carbon/human/H = M
	if(istype(H))
		var/list/condition = H.f13_condition()
		var/list/colors = list(F13_GOOD, F13_AMBER, F13_BADC)
		. += list(f13_section("CONDITION"))
		for(var/list/bar as anything in condition["bars"])
			var/list/entry = f13_item("[bar[1]]", wide = TRUE, right = "[bar[3]]")
			entry["bar"] = bar[2]
			entry["tone"] = bar[4]
			. += list(entry)
		. += list(f13_section("LIMBS"))
		for(var/list/limb as anything in condition["limbs"])
			var/list/entry = f13_item(limb[1], wide = TRUE, color = colors[limb[3] + 1], right = limb[2])
			entry["tone"] = limb[3]
			. += list(entry)
		if(length(condition["effects"]))
			. += list(f13_section("EFFECTS"))
			for(var/effect in condition["effects"])
				. += list(f13_item(effect, wide = TRUE, color = F13_AMBER))
	var/list/lines = list()
	for(var/line in M?.get_status_tab_items())
		if(line) // some are left blank for spacing
			lines += line
	if(length(lines))
		. += list(f13_section("STATUS"))
		for(var/line in lines)
			. += list(f13_fact(line))
	. += list(f13_section("ROUND"))
	for(var/line in SSstatpanels.f13_global)
		. += list(f13_fact(line))

/// The turf listed in the TILE tab: the alt-clicked one while it is in reach, else our own
/datum/f13_terminal/proc/listed_turf()
	var/mob/M = owner.mob
	if(!M)
		return
	if(M.listed_turf && !M.TurfAdjacent(M.listed_turf))
		M.listed_turf = null
	return M.listed_turf || get_turf(M)

/datum/f13_terminal/proc/tile_contents(turf/T)
	. = list()
	var/mob/M = owner.mob
	var/list/overridden = list()
	for(var/image/I in owner.images)
		if(I.override && I.loc && I.loc.loc == T)
			overridden += I.loc
	for(var/atom/movable/AM as anything in T)
		if(AM.mouse_opacity == MOUSE_OPACITY_TRANSPARENT || AM.invisibility > M.see_invisible || (AM in overridden) || AM.IsObscured())
			continue
		. += AM

/datum/f13_terminal/proc/tile_items()
	var/turf/T = listed_turf()
	if(!T || isobserver(owner.mob) && !owner.mob.listed_turf)
		return list(f13_item("Alt-click a tile to list what is on it.", wide = TRUE, color = F13_DIM))
	. = list(f13_item("[T.name]", "tile", REF(T), TRUE, F13_AMBER))
	for(var/atom/movable/AM as anything in tile_contents(T))
		. += list(f13_item(AM.name, "tile", REF(AM)))

/datum/f13_terminal/proc/party_items()
	var/mob/M = owner.mob
	var/datum/party/party = M?.party
	if(!party)
		return list(
			f13_item("You are not in a party.", wide = TRUE, color = F13_DIM),
			f13_item("Create Party", "verb", "Create Party", TRUE, F13_AMBER))
	var/list/data = party.ui_data(M)
	. = list(f13_item("Party [length(data["members"])]/[data["cap"]]", wide = TRUE, color = F13_AMBER, right = "Aura: [data["aura_name"]]"))
	var/is_leader = data["is_leader"]
	for(var/list/member as anything in data["members"])
		var/label = "[member["name"]][member["is_leader"] ? " (leader)" : ""][member["is_self"] ? " (you)" : ""]"
		. += list(f13_item(label, wide = TRUE))
		if(is_leader && !member["is_self"])
			. += list(f13_item("Promote", "party", list("promote", member["ref"]), color = F13_AMBER))
			. += list(f13_item("Kick", "party", list("kick", member["ref"]), color = F13_BADC))
	. += list(f13_item("Leave party", "party", list("leave"), TRUE, F13_BADC))
	if(!is_leader)
		return
	var/ready = data["rally_ready"]
	. += list(f13_item(ready ? "RALLY CRY" : "Rally cry ([data["rally_cooldown_seconds"]]s)", ready ? "party" : null, list("rally_cry"), TRUE, ready ? F13_GOOD : F13_DIM))
	for(var/list/aura as anything in data["auras"])
		var/color = aura["is_current"] ? F13_GOOD : (aura["unlocked"] ? F13_TEXT : F13_DIM)
		. += list(f13_item("Aura: [aura["name"]]", (aura["unlocked"] && !aura["is_current"]) ? "party" : null, list("set_aura", aura["index"]), TRUE, color, aura["is_current"] ? "active" : (aura["unlocked"] ? null : "locked")))

/datum/f13_terminal/proc/mc_items()
	if(!SSstatpanels.mc_data_list)
		SSstatpanels.generate_mc_data()
	. = list()
	var/turf/eye_turf = get_turf(owner.eye)
	. += list(f13_item("Location: [COORD(eye_turf)]", wide = TRUE, color = F13_DIM))
	for(var/list/line as anything in SSstatpanels.mc_data_list)
		var/target = length(line) > 2 ? line[3] : null
		. += list(f13_item("[line[1]] [line[2]]", target ? "vv" : null, target, TRUE))

/datum/f13_terminal/proc/ticket_items()
	. = list()
	for(var/list/ticket as anything in GLOB.ahelp_tickets.stat_entry())
		var/target = ticket[3] || ticket[4]
		. += list(f13_item("[ticket[1]] [ticket[2]]", "ticket", target, TRUE))
	var/datum/interview_manager/interviews = GLOB.interviews
	. += list(f13_item("Interviews: [length(interviews.open_interviews)] open, [length(interviews.interview_queue)] queued", "interviews", null, TRUE, F13_AMBER))
	for(var/datum/interview/I in interviews.interview_queue)
		. += list(f13_item("\[[I.pos_in_queue]\] [I.owner_ckey][I.owner ? "" : " (DC)"] INT-[I.id]", "interview", REF(I), TRUE))

/datum/f13_terminal/proc/sdql_items()
	. = list(f13_item("Access Global SDQL2 List", "sdql", REF(GLOB.sdql2_vv_statobj), TRUE, F13_AMBER))
	for(var/datum/sdql2_query/Q in GLOB.sdql2_queries)
		for(var/list/line as anything in Q.generate_stat())
			var/target = length(line) > 2 ? line[3] : null
			. += list(f13_item("[line[1]] [line[2]]", target ? "sdql" : null, target, TRUE))

// ---------------------------------------------------------------- sending

/datum/f13_terminal/proc/update()
	if(world.time < next_update)
		return
	next_update = world.time + F13_UPDATE_INTERVAL
	if(!(grips[3] in owner.screen) && !isnewplayer(owner.mob)) // some mobs clear the screen on their own
		layout()
	if(is_side_open() && !(hidden & F13_PANEL_TERMINAL)) // else nobody is looking
		send()

/// The channels this player's chat bar offers, as lists of an id and a label. say_in() has what they do.
/datum/f13_terminal/proc/type_channels()
	. = list(list("say", "SAY"), list("whisper", "WHISPER"), list("me", "EMOTE"), list("looc", "LOOC"), list("ooc", "OOC"))
	if(owner.holder)
		. += list(list("asay", "ASAY"), list("dsay", "DSAY"))
	if(owner.holder || owner.is_mentor())
		. += list(list("msay", "MSAY"))
	. += list(list("cmd", "CMD")) // runs what is typed as a command, which the page does by itself

/// Opens the line to type in over the map. Any name that isn't a channel keeps the one they used last.
/// * text - something to start from
/datum/f13_terminal/proc/type_in(channel, text = "")
	var/list/place = say_place()
	if(!say_ready || !place) // still loading, so it opens once that is done
		say_waiting = list(channel, text)
		return
	owner.ForceAllKeysUp() // the page gets the key-up events from here on
	last_say_place = list2params(place)
	var/height = round(F13_SAY_HEIGHT * page_scale, 1)
	winset(owner, "mapwindow.f13_say", "pos=[place[1]],[place[2] - height];size=[place[3]]x[height];is-visible=true;focus=true")
	owner << output(list2params(list(channel, text) + place), "mapwindow.f13_say:f13type")

/// Sends something the player typed. The verbs do their own cleaning and check who may use them.
/datum/f13_terminal/proc/say_in(channel, text)
	var/mob/M = owner.mob
	if(!M || !length(text))
		return
	switch(channel)
		if("say")
			M.say_verb(text)
		if("whisper")
			M.whisper_verb(text)
		if("me")
			M.me_verb(text)
		if("looc")
			owner.looc(text)
		if("ooc")
			owner.ooc(text)
		if("asay")
			if(owner.holder)
				owner.cmd_admin_say(text)
		if("dsay")
			if(owner.holder)
				owner.dsay(text)
		if("msay")
			if(owner.holder || owner.is_mentor())
				owner.cmd_mentor_say(text)

/// Runs a verb by name. One that wants an argument makes BYOND put it in the input, so the player goes on typing from there.
/datum/f13_terminal/proc/run_verb(name)
	set waitfor = FALSE
	for(var/list/channel as anything in type_channels())
		if(channel[1] == lowertext(name)) // some of these would open a window to type in
			type_in(channel[1])
			return
	winset(owner, null, "outputwindow.input.text=\"\";command=[replacetext(name, " ", "-")]")
	var/started = winget(owner, "outputwindow.input", "text")
	if(!owner || !started)
		return
	winset(owner, "outputwindow.input", "text=\"\"")
	type_in("cmd", started)

/// Pressed on the map to start typing
/client/verb/f13_type(channel as text)
	set name = "F13-Type"
	set hidden = TRUE

	f13_terminal?.type_in(channel)

/// Remembers what a click does and returns the key the page sends back for it
/datum/f13_terminal/proc/bind(action, arg)
	var/made = "[action]|[islist(arg) ? jointext(arg, "|") : arg]"
	keys[made] = list(action, arg)
	return made

/// What the terminal page should be showing
/datum/f13_terminal/proc/state()
	// only the tabs that list verbs need them gathered
	var/lists_verbs = !(tab in list("STAT", "TILE", "PRTY"))
	var/list/categories = lists_verbs ? verb_categories() : list()
	var/list/spells = lists_verbs ? owner.mob.get_proc_holders() : list()
	var/list/subtabs = subtabs(categories, spells)
	var/category = chosen[tab]
	if(!(category in subtabs))
		category = length(subtabs) ? subtabs[1] : null

	keys = list()
	var/list/tabs = list()
	for(var/name in tab_names)
		tabs += list(list("name" = name, "key" = bind("tab", name), "on" = (name == tab), "dim" = (name == "ADMN" && !owner.holder)))
	var/list/subs = list()
	if(length(subtabs) > 1)
		for(var/name in subtabs)
			subs += list(list("name" = name, "key" = bind("sub", name), "on" = (name == category)))
	var/list/rows = list()
	for(var/list/item as anything in items(category, categories, spells))
		if(item["section"])
			rows += list(item)
			continue
		var/list/row = list("text" = f13_plain(item["text"]), "color" = item["color"])
		if(item["wide"])
			row["wide"] = TRUE
		if(item["action"])
			row["key"] = bind(item["action"], item["arg"])
		if(item["right"])
			row["right"] = f13_plain(item["right"])
		if(!isnull(item["bar"]))
			row["bar"] = item["bar"]
		if(!isnull(item["tone"]))
			row["tone"] = item["tone"]
		rows += list(row)
	return list("view" = "[tab]|[category]", "tabs" = tabs, "subs" = subs, "rows" = rows, "ping" = round(owner.avgping, 5), "closed" = !!(hidden & F13_PANEL_TERMINAL))

/datum/f13_terminal/proc/send()
	if(owner?.f13_chat_ready)
		var/shut = (hidden & F13_PANEL_CHAT) ? "1" : "0"
		if(shut != last_shut)
			last_shut = shut
			owner << output(shut, "outputwindow.f13_page:f13shut")
	if(!terminal_ready || !owner?.mob)
		return
	var/json = json_encode(state())
	if(json == last_state)
		return
	last_state = json
	owner << output(url_encode(json), "f13_termwindow.f13_terminal:f13state")

/datum/f13_terminal/proc/show(new_tab)
	if(!(new_tab in tab_names))
		return
	tab = new_tab
	if(hidden & F13_PANEL_TERMINAL) // picking a tab opens it again
		toggle_panel(F13_PANEL_TERMINAL)
	owner.stat_tab = (tab == "STAT") ? "Status" : tab
	send()

// ---------------------------------------------------------------- actions

/datum/f13_terminal/Topic(href, href_list)
	. = ..()
	if(!owner || usr?.client != owner)
		return
	switch(href_list["f13"])
		if("ready")
			if(href_list["page"] == "say")
				say_ready = TRUE
				if(say_waiting && map_width)
					type_in(say_waiting[1], say_waiting[2])
				say_waiting = null
				return
			if(href_list["page"] == "chat")
				owner.f13_chat_ready = TRUE
				last_shut = null
				var/list/backlog = owner.f13_backlog
				owner.f13_backlog = null
				if(length(backlog))
					owner.f13_chat(backlog)
			else
				terminal_ready = TRUE
				last_state = null
				set_page_scale(text2num(href_list["scale"]))
			send()
		if("do")
			var/list/entry = keys[href_list["key"]]
			if(entry)
				act(entry[1], entry[2], f13_click_params(href_list))
		if("panel")
			toggle_panel(text2num(href_list["panel"]))
		if("arrived")
			left_map()
		if("size")
			set_page_scale(text2num(href_list["scale"]))
			page_resized(text2num(href_list["w"]), text2num(href_list["h"]))
		if("type")
			typed = copytext(typed + href_list["text"], 1, MAX_MESSAGE_LEN + 1)
			if(!href_list["more"])
				var/message = typed
				typed = ""
				say_in(href_list["channel"], message)
		if("typing")
			if(href_list["on"])
				owner.mob?.display_typing_indicator()
			else
				owner.mob?.clear_typing_indicator()
		if("settings")
			owner.prefs?.set_f13_chat_settings(href_list["json"]) // the chat's page tells the others itself
		if("link")
			var/url = href_list["url"]
			if(findtext(url, "http://") == 1 || findtext(url, "https://") == 1)
				owner << link(url)

/// The mouse went from the map onto one of the pages. BYOND only notices it left something once it is back over a map.
/datum/f13_terminal/proc/left_map()
	closeToolTip(owner.mob)
	for(var/obj/screen/f13/thing in owner.screen)
		thing.unlight()

/// The click params a press on the terminal page stands in for
/proc/f13_click_params(list/href_list)
	var/static/list/buttons = list("0" = "left", "1" = "middle", "2" = "right")
	. = "icon-x=16;icon-y=16;[buttons[href_list["button"]] || "left"]=1"
	for(var/modifier in list("shift", "ctrl", "alt"))
		if(href_list[modifier])
			. += ";[modifier]=1"

/datum/f13_terminal/proc/act(action, arg, params)
	var/mob/M = owner.mob
	switch(action)
		if("tab")
			show(arg)
			return
		if("sub")
			chosen[tab] = arg
		if("verb", "link")
			run_verb(arg)
		if("tile")
			var/turf/T = listed_turf()
			var/atom/A = locate(arg)
			if(T && A && (A == T || (A in tile_contents(T))))
				owner.Click(A, A.loc, null, params)
		if("spell")
			for(var/list/spell as anything in M?.get_proc_holders())
				if(spell[4] == arg)
					var/obj/effect/proc_holder/S = locate(arg)
					S?.Click()
					break
		if("party")
			var/list/request = arg
			if(isliving(M) && M.party)
				var/value = length(request) > 1 ? request[2] : null
				M.party.do_action(M, request[1], list("ref" = value, "aura_index" = "[value]"))
		if("vv")
			if(owner.holder)
				owner.debug_variables(locate(arg))
		if("ticket")
			if(owner.holder)
				var/target = locate(arg)
				if(istype(target, /datum/admin_help))
					var/datum/admin_help/ticket = target
					ticket.TicketPanel()
				else if(istype(target, /obj/effect/statclick))
					var/obj/effect/statclick/button = target
					button.Click()
		if("sdql")
			if(owner.holder)
				var/obj/effect/statclick/button = locate(arg)
				button?.Click()
		if("interviews")
			if(owner.holder)
				GLOB.interviews.ui_interact(M)
		if("interview")
			if(owner.holder)
				var/datum/interview/I = locate(arg)
				I?.ui_interact(M)
	send()

#undef F13_CHAT_BACKLOG
#undef F13_UPDATE_INTERVAL
#undef F13_TEXT
#undef F13_DIM
#undef F13_AMBER
#undef F13_GOOD
#undef F13_BADC

#endif
