//VEHICLE DEFAULT HANDLING
/obj/vehicle/proc/generate_actions()
	return

/obj/vehicle/proc/generate_action_type(actiontype)
	var/datum/action/vehicle/A = new actiontype
	if(!istype(A))
		return
	A.vehicle_target = src
	return A

/obj/vehicle/proc/initialize_passenger_action_type(actiontype)
	autogrant_actions_passenger += actiontype
	for(var/i in occupants)
		grant_passenger_actions(i)	//refresh

/obj/vehicle/proc/initialize_controller_action_type(actiontype, control_flag)
	LAZYINITLIST(autogrant_actions_controller["[control_flag]"])
	autogrant_actions_controller["[control_flag]"] += actiontype
	for(var/i in occupants)
		grant_controller_actions(i)	//refresh

/obj/vehicle/proc/grant_action_type_to_mob(actiontype, mob/m)
	if(isnull(occupants[m]) || !actiontype)
		return FALSE
	LAZYINITLIST(occupant_actions[m])
	var/list/actions_list = occupant_actions[m]
	if(actions_list[actiontype])
		return TRUE
	var/datum/action/action = generate_action_type(actiontype)
	action.Grant(m)
	actions_list[action.type] = action
	if(!controls_batch)
		organize_controls(m)
	return TRUE

/obj/vehicle/proc/remove_action_type_from_mob(actiontype, mob/m)
	if(isnull(occupants[m]) || !actiontype)
		return FALSE
	LAZYINITLIST(occupant_actions[m])
	var/list/actions_list = occupant_actions[m]
	if(actions_list[actiontype])
		var/datum/action/action = actions_list[actiontype]
		actions_list -= actiontype
		// It holds a signal on the vehicle, so it can't just be dropped
		qdel(action)
		if(!controls_batch)
			organize_controls(m)
	return TRUE

/obj/vehicle/proc/grant_passenger_actions(mob/M)
	controls_batch++
	for(var/v in autogrant_actions_passenger)
		grant_action_type_to_mob(v, M)
	controls_batch--
	if(!controls_batch)
		organize_controls(M)

/obj/vehicle/proc/remove_passenger_actions(mob/M)
	controls_batch++
	for(var/v in autogrant_actions_passenger)
		remove_action_type_from_mob(v, M)
	controls_batch--
	if(!controls_batch)
		organize_controls(M)

/obj/vehicle/proc/grant_controller_actions(mob/M)
	if(!istype(M) || isnull(occupants[M]))
		return FALSE
	controls_batch++
	for(var/i in GLOB.bitflags)
		if(occupants[M] & i)
			grant_controller_actions_by_flag(M, i)
	controls_batch--
	if(!controls_batch)
		organize_controls(M)
	return TRUE

/obj/vehicle/proc/remove_controller_actions(mob/M)
	if(!istype(M) || isnull(occupants[M]))
		return FALSE
	controls_batch++
	for(var/i in GLOB.bitflags)
		remove_controller_actions_by_flag(M, i)
	controls_batch--
	if(!controls_batch)
		organize_controls(M)
	return TRUE

/obj/vehicle/proc/grant_controller_actions_by_flag(mob/M, flag)
	if(!istype(M))
		return FALSE
	controls_batch++
	for(var/v in autogrant_actions_controller["[flag]"])
		grant_action_type_to_mob(v, M)
	controls_batch--
	if(!controls_batch)
		organize_controls(M)
	return TRUE

/obj/vehicle/proc/remove_controller_actions_by_flag(mob/M, flag)
	if(!istype(M))
		return FALSE
	controls_batch++
	for(var/v in autogrant_actions_controller["[flag]"])
		remove_action_type_from_mob(v, M)
	controls_batch--
	if(!controls_batch)
		organize_controls(M)
	return TRUE

/obj/vehicle/proc/cleanup_actions_for_mob(mob/M)
	if(!istype(M))
		return FALSE
	var/list/actions_list = occupant_actions[M]
	for(var/path in actions_list)
		stack_trace("Leftover action type [path] in vehicle type [type] for mob type [M.type] - THIS SHOULD NOT BE HAPPENING!")
		var/datum/action/action = actions_list[path]
		actions_list -= path
		qdel(action)
	occupant_actions -= M
	var/list/drawers = LAZYACCESS(occupant_drawers, M)
	for(var/drawer_type in drawers)
		qdel(drawers[drawer_type])
	LAZYREMOVE(occupant_drawers, M)
	return TRUE

//Grouping

/**
 * Files this mob's buttons for the vehicle into drawers by their drawer_type, then puts the ones left on the bar in their
 * control_order. A drawer is only made for two buttons or more: a lone button stands on the bar where its drawer would.
 */
/obj/vehicle/proc/organize_controls(mob/M)
	if(QDELETED(M))
		return
	var/list/held = occupant_actions[M]
	var/list/groups = list()
	for(var/path in held)
		var/datum/action/vehicle/action = held[path]
		if(istype(action) && action.drawer_type)
			LAZYADD(groups[action.drawer_type], action)
	var/list/drawers = occupant_drawers?[M]
	for(var/drawer_type in drawers?.Copy())
		if(length(groups[drawer_type]) < 2)
			var/datum/action/drawer/stale = drawers[drawer_type]
			drawers -= drawer_type
			qdel(stale)
	for(var/drawer_type in groups)
		var/list/members = groups[drawer_type]
		if(length(members) < 2)
			continue
		var/list/ordering = list()
		for(var/datum/action/vehicle/member as anything in members)
			ordering[member] = member.control_order
		sortTim(ordering, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE)
		var/datum/action/drawer/vehicle/drawer = drawers?[drawer_type]
		if(!drawer)
			drawer = new drawer_type()
			drawer.vehicle_target = src
			LAZYINITLIST(occupant_drawers)
			LAZYINITLIST(occupant_drawers[M])
			drawers = occupant_drawers[M]
			drawers[drawer_type] = drawer
			drawer.Grant(M)
		drawer.set_members(ordering)
	if(!length(LAZYACCESS(occupant_drawers, M)))
		LAZYREMOVE(occupant_drawers, M)
	sort_controls(M)
	M.update_action_buttons()

/// Where a button of this vehicle's goes along the bar
/obj/vehicle/proc/get_control_order(datum/action/action)
	if(istype(action, /datum/action/drawer/vehicle))
		var/datum/action/drawer/vehicle/drawer = action
		return drawer.control_order
	var/datum/action/vehicle/control = action
	if(!istype(control))
		return 50
	if(!control.drawer_type)
		return control.control_order
	// One left out of a drawer that was never made stands where the drawer would, in its order within it
	var/datum/action/drawer/vehicle/drawer_type = control.drawer_type
	return initial(drawer_type.control_order) + control.control_order * 0.01

/// Puts this vehicle's buttons on the bar in their order, in the places they already take among the mob's other buttons
/obj/vehicle/proc/sort_controls(mob/M)
	var/list/mine = list()
	var/list/held = occupant_actions[M]
	for(var/path in held)
		mine[held[path]] = TRUE
	var/list/drawers = LAZYACCESS(occupant_drawers, M)
	for(var/drawer_type in drawers)
		mine[drawers[drawer_type]] = TRUE
	var/list/slots = list()
	var/list/ordering = list()
	for(var/index in 1 to length(M.actions))
		var/datum/action/action = M.actions[index]
		if(mine[action] && !action.is_filed())
			slots += index
			ordering[action] = get_control_order(action)
	if(length(slots) < 2)
		return
	sortTim(ordering, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE)
	for(var/index in 1 to length(slots))
		M.actions[slots[index]] = ordering[index]

/// A drawer of a vehicle's buttons
/datum/action/drawer/vehicle
	icon_icon = VEHICLE_CONTROLS_ICON
	/// Where it goes along the bar among the vehicle's other buttons
	var/control_order = 50
	var/obj/vehicle/vehicle_target

/datum/action/drawer/vehicle/Destroy()
	vehicle_target = null
	return ..()

/datum/action/drawer/vehicle/drive
	name = "Driving"
	desc = "The gear lever, cruise control, handbrake and the rest of the driving controls."
	button_icon_state = "drawer_drive"
	control_order = 20

/datum/action/drawer/vehicle/lights
	name = "Lights & Signals"
	desc = "Headlights, horn and sirens."
	button_icon_state = "drawer_lights"
	control_order = 30

/datum/action/drawer/vehicle/cabin
	name = "Cabin"
	desc = "Doors, locks, windows, your seatbelt, the hitch and the key."
	button_icon_state = "drawer_cabin"
	control_order = 40

/datum/action/drawer/vehicle/weapons
	name = "Weapons"
	desc = "The guns you fire from the seat, their ammunition and the rest of the vehicle's armament."
	button_icon_state = "drawer_weapons"
	control_order = 50

//ACTION DATUMS

/datum/action/vehicle
	check_flags = AB_CHECK_RESTRAINED | AB_CHECK_STUN | AB_CHECK_CONSCIOUS
	icon_icon = 'icons/mob/actions/actions_vehicle.dmi'
	button_icon_state = "vehicle_eject"
	var/obj/vehicle/vehicle_target
	/// The kind of drawer the button is filed in, alongside the vehicle's others of the kind
	var/datum/action/drawer/vehicle/drawer_type
	/// Where it goes along the bar, or in its drawer, among the vehicle's other buttons. Lower comes first.
	var/control_order = 50
	/// Whether the icon has a lit "_on" state, shown while get_lit() says so
	var/lights_up = FALSE

/// Whether what this button switches is on right now
/datum/action/vehicle/proc/get_lit()
	return FALSE

/// A short reading to show along the bottom of the button, or null for none
/datum/action/vehicle/proc/get_readout()
	return null

/// The colour the reading is shown in
/datum/action/vehicle/proc/get_readout_colour()
	return VEHICLE_READOUT_NORMAL

/datum/action/vehicle/UpdateButtonIcon(status_only = FALSE, force = FALSE)
	if(lights_up)
		button_icon_state = get_lit() ? "[initial(button_icon_state)]_on" : initial(button_icon_state)
	. = ..()
	set_button_readout(get_readout(), get_readout_colour())

/datum/action/vehicle/sealed
	var/obj/vehicle/sealed/vehicle_entered_target

/datum/action/vehicle/sealed/climb_out
	name = "Climb Out"
	desc = "Climb out of your vehicle!"
	button_icon_state = "car_eject"

/datum/action/vehicle/sealed/climb_out/Trigger()
	if(..() && istype(vehicle_entered_target))
		vehicle_entered_target.mob_try_exit(owner, owner)

/datum/action/vehicle/ridden
	var/obj/vehicle/ridden/vehicle_ridden_target

/datum/action/vehicle/sealed/remove_key
	name = "Remove key"
	desc = "Take your key out of the vehicle's ignition"
	button_icon_state = "car_removekey"

/datum/action/vehicle/sealed/remove_key/Trigger()
	vehicle_entered_target.remove_key(owner)
