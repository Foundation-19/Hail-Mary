/datum/vehicle_part/frame
	name = "frame"
	desc = "The skeleton every other part bolts onto."
	slot = VPART_SLOT_FRAME
	part_flags = VPART_ESSENTIAL
	max_integrity = 300
	mass = 150

/datum/vehicle_part/armor
	name = "armor plating"
	desc = "Plating that takes hits meant for whatever it covers."
	slot = VPART_SLOT_ARMOR
	max_integrity = 200
	mass = 60
	/// How beaten up the plating is, from 0 to 1. Dented plating turns less of what hits it.
	var/dents = 0
	/// Share of a blow on this plating the hull behind it is spared
	var/soak = VEHICLE_ARMOR_SOAK
	/// Damage this plating turns aside from each blow of a claw, fist or club, and from each bullet
	var/melee_deflection = VEHICLE_PLATE_DEFLECTION
	var/bullet_deflection = VEHICLE_PLATE_BULLET_DEFLECTION

/// A thick slab of plating: it takes a lot more to get through, and it weighs for it
/datum/vehicle_part/armor/heavy
	name = "heavy armor plating"
	desc = "Thick welded steel slabs. They turn aside most of what hits them, and they are heavy."
	max_integrity = 320
	mass = 110
	soak = VEHICLE_HEAVY_PLATE_SOAK
	melee_deflection = VEHICLE_HEAVY_PLATE_DEFLECTION
	bullet_deflection = VEHICLE_HEAVY_PLATE_BULLET_DEFLECTION

/// How much of a blow on this plating the hull behind it is spared
/datum/vehicle_part/armor/proc/get_soak()
	return is_functional() ? soak * (1 - dents) : 0

/// How much damage this plating turns aside from each blow of a claw, fist or club
/datum/vehicle_part/armor/proc/get_deflection()
	return is_functional() ? melee_deflection * (1 - dents) : 0

/// How much damage this plating turns aside from each bullet
/datum/vehicle_part/armor/proc/get_bullet_deflection()
	return is_functional() ? bullet_deflection * (1 - dents) : 0

/// Beats the plating about as the blow it took did
/datum/vehicle_part/armor/proc/add_dents(damage)
	if(damage <= 0 || !max_integrity)
		return
	dents = min(1, dents + VEHICLE_ARMOR_DENT_RATE * damage / max_integrity)

/// Hammering it back into shape is what repairing plating is
/datum/vehicle_part/armor/repair(amount)
	. = ..()
	if(. > 0 && max_integrity)
		dents = max(0, dents - VEHICLE_ARMOR_DENT_RATE * . / max_integrity)

/datum/vehicle_part/armor/get_condition_text()
	. = ..()
	if(is_functional() && dents >= VEHICLE_ARMOR_NOTICE)
		return "[.] (dented)"

/datum/vehicle_part/seat
	name = "seat"
	desc = "Somewhere to sit."
	slot = VPART_SLOT_SEAT
	max_integrity = 60
	mass = 15
	item_icon = 'icons/obj/bus.dmi'
	item_icon_state = "backseat"
	/// Control flags granted to whoever sits here
	var/control_flags = NONE
	/// Whether the seat is out in the open, with no door or window to shut it in
	var/open_air = FALSE
	/// Whether the seat has room for somebody in power armor or of a large build
	var/roomy = FALSE
	/// Whether whoever sits here has the seatbelt fastened
	var/belted = FALSE
	var/datum/weakref/occupant_ref

/datum/vehicle_part/seat/driver
	name = "driver's seat"
	control_flags = VEHICLE_CONTROL_DRIVE | VEHICLE_CONTROL_PERMISSION

/// Rides with the vehicle's hardpoints and fires them by clicking
/datum/vehicle_part/seat/gunner
	name = "gunner's seat"
	control_flags = VEHICLE_CONTROL_EQUIPMENT | VEHICLE_CONTROL_PERMISSION

/// A stretcher for the sick and wounded. It carries a patient like any other seat does.
/datum/vehicle_part/seat/patient
	name = "stretcher"
	desc = "Somewhere to lie down. It is bolted to the floor."
	mass = 25

/// A bench with nothing round it, like the bed of a troop truck: whoever sits there can shoot out, and be shot, from every
/// side of the vehicle that isn't blocked by somebody else
/datum/vehicle_part/seat/troop
	name = "troop bench"
	desc = "A bench in the open back. Hold on tight."
	open_air = TRUE
	roomy = TRUE

/datum/vehicle_part/seat/Destroy()
	occupant_ref = null
	return ..()

/datum/vehicle_part/seat/proc/get_occupant()
	return occupant_ref?.resolve()

/datum/vehicle_part/seat/proc/is_free()
	return !get_occupant()

/datum/vehicle_part/seat/proc/is_driver_seat()
	return !!(control_flags & VEHICLE_CONTROL_DRIVE)

/// New occupants are given the most useful free seat: driver first, then gunner, then the rest.
/datum/vehicle_part/seat/proc/get_priority()
	if(control_flags & VEHICLE_CONTROL_DRIVE)
		return 2
	return (control_flags & VEHICLE_CONTROL_EQUIPMENT) ? 1 : 0

/datum/vehicle_part/seat/proc/seat_occupant(mob/M)
	occupant_ref = WEAKREF(M)
	belted = FALSE

/datum/vehicle_part/seat/proc/clear_occupant()
	occupant_ref = null
	belted = FALSE

/// Throws whoever is sitting here out of the vehicle
/datum/vehicle_part/seat/proc/eject_occupant()
	var/mob/occupant = get_occupant()
	clear_occupant()
	if(occupant && vehicle?.is_occupant(occupant))
		vehicle.mob_exit(occupant)
	return occupant

/datum/vehicle_part/seat/on_break()
	var/mob/occupant = eject_occupant()
	if(occupant)
		to_chat(occupant, span_warning("Your seat gives way and you tumble out!"))
	return ..()

/datum/vehicle_part/seat/on_remove(obj/vehicle/sealed/modular/V)
	eject_occupant()
	return ..()
