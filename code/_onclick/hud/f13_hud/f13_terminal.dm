// The right-hand side of the F13 HUD: the chat, and the terminal that replaces the stat panel. Both are pages anchored to their
// monitor art. What they send and receive is here, what is on the terminal is in f13_pages.dm, and how the window is shared out
// is in f13_layout.dm.
#ifdef F13_HUD_V13

/// How many chat lines are held while the chat page loads
#define F13_CHAT_BACKLOG 200

/// How often the terminal is brought up to date
#define F13_UPDATE_INTERVAL (1 SECONDS)

/// How long after running a verb the terminal looks at what it did
#define F13_SETTLE (0.3 SECONDS)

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
	/// key -> list(action, arg, the small window it is in) for everything clickable on the terminal
	var/list/keys = list()
	var/terminal_ready = FALSE
	var/say_ready = FALSE
	/// What a right click opens, once its page has loaded
	var/datum/f13_menu/menu
	var/menu_ready = FALSE
	/// The channel and text to open the line to type in with once its page has loaded
	var/list/say_waiting
	var/last_state
	/// Whether the chat page was last told it is put away
	var/last_shut
	/// The start of a message too long to arrive in one piece
	var/typed = ""
	var/next_update = 0

	/// The cards of the state being put together, the last of them, and which of them are open by id
	var/list/cards
	var/list/card
	var/list/opened
	/// What the player can do and the notes for it, kept until the stamp changes or the time runs out. See available().
	var/list/actions
	var/list/hints
	var/actions_stamp
	var/actions_until = 0
	/// What is being searched for, in lower case
	var/query = ""
	/// Paths of the starred actions as text, and the cards folded or unfolded by id. Saved in preferences.
	var/list/stars
	var/list/folds
	/// What the last preset changed, to put it back
	var/list/undo

	var/static/list/tab_names = list("STAT", "DATA", "ACTIONS", "TILE", "PARTY", "CHAR", "ADMIN", "SET")
	/// The tabs with a search field
	var/static/list/searched = list("ACTIONS", "ADMIN", "SET")

/datum/f13_terminal/New(client/C)
	owner = C
	menu = new(src)
	attach()

/datum/f13_terminal/Destroy()
	QDEL_NULL(menu)
	clear_stage()
	if(owner)
		owner.screen -= grips
		owner.images -= title
		owner.f13_terminal = null
	QDEL_LIST(grips)
	QDEL_LIST(windows)
	windows = list()
	title = null
	title_from = null
	keys = null
	owner = null
	return ..()

// ---------------------------------------------------------------- sending

/datum/f13_terminal/proc/update()
	if(world.time < next_update)
		return
	next_update = world.time + F13_UPDATE_INTERVAL
	if(isnewplayer(owner.mob) ? (!in_lobby || title_from != owner.mob.loc || (title && !(title in owner.images))) : (in_lobby || !(grips[3] in owner.screen))) // some mobs clear the screen on their own
		layout()
	send_lobby()
	refresh_channels()
	menu.check()
	if(is_side_open() && !(hidden & F13_PANEL_TERMINAL)) // else nobody is looking
		send()

/// The channels this player's chat bar offers, as lists of an id and a label. say_in() has what they do.
/datum/f13_terminal/proc/type_channels()
	. = list(list("say", "SAY"), list("whisper", "WHISPER"), list("me", "EMOTE"), list("looc", "LOOC"), list("ooc", "OOC"))
	if(check_rights_for(owner, R_ADMIN | R_SPAWN)) // what /client/proc/is_staff() looks for
		. += list(list("schat", "STAFF"))
	if(check_rights_for(owner, R_ADMIN))
		. += list(list("asay", "ADMIN"))
	if(owner.is_mentor())
		. += list(list("msay", "MENTOR"))
	if(owner.holder)
		. += list(list("dsay", "DEAD"))
	. += list(list("cmd", "CMD")) // runs what is typed as a command, which the page does by itself

/// Tells the pages when there are other channels to talk in than they know of, like after going on or off duty
/datum/f13_terminal/proc/refresh_channels()
	if(!say_ready || !owner.f13_chat_ready) // both are loaded with the channels there are by then
		return
	var/list/channels = type_channels()
	var/json = json_encode(channels)
	if(json == json_encode(page_channels))
		return
	page_channels = channels
	owner << output(url_encode(json), "outputwindow.f13_page:f13channels")
	owner << output(url_encode(json), "mapwindow.f13_say:f13channels")

/proc/f13_has_channel(list/channels, name)
	for(var/list/channel as anything in channels)
		if(channel[1] == name)
			return TRUE
	return FALSE

/// Opens the line to type in over the map. Any name that isn't a channel keeps the one they used last.
/// Returns FALSE if it is one they got after the page was loaded, which would end up in that last one.
/// * text - something to start from
/datum/f13_terminal/proc/type_in(channel, text = "")
	. = TRUE
	if(length(page_channels) && !f13_has_channel(page_channels, channel) && f13_has_channel(type_channels(), channel))
		return FALSE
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
		if("schat")
			if(owner.holder)
				owner.cmd_staff_say(text)
		if("msay")
			owner.cmd_mentor_say(text)

/// Runs a verb by name. One that wants an argument makes BYOND put it in the input, so the player goes on typing from there.
/datum/f13_terminal/proc/run_verb(name)
	set waitfor = FALSE
	if(f13_has_channel(type_channels(), lowertext(name)) && type_in(lowertext(name))) // some of these would open a window to type in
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
	var/made = "[inner ? "[REF(inner)]|" : ""][action]|[islist(arg) ? list2params(arg) : arg]"
	keys[made] = list(action, arg, inner)
	return made

/// What is being looked at: a tab, or a page of a window
/datum/f13_terminal/proc/view_id()
	return front ? "[REF(front)] [front.at]" : tab

/// What the terminal page should be showing
/datum/f13_terminal/proc/state()
	if(!stars)
		load_saved()
	if(tab == "ADMIN" && !is_staff())
		tab = "STAT"
	for(var/datum/f13_window/window as anything in windows)
		if(!window.usable())
			qdel(window)
	keys = list()
	cards = list()
	opened = list()
	var/list/tabs = list()
	for(var/name in tab_names)
		if(name != "ADMIN" || is_staff())
			tabs += list(list("name" = name, "key" = bind("tab", name), "on" = (name == tab && !front), "hot" = (name == "ADMIN" && owner.holder && f13_tickets_waiting() > 0)))
	. = list("tabs" = tabs, "ping" = round(owner.avgping, 5), "closed" = !!(hidden & F13_PANEL_TERMINAL), "view" = view_id())
	var/list/strip = list()
	for(var/datum/f13_window/window as anything in windows)
		if(!window.small)
			strip += list(list("name" = uppertext(f13_plain(window.title)), "key" = bind("front", REF(window)), "closekey" = bind("close", REF(window)), "on" = (window == front)))
	if(length(strip))
		.["windows"] = strip
	if(front)
		front.build()
		.["find"] = front.search
		if(front.typed_in)
			.["type"] = TRUE
		var/datum/f13_window/shown = character_window()
		if(shown)
			.["preview"] = TRUE
			card("worn")
			card["side"] = TRUE // the page puts it below the character
			shown.build_worn()
			if(!length(card["rows"]))
				cards.len--
	else
		.["find"] = (tab in searched) ? "Search everything you can do" : null
		if(length(query) && (tab in searched))
			put_found()
		else
			put_page()
	for(var/datum/f13_window/window as anything in windows)
		if(window.small && is_unfolded(window))
			unfold(window)
			.["cancel"] = "[REF(window)]|cancel|" // for the escape key
			keys[.["cancel"]] = list("cancel", null, window)
	.["cards"] = cards

/datum/f13_terminal/proc/send()
	if(owner?.f13_chat_ready)
		var/shut = (hidden & F13_PANEL_CHAT) ? "1" : "0"
		if(shut != last_shut)
			last_shut = shut
			owner << output(shut, "outputwindow.f13_page:f13shut")
	if(!terminal_ready || !owner?.mob || world.time < hold_until)
		return
	var/json = json_encode(state())
	pose()
	if(json == last_state)
		return
	last_state = json
	owner << output(url_encode(json), "f13_termwindow.f13_terminal:f13state")

/datum/f13_terminal/proc/show(new_tab)
	if(!(new_tab in tab_names))
		return
	tab = new_tab
	front = null
	query = ""
	fit_front()
	revealed = 0 // they are using it now
	if(hidden & F13_PANEL_TERMINAL) // picking a tab opens it again
		toggle_panel(F13_PANEL_TERMINAL)
	owner.stat_tab = (tab == "STAT") ? "Status" : tab
	send()

// ---------------------------------------------------------------- actions

/// Goes to the card with the vote
/datum/f13_terminal/proc/show_vote()
	if(!is_side_open())
		toggle_panel(F13_PANEL_SIDE)
	show("ACTIONS")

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
			if(href_list["page"] == "menu")
				menu_ready = TRUE
				set_right_click(TRUE)
				return
			if(href_list["page"] == "lobby")
				lobby_ready = TRUE
				last_lobby = null
				enter_lobby()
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
				portrait = null
				stocked = FALSE
				for(var/datum/f13_window/window as anything in windows)
					window.page_loaded()
				enter_lobby() // what belongs there couldn't be shown before this
				set_page_scale(text2num(href_list["scale"]))
			send()
		if("do")
			written = copytext(written + href_list["text"], 1, F13_MAX_WRITTEN)
			if(href_list["more"])
				return
			var/text = written
			written = ""
			agreed_until = href_list["sure"] ? world.time + 3 SECONDS : 0
			var/key = href_list["key"]
			var/list/entry = keys[key]
			if(!entry)
				return
			var/datum/f13_window/within = entry[3]
			if(!within && !length(text) && fold_up(key))
				return
			clicked = within ? within.anchor : key // what it asks goes below the same line
			clicked_card = within ? within.anchor_card : href_list["card"]
			clicked_at = world.time
			act(entry[1], entry[2], f13_click_params(href_list), text, within)
		if("find")
			query = lowertext(trim(copytext_char(href_list["text"], 1, 60)))
			send()
		if("lobby")
			press_lobby(href_list["do"])
		if("menu")
			if(href_list["key"])
				menu.use(href_list["key"], !!href_list["sure"])
			else
				menu.close(TRUE)
		if("invitation")
			act("invitation", list(href_list["id"], href_list["answer"]))
		if("panel")
			revealed = 0
			toggle_panel(text2num(href_list["panel"]))
		if("arrived")
			left_map()
		if("preview")
			place_character(href_list)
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

/// Does what was clicked
/// * params - how it was clicked, as if on the map
/// * text - what was typed, for a line that is a field
/// * within - the small window it is in, if any
/datum/f13_terminal/proc/act(action, arg, params, text, datum/f13_window/within)
	var/mob/M = owner.mob
	if(within)
		if(QDELETED(within))
			return
		if(within.act(action, arg, params, text))
			send()
			return
		if(action == "sift")
			within.query = lowertext(trim(copytext_char(text, 1, 60)))
			send()
			return
		if(action == "cancel")
			close_window(within)
			return
	else
		var/datum/f13_window/posing = character_window()
		if(posing?.change_outfit(action, arg) || front?.act(action, arg, params, text))
			send()
			return
	switch(action)
		if("tab")
			show(arg)
			return
		if("front")
			var/datum/f13_window/window = locate(arg) in windows
			if(window)
				open_window(window, window.at)
			return
		if("close")
			close_window(locate(arg) in windows)
			return
		if("window") // a list of its id and the page of it to open
			f13_open(owner, arg[1], length(arg) > 1 ? arg[2] : null)
			return
		if("fold")
			folds[arg] = !opened[arg]
			save()
		if("star")
			if(arg in stars)
				stars -= arg
			else if(length(stars) < F13_MAX_STARS)
				stars += arg
			save()
		if("verb")
			// BYOND asks for what these need with a pop-up of its own
			var/static/list/asked_here = list(
				/client/verb/adminhelp = "help",
				/client/verb/mentorhelp = "help",
				/mob/verb/pray = "pray",
				/mob/verb/pointed = "nearby/point",
				/mob/living/verb/give = "nearby/give",
			)
			var/datum/f13_action/chosen = find_action(arg)
			if(!chosen)
				return
			if(chosen.path == /mob/living/verb/give)
				var/list/near = f13_giveable(M)
				if(length(near) == 1) // no need to ask who
					var/mob/living/giver = M
					INVOKE_ASYNC(giver, TYPE_PROC_REF(/mob/living, do_give), near[1])
					return
			if(f13_verb_needs()[chosen.path])
				run_asking(chosen)
			else if(!asked_here[chosen.path] || !f13_open(owner, asked_here[chosen.path]))
				run_verb(chosen.name)
			last_state = null // the page shows what it expects to happen, so it needs to hear when that didn't
			actions_until = 0
			addtimer(CALLBACK(src, PROC_REF(send)), F13_SETTLE, TIMER_UNIQUE | TIMER_OVERRIDE)
			return
		if("gear")
			for(var/list/entry as anything in gear_actions())
				var/obj/item/thing = entry[1]
				if(REF(thing) == arg[1] && "[entry[2]]" == arg[2] && !M.incapacitated())
					INVOKE_ASYNC(thing, entry[2])
					break
		if("darkness")
			if(isobserver(M))
				M.lighting_alpha = arg
				M.update_sight()
		if("range")
			var/as_staff = (/client/proc/toggle_view_range in owner.verbs)
			if(isobserver(M) || as_staff)
				owner.change_view(arg || CONFIG_GET(string/default_view))
			if(as_staff && !isobserver(M))
				log_admin("[key_name(owner)] changed their view range to [owner.view].")
		if("status")
			M?.set_status_message(text)
		if("note")
			var/note = f13_note(text)
			if(length(note) && M?.mind)
				var/before = M.mind.memory
				M.mind.store_memory(note)
				if(M.mind.memory == before)
					to_chat(M, span_warning("Your notes are full."))
		if("open_note")
			for(var/line in splittext("[M?.mind?.memory]", regex("<br>", "i")))
				if(md5(line) == arg)
					var/datum/f13_window/note/window = new
					window.line = line
					open_window(window)
					break
		if("vote")
			SSvote.submit_vote(arg)
		if("invitation")
			M?.answer_invitation(arg[1], arg[2] == "yes")
		if("preset")
			use_preset(arg)
			last_state = null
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
		if("duty")
			if(owner.holder)
				owner.deadmin()
			else if(is_staff())
				owner.readmin()
			refresh_channels()
			actions_until = 0
			last_state = null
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
#undef F13_SETTLE

#endif
