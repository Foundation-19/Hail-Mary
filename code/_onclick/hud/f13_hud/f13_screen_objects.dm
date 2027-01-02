// Fallout 13 HUD v13 screen objects.
#ifdef F13_HUD_V13

/obj/screen/f13
	/// Where its tip goes, see updateCallback in tooltip.html
	var/tip_place = "none"

/// What to tell a player who points at this, if anything
/obj/screen/f13/proc/get_tip()
	return

/obj/screen/f13/MouseEntered(location, control, params)
	var/tip = get_tip()
	if(tip && !QDELETED(src))
		openToolTip(usr, src, params, title = capitalize(name), content = tip, special = tip_place)

/obj/screen/f13/MouseExited(location, control, params)
	unlight()
	closeToolTip(usr)

/// Takes off whatever pointing at this changed
/obj/screen/f13/proc/unlight()
	return

/obj/screen/f13/panel

/obj/screen/f13/swap
	name = "swap hands"
	icon = 'icons/UI/f13_hud/f13_hud_swap.dmi'
	icon_state = "swap_frame"
	maptext_width = 34
	maptext_height = 30

/obj/screen/f13/swap/Initialize()
	. = ..()
	maptext = f13_text("SWAP")

/obj/screen/f13/swap/Click()
	if(hud && usr == hud.mymob)
		usr.swap_hand()
	return TRUE

/obj/screen/f13/button
	var/button_id
	var/text_height = 13

// `glyph` is a state in f13_hud_button_icons.dmi
/obj/screen/f13/button/proc/setup(id, label, glyph)
	button_id = id
	name = lowertext(label)
	maptext_width = 53
	maptext_height = text_height
	maptext = f13_text(label)
	if(glyph)
		var/image/I = image('icons/UI/f13_hud/f13_hud_button_icons.dmi', icon_state = glyph)
		I.transform = matrix() * 0.4
		I.pixel_x = -10
		I.pixel_y = -9
		add_overlay(I)

/obj/screen/f13/button/proc/refresh(mob/living/carbon/human/H)
	return

/obj/screen/f13/button/Click()
	if(!hud || usr != hud.mymob || !ishuman(usr))
		return TRUE
	press(usr)
	var/datum/hud/human/owner = hud
	for(var/id in owner.f13_buttons)
		var/obj/screen/f13/button/B = owner.f13_buttons[id]
		B.refresh(usr)
	return TRUE

/obj/screen/f13/button/proc/press(mob/living/carbon/human/H)
	return

// --- ACTIONS grid ---
/obj/screen/f13/button/action
	icon = 'icons/UI/f13_hud/f13_hud_actions.dmi'
	icon_state = "action"
	text_height = 14
	/// One-shot actions have no state to show, so they stay lit briefly after a press.
	var/flash_until = 0

/obj/screen/f13/button/action/proc/is_active(mob/living/carbon/human/H)
	switch(button_id)
		if("throw")
			return H.in_throw_mode
		if("pull")
			return !!H.pulling
		if("rest")
			return H.resting
		if("hide")
			return H.sneaking
		if("2hand")
			var/obj/item/held = H.get_active_held_item()
			return held?.wielded
		if("parry")
			return !!H.parrying
		if("internals")
			return !!H.internal
		if("lookup")
			return H.client && H.client.eye != H && !ismecha(H.client.eye)
	return FALSE

/obj/screen/f13/button/action/refresh(mob/living/carbon/human/H)
	var/on = is_active(H) || world.time < flash_until
	var/new_state = on ? "combat_on" : "action"
	if(icon_state == new_state)
		return
	icon = on ? 'icons/UI/f13_hud/f13_hud_controls.dmi' : 'icons/UI/f13_hud/f13_hud_actions.dmi'
	icon_state = new_state

/obj/screen/f13/button/action/press(mob/living/carbon/human/H)
	if(button_id in list("drop", "craft", "resist", "equip", "language", "area"))
		flash_until = world.time + 4
	switch(button_id)
		if("drop")
			if(H.stat == CONSCIOUS)
				H.dropItemToGround(H.get_active_held_item())
		if("throw")
			H.toggle_throw_mode()
		if("pull")
			H.stop_pulling()
		if("rest")
			H.lay_down()
		if("craft")
			var/datum/component/personal_crafting/crafting = H.GetComponent(/datum/component/personal_crafting)
			crafting?.component_ui_interact(user = H)
		if("resist")
			H.resist()
		if("hide")
			H.toggle_sneak_mode()
		if("2hand")
			H.do_wield()
		if("equip")
			H.quick_equip()
		if("lookup")
			H.lookup()
		if("parry")
			H.keybind_parry()
		if("internals")
			hud.internals?.Click()
		if("language")
			var/datum/language_holder/languages = H.get_language_holder()
			languages.open_language_menu(H)
		if("area")
			var/obj/screen/area_creator/creator = locate() in hud.static_inventory
			creator?.Click()

// --- HELP / DISARM / GRAB / HARM ---
/obj/screen/f13/button/intent
	icon = 'icons/UI/f13_hud/f13_hud_controls.dmi'
	icon_state = "intent"

/obj/screen/f13/button/intent/press(mob/living/carbon/human/H)
	H.a_intent_change(button_id) // ids match INTENT_HELP etc.

/obj/screen/f13/button/intent/refresh(mob/living/carbon/human/H)
	icon_state = (H.a_intent == button_id) ? "intent_on" : "intent"

// --- COMBAT / DEFEND / SPRINT / WALK ---
/obj/screen/f13/button/stance
	icon = 'icons/UI/f13_hud/f13_hud_controls.dmi'
	icon_state = "combat"

/obj/screen/f13/button/stance/press(mob/living/carbon/human/H)
	switch(button_id)
		if("combat")
			SEND_SIGNAL(H, COMSIG_TOGGLE_COMBAT_MODE)
		if("defend")
			H.keybind_toggle_active_blocking()
		if("sprint")
			H.default_toggle_sprint()
		if("walk")
			H.toggle_move_intent(H)

/obj/screen/f13/button/stance/refresh(mob/living/carbon/human/H)
	var/on = FALSE
	switch(button_id)
		if("combat")
			on = !!SEND_SIGNAL(H, COMSIG_COMBAT_MODE_CHECK, COMBAT_MODE_ACTIVE)
		if("defend")
			on = !!(H.combat_flags & COMBAT_FLAG_ACTIVE_BLOCKING)
		if("sprint")
			on = !!(H.combat_flags & COMBAT_FLAG_SPRINT_ACTIVE)
		if("walk")
			on = (H.m_intent == MOVE_INTENT_WALK)
	icon_state = on ? "combat_on" : "combat"

// --- COMPACT / FULLSCREEN: how the window is shown ---
/obj/screen/f13/button/window
	icon = 'icons/UI/f13_hud/f13_hud_controls.dmi'
	icon_state = "combat"

/obj/screen/f13/button/window/get_tip()
	return (button_id == "compact") ? "Put both side panels away. The tabs at the edges of the map bring them back." : "Fill the whole screen, or go back to a window. F11 does the same."

/obj/screen/f13/button/window/press(mob/living/carbon/human/H)
	switch(button_id)
		if("compact")
			H.client?.f13_terminal?.toggle_panel(F13_PANEL_GEAR | F13_PANEL_VITALS, TRUE)
		if("fullscreen")
			H.client?.toggle_fullscreenwindow()

/obj/screen/f13/button/window/refresh(mob/living/carbon/human/H)
	icon_state = (button_id == "fullscreen" && H.client?.is_fullscreen) ? "combat_on" : "combat"

// --- Sprint gauge (replaces the sprint buffer bar) ---
// The needle is one sprite, rotated in code. Full buffer = left, empty = right (red).
#define F13_NEEDLE_SWING 60 // degrees either side of straight up

/obj/screen/f13/sprint_gauge
	name = "sprint buffer"
	icon = 'icons/UI/f13_hud/f13_hud_gauge.dmi'
	icon_state = "face"
	mouse_over_pointer = MOUSE_HAND_POINTER
	var/obj/screen/f13/panel/needle
	/// The same reading on the dock
	var/obj/screen/f13/tube/sprint/strip
	var/last_angle

/obj/screen/f13/sprint_gauge/proc/update_to_mob(mob/living/L)
	var/fraction = 0
	if(L.sprint_buffer_max > 0)
		// Add the regen not yet applied, so the needle moves smoothly between Life() ticks.
		var/buffer = L.sprint_buffer + L.sprint_buffer_regen_ds * (world.time - L.sprint_buffer_regen_last)
		fraction = clamp(buffer / L.sprint_buffer_max, 0, 1)
	strip?.set_fill(fraction)
	var/angle = round((1 - 2 * fraction) * F13_NEEDLE_SWING, 1)
	if(angle == last_angle)
		return
	last_angle = angle
	animate(needle, transform = matrix().Turn(angle), time = 2)

/obj/screen/f13/sprint_gauge/Click()
	if(!hud || usr != hud.mymob || !isliving(usr))
		return TRUE
	var/mob/living/L = usr
	to_chat(L, span_notice("Your sprint buffer's maximum capacity is [L.sprint_buffer_max]. It is currently at [L.sprint_buffer], regenerating at [L.sprint_buffer_regen_ds * 10] per second. Sprinting while this is empty will cost [L.sprint_stamina_cost] stamina per tile."))
	return TRUE

// --- Cooldown bars: only drawn while something is actually cooling down ---
/obj/screen/action_bar/clickdelay/f13
	alpha = 0
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/action_bar/clickdelay/f13/Initialize()
	. = ..()
	transform = null

/obj/screen/action_bar/clickdelay/f13/update_to_mob(mob/living/L)
	. = ..()
	alpha = . ? 255 : 0

/obj/screen/action_bar/resistdelay/f13
	alpha = 0
	layer = HUD_LAYER + 0.1
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = PIXEL_SCALE

/obj/screen/action_bar/resistdelay/f13/Initialize()
	. = ..()
	// stretch the 24x7 bar into a thin strip along the button's bottom edge
	transform = matrix(2, 0, 0, 0, 0.4, -9)

/obj/screen/action_bar/resistdelay/f13/update_to_mob(mob/living/L)
	. = ..()
	alpha = . ? 255 : 0

// --- Vitals ---
/obj/screen/f13/vital
	icon = 'icons/UI/f13_hud/f13_hud_vital_icons.dmi'
	mouse_over_pointer = MOUSE_HAND_POINTER
	var/condition
	var/reading

/obj/screen/f13/vital/get_tip()
	return reading ? "<b>[reading]</b><br>[capitalize(condition)]" : capitalize(condition)

/obj/screen/f13/vital/Click()
	if(hud && usr == hud.mymob)
		to_chat(usr, span_notice("[capitalize(name)]: [reading ? "[reading], " : ""][condition]."))
	return TRUE

// The liquid is one full column that gets squashed from its base; its surface line slides on top.
/obj/screen/f13/tube
	icon = 'icons/UI/f13_hud/f13_hud_tubes.dmi'
	icon_state = "tube_glass"
	mouse_over_pointer = MOUSE_HAND_POINTER
	var/has_surface = TRUE
	/// Pixels of liquid when full
	var/liquid_length = 80
	/// How far the liquid's base is from the centre of the icon
	var/base_offset = 38
	/// Fills from the left instead of from the bottom
	var/level_bar = FALSE
	var/obj/screen/f13/panel/liquid
	var/obj/screen/f13/panel/surface
	var/last_level

/obj/screen/f13/tube/proc/set_fill(fraction)
	var/level = round(clamp(fraction, 0, 1) * liquid_length, 1)
	if(level == last_level)
		return
	last_level = level
	var/filled = level / liquid_length
	var/shift = -base_offset * (1 - filled)
	animate(liquid, transform = level_bar ? matrix(filled, 0, shift, 0, 1, 0) : matrix(1, 0, 0, 0, filled, shift), alpha = level ? 255 : 0, time = 3)
	if(surface)
		animate(surface, transform = matrix(1, 0, 0, 0, 1, level - liquid_length), alpha = level ? 255 : 0, time = 3)

// Stamina left, and how much of the buffer that takes losses first
/obj/screen/f13/tube/stamina
	name = "stamina"
	/// What it shows, or "OFF"
	var/percent

/obj/screen/f13/tube/stamina/get_tip()
	return isnum(percent) ? "<b>[percent]%</b>" : "Off"

/obj/screen/f13/tube/stamina/Click()
	if(hud && usr == hud.mymob)
		hud.staminas?.Click() // the old icon's detailed readout
	return TRUE

/obj/screen/f13/tube/stamina/bar
	icon = 'icons/UI/f13_hud/f13_hud_bars.dmi'
	icon_state = "bar_well"
	has_surface = FALSE
	liquid_length = 123
	base_offset = 61.5

/obj/screen/f13/tube/sprint
	name = "sprint buffer"
	icon = 'icons/UI/f13_hud/f13_hud_sprint_strip.dmi'
	icon_state = "bar_well"
	has_surface = FALSE
	liquid_length = 216
	base_offset = 108
	level_bar = TRUE

/obj/screen/f13/tube/sprint/Click()
	var/datum/hud/human/owner = hud
	return owner?.f13_sprint_gauge?.Click()

/obj/screen/f13/readout
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/f13/readout/proc/set_text(value, color = "#d6d2c8")
	var/new_text = f13_text(value, color)
	if(maptext != new_text)
		maptext = new_text

/obj/screen/f13/readout/special
	icon = 'icons/UI/f13_hud/f13_hud_special.dmi'
	icon_state = null
	maptext_x = 30
	maptext_width = 14
	maptext_height = 14
	var/shown_value

/// Builds the number from one digit overlay per place. The window holds three.
/obj/screen/f13/readout/special/proc/set_value(value)
	if(value == shown_value)
		return
	shown_value = value
	cut_overlays()
	maptext = null
	if(value < 0 || value > 999 || value != round(value))
		set_text(value)
		return
	var/digits = "[value]"
	var/count = length(digits)
	for(var/i in 1 to count)
		var/image/digit = image(icon, icon_state = "special_[copytext(digits, i, i + 1)]")
		digit.pixel_x = (i - 1) * 6 - (count - 1) * 3
		add_overlay(digit)

/obj/screen/f13/readout/box
	icon = 'icons/UI/f13_hud/f13_hud_numbox.dmi'
	icon_state = "number_box"
	maptext_width = 22
	maptext_height = 12

/obj/screen/f13/readout/zone
	maptext_width = 48
	maptext_height = 10

// --- Hands: the lit frame follows the mob's real active hand ---
/obj/screen/inventory/hand/update_icon_state()
	if(icon != 'icons/UI/f13_hud/f13_hud_slots.dmi')
		return ..()
	icon_state = (held_index == hud?.mymob?.active_hand_index) ? "sloton" : "slot"

// --- Target doll ---
/obj/screen/zone_sel/f13
	icon = 'icons/UI/f13_hud/f13_hud_doll.dmi'
	icon_state = "zone_head"

/obj/screen/zone_sel/f13/update_icon_state()
	if(hud?.mymob)
		icon_state = "zone_[hud.mymob.zone_selected]"

/obj/screen/zone_sel/f13/update_overlays()
	..() // the parent's selected-zone shape doesn't fit this doll, so drop it
	return list()

/obj/screen/zone_sel/f13/MouseEntered(location, control, params)
	return // the parent's hover shapes don't fit this doll

/obj/screen/zone_sel/f13/get_zone_at(icon_x, icon_y)
	switch(icon_y)
		if(1 to 6)
			if(icon_x in 13 to 21)
				return BODY_ZONE_PRECISE_R_FOOT
			if(icon_x in 22 to 30)
				return BODY_ZONE_PRECISE_L_FOOT
		if(7 to 14)
			if(icon_x in 14 to 21)
				return BODY_ZONE_R_LEG
			if(icon_x in 22 to 30)
				return BODY_ZONE_L_LEG
		if(15 to 19)
			if(icon_x in 9 to 16)
				return BODY_ZONE_PRECISE_R_HAND
			if(icon_x in 17 to 27)
				return BODY_ZONE_PRECISE_GROIN
			if(icon_x in 28 to 33)
				return BODY_ZONE_PRECISE_L_HAND
		if(20 to 29)
			if(icon_x in 10 to 16)
				return BODY_ZONE_R_ARM
			if(icon_x in 17 to 27)
				return BODY_ZONE_CHEST
			if(icon_x in 28 to 33)
				return BODY_ZONE_L_ARM
		if(30 to 41)
			if(icon_x in 15 to 27)
				if((icon_y in 36 to 38) && (icon_x in 18 to 24))
					return BODY_ZONE_PRECISE_EYES
				if((icon_y in 31 to 32) && (icon_x in 19 to 23))
					return BODY_ZONE_PRECISE_MOUTH
				return BODY_ZONE_HEAD

#endif
