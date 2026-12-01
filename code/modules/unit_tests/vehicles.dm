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

// The tests below sleep, so they run before any test that destroys a real vehicle: a destroyed vehicle's explosion lands over the next ticks on the shared test area
/// A vehicle whose surroundings give nowhere safe to step out onto
/obj/vehicle/sealed/modular/unit_test/stranded

/obj/vehicle/sealed/modular/unit_test/stranded/find_safe_exit()
	return null

/datum/unit_test/modular_vehicle_exit/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	car.enter_delay = 1
	TEST_ASSERT(car.mob_try_enter(driver), "The driver could not climb in")
	TEST_ASSERT(car.is_driver(driver), "The driver was not seated at the wheel")
	car.container_resist(driver)
	TEST_ASSERT(!car.is_occupant(driver), "Resisting did not get the driver out")
	TEST_ASSERT_EQUAL(driver.loc, get_turf(car), "The driver did not leave onto the vehicle's turf")
	TEST_ASSERT(CHECK_MOBILITY(driver, MOBILITY_STAND), "The driver was knocked down by getting out")

	// Anything that moves an occupant out by other means must free the seat as well
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not climb in again")
	driver.forceMove(get_turf(car))
	TEST_ASSERT(!car.is_occupant(driver), "A mob moved out by force is still counted as an occupant")
	var/datum/vehicle_part/seat/driver_seat = car.get_part_at(0, 0, VPART_SLOT_SEAT)
	TEST_ASSERT(driver_seat.is_free(), "The seat of a mob moved out by force stayed taken")

	var/obj/vehicle/sealed/modular/unit_test/stranded/stranded = allocate(/obj/vehicle/sealed/modular/unit_test/stranded)
	TEST_ASSERT(stranded.mob_enter(driver, TRUE), "The driver could not board the stranded vehicle")
	TEST_ASSERT(!stranded.mob_try_exit(driver, driver), "The driver stepped out with nothing solid below")
	TEST_ASSERT(stranded.is_occupant(driver), "A blocked exit still removed the driver")
	TEST_ASSERT(stranded.mob_exit(driver, TRUE), "A forced exit was blocked")

/datum/unit_test/modular_vehicle_passengers/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	car.enter_delay = 1
	car.escape_delay = 1
	car.extract_delay = 1

	TEST_ASSERT(!car.mob_try_load(victim, user), "A mob that could walk away was loaded")
	victim.Unconscious(200)
	TEST_ASSERT(car.mob_try_load(victim, user), "A helpless mob could not be loaded")
	TEST_ASSERT(car.is_occupant(victim) && !car.is_driver(victim), "A loaded mob was given the driver's seat")
	TEST_ASSERT(car.occupants[victim] & VEHICLE_CONTROL_KIDNAPPED, "A loaded mob was not marked as kidnapped")

	victim.SetUnconscious(0)
	car.container_resist(victim)
	TEST_ASSERT(!car.is_occupant(victim), "A kidnapped mob could not resist its way out")

	victim.Unconscious(200)
	TEST_ASSERT(car.mob_try_load(victim, user), "The mob could not be loaded a second time")
	TEST_ASSERT(car.mob_try_extract(victim, user), "An occupant could not be pulled out")
	TEST_ASSERT(!car.is_occupant(victim), "A pulled out occupant is still inside")
	TEST_ASSERT_EQUAL(victim.loc, get_turf(car), "A pulled out occupant did not land on the vehicle's turf")

	// Only the driver's seat is left, and a loaded mob must never be handed it
	car.remove_part(car.get_part_at(1, 0, VPART_SLOT_SEAT))
	TEST_ASSERT(!car.mob_try_load(victim, user), "A loaded mob was put behind the wheel")
	TEST_ASSERT(!car.is_occupant(victim), "A refused load still seated the mob")

/datum/unit_test/modular_vehicle_fueling/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/structure/reagent_dispensers/fueltank/vehicle_gas_station/station = allocate(/obj/structure/reagent_dispensers/fueltank/vehicle_gas_station)
	var/obj/item/fuel_nozzle/nozzle = station.deez_nozz
	TEST_ASSERT(car.install_part(new /datum/vehicle_part/cargo(1, 0)), "The trunk could not be installed")
	var/datum/vehicle_part/cargo/trunk = car.get_cargo_part()
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	tank.fuel_amount = 0
	// The key a station spawns beside itself would otherwise litter the test area
	for(var/obj/item/key/key in get_turf(station))
		qdel(key)

	TEST_ASSERT(!trunk.insert(nozzle, user, TRUE), "The trunk accepted a fuel pump's nozzle")
	TEST_ASSERT_EQUAL(nozzle.loc, station, "The nozzle left the pump")

	nozzle.amount_per_transfer_from_this = 200
	station.on = FALSE
	nozzle.pump_into_vehicle(car, user)
	TEST_ASSERT_EQUAL(car.get_fuel_amount(/datum/reagent/fuel), 0, "A switched off pump still gave fuel")
	station.on = TRUE
	nozzle.pump_into_vehicle(car, user)
	TEST_ASSERT_EQUAL(car.get_fuel_amount(/datum/reagent/fuel), tank.capacity, "The nozzle did not fill the vehicle's tank")

	var/obj/item/reagent_containers/glass/beaker/beaker = allocate(/obj/item/reagent_containers/glass/beaker)
	TEST_ASSERT(!car.try_refuel(beaker, user), "A container with no fuel was treated as a refill, so attackby would swallow it instead of storing it")
	TEST_ASSERT(trunk.insert(beaker, user, TRUE), "The trunk refused a container with no fuel")
	TEST_ASSERT_EQUAL(beaker.loc, trunk.holder, "The container did not end up in the trunk")
	beaker.reagents.add_reagent(/datum/reagent/fuel, 50)
	tank.fuel_amount = 0
	TEST_ASSERT(car.try_refuel(beaker, user), "A container of fuel did not refuel the vehicle")
	TEST_ASSERT(tank.fuel_amount > 0, "The poured fuel did not reach the tank")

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

/datum/unit_test/modular_vehicle_conversion/Run()
	var/turf/here = run_loc_bottom_left
	var/mob/living/carbon/human/crafter = allocate(/mob/living/carbon/human)
	var/datum/component/personal_crafting/crafting = crafter.GetComponent(/datum/component/personal_crafting)
	TEST_ASSERT(crafting, "The test crafter cannot craft")
	var/datum/crafting_recipe/recipe = new /datum/crafting_recipe/carbase/vertibird/armed/ncr
	allocate(/obj/item/stack/sheet/metal, here, 100)
	allocate(/obj/item/stack/crafting/electronicparts, here, 50)
	allocate(/obj/item/stack/sheet/prewar, here, 50)

	var/obj/vehicle/sealed/modular/vertibird/ncr/combat/wrong_bird = allocate(/obj/vehicle/sealed/modular/vertibird/ncr/combat)
	TEST_ASSERT(!crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "A combat vertibird was accepted for a combat conversion")
	qdel(wrong_bird)

	var/obj/vehicle/sealed/modular/vertibird/ncr/bird = allocate(/obj/vehicle/sealed/modular/vertibird/ncr)
	TEST_ASSERT(crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "A plain NCR vertibird was not accepted")

	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	ADD_TRAIT(pilot, TRAIT_PILOT, "unit_test")
	TEST_ASSERT(bird.mob_enter(pilot, TRUE), "The pilot could not board")
	TEST_ASSERT(!crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "A vertibird with its pilot inside was taken apart")
	bird.mob_exit(pilot, TRUE)

	var/obj/item/pen/cargo = new(here)
	TEST_ASSERT(bird.get_cargo_part().insert(cargo, null, TRUE), "The cargo did not fit in the trunk")
	TEST_ASSERT(!crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "A vertibird with cargo in its trunk was taken apart")
	cargo.forceMove(here)
	qdel(cargo)

	var/obj/vehicle/sealed/modular/vertibird/ncr/combat/result = crafting.spawn_crafted(crafter, recipe, here)
	TEST_ASSERT(istype(result, /obj/vehicle/sealed/modular/vertibird/ncr/combat), "The conversion did not make a combat vertibird")
	TEST_ASSERT(QDELETED(bird), "The conversion kept the old vertibird")
	qdel(result)

/datum/unit_test/modular_vehicle_rebuild/Run()
	var/turf/here = run_loc_bottom_left
	var/mob/living/carbon/human/crafter = allocate(/mob/living/carbon/human)
	var/datum/component/personal_crafting/crafting = crafter.GetComponent(/datum/component/personal_crafting)
	var/datum/crafting_recipe/recipe = new /datum/crafting_recipe/carbase/truckcaravan
	allocate(/obj/item/stack/sheet/metal, here, 20)
	allocate(/obj/item/stack/cable_coil, here, 8)

	var/obj/structure/vehicle_wreck/other_wreck = allocate(/obj/structure/vehicle_wreck)
	TEST_ASSERT(!crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "Any old wreck was accepted for a truck rebuild")
	qdel(other_wreck)

	var/obj/vehicle/sealed/modular/truck/ncr/truck = allocate(/obj/vehicle/sealed/modular/truck/ncr)
	var/obj/structure/vehicle_wreck/wreck = truck.create_wreck()
	TEST_ASSERT(istype(wreck, /obj/structure/vehicle_wreck/truck), "A destroyed truck left the wrong kind of wreck")
	TEST_ASSERT(crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "A truck wreck was not accepted")

	var/obj/vehicle/sealed/modular/truck/caravan/unequipped/result = crafting.spawn_crafted(crafter, recipe, here)
	TEST_ASSERT(istype(result), "The rebuild did not make a caravan")
	TEST_ASSERT(QDELETED(wreck), "The rebuild kept the wreck")
	qdel(result)

/// Every vehicle placed on a map has to exist, and none may still use the retired mech vehicles
/datum/unit_test/map_vehicle_types/Run()
	var/checked = 0
	for(var/map_file in find_map_files("_maps/map_files/"))
		var/text = file2text(map_file)
		if(!text)
			continue
		if(findtext(text, "normalvehicle") || findtext(text, "combatvehicle") || findtext(text, "mecha_equipment/seat") || findtext(text, "mecha_equipment/trunk"))
			TEST_FAIL("[map_file] still places a retired mech vehicle")
		var/pos = findtext(text, "/obj/vehicle/")
		while(pos)
			var/end = pos
			while(end <= length(text) && is_path_character(text2ascii(text, end)))
				end++
			var/path_text = copytext(text, pos, end)
			if(!ispath(text2path(path_text)))
				TEST_FAIL("[map_file] places [path_text], which does not exist")
			checked++
			pos = findtext(text, "/obj/vehicle/", end)
	TEST_ASSERT(checked, "No map placed any vehicle, the scan is not reading the maps")

/datum/unit_test/map_vehicle_types/proc/is_path_character(code)
	return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || code == 95 || code == 47

/datum/unit_test/map_vehicle_types/proc/find_map_files(directory)
	. = list()
	for(var/entry in flist(directory))
		if(copytext(entry, length(entry)) == "/")
			. += find_map_files("[directory][entry]")
		else if(copytext(entry, length(entry) - 3) == ".dmm")
			. += "[directory][entry]"

/datum/unit_test/modular_vehicle_spare_parts/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/obj/item/vehicle_part/seat/seat_item = allocate(/obj/item/vehicle_part/seat)
	var/obj/item/vehicle_part/trunk/trunk_item = allocate(/obj/item/vehicle_part/trunk)
	TEST_ASSERT(istype(seat_item.part, /datum/vehicle_part/seat), "A spare seat item holds no seat")
	TEST_ASSERT(istype(trunk_item.part, /datum/vehicle_part/cargo), "A spare trunk item holds no trunk")
	TEST_ASSERT(!car.get_cargo_part(), "The test vehicle already has a trunk")

	var/datum/vehicle_part/cargo/trunk = trunk_item.part
	trunk_item.part = null
	TEST_ASSERT(car.fit_part(trunk), "A spare trunk did not fit onto the vehicle")
	TEST_ASSERT_EQUAL(car.get_cargo_part(), trunk, "The vehicle does not use the fitted trunk")
	TEST_ASSERT(trunk.holder, "The fitted trunk has no storage")

	var/seats_before = car.max_occupants
	var/datum/vehicle_part/seat/seat = seat_item.part
	seat_item.part = null
	TEST_ASSERT(car.fit_part(seat), "A spare seat did not fit onto the vehicle")
	TEST_ASSERT_EQUAL(car.max_occupants, seats_before + 1, "The fitted seat did not add a place to sit")

/// Scavenged car wrecks turn into wrecks that the rebuild recipes accept, and nothing else rebuilds them
/datum/unit_test/modular_vehicle_derelict/Run()
	var/turf/here = run_loc_bottom_left
	var/mob/living/carbon/human/crafter = allocate(/mob/living/carbon/human)
	var/datum/component/personal_crafting/crafting = crafter.GetComponent(/datum/component/personal_crafting)
	var/list/rebuilds = list(
		/obj/structure/wreck/car/truck = /datum/crafting_recipe/carbase/rebuild/pickup,
		/obj/structure/wreck/car/jeep = /datum/crafting_recipe/carbase/rebuild/jeep,
		/obj/structure/wreck/car/highwayman = /datum/crafting_recipe/carbase/rebuild/highwayman,
		/obj/structure/wreck/car/corvega = /datum/crafting_recipe/carbase/rebuild/corvega,
		/obj/structure/wreck/car/buggy = /datum/crafting_recipe/carbase/rebuild/buggy)
	var/list/vehicle_wrecks = list(
		/obj/vehicle/sealed/modular/car/pickup = /obj/structure/vehicle_wreck/pickup,
		/obj/vehicle/sealed/modular/car/jeep = /obj/structure/vehicle_wreck/jeep,
		/obj/vehicle/sealed/modular/car/highwayman = /obj/structure/vehicle_wreck/highwayman,
		/obj/vehicle/sealed/modular/car/corvega = /obj/structure/vehicle_wreck/corvega,
		/obj/vehicle/sealed/modular/buggy = /obj/structure/vehicle_wreck/buggy)
	for(var/vehicle_type in vehicle_wrecks)
		var/obj/vehicle/sealed/modular/sample = vehicle_type
		TEST_ASSERT_EQUAL(initial(sample.wreck_type), vehicle_wrecks[vehicle_type], "[vehicle_type] leaves the wrong wreck behind")

	for(var/scenery_type in rebuilds)
		var/recipe_type = rebuilds[scenery_type]
		var/datum/crafting_recipe/recipe = new recipe_type
		var/obj/structure/wreck/car/scenery = allocate(scenery_type)
		TEST_ASSERT(ispath(scenery.derelict_type, /obj/structure/vehicle_wreck), "[scenery_type] cannot be cut open")
		var/obj/structure/vehicle_wreck/derelict = scenery.open_up()
		TEST_ASSERT(QDELETED(scenery), "[scenery_type] was left standing after being cut open")
		TEST_ASSERT_EQUAL(derelict.type, recipe.reqs[1], "[scenery_type] left the wrong wreck")
		TEST_ASSERT(!crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "[recipe.name] needs nothing but the wreck")

		allocate(/obj/item/mecha_parts/part/car_autoshaft, here)
		allocate(/obj/item/mecha_parts/part/car_engine, here)
		for(var/i in 1 to 4)
			allocate(/obj/item/mecha_parts/part/car_tire, here)
		allocate(/obj/item/assembly/igniter, here)
		allocate(/obj/item/stock_parts/cell, here)
		allocate(/obj/item/light/bulb, here)
		allocate(/obj/item/stack/cable_coil, here, 10)
		allocate(/obj/item/stack/sheet/leather, here, 5)
		allocate(/obj/item/stack/sheet/glass, here, 6)
		allocate(/obj/item/stack/sheet/metal, here, 5)
		allocate(/obj/item/stack/rods, here, 5)
		TEST_ASSERT(crafting.check_contents(crafter, recipe, crafting.get_surroundings(crafter)), "[recipe.name] did not accept a wreck and the parts")
		var/obj/vehicle/sealed/modular/result = crafting.spawn_crafted(crafter, recipe, here)
		TEST_ASSERT(istype(result, recipe.result), "[recipe.name] made the wrong thing")
		TEST_ASSERT(QDELETED(derelict), "[recipe.name] kept the wreck")
		qdel(result)

	var/obj/structure/wreck/car/bike/bike = allocate(/obj/structure/wreck/car/bike)
	TEST_ASSERT(!bike.derelict_type, "A motorcycle wreck can be turned into a car")

/// A cabin with two doors and a window, declared open to the elements until its doors are shut
/obj/vehicle/sealed/modular/unit_test/cabin
	enclosed = FALSE
	extra_parts = list(
		list(/datum/vehicle_part/door, 0, 0),
		list(/datum/vehicle_part/door, 1, 0),
		list(/datum/vehicle_part/window, 0, 0),
	)

/datum/unit_test/modular_vehicle_cabin/Run()
	var/obj/vehicle/sealed/modular/unit_test/plain = allocate(/obj/vehicle/sealed/modular/unit_test)
	TEST_ASSERT(plain.enclosed, "A vehicle without a cabin lost its declared enclosure")
	var/obj/vehicle/sealed/modular/unit_test/cabin/car = allocate(/obj/vehicle/sealed/modular/unit_test/cabin)
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/outsider = allocate(/mob/living/carbon/human)
	var/datum/vehicle_part/door/door = car.get_part_at(0, 0, VPART_SLOT_DOOR)
	var/datum/vehicle_part/window/window = car.get_part_at(0, 0, VPART_SLOT_WINDOW)
	TEST_ASSERT(door && window, "The cabin was not given its doors and window")
	TEST_ASSERT(car.enclosed, "A cabin with its doors shut and its windows whole is not enclosed")

	TEST_ASSERT(car.toggle_doors(), "Toggling shut doors did not open them")
	TEST_ASSERT(!car.enclosed, "A cabin with open doors is still enclosed")
	TEST_ASSERT(!car.toggle_locks(), "Open doors could be locked")
	TEST_ASSERT(!car.toggle_doors(), "Toggling open doors did not shut them")
	TEST_ASSERT(car.enclosed, "Shutting the doors did not seal the cabin")

	TEST_ASSERT(car.toggle_locks() && car.is_locked(), "Shut doors could not be locked")
	TEST_ASSERT(car.get_enter_blocker(outsider, outsider), "Somebody could board through locked doors")
	TEST_ASSERT(!car.toggle_doors() && !door.open, "Locked doors could be opened")
	window.take_damage(window.max_integrity)
	TEST_ASSERT(!car.enclosed, "A smashed window left the cabin sealed")
	TEST_ASSERT(!car.get_enter_blocker(outsider, outsider), "A smashed window did not let somebody reach in")
	window.repair(window.max_integrity)
	TEST_ASSERT(car.enclosed && car.get_enter_blocker(outsider, outsider), "A repaired window did not restore the cabin")

	TEST_ASSERT(car.toggle_locks() == FALSE && !car.is_locked(), "Locked doors could not be unlocked")
	TEST_ASSERT(car.mob_enter(rider, TRUE), "The rider could not climb into an unlocked cabin")
	TEST_ASSERT(door.open && !car.enclosed, "Climbing in did not open a door")
	car.close_doors_for_travel()
	TEST_ASSERT(!door.open && car.enclosed, "Driving off did not shut the doors")

	car.toggle_locks()
	TEST_ASSERT(!car.mob_try_extract(rider, outsider) && car.is_occupant(rider), "Somebody was dragged out through locked doors")
	car.container_resist(rider)
	TEST_ASSERT(!car.is_occupant(rider), "Locked doors kept somebody inside")
	TEST_ASSERT(!car.is_locked() && car.has_open_entry(), "Getting out did not unlock and open a door")

	car.close_doors_for_travel()
	door.take_damage(door.max_integrity)
	TEST_ASSERT(door.is_open() && !car.enclosed, "A smashed door did not hang open")
	TEST_ASSERT(!door.set_open(FALSE), "A smashed door was shut")
	TEST_ASSERT(!car.is_locked(), "A smashed door counts as locked")

	var/obj/item/vehicle_part/door/door_item = allocate(/obj/item/vehicle_part/door)
	var/obj/item/vehicle_part/window/window_item = allocate(/obj/item/vehicle_part/window)
	var/datum/vehicle_part/spare_door = door_item.part
	var/datum/vehicle_part/spare_window = window_item.part
	door_item.part = null
	window_item.part = null
	TEST_ASSERT(plain.fit_part(spare_door) && plain.fit_part(spare_window), "Spare doors and windows did not fit")
	TEST_ASSERT(plain.get_part_at(spare_door.x_offset, spare_door.y_offset, VPART_SLOT_SEAT), "A spare door was fitted somewhere nobody sits")
	TEST_ASSERT(plain.enclosed, "Fitting a door left the cabin unsealed")

	var/obj/vehicle/sealed/modular/car/highwayman/real = allocate(/obj/vehicle/sealed/modular/car/highwayman)
	TEST_ASSERT(real.get_part_at(0, 1, VPART_SLOT_DOOR) && real.get_part_at(1, 1, VPART_SLOT_WINDOW), "The highwayman has no cabin")
	TEST_ASSERT(real.enclosed, "The highwayman is not sealed with its doors shut")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/doors in real.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "The driver of a car with doors cannot work them")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/doors in car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "A cabin vehicle was not given door controls")
