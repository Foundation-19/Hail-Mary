// Fallout 13 HUD v13 screen objects.
#ifdef F13_HUD_V13

/obj/screen/f13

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
	to_chat(H, span_warning("[uppertext(name)] isn't hooked up yet."))

// --- ACTIONS grid ---
/obj/screen/f13/button/action
	icon = 'icons/UI/f13_hud/f13_hud_actions.dmi'
	icon_state = "action"
	text_height = 14

/obj/screen/f13/button/action/press(mob/living/carbon/human/H)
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
		else
			return ..()

// --- HELP / DISARM / GRAB / HARM ---
/obj/screen/f13/button/intent
	icon = 'icons/UI/f13_hud/f13_hud_controls.dmi'
	icon_state = "intent"

/obj/screen/f13/button/intent/press(mob/living/carbon/human/H)
	H.a_intent_change(button_id) // ids match INTENT_HELP etc.

/obj/screen/f13/button/intent/refresh(mob/living/carbon/human/H)
	icon_state = (H.a_intent == button_id) ? "intent_on" : "intent"

// --- COMBAT / DEFEND / SPRINT / WALK / STYLE / DODGE ---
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
		else
			return ..()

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

// --- Sprint gauge (replaces the sprint buffer bar) ---
// The needle is one sprite, rotated in code. Full buffer = left, empty = right (red).
#define F13_NEEDLE_SWING 60 // degrees either side of straight up

/obj/screen/f13/sprint_gauge
	name = "sprint buffer"
	icon = 'icons/UI/f13_hud/f13_hud_gauge.dmi'
	icon_state = "face"
	mouse_over_pointer = MOUSE_HAND_POINTER
	var/obj/screen/f13/panel/needle
	var/last_angle

/obj/screen/f13/sprint_gauge/proc/update_to_mob(mob/living/L)
	var/fraction = 0
	if(L.sprint_buffer_max > 0)
		// Add the regen not yet applied, so the needle moves smoothly between Life() ticks.
		var/buffer = L.sprint_buffer + L.sprint_buffer_regen_ds * (world.time - L.sprint_buffer_regen_last)
		fraction = clamp(buffer / L.sprint_buffer_max, 0, 1)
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

// --- Vitals ---
/obj/screen/f13/vital
	icon = 'icons/UI/f13_hud/f13_hud_vital_icons.dmi'

/obj/screen/f13/tube
	icon = 'icons/UI/f13_hud/f13_hud_tubes.dmi'
	icon_state = "tube_glass"

// The liquid is one full column that gets squashed from the bottom; its surface line slides on top.
#define F13_LIQUID_HEIGHT 80 // pixels of liquid when full
#define F13_LIQUID_SQUASH_OFFSET 38 // column's bottom edge, in pixels below the icon's centre

/obj/screen/f13/tube
	var/obj/screen/f13/panel/liquid
	var/obj/screen/f13/panel/surface
	var/last_level

/obj/screen/f13/tube/proc/set_fill(fraction)
	var/level = round(clamp(fraction, 0, 1) * F13_LIQUID_HEIGHT, 1)
	if(level == last_level)
		return
	last_level = level
	var/filled = level / F13_LIQUID_HEIGHT
	var/matrix/column = matrix()
	column.Scale(1, filled)
	column.Translate(0, -F13_LIQUID_SQUASH_OFFSET * (1 - filled))
	animate(liquid, transform = column, alpha = level ? 255 : 0, time = 3)
	animate(surface, transform = matrix(1, 0, 0, 0, 1, level - F13_LIQUID_HEIGHT), alpha = level ? 255 : 0, time = 3)

/obj/screen/f13/readout
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/f13/readout/proc/set_text(value)
	var/new_text = f13_text(value)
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
