// The screens that need more room than a list: the world map, character setup, the loadout and so on. The terminal is made larger
// while one of them is in front (see fit_front() in f13_layout.dm). How windows work is in f13_windows.dm.
#ifdef F13_HUD_V13

/// Forgets what the page was sent, as it was loaded again
/datum/f13_window/proc/page_loaded()
	return

/// A field that saves itself once they are done typing
/datum/f13_window/proc/kept_field(name, placeholder, action, arg, value, limit = 250, area = FALSE)
	var/list/item = f13_item(name, action, arg, F13_DIM)
	item["input"] = placeholder
	item["value"] = value || ""
	item["max"] = limit
	item["auto"] = TRUE
	if(area)
		item["area"] = TRUE
	put(item)

/// Pictures next to each other. Each is the name of a resource they have, or a png in base64.
/datum/f13_window/proc/pictures(list/images)
	var/list/sources = list()
	for(var/image in images)
		sources += findtext(image, ".png") ? image : "data:image/png;base64,[image]"
	put(list("text" = "", "img" = sources))

// ---------------------------------------------------------------- the world map

/datum/f13_window/map
	title = "WORLD MAP"
	big = TRUE
	/// How many places of each map the page was told they have seen. Maps it has nothing of aren't in it.
	var/list/told = list()
	/// The map they were on when it last followed them to another
	var/followed

/datum/f13_window/map/page_loaded()
	told = list()

/datum/f13_window/map/build()
	var/datum/minimap_group/group = SSminimaps.station_minimap
	card("map")
	if(!terminal.has_pipboy())
		terminal.no_signal("lostmap", "NO SIGNAL", list(
			"CARTOGRAPHY TAPE .. NOT LOADED",
			"POSITION FIX ...... LOST",
			"LAST WAYPOINT ..... UNKNOWN",
		), "You go by landmarks, the sun and luck.", TRUE)
		return
	if(!length(group?.minimaps))
		say(CONFIG_GET(flag/minimaps_enabled) ? "The map is still being drawn. It shows up here once it is done." : "This server doesn't draw maps.", F13_AMBER)
		return
	var/mob/M = terminal.owner.mob
	var/mob/living/L = (isliving(M) && M.stat != DEAD) ? M : null
	var/turf/T = get_turf(M)
	var/list/here
	var/where
	for(var/i in 1 to length(group.minimaps))
		var/datum/minimap/map = group.minimaps[i]
		here = map.get_pixel_position(T)
		if(here)
			where = i
			if(L)
				map.reveal_around(L, T)
			break
	if(where && where != followed) // they went somewhere else
		followed = where
		at = null
	var/shown = clamp(at || where || 1, 1, length(group.minimaps))
	if(length(group.minimaps) > 1)
		var/list/chips = list()
		for(var/i in 1 to length(group.minimaps))
			var/datum/minimap/map = group.minimaps[i]
			var/list/chip = f13_item(map.name, "map", i)
			chip["on"] = (i == shown)
			chips += list(chip)
		buttons("", chips)

	var/datum/minimap/map = group.minimaps[shown]
	var/key = "[REF(src)]-[shown]"
	teach(map, key, L)
	var/list/live = list()
	if(where == shown)
		live["you"] = here
	if(L?.minimap_waypoint && L.minimap_waypoint["mapIndex"] == shown)
		live["mark"] = list(L.minimap_waypoint["x"], L.minimap_waypoint["y"])
	var/list/item = f13_item("", L ? "mark" : null, shown)
	item["map"] = key
	item["live"] = live
	put(item)
	if(here)
		put(f13_item("You", color = F13_DIM, right = place_name(group.minimaps[where], here)))
	if(L?.minimap_waypoint)
		var/list/mark = L.minimap_waypoint
		var/index = clamp(mark["mapIndex"], 1, length(group.minimaps))
		var/list/spot = list(mark["x"], mark["y"])
		var/distance = (here && index == where) ? " ([round(sqrt((spot[1] - here[1]) ** 2 + (spot[2] - here[2]) ** 2))] tiles away)" : ""
		item = f13_item("Waypoint", color = F13_AMBER, right = "[place_name(group.minimaps[index], spot)][distance]")
		item["chips"] = list(f13_item("CLEAR", "unmark"))
		put(item)

/// The coordinates in the world of a pixel on a map
/datum/f13_window/map/proc/place_name(datum/minimap/map, list/spot)
	return "[spot[1] + map.img_x1], [map.img_y2 - spot[2]]"

/// Sends the page the pictures of a map the first time, and after that only the places they have seen since
/datum/f13_window/map/proc/teach(datum/minimap/map, key, mob/living/L)
	if(!terminal.terminal_ready)
		return
	var/before = told[key]
	if(isnull(before))
		map.send(terminal.owner.mob)
		page_output("f13map", key, json_encode(list(
			"url" = SSassets.transport.get_asset_url(map.map_asset_name),
			"meta" = SSassets.transport.get_asset_url(map.meta_asset_name),
			"x" = map.img_x1,
			"y" = map.img_y2,
		)))
		before = told[key] = 0
	if(!L) // the dead see all of it
		if(before != -1)
			told[key] = -1
			page_output("f13seen", key, "*")
		return
	var/list/explored = L.minimap_explored_chunks[map.id]
	if(length(explored) == before)
		return
	if(before < 0 || before > length(explored))
		before = 0
		page_output("f13seen", key, "-")
	told[key] = length(explored)
	var/list/colors = list()
	for(var/i in before + 1 to length(explored))
		var/color = map.chunk_to_color[explored[i]]
		if(color)
			colors += color
	if(length(colors))
		page_output("f13seen", key, colors.Join(","))

/datum/f13_window/map/proc/page_output(function, key, text)
	terminal.owner << output(list2params(list(key, text)), "f13_termwindow.f13_terminal:[function]")

/datum/f13_window/map/act(action, arg, params, text)
	var/mob/living/L = terminal.owner.mob
	switch(action)
		if("map")
			turn_to(arg)
		if("mark")
			var/list/spot = splittext(text, ",")
			if(length(spot) != 2 || !isliving(L) || L.stat == DEAD || !terminal.has_pipboy())
				return TRUE
			var/x = text2num(spot[1])
			var/y = text2num(spot[2])
			if(isnum(x) && isnum(y))
				L.minimap_waypoint = list("mapIndex" = arg, "x" = clamp(round(x), 0, 1023), "y" = clamp(round(y), 0, 1023))
		if("unmark")
			if(isliving(L))
				L.minimap_waypoint = null
		else
			return FALSE
	return TRUE

// ---------------------------------------------------------------- the changelog

/datum/f13_window/changelog
	title = "CHANGELOG"
	big = TRUE

#define F13_CHANGELOGS "html/changelogs/archive/"

/// Reads a month of changes. Returns a list of days, each with its date and what every author did.
/proc/f13_changes(month)
	var/static/list/read = list()
	if(read[month])
		return read[month]
	var/static/regex/day = regex("^(\\d{4}-\\d\\d-\\d\\d):")
	var/static/list/kinds = list(
		"rscadd" = list("NEW", F13_GOOD), "imageadd" = list("ART", F13_GOOD), "soundadd" = list("SOUND", F13_GOOD),
		"rscdel" = list("GONE", F13_BADC), "imagedel" = list("ART", F13_BADC), "sounddel" = list("SOUND", F13_BADC),
		"bugfix" = list("FIXED", F13_AMBER), "spellcheck" = list("TYPO", F13_AMBER),
		"balance" = list("BALANCE", F13_TEXT), "tweak" = list("CHANGED", F13_TEXT), "qol" = list("BETTER", F13_TEXT), "experiment" = list("TEST", F13_TEXT),
		"code_imp" = list("CODE", F13_DIM), "refactor" = list("CODE", F13_DIM), "config" = list("CONFIG", F13_DIM), "admin" = list("STAFF", F13_DIM), "server" = list("SERVER", F13_DIM),
	)
	var/list/days = list()
	var/list/lines
	var/list/entry
	for(var/line in splittext(replacetext(file2text("[F13_CHANGELOGS][month].yml"), ascii2text(13), ""), "\n"))
		if(day.Find(line))
			lines = list()
			days += list(list("date" = day.group[1], "lines" = lines))
			entry = null
		else if(!lines || !length(trim(line)))
			continue
		else if(findtext(line, "  - ") == 1)
			var/colon = findtext(line, ": ")
			if(!colon)
				continue
			var/kind = copytext(line, 5, colon)
			var/list/shown = kinds[kind] || list(uppertext(kind), F13_TEXT)
			entry = list("kind" = shown[1], "color" = shown[2], "text" = trim(copytext(line, colon + 2)))
			lines += list(entry)
		else if(findtext(line, "      ") == 1)
			if(entry)
				entry["text"] += " [trim(line)]"
		else
			entry = null
			lines += list(list("author" = replacetext(trim(copytext(line, 1, -1)), "'", "")))
	for(var/list/each as anything in days)
		for(var/list/made as anything in each["lines"])
			var/text = made["text"]
			var/quote = copytext(text, 1, 2)
			if(length(text) > 1 && (quote == "'" || quote == "\"") && copytext(text, -1) == quote)
				text = copytext(text, 2, -1)
				made["text"] = (quote == "'") ? replacetext(text, "''", "'") : replacetext(text, "\\\"", "\"")
	sortTim(days, GLOBAL_PROC_REF(cmp_f13_day))
	read[month] = days
	return days

/proc/cmp_f13_day(list/A, list/B)
	return sorttext(A["date"], B["date"])

/datum/f13_window/changelog/build()
	var/static/list/months
	if(!months)
		months = list()
		for(var/file in flist(F13_CHANGELOGS))
			if(findtext(file, ".yml", -4))
				months += copytext(file, 1, -4)
		sortTim(months, GLOBAL_PROC_REF(cmp_text_dsc))
	card("months")
	if(!length(months))
		say("Nothing was written down yet.")
		return
	var/static/list/names = list("JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC")
	var/shown = (at in months) ? at : months[1]
	var/list/years = list()
	var/list/chips = list()
	for(var/month in months) // the newest is first, so a year opens on its last month
		var/year = copytext(month, 1, 5)
		if(!years[year])
			var/list/button = f13_item(year, "month", month)
			button["on"] = (findtext(shown, year) == 1)
			years[year] = list(button)
		if(findtext(shown, year) == 1)
			var/list/chip = f13_item(names[clamp(text2num(copytext(month, 6, 8)) || 1, 1, 12)], "month", month)
			chip["on"] = (month == shown)
			chips += list(chip)
	var/list/buttons = list()
	for(var/year in years)
		buttons += years[year]
	buttons("", buttons)
	buttons("", chips)
	for(var/list/day as anything in f13_changes(shown))
		if(!card("log/[day["date"]]", day["date"]))
			continue
		for(var/list/line as anything in day["lines"])
			if(line["author"])
				put(f13_item(html_encode(line["author"]), color = F13_AMBER))
				continue
			var/list/item = f13_item(html_encode(line["text"]), color = line["color"])
			item["note"] = TRUE
			item["tag"] = line["kind"]
			put(item)

/datum/f13_window/changelog/act(action, arg, params, text)
	if(action != "month")
		return FALSE
	turn_to(arg)
	return TRUE

#undef F13_CHANGELOGS

// ---------------------------------------------------------------- the loadout some jobs start with

/datum/f13_window/loadout
	title = "LOADOUT"
	big = TRUE
	shows_character = TRUE
	/// Whether they had one to pick when this was opened
	var/had = FALSE
	/// The name of the kit they are shown in
	var/shown

/datum/f13_window/loadout/proc/selector()
	return terminal.owner.mob?.GetComponent(/datum/component/loadout_selector)

/datum/f13_window/loadout/usable()
	if(!selector())
		return !had
	had = TRUE
	return TRUE

/datum/f13_window/loadout/build()
	var/datum/component/loadout_selector/selector = selector()
	card("kits", selector ? "KITS" : null)
	if(!selector)
		say("You have nothing to pick.")
		return
	if(shown != selector.selected_name)
		shown = selector.selected_name
		INVOKE_ASYNC(src, PROC_REF(dress))
	for(var/name in selector.data_names)
		var/list/item = f13_item(name, "pick", name)
		item["on"] = (name == selector.selected_name)
		put(item)
	if(!selector.selected_datum)
		card("how")
		say("Pick one to see what is in it. You can only take one.")
		return
	card("look", selector.selected_name)
	buttons("", list(asking("TAKE THIS ONE", "Take [selector.selected_name]? There is no going back.", "take")))
	card("items", "WHAT IS IN IT", length(selector.selected_items))
	for(var/list/thing as anything in selector.selected_items)
		put(f13_item(capitalize("[thing["name"]]"), right = (thing["quantity"] > 1) ? "x[thing["quantity"]]" : null))

/// Shows them as they are now, in the kit they picked
/datum/f13_window/loadout/proc/dress()
	var/mob/living/carbon/human/M = terminal.owner.mob
	if(!istype(M))
		return
	var/datum/component/loadout_selector/selector = selector()
	var/mob/living/carbon/human/dummy/mannequin = duplicate_human(M)
	if(selector?.selected_datum)
		mannequin.change_into(selector.selected_datum)
	COMPILE_OVERLAYS(mannequin)
	looks = new /mutable_appearance(mannequin)
	looks_wide = f13_is_wide(M.dna?.features)
	qdel(mannequin)
	terminal?.pose()

/datum/f13_window/loadout/act(action, arg, params, text)
	var/datum/component/loadout_selector/selector = selector()
	switch(action)
		if("pick")
			selector?.select_outfit(arg)
		if("take")
			selector?.finish()
		else
			return FALSE
	return TRUE

// ---------------------------------------------------------------- mafia

/datum/f13_window/mafia
	title = "MAFIA"
	big = TRUE

/datum/f13_window/mafia/build()
	var/datum/mafia_controller/game = GLOB.mafia_game
	if(QDELETED(game))
		card("game")
		say("Nobody is playing.")
		return
	var/mob/M = terminal.owner.mob
	var/list/data = game.ui_data(M)
	var/list/role = data["roleinfo"]
	var/seconds = round(data["timeleft"] / 10)

	card("game", "GAME")
	var/list/phase = f13_item(data["phase"], color = F13_AMBER)
	if(seconds > 0)
		phase["right"] = "[round(seconds / 60)]:[add_leading("[seconds % 60]", 2, "0")]"
	put(phase)
	if(role)
		put(f13_item("You are", color = F13_DIM, right = role["role"]))
		say(role["desc"])
		var/list/chips = list()
		for(var/action in data["actions"])
			chips += list(f13_item(uppertext(action), "play", list("mf_action", action)))
		if(length(chips))
			buttons("", chips)
	else
		var/list/join = f13_item("Play in the next game", "play", list("mf_signup"))
		join["sw"] = !!GLOB.mafia_signup[terminal.owner.ckey]
		put(join)
		var/list/watch = f13_item("Follow the game in chat", "play", list("mf_spectate"))
		watch["sw"] = (terminal.owner.ckey in game.spectators)
		put(watch)
		card("lobby", "SIGNED UP", "[length(GLOB.mafia_signup)] of [game.max_player]")
		if(!length(data["lobbydata"]))
			say("Nobody yet.")
		for(var/list/player as anything in data["lobbydata"])
			var/ready = (player["status"] == "Ready")
			put(f13_item(player["name"], color = ready ? F13_TEXT : F13_BADC, right = ready ? player["spectating"] : player["status"]))

	if(role && data["judgement_phase"])
		card("trial", "TRIAL")
		say("[game.on_trial?.body?.real_name || "Someone"] is on trial. Should they live?", F13_TEXT)
		buttons("", list(f13_item("INNOCENT", "play", list("vote_innocent")), f13_item("ABSTAIN", "play", list("vote_abstain")), f13_item("GUILTY", "play", list("vote_guilty"), F13_BADC)))

	if(length(data["players"]))
		card("players", "PLAYERS", length(data["players"]))
		for(var/list/player as anything in data["players"])
			if(!player["alive"])
				put(f13_item(player["name"], color = F13_BADC, right = "dead"))
				continue
			var/list/item = f13_item(player["name"])
			if(player["votes"])
				item["right"] = "[player["votes"]] vote\s"
			var/list/chips = list()
			for(var/action in player["actions"])
				chips += list(f13_item(uppertext(action), "play", list("mf_targ_action", action, player["ref"])))
			item["chips"] = chips
			put(item)
	if(role)
		card("notes", "NOTES")
		if(!length(role["action_log"]))
			say("What you find out is written down here.")
		for(var/line in role["action_log"])
			say(line, F13_TEXT)
	if(length(data["all_roles"]))
		card("roles", "ROLES IN PLAY", open = !role)
		for(var/line in data["all_roles"])
			var/times = findlasttext(line, " x")
			var/name = times ? copytext(line, 1, times) : line
			put(f13_item(name, "play", list("mf_lookup", name), right = times ? copytext(line, times + 1) : null))
	if(data["admin_controls"])
		card("staff", "STAFF", open = FALSE)
		put(f13_item("Next phase", "play", list("next_phase")))
		put(asking("Start another game", "End this one and start another?", "play", list("new_game")))
		put(f13_item("Put the players back", "play", list("players_home")))
		put(f13_item("Choose the roles", "play", list("debug_setup"), right = length(game.custom_setup) ? "[assoc_value_sum(game.custom_setup)] players" : "random"))
		if(length(game.custom_setup))
			put(f13_item("Back to random roles", "play", list("cancel_setup")))
		put(asking("Remove the game", "End it and remove the arena's game?", "play", list("nuke"), F13_BADC))

/datum/f13_window/mafia/act(action, arg, params, text)
	if(action != "play")
		return FALSE
	var/datum/mafia_controller/game = GLOB.mafia_game
	if(!QDELETED(game))
		INVOKE_ASYNC(game, TYPE_PROC_REF(/datum/mafia_controller, player_act), terminal.owner.mob, arg[1], list("atype" = (length(arg) > 1) ? arg[2] : null, "target" = (length(arg) > 2) ? arg[3] : null))
	return TRUE

// ---------------------------------------------------------------- offering yourself as a pAI, and picking one

/datum/f13_window/pai
	title = "PAI"

/datum/f13_window/pai/usable()
	return isobserver(terminal.owner.mob)

/datum/f13_window/pai/build()
	var/datum/paiCandidate/candidate = SSpai.get_candidate(terminal.owner.mob)
	card("pai", "PERSONALITY")
	say(candidate.ready ? "You are on offer. Whoever owns an empty pAI card can load you." : "Whoever owns an empty pAI card picks from what is written here.", candidate.ready ? F13_GOOD : F13_DIM)
	kept_field("Name", "Any character or AI name", "write", "name", html_decode(candidate.name), MAX_NAME_LEN)
	kept_field("Role", "What you would like to do", "write", "role", html_decode(candidate.role), MAX_MESSAGE_LEN)
	card("about", "ABOUT YOU")
	kept_field("Character", "How you act, your quirks", "write", "description", html_decode(candidate.description), MAX_MESSAGE_LEN, TRUE)
	kept_field("OOC", "Anything for the player who picks you", "write", "comments", html_decode(candidate.comments), MAX_MESSAGE_LEN, TRUE)
	card("do")
	var/list/offer = f13_item("On offer", "offer")
	offer["sw"] = !!candidate.ready
	put(offer)
	buttons("", list(f13_item("SAVE FOR LATER", "save"), asking("LOAD THE SAVED ONE", "Replace what is written here?", "load")))

/datum/f13_window/pai/act(action, arg, params, text)
	var/datum/paiCandidate/candidate = SSpai.get_candidate(terminal.owner.mob)
	switch(action)
		if("write")
			var/clean = copytext_char(html_encode(trim(text)), 1, (arg == "name") ? MAX_NAME_LEN : MAX_MESSAGE_LEN)
			switch(arg)
				if("name")
					candidate.name = length(clean) ? (reject_bad_name(clean, TRUE) || candidate.name) : null
				if("role")
					candidate.role = clean
				if("description")
					candidate.description = clean
				if("comments")
					candidate.comments = clean
		if("offer")
			if(candidate.ready)
				candidate.ready = FALSE
			else
				SSpai.offer(candidate, terminal.owner.mob)
		if("save")
			candidate.savefile_save(terminal.owner.mob)
			to_chat(terminal.owner, span_notice("Your pAI personality was saved."))
		if("load")
			SSpai.load_saved(candidate, terminal.owner.mob)
		else
			return FALSE
	return TRUE

/datum/f13_window/pai_card
	title = "PAI CARD"
	var/obj/item/paicard/card

/datum/f13_window/pai_card/Destroy()
	card = null
	return ..()

/datum/f13_window/pai_card/usable()
	return !QDELETED(card) && !card.pai && get_dist(get_turf(terminal.owner.mob), get_turf(card)) <= 1

/datum/f13_window/pai_card/build()
	var/found = FALSE
	for(var/datum/paiCandidate/candidate as anything in SSpai.candidates)
		if(!SSpai.check_ready(candidate))
			continue
		found = TRUE
		card("pai/[candidate.key]", candidate.name || "UNNAMED")
		if(candidate.role)
			put(f13_item("Role", color = F13_DIM, right = candidate.role))
		if(candidate.description)
			say(candidate.description, F13_TEXT)
		if(candidate.comments)
			say("OOC: [candidate.comments]")
		buttons("", list(f13_item("LOAD THIS ONE", "load", REF(candidate))))
	if(!found)
		card("none")
		say("Nobody is on offer yet. Ghosts were asked, and show up here once they are.", F13_AMBER)

/datum/f13_window/pai_card/act(action, arg, params, text)
	if(action != "load")
		return FALSE
	SSpai.download(locate(arg) in SSpai.candidates, card, terminal.owner.mob)
	return TRUE

// ---------------------------------------------------------------- the picture others see when they examine you

/datum/f13_terminal
	/// The profile picture the page has, and which one that is
	var/portrait
	var/portrait_revision

/// The player's own profile picture, and the buttons to change it
/datum/f13_window/proc/build_picture()
	var/datum/preferences/prefs = terminal.owner.prefs
	if(prefs.profilePicture)
		if(!terminal.portrait || terminal.portrait_revision != prefs.profilePictureRevision)
			terminal.portrait = show_profile_picture(terminal.owner, prefs.profilePicture, "pref_[REF(terminal.owner)]", prefs.profilePictureRevision)
			terminal.portrait_revision = prefs.profilePictureRevision
		pictures(list(terminal.portrait))
	else
		say("You have none. Others see it when they take a closer look at you.")
	var/list/chips = list(f13_item("CHOOSE A FILE", "choose"))
	if(prefs.profilePicture)
		chips += list(asking("REMOVE", "Remove your picture?", "remove", color = F13_BADC))
	buttons("", chips)
	say("It can be [PROFILE_PICTURE_MAX_DIMENSION] by [PROFILE_PICTURE_MAX_DIMENSION] pixels at most.")

/datum/f13_window/proc/change_picture(action)
	var/datum/preferences/prefs = terminal.owner.prefs
	if(action == "remove")
		prefs.set_profile_picture(null, terminal.owner.mob)
	else
		INVOKE_ASYNC(prefs, TYPE_PROC_REF(/datum/preferences, choose_profile_picture), terminal.owner.mob)
	return TRUE

/datum/f13_window/picture
	title = "PROFILE PICTURE"

/datum/f13_window/picture/build()
	card("picture")
	build_picture()

/datum/f13_window/picture/act(action, arg, params, text)
	return (action == "choose" || action == "remove") && change_picture(action)

// ---------------------------------------------------------------- character setup

/// Character setup. The pages with a list on them are put together here. The others are still the html that preferences.dm makes.
/datum/f13_window/page/setup
	title = "CHARACTER"
	id = "setup"
	big = TRUE
	/// main, jobs, perks, heirloom or special
	var/page = "main"
	/// The names of the saved characters by slot, with null for the slots that are free
	var/list/characters
	/// The game settings by card, as lines
	var/list/settings

/// Shows a page of character setup in the terminal. Returns FALSE if it can't.
/// * page - main, jobs, perks, heirloom or special
/// * html - what is on it, for those that aren't put together here
/proc/f13_setup(mob/user, page, html)
	var/datum/f13_terminal/terminal = f13_owner(user)
	if(!terminal)
		return FALSE
	var/datum/preferences/prefs = terminal.owner.prefs
	var/datum/f13_window/page/setup/setup = locate() in terminal.windows
	if(!setup)
		setup = new
	setup.page = page
	setup.search = null
	if(page == "main" && prefs.current_tab == LOADOUT_TAB)
		setup.search = "Look for an item"
	if(page == "main" && prefs.current_tab == KEYBINDINGS_TAB)
		setup.search = "Look for a key or what it does"
	if(page == "main" && prefs.current_tab == GAME_PREFERENCES_TAB)
		setup.search = "Look for a setting"
		setup.settings = f13_settings(html)
		html = null
	if(page == "main" && prefs.current_tab == APPEARANCE_TAB)
		html = null
	if(page == "main" && (prefs.current_tab == SETTINGS_TAB || prefs.current_tab == APPEARANCE_TAB))
		setup.characters = f13_saved_characters(prefs)
	if(page == "jobs")
		setup.search = "Look for a job"
	if(html)
		setup.html = "<html class='f13own'><head><meta charset='utf-8'><style>[f13_setup_style()]</style></head><body class='[page]'>[f13_setup_page(html)]</body></html>"
		setup.sent = FALSE
		setup.version++
	var/wanted = (page == "main") ? "tab[prefs.current_tab]" : page
	setup.shows_character = (page == "jobs" || (page == "main" && prefs.current_tab != GAME_PREFERENCES_TAB && prefs.current_tab != KEYBINDINGS_TAB))
	if(terminal.front == setup && setup.at == wanted)
		terminal.send()
	else
		terminal.open_window(setup, wanted)
	if(setup.shows_character)
		INVOKE_ASYNC(setup, TYPE_PROC_REF(/datum/f13_window/page/setup, dress))
	return TRUE

/// The names of the characters a player saved by slot, with null for the slots that are free
/proc/f13_saved_characters(datum/preferences/prefs)
	. = list()
	if(!prefs.path)
		return
	var/savefile/S = new /savefile(prefs.path)
	for(var/i in 1 to prefs.max_save_slots)
		var/name
		S.cd = "/character[i]"
		S["real_name"] >> name
		. += list(name)

/// The game settings as lines for the terminal by card, taken from the html that preferences.dm makes of them
/proc/f13_settings(html)
	var/static/list/cards = list(
		"SPEECH ABOVE HEADS" = list("chat_on_map", "max_chat_length", "see_chat_non_mob", "see_rc_emotes"),
		"SCREEN" = list("ui", "action_buttons", "screenshake", "damagescreenshake", "guncursor", "clientfps", "parallaxdown", "ambientocclusion", "auto_fit_viewport", "hud_toggle_flash", "hud_toggle_color", "tgui_lock", "tgui_fancy"),
		"PLAYING" = list(),
		"SOUND" = list("hear_midis", "lobby_music", "music_streaming"),
		"AS A GHOST" = list("ghost_ears", "ghost_radio", "ghost_sight", "ghost_whispers", "ghost_pda", "ghostform", "ghostorbit", "ghostaccs", "ghostothers"),
		"STAFF" = list("hear_adminhelps", "announce_login", "combohud_lighting"),
	)
	var/static/list/names = list( // those that are too long or don't say what they do
		"chat_on_map" = "Show it",
		"max_chat_length" = "Most letters at once",
		"see_chat_non_mob" = "From objects too",
		"see_rc_emotes" = "Emotes too",
		"ui" = "Style of other HUDs",
		"tgui_lock" = "Machine windows on",
		"tgui_fancy" = "Machine window style",
		"action_buttons" = "Action buttons",
		"screenshake" = "Screen shake",
		"damagescreenshake" = "Shake when hurt",
		"parallaxdown" = "Parallax",
		"ambientocclusion" = "Soft shadows",
		"auto_fit_viewport" = "Fit the map",
		"hud_toggle_flash" = "HUD buttons flash",
		"hud_toggle_color" = "Flash color",
		"end_of_round_deathmatch" = "Deathmatch at the end",
		"autostand" = "Stand up by yourself",
		"auto_ooc" = "OOC only while not playing",
		"no_tetris_storage" = "Slots in every bag",
		"preferred_chaos" = "Chaos you like",
		"income_pings" = "Income messages",
		"pull_requests" = "Pull request news",
		"ghost_ears" = "Speech",
		"ghost_radio" = "Radio",
		"ghost_sight" = "Emotes",
		"ghost_whispers" = "Whispers",
		"ghost_pda" = "PDA messages",
		"ghostform" = "Your form",
		"ghostorbit" = "Your orbit",
		"ghostaccs" = "Your looks",
		"ghostothers" = "Other ghosts",
	)
	var/static/list/without_use = list("widescreenpref", "toggle_split_admin_tabs") // what these change isn't there anymore
	var/static/regex/setting = regex(@{"<b>\s*([^<]+?):?\s*</b>\s*(?:<span style='[^']*background-color: ?([^;']+);?'>[^<]*</span>)?\s*<a href ?= ?'\?_src_=prefs;([^']+)'[^>]*>([^<]*)</a>"}, "gi")
	. = list()
	for(var/name in cards)
		.[name] = list()
	setting.next = 1
	while(setting.Find(html))
		var/list/link = params2list(setting.group[3])
		var/which = link["preference"]
		if(which in without_use)
			continue
		var/value = html_decode(setting.group[4])
		var/list/item = f13_item(names[which] || html_decode(setting.group[1]), "link", link)
		if(value == "Enabled" || value == "Disabled")
			item["sw"] = (value == "Enabled")
		else if(!setting.group[2])
			item["right"] = value
		if(setting.group[2])
			item["swatch"] = setting.group[2]
		var/where = "PLAYING"
		for(var/name in cards)
			if(which in cards[name])
				where = name
				break
		.[where] += list(item)

/// What is left of such a page without its own looks and the brackets around its links
/proc/f13_setup_page(html)
	for(var/tag in list("style", "script"))
		var/start = findtext(html, "<[tag]")
		while(start)
			var/end = findtext(html, "</[tag]>", start)
			if(!end)
				break
			html = copytext(html, 1, start) + copytext(html, end + length(tag) + 3)
			start = findtext(html, "<[tag]", start)
	html = replacetext(html, "'>\[", "'>")
	return replacetext(html, "\]</a>", "</a>")

/datum/f13_window/page/setup/build()
	var/datum/preferences/prefs = terminal.owner.prefs
	var/tab = prefs.current_tab
	card("tabs")
	if(page == "main")
		var/list/chips = list()
		for(var/list/each as anything in list(list("CHARACTER", SETTINGS_TAB), list("LOOKS", APPEARANCE_TAB), list("LOADOUT", LOADOUT_TAB), list("GAME", GAME_PREFERENCES_TAB), list("KEYS", KEYBINDINGS_TAB)))
			var/list/chip = f13_item(each[1], "link", list("preference" = "tab", "tab" = "[each[2]]"))
			chip["on"] = (tab == each[2])
			chips += list(chip)
		buttons("", chips)
		chips = list()
		if(!IsGuestKey(terminal.owner.key))
			chips += list(f13_item("SAVE", "save", color = F13_AMBER))
			chips += list(asking("UNDO", "Go back to what was saved last?", "link", list("preference" = "load")))
		chips += list(asking("RESET ALL", "Put every setting back to how it starts out?", "link", list("preference" = "reset_all"), F13_BADC))
		buttons("", chips)
		if(!prefs.path)
			say("Log in with a BYOND account to keep what you change here.", F13_AMBER)
	else
		var/list/chips = list(f13_item("\u2039 BACK", "back"))
		if(page == "jobs")
			chips += list(asking("RESET", "Set every job to off?", "link", list("preference" = "job", "task" = "reset"), F13_BADC))
		if(page == "perks")
			chips += list(asking("RESET", "Drop every perk and trait?", "link", list("preference" = "trait", "task" = "reset"), F13_BADC))
		buttons("", chips)
	switch(page)
		if("special")
			build_special(prefs)
		if("jobs")
			build_jobs(prefs)
		if("heirloom")
			build_heirlooms(prefs)
		if("main")
			if(tab == LOADOUT_TAB)
				build_gear(prefs)
			else if(tab == KEYBINDINGS_TAB)
				build_keys(prefs)
			else if(tab == GAME_PREFERENCES_TAB)
				build_settings()
			else
				build_slots(prefs)
				if(tab == SETTINGS_TAB)
					build_character(prefs)
				else
					build_looks(prefs)
		else
			..()

/datum/f13_window/page/setup/proc/build_slots(datum/preferences/prefs)
	if(!length(characters))
		return
	card("slots", "CHARACTERS")
	var/list/chips = list()
	var/free
	for(var/i in 1 to length(characters))
		if(!characters[i] && i != prefs.default_slot)
			free ||= i
			continue
		var/list/chip = f13_item((i == prefs.default_slot) ? prefs.real_name : characters[i], "link", list("preference" = "changeslot", "num" = "[i]"))
		chip["on"] = (i == prefs.default_slot)
		chips += list(chip)
	if(free)
		chips += list(f13_item("+ NEW", "link", list("preference" = "changeslot", "num" = "[free]"), F13_DIM))
	buttons("", chips)

/datum/f13_window/page/setup/proc/build_character(datum/preferences/prefs)
	card("who", "IDENTITY")
	if(jobban_isbanned(terminal.owner.mob, "appearance"))
		say("You are banned from using your own names and looks. They will be random once you join.", F13_BADC)
	kept_field("Name", "Your name", "name", null, prefs.real_name, MAX_NAME_LEN)
	buttons("Random name", list(
		f13_item("ANY", "link", list("preference" = "name", "task" = "random")),
		f13_item("ROMAN", "link", list("preference" = "romanname", "task" = "random"))), F13_TEXT)
	var/list/item = f13_item("A new random name every round", "link", list("preference" = "name"))
	item["sw"] = !!prefs.be_random_name
	put(item)
	kept_field("Age", "[AGE_MIN] to [AGE_MAX]", "age", null, "[prefs.age]", 3)
	put_gender(prefs)
	item = f13_item("Say who you are on your faction's radio", "link", list("preference" = "auto_identify_faction_radio"))
	item["sw"] = !!prefs.auto_identify_faction_radio
	item["desc"] = "Your real name is shown when you speak on your faction's own secure channel. Otherwise you stay anonymous."
	put(item)

	card("what", "ROLE AND SKILLS")
	var/job
	for(var/title in prefs.job_preferences)
		if(prefs.job_preferences[title] == JP_HIGH && SSjob.GetJob(title))
			job = title
			break
	item = f13_item("Jobs", "link", list("preference" = "job", "task" = "menu"), right = job || (length(prefs.job_preferences) ? "none set to high" : "none"))
	put(item)
	var/total = 0
	for(var/stat in special_stats())
		total += prefs.vars["special_[stat]"]
	total = SPECIAL_MAX_POINT_SUM_CAP - total
	put(f13_item("SPECIAL", "link", list("preference" = "special", "task" = "menu"), (total < 0) ? F13_BADC : F13_TEXT, total ? "[abs(total)] point[abs(total) == 1 ? "" : "s"] [(total < 0) ? "too many" : "left"]" : "all points used"))
	if(CONFIG_GET(flag/roundstart_traits))
		put(f13_item("Perks and traits", "link", list("preference" = "trait", "task" = "menu"), right = "[length(prefs.all_quirks) || "none"]"))
		if(length(prefs.all_quirks))
			say(prefs.all_quirks.Join(", "))

	card("ties", "TIES TO OTHERS")
	if(!SSmatchmaking.initialized)
		say("The game is still being set up. Come back in a moment.", F13_AMBER)
	else
		for(var/datum/matchmaking_pref/match as anything in SSmatchmaking.all_match_types)
			var/most = initial(match.max_matches)
			if(!most)
				continue
			var/now = clamp(prefs.matchmaking_prefs[match] || 0, 0, most)
			item = f13_item(initial(match.pref_text), "match", "[match]")
			if(most == 1)
				item["sw"] = !!now
			else
				item["action"] = null
				var/list/chips = list()
				for(var/amount in 0 to most)
					var/list/chip = f13_item(amount ? "[amount]" : "OFF", "match", list("[match]", amount), (amount == now) ? F13_TEXT : F13_DIM)
					chip["on"] = (amount == now)
					chips += list(chip)
				item["chips"] = chips
			put(item)

	card("picture", "PROFILE PICTURE")
	build_picture()

/datum/f13_window/page/setup/proc/build_settings()
	var/found
	for(var/name in settings)
		var/list/shown = list()
		for(var/list/item as anything in settings[name])
			if(sought(item["text"]) || sought(name))
				shown += list(item)
		if(!length(shown))
			continue
		found = TRUE
		if(card("settings/[name]", name))
			for(var/list/item as anything in shown)
				put(item)
	if(!found)
		say("No setting is called that.")

/datum/f13_window/page/setup/proc/build_special(datum/preferences/prefs)
	var/list/stats = special_stats()
	var/total = 0
	for(var/stat in stats)
		total += prefs.vars["special_[stat]"]
	var/left = SPECIAL_MAX_POINT_SUM_CAP - total
	put(f13_item((left < 0) ? "Points too many" : "Points left", color = (left < 0) ? F13_BADC : F13_AMBER, right = "[abs(left)]"))
	if(left < 0)
		say("You can't join with more than [SPECIAL_MAX_POINT_SUM_CAP] points.", F13_BADC)
	for(var/stat in stats)
		var/value = prefs.vars["special_[stat]"]
		card("special/[stat]", uppertext(stats[stat][1]))
		var/list/less = f13_item("\u2212", (value > SPECIAL_MIN_ATTR_VALUE) ? "stat" : null, list(stat, -1))
		var/list/more = f13_item("+", (value < SPECIAL_MAX_ATTR_VALUE && left > 0) ? "stat" : null, list(stat, 1))
		if(!less["action"])
			less["color"] = F13_DIM
		if(!more["action"])
			more["color"] = F13_DIM
		var/list/item = f13_item("[value] of [SPECIAL_MAX_ATTR_VALUE]")
		item["bar"] = 100 * value / SPECIAL_MAX_ATTR_VALUE
		item["chips"] = list(less, more)
		put(item)
		say(stats[stat][2])

/datum/f13_window/page/setup/proc/build_jobs(datum/preferences/prefs)
	if(!length(SSjob?.occupations))
		say("The jobs are still being set up. Try again in a moment.", F13_AMBER)
		return
	var/mob/M = terminal.owner.mob
	var/list/otherwise = f13_item("If none of them is free", "link", list("preference" = "job", "task" = "random"))
	switch(prefs.joblessrole)
		if(RETURNTOLOBBY)
			otherwise["right"] = "back to the lobby"
		if(BEOVERFLOW)
			otherwise["right"] = "[SSjob.overflow_role]"
		else
			otherwise["right"] = "any job"
	put(otherwise)
	var/static/list/levels = list(list("OFF", 4, null), list("LOW", 3, JP_LOW), list("MED", 2, JP_MEDIUM), list("HIGH", 1, JP_HIGH))
	var/list/factions = list()
	for(var/datum/job/job as anything in sortList(SSjob.occupations, GLOBAL_PROC_REF(cmp_job_display_asc)))
		if(!job.total_positions || isnull(job.faction) || job.faction == "None" || !(sought(job.title) || sought("[job.faction]")))
			continue
		LAZYADDASSOC(factions, job.faction, job)
	if(!length(factions))
		say("No job is called that.")
	var/overflow = (prefs.job_preferences["[SSjob.overflow_role]"] == JP_LOW && !jobban_isbanned(M, SSjob.overflow_role))
	var/shown = outfit()["job"] && shown_job()
	for(var/faction in factions)
		if(!card("jobs/[faction]", uppertext(faction), open = TRUE))
			continue
		for(var/datum/job/job as anything in factions[faction])
			var/now = prefs.job_preferences["[job.title]"] || null
			var/list/item = f13_item(job.title, "try", job.title, now ? F13_AMBER : F13_TEXT)
			item["on"] = (job == shown)
			if(jobban_isbanned(M, job.title))
				item["color"] = F13_BADC
				item["chips"] = list(f13_item("BANNED", "link", list("bancheck" = job.title), F13_BADC))
				put(item)
				continue
			var/lock = prefs.job_lock(M, job)
			if(lock || (overflow && job.title != SSjob.overflow_role))
				item["color"] = F13_DIM
				item["right"] = lock || "only [SSjob.overflow_role]"
				put(item)
				continue
			if(job.title == SSjob.overflow_role)
				var/list/change = f13_item(now ? "OFF" : "ON", "link", list("preference" = "job", "task" = "setJobLevel", "level" = "3", "text" = job.title), F13_DIM)
				var/list/current = f13_item(now ? "ON" : "OFF")
				current["on"] = TRUE
				item["chips"] = now ? list(change, current) : list(current, change)
				put(item)
				continue
			var/list/chips = list()
			for(var/list/level as anything in levels)
				var/list/chip = f13_item(level[1], "link", list("preference" = "job", "task" = "setJobLevel", "level" = "[level[2]]", "text" = job.title), (level[3] == now) ? F13_TEXT : F13_DIM)
				chip["on"] = (level[3] == now)
				chips += list(chip)
			item["chips"] = chips
			put(item)

/datum/f13_window/page/setup/proc/build_heirlooms(datum/preferences/prefs)
	card("heirloom", "FAMILY HEIRLOOM")
	var/list/any = f13_item("Random, based on your job", "link", list("preference" = "trait", "task" = "set_heirloom", "heirloom_idx" = "0"))
	any["on"] = !prefs.heirloom_choice
	put(any)
	for(var/i in 1 to length(GLOB.family_heirloom_choices))
		var/obj/item/option = GLOB.family_heirloom_choices[i]
		var/list/item = f13_item(capitalize(initial(option.name)), "link", list("preference" = "trait", "task" = "set_heirloom", "heirloom_idx" = "[i]"))
		item["on"] = (prefs.heirloom_choice == i)
		put(item)

/datum/f13_window/page/setup/proc/build_gear(datum/preferences/prefs)
	prefs.count_gear_points()
	var/points = prefs.gear_points
	var/most = max(CONFIG_GET(number/initial_gear_points), points, 1)
	card("gear/points", "POINTS TO SPEND")
	var/list/left_over = f13_item("Points left", color = points ? F13_AMBER : F13_BADC, right = "[points] of [most]")
	left_over["bar"] = clamp(round(points / most * 100), 0, 100)
	left_over["tone"] = (points <= 0) ? 2 : 0
	put(left_over)
	if(!length(GLOB.loadout_categories))
		say("The items are still being set up. Try again in a moment.", F13_AMBER)
		return
	if(!GLOB.loadout_categories[prefs.gear_category])
		prefs.gear_category = GLOB.loadout_categories[1]
	var/list/kinds = GLOB.loadout_categories[prefs.gear_category]
	if(!(prefs.gear_subcategory in kinds))
		prefs.gear_subcategory = kinds[1]

	var/list/chosen = list()
	for(var/list/each in prefs.loadout_data["SAVE_[prefs.loadout_slot]"])
		chosen[each[LOADOUT_ITEM]] = each
	if(length(chosen) && !length(terminal.query) && card("gear/chosen", "TAKEN", length(chosen)))
		for(var/category in GLOB.loadout_items)
			for(var/kind in GLOB.loadout_items[category])
				for(var/name in GLOB.loadout_items[category][kind])
					var/datum/gear/gear = GLOB.loadout_items[category][kind][name]
					if(chosen["[gear.type]"])
						put_gear(prefs, category, kind, name, chosen)
		put(asking("Put everything back", "Put back all of it?", "link", list("preference" = "gear", "clear_loadout" = "1")))

	if(length(terminal.query))
		card("gear/found", "FOUND")
		var/left = F13_MAX_LINES
		for(var/category in GLOB.loadout_items)
			for(var/kind in GLOB.loadout_items[category])
				for(var/name in GLOB.loadout_items[category][kind])
					if(left && sought(name) && put_gear(prefs, category, kind, name, chosen))
						left--
		if(left == F13_MAX_LINES)
			say("There is nothing like that.")
		return

	card("gear/kinds", "ITEMS")
	var/list/chips = list()
	for(var/category in GLOB.loadout_categories)
		var/list/chip = f13_item(uppertext(category), "gear_kind", list(category))
		chip["on"] = (category == prefs.gear_category)
		chips += list(chip)
	buttons("", chips)
	if(length(kinds) > 1)
		chips = list()
		for(var/kind in kinds)
			var/list/chip = f13_item(kind, "gear_kind", list(prefs.gear_category, kind))
			chip["on"] = (kind == prefs.gear_subcategory)
			chips += list(chip)
		buttons("", chips)
	for(var/name in GLOB.loadout_items[prefs.gear_category][prefs.gear_subcategory])
		put_gear(prefs, prefs.gear_category, prefs.gear_subcategory, name, chosen)

/// Adds an item of the loadout. Returns whether they may see it.
/datum/f13_window/page/setup/proc/put_gear(datum/preferences/prefs, category, kind, name, list/chosen)
	var/datum/gear/gear = GLOB.loadout_items[category][kind][name]
	if(gear.donoritem && !gear.donator_ckey_check(terminal.owner.ckey))
		return FALSE
	var/list/taken = chosen["[gear.type]"]
	var/list/where = list(category, kind, name)
	var/only
	if(length(gear.restricted_roles))
		only = gear.restricted_desc || gear.restricted_roles.Join(", ")
	var/list/item = f13_item(taken?[LOADOUT_CUSTOM_NAME] || name, right = "[gear.cost] point\s")
	item["desc"] = f13_plain("[only ? "Only for [only]. " : ""][taken?[LOADOUT_CUSTOM_DESCRIPTION] || gear.description]")
	if(taken || prefs.gear_points >= gear.cost)
		item["action"] = "gear"
		item["arg"] = where + list(taken ? "off" : "on")
		item["sw"] = !!taken
	else
		item["color"] = F13_DIM
		item["right"] = "[gear.cost] point\s, [gear.cost - prefs.gear_points] short"
	put(item)
	if(!taken)
		return TRUE
	var/list/chips = list()
	if(gear.loadout_flags & LOADOUT_CAN_NAME)
		chips += list(f13_item("NAME IT", "gear", where + list("loadout_rename")))
	if(gear.loadout_flags & LOADOUT_CAN_DESCRIPTION)
		chips += list(f13_item("DESCRIBE IT", "gear", where + list("loadout_redescribe")))
	if(length(chips))
		buttons("", chips)
	return TRUE

/datum/f13_window/page/setup/proc/build_keys(datum/preferences/prefs)
	var/list/mode = f13_item("Typing goes to", "link", list("preference" = "hotkeys"), right = prefs.hotkeys ? "the game" : "the chat bar")
	mode["desc"] = prefs.hotkeys ? "Keys always work in the game, until you click the chat bar." : "What you type ends up in the chat bar. Tab switches between it and the game."
	put(mode)
	put(f13_item("Put the keys back", "link", list("preference" = "keybindings_reset")))
	var/list/bound = list()
	for(var/key in prefs.key_bindings)
		if(key == "Unbound")
			continue
		for(var/name in prefs.key_bindings[key])
			LAZYADDASSOC(bound, name, key)
	var/list/always = list()
	for(var/key in prefs.modless_key_bindings)
		always[prefs.modless_key_bindings[key]] = key
	var/list/groups = list()
	for(var/name in GLOB.keybindings_by_name)
		var/datum/keybinding/kb = GLOB.keybindings_by_name[name]
		if(sought(kb.full_name) || sought(jointext(bound[name], " ")))
			LAZYADDASSOC(groups, kb.category, kb)
	if(!length(groups))
		say("Nothing is called that.")
	for(var/group in groups)
		if(!card("keys/[group]", uppertext(group)))
			continue
		for(var/datum/keybinding/kb as anything in groups[group])
			var/list/keys = bound[kb.name]
			var/list/item = f13_item(kb.full_name)
			var/list/usual = prefs.hotkeys ? kb.hotkey_keys : kb.classic_keys
			usual = length(usual) ? usual - "Unbound" : null
			item["desc"] = "[kb.description][length(usual) ? " Usually [usual.Join(" or ")]." : ""]"
			var/list/chips = list()
			for(var/key in keys)
				chips += list(f13_item(key, "link", list("preference" = "keybindings_capture", "keybinding" = kb.name, "old_key" = key)))
			if(length(keys) < MAX_KEYS_PER_KEYBIND)
				chips += list(f13_item(length(keys) ? "+" : "not set", "link", list("preference" = "keybindings_capture", "keybinding" = kb.name, "old_key" = length(keys) ? null : "Unbound"), F13_DIM))
			if(!kb.special && !kb.clientside)
				var/key = always[kb.name]
				var/list/chip = f13_item(key ? "any+[key]" : "any+", "link", list("preference" = "keybindings_capture", "keybinding" = kb.name, "old_key" = key || "Unbound", "independent" = "1"), key ? F13_TEXT : F13_DIM)
				chip["desc"] = "A key that also works while Shift, Ctrl or Alt is held"
				chips += list(chip)
			item["chips"] = chips
			put(item)

/datum/f13_window/page/setup/act(action, arg, params, text)
	if(change_looks(action, arg, text))
		return TRUE
	var/datum/preferences/prefs = terminal.owner.prefs
	var/list/link
	switch(action)
		if("link")
			link = arg
			if(link["task"] == "setJobLevel" && link["level"] == "1") // that is the one they want to see from now on
				tried = null
		if("save")
			link = list("preference" = "save")
			to_chat(terminal.owner, span_notice("Your character and settings were saved."))
		if("back")
			link = list("preference" = (page == "jobs") ? "job" : ((page == "special") ? "special" : "trait"), "task" = (page == "heirloom") ? "menu" : "close")
		if("stat")
			var/now = prefs.vars["special_[arg[1]]"]
			prefs.vars["special_[arg[1]]"] = clamp(now + arg[2], SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
			return TRUE
		if("choose", "remove")
			return change_picture(action)
		if("match")
			var/datum/matchmaking_pref/match = text2path(islist(arg) ? arg[1] : arg)
			if(!(match in SSmatchmaking.all_match_types))
				return TRUE
			var/amount = islist(arg) ? arg[2] : !prefs.matchmaking_prefs[match]
			if(amount)
				prefs.matchmaking_prefs[match] = clamp(amount, 1, initial(match.max_matches))
			else
				prefs.matchmaking_prefs -= match
			return TRUE
		if("gear_kind")
			prefs.gear_category = arg[1]
			prefs.gear_subcategory = (length(arg) > 1) ? arg[2] : null
			return TRUE
		if("gear")
			prefs.gear_category = arg[1]
			prefs.gear_subcategory = arg[2]
			link = list("preference" = "gear")
			if(arg[4] == "on" || arg[4] == "off")
				link["toggle_gear_path"] = html_encode(arg[3])
				link["toggle_gear"] = (arg[4] == "on") ? "1" : "0"
			else
				link[arg[4]] = "1"
				link["loadout_gear_name"] = html_encode(arg[3])
		else
			return FALSE
	INVOKE_ASYNC(prefs, TYPE_PROC_REF(/datum/preferences, process_link), terminal.owner.mob, link)
	return TRUE

/datum/f13_window/page/setup/Destroy()
	if(page == "special" && istype(terminal?.owner))
		terminal.owner.prefs?.EnforceQuirkLimits()
	return ..()

/// How the pages of character setup look. The colours are the theme's, which the terminal page fills in.
/proc/f13_setup_style()
	var/static/style = {"
		table { border-spacing: 0; width: 100% !important; } td { vertical-align: top; padding: 0; }
		body.main table, body.main tbody { display: block; } body.main tr { display: flex; flex-wrap: wrap; gap: 4px 22px; } body.main td { display: block; flex: 1 1 210px; min-width: 0; width: auto !important; height: auto !important; }
		center, div { text-align: left; } h1, h2, h3 { margin: 9px 0 3px; font-size: 1em; font-weight: normal; letter-spacing: .5px; color: var(--dim); border-bottom: 1px solid var(--line); text-transform: uppercase; }
		h3 { border: none; margin: 6px 0 1px; } hr { border: none; border-top: 1px solid var(--line); margin: 6px 0; } b { font-weight: normal; color: var(--dim); } center > b { color: var(--lit); }
		a { display: inline-block !important; width: auto !important; box-sizing: border-box; margin: 1px 4px 1px 0; padding: 0 7px; color: var(--fg); background: none; text-decoration: none; border: 1px solid var(--line); cursor: pointer; white-space: normal !important; }
		a:hover { background: var(--veil); color: var(--bright); } a b { color: inherit; } a.linkOn, .linkOn { color: var(--lit); border-color: var(--lit); background: var(--veil); }
		.linkOff, a.linkOff { color: var(--dim); } span.linkOff { display: block; } .notice { color: var(--warn); } font\[color=red], font\[color^='#ff6'] { color: var(--bad); } font b { color: inherit; } img { max-width: 100%; }
		.perk-section { margin: 9px 0 4px; letter-spacing: .5px; color: var(--dim); border-bottom: 1px solid var(--line); } .perk-selected { margin: 8px 0; padding: 0 9px 6px; border: 1px solid var(--line); background: var(--veil); }
		.perk-row, .perk-card { padding: 4px 0 5px; border-bottom: 1px solid var(--line); } .perk-row:last-child, .perk-card:last-child { border: none; }
		.perk-card tr { display: flex; flex-wrap: wrap; gap: 0 14px; } .perk-card td { display: block; width: auto; text-align: left; } .perk-card td:first-child { flex: 0 0 76px; } .perk-card td:nth-child(2) { flex: 1 1 200px; min-width: 0; } .perk-card td:last-child { flex: 0 1 200px; }
		.perk-name { color: var(--bright) !important; } .perk-desc { color: var(--fg); } .perk-small { color: var(--dim); font-size: .9em; } .perk-lock { color: var(--warn); font-size: .9em; } .perk-pips { color: var(--lit); letter-spacing: 2px; } .perk-pips .perk-small { letter-spacing: 0; }
	"}
	return style

#endif
