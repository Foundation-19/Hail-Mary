// The F13 look for the dead: what a ghost can do, on a small plate at the bottom of the map.
#ifdef F13_HUD_V13

/datum/hud/ghost
	/// Where each button goes when nothing is trimmed
	var/list/f13_homes

/datum/hud/ghost/New(mob/owner)
	..()
	// The plate is 177 wide and centred. Places on it are from its bottom left.
	var/obj/screen/f13/panel/plate = new
	plate.icon = 'icons/UI/f13_hud/f13_hud_ghost.dmi'
	plate.icon_state = "plate"
	plate.layer = HUD_LAYER - 0.1
	f13_add(plate, 0, 0)
	f13_button("jump", "JUMP", "act_jump", 7, 23)
	f13_button("orbit", "ORBIT", "orbit", 62, 23)
	f13_button("body", "BODY", "rest", 117, 23)
	f13_button("teleport", "TELE", "act_fixdir", 7, 7)
	f13_button("roles", "ROLES", "ghost_role", 62, 7)
	f13_button("language", "LANG", "act_bite", 117, 7)
	HandlePlanes()

/datum/hud/ghost/Destroy()
	f13_homes = null
	return ..()

/datum/hud/ghost/proc/f13_add(obj/screen/S, x, y)
	S.hud = src
	S.screen_loc = f13_map_loc("CENTER", x - 72, y + 5)
	static_inventory += S

/datum/hud/ghost/proc/f13_button(id, label, glyph, x, y)
	var/obj/screen/f13/button/ghost/B = new
	B.setup(id, label, glyph)
	f13_add(B, x, y)

/datum/hud/ghost/proc/f13_arrange()
	LAZYINITLIST(f13_homes)
	for(var/obj/screen/S as anything in static_inventory)
		if(!f13_homes[S])
			f13_homes[S] = S.screen_loc
		S.screen_loc = f13_inset(f13_homes[S])

/obj/screen/f13/button/ghost
	icon = 'icons/UI/f13_hud/f13_hud_controls.dmi'
	icon_state = "combat"
	mouse_over_pointer = MOUSE_HAND_POINTER

/obj/screen/f13/button/ghost/get_tip()
	switch(button_id)
		if("jump")
			return "Go to someone"
		if("orbit")
			return "Follow someone or something around"
		if("body")
			return "Go back into your body, if it can still hold you"
		if("teleport")
			return "Go to an area"
		if("roles")
			return "See which roles are open to the dead"
		if("language")
			return "See the languages you know"

/obj/screen/f13/button/ghost/MouseEntered(location, control, params)
	..()
	icon_state = "combat_on"

/obj/screen/f13/button/ghost/MouseExited(location, control, params)
	..()
	icon_state = initial(icon_state)

/obj/screen/f13/button/ghost/Click()
	var/mob/dead/observer/G = usr
	if(!hud || G != hud.mymob || !istype(G))
		return TRUE
	switch(button_id)
		if("jump")
			G.jumptomob()
		if("orbit")
			G.follow()
		if("body")
			G.reenter_corpse()
		if("teleport")
			G.dead_tele()
		if("roles")
			G.open_spawners_menu()
		if("language")
			var/datum/language_holder/languages = G.get_language_holder()
			languages.open_language_menu(G)
	return TRUE

#endif
