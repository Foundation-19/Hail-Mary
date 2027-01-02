// What is on the terminal's tabs. Each is a handful of cards the player can fold, made of one-line rows. Where the verbs on them
// come from is in f13_actions.dm, and the page that draws them is html/f13_terminal.html.
#ifdef F13_HUD_V13

/// How long the list of what a player can do is kept, if nothing it is made from changes
#define F13_ACTIONS_KEPT (10 SECONDS)
/// The most a search shows
#define F13_FOUND 30

/// A line on the terminal
/// * action, arg - what act() is given when it is clicked
/// * right - a short note at its right end
///
/// Lines can also have:
/// * bar, tone - a bar that is this full in percent, and how bad that is from 0 to 2
/// * sw - whether the thing it switches is on
/// * changed - whether that isn't what it was out of the box
/// * chips - a list of lines that are buttons next to each other on this one. `on` marks one as picked.
/// * ask - a question to answer before it does anything
/// * swatch - a colour to show at the end of it
/// * desc - more about it, shown while the mouse is on it
/// * star - the verb's path, if it can be starred
/// * note - whether it is text that can take several rows
/// * input - what to write in the field it is, which sends its text with the click. With these it can also have:
///   value - what is in it already, max - how long it can get, area - whether it has several rows, number - whether it is for one,
///   button - what its button says, focus - whether it is typed in right away, empty - whether nothing is an answer too,
///   auto - whether it is sent by itself once they are done typing, quick - whether that is with every letter
/// * swatches - a colour to pick another one from, sent like the text of a field
/// * gallery - the pictures to pick one from, which f13_send_gallery() sent. live has the picked one and the colours.
/// * html - the page to show on it, which f13_page() sent
/// * themes - whether the page lists the colour themes on it
/// * dead - what a screen without a signal shows, see no_signal()
/proc/f13_item(text, action, arg, color = F13_TEXT, right)
	return list("text" = text, "action" = action, "arg" = arg, "color" = color, "right" = right)

/// Text without markup, for the page to show as it is
/proc/f13_plain(text)
	var/static/regex/tags = regex("<\[^>]*>", "g")
	return html_decode(tags.Replace("[text]", ""))

/// A "Name: value" line, split so the values line up
/proc/f13_fact(line)
	var/colon = findtext(line, ": ")
	if(!colon)
		return f13_item(line)
	return f13_item(copytext(line, 1, colon), color = F13_DIM, right = copytext(line, colon + 2))

/proc/cmp_f13_action(datum/f13_action/A, datum/f13_action/B)
	return (A.order == B.order) ? sorttext(B.label, A.label) : (A.order - B.order)

// ---------------------------------------------------------------- putting cards together

/// Starts a card, which put() then adds rows to. Returns whether it is open, as the rows of one that isn't don't need making.
/datum/f13_terminal/proc/card(id, title, badge, open = TRUE)
	card = list("id" = id, "rows" = list())
	cards += list(card)
	if(inner) // it becomes a few lines in someone else's
		card["title"] = title
		card["badge"] = badge
		return TRUE
	if(!title) // nothing to fold it by
		return TRUE
	if(id in folds)
		open = folds[id]
	opened[id] = open
	card["title"] = title
	card["key"] = bind("fold", id)
	if(badge)
		card["badge"] = "[badge]"
	if(!open)
		card["shut"] = TRUE
	return open

/// Adds a line from f13_item() to the last card
/datum/f13_terminal/proc/put(list/item)
	var/list/row = list("text" = f13_plain(item["text"]))
	if(item["color"])
		row["color"] = item["color"]
	if(item["action"])
		row["key"] = bind(item["action"], item["arg"])
	if(item["right"])
		row["right"] = f13_plain(item["right"])
	for(var/extra in list("bar", "tone", "sw", "changed", "ask", "desc", "note", "input", "themes", "on", "value", "area", "max", "number", "button", "focus", "empty", "auto", "swatch", "swatches", "html", "img", "map", "live", "tag", "keys", "quick", "gallery", "sub", "dead"))
		if(!isnull(item[extra]))
			row[extra] = (extra == "ask") ? f13_plain(item[extra]) : item[extra]
	if(item["star"])
		row["star"] = (item["star"] in stars)
		row["starkey"] = bind("star", item["star"])
	if(length(item["chips"]))
		var/list/chips = list()
		for(var/list/given as anything in item["chips"])
			var/list/chip = list("text" = f13_plain(given["text"]))
			if(given["action"])
				chip["key"] = bind(given["action"], given["arg"])
			for(var/extra in list("on", "sw", "ask", "desc", "color", "paint"))
				if(given[extra] || (extra == "sw" && !isnull(given[extra])))
					chip[extra] = (extra == "ask") ? f13_plain(given[extra]) : given[extra]
			if(given["star"]) // there is no room for one on a button, so the page takes a right-click for it
				chip["star"] = (given["star"] in stars)
				chip["starkey"] = bind("star", given["star"])
			chips += list(chip)
		row["chips"] = chips
	card["rows"] += list(row)

/// Reads what the player starred and folded
/datum/f13_terminal/proc/load_saved()
	stars = list()
	folds = list()
	var/list/saved = owner.prefs?.f13_terminal_settings && safe_json_decode(owner.prefs.f13_terminal_settings)
	if(islist(saved))
		stars = saved["stars"] || stars
		folds = saved["folds"] || folds

/datum/f13_terminal/proc/save()
	owner.prefs?.set_f13_terminal_settings(json_encode(list("stars" = stars, "folds" = folds)))

// ---------------------------------------------------------------- what the player can do

/// Everything the player can do right now, in order
/datum/f13_terminal/proc/available()
	var/mob/M = owner.mob
	var/stamp = "[REF(M)]|[length(owner.verbs)]|[length(M?.verbs)]|[REF(owner.holder)]"
	if(stamp == actions_stamp && world.time < actions_until)
		return actions
	actions_stamp = stamp
	actions_until = world.time + F13_ACTIONS_KEPT
	actions = list()
	hints = list()
	for(var/procpath/P as anything in (owner.verbs + M?.verbs))
		var/datum/f13_action/action = f13_action_for(P)
		if(!action || (action in actions))
			continue
		actions += action
		if(findtext(action.hint, "key:") == 1)
			hints[action] = f13_key_for(owner, copytext(action.hint, 5))
		else if(action.hint)
			hints[action] = action.hint
	sortTim(actions, GLOBAL_PROC_REF(cmp_f13_action))
	return actions

/// The available action with this path, if there is one
/datum/f13_terminal/proc/find_action(path)
	for(var/datum/f13_action/action as anything in available())
		if("[action.path]" == "[path]")
			return action

/// The line for an action. `full` is for when its group and section can't be seen.
/datum/f13_terminal/proc/action_item(datum/f13_action/action, full = FALSE)
	var/list/item = f13_item(full ? action.full_name() : action.label, "verb", action.path, right = hints[action])
	var/state = f13_switch_state(action.path, owner)
	if(!isnull(state))
		item["sw"] = state
		var/list/preference = f13_preference_switches()[action.path]
		if(preference && state != f13_preference_state(owner.prefs, preference, TRUE))
			item["changed"] = TRUE
	if(action.ask)
		item["ask"] = action.ask
	if(action.desc)
		item["desc"] = action.desc
	if(f13_picked_state(action.path, owner))
		item["on"] = TRUE
	if(f13_registered_actions()[action.path])
		item["star"] = "[action.path]"
	return item

/// The same as a button, which has no room for the key that does it
/datum/f13_terminal/proc/action_chip(datum/f13_action/action, full = FALSE)
	var/list/chip = action_item(action, full)
	if(chip["right"])
		chip["desc"] = "[chip["desc"] ? "[chip["desc"]] " : ""]\[[chip["right"]]]"
	return chip

/// The buttons to pick from, for a verb that would otherwise go through them one by one or ask
/datum/f13_terminal/proc/choices(path)
	. = list()
	switch(path)
		if(/mob/dead/observer/verb/toggle_darkness)
			var/static/list/levels = list("All" = LIGHTING_PLANE_ALPHA_VISIBLE, "Most" = LIGHTING_PLANE_ALPHA_MOSTLY_VISIBLE, "Some" = LIGHTING_PLANE_ALPHA_MOSTLY_INVISIBLE, "None" = LIGHTING_PLANE_ALPHA_INVISIBLE)
			for(var/name in levels)
				var/list/chip = f13_item(name, "darkness", levels[name])
				chip["on"] = (owner.mob.lighting_alpha == levels[name])
				. += list(chip)
		if(/mob/dead/observer/verb/change_view_range)
			var/list/normal = f13_item("Normal", "range")
			normal["on"] = !!owner.has_default_view()
			. += list(normal)
			for(var/range in 7 to (owner.prefs.unlock_content ? GHOST_MAX_VIEW_RANGE_MEMBER : GHOST_MAX_VIEW_RANGE_DEFAULT))
				var/list/chip = f13_item("[range * 2 + 1]", "range", range)
				chip["on"] = (owner.view == range)
				. += list(chip)
		if(/client/proc/toggle_view_range)
			var/list/normal = f13_item("Normal", "range")
			normal["on"] = !!owner.has_default_view()
			. += list(normal)
			for(var/range in list(3, 5, 7, 9, 11, 14, 128))
				var/list/chip = f13_item("[range * 2 + 1]", "range", range)
				chip["on"] = (owner.view == range)
				. += list(chip)

/// Adds lines for actions, with the ones in a group sharing a line
/datum/f13_terminal/proc/put_actions(list/given)
	for(var/i = 1, i <= length(given), i++)
		var/datum/f13_action/action = given[i]
		if(!action.group)
			var/list/line = action_item(action)
			var/list/choices = choices(action.path)
			if(length(choices))
				line = f13_item(action.label, color = F13_DIM)
				line["chips"] = choices
			put(line)
			continue
		var/list/chips = list()
		for(var/j = i, j <= length(given), j++)
			var/datum/f13_action/member = given[j]
			if(member.group != action.group)
				break
			chips += list(action_chip(member))
			i = j
		if(length(chips) == 1)
			put(action_item(action, TRUE))
			continue
		var/list/item = f13_item(action.group, color = F13_DIM)
		item["chips"] = chips
		put(item)

/// Adds a card for each section of a page that the player can do something in. `done` lists the sections that are shown some other way.
/datum/f13_terminal/proc/put_sections(page, list/done = list())
	var/list/by_section = list()
	for(var/datum/f13_action/action as anything in available())
		if(action.page == page && !(action.section in done) && isnull(f13_action_useful(action.path, owner)))
			LAZYADDASSOCLIST(by_section, action.section, action)
	var/list/known = f13_action_sections(page)
	for(var/section in by_section) // what a creature or a job brings along goes first
		if(!(section in known) && card("[page]/[section]", section))
			put_actions(by_section[section])
	for(var/section in known)
		if(by_section[section] && card("[page]/[section]", section, length(by_section[section]), known[section]))
			card -= "badge" // how many there are only says something while they can't be seen
			put_actions(by_section[section])

/// Adds what the search finds, on any page
/datum/f13_terminal/proc/put_found()
	var/list/wanted = splittext(query, " ")
	var/list/ranks = list(list(), list(), list(), list(), list(), list())
	for(var/datum/f13_action/action as anything in available())
		var/fits = TRUE
		for(var/word in wanted)
			if(!findtext(action.words, word))
				fits = FALSE
				break
		if(!fits)
			continue
		var/place = findtext(action.full_name(), query)
		ranks[(place == 1 ? 1 : (place ? 2 : 3)) + (action.page == tab ? 0 : 3)] += action
	card("found")
	var/left = F13_FOUND
	for(var/list/rank as anything in ranks)
		for(var/datum/f13_action/action as anything in rank)
			if(!left--)
				return
			var/list/item = action_item(action, TRUE)
			if(!findtext(item["text"], query) && findtext(action.name, query))
				item["text"] += " ([action.name])" // its old name is what was looked for
			item["right"] = "[action.page] / [action.section]"
			put(item)
	if(left == F13_FOUND)
		put(f13_item("Nothing found.", color = F13_DIM))

// ---------------------------------------------------------------- the tabs

/datum/f13_terminal/proc/put_page()
	switch(tab)
		if("STAT")
			stat_page()
		if("DATA")
			data_page()
		if("ACTIONS")
			actions_page()
		if("TILE")
			tile_page()
		if("PARTY")
			party_page()
		if("CHAR")
			char_page()
		if("ADMIN")
			admin_page()
		if("SET")
			settings_page()
	if(!length(cards))
		card("none")
		put(f13_item("Nothing here right now.", color = F13_DIM))

/// A screen that has nothing to show, as there is no Pip-Boy to get it from
/// * art - its picture in html/f13_art.js
/// * tall - whether it fills the terminal
/datum/f13_terminal/proc/no_signal(art, title, list/lines, hint, tall = FALSE)
	put(list("text" = "", "dead" = list("art" = art, "title" = title, "lines" = lines, "hint" = hint, "tall" = tall)))

/// Whether what a Pip-Boy measures can be shown. Only the living need to wear one for it.
/datum/f13_terminal/proc/has_pipboy()
	var/mob/living/carbon/human/H = owner.mob
	return !istype(H) || H.stat == DEAD || !!H.f13_pipboy()

/datum/f13_terminal/proc/stat_page()
	var/mob/M = owner.mob
	var/mob/living/carbon/human/H = M
	var/online = has_pipboy()
	if(!online)
		card("offline")
		no_signal("pipboy", "OFFLINE", list(
			"ROBCO UPLINK ...... NO CARRIER",
			"PULSE SENSOR ...... NO WRIST",
			"GEIGER TUBE ....... UNPLUGGED",
		), "Nothing on your arm but dust.")
		if(card("feel", "HOW YOU FEEL"))
			for(var/list/feeling as anything in H.f13_feelings())
				var/list/item = f13_item(feeling[1], color = list(F13_TEXT, F13_AMBER, F13_BADC)[feeling[2] + 1])
				item["note"] = TRUE
				put(item)
	else if(istype(H))
		var/list/condition = H.f13_condition()
		var/list/colors = list(F13_GOOD, F13_AMBER, F13_BADC)
		if(card("condition", "CONDITION"))
			for(var/list/bar as anything in condition["bars"])
				var/list/item = f13_item("[bar[1]]", right = "[bar[3]]")
				item["bar"] = bar[2]
				item["tone"] = bar[4]
				put(item)
		if(card("limbs", "LIMBS"))
			for(var/list/limb as anything in condition["limbs"])
				var/list/item = f13_item(limb[1], color = colors[limb[3] + 1], right = limb[2])
				item["tone"] = limb[3]
				put(item)
		if(length(condition["effects"]) && card("effects", "EFFECTS", length(condition["effects"])))
			for(var/effect in condition["effects"])
				put(f13_item(effect, color = F13_AMBER))
	var/list/lines = list()
	for(var/line in online ? M?.get_status_tab_items() : null)
		if(line && findtext(line, "Party: ") != 1 && findtext(line, "- ") != 1) // some are left blank for spacing, and the party has a tab
			lines += line
	if(length(lines) && card("status", "STATUS"))
		for(var/line in lines)
			put(f13_fact(line))
	if(card("round", "ROUND", open = !isliving(M)))
		for(var/line in SSstatpanels.f13_global)
			put(f13_fact(line))

/datum/f13_terminal/proc/data_page()
	var/mob/M = owner.mob
	var/datum/mind/mind = M?.mind
	if(mind && !isnewplayer(M))
		var/list/objectives = list()
		var/antag_notes = ""
		for(var/datum/antagonist/role as anything in mind.antag_datums)
			antag_notes += role.antag_memory
			for(var/datum/objective/objective as anything in role.objectives)
				objectives |= objective.explanation_text
		if(length(objectives) && card("objectives", "OBJECTIVES", length(objectives)))
			for(var/i in 1 to length(objectives))
				var/list/item = f13_item("[i]. [objectives[i]]", color = F13_AMBER)
				item["note"] = TRUE
				put(item)
		if(card("notes", "NOTES"))
			var/list/field = f13_item("", "note")
			field["input"] = "Add a note"
			field["button"] = "ADD"
			put(field)
			put_notes(mind.memory, TRUE)
		if(length(antag_notes) && card("briefing", "BRIEFING"))
			put_notes(antag_notes)
		if(card("skills", "SKILLS"))
			for(var/path in GLOB.skill_datums)
				var/datum/skill/S = GLOB.skill_datums[path]
				put(skill_item(S.get_skill_data(mind.skill_holder)))
	put_sections("DATA")

/// * own - whether they can change them
/datum/f13_terminal/proc/put_notes(notes, own = FALSE)
	for(var/line in splittext("[notes]", regex("<br>", "i")))
		var/plain = trim(f13_plain(line))
		if(!length(plain))
			continue
		var/list/item = own ? f13_item(html_encode(plain), "open_note", md5(line)) : f13_item(html_encode(plain))
		item["note"] = TRUE
		put(item)

/// Changes a line of their notes, or takes it out if there is nothing left of it. Returns FALSE if it is gone or doesn't fit.
/datum/mind/proc/change_note(line, text)
	var/list/lines = splittext("[memory]", regex("<br>", "i"))
	var/index = lines.Find(line)
	if(!index)
		return FALSE
	if(length(text))
		lines[index] = text
	else
		lines.Cut(index, index + 1)
	var/changed = jointext(lines, "<BR>")
	if(length_char(changed) > MAX_MESSAGE_LEN && length(text) > length(line))
		return FALSE
	memory = changed
	return TRUE

/proc/f13_skill_bar(value, max_value)
	return (max_value > 0) ? clamp(round(value / max_value * 100), 0, 100) : 0

/datum/f13_terminal/proc/skill_item(list/data)
	var/list/item = f13_item(data["name"])
	if(data["desc"])
		item["desc"] = f13_plain(data["desc"])
	if(data["level_based"])
		item["right"] = data["lvl_mod"]
		item["bar"] = f13_skill_bar(data["value_mod"], data["max_value"])
	else if(data["max_value"] > 1)
		item["right"] = "[round(data["value_mod"])] / [data["max_value"]]"
		item["bar"] = f13_skill_bar(data["value_mod"], data["max_value"])
	else
		item["right"] = data["value_mod"] ? "learned" : "not learned"
		item["color"] = data["value_mod"] ? F13_TEXT : F13_DIM
	return item

/datum/f13_terminal/proc/actions_page()
	var/mob/M = owner.mob
	var/list/starred = list()
	for(var/path in stars)
		var/datum/f13_action/action = find_action(path)
		if(action)
			starred += list(action_chip(action, TRUE))
	if(length(starred))
		card("quick")
		var/list/item = f13_item("Starred", color = F13_DIM)
		item["chips"] = starred
		put(item)

	put_questions()

	var/list/now = list()
	for(var/datum/f13_action/action as anything in available())
		var/static/list/elsewhere = list(/mob/verb/vote, /mob/verb/mode, /mob/living/verb/give)
		if(action.page == "ACTIONS" && !(action.path in elsewhere) && f13_action_useful(action.path, owner))
			now += action
	if(length(now) && card("now", "RIGHT NOW"))
		for(var/datum/f13_action/action as anything in now)
			put(action_item(action, TRUE))

	var/list/spells = list() // category -> spells
	for(var/list/spell as anything in M?.get_proc_holders())
		LAZYADDASSOCLIST(spells, "[spell[1]]", list(spell))
	for(var/category in spells)
		if(card("spells/[category]", uppertext(category)))
			for(var/list/spell as anything in spells[category])
				put(f13_item(spell[3], "spell", spell[4], right = spell[2]))

	var/list/gear = list() // thing -> its buttons
	var/obj/item/held = M?.get_active_held_item()
	if(held)
		gear[held] = list()
		for(var/path in list(/mob/verb/mode, /mob/living/verb/give))
			var/datum/f13_action/action = find_action(path)
			if(action)
				var/list/chip = action_chip(action)
				chip["text"] = (path == /mob/verb/mode) ? "Use" : "Give"
				gear[held] += list(chip)
	for(var/list/entry as anything in gear_actions())
		var/procpath/P = entry[2]
		var/list/chip = f13_item(P.name, "gear", list(REF(entry[1]), "[P]"))
		chip["desc"] = P.desc
		LAZYADDASSOCLIST(gear, entry[1], chip)
	if(length(gear) && card("gear", "YOUR GEAR"))
		for(var/obj/item/thing as anything in gear)
			var/list/item = f13_item(thing.name)
			item["chips"] = gear[thing]
			put(item)
	put_sections("ACTIONS")

/// What is waiting for the player to answer
/datum/f13_terminal/proc/put_questions()
	var/mob/M = owner.mob
	if(SSvote.mode)
		card("vote", "VOTE", "[max(0, round((SSvote.end_time - world.time) / 10))]s")
		var/list/question = f13_item(SSvote.question || "[SSvote.mode]", color = F13_AMBER)
		question["note"] = TRUE
		put(question)
		if(SSvote.vote_system == PLURALITY_VOTING || SSvote.vote_system == APPROVAL_VOTING)
			var/mine = SSvote.voted[owner.ckey]
			for(var/i in 1 to length(SSvote.choices))
				var/list/item = f13_item(SSvote.choices[i], "vote", i)
				item["on"] = islist(mine) ? (i in mine) : (mine == i)
				if(SSvote.display_votes & SHOW_VOTES)
					item["right"] = "[SSvote.choices[SSvote.choices[i]] || 0]"
				put(item)
		else
			var/datum/f13_action/ballot = find_action(/mob/verb/vote)
			if(ballot)
				put(f13_item("Open the ballot", "verb", ballot.path))
	put_invitations(M)

/datum/f13_terminal/proc/put_invitations(mob/M)
	if(!length(M?.invitations))
		return
	card("invited", "INVITATION")
	for(var/kind in M.invitations)
		var/datum/f13_invitation/invitation = M.invitations[kind]
		var/list/item = f13_item(invitation.text, color = F13_AMBER)
		item["note"] = TRUE
		item["chips"] = list(f13_item("JOIN", "invitation", list(kind, "yes")), f13_item("DECLINE", "invitation", list(kind, "no")))
		put(item)

/// What the things the player holds and wears can do, as lists of the thing and its verb
/datum/f13_terminal/proc/gear_actions()
	. = list()
	var/mob/living/M = owner.mob
	if(!istype(M))
		return
	var/static/list/of_any_item = list(/obj/item/verb/verb_pickup, /obj/item/verb/move_to_top)
	for(var/obj/item/thing in (M.held_items + M.get_equipped_items(TRUE)))
		for(var/procpath/P as anything in (thing.verbs - of_any_item))
			if(!P.hidden && (P.category == "Object" || P.category == "Hardsuit"))
				. += list(list(thing, P))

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

/datum/f13_terminal/proc/tile_page()
	var/turf/T = listed_turf()
	card("tile")
	if(!T || isobserver(owner.mob) && !owner.mob.listed_turf)
		put(f13_item("Alt-click a tile to list what is on it.", color = F13_DIM))
		return
	put(f13_item(T.name, "tile", REF(T), F13_AMBER, (T == get_turf(owner.mob)) ? "under you" : "ground"))
	for(var/atom/movable/AM as anything in tile_contents(T))
		var/kind
		if(AM == owner.mob)
			kind = "you"
		else if(ishuman(AM))
			kind = "person"
		else if(ismob(AM))
			kind = "creature"
		else if(ismachinery(AM))
			kind = "machine"
		else if(isitem(AM))
			kind = "item"
		put(f13_item(AM.name, "tile", REF(AM), right = kind))

/datum/f13_terminal/proc/party_page()
	var/mob/living/M = owner.mob
	if(!istype(M))
		return
	put_invitations(M)
	var/datum/party/party = M.party
	if(!party)
		card("party", "PARTY")
		put(f13_item("You are not in a party.", color = F13_DIM))
		put(f13_item("Start a party", "verb", /mob/living/verb/create_party, right = "up to [M.get_special_charisma_party_cap()]"))
		if(M.get_special_charisma_party_cap() > 1)
			put(f13_item("Invite someone nearby", "verb", /mob/living/verb/invite_to_party))
	else
		var/list/data = party.ui_data(M)
		var/is_leader = data["is_leader"]
		var/free = data["cap"] - length(data["members"])
		if(card("party", "PARTY", "[length(data["members"])] / [data["cap"]]"))
			for(var/list/member as anything in data["members"])
				put(member_item(M, member, is_leader))
			if(is_leader && free > 0)
				put(f13_item("Invite someone nearby", "verb", /mob/living/verb/invite_to_party, F13_TEXT, "[free] free"))
			var/list/leave = f13_item("Leave the party", "party", list("leave"), F13_BADC)
			leave["ask"] = "Leave the party?"
			put(leave)
		if(card("aura", "AURA"))
			if(is_leader)
				for(var/list/aura as anything in data["auras"])
					var/unlocked = aura["unlocked"]
					var/list/item = f13_item(aura["name"], unlocked && !aura["is_current"] ? "party" : null, list("set_aura", aura["index"]), unlocked ? F13_TEXT : F13_OFF, unlocked ? null : "tier [aura["required_tier"]]")
					item["on"] = !!aura["is_current"]
					item["desc"] = aura["desc"]
					put(item)
				put(cooldown_item("Rally Cry", "party", list("rally_cry"), party.rally_cry_cooldown_until))
			else
				var/list/item = f13_item(data["aura_name"], right = M.in_party_range(party.leader) ? "in reach" : "too far from the leader")
				item["desc"] = party.aura?.desc
				put(item)
				var/datum/status_effect/party_rally/rally = M.has_status_effect(STATUS_EFFECT_PARTY_RALLY)
				if(rally?.buffed)
					put(f13_item("Rallied", color = F13_GOOD))
	if(card("presence", "PRESENCE"))
		put(presence_item("Commanding Presence", /mob/living/verb/commanding_presence, M.get_special_high_charisma_command_tier(), M.command_cooldown_until, "quicker", "6+"))
		put(presence_item("Intimidating Presence", /mob/living/verb/intimidating_presence, M.get_special_low_charisma_intimidation_tier(), M.intimidate_cooldown_until, "slower", "5-"))

/// A line for what someone's Charisma does to everyone near them. It is always there, so players know what it takes.
/datum/f13_terminal/proc/presence_item(name, path, tier, ready_at, effect, needed)
	. = tier ? cooldown_item(name, "verb", path, ready_at) : f13_item(name, color = F13_OFF, right = "CHA [needed]")
	.["desc"] = "Makes everyone within 5 tiles [effect][tier ? " for [4 + tier * 2] seconds" : ""], except your party.[tier ? "" : " Needs [(needed == "6+") ? "6 Charisma or more" : "5 Charisma or less"]."]"

/datum/f13_terminal/proc/member_item(mob/living/M, list/member, is_leader)
	var/mob/living/L = locate(member["ref"])
	var/list/item = f13_item(member["name"], right = member["is_self"] ? "you" : null)
	if(member["is_leader"])
		item["text"] = "[member["name"]], leader"
	if(!istype(L) || L.stat == DEAD)
		item["color"] = F13_BADC
		item["right"] = "dead"
		return item
	var/health = clamp(round(L.health / max(L.maxHealth, 1) * 100), 0, 100)
	item["bar"] = health
	item["tone"] = (health > 60) ? 0 : ((health > 25) ? 1 : 2)
	if(L != M && !M.in_party_range(L))
		item["right"] = "out of reach"
		item -= "bar" // nobody can see that from over there
		item -= "tone"
		item["color"] = F13_DIM
	else if(L.stat)
		item["right"] = "out cold"
	if(is_leader && L != M)
		var/list/promote = f13_item("LEAD", "party", list("promote", member["ref"]))
		promote["ask"] = "Make [member["name"]] the leader?"
		var/list/kick = f13_item("KICK", "party", list("kick", member["ref"]))
		kick["ask"] = "Kick [member["name"]]?"
		item["chips"] = list(promote, kick)
	return item

/// A line for something that takes time to recharge
/datum/f13_terminal/proc/cooldown_item(text, action, arg, ready_at)
	if(world.time >= ready_at)
		return f13_item(text, action, arg, right = "ready")
	return f13_item(text, color = F13_DIM, right = "[CEILING((ready_at - world.time) / 10, 1)]s")

/datum/f13_terminal/proc/char_page()
	var/mob/M = owner.mob
	if(isliving(M) && card("who", "WHO YOU ARE"))
		put(f13_item("Name", color = F13_DIM, right = M.real_name))
		if(M.mind?.assigned_role)
			put(f13_item("Role", color = F13_DIM, right = M.mind.assigned_role))
		var/datum/f13_faction/faction = M.social_faction && get_faction_datum(M.social_faction)
		if(faction)
			put(f13_item("Faction", color = F13_DIM, right = faction.name))
		var/mob/living/L = M
		var/datum/gang/gang = L.gang
		if(istype(gang))
			put(f13_item(istype(gang, /datum/gang/tribe) ? "Tribe" : "Gang", color = F13_DIM, right = "[gang.name][gang.leader == L ? ", leader" : ""]"))
	if(M && card("status", "STATUS"))
		var/list/field = f13_item("", "status")
		field["desc"] = "Shown next to your name in the list of players"
		field["input"] = "Shown next to your name"
		field["value"] = html_decode(owner.statusMessage)
		field["max"] = F13_MAX_STATUS
		field["button"] = "SAVE"
		field["empty"] = TRUE
		put(field)
	put_sections("CHAR")

/datum/f13_terminal/proc/settings_page()
	if(card("presets", "PRESETS"))
		var/list/quiet = f13_item("QUIET", "preset", "quiet")
		quiet["desc"] = "Turn every kind of sound off"
		var/list/defaults = f13_item("DEFAULTS", "preset", "defaults")
		defaults["desc"] = "Put every switch here back to how it was out of the box"
		var/list/chips = list(quiet, defaults)
		if(undo)
			var/list/back = f13_item("UNDO", "preset", "undo")
			back["desc"] = "Put the switches back to how they were before"
			chips += list(back)
		var/list/item = f13_item("Switches")
		item["chips"] = chips
		put(item)
	if(card("colors", "COLORS", open = TRUE))
		put(list("text" = "", "themes" = TRUE))
	put_sections("SET")

/// Sets many switches at once
/datum/f13_terminal/proc/use_preset(name)
	var/datum/preferences/prefs = owner.prefs
	if(!prefs)
		return
	var/list/switches = f13_preference_switches()
	var/list/wanted = list() // path -> state
	if(name == "undo")
		wanted = undo
	else
		for(var/datum/f13_action/action as anything in available())
			var/list/entry = switches[action.path]
			if(!entry || (name == "quiet" && action.section != "SOUND"))
				continue
			wanted[action.path] = (name == "quiet") ? FALSE : f13_preference_state(prefs, entry, TRUE)
	if(!length(wanted))
		return
	var/list/before = list()
	for(var/path in wanted)
		before[path] = f13_preference_state(prefs, switches[path])
		f13_set_preference(prefs, switches[path], wanted[path])
	undo = (name == "undo") ? null : before
	prefs.save_preferences()
	if(name == "quiet")
		SEND_SOUND(owner.mob, sound(null))
		owner.tgui_panel?.stop_music()
	if(isobserver(owner.mob))
		owner.mob.hud_used?.show_hud(owner.mob.hud_used.hud_version)

/// Whether they are staff, also while they are off duty
/datum/f13_terminal/proc/is_staff()
	return owner.holder || GLOB.deadmins[owner.ckey]

/datum/f13_terminal/proc/admin_page()
	if(!is_staff())
		return
	card("duty")
	var/list/duty = f13_item("On duty", "duty", right = f13_key_for(owner, owner.holder ? "deadmin" : "readmin"))
	duty["sw"] = !!owner.holder
	duty["desc"] = owner.holder ? "Switch this off to play as a normal player" : "Switch this on to get your admin powers back"
	put(duty)
	if(!owner.holder)
		put(f13_item("You are playing as a normal player.", color = F13_DIM))
		return
	var/datum/interview_manager/interviews = GLOB.interviews
	var/list/tickets = GLOB.ahelp_tickets.active_tickets
	var/waiting = f13_tickets_waiting()
	if(card("tickets", "TICKETS", waiting ? "[waiting] waiting" : length(tickets)))
		card["wide"] = TRUE
		for(var/wanted in list(TRUE, FALSE)) // the ones waiting for an answer first, and the longest of those before the rest
			for(var/datum/admin_help/ticket as anything in tickets)
				if(ticket.waiting == wanted)
					put(ticket_item(ticket))
		if(!length(tickets))
			put(f13_item("Nobody is asking for help.", color = F13_DIM))
		put(f13_item("Interviews", "interviews", right = "[length(interviews.open_interviews)] open, [length(interviews.interview_queue)] queued"))
		for(var/datum/interview/I in interviews.interview_queue)
			put(f13_item("[I.pos_in_queue]. [I.owner_ckey][I.owner ? "" : " (DC)"]", "interview", REF(I), F13_AMBER, "INT-[I.id]"))
	tickets = GLOB.ahelp_tickets.closed_tickets + GLOB.ahelp_tickets.resolved_tickets
	if(length(tickets) && card("past", "PAST TICKETS", length(tickets), FALSE))
		card["wide"] = TRUE
		sortTim(tickets, GLOBAL_PROC_REF(f13_newest_ticket))
		for(var/i in 1 to min(length(tickets), F13_MAX_LINES))
			put(ticket_item(tickets[i]))
	put_sections("ADMIN")
	if(length(GLOB.sdql2_queries) && card("sdql", "SDQL2", length(GLOB.sdql2_queries), FALSE))
		put(f13_item("Access Global SDQL2 List", "sdql", REF(GLOB.sdql2_vv_statobj), F13_AMBER))
		for(var/datum/sdql2_query/Q in GLOB.sdql2_queries)
			for(var/list/line as anything in Q.generate_stat())
				var/target = length(line) > 2 ? line[3] : null
				put(f13_item("[line[1]] [line[2]]", target ? "sdql" : null, target))
	if(card("mc", "MASTER CONTROLLER", open = FALSE))
		if(!SSstatpanels.mc_data_list)
			SSstatpanels.generate_mc_data()
		var/turf/seen = get_turf(owner.eye)
		put(f13_item("Location", color = F13_DIM, right = COORD(seen)))
		for(var/list/line as anything in SSstatpanels.mc_data_list)
			var/target = length(line) > 2 ? line[3] : null
			put(f13_item("[line[1]] [line[2]]", target ? "vv" : null, target))

/proc/f13_newest_ticket(datum/admin_help/a, datum/admin_help/b)
	return b.id - a.id

/// How many players are waiting for the staff to do something
/proc/f13_tickets_waiting()
	. = 0
	for(var/datum/admin_help/ticket as anything in GLOB.ahelp_tickets.active_tickets)
		. += ticket.waiting

/// The colour for how a ticket is going
/proc/f13_ticket_color(datum/admin_help/ticket)
	if(ticket.state == AHELP_RESOLVED)
		return F13_GOOD
	if(ticket.state == AHELP_CLOSED)
		return F13_DIM
	return ticket.waiting ? F13_BADC : F13_AMBER

/// A line for a ticket: how it is going, who asked what, and who has it or for how long it has been like that
/datum/f13_terminal/proc/ticket_item(datum/admin_help/ticket)
	var/list/status = ticket.status()
	var/minutes = round((world.time - (ticket.closed_at || ticket.changed_at || ticket.opened_at)) / (1 MINUTES))
	var/who = f13_plain(ticket.initiator ? ticket.initiator.key : ticket.initiator_ckey)
	. = f13_item("#[ticket.id] [who]: [f13_plain(ticket.name)]", "ticket", REF(ticket), f13_ticket_color(ticket), jointext(list(minutes ? "[minutes]m" : "now") + (status[2] ? status[2] : list()), ", "))
	.["tag"] = status[1]
	.["desc"] = "[status[2] ? "[status[2]], " : ""][minutes ? "[minutes] minute\s ago" : "just now"][ticket.initiator ? "" : ". They left the game"]"

/mob/living/proc/in_party_range(mob/living/other)
	return !QDELETED(other) && !other.stat && other.z == z && get_dist(src, other) <= 7

#undef F13_ACTIONS_KEPT
#undef F13_FOUND

#endif
