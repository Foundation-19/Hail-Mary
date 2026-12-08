// The driver's buttons: which light up, what they read out, and keeping them up to date while somebody is inside

/obj/vehicle/sealed/modular
	/// The timer that next checks the buttons of the people inside for a light or reading that changed
	var/control_refresh_timer

/obj/vehicle/sealed/modular/generate_action_type(actiontype)
	. = ..()
	var/datum/action/vehicle/control = .
	if(!istype(control))
		return
	// The shared sealed vehicle buttons, redrawn to match the rest of the dashboard
	if(istype(control, /datum/action/vehicle/sealed/climb_out))
		control.icon_icon = VEHICLE_CONTROLS_ICON
		control.button_icon_state = "exit"
		control.control_order = 99
	else if(istype(control, /datum/action/vehicle/sealed/remove_key))
		control.icon_icon = VEHICLE_CONTROLS_ICON
		control.button_icon_state = "key"
		control.drawer_type = /datum/action/drawer/vehicle/cabin
		control.control_order = 6

/obj/vehicle/sealed/modular/organize_controls(mob/M)
	. = ..()
	start_control_refresh()

/// Starts checking the buttons of the people inside every so often, if it isn't already
/obj/vehicle/sealed/modular/proc/start_control_refresh()
	if(control_refresh_timer || QDELETED(src) || !length(occupant_actions))
		return
	control_refresh_timer = addtimer(CALLBACK(src, PROC_REF(control_refresh_tick)), VEHICLE_CONTROLS_REFRESH, TIMER_STOPPABLE)

/obj/vehicle/sealed/modular/proc/control_refresh_tick()
	control_refresh_timer = null
	if(QDELETED(src))
		return
	refresh_controls()
	start_control_refresh()

/// Checks the buttons again straight after something was pressed, rather than at the next tick of the refresh
/obj/vehicle/sealed/modular/proc/queue_control_refresh()
	addtimer(CALLBACK(src, PROC_REF(refresh_controls)), 1, TIMER_UNIQUE)

/// Redraws every button of the people inside whose light, reading or availability changed since it was last drawn
/obj/vehicle/sealed/modular/proc/refresh_controls()
	if(QDELETED(src))
		return
	for(var/mob/M as anything in occupant_actions)
		var/list/held = occupant_actions[M]
		for(var/path in held)
			var/datum/action/vehicle/control = held[path]
			if(istype(control))
				control.refresh_if_changed()
		var/list/drawers = LAZYACCESS(occupant_drawers, M)
		for(var/drawer_type in drawers)
			var/datum/action/drawer/vehicle/drawer = drawers[drawer_type]
			drawer.refresh_if_changed()

/datum/action/vehicle
	/// What the button showed when it was last drawn, so it is only drawn again when that changes
	var/control_signature

/datum/action/vehicle/proc/refresh_if_changed()
	if(!owner || !button)
		return
	var/signature = "[get_lit()]|[get_readout()]|[get_readout_colour()]|[IsAvailable(TRUE)]"
	if(signature == control_signature)
		return
	control_signature = signature
	UpdateButtonIcon()

/datum/action/drawer/vehicle
	var/control_signature

/// A short reading to show along the bottom of the drawer while it is shut, or null for none
/datum/action/drawer/vehicle/proc/get_readout()
	return null

/datum/action/drawer/vehicle/proc/refresh_if_changed()
	if(!owner || !button)
		return
	var/signature = "[get_readout()]|[open]"
	if(signature == control_signature)
		return
	control_signature = signature
	UpdateButtonIcon()

/datum/action/drawer/vehicle/UpdateButtonIcon(status_only = FALSE, force = FALSE)
	. = ..()
	// Left, clear of the arrow in the corner
	set_button_readout(get_readout(), "#ffc440", "left")

/datum/action/drawer/vehicle/drive/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = vehicle_target
	if(!istype(vehicle) || !vehicle.has_transmission)
		return null
	return vehicle.get_gear_label()

/// The driver reads their seat weapons off the drawer while it is shut
/datum/action/drawer/vehicle/weapons/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = vehicle_target
	if(!istype(vehicle) || !vehicle.is_driver(owner))
		return null
	var/list/weapons = vehicle.get_driver_weapons()
	return length(weapons) ? vehicle.get_weapons_readout(weapons) : null

/// The modular vehicle this button works, or null
/datum/action/vehicle/sealed/modular/proc/get_vehicle()
	RETURN_TYPE(/obj/vehicle/sealed/modular)
	var/obj/vehicle/sealed/modular/vehicle = vehicle_entered_target
	return istype(vehicle) ? vehicle : null

/datum/action/vehicle/sealed/modular/Trigger()
	. = ..()
	if(.)
		var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
		vehicle?.queue_control_refresh()

//What lights up

/datum/action/vehicle/sealed/modular/toggle_engine/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.engine_on

/datum/action/vehicle/sealed/modular/toggle_engine/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	if(!vehicle)
		return null
	var/fuel = 0
	var/capacity = 0
	for(var/datum/vehicle_part/fuel_tank/tank in vehicle.parts)
		fuel += tank.fuel_amount
		capacity += tank.capacity
	if(!capacity)
		return null
	var/percent = round(100 * fuel / capacity)
	// Only worth a glance once it is getting low
	return percent < 25 ? "[percent]%" : null

/datum/action/vehicle/sealed/modular/headlights/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.headlights_on

/datum/action/vehicle/sealed/modular/siren/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle && world.time < vehicle.next_siren_time

/datum/action/vehicle/sealed/modular/strafe/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.strafing

/datum/action/vehicle/sealed/modular/zoom/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.is_zoomed(owner)

/datum/action/vehicle/sealed/modular/landing/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.landed

/datum/action/vehicle/sealed/modular/smoke/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	if(!vehicle || world.time >= vehicle.next_smoke_time)
		return null
	return "[CEILING((vehicle.next_smoke_time - world.time) / 10, 1)]s"

/datum/action/vehicle/sealed/modular/rev/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle && world.time < vehicle.rev_until

/datum/action/vehicle/sealed/modular/cruise/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.cruise_speed > 0

/datum/action/vehicle/sealed/modular/handbrake/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle && (vehicle.drift_dir || world.time < vehicle.spin_until)

/datum/action/vehicle/sealed/modular/four_wheel/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.four_wheel_engaged

/datum/action/vehicle/sealed/modular/diff_lock/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.diff_lock_engaged

/datum/action/vehicle/sealed/modular/nitro/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.nitro_active

/datum/action/vehicle/sealed/modular/nitro/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	var/datum/vehicle_part/tool/nitro/nitro = vehicle?.get_nitro()
	return nitro ? "[nitro.charges]" : null

/datum/action/vehicle/sealed/modular/harpoon/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return !!vehicle?.hook_target

/datum/action/vehicle/sealed/modular/hitch/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return !!vehicle?.towing

/datum/action/vehicle/sealed/modular/doors/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	if(!vehicle)
		return FALSE
	for(var/datum/vehicle_part/door/door in vehicle.get_doors())
		if(door.is_functional() && door.open)
			return TRUE
	return FALSE

/datum/action/vehicle/sealed/modular/locks/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.is_locked()

/datum/action/vehicle/sealed/modular/windows/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	if(!vehicle)
		return FALSE
	for(var/datum/vehicle_part/window/window in vehicle.get_windows())
		if(window.is_functional() && window.open)
			return TRUE
	return FALSE

/datum/action/vehicle/sealed/modular/seatbelt/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	var/datum/vehicle_part/seat/seat = vehicle?.get_seat_of(owner)
	return seat?.belted

/datum/action/vehicle/sealed/modular/ammo/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	if(!vehicle)
		return FALSE
	for(var/datum/vehicle_part/hardpoint/weapon in vehicle.parts)
		if(weapon.special_ammo > 0 && weapon.special_selected)
			return TRUE
	return FALSE

/datum/action/vehicle/sealed/modular/weapon_select/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.get_weapons_readout(vehicle.get_selected_weapons(owner))

/datum/action/vehicle/sealed/modular/weapon_select/get_readout_colour()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle ? vehicle.get_weapons_readout_colour(vehicle.get_selected_weapons(owner)) : ..()

/datum/action/vehicle/sealed/modular/tail_gun/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.get_weapons_readout(vehicle.get_driver_weapons())

/datum/action/vehicle/sealed/modular/tail_gun/get_readout_colour()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle ? vehicle.get_weapons_readout_colour(vehicle.get_driver_weapons()) : ..()

/datum/action/vehicle/sealed/modular/clear_jam/get_lit()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	return vehicle?.has_jammed_guns()

/datum/action/vehicle/sealed/modular/hazard/get_readout()
	var/obj/vehicle/sealed/modular/vehicle = get_vehicle()
	var/datum/vehicle_part/tool/hazard_rack/rack = vehicle?.get_hazard_rack()
	return rack ? "[length(rack.stock)]" : null
