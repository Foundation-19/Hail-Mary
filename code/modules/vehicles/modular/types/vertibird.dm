/**
 * Vertibirds and the Legion balloon.
 *
 * They have no wheels: the frame is the airframe, and the engine is rated against its mass like any other.
 * Only the driver's seat needs the pilot trait. Anybody can ride in the back.
 */

/datum/vehicle_part/frame/aircraft
	name = "airframe"
	max_integrity = 150
	mass = 100

/datum/vehicle_part/engine/rotor
	name = "rotor engine"
	desc = "A turbine and rotor assembly."
	power_output = 630
	mass = 200
	idle_fuel_rate = 0.1
	fuel_per_move = 0.2
	engine_sound = 'sound/f13machines/vertibird_loop.ogg'
	fuel_types = list(/datum/reagent/oil, /datum/reagent/fuel)

/// The slower troop-transport tune
/datum/vehicle_part/engine/rotor/transport
	name = "transport rotor engine"
	power_output = 473

/// A burner under a gas bag. It is as slow as it sounds.
/datum/vehicle_part/engine/balloon
	name = "balloon burner"
	desc = "Hot air."
	power_output = 83
	mass = 100
	idle_fuel_rate = 0.02
	fuel_per_move = 0.05
	engine_sound = 'sound/f13ambience/ambigen_15.ogg'
	engine_sound_length = 70
	uses_fluids = FALSE
	fuel_types = list(/datum/reagent/fuel, /datum/reagent/consumable/ethanol, /datum/reagent/oil)

/// A vertibird is a 2x3 airframe: pilot and gunner or passenger seat up front, the rotors and fuel in the back
#define VERTIBIRD_AIRFRAME \
	list(/datum/vehicle_part/frame/aircraft, 0, 0), \
	list(/datum/vehicle_part/frame/aircraft, 1, 0), \
	list(/datum/vehicle_part/frame/aircraft, 0, 1), \
	list(/datum/vehicle_part/frame/aircraft, 1, 1), \
	list(/datum/vehicle_part/frame/aircraft, 0, 2), \
	list(/datum/vehicle_part/frame/aircraft, 1, 2)

/// Combat variants swap one passenger seat for a gunner's seat with a machine gun and another for a stretcher, and carry no trunk
#define VERTIBIRD_ARMED_SKIPS list(list(/datum/vehicle_part/seat, 1, 2), list(/datum/vehicle_part/seat, 0, 0), /datum/vehicle_part/cargo)
#define VERTIBIRD_ARMED_EXTRAS list(list(/datum/vehicle_part/seat/gunner, 1, 2), list(/datum/vehicle_part/hardpoint/lmg, 1, 2), list(/datum/vehicle_part/seat/patient, 0, 0))

/**
 * Grid, facing north (x right, y front):
 *   (0,2) pilot's seat   (1,2) seat
 *   (0,1) seat           (1,1) seat
 *   (0,0) seat           (1,0) engine + fuel tank + trunk
 */
/obj/vehicle/sealed/modular/vertibird
	name = "\improper Cargo Vertibird"
	desc = "A real useable, and working vertibird, maintained with luck, sweat, and ducktape. This one seems to be more focused toward combat."
	icon = 'icons/mecha/vb-vertibird.dmi'
	icon_state = "vb"
	has_transmission = FALSE
	body_tiles = 1
	roomy_cabin = TRUE
	hitbox_size = list(32, 32) // the rotors sweep far wider than the tile, but they fly over what's below
	pixel_x = -138
	pixel_y = -138
	layer = ABOVE_MOB_LAYER
	movement_type = FLYING
	max_integrity = 150
	armor = ARMOR_VALUE_LIGHT
	driver_trait = TRAIT_PILOT
	crash_on_destroy = TRUE
	explodes_on_destroy = FALSE
	min_functional_wheels = 0
	can_strafe = TRUE
	can_zoom = TRUE
	can_land = TRUE
	headlight_range = 8
	wreck_icon = 'icons/mecha/vb-vertibird.dmi'
	wreck_icon_state = "vb-broken"
	wreck_pixel_x = -138
	wreck_pixel_y = -138
	starting_parts = list(
		VERTIBIRD_AIRFRAME,
		list(/datum/vehicle_part/seat/driver, 0, 2),
		list(/datum/vehicle_part/seat, 1, 2),
		list(/datum/vehicle_part/seat, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
		list(/datum/vehicle_part/engine/rotor, 1, 0),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
	)

/// Stripped birds are sold without the cabin seats and the trunk. The cockpit keeps the pilot's and the copilot's seats.
/obj/vehicle/sealed/modular/vertibird/unequipped
	skip_part_types = list(list(/datum/vehicle_part/seat, 0, 1), list(/datum/vehicle_part/seat, 1, 1), list(/datum/vehicle_part/seat, 0, 0), /datum/vehicle_part/cargo)

/obj/vehicle/sealed/modular/vertibird/combat
	name = "\improper Combat Vertibird"
	desc = "A real useable, and working vertibird, maintained with luck, sweat, and ducktape. This one has a machine gun for the gunner to use."
	skip_part_types = VERTIBIRD_ARMED_SKIPS
	extra_parts = VERTIBIRD_ARMED_EXTRAS

/obj/vehicle/sealed/modular/vertibird/ncr
	name = "\improper NCR Cargo Vertibird"
	desc = "A real useable, and working vertibird, maintained with luck, sweat, and ducktape. This one seems to be more focused toward troop transport, and is painted in the colors of the NCR."
	icon = 'icons/mecha/vb-vertibird-ncr.dmi'
	has_smoke = TRUE
	starting_parts = list(
		VERTIBIRD_AIRFRAME,
		list(/datum/vehicle_part/seat/driver, 0, 2),
		list(/datum/vehicle_part/seat, 1, 2),
		list(/datum/vehicle_part/seat, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/seat, 0, 0),
		list(/datum/vehicle_part/engine/rotor/transport, 1, 0),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
	)

/obj/vehicle/sealed/modular/vertibird/ncr/combat
	name = "\improper NCR Vertibird"
	max_integrity = 200
	skip_part_types = VERTIBIRD_ARMED_SKIPS
	extra_parts = VERTIBIRD_ARMED_EXTRAS

/obj/vehicle/sealed/modular/vertibird/enclave
	name = "\improper Enclave Naval Cargo Vertibird"
	desc = "A real useable, and working vertibird, maintained with luck, sweat, and ducktape. This one seems to be more focused toward combat, and be stored in a ship. That's peak Enclave tech."
	icon = 'icons/mecha/vb-vertibird-enclave.dmi'

/obj/vehicle/sealed/modular/vertibird/enclave/combat
	name = "\improper Enclave Naval Vertibird"
	skip_part_types = VERTIBIRD_ARMED_SKIPS
	extra_parts = VERTIBIRD_ARMED_EXTRAS

/obj/vehicle/sealed/modular/vertibird/brotherhood
	name = "\improper Brotherhood Cargo Vertibird"
	desc = "A real useable, and working vertibird, maintained with luck, sweat, and ducktape. This one seems to be more focused toward combat, and is marked with Brotherhood markings."
	icon = 'icons/mecha/vb-vertibird-bos.dmi'

/obj/vehicle/sealed/modular/vertibird/brotherhood/combat
	name = "\improper Brotherhood Vertibird"
	skip_part_types = VERTIBIRD_ARMED_SKIPS
	extra_parts = VERTIBIRD_ARMED_EXTRAS

/**
 * The Legion has no vertibirds, so it floats.
 *
 * Grid, facing north: pilot (0,2), seats (1,2), (0,1), (1,1), and the burner, tank and trunk at (1,0).
 */
/obj/vehicle/sealed/modular/vertibird/balloon
	name = "\improper Legion Transport balloon"
	desc = "The Legion maybe doesn't have fancy birds, but will still, by the will of Caesar, get wings... And hot air."
	icon = 'icons/mecha/legionballoon.dmi'
	icon_state = "legionballoon"
	pixel_y = 0
	enclosed = FALSE
	max_integrity = 300
	armor = ARMOR_VALUE_SALVAGE
	has_smoke = TRUE
	wreck_pixel_y = 0
	starting_parts = list(
		VERTIBIRD_AIRFRAME,
		list(/datum/vehicle_part/seat/driver, 0, 2),
		list(/datum/vehicle_part/seat, 1, 2),
		list(/datum/vehicle_part/seat, 0, 1),
		list(/datum/vehicle_part/seat, 1, 1),
		list(/datum/vehicle_part/engine/balloon, 1, 0),
		list(/datum/vehicle_part/fuel_tank, 1, 0),
		list(/datum/vehicle_part/cargo, 1, 0),
	)

/obj/vehicle/sealed/modular/vertibird/balloon/combat
	name = "\improper Legion Recon balloon"
	max_integrity = 100
	skip_part_types = list(list(/datum/vehicle_part/seat, 1, 2), list(/datum/vehicle_part/seat, 1, 1), /datum/vehicle_part/cargo)
	extra_parts = list(list(/datum/vehicle_part/seat/gunner, 1, 2), list(/datum/vehicle_part/hardpoint/lmg, 1, 2))

#undef VERTIBIRD_AIRFRAME
#undef VERTIBIRD_ARMED_SKIPS
#undef VERTIBIRD_ARMED_EXTRAS
