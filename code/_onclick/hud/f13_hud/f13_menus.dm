// The windows that took the place of what verbs used to pop up. How windows work is in f13_windows.dm. A verb opens the one that is
// named after it with f13_open(), and only does it the old way if that can't be shown.
#ifdef F13_HUD_V13

// ---------------------------------------------------------------- gangs, tribes and factions

/datum/f13_window/gang
	title = "GANG"
	small = TRUE

/datum/f13_window/gang/usable()
	var/mob/living/M = terminal.owner.mob
	return istype(M) && (M.gang || (/mob/living/proc/creategang in M.verbs) || (/mob/living/proc/create_tribe in M.verbs))

/datum/f13_window/gang/build()
	var/mob/living/M = terminal.owner.mob
	var/datum/gang/G = M.gang
	if(!istype(G))
		title = "GROUP"
		for(var/list/kind in list(list("gang", /mob/living/proc/creategang), list("tribe", /mob/living/proc/create_tribe)))
			if(kind[2] in M.verbs)
				card("found/[kind[1]]", "START A [uppertext(kind[1])]")
				field("Name", "found", kind[1], limit = 29, button = "START")
		return
	title = G.kind
	var/leads = (G.leader == M)
	var/list/near = M.gang_targets()
	card("members", uppertext(html_decode(G.name)), length(G.members))
	for(var/mob/living/L in G.members)
		var/list/item = f13_item(L.real_name, right = (L.stat == DEAD) ? "dead" : (L == M ? "you" : (L.client ? null : "away")))
		if(G.leader == L)
			item["text"] = "[L.real_name], leader"
		if(leads && (L in near))
			var/list/chips = list(asking("KICK", "Kick [L.real_name]?", "kick", REF(L)))
			if(!L.stat && L.client)
				chips.Insert(1, list(asking("LEAD", "Make [L.real_name] the leader?", "lead", REF(L))))
			item["chips"] = chips
		put(item)
	if(!leads && G.needs_leader())
		put(asking("Take the lead", "Lead the [G.name]?", "claim"))
	put(asking("Leave the [G.kind]", "Leave the [G.name]?", "leave", color = F13_BADC))
	if(!leads)
		return
	card("invite", "INVITE SOMEONE NEAR")
	var/list/others = M.gang_targets(TRUE)
	for(var/mob/other as anything in others)
		put(f13_item(other.name, "invite", REF(other), right = LAZYACCESS(other.invitations, "gang") ? "asked" : null))
	if(!length(others))
		put(f13_item("Nobody in view can join.", color = F13_DIM))
	card("rules", "FOR NEW MEMBERS")
	field("What they read when they join", "welcome", value = html_decode(G.welcome_text), limit = 300, button = "SAVE", area = TRUE)
	if(!G.round_start)
		card("color", "COLOR", open = FALSE)
		var/list/item = f13_item("", "color")
		item["swatches"] = G.color
		put(item)

/datum/f13_window/gang/act(action, arg, params, text)
	var/mob/living/M = terminal.owner.mob
	switch(action)
		if("found")
			M.found_gang(text, arg == "tribe" ? /datum/gang/tribe : /datum/gang)
		if("kick")
			M.kick_from_gang(locate(arg) in M.gang_targets())
		if("lead")
			M.hand_over_gang(locate(arg) in M.gang_targets())
		if("claim")
			M.claim_gang()
		if("leave")
			M.quit_gang()
		if("invite")
			M.invite_to_gang(locate(arg) in M.gang_targets(TRUE))
		if("welcome")
			M.set_gang_welcome(text)
		if("color")
			if(f13_color(text))
				M.set_gang_color(text)
		else
			return FALSE
	return TRUE

/datum/f13_window/faction
	title = "FACTION"
	small = TRUE

/datum/f13_window/faction/usable()
	return isliving(terminal.owner.mob)

/datum/f13_window/faction/build()
	var/mob/M = terminal.owner.mob
	var/datum/f13_faction/faction = M.social_faction && get_faction_datum(M.social_faction)
	var/datum/status/status = get_status_datum(M.status)
	card("faction", "YOU")
	put(f13_item("Faction", color = F13_DIM, right = faction ? faction.name : "none"))
	if(status && M.status != "none")
		put(f13_item("Standing", color = F13_DIM, right = status.name))
		if(status.desc)
			say(status.desc)
		put(asking("Leave", "Leave your faction?", "leave", color = F13_BADC))
	var/list/roles = M.get_can_invite_status()
	if(!length(roles))
		return
	card("invite", "INVITE SOMEONE NEAR")
	var/list/others = M.faction_targets()
	for(var/mob/other as anything in others)
		var/list/chips = list()
		for(var/role in roles)
			if(other.status != role)
				chips += list(f13_item(uppertext(role), "invite", list(REF(other), role)))
		buttons(other.name, chips, F13_TEXT)
	if(!length(others))
		put(f13_item("Nobody is in view.", color = F13_DIM))

/datum/f13_window/faction/act(action, arg, params, text)
	var/mob/M = terminal.owner.mob
	switch(action)
		if("leave")
			M.quit_faction()
		if("invite")
			M.invite_to_faction(locate(arg[1]) in M.faction_targets(), arg[2])
		else
			return FALSE
	return TRUE

// ---------------------------------------------------------------- who is here

/datum/f13_window/people
	title = "PLAYERS"
	/// Whether it was noted down that an admin looked
	var/logged = FALSE

/datum/f13_window/people/build()
	var/client/C = terminal.owner
	var/is_admin = check_rights_for(C, R_ADMIN)
	search = is_admin ? "Find a player" : null
	if(!length(terminal.query))
		card("census", "WASTELAND CENSUS", length(GLOB.clients))
		var/list/counts = wasteland_census()
		for(var/state in counts)
			put(f13_item(state, color = F13_DIM, right = "[counts[state]]"))
	card("admins", "ADMINS")
	var/list/here = list()
	for(var/client/other in GLOB.admins)
		if(check_rights_for(other, R_ADMIN) && (is_admin || (!other.is_afk() && !other.holder.fakekey)))
			here += list(staff_item(other, is_admin, "[other.holder.rank]"))
	for(var/list/item as anything in here)
		put(item)
	if(!length(here))
		put(f13_item("None right now.", color = F13_DIM))
	if(!is_admin)
		say("Admins also see what you ask them on Discord, so ask even if none are here.")
	card("mentors", "MENTORS")
	here = list()
	for(var/client/other in GLOB.mentors)
		if(is_admin || !other.holder?.fakekey)
			here += list(staff_item(other, is_admin))
	for(var/list/item as anything in here)
		put(item)
	if(!length(here))
		put(f13_item("None right now.", color = F13_DIM))
	if(check_rights_for(C, R_ADMIN | R_SPAWN))
		here = list()
		for(var/client/other in GLOB.staff)
			if(other.holder && !check_rights_for(other, R_ADMIN))
				here += list(staff_item(other, is_admin, "[other.holder.rank]"))
		if(length(here))
			card("staff", "EVENT STAFF")
			for(var/list/item as anything in here)
				put(item)
	if(!is_admin)
		return
	if(!logged)
		logged = TRUE
		log_admin("[key_name(C)] checked advanced who in-round")
	card("players", "PLAYERS", length(GLOB.clients))
	var/left = F13_MAX_LINES
	var/reveals = isobserver(C.mob) // the ones who are playing only get keys
	for(var/client/other as anything in sortKey(GLOB.clients.Copy()))
		var/about = reveals ? f13_plain(C.show_admin_info(other)) : ""
		if(!sought("[other.key] [about]") || left-- <= 0)
			continue
		var/list/item = f13_item(other.key, reveals ? "panel" : null, REF(other), right = "[round(other.avgping, 1)]ms")
		if(other.holder?.fakekey)
			item["text"] += ", as [other.holder.fakekey]"
		if(reveals)
			item["text"] += replacetext(about, " (?)", "")
		if(length(other.statusMessage))
			item["text"] += " - [other.statusMessage]"
		put(item)

/datum/f13_window/people/proc/staff_item(client/other, is_admin, rank)
	var/list/facts = list()
	if(rank)
		facts += rank
	if(is_admin)
		facts += isobserver(other.mob) ? "observing" : (isnewplayer(other.mob) ? "lobby" : "playing")
		if(other.is_afk())
			facts += "AFK"
	return f13_item("[other.key][is_admin && other.holder?.fakekey ? ", as [other.holder.fakekey]" : ""]", right = jointext(facts, ", "))

/datum/f13_window/people/act(action, arg, params, text)
	if(action != "panel")
		return FALSE
	var/client/C = terminal.owner
	var/client/other = locate(arg) in GLOB.clients
	if(C.holder && isobserver(C.mob) && other)
		C.holder.show_player_panel(other.mob)
	return TRUE

// ---------------------------------------------------------------- ghosts

/datum/f13_window/find_it
	title = "GO TO"
	search = "Find someone or somewhere"
	typed_in = TRUE

/datum/f13_window/find_it/usable()
	return isobserver(terminal.owner.mob)

/datum/f13_window/find_it/build()
	var/static/list/kinds = list("antagonists" = "ANTAGONISTS", "alive" = "PLAYERS", "npcs" = "CREATURES", "dead" = "DEAD", "ghosts" = "GHOSTS", "misc" = "THINGS")
	var/mob/dead/observer/O = terminal.owner.mob
	var/searching = length(terminal.query)
	var/left = F13_MAX_LINES
	if(searching)
		card("found")
	else if(at == "places")
		left = put_places(left)
	if(!O.orbit_menu)
		O.orbit_menu = new(O)
	var/list/data = O.orbit_menu.ui_data(O)
	for(var/kind in kinds)
		var/list/entries = data[kind]
		if(!length(entries) || (!searching && !card("goto/[kind]", kinds[kind], length(entries), at != "places" && kind != "npcs" && kind != "misc")))
			continue
		for(var/list/entry as anything in entries)
			if(!sought(entry["name"]))
				continue
			if(left-- <= 0)
				break
			var/is_mob = kind != "misc"
			var/list/ways = list("orbit" = "ORBIT", "jump" = "JUMP")
			if(is_mob)
				ways["watch"] = "WATCH"
			var/way = (at in ways) ? at : "orbit"
			var/list/item = f13_item(entry["name"], way, entry["ref"], right = entry["antag"] || (entry["orbiters"] ? "[entry["orbiters"]] watching" : null))
			var/list/chips = list()
			for(var/other in ways - way)
				chips += list(f13_item(ways[other], other, entry["ref"]))
			item["chips"] = chips
			put(item)
	if(at != "places" || searching)
		left = put_places(left)
	if(searching && left == F13_MAX_LINES)
		put(f13_item("Nothing found.", color = F13_DIM))

/datum/f13_window/find_it/proc/put_places(left)
	if(!length(terminal.query) && !card("goto/places", "PLACES", open = (at == "places")))
		return left
	for(var/area/A as anything in GLOB.sortedAreas)
		if(A.hidden || !sought(A.name))
			continue
		if(left-- <= 0)
			break
		put(f13_item(A.name, "area", A, right = length(terminal.query) ? "place" : null))
	return left

/datum/f13_window/find_it/act(action, arg, params, text)
	var/mob/dead/observer/O = terminal.owner.mob
	if(action == "area")
		O.jump_to_area(arg)
		return TRUE
	if(!(action in list("orbit", "jump", "watch")))
		return FALSE
	var/atom/movable/target = (locate(arg) in GLOB.mob_list) || (locate(arg) in GLOB.poi_list)
	if(!target)
		return TRUE
	switch(action)
		if("orbit")
			O.ManualFollow(target)
		if("jump")
			O.jump_to(target)
		if("watch")
			O.watch_mob(target)
	return TRUE

/datum/f13_window/spawners
	title = "GHOST ROLES"
	/// The one whose details are shown
	var/shown

/datum/f13_window/spawners/usable()
	return isobserver(terminal.owner.mob)

/datum/f13_window/spawners/build()
	var/mob/dead/observer/O = terminal.owner.mob
	if(!O.spawners_menu)
		O.spawners_menu = new(O)
	var/list/spawners = O.spawners_menu.ui_data(O)["spawners"]
	search = (length(spawners) > 12) ? "Find a role" : null
	card("roles")
	var/left = F13_MAX_LINES
	for(var/list/spawner as anything in spawners)
		var/name = spawner["name"]
		if(!sought("[name] [spawner["short_desc"]]") || left-- <= 0)
			continue
		var/list/item = f13_item(name, "about", name, right = "[spawner["amount_left"]] left")
		item["on"] = (shown == name)
		item["chips"] = list(f13_item("LOOK", "look", name), f13_item("PLAY", "play", name))
		put(item)
		if(shown == name)
			for(var/fact in list("short_desc", "flavor_text", "important_info"))
				if(length(spawner[fact]))
					say(spawner[fact], (fact == "important_info") ? F13_AMBER : F13_DIM)
	if(left == F13_MAX_LINES)
		put(f13_item("Nothing to play right now.", color = F13_DIM))

/datum/f13_window/spawners/act(action, arg, params, text)
	var/mob/dead/observer/O = terminal.owner.mob
	switch(action)
		if("about")
			shown = (shown == arg) ? null : arg
		if("look")
			O.look_at_spawner(arg)
		if("play")
			INVOKE_ASYNC(O, TYPE_PROC_REF(/mob/dead/observer, use_spawner), arg)
		else
			return FALSE
	return TRUE

/datum/f13_window/alerts
	title = "ROLE ALERTS"
	small = TRUE

/datum/f13_window/alerts/build()
	card("alerts")
	var/list/chips = list()
	for(var/kind in GLOB.poll_ignore_desc)
		var/list/chip = f13_item(GLOB.poll_ignore_desc[kind], "alert", kind)
		chip["sw"] = !(terminal.owner.ckey in GLOB.poll_ignore[kind])
		chips += list(chip)
	buttons("", chips)

/datum/f13_window/alerts/act(action, arg, params, text)
	if(action != "alert")
		return FALSE
	if(islist(GLOB.poll_ignore[arg]))
		GLOB.poll_ignore[arg] ^= list(terminal.owner.ckey)
	return TRUE

/datum/f13_window/ghostlook
	title = "GHOSTS"
	small = TRUE

/datum/f13_window/ghostlook/build()
	var/client/C = terminal.owner
	var/datum/preferences/prefs = C.prefs
	card("mine", "YOUR GHOST")
	put_choices("Detail", "accs", list("Full" = GHOST_ACCS_FULL, "Directions" = GHOST_ACCS_DIR, "Plain" = GHOST_ACCS_NONE), prefs.ghost_accs)
	if(C.is_content_unlocked())
		put_choices("Orbit", "orbit", GLOB.ghost_orbits, prefs.ghost_orbit)
		put_choices("Form", "form", GLOB.ghost_forms, prefs.ghost_form)
	card("others", "OTHER GHOSTS")
	put_choices("Shown as", "others", list("They want" = GHOST_OTHERS_THEIR_SETTING, "Plain" = GHOST_OTHERS_DEFAULT_SPRITE, "White" = GHOST_OTHERS_SIMPLE), prefs.ghost_others)

/datum/f13_window/ghostlook/proc/put_choices(text, action, list/choices, picked)
	var/list/chips = list()
	for(var/choice in choices)
		var/value = isnull(choices[choice]) ? choice : choices[choice]
		var/list/chip = f13_item(replacetext("[choice]", "_", " "), action, value)
		chip["on"] = (value == picked)
		chips += list(chip)
	buttons(text, chips)

/datum/f13_window/ghostlook/act(action, arg, params, text)
	var/client/C = terminal.owner
	switch(action)
		if("accs")
			C.set_ghost_accs(arg)
		if("others")
			C.set_ghost_others(arg)
		if("orbit")
			C.set_ghost_orbit(arg)
		if("form")
			C.set_ghost_form(arg)
		else
			return FALSE
	return TRUE

// ---------------------------------------------------------------- your character

/datum/f13_window/languages
	title = "LANGUAGES"
	small = TRUE

/datum/f13_window/languages/build()
	var/mob/M = terminal.owner.mob
	var/datum/language_holder/H = M.get_language_holder()
	var/teaches = can_teach()
	search = teaches ? "Find a language" : null
	var/list/known = list()
	var/list/unknown = list()
	for(var/datum/language/language as anything in GLOB.all_languages)
		if(!sought(initial(language.name)))
			continue
		var/speaks = H.has_language(language, TRUE)
		var/understands = H.has_language(language)
		var/can_speak = M.can_speak_language(language)
		var/is_known = speaks || understands
		var/list/item = f13_item(initial(language.name), (is_known && can_speak) ? "speak" : null, language, (is_known || teaches) ? F13_TEXT : F13_DIM)
		if(is_known && !teaches)
			item["text"] += can_speak ? " ,[initial(language.key)]" : " (only understood)"
		if(is_known)
			item["right"] = can_speak ? ",[initial(language.key)]" : "can't speak it"
			item["on"] = (H.selected_language == language)
		if(initial(language.desc))
			item["desc"] = initial(language.desc)
		if(teaches)
			var/list/speak = f13_item("SPEAK", "teach", list(language, TRUE, !speaks))
			speak["on"] = !!speaks
			var/list/understand = f13_item("UNDERSTAND", "teach", list(language, FALSE, !understands))
			understand["on"] = !!understands
			item["chips"] = list(speak, understand)
		if(is_known)
			known += list(item)
		else
			unknown += list(item)
	card("known", "YOU KNOW", length(known))
	if(!teaches)
		buttons("", known)
		return
	var/list/all = f13_item("Speak everything you understand", "everything")
	all["sw"] = !!H.omnitongue
	put(all)
	for(var/list/item as anything in known)
		put(item)
	if(length(unknown) && length(query) && card("unknown", "OTHERS", length(unknown)))
		for(var/list/item as anything in unknown)
			put(item)

/datum/f13_window/languages/proc/can_teach()
	return check_rights_for(terminal.owner, R_ADMIN) || isobserver(terminal.owner.mob)

/datum/f13_window/languages/act(action, arg, params, text)
	var/mob/M = terminal.owner.mob
	var/datum/language_holder/H = M.get_language_holder()
	var/is_admin = check_rights_for(terminal.owner, R_ADMIN)
	switch(action)
		if("speak")
			if(M.can_speak_language(arg))
				H.selected_language = arg
		if("teach")
			if(!can_teach())
				return TRUE
			var/datum/language/language = arg[1]
			if(arg[3])
				H.grant_language(language, !arg[2], arg[2])
			else
				H.remove_language(language, !arg[2], arg[2])
			if(is_admin)
				var/done = "[arg[3] ? "granted" : "removed"] [arg[2] ? "speaking" : "understanding"] [initial(language.name)] [arg[3] ? "to" : "from"]"
				message_admins("[key_name_admin(M)] [done] [key_name_admin(M)].")
				log_admin("[key_name(M)] [done] [key_name(M)].")
		if("everything")
			if(!can_teach())
				return TRUE
			H.omnitongue = !H.omnitongue
			if(is_admin)
				var/done = "[H.omnitongue ? "enabled" : "disabled"] the ability to speak all languages (that they know) of"
				message_admins("[key_name_admin(M)] [done] [key_name_admin(M)].")
				log_admin("[key_name(M)] [done] [key_name(M)].")
		else
			return FALSE
	return TRUE

/datum/f13_window/flavor
	title = "DESCRIPTION"
	small = TRUE

/datum/f13_window/flavor/usable()
	return length(GLOB.mobs_with_editable_flavor_text[terminal.owner.mob])

/datum/f13_window/flavor/build()
	var/mob/M = terminal.owner.mob
	for(var/datum/element/flavor_text/F as anything in GLOB.mobs_with_editable_flavor_text[M])
		var/written = html_decode(F.texts_by_atom[M])
		card("flavor/[F.flavor_name]", uppertext(F.flavor_name), "[length_char(written)] / [F.max_len]")
		if(F.addendum)
			say(F.addendum)
		field("What others see when they examine you", "write", F, written, F.max_len - 1, "SAVE", TRUE)

/datum/f13_window/flavor/act(action, arg, params, text)
	if(action != "write")
		return FALSE
	var/datum/element/flavor_text/F = arg
	F.apply_flavor(terminal.owner.mob, text)
	return TRUE

/datum/f13_window/nearby
	title = "NEAR YOU"
	small = TRUE

/datum/f13_window/nearby/usable()
	return terminal.owner.mob

/// Everything the mob can do this to
/datum/f13_window/nearby/proc/targets(mob/M)
	return list()

/datum/f13_window/nearby/proc/do_to(mob/M, atom/target)
	return

/datum/f13_window/nearby/build()
	var/mob/M = terminal.owner.mob
	var/static/list/ways = list("[NORTH]" = "N", "[SOUTH]" = "S", "[EAST]" = "E", "[WEST]" = "W", "[NORTHEAST]" = "NE", "[NORTHWEST]" = "NW", "[SOUTHEAST]" = "SE", "[SOUTHWEST]" = "SW")
	card("nearby")
	var/list/chips = list()
	for(var/atom/A as anything in targets(M))
		if(length(chips) < F13_MAX_LINES && sought(A.name))
			chips += list(f13_item("[A.name] [ways["[get_dir(M, A)]"]]", "target", REF(A)))
	if(length(chips))
		buttons("", chips)
	else
		put(f13_item("Nothing here.", color = F13_DIM))

/datum/f13_window/nearby/act(action, arg, params, text)
	if(action != "target")
		return FALSE
	var/mob/M = terminal.owner.mob
	var/atom/target = locate(arg) in targets(M)
	if(target)
		INVOKE_ASYNC(src, PROC_REF(do_to), M, target)
		qdel(src)
	return TRUE

/datum/f13_window/nearby/point
	title = "POINT AT"
	search = "Find something in view"

/datum/f13_window/nearby/point/targets(mob/M)
	. = list()
	var/list/things = list()
	for(var/atom/movable/A in M.fov_view())
		if(A == M || A.mouse_opacity == MOUSE_OPACITY_TRANSPARENT || A.invisibility > M.see_invisible || istype(A, /obj/effect/temp_visual))
			continue
		if(ismob(A))
			. += A
		else if(isobj(A) && !iseffect(A)) // the nearest of each name is enough, or plants fill the list
			var/atom/same = things[A.name]
			if(!same || get_dist(M, A) < get_dist(M, same))
				things[A.name] = A
	for(var/name in things)
		. += things[name]

/datum/f13_window/nearby/point/do_to(mob/M, atom/target)
	M.pointed(target)

/datum/f13_window/nearby/give
	title = "GIVE"

/datum/f13_window/nearby/give/usable()
	return isliving(terminal.owner.mob)

/datum/f13_window/nearby/give/targets(mob/M)
	return f13_giveable(M)

/// Who is close enough to hand something to
/proc/f13_giveable(mob/M)
	. = list()
	for(var/mob/living/L in view(1, M))
		if(L != M && L.can_hold_items())
			. += L

/datum/f13_window/nearby/give/do_to(mob/living/M, atom/target)
	M.do_give(target)

// ---------------------------------------------------------------- talking to people

/datum/f13_window/help
	title = "HELP"
	small = TRUE

/datum/f13_window/help/build()
	var/client/C = terminal.owner
	var/datum/admin_help/ticket = C.current_ticket
	var/here = 0
	for(var/client/other in GLOB.admins)
		if(check_rights_for(other, R_ADMIN) && !other.is_afk() && !other.holder?.fakekey)
			here++
	card("admins", "ASK AN ADMIN", here ? "[here] here" : null)
	if(ticket)
		var/list/item = f13_item(ticket.name, color = F13_AMBER)
		item["note"] = TRUE
		put(item)
		put(f13_item("Ticket #[ticket.id]", color = F13_DIM, right = ticket.answered ? "answered" : (ticket.waiting ? "waiting for an admin" : "an admin is on it")))
		field("Add to this ticket", "admin", TRUE, limit = MAX_MESSAGE_LEN, button = "SEND", area = TRUE)
		field("Something else, which closes this one", "admin", FALSE, limit = MAX_MESSAGE_LEN, button = "SEND", area = TRUE)
	else
		field("Rule breaks, bugs and anything stuck", "admin", FALSE, limit = MAX_MESSAGE_LEN, button = "SEND", area = TRUE)
	here = 0
	for(var/client/other in GLOB.mentors)
		if(!other.is_afk() && !other.holder?.fakekey)
			here++
	card("mentors", "ASK A MENTOR", here ? "[here] here" : null)
	if(/client/verb/mentorhelp in C.verbs)
		field("How something in the game works", "mentor", limit = MAX_MESSAGE_LEN, button = "SEND", area = TRUE)
	else
		put(f13_item("You asked a moment ago.", color = F13_DIM))

/datum/f13_window/help/act(action, arg, params, text)
	if(!length(trim(text)))
		return (action == "admin" || action == "mentor")
	var/client/C = terminal.owner
	switch(action)
		if("admin")
			C.send_adminhelp(text, arg)
		if("mentor")
			if(/client/verb/mentorhelp in C.verbs)
				C.mentorhelp(text)
		else
			return FALSE
	return TRUE

/// One of their notes, to change or throw away
/datum/f13_window/note
	title = "NOTE"
	small = TRUE
	typed_in = TRUE
	/// The line in their memory
	var/line

/datum/f13_window/note/usable()
	var/datum/mind/mind = terminal.owner.mob?.mind
	return line && findtext(mind?.memory, line)

/datum/f13_window/note/build()
	card("note")
	var/list/item = f13_item("", "save")
	item["input"] = "Note"
	item["value"] = trim(f13_plain(line))
	item["max"] = 300
	item["area"] = TRUE
	item["button"] = "SAVE"
	item["focus"] = TRUE
	put(item)
	buttons("", list(f13_item("DELETE", "delete")))

/datum/f13_window/note/act(action, arg, params, text)
	if(action != "save" && action != "delete")
		return FALSE
	var/datum/mind/mind = terminal.owner.mob?.mind
	if(!mind?.change_note(line, (action == "save") ? f13_note(text) : ""))
		to_chat(terminal.owner, span_warning("Your notes are full."))
		return TRUE
	qdel(src)
	return TRUE

/// What they wrote, as one line that is safe to show
/proc/f13_note(text)
	return sanitize(copytext_char(trim(replacetext(text, "\n", " ")), 1, 300))

/datum/f13_window/pray
	title = "PRAY"
	small = TRUE

/datum/f13_window/pray/build()
	card("pray")
	var/list/item = f13_item("", "pray")
	item["input"] = "What do you pray for?"
	item["max"] = MAX_MESSAGE_LEN
	item["area"] = TRUE
	item["focus"] = TRUE
	item["button"] = "PRAY"
	put(item)

/datum/f13_window/pray/act(action, arg, params, text)
	if(action != "pray")
		return FALSE
	var/mob/M = terminal.owner.mob
	qdel(src)
	M.pray(text)
	return TRUE

/datum/f13_window/ignored
	title = "IGNORE"
	small = TRUE
	search = "Find a player"

/datum/f13_window/ignored/build()
	var/client/C = terminal.owner
	card("ignored")
	say("You don't see OOC messages from the marked ones.")
	var/list/chips = list()
	var/left = F13_MAX_LINES
	for(var/client/other as anything in sortKey(GLOB.clients.Copy()))
		if(other == C || !sought(other.GetOOCName()) || left-- <= 0)
			continue
		var/list/chip = f13_item(other.GetOOCName(), "ignore", REF(other))
		chip["sw"] = (other.key in C.prefs.ignoring)
		chips += list(chip)
	if(length(chips))
		buttons("", chips)
	else
		put(f13_item("Nobody else is here.", color = F13_DIM))

/datum/f13_window/ignored/act(action, arg, params, text)
	if(action != "ignore")
		return FALSE
	var/client/other = locate(arg) in GLOB.clients
	if(other)
		terminal.owner.ignore_key(other)
	return TRUE

// ---------------------------------------------------------------- the interview new players fill in

/datum/f13_window/interview
	title = "INTERVIEW"
	/// Asking for it again once it is over would start another
	var/datum/interview/interview

/datum/f13_window/interview/Destroy()
	interview = null
	return ..()

/datum/f13_window/interview/usable()
	return terminal.owner.interviewee && !QDELETED(interview || src)

/datum/f13_window/interview/build()
	if(!interview)
		interview = GLOB.interviews.interview_for_client(terminal.owner)
	card("interview")
	if(!interview)
		say("You can fill in another interview three minutes after the last one.", F13_AMBER)
		return
	say(interview.welcome_message)
	switch(interview.status)
		if("interview_approved")
			say("You have been let in. Reconnecting in a moment.", F13_GOOD)
			return
		if("interview_denied")
			say("This one was turned down. You can try again in three minutes.", F13_BADC)
			return
	if(interview.read_only)
		say("Sent. You are number [interview.pos_in_queue] in line.", F13_GOOD)
	for(var/i in 1 to length(interview.questions))
		card("question/[i]", "[i]")
		say(interview.questions[i], F13_AMBER)
		var/answer = (i <= length(interview.responses)) ? interview.responses[i] : null
		if(interview.read_only)
			say(html_encode(answer || "-"))
			continue
		var/list/item = f13_item("", "answer", i)
		item["input"] = "Your answer"
		item["value"] = answer || ""
		item["max"] = 500
		item["area"] = TRUE
		item["auto"] = TRUE
		put(item)
	if(!interview.read_only)
		card("send")
		buttons("", list(asking("SEND IT", "Send it as it is?", "submit")))

/datum/f13_window/interview/act(action, arg, params, text)
	if(!interview || interview.read_only)
		return (action == "answer" || action == "submit")
	switch(action)
		if("answer")
			interview.responses.len = max(length(interview.responses), arg)
			interview.responses[arg] = copytext_char(text, 1, 501)
		if("submit")
			interview.read_only = TRUE
			GLOB.interviews.enqueue(interview)
		else
			return FALSE
	return TRUE

#endif
