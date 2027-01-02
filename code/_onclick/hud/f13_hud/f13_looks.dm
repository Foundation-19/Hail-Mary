// The LOOKS page of character setup. Each thing is a line that says what they have now. Clicking it unfolds what there is to
// choose from: pictures for what has a lot of kinds, buttons and colors for the rest. What they look like is next to it all along.
#ifdef F13_HUD_V13

/datum/f13_terminal
	/// Whether the page has what it needs to draw the pictures
	var/stocked = FALSE

/datum/f13_window/page/setup
	/// What is unfolded, if anything
	var/shown

/// Every kind there is of something that is chosen by its picture, by name
/proc/f13_styles(what)
	switch(what)
		if("hair")
			return GLOB.hair_styles_list
		if("beard")
			return GLOB.facial_hair_styles_list
		if("underwear")
			return GLOB.underwear_list
		if("undershirt")
			return GLOB.undershirt_list
		if("socks")
			return GLOB.socks_list

/// The number of the first picture of each state in an icon file, which is the one from the front. They are in rows from the top left.
/// * pages - gets it as an ordinary picture. BYOND only sends the first frame of a .dmi to a page.
/proc/f13_sheet_order(icon, list/pages)
	var/copy = "data/f13_sheet.png"
	fdel(copy)
	if(!fcopy(icon, copy)) // on a live server it is only in the .rsc
		return
	var/list/layout = rustg_dmi_read_metadata(copy)
	var/error = rustg_dmi_strip_metadata(copy)
	if(!islist(layout) || length(error))
		fdel(copy)
		return
	pages += fcopy_rsc(copy)
	fdel(copy)
	. = list()
	var/index = 0
	for(var/list/state as anything in layout["states"])
		if(isnull(.[state["name"]]))
			.[state["name"]] = index
		index += state["dirs"] * max(length(state["delays"]), 1)

/// What the page draws the pictures from, which is the same for everyone. Null if that can't be done (yet).
/proc/f13_gallery()
	var/static/list/made
	if(made || !SSassets?.transport)
		return made
	var/list/sheets = list('icons/mob/human_parts_greyscale.dmi')
	var/list/pages = list()
	var/list/orders = list(f13_sheet_order(sheets[1], pages))
	if(!orders[1])
		return
	var/list/gallery = list()
	for(var/model in list(MALE, FEMALE))
		var/letter = (model == MALE) ? "m" : "f"
		var/list/parts = list()
		for(var/part in list("r_leg_behind", "l_leg_behind", "chest_[letter]", "r_leg_front", "l_leg_front", "r_arm", "l_arm", "r_hand", "l_hand", "head_[letter]"))
			var/index = orders[1]["human_[part]"]
			if(!isnull(index))
				parts += index
		gallery[model] = parts
	for(var/what in list("hair", "beard", "underwear", "undershirt", "socks"))
		var/list/things = list()
		var/list/all = f13_styles(what)
		for(var/name in all)
			var/list/thing = list(name)
			things += list(thing)
			var/datum/sprite_accessory/kind = all[name]
			if(!istype(kind) || !kind.icon || !kind.icon_state)
				continue
			var/sheet = sheets.Find(kind.icon)
			if(!sheet)
				var/list/order = f13_sheet_order(kind.icon, pages)
				if(!order)
					continue
				sheets += kind.icon
				orders += list(order)
				sheet = length(sheets)
			var/index = orders[sheet][kind.icon_state]
			if(isnull(index))
				continue
			var/datum/sprite_accessory/underwear/clothes = kind
			thing += list(sheet - 1, index, (!istype(clothes) || clothes.has_color) ? 1 : 0)
		gallery[what] = things
	var/list/names = list()
	for(var/i in 1 to length(pages))
		names += "f13_looks_[i].png"
		SSassets.transport.register_asset(names[i], pages[i])
	gallery["sheets"] = names
	made = gallery
	return made

/// Sends the page the pictures, the first time they are needed. Returns FALSE if it has to do without.
/datum/f13_terminal/proc/stock()
	if(stocked)
		return TRUE
	var/list/gallery = terminal_ready && f13_gallery()
	if(!gallery)
		return FALSE
	stocked = TRUE
	SSassets.transport.send_assets(owner, gallery["sheets"])
	var/list/sent = gallery.Copy()
	var/list/sheets = list()
	for(var/name in gallery["sheets"])
		sheets += SSassets.transport.get_asset_url(name)
	sent["sheets"] = sheets
	owner << output(url_encode(json_encode(sent)), "f13_termwindow.f13_terminal:f13gallery")
	return TRUE

// ---------------------------------------------------------------- the page

/// What is kept about such a thing in the preferences: its kind and its color
/datum/f13_window/page/setup/proc/style_vars(what)
	var/static/list/kept = list(
		"hair" = list("hair_style", "hair_color"),
		"beard" = list("facial_hair_style", "facial_hair_color"),
		"underwear" = list("underwear", "undie_color"),
		"undershirt" = list("undershirt", "shirt_color"),
		"socks" = list("socks", "socks_color"),
		"eyes" = list(null, "left_eye_color"),
		"left eye" = list(null, "left_eye_color"),
		"right eye" = list(null, "right_eye_color"),
	)
	return kept[what]

/// The color of something, with the #
/datum/f13_window/page/setup/proc/paint_of(what)
	var/datum/preferences/prefs = terminal.owner.prefs
	switch(what)
		if("speech")
			. = prefs.features["chat_color"]
		if("gradient color")
			. = prefs.features_override["grad_color"]
		if("skin")
			. = prefs.use_custom_skin_tone ? prefs.skin_tone : (GLOB.skin_tones[prefs.skin_tone] || (prefs.pref_species.use_skintones ? null : "#b3a28c"))
		else
			. = prefs.vars[style_vars(what)[2]]
	. = f13_color((copytext(.,1,2) == "#") ? . : "#[.]") || "#ffffff"

/// A line below the one that is unfolded
/datum/f13_window/page/setup/proc/put_sub(list/item)
	item["sub"] = TRUE
	put(item)

/datum/f13_window/page/setup/proc/put_picker(what)
	var/list/item = f13_item("", "paint", what)
	item["swatches"] = TRUE
	item["live"] = list("color" = paint_of(what))
	put_sub(item)

/// Something that only has a color
/datum/f13_window/page/setup/proc/put_paint(name, what)
	var/list/item = f13_item(name, "show", what)
	item["swatch"] = paint_of(what)
	item["on"] = (shown == what)
	put(item)
	if(shown == what)
		put_picker(what)

/// Something they choose by its picture
/datum/f13_window/page/setup/proc/put_style(name, what)
	var/datum/preferences/prefs = terminal.owner.prefs
	var/now = prefs.vars[style_vars(what)[1]]
	var/pictured = terminal.stock()
	var/static/list/links = list("hair" = "hair_style", "beard" = "facial_hair_style")
	var/list/item = f13_item(name, pictured ? "show" : "link", pictured ? what : list("preference" = links[what] || what, "task" = "input"), right = "[now]")
	item["on"] = (shown == what)
	var/list/chips = list(f13_item("\u2039", "step", list(what, -1)), f13_item("\u203a", "step", list(what, 1)))
	var/datum/sprite_accessory/kind = f13_styles(what)[now]
	var/datum/sprite_accessory/underwear/clothes = kind
	if(istype(kind) && kind.icon_state && (!istype(clothes) || clothes.has_color))
		var/list/chip = f13_item("COLOR", "show", "[what] color")
		chip["on"] = (shown == "[what] color")
		chip["paint"] = paint_of(what)
		chips += list(chip)
	else if(shown == "[what] color")
		shown = null
	item["chips"] = chips
	put(item)
	if(shown == "[what] color")
		put_picker(what)
	if(shown == what && pictured)
		item = f13_item("", "pick", what)
		item["gallery"] = what
		item["live"] = list("on" = "[now]", "tint" = paint_of(what), "skin" = paint_of("skin"), "body" = (prefs.features["body_model"] == FEMALE) ? FEMALE : MALE)
		put_sub(item)

/// Something they choose by name. Unfolds if there are too many of them to always be there.
/datum/f13_window/page/setup/proc/put_names(name, what, list/names, now, folded = FALSE)
	var/list/chips = list()
	for(var/each in names)
		var/list/chip = f13_item(names[each] || "[each]", "set", list(what, each))
		chip["on"] = (each == now)
		chips += list(chip)
	if(!folded)
		buttons(name, chips)
		return
	var/list/item = f13_item(name, "show", what, right = names[now] || "[now]")
	item["on"] = (shown == what)
	put(item)
	if(shown == what)
		put_sub(list("text" = "", "chips" = chips))

/datum/f13_window/page/setup/proc/put_gender(datum/preferences/prefs)
	put_names("Gender", "gender", list(MALE = "Male", FEMALE = "Female", PLURAL = "Non-binary", NEUTER = "Object"), prefs.gender)

/datum/f13_window/page/setup/proc/build_looks(datum/preferences/prefs)
	var/datum/species/species = prefs.pref_species
	var/list/traits = species.species_traits

	card("looks/head", "HEAD")
	if(HAIR in traits)
		put_style("Hair", "hair")
		put_names("Hair fade", "gradient", f13_same(GLOB.hair_gradients), prefs.features_override["grad_style"], TRUE)
		if(prefs.features_override["grad_style"] && prefs.features_override["grad_style"] != "None")
			put_paint("Fade color", "gradient color")
		put_style("Beard", "beard")
	if(!(NOEYES in traits) && (EYECOLOR in traits))
		if(prefs.left_eye_color != prefs.right_eye_color)
			prefs.split_eye_colors = TRUE
		if(prefs.split_eye_colors)
			put_paint("Left eye", "left eye")
			put_paint("Right eye", "right eye")
		else
			put_paint("Eyes", "eyes")
		var/list/item = f13_item("Eyes of two colors", "split")
		item["sw"] = !!prefs.split_eye_colors
		put(item)

	card("looks/body", "BODY")
	put_gender(prefs)
	if(prefs.gender != NEUTER && species.sexes)
		put_names("Shape", "body_model", list(MALE = "Masculine", FEMALE = "Feminine"), prefs.features["body_model"])
	if(species.use_skintones)
		var/list/chips = list()
		for(var/tone in GLOB.skin_tones - GLOB.nonstandard_skin_tones)
			var/list/chip = f13_item("", "set", list("skin", tone))
			chip["paint"] = GLOB.skin_tones[tone]
			chip["on"] = (!prefs.use_custom_skin_tone && prefs.skin_tone == tone)
			chips += list(chip)
		if(CONFIG_GET(flag/allow_custom_skintones))
			var/list/chip = f13_item("OTHER", "show", "skin")
			chip["on"] = (prefs.use_custom_skin_tone || shown == "skin")
			chips += list(chip)
		buttons("Skin", chips)
		if(shown == "skin")
			put_picker("skin")
	if(length(GLOB.roundstart_race_names) > 1)
		put(f13_item("Species", "link", list("preference" = "species", "task" = "input"), right = species.name))
	if(length(species.allowed_limb_ids))
		if(!(prefs.chosen_limb_id in species.allowed_limb_ids))
			prefs.chosen_limb_id = species.limbs_id || species.id
		put_names("Build", "build", f13_same(species.allowed_limb_ids), prefs.chosen_limb_id)
	if(CONFIG_GET(number/body_size_min) != CONFIG_GET(number/body_size_max))
		var/size = prefs.features["body_size"]
		var/list/item = f13_item("Size", right = "[round(size * 100, 1)]%[body_size_slowdown(size) ? ", slower" : ""]")
		item["chips"] = list(f13_item("\u2039", "step", list("size", -1)), f13_item("\u203a", "step", list("size", 1)))
		put(item)
	build_limbs(prefs)
	put_paint("Color of your speech", "speech")

	card("looks/clothes", "UNDER AND ON YOUR CLOTHES")
	if(!(NO_UNDERWEAR in traits))
		put_style("Underwear", "underwear")
		put_style("Undershirt", "undershirt")
		put_style("Socks", "socks")
	put_names("Bag", "bag", f13_same(GLOB.backbaglist), prefs.backbag, TRUE)
	put_names("Uniform", "suit", list(PREF_SUIT = "Trousers", PREF_SKIRT = "Skirt"), prefs.jumpsuit_style)

	card("looks/chance", "CHANCE AND SCARS")
	buttons("Roll", list(
		asking("EVERYTHING", "Replace all of your looks with random ones?", "link", list("preference" = "all", "task" = "random")),
		f13_item("HAIR", "roll", "hair"),
		f13_item("BEARD", "roll", "beard"),
		f13_item("UNDERWEAR", "roll", "clothes")))
	var/list/item = f13_item("New random looks every round", "link", list("preference" = "all"))
	item["sw"] = !!prefs.be_random_body
	put(item)
	if((HAS_FLESH in traits) || (HAS_BONE in traits))
		item = f13_item("Scars stay between rounds", "link", list("preference" = "persistent_scars"))
		item["sw"] = !!prefs.persistent_scars
		put(item)
		put(asking("Remove every scar", "Remove the scars of this character?", "link", list("preference" = "clear_scars")))

	card("looks/text", "WHAT OTHERS READ ABOUT YOU")
	put_text("When they look at you", "How you look, dress and carry yourself", "flavor_text", prefs)
	put_text("When you are a robot", "The same for your life as a machine", "silicon_flavor_text", prefs)
	put_text("Out of character", "What they should know before they play with you", "ooc_notes", prefs)

/datum/f13_window/page/setup/proc/put_text(name, placeholder, feature, datum/preferences/prefs)
	put(f13_item(name, color = F13_DIM))
	kept_field("", placeholder, "write", feature, html_decode(prefs.features[feature]), MAX_FLAVOR_LEN, TRUE)

/datum/f13_window/page/setup/proc/build_limbs(datum/preferences/prefs)
	var/static/list/names = list(BODY_ZONE_L_ARM = "Left arm", BODY_ZONE_R_ARM = "Right arm", BODY_ZONE_L_LEG = "Left leg", BODY_ZONE_R_LEG = "Right leg")
	var/static/list/kinds = list(LOADOUT_LIMB_NORMAL = "OWN", LOADOUT_LIMB_PROSTHETIC = "METAL", LOADOUT_LIMB_AMPUTATED = "GONE")
	var/list/other = list()
	for(var/zone in names)
		if(prefs.modified_limbs[zone])
			other += lowertext(names[zone])
	var/list/item = f13_item("Limbs", "show", "limbs", right = length(other) ? "[english_list(other)]" : "all your own")
	item["on"] = (shown == "limbs")
	put(item)
	if(shown != "limbs")
		return
	for(var/zone in names)
		var/list/now = prefs.modified_limbs[zone]
		var/list/chips = list()
		for(var/kind in kinds)
			var/list/chip = f13_item(kinds[kind], "limb", list(zone, kind))
			chip["on"] = (kind == (now ? now[1] : LOADOUT_LIMB_NORMAL))
			chips += list(chip)
		put_sub(list("text" = names[zone], "chips" = chips))
		if(now?[1] != LOADOUT_LIMB_PROSTHETIC)
			continue
		chips = list()
		for(var/make in list("prosthetic") + GLOB.prosthetic_limb_types)
			var/list/chip = f13_item((make == "prosthetic") ? "plain" : make, "limb", list(zone, LOADOUT_LIMB_PROSTHETIC, make))
			chip["on"] = (now[2] == make)
			chips += list(chip)
		put_sub(list("text" = "", "chips" = chips))

/// A list of names for put_names() that are shown as they are
/proc/f13_same(list/names)
	. = list()
	for(var/name in names)
		.["[name]"] = "[name]"

// ---------------------------------------------------------------- changing it

/// Returns TRUE if this was about their looks
/datum/f13_window/page/setup/proc/change_looks(action, arg, text)
	var/datum/preferences/prefs = terminal.owner.prefs
	switch(action)
		if("show")
			shown = (shown == arg) ? null : arg
			return TRUE
		if("write")
			prefs.features[arg] = trim(html_encode(strip_html_simple(text, MAX_FLAVOR_LEN)), MAX_FLAVOR_LEN)
			return TRUE
		if("name")
			var/name = reject_bad_name(text)
			if(name)
				prefs.real_name = name
				var/mob/dead/new_player/player = terminal.owner.mob
				if(istype(player))
					player.new_player_panel()
			else
				to_chat(terminal.owner, span_warning("A name has 2 to [MAX_NAME_LEN] letters, and nothing else but -, ' and dots."))
				terminal.last_state = null // the page has to put the old one back
			return TRUE
		if("age")
			var/age = text2num(text)
			if(age)
				prefs.age = clamp(round(age), AGE_MIN, AGE_MAX)
			terminal.last_state = null
			return TRUE
		if("pick")
			if(!(text in f13_styles(arg)))
				return TRUE
			prefs.vars[style_vars(arg)[1]] = text
		if("step")
			if(arg[1] == "size") // by one row of pixels
				var/size = RESIZE_DEFAULT_SIZE + (body_size_rows(prefs.features["body_size"]) + arg[2]) / HUMAN_SPRITE_HEIGHT
				prefs.features["body_size"] = clamp(round(size, 0.01), CONFIG_GET(number/body_size_min), CONFIG_GET(number/body_size_max))
				INVOKE_ASYNC(src, PROC_REF(dress))
				return TRUE
			var/list/all = f13_styles(arg[1])
			var/which = style_vars(arg[1])[1]
			var/index = all.Find(prefs.vars[which]) + arg[2]
			prefs.vars[which] = all[(index < 1) ? length(all) : ((index > length(all)) ? 1 : index)]
		if("roll")
			switch(arg)
				if("hair")
					prefs.hair_style = random_hair_style(prefs.gender)
					prefs.hair_color = random_short_color()
				if("beard")
					prefs.facial_hair_style = random_facial_hair_style(prefs.gender)
					prefs.facial_hair_color = random_short_color()
				if("clothes")
					prefs.underwear = random_underwear(prefs.gender)
					prefs.undershirt = random_undershirt(prefs.gender)
					prefs.socks = random_socks()
					prefs.undie_color = random_short_color()
					prefs.shirt_color = random_short_color()
					prefs.socks_color = random_short_color()
		if("split")
			prefs.split_eye_colors = !prefs.split_eye_colors
			prefs.right_eye_color = prefs.left_eye_color
		if("paint")
			var/color = f13_color(text)
			if(!color || !paint(arg, color))
				terminal.last_state = null
				return TRUE
			if(arg == "speech")
				return TRUE
		if("set")
			if(!set_name(arg[1], arg[2]))
				return TRUE
		if("limb")
			if(arg[2] == LOADOUT_LIMB_NORMAL)
				prefs.modified_limbs -= arg[1]
			else if(arg[2] == LOADOUT_LIMB_PROSTHETIC)
				prefs.modified_limbs[arg[1]] = list(arg[2], (length(arg) > 2) ? arg[3] : "prosthetic")
			else
				prefs.modified_limbs[arg[1]] = list(arg[2])
		else
			return FALSE
	INVOKE_ASYNC(src, PROC_REF(dress))
	return TRUE

/// Returns whether it can have that color
/datum/f13_window/page/setup/proc/paint(what, color)
	var/datum/preferences/prefs = terminal.owner.prefs
	var/plain = sanitize_hexcolor(color, 6)
	switch(what)
		if("speech")
			prefs.features["chat_color"] = plain
		if("gradient color")
			prefs.features_override["grad_color"] = plain
		if("skin")
			if(!CONFIG_GET(flag/allow_custom_skintones))
				return FALSE
			if(ReadHSV(RGBtoHSV(color))[3] < ReadHSV("#333333")[3])
				to_chat(terminal.owner, span_warning("Your skin can't be that dark."))
				return FALSE
			prefs.use_custom_skin_tone = TRUE
			prefs.skin_tone = color
		if("eyes")
			prefs.left_eye_color = plain
			prefs.right_eye_color = plain
		else
			prefs.vars[style_vars(what)[2]] = plain
	return TRUE

/datum/f13_window/page/setup/proc/set_name(what, name)
	var/datum/preferences/prefs = terminal.owner.prefs
	switch(what)
		if("gender")
			if(name == prefs.gender)
				return FALSE
			prefs.gender = name
			switch(name)
				if(PLURAL)
					prefs.features["body_model"] = pick(MALE, FEMALE)
				if(NEUTER)
					prefs.features["body_model"] = MALE
				else
					prefs.features["body_model"] = name
		if("body_model")
			prefs.features["body_model"] = name
		if("gradient")
			prefs.features_override["grad_style"] = name
		if("skin")
			prefs.use_custom_skin_tone = FALSE
			prefs.skin_tone = name
			if(shown == "skin")
				shown = null
		if("build")
			prefs.chosen_limb_id = name
		if("bag")
			prefs.backbag = name
		if("suit")
			prefs.jumpsuit_style = name
	return TRUE

#endif
