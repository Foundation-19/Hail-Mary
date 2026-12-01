/obj/vehicle/sealed/modular/unit_test
	explodes_on_destroy = FALSE
	starting_parts = list(
		list(/datum/vehicle_part/frame, 0, 0),
		list(/datum/vehicle_part/frame, 1, 0),
		list(/datum/vehicle_part/frame, 0, 1),
		list(/datum/vehicle_part/frame, 1, 1),
		list(/datum/vehicle_part/wheel, 0, 0),
		list(/datum/vehicle_part/wheel, 1, 0),
		list(/datum/vehicle_part/wheel, 0, 1),
		list(/datum/vehicle_part/wheel, 1, 1),
		list(/datum/vehicle_part/seat/driver, 0, 0),
		list(/datum/vehicle_part/seat, 1, 0),
		list(/datum/vehicle_part/engine/v8, 0, 1),
		list(/datum/vehicle_part/fuel_tank, 1, 1),
		list(/datum/vehicle_part/armor, 0, 1),
		list(/datum/vehicle_part/armor, 1, 1),
	)

/datum/unit_test/modular_vehicle_parts/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	TEST_ASSERT_EQUAL(length(car.parts), 14, "Starting parts were not all installed")
	TEST_ASSERT_EQUAL(car.functional_wheels, 4, "Wheels were not counted")
	TEST_ASSERT_EQUAL(car.max_occupants, 2, "Seats did not set max_occupants")
	TEST_ASSERT_EQUAL(car.max_drivers, 1, "Driver seats did not set max_drivers")
	TEST_ASSERT(car.total_mass > 0 && car.total_power > 0, "Mass and power were not calculated")
	TEST_ASSERT(car.movedelay >= VEHICLE_MIN_MOVEDELAY && car.movedelay < VEHICLE_MAX_MOVEDELAY, "Move delay [car.movedelay] is out of range")

	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	TEST_ASSERT(engine, "Engine was not installed at 0,1")

	var/datum/vehicle_part/wheel/orphan = new(5, 5)
	TEST_ASSERT(!car.install_part(orphan), "A part was installed on a cell with no frame")
	qdel(orphan)
	var/datum/vehicle_part/engine/duplicate = new(0, 1)
	TEST_ASSERT(!car.install_part(duplicate), "Two engines were installed in the same cell")
	qdel(duplicate)
	TEST_ASSERT(!car.remove_part(car.get_part_at(0, 0, VPART_SLOT_FRAME)), "A frame with parts on it was removed")

	var/mass_before = car.total_mass
	TEST_ASSERT(car.remove_part(engine), "Engine could not be removed")
	TEST_ASSERT(car.total_mass < mass_before, "Removing the engine did not lower mass")
	TEST_ASSERT_EQUAL(car.total_power, 0, "Power remained after removing the engine")
	TEST_ASSERT_EQUAL(car.movedelay, VEHICLE_MAX_MOVEDELAY, "A vehicle without an engine was not slowed to the maximum delay")
	TEST_ASSERT(car.install_part(engine), "Engine could not be reinstalled")
	TEST_ASSERT(car.total_power > 0, "Power did not return after reinstalling the engine")

/datum/unit_test/modular_vehicle_engine/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)

	TEST_ASSERT(car.get_drive_blocker(), "A vehicle with its engine off could be driven")
	tank.fuel_amount = 0
	TEST_ASSERT(!car.start_engine(), "Engine started with an empty tank")

	TEST_ASSERT_EQUAL(car.add_fuel(/datum/reagent/fuel, 1000), tank.capacity, "Tank did not cap at its capacity")
	TEST_ASSERT(car.start_engine(), "Engine did not start with fuel")
	TEST_ASSERT(!car.get_drive_blocker(), "A running vehicle was blocked from driving: [car.get_drive_blocker()]")

	var/fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	car.burn_fuel(0, TRUE)
	TEST_ASSERT(car.get_fuel_amount(/datum/reagent/fuel) < fuel_before, "Moving did not burn fuel")

	tank.fuel_amount = 0
	car.burn_fuel(10)
	TEST_ASSERT(!car.engine_on, "Engine kept running with no fuel")

	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.start_engine(), "Engine did not restart")
	engine.take_damage(engine.max_integrity)
	TEST_ASSERT(!car.engine_on, "Engine kept running after it broke")
	TEST_ASSERT_EQUAL(car.total_power, 0, "A broken engine still produced power")
	TEST_ASSERT(engine.repair(engine.max_integrity), "Engine could not be repaired")
	TEST_ASSERT(car.total_power > 0, "A repaired engine produced no power")

/datum/unit_test/modular_vehicle_seating/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/third = allocate(/mob/living/carbon/human)

	TEST_ASSERT(car.mob_enter(first, TRUE), "First mob could not enter")
	TEST_ASSERT(car.is_driver(first), "First mob was not made the driver")
	TEST_ASSERT(car.mob_enter(second, TRUE), "Second mob could not enter")
	TEST_ASSERT(!car.is_driver(second), "Second mob was made a driver")
	TEST_ASSERT(car.occupant_amount() == car.max_occupants, "Vehicle is not full with every seat taken")

	car.mob_exit(first, TRUE)
	TEST_ASSERT(car.mob_enter(third, TRUE), "Freed driver seat was not reusable")
	TEST_ASSERT(car.is_driver(third), "Third mob did not take the freed driver seat")

	car.remove_part(car.get_part_at(1, 0, VPART_SLOT_SEAT))
	TEST_ASSERT(!car.is_occupant(second), "Removing a seat did not eject its occupant")
	TEST_ASSERT_EQUAL(car.max_occupants, 1, "Removing a seat did not lower max_occupants")

/datum/unit_test/modular_vehicle_hit_direction/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)

	car.setDir(NORTH)
	var/datum/vehicle_part/front_hit = car.get_exposed_part(NORTH)
	TEST_ASSERT(front_hit.slot == VPART_SLOT_ARMOR && front_hit.y_offset == 1, "A front hit did not land on the front armor")
	var/datum/vehicle_part/rear_hit = car.get_exposed_part(SOUTH)
	TEST_ASSERT(rear_hit.y_offset == 0, "A rear hit landed on the front row")

	car.setDir(EAST)
	front_hit = car.get_exposed_part(EAST)
	TEST_ASSERT(front_hit.slot == VPART_SLOT_ARMOR && front_hit.y_offset == 1, "Facing east, an attack from the east did not land on the front")
	rear_hit = car.get_exposed_part(WEST)
	TEST_ASSERT(rear_hit.y_offset == 0, "Facing east, an attack from the west did not land on the rear")

	car.setDir(NORTH)
	for(var/datum/vehicle_part/armor in car.get_parts_by_slot(VPART_SLOT_ARMOR))
		armor.take_damage(armor.max_integrity)
	var/datum/vehicle_part/inner_hit = car.get_exposed_part(NORTH)
	TEST_ASSERT(inner_hit.slot != VPART_SLOT_ARMOR && inner_hit.y_offset == 1, "Broken armor still soaked hits")
	var/datum/vehicle_part/damaged = car.damage_part_from_direction(20, NORTH)
	TEST_ASSERT(damaged && damaged.integrity < damaged.max_integrity, "damage_part_from_direction did not damage a part")

/datum/unit_test/modular_buggy_variants/Run()
	for(var/buggy_type in typesof(/obj/vehicle/sealed/modular/buggy))
		var/obj/vehicle/sealed/modular/buggy/buggy = allocate(buggy_type)
		TEST_ASSERT_EQUAL(buggy.functional_wheels, 4, "[buggy_type] does not have 4 wheels")
		TEST_ASSERT_EQUAL(buggy.max_occupants, 2, "[buggy_type] does not seat 2")
		TEST_ASSERT_EQUAL(buggy.max_drivers, 1, "[buggy_type] does not have exactly one driver seat")
		TEST_ASSERT(buggy.get_cargo_part(), "[buggy_type] has no trunk")
		TEST_ASSERT(buggy.movedelay >= 0.8 && buggy.movedelay <= 1.5, "[buggy_type] move delay [buggy.movedelay] is outside the old buggy range")
		TEST_ASSERT(buggy.start_engine(), "[buggy_type] could not start")
		TEST_ASSERT(!buggy.get_drive_blocker(), "[buggy_type] cannot be driven: [buggy.get_drive_blocker()]")

/datum/unit_test/modular_buggy_trunk/Run()
	var/obj/vehicle/sealed/modular/buggy/buggy = allocate(/obj/vehicle/sealed/modular/buggy)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/item/stack/rods/cargo_item = allocate(/obj/item/stack/rods)
	var/datum/vehicle_part/cargo/trunk = buggy.get_cargo_part()

	TEST_ASSERT(trunk.insert(cargo_item, user, TRUE), "The trunk refused an item")
	TEST_ASSERT_EQUAL(cargo_item.loc, trunk.holder, "The item did not end up in the trunk")
	TEST_ASSERT(buggy.remove_part(trunk), "The trunk could not be removed")
	TEST_ASSERT_EQUAL(cargo_item.loc, get_turf(buggy), "Removing the trunk did not spill its contents")
	TEST_ASSERT(!buggy.get_cargo_part(), "The trunk is still installed")
