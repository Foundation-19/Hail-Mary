/**
 * A door on one cell of the vehicle. Somebody can only climb in or out through a door that is open,
 * and a closed, locked door keeps outsiders out. A door that has been smashed hangs open for good.
 * A cabin only shields its crew from bullets while every door is shut and every window is whole.
 */
/datum/vehicle_part/door
	name = "door"
	desc = "Keeps the weather, and the wasteland, out."
	slot = VPART_SLOT_DOOR
	max_integrity = 80
	mass = 25
	item_icon = 'icons/obj/stack_objects.dmi'
	item_icon_state = "sheet-metal"
	var/open = FALSE
	var/locked = FALSE

/// A broken door hangs open
/datum/vehicle_part/door/proc/is_open()
	return open || !is_functional()

/// Returns TRUE if the door changed state. Locked doors have to be unlocked first, and broken ones cannot move.
/datum/vehicle_part/door/proc/set_open(state, silent = FALSE)
	if(!is_functional() || open == !!state || (state && locked))
		return FALSE
	open = !!state
	if(!silent && vehicle)
		playsound(vehicle, 'sound/machines/click.ogg', 40, TRUE)
	vehicle?.recalculate_stats()
	return TRUE

/// Returns TRUE if the lock changed state. Only a shut door can be locked.
/datum/vehicle_part/door/proc/set_locked(state, silent = FALSE)
	if(!is_functional() || locked == !!state || (state && open))
		return FALSE
	locked = !!state
	if(!silent && vehicle)
		playsound(vehicle, 'sound/machines/locktoggle.ogg', 40, TRUE)
	return TRUE

/datum/vehicle_part/door/get_condition_text()
	. = ..()
	if(is_functional())
		. += open ? " (open)" : (locked ? " (locked)" : " (shut)")

/datum/vehicle_part/door/on_break()
	if(open)
		open = FALSE
	locked = FALSE
	if(vehicle)
		playsound(vehicle, 'sound/effects/bang.ogg', 50, TRUE)
		vehicle.visible_message(span_warning("[vehicle]'s door is knocked off its hinges!"))
	return ..()

/// A pane of glass. Shattered windows leave the cabin open to fire, and let a hand reach in to unlock the doors.
/// A window can be rolled down too: it opens the cabin up just the same, and lets whoever sits behind it shoot out, or be shot at.
/datum/vehicle_part/window
	name = "window"
	desc = "Glass, for seeing out of. Not much good at stopping anything."
	slot = VPART_SLOT_WINDOW
	max_integrity = 30
	mass = 8
	item_icon = 'icons/obj/stack_objects.dmi'
	item_icon_state = "sheet-glass"
	var/open = FALSE
	/// What a new pane is cut from, and how a job names it
	var/pane_type = /obj/item/stack/sheet/glass
	var/pane_name = "glass sheets"

/// Laminated glass that takes a lot more than a pane to shatter
/datum/vehicle_part/window/armored
	name = "armored window"
	desc = "Thick laminated glass in a steel frame. It takes a lot to shatter it."
	max_integrity = 100
	mass = 25
	pane_type = /obj/item/stack/sheet/rglass
	pane_name = "reinforced glass sheets"

/// A smashed window is as open as a rolled down one
/datum/vehicle_part/window/proc/is_open()
	return open || !is_functional()

/// Returns TRUE if the window changed state. Smashed windows can't be moved.
/datum/vehicle_part/window/proc/set_open(state, silent = FALSE)
	if(!is_functional() || open == !!state)
		return FALSE
	open = !!state
	if(!silent && vehicle)
		playsound(vehicle, 'sound/machines/click.ogg', 40, TRUE)
	vehicle?.recalculate_stats()
	return TRUE

/datum/vehicle_part/window/get_condition_text()
	. = ..()
	if(is_functional())
		. += open ? " (rolled down)" : " (up)"

/datum/vehicle_part/window/on_break()
	open = FALSE
	if(vehicle)
		playsound(vehicle, 'sound/effects/Glassbr1.ogg', 60, TRUE)
		vehicle.visible_message(span_warning("A window of [vehicle] shatters!"))
		vehicle.glass_shards(x_offset, y_offset)
	return ..()

//Vehicle side

/// Every door on the vehicle
/obj/vehicle/sealed/modular/proc/get_doors()
	. = list()
	for(var/datum/vehicle_part/door/door in parts)
		. += door

/// Every window on the vehicle
/obj/vehicle/sealed/modular/proc/get_windows()
	. = list()
	for(var/datum/vehicle_part/window/window in parts)
		. += window

/// A cabin has doors or windows. Vehicles without either keep whatever enclosed setting they were declared with.
/obj/vehicle/sealed/modular/proc/update_enclosure()
	var/shell_parts = FALSE
	var/sealed = TRUE
	for(var/datum/vehicle_part/door/door in parts)
		shell_parts = TRUE
		if(door.is_open())
			sealed = FALSE
	for(var/datum/vehicle_part/window/window in parts)
		shell_parts = TRUE
		if(window.is_open())
			sealed = FALSE
	enclosed = shell_parts ? sealed : initial(enclosed)

/// Whether somebody on the outside can climb in or pull somebody out: a door is open, or a window is smashed or rolled down
/obj/vehicle/sealed/modular/proc/has_open_entry()
	for(var/datum/vehicle_part/door/door in parts)
		if(door.is_open())
			return TRUE
	for(var/datum/vehicle_part/window/window in parts)
		if(window.is_open())
			return TRUE
	return FALSE

/// True when there are doors and every one that still works is shut and locked
/obj/vehicle/sealed/modular/proc/is_locked()
	var/doors = FALSE
	for(var/datum/vehicle_part/door/door in parts)
		if(!door.is_functional())
			return FALSE
		doors = TRUE
		if(!door.locked)
			return FALSE
	return doors

/// Opens a door for somebody getting in or out. force also unlocks one, for people who are already inside.
/obj/vehicle/sealed/modular/proc/open_entry_door(force = FALSE)
	if(has_open_entry())
		return TRUE
	for(var/datum/vehicle_part/door/door in parts)
		if(!door.is_functional())
			continue
		if(door.locked)
			if(!force)
				continue
			door.set_locked(FALSE, TRUE)
		if(door.set_open(TRUE))
			return TRUE
	return FALSE

/// Opens every unlocked door, or shuts them all if any is open. Returns TRUE if any door is open afterwards.
/obj/vehicle/sealed/modular/proc/toggle_doors()
	var/any_open = FALSE
	for(var/datum/vehicle_part/door/door in get_doors())
		if(door.is_functional() && door.open)
			any_open = TRUE
			break
	for(var/datum/vehicle_part/door/door in get_doors())
		door.set_open(!any_open)
	for(var/datum/vehicle_part/door/door in get_doors())
		if(door.open)
			return TRUE
	return FALSE

/// Locks every shut door, or unlocks them if they are all locked. Open doors are left alone. Returns the new state: TRUE for locked.
/obj/vehicle/sealed/modular/proc/toggle_locks()
	var/all_locked = TRUE
	var/lockable = FALSE
	for(var/datum/vehicle_part/door/door in get_doors())
		if(!door.is_functional())
			continue
		if(!door.locked)
			all_locked = FALSE
		if(!door.open)
			lockable = TRUE
	if(!lockable && !all_locked)
		return FALSE
	for(var/datum/vehicle_part/door/door in get_doors())
		door.set_locked(!all_locked)
	return !all_locked

/// Doors swing shut once the vehicle gets going. Returns TRUE if any did.
/obj/vehicle/sealed/modular/proc/close_doors_for_travel()
	var/closed = FALSE
	for(var/datum/vehicle_part/door/door in get_doors())
		if(door.open)
			closed = door.set_open(FALSE, TRUE) || closed
	if(closed)
		playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	return closed

//Actions

/// Actions are granted before any part is installed, so they are decided from the declared parts
/obj/vehicle/sealed/modular/proc/starting_parts_include(part_type)
	for(var/list/source in list(starting_parts, extra_parts))
		for(var/entry in source)
			var/entry_type = islist(entry) ? entry[1] : entry
			if(ispath(entry_type, part_type))
				return TRUE
	return FALSE

//Boarding

/// Whoever is inside can always get out, and unlock a door to do it
/obj/vehicle/sealed/modular/mob_exit(mob/M, silent = FALSE, randomstep = FALSE)
	if(!QDELETED(src) && is_occupant(M))
		open_entry_door(TRUE)
	return ..()

/obj/vehicle/sealed/modular/mob_try_extract(mob/target, mob/user)
	if(is_locked() && !has_open_entry())
		to_chat(user, span_warning("[src]'s doors are locked."))
		return FALSE
	return ..()

/// Doors are worked from the right-click menu, so Alt-click keeps listing the tile
/obj/vehicle/sealed/modular/verb/toggle_doors_from_outside()
	set name = "Open / Close Doors"
	set category = "Object"
	set src in oview(1)
	var/mob/living/user = usr
	if(!istype(user) || user.incapacitated() || is_occupant(user))
		return
	if(!length(get_doors()))
		to_chat(user, span_warning("[src] has no doors."))
		return
	if(is_locked())
		to_chat(user, span_warning("[src]'s doors are locked."))
		return
	to_chat(user, span_notice("You [toggle_doors() ? "open" : "close"] the doors of [src]."))

/// Whether somebody outside can see who is inside: through a window, or an open door, or a cabin with no shell at all.
/// A viewer has to be close enough to make out faces and able to see at all.
/obj/vehicle/sealed/modular/proc/can_see_inside(mob/viewer)
	if(viewer && (get_dist(viewer, src) > VEHICLE_WINDOW_SIGHT_RANGE || viewer.is_blind()))
		return FALSE
	if(!length(get_doors()) || has_open_entry())
		return TRUE
	for(var/datum/vehicle_part/window/window in parts)
		if(window.is_functional())
			return TRUE
	return FALSE

/obj/vehicle/sealed/modular/proc/describe_occupants(mob/viewer)
	if(!can_see_inside(viewer))
		return span_notice("Its solid panels hide whoever is inside.")
	var/list/names = list()
	for(var/mob/living/rider in occupants)
		names += "[rider]"
	return span_notice("Inside, you can see [english_list(names)].")

/obj/vehicle/sealed/modular/proc/describe_cabin()
	. = list()
	var/list/doors = get_doors()
	if(length(doors))
		var/open_count = 0
		var/broken_count = 0
		for(var/datum/vehicle_part/door/door in doors)
			if(!door.is_functional())
				broken_count++
			else if(door.open)
				open_count++
		if(broken_count)
			. += span_warning("[broken_count] of its doors [broken_count == 1 ? "is" : "are"] hanging off.")
		if(open_count)
			. += span_notice("[open_count] of its doors [open_count == 1 ? "is" : "are"] open.")
		else if(is_locked())
			. += span_notice("Its doors are locked.")
	var/broken_windows = 0
	var/lowered_windows = 0
	for(var/datum/vehicle_part/window/window in parts)
		if(!window.is_functional())
			broken_windows++
		else if(window.open)
			lowered_windows++
	if(broken_windows)
		. += span_warning("[broken_windows] of its windows [broken_windows == 1 ? "is" : "are"] smashed.")
	if(lowered_windows)
		. += span_notice("[lowered_windows] of its windows [lowered_windows == 1 ? "is" : "are"] rolled down.")

/// Rolls every window down, or every one up if any is down. Returns TRUE if any window is down afterwards.
/obj/vehicle/sealed/modular/proc/toggle_windows()
	var/any_open = FALSE
	for(var/datum/vehicle_part/window/window in get_windows())
		if(window.is_functional() && window.open)
			any_open = TRUE
			break
	for(var/datum/vehicle_part/window/window in get_windows())
		window.set_open(!any_open, TRUE)
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	for(var/datum/vehicle_part/window/window in get_windows())
		if(window.open)
			return TRUE
	return FALSE

/datum/action/vehicle/sealed/modular/windows
	name = "Roll Windows"
	desc = "Roll every window down, or back up. A lowered window lets you shoot out, and lets others shoot in."
	button_icon_state = "windows"
	drawer_type = /datum/action/drawer/vehicle/cabin
	control_order = 3
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/windows/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(!length(modular_vehicle.get_windows()))
		to_chat(owner, span_warning("[modular_vehicle] has no windows."))
		return
	to_chat(owner, span_notice("You roll the windows [modular_vehicle.toggle_windows() ? "down" : "up"]."))

/datum/action/vehicle/sealed/modular/doors
	name = "Open / Close Doors"
	desc = "Open every door, or shut them all."
	button_icon_state = "doors"
	drawer_type = /datum/action/drawer/vehicle/cabin
	control_order = 1
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/doors/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(!length(modular_vehicle.get_doors()))
		to_chat(owner, span_warning("[modular_vehicle] has no doors."))
		return
	if(modular_vehicle.is_locked())
		to_chat(owner, span_warning("The doors are locked."))
		return
	to_chat(owner, span_notice("You [modular_vehicle.toggle_doors() ? "open" : "close"] the doors."))

/datum/action/vehicle/sealed/modular/locks
	name = "Lock / Unlock Doors"
	desc = "Lock every shut door so nobody outside can get in, or unlock them."
	button_icon_state = "locks"
	drawer_type = /datum/action/drawer/vehicle/cabin
	control_order = 2
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/locks/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(!length(modular_vehicle.get_doors()))
		to_chat(owner, span_warning("[modular_vehicle] has no doors."))
		return
	if(!modular_vehicle.toggle_locks())
		to_chat(owner, span_warning("Shut the doors first."))
		return
	to_chat(owner, span_notice("The doors are now [modular_vehicle.is_locked() ? "locked" : "unlocked"]."))
