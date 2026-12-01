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
		var/stripped = ispath(buggy_type, /obj/vehicle/sealed/modular/buggy/unequipped) || ispath(buggy_type, /obj/vehicle/sealed/modular/buggy/dune/unequipped) \
			|| ispath(buggy_type, /obj/vehicle/sealed/modular/buggy/red/unequipped) || ispath(buggy_type, /obj/vehicle/sealed/modular/buggy/blue/unequipped)
		var/armed = ispath(buggy_type, /obj/vehicle/sealed/modular/buggy/ranger/armed) || ispath(buggy_type, /obj/vehicle/sealed/modular/buggy/legion/armed)
		TEST_ASSERT_EQUAL(buggy.functional_wheels, 4, "[buggy_type] does not have 4 wheels")
		TEST_ASSERT_EQUAL(buggy.max_occupants, stripped ? 1 : 2, "[buggy_type] has the wrong number of seats")
		TEST_ASSERT_EQUAL(buggy.max_drivers, 1, "[buggy_type] does not have exactly one driver seat")
		TEST_ASSERT_EQUAL(!!buggy.get_cargo_part(), !(stripped || armed), "[buggy_type] has the wrong trunk setup")
		TEST_ASSERT_EQUAL(length(buggy.get_parts_by_slot(VPART_SLOT_HARDPOINT)), armed ? 1 : 0, "[buggy_type] has the wrong number of weapons")
		TEST_ASSERT(buggy.movedelay >= 0.8 && buggy.movedelay <= 1.5, "[buggy_type] move delay [buggy.movedelay] is outside the old buggy range")
		TEST_ASSERT(buggy.start_engine(), "[buggy_type] could not start")
		TEST_ASSERT(!buggy.get_drive_blocker(), "[buggy_type] cannot be driven: [buggy.get_drive_blocker()]")

/datum/unit_test/modular_vehicle_repair/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	TEST_ASSERT(!car.get_repair_target(), "An undamaged vehicle had something to repair")

	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	engine.take_damage(engine.max_integrity * 0.8)
	tank.take_damage(tank.max_integrity * 0.2)
	TEST_ASSERT_EQUAL(car.get_repair_target(), engine, "The most damaged part was not repaired first")
	TEST_ASSERT(car.apply_repair(VEHICLE_REPAIR_AMOUNT) > 0, "Welding restored nothing")
	TEST_ASSERT(engine.integrity > engine.max_integrity * 0.2, "The engine was not repaired")

	engine.repair(engine.max_integrity)
	tank.repair(tank.max_integrity)
	car.obj_integrity = car.max_integrity - 30
	TEST_ASSERT(!car.get_repair_target(), "Sound parts were chosen for repair")
	TEST_ASSERT(car.apply_repair(VEHICLE_REPAIR_AMOUNT) > 0, "The hull was not repaired once every part was sound")
	TEST_ASSERT(car.obj_integrity > car.max_integrity - 30, "The hull integrity did not rise")

/datum/unit_test/modular_vehicle_part_swap/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)

	var/datum/vehicle_part/engine/v8/spare = new
	var/list/free_spot = car.find_install_spot(spare)
	TEST_ASSERT(free_spot && !free_spot[3], "A spare engine was not offered a free spot")
	qdel(spare)

	// With an engine in every cell, the only way to fit one is to swap out a broken one
	for(var/list/cell in list(list(0, 0), list(1, 0), list(1, 1)))
		var/datum/vehicle_part/engine/v8/filler = new(cell[1], cell[2])
		TEST_ASSERT(car.install_part(filler), "Could not fill cell [cell[1]],[cell[2]] with an engine")
	var/datum/vehicle_part/engine/v8/blocked = new
	TEST_ASSERT(!car.find_install_spot(blocked), "A part was offered a spot with every cell taken by working parts")
	qdel(blocked)

	engine.take_damage(engine.max_integrity)
	var/datum/vehicle_part/engine/v8/replacement = new
	var/list/spot = car.find_install_spot(replacement)
	TEST_ASSERT(spot && spot[3] == engine, "A broken engine was not offered up for replacement")
	var/result = car.fit_part(replacement)
	TEST_ASSERT(result == engine, "fit_part did not hand back the broken engine")
	TEST_ASSERT_EQUAL(car.get_part_at(0, 1, VPART_SLOT_ENGINE), replacement, "The replacement engine is not in place")
	TEST_ASSERT(car.total_power > 0, "The replacement engine did not restore power")

	var/obj/item/vehicle_part/item = engine.create_item(get_turf(car))
	TEST_ASSERT_EQUAL(item.part, engine, "The part item does not hold its part")
	TEST_ASSERT(!engine.vehicle, "A swapped-out part still thinks it is on the vehicle")

	var/datum/vehicle_part/frame/spare_frame = new
	TEST_ASSERT(!car.find_install_spot(spare_frame), "A frame was offered a spot while every frame was sound")
	qdel(spare_frame)

	var/datum/vehicle_part/wheel/wheel = car.get_part_at(1, 1, VPART_SLOT_WHEEL)
	var/delay_before = car.movedelay
	wheel.take_damage(wheel.max_integrity)
	TEST_ASSERT(car.movedelay > delay_before, "A broken wheel did not slow the vehicle down")
	TEST_ASSERT_EQUAL(car.wheel_count, 4, "A broken wheel stopped being counted")

/datum/unit_test/modular_vehicle_wreck/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/turf/wreck_turf = get_turf(car)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	engine.take_damage(engine.max_integrity * 0.1)
	tank.take_damage(tank.max_integrity)

	car.deconstruct(FALSE)
	TEST_ASSERT(QDELETED(car), "The vehicle survived being deconstructed")
	var/obj/structure/vehicle_wreck/wreck = locate() in wreck_turf
	TEST_ASSERT(wreck, "No wreck was left behind")
	var/list/salvage = wreck.get_salvage()
	TEST_ASSERT(length(salvage), "The wreck has nothing to salvage")
	var/found_engine = FALSE
	for(var/obj/item/vehicle_part/item in salvage)
		if(istype(item.part, /datum/vehicle_part/engine))
			found_engine = TRUE
		TEST_ASSERT(item.part.integrity <= item.part.max_integrity * VEHICLE_SALVAGE_INTEGRITY || !item.part.is_functional(), "[item.name] kept too much integrity")
	TEST_ASSERT(found_engine, "The working engine was not salvaged")

	for(var/obj/item/vehicle_part/item in salvage)
		TEST_ASSERT(wreck.salvage_part(item), "[item.name] could not be pulled from the wreck")
		qdel(item)
	TEST_ASSERT(QDELETED(wreck), "The empty wreck was not cleared away")

/datum/unit_test/modular_vehicle_seat_safety/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not enter")
	TEST_ASSERT(car.start_engine(driver), "The engine did not start")
	TEST_ASSERT(car.mob_enter(passenger, TRUE), "The passenger could not enter")

	var/datum/vehicle_part/seat/passenger_seat = car.get_part_at(1, 0, VPART_SLOT_SEAT)
	passenger_seat.take_damage(passenger_seat.max_integrity)
	TEST_ASSERT(!car.is_occupant(passenger), "A broken seat kept its occupant")

	car.mob_exit(driver, TRUE)
	TEST_ASSERT(!car.engine_on, "The engine kept running with nobody driving")

	var/obj/vehicle/sealed/modular/unit_test/area_car = allocate(/obj/vehicle/sealed/modular/unit_test)
	area_car.take_damage(40, BRUTE, "melee", FALSE)
	var/hurt = FALSE
	for(var/datum/vehicle_part/part in area_car.parts)
		hurt ||= part.integrity < part.max_integrity
	TEST_ASSERT(hurt, "A hit with no direction left every part untouched")

/datum/unit_test/modular_vehicle_hardpoint/Run()
	var/obj/vehicle/sealed/modular/buggy/ranger/armed/buggy = allocate(/obj/vehicle/sealed/modular/buggy/ranger/armed)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human)
	TEST_ASSERT(buggy.mob_enter(driver, TRUE), "The driver could not enter")
	TEST_ASSERT(buggy.mob_enter(gunner, TRUE), "The gunner could not enter")
	TEST_ASSERT(buggy.is_driver(driver), "The driver seat was not filled first")
	TEST_ASSERT(buggy.occupants[gunner] & VEHICLE_CONTROL_EQUIPMENT, "The gunner has no control of the weapons")
	TEST_ASSERT(!(buggy.occupants[driver] & VEHICLE_CONTROL_EQUIPMENT), "The driver can fire the weapons")

	var/datum/vehicle_part/hardpoint/weapon = locate() in buggy.parts
	var/turf/target = locate(buggy.x + 3, buggy.y, buggy.z)
	TEST_ASSERT(target, "No target turf to shoot at")
	TEST_ASSERT(!buggy.gunner_click(driver, target, ""), "A driver's click was treated as a gunner's")
	var/ammo_before = weapon.ammo
	TEST_ASSERT(buggy.gunner_click(gunner, target, ""), "The gunner's click was ignored")
	TEST_ASSERT_EQUAL(weapon.ammo, ammo_before - 1, "Firing did not use a round")
	TEST_ASSERT(!weapon.can_fire(), "The weapon fired again during its cooldown")
	TEST_ASSERT(!buggy.gunner_click(gunner, buggy, ""), "The gunner shot their own vehicle")

	weapon.ammo = 0
	var/obj/item/ammo_casing/shotgun/shell = allocate(/obj/item/ammo_casing/shotgun)
	TEST_ASSERT(buggy.try_load_hardpoint(shell, gunner), "A matching shell was not accepted")
	TEST_ASSERT_EQUAL(weapon.ammo, weapon.rounds_per_casing, "The shell loaded the wrong number of rounds")
	var/obj/item/stack/rods/junk = allocate(/obj/item/stack/rods)
	TEST_ASSERT(!buggy.try_load_hardpoint(junk, gunner), "Junk was loaded into the weapon")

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

/// Every vehicle that is not a buggy, with its seat count when fully equipped and the top speed the old vehicle had
/datum/unit_test/modular_vehicle_catalog/proc/expectations()
	return list(
		/obj/vehicle/sealed/modular/car/pickup = list(4, 1.4),
		/obj/vehicle/sealed/modular/car/pickup/blue = list(4, 1.4),
		/obj/vehicle/sealed/modular/car/pickup/bos = list(3, 1.4),
		/obj/vehicle/sealed/modular/car/pickup/bos/armed = list(3, 1.4),
		/obj/vehicle/sealed/modular/car/pickup/mechanic = list(4, 1.4),
		/obj/vehicle/sealed/modular/car/jeep = list(4, 1.35),
		/obj/vehicle/sealed/modular/car/jeep/enclave = list(4, 1.35),
		/obj/vehicle/sealed/modular/car/jeep/bos = list(4, 1.35),
		/obj/vehicle/sealed/modular/car/highwayman = list(2, 0.7),
		/obj/vehicle/sealed/modular/car/corvega = list(3, 0.75),
		/obj/vehicle/sealed/modular/car/corvega/police = list(3, 0.75),
		/obj/vehicle/sealed/modular/car/ambulance = list(6, 1.15),
		/obj/vehicle/sealed/modular/truck/ncr = list(7, 0.9),
		/obj/vehicle/sealed/modular/truck/ncr/mp = list(4, 0.9),
		/obj/vehicle/sealed/modular/truck/caravan = list(2, 1.6),
		/obj/vehicle/sealed/modular/vertibird = list(5, 0.6),
		/obj/vehicle/sealed/modular/vertibird/combat = list(5, 0.6),
		/obj/vehicle/sealed/modular/vertibird/ncr = list(5, 0.8),
		/obj/vehicle/sealed/modular/vertibird/ncr/combat = list(5, 0.8),
		/obj/vehicle/sealed/modular/vertibird/enclave = list(5, 0.6),
		/obj/vehicle/sealed/modular/vertibird/enclave/combat = list(5, 0.6),
		/obj/vehicle/sealed/modular/vertibird/brotherhood = list(5, 0.6),
		/obj/vehicle/sealed/modular/vertibird/brotherhood/combat = list(5, 0.6),
		/obj/vehicle/sealed/modular/vertibird/balloon = list(4, 4),
		/obj/vehicle/sealed/modular/vertibird/balloon/combat = list(3, 4),
	)

/datum/unit_test/modular_vehicle_catalog/Run()
	var/list/expected = expectations()
	var/list/families = typesof(/obj/vehicle/sealed/modular/car) + typesof(/obj/vehicle/sealed/modular/truck) + typesof(/obj/vehicle/sealed/modular/vertibird)
	for(var/vehicle_type in families)
		if(vehicle_type == /obj/vehicle/sealed/modular/car || vehicle_type == /obj/vehicle/sealed/modular/truck)
			continue // abstract bases
		var/obj/vehicle/sealed/modular/vehicle = allocate(vehicle_type)
		var/stripped = ispath(vehicle_type, /obj/vehicle/sealed/modular/car/pickup/unequipped) || ispath(vehicle_type, /obj/vehicle/sealed/modular/car/pickup/blue/unequipped) \
			|| ispath(vehicle_type, /obj/vehicle/sealed/modular/car/jeep/unequipped) || ispath(vehicle_type, /obj/vehicle/sealed/modular/car/corvega/unequipped) \
			|| ispath(vehicle_type, /obj/vehicle/sealed/modular/car/ambulance/unequipped) || ispath(vehicle_type, /obj/vehicle/sealed/modular/truck/ncr/unequipped) \
			|| ispath(vehicle_type, /obj/vehicle/sealed/modular/truck/caravan/unequipped) || ispath(vehicle_type, /obj/vehicle/sealed/modular/vertibird/unequipped)
		TEST_ASSERT_EQUAL(vehicle.max_drivers, 1, "[vehicle_type] does not have exactly one driver seat")
		TEST_ASSERT(vehicle.start_engine() || !vehicle.get_functional_engines().len, "[vehicle_type] could not start")
		TEST_ASSERT(!vehicle.get_drive_blocker(), "[vehicle_type] cannot be driven: [vehicle.get_drive_blocker()]")
		TEST_ASSERT(vehicle.movedelay >= VEHICLE_MIN_MOVEDELAY && vehicle.movedelay <= 4.5, "[vehicle_type] move delay [vehicle.movedelay] is out of range")
		if(ispath(vehicle_type, /obj/vehicle/sealed/modular/vertibird))
			TEST_ASSERT_EQUAL(vehicle.wheel_count, 0, "[vehicle_type] has wheels")
		else
			TEST_ASSERT(vehicle.functional_wheels >= 4, "[vehicle_type] has fewer than 4 wheels")
		if(stripped)
			TEST_ASSERT_EQUAL(vehicle.max_occupants, 1, "[vehicle_type] is not driver-only")
			TEST_ASSERT(!vehicle.get_cargo_part(), "[vehicle_type] has a trunk")
			continue
		var/list/entry = expected[vehicle_type]
		TEST_ASSERT(entry, "[vehicle_type] has no expectations in modular_vehicle_catalog")
		TEST_ASSERT_EQUAL(vehicle.max_occupants, entry[1], "[vehicle_type] has the wrong number of seats")
		TEST_ASSERT(abs(vehicle.movedelay - entry[2]) <= entry[2] * 0.15, "[vehicle_type] move delay [vehicle.movedelay] is not near the old [entry[2]]")

/datum/unit_test/modular_vehicle_pilot_trait/Run()
	var/obj/vehicle/sealed/modular/vertibird/bird = allocate(/obj/vehicle/sealed/modular/vertibird)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	ADD_TRAIT(pilot, TRAIT_PILOT, "unit_test")

	TEST_ASSERT(bird.mob_enter(passenger, TRUE), "A passenger could not board")
	TEST_ASSERT(!bird.is_driver(passenger), "Someone with no pilot training took the pilot's seat")
	TEST_ASSERT(bird.mob_enter(pilot, TRUE), "The pilot could not board")
	TEST_ASSERT(bird.is_driver(pilot), "The pilot did not take the pilot's seat")

	var/obj/vehicle/sealed/modular/vertibird/unequipped/empty_bird = allocate(/obj/vehicle/sealed/modular/vertibird/unequipped)
	var/mob/living/carbon/human/layman = allocate(/mob/living/carbon/human)
	TEST_ASSERT(!empty_bird.mob_enter(layman, TRUE), "A passenger boarded a vertibird that only has a pilot's seat")

/datum/unit_test/modular_vehicle_abilities/Run()
	var/obj/vehicle/sealed/modular/vertibird/ncr/bird = allocate(/obj/vehicle/sealed/modular/vertibird/ncr)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	ADD_TRAIT(pilot, TRAIT_PILOT, "unit_test")
	TEST_ASSERT(bird.mob_enter(pilot, TRUE), "The pilot could not board")

	TEST_ASSERT(bird.toggle_strafe(), "Strafing did not switch on")
	TEST_ASSERT(!bird.toggle_strafe(), "Strafing did not switch off")

	bird.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(bird.start_engine(pilot), "The vertibird did not start")
	bird.set_zoom(pilot, TRUE)
	TEST_ASSERT(bird.get_drive_blocker(), "A zoomed vehicle could be driven")
	bird.mob_exit(pilot, TRUE)
	TEST_ASSERT(!bird.zoomed, "Leaving the vehicle did not cancel the zoom")

	TEST_ASSERT(bird.release_smoke(), "The smoke generator did not fire")
	TEST_ASSERT(!bird.release_smoke(), "The smoke generator fired twice with no recharge")

	var/obj/vehicle/sealed/modular/vertibird/plain_bird = allocate(/obj/vehicle/sealed/modular/vertibird)
	TEST_ASSERT(!plain_bird.toggle_landing(pilot), "A vehicle landed with nothing below it")

/datum/unit_test/modular_vehicle_crash/Run()
	var/obj/vehicle/sealed/modular/vertibird/bird = allocate(/obj/vehicle/sealed/modular/vertibird)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	ADD_TRAIT(pilot, TRAIT_PILOT, "unit_test")
	TEST_ASSERT(bird.mob_enter(pilot, TRUE), "The pilot could not board")
	var/turf/crash_site = get_turf(bird)
	bird.obj_destruction()
	TEST_ASSERT(QDELETED(pilot) || pilot.stat == DEAD, "The crew survived the crash")
	TEST_ASSERT(locate(/obj/structure/vehicle_wreck) in crash_site, "The crash left no wreck")
	TEST_ASSERT(QDELETED(bird), "The vertibird survived the crash")

/datum/unit_test/modular_vehicle_lmg/Run()
	var/obj/vehicle/sealed/modular/car/pickup/bos/armed/truck = allocate(/obj/vehicle/sealed/modular/car/pickup/bos/armed)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human)
	TEST_ASSERT(truck.mob_enter(driver, TRUE) && truck.mob_enter(gunner, TRUE), "The crew could not board")
	TEST_ASSERT(truck.occupants[gunner] & VEHICLE_CONTROL_EQUIPMENT, "The gunner has no control of the machine gun")
	var/datum/vehicle_part/hardpoint/lmg/gun = locate() in truck.parts
	TEST_ASSERT(gun, "The armed truck has no machine gun")
	var/turf/target = locate(truck.x + 3, truck.y, truck.z)
	TEST_ASSERT(target, "No target turf to shoot at")
	var/ammo_before = gun.ammo
	TEST_ASSERT(truck.gunner_click(gunner, target, ""), "The gunner's click was ignored")
	TEST_ASSERT_EQUAL(gun.ammo, ammo_before - 1, "A burst did not use a round")
