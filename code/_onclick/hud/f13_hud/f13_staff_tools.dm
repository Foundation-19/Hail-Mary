// The staff's tools: making things, looking at what anything is made of and changing it, and who may do what. Like in the other
// staff windows, what they do is still done by the topics that did it before.

/// Opens the variables of something. Returns FALSE if it can't.
/proc/f13_show_vars(who, thing)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal || (!islist(thing) && !istype(thing, /datum)))
		return FALSE
	var/datum/f13_window/staff/vars/page
	for(var/datum/f13_window/staff/vars/other in terminal.windows)
		if(other.get_subject() == thing)
			page = other
	if(!page)
		page = new
		page.exposed = !terminal.owner.holder
		page.look_at(thing)
	return !!terminal.open_window(page)
#else
	return FALSE
#endif

/// Opens the permissions, or brings them up to date. Returns FALSE if it can't.
/// * page - 1 is the log and 2 the ranks
/proc/f13_show_permissions(who, page, target, operation, skip)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal)
		return FALSE
	var/datum/f13_window/staff/permissions/window = locate() in terminal.windows
	if(!window)
		window = new
	else if(!page)
		page = window.at
	switch(page)
		if(1)
			page = "LOG"
			window.target = target
			window.operation = operation
			window.skip = text2num("[skip]") || 0
		if(2)
			page = "RANKS"
	window.stale = TRUE
	if(terminal.front != window)
		return !!terminal.open_window(window, page)
	window.at = page
	terminal.send()
	return TRUE
#else
	return FALSE
#endif

#ifdef F13_HUD_V13

// ---------------------------------------------------------------- making things

#define F13_MAX_MADE 100 // the topic doesn't make more at once either

/datum/f13_window/staff/create
	title = "CREATE"
	search = "Find anything by its name or path"
	big = TRUE
	rights = R_SPAWN
	/// What sort of thing is looked through, and where in that they are
	var/kind
	var/base
	/// What fits what is being looked for, and what that was
	var/list/found
	var/found_for
	var/where = "onfloor"
	var/count = 1
	var/facing = 0
	var/called = ""
	var/offset = "0,0,0"
	var/relative = TRUE

/datum/f13_window/staff/create/proc/get_kinds()
	var/static/list/kinds = list(
		"OBJECT" = /obj,
		"ITEM" = /obj/item,
		"CLOTHING" = /obj/item/clothing,
		"GUN" = /obj/item/gun,
		"STRUCTURE" = /obj/structure,
		"MACHINE" = /obj/machinery,
		"CREATURE" = /mob,
		"TURF" = /turf)
	return kinds

/// Everything of a kind, with what it can be found by. It is only put together once.
/datum/f13_window/staff/create/proc/get_catalog(path)
	var/static/list/catalogs = list()
	var/list/catalog = catalogs[path]
	if(!catalog)
		catalog = list()
		for(var/atom/thing as anything in typesof(path))
			catalog[thing] = "[initial(thing.name)] [thing]"
		catalogs[path] = catalog
	return catalog

/// The types right below one, and how many are below each of those
/datum/f13_window/staff/create/proc/get_below(path)
	var/static/list/known = list()
	var/list/below = known[path]
	if(!below)
		below = list()
		for(var/datum/thing as anything in subtypesof(path))
			if(initial(thing.parent_type) == path)
				below[thing] = length(typesof(thing)) - 1
		known[path] = below
	return below

/// What they made before, by ckey
/datum/f13_window/staff/create/proc/get_recent()
	var/static/list/recent = list()
	var/ckey = terminal.owner.ckey
	if(!recent[ckey])
		recent[ckey] = list()
	return recent[ckey]

/datum/f13_window/staff/create/proc/find()
	var/query = terminal.query
	var/wanted = "[kind]/[query]"
	if(found && found_for == wanted)
		return found
	found_for = wanted
	var/list/first = list()
	var/list/rest = list()
	var/list/catalog = get_catalog(get_kinds()[kind])
	for(var/path in catalog)
		var/text = catalog[path]
		if(!sought(text))
			continue
		if(findtext(text, query) == 1)
			first += path
		else
			rest += path
	found = first + rest
	return found

/datum/f13_window/staff/create/build()
	var/list/kinds = get_kinds()
	if(at && at != kind && kinds[at])
		kind = at
		base = kinds[kind]
	if(!kind)
		kind = kinds[1]
		base = kinds[kind]
	card("kinds")
	var/list/chips = list()
	for(var/name in kinds)
		var/list/chip = f13_item(name, "kind", name)
		chip["on"] = (name == kind)
		chips += list(chip)
	buttons("", chips)
	put_options()

	if(length(terminal.query))
		card("found", "FOUND", length(find()))
		put_things(found.Copy(1, min(length(found), F13_MAX_LINES) + 1), 2)
		if(!length(found))
			say("Nothing found.")
		else if(length(found) > F13_MAX_LINES)
			say("[length(found) - F13_MAX_LINES] more. Type more of the name to find it.")
		return

	var/list/recent = get_recent()
	if(length(recent) && card("recent", "MADE BEFORE"))
		put_things(recent, 2)
	card("browse", uppertext("[base]"))
	if(base != kinds[kind])
		put(f13_item("BACK", "into", type2parent(base), F13_AMBER))
	put_thing(base, TRUE)
	put_things(get_below(base))

/// Lists types. Those that are called the same are told apart by the last parts of their paths.
/datum/f13_window/staff/create/proc/put_things(list/paths, parts = 1)
	var/list/called_it = list()
	for(var/atom/thing as anything in paths)
		called_it["[initial(thing.name)]"]++
	for(var/atom/thing as anything in paths)
		var/list/path = splittext("[thing]", "/")
		var/ending = null
		if(called_it["[initial(thing.name)]"] > 1)
			ending = jointext(path.Copy(max(1, length(path) - parts + 1)), "/")
		put_thing(thing, FALSE, ending)

/datum/f13_window/staff/create/proc/put_thing(path, itself = FALSE, told_apart)
	var/atom/thing = path
	var/name = initial(thing.name)
	var/below = itself ? 0 : get_below_count(path)
	var/list/item = f13_item(html_encode(name || "nameless"), below ? "into" : null, below ? path : null, itself ? F13_DIM : F13_TEXT)
	item["desc"] = html_encode("[path]")
	item["chips"] = list(f13_item("CREATE", "make", path))
	if(below)
		told_apart = "[told_apart ? "[told_apart], " : ""][below] more"
	if(told_apart)
		item["right"] = told_apart
	put(item)

/datum/f13_window/staff/create/proc/get_below_count(path)
	var/static/list/counts = list()
	if(isnull(counts[path]))
		counts[path] = length(typesof(path)) - 1
	return counts[path]

/datum/f13_window/staff/create/proc/put_options()
	var/list/places = list("onfloor" = "WHERE YOU ARE", "inhand" = "IN YOUR HAND", "frompod" = "IN A SUPPLY POD")
	if(kind == "TURF")
		places = list("onfloor" = "WHERE YOU ARE")
	if(isatom(terminal.owner.holder.marked_datum))
		places["inmarked"] = "WHAT YOU MARKED"
	if(!places[where])
		where = "onfloor"
	card("how")
	put_picks("Put it", "where", places, where)
	var/list/item = f13_item("How many, up to [F13_MAX_MADE]", "count")
	item["input"] = "1"
	item["value"] = "[count]"
	item["number"] = TRUE
	item["max"] = 3
	item["auto"] = TRUE
	put(item)
	if(!card("more", "MORE OPTIONS", open = FALSE))
		return
	put_picks("Facing", "facing", list("0" = "AS USUAL", "[NORTH]" = "N", "[EAST]" = "E", "[SOUTH]" = "S", "[WEST]" = "W"), "[facing]")
	put_field("Its own name", "called", called, 100)
	put_field("Tiles away as x, y, z", "offset", offset, 20)
	item = f13_item("Count tiles from where you are", "relative")
	item["sw"] = relative
	put(item)

/datum/f13_window/staff/create/proc/put_picks(text, action, list/names, picked)
	var/list/chips = list()
	for(var/value in names)
		var/list/chip = f13_item(names[value], action, value)
		chip["on"] = (value == picked)
		chips += list(chip)
	buttons(text, chips)

/datum/f13_window/staff/create/proc/put_field(text, action, value, limit)
	put(f13_item(text, color = F13_DIM))
	var/list/item = f13_item("", action)
	item["input"] = text
	item["value"] = value
	item["max"] = limit
	item["auto"] = TRUE
	put(item)

/datum/f13_window/staff/create/act(action, arg, params, text)
	switch(action)
		if("kind")
			at = arg // not turn_to(), to look for the same among these
		if("into")
			base = arg
			if(length(terminal.query))
				terminal.query = ""
		if("where")
			where = arg
		if("count")
			count = clamp(round(text2num(text) || 1), 1, F13_MAX_MADE)
		if("facing")
			facing = text2num(arg)
		if("called")
			called = copytext_char(trim(text), 1, 101)
		if("offset")
			offset = copytext_char(replacetext(text, " ", ""), 1, 21)
		if("relative")
			relative = !relative
		if("make")
			var/list/recent = get_recent()
			recent -= arg
			recent.Insert(1, arg)
			if(length(recent) > 6)
				recent.len = 6
			follow(list(
				"object_list" = "[arg]",
				"object_count" = "[count]",
				"object_dir" = "[facing]",
				"object_name" = called,
				"object_where" = where,
				"offset" = offset,
				"offset_type" = relative ? "relative" : "absolute"))
		else
			return ..()
	return TRUE

#undef F13_MAX_MADE

// ---------------------------------------------------------------- what something is made of

#define F13_MAX_VARS 250

/datum/f13_window/staff/vars
	title = "VARIABLES"
	search = "Find a variable or value"
	big = TRUE
	/// Whether it is shown to someone who isn't staff. They can only look.
	var/exposed = FALSE
	/// What it is about: a list, or the reference and type of anything else. That way something that is being deleted can be looked at too.
	var/list/subject_list
	var/subject
	var/subject_type
	/// What they came from, each in a list
	var/list/history = list()
	/// What it has, which is only looked up once
	var/list/names
	var/list/options
	/// What clicking one does: edit, change (its type too), mass (everything of this type) or remove
	var/mode = "edit"

/datum/f13_window/staff/vars/usable()
	return exposed || !!terminal.owner.holder

/datum/f13_window/staff/vars/proc/get_subject()
	if(subject_list)
		return subject_list
	var/datum/D = subject && locate(subject)
	return (istype(D) && D.type == subject_type) ? D : null

/datum/f13_window/staff/vars/proc/look_at(thing)
	if(istype(thing, /datum/weakref))
		var/datum/weakref/reference = thing
		thing = reference.resolve() || thing
	if(subject_list || subject)
		history += list(list(subject_list || subject, subject_type))
		if(length(history) > 20)
			history.Cut(1, 2)
	show(thing)

/datum/f13_window/staff/vars/proc/show(thing)
	var/datum/D = thing
	subject_list = islist(thing) ? thing : null
	subject = islist(thing) ? null : REF(thing)
	subject_type = islist(thing) ? null : D.type
	names = null
	options = null
	mode = "edit"
	title = islist(thing) ? "LIST" : uppertext(copytext_char(f13_plain(html_encode("[thing]")) || "nameless", 1, 24))
	if(terminal)
		terminal.query = ""

/datum/f13_window/staff/vars/build()
	var/datum/D = get_subject()
	card("head")
	if(length(history))
		put(f13_item("BACK", "back", color = F13_AMBER))
	if(isnull(D))
		say("This doesn't exist any more.", F13_BADC)
		return
	if(subject_list)
		put(f13_item("A list", color = F13_AMBER, right = "[length(subject_list)] in it"))
	else
		put_head(D)
	if(!exposed)
		put_modes()
		put_options(D)
	if(subject_list)
		put_list()
	else
		put_vars(D)

/datum/f13_window/staff/vars/proc/put_head(datum/D)
	var/list/state = list()
	if(terminal.owner.holder?.marked_datum == D)
		state += "MARKED"
	if(D.gc_destroyed)
		state += "DELETED"
	if(D.datum_flags & DF_VAR_EDITED)
		state += "CHANGED BY STAFF"
	put(f13_item(html_encode("[D]" || "nameless"), color = F13_AMBER, right = state.Join(", ")))
	say("[D.type]")
	if(isatom(D))
		var/turf/T = get_turf(D)
		fact("Where", T ? html_encode(AREACOORD(T)) : "nowhere")
	if(istype(D, /datum/gas_mixture))
		var/datum/gas_mixture/air = D
		for(var/gas in air.get_gases())
			fact("[gas]", "[round(air.get_moles(gas), 0.01)] moles")

/datum/f13_window/staff/vars/proc/put_modes()
	var/list/chips = list()
	var/list/modes = subject_list ? list("edit" = "EDIT", "change" = "CHANGE TYPE", "remove" = "REMOVE") : list("edit" = "EDIT", "change" = "CHANGE TYPE", "mass" = "EDIT ALL OF THIS TYPE")
	for(var/id in modes)
		var/list/chip = f13_item(modes[id], "mode", id, (id == "mass" || id == "remove") ? F13_BADC : F13_TEXT)
		chip["on"] = (id == mode)
		chips += list(chip)
	buttons("Clicking one", chips)

/// What else can be done to it. Taken from the menu of the old window, which every type adds its own to.
/datum/f13_window/staff/vars/proc/get_options(datum/D)
	if(options)
		return options
	options = list()
	if(subject_list)
		options += list(list(
			"Add something" = list("[VV_HK_LIST_ADD]" = "1"),
			"Remove nulls" = list("[VV_HK_LIST_ERASE_NULLS]" = "1"),
			"Remove doubles" = list("[VV_HK_LIST_ERASE_DUPES]" = "1"),
			"Set its length" = list("[VV_HK_LIST_SET_LENGTH]" = "1"),
			"Shuffle" = list("[VV_HK_LIST_SHUFFLE]" = "1"),
			"Show to a player" = list("[VV_HK_EXPOSE]" = "1"),
			"Find references" = list("[VV_HK_VIEW_REFERENCES]" = "1")))
		return options
	var/regex/option = regex("value='\\?(\[^']*)'\[^>]*>(\[^<]*)<")
	var/list/group = list()
	for(var/entry in D.vv_get_dropdown())
		if(!option.Find(entry))
			continue
		if(findtext(option.group[2], "---") != 1) // these are the lines between them
			var/list/query = params2list(replacetext(option.group[1], "&amp;", "&"))
			query -= "admin_token"
			group[option.group[2]] = query
		else if(length(group))
			options += list(group)
			group = list()
	if(length(group))
		options += list(group)
	return options

/datum/f13_window/staff/vars/proc/put_options(datum/D)
	if(!card("options", "DO SOMETHING WITH IT", open = FALSE))
		return
	get_options(D)
	for(var/i in 1 to length(options))
		var/list/chips = list()
		for(var/name in options[i])
			chips += list(f13_item(uppertext(name), "option", list(i, name)))
		buttons("", chips)

/datum/f13_window/staff/vars/proc/get_names(datum/D)
	if(!names)
		names = list()
		for(var/name in D.vars)
			if(name != "vars" && D.can_vv_get(name))
				names += name
		names = sortList(names)
	return names

/datum/f13_window/staff/vars/proc/put_vars(datum/D)
	get_names(D)
	if(length(terminal.query))
		card("found", "FOUND")
		var/found = 0
		for(var/name in names)
			var/value = D.vars[name]
			if(!sought("[name] [islist(value) ? "" : value]"))
				continue
			if(++found > F13_MAX_VARS)
				break
			put_var(name, value)
		if(!found)
			say("Nothing found.")
		return
	var/list/rest = list()
	if(card("changed", "NOT AS USUAL"))
		for(var/name in names)
			var/value = D.vars[name]
			if(islist(value) || value == initial(D.vars[name]))
				rest += name
			else
				put_var(name, value)
	else
		rest = names
	if(card("rest", "EVERYTHING ELSE", length(rest), open = FALSE))
		for(var/i in 1 to min(length(rest), F13_MAX_VARS))
			put_var(rest[i], D.vars[rest[i]])
		if(length(rest) > F13_MAX_VARS)
			say("[length(rest) - F13_MAX_VARS] more. Type part of a name to find it.")

/datum/f13_window/staff/vars/proc/put_var(name, value)
	put(f13_item(name, exposed ? null : "use", name, right = describe(value, name)))

/datum/f13_window/staff/vars/proc/put_list()
	card("list")
	var/found = 0
	var/assoc = IS_NORMAL_LIST(subject_list)
	for(var/i in 1 to length(subject_list))
		var/key = subject_list[i]
		var/value = (assoc && IS_VALID_ASSOC_KEY(key)) ? subject_list[key] : null
		var/text = describe(key)
		var/right = isnull(value) ? null : describe(value)
		if(!sought("[text] [right]"))
			continue
		if(++found > F13_MAX_VARS)
			say("There is more. Type part of it to find it.")
			break
		put(f13_item("[i]. [text]", exposed ? null : "use", i, right = right))
	if(!found)
		say(length(subject_list) ? "Nothing found." : "There is nothing in it.")

/// What a value is, in a few words
/datum/f13_window/staff/vars/proc/describe(value, name)
	if(isnull(value))
		return "null"
	if(istext(value))
		return html_encode("\"[length_char(value) > 80 ? "[copytext_char(value, 1, 80)]..." : value]\"")
	if(isnum(value))
		var/list/flags = name && GLOB.bitfields[name]
		var/list/set_flags = list()
		for(var/flag in flags)
			if(value & flags[flag])
				set_flags += flag
		return length(set_flags) ? "[value]: [set_flags.Join(", ")]" : "[value]"
	if(islist(value))
		return "list of [length(value)]"
	if(istype(value, /datum))
		var/datum/D = value
		return html_encode((!length("[D]") || "[D]" == "[D.type]") ? "[D.type]" : "[D], [D.type]")
	return html_encode("[value]")

/datum/f13_window/staff/vars/act(action, arg, params, text)
	if(exposed && action != "back")
		return FALSE
	var/datum/D = get_subject()
	switch(action)
		if("back")
			while(length(history))
				var/list/last = history[length(history)]
				history.len--
				var/datum/thing = last[1]
				if(istext(thing))
					thing = locate(thing)
					if(thing?.type != last[2])
						continue
				show(thing)
				break
		if("mode")
			mode = arg
		if("option")
			var/list/group = (arg[1] <= length(options)) ? options[arg[1]] : null
			var/list/query = group && group[arg[2]]
			if(!query)
				return TRUE
			if(query["_src_"] == "holder")
				return ..("link", query)
			change(query)
		if("use")
			if(isnull(D))
				return TRUE
			if(subject_list)
				use_index(arg)
			else if(arg in get_names(D))
				use_var(D, arg)
		else
			return ..()
	return TRUE

/datum/f13_window/staff/vars/proc/use_var(datum/D, name)
	var/value = D.vars[name]
	switch(mode)
		if("edit")
			if(islist(value) || istype(value, /datum))
				look_at(value)
				return
			change(list("[VV_HK_BASIC_EDIT]" = "1", "[VV_HK_VARNAME]" = name))
		if("change")
			change(list("[VV_HK_BASIC_CHANGE]" = "1", "[VV_HK_VARNAME]" = name))
		if("mass")
			mode = "edit" // not something to do twice by accident
			change(list("[VV_HK_BASIC_MASSEDIT]" = "1", "[VV_HK_VARNAME]" = name))

/datum/f13_window/staff/vars/proc/use_index(index)
	if(index > length(subject_list))
		return
	var/key = subject_list[index]
	var/value = (IS_NORMAL_LIST(subject_list) && IS_VALID_ASSOC_KEY(key)) ? subject_list[key] : null
	switch(mode)
		if("edit")
			for(var/thing in list(value, key))
				if(islist(thing) || istype(thing, /datum))
					look_at(thing)
					return
			change(list("[VV_HK_LIST_EDIT]" = "1", "[VV_HK_VARNAME]" = "[index]"))
		if("change")
			change(list("[VV_HK_LIST_CHANGE]" = "1", "[VV_HK_VARNAME]" = "[index]"))
		if("remove")
			change(list("[VV_HK_LIST_REMOVE]" = "1", "[VV_HK_VARNAME]" = "[index]"))

/datum/f13_window/staff/vars/proc/change(list/query)
	set waitfor = FALSE
	var/client/C = terminal.owner
	var/thing = get_subject()
	if(isnull(thing) || !C.holder)
		return
	query = query.Copy()
	query["_src_"] = "vars"
	query["admin_token"] = C.holder.href_token
	if(!query["Vars"])
		query[VV_HK_TARGET] = REF(thing)
	C.view_var_Topic("", query)
	done()

#undef F13_MAX_VARS

// ---------------------------------------------------------------- who may do what

/// How many lines of the log are on a page
#define F13_LOG_PAGE 20

/datum/f13_window/staff/permissions
	title = "PERMISSIONS"
	search = "Find an admin or rank"
	rights = R_PERMISSIONS
	/// The ckey of the one that is open
	var/picked
	/// What the log shows, and how many pages of it were passed
	var/target
	var/operation
	var/skip = 0
	/// What the database said, and whether it has to be asked again
	var/list/lines
	var/total = 0
	var/list/lost
	var/list/unused
	var/stale = TRUE
	var/busy = FALSE

/datum/f13_window/staff/permissions/turn_to(page)
	..()
	stale = TRUE
	skip = 0

/datum/f13_window/staff/permissions/build()
	card("pages")
	var/list/chips = list()
	for(var/page in list("ADMINS", "LOG", "RANKS"))
		var/list/chip = f13_item(page, "page", page)
		chip["on"] = (page == (at || "ADMINS"))
		chips += list(chip)
	buttons("", chips)
	var/connected = SSdbcore.IsConnected()
	if(!connected)
		say("The database isn't connected, so what you change here lasts until the end of the round.")
	if(at == "LOG" || at == "RANKS")
		if(connected && stale && !busy)
			stale = FALSE
			busy = TRUE
			INVOKE_ASYNC(src, PROC_REF(look_up), at)
		if(at == "LOG")
			put_log()
		else
			put_ranks()
		return
	put_admins()

/datum/f13_window/staff/permissions/proc/put_admins()
	card("admins", "ADMINS", length(GLOB.admin_datums) + length(GLOB.deadmins))
	put(by_link("Add an admin", list("editrights" = "add"), rights))
	var/found = FALSE
	for(var/ckey in GLOB.admin_datums + GLOB.deadmins)
		var/datum/admins/holder = GLOB.admin_datums[ckey] || GLOB.deadmins[ckey]
		if(!holder?.rank || !sought("[ckey] [holder.rank.name]"))
			continue
		found = TRUE
		var/key = holder.owner?.key || ckey
		var/list/item = f13_item(key, "pick", ckey, holder.owner ? F13_TEXT : F13_DIM, holder.deadmined ? "[holder.rank.name], off duty" : holder.rank.name)
		item["on"] = (ckey == picked)
		put(item)
		if(ckey == picked)
			put_admin(holder, key)
	if(!found)
		say("Nothing found.")

/datum/f13_window/staff/permissions/proc/put_admin(datum/admins/holder, key)
	var/list/rows = list()
	var/list/kinds = list(
		"May" = rights2text(holder.rank.include_rights, " ", ""),
		"May not" = rights2text(holder.rank.exclude_rights, " ", ""),
		"May give others" = rights2text(holder.rank.can_edit_rights, " ", ""))
	for(var/kind in kinds)
		var/list/item = by_link("[kind]: [trim(kinds[kind]) || "nothing"]", list("editrights" = "permissions", "key" = key), rights)
		item["note"] = TRUE
		rows += list(item)
	var/list/chips = list(
		by_link("RANK", list("editrights" = "rank", "key" = key), rights),
		by_link("RIGHTS", list("editrights" = "permissions", "key" = key), rights),
		holder.deadmined ? by_link("PUT ON DUTY", list("editrights" = "activate", "key" = key), rights) : by_link("TAKE OFF DUTY", list("editrights" = "deactivate", "key" = key), rights),
		by_link("SYNC", list("editrights" = "sync", "key" = key), rights),
		f13_item("LOG", "log", ckey(key)),
		by_link("REMOVE", list("editrights" = "remove", "key" = key), rights))
	var/list/item = f13_item("")
	item["chips"] = chips
	rows += list(item)
	for(var/list/line as anything in rows)
		line["sub"] = TRUE
		put(line)

/datum/f13_window/staff/permissions/proc/put_log()
	card("filter")
	var/list/chips = list()
	for(var/kind in list("add admin", "remove admin", "change admin rank", "add rank", "remove rank", "change rank flags"))
		var/list/chip = f13_item(uppertext(kind), "operation", kind)
		chip["on"] = (kind == operation)
		chips += list(chip)
	buttons("Only", chips)
	if(target)
		buttons("About [target]", list(f13_item("SHOW EVERYONE", "log")))
	card("log", "LOG", total)
	if(busy)
		say("Looking...")
		return
	for(var/list/line as anything in lines)
		if(!sought(line.Join(" ")))
			continue
		put(f13_item("[line[3]]: [line[4]], [line[5]]", color = F13_AMBER, right = line[1]))
		say("[html_encode(f13_plain(line[6]))] (round [line[2]])")
	if(!length(lines))
		say("Nothing found.")
	var/pages = CEILING(total / F13_LOG_PAGE, 1)
	if(pages > 1)
		chips = list()
		if(skip > 0)
			chips += list(f13_item("NEWER", "skip", skip - 1))
		if(skip < pages - 1)
			chips += list(f13_item("OLDER", "skip", skip + 1))
		buttons("Page [skip + 1] of [pages]", chips)

/datum/f13_window/staff/permissions/proc/put_ranks()
	if(busy)
		card("busy")
		say("Looking...")
		return
	card("lost", "ADMINS WITH A RANK THAT IS GONE", length(lost))
	for(var/list/line as anything in lost)
		row("[line[1]]: [line[2]]", list(
			by_link("CHANGE", list("editrightsbrowsermanage" = "1", "editrightschange" = line[1]), rights),
			by_link("REMOVE", list("editrightsbrowsermanage" = "1", "editrightsremove" = line[1]), rights)))
	if(!length(lost))
		say("None.")
	card("unused", "RANKS NOBODY HAS", length(unused))
	for(var/list/line as anything in unused)
		row(line[1], list(by_link("REMOVE", list("editrightsbrowsermanage" = "1", "editrightsremoverank" = line[1]), rights)))
		say("May: [trim(rights2text(text2num(line[2]), " ", "")) || "nothing"]. May not: [trim(rights2text(text2num(line[3]), " ", "")) || "nothing"]. May give others: [trim(rights2text(text2num(line[4]), " ", "")) || "nothing"].")
	if(!length(unused))
		say("None.")

/datum/f13_window/staff/permissions/act(action, arg, params, text)
	switch(action)
		if("page")
			turn_to(arg == "ADMINS" ? null : arg)
			target = null
			operation = null
		if("pick")
			picked = (picked == arg) ? null : arg
		if("log")
			turn_to("LOG")
			target = arg
		if("operation")
			operation = (operation == arg) ? null : arg
			skip = 0
			stale = TRUE
		if("skip")
			skip = max(arg, 0)
			stale = TRUE
		else
			return ..()
	return TRUE

/datum/f13_window/staff/permissions/proc/look_up(page)
	if(page == "LOG")
		var/list/about = list("target" = target, "operation" = operation)
		var/list/counted = ask_database("SELECT COUNT(id) FROM [format_table_name("admin_log")] WHERE (:target IS NULL OR target = :target) AND (:operation IS NULL OR operation = :operation)", about, 1)
		total = length(counted) ? text2num(counted[1][1]) : 0
		lines = ask_database({"
			SELECT datetime, round_id,
				IFNULL((SELECT byond_key FROM [format_table_name("player")] WHERE ckey = adminckey), adminckey),
				operation, target, log
			FROM [format_table_name("admin_log")]
			WHERE (:target IS NULL OR target = :target) AND (:operation IS NULL OR operation = :operation)
			ORDER BY datetime DESC
			LIMIT :skip, :take
		"}, about + list("skip" = F13_LOG_PAGE * skip, "take" = F13_LOG_PAGE), 6)
	else
		var/admins = format_table_name("admin")
		var/ranks = format_table_name("admin_ranks")
		lost = ask_database("SELECT IFNULL((SELECT byond_key FROM [format_table_name("player")] AS p WHERE p.ckey = a.ckey), a.ckey), a.rank FROM [admins] AS a LEFT JOIN [ranks] AS r ON r.rank = a.rank WHERE r.rank IS NULL", list(), 2)
		unused = ask_database("SELECT r.rank, r.flags, r.exclude_flags, r.can_edit_flags FROM [ranks] AS r LEFT JOIN [admins] AS a ON a.rank = r.rank WHERE a.rank IS NULL", list(), 4)
	busy = FALSE
	done()

/// Waits for what the database says. Every line of it is a list.
/datum/f13_window/staff/permissions/proc/ask_database(sql, list/given, columns)
	. = list()
	var/datum/db_query/query = SSdbcore.NewQuery(sql, given)
	if(query.warn_execute())
		while(query.NextRow())
			var/list/line = list()
			for(var/i in 1 to columns)
				line += "[query.item[i]]"
			. += list(line)
	qdel(query)

#undef F13_LOG_PAGE

#endif
