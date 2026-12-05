/// Buggy-class parts: light and cheap, so a buggy outruns a car built from the heavier defaults.
/datum/vehicle_part/frame/buggy
	name = "buggy frame"
	max_integrity = 50
	mass = 45

/datum/vehicle_part/engine/buggy
	name = "buggy engine"
	power_output = 220
	mass = 70
	idle_fuel_rate = 0.04
	fuel_per_move = 0.08
	engine_sound = 'sound/f13machines/buggy_loop.ogg'
	engine_sound_length = 65

/// The Legion chariot: the "engine" is a horse, which tires as it pulls and needs feeding
/datum/vehicle_part/engine/animal/horse
	name = "draft horse"
	desc = "Not an engine at all. It eats food, not fuel."
	power_output = 200
	mass = 70
	engine_sound = 'sound/effects/footstep/gallop1.ogg'

/datum/vehicle_part/fuel_tank/buggy
	name = "buggy fuel tank"
	capacity = 200

/datum/vehicle_part/cargo/buggy
	name = "buggy trunk"
	storage_volume = STORAGE_VOLUME_DUFFLEBAG * 2
	storage_items = 20

/**
 * A light two-seat off-road vehicle.
 *
 * Grid, facing north (x right, y front):
 *   (0,1) driver seat + armor   (1,1) passenger seat
 *   (0,0) engine                (1,0) fuel tank + trunk
 * with a wheel on every cell.
 */
/obj/vehicle/sealed/modular/buggy
	name = "buggy"
	desc = "A light vehicle, not very powerful or solid, running on fuel."
	icon = 'icons/mecha/buggy.dmi'
	icon_state = "buggygreen"
	pixel_x = -15
	enclosed = FALSE
	max_integrity = 200
	armor = ARMOR_VALUE_LIGHT
	horn_sound = 'sound/f13machines/klaxon.ogg'
	headlight_range = 5
	steer_agility = 1.35
	wheel_load_mult = 0.4
	wreck_type = /obj/structure/vehicle_wreck/buggy
	starting_parts = list(
		list(/datum/vehicle_part/frame/buggy, 0, 0),
		list(/datum/vehicle_part/frame/buggy, 1, 0),
		list(/datum/vehicle_part/frame/buggy, 0, 1),
		list(/datum/vehicle_part/frame/buggy, 1, 1),
		list(/datum/vehicle_part/wheel, 0, 0),
		list(/datum/vehicle_part/wheel, 1, 0),
		list(/datum/vehicle_part/wheel, 0, 1),
		list(/datum/vehicle_part/wheel, 1, 1),
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/engine/buggy, 0, 0),
		list(/datum/vehicle_part/fuel_tank/buggy, 1, 0),
		list(/datum/vehicle_part/cargo/buggy, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
	)

/// Stripped-down buggies are sold without a trunk. The two seats stay.
#define BUGGY_UNEQUIPPED_SKIPS list(/datum/vehicle_part/cargo/buggy)
/// Armed buggies swap the passenger seat for a gunner's seat and a mounted weapon, and carry no trunk
#define BUGGY_ARMED_SKIPS list(/datum/vehicle_part/seat, /datum/vehicle_part/cargo/buggy)
#define BUGGY_ARMED_EXTRAS list(list(/datum/vehicle_part/seat/gunner, 1, 1), list(/datum/vehicle_part/hardpoint/scattershot, 1, 1))

/obj/vehicle/sealed/modular/buggy/unequipped
	skip_part_types = BUGGY_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/buggy/dune
	icon_state = "buggydune"
	differential = VDIFF_LIMITED

/obj/vehicle/sealed/modular/buggy/dune/unequipped
	skip_part_types = BUGGY_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/buggy/red
	icon_state = "buggyred"

/obj/vehicle/sealed/modular/buggy/red/unequipped
	skip_part_types = BUGGY_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/buggy/blue
	icon_state = "buggyblue"

/obj/vehicle/sealed/modular/buggy/blue/unequipped
	skip_part_types = BUGGY_UNEQUIPPED_SKIPS

/obj/vehicle/sealed/modular/buggy/flamme
	icon_state = "buggyflame"

/obj/vehicle/sealed/modular/buggy/ranger
	name = "\improper Ranger buggy"
	desc = "A light vehicle, not very powerful or solid, running on fuel. This one has been recolored by the Rangers."
	icon = 'icons/mecha/hanlonbuggy.dmi'
	icon_state = "hanlonbuggy"

/obj/vehicle/sealed/modular/buggy/ranger/armed
	name = "\improper Vet Ranger buggy with gunner"
	desc = "A light vehicle painted in Ranger colors, with a scattershot cannon bolted on for the passenger to use."
	icon = 'icons/mecha/buggyrangergun.dmi'
	icon_state = "rangergun"
	skip_part_types = BUGGY_ARMED_SKIPS
	extra_parts = BUGGY_ARMED_EXTRAS

/obj/vehicle/sealed/modular/buggy/legion
	name = "\improper Legion chariot"
	desc = "A light vehicle, not very powerful or solid, pulled by a horse. Feed the horse to keep it going."
	icon = 'icons/mecha/buggy-legion.dmi'
	icon_state = "legionbuggy"
	has_transmission = FALSE
	pixel_x = -18
	max_integrity = 250
	armor = ARMOR_VALUE_MEDIUM
	starting_parts = list(
		list(/datum/vehicle_part/frame/buggy, 0, 0),
		list(/datum/vehicle_part/frame/buggy, 1, 0),
		list(/datum/vehicle_part/frame/buggy, 0, 1),
		list(/datum/vehicle_part/frame/buggy, 1, 1),
		list(/datum/vehicle_part/wheel, 0, 0),
		list(/datum/vehicle_part/wheel, 1, 0),
		list(/datum/vehicle_part/wheel, 0, 1),
		list(/datum/vehicle_part/wheel, 1, 1),
		list(/datum/vehicle_part/seat/driver, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/engine/animal/horse, 0, 1),
		list(/datum/vehicle_part/cargo/buggy, 1, 0),
		list(/datum/vehicle_part/armor, 0, 1),
		list(/datum/vehicle_part/armor, 1, 1),
	)

/obj/vehicle/sealed/modular/buggy/legion/armed
	name = "\improper Legion chariot with gunner"
	desc = "A Legion chariot with a scattershot cannon bolted on for the passenger to use."
	icon = 'icons/mecha/buggy-legiongun.dmi'
	icon_state = "legiongun"
	skip_part_types = BUGGY_ARMED_SKIPS
	extra_parts = BUGGY_ARMED_EXTRAS

#undef BUGGY_UNEQUIPPED_SKIPS
#undef BUGGY_ARMED_SKIPS
#undef BUGGY_ARMED_EXTRAS
