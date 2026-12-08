/**
 * Trucks and wagons: the NCR truck, its MP variant and the Truck caravan.
 */

/datum/vehicle_part/engine/diesel
	name = "diesel engine"
	desc = "Heavy, loud and thirsty."
	power_output = 800
	mass = 180
	idle_fuel_rate = 0.1
	fuel_per_move = 0.2
	engine_sound = 'sound/f13machines/buggy_loop.ogg'
	engine_sound_length = 65
	fuel_types = list(/datum/reagent/oil, /datum/reagent/fuel)

/// The caravan is pulled by two brahmin, which tire as they pull and need feeding
/datum/vehicle_part/engine/animal/brahmin
	name = "brahmin team"
	desc = "Two brahmin in harness. Not an engine at all."
	power_output = 235
	mass = 100
	max_energy = 150
	energy = 150
	energy_per_move = 1
	engine_sound = 'sound/effects/footstep/gallop2.ogg'

/obj/vehicle/sealed/modular/truck
	name = "truck"
	pixel_x = -15
	max_integrity = 600
	armor = ARMOR_VALUE_HEAVY
	wreck_type = /obj/structure/vehicle_wreck/truck
	wreck_icon = 'icons/vehicles/medium_vehicles.dmi'
	wreck_icon_state = "derelict"
	horn_sound = 'sound/f13machines/klaxon.ogg'
	headlight_range = 5
	steer_agility = 0.75
	accel_scale = 0.65
	wheel_load_mult = 1.2
	roomy_cabin = TRUE

/**
 * The NCR's troop truck.
 *
 * Grid, facing north (x right, y front), four rows of two:
 *   (0,3) driver seat + engine + armor   (1,3) seat + armor
 *   (0,2) seat                           (1,2) seat
 *   (0,1) seat                           (1,1) seat
 *   (0,0) seat                           (1,0) fuel tank + trunk
 * with a wheel on both sides of the front axle and on both sides of the two rear axles, as on a 6x4 troop truck.
 */
/obj/vehicle/sealed/modular/truck/ncr
	name = "\improper NCR Truck"
	desc = "A truck running on fuel. Nice eh? Still a wreck, though."
	icon = 'icons/mecha/ncrtruck.dmi'
	icon_state = "ncrtruck"
	drive_layout = VDRIVE_AWD
	differential = VDIFF_LIMITED
	has_diff_lock = TRUE
	body_tiles = 2
	starting_parts = list(
		list(/datum/vehicle_part/frame, 0, 0),
		list(/datum/vehicle_part/frame, 1, 0),
		list(/datum/vehicle_part/frame, 0, 1),
		list(/datum/vehicle_part/frame, 1, 1),
		list(/datum/vehicle_part/frame, 0, 2),
		list(/datum/vehicle_part/frame, 1, 2),
		list(/datum/vehicle_part/frame, 0, 3),
		list(/datum/vehicle_part/frame, 1, 3),
		list(/datum/vehicle_part/wheel, 0, 0),
		list(/datum/vehicle_part/wheel, 1, 0),
		list(/datum/vehicle_part/wheel, 0, 1),
		list(/datum/vehicle_part/wheel, 1, 1),
		list(/datum/vehicle_part/wheel, 0, 3),
		list(/datum/vehicle_part/wheel, 1, 3),
		list(/datum/vehicle_part/seat/driver, 0, 3),
		list(/datum/vehicle_part/seat, 1, 3),
		list(/datum/vehicle_part/seat/troop, 0, 2),
		list(/datum/vehicle_part/seat/troop, 1, 2),
		list(/datum/vehicle_part/seat/troop, 0, 1),
		list(/datum/vehicle_part/seat/troop, 1, 1),
		list(/datum/vehicle_part/seat/troop, 0, 0),
		list(/datum/vehicle_part/engine/diesel, 0, 3),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 3),
		list(/datum/vehicle_part/armor, 1, 3),
		list(/datum/vehicle_part/hitch, 0, 0),
		list(/datum/vehicle_part/door, 0, 3),
		list(/datum/vehicle_part/door, 1, 3),
		list(/datum/vehicle_part/window, 0, 3),
		list(/datum/vehicle_part/window, 1, 3),
	)

/// Stripped trucks are sold without the troop benches and the trunk. The cab keeps both seats.
/obj/vehicle/sealed/modular/truck/ncr/unequipped
	skip_part_types = list(
		list(/datum/vehicle_part/seat/troop, 0, 2),
		list(/datum/vehicle_part/seat/troop, 1, 2),
		list(/datum/vehicle_part/seat/troop, 0, 1),
		list(/datum/vehicle_part/seat/troop, 1, 1),
		list(/datum/vehicle_part/seat/troop, 0, 0),
		/datum/vehicle_part/cargo,
	)

/// The MP version has fewer seats, so it is a little lighter and so a little faster
/obj/vehicle/sealed/modular/truck/ncr/mp
	name = "\improper NCR MP Truck"
	desc = "A truck running on fuel. Nice eh? Still a wreck, though. This truck has been given to the NCR MPs and carries fewer people."
	icon = 'icons/mecha/ncrtruck-mp.dmi'
	siren_sound = 'sound/f13machines/police.ogg'
	skip_part_types = list(
		list(/datum/vehicle_part/seat/troop, 0, 1),
		list(/datum/vehicle_part/seat/troop, 1, 1),
		list(/datum/vehicle_part/seat/troop, 0, 0),
	)

/**
 * A wagon pulled by a team of brahmin.
 *
 * Grid, facing north:
 *   (0,1) driver seat + brahmin + armor   (1,1) seat
 *   (0,0) (empty bed)                     (1,0) trunk
 */
/obj/vehicle/sealed/modular/truck/caravan
	name = "\improper Truck caravan"
	desc = "A cart pulled by two brahmin. Feed them to keep it going."
	icon = 'icons/mecha/truckcaravan.dmi'
	icon_state = "truckcaravan"
	has_transmission = FALSE
	hitbox_size = list(32, 80) // the cart and the team ahead of it, a lane wide like any other body
	pixel_x = -20
	enclosed = FALSE
	max_integrity = 250
	starting_parts = list(
		list(/datum/vehicle_part/frame, 0, 0),
		list(/datum/vehicle_part/frame, 1, 0),
		list(/datum/vehicle_part/frame, 0, 1),
		list(/datum/vehicle_part/frame, 1, 1),
		list(/datum/vehicle_part/wheel, 0, 0),
		list(/datum/vehicle_part/wheel, 1, 0),
		list(/datum/vehicle_part/wheel, 0, 1),
		list(/datum/vehicle_part/wheel, 1, 1),
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/engine/animal/brahmin, 0, 1),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
	)

/// A stripped wagon has no cargo box, but the bench still seats two
/obj/vehicle/sealed/modular/truck/caravan/unequipped
	skip_part_types = list(/datum/vehicle_part/cargo)
