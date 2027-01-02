// Questions with more than one answer: a form, a list of switches or values, and a file. Whatever asked waits for them, like it
// does for f13_ask_text() and the others.

/// Asks for a file. BYOND can only get one from the player's computer by asking for it itself, but that happens after the terminal
/// has said what it is for, and isn't needed for one they used before or, for staff, one that is in the game.
/// * kind - "sound", "icon" or "file"
/// * folder - where in the game it can be found
/proc/f13_ask_file(user, kind = "file", message, title, folder)
	if(kind == "sound" && !folder)
		folder = "sound/"
	var/list/told = f13_ask(user, "file", message, title, extra = list("file_kind" = kind, "folder" = folder))
#ifdef F13_HUD_V13
	if(told)
		if(told[1] != F13_BROWSE)
			return told[1]
		var/picked = f13_browse_file(user, kind, message, title)
		var/datum/f13_terminal/terminal = f13_owner(user)
		if(picked && terminal)
			var/list/recent = terminal.recent_files[kind] || list()
			recent -= picked
			recent.Insert(1, picked)
			recent.len = min(length(recent), 5)
			terminal.recent_files[kind] = recent
		return picked
#endif
	return f13_browse_file(user, kind, message, title)

/proc/f13_browse_file(mob/user, kind, message, title)
	user = f13_client(user) || user
	switch(kind)
		if("sound")
			return input(user, message, title) as null|sound
		if("icon")
			return input(user, message, title) as null|icon
	return input(user, message, title) as null|file

/// Shows the settings for something in one page, and waits until they are right. The settings are those of presentpreflikepicker().
/// Returns null if it can't.
/proc/f13_form(who, title, list/settings, button)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal)
		return null
	var/datum/f13_window/ask/form/form = new
	form.title = uppertext(title)
	form.settings = settings
	form.button = button
	var/agreed = form.wait_on(terminal)
	return list("button" = (agreed ? 1 : 0), "settings" = form.settings)
#else
	return null
#endif

/// Shows switches, or values to fill in, and waits. They are those of presentpicker(). Returns null if it can't.
/proc/f13_ask_values(who, title, list/values, switches, save = "Save")
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal)
		return null
	var/datum/f13_window/ask/values/window = new
	window.message = f13_plain(replacetext("[title]", "<br>", " "))
	window.title = window.message
	window.switches = switches
	window.save = save
	window.names = list()
	window.answers = list()
	window.locked = list()
	for(var/list/value as anything in values)
		var/name = value["name"]
		window.names += name
		window.answers[name] = switches ? !!value["checked"] : value["value"]
		if(!isnull(value["allowed_edit"]) && !value["allowed_edit"])
			window.locked[name] = TRUE
	var/list/told = list()
	if(!window.wait_on(terminal))
		return list("button" = 2, "values" = told)
	for(var/name in window.names)
		if(!switches || window.answers[name])
			told[name] = switches ? "on" : "[window.answers[name]]"
	return list("button" = 1, "values" = told)
#else
	return null
#endif

#ifdef F13_HUD_V13

/datum/f13_terminal
	/// What they picked from their computer before, by kind, the last one first
	var/list/recent_files = list()

/// Opens it and waits for it to be closed. Returns what was answered.
/datum/f13_window/ask/proc/wait_on(datum/f13_terminal/terminal)
	asked = WEAKREF(terminal.owner.mob)
	terminal.open_window(src)
	UNTIL(done)
	return answer

/// Closes it, and has the terminal wait a moment in case there is something else to ask
/datum/f13_window/ask/proc/finish()
	var/datum/f13_terminal/asker = terminal
	asker.hold_until = world.time + 2
	addtimer(CALLBACK(asker, TYPE_PROC_REF(/datum/f13_terminal, send)), 3, TIMER_UNIQUE | TIMER_OVERRIDE)
	qdel(src)

// ---------------------------------------------------------------- a form

/datum/f13_window/ask/form
	title = "SETTINGS"
	small = FALSE
	big = TRUE
	var/list/settings
	var/button = "START"
	/// The picture of what it will look like, if there is one, and how often that was made
	var/picture
	var/pictures = 0
	var/drawn = FALSE

/datum/f13_window/ask/form/build()
	if(!drawn)
		drawn = TRUE
		INVOKE_ASYNC(src, PROC_REF(draw))
	if(picture)
		card("picture")
		put(list("text" = "", "img" = list(picture)))
	card("settings")
	var/list/main = settings["mainsettings"]
	for(var/key in main)
		var/list/setting = main[key]
		var/value = setting["value"]
		var/list/item
		switch(setting["type"])
			if("boolean")
				item = f13_item(setting["desc"], "flip", key)
				item["sw"] = (value == "Yes")
			if("number", "string")
				put(f13_item(setting["desc"], color = F13_DIM))
				item = f13_item("", "write", key)
				item["input"] = (setting["type"] == "number") ? "Number" : "Nothing"
				item["value"] = html_decode("[value]")
				item["max"] = (setting["type"] == "number") ? 12 : MAX_MESSAGE_LEN
				item["auto"] = TRUE
				if(setting["type"] == "number")
					item["number"] = TRUE
			if("color")
				item = f13_item(setting["desc"], "pick", key, right = value)
				item["swatch"] = value
			else
				item = f13_item(setting["desc"], "pick", key, right = "[value]")
		put(item)
	card("start")
	buttons("", list(f13_item(uppertext(button), "start"), f13_item("CANCEL", "cancel")))

/datum/f13_window/ask/form/act(action, arg, params, text)
	var/list/setting = (arg in settings["mainsettings"]) ? settings["mainsettings"][arg] : null
	switch(action)
		if("start")
			answer = TRUE
			finish()
			return TRUE
		if("cancel")
			finish()
			return TRUE
		if("flip")
			if(setting)
				setting["value"] = (setting["value"] == "Yes") ? "No" : "Yes"
				changed(setting)
		if("write")
			if(setting)
				if(setting["type"] == "number")
					var/number = text2num(text)
					if(!isnull(number))
						setting["value"] = number
				else
					setting["value"] = html_encode(copytext_char(trim(text), 1, MAX_MESSAGE_LEN))
				changed(setting)
		if("pick")
			if(setting)
				INVOKE_ASYNC(src, PROC_REF(pick_value), setting)
		else
			return FALSE
	return TRUE

/datum/f13_window/ask/form/proc/pick_value(list/setting)
	var/who = terminal.owner
	var/value
	switch(setting["type"])
		if("color")
			value = f13_ask_color(who, setting["desc"], title, setting["value"])
		if("ckey")
			value = f13_ask_list(who, setting["desc"], title, list("none") + GLOB.directory, setting["value"])
		if("datum")
			var/path = text2path("[setting["path"]]")
			var/list/found = make_types_fancy(setting["subtypesonly"] ? subtypesof(path) : typesof(path))
			var/picked = f13_ask_list(who, setting["desc"], title, found)
			value = picked && "[found[picked]]"
	if(isnull(value) || QDELETED(src))
		return
	setting["value"] = value
	changed(setting)
	terminal.send()

/// What one of them is can decide what the others are
/datum/f13_window/ask/form/proc/changed(list/setting)
	var/datum/callback/callback = setting["callback"]
	if(callback)
		settings = callback.Invoke(settings) || settings
		drawn = FALSE

/datum/f13_window/ask/form/proc/draw()
	var/datum/callback/callback = settings["preview_callback"]
	var/icon/drawing = callback?.Invoke(settings)
	if(!drawing || QDELETED(src))
		return
	picture = "f13form[ckey(REF(src))]-[++pictures].png"
	terminal.owner << browse_rsc(drawing, picture)
	terminal.send()

// ---------------------------------------------------------------- switches and values

/datum/f13_window/ask/values
	var/switches = TRUE
	var/save = "Save"
	var/list/answers
	/// The ones that can't be changed
	var/list/locked

/datum/f13_window/ask/values/build()
	card("values")
	var/list/head = f13_item(message, color = F13_AMBER)
	head["note"] = TRUE
	head["chips"] = list(f13_item(uppertext(save), "save"), f13_item("CANCEL", "cancel"))
	put(head)
	for(var/name in names)
		if(!switches)
			put(f13_item(name, color = F13_DIM))
			var/list/item = f13_item("", "write", name)
			item["input"] = name
			item["value"] = "[answers[name]]"
			item["max"] = 60
			item["auto"] = TRUE
			put(item)
		else if(locked[name])
			put(f13_item(name, color = F13_DIM, right = answers[name] ? "ON" : "OFF"))
		else
			var/list/item = f13_item(name, "flip", name)
			item["sw"] = answers[name]
			put(item)

/datum/f13_window/ask/values/act(action, arg, params, text)
	switch(action)
		if("save")
			answer = TRUE
			finish()
		if("cancel")
			finish()
		if("flip")
			if((arg in names) && !locked[arg])
				answers[arg] = !answers[arg]
		if("write")
			if((arg in names) && !locked[arg])
				answers[arg] = copytext_char(trim(text), 1, 61)
		else
			return FALSE
	return TRUE

#endif
