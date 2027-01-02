// Build mode in the terminal. What its tools do is in code/modules/buildmode, this is where they are picked and set. It is open for
// as long as they are in build mode, and closing it is how they get out.

/// Brings the window up to date. Returns FALSE if there isn't one.
/proc/f13_show_build(client/who)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = who?.f13_terminal
	if(locate(/datum/f13_window/staff/create/builder) in terminal?.windows)
		terminal.send()
		return TRUE
#endif
	return FALSE

/proc/f13_close_build(client/who)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = who?.f13_terminal
	var/datum/f13_window/window = locate(/datum/f13_window/staff/create/builder) in terminal?.windows
	if(window)
		terminal.close_window(window)
#endif

#ifdef F13_HUD_V13

/datum/f13_window/staff/create/builder
	title = "BUILD"
	big = FALSE // they have to see what they are building
	search = null
	rights = R_BUILDMODE
	/// What is being placed, as a picture, and what that is of
	var/portrait
	var/portrait_of

/datum/f13_window/staff/create/builder/proc/get_mode()
	RETURN_TYPE(/datum/buildmode)
	var/datum/buildmode/B = terminal?.owner?.click_intercept
	return istype(B) ? B : null

/// Someone without rights can be let in, so this only looks at whether they are
/datum/f13_window/staff/create/builder/usable()
	return !!get_mode()

/datum/f13_window/staff/create/builder/Destroy()
	var/datum/buildmode/B = get_mode()
	. = ..()
	B?.quit()

/datum/f13_window/staff/create/builder/get_recent()
	var/static/list/recent = list()
	var/ckey = terminal.owner.ckey
	if(!recent[ckey])
		recent[ckey] = list()
	return recent[ckey]

/datum/f13_window/staff/create/builder/build()
	var/datum/buildmode/B = get_mode()
	search = null
	if(!B)
		return
	card("tools")
	var/list/chips = list()
	for(var/path in list(/datum/buildmode_mode/advanced, /datum/buildmode_mode/basic, /datum/buildmode_mode/copy, /datum/buildmode_mode/area_edit,
		/datum/buildmode_mode/varedit, /datum/buildmode_mode/throwing, /datum/buildmode_mode/boom, /datum/buildmode_mode/mapgen))
		var/datum/buildmode_mode/tool = path
		var/list/chip = f13_item(initial(tool.title), "tool", path)
		chip["on"] = (B.mode.type == path)
		chips += list(chip)
	buttons("", chips)
	say((B.mode.shape == "TILE" || !length(B.mode.shapes)) ? B.mode.help : "[B.mode.help] Click where it starts and where it ends.")
	var/list/line = f13_item(html_encode(B.told || (length(B.steps) ? "Last change" : "")), color = B.told_bad ? F13_BADC : F13_AMBER)
	if(length(B.steps))
		line["chips"] = list(f13_item("UNDO", "undo"))
	if(B.told || length(B.steps))
		put(line)
	B.mode.put_page(src)

/datum/f13_window/staff/create/builder/proc/put_shapes(datum/buildmode_mode/tool)
	var/list/names = list("TILE" = "ONE TILE", "LINE" = "LINE", "BOX" = "BOX", "OUTLINE" = "OUTLINE")
	var/list/picks = list()
	for(var/shape in tool.shapes)
		picks[shape] = names[shape]
	put_picks("Where", "shape", picks, tool.shape)

/datum/f13_window/staff/create/builder/proc/put_facing(list/more)
	var/list/picks = list("0" = "AS USUAL", "[NORTH]" = "N", "[EAST]" = "E", "[SOUTH]" = "S", "[WEST]" = "W")
	if(more)
		picks += more
	put_picks("Facing", "dir", picks, "[get_mode().build_dir]")

/datum/f13_window/staff/create/builder/put_thing(path, itself = FALSE, told_apart)
	var/atom/thing = path
	var/below = itself ? 0 : get_below_count(path)
	var/datum/buildmode_mode/advanced/tool = get_mode().mode
	var/picked = (istype(tool) && tool.objholder == path)
	var/list/item = f13_item(html_encode(initial(thing.name) || "nameless"), below ? "into" : "pick", path, picked ? F13_AMBER : F13_TEXT)
	item["desc"] = html_encode("[path]")
	if(below)
		item["chips"] = list(f13_item("PLACE", "pick", path))
		told_apart = "[told_apart ? "[told_apart], " : ""][below] more"
	if(told_apart)
		item["right"] = told_apart
	put(item)

/datum/f13_window/staff/create/builder/act(action, arg, params, text)
	var/datum/buildmode/B = get_mode()
	if(!B)
		return ..()
	switch(action)
		if("tool")
			B.change_mode(arg)
			terminal.query = ""
		if("shape")
			B.mode.set_shape(arg)
		if("dir")
			B.change_dir(text2num(arg))
		if("undo")
			undo()
		if("kind")
			kind = arg
			base = get_kinds()[kind]
		else
			if(!B.mode.page_act(src, action, arg, text))
				return ..()
	return TRUE

/datum/f13_window/staff/create/builder/proc/undo()
	set waitfor = FALSE
	get_mode().undo()

/// Puts what a tool needs to know in the window
/datum/buildmode_mode/proc/put_page(datum/f13_window/staff/create/builder/page)
	return

/// Does what was clicked there. Returns whether it knew what that was.
/datum/buildmode_mode/proc/page_act(datum/f13_window/staff/create/builder/page, action, arg, text)
	return FALSE

/datum/buildmode_mode/basic/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how")
	page.put_facing(list("[NORTHWEST]" = "WHOLE TILE"))

/datum/buildmode_mode/copy/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how")
	var/atom/original = stored?.resolve()
	page.fact("Copying", original ? html_encode("[original]") : "nothing yet")
	page.put_facing()

/datum/buildmode_mode/throwing/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how")
	var/atom/thing = thrown?.resolve()
	page.fact("Throwing", thing ? html_encode("[thing]") : "nothing yet")

// ---------------------------------------------------------------- placing

/datum/buildmode_mode/advanced/put_page(datum/f13_window/staff/create/builder/page)
	page.search = "Find anything by its name or path"
	page.card("how")
	if(objholder)
		var/atom/thing = objholder
		page.put_portrait(objholder)
		page.put(f13_item(html_encode(initial(thing.name) || "nameless"), color = F13_AMBER, right = html_encode("[objholder]")))
	page.put_shapes(src)
	page.put_facing()
	var/list/chips = list()
	for(var/name in list("THINGS", "CREATURES", "TILES"))
		var/list/chip = f13_item(name, "removes", name)
		chip["on"] = (name == "THINGS") ? remove_things : ((name == "CREATURES") ? remove_creatures : remove_floors)
		chips += list(chip)
	page.buttons("Removes", chips)
	page.put_finder()

/datum/buildmode_mode/advanced/page_act(datum/f13_window/staff/create/builder/page, action, arg, text)
	switch(action)
		if("removes")
			switch(arg)
				if("THINGS")
					remove_things = !remove_things
				if("CREATURES")
					remove_creatures = !remove_creatures
				if("TILES")
					remove_floors = !remove_floors
		if("pick")
			if(set_path(arg))
				BM.told = null
				var/list/recent = page.get_recent()
				recent -= arg
				recent.Insert(1, arg)
				if(length(recent) > 8)
					recent.len = 8
		else
			return FALSE
	return TRUE

/datum/f13_window/staff/create/builder/proc/put_portrait(path)
	if(portrait_of != path)
		portrait_of = path
		var/atom/thing = path
		portrait = initial(thing.icon) ? icon2base64(icon(initial(thing.icon), initial(thing.icon_state), SOUTH, 1)) : null
	if(portrait)
		pictures(list(portrait))

/// Everything there is, by name or by what is below what
/datum/f13_window/staff/create/builder/proc/put_finder()
	var/list/kinds = get_kinds()
	if(!kind)
		kind = kinds[1]
		base = kinds[kind]
	card("finder")
	var/list/picks = list()
	for(var/name in kinds)
		picks[name] = name
	put_picks("", "kind", picks, kind)
	if(length(terminal.query))
		find()
		put_things(found.Copy(1, min(length(found), F13_MAX_LINES) + 1), 2)
		if(!length(found))
			say("Nothing found.")
		else if(length(found) > F13_MAX_LINES)
			say("[length(found) - F13_MAX_LINES] more. Type more of the name to find it.")
		return
	var/list/recent = get_recent()
	if(length(recent) && card("recent", "PLACED BEFORE"))
		put_things(recent, 2)
	card("browse", uppertext("[base]"))
	if(base != kinds[kind])
		put(f13_item("BACK", "into", type2parent(base), F13_AMBER))
	put_thing(base, TRUE)
	put_things(get_below(base))

// ---------------------------------------------------------------- the others

/datum/buildmode_mode/area_edit/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how")
	page.fact("Painting with", storedarea ? html_encode(f13_plain(storedarea.name)) : "nothing yet")
	page.put_shapes(src)
	page.field("Name of a new area", "area", limit = F13_MAX_WRITTEN, button = "MAKE")

/datum/buildmode_mode/area_edit/page_act(datum/f13_window/staff/create/builder/page, action, arg, text)
	if(action != "area")
		return FALSE
	make_area(text)
	return TRUE

/datum/buildmode_mode/varedit/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how")
	page.put_field("Name of the variable", "variable", varholder || "", 60)
	if(varholder)
		page.buttons("Value: [html_encode(isnull(valueholder) ? "null" : "[valueholder]")]", list(f13_item("CHANGE", "value")))

/datum/buildmode_mode/varedit/page_act(datum/f13_window/staff/create/builder/page, action, arg, text)
	switch(action)
		if("variable")
			set_name(text)
		if("value")
			ask_value(BM.holder)
		else
			return FALSE
	return TRUE

/datum/buildmode_mode/boom/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how", "HOW MANY TILES IT REACHES")
	var/list/ranges = get_ranges()
	for(var/name in ranges)
		var/list/item = f13_item(ranges[name], "range", name)
		item["input"] = "none"
		item["value"] = (vars[name] < 0) ? "" : "[vars[name]]"
		item["number"] = TRUE
		item["max"] = 2
		item["auto"] = TRUE
		page.put(item)

/datum/buildmode_mode/boom/page_act(datum/f13_window/staff/create/builder/page, action, arg, text)
	if(action != "range")
		return FALSE
	set_range(arg, text2num(text))
	return TRUE

/datum/buildmode_mode/mapgen/put_page(datum/f13_window/staff/create/builder/page)
	page.card("how")
	var/list/generators = get_generators()
	for(var/name in generators)
		var/list/item = f13_item(html_encode(name), "generator", name)
		item["on"] = (generators[name] == generator_path)
		page.put(item)

/datum/buildmode_mode/mapgen/page_act(datum/f13_window/staff/create/builder/page, action, arg, text)
	if(action != "generator")
		return FALSE
	set_generator(arg)
	return TRUE

#endif
