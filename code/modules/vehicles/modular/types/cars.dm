/**
 * Cars: pickups, jeeps, the highwayman, the corvega and the ambulance.
 *
 * Every car has a part list shaped like the buggy's, scaled up. Engine power is chosen so that the
 * fully loaded car matches the top speed the old car had (movedelay = 0.4 * mass / power).
 */

/datum/vehicle_part/engine/car
	name = "car engine"
	engine_sound = 'sound/f13machines/buggy_loop.ogg'
	engine_sound_length = 65

/datum/vehicle_part/engine/car/pickup
	name = "pickup engine"
	power_output = 275

/datum/vehicle_part/engine/car/jeep
	name = "jeep engine"
	power_output = 295

/datum/vehicle_part/engine/car/highwayman
	name = "highwayman engine"
	power_output = 550
	fuel_per_move = 0.14

/datum/vehicle_part/engine/car/corvega
	name = "corvega engine"
	power_output = 615
	fuel_per_move = 0.14

/datum/vehicle_part/engine/car/ambulance
	name = "ambulance engine"
	power_output = 480
	fuel_per_move = 0.14

/// A 2x2 car: four frames with a wheel on each corner
#define VPARTS_CHASSIS_2X2 \
	list(/datum/vehicle_part/frame, 0, 0), \
	list(/datum/vehicle_part/frame, 1, 0), \
	list(/datum/vehicle_part/frame, 0, 1), \
	list(/datum/vehicle_part/frame, 1, 1), \
	list(/datum/vehicle_part/wheel, 0, 0), \
	list(/datum/vehicle_part/wheel, 1, 0), \
	list(/datum/vehicle_part/wheel, 0, 1), \
	list(/datum/vehicle_part/wheel, 1, 1)

/// Stripped cars are sold without the rear seats and the trunk. The cab keeps its driver's and passenger's seats.
#define CAR_UNEQUIPPED_SKIPS list(list(/datum/vehicle_part/seat, 0, 0), list(/datum/vehicle_part/seat, 1, 0), /datum/vehicle_part/cargo)

/obj/vehicle/sealed/modular/car
	name = "car"
	desc = "An old vehicle, running on fuel."
	pixel_x = -15
	max_integrity = 300
	armor = ARMOR_VALUE_MEDIUM
	horn_sound = 'sound/f13machines/klaxon.ogg'
	headlight_range = 5

/**
 * The pickup truck is the standard four-seater.
 *
 * Grid, facing north:
 *   (0,1) driver seat + armor   (1,1) seat + engine
 *   (0,0) seat + hitch          (1,0) seat + fuel tank
 */
/obj/vehicle/sealed/modular/car/pickup
	name = "\improper pickup truck"
	icon = 'icons/mecha/pickuptruck.dmi'
	icon_state = "pickuptruck"
	enclosed = FALSE
	wreck_type = /obj/structure/vehicle_wreck/pickup
	starting_parts = list(
		VPARTS_CHASSIS_2X2,
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
		list(/datum/vehicle_part/seat, 1, 0),
		list(/datum/vehicle_part/engine/car/pickup, 1, 1),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
		list(/datum/vehicle_part/hitch, 0, 0),
	)

/obj/vehicle/sealed/modular/car/pickup/unequipped
	skip_part_types = CAR_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/car/pickup/blue
	icon = 'icons/mecha/pickuptruck-blue.dmi'
	extra_parts = list(list(/datum/vehicle_part/cargo, 1, 0))

/obj/vehicle/sealed/modular/car/pickup/blue/unequipped
	skip_part_types = CAR_UNEQUIPPED_SKIPS
	extra_parts = null

/obj/vehicle/sealed/modular/car/pickup/bos
	name = "\improper BoS pickup truck"
	icon = 'icons/mecha/pickuptruck-bos.dmi'
	skip_part_types = list(list(/datum/vehicle_part/seat, 1, 0))
	drive_layout = VDRIVE_AWD
	differential = VDIFF_LIMITED
	has_diff_lock = TRUE

/// The Brotherhood's truck with a machine gun on the back, and a gunner's seat to fire it from
/obj/vehicle/sealed/modular/car/pickup/bos/armed
	name = "\improper BoS pickup truck with gunner"
	desc = "An old vehicle, running on fuel. It's a modified Brotherhood truck with a machine gun bolted on the back for the gunner to use."
	icon = 'icons/mecha/pickuptruck-gunbos.dmi'
	skip_part_types = list(list(/datum/vehicle_part/seat, 1, 1), list(/datum/vehicle_part/seat, 1, 0))
	extra_parts = list(list(/datum/vehicle_part/seat/gunner, 1, 1), list(/datum/vehicle_part/hardpoint/lmg, 1, 1))

/obj/vehicle/sealed/modular/car/pickup/mechanic
	name = "\improper mechanic pickup truck"
	desc = "An old vehicle with a crane, running on fuel."
	icon = 'icons/mecha/pickuptruck-mechanics.dmi'
	icon_state = "pickuptruckmechanic"
	max_integrity = 150
	armor = ARMOR_VALUE_HEAVY

/// Same grid as the pickup, with a trunk over the rear axle
/obj/vehicle/sealed/modular/car/jeep
	name = "\improper jeep"
	desc = "An old vehicle, running on fuel."
	icon = 'icons/mecha/jeep.dmi'
	icon_state = "jeep"
	enclosed = FALSE
	max_integrity = 200
	armor = ARMOR_VALUE_HEAVY
	wreck_type = /obj/structure/vehicle_wreck/jeep
	drive_layout = VDRIVE_4WD
	differential = VDIFF_LIMITED
	has_diff_lock = TRUE
	starting_parts = list(
		VPARTS_CHASSIS_2X2,
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
		list(/datum/vehicle_part/seat, 1, 0),
		list(/datum/vehicle_part/engine/car/jeep, 1, 1),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
		list(/datum/vehicle_part/hitch, 0, 0),
	)

/obj/vehicle/sealed/modular/car/jeep/unequipped
	skip_part_types = CAR_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/car/jeep/enclave
	desc = "An old military vehicle, running on fuel, and recolored."
	icon = 'icons/mecha/jeepenclave.dmi'
	icon_state = "jeepenclave"

/obj/vehicle/sealed/modular/car/jeep/bos
	desc = "An old military vehicle, running on fuel, and recolored."
	icon = 'icons/mecha/jeepbos.dmi'
	icon_state = "jeepbos"

/// A two-seat coupe with the engine up front and the trunk behind, and fast
/obj/vehicle/sealed/modular/car/highwayman
	name = "\improper highwayman eco"
	desc = "A fast vehicle, running on fuel. YUP! IT'S THE HIGHWAYMAN! Kinda. It's not the original, but a budget version."
	icon = 'icons/mecha/highwayman.dmi'
	icon_state = "highwayman"
	max_integrity = 250
	steer_agility = 1.2
	armor = list("melee" = 30, "bullet" = 25, "laser" = 20, "energy" = 20, "bomb" = 40, "bio" = 0, "rad" = 100, "fire" = 100, "acid" = 100)
	wreck_type = /obj/structure/vehicle_wreck/highwayman
	starting_parts = list(
		VPARTS_CHASSIS_2X2,
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/engine/car/highwayman, 1, 1),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
		list(/datum/vehicle_part/door, 0, 1),
		list(/datum/vehicle_part/door, 1, 1),
		list(/datum/vehicle_part/window, 0, 1),
		list(/datum/vehicle_part/window, 1, 1),
	)

/**
 * A four-seat sedan: engine up front, fuel tank and trunk at the back.
 *
 * Grid, facing north:
 *   (0,1) driver seat + armor   (1,1) seat + engine
 *   (0,0) seat + trunk          (1,0) seat + fuel tank
 */
/obj/vehicle/sealed/modular/car/corvega
	name = "\improper Corvega"
	icon = 'icons/mecha/corvega.dmi'
	icon_state = "corvega"
	max_integrity = 280
	steer_agility = 1.1
	wreck_type = /obj/structure/vehicle_wreck/corvega
	starting_parts = list(
		VPARTS_CHASSIS_2X2,
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
		list(/datum/vehicle_part/seat, 1, 0),
		list(/datum/vehicle_part/engine/car/corvega, 1, 1),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 0, 0),
		list(/datum/vehicle_part/armor, 0, 1),
		list(/datum/vehicle_part/door, 0, 1),
		list(/datum/vehicle_part/door, 1, 1),
		list(/datum/vehicle_part/door, 0, 0),
		list(/datum/vehicle_part/door, 1, 0),
		list(/datum/vehicle_part/window, 0, 1),
		list(/datum/vehicle_part/window, 1, 1),
		list(/datum/vehicle_part/window, 0, 0),
		list(/datum/vehicle_part/window, 1, 0),
	)

/obj/vehicle/sealed/modular/car/corvega/unequipped
	skip_part_types = CAR_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/car/corvega/police
	name = "\improper Police Corvega"
	desc = "An old vehicle, running on fuel. It seems to have been the property of the pre-war Yuma PD."
	icon = 'icons/mecha/corvega-police.dmi'
	siren_sound = 'sound/f13machines/police.ogg'

/**
 * A long car with room for stretchers.
 *
 * Grid, facing north (x right, y front):
 *   (0,2) driver seat + armor   (1,2) seat + engine
 *   (0,1) attendant seat        (1,1) attendant seat
 *   (0,0) stretcher + tank      (1,0) stretcher + trunk
 * with a wheel on both sides of the front and rear axles, and doors on the cab and the rear bay.
 *
 * The old ambulance carried two sleeper machines. Those were a mech equipment item that healed
 * whoever was inside, so they are not carried over: patients just lie on the stretchers.
 */
/obj/vehicle/sealed/modular/car/ambulance
	name = "\improper Ambulance"
	desc = "A modified vehicle made to carry people in need to a hospital."
	icon = 'icons/mecha/ambulance.dmi'
	icon_state = "ambulance"
	max_integrity = 300
	armor = ARMOR_VALUE_HEAVY
	accel_scale = 0.85
	body_tiles = 2
	siren_sound = 'sound/f13machines/police.ogg'
	starting_parts = list(
		list(/datum/vehicle_part/frame, 0, 0),
		list(/datum/vehicle_part/frame, 1, 0),
		list(/datum/vehicle_part/frame, 0, 1),
		list(/datum/vehicle_part/frame, 1, 1),
		list(/datum/vehicle_part/frame, 0, 2),
		list(/datum/vehicle_part/frame, 1, 2),
		list(/datum/vehicle_part/wheel, 0, 0),
		list(/datum/vehicle_part/wheel, 1, 0),
		list(/datum/vehicle_part/wheel, 0, 2),
		list(/datum/vehicle_part/wheel, 1, 2),
		list(/datum/vehicle_part/seat/driver, 0, 2),
		list(/datum/vehicle_part/seat, 1, 2),
		list(/datum/vehicle_part/seat, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat/patient, 0, 0),
		list(/datum/vehicle_part/seat/patient, 1, 0),
		list(/datum/vehicle_part/engine/car/ambulance, 1, 2),
		list(/datum/vehicle_part/fuel_tank, 0, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
		list(/datum/vehicle_part/armor, 0, 2),
		list(/datum/vehicle_part/door, 0, 2),
		list(/datum/vehicle_part/door, 1, 2),
		list(/datum/vehicle_part/door, 0, 0),
		list(/datum/vehicle_part/door, 1, 0),
		list(/datum/vehicle_part/window, 0, 2),
		list(/datum/vehicle_part/window, 1, 2),
		list(/datum/vehicle_part/window, 0, 1),
		list(/datum/vehicle_part/window, 1, 1),
	)

/// Stripped ambulances are sold without the attendants' seats, the stretchers and the trunk. The cab keeps both seats.
/obj/vehicle/sealed/modular/car/ambulance/unequipped
	skip_part_types = list(list(/datum/vehicle_part/seat, 0, 1), list(/datum/vehicle_part/seat, 1, 1), /datum/vehicle_part/seat/patient, /datum/vehicle_part/cargo)

#undef VPARTS_CHASSIS_2X2
#undef CAR_UNEQUIPPED_SKIPS
