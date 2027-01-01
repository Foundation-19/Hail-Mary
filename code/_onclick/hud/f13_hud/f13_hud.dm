// Fallout 13 HUD v13: restyles and extends /datum/hud/human. Inventory, hands and zone
// targeting stay on the existing screen objects, so their click logic is unchanged.
#ifdef F13_HUD_V13

/// Rewrites a "WEST:-118,NORTH:-470" style position as whole tiles plus 0-31 pixels, optionally nudged.
/// BYOND ignores pixel offsets when it sizes the area around the map, so large offsets get clipped.
/proc/f13_loc(loc, dx = 0, dy = 0)
	var/list/parts = splittext(loc, ",")
	for(var/i in 1 to 2)
		var/colon = findtext(parts[i], ":")
		var/anchor = copytext(parts[i], 1, colon)
		var/name = copytext(anchor, 1, findtext(anchor, "NORTH") ? 6 : 5)
		var/pixels = text2num(copytext(anchor, length(name) + 1)) * 32 + text2num(copytext(parts[i], colon + 1)) + (i == 1 ? dx : dy)
		var/tiles = round(pixels / 32)
		parts[i] = "[name][tiles < 0 ? "" : "+"][tiles]:[pixels - tiles * 32]"
	return parts.Join(",")

/proc/f13_ui_hand_position(i)
	var/row = round((i - 1) / 2)
	if(!row)
		return (i % 2) ? "WEST-4:15,NORTH-7:13" : "WEST-2:23,NORTH-7:13"
	return "CENTER+[(i % 2) ? -1 : 0]:16,SOUTH+[row]:5" // extra hands sit over the map

/mob/living/carbon/human/get_hand_screen_loc(i)
	// The reduced (F12) view has no columns, so hands go back to the bottom of the map.
	if(hud_used?.hud_version == HUD_STYLE_REDUCED)
		return ..()
	return f13_ui_hand_position(i)

/datum/hud/human
	var/list/f13_buttons
	var/list/f13_vitals
	var/list/f13_special_values
	var/obj/screen/f13/sprint_gauge/f13_sprint_gauge
	var/obj/screen/f13/tube/f13_hp_tube
	var/obj/screen/f13/tube/f13_rd_tube
	var/obj/screen/f13/readout/box/f13_hp_box
	var/obj/screen/f13/readout/box/f13_rd_box
	var/obj/screen/f13/readout/zone/f13_zone_label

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
	f13_hp_tube = null
	f13_rd_tube = null
	f13_hp_box = null
	f13_rd_box = null
	f13_zone_label = null
	return ..()

/datum/hud/human/build_hand_slots()
	..()
	f13_style_hands()

/datum/hud/human/show_hud(version = 0, mob/viewmob)
	. = ..()
	if(!.)
		return
	for(var/key in hand_slots)
		var/obj/screen/inventory/hand/H = hand_slots[key]
		H.screen_loc = mymob.get_hand_screen_loc(H.held_index)
	// Reduced view keeps the old intent switcher, standard view uses the F13 buttons.
	action_intent?.invisibility = (hud_version == HUD_STYLE_REDUCED) ? 0 : INVISIBILITY_ABSTRACT

// The side columns widen the map by four tiles on the left and two on the right, plus one row below.
/datum/hud/human/get_shown_view_size(list/view_size)
	if(hud_version != HUD_STYLE_STANDARD)
		return view_size
	return list(view_size[1] + 6, view_size[2] + 1)

/datum/hud/human/proc/f13_add(obj/screen/S, loc)
	S.hud = src
	S.screen_loc = f13_loc(loc)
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

/datum/hud/human/proc/f13_tube(prefix, loc)
	var/obj/screen/f13/tube/T = f13_add(new /obj/screen/f13/tube, loc)
	T.liquid = f13_panel('icons/UI/f13_hud/f13_hud_tubes.dmi', "[prefix]_liquid", loc, 0)
	T.surface = f13_panel('icons/UI/f13_hud/f13_hud_tubes.dmi', "[prefix]_surface", loc, 0)
	T.liquid.layer = T.layer + 0.01
	T.surface.layer = T.layer + 0.02
	for(var/obj/screen/part in list(T.liquid, T.surface))
		part.appearance_flags |= PIXEL_SCALE
		part.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	return T

/datum/hud/human/proc/f13_button(button_type, id, label, glyph, loc)
	var/obj/screen/f13/button/B = new button_type
	B.setup(id, label, glyph)
	f13_buttons[id] = B
	return f13_add(B, loc)

/datum/hud/human/proc/f13_arrow(state, loc)
	var/obj/screen/f13/panel/P = f13_panel('icons/UI/f13_hud/f13_hud_button_icons.dmi', state, loc, -0.1)
	P.transform = matrix() * 0.4
	P.mouse_opacity = MOUSE_OPACITY_TRANSPARENT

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

	// Replace the old buttons. They stay alive (other code holds references) but are not drawn.
	for(var/obj/screen/S in (static_inventory + hotkeybuttons + infodisplay))
		if(istype(S, /obj/screen/act_intent) || istype(S, /obj/screen/mov_intent) || istype(S, /obj/screen/sprintbutton) || istype(S, /obj/screen/sprint_buffer) || istype(S, /obj/screen/wield) || istype(S, /obj/screen/drop) || istype(S, /obj/screen/throw_catch) || istype(S, /obj/screen/pull) || istype(S, /obj/screen/rest) || istype(S, /obj/screen/resist) || istype(S, /obj/screen/swap_hand) || istype(S, /obj/screen/human/toggle) || istype(S, /obj/screen/human/equip) || istype(S, /obj/screen/healths) || istype(S, /obj/screen/healthdoll))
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
		inv.screen_loc = f13_loc(inv.screen_loc, -1, 1)
		var/image/glyph = image('icons/UI/f13_hud/f13_hud_slot_icons.dmi', icon_state = state)
		glyph.pixel_x = 1
		inv.add_overlay(glyph)
	f13_style_hands()

	// Target doll: swap in the v13 one.
	static_inventory -= zone_select
	qdel(zone_select)
	zone_select = new /obj/screen/zone_sel/f13
	f13_add(zone_select, "EAST:41,NORTH:-181")

	f13_panel('icons/UI/f13_hud/f13_hud_column_left.dmi', "left", "WEST:-118,NORTH:-470", -0.5)
	f13_panel('icons/UI/f13_hud/f13_hud_column_vitals.dmi', "vitals", "EAST:32,NORTH:-470", -0.5)
	f13_panel('icons/UI/f13_hud/f13_hud_header.dmi', "mask", "WEST:-114,NORTH:-24", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_actions_header.dmi', "actions_header", "WEST:-113,NORTH:-224", -0.3)
	f13_sprint_gauge = new
	f13_sprint_gauge.layer = HUD_LAYER - 0.3
	f13_add(f13_sprint_gauge, "WEST:-114,NORTH:-375")
	// Needle canvas is 64x64 with the pivot at its centre.
	var/obj/screen/f13/panel/needle = f13_panel('icons/UI/f13_hud/f13_hud_needle.dmi', "needle", "WEST:-92,NORTH:-404", -0.29)
	needle.appearance_flags |= PIXEL_SCALE
	needle.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	f13_sprint_gauge.needle = needle
	// Drawn over the needle to hide its base.
	var/obj/screen/f13/panel/cover = f13_panel('icons/UI/f13_hud/f13_hud_gauge.dmi', "cover", "WEST:-114,NORTH:-375", -0.28)
	cover.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	f13_panel('icons/UI/f13_hud/f13_hud_plaque.dmi', "plaque", "WEST:-113,NORTH:-467", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_rad.dmi', "rad_header", "EAST:40,NORTH:-5", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", "EAST:42,NORTH:-28", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", "EAST:42,NORTH:-49", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", "EAST:42,NORTH:-70", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", "EAST:42,NORTH:-91", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", "EAST:42,NORTH:-112", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vital_well.dmi', "vital_well", "EAST:42,NORTH:-133", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_target_well.dmi', "target_well", "EAST:37,NORTH:-192", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_tube_housing.dmi', "tube_housing", "EAST:37,NORTH:-432", -0.3)
	f13_panel('icons/UI/f13_hud/f13_hud_vitals_bottom.dmi', "vitals_bottom", "EAST:34,NORTH:-470", -0.3)

	f13_panel(null, null, "WEST:-113,NORTH:-224", -0.1, "ACTIONS 1/2", 108, 10)
	f13_arrow("page_prev", "WEST:-122,NORTH:-235")
	f13_arrow("page_next", "WEST:-32,NORTH:-235")
	f13_panel(null, null, "WEST:-113,NORTH:-467", -0.1, "WAR NEVER CHANGES", 108, 14)

	f13_add(new /obj/screen/f13/swap, "WEST:-77,NORTH:-211")
	f13_button(/obj/screen/f13/button/action, "drop", "DROP", "act_drop", "WEST:-113,NORTH:-240")
	f13_button(/obj/screen/f13/button/action, "throw", "THROW", "act_throw", "WEST:-58,NORTH:-240")
	f13_button(/obj/screen/f13/button/action, "pull", "PULL", "pull", "WEST:-113,NORTH:-255")
	f13_button(/obj/screen/f13/button/action, "rest", "REST", "rest", "WEST:-58,NORTH:-255")
	f13_button(/obj/screen/f13/button/action, "craft", "CRAFT", "craft", "WEST:-113,NORTH:-270")
	f13_button(/obj/screen/f13/button/action, "resist", "RESIST", "resist", "WEST:-58,NORTH:-270")
	f13_button(/obj/screen/f13/button/action, "kick", "KICK", "act_kick", "WEST:-113,NORTH:-285")
	f13_button(/obj/screen/f13/button/action, "steal", "STEAL", "act_steal", "WEST:-58,NORTH:-285")
	f13_button(/obj/screen/f13/button/action, "jump", "JUMP", "act_jump", "WEST:-113,NORTH:-300")
	f13_button(/obj/screen/f13/button/action, "bite", "BITE", "act_bite", "WEST:-58,NORTH:-300")
	f13_button(/obj/screen/f13/button/action, "hide", "HIDE", "act_hide", "WEST:-113,NORTH:-315")
	f13_button(/obj/screen/f13/button/action, "stop", "STOP", "act_stop", "WEST:-58,NORTH:-315")
	f13_button(/obj/screen/f13/button/action, "fixdir", "FIX DIR", "act_fixdir", "WEST:-113,NORTH:-330")
	f13_button(/obj/screen/f13/button/action, "2hand", "2 HAND", "act_2hand", "WEST:-58,NORTH:-330")
	f13_button(/obj/screen/f13/button/intent, "help", "HELP", null, "WEST:-113,NORTH:-390")
	f13_button(/obj/screen/f13/button/intent, "disarm", "DISARM", null, "WEST:-58,NORTH:-390")
	f13_button(/obj/screen/f13/button/intent, "grab", "GRAB", null, "WEST:-113,NORTH:-404")
	f13_button(/obj/screen/f13/button/intent, "harm", "HARM", null, "WEST:-58,NORTH:-404")
	f13_button(/obj/screen/f13/button/stance, "combat", "COMBAT", "combat_off", "WEST:-113,NORTH:-421")
	f13_button(/obj/screen/f13/button/stance, "defend", "DEFEND", "act_defend", "WEST:-58,NORTH:-421")
	f13_button(/obj/screen/f13/button/stance, "sprint", "SPRINT", "act_sprint", "WEST:-113,NORTH:-435")
	f13_button(/obj/screen/f13/button/stance, "walk", "WALK", "walking", "WEST:-58,NORTH:-435")
	f13_button(/obj/screen/f13/button/stance, "style", "STYLE", "act_style", "WEST:-113,NORTH:-449")
	f13_button(/obj/screen/f13/button/stance, "dodge", "DODGE", "act_dodge", "WEST:-58,NORTH:-449")

	f13_vitals["health"] = f13_add(new /obj/screen/f13/vital, "EAST:46,NORTH:-34")
	f13_vitals["hunger"] = f13_add(new /obj/screen/f13/vital, "EAST:46,NORTH:-97")
	f13_vitals["radiation"] = f13_add(new /obj/screen/f13/vital, "EAST:46,NORTH:-55")
	f13_vitals["thirst"] = f13_add(new /obj/screen/f13/vital, "EAST:46,NORTH:-118")
	f13_vitals["mood"] = f13_add(new /obj/screen/f13/vital, "EAST:46,NORTH:-139")
	f13_vitals["temperature"] = f13_add(new /obj/screen/f13/vital, "EAST:46,NORTH:-76")
	f13_special_cell("S", "EAST:35,NORTH:-210")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-210")
	f13_special_cell("P", "EAST:35,NORTH:-226")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-226")
	f13_special_cell("E", "EAST:35,NORTH:-242")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-242")
	f13_special_cell("C", "EAST:35,NORTH:-258")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-258")
	f13_special_cell("I", "EAST:35,NORTH:-274")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-274")
	f13_special_cell("A", "EAST:35,NORTH:-290")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-290")
	f13_special_cell("L", "EAST:35,NORTH:-306")
	f13_special_values += f13_add(new /obj/screen/f13/readout/special, "EAST:35,NORTH:-306")

	f13_hp_tube = f13_tube("hp", "EAST:40,NORTH:-428")
	f13_rd_tube = f13_tube("rd", "EAST:62,NORTH:-428")
	f13_hp_box = f13_add(new /obj/screen/f13/readout/box, "EAST:39,NORTH:-458")
	f13_rd_box = f13_add(new /obj/screen/f13/readout/box, "EAST:62,NORTH:-458")
	f13_panel(null, null, "EAST:39,NORTH:-446", -0.1, "HP", 22, 10)
	f13_panel(null, null, "EAST:62,NORTH:-446", -0.1, "RD", 22, 10)
	f13_zone_label = f13_add(new /obj/screen/f13/readout/zone, "EAST:38,NORTH:-191")
	zone_select.update_icon()

/proc/f13_text(text, color = "#d6d2c8")
	return "<span style=\"font-family:'Small Fonts';font-size:6px;color:[color];-dm-text-outline:1px #141008;text-align:center;vertical-align:middle\">[text]</span>"

/datum/hud/human/process()
	var/mob/living/carbon/human/H = mymob
	if(!istype(H))
		return PROCESS_KILL
	if(H.client)
		f13_refresh(H)

/// Brings the buttons, vitals and meters up to date with the mob.
/datum/hud/human/proc/f13_refresh(mob/living/carbon/human/H)
	for(var/id in f13_buttons)
		var/obj/screen/f13/button/B = f13_buttons[id]
		B.refresh(H)

	// Added by components after the HUD is built.
	for(var/obj/screen/combattoggle/toggle in static_inventory)
		toggle.invisibility = INVISIBILITY_ABSTRACT
	for(var/obj/screen/craft/old_craft in static_inventory)
		old_craft.invisibility = INVISIBILITY_ABSTRACT
	var/datum/component/mood/mood = H.GetComponent(/datum/component/mood)
	if(mood?.screen_obj) // keep click-for-mood, parked invisibly over the eye well
		mood.screen_obj.screen_loc = f13_loc("EAST:42,NORTH:-139")
		mood.screen_obj.transform = matrix(1, 0, 0, 0, 0.625, 0) // squash to the 20px well
		mood.screen_obj.alpha = 1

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
	f13_set_vital("health", health_state)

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
	f13_set_vital("radiation", rad_state)

	var/temp_state = "temp_ok"
	if(H.bodytemperature <= 120)
		temp_state = "temp_freezing_3"
	else if(H.bodytemperature <= 200)
		temp_state = "temp_freezing_2"
	else if(H.bodytemperature < BODYTEMP_COLD_DAMAGE_LIMIT)
		temp_state = "temp_freezing"
	else if(H.bodytemperature < BODYTEMP_NORMAL - 10)
		temp_state = "temp_cold"
	else if(H.bodytemperature > BODYTEMP_NORMAL + 512)
		temp_state = "temp_burning_3"
	else if(H.bodytemperature > BODYTEMP_NORMAL + 128)
		temp_state = "temp_burning_2"
	else if(H.bodytemperature > BODYTEMP_HEAT_DAMAGE_LIMIT)
		temp_state = "temp_burning"
	else if(H.bodytemperature > BODYTEMP_NORMAL + 10)
		temp_state = "temp_hot"
	f13_set_vital("temperature", temp_state)

	var/hunger_state = "hunger_starving"
	if(H.nutrition >= NUTRITION_LEVEL_FULL)
		hunger_state = "hunger_fat"
	else if(H.nutrition >= NUTRITION_LEVEL_WELL_FED)
		hunger_state = "hunger_full"
	else if(H.nutrition >= NUTRITION_LEVEL_HUNGRY)
		hunger_state = "hunger_fed"
	else if(H.nutrition >= NUTRITION_LEVEL_STARVING)
		hunger_state = "hunger_hungry"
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

	f13_sprint_gauge.update_to_mob(H)

	f13_hp_tube.set_fill(H.health / max(1, H.maxHealth))
	f13_rd_tube.set_fill(H.radiation / 1000)
	f13_hp_box.set_text(round(H.health))
	f13_rd_box.set_text(round(H.radiation))
	f13_zone_label.set_text(uppertext(replacetext(H.zone_selected, "_", " ")))

/datum/hud/human/proc/f13_set_vital(key, state)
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
		"temp_burning" = "burning",
		"temp_burning_2" = "severely burning",
		"temp_burning_3" = "incinerating",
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
	V.icon_state = state
	V.name = "[key]: [labels[state]]"

#endif
