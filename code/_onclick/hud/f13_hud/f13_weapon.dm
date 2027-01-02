// The controls of the gun in hand: its safety, fire mode, scope and whatever else it has. They take the place of the title above the
// actions while there is a gun to use them on, and sit on top of the dock while the gear panel is closed.
#ifdef F13_HUD_V13

#define F13_WEAPON_CELLS 5
#define F13_WEAPON_ICON 'icons/UI/f13_hud/f13_hud_weapon.dmi'

/obj/screen/f13/weapon
	icon = F13_WEAPON_ICON
	icon_state = null
	layer = HUD_LAYER - 0.2
	maptext_y = 1
	maptext_height = 13
	/// What it does: an argument for ui_action_click(), or the type of one of the gun's actions
	var/control
	/// What pointing at it says it is set to
	var/setting

/obj/screen/f13/weapon/get_tip()
	return setting

/obj/screen/f13/weapon/Click()
	var/datum/hud/human/owner = hud
	if(!control || !istype(owner) || usr != owner.mymob || usr.stat || usr.restrained() || !usr.CheckActionCooldown())
		return TRUE
	var/obj/item/gun/G = usr.get_active_held_item()
	if(!istype(G))
		return TRUE
	if(ispath(control))
		var/datum/action/action = locate(control) in G.actions
		action?.Trigger()
	else
		G.ui_action_click(usr, control)
	owner.f13_refresh_weapon(usr)
	return TRUE

/obj/screen/f13/weapon/proc/show(state, text, x, width)
	if(icon_state != state)
		icon_state = state
		maptext_x = x
		maptext_width = width
	var/wanted = text ? f13_text(text) : null
	if(maptext != wanted)
		maptext = wanted

/// One of up to five next to each other
/// * entry - one of f13_controls(), or null for none
/obj/screen/f13/weapon/proc/show_control(list/entry, index, count)
	var/static/list/places = list( // where each of them starts, and how wide they are
		list(list(1), 95),
		list(list(1, 49), 47),
		list(list(1, 33, 65), 31),
		list(list(1, 25, 49, 73), 23),
		list(list(1, 21, 40, 59, 78), 18))
	control = entry?[1]
	if(!control)
		show()
		return
	name = entry[2]
	setting = entry[5]
	var/list/place = places[count]
	show("[entry[4]]_[count]_[index]", entry[3], place[1][index], place[2])

/// The button for what there is to know about the gun. It is as wide as the strip if there are no others.
/obj/screen/f13/weapon/info
	name = "weapon info"

/obj/screen/f13/weapon/info/proc/show_for(obj/item/gun/G, count)
	control = G ? "Weapon Info" : null
	setting = G ? capitalize(G.name) : null
	if(!G)
		show()
	else if(count)
		show("info", "i", 97, 12)
	else
		show("info_wide", "WEAPON INFO", 1, 108)

/// What can be set on this gun, as lists of what does it, its name, a short one, how it is lit, and what it is set to
/obj/item/gun/proc/f13_controls()
	. = list()
	if(!restrict_safety)
		. += list(list("safety", "safety", safety ? "SAFE" : "LIVE", safety ? "off" : "live", safety ? "On" : "Off"))
	if(length(firemodes) > 1 && sel_mode <= length(firemodes))
		var/datum/firemode/mode = firemodes[sel_mode]
		var/label = "SEMI"
		switch(mode.fire_type)
			if(GUN_FIREMODE_AUTO)
				label = "AUTO"
			if(GUN_FIREMODE_BURST)
				label = "[mode.burst_count]-RD"
		. += list(list("fire mode", "fire mode", label, "off", mode.name))
	if(zoom_factor > 0)
		. += list(list("scope", "scope", "ZOOM", zoomed ? "on" : "off", zoomed ? "Looking through it" : "Not in use"))
	for(var/datum/action/item_action/action in actions)
		if(action.f13_label)
			. += list(list(action.type, action.name, action.f13_label, action.is_on() ? "on" : "off", action.desc || (action.is_on() ? "On" : "Off")))

/datum/hud/human/f13_has_controls(obj/item/I)
	return istype(I, /obj/item/gun)

/datum/hud/human/proc/f13_refresh_weapon(mob/living/carbon/human/H)
	var/obj/item/gun/G = H.get_active_held_item()
	if(!istype(G))
		G = null
	var/list/controls = G?.f13_controls()
	var/count = min(length(controls), F13_WEAPON_CELLS)
	for(var/i in 1 to F13_WEAPON_CELLS)
		var/obj/screen/f13/weapon/cell = f13_weapon_cells[i]
		cell.show_control(i <= count ? controls[i] : null, i, count)
	f13_weapon_info.show_for(G, count)
	f13_weapon_plate.icon_state = G ? "plate" : null
	for(var/obj/screen/title as anything in f13_actions_title)
		title.invisibility = G ? INVISIBILITY_ABSTRACT : 0

/// Makes the strip
/// * loc - where it goes on the gear panel
/datum/hud/human/proc/f13_add_weapon(loc)
	f13_weapon_plate = f13_panel(F13_WEAPON_ICON, null, null, -0.3)
	f13_place(f13_weapon_plate, F13_PANEL_GEAR, 58, 62, TRUE)
	f13_weapon_cells = list()
	for(var/i in 1 to F13_WEAPON_CELLS)
		f13_weapon_cells += f13_place(f13_add(new /obj/screen/f13/weapon, loc), F13_PANEL_GEAR, 58, 62)
	f13_weapon_info = f13_place(f13_add(new /obj/screen/f13/weapon/info, loc), F13_PANEL_GEAR, 58, 62)

// ---------------------------------------------------------------- what the gun's own actions are called on it

/datum/action/item_action
	/// Short name for the button a gun's controls have for this. Without one it stays on the bar at the top.
	var/f13_label

/datum/action/item_action/proc/is_on()
	return FALSE

/datum/action/item_action/is_filed()
	return ..() || (f13_label && istype(owner?.hud_used, /datum/hud/human) && istype(target, /obj/item/gun))

/datum/action/item_action/toggle_gunlight
	f13_label = "LAMP"

/datum/action/item_action/toggle_gunlight/is_on()
	var/obj/item/gun/G = target
	return G.gun_light?.on

/datum/action/item_action/toggle_sidewinder
	f13_label = "SPIN"
	desc = "Changes the caliber it takes, once it is unloaded."

/datum/action/item_action/toggle_armgun
	f13_label = "TURN"

/datum/action/item_action/toggle_armgun/is_on()
	var/obj/item/gun/ballistic/automatic/varmint/bushmaster_arm_gun/G = target
	return istype(G) && G.turnt

/datum/action/item_action/zoom_lock_action
	f13_label = "LOCK"
	desc = "Changes how the view follows your aim."

// ---------------------------------------------------------------- what there is to know about it

/// Opens the page of a gun. Returns FALSE if it can't.
/proc/f13_show_weapon(who, obj/item/gun/G)
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal)
		return FALSE
	var/datum/f13_window/weapon/page = locate() in terminal.windows
	if(!page)
		page = new
	page.about(G)
	return !!terminal.open_window(page)

/datum/f13_window/weapon
	title = "WEAPON"
	var/datum/weakref/subject
	/// What the gun says about itself. Working that out makes a projectile, so it is kept for a moment.
	var/list/details
	var/read_again = 0

/datum/f13_window/weapon/proc/about(obj/item/gun/G)
	subject = WEAKREF(G)
	read_again = 0

/datum/f13_window/weapon/usable()
	var/obj/item/gun/G = subject?.resolve()
	return G && get_dist(get_turf(G), get_turf(terminal.owner.mob)) <= 1

/datum/f13_window/weapon/proc/fact(name, value, color = F13_DIM)
	if(!isnull(value))
		put(f13_item(name, color = color, right = "[value]"))

/datum/f13_window/weapon/build()
	var/obj/item/gun/G = subject.resolve()
	if(world.time >= read_again)
		details = G.ui_data(terminal.owner.mob)
		read_again = world.time + 2 SECONDS
	title = uppertext(f13_plain(G.name))
	if(length(G.firemodes))
		card("modes", "FIRE MODES")
		for(var/i in 1 to length(G.firemodes))
			var/datum/firemode/mode = G.firemodes[i]
			var/list/item = f13_item(mode.name, "mode", i)
			item["on"] = (i == G.sel_mode)
			item["desc"] = mode.desc
			put(item)
	card("gun", "THE GUN")
	if(details["max_shells"])
		fact("Loaded", "[details["current_ammo"]] of [details["max_shells"]]", F13_TEXT)
	fact("Caliber", details["caliber"])
	if(details["charge_cost"])
		fact("Charge", isnull(details["cell_charge"]) ? "no cell" : "[round(details["cell_charge"])]%", F13_TEXT)
		if(details["max_shots"])
			fact("Shots left", "[details["shots_remaining"]] of [details["max_shots"]]", F13_TEXT)
		fact("Power for a shot", details["charge_cost"])
	fact("Damage multiplier", "[details["damage_multiplier"]]x")
	fact("Time between shots", "[details["fire_delay"]] ms")
	if(details["burst"] > 1)
		fact("Shots in a burst", details["burst"])
		fact("Time between those", "[details["burst_delay"]] ms")
	if(details["projectile_name"])
		card("round", "WHAT IT FIRES")
		fact(capitalize(details["projectile_name"]), "")
		fact("Damage", details["projectile_damage"], F13_TEXT)
		fact("Armor penetration", details["projectile_AP"])
		fact("Recoil", "[details["projectile_recoil"]]x")
	card("handling", "HANDLING")
	if(!length(details["recoil_info"]))
		fact("Recoil", "none")
	for(var/list/recoil in details["recoil_info"])
		fact(recoil["name"], recoil["value"])
	fact("Hit with it", "[details["force"]] damage")
	if(details["armor_penetration"])
		fact("Armor penetration", "[details["armor_penetration"]]%")
	if(length(details["attachments"]))
		card("parts", "ATTACHMENTS")
		for(var/list/part in details["attachments"])
			var/list/item = f13_item(capitalize(part["name"]))
			item["desc"] = f13_plain(part["desc"])
			put(item)

/datum/f13_window/weapon/act(action, arg, params, text)
	if(action != "mode")
		return FALSE
	var/obj/item/gun/G = subject.resolve()
	if(!terminal.owner.mob.incapacitated())
		G.choose_firemode(arg, terminal.owner.mob)
	read_again = 0
	terminal.last_state = null
	return TRUE

#undef F13_WEAPON_CELLS
#undef F13_WEAPON_ICON

#endif
