// Fallout 13 HUD v13: restyles and extends /datum/hud/human. Inventory, hands and zone
// targeting stay on the existing screen objects, so their click logic is unchanged.
#ifdef F13_HUD_V13

/// The vitals are redrawn once in this many ticks of the HUD
#define F13_VITALS_INTERVAL 3

/// A place on a side panel, in pixels from the bottom left of its art. The panels are map controls of their own, beside the game.
#define F13_GEAR(X, Y) f13_loc("f13_gear", X + 5, Y + 5)
#define F13_VITALS(X, Y) f13_loc("f13_vitals", X + 2, Y + 5)

/// BYOND sizes a map from the tile part of a screen_loc, so the offset is always written as whole tiles plus 0-31 pixels
/proc/f13_loc(panel, x, y)
	return "[panel]:[round(x / 32) + 1]:[x % 32],[round(y / 32) + 1]:[y % 32]"

/// Moves a position made by f13_loc
/proc/f13_nudge(loc, dx, dy)
	var/static/regex/parts = regex(@"^(\w+):(\d+):(\d+),(\d+):(\d+)$")
	if(!parts.Find(loc))
		return loc
	return f13_loc(parts.group[1], (text2num(parts.group[2]) - 1) * 32 + text2num(parts.group[3]) + dx, (text2num(parts.group[4]) - 1) * 32 + text2num(parts.group[5]) + dy)

// Without a side panel, its controls sit on a smaller plate over the map: the dock at the bottom for the gear panel's, and the
// rail on the right for the vitals'. These are places on those plates.

/// A place on the map, in pixels from the left of `column` and from the bottom
/proc/f13_map_loc(column, x, y)
	var/tiles = round(x / 32)
	return "[column][tiles < 0 ? "" : "+"][tiles]:[x - tiles * 32],SOUTH+[round(y / 32)]:[y % 32]"

/proc/f13_dock_loc(x, y)
	return f13_map_loc("CENTER", x - 97, y + 5) // 226 wide, centred

/// The rail stands at the right edge, on top of the dock if the map is too narrow to have them side by side
/// * columns - how many of those can be seen
/proc/f13_rail_loc(x, y, columns, docked = FALSE)
	return f13_map_loc("EAST", x - 38, y + ((docked && columns < 11.5) ? 67 : 5)) // 68 wide

/proc/f13_ui_hand_position(i)
	return (i % 2) ? F13_GEAR(5, 259) : F13_GEAR(77, 259)

/mob/living/carbon/human/get_hand_screen_loc(i)
	var/datum/hud/human/hud = hud_used
	if(!istype(hud))
		return ..()
	if(i > 2) // extra hands sit over the map, above the dock and a gun's controls on that
		return hud.f13_inset("CENTER+[(i % 2) ? -1 : 0]:16,SOUTH+[round((i - 1) / 2) + 1]:20")
	if(hud.f13_hidden() & F13_PANEL_GEAR)
		return hud.f13_inset(f13_dock_loc((i % 2) ? 60 : 132, 4))
	return f13_ui_hand_position(i)

/datum/hud/human
	var/list/f13_buttons
	var/list/f13_vitals
	var/list/f13_special_values
	var/obj/screen/f13/sprint_gauge/f13_sprint_gauge
	/// Stamina and its buffer, each as a tube on the vitals panel, a number under that, and a bar on the rail
	var/obj/screen/f13/tube/stamina/f13_stamina
	var/obj/screen/f13/tube/stamina/f13_stamina_buffer
	var/obj/screen/f13/readout/box/f13_stamina_box
	var/obj/screen/f13/readout/box/f13_buffer_box
	var/obj/screen/f13/tube/stamina/bar/f13_stamina_bar
	var/obj/screen/f13/tube/stamina/bar/f13_buffer_bar
	/// What goes on the map when its panel is closed: object -> list(panel, place on the panel if it has one, x, y)
	var/list/f13_places
	var/obj/screen/f13/readout/zone/f13_zone_label
	/// The controls of the gun in hand, see f13_weapon.dm, and what is there without one
	var/list/f13_weapon_cells
	var/obj/screen/f13/weapon/info/f13_weapon_info
	var/obj/screen/f13_weapon_plate
	var/list/f13_actions_title
	var/f13_ticks = 0

/datum/hud/human/New(mob/living/carbon/human/owner)
	..()
	f13_apply()
	START_PROCESSING(SSfastprocess, src)

/datum/hud/human/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	f13_buttons = null
	f13_vitals = null
	f13_special_values = null
	f13_sprint_gauge = null
	f13_stamina = null
	f13_stamina_buffer = null
	f13_stamina_box = null
	f13_buffer_box = null
	f13_stamina_bar = null
	f13_buffer_bar = null
	f13_places = null
	f13_zone_label = null
	f13_weapon_cells = null
	f13_weapon_info = null
	f13_weapon_plate = null
	f13_actions_title = null
	return ..()

/datum/hud/human/build_hand_slots()
	..()
	f13_style_hands()

/datum/hud/human/show_hud(version = 0, mob/viewmob)
	. = ..()
	if(.)
		f13_arrange()

/// Which side panels are not on screen. The reduced (F12) views put all of them away.
/datum/hud/human/proc/f13_hidden()
	if(hud_version != HUD_STYLE_STANDARD)
		return F13_PANEL_GEAR | F13_PANEL_VITALS
	return mymob?.client?.f13_terminal?.hidden

/// A place on the plate that stands in for a closed panel
/datum/hud/human/proc/f13_plate_loc(panel, x, y)
	return f13_inset((panel == F13_PANEL_GEAR) ? f13_dock_loc(x, y) : f13_rail_loc(x, y, f13_shown()[1], f13_hidden() & F13_PANEL_GEAR))

/// Puts everything a closed panel would take away on the map, and back once it opens
/datum/hud/human/proc/f13_arrange()
	var/hidden = f13_hidden()
	for(var/key in hand_slots)
		var/obj/screen/inventory/hand/H = hand_slots[key]
		H.screen_loc = mymob.get_hand_screen_loc(H.held_index)
	if(hud_version != HUD_STYLE_NOHUD)
		for(var/obj/item/I in mymob.held_items)
			I.screen_loc = mymob.get_hand_screen_loc(mymob.get_held_index_of_item(I))

	for(var/obj/screen/S as anything in f13_places)
		var/list/place = f13_places[S]
		if(hidden & place[1])
			S.screen_loc = f13_plate_loc(place[1], place[3], place[4])
			S.invisibility = 0
		else if(place[2])
			S.screen_loc = place[2]
		else
			S.invisibility = INVISIBILITY_ABSTRACT
	f13_place_mood(mymob.GetComponent(/datum/component/mood), hidden)

/// The old mood icon lies unseen over the mood well to take clicks. The component can be added after the HUD.
/datum/hud/human/proc/f13_place_mood(datum/component/mood/mood, hidden)
	var/obj/screen/face = mood?.screen_obj
	if(!face)
		return
	face.screen_loc = (hidden & F13_PANEL_VITALS) ? f13_plate_loc(F13_PANEL_VITALS, 24, 61) : F13_VITALS(10, 331)
	face.transform = matrix(1, 0, 0, 0, 0.625, 0) // squash to the 20px well
	face.alpha = 1

/// Gives something a place on the dock or rail, for when `panel` is closed. Kept with the readouts, as the reduced HUD shows those.
/datum/hud/human/proc/f13_place(obj/screen/S, panel, x, y, only_there = FALSE)
	f13_places[S] = list(panel, only_there ? null : S.screen_loc, x, y)
	static_inventory -= S
	infodisplay += S
	return S

/datum/hud/human/proc/f13_add(obj/screen/S, loc)
	S.hud = src
	S.screen_loc = loc
	static_inventory += S
	return S

/datum/hud/human/proc/f13_panel(panel_icon, state, loc, layer_offset, text, width = 32, height = 32)
	var/obj/screen/f13/panel/P = new
	P.icon = panel_icon
	P.icon_state = state
	P.layer = HUD_LAYER + layer_offset
	if(text)
		P.maptext_width = width
		P.maptext_height = height
		P.maptext = f13_text(text)
	return f13_add(P, loc)

/datum/hud/human/proc/f13_tube(tube_type, prefix, loc)
	var/obj/screen/f13/tube/T = f13_add(new tube_type, loc)
	T.liquid = f13_panel(T.icon, "[prefix]_liquid", loc, 0)
	T.liquid.layer = T.layer + 0.01
	if(T.has_surface)
		T.surface = f13_panel(T.icon, "[prefix]_surface", loc, 0)
		T.surface.layer = T.layer + 0.02
	for(var/obj/screen/part in list(T.liquid, T.surface))
		part.appearance_flags |= PIXEL_SCALE
		part.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	return T

/// A tube that is only on the dock or rail
/datum/hud/human/proc/f13_bar(tube_type, prefix, panel, x, y)
	var/obj/screen/f13/tube/T = f13_tube(tube_type, prefix, null)
	f13_place(T, panel, x, y, TRUE)
	f13_place(T.liquid, panel, x, y, TRUE)
	return T

/datum/hud/human/proc/f13_button(button_type, id, label, glyph, loc)
	var/obj/screen/f13/button/B = new button_type
	B.setup(id, label, glyph)
	f13_buttons[id] = B
	return f13_add(B, loc)

/datum/hud/human/proc/f13_special_cell(letter, loc)
	var/obj/screen/f13/panel/P = f13_panel('icons/UI/f13_hud/f13_hud_special.dmi', "special_cell", loc, -0.2)
	P.add_overlay("special_[letter]")

/datum/hud/human/proc/f13_style_hands()
	for(var/key in hand_slots)
		var/obj/screen/inventory/hand/H = hand_slots[key]
		H.icon = 'icons/UI/f13_hud/f13_hud_slots.dmi'
		H.cut_overlays()
		var/image/glyph = image('icons/UI/f13_hud/f13_hud_slot_icons.dmi', icon_state = (H.held_index % 2) ? "hand_l" : "hand_r")
		glyph.pixel_x = 1
		H.add_overlay(glyph)
		H.update_icon()

/datum/hud/human/proc/f13_apply()
	f13_buttons = list()
	f13_vitals = list()
	f13_special_values = list()
	f13_places = list()

	// Replace the old buttons. They stay alive (other code holds references) but are not drawn.
	for(var/obj/screen/S in (static_inventory + hotkeybuttons + infodisplay))
		if(istype(S, /obj/screen/act_intent) || istype(S, /obj/screen/mov_intent) || istype(S, /obj/screen/sprintbutton) || istype(S, /obj/screen/sprint_buffer) || istype(S, /obj/screen/wield) || istype(S, /obj/screen/drop) || istype(S, /obj/screen/throw_catch) || istype(S, /obj/screen/pull) || istype(S, /obj/screen/rest) || istype(S, /obj/screen/resist) || istype(S, /obj/screen/swap_hand) || istype(S, /obj/screen/human/toggle) || istype(S, /obj/screen/human/equip) || istype(S, /obj/screen/healths) || istype(S, /obj/screen/healthdoll) || istype(S, /obj/screen/language_menu) || istype(S, /obj/screen/area_creator) || istype(S, /obj/screen/staminas) || istype(S, /obj/screen/staminabuffer))
			S.invisibility = INVISIBILITY_ABSTRACT

	// The whole equipment grid is always visible now.
	inventory_shown = TRUE

	var/static/list/ghosts
	if(!ghosts)
		ghosts = list("[SLOT_EARS]" = "ears", "[SLOT_HEAD]" = "head", "[SLOT_GLASSES]" = "glasses", "[SLOT_NECK]" = "neck", "[SLOT_WEAR_MASK]" = "mask", "[SLOT_BACK]" = "back", "[SLOT_GLOVES]" = "gloves", "[SLOT_S_STORE]" = "suit", "[SLOT_WEAR_SUIT]" = "armor", "[SLOT_BELT]" = "belt", "[SLOT_W_UNIFORM]" = "uniform", "[SLOT_WEAR_ID]" = "id", "[SLOT_L_STORE]" = "pocket", "[SLOT_SHOES]" = "shoes", "[SLOT_R_STORE]" = "belt_storage")
	for(var/obj/screen/inventory/inv in (static_inventory + toggleable_inventory))
		var/state = ghosts["[inv.slot_id]"]
		if(!state)
			continue
		inv.icon = 'icons/UI/f13_hud/f13_hud_slots.dmi'
		inv.icon_state = "slot"
		inv.icon_empty = "slot"
		// screen_loc is for the 34x30 frame; the ui_* macros are for the item on top of it
		inv.screen_loc = f13_nudge(inv.screen_loc, -1, 1)
		var/image/glyph = image('icons/UI/f13_hud/f13_hud_slot_icons.dmi', icon_state = state)
		glyph.pixel_x = 1
		inv.add_overlay(glyph)
	f13_style_hands()

	// Target doll: swap in the v13 one.
	static_inventory -= zone_select
	qdel(zone_select)
	zone_select = new /obj/screen/zone_sel/f13
	f13_add(zone_select, F13_VITALS(9, 289))

	f13_panel('icons/UI/f13_hud/f13_hud_column_left.dmi', "left", F13_GEAR(0, 0), -0.5)
	f13_panel('icons/UI/f13_hud/f13_hud_column_vitals.dmi', "vitals", F13_VITALS(0, 0), -0.5)
	f13_panel('icons/UI/f13_hud/f13_hud_header.dmi', "mask", F13_GEAR(4, 446), -0.3)
	f13_sprint_gauge = new
	f13_sprint_gauge.layer = HUD_LAYER - 0.3
	f13_add(f13_sprint_gauge, F13_GEAR(4, 95))
	// Needle canvas is 64x64 with the pivot at its centre.
	var/obj/screen/f13/panel/needle = f13_panel('icons/UI/f13_hud/f13_hud_needle.dmi', "needle", F13_GEAR(26, 66), -0.29)
	needle.appearance_flags |= PIXEL_SCALE
	needle.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	f13_sprint_gauge.needle = needle
	// Drawn over the needle to hide its base.
	var/obj/screen/f13/panel/cover = f13_panel('icons/UI/f13_hud/f13_hud_gauge.dmi', "cover", F13_GEAR(4, 95), -0.28)
	cover.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	f13_panel('icons/UI/f13_hud/f13_hud_plaque.dmi', "plaque", F13_GEAR(5, 3), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_rad.dmi', "rad_header", F13_VITALS(8, 465), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", F13_VITALS(10, 442), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", F13_VITALS(10, 421), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", F13_VITALS(10, 400), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", F13_VITALS(10, 379), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", F13_VITALS(10, 358), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", F13_VITALS(10, 337), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_target_well.dmi', "target_well", F13_VITALS(5, 278), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_tube_housing.dmi', "tube_housing", F13_VITALS(5, 38), -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vitals_bottom.dmi', "vitals_bottom", F13_VITALS(2, 0), -0.3)

	f13_actions_title = list(
		f13_panel('icons/UI/f13_hud/f13_hud_actions_header.dmi', "actions_header", F13_GEAR(5, 246), -0.3),
		f13_panel(null, null, F13_GEAR(5, 246), -0.1, "ACTIONS", 108, 10))
	f13_panel(null, null, F13_GEAR(5, 3), -0.1, "WAR NEVER CHANGES", 108, 14)

	var/obj/screen/swap = f13_add(new /obj/screen/f13/swap, F13_GEAR(41, 259))
	f13_button(/obj/screen/f13/button/action, "drop", "DROP", "act_drop", F13_GEAR(5, 230))
	f13_button(/obj/screen/f13/button/action, "throw", "THROW", "act_throw", F13_GEAR(60, 230))
	f13_button(/obj/screen/f13/button/action, "pull", "PULL", "pull", F13_GEAR(5, 215))
	f13_button(/obj/screen/f13/button/action, "rest", "REST", "rest", F13_GEAR(60, 215))
	f13_button(/obj/screen/f13/button/action, "craft", "CRAFT", "craft", F13_GEAR(5, 200))
	f13_button(/obj/screen/f13/button/action, "resist", "RESIST", "resist", F13_GEAR(60, 200))
	f13_button(/obj/screen/f13/button/action, "hide", "HIDE", "act_hide", F13_GEAR(5, 185))
	f13_button(/obj/screen/f13/button/action, "2hand", "2 HAND", "act_2hand", F13_GEAR(60, 185))
	f13_button(/obj/screen/f13/button/action, "equip", "EQUIP", "act_steal", F13_GEAR(5, 170))
	f13_button(/obj/screen/f13/button/action, "lookup", "LOOK UP", "act_jump", F13_GEAR(60, 170))
	f13_button(/obj/screen/f13/button/action, "parry", "PARRY", "act_style", F13_GEAR(5, 155))
	f13_button(/obj/screen/f13/button/action, "internals", "AIR", "act_stop", F13_GEAR(60, 155))
	f13_button(/obj/screen/f13/button/action, "language", "LANG", "act_bite", F13_GEAR(5, 140))
	f13_button(/obj/screen/f13/button/action, "area", "AREA", "act_fixdir", F13_GEAR(60, 140))
	f13_button(/obj/screen/f13/button/intent, "help", "HELP", null, F13_GEAR(5, 80))
	f13_button(/obj/screen/f13/button/intent, "disarm", "DISARM", null, F13_GEAR(60, 80))
	f13_button(/obj/screen/f13/button/intent, "grab", "GRAB", null, F13_GEAR(5, 66))
	f13_button(/obj/screen/f13/button/intent, "harm", "HARM", null, F13_GEAR(60, 66))
	f13_button(/obj/screen/f13/button/stance, "combat", "COMBAT", "combat_off", F13_GEAR(5, 49))
	f13_button(/obj/screen/f13/button/stance, "defend", "DEFEND", "act_defend", F13_GEAR(60, 49))
	f13_button(/obj/screen/f13/button/stance, "sprint", "SPRINT", "act_sprint", F13_GEAR(5, 35))
	f13_button(/obj/screen/f13/button/stance, "walk", "WALK", "walking", F13_GEAR(60, 35))
	f13_button(/obj/screen/f13/button/window, "compact", "COMPACT", null, F13_GEAR(5, 21))
	f13_button(/obj/screen/f13/button/window, "fullscreen", "FULLSCREEN", null, F13_GEAR(60, 21))

	// Cooldown bars sit on the control they gate: actions under SWAP, resisting on RESIST.
	static_inventory -= clickdelay
	qdel(clickdelay)
	clickdelay = new /obj/screen/action_bar/clickdelay/f13
	f13_add(clickdelay, F13_GEAR(42, 261))
	static_inventory -= resistdelay
	qdel(resistdelay)
	resistdelay = new /obj/screen/action_bar/resistdelay/f13
	f13_add(resistdelay, F13_GEAR(70, 200))

	f13_vitals["health"] = f13_add(new /obj/screen/f13/vital, F13_VITALS(14, 436))
	f13_vitals["hunger"] = f13_add(new /obj/screen/f13/vital, F13_VITALS(14, 373))
	f13_vitals["radiation"] = f13_add(new /obj/screen/f13/vital, F13_VITALS(14, 415))
	f13_vitals["thirst"] = f13_add(new /obj/screen/f13/vital, F13_VITALS(14, 352))
	f13_vitals["mood"] = f13_add(new /obj/screen/f13/vital, F13_VITALS(14, 331))
	f13_vitals["temperature"] = f13_add(new /obj/screen/f13/vital, F13_VITALS(14, 394))
	for(var/key in f13_vitals)
		var/obj/screen/f13/vital/V = f13_vitals[key]
		V.name = key
	f13_special_cell("S", F13_VITALS(3, 260))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 260))
	f13_special_cell("P", F13_VITALS(3, 244))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 244))
	f13_special_cell("E", F13_VITALS(3, 228))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 228))
	f13_special_cell("C", F13_VITALS(3, 212))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 212))
	f13_special_cell("I", F13_VITALS(3, 196))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 196))
	f13_special_cell("A", F13_VITALS(3, 180))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 180))
	f13_special_cell("L", F13_VITALS(3, 164))
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, F13_VITALS(3, 164))

	f13_stamina = f13_tube(/obj/screen/f13/tube/stamina, "stam", F13_VITALS(8, 42))
	f13_stamina_buffer = f13_tube(/obj/screen/f13/tube/stamina, "buf", F13_VITALS(30, 42))
	f13_stamina_box = f13_add(new /obj/screen/f13/readout/box, F13_VITALS(7, 12))
	f13_buffer_box = f13_add(new /obj/screen/f13/readout/box, F13_VITALS(30, 12))
	f13_panel('icons/UI/f13_hud/f13_hud_numbox.dmi', "label_stam", F13_VITALS(7, 25), -0.1)
	f13_panel('icons/UI/f13_hud/f13_hud_numbox.dmi', "label_buf", F13_VITALS(30, 25), -0.1)
	f13_zone_label = f13_add(new /obj/screen/f13/readout/zone, F13_VITALS(6, 279))

	// The dock and rail: the plates, the bars that are only on them, and where the controls of each panel go.
	f13_place(f13_panel('icons/UI/f13_hud/f13_hud_dock.dmi', "dock", null, -0.5), F13_PANEL_GEAR, 0, 0, TRUE)
	f13_place(f13_panel('icons/UI/f13_hud/f13_hud_rail.dmi', "rail", null, -0.5), F13_PANEL_VITALS, 0, 0, TRUE)
	f13_sprint_gauge.strip = f13_bar(/obj/screen/f13/tube/sprint, "sprint", F13_PANEL_GEAR, 4, 53)
	f13_stamina_bar = f13_bar(/obj/screen/f13/tube/stamina/bar, "stam", F13_PANEL_VITALS, 4, 67)
	f13_buffer_bar = f13_bar(/obj/screen/f13/tube/stamina/bar, "buf", F13_PANEL_VITALS, 14, 67)
	for(var/obj/screen/tube in list(f13_stamina_buffer, f13_buffer_bar))
		tube.name = "stamina buffer"

	f13_place(swap, F13_PANEL_GEAR, 96, 5)
	f13_place(clickdelay, F13_PANEL_GEAR, 97, 7)
	f13_place(f13_buttons["help"], F13_PANEL_GEAR, 4, 39)
	f13_place(f13_buttons["disarm"], F13_PANEL_GEAR, 59, 39)
	f13_place(f13_buttons["grab"], F13_PANEL_GEAR, 114, 39)
	f13_place(f13_buttons["harm"], F13_PANEL_GEAR, 169, 39)
	f13_place(f13_buttons["combat"], F13_PANEL_GEAR, 4, 22)
	f13_place(f13_buttons["defend"], F13_PANEL_GEAR, 4, 6)
	f13_place(f13_buttons["sprint"], F13_PANEL_GEAR, 169, 22)
	f13_place(f13_buttons["walk"], F13_PANEL_GEAR, 169, 6)
	var/row = 166
	for(var/key in list("health", "radiation", "temperature", "hunger", "thirst", "mood"))
		f13_place(f13_vitals[key], F13_PANEL_VITALS, 28, row)
		row -= 21
	f13_place(zone_select, F13_PANEL_VITALS, 13, 16)
	f13_place(f13_zone_label, F13_PANEL_VITALS, 10, 6)
	f13_add_weapon(F13_GEAR(4, 244))
	f13_arrange()
	zone_select.update_icon()

/proc/f13_text(text, color = "#d6d2c8")
	return "<span style=\"font-family:'Small Fonts';font-size:6px;color:[color];-dm-text-outline:1px #141008;text-align:center;vertical-align:middle\">[text]</span>"

/datum/hud/human/process()
	var/mob/living/carbon/human/H = mymob
	if(!istype(H))
		return PROCESS_KILL
	if(!H.client)
		return
	if(hud_version == HUD_STYLE_NOHUD)
		return
	f13_refresh_controls(H, f13_hidden() & F13_PANEL_GEAR)
	if(!(f13_ticks++ % F13_VITALS_INTERVAL)) // only the controls need to keep up with the player
		f13_hide_strays()
		f13_refresh_vitals(H)

/// Brings everything up to date with the mob.
/datum/hud/human/proc/f13_refresh(mob/living/carbon/human/H)
	f13_refresh_controls(H)
	f13_hide_strays()
	f13_refresh_vitals(H)

/// * docked - the gear panel is closed, so only the buttons on the dock can be seen
/datum/hud/human/proc/f13_refresh_controls(mob/living/carbon/human/H, docked = FALSE)
	for(var/id in f13_buttons)
		var/obj/screen/f13/button/B = f13_buttons[id]
		if(!docked || f13_places[B])
			B.refresh(H)
	f13_refresh_weapon(H)
	f13_sprint_gauge.update_to_mob(H)
	f13_show_stamina(1 - H.getStaminaLoss() / max(1, STAMINA_CRIT * H.get_special_endurance_stamina_mod()), f13_stamina, f13_stamina_bar, f13_stamina_box)
	var/has_buffer = staminabuffer && H.stambuffer > 0 // can be disabled in config
	f13_show_stamina(has_buffer ? 1 - H.bufferedstam / H.stambuffer : null, f13_stamina_buffer, f13_buffer_bar, f13_buffer_box)

/datum/hud/human/proc/f13_show_stamina(fraction, obj/screen/f13/tube/stamina/tube, obj/screen/f13/tube/stamina/bar, obj/screen/f13/readout/box/box)
	var/percent = isnull(fraction) ? "OFF" : round(clamp(fraction, 0, 1) * 100, 1)
	if(tube.percent == percent)
		return
	for(var/obj/screen/f13/tube/stamina/T as anything in list(tube, bar))
		T.percent = percent
		T.set_fill(fraction)
	box.set_text(isnull(fraction) ? "OFF" : "[percent]%", (isnum(percent) && percent <= 25) ? "#ff6a4d" : "#d6d2c8")

/datum/hud/human/proc/f13_hide_strays()
	// Added by components after the HUD is built.
	for(var/obj/screen/combattoggle/toggle in static_inventory)
		toggle.invisibility = INVISIBILITY_ABSTRACT
	for(var/obj/screen/craft/old_craft in static_inventory)
		old_craft.invisibility = INVISIBILITY_ABSTRACT

/datum/hud/human/proc/f13_refresh_vitals(mob/living/carbon/human/H)
	var/datum/component/mood/mood = H.GetComponent(/datum/component/mood)
	f13_place_mood(mood, f13_hidden())

	var/health_state = "health_crit"
	var/health_fraction = H.health / max(1, H.maxHealth)
	if(H.stat == DEAD)
		health_state = "health_dead"
	else if(H.health <= HEALTH_THRESHOLD_FULLCRIT)
		health_state = "health_hardcrit"
	else if(H.health <= HEALTH_THRESHOLD_CRIT)
		health_state = "health_softcrit"
	else if(health_fraction >= 0.9)
		health_state = "health_good"
	else if(health_fraction >= 0.6)
		health_state = "health_hurt"
	else if(health_fraction > 0.25)
		health_state = "health_bad"
	f13_set_vital("health", health_state, "[round(H.health, 1)] / [round(H.maxHealth, 1)]")

	var/rad_state = "rad_clean"
	if(H.radiation > RAD_MOB_VOMIT)
		rad_state = "rad_vomit"
	else if(H.radiation > RAD_MOB_MUTATE)
		rad_state = "rad_mutate"
	else if(H.radiation > RAD_MOB_HAIRLOSS)
		rad_state = "rad_hair"
	else if(H.radiation > RAD_MOB_SAFE)
		rad_state = "rad_sick"
	else if(H.radiation >= 50)
		rad_state = "rad_exposed"
	f13_set_vital("radiation", rad_state, "[round(H.radiation, 1)] rads")

	f13_set_vital("temperature", f13_temperature_state(H))

	// Hunger has warnings of its own, which count food still being digested.
	var/hunger_state = (H.nutrition >= NUTRITION_LEVEL_WELL_FED) ? "hunger_full" : "hunger_fed"
	var/obj/screen/alert/hunger = H.alerts["nutrition"]
	if(istype(hunger, /obj/screen/alert/fat))
		hunger_state = "hunger_fat"
	else if(istype(hunger, /obj/screen/alert/hungry))
		hunger_state = "hunger_hungry"
	else if(istype(hunger, /obj/screen/alert/starving))
		hunger_state = "hunger_starving"
	f13_set_vital("hunger", hunger_state)

	// the game's own tier, so the icon agrees with its thirst alerts
	f13_set_vital("thirst", "thirst_[clamp(H.hydration_tier, HYDRATION_TIER_HYDRATED, HYDRATION_TIER_CRITICAL)]")

	var/mood_state = "mood_5"
	if(mood)
		mood_state = (mood.sanity < 25) ? "mood_insane" : "mood_[clamp(mood.mood_level, 1, 9)]"
	f13_set_vital("mood", mood_state)

	var/list/stats = list(H.special_s, H.special_p, H.special_e, H.special_c, H.special_i, H.special_a, H.special_l)
	for(var/i in 1 to length(f13_special_values))
		var/obj/screen/f13/readout/special/value = f13_special_values[i]
		value.set_value(stats[i])

	f13_zone_label.set_text(uppertext(replacetext(H.zone_selected, "_", " ")))

/// The vitals stand in for these warnings, so they aren't drawn over the map as well.
/datum/hud/human/f13_shows(category)
	return category in list("nutrition", "thirst", "temp", "tempfeel")

/// Whichever is worse: the body's own temperature, or what the weather is doing to it. The weather barely moves the former.
/datum/hud/human/proc/f13_temperature_state(mob/living/carbon/human/H)
	var/static/list/hot_states = list("temp_hot", "temp_burning", "temp_burning_2", "temp_burning_3")
	var/static/list/cold_states = list("temp_cold", "temp_freezing", "temp_freezing_2", "temp_freezing_3")
	var/level = 0
	if(H.bodytemperature <= 120)
		level = -4
	else if(H.bodytemperature <= 200)
		level = -3
	else if(H.bodytemperature < BODYTEMP_COLD_DAMAGE_LIMIT)
		level = -2
	else if(H.bodytemperature < BODYTEMP_NORMAL - 10)
		level = -1
	else if(H.bodytemperature > BODYTEMP_NORMAL + 512)
		level = 4
	else if(H.bodytemperature > BODYTEMP_NORMAL + 128)
		level = 3
	else if(H.bodytemperature > BODYTEMP_HEAT_DAMAGE_LIMIT)
		level = 2
	else if(H.bodytemperature > BODYTEMP_NORMAL + 10)
		level = 1

	var/warned = 0
	var/obj/screen/alert/harm = H.alerts["temp"]
	var/obj/screen/alert/discomfort = H.alerts["tempfeel"]
	if(harm)
		warned = (1 + clamp(harm.severity, 1, 3)) * (istype(harm, /obj/screen/alert/hot) ? 1 : -1)
	else if(discomfort)
		warned = istype(discomfort, /obj/screen/alert/sweat) ? 1 : -1
	if(abs(warned) >= abs(level))
		level = warned
	if(!level)
		return "temp_ok"
	return level > 0 ? hot_states[level] : cold_states[-level]

/// * reading - the exact number, for the vitals that have one worth telling
/datum/hud/human/proc/f13_set_vital(key, state, reading)
	var/static/list/labels = list(
		"health_good" = "healthy",
		"health_hurt" = "hurt",
		"health_bad" = "badly hurt",
		"health_crit" = "near collapse",
		"health_softcrit" = "critical",
		"health_hardcrit" = "dying",
		"health_dead" = "dead",
		"rad_clean" = "clean",
		"rad_exposed" = "exposed",
		"rad_sick" = "contaminated",
		"rad_hair" = "hair loss",
		"rad_mutate" = "mutating",
		"rad_vomit" = "radiation sickness",
		"temp_freezing_3" = "frozen solid",
		"temp_freezing_2" = "severely freezing",
		"temp_freezing" = "freezing",
		"temp_cold" = "cold",
		"temp_ok" = "comfortable",
		"temp_hot" = "warm",
		"temp_burning" = "too hot",
		"temp_burning_2" = "overheating",
		"temp_burning_3" = "burning up",
		"hunger_fat" = "overfed",
		"hunger_full" = "well fed",
		"hunger_fed" = "fed",
		"hunger_hungry" = "hungry",
		"hunger_starving" = "starving",
		"thirst_1" = "hydrated",
		"thirst_2" = "a little dry",
		"thirst_3" = "thirsty",
		"thirst_4" = "parched",
		"thirst_5" = "dehydrated",
		"mood_9" = "ecstatic",
		"mood_8" = "great",
		"mood_7" = "happy",
		"mood_6" = "content",
		"mood_5" = "neutral",
		"mood_4" = "uneasy",
		"mood_3" = "sad",
		"mood_2" = "miserable",
		"mood_1" = "despairing",
		"mood_insane" = "insane")
	var/obj/screen/f13/vital/V = f13_vitals[key]
	V.reading = reading
	if(V.icon_state == state)
		return
	V.icon_state = state
	V.condition = labels[state]

#undef F13_GEAR
#undef F13_VITALS
#undef F13_VITALS_INTERVAL

#endif
