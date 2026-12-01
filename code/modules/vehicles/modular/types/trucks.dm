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

/// The caravan is pulled by two brahmin; the fuel tank only keeps the cart's other parts working
/datum/vehicle_part/engine/brahmin
	name = "brahmin team"
	desc = "Two brahmin in harness. Not an engine at all."
	power_output = 235
	mass = 100
	idle_fuel_rate = 0.02
	fuel_per_move = 0.05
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

/**
 * The NCR's troop truck.
 *
 * Grid, facing north (x right, y front), four rows of two:
 *   (0,3) driver seat + engine + armor   (1,3) seat + armor
 *   (0,2) seat                           (1,2) seat
 *   (0,1) seat                           (1,1) seat
 *   (0,0) seat                           (1,0) fuel tank + trunk
 * with a wheel on both sides of the front, middle and rear.
 */
/obj/vehicle/sealed/modular/truck/ncr
	name = "\improper NCR Truck"
	desc = "A truck running on fuel. Nice eh? Still a wreck, though."
	icon = 'icons/mecha/ncrtruck.dmi'
	icon_state = "ncrtruck"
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
		list(/datum/vehicle_part/seat, 0, 2),
		list(/datum/vehicle_part/seat, 1, 2),
		list(/datum/vehicle_part/seat, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
		list(/datum/vehicle_part/engine/diesel, 0, 3),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 3),
		list(/datum/vehicle_part/armor, 1, 3),
		list(/datum/vehicle_part/door, 0, 3),
		list(/datum/vehicle_part/door, 1, 3),
		list(/datum/vehicle_part/window, 0, 3),
		list(/datum/vehicle_part/window, 1, 3),
	)

/obj/vehicle/sealed/modular/truck/ncr/unequipped
	skip_part_types = list(/datum/vehicle_part/seat, /datum/vehicle_part/cargo)

/// The MP version has fewer seats, so it is a little lighter and so a little faster
/obj/vehicle/sealed/modular/truck/ncr/mp
	name = "\improper NCR MP Truck"
	desc = "A truck running on fuel. Nice eh? Still a wreck, though. This truck has been given to the NCR MPs and carries fewer people."
	icon = 'icons/mecha/ncrtruck-mp.dmi'
	siren_sound = 'sound/f13machines/police.ogg'
	skip_part_types = list(
		list(/datum/vehicle_part/seat, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
	)

/**
 * A wagon pulled by a team of brahmin.
 *
 * Grid, facing north:
 *   (0,1) driver seat + brahmin + armor   (1,1) seat
 *   (0,0) (empty bed)                     (1,0) fuel tank + trunk
 */
/obj/vehicle/sealed/modular/truck/caravan
	name = "\improper Truck caravan"
	desc = "A vehicle, not very powerful or solid, running on fuel... Okay, that's a lie. It's pulled by two brahmin... The fuel is here to make sure that some component of the cart half works."
	icon = 'icons/mecha/truckcaravan.dmi'
	icon_state = "truckcaravan"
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
		list(/datum/vehicle_part/engine/brahmin, 0, 1),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
	)

/obj/vehicle/sealed/modular/truck/caravan/unequipped
	skip_part_types = list(/datum/vehicle_part/seat, /datum/vehicle_part/cargo)
