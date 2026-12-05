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
	var/energy_deflection = VEHICLE_PLATE_ENERGY_DEFLECTION
	/// Share of an explosion this plating turns aside when it covers every cell of the vehicle
	var/blast_resist = 0
	/// Share of a fire this plating turns aside when it covers every cell of the vehicle
	var/heat_resist = 0
	/// Damage this plating deals back to whatever claws at the side it is on
	var/spike_damage = 0
	/// Sheets of steel left behind when this plating is torn off
	var/scrap_sheets = VEHICLE_PLATE_SCRAP_SHEETS
	/// How many times faster than steel this plating dents
	var/dent_rate = 1

/// A thick slab of plating: it takes a lot more to get through, and it weighs for it
/datum/vehicle_part/armor/heavy
	name = "heavy armor plating"
	desc = "Thick welded steel slabs. They turn aside most of what hits them, and they are heavy."
	max_integrity = 320
	mass = 110
	scrap_sheets = 4
	soak = VEHICLE_HEAVY_PLATE_SOAK
	melee_deflection = VEHICLE_HEAVY_PLATE_DEFLECTION
	bullet_deflection = VEHICLE_HEAVY_PLATE_BULLET_DEFLECTION
	energy_deflection = VEHICLE_HEAVY_PLATE_ENERGY_DEFLECTION
	blast_resist = VEHICLE_HEAVY_PLATE_BLAST_RESIST

/// Road signs and sheet tin bolted on: light and cheap, and it does little
/datum/vehicle_part/armor/scrap
	name = "scrap armor plating"
	desc = "Road signs and sheet tin bolted on. Light and cheap, and it won't take much."
	max_integrity = 120
	mass = 30
	soak = VEHICLE_SCRAP_PLATE_SOAK
	melee_deflection = VEHICLE_SCRAP_PLATE_DEFLECTION
	bullet_deflection = VEHICLE_SCRAP_PLATE_BULLET_DEFLECTION
	energy_deflection = VEHICLE_SCRAP_PLATE_ENERGY_DEFLECTION

/// Layered ceramic tiles that boil away under a beam, and crack under anything else
/datum/vehicle_part/armor/ablative
	name = "ablative armor plating"
	desc = "Layered ceramic and polymer tiles. They shrug off lasers and energy bolts, but crack quickly under anything else."
	max_integrity = 160
	mass = 45
	melee_deflection = VEHICLE_ABLATIVE_PLATE_DEFLECTION
	bullet_deflection = VEHICLE_ABLATIVE_PLATE_BULLET_DEFLECTION
	energy_deflection = VEHICLE_ABLATIVE_PLATE_ENERGY_DEFLECTION
	dent_rate = VEHICLE_ABLATIVE_DENT_RATE

/// Sloped slabs that take the blast of an explosion and spread it
/datum/vehicle_part/armor/blast
	name = "blast plating"
	desc = "Thick sloped slabs braced against a shockwave. They spare the whole vehicle from explosions, and they are very heavy."
	max_integrity = 260
	mass = 90
	soak = VEHICLE_BLAST_PLATE_SOAK
	melee_deflection = VEHICLE_BLAST_PLATE_DEFLECTION
	bullet_deflection = VEHICLE_BLAST_PLATE_BULLET_DEFLECTION
	energy_deflection = VEHICLE_BLAST_PLATE_ENERGY_DEFLECTION
	blast_resist = VEHICLE_BLAST_PLATE_BLAST_RESIST

/// Fireproof tiles over the steel, so the vehicle burns slower and is harder to set alight
/datum/vehicle_part/armor/heat
	name = "heat-shielded armor plating"
	desc = "Steel under a layer of fireproof tile. It spares the whole vehicle from flames, and makes it harder to set alight."
	max_integrity = 180
	mass = 50
	soak = VEHICLE_HEAT_PLATE_SOAK
	melee_deflection = 2
	bullet_deflection = 3
	energy_deflection = 6
	heat_resist = VEHICLE_HEAT_PLATE_HEAT_RESIST

/// Steel studded with spikes: whatever claws at it is hurt, and the front of the vehicle rams harder
/datum/vehicle_part/armor/spiked
	name = "spiked armor plating"
	desc = "Steel plating studded with spikes. Whatever claws at it is cut, and a vehicle with it on the front rams harder."
	max_integrity = 180
	mass = 70
	soak = VEHICLE_SPIKED_PLATE_SOAK
	melee_deflection = 3
	bullet_deflection = 4
	spike_damage = VEHICLE_SPIKED_PLATE_DAMAGE
/// How much of a blow on this plating the hull behind it is spared
/datum/vehicle_part/armor/proc/get_soak()
	return is_functional() ? soak * (1 - dents) : 0

/// How much damage this plating turns aside from each blow of a claw, fist or club
/datum/vehicle_part/armor/proc/get_deflection()
	return is_functional() ? melee_deflection * (1 - dents) : 0

/// How much damage this plating turns aside from each bullet
/datum/vehicle_part/armor/proc/get_bullet_deflection()
	return is_functional() ? bullet_deflection * (1 - dents) : 0

/// How much damage this plating turns aside from each laser or energy bolt
/datum/vehicle_part/armor/proc/get_energy_deflection()
	return is_functional() ? energy_deflection * (1 - dents) : 0

/// How much of an explosion this plating turns aside, when it covers every cell
/datum/vehicle_part/armor/proc/get_blast_resist()
	return is_functional() ? blast_resist * (1 - dents) : 0

/// How much of a fire this plating turns aside, when it covers every cell
/datum/vehicle_part/armor/proc/get_heat_resist()
	return is_functional() ? heat_resist * (1 - dents) : 0

/// What this plating deals back to something clawing at it
/datum/vehicle_part/armor/proc/get_spike_damage()
	return is_functional() ? spike_damage * (1 - dents) : 0

/// Plating that is shot to pieces is torn off the frame and leaves its steel on the ground, so the cell goes bare until a new plate is bolted on
/datum/vehicle_part/armor/on_break()
	var/obj/vehicle/sealed/modular/hull = vehicle
	if(!hull)
		return ..()
	var/turf/where = hull.drop_location()
	if(!hull.remove_part(src))
		return ..()
	hull.visible_message(span_warning("The [name] is torn off [hull]!"))
	if(where && scrap_sheets > 0)
		new /obj/item/stack/sheet/metal(where, scrap_sheets)
	hull.update_icon()

/// Beats the plating about as the blow it took did
/datum/vehicle_part/armor/proc/add_dents(damage)
	if(damage <= 0 || !max_integrity)
		return
	dents = min(1, dents + VEHICLE_ARMOR_DENT_RATE * dent_rate * damage / max_integrity)

/// Hammering it back into shape is what repairing plating is
/datum/vehicle_part/armor/repair(amount)
	. = ..()
	if(. > 0 && max_integrity)
		dents = max(0, dents - VEHICLE_ARMOR_DENT_RATE * dent_rate * . / max_integrity)

/datum/vehicle_part/armor/get_condition_text()
	. = ..()
	if(is_functional() && dents >= VEHICLE_ARMOR_NOTICE)
		return "[.] (dented)"

/// Shielding bolted over one fragile part, which takes the hits meant for it
/datum/vehicle_part/guard
	name = "guard"
	desc = "A shield bolted over a fragile part."
	max_integrity = VEHICLE_GUARD_INTEGRITY
	mass = 20
	/// The slot of the part this guard covers, which only goes in a cell that has one
	var/guards_slot

/// A cage of steel bars over a tyre
/datum/vehicle_part/guard/wheel
	name = "tyre guard"
	desc = "Steel bars and a skirt over a tyre. Bullets and blades hit these before they reach the rubber."
	slot = VPART_SLOT_WHEEL_GUARD
	guards_slot = VPART_SLOT_WHEEL

/// A plate over the engine bay
/datum/vehicle_part/guard/engine
	name = "armored hood"
	desc = "A hinged slab of plating over the engine. Whatever is aimed at the engine hits this first."
	slot = VPART_SLOT_ENGINE_GUARD
	guards_slot = VPART_SLOT_ENGINE

/// A skid plate and shield round the fuel tank
/datum/vehicle_part/guard/tank
	name = "fuel tank guard"
	desc = "A shield round the fuel tank. A shot has to get through it before it can start a leak."
	slot = VPART_SLOT_TANK_GUARD
	guards_slot = VPART_SLOT_FUEL_TANK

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
