// Panels of the staff that had a window of their own: the interviews, who is let in past the connection checks, a cyborg, the
// shuttles and the supply pods. The last three still have a datum behind them that does the work, and only look different here.

/// Opens the window for something that has a panel. Returns FALSE if it can't, for the caller to do it the old way.
/// * id - the last part of its path
/proc/f13_show_panel(who, id, datum/source)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal?.owner.holder)
		return FALSE
	var/wanted = text2path("/datum/f13_window/staff/panel/[id]")
	var/datum/f13_window/staff/panel/page
	for(var/datum/f13_window/staff/panel/other in terminal.windows)
		if(other.type == wanted && other.source == source)
			page = other
	if(!page)
		page = new wanted
		page.source = source
	return !!terminal.open_window(page)
#else
	return FALSE
#endif

#ifdef F13_HUD_V13

/datum/f13_window/staff/panel
	rights = 0
	/// What the panel is for, which does what is clicked with its ui_act()
	var/datum/source
	/// Whether that is only there for this window
	var/owns_source = FALSE

/datum/f13_window/staff/panel/Destroy()
	if(owns_source)
		qdel(source)
	source = null
	return ..()

/datum/f13_window/staff/panel/usable()
	return ..() && !QDELETED(source)

/// Something to press
/// * params - what goes with the action
/// * lit - whether it is the one in use, or null if it can't be
/datum/f13_window/staff/panel/proc/press(text, action, list/params, lit, ask, desc)
	var/list/query = list("do" = action)
	if(params)
		query += params
	var/list/item = f13_item(text, "press", query)
	if(!isnull(lit))
		item["on"] = !!lit
	item["ask"] = ask
	item["desc"] = desc
	return item

/// A switch
/datum/f13_window/staff/panel/proc/flip(text, action, on, list/params, desc)
	var/list/item = press(text, action, params, desc = desc)
	item["sw"] = !!on
	return item

/datum/f13_window/staff/panel/act(action, arg, params, text)
	if(action != "press")
		return ..()
	terminal.last_state = null
	use_source(arg["do"], arg)
	return TRUE

/datum/f13_window/staff/panel/proc/use_source(action, list/params)
	set waitfor = FALSE
	var/datum/tgui/ui = new(terminal.owner.mob, source, "") // never shown, but ui_act() doesn't listen without one
	source.ui_act(action, params, ui, ui.state)
	qdel(ui)
	done()

// ---------------------------------------------------------------- the interviews

/datum/f13_window/staff/interviews
	title = "INTERVIEWS"
	rights = 0

/datum/f13_window/staff/interviews/build()
	var/datum/interview_manager/interviews = GLOB.interviews
	card("queue", "WAITING FOR YOU", length(interviews.interview_queue))
	for(var/datum/interview/I as anything in interviews.interview_queue)
		put(f13_item("[I.pos_in_queue]. [I.owner_ckey]", "interview", REF(I), F13_AMBER, I.owner ? null : "disconnected"))
	if(!length(interviews.interview_queue))
		say("Nobody is waiting.")
	var/list/writing = list()
	for(var/key in interviews.open_interviews)
		var/datum/interview/I = interviews.open_interviews[key]
		if(I && !(I in interviews.interview_queue))
			writing += I
	if(length(writing))
		card("writing", "STILL WRITING", length(writing))
		for(var/datum/interview/I as anything in writing)
			put(f13_item(I.owner_ckey, "interview", REF(I), right = I.owner ? null : "disconnected"))
	var/amount = length(interviews.closed_interviews)
	if(amount && card("closed", "DECIDED", amount, FALSE))
		for(var/i in 0 to min(amount, F13_MAX_LINES) - 1) // the last ones first
			var/datum/interview/I = interviews.closed_interviews[amount - i]
			var/approved = (I.status == "interview_approved")
			put(f13_item(I.owner_ckey, "interview", REF(I), approved ? F13_GOOD : F13_BADC, approved ? "approved" : "denied"))

/datum/f13_window/staff/interview
	title = "INTERVIEW"
	rights = 0
	var/datum/weakref/subject

/proc/f13_show_interview(who, datum/interview/I)
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal?.owner.holder)
		return FALSE
	var/datum/f13_window/staff/interview/page
	for(var/datum/f13_window/staff/interview/other in terminal.windows)
		if(other.subject.resolve() == I)
			page = other
	if(!page)
		page = new
		page.subject = WEAKREF(I)
	return !!terminal.open_window(page)

/datum/f13_window/staff/interview/usable()
	return ..() && subject.resolve()

/datum/f13_window/staff/interview/build()
	var/datum/interview/I = subject.resolve()
	title = "INTERVIEW #[I.id]"
	card("about")
	fact("Key", I.owner_ckey, F13_AMBER)
	if(!I.owner)
		fact("Connection", "disconnected", F13_BADC)
	switch(I.status)
		if("interview_approved")
			fact("Status", "approved", F13_GOOD)
		if("interview_denied")
			fact("Status", "denied", F13_BADC)
		else
			fact("Status", I.read_only ? "number [I.pos_in_queue] in line" : "still writing")
			buttons("", list(
				asking("APPROVE", "Let [I.owner_ckey] in?", "verdict", TRUE, F13_GOOD),
				asking("DENY", "Turn [I.owner_ckey] down? They can try again after a short wait.", "verdict", FALSE, F13_BADC)))
	card("answers", "WHAT THEY WROTE")
	for(var/i in 1 to length(I.questions))
		say(I.questions[i], F13_AMBER)
		var/answer = (i <= length(I.responses)) && I.responses[i]
		say(answer || "No answer yet", answer ? F13_TEXT : F13_DIM)
	if(I.owner)
		field("Write to them", "message", limit = MAX_MESSAGE_LEN, button = "SEND")

/datum/f13_window/staff/interview/act(action, arg, params, text)
	var/datum/interview/I = subject.resolve()
	switch(action)
		if("verdict")
			if(I.status == "interview_pending")
				if(arg)
					I.approve(terminal.owner)
				else
					I.deny(terminal.owner)
		if("message")
			if(length(text) && I.owner)
				INVOKE_ASYNC(terminal.owner, TYPE_PROC_REF(/client, cmd_admin_pm), I.owner_ckey, text)
		else
			return ..()
	terminal.last_state = null
	return TRUE

// ---------------------------------------------------------------- who is let in

/// One of the two lists of the connection checks, which are in the database
/datum/f13_window/staff/bccm
	/// What to write in the field to add one
	var/hint
	/// The name of what is listed
	var/column
	/// What to ask before taking one off, with the name after it
	var/question

/datum/f13_window/staff/bccm/proc/get_rows()
	return

/datum/f13_window/staff/bccm/proc/change(text, add)
	return

/datum/f13_window/staff/bccm/build()
	card("add")
	field(hint, "add", limit = 32, button = "ADD")
	var/list/rows = get_rows()
	card("list", "ON THE LIST", length(rows))
	for(var/list/entry in rows)
		var/list/remove = asking("REMOVE", "[question] [entry[column]]?", "remove", entry[column], F13_BADC)
		remove["desc"] = "Added by [entry["a_ckey"]] on [entry["timestamp"]]"
		buttons(entry[column], list(remove), F13_TEXT)
	if(!length(rows))
		say("It is empty.")

/datum/f13_window/staff/bccm/act(action, arg, params, text)
	switch(action)
		if("add")
			if(length(text))
				save(text, TRUE)
		if("remove")
			save(arg, FALSE)
		else
			return ..()
	return TRUE

/datum/f13_window/staff/bccm/proc/save(text, add)
	set waitfor = FALSE
	if(!change(text, add))
		to_chat(terminal?.owner, span_warning("That didn't work. The database may be down."))
	done()

/datum/f13_window/staff/bccm/keys
	title = "WHITELIST"
	rights = R_BAN
	hint = "Key of a player"
	column = "ckey"
	question = "Stop letting in"

/datum/f13_window/staff/bccm/keys/get_rows()
	return SSbccm.tgui_panel_wl_data["displayData"]

/datum/f13_window/staff/bccm/keys/change(text, add)
	return add ? SSbccm.AddToWhitelist(text, terminal.owner) : SSbccm.RemoveFromWhitelist(text, terminal.owner)

/datum/f13_window/staff/bccm/providers
	title = "PROVIDER BANS"
	rights = R_SERVER
	hint = "IP of someone who has it"
	column = "asn"
	question = "Lift the ban on"

/datum/f13_window/staff/bccm/providers/get_rows()
	return SSbccm.tgui_panel_asn_data["displayData"]

/datum/f13_window/staff/bccm/providers/change(text, add)
	return add ? SSbccm.AddASNban(text, terminal.owner) : SSbccm.RemoveASNban(text, terminal.owner)

// ---------------------------------------------------------------- a cyborg

/datum/f13_window/staff/panel/borg
	title = "CYBORG"
	rights = R_ADMIN
	owns_source = TRUE

/datum/f13_window/staff/panel/borg/usable()
	var/datum/borgpanel/panel = source
	return ..() && !QDELETED(panel.borg) && panel.borg.module

/datum/f13_window/staff/panel/borg/build()
	var/list/data = source.ui_data(terminal.owner.mob)
	var/list/borg = data["borg"]
	var/list/cell = data["cell"]
	title = uppertext(f13_plain(borg["name"]))
	card("state", "STATE")
	put(flip("Emagged", "toggle_emagged", borg["emagged"]))
	put(flip("Locked down", "toggle_lockdown", borg["lockdown"]))
	put(flip("Follows the AI's laws", "toggle_lawupdate", borg["lawupdate"]))
	put(flip("Scrambled codes", "toggle_scrambledcodes", borg["scrambledcodes"], desc = "Keeps it off the consoles that control cyborgs"))
	row("Power cell: [cell["missing"] ? "none" : "[round(cell["charge"])] of [cell["maxcharge"]]"]", list(
		cell["missing"] ? null : press("CHARGE", "set_charge"),
		press("CHANGE", "change_cell"),
		cell["missing"] ? null : press("REMOVE", "remove_cell")))
	row("", list(press("RENAME", "rename")))
	if(length(data["laws"]))
		card("laws", "LAWS", length(data["laws"]), FALSE)
		for(var/law in data["laws"])
			say(law, F13_TEXT)
	var/list/modules = list()
	var/current
	for(var/list/module in data["modules"])
		var/is_current = (module["type"] == borg["active_module"])
		if(is_current)
			current = module["name"]
		modules += list(press(capitalize(module["name"]), "setmodule", list("module" = module["type"]), is_current))
	show_lines("module", "MODULE", current, modules)
	var/list/upgrades = list()
	var/installed = 0
	for(var/list/upgrade in data["upgrades"])
		installed += !!upgrade["installed"]
		upgrades += list(flip(capitalize(upgrade["name"]), "toggle_upgrade", upgrade["installed"], list("upgrade" = "[upgrade["type"]]")))
	show_lines("upgrades", "UPGRADES", installed, upgrades)
	var/list/channels = list()
	installed = 0
	for(var/list/channel in data["channels"])
		installed += !!channel["installed"]
		channels += list(flip(channel["name"], "toggle_radio", channel["installed"], list("channel" = channel["name"])))
	show_lines("radio", "RADIO", installed, channels)
	var/list/masters = list()
	current = null
	for(var/list/ai in data["ais"])
		if(ai["connected"])
			current = ai["name"]
		masters += list(press(ai["name"], "slavetoai", list("slavetoai" = ai["ref"]), ai["connected"]))
	show_lines("master", "MASTER AI", current, masters)

/datum/f13_window/staff/panel/borg/proc/show_lines(id, name, badge, list/lines)
	if(card(id, name, badge, FALSE))
		for(var/list/line as anything in lines)
			put(line)

// ---------------------------------------------------------------- the shuttles

/datum/f13_window/staff/panel/shuttles
	title = "SHUTTLES"
	search = "Find a shuttle"
	rights = R_ADMIN

/datum/f13_window/staff/panel/shuttles/build()
	var/list/data = source.ui_data(terminal.owner.mob)
	var/list/chosen = data["selected"]
	var/searching = length(terminal.query)
	if(length(chosen) && !searching)
		card("chosen", "PICKED")
		fact(chosen["name"], chosen["shuttle_id"], F13_AMBER)
		if(chosen["description"])
			say(chosen["description"], F13_TEXT)
		if(chosen["admin_notes"])
			say("For admins: [chosen["admin_notes"]]")
		var/list/replaced = data["existing_shuttle"]
		if(replaced)
			fact("Takes the place of", replaced["name"])
		row("", list(
			press("PREVIEW", "preview", list("shuttle_id" = chosen["shuttle_id"]), desc = "Builds it in an empty place and takes you there"),
			press("LOAD", "load", list("shuttle_id" = chosen["shuttle_id"]), ask = replaced ? "Replace [replaced["name"]] with [chosen["name"]]?" : "Load [chosen["name"]]?")))
	if(searching || card("status", "IN THE WORLD", length(data["shuttles"])))
		var/found = FALSE
		for(var/list/shuttle in data["shuttles"])
			if(!sought("[shuttle["name"]] [shuttle["id"]]"))
				continue
			if(searching && !found)
				card("status", "IN THE WORLD")
			found = TRUE
			var/list/id = list("id" = shuttle["id"])
			var/list/line = f13_item(shuttle["name"], color = F13_TEXT, right = shuttle["mode"] ? "[lowertext(shuttle["mode"])], [shuttle["timeleft"]]" : "idle")
			line["desc"] = shuttle["status"]
			put(line)
			row("", list(
				press("GO TO", "jump_to", list("type" = "mobile") + id),
				shuttle["can_fly"] ? press("FLY", "fly", id) : null,
				shuttle["can_fast_travel"] ? press("ARRIVE NOW", "fast_travel", id) : null))
	var/list/ports = data["templates"]
	for(var/port in data["templates_tabs"])
		var/list/lines = list()
		for(var/list/template in ports[port]["templates"])
			if(sought("[template["name"]] [template["shuttle_id"]] [port]"))
				lines += list(press(template["name"], "select_template", list("shuttle_id" = template["shuttle_id"]), chosen["shuttle_id"] == template["shuttle_id"], desc = template["description"]))
		if(length(lines) && (card("port_[port]", "DESIGNS: [uppertext(replacetext(port, "_", " "))]", length(lines), FALSE) || searching))
			terminal.card["shut"] = null
			for(var/list/line as anything in lines)
				put(line)

// ---------------------------------------------------------------- the supply pods

/datum/f13_window/staff/panel/pod
	title = "SUPPLY POD"
	owns_source = TRUE

/datum/f13_window/staff/panel/pod/build()
	var/list/data = source.ui_data(terminal.owner.mob)
	card("launch")
	var/list/launch = flip("Launch where you click", "giveLauncher", data["giveLauncher"])
	launch["color"] = F13_AMBER
	put(launch)
	put(flip("Always on one target", "effectTarget", data["effectTarget"], desc = data["effectTarget"] ? "[data["effectTarget"]]" : "It lands on them, wherever you click"))

	card("cargo", "CARGO", "[data["numObjects"]] in the bay")
	var/list/bays = list()
	for(var/i in 1 to 4)
		bays += list(press("[i]", "bay[i]", lit = (data["bayNumber"] == i)))
	row("Bay", bays)
	row("", list(
		press("GO THERE", "teleportCentcom"),
		data["oldArea"] ? press("GO BACK", "teleportBack", desc = "To [data["oldArea"]]") : null,
		press("COUNT AGAIN", "refresh"),
		press("EMPTY IT", "clearBay")))
	put(flip("Keep what is launched", "launchClone", data["launchClone"], desc = "Only copies of it are sent"))
	put(flip("One thing at a time", "launchRandomItem", data["launchRandomItem"], desc = "A random one from the tile, instead of all of it"))
	row("Which tile of the bay", list(
		flip("IN ORDER", "launchOrdered", data["launchChoice"] == 1),
		flip("RANDOM", "launchRandomTurf", data["launchChoice"] == 2)))

	card("impact", "IMPACT")
	row("Explosion", list(
		flip("CUSTOM", "explosionCustom", data["explosionChoice"] == 1),
		flip("LARGEST", "explosionBus", data["explosionChoice"] == 2)))
	row("Damage", list(
		flip("CUSTOM", "damageCustom", data["damageChoice"] == 1),
		flip("GIB", "damageGib", data["damageChoice"] == 2)))
	put(flip("Hold whoever is below it", "effectStun", data["effectStun"]))
	put(flip("Takes off a limb", "effectLimb", data["effectLimb"]))
	put(flip("Takes out their organs", "effectOrgans", data["effectOrgans"]))

	card("flight", "FLIGHT")
	put(flip("Five at once", "effectBurst", data["effectBurst"]))
	put(flip("From any angle", "effectCircle", data["effectCircle"]))
	put(flip("Gone when it lands", "effectMissile", data["effectMissile"]))
	put(flip("Gone once it is open", "effectBluespace", data["effectBluespace"]))
	put(flip("No marker on the ground", "effectStealth", data["effectStealth"]))
	put(flip("No sound", "effectQuiet", data["effectQuiet"]))
	put(flip("Tell ghosts", "effectAnnounce", data["effectAnnounce"]))
	put(flip("Take things instead", "effectReverse", data["effectReverse"], desc = "It closes again with what is there, and brings that back"))
	if(data["effectReverse"])
		row("Brings it to [data["dropoff_turf"] ? "a place you picked" : "the bay"]", list(
			flip("PICK", "pickDropoffTurf", data["picking_dropoff_turf"]),
			data["dropoff_turf"] ? press("FORGET", "clearDropoffTurf") : null))

	card("look", "LOOK")
	put(flip("A name of its own", "effectName", data["effectName"]))
	var/static/list/looks = list(
		"STANDARD" = list("styleStandard", STYLE_STANDARD),
		"BLUESPACE" = list("styleBluespace", STYLE_BLUESPACE),
		"SYNDICATE" = list("styleSyndie", STYLE_SYNDICATE),
		"BLUE" = list("styleBlue", STYLE_BLUE),
		"CULT" = list("styleCult", STYLE_CULT),
		"MISSILE" = list("styleMissile", STYLE_MISSILE),
		"RED MISSILE" = list("styleSMissile", STYLE_RED_MISSILE),
		"BOX" = list("styleBox", STYLE_BOX),
		"FRUIT" = list("styleFruit", STYLE_FRUIT),
		"INVISIBLE" = list("styleInvisible", STYLE_INVISIBLE),
		"SEE-THROUGH" = list("styleSeeThrough", STYLE_SEETHROUGH))
	var/list/chips = list()
	for(var/look in looks)
		chips += list(press(look, looks[look][1], lit = (data["styleChoice"] == looks[look][2])))
	row("", chips)

	if(card("timing", "TIMING", open = FALSE))
		put(timer("Falls for", "fallDuration", data, 4))
		put(timer("Lands after", "landingDelay", data, 20))
		put(timer("Opens after", "openingDelay", data, 30))
		put(timer("Leaves after", "departureDelay", data, 30))
	if(card("sounds", "SOUNDS", open = FALSE))
		put(flip("Falling", "fallSound", data["fallingSound"]))
		put(flip("Landing", "landingSound", data["landingSound"]))
		put(flip("Opening", "openingSound", data["openingSound"]))
		put(flip("Leaving", "leavingSound", data["leavingSound"]))
		put(flip("A volume of their own", "soundVolume", data["soundVolume"]))

/// Pressing one asks for a time, or puts it back to normal if it isn't
/datum/f13_window/staff/panel/pod/proc/timer(text, action, list/data, normal)
	var/list/item = press(text, action, lit = (data[action] != normal))
	item["right"] = "[data[action] * 0.1] s"
	return item

#endif
