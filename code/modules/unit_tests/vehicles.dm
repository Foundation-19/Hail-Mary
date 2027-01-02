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
	TEST_ASSERT_EQUAL(length(car.parts), 15, "Starting parts were not all installed")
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
	tank.drain()
	TEST_ASSERT(!car.start_engine(), "Engine started with an empty tank")

	TEST_ASSERT_EQUAL(car.add_fuel(/datum/reagent/fuel, 1000), tank.capacity, "Tank did not cap at its capacity")
	TEST_ASSERT(car.start_engine(), "Engine did not start with fuel")
	TEST_ASSERT(car.get_drive_blocker(), "A vehicle sitting in Park could be driven")
	car.set_gear(VGEAR_DRIVE)
	TEST_ASSERT(!car.get_drive_blocker(), "A running vehicle was blocked from driving: [car.get_drive_blocker()]")

	var/fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	car.burn_fuel(0, TRUE)
	TEST_ASSERT(car.get_fuel_amount(/datum/reagent/fuel) < fuel_before, "Moving did not burn fuel")

	tank.drain()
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

/// The driver's buttons are filed into drawers by kind, the rest stand on the bar in order, and they light up and read out
/datum/unit_test/modular_vehicle_control_drawers/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.mob_enter(passenger, TRUE), "The crew could not board")

	var/list/held = car.occupant_actions[driver]
	var/list/drawers = car.occupant_drawers[driver]
	var/list/kinds = list()
	for(var/path in held)
		var/datum/action/vehicle/control = held[path]
		if(control.drawer_type)
			kinds[control.drawer_type] += 1
	for(var/drawer_type in kinds)
		var/datum/action/drawer/vehicle/drawer = drawers?[drawer_type]
		if(kinds[drawer_type] < 2)
			TEST_ASSERT(!drawer, "A drawer [drawer_type] was made for a single button")
			continue
		TEST_ASSERT(drawer && drawer.owner == driver, "No drawer [drawer_type] was given for [kinds[drawer_type]] buttons")
		TEST_ASSERT_EQUAL(length(drawer.members), kinds[drawer_type], "The drawer [drawer_type] does not hold every button of its kind")
		var/last_order = -INFINITY
		for(var/datum/action/vehicle/member as anything in drawer.members)
			TEST_ASSERT(member.is_filed(), "[member] in [drawer_type] still stands on the bar")
			TEST_ASSERT(member.control_order >= last_order, "The drawer [drawer_type] is out of order at [member]")
			last_order = member.control_order

	var/datum/action/drawer/vehicle/drive/drive = drawers?[/datum/action/drawer/vehicle/drive]
	TEST_ASSERT(drive, "A geared vehicle's driver has no driving drawer")
	TEST_ASSERT(!drive.is_filed(), "The driving drawer was filed")
	var/list/passenger_drawers = LAZYACCESS(car.occupant_drawers, passenger)
	TEST_ASSERT(!passenger_drawers?[/datum/action/drawer/vehicle/drive], "A passenger was given the driving drawer")

	var/last_order = -INFINITY
	for(var/datum/action/action as anything in driver.actions)
		if(action.is_filed() || !(istype(action, /datum/action/vehicle) || istype(action, /datum/action/drawer/vehicle)))
			continue
		var/order = car.get_control_order(action)
		TEST_ASSERT(order >= last_order, "[action] stands on the bar out of order")
		last_order = order

	// The layout of an open drawer runs down from it, or up when it sits too low on the screen
	var/datum/action/first = drive.members[1]
	drive.button.screen_loc = "WEST+2:6,NORTH+0:-6"
	drive.open = TRUE
	drive.lay_out_members(15)
	TEST_ASSERT_EQUAL(first.button.screen_loc, "WEST+2:6,NORTH-2:24", "An open drawer at the top did not lay its first button out below it")
	TEST_ASSERT(!drive.opens_upward, "A drawer at the top of the screen opened upward")
	drive.button.screen_loc = "WEST+2:6,SOUTH+0:4"
	drive.lay_out_members(15)
	TEST_ASSERT_EQUAL(first.button.screen_loc, "WEST+2:6,SOUTH+1:6", "A drawer at the bottom of the screen did not open upward")
	TEST_ASSERT(drive.opens_upward, "A drawer at the bottom did not note it opened upward")
	drive.open = FALSE
	drive.lay_out_members(15)
	TEST_ASSERT(isnull(first.button.screen_loc), "A shut drawer left its buttons on the screen")

	// Buttons light up with what they switch, and the drawer reads out the gear
	var/datum/action/vehicle/sealed/modular/toggle_engine/engine_button = held[/datum/action/vehicle/sealed/modular/toggle_engine]
	car.refresh_controls()
	TEST_ASSERT_EQUAL(engine_button.button.button_icon_state, "engine", "The engine button was lit with the engine off")
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.start_engine(), "The engine did not start")
	car.refresh_controls()
	TEST_ASSERT_EQUAL(engine_button.button.button_icon_state, "engine_on", "The engine button did not light up with the engine running")
	TEST_ASSERT(findtext(drive.button.maptext, ">[car.get_gear_label()]<"), "The driving drawer does not read out the gear")

	// Losing a control takes its button out of the drawer, and a drawer left with one button is done away with
	var/list/doomed = drive.members.Copy()
	var/datum/action/vehicle/survivor = doomed[length(doomed)]
	doomed -= survivor
	for(var/datum/action/vehicle/member as anything in doomed)
		car.remove_action_type_from_mob(member.type, driver)
	TEST_ASSERT(QDELETED(drive), "A drawer left with one button was kept")
	TEST_ASSERT(!survivor.is_filed(), "The last button of a dissolved drawer was left filed away")

	car.mob_exit(driver, TRUE)
	TEST_ASSERT(!LAZYACCESS(car.occupant_drawers, driver), "The drawers of a driver who left were kept")
	for(var/datum/action/action as anything in driver.actions)
		TEST_ASSERT(!istype(action, /datum/action/vehicle) && !istype(action, /datum/action/drawer), "[action] was left with a driver who got out")

/// A press and release on a button with the mouse moved a few pixels is a click, while a real drag moves it
/datum/unit_test/action_button_click_drop/Run()
	var/obj/screen/movable/action_button/button = new
	button.drag_origin = "5:10,7:12"
	TEST_ASSERT(button.is_click_drop(button, null), "Letting go over the button itself was not a click")
	TEST_ASSERT(button.is_click_drop(null, "screen-loc=5:14,7:6"), "A shaky click was taken for a drag")
	TEST_ASSERT(button.is_click_drop(null, "screen-loc=mapwindow.map:5:12,7:12"), "A screen-loc with the map in front was not read")
	TEST_ASSERT(!button.is_click_drop(null, "screen-loc=6:20,7:12"), "A drag across a tile was taken for a click")
	button.drag_origin = null
	TEST_ASSERT(!button.is_click_drop(null, "screen-loc=5:10,7:12"), "A drop with no press seen was taken for a click")
	qdel(button)

	TEST_ASSERT_EQUAL(offset_screen_axis("NORTH+0:-6", -34), "NORTH-2:24", "A drop of a button and a bit below the top was misplaced")
	TEST_ASSERT_EQUAL(offset_screen_axis("7:12", 34), "8:14", "A plain screen axis was misplaced")
	TEST_ASSERT_EQUAL(offset_screen_axis("WEST+3", 0), "WEST+3:0", "An axis with no pixel offset was misread")
	TEST_ASSERT_EQUAL(screen_axis_height("NORTH+0:-6", 15), 442, "The height of a button at the top was misread")
	TEST_ASSERT_EQUAL(screen_axis_height("SOUTH+1:6", 15), 38, "The height of a button at the bottom was misread")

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
	tank.drain()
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
	tank.drain()
	TEST_ASSERT(car.try_refuel(beaker, user), "A container of fuel did not refuel the vehicle")
	TEST_ASSERT(tank.fuel_amount > 0, "The poured fuel did not reach the tank")

/// Siphoning takes a while, so it sits with the other tests that wait
/datum/unit_test/modular_vehicle_siphon/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/item/reagent_containers/glass/beaker/beaker = allocate(/obj/item/reagent_containers/glass/beaker)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	tank.drain()
	TEST_ASSERT(!car.siphon_fuel(beaker, user), "An empty tank claimed to be siphoned")
	car.add_fuel(/datum/reagent/fuel, 100)

	TEST_ASSERT(car.start_engine(), "The engine would not start")
	TEST_ASSERT(car.siphon_fuel(beaker, user) && beaker.reagents.total_volume <= 0, "Fuel was siphoned out of a running engine")
	car.stop_engine()

	beaker.reagents.add_reagent(/datum/reagent/water, beaker.reagents.maximum_volume)
	TEST_ASSERT(car.siphon_fuel(beaker, user) && tank.fuel_amount == 100, "A full container still took fuel")
	beaker.reagents.clear_reagents()

	TEST_ASSERT(car.siphon_fuel(beaker, user), "A container was not dealt with when siphoning")
	var/expected = min(100, beaker.reagents.maximum_volume)
	TEST_ASSERT(abs(beaker.reagents.get_reagent_amount(/datum/reagent/fuel) - expected) < 0.01, "The siphon did not move the fuel into the container")
	TEST_ASSERT_EQUAL(tank.fuel_amount, 100 - expected, "The tank kept fuel that was siphoned out")
	tank.drain()
	TEST_ASSERT(!car.siphon_fuel(beaker, user), "A drained tank was siphoned again")

/datum/unit_test/modular_vehicle_fuel_types/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/obj/item/reagent_containers/glass/beaker/beaker = allocate(/obj/item/reagent_containers/glass/beaker)

	tank.drain()
	car.add_fuel(/datum/reagent/fuel, 100)
	var/gas_delay = car.movedelay
	TEST_ASSERT_EQUAL(engine.active_fuel, /datum/reagent/fuel, "The engine did not pick the best fuel it had")

	tank.drain()
	TEST_ASSERT_EQUAL(car.add_fuel(/datum/reagent/consumable/ethanol, 100), 100, "Ethanol did not fit in the tank")
	TEST_ASSERT(car.movedelay > gas_delay, "A thinner fuel did not slow the vehicle")
	TEST_ASSERT(car.start_engine(), "The engine would not start on ethanol")

	TEST_ASSERT_EQUAL(car.add_fuel(/datum/reagent/fuel, 50), 50, "The tank did not take a second fuel")
	TEST_ASSERT_EQUAL(tank.fuel_amount, 150, "A mixed tank miscounted its contents")
	TEST_ASSERT_EQUAL(car.add_fuel(/datum/reagent/fuel, 1000), tank.capacity - 150, "A mixed tank went past its capacity")
	TEST_ASSERT_EQUAL(engine.active_fuel, /datum/reagent/fuel, "The engine did not move to the better fuel once it was added")

	// Fuel the engine can't burn, or vehicles don't know, is refused
	TEST_ASSERT(!car.add_fuel(/datum/reagent/water, 10), "A reagent that isn't a fuel went into the tank")
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	beaker.reagents.add_reagent(/datum/reagent/oil, 30)
	TEST_ASSERT(!car.try_refuel(beaker, user), "A petrol engine accepted oil")
	TEST_ASSERT(abs(beaker.reagents.get_reagent_amount(/datum/reagent/oil) - 30) < 0.01, "Refusing oil still took it")

	// A fuel running dry mid-burn is made up from the next one
	tank.drain()
	car.add_fuel(/datum/reagent/fuel, 0.05)
	car.add_fuel(/datum/reagent/consumable/ethanol, 100)
	TEST_ASSERT(car.burn_fuel(0, TRUE), "The engine stalled with fuel still in the tank")
	TEST_ASSERT_EQUAL(car.get_fuel_amount(/datum/reagent/fuel), 0, "The preferred fuel was not burned first")
	TEST_ASSERT(car.get_fuel_amount(/datum/reagent/consumable/ethanol) < 100, "The shortfall was not taken from the next fuel")

	// An engine that likes oil burns it, and stalls only once every fuel is gone
	engine.fuel_types = list(/datum/reagent/oil, /datum/reagent/fuel)
	tank.drain()
	car.add_fuel(/datum/reagent/oil, 20)
	car.add_fuel(/datum/reagent/fuel, 20)
	car.burn_fuel(0, TRUE)
	TEST_ASSERT(car.get_fuel_amount(/datum/reagent/oil) < 20, "A diesel engine did not burn oil first")
	TEST_ASSERT_EQUAL(car.get_fuel_amount(/datum/reagent/fuel), 20, "A diesel engine burned petrol while it still had oil")
	tank.drain()
	TEST_ASSERT(!car.burn_fuel(0, TRUE), "An engine with no fuel kept running")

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
		TEST_ASSERT_EQUAL(buggy.max_occupants, 2, "[buggy_type] has the wrong number of seats")
		TEST_ASSERT_EQUAL(buggy.max_drivers, 1, "[buggy_type] does not have exactly one driver seat")
		TEST_ASSERT_EQUAL(!!buggy.get_cargo_part(), !(stripped || armed), "[buggy_type] has the wrong trunk setup")
		TEST_ASSERT_EQUAL(length(buggy.get_parts_by_slot(VPART_SLOT_HARDPOINT)), armed ? 1 : 0, "[buggy_type] has the wrong number of weapons")
		TEST_ASSERT(buggy.movedelay >= 0.8 && buggy.movedelay <= 1.5, "[buggy_type] move delay [buggy.movedelay] is outside the old buggy range")
		TEST_ASSERT(buggy.start_engine(), "[buggy_type] could not start")
		buggy.set_gear(VGEAR_DRIVE)
		TEST_ASSERT(!buggy.get_drive_blocker(), "[buggy_type] cannot be driven: [buggy.get_drive_blocker()]")

/// Every repair is its own job with its own tool, and the mechanical ones use up spares
/datum/unit_test/modular_vehicle_repair/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human, get_turf(car))
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	TEST_ASSERT(!car.find_job("repair:[REF(engine)]") && !car.find_job("weld:[REF(tank)]") && !car.find_job("hull"), "An undamaged vehicle had something to repair")

	engine.take_damage(engine.max_integrity * 0.8)
	tank.take_damage(tank.max_integrity * 0.2)
	TEST_ASSERT(!car.find_job("weld:[REF(engine)]"), "An engine was offered to the welder")
	var/list/weld = car.find_job("weld:[REF(tank)]")
	TEST_ASSERT(weld && weld["tool"] == TOOL_WELDER, "A dented fuel tank did not want welding")
	var/tank_before = tank.integrity
	TEST_ASSERT(car.complete_job(weld, mechanic), "Welding the tank did nothing")
	TEST_ASSERT(tank.integrity > tank_before, "The tank was not welded")

	var/list/repair = car.find_job("repair:[REF(engine)]")
	TEST_ASSERT(repair && repair["tool"] == TOOL_WRENCH, "A battered engine did not want a wrench")
	TEST_ASSERT(repair["bonnet"] && repair["engine_off"], "Engine work did not need the bonnet up and the engine off")
	TEST_ASSERT_EQUAL(car.job_blocker(repair, mechanic), "Open the bonnet first.", "Engine work went ahead with the bonnet shut")
	TEST_ASSERT(!car.complete_job(repair, mechanic), "An engine was repaired without any spares")
	var/obj/item/stack/crafting/metalparts/spares = allocate(/obj/item/stack/crafting/metalparts, mechanic.loc, 3)
	var/engine_before = engine.integrity
	TEST_ASSERT(car.complete_job(repair, mechanic), "An engine repair with spares to hand did nothing")
	TEST_ASSERT_EQUAL(engine.integrity, min(engine.max_integrity, engine_before + VEHICLE_MECH_REPAIR), "The engine repair put back the wrong amount")
	TEST_ASSERT_EQUAL(spares.get_amount(), 1, "The engine repair did not use up its metal parts")

	car.obj_integrity = car.max_integrity - 30
	var/list/hull = car.find_job("hull")
	TEST_ASSERT(hull && car.complete_job(hull, mechanic), "The hull was not welded")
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
	TEST_ASSERT(car.engine_on && car.gear == VGEAR_PARK, "The engine did not keep idling in Park once the driver left")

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
	var/obj/item/stack/rods/carried = allocate(/obj/item/stack/rods)
	TEST_ASSERT(gunner.put_in_hands(carried), "The gunner could not hold anything")
	TEST_ASSERT(!buggy.gunner_click(gunner, carried, ""), "Clicking something the gunner carries was taken as a shot")
	TEST_ASSERT(!buggy.gunner_click(gunner, driver, ""), "Clicking somebody else inside was taken as a shot")

	weapon.ammo = 0
	var/obj/item/ammo_casing/shotgun/shell = allocate(/obj/item/ammo_casing/shotgun)
	TEST_ASSERT(buggy.try_load_hardpoint(shell, gunner), "A matching shell was not accepted")
	TEST_ASSERT_EQUAL(weapon.ammo, weapon.rounds_per_casing, "The shell loaded the wrong number of rounds")
	var/obj/item/stack/rods/junk = allocate(/obj/item/stack/rods)
	TEST_ASSERT(!buggy.try_load_hardpoint(junk, gunner), "Junk was loaded into the weapon")

/// A car with a gunner's seat at the back, two guns and a rocket pod
/obj/vehicle/sealed/modular/unit_test/gunship
	extra_parts = list(
		list(/datum/vehicle_part/seat/gunner, 1, 1),
		list(/datum/vehicle_part/hardpoint/lmg, 0, 0),
		list(/datum/vehicle_part/hardpoint/scattershot, 0, 1),
		list(/datum/vehicle_part/hardpoint/rocket_pod, 1, 1),
	)

/// A gunner fires the guns together until they pick one weapon on its own, ordnance only fires once picked, and the
/// buttons, the hot-barrel warning, the sight and clearing a jam by hand all answer to the gunner's seat
/datum/unit_test/modular_vehicle_weapon_select/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 3, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/gunship/car = allocate(/obj/vehicle/sealed/modular/unit_test/gunship, here)
	car.setDir(NORTH)
	car.remove_part(car.get_part_at(1, 0, VPART_SLOT_SEAT), TRUE)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not board")
	TEST_ASSERT(car.mob_enter(gunner, TRUE), "The gunner could not board")
	TEST_ASSERT(car.occupants[gunner] & VEHICLE_CONTROL_EQUIPMENT, "The gunner was not given the guns")
	for(var/action_type in list(/datum/action/vehicle/sealed/modular/weapon_select, /datum/action/vehicle/sealed/modular/zoom, /datum/action/vehicle/sealed/modular/clear_jam))
		TEST_ASSERT(locate(action_type) in gunner.actions, "The gunner was not given [action_type]")
	TEST_ASSERT(!(locate(/datum/action/vehicle/sealed/modular/weapon_select) in driver.actions), "The driver was given the gunner's weapon select")

	var/datum/vehicle_part/hardpoint/lmg/lmg = locate() in car.parts
	var/datum/vehicle_part/hardpoint/scattershot/scatter = locate() in car.parts
	var/datum/vehicle_part/hardpoint/rocket_pod/pod = locate() in car.parts
	TEST_ASSERT(lmg && scatter && pod, "The weapons were not all fitted")
	var/list/picked = car.get_selected_weapons(gunner)
	TEST_ASSERT(length(picked) == 2 && (lmg in picked) && (scatter in picked), "The guns were not fired together by default")
	TEST_ASSERT(!(pod in picked), "The rocket pod fired with the guns without being picked")

	// The guns together, then each weapon on its own, then back round
	TEST_ASSERT(car.cycle_weapon_select(gunner), "Weapon select did not move on")
	picked = car.get_selected_weapons(gunner)
	TEST_ASSERT(length(picked) == 1 && picked[1] == lmg, "The machine gun was not picked first")
	car.cycle_weapon_select(gunner)
	picked = car.get_selected_weapons(gunner)
	TEST_ASSERT(length(picked) == 1 && picked[1] == scatter, "The scattershot was not picked second")
	car.cycle_weapon_select(gunner)
	picked = car.get_selected_weapons(gunner)
	TEST_ASSERT(length(picked) == 1 && picked[1] == pod, "The rocket pod was not picked third")
	car.cycle_weapon_select(gunner)
	TEST_ASSERT_EQUAL(length(car.get_selected_weapons(gunner)), 2, "Weapon select did not come back round to the guns together")

	// Only what is picked fires
	var/turf/far = locate(here.x, here.y + 5, here.z)
	var/pod_before = pod.ammo
	var/lmg_before = lmg.ammo
	TEST_ASSERT(car.gunner_click(gunner, far, ""), "The guns did not fire together")
	TEST_ASSERT_EQUAL(pod.ammo, pod_before, "The rocket pod fired with the guns")
	TEST_ASSERT_EQUAL(lmg.ammo, lmg_before - 1, "The machine gun did not fire with the group")
	LAZYSET(car.weapon_choice, gunner, pod)
	lmg.next_fire_time = 0
	TEST_ASSERT(car.gunner_click(gunner, far, ""), "The picked rocket pod did not fire")
	TEST_ASSERT_EQUAL(pod.ammo, pod_before - 1, "The picked rocket pod did not use a rocket")
	TEST_ASSERT_EQUAL(lmg.ammo, lmg_before - 1, "The machine gun fired while the rocket pod was picked")

	// Taking the picked weapon off drops the pick
	TEST_ASSERT(car.remove_part(pod, TRUE), "The rocket pod could not come off")
	TEST_ASSERT(!LAZYACCESS(car.weapon_choice, gunner), "The pick still pointed at a weapon that was taken off")
	TEST_ASSERT_EQUAL(length(car.get_selected_weapons(gunner)), 2, "The guns were not picked again once the rocket pod came off")

	// The button reads the jam, then the wait, then the rounds left in the gun that will run dry first
	var/list/guns = list(lmg, scatter)
	lmg.next_fire_time = 0
	scatter.next_fire_time = 0
	lmg.ammo = 42
	scatter.ammo = 7
	TEST_ASSERT_EQUAL(car.get_weapons_readout(guns), "7", "The readout did not show the rounds left in the emptiest gun")
	TEST_ASSERT_EQUAL(car.get_weapons_readout_colour(guns), VEHICLE_READOUT_NORMAL, "A cool, loaded gun did not read normal")
	lmg.next_fire_time = world.time + 30
	TEST_ASSERT_EQUAL(car.get_weapons_readout(guns), "3s", "The readout did not count down the wait")
	lmg.heat = 0.8
	TEST_ASSERT_EQUAL(car.get_weapons_readout_colour(guns), VEHICLE_READOUT_WARN, "A hot barrel did not read amber")
	lmg.heat = 1
	lmg.jammed = TRUE
	TEST_ASSERT_EQUAL(car.get_weapons_readout(guns), "JAM", "A jammed gun did not read JAM")
	TEST_ASSERT_EQUAL(car.get_weapons_readout_colour(guns), VEHICLE_READOUT_BAD, "A jammed gun did not read red")
	lmg.jammed = FALSE
	lmg.heat = 0
	scatter.ammo = 0
	TEST_ASSERT_EQUAL(car.get_weapons_readout_colour(guns), VEHICLE_READOUT_BAD, "An empty gun did not read red")
	scatter.ammo = 7

	// The hot-barrel warning comes once, and again only after the barrel has cooled
	lmg.next_fire_time = 0
	lmg.heat = VEHICLE_GUN_WARN_HEAT
	TEST_ASSERT(lmg.fire(gunner, far, null), "The machine gun did not fire")
	TEST_ASSERT(lmg.heat_warned, "A gun running hot gave no warning")
	TEST_ASSERT(!lmg.is_jammed(), "A single shot past the warning jammed the gun")
	lmg.heat = 0.1
	lmg.get_heat()
	TEST_ASSERT(!lmg.heat_warned, "The warning was not reset once the barrel cooled")

	// Clearing a jam by hand needs an open seat
	lmg.heat = 1
	lmg.jammed = TRUE
	car.enclosed = TRUE
	TEST_ASSERT(!car.can_reach_guns(gunner), "A gunner reached the guns from a sealed seat")
	TEST_ASSERT(!car.clear_jams_from_seat(gunner), "A gunner cleared a jam from a sealed seat")
	TEST_ASSERT(lmg.is_jammed(), "The jam was cleared from a sealed seat")
	car.enclosed = FALSE
	TEST_ASSERT(car.can_reach_guns(gunner), "A gunner in an open seat could not reach the guns")
	TEST_ASSERT(!car.can_reach_guns(driver), "The driver could reach the guns")
	lmg.clear_jam()

	// A gunner's sight doesn't hold the vehicle up, the driver zooming out does
	TEST_ASSERT_EQUAL(car.get_zoom_view(gunner), VEHICLE_SIGHT_VIEW, "A gunner without long-range optics saw as far as a pilot")
	TEST_ASSERT_EQUAL(car.get_zoom_view(driver), VEHICLE_ZOOM_VIEW, "The driver did not zoom out all the way")
	car.set_zoom(gunner, TRUE)
	TEST_ASSERT(car.is_zoomed(gunner), "The gunner's sight did not zoom")
	TEST_ASSERT(!car.zoomed, "A gunner's sight held the vehicle still")
	car.set_zoom(driver, TRUE)
	TEST_ASSERT(car.zoomed, "The driver zooming out did not hold the vehicle still")
	car.set_zoom(gunner, FALSE)
	TEST_ASSERT(car.zoomed, "The gunner looking up let the zoomed-out driver drive")
	car.set_zoom(driver, FALSE)
	TEST_ASSERT(!car.zoomed, "The vehicle was still held after the driver looked up")
	car.set_zoom(gunner, TRUE)
	LAZYSET(car.weapon_choice, gunner, lmg)
	car.mob_exit(gunner, TRUE)
	TEST_ASSERT(!car.is_zoomed(gunner), "Leaving the vehicle did not cancel the gunner's sight")
	TEST_ASSERT(!LAZYACCESS(car.weapon_choice, gunner), "Leaving the vehicle did not forget the gunner's pick")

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
		/obj/vehicle/sealed/modular/car/corvega = list(4, 0.75),
		/obj/vehicle/sealed/modular/car/corvega/police = list(4, 0.75),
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
		vehicle.set_gear(VGEAR_DRIVE)
		TEST_ASSERT(!vehicle.get_drive_blocker(), "[vehicle_type] cannot be driven: [vehicle.get_drive_blocker()]")
		TEST_ASSERT(vehicle.movedelay >= VEHICLE_MIN_MOVEDELAY && vehicle.movedelay <= 4.5, "[vehicle_type] move delay [vehicle.movedelay] is out of range")
		if(ispath(vehicle_type, /obj/vehicle/sealed/modular/vertibird))
			TEST_ASSERT_EQUAL(vehicle.wheel_count, 0, "[vehicle_type] has wheels")
		else
			TEST_ASSERT(vehicle.functional_wheels >= 4, "[vehicle_type] has fewer than 4 wheels")
		if(stripped)
			TEST_ASSERT_EQUAL(vehicle.max_occupants, 2, "[vehicle_type] does not keep the driver's and the passenger's seats")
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
	TEST_ASSERT(empty_bird.mob_enter(layman, TRUE), "A passenger could not take the copilot's seat of a stripped vertibird")
	TEST_ASSERT(!empty_bird.is_driver(layman), "Someone with no pilot training took the pilot's seat of a stripped vertibird")
	var/mob/living/carbon/human/stowaway = allocate(/mob/living/carbon/human)
	TEST_ASSERT(!empty_bird.mob_enter(stowaway, TRUE), "A third person boarded a stripped vertibird that only has two seats")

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
	// The screen is opaque and spreads on timers, so left alone it drifts into the tests that run after this one
	for(var/obj/effect/particle_effect/smoke/cloud in range(7, bird))
		qdel(cloud)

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

	bird.obj_integrity = bird.max_integrity * 0.5
	var/datum/vehicle_part/old_engine = bird.get_parts_by_slot(VPART_SLOT_ENGINE)[1]
	old_engine.take_damage(old_engine.max_integrity * 0.4)
	var/engine_ratio = old_engine.get_integrity_ratio()
	var/datum/vehicle_part/fuel_tank/old_tank = bird.get_parts_by_slot(VPART_SLOT_FUEL_TANK)[1]
	old_tank.drain()
	old_tank.add_fuel(/datum/reagent/fuel, 123, TRUE)
	var/tank_fuel = old_tank.fuel_amount

	var/obj/vehicle/sealed/modular/vertibird/ncr/combat/result = crafting.spawn_crafted(crafter, recipe, here)
	TEST_ASSERT(istype(result, /obj/vehicle/sealed/modular/vertibird/ncr/combat), "The conversion did not make a combat vertibird")
	TEST_ASSERT(QDELETED(bird), "The conversion kept the old vertibird")
	TEST_ASSERT_EQUAL(round(result.obj_integrity / result.max_integrity, 0.01), 0.5, "The conversion repaired the hull")
	var/datum/vehicle_part/new_engine = result.get_parts_by_slot(VPART_SLOT_ENGINE)[1]
	TEST_ASSERT_EQUAL(round(new_engine.get_integrity_ratio(), 0.01), round(engine_ratio, 0.01), "The conversion repaired the engine")
	var/datum/vehicle_part/fuel_tank/new_tank = result.get_parts_by_slot(VPART_SLOT_FUEL_TANK)[1]
	TEST_ASSERT_EQUAL(new_tank.fuel_amount, tank_fuel, "The conversion lost or refilled the fuel")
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

/// Solid panels all round: doors and no window
/obj/vehicle/sealed/modular/unit_test/panelled
	enclosed = FALSE
	extra_parts = list(list(/datum/vehicle_part/door, 0, 0))

/// The crew's runechat is drawn over their vehicle, each line slid toward the seat it came from and labelled once there is
/// more than one aboard, by the name the listener knows them by. Somebody shut outside hears it muffled, can only put a
/// name to a voice they know, and doesn't see what the crew do.
/datum/unit_test/modular_vehicle_runechat/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/panelled/car = allocate(/obj/vehicle/sealed/modular/unit_test/panelled, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/outsider = allocate(/mob/living/carbon/human, get_step(here, EAST))
	TEST_ASSERT(isnull(outsider.get_runechat_host()), "Somebody standing on the ground had their runechat drawn on something else")
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not get in")
	TEST_ASSERT_EQUAL(driver.get_runechat_host(), car, "A rider's runechat was not drawn on the vehicle")
	TEST_ASSERT(isnull(car.get_runechat_label(driver, outsider)), "A lone rider's lines were labelled")
	TEST_ASSERT(car.mob_enter(passenger, TRUE), "The passenger could not get in")
	TEST_ASSERT_EQUAL(passenger.get_runechat_host(), car, "A second rider's runechat was not drawn on the vehicle")

	// The crew see and hear each other plainly
	TEST_ASSERT(car.runechat_shows_speaker(driver, passenger) && !car.is_runechat_muffled(driver, passenger), "A rider did not see and hear the rest of the crew plainly")
	TEST_ASSERT_EQUAL(car.get_runechat_label(driver, passenger), driver.get_display_name(passenger), "A rider's lines were not labelled with the name the crew know them by")

	// Shut in behind solid panels: muffled, seen by nobody outside, and named only by a voice the listener knows
	car.close_doors_for_travel()
	TEST_ASSERT_EQUAL(get_speech_barrier(driver, outsider), car, "Talk got out of a shut cabin")
	TEST_ASSERT_EQUAL(get_speech_barrier(outsider, driver), car, "Talk got into a shut cabin")
	TEST_ASSERT(isnull(get_speech_barrier(driver, passenger)), "The crew of a shut cabin could not hear each other")
	TEST_ASSERT(car.is_runechat_muffled(driver, outsider), "The crew of a shut cabin were heard plainly outside")
	TEST_ASSERT(!car.runechat_shows_speaker(driver, outsider), "Somebody outside saw into a cabin with no window")
	TEST_ASSERT(isnull(car.get_runechat_label(driver, outsider)), "A rider out of sight was named to somebody who doesn't know their voice")
	outsider.known_voices[REF(driver)] = "Mack"
	TEST_ASSERT_EQUAL(car.get_runechat_label(driver, outsider), "Mack", "A rider out of sight was not named by a voice the listener knows")

	// A door open lets the crew be seen and heard plainly
	car.toggle_doors()
	TEST_ASSERT(isnull(get_speech_barrier(driver, outsider)), "An open door did not let talk out")
	TEST_ASSERT(car.runechat_shows_speaker(driver, outsider) && !car.is_runechat_muffled(driver, outsider), "An open door did not let the crew be seen and heard")
	TEST_ASSERT_EQUAL(car.get_runechat_label(driver, outsider), driver.get_display_name(outsider), "A rider seen through an open door was not named by their face")

	// An open frame has nothing to muffle its riders
	var/obj/vehicle/sealed/modular/unit_test/frame = allocate(/obj/vehicle/sealed/modular/unit_test)
	TEST_ASSERT(!frame.is_runechat_muffled(driver, outsider), "The riders of an open frame were heard muffled")
	TEST_ASSERT(!frame.muffles_speech(), "An open frame kept its riders' talk in")

	// Facing north, the driver's lines rise from the left of the body and the passenger's from the right, over the body
	car.setDir(NORTH)
	car.nose_angle = 0
	car.apply_body_shift(0)
	var/list/left = car.get_runechat_offset(driver)
	var/list/right = car.get_runechat_offset(passenger)
	var/list/standing = outsider.get_runechat_offset(outsider)
	TEST_ASSERT(left[1] < right[1], "The driver's lines did not rise from the driver's side: [left[1]] against [right[1]]")
	TEST_ASSERT(right[1] - left[1] <= VEHICLE_RUNECHAT_SEAT_SHIFT * 2, "The crew's lines were slid off the vehicle")
	TEST_ASSERT_EQUAL(left[2], right[2], "The crew's lines did not start at the same height")
	TEST_ASSERT(left[2] > standing[2], "The crew's lines were drawn inside the body of a long vehicle")
	// Facing east the two seats are one behind the other, so their lines line up
	car.setDir(EAST)
	car.nose_angle = 90
	car.apply_body_shift(0)
	left = car.get_runechat_offset(driver)
	right = car.get_runechat_offset(passenger)
	TEST_ASSERT(abs(left[1] - right[1]) < 1, "Seats one behind the other had their lines side by side: [left[1]] against [right[1]]")

	// A long line is held up long enough to read, within reason
	TEST_ASSERT_EQUAL(get_chat_message_lifespan("Floor it!"), CHAT_MESSAGE_LIFESPAN, "A short line was not held up for the usual time")
	var/long_line = "Raiders on the ridge to the left, swing wide round the wreck and keep your head down till we're past the bridge"
	var/long_life = get_chat_message_lifespan(long_line)
	TEST_ASSERT(long_life > CHAT_MESSAGE_LIFESPAN && long_life <= CHAT_MESSAGE_LIFESPAN_MAX, "A long line was held up for [long_life] deciseconds")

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

	// Through a window, or an open door, you can tell who is inside. Solid panels hide them.
	var/obj/vehicle/sealed/modular/unit_test/cabin/sedan = allocate(/obj/vehicle/sealed/modular/unit_test/cabin)
	var/datum/vehicle_part/window/pane = sedan.get_part_at(0, 0, VPART_SLOT_WINDOW)
	TEST_ASSERT(plain.can_see_inside(), "A vehicle with no cabin hid its occupants")
	TEST_ASSERT(sedan.can_see_inside(), "A cabin with a window hid its occupants")
	TEST_ASSERT(sedan.can_see_inside(outsider), "Somebody next to a windowed cabin could not see in")
	outsider.forceMove(locate(sedan.x + VEHICLE_WINDOW_SIGHT_RANGE + 1, sedan.y, sedan.z))
	TEST_ASSERT(!sedan.can_see_inside(outsider), "Somebody far away could make out who was behind the glass")
	outsider.forceMove(get_turf(sedan))
	ADD_TRAIT(outsider, TRAIT_BLIND, "unit_test")
	TEST_ASSERT(!sedan.can_see_inside(outsider), "A blind person saw who was inside")
	REMOVE_TRAIT(outsider, TRAIT_BLIND, "unit_test")
	pane.take_damage(pane.max_integrity)
	TEST_ASSERT(sedan.can_see_inside(), "A smashed window did not let people see in")
	var/obj/vehicle/sealed/modular/unit_test/panelled/van = allocate(/obj/vehicle/sealed/modular/unit_test/panelled)
	TEST_ASSERT(!van.can_see_inside(), "A shut cabin with no window showed its occupants")
	TEST_ASSERT(findtext(van.describe_occupants(), "hide"), "Looking at a hidden cabin did not say so")
	van.toggle_doors()
	TEST_ASSERT(van.can_see_inside(), "An open door hid the occupants")

/obj/vehicle/sealed/modular/unit_test/hauler
	extra_parts = list(list(/datum/vehicle_part/hitch, 0, 0))

/obj/vehicle/sealed/modular/unit_test/tooled
	headlight_range = 4
	extra_parts = list(
		list(/datum/vehicle_part/tool/plow, 0, 1),
		list(/datum/vehicle_part/tool/floodlight, 1, 1),
	)

/datum/unit_test/modular_vehicle_animals/Run()
	var/obj/vehicle/sealed/modular/truck/caravan/wagon = allocate(/obj/vehicle/sealed/modular/truck/caravan)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/datum/vehicle_part/engine/animal/animals = wagon.get_part_at(0, 1, VPART_SLOT_ENGINE)
	TEST_ASSERT(istype(animals), "The caravan is not pulled by animals")
	TEST_ASSERT(!length(wagon.get_usable_fuels()), "A wagon with no tank asked for fuel")

	TEST_ASSERT(wagon.start_engine(), "Rested animals would not start pulling")
	wagon.stop_engine()
	var/rested_power = animals.get_rated_power()
	animals.energy = animals.max_energy * 0.1
	animals.last_energy_update = world.time
	TEST_ASSERT_EQUAL(animals.get_rated_power(), rested_power * 0.5, "Tired animals did not slow down")
	animals.energy = animals.start_threshold - 1
	animals.last_energy_update = world.time
	TEST_ASSERT(!wagon.start_engine(user), "Exhausted animals were made to set off")

	animals.energy = 2
	animals.last_energy_update = world.time
	wagon.engine_on = TRUE
	TEST_ASSERT(wagon.burn_fuel(0, TRUE), "The animals gave out on their last step too early")
	TEST_ASSERT(!wagon.burn_fuel(0, TRUE) && !wagon.engine_on, "Animals with nothing left kept pulling")

	var/obj/item/reagent_containers/food/snacks/feed = allocate(/obj/item/reagent_containers/food/snacks)
	feed.reagents.add_reagent(/datum/reagent/consumable/nutriment, 10)
	animals.energy = 10
	animals.last_energy_update = world.time
	TEST_ASSERT(wagon.try_feed_animals(feed, user), "The animals refused food")
	TEST_ASSERT(QDELETED(feed) && animals.energy > 40, "Feeding did not restore the animals")
	animals.energy = animals.max_energy
	var/obj/item/reagent_containers/food/snacks/spare = allocate(/obj/item/reagent_containers/food/snacks)
	spare.reagents.add_reagent(/datum/reagent/consumable/nutriment, 10)
	TEST_ASSERT(wagon.try_feed_animals(spare, user) && !QDELETED(spare), "Food was wasted on animals that were not hungry")
	TEST_ASSERT(findtext(jointext(wagon.examine(user), ""), "fresh"), "Examining the wagon did not describe the animals")

/datum/unit_test/modular_vehicle_cargo_weight/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	TEST_ASSERT(car.install_part(new /datum/vehicle_part/cargo(1, 0)), "The trunk could not be installed")
	var/datum/vehicle_part/cargo/trunk = car.get_cargo_part()
	var/empty_mass = car.total_mass
	var/empty_delay = car.movedelay
	var/obj/item/reagent_containers/glass/beaker/load = allocate(/obj/item/reagent_containers/glass/beaker)
	TEST_ASSERT(trunk.insert(load, user, TRUE), "The trunk refused a beaker")
	TEST_ASSERT(trunk.get_mass() > trunk.mass, "What is in the trunk weighs nothing")
	TEST_ASSERT(car.total_mass > empty_mass, "A loaded trunk did not make the vehicle heavier")
	TEST_ASSERT(car.movedelay >= empty_delay, "A loaded trunk made the vehicle faster")
	load.forceMove(get_turf(car))
	TEST_ASSERT_EQUAL(car.total_mass, empty_mass, "Taking the load out did not lighten the vehicle")

/datum/unit_test/modular_vehicle_tools/Run()
	var/obj/vehicle/sealed/modular/unit_test/plain = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/obj/vehicle/sealed/modular/unit_test/tooled/car = allocate(/obj/vehicle/sealed/modular/unit_test/tooled)
	TEST_ASSERT_EQUAL(plain.get_ram_multiplier(), 1, "A bare vehicle ram differently")
	TEST_ASSERT_EQUAL(car.get_ram_multiplier(), 1.5, "A plow did not add to the ram")
	TEST_ASSERT_EQUAL(car.get_recoil_multiplier(), 0.5, "A plow did not soak up the recoil")
	TEST_ASSERT_EQUAL(car.get_headlight_range(), 7, "A floodlight did not extend the headlights")
	car.headlights_on = TRUE
	car.refresh_headlights()
	TEST_ASSERT_EQUAL(car.light_range, 7, "The headlights ignored the floodlight")
	var/datum/vehicle_part/tool/plow = car.get_part_at(0, 1, VPART_SLOT_TOOL)
	var/datum/vehicle_part/tool/lamp = car.get_part_at(1, 1, VPART_SLOT_TOOL)
	plow.take_damage(plow.max_integrity)
	lamp.take_damage(lamp.max_integrity)
	TEST_ASSERT(car.get_ram_multiplier() == 1 && car.get_recoil_multiplier() == 1, "A broken plow still worked")
	TEST_ASSERT_EQUAL(car.light_range, 4, "A broken floodlight stayed lit")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/headlights in car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "A vehicle with lamps cannot work them")

/datum/unit_test/modular_vehicle_terrain/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/turf/open/ground = get_turf(car)
	TEST_ASSERT(istype(ground), "The test area is not open ground")
	var/old_slowdown = ground.slowdown
	ground.slowdown = 0
	TEST_ASSERT_EQUAL(car.get_terrain_drag(ground), 1, "Flat ground slowed the vehicle")
	ground.slowdown = 3
	var/road_tyres = car.get_terrain_drag(ground)
	TEST_ASSERT(road_tyres > 1, "Mud did not slow a vehicle on road tyres")
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		wheel.grip = 0.6
	var/offroad = car.get_terrain_drag(ground)
	TEST_ASSERT(offroad > 1 && offroad < road_tyres, "Grippy wheels did not help in the mud")
	ground.slowdown = 1000
	TEST_ASSERT(car.get_terrain_drag(ground) <= VEHICLE_MAX_TERRAIN_DRAG, "Deep terrain stopped the vehicle outright")
	ground.slowdown = old_slowdown
	var/datum/vehicle_part/wheel/offroad_wheel = new /datum/vehicle_part/wheel/offroad
	var/datum/vehicle_part/wheel/road_wheel = new /datum/vehicle_part/wheel
	TEST_ASSERT(offroad_wheel.grip > road_wheel.grip, "Off-road wheels grip no better than road wheels")
	qdel(offroad_wheel)
	qdel(road_wheel)

/datum/unit_test/modular_vehicle_damage_effects/Run()
	var/obj/vehicle/sealed/modular/unit_test/cabin/car = allocate(/obj/vehicle/sealed/modular/unit_test/cabin)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/turf/here = get_turf(car)
	car.smoke_if_damaged()
	TEST_ASSERT(!(locate(/obj/effect/temp_visual/small_smoke) in here), "A healthy engine smoked")
	TEST_ASSERT(!findtext(jointext(car.examine(user), ""), "badly damaged"), "A healthy engine was called damaged")
	engine.take_damage(engine.max_integrity * 0.7)
	car.smoke_if_damaged()
	TEST_ASSERT(locate(/obj/effect/temp_visual/small_smoke) in here, "A damaged engine did not smoke")
	TEST_ASSERT(findtext(jointext(car.examine(user), ""), "badly damaged"), "A damaged engine was not mentioned")
	car.show_part_damage(engine, TRUE)
	for(var/obj/effect/temp_visual/small_smoke/smoke in here)
		qdel(smoke)

/// Every vehicle has to be built like something that could exist: wheels on axles, an engine up front, the tank behind it
/datum/unit_test/modular_vehicle_layout/Run()
	var/checked = 0
	for(var/vehicle_type in typesof(/obj/vehicle/sealed/modular))
		if(ispath(vehicle_type, /obj/vehicle/sealed/modular/unit_test))
			continue
		var/obj/vehicle/sealed/modular/vehicle = allocate(vehicle_type)
		if(!length(vehicle.parts))
			continue // abstract base
		var/flies = ispath(vehicle_type, /obj/vehicle/sealed/modular/vertibird)
		var/front = 0
		for(var/datum/vehicle_part/frame in vehicle.get_parts_by_slot(VPART_SLOT_FRAME))
			front = max(front, frame.y_offset)
		for(var/datum/vehicle_part/part in vehicle.parts)
			TEST_ASSERT(vehicle.get_part_at(part.x_offset, part.y_offset, VPART_SLOT_FRAME), "[vehicle_type] has a [part.name] hanging off the frame at [part.x_offset],[part.y_offset]")

		TEST_ASSERT_EQUAL(vehicle.max_drivers, 1, "[vehicle_type] does not have exactly one driver seat")
		TEST_ASSERT(vehicle.max_occupants >= 2, "[vehicle_type] only has room for [vehicle.max_occupants] person")
		TEST_ASSERT(length(vehicle.get_functional_engines()), "[vehicle_type] has no engine")

		if(flies)
			TEST_ASSERT_EQUAL(vehicle.wheel_count, 0, "[vehicle_type] has wheels")
		else
			TEST_ASSERT(vehicle.wheel_count == 4 || vehicle.wheel_count == 6, "[vehicle_type] has [vehicle.wheel_count] wheels")
			TEST_ASSERT(vehicle.total_mass <= vehicle.wheel_capacity, "[vehicle_type] weighs [vehicle.total_mass] on wheels rated for [vehicle.wheel_capacity]")
			for(var/datum/vehicle_part/wheel/wheel in vehicle.get_parts_by_slot(VPART_SLOT_WHEEL))
				TEST_ASSERT(vehicle.get_part_at(1 - wheel.x_offset, wheel.y_offset, VPART_SLOT_WHEEL), "[vehicle_type] has a wheel at [wheel.x_offset],[wheel.y_offset] with none across from it")
		var/rear_engined = ispath(vehicle_type, /obj/vehicle/sealed/modular/buggy) && !ispath(vehicle_type, /obj/vehicle/sealed/modular/buggy/legion)
		if(!flies && !rear_engined)
			for(var/datum/vehicle_part/engine/engine in vehicle.get_parts_by_slot(VPART_SLOT_ENGINE))
				TEST_ASSERT_EQUAL(engine.y_offset, front, "[vehicle_type] has its engine at row [engine.y_offset] instead of up front")
		for(var/datum/vehicle_part/fuel_tank/tank in vehicle.get_parts_by_slot(VPART_SLOT_FUEL_TANK))
			TEST_ASSERT(tank.y_offset < front, "[vehicle_type] has its fuel tank in the front row")
		checked++
	TEST_ASSERT(checked >= 30, "Only [checked] vehicle types were checked")

/datum/unit_test/modular_vehicle_ambulance_dirs/Run()
	var/obj/vehicle/sealed/modular/car/ambulance/ambulance = allocate(/obj/vehicle/sealed/modular/car/ambulance)
	for(var/facing in list(NORTH, EAST, SOUTH, WEST))
		ambulance.setDir(facing)
		var/angle = dir2angle(facing)
		var/datum/vehicle_part/front = ambulance.get_exposed_part(turn(NORTH, -angle))
		TEST_ASSERT(front.y_offset == 2, "Facing [dir2text(facing)], a hit on the front landed on row [front.y_offset]")
		var/datum/vehicle_part/rear = ambulance.get_exposed_part(turn(SOUTH, -angle))
		TEST_ASSERT(rear.y_offset == 0, "Facing [dir2text(facing)], a hit on the rear landed on row [rear.y_offset]")
		var/datum/vehicle_part/right = ambulance.get_exposed_part(turn(EAST, -angle))
		TEST_ASSERT(right.x_offset == 1, "Facing [dir2text(facing)], a hit on the right landed on column [right.x_offset]")
		var/datum/vehicle_part/left = ambulance.get_exposed_part(turn(WEST, -angle))
		TEST_ASSERT(left.x_offset == 0, "Facing [dir2text(facing)], a hit on the left landed on column [left.x_offset]")

/datum/unit_test/modular_vehicle_towing/Run()
	var/turf/start = run_loc_bottom_left
	var/turf/middle = locate(start.x + 1, start.y, start.z)
	var/turf/far = locate(start.x + 2, start.y, start.z)
	var/obj/vehicle/sealed/modular/unit_test/hauler/truck = allocate(/obj/vehicle/sealed/modular/unit_test/hauler, middle)
	var/obj/vehicle/sealed/modular/unit_test/trailer = allocate(/obj/vehicle/sealed/modular/unit_test, start)
	var/obj/vehicle/sealed/modular/unit_test/bare = allocate(/obj/vehicle/sealed/modular/unit_test, far)
	TEST_ASSERT(!bare.start_towing(trailer), "A vehicle with no hitch towed something")
	TEST_ASSERT(bare.get_tow_blocker(trailer), "A hitchless vehicle gave no reason")
	TEST_ASSERT(truck.get_tow_blocker(truck), "A vehicle was allowed to tow itself")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/hitch in truck.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "A vehicle with a hitch cannot work it")

	var/datum/vehicle_part/hitch/hitch = truck.get_hitch()
	hitch.max_tow_mass = 1
	TEST_ASSERT(truck.get_tow_blocker(trailer), "A hitch hauled something that was too heavy")
	hitch.max_tow_mass = 1500

	TEST_ASSERT(trailer.start_engine(), "The trailer would not start")
	var/lone_mass = truck.total_mass
	TEST_ASSERT(truck.start_towing(trailer), "The trailer could not be hitched")
	TEST_ASSERT(truck.towing == trailer && trailer.towed_by == truck, "Hitching did not link the vehicles")
	TEST_ASSERT(!trailer.engine_on, "A hitched vehicle kept its engine running")
	TEST_ASSERT(trailer.get_drive_blocker() && !trailer.start_engine(), "A hitched vehicle could drive itself")
	TEST_ASSERT(truck.total_mass > lone_mass + trailer.total_mass - 1, "The trailer weighed nothing to the tow vehicle")
	TEST_ASSERT(!truck.start_towing(bare), "A vehicle towed two trailers")

	// The trailer rolls into the tile the truck left, and the line snaps if it can't
	truck.forceMove(far)
	truck.pull_trailer(middle)
	TEST_ASSERT(trailer.loc == middle && truck.towing == trailer, "The trailer did not follow the truck")
	truck.pull_trailer(locate(start.x + 4, start.y, start.z))
	TEST_ASSERT(!truck.towing && !trailer.towed_by, "A tow line that could not follow stayed hitched")
	TEST_ASSERT_EQUAL(truck.total_mass, lone_mass, "Unhitching did not drop the trailer's weight")

	truck.forceMove(middle)
	trailer.forceMove(start)
	TEST_ASSERT(truck.start_towing(trailer), "The trailer could not be hitched again")
	hitch.take_damage(hitch.max_integrity)
	TEST_ASSERT(!truck.towing, "A broken hitch kept hauling")
	hitch.repair(hitch.max_integrity)
	TEST_ASSERT(truck.start_towing(trailer), "A repaired hitch would not haul")
	qdel(trailer)
	TEST_ASSERT(!truck.towing, "A deleted trailer was still being towed")

/datum/unit_test/modular_vehicle_wear/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/datum/vehicle_part/wheel/wheel = car.get_part_at(0, 0, VPART_SLOT_WHEEL)
	for(var/datum/vehicle_part/wheel/tyre in car.parts)
		tyre.grip = 0.6
	car.add_fuel(/datum/reagent/fuel, 100)
	var/power_fresh = engine.get_rated_power()
	var/grip_fresh = wheel.get_grip()
	var/delay_fresh = car.movedelay

	var/fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	engine.run_cycle(10)
	var/fresh_burn = fuel_before - car.get_fuel_amount(/datum/reagent/fuel)
	TEST_ASSERT(engine.add_wear(VEHICLE_WEAR_MAX * 0.5), "Half an engine's life of wear did not cross a band")
	TEST_ASSERT(!engine.add_wear(0.01), "Wear that stayed inside a band was reported as a change")
	fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	engine.run_cycle(10)
	TEST_ASSERT(fuel_before - car.get_fuel_amount(/datum/reagent/fuel) > fresh_burn, "A worn engine did not burn more fuel")
	TEST_ASSERT(engine.get_rated_power() < power_fresh, "A worn engine kept all its power")
	TEST_ASSERT(findtext(engine.get_condition_text(), "worn"), "A worn engine did not say so")

	for(var/datum/vehicle_part/wheel/tyre in car.parts)
		tyre.add_wear(VEHICLE_WEAR_MAX)
	car.recalculate_stats()
	TEST_ASSERT(wheel.get_grip() < grip_fresh, "Bald tyres kept their grip")
	TEST_ASSERT(car.movedelay > delay_fresh, "Bald tyres and a worn engine did not slow the vehicle")

	var/before = engine.wear
	engine.oil_level = 0.5
	engine.add_oil(engine.oil_capacity)
	TEST_ASSERT(engine.wear < before, "Fresh oil did not take any wear off the engine")
	for(var/datum/vehicle_part/part in car.parts)
		part.service(VEHICLE_WEAR_MAX)
	TEST_ASSERT_EQUAL(wheel.wear, 0, "Servicing did not take all the wear off")

	car.wear_down_wheels(get_turf(car))
	TEST_ASSERT(wheel.wear > 0, "Driving did not wear the wheels")
	var/datum/vehicle_part/frame/chassis = car.get_part_at(0, 0, VPART_SLOT_FRAME)
	TEST_ASSERT(!chassis.add_wear(50) && chassis.wear == 0, "Something that cannot wear down picked up wear")

/datum/unit_test/modular_vehicle_battery/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/battery/battery = car.get_part_at(0, 1, VPART_SLOT_BATTERY)
	TEST_ASSERT(istype(battery), "A car with an engine was not given a battery")
	TEST_ASSERT_EQUAL(car.get_battery_charge(), battery.max_charge, "The battery did not start full")
	car.add_fuel(/datum/reagent/fuel, 100)

	TEST_ASSERT(car.start_engine(), "The engine would not start with a full battery")
	TEST_ASSERT_EQUAL(car.get_battery_charge(), battery.max_charge - VEHICLE_BATTERY_START_COST, "Starting the engine did not cost the battery anything")
	car.run_electrics(2)
	TEST_ASSERT(car.get_battery_charge() > battery.max_charge - VEHICLE_BATTERY_START_COST, "A running engine did not charge the battery")
	car.stop_engine()

	car.draw_power(battery.max_charge)
	TEST_ASSERT_EQUAL(car.get_battery_charge(), 0, "The battery could not be drained")
	TEST_ASSERT(!car.start_engine(), "The engine started with a flat battery")
	TEST_ASSERT_EQUAL(car.add_power(30), 30, "The battery did not take charge")
	TEST_ASSERT(car.start_engine(), "The engine did not start once the battery had charge again")
	car.stop_engine()

	battery.charge = 1
	car.headlights_on = TRUE
	car.run_electrics(10)
	TEST_ASSERT(!car.headlights_on, "The headlights stayed on with a flat battery")
	car.add_power(100)
	car.headlights_on = TRUE
	var/charge_before = car.get_battery_charge()
	car.run_electrics(10)
	TEST_ASSERT(car.headlights_on && car.get_battery_charge() < charge_before, "Running the headlights did not drain the battery")
	car.headlights_on = FALSE

	battery.take_damage(battery.max_integrity)
	TEST_ASSERT_EQUAL(car.get_battery_charge(), 0, "A broken battery still gave charge")
	TEST_ASSERT(!car.start_engine(), "The engine started on a broken battery")
	battery.repair(battery.max_integrity)

	var/obj/vehicle/sealed/modular/truck/caravan/wagon = allocate(/obj/vehicle/sealed/modular/truck/caravan)
	TEST_ASSERT(!length(wagon.get_parts_by_slot(VPART_SLOT_BATTERY)) && !wagon.uses_electrics, "A wagon pulled by animals was given a battery")
	TEST_ASSERT(wagon.start_engine(), "The wagon needed a battery to get going")

/datum/unit_test/modular_vehicle_electric_motor/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/engine/petrol = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	TEST_ASSERT(car.remove_part(petrol), "The petrol engine could not be taken out")
	var/datum/vehicle_part/engine/electric/motor = new(0, 1)
	TEST_ASSERT(car.install_part(motor), "The electric motor could not be installed")
	TEST_ASSERT(car.total_power > 0, "An electric motor produced no power")

	var/datum/vehicle_part/battery/battery = car.get_part_at(0, 1, VPART_SLOT_BATTERY)
	battery.charge = 1
	TEST_ASSERT(!car.start_engine(), "The motor started with next to no charge")
	battery.charge = 50
	TEST_ASSERT(car.start_engine(), "The motor would not start on a charged battery")
	TEST_ASSERT_EQUAL(car.get_battery_charge(), 50, "Starting an electric motor cost charge it should not")
	TEST_ASSERT(car.burn_fuel(0, TRUE), "The motor stalled with plenty of charge")
	TEST_ASSERT(car.get_battery_charge() < 50, "Driving the motor did not use the battery")
	car.run_electrics(10)
	TEST_ASSERT(car.get_battery_charge() < 50, "A motor charged its own battery")
	battery.charge = 0
	TEST_ASSERT(!car.burn_fuel(0, TRUE) && !car.engine_on, "The motor kept going on an empty battery")

/// A car with one of the powered gun mounts bolted on
/obj/vehicle/sealed/modular/unit_test/turreted
	extra_parts = list(list(/datum/vehicle_part/hardpoint/turret, 0, 0))

/datum/unit_test/modular_vehicle_turret/Run()
	var/turf/here = run_loc_bottom_left
	var/obj/vehicle/sealed/modular/unit_test/turreted/car = allocate(/obj/vehicle/sealed/modular/unit_test/turreted, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/ally = allocate(/mob/living/simple_animal/hostile, locate(here.x + 1, here.y + 3, here.z))
	var/mob/living/simple_animal/hostile/enemy = allocate(/mob/living/simple_animal/hostile, locate(here.x + 3, here.y, here.z))
	driver.faction = list("vehicle_test")
	ally.faction = list("vehicle_test")
	enemy.faction = list("vehicle_test_enemy")
	var/datum/vehicle_part/hardpoint/turret/turret = locate() in car.parts
	TEST_ASSERT(istype(turret), "The turret was not installed")
	TEST_ASSERT(turret.auto_fire && !turret.armed, "A new turret was armed or took gunner orders")

	TEST_ASSERT(!turret.scan_and_fire(), "A turret that was not armed fired")
	turret.set_armed(TRUE)
	TEST_ASSERT(car.needs_processing(), "An armed turret did not keep the vehicle ticking")
	TEST_ASSERT(!turret.scan_and_fire(), "A turret fired with nobody at the controls")

	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.is_driver(driver), "The driver could not take the wheel")
	var/mob/living/simple_animal/hostile/found = turret.find_target(driver)
	var/list/in_range_hostiles = list()
	for(var/mob/living/simple_animal/hostile/nearby in range(turret.scan_range, car))
		in_range_hostiles += "[nearby.type]@[nearby.x],[nearby.y] stat=[nearby.stat] faction=[nearby.faction.Join("/")]"
	TEST_ASSERT(found == enemy, "The turret did not leave out the driver's friends: picked [found ? "[found.type]@[found.x],[found.y]" : "nothing"]; \
		blocker=[turret.get_line_blocker(enemy)] dist=[get_dist(car, enemy)] scan_range=[turret.scan_range] enemy stat=[enemy.stat] \
		enemy loc=[enemy.loc] car loc=[car.loc] driver faction=[driver.faction.Join("/")] faction_check=[driver.faction_check_mob(enemy)] \
		hostiles in range: [in_range_hostiles.Join("; ")]")
	var/ammo_before = turret.ammo
	var/charge_before = car.get_battery_charge()
	TEST_ASSERT(turret.scan_and_fire(), "An armed turret did not fire on a hostile")
	TEST_ASSERT(turret.ammo < ammo_before, "The turret did not spend ammo")
	TEST_ASSERT_EQUAL(car.get_battery_charge(), charge_before - VEHICLE_TURRET_SHOT_DRAW, "The turret did not spend charge")

	turret.next_fire_time = 0
	enemy.death()
	TEST_ASSERT(!turret.scan_and_fire(), "The turret kept shooting at a dead animal")

	var/mob/living/simple_animal/hostile/another = allocate(/mob/living/simple_animal/hostile, locate(here.x + 2, here.y, here.z))
	turret.next_fire_time = 0
	car.draw_power(car.get_battery_capacity())
	TEST_ASSERT(!turret.scan_and_fire() && !turret.armed, "A turret kept firing on a flat battery")
	TEST_ASSERT(!car.needs_processing(), "A disarmed turret kept the vehicle ticking")
	turret.set_armed(TRUE)
	car.add_power(50)
	turret.take_damage(turret.max_integrity)
	turret.next_fire_time = 0
	TEST_ASSERT(!turret.scan_and_fire(), "A wrecked turret fired")
	qdel(another)
	// Rounds still in flight would carry on into the tests that come after this one
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// A turret holds its fire while somebody it shouldn't hit stands in the way, shoots back at whoever attacked the vehicle
/// only when set to defend, a rocket that hits something close is a dud, and a driver alone fires the guns straight ahead
/datum/unit_test/modular_vehicle_turret_targeting/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/turreted/car = allocate(/obj/vehicle/sealed/modular/unit_test/turreted, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	car.setDir(NORTH)
	driver.faction = list("vehicle_test")
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.is_driver(driver), "The driver could not take the wheel")
	var/datum/vehicle_part/hardpoint/turret/turret = locate() in car.parts
	var/turf/muzzle = car.get_muzzle(turret)[1]

	// Somebody standing between the turret and its mark holds its fire; once they are down or out of the way it fires
	var/mob/living/simple_animal/hostile/enemy = allocate(/mob/living/simple_animal/hostile, locate(muzzle.x + 5, muzzle.y, muzzle.z))
	enemy.faction = list("vehicle_test_enemy")
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human, locate(muzzle.x + 2, muzzle.y, muzzle.z))
	TEST_ASSERT_EQUAL(turret.get_bystander_in_line(enemy, driver, muzzle), bystander, "The turret did not see somebody standing in its line of fire")
	TEST_ASSERT(!turret.find_target(driver), "The turret would have fired through somebody standing in the way")
	bystander.Unconscious(200)
	TEST_ASSERT(!turret.would_catch_shot(bystander), "The turret would not fire over somebody lying down")
	TEST_ASSERT_EQUAL(turret.find_target(driver), enemy, "The turret held fire over somebody lying down")
	bystander.SetUnconscious(0)
	bystander.forceMove(locate(muzzle.x + 2, muzzle.y + 3, muzzle.z))
	TEST_ASSERT_EQUAL(turret.find_target(driver), enemy, "The turret held fire once the way was clear")
	qdel(enemy)

	// Somebody who attacks the vehicle is only shot back at on defend, and only for a while
	var/mob/living/carbon/human/raider = allocate(/mob/living/carbon/human, locate(muzzle.x - 2, muzzle.y + 3, muzzle.z))
	TEST_ASSERT(!turret.find_target(driver), "The turret picked a person with nobody having attacked")
	car.take_damage(1, BRUTE, "melee", 0, null, 0, raider)
	TEST_ASSERT(car.is_recent_attacker(raider), "An attack on the vehicle did not mark the attacker")
	TEST_ASSERT(!turret.find_target(driver), "A turret set to creatures shot back at a person")
	TEST_ASSERT_EQUAL(turret.toggle_target_mode(), VEHICLE_TURRET_MODE_DEFEND, "The turret did not switch to defend")
	TEST_ASSERT_EQUAL(turret.find_target(driver), raider, "A turret set to defend did not shoot back at the attacker")
	car.recent_attackers[raider.weak_reference] = world.time - VEHICLE_TURRET_GRUDGE_TIME - 1
	TEST_ASSERT(!turret.find_target(driver), "A turret set to defend held a grudge forever")
	car.note_attacker(driver)
	TEST_ASSERT(!car.is_recent_attacker(driver), "Somebody inside the vehicle was marked as an attacker")
	var/mob/living/carbon/human/thrower = allocate(/mob/living/carbon/human, locate(muzzle.x - 2, muzzle.y + 4, muzzle.z))
	var/obj/item/brick = allocate(/obj/item, thrower.loc)
	brick.thrownby = thrower
	car.note_attacker(brick)
	TEST_ASSERT(car.is_recent_attacker(thrower), "Something thrown at the vehicle did not mark its thrower")
	turret.toggle_target_mode()

	// A rocket's warhead only arms a few tiles out
	var/obj/item/projectile/bullet/vehicle_rocket/close_rocket = allocate(/obj/item/projectile/bullet/vehicle_rocket, here)
	close_rocket.starting = here
	TEST_ASSERT(close_rocket.prehit(locate(here.x + 1, here.y, here.z)), "A rocket refused to hit something close")
	TEST_ASSERT(close_rocket.dud, "A rocket that hit something next to the vehicle armed")
	TEST_ASSERT(close_rocket.damage < VEHICLE_ROCKET_DAMAGE && close_rocket.flag == "melee", "A dud rocket still hit like a blast")
	var/obj/item/projectile/bullet/vehicle_rocket/far_rocket = allocate(/obj/item/projectile/bullet/vehicle_rocket, here)
	far_rocket.starting = here
	far_rocket.prehit(locate(here.x + VEHICLE_ROCKET_ARM_RANGE, here.y, here.z))
	TEST_ASSERT(!far_rocket.dud && far_rocket.damage == VEHICLE_ROCKET_DAMAGE, "A rocket that flew far enough did not arm")

/// A driver with nobody in the gun seat fires the guns straight ahead; once a gunner is aboard the guns are theirs
/datum/unit_test/modular_vehicle_solo_driver_guns/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 3, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/gunship/car = allocate(/obj/vehicle/sealed/modular/unit_test/gunship, here)
	car.setDir(NORTH)
	car.remove_part(car.get_part_at(1, 0, VPART_SLOT_SEAT), TRUE)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human, here)
	var/datum/vehicle_part/hardpoint/lmg/lmg = locate() in car.parts
	var/datum/vehicle_part/hardpoint/scattershot/scatter = locate() in car.parts
	var/datum/vehicle_part/hardpoint/rocket_pod/pod = locate() in car.parts
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/tail_gun in car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "Guns did not bring the driver's weapon button")
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.is_driver(driver), "The driver could not take the wheel")

	var/list/weapons = car.get_driver_weapons()
	TEST_ASSERT(length(weapons) == 2 && (lmg in weapons) && (scatter in weapons), "A driver alone did not get the guns")
	TEST_ASSERT(!(pod in weapons), "A driver alone got the rocket pod with the guns")
	var/lmg_before = lmg.ammo
	TEST_ASSERT(car.fire_tail_guns(driver), "A driver alone could not fire the guns")
	TEST_ASSERT_EQUAL(lmg.ammo, lmg_before - 1, "The driver's shot did not use the machine gun's ammo")
	TEST_ASSERT(car.driver_trigger_held && car.driver_trigger_until > world.time, "The driver's automatic guns did not hold the trigger down")

	TEST_ASSERT(car.mob_enter(gunner, TRUE) && car.has_gunner(), "The gunner could not board")
	TEST_ASSERT(!length(car.get_driver_weapons()), "The driver kept the guns with a gunner aboard")
	lmg.next_fire_time = 0
	scatter.next_fire_time = 0
	TEST_ASSERT(!car.fire_tail_guns(driver), "The driver fired the gunner's guns")
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// A car with a harness for a creature to man a gun
/obj/vehicle/sealed/modular/unit_test/crewed
	extra_parts = list(list(/datum/vehicle_part/hardpoint/turret/crewed, 0, 0))

/datum/unit_test/modular_vehicle_crewed_mount/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/crewed/car = allocate(/obj/vehicle/sealed/modular/unit_test/crewed, here)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, locate(here.x - 1, here.y, here.z))
	var/mob/living/simple_animal/hostile/gunner = allocate(/mob/living/simple_animal/hostile, locate(here.x - 1, here.y + 1, here.z))
	var/mob/living/simple_animal/hostile/enemy = allocate(/mob/living/simple_animal/hostile, locate(here.x + 3, here.y, here.z))
	user.faction += "vehicle_test"
	gunner.faction = list("vehicle_test")
	var/ai_before = gunner.AIStatus
	var/datum/vehicle_part/hardpoint/turret/crewed/mount = locate() in car.parts
	TEST_ASSERT(istype(mount), "The crewed mount was not installed")
	TEST_ASSERT(!mount.armed && !mount.scan_and_fire(), "An empty mount fired")
	TEST_ASSERT(car.get_crew_blocker(enemy, user), "A creature that is not on the user's side could be strapped in")

	TEST_ASSERT(!car.get_crew_blocker(gunner, user), "A friendly creature was refused the mount")
	TEST_ASSERT(car.mount_crew(gunner), "The creature could not be strapped in")
	TEST_ASSERT(gunner.loc == car && mount.has_crew() && mount.armed, "A manned mount was not ready to fire")
	TEST_ASSERT(car.needs_processing(), "A manned mount did not keep the vehicle ticking")
	TEST_ASSERT(!car.get_free_crew_mount(), "A manned mount was offered up again")
	TEST_ASSERT_EQUAL(car.ui_data(user)["turrets"][1]["crew"], "[gunner]", "The console did not name the gunner")

	var/charge_before = car.get_battery_charge()
	TEST_ASSERT(mount.scan_and_fire(), "A gunner did not fire on a hostile with nobody driving")
	TEST_ASSERT_EQUAL(car.get_battery_charge(), charge_before, "A gunner drew on the battery")

	TEST_ASSERT(car.dismount_crew(mount, user), "The gunner could not be unstrapped")
	TEST_ASSERT(!mount.crew && isturf(gunner.loc) && !mount.armed, "An unstrapped gunner was left in the vehicle")
	TEST_ASSERT_EQUAL(gunner.AIStatus, ai_before, "An unstrapped gunner did not get its wits back")

	TEST_ASSERT(car.mount_crew(gunner), "The gunner could not be strapped in a second time")
	mount.next_fire_time = 0
	gunner.death()
	TEST_ASSERT(!mount.crew && isturf(gunner.loc), "A dead gunner stayed in the harness")
	TEST_ASSERT(!mount.armed && !mount.scan_and_fire(), "A mount with a dead gunner fired")

	var/mob/living/simple_animal/hostile/relief = allocate(/mob/living/simple_animal/hostile, locate(here.x - 1, here.y + 1, here.z))
	relief.faction = list("vehicle_test")
	TEST_ASSERT(car.mount_crew(relief), "A fresh gunner could not take over the mount")
	mount.take_damage(mount.max_integrity)
	TEST_ASSERT(!mount.crew && isturf(relief.loc), "A wrecked mount kept its gunner")
	// Rounds still in flight would carry on into the tests that come after this one
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// The console has to describe the whole vehicle accurately
/datum/unit_test/modular_vehicle_console/Run()
	var/obj/vehicle/sealed/modular/unit_test/turreted/car = allocate(/obj/vehicle/sealed/modular/unit_test/turreted)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not take the wheel")
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	engine.add_wear(40)
	engine.oil_quality = VEHICLE_OIL_CHANGE_DUE / 2

	var/list/data = car.ui_data(driver)
	TEST_ASSERT(data["isDriver"] && data["isOccupant"], "The console did not know the driver is driving")
	TEST_ASSERT_EQUAL(data["role"], "driver", "The console did not open on the driver's tab")
	TEST_ASSERT_EQUAL(length(data["parts"]), length(car.parts), "The console did not list every part")
	TEST_ASSERT_EQUAL(length(data["turrets"]), 1, "The console did not list the turret")
	TEST_ASSERT_EQUAL(data["batteryCharge"], car.get_battery_capacity(), "The console misreported the battery")
	TEST_ASSERT(data["needsService"], "The console did not notice the oil was due a change")
	var/list/lights = data["lights"]
	TEST_ASSERT(lights["service"] && !lights["oil"], "The service light did not come on for worn-out oil")
	TEST_ASSERT(!data["fluidsVisible"] && !length(data["faults"]), "The console read the fluids and faults without a scan or the bonnet up")
	var/found_engine = FALSE
	for(var/list/entry in data["parts"])
		if(entry["ref"] == REF(engine))
			found_engine = TRUE
			TEST_ASSERT(isnull(entry["wear"]) && entry["wearBand"], "The console read the engine's exact wear without a scan")
	TEST_ASSERT(found_engine, "The engine was missing from the console")

	car.diagnostic_until = world.time + 100
	data = car.ui_data(driver)
	TEST_ASSERT(data["diagnostics"] && data["fluidsVisible"], "A scan did not let the console read the fluids")
	TEST_ASSERT(length(data["faults"]), "A scan did not show the old oil as a fault code")
	for(var/list/entry in data["parts"])
		if(entry["ref"] == REF(engine))
			TEST_ASSERT_EQUAL(entry["wear"], 40, "The console misreported the engine's wear after a scan")
	var/list/fluid_list = data["fluids"]
	var/list/engine_fluids = LAZYACCESS(fluid_list, 1)
	TEST_ASSERT_EQUAL(engine_fluids?["oil"], 100, "A scan did not read the exact oil level")

	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human)
	var/list/outside = car.ui_data(bystander)
	TEST_ASSERT(!outside["isDriver"] && !outside["isOccupant"], "The console gave a bystander the driver's controls")
	TEST_ASSERT_EQUAL(outside["role"], "outside", "The console did not open a bystander on the service tab")

/// Weather and the ground change how a vehicle drives
/datum/unit_test/modular_vehicle_weather/Run()
	var/turf/here = run_loc_bottom_left
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/datum/vehicle_part/wheel/wheel = car.get_part_at(0, 0, VPART_SLOT_WHEEL)
	var/clear_drag = car.get_terrain_drag(here)
	car.wear_down_wheels(here)
	var/clear_wear = wheel.wear
	TEST_ASSERT_EQUAL(car.get_weather_effects()["drag"], 0, "Clear skies dragged the vehicle")

	var/datum/weather/storm = allocate(/datum/weather, list(here.z))
	storm.name = "unit test storm"
	storm.vehicle_drag = 1
	storm.vehicle_wear = 2
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
	cell.scale = 1
	storm.cells = list("[here.z]" = cell)
	storm.unique_cells = list(cell)
	START_PROCESSING(SSweather, storm)

	wheel.service(VEHICLE_WEAR_MAX)
	car.weather_effects = null
	var/list/effects = car.get_weather_effects()
	TEST_ASSERT_EQUAL(effects["drag"], 1, "The storm's drag was not felt")
	TEST_ASSERT_EQUAL(effects["wear"], 2, "The storm's wear was not felt")
	TEST_ASSERT("unit test storm" in effects["names"], "The storm was not named")
	TEST_ASSERT(car.get_terrain_drag(here) > clear_drag, "A storm did not slow the vehicle")
	car.wear_down_wheels(here)
	TEST_ASSERT(wheel.wear > clear_wear, "A storm did not wear the wheels faster")
	TEST_ASSERT(findtext(jointext(car.examine(allocate(/mob/living/carbon/human)), ""), "unit test storm"), "Examining the vehicle did not mention the storm")

	STOP_PROCESSING(SSweather, storm)
	car.weather_effects = null
	TEST_ASSERT_EQUAL(car.get_weather_effects()["drag"], 0, "The storm kept dragging the vehicle after it passed")

/// Hooking up a cell takes a while, so it sits with the other tests that wait
/datum/unit_test/modular_vehicle_charge_cell/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, here)
	var/obj/item/stock_parts/cell/cell = allocate(/obj/item/stock_parts/cell, here)
	cell.charge = cell.maxcharge
	car.draw_power(car.get_battery_capacity())
	var/start_time = world.time
	TEST_ASSERT(car.charge_from_cell(cell, user), "A cell used on a vehicle was not dealt with")
	TEST_ASSERT(world.time > start_time, "Hooking up a cell took no time")
	TEST_ASSERT(car.get_battery_charge() > 0, "A power cell put no charge in the battery")
	TEST_ASSERT(cell.charge < cell.maxcharge, "The cell did not give up any charge")
	var/charge_before = car.get_battery_charge()
	cell.charge = 0
	TEST_ASSERT(car.charge_from_cell(cell, user) && car.get_battery_charge() == charge_before, "A flat cell charged the battery")

/datum/unit_test/modular_vehicle_seat_swap/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human)
	var/datum/vehicle_part/seat/driver_seat = car.get_part_at(0, 0, VPART_SLOT_SEAT)
	var/datum/vehicle_part/seat/back_seat = car.get_part_at(1, 0, VPART_SLOT_SEAT)
	TEST_ASSERT(car.mob_enter(first, TRUE) && car.mob_enter(second, TRUE), "The crew could not board")
	TEST_ASSERT(car.is_driver(first) && !car.is_driver(second), "The crew did not start in the expected seats")
	TEST_ASSERT(!car.change_seat(second, driver_seat), "A passenger took a seat somebody was already in")
	TEST_ASSERT(car.get_seat_blocker(first, back_seat), "A taken seat did not give a reason")

	car.mob_exit(second, TRUE)
	TEST_ASSERT(car.change_seat(first, back_seat), "The driver could not slide into the free seat")
	TEST_ASSERT(!car.is_driver(first) && back_seat.get_occupant() == first, "The old driver kept the controls after changing seats")
	TEST_ASSERT(driver_seat.is_free(), "The driver's seat was not freed")
	TEST_ASSERT(car.change_seat(first, driver_seat) && car.is_driver(first), "The occupant could not take the wheel again")
	TEST_ASSERT(!car.change_seat(first, driver_seat), "Sitting in your own seat counted as a move")

	back_seat.integrity = 0
	TEST_ASSERT(car.get_seat_blocker(first, back_seat), "A wrecked seat could be sat in")
	var/list/seat_data = car.ui_data(first)["seatList"]
	TEST_ASSERT_EQUAL(length(seat_data), 2, "The console did not list every seat")

/// A light worn into a vehicle can't keep lighting the ground it boarded from
/datum/unit_test/modular_vehicle_worn_light/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/wearer = allocate(/mob/living/carbon/human, here)
	var/obj/item/clothing/head/hardhat/hat = allocate(/obj/item/clothing/head/hardhat, wearer)
	hat.set_light_on(TRUE)
	var/datum/component/overlay_lighting/glow = hat.GetComponent(/datum/component/overlay_lighting)
	TEST_ASSERT(glow, "The hard hat has no light component")
	TEST_ASSERT(glow.shining && length(glow.affected_turfs), "A worn hard hat did not light up its surroundings")

	TEST_ASSERT(car.mob_enter(wearer, TRUE), "The wearer could not board")
	TEST_ASSERT(!glow.shining, "A hard hat kept shining from inside a vehicle")
	TEST_ASSERT(!length(glow.affected_turfs), "A hard hat left the boarding spot lit")

	car.mob_exit(wearer, TRUE)
	TEST_ASSERT(glow.shining && length(glow.affected_turfs), "A hard hat did not light up again once its wearer got out")

/datum/unit_test/modular_vehicle_drivetrain/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_PARK, "A new vehicle did not start in Park")
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not board")
	TEST_ASSERT(car.start_engine(driver), "The engine did not start")
	TEST_ASSERT(car.get_drive_blocker(), "A vehicle in Park could be driven")
	TEST_ASSERT_EQUAL(car.get_rpm(), VEHICLE_IDLE_RPM, "A parked engine was not idling")

	TEST_ASSERT(car.set_gear(VGEAR_NEUTRAL, driver) && car.get_drive_blocker(), "A vehicle in Neutral could be driven")
	TEST_ASSERT(car.set_gear(VGEAR_REVERSE, driver) && !car.get_drive_blocker(), "A vehicle in Reverse could not be driven")
	TEST_ASSERT(car.set_gear(VGEAR_DRIVE, driver) && !car.get_drive_blocker(), "A vehicle in Drive could not be driven")

	// Rolling quickly, the lever can't go to Park or Reverse
	car.speed_frac = 0.8
	car.last_drive_time = world.time
	car.last_drive_delay = 0
	car.rpm_time = 0
	TEST_ASSERT(!car.set_gear(VGEAR_PARK, driver) && car.gear == VGEAR_DRIVE, "A rolling vehicle was put in Park")
	TEST_ASSERT(!car.set_gear(VGEAR_REVERSE, driver) && car.gear == VGEAR_DRIVE, "A rolling vehicle was put in Reverse")
	TEST_ASSERT(car.get_rpm() > VEHICLE_IDLE_RPM && car.get_rpm() <= VEHICLE_REDLINE_RPM, "Revs did not climb with speed")
	TEST_ASSERT(car.set_gear(VGEAR_NEUTRAL, driver), "A rolling vehicle could not be put in Neutral")
	car.last_drive_time = world.time - 100
	TEST_ASSERT_EQUAL(car.get_speed_fraction(), 0, "A vehicle that stopped moving kept its speed")
	car.rpm_time = 0
	TEST_ASSERT_EQUAL(car.get_rpm(), VEHICLE_IDLE_RPM, "A stopped engine was not idling")

	// The pedal sets the speed asked for, and Reverse is slower than Drive
	car.set_gear(VGEAR_DRIVE)
	TEST_ASSERT_EQUAL(car.get_speed_target(TRUE), max(car.get_pedal_speed(VEHICLE_PEDAL_START), car.get_min_speed_frac()), "A first touch of the pedal did not ask for its starting speed")
	TEST_ASSERT(car.get_speed_target(TRUE) * car.get_top_mph() <= 8, "A first touch of the pedal asked for more than a crawl")
	TEST_ASSERT(car.get_creep_target() > 0 && car.get_creep_target() <= max(car.get_pedal_speed(VEHICLE_PEDAL_START), car.get_min_speed_frac()), "An automatic box in Drive did not idle along gently")
	TEST_ASSERT_EQUAL(car.get_speed_target(FALSE), car.get_creep_target(), "Letting go of the pedal in Drive did not leave the vehicle creeping")
	car.pedal = 1
	TEST_ASSERT_EQUAL(car.get_speed_target(TRUE), 1, "A pedal on the floor did not ask for full speed")
	car.set_gear(VGEAR_REVERSE)
	TEST_ASSERT_EQUAL(car.get_speed_target(TRUE), car.get_reverse_cap(), "Reverse was not capped to a walking pace")
	TEST_ASSERT(car.get_reverse_cap() * car.get_top_mph() <= VEHICLE_REVERSE_MPH + 0.5 || car.get_reverse_cap() <= car.get_min_speed_frac(), "Reverse was faster than a walking pace")
	car.pedal = 0
	car.set_gear(VGEAR_NEUTRAL)
	TEST_ASSERT_EQUAL(car.get_creep_target(), 0, "A vehicle in Neutral crept")
	car.set_gear(VGEAR_PARK)
	TEST_ASSERT_EQUAL(car.get_speed_target(TRUE), 0, "A parked vehicle asked for speed")

	// The revs follow the pedal and the wheels at a pace of their own
	car.rpm_time = 0
	car.get_rpm()
	car.pedal = 1
	car.rpm_time = world.time - 1
	TEST_ASSERT(car.get_rpm() > VEHICLE_IDLE_RPM && car.get_rpm() < VEHICLE_REDLINE_RPM * 0.55, "The revs jumped straight to the pedal instead of climbing")
	car.pedal = 0
	car.rpm_time = 0
	car.get_rpm()
	TEST_ASSERT_EQUAL(car.get_rpm(), VEHICLE_IDLE_RPM, "The revs did not fall back to idle with the pedal up")

	// An automatic box shifts by the revs and the pedal: late with a heavy foot, early with a light one, and it kicks down
	car.set_gear(VGEAR_DRIVE)
	car.brake_until = 0
	car.last_drive_time = world.time
	car.last_drive_delay = 0
	car.speed_frac = 0.6
	car.pedal = 1
	for(var/i in 1 to 4)
		car.shift_time = -1000
		car.update_auto_gear()
	TEST_ASSERT_EQUAL(car.get_gear_number(), 3, "An automatic box with the pedal floored did not hold third")
	car.pedal = 0
	for(var/i in 1 to 4)
		car.shift_time = -1000
		car.update_auto_gear()
	TEST_ASSERT_EQUAL(car.get_gear_number(), 4, "An automatic box with a light foot did not change up into top")
	car.speed_frac = 0.3
	car.pedal = 1
	car.shift_time = -1000
	car.update_auto_gear()
	TEST_ASSERT_EQUAL(car.get_gear_number(), 3, "Flooring an automatic box in top at low speed did not kick it down")
	car.speed_frac = 0.1
	for(var/i in 1 to 4)
		car.shift_time = -1000
		car.update_auto_gear()
	TEST_ASSERT_EQUAL(car.get_gear_number(), 1, "An automatic box was not in first pulling at a crawl")

	// The speed wavering around a shift point through turns and rough ground doesn't make the box hunt between gears
	car.pedal = 0.7
	car.auto_gear = 2
	var/changes = 0
	for(var/i in 1 to 40)
		car.speed_frac = i % 2 ? 0.3 : 0.37
		var/was = car.auto_gear
		car.shift_time = -1000
		car.update_auto_gear()
		if(car.auto_gear != was)
			changes++
	TEST_ASSERT(changes <= 1, "An automatic box hunted between gears [changes] times as the speed wavered")

	// A gear going in eases the drive off, and a manual's clutch cuts it harder
	car.speed_frac = 0.3
	car.pedal = 1
	car.auto_gear = 2
	car.shift_time = world.time
	car.shift_until = 0
	car.rpm = 3500
	car.rpm_time = world.time
	var/free_gain = car.get_next_speed_frac(TRUE) ** 2 - 0.09
	car.shift_until = world.time + VEHICLE_SHIFT_TIME
	car.shift_clutch = FALSE
	var/shifting_gain = car.get_next_speed_frac(TRUE) ** 2 - 0.09
	car.shift_clutch = TRUE
	var/clutch_gain = car.get_next_speed_frac(TRUE) ** 2 - 0.09
	TEST_ASSERT(free_gain > 0 && shifting_gain < free_gain && clutch_gain < shifting_gain, "A gear change did not ease off the drive: [free_gain], [shifting_gain], [clutch_gain]")
	car.shift_until = 0

	// The engine drags harder the faster it spins, and a torque converter passes on less of it than a clutch
	car.manual_mode = TRUE
	car.manual_gear = 2
	car.rpm = 1000
	var/drag_low = car.get_decel()
	car.rpm = 5000
	var/drag_high = car.get_decel()
	car.manual_mode = FALSE
	var/drag_auto = car.get_decel()
	TEST_ASSERT(drag_high > drag_low, "The engine did not drag harder at high revs")
	TEST_ASSERT(drag_auto < drag_high, "An automatic box engine braked as hard as a manual")

	// A manual box in too tall a gear for the speed lugs and pulls weakly
	car.speed_frac = 0.15
	car.rpm = 3000
	car.auto_gear = 4
	car.shift_time = world.time
	var/auto_gain = car.get_next_speed_frac(TRUE) ** 2 - 0.0225
	car.manual_mode = TRUE
	car.manual_gear = 4
	var/lug_gain = car.get_next_speed_frac(TRUE) ** 2 - 0.0225
	TEST_ASSERT(lug_gain > 0 && lug_gain < auto_gain * 0.6, "A manual box in top gear at a crawl did not lug: [lug_gain] against [auto_gain]")
	car.manual_mode = FALSE

	// Going back on the pedal while rolling picks up at the speed the vehicle is doing rather than asking for a crawl
	car.speed_frac = 0.49
	car.pedal = 0
	TEST_ASSERT(abs(car.get_pedal_after_step() - 0.7) < 0.001, "Going back on the pedal at speed asked for [car.get_pedal_after_step()] rather than the speed already held")
	car.pedal = 0
	car.speed_frac = 0
	car.rpm = VEHICLE_IDLE_RPM
	car.come_to_rest()
	TEST_ASSERT_EQUAL(car.get_gear_number(), 1, "An automatic box did not drop back to first at a standstill")

	// A manual box stalls in too tall a gear from rest, and wears the engine when dropped too low at speed
	TEST_ASSERT(car.toggle_manual(driver), "The gearbox did not switch to manual")
	TEST_ASSERT(car.set_manual_gear(4, driver) && car.stalls_on_pull_away(), "A manual box in top gear from rest would not stall")
	TEST_ASSERT(car.set_manual_gear(1, driver) && !car.stalls_on_pull_away(), "A manual box in first gear from rest would stall")
	car.speed_frac = 0.9
	car.last_drive_time = world.time
	car.set_manual_gear(2, driver)
	car.rpm_time = 0
	TEST_ASSERT(world.time < car.rev_until && car.get_rpm() >= VEHICLE_REDLINE_RPM * 0.75, "Dropping a gear at speed did not scream the engine")
	car.speed_frac = 0
	car.toggle_manual(driver)

	car.engine_noise(TRUE)
	car.idle_shudder()

	// The engine keeps two channels of its own so its note can be retuned as the revs move, and gives them back when it stops
	TEST_ASSERT_EQUAL(length(car.engine_channels), 2, "A running engine did not keep its own sound channels")
	car.stop_engine()
	TEST_ASSERT(!length(car.engine_channels) && !SSsounds.using_channels_by_datum[car], "A stopped engine kept its sound channels")
	TEST_ASSERT(car.start_engine(driver), "The engine did not start again")

	// With nobody at the wheel the lever drops into Park, and the engine keeps idling
	car.set_gear(VGEAR_DRIVE)
	car.mob_exit(driver, TRUE)
	TEST_ASSERT(car.engine_on && car.gear == VGEAR_PARK, "The driver leaving did not park the vehicle with the engine idling")

	// Neutral is left alone so the vehicle can be pushed, and a manual box stays in its gear
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.set_gear(VGEAR_NEUTRAL, driver), "The driver could not climb back in and shift to Neutral")
	car.mob_exit(driver, TRUE)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_NEUTRAL, "Leaving a vehicle in Neutral put it in Park")
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.toggle_manual(driver) && car.set_manual_gear(1, driver), "The driver could not take a manual box into first")
	car.mob_exit(driver, TRUE)
	TEST_ASSERT(car.gear == VGEAR_DRIVE && car.manual_gear == 1, "Leaving a manual box in gear changed its gear")
	car.manual_mode = FALSE
	car.gear = VGEAR_PARK

	var/obj/vehicle/sealed/modular/car/pickup/pickup = allocate(/obj/vehicle/sealed/modular/car/pickup, here)
	TEST_ASSERT(pickup.has_transmission, "A pickup has no gearbox")
	var/obj/vehicle/sealed/modular/vertibird/bird = allocate(/obj/vehicle/sealed/modular/vertibird, here)
	TEST_ASSERT(!bird.has_transmission && !bird.set_gear(VGEAR_PARK), "A vertibird was given a gearbox")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/shift_up in pickup.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "A geared vehicle has no shift control")
	TEST_ASSERT(!(/datum/action/vehicle/sealed/modular/shift_up in bird.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]), "A vertibird was given a shift control")

/datum/unit_test/modular_vehicle_engine_switch/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/turf/near = locate(here.x + 1, here.y, here.z)
	var/turf/far = locate(here.x + 4, here.y, here.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/neighbour = allocate(/mob/living/carbon/human, near)
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human, far)
	car.add_fuel(/datum/reagent/fuel, 100)
	car.mob_enter(driver, TRUE)
	car.mob_enter(rider, TRUE)
	car.start_engine(driver)
	TEST_ASSERT(!car.get_engine_stop_blocker(driver), "The driver could not switch the engine off")
	TEST_ASSERT(car.get_engine_stop_blocker(rider), "A passenger could switch the engine off")
	TEST_ASSERT(car.get_engine_stop_blocker(stranger), "Somebody across the road could switch the engine off")
	TEST_ASSERT(!car.get_engine_stop_blocker(neighbour), "Somebody standing next to the vehicle could not switch the engine off")

/datum/unit_test/modular_vehicle_windows/Run()
	var/obj/vehicle/sealed/modular/unit_test/cabin/car = allocate(/obj/vehicle/sealed/modular/unit_test/cabin)
	var/mob/living/carbon/human/outsider = allocate(/mob/living/carbon/human)
	var/datum/vehicle_part/window/window = car.get_part_at(0, 0, VPART_SLOT_WINDOW)
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/windows in car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "A vehicle with windows cannot roll them")
	TEST_ASSERT(car.enclosed && !window.open, "A new cabin did not start sealed with its windows up")

	TEST_ASSERT(car.toggle_windows() && window.open, "Rolling the windows did not lower them")
	TEST_ASSERT(!car.enclosed && car.has_open_entry(), "A lowered window left the cabin sealed")
	TEST_ASSERT(!car.get_enter_blocker(outsider, outsider), "A lowered window did not let somebody reach in")
	TEST_ASSERT(!car.toggle_windows() && !window.open, "Rolling the windows again did not raise them")
	TEST_ASSERT(car.enclosed && !car.has_open_entry(), "Raising the windows did not seal the cabin")

	window.take_damage(window.max_integrity)
	TEST_ASSERT(!window.set_open(TRUE) && !window.open, "A smashed window could be rolled down")
	TEST_ASSERT(window.is_open() && !car.enclosed, "A smashed window did not count as open")

/// Shots out of a vehicle need an open window or door on the shooter's own side, and shots in reach whoever is exposed
/datum/unit_test/modular_vehicle_combat/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 4, run_loc_bottom_left.y + 4, run_loc_bottom_left.z)
	var/turf/left_side = locate(here.x - 2, here.y, here.z)
	var/turf/right_side = locate(here.x + 2, here.y, here.z)
	var/turf/ahead = locate(here.x, here.y + 2, here.z)
	var/obj/vehicle/sealed/modular/unit_test/cabin/car = allocate(/obj/vehicle/sealed/modular/unit_test/cabin, here)
	car.setDir(NORTH)
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(rider, TRUE), "The rider could not board")
	car.close_doors_for_travel()
	var/datum/vehicle_part/seat/seat = car.get_seat_of(rider)
	var/datum/vehicle_part/window/window = car.get_part_at(0, 0, VPART_SLOT_WINDOW)
	TEST_ASSERT(seat && seat.is_driver_seat(), "The rider was not at the wheel")
	TEST_ASSERT_EQUAL(car.get_seat_side(seat), -1, "The driver of a left-hand seat was not on the left")

	TEST_ASSERT(!car.is_seat_exposed(seat), "A sealed seat was exposed")
	TEST_ASSERT(car.get_fire_blocker(rider, ahead), "Somebody shot out of a sealed cabin")

	window.set_open(TRUE)
	TEST_ASSERT(car.is_seat_exposed(seat), "A seat behind a lowered window was not exposed")
	TEST_ASSERT(!car.get_fire_blocker(rider, left_side), "A shooter could not fire out of their own window")
	TEST_ASSERT(!car.get_fire_blocker(rider, ahead), "A shooter could not fire straight ahead through their window")
	TEST_ASSERT(car.get_fire_blocker(rider, right_side), "A shooter fired through the cabin to the far side")

	var/obj/item/projectile/shot = allocate(/obj/item/projectile)
	shot.def_zone = BODY_ZONE_CHEST
	shot.Angle = 90 // travelling east, so it came from the left
	var/hit_from_left = FALSE
	for(var/attempt in 1 to 40)
		hit_from_left ||= (car.get_bullet_occupant(shot) == rider)
	TEST_ASSERT(hit_from_left, "A rolled down window never let a shot reach the driver")
	shot.Angle = 270 // from the right, through solid panels
	for(var/attempt in 1 to 40)
		TEST_ASSERT(car.get_bullet_occupant(shot) != rider, "A shot reached the driver through the far side of the cabin")
	window.set_open(FALSE)
	shot.Angle = 90
	for(var/attempt in 1 to 40)
		TEST_ASSERT(car.get_bullet_occupant(shot) != rider, "A shot reached the driver through a raised window")

	var/obj/vehicle/sealed/modular/unit_test/open_frame = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(open_frame.mob_enter(gunner, TRUE), "The gunner could not board the open frame")
	TEST_ASSERT(!open_frame.get_fire_blocker(gunner, ahead), "A vehicle with no shell restricted fire")
	qdel(shot)

/// A pistol that notes that it was clicked at something, so a test can tell the click got as far as the weapon
/obj/item/gun/ballistic/automatic/pistol/ninemil/unit_test_clicked
	var/clicked_at

/obj/item/gun/ballistic/automatic/pistol/ninemil/unit_test_clicked/afterattack(atom/target, mob/living/user, flag, params)
	clicked_at = target

/// Drive-bys: a click from a seat reaches the weapon in hand, and a troop truck's open bed shoots out over its own side
/datum/unit_test/modular_vehicle_driveby/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 4, run_loc_bottom_left.y + 4, run_loc_bottom_left.z)
	var/turf/left_side = locate(here.x - 2, here.y, here.z)
	var/turf/right_side = locate(here.x + 2, here.y, here.z)
	var/obj/vehicle/sealed/modular/truck/ncr/truck = allocate(/obj/vehicle/sealed/modular/truck/ncr, here)
	truck.setDir(NORTH)
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(truck.mob_enter(rider, TRUE), "The rider could not board the truck")
	var/datum/vehicle_part/seat/bench = truck.get_part_at(0, 0, VPART_SLOT_SEAT)
	TEST_ASSERT(bench && istype(bench, /datum/vehicle_part/seat/troop), "The truck has no troop bench at the back")
	TEST_ASSERT(truck.change_seat(rider, bench), "The rider could not move to the bench")
	truck.close_doors_for_travel()
	TEST_ASSERT(truck.is_seat_exposed(bench), "The open bed of the truck was boxed in")
	TEST_ASSERT(!truck.get_fire_blocker(rider, left_side), "A trooper could not shoot out over the side of the truck")
	TEST_ASSERT(truck.get_fire_blocker(rider, right_side), "A trooper fired through the whole truck to the far side")
	var/datum/vehicle_part/seat/cab_seat = truck.get_part_at(1, 3, VPART_SLOT_SEAT)
	TEST_ASSERT(cab_seat && !truck.is_seat_exposed(cab_seat), "A cab seat with its window up was exposed")

	var/obj/item/gun/ballistic/automatic/pistol/ninemil/unit_test_clicked/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol/ninemil/unit_test_clicked)
	TEST_ASSERT(rider.put_in_hands(pistol), "The trooper could not hold the pistol")
	TEST_ASSERT(truck.AllowClick(), "The clicks of somebody inside a vehicle were shut out")
	rider.ClickOn(left_side)
	TEST_ASSERT_EQUAL(pistol.clicked_at, left_side, "A click at something outside never reached the pistol in hand")

/// Sets a car up as if it were doing a fraction of its top speed, which is 50 mph with a movedelay of 2
/datum/unit_test/proc/set_car_speed(obj/vehicle/sealed/modular/car, delay, frac = 1)
	car.movedelay = delay
	car.speed_frac = frac
	car.last_drive_time = world.time
	car.last_drive_delay = 20
	car.last_travel_dir = NORTH

/// Anybody in the way of a vehicle at speed is hit and flung, the vehicle ploughs on slower, and nobody aboard is touched
/datum/unit_test/modular_vehicle_runover/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/turf/ahead = locate(here.x, here.y + 1, here.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.mob_enter(passenger, TRUE) && car.start_engine(driver), "The crew could not get going")
	car.setDir(NORTH)
	driver.a_intent = INTENT_HELP
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, ahead)

	// At a crawl, with no intent to hurt, nobody is hit
	set_car_speed(car, 25)
	TEST_ASSERT(car.get_speed_mph() < VEHICLE_RUNOVER_MPH, "The crawl was not slow enough for the test")
	TEST_ASSERT(!car.run_over(victim, driver) && !car.plowed, "A crawling vehicle on help intent hit somebody")
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 0, "A crawling vehicle hurt somebody")
	car.next_ram_time = 0

	set_car_speed(car, 2)
	var/fast = car.get_speed_mph()
	TEST_ASSERT(fast >= VEHICLE_RUNOVER_THROW_MPH, "The speed was not enough to throw somebody")
	TEST_ASSERT(!car.run_over(driver, driver) && !car.run_over(passenger, driver), "A vehicle ran over its own crew")
	TEST_ASSERT(car.run_over(victim, driver), "A vehicle at speed did not hit somebody in the way")
	TEST_ASSERT(car.plowed, "Running somebody over did not mark the vehicle as ploughing through")
	var/hurt = victim.getBruteLoss()
	TEST_ASSERT(hurt > 0, "Somebody who was run over took no damage")
	TEST_ASSERT(car.speed_frac < 1 && car.speed_frac > 0, "Ploughing through somebody did not slow the vehicle without stopping it")
	TEST_ASSERT_EQUAL(driver.getBruteLoss() + passenger.getBruteLoss(), 0, "A run over hurt the crew")
	TEST_ASSERT(car.obj_integrity < car.max_integrity, "Hitting somebody left the vehicle unmarked")

	// The harder it goes, the harder it hits
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, ahead)
	car.next_ram_time = 0
	set_car_speed(car, 2, 0.5)
	TEST_ASSERT(car.run_over(second, driver), "A vehicle at half speed did not hit somebody")
	TEST_ASSERT(second.getBruteLoss() < hurt, "A slower hit was as hard as a faster one")

	// Somebody lying where the vehicle rolls is run over without being in the way
	var/mob/living/carbon/human/lying = allocate(/mob/living/carbon/human, here)
	lying.DefaultCombatKnockdown(100)
	car.next_ram_time = 0
	set_car_speed(car, 2)
	car.run_over_prone()
	TEST_ASSERT(lying.getBruteLoss() > 0, "A vehicle rolled over somebody lying under it without hurting them")

/// A crash hurts the vehicle and those aboard by how fast it was going, a seatbelt takes most of it and keeps them in, and
/// those with none on are thrown out at speed
/datum/unit_test/modular_vehicle_collision/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.mob_enter(passenger, TRUE) && car.start_engine(driver), "The crew could not get going")
	var/datum/vehicle_part/seat/passenger_seat = car.get_seat_of(passenger)
	TEST_ASSERT(passenger_seat && !passenger_seat.belted, "Somebody boarded with the seatbelt already on")

	TEST_ASSERT(car.toggle_seatbelt(passenger) && passenger_seat.belted, "The passenger could not buckle up")
	TEST_ASSERT(car.get_exit_blocker(passenger), "A belted passenger could climb out")
	TEST_ASSERT(!car.get_exit_blocker(driver), "An unbelted driver was kept in")

	var/start_integrity = car.obj_integrity
	car.crash_impact(VEHICLE_CRASH_MPH - 1, NORTH)
	TEST_ASSERT(car.obj_integrity == start_integrity && !driver.getBruteLoss(), "A gentle bump did damage")

	car.crash_impact(VEHICLE_EJECT_MPH - 5, NORTH)
	TEST_ASSERT(car.obj_integrity < start_integrity, "A crash did not damage the vehicle")
	TEST_ASSERT(driver.getBruteLoss() > 0 && passenger.getBruteLoss() > 0, "A crash did not hurt everybody aboard")
	TEST_ASSERT(passenger.getBruteLoss() < driver.getBruteLoss(), "A seatbelt did not soften the crash")
	TEST_ASSERT(car.is_occupant(driver) && car.is_occupant(passenger), "A crash below ejecting speed threw somebody out")

	var/mild_integrity = car.obj_integrity
	car.crash_impact(VEHICLE_EJECT_MPH + 15, NORTH)
	TEST_ASSERT(car.obj_integrity < mild_integrity, "A hard crash did not do more damage")
	TEST_ASSERT(!car.is_occupant(driver), "An unbelted driver stayed in through a hard crash")
	TEST_ASSERT(car.is_occupant(passenger), "A belted passenger was thrown out")

	// A real stop reads the speed before it is lost. It is a moderate one on a repaired vehicle, so no seat gives way under the passenger.
	for(var/datum/vehicle_part/part in car.parts)
		part.repair(1000)
	set_car_speed(car, 2, 0.4)
	var/crashing_speed = car.get_speed_mph()
	var/before_stop = car.obj_integrity
	car.crash_stop()
	TEST_ASSERT(car.obj_integrity < before_stop, "Stopping at [crashing_speed] mph did no damage")
	TEST_ASSERT_EQUAL(car.speed_frac, 0, "A crash left the vehicle with speed")

	// The crashes land on random limbs, and a passenger who is knocked about can't work the buckle
	passenger.fully_heal(TRUE)
	TEST_ASSERT(car.toggle_seatbelt(passenger) && !passenger_seat.belted, "The passenger could not unbuckle: seat=[car.get_seat_of(passenger)] incap=[passenger.incapacitated()] stat=[passenger.stat] brute=[passenger.getBruteLoss()] burn=[passenger.getFireLoss()] stun=[passenger.IsStun()] kd=[passenger.IsKnockdown()] blazing=[car.blazing] qdel=[QDELETED(car)]")
	TEST_ASSERT(!car.get_exit_blocker(passenger), "An unbuckled passenger was kept in")
	car.toggle_seatbelt(passenger)
	TEST_ASSERT(car.mob_exit(passenger, TRUE) && !passenger_seat.belted, "Leaving a seat left the seatbelt fastened for the next rider")

/// Vehicle against vehicle: the closing speed counts both, the lighter one takes the worst of it, a glancing blow from
/// something heavy enough spins the other round, a heavy one shoves a light one aside, and a pair can't collide twice at once
/datum/unit_test/modular_vehicle_ram/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 1, run_loc_bottom_left.z)
	var/turf/ahead = locate(here.x, here.y + 1, here.z)
	var/obj/vehicle/sealed/modular/unit_test/rammer = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/vehicle/sealed/modular/unit_test/target = allocate(/obj/vehicle/sealed/modular/unit_test, ahead)
	rammer.setDir(NORTH)
	target.setDir(NORTH)

	// Head on adds the speeds, a vehicle ahead going the same way takes its own off
	set_car_speed(rammer, 2)
	TEST_ASSERT(abs(rammer.get_closing_speed(target) - 50) < 0.5, "Ramming something at a standstill did not close at its own speed")
	set_car_speed(target, 2, 0.6)
	TEST_ASSERT(abs(rammer.get_closing_speed(target) - 20) < 0.5, "A vehicle ahead going the same way did not take its speed off the closing speed")
	target.last_travel_dir = SOUTH
	TEST_ASSERT(abs(rammer.get_closing_speed(target) - 80) < 0.5, "Meeting head on did not add the two speeds")
	target.speed_frac = 0
	target.last_travel_dir = NORTH

	// The lighter vehicle takes the worst of it, and a heavy one carries on
	rammer.total_mass = 600
	target.total_mass = 200
	TEST_ASSERT(target.get_crash_share(rammer.total_mass) > rammer.get_crash_share(target.total_mass), "The lighter vehicle did not take the bigger share")
	var/rammer_start = rammer.obj_integrity
	var/target_start = target.obj_integrity
	TEST_ASSERT(rammer.collide_with_vehicle(target), "A collision between two vehicles was not dealt with")
	var/rammer_lost = rammer_start - rammer.obj_integrity
	var/target_lost = target_start - target.obj_integrity
	TEST_ASSERT(target_lost > rammer_lost, "The lighter vehicle did not take more damage ([target_lost] against [rammer_lost])")
	TEST_ASSERT(target_lost > 0, "A hard ram did no damage")
	TEST_ASSERT_EQUAL(target.y, here.y + 2, "A heavy vehicle did not shove a light one aside")
	TEST_ASSERT(rammer.plowed && !rammer.collision_handled, "Shoving something aside still counted as hitting a wall")
	TEST_ASSERT(target.spin_until <= world.time, "A hit from behind spun the other vehicle")

	// The same two can't collide again straight away
	var/after_first = target.obj_integrity
	TEST_ASSERT(rammer.collide_with_vehicle(target), "A repeat collision was passed on to the ordinary stop")
	TEST_ASSERT_EQUAL(target.obj_integrity, after_first, "The same collision was counted twice")

	// A glancing blow at speed spins the other round, but not one from behind or head on, and not from something too light
	target.forceMove(ahead)
	rammer.total_mass = 400
	target.total_mass = 400
	rammer.next_collision_time = 0
	target.next_collision_time = 0
	target.setDir(EAST)
	target.spin_until = 0
	set_car_speed(rammer, 2)
	target.speed_frac = 0
	rammer.collide_with_vehicle(target)
	TEST_ASSERT(target.spin_until > world.time, "A side on hit at speed did not spin the other vehicle")

	target.forceMove(ahead)
	rammer.next_collision_time = 0
	target.next_collision_time = 0
	target.spin_until = 0
	target.setDir(SOUTH)
	set_car_speed(rammer, 2)
	rammer.collide_with_vehicle(target)
	TEST_ASSERT(target.spin_until <= world.time, "A head on hit spun the other vehicle")

	target.forceMove(ahead)
	rammer.next_collision_time = 0
	target.next_collision_time = 0
	target.setDir(EAST)
	rammer.total_mass = 100
	set_car_speed(rammer, 2)
	rammer.collide_with_vehicle(target)
	TEST_ASSERT(target.spin_until <= world.time, "A light vehicle spun a much heavier one")

	// A slow touch spins nothing
	target.forceMove(ahead)
	rammer.next_collision_time = 0
	target.next_collision_time = 0
	rammer.total_mass = 400
	set_car_speed(rammer, 2, 0.2)
	rammer.collide_with_vehicle(target)
	TEST_ASSERT(target.spin_until <= world.time, "A slow touch spun the other vehicle")

	// A vehicle being towed is left to the ordinary stop
	rammer.next_collision_time = 0
	target.next_collision_time = 0
	rammer.collision_handled = FALSE
	rammer.towing = target
	TEST_ASSERT(!rammer.collide_with_vehicle(target) && !rammer.collision_handled, "A towed vehicle was treated as a collision")
	rammer.towing = null

	// A collision that has been dealt with doesn't crash the vehicle a second time against the same thing
	rammer.collision_handled = TRUE
	set_car_speed(rammer, 2)
	var/before_stop = rammer.obj_integrity
	rammer.crash_stop()
	TEST_ASSERT_EQUAL(rammer.obj_integrity, before_stop, "A handled collision still crashed the vehicle into the stop")
	TEST_ASSERT(!rammer.collision_handled, "The handled collision was not cleared")

/// Spike strips and caltrops: laid once to a tile, they puncture the tyres of a vehicle that rolls over them and wear out,
/// a vehicle drops them behind it from its trunk or the driver's hands, and they can be gathered up again
/datum/unit_test/modular_vehicle_road_hazards/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/item/road_hazard/spikes/kit = new(here)
	var/obj/structure/road_hazard/spikes/strip = kit.lay(here, null)
	TEST_ASSERT(istype(strip), "A spike strip would not lay on a clear tile")
	var/obj/item/road_hazard/spikes/extra = new(here)
	TEST_ASSERT(!extra.lay(here, null), "A second strip was laid on the same tile")

	// A fast vehicle has its front tyres burst, and the strip is worn down
	set_car_speed(car, 2)
	TEST_ASSERT_EQUAL(car.count_flat_tyres(), 0, "The test car started with a flat tyre")
	var/charges = strip.charges
	car.hit_road_hazards()
	TEST_ASSERT_EQUAL(car.count_flat_tyres(), 2, "A strip did not burst the two front tyres")
	for(var/datum/vehicle_part/wheel/wheel in car.get_front_wheels())
		TEST_ASSERT(wheel.is_flat(), "A front tyre was left holding air after a strip")
	TEST_ASSERT_EQUAL(strip.charges, charges - 1, "A strip was not worn down by the vehicle that crossed it")

	// Rolling on over the same strip goes for the tyres that are left, and skips the ones that are already flat
	car.hit_road_hazards()
	TEST_ASSERT_EQUAL(car.count_flat_tyres(), 4, "A strip did not go on to the rear tyres")
	TEST_ASSERT_EQUAL(strip.charges, charges - 2, "A strip was not worn down again by the rear tyres")
	strip.charges = 3
	car.hit_road_hazards()
	TEST_ASSERT_EQUAL(strip.charges, 3, "A strip was spent on tyres that were already flat")

	// At a crawl a strip only punctures, so the tyre leaks instead of bursting
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		wheel.on_repair()
	set_car_speed(car, 2, 0.2)
	strip.catch_vehicle(car)
	for(var/datum/vehicle_part/wheel/wheel in car.get_front_wheels())
		TEST_ASSERT(wheel.leak > 0 && !wheel.is_flat(), "A slow roll over a strip burst a tyre instead of puncturing it")

	// A strip that is used up is gone
	strip.charges = 1
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		wheel.on_repair()
	strip.catch_vehicle(car)
	TEST_ASSERT(QDELETED(strip), "A used up strip was left on the road")

	// Caltrops catch fewer tyres, and only puncture
	var/obj/item/road_hazard/caltrops/bag = new(here)
	var/obj/structure/road_hazard/caltrops/scatter = bag.lay(here, null)
	scatter.catch_chance = 100
	scatter.wheel_hits = 1
	set_car_speed(car, 2)
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		wheel.on_repair()
	TEST_ASSERT_EQUAL(scatter.catch_vehicle(car), 1, "Caltrops caught more tyres than they can")
	TEST_ASSERT_EQUAL(car.count_flat_tyres(), 1, "Caltrops did not puncture a tyre")
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		TEST_ASSERT(!wheel.is_flat(), "Caltrops burst a tyre outright")
	qdel(scatter)

	// A vehicle drops one behind it from the driver's hands, or from the trunk
	var/turf/start = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/pickup = allocate(/obj/vehicle/sealed/modular/unit_test, start)
	TEST_ASSERT(pickup.install_part(new /datum/vehicle_part/cargo(1, 0)), "The trunk could not be installed")
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, start)
	TEST_ASSERT(pickup.mob_enter(driver, TRUE), "The driver could not board")
	pickup.last_travel_dir = NORTH
	var/turf/behind = locate(start.x, start.y - 1, start.z)
	TEST_ASSERT(!pickup.drop_hazard(driver), "A vehicle with nothing to drop dropped something")
	var/datum/vehicle_part/cargo/trunk = pickup.get_cargo_part()
	var/obj/item/road_hazard/stored = new(trunk.holder)
	TEST_ASSERT_EQUAL(pickup.find_hazard(driver), stored, "A hazard in the trunk was not found")
	TEST_ASSERT(pickup.drop_hazard(driver), "A hazard in the trunk was not dropped")
	TEST_ASSERT(locate(/obj/structure/road_hazard) in behind, "A dropped hazard did not land behind the vehicle")
	TEST_ASSERT(!(locate(/obj/structure/road_hazard) in start), "A hazard landed under the vehicle that dropped it")
	TEST_ASSERT(!length(trunk.holder.contents), "A dropped hazard stayed in the trunk")

/// Winds the road wheels as if the driver had held a steering key for that many deciseconds, since no time passes in a test
/datum/unit_test/modular_vehicle_driving/proc/turn_wheel(obj/vehicle/sealed/modular/car, steer_key, time)
	car.hold_wheel(steer_key)
	car.steer_time = world.time - time
	car.steer_hold_until = world.time

/// Real steps: the pedal, steering by angle, braking, reversing without turning round and rolling on
/datum/unit_test/modular_vehicle_driving/Run()
	var/turf/here = locate(run_loc_bottom_left.x, run_loc_bottom_left.y, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.setDir(NORTH)
	TEST_ASSERT(car.set_gear(VGEAR_DRIVE, driver), "The driver could not select Drive")

	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not pull away in Drive")
	TEST_ASSERT_EQUAL(car.y, here.y + 1, "The vehicle did not move forwards")
	TEST_ASSERT(car.speed_frac > 0 && car.pedal > 0, "Pulling away did not build any speed or press the pedal")
	TEST_ASSERT_EQUAL(car.dir, NORTH, "Going straight turned the vehicle")

	// Left and right wind the road wheels over time, whichever way the vehicle faces, and the nose swings by the arc they give
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTHEAST), "The vehicle would not steer")
	TEST_ASSERT_EQUAL(car.get_wheel_angle(), 0, "The wheel turned before any time had passed")
	turn_wheel(car, 1, 5)
	var/lock = car.get_steer_lock()
	var/angle = car.get_wheel_angle()
	TEST_ASSERT(angle > 0 && angle < lock && abs(angle - VEHICLE_STEER_WIND * 0.5) < 0.1, "Half a second of the right key did not wind the wheel to the right at the steady rate, it is at [angle] degrees")
	var/list/first_plan = car.plan_steer_step()
	TEST_ASSERT_EQUAL(car.get_wheel_angle(), angle, "Planning a step moved the wheel")
	var/first_len = (first_plan[1] in GLOB.diagonals) ? SQRT_2 : 1
	TEST_ASSERT(abs(first_plan[5] - car.get_yaw_per_tile(angle) * first_len) < 0.001, "A tile did not swing the nose by the arc the wheel angle gives for its length: [first_plan[5]] degrees")
	TEST_ASSERT(first_plan[5] > 0 && first_plan[5] < 36, "A tile of steering did not swing the nose a little")
	TEST_ASSERT_EQUAL(car.dir, NORTH, "The nose snapped round before the wheel had turned far")
	// A key held between tiles is not another tile
	car.lastmove = world.time - car.movedelay
	TEST_ASSERT(!car.vehicle_move(NORTHEAST), "The vehicle took a second step before its speed allowed")
	var/tiles = 1
	while(car.dir != EAST && tiles < 12)
		var/before = car.get_nose_angle()
		turn_wheel(car, 1, 2)
		car.lastmove = world.time - 1000
		TEST_ASSERT(car.vehicle_move(NORTHEAST), "The vehicle would not keep steering")
		var/most = car.get_yaw_per_tile(VEHICLE_STEER_MAX_ANGLE) * ((car.last_travel_dir in GLOB.diagonals) ? SQRT_2 : 1)
		var/swing = car.get_nose_angle() - before
		TEST_ASSERT(swing > 0 && swing <= most + 0.01, "The nose swung [swing] degrees in a tile, more than full lock gives over it")
		tiles++
	// The sprites only face the four compass points, so the dir never goes diagonal and the sprite leans the rest
	TEST_ASSERT_EQUAL(car.dir, EAST, "A held key did not bring the nose round")
	TEST_ASSERT(tiles >= 2, "The nose snapped round in a single tile")
	TEST_ASSERT(car.get_nose_angle() >= 45, "The sprite turned before the nose was past halfway")
	// Let go of the key and the wheels straighten over a moment, the nose still swinging a little as they do
	var/wound_nose = car.get_nose_angle()
	var/wound_angle = car.get_wheel_angle()
	car.hold_wheel(0)
	car.steer_time = world.time - 2
	TEST_ASSERT(car.get_wheel_angle() > 0 && car.get_wheel_angle() < wound_angle, "The wheels did not straighten gradually once the key was let go")
	car.commit_steer_step(car.plan_steer_step())
	TEST_ASSERT(car.nose_angle > wound_nose, "The nose stopped dead the moment the key was let go")
	car.steer_time = world.time - 20
	TEST_ASSERT_EQUAL(car.get_wheel_angle(), 0, "The wheels did not straighten fully once the key was let go")
	// Left winds them the other way, wherever the nose now points
	turn_wheel(car, -1, 5)
	TEST_ASSERT(car.get_wheel_angle() < 0, "The left key did not turn the wheels to the left")
	TEST_ASSERT(car.plan_steer_step()[2] < car.nose_angle, "The left key did not swing the nose to the left")
	// The lock narrows as the vehicle speeds up, and the wheels can't be held past it
	car.speed_frac = 0
	TEST_ASSERT_EQUAL(car.get_steer_lock(), VEHICLE_STEER_MAX_ANGLE, "A vehicle at rest did not have the full lock")
	car.speed_frac = 1
	TEST_ASSERT(car.get_steer_lock() < VEHICLE_STEER_MAX_ANGLE * 0.75 && car.get_steer_lock() >= VEHICLE_STEER_MIN_ANGLE, "The lock did not narrow at speed")
	TEST_ASSERT(abs(car.get_wheel_angle()) <= car.get_wheel_limit(), "The wheels stayed turned past the lock at speed")
	turn_wheel(car, -1, 20)
	TEST_ASSERT(abs(car.get_wheel_angle() + car.get_steer_lock()) < 0.01, "Holding a key at speed did not wind the wheels to the lock and stop there")
	car.speed_frac = 0
	car.centre_wheel()
	car.setDir(NORTH)
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not drive straight on")
	TEST_ASSERT_EQUAL(car.get_wheel_angle(), 0, "Driving straight turned the wheels")

	// With the wheels straight the nose is drawn onto the nearest of the eight directions, not left at an odd angle
	car.nose_angle = 93
	car.setDir(EAST)
	TEST_ASSERT_EQUAL(car.plan_steer_step()[2], 90, "A nose a few degrees off a direction was not squared up")
	car.nose_angle = 70
	car.setDir(EAST)
	var/list/align_plan = car.plan_steer_step()
	TEST_ASSERT(align_plan[2] > 70 && align_plan[2] < 90, "A nose well off a heading was not drawn gradually toward the nearest one")
	TEST_ASSERT_EQUAL(align_plan[5], 0, "Squaring up the nose counted as turning")
	// A touch on the wheel inside its play still counts as a turn: the nose heads for the next direction, and letting go finishes it
	car.centre_wheel()
	car.nose_angle = 90
	car.setDir(EAST)
	turn_wheel(car, 1, 1)
	TEST_ASSERT(abs(car.get_wheel_angle()) < VEHICLE_ALIGN_WHEEL, "A tap wound the wheel past its play")
	var/list/tap_plan = car.plan_steer_step()
	TEST_ASSERT(tap_plan[2] > 90 && tap_plan[2] <= 90 + VEHICLE_ALIGN_RATE, "A tap on the wheel did not start the nose toward the next direction")
	TEST_ASSERT_EQUAL(car.steer_target, 90 + VEHICLE_HEADING_STEP, "A tap did not set the nose heading for the next direction")
	car.commit_steer_step(tap_plan)
	car.hold_wheel(0)
	car.steer_time = world.time - 20
	var/notch_steps = 0
	while(car.nose_angle != 90 + VEHICLE_HEADING_STEP && notch_steps < 6)
		car.commit_steer_step(car.plan_steer_step())
		notch_steps++
	TEST_ASSERT_EQUAL(car.nose_angle, 90 + VEHICLE_HEADING_STEP, "Letting go after a tap did not finish the turn on the next heading")
	TEST_ASSERT(isnull(car.steer_from) && isnull(car.steer_target), "A finished turn was still being tracked")
	// A tap let go of before the next tile came, as at a crawl, still turns the nose a notch on that tile
	car.centre_wheel()
	car.nose_angle = 90
	car.setDir(EAST)
	turn_wheel(car, 1, 1)
	car.steer_hold_until = world.time - 10
	car.steer_time = world.time - 10
	TEST_ASSERT(car.plan_steer_step()[2] > 90, "A tap let go of before the next tile was lost")
	// One press is one notch, however long the key is held after
	car.centre_wheel()
	car.nose_angle = 90
	car.setDir(EAST)
	turn_wheel(car, 1, 1)
	car.commit_steer_step(car.plan_steer_step())
	notch_steps = 0
	while(car.nose_angle != 90 + VEHICLE_HEADING_STEP && notch_steps < 6)
		// Still held from the tick before, as a held key is seen every tick
		car.steer_hold_until = world.time + 1
		car.hold_wheel(1)
		car.commit_steer_step(car.plan_steer_step())
		notch_steps++
	TEST_ASSERT_EQUAL(car.nose_angle, 90 + VEHICLE_HEADING_STEP, "A key held on after a tap turned the nose more than a notch")
	TEST_ASSERT(isnull(car.steer_target), "A key held on after a tap left the nose heading further round")
	// Letting go partway round carries on to the next direction, however little or much of it was turned
	car.centre_wheel()
	car.hold_wheel(0)
	car.nose_angle = 110
	car.steer_from = 90
	car.setDir(EAST)
	TEST_ASSERT(car.plan_steer_step()[2] > 110, "Letting go early did not carry the turn on to the next direction")
	car.nose_angle = 130
	car.steer_from = 90
	car.setDir(EAST)
	TEST_ASSERT(car.plan_steer_step()[2] > 130, "Letting go just short of a direction did not finish on it")
	car.nose_angle = 80
	car.steer_from = 90
	car.setDir(EAST)
	TEST_ASSERT(car.plan_steer_step()[2] < 80, "Turning left and letting go did not carry on to the next direction to the left")
	// Swung well past a direction, letting go carries on to the next one rather than swinging back
	car.nose_angle = 155
	car.steer_from = 90
	car.setDir(SOUTH)
	TEST_ASSERT(car.plan_steer_step()[2] > 155, "Letting go well past a direction swung the nose back onto it")
	// Drift is only squared up, not mistaken for a turn
	car.nose_angle = 93
	car.steer_from = 90
	car.setDir(EAST)
	TEST_ASSERT_EQUAL(car.plan_steer_step()[2], 90, "A nose a few degrees off its heading was treated as a turn")
	car.steer_from = null
	// A tap back from between two directions goes the way it was tapped and lands on the direction it was heading for
	car.centre_wheel()
	car.nose_angle = 202.5
	car.setDir(SOUTH)
	turn_wheel(car, -1, 1)
	var/list/back_plan = car.plan_steer_step()
	TEST_ASSERT(back_plan[2] < 202.5 && back_plan[2] >= 180, "A tap to the left from south-south-west did not swing the nose back toward south")
	car.commit_steer_step(back_plan)
	car.hold_wheel(0)
	car.steer_time = world.time - 20
	var/back_steps = 0
	while(car.nose_angle != 180 && back_steps < 6)
		car.commit_steer_step(car.plan_steer_step())
		back_steps++
	TEST_ASSERT_EQUAL(car.nose_angle, 180, "A tap back from south-south-west did not finish on south")
	// Straight wheels bring any heading onto one of the eight directions within a few tiles, however it was left
	for(var/start in list(43, 203, 22.5, 67.5, 112.5, 337))
		car.centre_wheel()
		car.steer_hold = 0
		car.nose_angle = start
		car.setDir(car.get_facing_for(start))
		var/settle_steps = 0
		while(car.nose_angle % VEHICLE_ALIGN_STEP && settle_steps < 6)
			car.commit_steer_step(car.plan_steer_step())
			settle_steps++
		TEST_ASSERT_EQUAL(car.nose_angle % VEHICLE_ALIGN_STEP, 0, "A nose left at [start] degrees was not squared up onto a direction within a few tiles")
	// A tap from long ago does not turn the nose a notch when it is next squared up
	car.centre_wheel()
	car.hold_wheel(1)
	car.steer_hold_until = world.time - 5
	car.steer_tap_until = world.time - 1
	car.nose_angle = 43
	car.setDir(NORTH)
	TEST_ASSERT_EQUAL(car.plan_steer_step()[2], 45, "A tap from long ago turned the nose past the nearest direction")
	TEST_ASSERT_EQUAL(car.steer_tap, 0, "A tap from long ago was kept")
	// Holding one way and tapping the other as the key comes up stops the turn on the heading just passed, not back where it began
	car.centre_wheel()
	car.nose_angle = 120
	car.steer_from = 90
	car.setDir(EAST)
	turn_wheel(car, -1, 0)
	var/list/counter_plan = car.plan_steer_step()
	TEST_ASSERT(counter_plan[2] < 120 && counter_plan[2] >= 90, "A tap against a released turn did not stop it")
	car.commit_steer_step(counter_plan)
	car.hold_wheel(0)
	var/counter_steps = 0
	while(!isnull(car.steer_target) && counter_steps < 6)
		car.commit_steer_step(car.plan_steer_step())
		counter_steps++
	TEST_ASSERT_EQUAL(car.nose_angle, 90, "A tap against a released turn did not settle on the heading just passed")
	// A diagonal tile into something solid slides along it on the straight step nearest the heading, and keeps the error in check.
	// The leant body reaches well into the tiles beside it, so the posts stand where only the step they are meant to block meets them.
	car.centre_wheel()
	var/turf/middle = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	car.forceMove(middle)
	car.nose_angle = 202.5
	car.setDir(SOUTH)
	var/obj/post = allocate(/obj, locate(middle.x - 2, middle.y - 1, middle.z))
	post.density = TRUE
	var/list/slid = car.slide_steer_step(list(SOUTHWEST, 202.5, 0.2, 0.3, 0))
	TEST_ASSERT_EQUAL(slid[1], SOUTH, "A blocked diagonal did not slide onto the straight step nearer the heading")
	TEST_ASSERT(abs(slid[3]) <= 1 && abs(slid[4]) <= 1, "Sliding let the error build up past a tile")
	var/obj/south_post = allocate(/obj, locate(middle.x - 1, middle.y - 1, middle.z))
	south_post.density = TRUE
	slid = car.slide_steer_step(list(SOUTHWEST, 202.5, 0, 0, 0))
	TEST_ASSERT_EQUAL(slid[1], WEST, "A diagonal with the nearer straight step also blocked did not try the other one")
	var/obj/west_post = allocate(/obj, locate(middle.x - 2, middle.y, middle.z))
	west_post.density = TRUE
	slid = car.slide_steer_step(list(SOUTHWEST, 202.5, 0, 0, 0))
	TEST_ASSERT_EQUAL(slid[1], SOUTHWEST, "A diagonal boxed in on every side was changed")
	qdel(post)
	qdel(south_post)
	qdel(west_post)
	slid = car.slide_steer_step(list(SOUTHWEST, 202.5, 0, 0, 0))
	TEST_ASSERT_EQUAL(slid[1], SOUTHWEST, "A clear diagonal was not left alone")
	// Pressed against something with the nose between two directions, the gas swings it onto one with a clear tile ahead
	car.centre_wheel()
	car.speed_frac = 0
	car.nose_angle = 43
	car.setDir(NORTH)
	var/obj/north_post = allocate(/obj, locate(car.x, car.y + 2, car.z))
	north_post.density = TRUE
	TEST_ASSERT(car.get_hitbox_blocker(get_step(car, NORTH), 43) || car.get_hitbox_blocker(get_step(car, NORTHEAST), 43), "A vehicle at 43 degrees could drive on past the post meant to jam it")
	TEST_ASSERT(car.swing_off_obstacle(43), "A vehicle jammed against something at 43 degrees did not swing")
	TEST_ASSERT_EQUAL(car.nose_angle, 45, "A vehicle jammed at 43 degrees did not swing onto the clear direction beside it")
	car.nose_angle = 43
	car.setDir(NORTH)
	var/obj/east_post = allocate(/obj, get_step(car, NORTHEAST))
	east_post.density = TRUE
	TEST_ASSERT(!car.swing_off_obstacle(43), "A vehicle swung onto a direction that was also blocked")
	TEST_ASSERT_EQUAL(car.nose_angle, 43, "A vehicle with nowhere to swing turned anyway")
	qdel(north_post)
	qdel(east_post)
	car.nose_angle = 90
	car.setDir(EAST)
	TEST_ASSERT(!car.swing_off_obstacle(90), "A vehicle square on a direction was swung off it")
	// A vehicle that stops sits square on a direction
	car.centre_wheel()
	car.nose_angle = 100
	car.setDir(EAST)
	car.come_to_rest()
	TEST_ASSERT_EQUAL(car.nose_angle, 90, "A vehicle that stopped did not settle onto a direction")
	TEST_ASSERT_EQUAL(car.dir, EAST, "A vehicle that stopped did not face the way it settled")
	car.setDir(NORTH)
	car.nose_angle = 0

	// Down is the brake in Drive
	var/old_x = car.x
	var/old_y = car.y
	car.lastmove = world.time - 1000
	TEST_ASSERT(!car.vehicle_move(SOUTH) && car.x == old_x && car.y == old_y, "The vehicle turned round on the spot")
	TEST_ASSERT(car.brake_until > world.time, "The brake key did not brake")

	// With the keys let go it rolls on, slowing
	if(car.coast_timer)
		deltimer(car.coast_timer)
		car.coast_timer = null
	car.pedal = 0
	car.brake_until = 0
	car.speed_frac = 0.6
	car.last_drive_time = world.time
	car.lastmove = world.time - 1000
	car.coast_tick()
	TEST_ASSERT(car.speed_frac < 0.6 && car.speed_frac > 0, "A vehicle rolling free did not slow down gradually")
	TEST_ASSERT(car.x != old_x || car.y != old_y, "A vehicle rolling free stood still")
	if(car.coast_timer)
		deltimer(car.coast_timer)
		car.coast_timer = null
	car.come_to_rest()
	TEST_ASSERT_EQUAL(car.speed_frac, 0, "A vehicle brought to rest kept its speed")

	// Left and right alone only turn the wheel: no gas, so the vehicle stays put
	var/rest_x = car.x
	var/rest_y = car.y
	TEST_ASSERT(!car.vehicle_move(EAST), "A steering key on its own drove the vehicle")
	TEST_ASSERT(car.x == rest_x && car.y == rest_y && car.speed_frac == 0, "A steering key on its own moved the vehicle")
	TEST_ASSERT_EQUAL(car.steer_hold, 1, "A steering key on its own did not take hold of the wheel")
	turn_wheel(car, 1, 5)
	TEST_ASSERT(car.get_wheel_angle() > 0, "A steering key on its own did not turn the wheels")
	car.centre_wheel()
	// Backing up keeps the nose where it was, and the same wheel angle swings the tail the way the wheels point
	TEST_ASSERT(car.set_gear(VGEAR_REVERSE, driver), "The driver could not select Reverse")
	car.setDir(NORTH)
	turn_wheel(car, 1, 5)
	var/list/reverse_plan = car.plan_steer_step()
	TEST_ASSERT(car.get_wheel_angle() > 0 && reverse_plan[2] > 180, "The right key did not swing the tail to the right in Reverse")
	car.centre_wheel()
	var/reverse_y = car.y
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(SOUTH), "The vehicle would not back up")
	TEST_ASSERT(car.y < reverse_y, "The vehicle did not go backwards")
	TEST_ASSERT_EQUAL(car.dir, NORTH, "Backing up flipped the vehicle round")
	if(car.coast_timer)
		deltimer(car.coast_timer)
		car.coast_timer = null
	car.come_to_rest()

	// Cruise control holds a speed until the brake is touched
	car.set_gear(VGEAR_DRIVE)
	TEST_ASSERT(!car.set_cruise(), "Cruise control took hold of a vehicle that was standing still")
	car.speed_frac = 0.6
	car.last_drive_time = world.time
	car.last_drive_delay = 0
	TEST_ASSERT(car.set_cruise(driver) && car.cruise_speed > 0, "Cruise control would not take hold at speed")
	var/held = car.cruise_speed
	TEST_ASSERT(car.adjust_cruise(VEHICLE_CRUISE_STEP, driver) && car.cruise_speed > held, "Cruise control could not be raised")
	TEST_ASSERT_EQUAL(car.get_speed_target(FALSE), car.cruise_speed, "Cruise control did not ask for its speed with the pedal up")
	car.brake_input(driver)
	TEST_ASSERT(!car.cruise_speed && !car.pedal, "The brake did not cancel cruise control")
	TEST_ASSERT(car.cruise_resume > 0, "Cruise control forgot the speed it was holding")
	car.speed_frac = 0.6
	car.set_cruise(driver)
	car.set_gear(VGEAR_NEUTRAL, driver)
	TEST_ASSERT(!car.cruise_speed, "Shifting out of Drive left cruise control on")
	car.stop_engine()
	TEST_ASSERT(!car.cruise_speed, "Stopping the engine left cruise control on")

/// An automatic box takes the first pedal in Park as the direction wanted, and swaps Drive and Reverse when the brake is held at a standstill
/datum/unit_test/modular_vehicle_auto_shift/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	TEST_ASSERT_EQUAL(car.gear, VGEAR_PARK, "The vehicle did not start in Park")
	car.driver_move(driver, EAST)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_PARK, "A steering key took the vehicle out of Park")
	car.driver_move(driver, SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_REVERSE, "The brake pedal did not put a vehicle in Park into Reverse")
	car.set_gear(VGEAR_PARK)
	car.driver_move(driver, NORTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "The accelerator did not put a vehicle in Park into Drive")
	car.set_gear(VGEAR_NEUTRAL)
	car.driver_move(driver, NORTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_NEUTRAL, "A pedal took the vehicle out of Neutral")

	// Holding the brake at a standstill swaps Drive and Reverse, but not straight away
	car.set_gear(VGEAR_DRIVE)
	car.come_to_rest()
	car.lastmove = world.time - 1000
	car.vehicle_move(SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "A tap of the brake at a standstill shifted into Reverse")
	car.flip_since = world.time - VEHICLE_FLIP_DELAY
	car.vehicle_move(SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_REVERSE, "Holding the brake at a standstill did not shift into Reverse")
	car.vehicle_move(NORTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_REVERSE, "A tap of the brake in Reverse shifted into Drive")
	car.flip_since = world.time - VEHICLE_FLIP_DELAY
	car.vehicle_move(NORTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "Holding the brake in Reverse did not shift back into Drive")

	// The swap is one motion: the wheel stays where it was, the brake lets go so the held key is the gas, and the body stays
	// at the angle it stopped at while the driver is still on the brake, squaring up once they leave it standing
	car.come_to_rest()
	set_car_wheel(car, 10)
	car.setDir(NORTH)
	car.nose_angle = 10
	car.lastmove = world.time - 1000
	car.vehicle_move(SOUTH)
	car.flip_since = world.time - VEHICLE_FLIP_DELAY
	car.vehicle_move(SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_REVERSE, "Holding the brake with the wheel turned did not shift into Reverse")
	TEST_ASSERT_EQUAL(car.get_wheel_angle(), 10, "Shifting into Reverse centred the wheel")
	TEST_ASSERT(car.brake_until <= world.time, "The brake dragged on after the box swapped into Reverse")
	car.brake_until = world.time + 5
	car.come_to_rest()
	TEST_ASSERT_EQUAL(car.nose_angle, 10, "A vehicle stopped on the brake squared up under the driver")
	car.brake_until = 0
	car.flip_seen = 0
	car.settle_at_rest()
	TEST_ASSERT_EQUAL(car.nose_angle, 0, "A vehicle left standing did not square up")
	car.centre_wheel()
	car.set_gear(VGEAR_DRIVE)

	// A wait that was broken off starts over
	car.vehicle_move(SOUTH)
	car.flip_seen = world.time - VEHICLE_FLIP_GRACE - 1
	car.flip_since = world.time - VEHICLE_FLIP_DELAY
	car.vehicle_move(SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "A brake held on and off shifted into Reverse")

	// A moving vehicle only brakes
	car.speed_frac = 0.5
	car.last_drive_time = world.time
	car.vehicle_move(SOUTH)
	car.flip_since = world.time - VEHICLE_FLIP_DELAY
	car.vehicle_move(SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "Braking a moving vehicle shifted it into Reverse")
	car.come_to_rest()

	// Manual boxes are left to the driver
	car.manual_mode = TRUE
	car.set_gear(VGEAR_PARK)
	car.driver_move(driver, NORTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_PARK, "A pedal shifted a manual box out of Park")
	car.set_gear(VGEAR_DRIVE)
	car.vehicle_move(SOUTH)
	car.flip_since = world.time - VEHICLE_FLIP_DELAY
	car.vehicle_move(SOUTH)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "Holding the brake shifted a manual box into Reverse")
/// Full throttle takes the real time a car of that power would to reach 60 mph, a light tap is a gentle crawl, and an automatic box idles along
/datum/unit_test/modular_vehicle_acceleration/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	for(var/car_type in list(/obj/vehicle/sealed/modular/car/pickup, /obj/vehicle/sealed/modular/car/highwayman))
		var/obj/vehicle/sealed/modular/car = allocate(car_type, here)
		var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
		car.add_fuel(/datum/reagent/fuel, 100)
		TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get a [car.name] going")
		TEST_ASSERT(car.set_gear(VGEAR_DRIVE, driver), "The driver could not select Drive in a [car.name]")
		var/top_mph = car.get_top_mph()
		TEST_ASSERT(top_mph > 60, "A [car.name] could not reach 60 mph, with a top speed of [top_mph]")

		// A light first press of the pedal pulls away at a walking-to-jogging pace, nowhere near highway speed
		car.pedal = 0
		car.speed_frac = 0
		car.rpm = 1500
		car.rpm_time = world.time
		var/first_mph = car.get_next_speed_frac(TRUE) * top_mph
		TEST_ASSERT(first_mph > 0 && first_mph <= 8, "A [car.name] pulled away at [first_mph] mph on the first tile of a light touch")

		// Flat out, the pedal going down as it would over time, and the clock running at the time each tile takes
		var/elapsed = 0
		var/time_to_30 = 0
		var/time_to_60 = 0
		car.speed_frac = 0
		for(var/tile in 1 to 300)
			car.pedal = min(1, VEHICLE_PEDAL_START + VEHICLE_PEDAL_RISE * elapsed * 0.1)
			car.last_drive_time = world.time
			car.last_drive_delay = 0
			car.rpm = 3000
			car.rpm_time = world.time
			var/next_frac = car.get_next_speed_frac(TRUE)
			if(next_frac <= car.speed_frac)
				break
			// The clock stands still in a test, so the gearbox's own timers are aged by the time the tile took
			var/tile_time = car.movedelay / next_frac
			car.shift_time -= tile_time
			car.shift_until -= tile_time
			elapsed += tile_time
			car.speed_frac = next_frac
			if(!time_to_30 && next_frac * top_mph >= 30)
				time_to_30 = elapsed
			if(next_frac * top_mph >= 60)
				time_to_60 = elapsed
				break
		var/wanted = VEHICLE_ZERO_SIXTY_FACTOR * car.movedelay * 10 / car.accel_scale
		TEST_ASSERT(time_to_60 > 0, "A [car.name] never got to 60 mph, stopping at [round(car.speed_frac * top_mph)] mph")
		TEST_ASSERT(time_to_60 > wanted * 0.75 && time_to_60 < wanted * 1.25, "A [car.name] took [time_to_60 / 10] seconds to reach 60 mph, wanted about [wanted / 10]")
		TEST_ASSERT(time_to_30 > 0 && time_to_30 < time_to_60 * 0.5, "A [car.name] did not get to 30 mph in under half the time of 60: [time_to_30 / 10] against [time_to_60 / 10] seconds")

		// Reverse is a walking pace however powerful the engine
		car.come_to_rest()
		TEST_ASSERT(car.set_gear(VGEAR_REVERSE, driver), "The driver could not select Reverse in a [car.name]")
		car.pedal = 1
		car.speed_frac = 0
		var/reverse_mph = car.get_speed_target(TRUE) * top_mph
		TEST_ASSERT(reverse_mph <= VEHICLE_REVERSE_MPH + 5, "A [car.name] reversed at [reverse_mph] mph")
		car.pedal = 0
		car.set_gear(VGEAR_PARK, driver)
		car.mob_exit(driver, TRUE)

/// Which wheels are driven, and what a dead wheel does to the traction under each differential
/datum/unit_test/modular_vehicle_driveline/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	TEST_ASSERT_EQUAL(car.drive_layout, VDRIVE_RWD, "A plain vehicle was not rear-wheel drive")
	TEST_ASSERT_EQUAL(length(car.get_powered_wheels()), 2, "A rear-wheel drive car did not drive just its back axle")
	TEST_ASSERT_EQUAL(car.get_drive_traction(), 1, "A healthy driveline lost traction")
	var/datum/vehicle_part/wheel/dead
	for(var/datum/vehicle_part/wheel/wheel in car.get_powered_wheels())
		dead = wheel
		break
	dead.integrity = 0
	car.differential = VDIFF_OPEN
	TEST_ASSERT(abs(car.get_drive_traction() - 0.15) < 0.001, "An open differential kept more traction with a dead wheel")
	car.differential = VDIFF_LIMITED
	TEST_ASSERT(abs(car.get_drive_traction() - 0.3) < 0.001, "A limited-slip differential lost the wrong amount of traction")
	car.differential = VDIFF_LOCKED
	TEST_ASSERT(abs(car.get_drive_traction() - 0.5) < 0.001, "A locked differential did not share the power evenly")
	dead.integrity = dead.max_integrity

	car.drive_layout = VDRIVE_FWD
	TEST_ASSERT_EQUAL(length(car.get_powered_wheels()), 2, "A front-wheel drive car did not drive just its front axle")
	for(var/datum/vehicle_part/wheel/wheel in car.get_powered_wheels())
		TEST_ASSERT_EQUAL(wheel.y_offset, 1, "A front-wheel drive car drove a back wheel")
	car.drive_layout = VDRIVE_AWD
	TEST_ASSERT_EQUAL(length(car.get_powered_wheels()), 4, "An all-wheel drive car did not drive every wheel")

	// More driven wheels and a sharing differential grip the mud better
	var/turf/open/ground = get_turf(car)
	TEST_ASSERT(istype(ground), "The test area is not open ground")
	var/old_slowdown = ground.slowdown
	ground.slowdown = 3
	car.drive_layout = VDRIVE_RWD
	car.differential = VDIFF_OPEN
	var/two_wheel = car.get_terrain_drag(ground)
	car.drive_layout = VDRIVE_AWD
	car.differential = VDIFF_LOCKED
	var/all_wheel = car.get_terrain_drag(ground)
	ground.slowdown = old_slowdown
	TEST_ASSERT(all_wheel < two_wheel, "Driving every wheel gave no more grip in the mud")

	var/obj/vehicle/sealed/modular/car/jeep/jeep_type = /obj/vehicle/sealed/modular/car/jeep
	var/obj/vehicle/sealed/modular/truck/ncr/truck_type = /obj/vehicle/sealed/modular/truck/ncr
	TEST_ASSERT_EQUAL(initial(jeep_type.drive_layout), VDRIVE_4WD, "The jeep is not part-time four-wheel drive")
	TEST_ASSERT(initial(jeep_type.has_diff_lock) && initial(truck_type.has_diff_lock), "The jeep or the NCR truck has no differential lock")

	// Part-time four-wheel drive is rear-wheel drive until the front axle is locked in, which then turns with the rear
	car.drive_layout = VDRIVE_4WD
	car.differential = VDIFF_OPEN
	TEST_ASSERT_EQUAL(length(car.get_powered_wheels()), 2, "Part-time four-wheel drive in 2H drove the front wheels")
	car.four_wheel_engaged = TRUE
	TEST_ASSERT_EQUAL(length(car.get_powered_wheels()), 4, "Part-time four-wheel drive in 4H did not drive every wheel")
	// A weak axle costs a full-time all-wheel drive's open centre more than axles locked together
	dead.integrity = 0
	var/locked_centre = car.get_drive_traction()
	car.drive_layout = VDRIVE_AWD
	var/open_centre = car.get_drive_traction()
	TEST_ASSERT(open_centre < locked_centre, "An open centre differential lost no more traction to a dead wheel than locked axles: [open_centre] against [locked_centre]")
	dead.integrity = dead.max_integrity
	car.four_wheel_engaged = FALSE

	// The transfer case shifts on the move, but the lockers only go in at a crawl
	car.drive_layout = VDRIVE_4WD
	car.has_diff_lock = TRUE
	set_car_speed(car, 2)
	TEST_ASSERT(!car.toggle_four_wheel() && !car.four_wheel_engaged, "The transfer case shifted at 50 mph")
	TEST_ASSERT(!car.toggle_diff_lock() && !car.diff_lock_engaged, "The differentials locked at 50 mph")
	set_car_speed(car, 2, 0.8)
	TEST_ASSERT(car.toggle_four_wheel() && car.four_wheel_engaged, "The transfer case would not shift at 40 mph")
	car.speed_frac = 0
	TEST_ASSERT(car.toggle_diff_lock() && car.diff_lock_engaged, "The differentials would not lock at a standstill")
	TEST_ASSERT_EQUAL(car.get_differential(), VDIFF_LOCKED, "Locking the differentials did not lock them")
	set_car_speed(car, 2)
	TEST_ASSERT(car.toggle_diff_lock() && !car.diff_lock_engaged, "The differentials would not unlock at speed")

	// Locked up on ground that grips, the tyres fight a turn; in deep mud they slip and don't
	car.speed_frac = 0.1
	car.four_wheel_engaged = FALSE
	var/free_scrub = car.get_turn_scrub(45, 20)
	var/free_yaw = car.get_bind_yaw_factor()
	car.four_wheel_engaged = TRUE
	car.diff_lock_engaged = TRUE
	TEST_ASSERT(car.get_turn_scrub(45, 20) > free_scrub, "A locked driveline turning on a dry road dragged no more than a free one")
	TEST_ASSERT(car.get_bind_yaw_factor() < free_yaw, "A locked driveline on a dry road did not push the nose wide")
	old_slowdown = ground.slowdown
	ground.slowdown = 5
	TEST_ASSERT(car.get_bind() < 0.001, "A locked driveline bound up in deep mud, where the tyres can slip")
	ground.slowdown = old_slowdown
	car.four_wheel_engaged = FALSE
	car.diff_lock_engaged = FALSE
	car.has_diff_lock = FALSE

	// Pulling hard at a crawl in a bend: rear-wheel drive lets the tail out and swings the nose further, front-wheel drive runs wide
	car.differential = VDIFF_OPEN
	car.drive_layout = VDRIVE_RWD
	car.drive_force = 1
	TEST_ASSERT(car.get_rear_shortfall(20) > 0 && car.get_grip_shortfall(20) == 0, "Hard throttle in a rear-wheel drive did not break the rear tyres loose")
	TEST_ASSERT(car.get_slide_yaw_factor(20) > 1, "A rear-wheel drive with its tail out did not swing its nose further")
	TEST_ASSERT(car.get_launch_grip() < 1, "Rear tyres out of grip put all the pull down")
	car.drive_layout = VDRIVE_FWD
	TEST_ASSERT(car.get_grip_shortfall(20) > 0 && car.get_rear_shortfall(20) == 0, "Hard throttle in a front-wheel drive did not run the front tyres out of grip")
	TEST_ASSERT(car.get_slide_yaw_factor(20) < 1, "A front-wheel drive on the throttle did not run wide")
	car.drive_force = 0
	car.drive_layout = VDRIVE_RWD

/// The nose swings by how far the vehicle goes along its arc, so a turn held at a crawl is a circle, not an octagon, and a
/// longer vehicle needs more room
/datum/unit_test/modular_vehicle_turning_circle/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/obj/vehicle/sealed/modular/truck/ncr/truck = allocate(/obj/vehicle/sealed/modular/truck/ncr)
	var/car_base = car.get_wheelbase()
	TEST_ASSERT(car_base > 4 && car_base < 6, "A two-tile car's wheelbase came out at [car_base] metres")
	TEST_ASSERT(truck.get_wheelbase() > car_base, "The NCR truck's wheelbase is no longer than a car's")

	car.gear = VGEAR_DRIVE
	set_car_speed(car, 2, 0.1)
	set_car_wheel(car, 8)
	car.nose_angle = 0
	car.setDir(NORTH)
	var/list/straight = car.plan_steer_step()
	TEST_ASSERT_EQUAL(straight[1], NORTH, "A gentle turn from north did not take the straight tile")
	car.steer_from = null
	car.steer_err_x = 0
	car.steer_err_y = 0
	car.nose_angle = 45
	car.setDir(NORTHEAST)
	var/list/diagonal = car.plan_steer_step()
	TEST_ASSERT_EQUAL(diagonal[1], NORTHEAST, "A gentle turn from north-east did not take the diagonal tile")
	TEST_ASSERT(abs(diagonal[5] - straight[5] * SQRT_2) < 0.01, "A diagonal tile swung the nose [diagonal[5]] degrees against [straight[5]] for a straight one, which turns an octagon instead of a circle")

/// Lets a pushed test car finish its tile, as if the next shove came along once it had
/datum/unit_test/proc/settle_pushed_car(obj/vehicle/sealed/modular/car)
	car.come_to_rest()
	car.lastmove = world.time - 1000
	car.last_drive_delay = 0

/// Shoving a vehicle along by hand in Neutral: a crowd adds up, getting it going takes more than keeping it going, the
/// people pushing walk along with it, and those at the ends can steer it
/datum/unit_test/modular_vehicle_pushing/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/turf/behind = get_step(car.get_rear_turf(), SOUTH)
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human, behind)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, get_step(behind, EAST))
	var/mob/living/carbon/human/third = allocate(/mob/living/carbon/human, get_step(here, EAST))
	// One person can keep it rolling, but it takes two to get it going
	car.total_mass = VEHICLE_PUSH_CAPACITY * 0.9 / car.get_terrain_drag(get_step(here, NORTH))
	car.lastmove = world.time - 1000

	car.gear = VGEAR_PARK
	TEST_ASSERT(!car.push_along(first, NORTH) && car.y == here.y, "A vehicle in Park rolled")
	car.gear = VGEAR_DRIVE
	TEST_ASSERT(!car.push_along(first, NORTH) && car.y == here.y, "A vehicle in gear rolled")
	car.gear = VGEAR_NEUTRAL
	car.brake_until = world.time + 10
	TEST_ASSERT(!car.push_along(first, NORTH) && car.y == here.y, "A vehicle rolled with somebody inside standing on the brake")
	car.brake_until = 0

	TEST_ASSERT(!car.push_along(first, NORTH) && car.y == here.y, "One person got a vehicle going from a standstill that takes two")
	TEST_ASSERT_EQUAL(car.get_pusher_count(), 1, "A shove that failed was not counted toward the crowd")
	TEST_ASSERT(car.push_along(second, NORTH), "Two people could not get a vehicle going that is within their combined strength")
	TEST_ASSERT_EQUAL(car.y, here.y + 1, "The vehicle did not roll forward when pushed from behind")
	TEST_ASSERT_EQUAL(car.dir, NORTH, "Pushing a vehicle turned it")
	TEST_ASSERT_EQUAL(car.last_travel_dir, NORTH, "A pushed vehicle did not remember which way it rolled")
	TEST_ASSERT(first.y == behind.y + 1 && second.y == behind.y + 1, "The people pushing were left behind instead of walking along with the vehicle")
	TEST_ASSERT(car.get_speed_mph() > 0 && car.get_speed_mph() < VEHICLE_CRASH_MPH, "A pushed vehicle rolled at [car.get_speed_mph()] mph, not a walking pace")
	TEST_ASSERT(car.last_drive_delay >= VEHICLE_PUSH_DELAY * 0.7 - 0.01, "A shoved tile took [car.last_drive_delay] deciseconds, quicker than anyone could push")
	TEST_ASSERT(first.getStaminaLoss() > 0 && second.getStaminaLoss() > 0, "Pushing a vehicle tired nobody")

	// Already rolling, one person keeps it going, and angling the push from behind turns the wheels
	car.drop_pusher(second)
	settle_pushed_car(car)
	set_car_wheel(car, 0)
	TEST_ASSERT(car.push_along(first, NORTH, NORTHEAST), "One person could not keep a rolling vehicle going")
	TEST_ASSERT_EQUAL(car.y, here.y + 2, "The vehicle did not roll on")
	TEST_ASSERT_EQUAL(car.steer_hold, 1, "Pushing the back of the vehicle to the right did not steer it right")

	// From the side, an angled push chooses the way, here back where it came from
	car.drop_pusher(first)
	first.forceMove(get_step(behind, WEST))
	third.forceMove(get_step(get_turf(car), EAST))
	settle_pushed_car(car)
	TEST_ASSERT(car.push_along(third, WEST, SOUTHWEST), "Somebody at the side could not push the vehicle back")
	TEST_ASSERT_EQUAL(car.y, here.y + 1, "A push from the side angled back did not roll the vehicle back")
	TEST_ASSERT_EQUAL(car.dir, NORTH, "Pushing a vehicle backwards turned it round")
	TEST_ASSERT_EQUAL(third.y, here.y + 1, "Somebody pushing from the side did not walk along")

	// The strong push harder
	var/mob/living/carbon/human/plain = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/strong = allocate(/mob/living/carbon/human)
	strong.special_s = 10
	TEST_ASSERT(car.get_push_strength(strong) >= car.get_push_strength(plain) * 1.5, "Strength made no difference to how hard somebody pushes")

	// The driver keeps the wheel and the brake in Neutral
	car.drop_pusher(third)
	car.last_travel_dir = NORTH
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not board")
	set_car_wheel(car, 0)
	car.driver_move(driver, WEST)
	TEST_ASSERT_EQUAL(car.steer_hold, -1, "The driver could not turn the wheel in Neutral")
	car.driver_move(driver, SOUTH)
	TEST_ASSERT(car.get_push_blocker(), "The driver could not hold a vehicle in Neutral on the brake")

/// A flat battery, a manual box and a rolling start: the wheels turn the engine over instead of the starter
/datum/unit_test/modular_vehicle_bump_start/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	car.add_fuel(/datum/reagent/fuel, 100)
	car.key_type = null
	car.draw_power(car.get_battery_capacity())
	TEST_ASSERT(!car.start_engine(), "The engine started on a flat battery")
	TEST_ASSERT(findtext(car.get_flat_battery_advice(), "bump-start"), "A vehicle that can be bump-started did not say so")
	car.setDir(NORTH)

	car.set_gear(VGEAR_NEUTRAL)
	car.manual_mode = FALSE
	roll_car(car, 1)
	car.set_gear(VGEAR_DRIVE, driver)
	TEST_ASSERT(!car.engine_on, "An automatic box was bump-started")

	car.set_gear(VGEAR_NEUTRAL)
	car.manual_mode = TRUE
	roll_car(car, VEHICLE_BUMP_START_MPH * 0.5 / car.get_top_mph())
	car.set_gear(VGEAR_DRIVE, driver)
	TEST_ASSERT(!car.engine_on, "A vehicle rolling at a crawl was bump-started")
	TEST_ASSERT_EQUAL(car.get_speed_fraction(), 0, "A gear dropped in at a crawl did not bring the vehicle up short")

	car.set_gear(VGEAR_NEUTRAL)
	roll_car(car, 1)
	TEST_ASSERT(car.get_speed_mph() >= VEHICLE_BUMP_START_MPH, "The test car cannot roll fast enough to bump-start")
	car.set_gear(VGEAR_DRIVE, driver)
	TEST_ASSERT(car.engine_on, "Dropping a manual box into gear at a run did not start the engine")
	TEST_ASSERT(car.speed_frac < 1, "Bump-starting did not jolt the vehicle")
	TEST_ASSERT_EQUAL(car.get_battery_charge(), 0, "Bump-starting drew on the flat battery")
	car.stop_engine()
	car.come_to_rest()

/// Sets a test car rolling forward at a share of its top speed
/datum/unit_test/proc/roll_car(obj/vehicle/sealed/modular/car, frac)
	car.speed_frac = frac
	car.last_travel_dir = car.dir
	car.last_drive_time = world.time
	car.last_drive_delay = 10

/// Jump leads between two vehicles: a flat battery gets enough to start on, and the donor keeps enough for itself
/datum/unit_test/modular_vehicle_jump_leads/Run()
	var/obj/vehicle/sealed/modular/unit_test/flat = allocate(/obj/vehicle/sealed/modular/unit_test, locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 2, run_loc_bottom_left.z))
	var/obj/vehicle/sealed/modular/unit_test/donor = allocate(/obj/vehicle/sealed/modular/unit_test, locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 2, run_loc_bottom_left.z))
	flat.add_fuel(/datum/reagent/fuel, 100)
	donor.add_fuel(/datum/reagent/fuel, 100)
	flat.draw_power(flat.get_battery_capacity())

	var/list/recharge
	for(var/list/job in flat.get_service_jobs())
		if(job["kind"] == "recharge")
			recharge = job
	TEST_ASSERT(recharge, "A flat battery did not show up in the service list")
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human, locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z))
	TEST_ASSERT(findtext(flat.job_blocker(recharge, mechanic), "jump leads"), "The flat battery job did not say how to get it going")

	TEST_ASSERT(flat.get_jump_blocker(), "Jump leads went onto a battery under a shut bonnet")
	flat.bonnet_open = TRUE
	donor.bonnet_open = TRUE
	TEST_ASSERT(!flat.get_jump_blocker() && !donor.get_jump_blocker(), "Jump leads could not go onto a battery with the bonnet up")
	TEST_ASSERT(donor.get_body_gap(flat) <= VEHICLE_JUMP_RANGE, "Two vehicles side by side were out of reach of jump leads")

	var/before = donor.get_battery_charge()
	var/given = donor.jump_battery(flat)
	TEST_ASSERT(given > 0 && flat.has_ignition_power(), "A jump did not give a flat battery enough to start on")
	TEST_ASSERT(abs(donor.get_battery_charge() - (before - given)) < 0.01, "The charge given did not come out of the donor's battery")
	TEST_ASSERT(donor.has_ignition_power(), "The donor gave away the charge it needs to start itself")
	TEST_ASSERT(flat.start_engine(), "A jumped battery could not start its engine")
	flat.stop_engine()

	// A donor with only enough to start itself gives nothing, until its engine is running and charging
	flat.draw_power(flat.get_battery_capacity())
	donor.draw_power(donor.get_battery_capacity())
	donor.add_power(VEHICLE_BATTERY_START_COST)
	TEST_ASSERT_EQUAL(donor.jump_battery(flat), 0, "A donor gave away the charge it needs to start itself")
	TEST_ASSERT(donor.start_engine() && donor.is_charging(), "The donor's engine did not start and charge")
	TEST_ASSERT(donor.jump_battery(flat) > 0 && flat.has_ignition_power(), "A running donor did not give a jump")
	donor.stop_engine()

/// Winds a test car's wheels onto an angle without any time passing
/datum/unit_test/proc/set_car_wheel(obj/vehicle/sealed/modular/car, angle)
	car.wheel_angle = angle
	car.steer_time = world.time
	car.steer_hold = 0

/// Tyres have only so much grip: asking for more than that at speed, or on soft ground, scrubs speed and wears them, and
/// asking for far too much spins the vehicle out
/datum/unit_test/modular_vehicle_grip/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.gear = VGEAR_DRIVE
	car.setDir(NORTH)

	set_car_speed(car, 3.3)
	set_car_wheel(car, 20)
	TEST_ASSERT_EQUAL(car.get_grip_shortfall(20), 0, "A gentle bend at 30 mph asked for more grip than good tyres have")
	TEST_ASSERT_EQUAL(car.get_slide_yaw_factor(20), 1, "Tyres with grip to spare lost some of the turn")

	set_car_speed(car, 1.4)
	var/shortfall = car.get_grip_shortfall(car.get_steer_lock())
	TEST_ASSERT(shortfall > 0, "Full lock at 70 mph asked for no more grip than there is")
	TEST_ASSERT(shortfall <= (VEHICLE_STEER_GRIP_CAP - 1) * car.get_cornering_grip() + 0.001, "A held key at 70 mph wound the wheels far past what the tyres can grip")
	TEST_ASSERT(car.get_grip_shortfall(car.get_wheel_limit()) >= shortfall, "The wheels could not be wound as far as the driver winds them")
	TEST_ASSERT(car.get_slide_yaw_factor(car.get_steer_lock()) < 1, "Tyres out of grip still turned the nose all the way")
	var/mph = car.get_speed_mph()
	set_car_wheel(car, car.get_steer_lock())
	car.skid_step()
	TEST_ASSERT(car.speed_frac < 1, "Understeering at 70 mph did not scrub any speed")
	TEST_ASSERT(car.spin_until <= world.time, "A moderate overreach already spun the vehicle")
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		TEST_ASSERT(wheel.wear > 0, "Sliding did not wear a tyre")
		wheel.wear = 0
	TEST_ASSERT(mph > 60, "The speed for the test was too low")

	// Worse ground gives the tyres less to hold with
	set_car_speed(car, 2)
	TEST_ASSERT_EQUAL(car.get_grip_shortfall(20), 0, "A bend at 50 mph asked for more grip than good tyres have on a dry road")
	var/turf/open/ground = here
	var/old_slowdown = ground.slowdown
	ground.slowdown = 3
	var/slippery = car.get_cornering_grip()
	TEST_ASSERT(car.get_surface_slip() > 0 && slippery < 1, "Soft ground took none of the grip away")
	TEST_ASSERT(car.get_grip_shortfall(20) > 0, "The same bend that was fine on a dry road was fine in the mud")
	ground.slowdown = old_slowdown

	// Full lock at 80 mph on a dry road is understeer and scrubbed speed, not a spin
	set_car_speed(car, 1.2)
	set_car_wheel(car, car.get_steer_lock())
	car.nose_angle = 0
	car.skid_step()
	TEST_ASSERT(car.spin_until <= world.time, "Full lock at 80 mph on a dry road spun the vehicle out")
	car.speed_frac = 1

	// Far too much grip asked for, with the wheels wound right over on loose ground with worn suspension, and the vehicle spins, out of the driver's hands for a moment
	ground.slowdown = 3
	car.suspension_wear = 1
	set_car_speed(car, 1.2)
	set_car_wheel(car, car.get_wheel_limit())
	car.nose_angle = 0
	var/before = car.speed_frac
	car.skid_step()
	ground.slowdown = old_slowdown
	car.suspension_wear = 0
	TEST_ASSERT(car.spin_until > world.time, "Asking for far too much grip did not spin the vehicle out")
	TEST_ASSERT(car.get_drive_blocker(), "The driver kept the controls through a spin")
	TEST_ASSERT_EQUAL(abs(car.get_heading_error(car.get_nose_angle(), 0)), VEHICLE_SPIN_DEGREES, "A spin-out did not swing the nose round")
	TEST_ASSERT(car.speed_frac < before, "A spin-out kept all its speed")
	TEST_ASSERT_EQUAL(car.wheel_angle, 0, "The wheels were left turned after a spin-out")

/// Runs a test car through tiles of a drift without moving it: each tile planned, made and ticked at the speed given.
/// Stops early once the drift is over.
/datum/unit_test/proc/drift_car(obj/vehicle/sealed/modular/car, tiles, delay = 2)
	for(var/tile in 1 to tiles)
		if(!car.drift_dir)
			return
		set_car_speed(car, delay, car.speed_frac)
		car.commit_steer_step(car.plan_steer_step())
		car.drift_tick()

/// The handbrake: with the wheel turned at speed the tail swings out into a drift that the throttle holds and carries round
/// the corner, the wheel opening it up or closing it down. Straight or slow it is a skidding stop. Lifting off or a tap the
/// other way straightens it, counter-lock on the gas flicks it the other way, and too much angle spins the vehicle out.
/datum/unit_test/modular_vehicle_drift/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/passenger = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.mob_enter(passenger, TRUE) && car.start_engine(driver), "The crew could not get going")
	car.gear = VGEAR_DRIVE
	car.setDir(NORTH)
	TEST_ASSERT(!car.handbrake_input(passenger), "A passenger worked the handbrake")

	// Standing still, nothing happens
	TEST_ASSERT(car.handbrake_input(driver) && !car.drift_dir, "The handbrake started a drift at a standstill")

	// Wheel straight: a skidding stop
	set_car_speed(car, 2)
	set_car_wheel(car, 0)
	TEST_ASSERT(car.handbrake_input(driver) && !car.drift_dir, "The handbrake with the wheel straight started a drift")
	TEST_ASSERT(car.speed_frac < 1 && car.speed_frac > 0, "The handbrake did not bleed off some of the speed")

	// Too slow for the tail to come round
	set_car_speed(car, 2, 0.1)
	set_car_wheel(car, 15)
	TEST_ASSERT(car.handbrake_input(driver) && !car.drift_dir, "A crawling vehicle drifted")

	// Wheel turned at speed: the tail swings out at once, the nose pointing off the way the car is going
	set_car_speed(car, 2)
	set_car_wheel(car, 15)
	car.nose_angle = 0
	TEST_ASSERT(car.handbrake_input(driver), "The driver could not pull the handbrake")
	TEST_ASSERT_EQUAL(car.drift_dir, 1, "A handbrake turn to the right did not start a drift that way")
	TEST_ASSERT_EQUAL(car.drift_angle, VEHICLE_DRIFT_KICK, "The handbrake did not throw the tail out")
	TEST_ASSERT_EQUAL(car.nose_angle, VEHICLE_DRIFT_KICK, "The nose did not swing round as the tail came out")
	TEST_ASSERT_EQUAL(length(car.plan_steer_step()), 6, "A drifting car planned its step as if the tyres were gripping")

	// Hands off on the gas, it settles at its angle, holds it and carries the car round the corner with most of its speed
	set_car_wheel(car, 0)
	drift_car(car, 4)
	TEST_ASSERT_EQUAL(car.drift_dir, 1, "A drift held on the throttle ended by itself")
	TEST_ASSERT(abs(car.drift_angle - VEHICLE_DRIFT_ANGLE) < 0.5, "A drift on the throttle settled at [car.drift_angle] degrees rather than [VEHICLE_DRIFT_ANGLE]")
	var/travel = car.get_heading_error(car.nose_angle - car.drift_angle, 0)
	TEST_ASSERT(travel > 30, "Four tiles of drift only carried the car [travel] degrees round the corner")
	TEST_ASSERT(car.speed_frac > 0.8, "A drift on the throttle lost most of the speed")
	TEST_ASSERT(car.spin_until <= world.time, "A car spun out of a drift it should have held")
	TEST_ASSERT(locate(/obj/effect/decal/skid_mark) in car.loc, "A drift left no rubber on the ground")
	var/worn = FALSE
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		worn ||= wheel.wear > 0
		wheel.wear = 0
	TEST_ASSERT(worn, "A drift did not wear the tyres")

	// Steering into it opens it up
	set_car_wheel(car, car.get_steer_lock())
	drift_car(car, 2)
	TEST_ASSERT(car.drift_angle > VEHICLE_DRIFT_ANGLE + 10, "Steering into a drift did not open it up, leaving it at [car.drift_angle] degrees")

	// Lifting off lets the rear tyres bite, and the car straightens out of it with its body back in line
	set_car_wheel(car, 0)
	car.inertia_step = TRUE
	drift_car(car, 8)
	car.inertia_step = FALSE
	TEST_ASSERT_EQUAL(car.drift_dir, 0, "Lifting off the throttle did not straighten the drift")
	TEST_ASSERT_EQUAL(car.drift_angle, 0, "A drift that ended kept its angle")

	// A quick tap the other way catches it on the spot
	set_car_speed(car, 2)
	set_car_wheel(car, 15)
	car.setDir(NORTH)
	car.nose_angle = 0
	TEST_ASSERT(car.handbrake_input(driver) && car.drift_dir == 1, "The drift to catch with a tap did not start")
	set_car_wheel(car, 0)
	car.steer_tap = -1
	car.steer_tap_until = world.time + 10
	car.steer_run = 1
	TEST_ASSERT_EQUAL(length(car.plan_steer_step()), 5, "A drift caught with a tap was still planned as a drift")
	TEST_ASSERT_EQUAL(car.drift_dir, 0, "A quick tap into the slide did not catch it")
	TEST_ASSERT_EQUAL(car.steer_tap, 0, "The tap that caught a slide was kept to turn the nose as well")
	TEST_ASSERT_EQUAL(car.nose_angle, 0, "Catching the slide did not swing the body back in line with the way the car was going")

	// Let go of the wheel on the gas, the caster swings the front wheels to trail the way the car is going, against the
	// slide, and the drift dies out by itself rather than being held for ever
	set_car_speed(car, 2)
	set_car_wheel(car, 15)
	car.setDir(NORTH)
	car.nose_angle = 0
	TEST_ASSERT(car.handbrake_input(driver) && car.drift_dir == 1, "The drift to let go of did not start")
	set_car_wheel(car, 0)
	TEST_ASSERT_EQUAL(car.get_wheel_rest(), -min(car.drift_angle, car.get_wheel_limit()), "The wheels of a drifting car did not trail the way it was going")
	car.steer_time = world.time - 10
	TEST_ASSERT(car.get_wheel_angle() < 0, "Let go of, the wheel of a drifting car stayed straight")
	for(var/tile in 1 to 8)
		if(!car.drift_dir)
			break
		car.steer_time = world.time - 2
		drift_car(car, 1)
	TEST_ASSERT_EQUAL(car.drift_dir, 0, "A drift held on the gas with nobody steering it never ended")
	TEST_ASSERT(car.spin_until <= world.time, "A drift let go of spun the car out")
	set_car_wheel(car, 0)
	TEST_ASSERT_EQUAL(car.get_wheel_rest(), 0, "Out of the drift, the wheels did not come back to straight ahead")

	// A front-wheel drive's power pulls the nose straight, so it can't hold a slide on the throttle
	car.drive_layout = VDRIVE_FWD
	TEST_ASSERT(!car.is_drift_powered(), "A front-wheel drive held a drift on the throttle")
	car.drive_layout = VDRIVE_RWD

	// Counter-lock held on the gas swings it through straight and flicks it into a drift the other way
	set_car_speed(car, 2)
	set_car_wheel(car, 15)
	TEST_ASSERT(car.handbrake_input(driver) && car.drift_dir == 1, "The drift to flick did not start")
	set_car_wheel(car, -car.get_steer_lock())
	car.steer_hold = -1
	car.steer_hold_until = world.time + 10
	for(var/tile in 1 to 6)
		if(car.drift_dir != 1)
			break
		drift_car(car, 1)
	TEST_ASSERT_EQUAL(car.drift_dir, -1, "Counter-lock on the throttle did not flick the drift the other way")
	TEST_ASSERT_EQUAL(car.drift_angle, -VEHICLE_DRIFT_KICK, "A drift flicked the other way did not swing the tail across")
	car.steer_hold = 0

	// Another pull on the handbrake kicks it wider
	car.next_drift_kick = 0
	TEST_ASSERT(car.handbrake_input(driver), "The driver could not pull the handbrake mid-drift")
	TEST_ASSERT_EQUAL(car.drift_angle, -VEHICLE_DRIFT_KICK * 1.5, "Pulling the handbrake mid-drift did not kick the tail out wider")

	// Swung too far, it can't be held
	set_car_speed(car, 2)
	car.drift_angle = car.drift_dir * (VEHICLE_DRIFT_SPIN_ANGLE + 5)
	car.drift_tick()
	TEST_ASSERT(car.spin_until > world.time, "A drift swung far past what can be held did not spin out")
	TEST_ASSERT_EQUAL(car.drift_dir, 0, "A spin-out left the car drifting")

	// A heavy rig at speed can only hold a shallow one: wound into it, it spins
	car.spin_until = 0
	car.steer_agility = VEHICLE_DRIFT_HEAVY_AGILITY - 0.3
	set_car_speed(car, 2)
	TEST_ASSERT(car.get_drift_spin_limit() < VEHICLE_DRIFT_ANGLE + VEHICLE_DRIFT_STEER_ANGLE, "A heavy vehicle at speed could hold as deep a drift as a nimble one")
	set_car_wheel(car, 15)
	car.setDir(NORTH)
	car.nose_angle = 0
	TEST_ASSERT(car.handbrake_input(driver) && car.drift_dir, "The heavy drift did not start")
	set_car_wheel(car, car.get_steer_lock())
	drift_car(car, 8)
	TEST_ASSERT(car.spin_until > world.time, "A heavy vehicle held a deep drift at speed")
	for(var/obj/effect/decal/skid_mark/mark in range(3, here))
		qdel(mark)

	// However much anybody drifts over one spot, only so much rubber is kept on it
	for(var/count in 1 to VEHICLE_SKID_MARKS_PER_TILE + 3)
		new /obj/effect/decal/skid_mark(here)
	var/marks = 0
	for(var/obj/effect/decal/skid_mark/mark in here)
		marks++
	TEST_ASSERT_EQUAL(marks, VEHICLE_SKID_MARKS_PER_TILE, "Skid marks piled up on one tile")
	for(var/obj/effect/decal/skid_mark/mark in here)
		qdel(mark)
/// A key pressed while the vehicle is still in the middle of a tile isn't used up, and a gap in a held key isn't a double tap
/datum/unit_test/modular_vehicle_steer_latency/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.gear = VGEAR_DRIVE
	car.setDir(NORTH)
	car.nose_angle = 0
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not pull away")
	// A tap that lands while the tile is still being driven waits for the next one, instead of being thrown away
	TEST_ASSERT(!car.vehicle_move(NORTHEAST), "The vehicle took a step before its tile was up")
	TEST_ASSERT(isnull(car.steer_from) && isnull(car.steer_target), "A tap that came mid tile was used up without a step")
	TEST_ASSERT_EQUAL(car.steer_tap, 1, "A tap that came mid tile was not kept for the next one")
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTHEAST), "The vehicle would not turn on the next tile")
	TEST_ASSERT(car.nose_angle > 0, "A tap that came mid tile did not turn the vehicle on the next tile")

	// A held key that lapses for a moment is not a second tap
	car.swerve_key = 0
	car.steer_hold = 0
	car.steer_run = 0
	car.swerve_ready = 0
	set_car_speed(car, 2)
	var/start_x = car.x
	car.note_steer_tap(1)
	car.hold_wheel(1)
	for(var/repeat in 1 to 6)
		car.note_steer_tap(1)
	car.steer_hold_until = world.time - 1
	car.note_steer_tap(1)
	TEST_ASSERT_EQUAL(car.x, start_x, "A gap in a held key swerved the vehicle")

	// A held key whose next repeat is late still drives the vehicle on, at the pedal, instead of leaving it coasting
	car.centre_wheel()
	car.setDir(NORTH)
	car.nose_angle = 0
	car.lastmove = world.time - 1000
	car.held_dir = 0
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not pull away for the late repeat test")
	TEST_ASSERT_EQUAL(car.held_dir, NORTH, "A gas key was not remembered as held")
	TEST_ASSERT(car.is_key_latched(driver), "A key pressed a moment ago did not count as held")
	var/before_y = car.y
	var/before_pedal = car.pedal
	car.lastmove = world.time - 1000
	car.coast_tick()
	TEST_ASSERT_EQUAL(car.y, before_y + 1, "A late key repeat left the vehicle without its step")
	TEST_ASSERT(car.pedal >= before_pedal, "A late key repeat let the pedal up")
	car.held_time = world.time - VEHICLE_HOLD_LATCH - 1
	TEST_ASSERT(!car.is_key_latched(driver), "A key long since let go still counted as held")
	car.brake_input(driver)
	TEST_ASSERT(!car.is_key_latched(driver), "The brake did not release the held key")

/// Steps land on the server's ticks, so a vehicle's pace has to carry the lateness over or it never reaches its rated speed
/datum/unit_test/modular_vehicle_pacing/Run()
	// Low in the room, so the steps north and the diagonal after them all stay on its plain floor
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 1, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.gear = VGEAR_DRIVE
	car.setDir(NORTH)
	car.nose_angle = 0
	set_car_speed(car, 2)
	// A step that came a part of a tick after it was due hands that time back
	var/late = world.tick_lag * 0.4
	car.step_due = world.time - late
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not make its step")
	TEST_ASSERT(abs(car.lastmove - (world.time - late)) < 0.001, "A late step did not give the lost time back to the next one")
	TEST_ASSERT(abs(car.step_due - (car.lastmove + car.last_drive_delay)) < 0.001, "The next step was not due a whole step after the last one")
	// A driver who simply paused is owed nothing
	car.step_due = world.time - 5
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not make its step after a pause")
	TEST_ASSERT_EQUAL(car.lastmove, world.time, "A step after a long pause was credited time it had not lost")
	// A diagonal tile is further across, so at the same speed it takes longer, and the next step waits for it
	TEST_ASSERT(abs(car.last_drive_delay - car.movedelay / max(car.speed_frac, car.get_min_speed_frac())) < 0.01, "A straight step did not take the time its speed gives")
	set_car_speed(car, 2)
	car.nose_angle = 45
	car.setDir(EAST)
	car.step_due = world.time - 5
	car.lastmove = world.time - 1000
	TEST_ASSERT(car.vehicle_move(NORTH), "The vehicle would not make a diagonal step")
	TEST_ASSERT_EQUAL(car.last_travel_dir, NORTHEAST, "A vehicle heading north-east did not step diagonally")
	var/straight_time = car.movedelay / max(car.speed_frac, car.get_min_speed_frac())
	TEST_ASSERT(abs(car.last_drive_delay - straight_time * SQRT_2) < 0.01, "A diagonal step took [car.last_drive_delay] deciseconds where a straight one at that speed takes [straight_time]")
	car.lastmove = world.time - straight_time * 1.2
	TEST_ASSERT(!car.vehicle_move(NORTH), "The step after a diagonal came as soon as it would after a straight one")
	// The sprite slides the straight line between the tiles, so a diagonal slide covers the longer way, and arrives just as the next step may come
	var/ticks = max(1, CEILING((car.last_drive_delay - VEHICLE_STEP_TOLERANCE) / world.tick_lag, 1))
	TEST_ASSERT(abs(car.glide_size * ticks - world.icon_size * SQRT_2 * GLOB.glide_size_multiplier) < 0.01, "A diagonal slide of [car.glide_size] pixels a tick did not carry the sprite across in the [car.last_drive_delay] deciseconds its step takes")
	car.lastmove = world.time - car.last_drive_delay
	TEST_ASSERT(car.get_step_wait() <= 0, "The next step was held back once the last one was over")
	car.lastmove += world.tick_lag
	TEST_ASSERT(car.get_step_wait() > 0, "The next step could come while the sprite was still sliding across the last tile")
	// A slow step slides at under a pixel a tick rather than crossing early and sitting still for the rest of it
	TEST_ASSERT(car.get_step_glide(20, NORTH) * 20 / world.tick_lag <= world.icon_size * GLOB.glide_size_multiplier + 0.01, "A slow step's slide crossed the tile early and left the sprite sat still")
	// The rolling loop wakes on the tick, not on the next whole decisecond
	car.schedule_coast(1.67)
	TEST_ASSERT(abs(timeleft(car.coast_timer) - 2) < 0.001, "A step of 1.67 deciseconds was not rounded up to the next tick, 2 deciseconds")
	car.schedule_coast(1.1)
	TEST_ASSERT(abs(timeleft(car.coast_timer) - 1.5) < 0.001, "A step of 1.1 deciseconds was rounded up to a whole decisecond, not a tick")
	deltimer(car.coast_timer)
	car.coast_timer = null

	// Rough ground makes the tile itself take longer to cross, rather than the vehicle crossing at speed and sitting there
	car.come_to_rest()
	car.forceMove(here)
	car.setDir(NORTH)
	car.nose_angle = 0
	var/turf/open/mud = get_step(here, NORTH)
	var/old_slowdown = mud.slowdown
	mud.slowdown = 3
	var/drag = car.get_terrain_drag(mud)
	set_car_speed(car, 2)
	car.step_due = world.time - 5
	car.lastmove = world.time - 1000
	var/moved = car.vehicle_move(NORTH)
	mud.slowdown = old_slowdown
	TEST_ASSERT(drag > 1, "The test mud did not slow the vehicle")
	TEST_ASSERT(moved && car.loc == mud, "The vehicle would not step onto rough ground")
	var/clear_time = car.movedelay / max(car.speed_frac, car.get_min_speed_frac())
	TEST_ASSERT(abs(car.last_drive_delay - clear_time * drag) < 0.01, "A step through mud took [car.last_drive_delay] deciseconds where [clear_time * drag] were expected")
	TEST_ASSERT(car.glide_size * car.last_drive_delay / world.tick_lag <= world.icon_size * GLOB.glide_size_multiplier + 0.01, "The slide through mud crossed the tile early and left the sprite sat still")

/// A body turns about its rear axle, a trailer swings in behind what hauls it, and smoke comes from where the tyres and the engine are
/datum/unit_test/modular_vehicle_rig/Run()
	var/turf/start = run_loc_bottom_left
	var/turf/middle = locate(start.x + 1, start.y, start.z)
	var/turf/far = locate(start.x + 2, start.y, start.z)
	var/obj/vehicle/sealed/modular/unit_test/hauler/truck = allocate(/obj/vehicle/sealed/modular/unit_test/hauler, middle)
	var/obj/vehicle/sealed/modular/unit_test/trailer = allocate(/obj/vehicle/sealed/modular/unit_test, start)
	var/obj/vehicle/sealed/modular/unit_test/skiff/skiff = allocate(/obj/vehicle/sealed/modular/unit_test/skiff, far)

	// The joints follow the part grid: the axles through the wheels, the hitch at the back and the eye at the front
	var/list/rear = trailer.get_rig_point(VRIG_REAR_AXLE)
	var/list/front = trailer.get_rig_point(VRIG_FRONT_AXLE)
	TEST_ASSERT(rear[1] == 0 && rear[2] == -16 - VEHICLE_RIG_AXLE_INSET, "The rear axle was at [rear[1]],[rear[2]]")
	TEST_ASSERT(front[1] == 0 && front[2] == 16 + VEHICLE_RIG_AXLE_INSET, "The front axle was at [front[1]],[front[2]]")
	var/list/bar = truck.get_rig_point(VRIG_TOW_BAR)
	TEST_ASSERT(bar[1] == -16 && bar[2] == -32, "The tow bar was at [bar[1]],[bar[2]], not on the hitch at the back")
	var/list/eye = truck.get_rig_point(VRIG_TOW_EYE)
	TEST_ASSERT(eye[1] == 0 && eye[2] == 32, "The tow eye was at [eye[1]],[eye[2]], not at the front")
	var/list/rear_wheels = trailer.get_rear_wheel_points()
	TEST_ASSERT_EQUAL(length(rear_wheels), 2, "A car has two rear tyres")
	var/list/axle = skiff.get_rig_point(VRIG_REAR_AXLE)
	TEST_ASSERT(axle[1] == 0 && axle[2] == 0, "A vehicle without wheels has an axle off its middle")
	TEST_ASSERT_EQUAL(length(skiff.get_rear_wheel_points()), 1, "A vehicle without wheels did not fall back to a single point")
	trailer.rig_overrides = list(VRIG_REAR_AXLE = list(5, -20))
	trailer.recalculate_stats()
	TEST_ASSERT_EQUAL(trailer.get_rig_point(VRIG_REAR_AXLE)[1], 5, "A sprite's own rear axle was ignored")
	trailer.rig_overrides = null
	trailer.recalculate_stats()
	TEST_ASSERT_EQUAL(trailer.get_rig_point(VRIG_REAR_AXLE)[2], -16 - VEHICLE_RIG_AXLE_INSET, "The rig was not worked out again once the override went")

	// Leaning turns the body, and only the body, about the joint: the joint itself stays where it is
	var/matrix/spin = trailer.get_pivot_matrix(30, 10, -18)
	var/matrix/plain = turn(matrix(), 30)
	TEST_ASSERT(abs(spin.a - plain.a) < 0.001 && abs(spin.b - plain.b) < 0.001 && abs(spin.d - plain.d) < 0.001 && abs(spin.e - plain.e) < 0.001, "A pivot turn does not turn by the angle it was asked to")
	TEST_ASSERT(abs(spin.a * 10 + spin.b * -18 + spin.c - 10) < 0.001 && abs(spin.d * 10 + spin.e * -18 + spin.f + 18) < 0.001, "The pivot moved when the body turned about it")
	TEST_ASSERT(abs(spin.c) > 1 || abs(spin.f) > 1, "Turning about a point off the middle did not shift the sprite")
	var/matrix/straight = trailer.get_lean_matrix(0)
	TEST_ASSERT(straight.a == 1 && straight.e == 1 && straight.c == 0 && straight.f == 0, "A body leaning nowhere was not left alone")
	for(var/facing in list(NORTH, EAST, SOUTH, WEST))
		trailer.setDir(facing)
		var/list/pivot = trailer.rotate_rig_point(trailer.get_rig_point(VRIG_REAR_AXLE), dir2angle(facing))
		var/matrix/leaned = trailer.get_lean_matrix(5)
		TEST_ASSERT(abs(leaned.a * pivot[1] + leaned.b * pivot[2] + leaned.c - pivot[1]) < 0.5 && abs(leaned.d * pivot[1] + leaned.e * pivot[2] + leaned.f - pivot[2]) < 0.5, "Facing [dir2text(facing)], the rear axle moved when the body leaned a little")
	// At a diagonal the body lies in the same place whichever of the two ways it is drawn facing, so it doesn't jump across it
	trailer.setDir(NORTH)
	var/matrix/from_north = trailer.get_lean_matrix(45)
	trailer.setDir(EAST)
	var/matrix/from_east = trailer.get_lean_matrix(-45)
	TEST_ASSERT(abs(from_north.c - from_east.c) < 0.01 && abs(from_north.f - from_east.f) < 0.01, "The body jumped as its nose crossed a diagonal")
	var/list/behind = trailer.rotate_rig_point(trailer.get_rig_point(VRIG_REAR_AXLE), 90)
	TEST_ASSERT(abs(behind[1] - (-16 - VEHICLE_RIG_AXLE_INSET)) < 0.01 && abs(behind[2]) < 0.01, "The rear axle of a vehicle facing east is not to its west")
	skiff.setDir(NORTH)
	TEST_ASSERT(skiff.get_lean_matrix(20).c == 0, "A vehicle without wheels did not turn about its middle")

	// Smoke comes out where the thing smoking is, turned with the nose
	trailer.setDir(EAST)
	trailer.nose_angle = 90
	var/list/centre = trailer.get_sprite_centre()
	var/obj/effect/puff = trailer.emit_at(/obj/effect/temp_visual/small_smoke, trailer.get_rig_point(VRIG_TOW_BAR))
	TEST_ASSERT(puff && puff.loc == trailer.loc, "No smoke came out of the vehicle")
	TEST_ASSERT(puff.pixel_x == round(centre[1] - 32 - 16) && puff.pixel_y == round(centre[2]), "The smoke of a vehicle facing east did not come out of its back, at [puff.pixel_x],[puff.pixel_y]")
	qdel(puff)
	trailer.setDir(NORTH)
	trailer.nose_angle = 0

	// A trailer swings in behind what hauls it, quickly if short, never beyond the jackknife limit
	TEST_ASSERT(trailer.get_trailer_length() > 1, "A trailer has no length")
	trailer.swing_to_follow(90, VEHICLE_METERS_PER_TILE)
	var/swung = trailer.get_nose_angle()
	TEST_ASSERT(swung > 5 && swung < 90, "A trailer pulled round by 90 degrees swung to [swung], not partway")
	TEST_ASSERT_EQUAL(trailer.dir, trailer.get_facing_for(swung), "A swung trailer faces a way that does not match its nose")
	for(var/count in 1 to 12)
		trailer.swing_to_follow(90, VEHICLE_METERS_PER_TILE)
	TEST_ASSERT(abs(trailer.get_nose_angle() - 90) < 3, "A trailer did not settle in behind what hauls it")
	trailer.nose_angle = 0
	trailer.setDir(NORTH)
	trailer.swing_to_follow(180, VEHICLE_METERS_PER_TILE)
	TEST_ASSERT(abs(abs(trailer.get_heading_error(trailer.get_nose_angle(), 180)) - VEHICLE_TRAILER_MAX_ANGLE) < 0.01, "A trailer folded in further than the limit")

	// And it does so as the tow vehicle drags it along
	trailer.nose_angle = 0
	trailer.setDir(NORTH)
	truck.setDir(EAST)
	truck.nose_angle = 45
	TEST_ASSERT(truck.start_towing(trailer), "The trailer could not be hitched")
	truck.forceMove(far)
	truck.pull_trailer(middle)
	TEST_ASSERT(trailer.loc == middle && truck.towing == trailer, "The trailer did not follow the truck")
	TEST_ASSERT(trailer.nose_angle > 10 && trailer.nose_angle < 45, "The trailer was at [trailer.nose_angle] degrees after being dragged round")
	var/matrix/hanging = trailer.get_lean_matrix(20)
	TEST_ASSERT(hanging.c != 0 || hanging.f != 0, "A towed trailer did not swing about its tow eye")

/// Something solid for the body of a vehicle to catch on
/obj/structure/unit_test_block
	name = "block"
	density = TRUE
	anchored = TRUE

/// The body of a vehicle lies along its nose from its front tile, its sprite is slid back over the tiles it lies on, and its
/// back catches on what it was not already lying across
/datum/unit_test/modular_vehicle_body/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/vehicle/sealed/modular/truck/ncr/hauler = allocate(/obj/vehicle/sealed/modular/truck/ncr, locate(here.x + 1, here.y + 1, here.z))
	TEST_ASSERT_EQUAL(car.get_body_tiles(), 2, "A two row vehicle was not two tiles long")
	TEST_ASSERT_EQUAL(hauler.get_body_tiles(), 2, "The NCR truck was not two tiles long")
	TEST_ASSERT_EQUAL(hauler.get_rig()[VRIG_TOW_EYE][2], 32, "The rig of a two tile vehicle did not reach a tile from its middle")
	// The truck's wide body reaches across into the car's lane, so it is moved out of the way of what follows
	qdel(hauler)
	car.body_tiles = 3
	car.body_length = null
	TEST_ASSERT_EQUAL(car.get_body_tiles(), 3, "A set body length was ignored")
	car.body_tiles = null
	car.body_length = null

	car.setDir(NORTH)
	car.nose_angle = 0
	var/list/covered = car.get_body_turfs(here, 0)
	TEST_ASSERT(length(covered) == 2 && covered[1] == here && covered[2] == get_step(here, SOUTH), "A vehicle facing north did not trail south of its front")
	covered = car.get_body_turfs(here, 90)
	TEST_ASSERT(covered[2] == get_step(here, WEST), "A vehicle facing east did not trail west of its front")
	covered = car.get_body_turfs(here, 45)
	TEST_ASSERT(covered[2] == get_step(here, SOUTHWEST), "A vehicle facing north east did not trail south west of its front")
	TEST_ASSERT_EQUAL(car.get_rear_turf(), get_step(here, SOUTH), "The back of the vehicle was not the tile behind it")

	car.apply_body_shift(0)
	TEST_ASSERT_EQUAL(car.pixel_y, car.base_pixel_y - 16, "The sprite of a vehicle facing north was not slid back")
	// The back of the body stops people too, engine running or not, and follows the body round
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, locate(here.x, here.y - 2, here.z))
	var/obj/effect/vehicle_body/tail = locate() in get_step(here, SOUTH)
	TEST_ASSERT(tail && tail.vehicle == car, "The tile behind the front of a parked vehicle had nothing of its body on it")
	TEST_ASSERT(!tail.CanPass(walker, SOUTH), "Somebody could walk through the back of a parked vehicle")
	TEST_ASSERT(isnull(car.get_hitbox_blocker(here, 0)), "A vehicle's own body blocked it")
	// The vehicle's own shots go out over the back of its body and its grenades are lobbed from beyond it, while anybody else's shots still hit it
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(rider, TRUE), "The rider could not get in")
	var/obj/item/projectile/bullet/shot = allocate(/obj/item/projectile/bullet)
	shot.firer = rider
	TEST_ASSERT(tail.CanPass(shot, NORTH), "A shot from inside the vehicle hit the back of its own body")
	TEST_ASSERT(car.CanPass(shot, SOUTH), "A shot from inside the vehicle hit the front of its own body")
	shot.firer = car
	TEST_ASSERT(tail.CanPass(shot, NORTH), "A shot from the vehicle's own gun hit the back of its own body")
	TEST_ASSERT(car.CanPass(shot, SOUTH), "A shot from a gun at the back hit the front of its own vehicle")
	shot.ricochets = 1
	TEST_ASSERT(!tail.CanPass(shot, SOUTH), "A shot that glanced back went through the vehicle that fired it")
	shot.ricochets = 0
	shot.firer = walker
	TEST_ASSERT(!tail.CanPass(shot, SOUTH), "A shot from outside went through the back of the vehicle")
	TEST_ASSERT(!car.CanPass(shot, SOUTH), "A shot from outside went through the front of the vehicle")
	TEST_ASSERT_EQUAL(car.get_launch_turf(here, locate(here.x, here.y - 5, here.z)), locate(here.x, here.y - 2, here.z), "A grenade lobbed backwards was not launched from behind the body")
	TEST_ASSERT_EQUAL(car.get_launch_turf(here, locate(here.x, here.y + 5, here.z)), get_step(here, NORTH), "A grenade lobbed forwards was not launched from in front")
	car.mob_exit(rider, TRUE)
	car.nose_angle = 90
	car.setDir(EAST)
	car.apply_body_shift(0)
	TEST_ASSERT_EQUAL(tail.loc, get_step(here, WEST), "The back of the body did not follow the vehicle round")
	TEST_ASSERT(!(locate(/obj/effect/vehicle_body) in get_step(here, SOUTH)), "The back of the body was left where it had been")
	car.nose_angle = 0
	car.setDir(NORTH)
	car.apply_body_shift(0)
	car.nose_angle = 90
	car.setDir(EAST)
	car.apply_body_shift(0)
	TEST_ASSERT(car.pixel_x == car.base_pixel_x - 16 && car.pixel_y == car.base_pixel_y, "The sprite of a vehicle facing east was not slid back")
	car.nose_angle = 0
	car.setDir(NORTH)
	car.apply_body_shift(0)

	// Swinging the back round into a wall is caught, something it already lay across is not
	var/obj/structure/unit_test_block/wall = allocate(/obj/structure/unit_test_block, get_step(here, WEST))
	TEST_ASSERT_EQUAL(car.get_hitbox_blocker(here, 90), wall, "Turning the tail into a wall was not caught")
	TEST_ASSERT(!car.get_hitbox_blocker(get_step(here, NORTH), 0), "Driving straight on was blocked by a wall beside the body")
	wall.forceMove(get_step(here, SOUTH))
	TEST_ASSERT(!car.get_hitbox_blocker(here, 0), "A body was blocked by something it already lies across")
	wall.forceMove(get_step(get_step(here, SOUTH), SOUTH))
	TEST_ASSERT_EQUAL(car.get_hitbox_blocker(get_step(here, SOUTH), 0), wall, "Backing into a wall was not caught")
	car.strafing = TRUE
	TEST_ASSERT(!car.vehicle_move(SOUTH) && car.loc == here, "A vehicle backed up with its tail in a wall")
	car.strafing = FALSE

/// Vehicles run into the solid part of what is drawn in each tile and the true width of their own body, not whole tiles
/datum/unit_test/modular_vehicle_hitbox/Run()
	// A thin post in the corner of its tile is only that corner, and a tall sprite only counts below the top of its own tile
	var/icon/sprite = icon('icons/effects/effects.dmi', "nothing")
	sprite.Scale(world.icon_size, world.icon_size)
	sprite.DrawBox(null, 1, 1, world.icon_size, world.icon_size)
	sprite.DrawBox("#000000", 1, 1, 4, 4)
	var/list/rects = trace_sprite_cells(read_sprite_solids(sprite), 0, 0, 0, 0, world.icon_size, world.icon_size)
	TEST_ASSERT(length(rects) == 1 && rects[1][1] == 0 && rects[1][2] == 0 && rects[1][3] == 4 && rects[1][4] == 4, "A thin post was not traced as just its corner of the tile")
	sprite.DrawBox("#000000", 1, 1, 32, 32)
	rects = trace_sprite_cells(read_sprite_solids(sprite), 0, 16, 0, 0, world.icon_size, world.icon_size)
	TEST_ASSERT(length(rects) == 1 && rects[1][2] == 16 && rects[1][4] == 32, "A sprite drawn up over the tile above counted outside its own tile")

	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	car.nose_angle = 0

	// A person just off the corner of the lane is missed by a narrow body and clipped by the side of a wide one
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, get_step(here, NORTHEAST))
	TEST_ASSERT(!car.get_hitbox_blocker(get_step(here, NORTH), 0), "A narrow car ran into a person beside its lane")
	car.hitbox_size = list(64, 64)
	TEST_ASSERT_EQUAL(car.get_hitbox_blocker(get_step(here, NORTH), 0), walker, "The side of a wide car went through a person")
	car.hitbox_size = null
	qdel(walker)

	// Flush against a wall, turning away swings the tail into it a little, which scrapes along rather than stopping the car
	var/obj/structure/unit_test_block/wall = allocate(/obj/structure/unit_test_block, get_step(here, WEST))
	TEST_ASSERT(!car.get_hitbox_blocker(get_step(here, NORTH), 14), "A car flush against a wall could not steer away from it")
	TEST_ASSERT(car.hitbox_scrape, "The tail swinging into a wall did not scrape")
	// The nose turning into a wall still hits it
	wall.forceMove(get_step(here, NORTHWEST))
	TEST_ASSERT_EQUAL(car.get_hitbox_blocker(get_step(here, NORTH), 346), wall, "Turning the nose into a wall was let through")
	TEST_ASSERT(!car.hitbox_scrape, "The nose turning into a wall was taken for the tail scraping")
	qdel(wall)

	// A sprite measures to the length of the body it shows, and however wide it is drawn the body is a lane wide
	var/obj/vehicle/sealed/modular/car/pickup/unequipped/pickup = allocate(/obj/vehicle/sealed/modular/car/pickup/unequipped, locate(here.x + 2, here.y + 2, here.z))
	var/list/size = pickup.get_hitbox_size()
	TEST_ASSERT(size[1] == world.icon_size && size[2] > size[1], "The pickup measured [size[1]] by [size[2]], not a body a lane wide and longer than it is wide")

	// It drives down a lane a tile wide between rows of wrecks, steering a little as it goes, but a hard turn still meets them
	qdel(car)
	pickup.forceMove(locate(run_loc_bottom_left.x + 1, here.y, here.z))
	pickup.setDir(EAST)
	pickup.nose_angle = 90
	for(var/lane_x in run_loc_bottom_left.x to run_loc_bottom_left.x + 3)
		allocate(/obj/structure/unit_test_block, locate(lane_x, here.y + 1, here.z))
		allocate(/obj/structure/unit_test_block, locate(lane_x, here.y - 1, here.z))
	var/turf/ahead = get_step(pickup, EAST)
	TEST_ASSERT(!pickup.get_hitbox_blocker(ahead, 90), "A car could not drive down a lane a tile wide")
	TEST_ASSERT(!pickup.get_hitbox_blocker(ahead, 85), "A car could not steer a little in a lane a tile wide")
	TEST_ASSERT(pickup.get_hitbox_blocker(ahead, 60), "A car turned hard in a lane a tile wide without meeting its side")

/// Headlights are a beam in the way the vehicle faces, lit and put out with the lamps
/datum/unit_test/modular_vehicle_headlights/Run()
	var/obj/vehicle/sealed/modular/unit_test/tooled/car = allocate(/obj/vehicle/sealed/modular/unit_test/tooled)
	TEST_ASSERT(!car.light_on, "A vehicle with its lights off was lit")
	car.headlights_on = TRUE
	car.refresh_headlights()
	var/datum/component/overlay_lighting/beam = car.GetComponent(/datum/component/overlay_lighting)
	TEST_ASSERT(beam && beam.directional, "The headlights were not a directional light")
	TEST_ASSERT(car.light_on && car.light_range == car.get_headlight_range(), "The headlights did not light up")
	var/old_dir = car.dir
	car.setDir(turn(old_dir, 90))
	TEST_ASSERT_EQUAL(beam.current_direction, car.dir, "The beam did not turn with the vehicle")
	// Between the eight directions the beam shines the exact way the nose points, its cone turned the rest of the way
	car.setDir(NORTHEAST)
	car.nose_angle = 30
	car.refresh_light_offset(0, 30)
	TEST_ASSERT_EQUAL(beam.cast_angle, 30, "The beam was not cast along the nose")
	TEST_ASSERT_EQUAL(beam.current_direction, NORTHEAST, "The beam did not show the drawn direction nearest the nose")
	var/matrix/aim = matrix().Turn(-15)
	TEST_ASSERT(abs(beam.cone.transform.b - aim.b) < 0.01 && abs(beam.cone.transform.a - aim.a) < 0.01, "The cone was not turned onto the nose between its drawn directions")
	beam.set_cast_angle(null)
	TEST_ASSERT(isnull(beam.cast_angle) && beam.current_direction == car.dir, "A beam let go of its angle did not go back to the vehicle's direction")
	car.headlights_on = FALSE
	car.refresh_headlights()
	TEST_ASSERT(!car.light_on, "The headlights stayed lit after they were switched off")

/// The driver's view is pushed ahead of the vehicle along its heading with its speed, and back when reversing or stopped, and is
/// only kept up for whoever is driving
/datum/unit_test/modular_vehicle_look_ahead/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	car.setDir(EAST)
	car.nose_angle = 90
	car.gear = VGEAR_DRIVE
	var/list/offset = car.get_look_ahead_offset()
	TEST_ASSERT(offset[1] == 0 && offset[2] == 0, "A stopped vehicle pushed the view ahead: [offset[1]],[offset[2]]")
	set_car_speed(car, 2, 1)
	offset = car.get_look_ahead_offset()
	TEST_ASSERT(offset[1] == VEHICLE_LOOK_AHEAD_TILES * world.icon_size && offset[2] == 0, "The view of a vehicle at full speed east was not pushed east: [offset[1]],[offset[2]]")
	set_car_speed(car, 2, 0.5)
	offset = car.get_look_ahead_offset()
	TEST_ASSERT_EQUAL(offset[1], VEHICLE_LOOK_AHEAD_TILES * world.icon_size / 2, "Half the speed did not push the view half as far")
	car.setDir(NORTH)
	car.nose_angle = 0
	offset = car.get_look_ahead_offset()
	TEST_ASSERT(offset[1] == 0 && offset[2] > 0, "The view of a vehicle heading north was not pushed north")
	car.gear = VGEAR_REVERSE
	offset = car.get_look_ahead_offset()
	TEST_ASSERT(offset[2] < 0, "The view of a vehicle backing up was not pushed behind it")

	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not get in")
	TEST_ASSERT(car.look_driver_ref?.resolve() == driver && car.look_timer, "Nobody was given the view of the driver")
	car.mob_exit(driver, TRUE)
	TEST_ASSERT(!car.look_driver_ref && !car.look_timer, "The view of a driver who had left was kept up")

/// A body with no wheels to hang its axles on
/obj/vehicle/sealed/modular/unit_test/skiff
	starting_parts = list(
		list(/datum/vehicle_part/frame, 0, 0),
		list(/datum/vehicle_part/frame, 0, 1),
		list(/datum/vehicle_part/seat/driver, 0, 0),
		list(/datum/vehicle_part/engine/v8, 0, 1),
	)

/// A double tap of left or right at speed swerves the vehicle a tile sideways, without turning it
/datum/unit_test/modular_vehicle_swerve/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.gear = VGEAR_DRIVE
	car.setDir(NORTH)
	car.nose_angle = 0

	// One tap, or taps of different keys, do nothing
	set_car_speed(car, 2)
	car.note_steer_tap(1)
	car.note_steer_tap(-1)
	TEST_ASSERT_EQUAL(car.x, here.x, "A single tap swerved the vehicle")
	car.swerve_key = 0

	// Too slow to swerve
	set_car_speed(car, 8)
	TEST_ASSERT(!car.swerve(1) && car.x == here.x, "A crawling vehicle swerved")

	set_car_speed(car, 2)
	car.note_steer_tap(1)
	car.note_steer_tap(1)
	TEST_ASSERT_EQUAL(car.x, here.x + 1, "A double tap to the right did not swerve the vehicle east")
	TEST_ASSERT_EQUAL(car.y, here.y, "A swerve moved the vehicle forward or back")
	TEST_ASSERT_EQUAL(car.dir, NORTH, "A swerve turned the vehicle")
	TEST_ASSERT(car.speed_frac < 1 && car.speed_frac > 0, "A swerve cost no speed, or all of it")
	TEST_ASSERT(car.spin_until <= world.time, "A swerve at a sensible speed spun the vehicle out")

	// And not again straight away
	TEST_ASSERT(!car.swerve(-1) && car.x == here.x + 1, "A second swerve came with no cooldown")
	car.swerve_ready = 0
	set_car_speed(car, 2)
	TEST_ASSERT(car.swerve(-1) && car.x == here.x, "A swerve to the left did not go west")

	// Too much speed for a heavy vehicle, and it spins out
	car.swerve_ready = 0
	car.steer_agility = 0.5
	set_car_speed(car, 2)
	TEST_ASSERT(car.swerve(1) && car.spin_until > world.time, "A heavy vehicle swerving at speed did not spin out")

/// A punctured tyre leaks as the vehicle rolls until it is flat, a flat one grips and drags, tape holds air, and a blowout at
/// speed spins the vehicle
/datum/unit_test/modular_vehicle_tyres/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/wheel/wheel = car.get_part_at(1, 1, VPART_SLOT_WHEEL)
	var/delay_before = car.movedelay
	TEST_ASSERT_EQUAL(car.get_steer_traction(), 1, "Sound tyres did not hold the road fully")
	TEST_ASSERT(!car.get_patchable_wheel(), "A sound tyre offered itself for patching")

	wheel.puncture(TRUE)
	TEST_ASSERT_EQUAL(car.get_patchable_wheel(), wheel, "A leaking tyre was not offered for patching")
	for(var/tile in 1 to 60)
		car.roll_tyres()
	TEST_ASSERT(wheel.is_flat(), "A leaking tyre never went flat")
	TEST_ASSERT(wheel.needs_swap(), "A flat tyre was not up for a swap")
	TEST_ASSERT(wheel.wear > 0, "A flat tyre did not grind on its rim")
	TEST_ASSERT(car.get_steer_traction() < 1, "A flat front tyre left the steering gripping fully")
	TEST_ASSERT(car.get_handling_traction() < 1, "A flat front tyre left the handling alone")
	TEST_ASSERT(car.movedelay > delay_before, "A flat tyre did not slow the vehicle")
	TEST_ASSERT_EQUAL(car.count_flat_tyres(), 1, "The flat tyre was not counted")

	TEST_ASSERT(wheel.patch(), "A flat tyre could not be patched")
	car.recalculate_stats()
	TEST_ASSERT(!wheel.is_flat() && wheel.leak <= 0, "A patched tyre was still flat or leaking")
	wheel.wear = 0
	car.recalculate_stats()
	TEST_ASSERT_EQUAL(car.movedelay, delay_before, "A patched tyre still dragged")

	// A hard hit bursts the tyre at once, and at speed that spins the vehicle
	set_car_speed(car, 1.2)
	car.hit_tyre(wheel, wheel.max_integrity, "bullet")
	TEST_ASSERT(wheel.is_flat() && wheel.pressure <= 0, "A heavy hit did not burst the tyre")
	TEST_ASSERT(car.spin_until > world.time, "A blowout at 80 mph did not spin the vehicle")

	// The spin turned the vehicle round, so face it front again for the shots
	car.setDir(NORTH)
	car.nose_angle = 0
	// A shot from the front lands on a front wheel, and from the right on a right-hand one
	TEST_ASSERT_EQUAL(car.get_exposed_wheel(NORTH).y_offset, 1, "A shot from the front did not find a front wheel")
	TEST_ASSERT_EQUAL(car.get_exposed_wheel(EAST).x_offset, 1, "A shot from the right did not find a right-hand wheel")

	// Running into something hits the bodywork and not the tyres, and a crash bends a wheel out of true but never lets its air out
	for(var/datum/vehicle_part/wheel/tyre in car.parts)
		tyre.integrity = tyre.max_integrity
		tyre.pressure = initial(tyre.pressure)
		tyre.leak = 0
		tyre.wear = 0
	car.body_impact = TRUE
	for(var/attempt in 1 to 40)
		var/datum/vehicle_part/hit = car.get_exposed_part(NORTH)
		TEST_ASSERT(hit && hit.slot != VPART_SLOT_WHEEL, "A crash picked out a tyre of [car] to hit")
	car.body_impact = FALSE
	car.take_impact_damage(wheel.max_integrity, NORTH)
	TEST_ASSERT(!car.body_impact, "Impact damage left the vehicle flagged as in a crash")
	for(var/attempt in 1 to 20)
		car.crash_chassis(VEHICLE_EJECT_MPH, TRUE, NORTH)
	var/datum/vehicle_part/wheel/crashed = car.get_exposed_wheel(NORTH)
	TEST_ASSERT(crashed.wear > 0, "A hard crash left the wheel on the side that took it untouched")
	for(var/datum/vehicle_part/wheel/tyre in car.parts)
		TEST_ASSERT(tyre.leak <= 0 && !tyre.is_flat() && tyre.pressure >= 1, "A crash let the air out of a tyre")

	// A blunt blow on a wheel doesn't puncture it however hard it lands, and a bullet is what does
	crashed.wear = 0
	car.hit_tyre(crashed, crashed.max_integrity, "melee")
	TEST_ASSERT(crashed.leak <= 0 && crashed.pressure >= 1, "A blunt blow punctured a tyre")
	TEST_ASSERT(crashed.wear > 0, "A blunt blow did nothing to the wheel")
	car.hit_tyre(crashed, crashed.max_integrity, "bullet")
	TEST_ASSERT(crashed.is_flat(), "A heavy bullet did not burst the tyre")

/// Tape on a tyre only holds for a while, a plug with the wheel off holds for good, the flattest tyre is the one a spare replaces,
/// and tyres and engines say so when they wear thin
/datum/unit_test/modular_vehicle_tyre_repair/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/wheel/wheel = car.get_part_at(1, 1, VPART_SLOT_WHEEL)
	var/datum/vehicle_part/wheel/other = car.get_part_at(0, 0, VPART_SLOT_WHEEL)

	// The driver is told when a leaking tyre goes soft, before it is flat
	wheel.puncture(TRUE)
	for(var/tile in 1 to 12)
		car.roll_tyres()
	TEST_ASSERT(wheel.soft_warned && !wheel.is_flat(), "A leaking tyre did not go soft before it went flat")

	// Tape stops the leak, shows on the tyre, and lets go after a while
	TEST_ASSERT(wheel.patch(), "A leaking tyre could not be taped")
	TEST_ASSERT(wheel.patch_life > 0 && wheel.leak <= 0, "Taped tyre kept leaking, or the tape was not counted")
	TEST_ASSERT(findtext(wheel.get_condition_text(), "taped"), "A taped tyre did not say so")
	for(var/tile in 1 to VEHICLE_PATCH_TILES - 1)
		car.roll_tyres()
	TEST_ASSERT(wheel.leak <= 0 && wheel.patch_life > 0, "The tape let go early")
	car.roll_tyres()
	TEST_ASSERT(wheel.leak > 0 && wheel.patch_life <= 0, "The tape never let go")

	// A plug with the wheel off is permanent, and a sound tyre has nothing to plug
	for(var/tile in 1 to 60)
		car.roll_tyres()
	TEST_ASSERT(wheel.is_flat(), "The tyre did not go flat again")
	TEST_ASSERT(wheel.needs_plug(), "A flat tyre did not want plugging")
	TEST_ASSERT(wheel.plug(), "A flat tyre could not be plugged")
	TEST_ASSERT(wheel.pressure >= 1 && wheel.leak <= 0 && wheel.patch_life <= 0, "A plugged tyre was not pumped up for good")
	TEST_ASSERT(!wheel.needs_plug() && !wheel.plug(), "A plugged tyre still wanted work")
	for(var/tile in 1 to VEHICLE_PATCH_TILES * 2)
		car.roll_tyres()
	TEST_ASSERT(wheel.pressure >= 1, "A plugged tyre lost air")

	// A spare goes where the worst tyre is, not just the first flat one
	other.pressure = 0.3
	wheel.pressure = 0
	var/datum/vehicle_part/wheel/spare = new
	var/list/spot = car.find_install_spot(spare)
	TEST_ASSERT(spot, "A spare wheel had nowhere to go with two flat tyres")
	TEST_ASSERT_EQUAL(spot[3], wheel, "The spare did not replace the flattest tyre")
	qdel(spare)
	other.pressure = 1
	wheel.pressure = 1

	// Parts say so when they wear thin, once per level, and again after a service
	var/datum/vehicle_part/engine/engine = car.get_functional_engines()[1]
	TEST_ASSERT_EQUAL(engine.get_wear_notice_level(), 0, "A new engine had a wear notice")
	engine.wear = VEHICLE_WEAR_MAX * VEHICLE_WEAR_WARN_LOW
	car.recalculate_stats()
	TEST_ASSERT_EQUAL(engine.wear_notice, 1, "A tired engine was not noticed")
	engine.wear = VEHICLE_WEAR_MAX * VEHICLE_WEAR_WARN_HIGH
	car.recalculate_stats()
	TEST_ASSERT_EQUAL(engine.wear_notice, 2, "A worn-out engine was not noticed")
	TEST_ASSERT(engine.get_wear_notice(2) && wheel.get_wear_notice(1), "Worn parts had nothing to say")
	engine.service(VEHICLE_WEAR_MAX)
	car.recalculate_stats()
	TEST_ASSERT_EQUAL(engine.wear_notice, 0, "A serviced engine kept its wear notice")

/// A wheel that holds the road less than the one across from it drags the vehicle toward its own side, harder with speed
/datum/unit_test/modular_vehicle_pull/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	car.nose_angle = 0
	var/datum/vehicle_part/wheel/left = car.get_part_at(0, 1, VPART_SLOT_WHEEL)
	var/datum/vehicle_part/wheel/right = car.get_part_at(1, 1, VPART_SLOT_WHEEL)
	set_car_speed(car, 2)
	TEST_ASSERT_EQUAL(car.get_wheel_pull(), 0, "Four sound tyres pulled the vehicle to one side")

	right.pressure = 0
	car.recalculate_stats()
	var/pull = car.get_wheel_pull()
	TEST_ASSERT(pull > 0, "A flat right tyre did not pull the vehicle right")
	set_car_speed(car, 10)
	TEST_ASSERT(car.get_wheel_pull() < pull, "The pull did not grow with speed")
	set_car_speed(car, 2)
	car.wheel_angle = 0
	car.steer_time = world.time
	TEST_ASSERT(car.plan_steer_step()[5] > 0, "The vehicle did not turn toward the flat tyre with the wheel held straight")

	right.pressure = 1
	left.pressure = 0
	car.recalculate_stats()
	TEST_ASSERT(car.get_wheel_pull() < 0, "A flat left tyre did not pull the vehicle left")

	right.pressure = 0
	car.recalculate_stats()
	TEST_ASSERT(abs(car.get_wheel_pull()) < 0.01, "Two matching flat tyres pulled the vehicle to a side")

	left.pressure = 1
	right.pressure = 1
	set_car_speed(car, 2, 0)
	car.recalculate_stats()
	TEST_ASSERT_EQUAL(car.get_wheel_pull(), 0, "A standing vehicle was pulled")

/// A split tank drains and leaves a puddle, a fire burns the vehicle and everybody in it until it is put out, a tank that
/// gives out in a fire explodes, and the wreck of a burning vehicle burns on
/datum/unit_test/modular_vehicle_fire
	var/exploded_fuel = 0

/datum/unit_test/modular_vehicle_fire/proc/on_tank_exploded(datum/source, datum/vehicle_part/fuel_tank/tank, fuel)
	SIGNAL_HANDLER
	exploded_fuel = fuel

/datum/unit_test/modular_vehicle_fire/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not get in")
	TEST_ASSERT(!car.has_active_hazards() && !car.leaves_burning_wreck(), "A sound vehicle had hazards")

	tank.leaking = TRUE
	TEST_ASSERT(car.has_active_hazards() && car.leaves_burning_wreck(), "A leaking tank was not a hazard")
	var/before = tank.fuel_amount
	car.run_hazards(2)
	TEST_ASSERT(tank.fuel_amount < before, "A split tank did not lose fuel")
	TEST_ASSERT(locate(/obj/effect/decal/cleanable/oil) in here, "A leak left no puddle")
	tank.leaking = FALSE

	var/hull = car.obj_integrity
	car.ignite_vehicle()
	TEST_ASSERT(car.blazing && car.has_active_hazards(), "Igniting the vehicle did not set it alight")
	car.burn_tick(2)
	TEST_ASSERT(car.obj_integrity < hull, "A burning vehicle took no damage")
	TEST_ASSERT(driver.fire_stacks > 0 || driver.on_fire, "A fire did not catch the driver")
	car.extinguish()
	TEST_ASSERT(!car.blazing, "Putting the fire out did not end it")

	// A tank that gives out in a fire goes up
	RegisterSignal(car, COMSIG_VEHICLE_TANK_EXPLODED, PROC_REF(on_tank_exploded))
	car.blazing = TRUE
	hull = car.obj_integrity
	tank.take_damage(tank.max_integrity)
	TEST_ASSERT(exploded_fuel > 0, "A tank that broke in a fire did not explode")
	TEST_ASSERT_EQUAL(tank.fuel_amount, 0, "An exploded tank still held fuel")
	TEST_ASSERT(car.obj_integrity < hull, "A tank exploding did not hurt the vehicle")
	car.blazing = FALSE
	UnregisterSignal(car, COMSIG_VEHICLE_TANK_EXPLODED)

	// A burning vehicle leaves a burning wreck, which can be put out
	car.blazing = TRUE
	var/obj/structure/vehicle_wreck/wreck = car.create_wreck()
	TEST_ASSERT(wreck && wreck.is_burning(), "The wreck of a burning vehicle was not burning")
	wreck.extinguish()
	TEST_ASSERT(!wreck.is_burning(), "Putting out a wreck did not end its fire")
	qdel(wreck)

/// An engine under heavy load, and a damaged one more so, heats up, loses power in the red, and boils over and cuts out
/datum/unit_test/modular_vehicle_overheat/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.gear = VGEAR_DRIVE
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)

	// A healthy engine flat out stays out of the red
	for(var/step in 1 to 30)
		engine.update_heat(2, 1, TRUE)
	TEST_ASSERT(engine.heat > 0 && engine.get_heat_tier() == 0, "A healthy engine under load did not settle below the red")
	var/cool_power = engine.get_rated_power()
	engine.heat = 0.8
	TEST_ASSERT(engine.get_rated_power() < cool_power, "An engine in the red kept all its power")

	// A battered engine boils over
	engine.heat = 0
	engine.integrity = engine.max_integrity * 0.15
	set_car_speed(car, 2)
	car.pedal = 1
	for(var/step in 1 to 40)
		if(!car.engine_on)
			break
		car.run_hazards(2)
	TEST_ASSERT(engine.overheated, "A battered engine flat out never boiled over")
	TEST_ASSERT(!car.engine_on, "An engine that boiled over kept running")
	TEST_ASSERT(engine.wear > 0, "Boiling over did no harm to the engine")
	TEST_ASSERT(!engine.can_start(), "An engine that boiled over started straight away")

	// And it has to cool before it starts again
	for(var/step in 1 to 40)
		engine.update_heat(2, 0, FALSE)
	TEST_ASSERT(!engine.overheated && engine.heat < VEHICLE_HEAT_RESTART, "A boiled engine never cooled down")

/// Oil ages and burns off, an engine run dry seizes, and only a rebuild with spares under the bonnet frees it
/datum/unit_test/modular_vehicle_engine_oil/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human, get_turf(car))
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	car.add_fuel(/datum/reagent/fuel, 100)

	TEST_ASSERT_EQUAL(engine.get_oil_wear_mult(), 1, "Fresh oil sped up engine wear")
	TEST_ASSERT(!engine.run_fluids(60) && engine.oil_quality < 1 && engine.oil_level < 1, "A minute of running did not age or burn any oil")
	engine.oil_quality = 0
	var/old_oil_mult = engine.get_oil_wear_mult()
	TEST_ASSERT(old_oil_mult > 1, "Worn-out oil did not speed up engine wear")
	engine.oil_level = VEHICLE_OIL_LOW / 2
	TEST_ASSERT(engine.get_oil_wear_mult() > old_oil_mult, "Running short of oil did not wear the engine faster still")

	var/cool_target = engine.get_target_heat(0.5)
	engine.coolant = 0
	TEST_ASSERT(engine.get_target_heat(0.5) > cool_target, "An empty radiator did not make the engine run hotter")
	engine.coolant = 1

	// Run it dry and it seizes
	engine.oil_level = 0
	TEST_ASSERT(!engine.run_fluids(VEHICLE_DRY_SEIZE_TIME / 2), "An engine seized the moment it ran dry")
	TEST_ASSERT(engine.run_fluids(VEHICLE_DRY_SEIZE_TIME / 2), "An engine ran dry for long enough and never seized")
	car.seize_engine(engine, "seized")
	TEST_ASSERT(engine.seized && !engine.is_functional(), "A seized engine still worked")
	TEST_ASSERT(!car.start_engine(), "A seized engine started")
	TEST_ASSERT(!car.find_job("repair:[REF(engine)]"), "A seized engine could be fixed with a quick repair")

	var/list/rebuild = car.find_job("rebuild:[REF(engine)]")
	TEST_ASSERT(rebuild, "A seized engine did not want rebuilding")
	TEST_ASSERT_EQUAL(car.job_blocker(rebuild, mechanic), "Open the bonnet first.", "An engine was rebuilt with the bonnet shut")
	TEST_ASSERT(car.toggle_bonnet(mechanic) && car.bonnet_open, "The mechanic could not open the bonnet")
	TEST_ASSERT(findtext(car.job_blocker(rebuild, mechanic), "wrench"), "An engine could be rebuilt without a wrench")
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench)
	mechanic.put_in_hands(wrench)
	TEST_ASSERT(findtext(car.job_blocker(rebuild, mechanic), "good parts"), "An engine could be rebuilt without spares")
	allocate(/obj/item/stack/crafting/goodparts, mechanic.loc, 3)
	allocate(/obj/item/stack/crafting/metalparts, mechanic.loc, 4)
	TEST_ASSERT(!car.job_blocker(rebuild, mechanic), "The mechanic had everything but still could not rebuild: [car.job_blocker(rebuild, mechanic)]")
	TEST_ASSERT(car.complete_job(rebuild, mechanic), "The rebuild did nothing")
	TEST_ASSERT(!engine.seized && engine.integrity == engine.max_integrity && engine.wear == 0, "The rebuild did not make the engine good as new")
	TEST_ASSERT_EQUAL(vehicle_count_material(mechanic, /obj/item/stack/crafting/goodparts), 0, "The rebuild did not use up its good parts")
	TEST_ASSERT_EQUAL(engine.oil_level, 0, "A rebuilt engine came back with oil in it")

	// Fill it back up with the bonnet up, and the bonnet stops anyone driving off
	var/obj/item/reagent_containers/glass/beaker/large/can = allocate(/obj/item/reagent_containers/glass/beaker/large)
	can.reagents.add_reagent(/datum/reagent/oil, 50)
	var/list/fill = car.find_job("oil_fill:[REF(engine)]")
	TEST_ASSERT(fill && car.complete_job(fill, mechanic, can), "The rebuilt engine could not be filled with oil")
	TEST_ASSERT_EQUAL(engine.oil_level, 1, "Filling the sump did not fill it")
	TEST_ASSERT_EQUAL(round(can.reagents.get_reagent_amount(/datum/reagent/oil), 0.1), 50 - engine.oil_capacity, "Filling the sump took the wrong amount of oil")
	TEST_ASSERT(car.start_engine(), "The rebuilt engine would not start")
	TEST_ASSERT(findtext(car.get_drive_blocker(), "bonnet"), "The vehicle could be driven with the bonnet up")
	car.stop_engine()
	TEST_ASSERT(car.toggle_bonnet(mechanic) && !car.bonnet_open, "The mechanic could not shut the bonnet")
	TEST_ASSERT(!car.try_fill_fluids(can, mechanic), "Oil went into the engine with the bonnet shut")

/// A bald tyre is levered off and a new one fitted, and a scan reads the fault codes
/datum/unit_test/modular_vehicle_service_jobs/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human, get_turf(car))
	var/datum/vehicle_part/wheel/wheel = car.get_part_at(0, 0, VPART_SLOT_WHEEL)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)

	wheel.add_wear(VEHICLE_WEAR_MAX)
	var/list/tyre = car.find_job("tyre_replace:[REF(wheel)]")
	TEST_ASSERT(tyre && tyre["tool"] == TOOL_CROWBAR, "A bald tyre did not want levering off with a crowbar")
	TEST_ASSERT(car.find_job("tyre_rotate"), "Tyres worn unevenly did not want rotating")
	TEST_ASSERT(!car.complete_job(tyre, mechanic), "A tyre was replaced without a new one to hand")
	var/obj/item/new_tyre = allocate(/obj/item/mecha_parts/part/car_tire, mechanic.loc)
	TEST_ASSERT(car.complete_job(tyre, mechanic), "Fitting a new tyre did nothing")
	TEST_ASSERT(wheel.wear == 0 && wheel.pressure == 1, "The new tyre was not fresh and pumped up")
	TEST_ASSERT(QDELETED(new_tyre), "Fitting a tyre did not use up the new one")
	var/obj/item/scrap_tyre/carcass = locate() in mechanic.loc
	TEST_ASSERT(carcass, "The old tyre was not left behind to retread")
	qdel(carcass)

	engine.oil_quality = 0
	TEST_ASSERT(!car.has_diagnostics(), "The vehicle started out scanned")
	var/list/scan = car.find_job("diagnose")
	TEST_ASSERT(scan && car.complete_job(scan, mechanic), "Running diagnostics did nothing")
	TEST_ASSERT(car.has_diagnostics() && car.can_check_fluids(), "A scan did not let the fluids be read")
	var/list/codes = car.get_fault_codes()
	TEST_ASSERT(length(codes), "A scan found no fault with worn-out oil")

/// Old oil drains into a held container as used oil, goes back in as tired oil, and a reclaimer strains it clean again
/datum/unit_test/modular_vehicle_oil_loop/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human, get_turf(car))
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench)
	var/obj/item/reagent_containers/glass/beaker/large/pan = allocate(/obj/item/reagent_containers/glass/beaker/large)
	mechanic.put_in_hands(wrench)
	mechanic.put_in_hands(pan)

	var/obj/item/reagent_containers/glass/beaker/drink = allocate(/obj/item/reagent_containers/glass/beaker)
	drink.reagents.add_reagent(/datum/reagent/water, 10)
	TEST_ASSERT(!vehicle_is_drain_pan(drink), "Old oil could be drained into a container of water")
	TEST_ASSERT(vehicle_is_drain_pan(pan), "An empty container would not catch old oil")

	engine.oil_quality = 0.1
	var/list/drain = car.find_job("oil_drain:[REF(engine)]")
	TEST_ASSERT(drain && car.complete_job(drain, mechanic, wrench), "Old oil could not be drained")
	TEST_ASSERT_EQUAL(engine.oil_level, 0, "Draining the sump left oil in it")
	TEST_ASSERT_EQUAL(round(pan.reagents.get_reagent_amount(/datum/reagent/used_oil), 0.1), engine.oil_capacity, "The container did not catch the old oil as used oil")

	TEST_ASSERT(car.toggle_bonnet(mechanic), "The mechanic could not open the bonnet")
	var/list/fill = car.find_job("oil_fill:[REF(engine)]")
	TEST_ASSERT(fill && car.complete_job(fill, mechanic, pan), "Used oil could not go back in")
	TEST_ASSERT_EQUAL(engine.oil_level, 1, "Used oil did not fill the sump")
	TEST_ASSERT(abs(engine.oil_quality - VEHICLE_USED_OIL_QUALITY) < 0.01, "Used oil went in as good as fresh")
	TEST_ASSERT_EQUAL(pan.reagents.total_volume, 0, "Pouring used oil back did not empty the container")

	var/obj/structure/vehicle_oil_reclaimer/reclaimer = allocate(/obj/structure/vehicle_oil_reclaimer)
	pan.reagents.add_reagent(/datum/reagent/used_oil, 50)
	reclaimer.attackby(pan, mechanic)
	TEST_ASSERT(abs(reclaimer.dirty - 50) < 0.1, "Used oil could not be poured into the reclaimer")
	TEST_ASSERT_EQUAL(pan.reagents.total_volume, 0, "Pouring into the reclaimer did not empty the container")
	reclaimer.attackby(pan, mechanic)
	TEST_ASSERT_EQUAL(pan.reagents.total_volume, 0, "Clean oil came out of the reclaimer before it had time to strain")
	reclaimer.last_strain = world.time - 200 SECONDS
	reclaimer.attackby(pan, mechanic)
	TEST_ASSERT(abs(pan.reagents.get_reagent_amount(/datum/reagent/oil) - 50 * reclaimer.yield) < 0.1, "The reclaimer did not strain the used oil clean")
	TEST_ASSERT(reclaimer.dirty < 0.1, "The reclaimer left used oil unstrained")
	TEST_ASSERT(abs(reclaimer.filter_life - (reclaimer.max_filter_life - 50)) < 0.1, "Straining did not wear the filter")

	reclaimer.filter_life = 0
	reclaimer.dirty = 20
	reclaimer.last_strain = world.time - 200 SECONDS
	reclaimer.update_straining()
	TEST_ASSERT(abs(reclaimer.dirty - 20) < 0.1, "A clogged filter kept straining")

/// Antifreeze in the radiator holds off boiling, and coolant goes in in the mix it is poured
/datum/unit_test/modular_vehicle_antifreeze/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/datum/vehicle_part/engine/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)

	engine.heat = VEHICLE_HEAT_WARN
	engine.antifreeze_mix = 0
	engine.run_fluids(10)
	var/water_loss = 1 - engine.coolant
	TEST_ASSERT(water_loss > 0, "A hot engine boiled off no water")
	engine.coolant = 1
	engine.antifreeze_mix = VEHICLE_ANTIFREEZE_IDEAL
	engine.heat = VEHICLE_HEAT_WARN
	engine.run_fluids(10)
	TEST_ASSERT(1 - engine.coolant < water_loss, "Antifreeze did not slow the boiling")

	engine.coolant = 0
	engine.antifreeze_mix = 0
	var/obj/item/reagent_containers/glass/beaker/large/jug = allocate(/obj/item/reagent_containers/glass/beaker/large)
	jug.reagents.add_reagent(/datum/reagent/water, 10)
	jug.reagents.add_reagent(/datum/reagent/engine_antifreeze, 10)
	TEST_ASSERT(engine.pour_coolant(jug), "Coolant could not be poured")
	TEST_ASSERT(abs(engine.antifreeze_mix - 0.5) < 0.01, "A half and half mix did not go in half and half")
	TEST_ASSERT(engine.get_antifreeze_protection() > 0.99, "Half and half did not protect fully")

/// A field kit patches the worst damage up to its cap and no further, and is used up
/datum/unit_test/modular_vehicle_field_kit/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human, get_turf(car))
	var/datum/vehicle_part/wheel/wheel = car.get_part_at(0, 0, VPART_SLOT_WHEEL)
	var/obj/item/vehicle_field_kit/kit = allocate(/obj/item/vehicle_field_kit)
	mechanic.put_in_hands(kit)

	TEST_ASSERT(!car.find_job("field_fix"), "An undamaged vehicle wanted a field fix")
	wheel.integrity = wheel.max_integrity * 0.1
	var/list/bodge = car.find_job("field_fix")
	TEST_ASSERT(bodge && car.complete_job(bodge, mechanic, kit), "A field kit could not patch a damaged wheel")
	TEST_ASSERT(abs(wheel.get_integrity_ratio() - (0.1 + VEHICLE_FIELD_KIT_REPAIR)) < 0.01, "A field kit patched the wrong amount")
	TEST_ASSERT(wheel.wear > 0, "A field bodge put no wear on the part")
	bodge = car.find_job("field_fix")
	TEST_ASSERT(bodge && car.complete_job(bodge, mechanic, kit), "A field kit could not patch a wheel twice")
	TEST_ASSERT(abs(wheel.get_integrity_ratio() - VEHICLE_FIELD_KIT_CAP) < 0.01, "A field kit patched past its cap")
	TEST_ASSERT(!car.find_job("field_fix"), "A field kit wanted to patch a part already at its cap")
	TEST_ASSERT_EQUAL(kit.charges, kit.max_charges - 2, "Field bodges did not use up the kit")

	car.obj_integrity = car.max_integrity * 0.2
	kit.charges = 1
	bodge = car.find_job("field_fix")
	TEST_ASSERT(bodge && car.complete_job(bodge, mechanic, kit), "A field kit could not patch the hull")
	TEST_ASSERT(abs(car.obj_integrity / car.max_integrity - (0.2 + VEHICLE_FIELD_KIT_REPAIR)) < 0.01, "A field kit patched the hull by the wrong amount")
	TEST_ASSERT(QDELETED(kit), "An empty field kit was not used up")

/// Wrecks and drums give up what is left in them, and a filling station pump lifts fuel that seeps back with time
/datum/unit_test/vehicle_supply_sources/Run()
	var/obj/item/reagent_containers/glass/beaker/large/can = allocate(/obj/item/reagent_containers/glass/beaker/large)
	var/room = can.reagents.maximum_volume
	var/list/stash = list(/datum/reagent/used_oil = 40, /datum/reagent/fuel = room)
	TEST_ASSERT_EQUAL(vehicle_take_from_stash(stash, /datum/reagent/used_oil, can), 40, "Draining a stash took the wrong amount")
	TEST_ASSERT(!(/datum/reagent/used_oil in stash), "A drained fluid stayed in the stash")
	TEST_ASSERT_EQUAL(vehicle_take_from_stash(stash, /datum/reagent/fuel, can), room - 40, "Draining a stash overfilled the container")
	TEST_ASSERT_EQUAL(stash[/datum/reagent/fuel], 40, "What did not fit was not left in the stash")
	for(var/i in 1 to 20)
		var/list/bike = vehicle_roll_wreck_fluids(FALSE)
		TEST_ASSERT(!(/datum/reagent/engine_antifreeze in bike), "A wreck with no radiator held antifreeze")

	can.reagents.clear_reagents()
	var/obj/structure/gas_pump/oilpump1X/pump = allocate(/obj/structure/gas_pump/oilpump1X)
	TEST_ASSERT_EQUAL(pump.lift(can), pump.crank_amount, "A turn of the crank lifted the wrong amount")
	TEST_ASSERT_EQUAL(can.reagents.get_reagent_amount(/datum/reagent/fuel), pump.crank_amount, "The crank did not lift fuel into the container")
	pump.reserve = 0
	TEST_ASSERT_EQUAL(pump.lift(can), 0, "A dry pump lifted fuel")
	pump.last_seep = world.time - 5 MINUTES
	TEST_ASSERT_EQUAL(pump.lift(can), pump.crank_amount, "Fuel did not seep back into reach of the pump")

	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	pump.reserve = pump.reserve_max
	TEST_ASSERT_EQUAL(pump.lift(null, car), pump.crank_amount, "The crank did not lift fuel into a vehicle's tank")

	var/obj/structure/gas_pump/oilpump1/rusty = allocate(/obj/structure/gas_pump/oilpump1)
	TEST_ASSERT(rusty.crank_amount < pump.crank_amount, "A rusted pump lifted as much as a looked-after one")

/// Glass blown out of a window cuts whoever sits there, and a bullet that finds the driver knocks the wheel off line
/datum/unit_test/modular_vehicle_shards/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.start_engine(driver), "The driver could not get the engine going")
	car.gear = VGEAR_DRIVE
	var/before = driver.getBruteLoss()
	car.glass_shards(1, 1)
	TEST_ASSERT_EQUAL(driver.getBruteLoss(), before, "Glass cut somebody in a different seat")
	car.glass_shards(0, 0)
	TEST_ASSERT(driver.getBruteLoss() > before, "Glass blown out beside the driver did not cut them")

	set_car_speed(car, 2)
	set_car_wheel(car, 0)
	car.pedal = 1
	car.on_occupant_shot(driver)
	TEST_ASSERT(abs(car.wheel_angle) >= VEHICLE_SHOT_JOLT / 2, "A hit on the driver did not jerk the wheel")
	TEST_ASSERT(car.pedal < 1, "A hit on the driver did not make them lift off the gas")

/// Brakes that are stamped on at speed cook and fade until they have had time to cool, a worn suspension costs cornering
/// grip, and a crash wears it
/datum/unit_test/modular_vehicle_brakes/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	TEST_ASSERT_EQUAL(car.get_brake_efficiency(), 1, "Cool brakes did not bite fully")
	set_car_speed(car, 2)
	for(var/tile in 1 to 40)
		car.brake_until = world.time + 10
		car.update_brakes()
	TEST_ASSERT(car.brake_heat >= VEHICLE_BRAKE_FADE_START, "Hard braking at speed did not heat the brakes")
	TEST_ASSERT(car.get_brake_efficiency() < 1, "Cooked brakes did not fade")
	TEST_ASSERT(car.brakes_warned, "The driver was not warned about the brakes")
	car.brake_until = 0
	for(var/tile in 1 to 80)
		car.update_brakes()
	TEST_ASSERT_EQUAL(car.get_brake_efficiency(), 1, "The brakes never cooled")

	var/fresh_grip = car.get_cornering_grip()
	car.add_suspension_wear(0.5)
	TEST_ASSERT(car.get_cornering_grip() < fresh_grip, "A worn suspension did not cost any grip")
	TEST_ASSERT(car.suspension_warned, "A worn suspension went without notice")
	car.suspension_wear = 0
	car.crash_chassis(20, FALSE)
	TEST_ASSERT_EQUAL(car.suspension_wear, 20 * VEHICLE_SUSPENSION_CRASH_WEAR, "A crash did not wear the suspension by its speed")

/// Plating spares the hull a share of what hits it and is dented by it, so it spares less the more it has taken, until it
/// is hammered back into shape
/datum/unit_test/modular_vehicle_armor_wear/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/armor/plating = car.get_part_at(0, 1, VPART_SLOT_ARMOR)
	var/soak = plating.get_soak()
	TEST_ASSERT(soak > 0, "Fresh plating spared the hull nothing")

	car.obj_integrity = car.max_integrity - 50
	var/hull = car.obj_integrity
	car.on_part_hit(plating, 20, BRUTE, "melee")
	TEST_ASSERT_EQUAL(car.obj_integrity, hull + 20 * soak, "Plating did not hand the hull back its share")
	TEST_ASSERT(plating.dents > 0, "A hit did not dent the plating")
	TEST_ASSERT(plating.get_soak() < soak, "Dented plating spared the hull as much as fresh plating")

	plating.take_damage(30)
	var/dents = plating.dents
	plating.repair(30)
	TEST_ASSERT(plating.dents < dents, "Repairing plating did not take the dents out")

	plating.dents = 1
	TEST_ASSERT_EQUAL(plating.get_soak(), 0, "Plating beaten flat still spared the hull")
	TEST_ASSERT_EQUAL(plating.get_deflection(), 0, "Plating beaten flat still turned blows aside")

	// Claws and clubs glance off sound plating, and a crash isn't a blow
	for(var/datum/vehicle_part/armor/each in car.get_parts_by_slot(VPART_SLOT_ARMOR))
		each.dents = 1
	var/bare = car.run_obj_armor(100, BRUTE, "melee", NORTH)
	for(var/datum/vehicle_part/armor/each in car.get_parts_by_slot(VPART_SLOT_ARMOR))
		each.dents = 0
	var/plated = car.run_obj_armor(100, BRUTE, "melee", NORTH)
	TEST_ASSERT(abs((bare - plated) - VEHICLE_PLATE_DEFLECTION) < 0.5, "The plating on the hit side did not turn aside its share of a blow, [bare] against [plated]")
	car.body_impact = TRUE
	TEST_ASSERT(car.run_obj_armor(100, BRUTE, "melee", NORTH) > plated, "A crash was treated as a blow that glances off")
	car.body_impact = FALSE

	// The bodywork crumples before the part behind it does
	var/list/plates = car.get_parts_by_slot(VPART_SLOT_ARMOR)
	var/before_hit = 0
	for(var/datum/vehicle_part/armor/each in plates)
		before_hit += each.integrity
	car.damage_part_from_direction(40, NORTH)
	var/after_hit = 0
	for(var/datum/vehicle_part/armor/each in plates)
		after_hit += each.integrity
	var/shot_loss = before_hit - after_hit
	for(var/datum/vehicle_part/armor/each in plates)
		each.integrity = each.max_integrity
	before_hit = 0
	for(var/datum/vehicle_part/armor/each in plates)
		before_hit += each.integrity
	car.body_impact = TRUE
	car.damage_part_from_direction(40, NORTH)
	car.body_impact = FALSE
	after_hit = 0
	for(var/datum/vehicle_part/armor/each in plates)
		after_hit += each.integrity
	var/crash_loss = before_hit - after_hit
	TEST_ASSERT(abs(crash_loss - shot_loss * VEHICLE_CRASH_PART_SHARE) < 0.5, "A crash did not spare the part it hit its share, [crash_loss] against [shot_loss]")

/// Plating turns a share of every bullet aside, armor piercing rounds get more of it through, and nothing is immune.
/// Heavy plating takes more than the light kind.
/datum/unit_test/modular_vehicle_bullet_plating/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/list/plates = car.get_parts_by_slot(VPART_SLOT_ARMOR)
	for(var/datum/vehicle_part/armor/each in plates)
		each.dents = 1
	var/bare = car.run_obj_armor(100, BRUTE, "bullet", NORTH)
	for(var/datum/vehicle_part/armor/each in plates)
		each.dents = 0
	var/plated = car.run_obj_armor(100, BRUTE, "bullet", NORTH)
	TEST_ASSERT(abs((bare - plated) - VEHICLE_PLATE_BULLET_DEFLECTION) < 0.5, "The plating on the hit side did not turn aside its share of a bullet, [bare] against [plated]")
	TEST_ASSERT_EQUAL(car.run_obj_armor(100, BRUTE, "bullet", NORTH, 1), 100, "A fully armor piercing bullet was still turned aside")
	var/half_pierce = car.run_obj_armor(100, BRUTE, "bullet", NORTH, 0.5)
	TEST_ASSERT(half_pierce > plated && half_pierce < 100, "A half armor piercing bullet was not half turned aside")

	for(var/datum/vehicle_part/armor/each in plates)
		each.bullet_deflection = 10000
	TEST_ASSERT(abs(car.run_obj_armor(100, BRUTE, "bullet", NORTH) - bare * VEHICLE_MIN_BULLET_SHARE) < 0.5, "Plating made the hull immune to bullets")
	car.body_impact = TRUE
	TEST_ASSERT_EQUAL(car.run_obj_armor(100, BRUTE, "bullet", NORTH), bare, "A crash was turned aside like a bullet")
	car.body_impact = FALSE

	var/datum/vehicle_part/armor/light = new
	var/datum/vehicle_part/armor/heavy = new /datum/vehicle_part/armor/heavy
	TEST_ASSERT(heavy.max_integrity > light.max_integrity && heavy.mass > light.mass, "Heavy plating is not thicker and heavier than light plating")
	TEST_ASSERT(heavy.get_soak() > light.get_soak(), "Heavy plating spares the hull no more than light plating")
	TEST_ASSERT(heavy.get_deflection() > light.get_deflection(), "Heavy plating turns aside no more of a blow than light plating")
	TEST_ASSERT(heavy.get_bullet_deflection() > light.get_bullet_deflection(), "Heavy plating turns aside no more of a bullet than light plating")
	heavy.dents = 1
	TEST_ASSERT_EQUAL(heavy.get_bullet_deflection(), 0, "Plating beaten flat still turned bullets aside")
	qdel(light)
	qdel(heavy)

/// A run-flat tyre takes much more to burst, loses air slowly, and still grips and rolls when it is flat. A roll cage
/// takes the injury out of a crash and a bull bar helps a ram.
/datum/unit_test/modular_vehicle_combat_upgrades/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/wheel/ordinary = car.get_part_at(1, 1, VPART_SLOT_WHEEL)
	TEST_ASSERT(car.remove_part(ordinary), "The ordinary wheel could not come off")
	var/datum/vehicle_part/wheel/runflat/tyre = new(1, 1)
	TEST_ASSERT(car.install_part(tyre), "A run-flat wheel could not be bolted on")
	var/glancing = tyre.max_integrity * VEHICLE_BLOWOUT_FRACTION * 1.5
	TEST_ASSERT(glancing < tyre.max_integrity * VEHICLE_BLOWOUT_FRACTION * tyre.blowout_resist, "The test hit is not below the run-flat blowout")
	car.hit_tyre(tyre, glancing, "bullet")
	TEST_ASSERT(tyre.pressure >= 1, "A hit that bursts an ordinary tyre burst a run-flat one")
	car.hit_tyre(tyre, tyre.max_integrity * VEHICLE_BLOWOUT_FRACTION * tyre.blowout_resist, "bullet")
	TEST_ASSERT(tyre.is_flat(), "A big enough hit did not burst the run-flat tyre")

	var/datum/vehicle_part/wheel/plain = new
	plain.pressure = 0
	tyre.pressure = 0
	TEST_ASSERT(tyre.get_pressure_factor() > plain.get_pressure_factor(), "A flat run-flat tyre gripped no better than a flat ordinary one")
	TEST_ASSERT(tyre.get_deflation() < plain.get_deflation(), "A flat run-flat tyre dragged as much as a flat ordinary one")
	tyre.pressure = 1
	plain.puncture(TRUE)
	tyre.puncture(TRUE)
	TEST_ASSERT(tyre.leak < plain.leak, "A punctured run-flat tyre lost air as fast as an ordinary one")
	qdel(plain)

	TEST_ASSERT_EQUAL(car.get_crash_injury_factor(), 1, "A bare vehicle softened a crash")
	var/mob/living/carbon/human/bare_driver = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(bare_driver, TRUE), "The driver could not climb in")
	car.crash_hurt(bare_driver, VEHICLE_EJECT_MPH - 5, NORTH)
	var/bare_injury = bare_driver.getBruteLoss()
	TEST_ASSERT(bare_injury > 0, "A crash did not hurt the driver")
	car.mob_exit(bare_driver, TRUE)
	var/datum/vehicle_part/tool/roll_cage/cage = new(0, 0)
	TEST_ASSERT(car.install_part(cage), "A roll cage could not be bolted on")
	TEST_ASSERT(abs(car.get_crash_injury_factor() - VEHICLE_CAGE_CRASH_FACTOR) < 0.001, "A roll cage did not soften a crash")
	var/mob/living/carbon/human/caged_driver = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(caged_driver, TRUE), "The caged driver could not climb in")
	car.crash_hurt(caged_driver, VEHICLE_EJECT_MPH - 5, NORTH)
	TEST_ASSERT(caged_driver.getBruteLoss() < bare_injury, "A roll cage did not take the injury out of a crash")
	cage.take_damage(cage.max_integrity)
	TEST_ASSERT_EQUAL(car.get_crash_injury_factor(), 1, "A broken roll cage still softened a crash")

	var/datum/vehicle_part/tool/bull_bar/bar = new(1, 0)
	TEST_ASSERT(car.install_part(bar), "A bull bar could not be bolted on")
	TEST_ASSERT(abs(car.get_ram_multiplier() - bar.ram_damage_mult) < 0.001, "A bull bar did not add to the ram")
	TEST_ASSERT(abs(car.get_recoil_multiplier() - bar.recoil_mult) < 0.001, "A bull bar did not soak up recoil")

	var/datum/vehicle_part/window/glass = new
	var/datum/vehicle_part/window/armored/laminate = new
	TEST_ASSERT(laminate.max_integrity > glass.max_integrity, "An armored window is no tougher than a pane")
	qdel(glass)
	qdel(laminate)

/// Every armor and combat upgrade is a part somebody can build: the item gives the part and a recipe makes the item
/datum/unit_test/modular_vehicle_upgrade_items/Run()
	var/list/expected = list(
		/obj/item/vehicle_part/armor_plate = /datum/vehicle_part/armor,
		/obj/item/vehicle_part/heavy_armor_plate = /datum/vehicle_part/armor/heavy,
		/obj/item/vehicle_part/scrap_armor_plate = /datum/vehicle_part/armor/scrap,
		/obj/item/vehicle_part/ablative_armor_plate = /datum/vehicle_part/armor/ablative,
		/obj/item/vehicle_part/blast_armor_plate = /datum/vehicle_part/armor/blast,
		/obj/item/vehicle_part/heat_armor_plate = /datum/vehicle_part/armor/heat,
		/obj/item/vehicle_part/spiked_armor_plate = /datum/vehicle_part/armor/spiked,
		/obj/item/vehicle_part/wheel_guard = /datum/vehicle_part/guard/wheel,
		/obj/item/vehicle_part/engine_guard = /datum/vehicle_part/guard/engine,
		/obj/item/vehicle_part/tank_guard = /datum/vehicle_part/guard/tank,
		/obj/item/vehicle_part/runflat_wheel = /datum/vehicle_part/wheel/runflat,
		/obj/item/vehicle_part/armored_window = /datum/vehicle_part/window/armored,
		/obj/item/vehicle_part/roll_cage = /datum/vehicle_part/tool/roll_cage,
		/obj/item/vehicle_part/bull_bar = /datum/vehicle_part/tool/bull_bar,
	)
	for(var/item_type in expected)
		var/obj/item/vehicle_part/item = allocate(item_type)
		TEST_ASSERT(item.part && item.part.type == expected[item_type], "[item_type] did not hold a [expected[item_type]]")
		var/found = FALSE
		for(var/recipe_type in subtypesof(/datum/crafting_recipe/carpart))
			var/datum/crafting_recipe/recipe = new recipe_type
			found ||= recipe.result == item_type && length(recipe.reqs)
			qdel(recipe)
		TEST_ASSERT(found, "Nobody can craft [item_type]")

/// Oil makes a fast vehicle lose its grip and a slow one wrestle the wheel, runs out, and can't be gathered up
/datum/unit_test/modular_vehicle_oil_slick/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/obj/item/road_hazard/oil/can = new(here)
	var/obj/structure/road_hazard/oil/slick = can.lay(here, null)
	TEST_ASSERT(istype(slick) && slick.charges == can.charges, "An oil canister did not lay a slick with its charges")
	TEST_ASSERT(slick.GetComponent(/datum/component/slippery), "A slick of oil would not trip somebody on foot")
	TEST_ASSERT(!slick.gatherable, "Oil on the road could be gathered back up")

	set_car_speed(car, 2)
	var/top_mph = car.get_speed_mph()
	set_car_speed(car, 2, ((VEHICLE_OIL_MIN_MPH + VEHICLE_OIL_SPIN_MPH) / 2) / top_mph)
	var/charges = slick.charges
	TEST_ASSERT(slick.catch_vehicle(car), "A vehicle at a medium speed was not caught by the oil")
	TEST_ASSERT(car.spin_until <= world.time, "A medium speed spun the vehicle out on oil")
	TEST_ASSERT(car.get_wheel_angle() != 0, "A medium speed did not throw the wheel on oil")
	TEST_ASSERT_EQUAL(slick.charges, charges - 1, "A slick was not used up by the vehicle that crossed it")

	set_car_speed(car, 2, (VEHICLE_OIL_MIN_MPH - 1) / top_mph)
	TEST_ASSERT(!slick.catch_vehicle(car), "A crawling vehicle was troubled by oil")
	TEST_ASSERT_EQUAL(slick.charges, charges - 1, "A crawling vehicle used up some oil")

	set_car_speed(car, 2)
	TEST_ASSERT(slick.catch_vehicle(car), "A fast vehicle was not caught by the oil")
	TEST_ASSERT(car.spin_until > world.time, "A fast vehicle did not spin out on oil")
	TEST_ASSERT(QDELETED(slick), "A slick that was used up stayed on the road")

/// A mine bursts tyres, damages the hull and spins the vehicle, and hurts somebody on foot who steps on it
/datum/unit_test/modular_vehicle_mine/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/obj/item/road_hazard/mine/kit = new(here)
	var/obj/structure/road_hazard/mine/mine = kit.lay(here, null)
	TEST_ASSERT(istype(mine), "A road mine would not lay on a clear tile")
	set_car_speed(car, 2)
	var/before = car.obj_integrity
	TEST_ASSERT(mine.catch_vehicle(car), "A vehicle rolling over a mine did not set it off")
	TEST_ASSERT(QDELETED(mine), "A mine went off and stayed on the road")
	TEST_ASSERT_EQUAL(car.count_flat_tyres(), VEHICLE_MINE_WHEELS, "A mine did not burst the tyres it should")
	TEST_ASSERT(car.spin_until > world.time, "A mine did not throw the vehicle round")
	TEST_ASSERT(car.obj_integrity < before, "A mine did no harm to the hull")

	var/turf/elsewhere = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/turf/neighbour = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 3, run_loc_bottom_left.z)
	var/obj/item/road_hazard/mine/second = new(elsewhere)
	var/obj/structure/road_hazard/mine/buried = second.lay(elsewhere, null)
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, neighbour)
	TEST_ASSERT(buried && !walker.getBruteLoss(), "The test walker started hurt")
	walker.forceMove(elsewhere)
	TEST_ASSERT(walker.getBruteLoss() > 0, "A mine did not hurt the person who stepped on it")
	TEST_ASSERT(QDELETED(buried), "A mine stayed armed after it went off under somebody")

/// A hazard rack is loaded with road hazards, drops them out of the back last in first out with their charges, keeps them
/// when there is no room, spills them when it comes off and gives the driver the button for dropping them
/datum/unit_test/modular_vehicle_hazard_rack/Run()
	var/turf/start = locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/turf/behind = locate(start.x, start.y - 1, start.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, start)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, start)
	car.last_travel_dir = NORTH
	var/action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(!(/datum/action/vehicle/sealed/modular/hazard in action_list), "A vehicle with nowhere to keep hazards had the drop button")
	var/obj/item/road_hazard/early = new(start)
	TEST_ASSERT(!car.try_load_rack(early, driver), "A hazard was taken by a vehicle with no rack")
	qdel(early)

	var/datum/vehicle_part/tool/hazard_rack/rack = new(0, 0)
	TEST_ASSERT(car.install_part(rack), "A hazard rack could not be bolted on")
	action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/hazard in action_list, "A rack did not bring the drop button")
	TEST_ASSERT_EQUAL(car.get_hazard_rack(), rack, "The vehicle did not find its rack")
	TEST_ASSERT(car.mob_enter(driver, TRUE), "The driver could not board")
	TEST_ASSERT(!car.drop_hazard(driver), "An empty vehicle dropped a hazard")

	var/obj/item/road_hazard/spikes/spikes = new(start)
	var/obj/item/road_hazard/oil/oil = new(start)
	oil.charges = 1
	TEST_ASSERT(car.try_load_rack(spikes, driver) && QDELETED(spikes), "A spike strip was not slid into the rack")
	TEST_ASSERT(car.try_load_rack(oil, driver) && QDELETED(oil), "An oil canister was not slid into the rack")
	TEST_ASSERT_EQUAL(length(rack.stock), 2, "The rack did not keep what it was given")
	while(length(rack.stock) < VEHICLE_RACK_CAPACITY)
		TEST_ASSERT(rack.load_kit(new /obj/item/road_hazard/caltrops(start)), "The rack refused a hazard while it had room")
	var/obj/item/road_hazard/spare = new(start)
	TEST_ASSERT(car.try_load_rack(spare, driver) && !QDELETED(spare), "A full rack swallowed another hazard")
	qdel(spare)

	TEST_ASSERT(car.drop_hazard(driver), "The rack did not drop a hazard")
	TEST_ASSERT(locate(/obj/structure/road_hazard/caltrops) in behind, "The rack did not drop the hazard loaded last")
	TEST_ASSERT_EQUAL(length(rack.stock), VEHICLE_RACK_CAPACITY - 1, "A dropped hazard stayed in the rack")
	TEST_ASSERT(!car.drop_hazard(driver), "A hazard was laid on a tile that already had one")
	TEST_ASSERT_EQUAL(length(rack.stock), VEHICLE_RACK_CAPACITY - 1, "A hazard with no room to lay was lost from the rack")
	var/obj/structure/road_hazard/old = locate() in behind
	qdel(old)
	rack.stock.len = 0
	rack.stock += list(list(/obj/item/road_hazard/oil, 1))
	TEST_ASSERT(car.drop_hazard(driver), "The rack did not drop the oil")
	var/obj/structure/road_hazard/oil/slick = locate() in behind
	TEST_ASSERT(slick && slick.charges == 1, "A hazard lost its charges in the rack")

	rack.stock += list(list(/obj/item/road_hazard/mine, 1))
	TEST_ASSERT(car.remove_part(rack), "The rack could not come off")
	var/obj/item/road_hazard/mine/spilled = locate() in start
	TEST_ASSERT(spilled, "The hazards in a rack were lost when it came off")
	TEST_ASSERT(!length(rack.stock), "A rack that came off kept its hazards")
	qdel(spilled)
	qdel(rack)

/// Oil, mines and the rack can all be built
/datum/unit_test/modular_vehicle_hazard_recipes/Run()
	var/list/wanted = list(
		/obj/item/road_hazard/oil,
		/obj/item/road_hazard/mine,
		/obj/item/vehicle_part/hazard_rack,
	)
	for(var/item_type in wanted)
		var/found = FALSE
		for(var/recipe_type in subtypesof(/datum/crafting_recipe/roadhazard))
			var/datum/crafting_recipe/recipe = new recipe_type
			found ||= recipe.result == item_type && length(recipe.reqs)
			qdel(recipe)
		TEST_ASSERT(found, "Nobody can craft [item_type]")
	var/obj/item/vehicle_part/rack_item = allocate(/obj/item/vehicle_part/hazard_rack)
	TEST_ASSERT(rack_item.part && rack_item.part.type == /datum/vehicle_part/tool/hazard_rack, "The rack item did not hold a hazard rack")

/// A nitrous system is refilled from canisters, fires only with the engine going, raises the top speed without changing the
/// speed the vehicle is doing, heats and wears the engine, burns fuel, wears off, and has to recharge between charges
/datum/unit_test/modular_vehicle_nitro/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 1, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	var/action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(!(/datum/action/vehicle/sealed/modular/nitro in action_list), "A vehicle with no nitrous had the boost button")
	TEST_ASSERT(!car.start_nitro(), "A vehicle with no nitrous system boosted")
	var/obj/item/vehicle_nitro_canister/early = new(here)
	TEST_ASSERT(!car.try_load_nitro(early, driver) && !QDELETED(early), "A canister was used on a vehicle with no nitrous system")
	qdel(early)

	var/datum/vehicle_part/tool/nitro/nitro = new(0, 0)
	TEST_ASSERT(car.install_part(nitro), "A nitrous system could not be bolted on")
	action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/nitro in action_list, "A nitrous system did not bring the boost button")
	TEST_ASSERT(car.start_engine(), "The engine would not start")
	car.gear = VGEAR_DRIVE
	TEST_ASSERT(!car.start_nitro(), "An empty nitrous bottle boosted")

	var/obj/item/vehicle_nitro_canister/canister = new(here)
	TEST_ASSERT(car.try_load_nitro(canister, driver) && QDELETED(canister), "A canister did not refill the nitrous")
	TEST_ASSERT_EQUAL(nitro.charges, 1, "A canister did not add a charge")
	nitro.charges = nitro.max_charges
	var/obj/item/vehicle_nitro_canister/spare = new(here)
	TEST_ASSERT(car.try_load_nitro(spare, driver) && !QDELETED(spare), "A full bottle took another canister")
	qdel(spare)

	var/datum/vehicle_part/engine/engine = car.get_functional_engines()[1]
	var/base_delay = car.movedelay
	var/base_top = car.get_top_mph()
	car.speed_frac = 0.5
	car.last_drive_time = world.time
	car.last_drive_delay = 20
	var/mph_before = car.get_speed_mph()
	var/fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	var/heat_before = engine.heat
	var/wear_before = engine.wear
	TEST_ASSERT(car.start_nitro(driver), "The nitrous would not fire")
	TEST_ASSERT(car.nitro_active, "The nitrous was not flowing after it fired")
	TEST_ASSERT(car.movedelay < base_delay, "The nitrous did not raise the top speed")
	TEST_ASSERT(car.get_top_mph() > base_top * (VEHICLE_NITRO_SPEED - 0.05), "The nitrous raised the top speed too little")
	TEST_ASSERT(abs(car.get_speed_mph() - mph_before) < 0.5, "The nitrous jumped the speed instead of letting it build")
	TEST_ASSERT_EQUAL(nitro.charges, nitro.max_charges - 1, "A boost did not use a charge")
	TEST_ASSERT(car.get_fuel_amount(/datum/reagent/fuel) < fuel_before, "A boost burned no fuel")
	TEST_ASSERT(engine.heat > heat_before, "A boost did not heat the engine")
	TEST_ASSERT(engine.wear > wear_before, "A boost did not wear the engine")
	TEST_ASSERT(!car.start_nitro(driver), "The nitrous fired again while it was flowing")

	var/mph_boosted = car.get_speed_mph()
	car.end_nitro()
	TEST_ASSERT(!car.nitro_active, "The nitrous kept flowing after it ended")
	TEST_ASSERT(abs(car.movedelay - base_delay) < base_delay * 0.05, "The top speed did not come back after the boost")
	TEST_ASSERT(abs(car.get_speed_mph() - mph_boosted) < 0.5 || car.get_speed_mph() <= car.get_top_mph(), "The end of the boost jumped the speed")
	TEST_ASSERT(!car.start_nitro(driver), "The nitrous fired before the lines had recharged")
	car.nitro_ready_at = 0
	TEST_ASSERT(car.start_nitro(driver), "The nitrous would not fire once it had recharged")
	TEST_ASSERT(car.remove_part(nitro), "The nitrous system could not come off")
	TEST_ASSERT(!car.nitro_active && abs(car.movedelay - base_delay) < base_delay * 0.05, "Removing the system left the boost on")
	qdel(nitro)

/// The nitrous system and its canister can be built
/datum/unit_test/modular_vehicle_nitro_recipes/Run()
	var/list/wanted = list(
		/obj/item/vehicle_part/nitro,
		/obj/item/vehicle_nitro_canister,
	)
	for(var/item_type in wanted)
		var/found = FALSE
		for(var/recipe_type in subtypesof(/datum/crafting_recipe))
			var/datum/crafting_recipe/recipe = new recipe_type
			found ||= recipe.result == item_type && length(recipe.reqs)
			qdel(recipe)
		TEST_ASSERT(found, "Nobody can craft [item_type]")
	var/obj/item/vehicle_part/nitro_item = allocate(/obj/item/vehicle_part/nitro)
	TEST_ASSERT(nitro_item.part && nitro_item.part.type == /datum/vehicle_part/tool/nitro, "The nitrous item did not hold a nitrous system")

/// A tail gun only covers the arc behind the vehicle, and the driver fires it from the wheel
/datum/unit_test/modular_vehicle_tail_gun/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.setDir(NORTH)
	var/action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(!(/datum/action/vehicle/sealed/modular/tail_gun in action_list), "A vehicle with no tail gun had the button")
	TEST_ASSERT(!car.fire_tail_guns(driver), "A vehicle with no tail gun fired one")

	var/datum/vehicle_part/hardpoint/scattershot/tail/gun = new(0, 0)
	TEST_ASSERT(car.install_part(gun), "A tail gun could not be bolted on")
	action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/tail_gun in action_list, "A tail gun did not bring its button")

	var/turf/behind = locate(here.x, here.y - 4, here.z)
	var/turf/ahead = locate(here.x, here.y + 4, here.z)
	var/turf/side = locate(here.x + 4, here.y, here.z)
	var/turf/behind_corner = locate(here.x + 2, here.y - 4, here.z)
	TEST_ASSERT(gun.can_reach(behind), "The tail gun could not reach straight behind")
	TEST_ASSERT(gun.can_reach(behind_corner), "The tail gun could not reach behind and a little to the side")
	TEST_ASSERT(!gun.can_reach(ahead), "The tail gun could reach straight ahead")
	TEST_ASSERT(!gun.can_reach(side), "The tail gun could reach straight to the side")
	TEST_ASSERT(!gun.fire(driver, ahead), "The tail gun fired ahead")
	TEST_ASSERT_EQUAL(gun.ammo, gun.max_ammo, "A refused shot used ammo")
	car.setDir(SOUTH)
	TEST_ASSERT(gun.can_reach(ahead) && !gun.can_reach(behind), "The tail gun did not turn with the vehicle")
	car.setDir(NORTH)

	TEST_ASSERT(car.fire_tail_guns(driver), "The driver could not fire the tail gun")
	TEST_ASSERT_EQUAL(gun.ammo, gun.max_ammo - 1, "A tail gun shot did not use ammo")
	TEST_ASSERT(!car.fire_tail_guns(driver), "The tail gun fired again before it had cooled")
	gun.next_fire_time = 0
	gun.ammo = 0
	TEST_ASSERT(!car.fire_tail_guns(driver), "An empty tail gun fired")

	// A forward gun is not touched by the arc, and a gunner is not told to fire the tail gun
	var/datum/vehicle_part/hardpoint/scattershot/front = new(1, 0)
	TEST_ASSERT(front.can_reach(behind) && front.can_reach(ahead), "An ordinary mount lost its all-round aim")
	qdel(front)
	TEST_ASSERT(car.remove_part(gun), "The tail gun could not come off")
	qdel(gun)
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// A shot that stays where it was sent off from, so a test can see where it left and which way it was pointed
/obj/item/projectile/unit_test_aim
	name = "test shot"

/obj/item/projectile/unit_test_aim/fire(angle, atom/direct_target, spread_override)
	return

/// Guns fire from where they are mounted, at the very angle aimed, and shake loose as the vehicle moves
/datum/unit_test/modular_vehicle_aim/Run()
	var/turf/open/here = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 3, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/hardpoint/scattershot/tail/gun = new(0, 0)
	TEST_ASSERT(car.install_part(gun), "A tail gun could not be bolted on")
	gun.projectile_type = /obj/item/projectile/unit_test_aim

	// The muzzle is on the tile of the body nearest the mount, off its middle toward the mount
	var/turf/rear = locate(here.x, here.y - 1, here.z)
	var/list/muzzle = car.get_muzzle(gun)
	TEST_ASSERT_EQUAL(muzzle[1], rear, "A gun at the back did not fire from the back of the vehicle")
	TEST_ASSERT(muzzle[2] < 0, "A gun on the left of the vehicle did not fire from the left")
	var/datum/vehicle_part/hardpoint/scattershot/forward = new(1, 1)
	TEST_ASSERT_EQUAL(car.get_muzzle(forward)[1], here, "A gun at the front did not fire from the front of the vehicle")
	qdel(forward)
	var/bearing = car.get_aim_bearing(list(muzzle[4], muzzle[5]), null, locate(here.x + 4, here.y - 1, here.z), null)
	TEST_ASSERT_EQUAL(round(bearing), 90, "A gun at the back aimed at a tile level with it was not pointed straight across")
	car.setDir(EAST)
	TEST_ASSERT_EQUAL(car.get_muzzle(gun)[1], locate(here.x - 1, here.y, here.z), "The muzzle of a gun at the back did not turn with the vehicle")
	car.setDir(NORTH)

	// The driver fires the tail gun straight back off the nose, at its true angle rather than the nearest tile's
	car.nose_angle = 30
	muzzle = car.get_muzzle(gun)
	TEST_ASSERT(car.fire_tail_guns(driver), "The driver could not fire the tail gun with the nose turned a little")
	var/found_straight = FALSE
	var/shots = 0
	for(var/obj/item/projectile/unit_test_aim/shot in muzzle[1])
		shots++
		found_straight ||= shot.Angle == 210
		TEST_ASSERT(shot.pixel_x == muzzle[2] && shot.pixel_y == muzzle[3], "A shot did not leave from the mount")
		qdel(shot)
	TEST_ASSERT_EQUAL(shots, gun.projectiles_per_shot, "The tail gun's shots did not leave from its muzzle")
	TEST_ASSERT(found_straight, "No pellet went straight back along the nose")
	car.nose_angle = 0
	car.setDir(NORTH)

	// A parked vehicle holds its guns steady, a moving one throws them off, rough ground more so and a slide most of all
	gun.heat = 0
	TEST_ASSERT_EQUAL(gun.get_spread(), 0, "A cold gun on a parked vehicle had spread")
	car.speed_frac = 0.8
	car.last_drive_time = world.time
	car.last_drive_delay = 0
	var/moving = gun.get_spread()
	TEST_ASSERT(moving > 0, "A gun on a moving vehicle had no spread")
	var/datum/vehicle_part/hardpoint/turret/turret = new(1, 1)
	TEST_ASSERT(car.install_part(turret), "A turret could not be bolted on")
	TEST_ASSERT(turret.get_spread() < moving, "A stabilised turret was thrown off as much as a fixed gun")
	TEST_ASSERT(car.remove_part(turret), "The turret could not come off")
	qdel(turret)
	var/old_slowdown = here.slowdown
	here.slowdown = 2
	var/rough = gun.get_spread()
	here.slowdown = old_slowdown
	TEST_ASSERT(rough > moving, "Rough ground did not shake the gun more")
	car.drift_dir = EAST
	TEST_ASSERT(gun.get_spread() > moving, "A sliding vehicle did not shake the gun more")
	car.drift_dir = 0
	car.speed_frac = 0
	car.last_drive_time = 0

	TEST_ASSERT(car.remove_part(gun), "The tail gun could not come off")
	qdel(gun)
	for(var/obj/item/projectile/unit_test_aim/shot in world)
		qdel(shot)

/// A harpoon hooks the nearest vehicle ahead, drags both of them, and comes loose, snaps or breaks off
/// The harpoon's damage can puncture a tyre or wreck any part, which would drag the victim for a reason that has nothing to do with the chain
/datum/unit_test/modular_vehicle_harpoon/proc/mend_tyres(obj/vehicle/sealed/modular/target)
	for(var/datum/vehicle_part/part in target.parts)
		part.integrity = part.max_integrity
		part.wear = 0
	for(var/datum/vehicle_part/wheel/wheel in target.parts)
		wheel.pressure = 1
		wheel.leak = 0
	target.recalculate_stats()

/datum/unit_test/modular_vehicle_harpoon/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/turf/ahead = locate(here.x, here.y + 4, here.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/vehicle/sealed/modular/unit_test/victim = allocate(/obj/vehicle/sealed/modular/unit_test, ahead)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.setDir(NORTH)
	victim.setDir(EAST)
	var/action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(!(/datum/action/vehicle/sealed/modular/harpoon in action_list), "A vehicle with no harpoon had the button")
	TEST_ASSERT(!car.fire_harpoon(driver), "A vehicle with no harpoon fired one")

	var/datum/vehicle_part/tool/harpoon/harpoon = new(0, 0)
	TEST_ASSERT(car.install_part(harpoon), "A harpoon launcher could not be bolted on")
	action_list = car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/harpoon in action_list, "A harpoon launcher did not bring its button")
	TEST_ASSERT_EQUAL(car.find_harpoon_target(), victim, "The harpoon did not find the vehicle ahead")

	var/victim_delay = victim.movedelay
	var/car_delay = car.movedelay
	var/victim_hp = victim.obj_integrity
	TEST_ASSERT(car.fire_harpoon(driver), "The harpoon would not fire at a vehicle ahead")
	TEST_ASSERT(car.hook_target == victim && victim.hooked_by == car, "The harpoon did not hook on")
	TEST_ASSERT(victim.movedelay > victim_delay, "The hooked vehicle was not slowed")
	TEST_ASSERT(car.movedelay > car_delay, "The vehicle pulling on the chain was not slowed")
	TEST_ASSERT(victim.obj_integrity < victim_hp, "The harpoon did no damage")
	TEST_ASSERT(!car.fire_harpoon(driver), "The harpoon fired while it was already hooked on")

	mend_tyres(victim)
	car.release_harpoon()
	TEST_ASSERT(!car.hook_target && !victim.hooked_by, "Letting go left the hook in")
	TEST_ASSERT(abs(victim.movedelay - victim_delay) < 0.01 && abs(car.movedelay - car_delay) < 0.01, "Letting go did not bring the speeds back")
	TEST_ASSERT(!car.fire_harpoon(driver), "The harpoon fired again before it was reeled in")

	// Out of range, out of the cone and behind a wall find nothing
	car.harpoon_ready_at = 0
	victim.forceMove(locate(here.x, here.y + VEHICLE_HARPOON_RANGE + 3, here.z))
	TEST_ASSERT(!car.find_harpoon_target(), "The harpoon found a vehicle out of range")
	victim.forceMove(locate(here.x + 4, here.y, here.z))
	TEST_ASSERT(!car.find_harpoon_target(), "The harpoon found a vehicle off to the side")
	victim.forceMove(locate(here.x, here.y - 4, here.z))
	TEST_ASSERT(!car.find_harpoon_target(), "The harpoon found a vehicle behind")
	victim.forceMove(ahead)
	var/turf/middle = locate(here.x, here.y + 2, here.z)
	var/old_turf_type = middle.type
	middle.ChangeTurf(/turf/closed/wall)
	TEST_ASSERT(!car.find_harpoon_target(), "The harpoon went through a wall")
	middle = middle.ChangeTurf(old_turf_type)
	TEST_ASSERT_EQUAL(car.find_harpoon_target(), victim, "The harpoon did not find the vehicle again once the wall was gone")

	// The chain runs out of time, snaps when stretched, and is let go when either end is lost
	TEST_ASSERT(car.fire_harpoon(driver), "The harpoon would not fire a second time")
	car.harpoon_expires = world.time + 100
	victim.forceMove(locate(here.x, here.y + VEHICLE_HARPOON_RANGE + VEHICLE_HARPOON_SNAP_EXTRA + 2, here.z))
	car.check_harpoon()
	TEST_ASSERT(!car.hook_target && !victim.hooked_by, "A stretched chain did not snap")

	victim.forceMove(ahead)
	car.harpoon_ready_at = 0
	TEST_ASSERT(car.fire_harpoon(driver), "The harpoon would not fire a third time")
	car.harpoon_expires = world.time
	car.check_harpoon()
	TEST_ASSERT(!car.hook_target && !victim.hooked_by, "A chain that had run out of time stayed on")

	car.harpoon_ready_at = 0
	TEST_ASSERT(car.fire_harpoon(driver), "The harpoon would not fire a fourth time")
	mend_tyres(victim)
	TEST_ASSERT(car.remove_part(harpoon), "The harpoon launcher could not come off")
	TEST_ASSERT(!car.hook_target && !victim.hooked_by, "Removing the launcher left the victim hooked")
	TEST_ASSERT(abs(victim.movedelay - victim_delay) < 0.01, "Removing the launcher left the victim slowed: [victim.movedelay] vs [victim_delay]")
	TEST_ASSERT(car.install_part(harpoon), "The harpoon launcher could not go back on")
	car.harpoon_ready_at = 0
	TEST_ASSERT(car.fire_harpoon(driver), "The harpoon would not fire a fifth time")
	harpoon.take_damage(harpoon.max_integrity)
	TEST_ASSERT(!car.hook_target && !victim.hooked_by, "A smashed launcher kept its hold")
	qdel(harpoon)

/// The tail gun and the harpoon launcher can be built
/datum/unit_test/modular_vehicle_harpoon_recipes/Run()
	var/list/wanted = list(
		/obj/item/vehicle_part/tail_gun,
		/obj/item/vehicle_part/harpoon,
	)
	for(var/item_type in wanted)
		var/found = FALSE
		for(var/recipe_type in subtypesof(/datum/crafting_recipe))
			var/datum/crafting_recipe/recipe = new recipe_type
			found ||= recipe.result == item_type && length(recipe.reqs)
			qdel(recipe)
		TEST_ASSERT(found, "Nobody can craft [item_type]")
	var/obj/item/vehicle_part/tail_item = allocate(/obj/item/vehicle_part/tail_gun)
	TEST_ASSERT(tail_item.part && tail_item.part.type == /datum/vehicle_part/hardpoint/scattershot/tail, "The tail gun item did not hold a tail gun")
	var/obj/item/vehicle_part/harpoon_item = allocate(/obj/item/vehicle_part/harpoon)
	TEST_ASSERT(harpoon_item.part && harpoon_item.part.type == /datum/vehicle_part/tool/harpoon, "The harpoon item did not hold a harpoon launcher")

/// Side blades rake a vehicle that is alongside: they cut the tyres on the side that met them, burst them at speed, gouge
/// the bodywork and wear themselves, and add to what the vehicle does to somebody it runs down
/datum/unit_test/modular_vehicle_side_blades/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/vehicle/sealed/modular/unit_test/victim = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x + 1, here.y, here.z))
	var/obj/vehicle/sealed/modular/unit_test/ahead = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x, here.y + 1, here.z))
	car.setDir(NORTH)
	victim.setDir(NORTH)
	ahead.setDir(NORTH)
	TEST_ASSERT(!car.rake_with_blades(victim, 20), "A vehicle with no blades raked another")
	TEST_ASSERT_EQUAL(car.get_runover_multiplier(), 1, "A vehicle with no blades hit harder")

	var/datum/vehicle_part/tool/side_blades/blades = new(0, 0)
	TEST_ASSERT(car.install_part(blades), "Side blades could not be bolted on")
	TEST_ASSERT(car.get_runover_multiplier() > 1, "Blades did not make a run down hit harder")
	TEST_ASSERT(car.is_alongside(victim) && !car.is_alongside(ahead), "A vehicle dead ahead was counted as alongside")
	TEST_ASSERT(!car.rake_with_blades(ahead, 20), "The blades raked a vehicle dead ahead")
	TEST_ASSERT(!car.rake_with_blades(victim, VEHICLE_BLADE_MPH - 1), "The blades raked at a crawl")

	var/victim_hp = victim.obj_integrity
	var/blade_hp = blades.integrity
	TEST_ASSERT(car.rake_with_blades(victim, VEHICLE_BLADE_MPH + 2), "The blades did not rake a vehicle alongside")
	var/cut = 0
	for(var/datum/vehicle_part/wheel/wheel in victim.parts)
		var/side = victim.get_wheel_side(wheel)
		if(side == -1)
			TEST_ASSERT(wheel.leak > 0 && !wheel.is_flat(), "A tyre on the side that met the blades was not cut")
			cut++
		else
			TEST_ASSERT(wheel.leak <= 0 && wheel.pressure >= 1, "A tyre on the far side was cut")
	TEST_ASSERT_EQUAL(cut, 2, "The blades did not reach both tyres on that side")
	TEST_ASSERT(victim.obj_integrity < victim_hp, "The blades did no damage to the bodywork")
	TEST_ASSERT(blades.integrity < blade_hp, "Raking did not wear the blades")

	var/obj/vehicle/sealed/modular/unit_test/second = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x - 1, here.y, here.z))
	second.setDir(NORTH)
	TEST_ASSERT(car.rake_with_blades(second, VEHICLE_BLADE_BURST_MPH + 5), "The blades did not rake a vehicle on the other side")
	var/burst = 0
	for(var/datum/vehicle_part/wheel/wheel in second.parts)
		if(second.get_wheel_side(wheel) == 1 && wheel.is_flat())
			burst++
	TEST_ASSERT_EQUAL(burst, 2, "A fast rake did not burst the tyres on the near side")

	// Through an actual collision, whichever of the two drove into the other
	var/obj/vehicle/sealed/modular/unit_test/rammed = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x + 1, here.y, here.z))
	rammed.setDir(NORTH)
	rammed.speed_frac = 0
	set_car_speed(car, 2)
	car.next_collision_time = 0
	rammed.next_collision_time = 0
	TEST_ASSERT(car.collide_with_vehicle(rammed), "The collision was not dealt with")
	var/cut_in_crash = FALSE
	for(var/datum/vehicle_part/wheel/wheel in rammed.parts)
		cut_in_crash ||= wheel.is_flat() || wheel.leak > 0
	TEST_ASSERT(cut_in_crash, "A collision alongside did not let the blades at the tyres")

	blades.take_damage(blades.max_integrity)
	TEST_ASSERT(!car.rake_with_blades(victim, 40), "Wrecked blades still raked")
	TEST_ASSERT_EQUAL(car.get_runover_multiplier(), 1, "Wrecked blades still added to a run down")
	qdel(blades)

/// A set of side blades can be built
/datum/unit_test/modular_vehicle_side_blades_recipes/Run()
	var/found = FALSE
	for(var/recipe_type in subtypesof(/datum/crafting_recipe))
		var/datum/crafting_recipe/recipe = new recipe_type
		found ||= recipe.result == /obj/item/vehicle_part/side_blades && length(recipe.reqs)
		qdel(recipe)
	TEST_ASSERT(found, "Nobody can craft side blades")
	var/obj/item/vehicle_part/side_blades/blades_item = allocate(/obj/item/vehicle_part/side_blades)
	TEST_ASSERT(blades_item.part && blades_item.part.type == /datum/vehicle_part/tool/side_blades, "The blades item did not hold side blades")

/// Whoever is aboard weighs on the vehicle, and what they wear most of all
/datum/unit_test/modular_vehicle_occupant_weight/Run()
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test)
	var/mob/living/carbon/human/plain = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/armored = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/suited = allocate(/mob/living/carbon/human)
	ADD_TRAIT(suited, TRAIT_PA_WEAR, TRAIT_GENERIC)
	var/obj/item/clothing/suit/armor/heavy/metal/plate = allocate(/obj/item/clothing/suit/armor/heavy/metal)
	var/obj/item/clothing/suit/armor/power_armor/t51b/power = allocate(/obj/item/clothing/suit/armor/power_armor/t51b)
	armored.equip_to_slot(plate, SLOT_WEAR_SUIT)
	suited.equip_to_slot(power, SLOT_WEAR_SUIT)
	TEST_ASSERT(armored.wear_suit == plate && suited.wear_suit == power, "The test subjects could not be dressed")

	var/plain_mass = car.get_occupant_mass(plain)
	TEST_ASSERT_EQUAL(plain_mass, VEHICLE_OCCUPANT_MASS, "A bare person did not weigh a body")
	TEST_ASSERT(car.get_occupant_mass(armored) > plain_mass, "Wearing armor added no weight")
	TEST_ASSERT(car.get_occupant_mass(suited) >= plain_mass + VEHICLE_POWER_ARMOR_MASS, "Power armor was not much heavier than plain clothes")
	TEST_ASSERT(car.get_occupant_mass(suited) > car.get_occupant_mass(armored), "Power armor was no heavier than ordinary armor")

	var/empty_mass = car.total_mass
	TEST_ASSERT(car.mob_enter(plain, TRUE), "The driver could not climb in")
	TEST_ASSERT_EQUAL(car.total_mass, empty_mass + plain_mass, "A rider did not add to the vehicle's mass")
	TEST_ASSERT(car.mob_enter(armored, TRUE), "The armored passenger could not climb in")
	TEST_ASSERT_EQUAL(car.total_mass, empty_mass + plain_mass + car.get_occupant_mass(armored), "Two riders did not both add to the vehicle's mass")
	car.mob_exit(armored, TRUE)
	car.mob_exit(plain, TRUE)
	TEST_ASSERT_EQUAL(car.total_mass, empty_mass, "The vehicle kept the weight of riders who got out")

/// Power armor needs a roomy seat, and armor takes some of the sting out of a crash
/datum/unit_test/modular_vehicle_bulky_riders/Run()
	var/turf/here = run_loc_bottom_left
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/suited = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/armored = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/bare = allocate(/mob/living/carbon/human, here)
	ADD_TRAIT(suited, TRAIT_PA_WEAR, TRAIT_GENERIC)
	var/obj/item/clothing/suit/armor/power_armor/t51b/power = allocate(/obj/item/clothing/suit/armor/power_armor/t51b)
	var/obj/item/clothing/suit/armor/heavy/metal/plate = allocate(/obj/item/clothing/suit/armor/heavy/metal)
	suited.equip_to_slot(power, SLOT_WEAR_SUIT)
	armored.equip_to_slot(plate, SLOT_WEAR_SUIT)
	TEST_ASSERT(car.is_bulky(suited) && !car.is_bulky(armored) && !car.is_bulky(bare), "Only the power armor wearer should be bulky")

	TEST_ASSERT(!car.mob_enter(suited, TRUE), "Power armor squeezed into an ordinary seat")
	TEST_ASSERT(findtext(car.get_enter_blocker(suited, suited), "bulky"), "The power armor wearer was not told they are too bulky")
	TEST_ASSERT(!car.is_occupant(suited), "A refused boarding still counted as an occupant")
	TEST_ASSERT(car.mob_enter(bare, TRUE), "The driver could not climb in")
	var/datum/vehicle_part/seat/ordinary = car.get_seat_of(bare)
	TEST_ASSERT(ordinary && !ordinary.roomy, "The driver did not take an ordinary seat")

	// A bench in the open has the room
	car.mob_exit(bare, TRUE)
	car.remove_part(car.get_part_at(1, 0, VPART_SLOT_SEAT))
	TEST_ASSERT(car.install_part(new /datum/vehicle_part/seat/troop(1, 0)), "A troop bench could not be bolted in")
	TEST_ASSERT(car.mob_enter(suited, TRUE), "Power armor did not fit on the troop bench")
	var/datum/vehicle_part/seat/bench = car.get_seat_of(suited)
	TEST_ASSERT(bench?.roomy, "The power armor wearer was not given the roomy seat")
	TEST_ASSERT(car.mob_enter(bare, TRUE), "The driver could not climb in")
	TEST_ASSERT(car.get_seat_blocker(bare, bench), "A seat held by somebody else was offered")
	TEST_ASSERT(!car.change_seat(suited, car.get_seat_of(bare)), "Power armor slid into a seat that is too small")
	car.mob_exit(suited, TRUE)
	car.mob_exit(bare, TRUE)

	// Vehicles built for it let everybody sit anywhere
	var/obj/vehicle/sealed/modular/truck/ncr/truck = allocate(/obj/vehicle/sealed/modular/truck/ncr, here)
	TEST_ASSERT(truck.seat_fits(suited, truck.get_part_at(0, 3, VPART_SLOT_SEAT)), "Power armor did not fit the cab of a truck")

	TEST_ASSERT_EQUAL(car.get_armor_crash_factor(bare), 1, "Going without armor softened a crash")
	var/armored_factor = car.get_armor_crash_factor(armored)
	TEST_ASSERT(armored_factor < 1 && armored_factor >= 1 - VEHICLE_CRASH_ARMOR_SOFTEN, "Armor did not soften a crash within its limit")
	TEST_ASSERT(car.get_armor_crash_factor(suited) < 1, "Power armor did not soften a crash")

/// Axles are rated by vehicle and wheel, and a heavy load wears the running gear faster
/datum/unit_test/modular_vehicle_load_strain/Run()
	var/turf/here = run_loc_bottom_left
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/vehicle/sealed/modular/buggy/buggy = allocate(/obj/vehicle/sealed/modular/buggy, here)
	var/obj/vehicle/sealed/modular/truck/ncr/truck = allocate(/obj/vehicle/sealed/modular/truck/ncr, here)
	TEST_ASSERT(buggy.wheel_capacity < car.wheel_capacity && car.wheel_capacity < truck.wheel_capacity, "Wheel ratings did not rise from buggy to car to truck: [buggy.wheel_capacity], [car.wheel_capacity], [truck.wheel_capacity]")
	var/datum/vehicle_part/wheel/plain_wheel = new(0, 0)
	var/datum/vehicle_part/wheel/offroad/offroad_wheel = new(0, 0)
	var/datum/vehicle_part/wheel/runflat/runflat_wheel = new(0, 0)
	TEST_ASSERT(offroad_wheel.max_load > plain_wheel.max_load && runflat_wheel.max_load > plain_wheel.max_load, "Tougher wheels did not carry more")
	qdel(plain_wheel)
	qdel(offroad_wheel)
	qdel(runflat_wheel)

	TEST_ASSERT_EQUAL(car.get_load_strain(), 1, "A lightly loaded vehicle was strained")
	TEST_ASSERT(!car.load_warned, "A lightly loaded vehicle warned of overload")

	var/obj/vehicle/sealed/modular/unit_test/heavy = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	heavy.wheel_load_mult = 0.2
	heavy.recalculate_stats()
	TEST_ASSERT(heavy.get_load_ratio() > 1, "The test vehicle was not overloaded")
	TEST_ASSERT(heavy.get_load_strain() > 1 && heavy.get_load_strain() <= VEHICLE_LOAD_STRAIN_MAX, "An overloaded vehicle was not strained within the limit")
	TEST_ASSERT(heavy.load_warned, "An overloaded vehicle did not warn its driver")

	car.wear_down_wheels(here)
	heavy.wear_down_wheels(here)
	var/datum/vehicle_part/wheel/light_wheel = locate() in car.parts
	var/datum/vehicle_part/wheel/heavy_wheel = locate() in heavy.parts
	TEST_ASSERT(heavy_wheel.wear > light_wheel.wear, "An overloaded vehicle did not wear its tyres faster")

	set_car_speed(car, 2)
	set_car_speed(heavy, 2)
	car.brake_until = world.time + 100
	heavy.brake_until = world.time + 100
	car.update_brakes()
	heavy.update_brakes()
	TEST_ASSERT(heavy.brake_heat > car.brake_heat, "An overloaded vehicle did not heat its brakes faster")

	heavy.wheel_load_mult = 1
	heavy.recalculate_stats()
	TEST_ASSERT_EQUAL(heavy.get_load_strain(), 1, "The strain stayed once the load was within the rating")
	TEST_ASSERT(!heavy.load_warned, "The overload warning did not reset")

/// The gearbox keys act on the vehicle for its driver only, and saves made before they existed are given them
/datum/unit_test/modular_vehicle_gear_keybinds/Run()
	var/turf/here = run_loc_bottom_left
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human, here)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.mob_enter(rider), "The test crew could not board")
	TEST_ASSERT(car.start_engine(driver), "The engine did not start")

	var/list/names = list("vehicle_shift_up", "vehicle_shift_down", "vehicle_park", "vehicle_reverse", "vehicle_neutral", "vehicle_drive", "vehicle_toggle_manual")
	for(var/name in names)
		var/datum/keybinding/vehicle/gearbox/kb = GLOB.keybindings_by_name[name]
		TEST_ASSERT(istype(kb) && kb.category == CATEGORY_VEHICLE, "The [name] keybind is missing or in the wrong category")
		TEST_ASSERT(kb.get_car(driver) == car, "The [name] keybind did not find the driver's vehicle")
		TEST_ASSERT(!kb.get_car(rider) && !kb.get_car(bystander), "The [name] keybind worked for somebody who isn't driving")

	var/datum/keybinding/vehicle/gearbox/shift_up = GLOB.keybindings_by_name["vehicle_shift_up"]
	var/datum/keybinding/vehicle/gearbox/shift_down = GLOB.keybindings_by_name["vehicle_shift_down"]
	var/datum/keybinding/vehicle/gearbox/select/park = GLOB.keybindings_by_name["vehicle_park"]
	var/datum/keybinding/vehicle/gearbox/select/reverse = GLOB.keybindings_by_name["vehicle_reverse"]
	var/datum/keybinding/vehicle/gearbox/select/neutral = GLOB.keybindings_by_name["vehicle_neutral"]
	var/datum/keybinding/vehicle/gearbox/select/drive = GLOB.keybindings_by_name["vehicle_drive"]
	var/datum/keybinding/vehicle/gearbox/manual = GLOB.keybindings_by_name["vehicle_toggle_manual"]

	shift_up.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_REVERSE, "Shift Up did not move the lever from Park to Reverse")
	shift_up.use_on(car, driver)
	shift_up.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "Shift Up did not walk the lever up to Drive")
	shift_down.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_NEUTRAL, "Shift Down did not move the lever from Drive to Neutral")
	reverse.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_REVERSE, "The Reverse key did not go straight to Reverse")
	drive.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "The Drive key did not go straight to Drive")
	neutral.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_NEUTRAL, "The Neutral key did not go straight to Neutral")
	park.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_PARK, "The Park key did not go straight to Park")

	// The lever still refuses what the gearbox would refuse
	drive.use_on(car, driver)
	car.speed_frac = 0.8
	car.last_drive_time = world.time
	car.last_drive_delay = 0
	park.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, VGEAR_DRIVE, "The Park key put a rolling vehicle in Park")
	car.speed_frac = 0

	manual.use_on(car, driver)
	TEST_ASSERT(car.manual_mode, "The manual key did not switch the gearbox to manual")
	shift_up.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.manual_gear, 2, "Shift Up on a manual box did not pick the next gear")
	manual.use_on(car, driver)
	TEST_ASSERT(!car.manual_mode, "The manual key did not switch the gearbox back to automatic")

	// A vehicle with no gearbox says so rather than doing nothing
	car.has_transmission = FALSE
	var/gear_before = car.gear
	shift_up.use_on(car, driver)
	TEST_ASSERT_EQUAL(car.gear, gear_before, "A vehicle with no gearbox changed gear")
	car.has_transmission = TRUE

	// Saves from before the keys existed are given them, and a bind that was cleared or moved is left alone
	var/datum/preferences/old_save = new
	old_save.hotkeys = TRUE
	old_save.modless_key_bindings = list()
	old_save.key_bindings = list("W" = list("North"), "Unbound" = list("vehicle_shift_down"), "ShiftU" = list("vehicle_shift_up"))
	old_save.add_missing_keybindings()
	TEST_ASSERT("vehicle_park" in old_save.key_bindings["P"], "An old save was not given the Park key")
	TEST_ASSERT("vehicle_toggle_manual" in old_save.key_bindings["I"], "An old save was not given the manual key")
	TEST_ASSERT("vehicle_reverse" in old_save.key_bindings["Unbound"], "An old save was not given the unbound Reverse key")
	TEST_ASSERT(!("vehicle_shift_down" in old_save.key_bindings["J"]), "A cleared keybind came back")
	TEST_ASSERT(!("vehicle_shift_up" in old_save.key_bindings["U"]), "A moved keybind came back at its default")
	old_save.add_missing_keybindings()
	TEST_ASSERT_EQUAL(length(old_save.key_bindings["P"]), 1, "Adding the missing keys twice doubled them up")
	qdel(old_save)

/// A gun heats as it fires, throws its shots wide when hot, jams at full heat, frees itself once it has cooled and can be cleared by hand
/datum/unit_test/modular_vehicle_weapon_heat/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/hardpoint/lmg/gun = new(0, 0)
	TEST_ASSERT(car.install_part(gun), "A machine gun could not be bolted on")
	var/turf/target = locate(here.x, here.y + 4, here.z)

	TEST_ASSERT(gun.fire(driver, target), "A cold gun did not fire")
	TEST_ASSERT(gun.get_heat() > 0, "Firing did not heat the barrel")
	TEST_ASSERT_EQUAL(gun.get_heat_spread(), 0, "A barely warm gun threw its shots wide")

	gun.heat = 0.8
	gun.heat_time = world.time
	TEST_ASSERT(gun.get_heat_spread() > 0, "A hot gun did not lose accuracy")
	gun.heat = VEHICLE_GUN_JAM_HEAT - gun.heat_per_shot / 2
	gun.next_fire_time = 0
	TEST_ASSERT(gun.fire(driver, target), "The shot that overheated the gun did not fire")
	TEST_ASSERT(gun.jammed, "A gun at full heat did not jam")
	TEST_ASSERT(findtext(gun.get_condition_text(), "JAMMED"), "A jammed gun did not say so")

	gun.next_fire_time = 0
	var/ammo_before = gun.ammo
	TEST_ASSERT(!gun.fire(driver, target), "A jammed gun fired")
	TEST_ASSERT_EQUAL(gun.ammo, ammo_before, "A jammed gun used ammo")

	gun.heat_time = world.time - 600
	TEST_ASSERT(!gun.is_jammed(), "A jammed gun did not free itself after cooling")
	TEST_ASSERT_EQUAL(gun.get_heat(), 0, "A gun left to cool kept its heat")
	gun.next_fire_time = 0
	TEST_ASSERT(gun.fire(driver, target), "A cooled gun did not fire")

	gun.heat = 1
	gun.heat_time = world.time
	gun.jammed = TRUE
	gun.clear_jam()
	TEST_ASSERT(!gun.jammed, "Clearing a jam did not free the gun")
	TEST_ASSERT(gun.heat <= VEHICLE_GUN_CLEARED_HEAT, "A cleared gun was left cold")
	TEST_ASSERT(gun.heat > VEHICLE_GUN_UNJAM_HEAT, "A gun cleared by hand did not stay hot")
	TEST_ASSERT(car.remove_part(gun), "The machine gun could not come off")
	qdel(gun)
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// Belts of armor-piercing and incendiary rounds load into a gun, refuse to mix, are fired ahead of standard rounds and run out
/datum/unit_test/modular_vehicle_special_ammo/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/hardpoint/scattershot/gun = new(0, 0)
	TEST_ASSERT(car.install_part(gun), "A cannon could not be bolted on")
	var/turf/target = locate(here.x, here.y + 4, here.z)
	var/cap = round(gun.max_ammo * VEHICLE_SPECIAL_AMMO_SHARE)
	TEST_ASSERT(!car.has_special_ammo(), "A fresh gun had special rounds")

	var/obj/item/vehicle_ammo/armor_piercing/belt = allocate(/obj/item/vehicle_ammo/armor_piercing)
	var/obj/item/vehicle_ammo/incendiary/other_belt = allocate(/obj/item/vehicle_ammo/incendiary)
	TEST_ASSERT(car.try_load_special(belt, driver), "A belt of armor-piercing rounds was not taken")
	TEST_ASSERT_EQUAL(gun.special_ammo, cap, "The gun did not fill with armor-piercing rounds")
	TEST_ASSERT_EQUAL(gun.special_kind, SPECIAL_AMMO_AP, "The gun did not know what it was loaded with")
	TEST_ASSERT_EQUAL(belt.rounds, VEHICLE_SPECIAL_AMMO_BELT - cap, "The belt was not used up by what went in")
	TEST_ASSERT(gun.uses_special(), "Loading special rounds did not select them")
	TEST_ASSERT(car.has_special_ammo(), "The vehicle did not know it had special rounds")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/ammo in car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "Loading special rounds did not bring the ammo button")
	TEST_ASSERT(car.try_load_special(other_belt, driver), "A belt that did not fit was not at least answered")
	TEST_ASSERT_EQUAL(gun.special_kind, SPECIAL_AMMO_AP, "Incendiary rounds were mixed into armor-piercing")
	TEST_ASSERT_EQUAL(other_belt.rounds, VEHICLE_SPECIAL_AMMO_BELT, "A refused belt lost rounds")

	var/standard = gun.ammo
	TEST_ASSERT(gun.fire(driver, target), "The gun did not fire special rounds")
	TEST_ASSERT_EQUAL(gun.special_ammo, cap - 1, "A special shot did not use a special round")
	TEST_ASSERT_EQUAL(gun.ammo, standard, "A special shot used a standard round")
	TEST_ASSERT(car.cycle_ammo(driver), "The ammo button did nothing")
	TEST_ASSERT(!gun.uses_special(), "Cycling did not go back to standard rounds")
	gun.next_fire_time = 0
	gun.heat = 0
	TEST_ASSERT(gun.fire(driver, target), "The gun did not fire standard rounds")
	TEST_ASSERT_EQUAL(gun.ammo, standard - 1, "A standard shot did not use a standard round")
	TEST_ASSERT_EQUAL(gun.special_ammo, cap - 1, "A standard shot used a special round")
	TEST_ASSERT(car.cycle_ammo(driver) && gun.uses_special(), "Cycling did not go back to special rounds")

	gun.special_ammo = 1
	gun.next_fire_time = 0
	gun.heat = 0
	TEST_ASSERT(gun.fire(driver, target), "The last special round did not fire")
	TEST_ASSERT_EQUAL(gun.special_ammo, 0, "The last special round was not spent")
	TEST_ASSERT(!gun.uses_special() && !gun.special_kind, "A gun out of special rounds did not go back to standard")
	TEST_ASSERT(!car.cycle_ammo(driver), "Cycling with nothing loaded did something")
	TEST_ASSERT(car.remove_part(gun), "The cannon could not come off")
	qdel(gun)
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// An incendiary round sets people alight, and sets a vehicle alight when it is leaking, or sometimes when it is not
/datum/unit_test/modular_vehicle_incendiary/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/datum/vehicle_part/fuel_tank/tank = car.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	car.add_fuel(/datum/reagent/fuel, 100)

	car.catch_incendiary(0)
	TEST_ASSERT(!car.blazing, "A sound tank caught fire with no chance of it")
	tank.leaking = TRUE
	car.catch_incendiary(0)
	TEST_ASSERT(car.blazing, "An incendiary hit on a leaking tank did not set the vehicle alight")
	car.douse_fire()
	tank.leaking = FALSE
	car.catch_incendiary(100)
	TEST_ASSERT(car.blazing, "A sure incendiary hit did not set the vehicle alight")
	car.douse_fire()

	var/obj/item/projectile/bullet/incendiary/vehicle/round = new(here)
	tank.leaking = TRUE
	round.on_hit(car)
	TEST_ASSERT(car.blazing, "An incendiary round hitting a leaking tank did not set the vehicle alight")
	qdel(round)

/// A flamethrower burns the vehicle's fuel, scorches a short line ahead of it, sets people and vehicles in it alight and only reaches the front
/datum/unit_test/modular_vehicle_flamethrower/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, locate(here.x, here.y + 2, here.z))
	var/obj/vehicle/sealed/modular/unit_test/rival = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x, here.y + 3, here.z))
	var/datum/vehicle_part/fuel_tank/rival_tank = rival.get_part_at(1, 1, VPART_SLOT_FUEL_TANK)
	car.setDir(NORTH)
	rival.setDir(NORTH)
	car.add_fuel(/datum/reagent/fuel, 100)
	rival.add_fuel(/datum/reagent/fuel, 100)
	rival_tank.leaking = TRUE

	var/datum/vehicle_part/hardpoint/flamethrower/flamer = new(0, 0)
	TEST_ASSERT(car.install_part(flamer), "A flamethrower could not be bolted on")
	TEST_ASSERT(/datum/action/vehicle/sealed/modular/tail_gun in car.autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"], "A flamethrower did not bring the driver's weapon button")
	TEST_ASSERT_EQUAL(flamer.get_aim_label(), "Forward", "The flamethrower did not say it aims forward")
	var/datum/vehicle_part/hardpoint/scattershot/tail/tail = new(0, 0)
	var/datum/vehicle_part/hardpoint/lmg/free_mount = new(0, 0)
	TEST_ASSERT_EQUAL(tail.get_aim_label(), "Rear", "The tail gun did not say it aims to the rear")
	TEST_ASSERT_EQUAL(free_mount.get_aim_label(), "All-round", "A free mount did not say it aims all round")
	qdel(tail)
	qdel(free_mount)
	var/list/weapons = car.ui_data(driver)["weapons"]
	TEST_ASSERT_EQUAL(length(weapons), 1, "The console did not list the weapon")
	TEST_ASSERT(weapons[1]["usesFuel"], "The console did not say the flamethrower burns fuel")

	var/fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	TEST_ASSERT(car.fire_tail_guns(driver), "The driver could not fire the flamethrower")
	TEST_ASSERT(car.get_fuel_amount(/datum/reagent/fuel) < fuel_before, "The flamethrower used no fuel")
	TEST_ASSERT(victim.fire_stacks > 0, "Somebody standing in the flames was not set alight")
	TEST_ASSERT(rival.blazing, "A leaking vehicle caught in the flames did not catch fire")
	TEST_ASSERT(!car.blazing, "The flamethrower set its own vehicle alight")

	flamer.next_fire_time = 0
	flamer.heat = 0
	var/turf/behind = locate(here.x, here.y - 4, here.z)
	fuel_before = car.get_fuel_amount(/datum/reagent/fuel)
	TEST_ASSERT(!flamer.fire(driver, behind), "The flamethrower fired backwards")
	TEST_ASSERT_EQUAL(car.get_fuel_amount(/datum/reagent/fuel), fuel_before, "A refused burst used fuel")

	car.consume_fuel(/datum/reagent/fuel, 1000)
	TEST_ASSERT(!flamer.fire(driver, locate(here.x, here.y + 3, here.z)), "A flamethrower with no fuel fired")
	TEST_ASSERT(car.remove_part(flamer), "The flamethrower could not come off")
	qdel(flamer)

/// The flamethrower's jet burns the people it washes over, through to the vehicle it splashes against and whoever rides
/// that vehicle in the open, and goes no further
/datum/unit_test/modular_vehicle_flamethrower_burns_people/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 1, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, locate(here.x, here.y + 2, here.z))
	var/mob/living/simple_animal/hostile/critter = allocate(/mob/living/simple_animal/hostile, locate(here.x, here.y + 2, here.z))
	var/obj/vehicle/sealed/modular/unit_test/rival = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x, here.y + 3, here.z))
	var/mob/living/carbon/human/rider = allocate(/mob/living/carbon/human, rival.loc)
	var/turf/beyond = locate(here.x, here.y + 6, here.z)
	var/mob/living/carbon/human/sheltered = allocate(/mob/living/carbon/human, beyond)
	car.setDir(NORTH)
	rival.setDir(NORTH)
	car.add_fuel(/datum/reagent/fuel, 100)
	TEST_ASSERT(rival.mob_enter(rider, TRUE), "The rider could not board the other vehicle")
	var/datum/vehicle_part/seat/rider_seat = rival.get_seat_of(rider)
	TEST_ASSERT(rider_seat, "The rider did not take a seat")
	rider_seat.open_air = TRUE
	var/datum/vehicle_part/hardpoint/flamethrower/flamer = new(0, 0)
	TEST_ASSERT(car.install_part(flamer), "A flamethrower could not be bolted on")
	var/critter_health = critter.health

	var/fired_at = world.time
	TEST_ASSERT(flamer.fire(driver, locate(here.x, here.y + 5, here.z)), "The flamethrower did not fire")
	TEST_ASSERT(victim.getFireLoss() > 0, "The jet did not burn somebody standing in it")
	TEST_ASSERT(victim.has_status_effect(/datum/status_effect/flame_afterburn), "Somebody caught in the jet did not keep burning")
	TEST_ASSERT(critter.health < critter_health, "The jet did not burn a creature standing in it")
	TEST_ASSERT(rival.cook_left > 0, "The jet did not bake the cabin of the vehicle it splashed against")
	TEST_ASSERT(rider.getFireLoss() > 0, "The jet did not burn somebody riding in the open")
	TEST_ASSERT_EQUAL(sheltered.getFireLoss(), 0, "The jet went through a vehicle to burn somebody behind it")
	TEST_ASSERT_EQUAL(flamer.next_fire_time, fired_at + flamer.cooldown, "The flamethrower did not pulse at its rate")
	TEST_ASSERT(car.remove_part(flamer), "The flamethrower could not come off")
	qdel(flamer)

/// Holding the mouse down keeps firing only what is automatic, and leaves the rate of fire to the guns; a rotary gun spins
/// up before it fires, and a gun kept firing holds its cadence between server ticks
/datum/unit_test/modular_vehicle_automatic_fire/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 3, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/gunship/car = allocate(/obj/vehicle/sealed/modular/unit_test/gunship, here)
	car.setDir(NORTH)
	car.remove_part(car.get_part_at(1, 0, VPART_SLOT_SEAT), TRUE)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/gunner = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(car.mob_enter(driver, TRUE) && car.mob_enter(gunner, TRUE), "The crew could not board")
	var/datum/vehicle_part/hardpoint/lmg/lmg = locate() in car.parts
	var/datum/vehicle_part/hardpoint/rocket_pod/pod = locate() in car.parts
	TEST_ASSERT_EQUAL(car.get_autoclick_delay(gunner), world.tick_lag, "Holding the trigger on the guns did not keep firing")
	TEST_ASSERT(isnull(car.get_autoclick_delay(driver)), "The driver's clicks fired the gunner's guns")
	LAZYSET(car.weapon_choice, gunner, pod)
	TEST_ASSERT(isnull(car.get_autoclick_delay(gunner)), "Holding the trigger kept firing rockets")
	LAZYREMOVE(car.weapon_choice, gunner)

	var/turf/far = locate(here.x, here.y + 5, here.z)
	lmg.next_fire_time = world.time - world.tick_lag / 2
	var/held_from = lmg.next_fire_time
	TEST_ASSERT(lmg.fire(gunner, far, null), "The machine gun did not fire")
	TEST_ASSERT_EQUAL(lmg.next_fire_time, held_from + lmg.cooldown, "A gun kept firing lost its cadence to the server tick")

	var/datum/vehicle_part/hardpoint/lmg/rotary/rotary = new(0, 0)
	TEST_ASSERT(car.remove_part(lmg, TRUE), "The machine gun could not come off to make room")
	TEST_ASSERT(car.install_part(rotary), "The rotary gun could not be bolted on")
	var/ammo_before = rotary.ammo
	TEST_ASSERT(!rotary.fire(gunner, far, null), "A rotary gun fired before it spun up")
	TEST_ASSERT_EQUAL(rotary.ammo, ammo_before, "A rotary gun spinning up used ammo")
	TEST_ASSERT_EQUAL(rotary.next_fire_time, world.time + rotary.spin_up, "A rotary gun did not wait to spin up")
	rotary.next_fire_time = 0
	TEST_ASSERT(rotary.fire(gunner, far, null), "A spun-up rotary gun did not fire")
	TEST_ASSERT_EQUAL(rotary.ammo, ammo_before - rotary.rounds_per_shot, "A rotary gun did not fire its rounds each cycle")
	TEST_ASSERT(car.remove_part(rotary, TRUE), "The rotary gun could not come off")
	qdel(rotary)
	for(var/obj/item/projectile/shot in world)
		qdel(shot)

/// The flamethrower and both kinds of special ammunition can be built
/datum/unit_test/modular_vehicle_weapon_recipes/Run()
	var/list/wanted = list(
		/obj/item/vehicle_part/flamethrower,
		/obj/item/vehicle_part/machine_gun,
		/obj/item/vehicle_part/heavy_machine_gun,
		/obj/item/vehicle_part/rotary_gun,
		/obj/item/vehicle_part/rocket_pod,
		/obj/item/vehicle_part/grenade_launcher,
		/obj/item/vehicle_part/ammo_rack,
		/obj/item/vehicle_part/gunner_seat,
		/obj/item/vehicle_ammo/armor_piercing,
		/obj/item/vehicle_ammo/incendiary,
	)
	for(var/item_type in wanted)
		var/found = FALSE
		for(var/recipe_type in subtypesof(/datum/crafting_recipe))
			var/datum/crafting_recipe/recipe = new recipe_type
			found ||= recipe.result == item_type && length(recipe.reqs)
			qdel(recipe)
		TEST_ASSERT(found, "Nobody can craft [item_type]")
	var/obj/item/vehicle_part/flame_item = allocate(/obj/item/vehicle_part/flamethrower)
	TEST_ASSERT(flame_item.part && flame_item.part.type == /datum/vehicle_part/hardpoint/flamethrower, "The flamethrower item did not hold a flamethrower")
	var/obj/item/vehicle_part/gunner_seat/gunner_item = allocate(/obj/item/vehicle_part/gunner_seat)
	TEST_ASSERT(gunner_item.part && gunner_item.part.type == /datum/vehicle_part/seat/gunner, "The gunner's seat item did not hold a gunner's seat")

/// Plating only protects the side it is on, lasers and energy bolts are turned aside a little less than bullets, and a
/// blast takes the plating before it takes anything behind it
/datum/unit_test/modular_vehicle_plating_sides/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	TEST_ASSERT_EQUAL(car.get_bullet_deflection(NORTH), VEHICLE_PLATE_BULLET_DEFLECTION, "The plated front did not turn aside a bullet")
	TEST_ASSERT_EQUAL(car.get_bullet_deflection(SOUTH), 0, "Plating on the front turned a bullet aside from the rear")
	var/front_bullet = car.run_obj_armor(100, BRUTE, "bullet", NORTH)
	var/rear_bullet = car.run_obj_armor(100, BRUTE, "bullet", SOUTH)
	TEST_ASSERT(front_bullet < rear_bullet, "A bullet did as much to the plated front as to the bare rear")
	var/front_melee = car.run_obj_armor(100, BRUTE, "melee", NORTH)
	var/rear_melee = car.run_obj_armor(100, BRUTE, "melee", SOUTH)
	TEST_ASSERT(front_melee < rear_melee, "A blow did as much to the plated front as to the bare rear")

	var/laser_gain = car.run_obj_armor(100, BURN, "laser", SOUTH) - car.run_obj_armor(100, BURN, "laser", NORTH)
	var/bullet_gain = rear_bullet - front_bullet
	TEST_ASSERT(laser_gain > 0, "Plating did nothing against a laser")
	TEST_ASSERT(laser_gain < bullet_gain, "A laser was turned aside as well as a bullet")
	TEST_ASSERT(car.run_obj_armor(100, BURN, "energy", SOUTH) > car.run_obj_armor(100, BURN, "energy", NORTH), "Plating did nothing against an energy bolt")
	TEST_ASSERT_EQUAL(car.run_obj_armor(100, BURN, "laser", NORTH, 1), car.run_obj_armor(100, BURN, "laser", SOUTH, 1), "An armor piercing laser was still turned aside by the plating")

	var/datum/vehicle_part/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	var/engine_before = engine.integrity
	var/plate_before = 0
	var/list/plates = car.get_parts_by_slot(VPART_SLOT_ARMOR)
	for(var/datum/vehicle_part/armor/each in plates)
		plate_before += each.integrity
	car.take_damage(40, BRUTE, "bomb", FALSE)
	var/plate_after = 0
	for(var/datum/vehicle_part/armor/each in plates)
		plate_after += each.integrity
	TEST_ASSERT(plate_after < plate_before, "A blast went past the plating")
	TEST_ASSERT_EQUAL(engine.integrity, engine_before, "A blast hurt the engine before the plating")

/// Each plating material is good at something: scrap is weak, ablative tiles stop beams and crack fast, blast plating
/// spares the whole vehicle from an explosion
/datum/unit_test/modular_vehicle_plating_materials/Run()
	var/datum/vehicle_part/armor/steel = new
	var/datum/vehicle_part/armor/heavy/heavy = new
	var/datum/vehicle_part/armor/scrap/scrap = new
	var/datum/vehicle_part/armor/ablative/ablative = new
	var/datum/vehicle_part/armor/blast/blast = new
	TEST_ASSERT(scrap.get_bullet_deflection() < steel.get_bullet_deflection(), "Scrap stopped a bullet as well as steel")
	TEST_ASSERT(scrap.mass < steel.mass, "Scrap plating weighs as much as steel")
	TEST_ASSERT(ablative.get_energy_deflection() > heavy.get_energy_deflection(), "Ablative tiles did not stop a beam better than heavy steel")
	TEST_ASSERT(ablative.get_bullet_deflection() < heavy.get_bullet_deflection(), "Ablative tiles stopped a bullet as well as heavy steel")
	TEST_ASSERT(blast.get_blast_resist() > heavy.get_blast_resist() && heavy.get_blast_resist() > steel.get_blast_resist(), "The plating did not turn aside a blast in order of how thick it is")
	steel.add_dents(20)
	ablative.add_dents(20)
	TEST_ASSERT(ablative.dents > steel.dents, "Ablative tiles dented no faster than steel")
	TEST_ASSERT(ablative.get_energy_deflection() < ablative.energy_deflection, "Dented ablative tiles still stopped a full beam")
	ablative.take_damage(ablative.max_integrity / 2)
	ablative.repair(ablative.max_integrity)
	TEST_ASSERT_EQUAL(ablative.dents, 0, "Repairing ablative tiles left them dented")
	qdel(steel)
	qdel(heavy)
	qdel(scrap)
	qdel(ablative)
	qdel(blast)

	var/turf/here = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	TEST_ASSERT_EQUAL(car.get_blast_resist(), 0, "Plain plating turned a blast aside")
	var/bare_blast = car.run_obj_armor(100, BRUTE, "bomb")
	TEST_ASSERT(car.install_part(new /datum/vehicle_part/armor/blast(0, 0)) && car.install_part(new /datum/vehicle_part/armor/blast(1, 0)), "Blast plating could not be bolted on")
	TEST_ASSERT(car.get_blast_resist() > 0, "Blast plating did not turn a blast aside")
	TEST_ASSERT(car.run_obj_armor(100, BRUTE, "bomb") < bare_blast, "A blast did as much to a vehicle in blast plating")

/// The console and the examine text say which sides are plated, and new plating goes where there is the least of it
/datum/unit_test/modular_vehicle_plating_placement/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 4, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/list/sides = list()
	for(var/list/side in car.get_armor_coverage())
		sides[side["label"]] = side
	TEST_ASSERT_EQUAL(sides["Front"]["plated"], 2, "The front was not read as plated")
	TEST_ASSERT_EQUAL(sides["Rear"]["plated"], 0, "The rear was read as plated")
	TEST_ASSERT_EQUAL(sides["Left"]["plated"], 1, "Half the left was not read as plated")
	TEST_ASSERT_EQUAL(sides["Left"]["cells"], 2, "The left did not count two cells")
	TEST_ASSERT(sides["Front"]["bullet"] > sides["Rear"]["bullet"], "The readout gave the bare rear as much as the plated front")
	TEST_ASSERT(findtext(jointext(car.describe_armor(), ""), "front"), "Examining the car did not mention its plated front")

	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human)
	var/list/data = car.ui_data(driver)
	TEST_ASSERT_EQUAL(length(data["armorSides"]), 4, "The console did not list the four sides")
	TEST_ASSERT_EQUAL(data["blastResist"], 0, "The console showed a blast resistance for plain plating")

	var/list/spot = car.find_install_spot(new /datum/vehicle_part/armor)
	TEST_ASSERT(spot && spot[2] == 0, "New plating did not go on the bare rear")
	var/datum/vehicle_part/armor/first = new
	TEST_ASSERT(car.fit_part(first), "A plate could not be fitted")
	TEST_ASSERT_EQUAL(first.y_offset, 0, "The plate did not go on the rear")
	var/datum/vehicle_part/armor/second = new
	TEST_ASSERT(car.fit_part(second), "A second plate could not be fitted")
	TEST_ASSERT(second.y_offset == 0 && second.x_offset != first.x_offset, "The second plate did not take the other rear cell")
	TEST_ASSERT(!car.fit_part(new /datum/vehicle_part/armor), "A plate was fitted with no outer cell left for it")
	sides.Cut()
	for(var/list/side in car.get_armor_coverage())
		sides[side["label"]] = side
	TEST_ASSERT_EQUAL(sides["Rear"]["plated"], 2, "The rear was not read as plated once it was armored")
	TEST_ASSERT_EQUAL(sides["Left"]["plated"], 2, "The left was not read as plated once the corner was armored")

/// Guards go only over the part they cover, and take the hits meant for it until they break
/datum/unit_test/modular_vehicle_guards/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 5, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/guard/engine/hood = new
	var/list/spot = car.find_install_spot(hood)
	TEST_ASSERT(spot && spot[1] == 0 && spot[2] == 1, "The hood did not go over the engine")
	TEST_ASSERT(car.fit_part(hood), "The hood could not be fitted")
	TEST_ASSERT(!car.find_install_spot(new /datum/vehicle_part/guard/engine), "A second hood found somewhere to go")
	var/datum/vehicle_part/guard/tank/tank_guard = new
	TEST_ASSERT(car.fit_part(tank_guard) && tank_guard.x_offset == 1 && tank_guard.y_offset == 1, "The tank guard did not go over the fuel tank")
	var/datum/vehicle_part/engine = car.get_part_at(0, 1, VPART_SLOT_ENGINE)
	TEST_ASSERT(car.get_guard_for(engine) == hood, "The hood was not found over the engine")

	var/datum/vehicle_part/wheel/guarded = car.get_part_at(0, 0, VPART_SLOT_WHEEL)
	var/datum/vehicle_part/guard/wheel/skirt = new(0, 0)
	TEST_ASSERT(car.install_part(skirt), "A tyre guard could not be bolted over a tyre")
	TEST_ASSERT(car.get_guard_for(guarded) == skirt, "The tyre guard was not found over the tyre")
	var/tyre_before = guarded.integrity
	for(var/i in 1 to 200) // each hit lands on a random part of the rear, and only one in three on the tyre or its guard
		car.damage_part_from_direction(0.1, SOUTH, BRUTE, "melee")
	TEST_ASSERT_EQUAL(guarded.integrity, tyre_before, "A hit got past the guard to the tyre")
	TEST_ASSERT(skirt.integrity < skirt.max_integrity, "The tyre guard took none of the hits")
	skirt.take_damage(skirt.max_integrity)
	TEST_ASSERT(!car.get_guard_for(guarded), "A broken guard still stood over the tyre")

/// Plating on the side a shot comes from stops some of the shots that would have reached somebody inside
/datum/unit_test/modular_vehicle_plating_cover/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 6, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	TEST_ASSERT(abs(car.get_side_cover(NORTH) - VEHICLE_PLATE_COVER) < 0.001, "A fully plated front did not give full cover")
	TEST_ASSERT(abs(car.get_side_cover(WEST) - VEHICLE_PLATE_COVER / 2) < 0.001, "A half plated side did not give half cover")
	TEST_ASSERT_EQUAL(car.get_side_cover(SOUTH), 0, "A bare rear gave cover")
	for(var/datum/vehicle_part/armor/plating in car.get_parts_by_slot(VPART_SLOT_ARMOR))
		plating.take_damage(plating.max_integrity)
	TEST_ASSERT_EQUAL(car.get_side_cover(NORTH), 0, "Shot-up plating still gave cover")

/// Heat-shielded plating spares the vehicle from fire, spiked plating cuts what claws at it and makes the front ram harder
/datum/unit_test/modular_vehicle_plating_heat_spikes/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 7, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/turf/ahead = locate(here.x, here.y + 2, here.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	TEST_ASSERT_EQUAL(car.get_heat_resist(), 0, "Plain plating turned a fire aside")
	TEST_ASSERT_EQUAL(car.get_spike_damage(NORTH), 0, "Plain plating had spikes")
	var/bare_fire = car.run_obj_armor(100, BURN, "fire")
	var/bare_ram = car.get_ram_multiplier()
	for(var/datum/vehicle_part/armor/plating in car.get_parts_by_slot(VPART_SLOT_ARMOR))
		car.remove_part(plating, TRUE)

	TEST_ASSERT(car.install_part(new /datum/vehicle_part/armor/heat(0, 1)) && car.install_part(new /datum/vehicle_part/armor/heat(1, 1)), "Heat-shielded plating could not be bolted on")
	TEST_ASSERT(car.get_heat_resist() > 0, "Heat-shielded plating did not turn a fire aside")
	TEST_ASSERT(car.run_obj_armor(100, BURN, "fire") < bare_fire, "A fire did as much to a vehicle in heat-shielded plating")
	TEST_ASSERT(car.get_heat_resist() <= VEHICLE_MAX_HEAT_RESIST, "Heat resistance went past its cap")
	for(var/datum/vehicle_part/armor/plating in car.get_parts_by_slot(VPART_SLOT_ARMOR))
		car.remove_part(plating, TRUE)

	TEST_ASSERT(car.install_part(new /datum/vehicle_part/armor/spiked(0, 1)) && car.install_part(new /datum/vehicle_part/armor/spiked(1, 1)), "Spiked plating could not be bolted on")
	TEST_ASSERT_EQUAL(car.get_spike_damage(NORTH), VEHICLE_SPIKED_PLATE_DAMAGE, "The spiked front did not carry its spikes")
	TEST_ASSERT_EQUAL(car.get_spike_damage(SOUTH), 0, "The bare rear carried spikes")
	TEST_ASSERT(car.get_ram_multiplier() > bare_ram, "Spikes on the front did not make the vehicle ram harder")
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, ahead)
	car.attack_generic(attacker, 10, BRUTE, "melee")
	TEST_ASSERT(attacker.getBruteLoss() > 0, "Clawing at spiked plating did not cut the attacker")

/// A plate shot to pieces is torn off and leaves steel behind, and sheets of steel patch up what is left
/datum/unit_test/modular_vehicle_plating_loss_patch/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 8, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	car.setDir(NORTH)
	var/datum/vehicle_part/armor/doomed = car.get_part_at(0, 1, VPART_SLOT_ARMOR)
	var/datum/vehicle_part/armor/damaged = car.get_part_at(1, 1, VPART_SLOT_ARMOR)
	doomed.take_damage(doomed.max_integrity)
	TEST_ASSERT(!(doomed in car.parts), "A shot-up plate stayed on the vehicle")
	TEST_ASSERT(!car.get_part_at(0, 1, VPART_SLOT_ARMOR), "A torn-off plate left its cell plated")
	var/obj/item/stack/sheet/metal/scrap = locate() in here
	TEST_ASSERT(scrap && scrap.amount == doomed.scrap_sheets, "A torn-off plate did not leave its steel behind")
	qdel(scrap)
	TEST_ASSERT(car.install_part(new /datum/vehicle_part/armor(0, 1)), "A new plate could not be bolted into the bare cell")

	damaged.take_damage(100)
	damaged.add_dents(damaged.max_integrity)
	var/before = damaged.integrity
	var/obj/item/stack/sheet/metal/steel = allocate(/obj/item/stack/sheet/metal, here, 3)
	TEST_ASSERT(car.get_patch_target() == damaged, "The plate that needed patching was not picked")
	TEST_ASSERT(car.patch_plating(steel) == damaged, "A sheet of steel did not patch the plate")
	TEST_ASSERT_EQUAL(damaged.integrity, before + VEHICLE_SHEET_REPAIR, "A sheet of steel did not put its integrity back")
	TEST_ASSERT(damaged.dents < 1, "Patching left the plate as dented as before")
	TEST_ASSERT_EQUAL(steel.amount, 2, "Patching did not use up a sheet")
	var/obj/item/stack/sheet/plasteel/tough = allocate(/obj/item/stack/sheet/plasteel, here, 1)
	var/after = damaged.integrity
	TEST_ASSERT(car.patch_plating(tough) == damaged, "A sheet of plasteel did not patch the plate")
	TEST_ASSERT_EQUAL(damaged.integrity, min(damaged.max_integrity, after + VEHICLE_SHEET_REPAIR * 2), "Plasteel did not patch twice as much as steel")
	damaged.repair(damaged.max_integrity)
	damaged.dents = 0
	TEST_ASSERT(!car.get_patch_target(), "A sound plate was still picked for patching")
	TEST_ASSERT(!car.patch_plating(steel), "A sheet was used with nothing to patch")
	TEST_ASSERT_EQUAL(steel.amount, 2, "A sheet was used up with nothing to patch")

/// Heavy guns kick the vehicle: a gun pointing ahead slows it and one pointing back doesn't, and a rocket pod fires, runs dry and is reloaded by hand
/datum/unit_test/modular_vehicle_rockets_recoil/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 2, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, locate(here.x + 5, here.y, here.z))
	car.setDir(NORTH)
	var/datum/vehicle_part/hardpoint/rocket_pod/pod = new(0, 0)
	var/datum/vehicle_part/hardpoint/scattershot/tail/tail = new(1, 0)
	TEST_ASSERT(car.install_part(pod), "A rocket pod could not be bolted on")
	TEST_ASSERT(car.install_part(tail), "A tail gun could not be bolted on")
	TEST_ASSERT(pod.fires_forward(), "The rocket pod did not say it fires ahead")
	TEST_ASSERT(!tail.fires_forward(), "The tail gun said it fires ahead")

	car.speed_frac = 0.8
	car.gun_recoil(tail)
	TEST_ASSERT_EQUAL(car.speed_frac, 0.8, "A gun pointing backwards slowed the vehicle")
	car.gun_recoil(pod)
	TEST_ASSERT(car.speed_frac < 0.8, "A rocket pod firing ahead did not slow the vehicle")
	car.speed_frac = 0
	car.gun_recoil(pod)
	TEST_ASSERT_EQUAL(car.speed_frac, 0, "The recoil moved a vehicle that was standing still")

	var/turf/far = locate(here.x, here.y + 5, here.z)
	TEST_ASSERT_EQUAL(pod.ammo, VEHICLE_ROCKET_CAPACITY, "The pod did not start loaded")
	TEST_ASSERT(pod.fire(driver, far, null), "The rocket pod did not fire")
	TEST_ASSERT_EQUAL(pod.ammo, VEHICLE_ROCKET_CAPACITY - 1, "A rocket was not used up")
	for(var/obj/item/projectile/bullet/vehicle_rocket/shot in range(9, here))
		qdel(shot)

	pod.ammo = 0
	pod.next_fire_time = 0
	pod.heat = 0
	TEST_ASSERT(!pod.fire(driver, far, null), "An empty rocket pod fired")
	var/obj/item/vehicle_rocket/rocket = allocate(/obj/item/vehicle_rocket)
	TEST_ASSERT(car.try_load_hardpoint(rocket, driver), "A rocket was not accepted by the pod")
	TEST_ASSERT_EQUAL(pod.ammo, 1, "A rocket did not load into the pod")
	TEST_ASSERT(QDELETED(rocket), "A loaded rocket was not used up")
	var/obj/item/ammo_casing/shotgun/shell = allocate(/obj/item/ammo_casing/shotgun)
	TEST_ASSERT(!pod.reload(shell, driver), "A shotgun shell was loaded into a rocket pod")

/// A grenade launcher takes any grenade and lobs it primed, and a pulse takes a vehicle's electrics out for longer the stronger it is
/datum/unit_test/modular_vehicle_grenades_emp/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 3, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, locate(here.x + 5, here.y, here.z))
	car.setDir(NORTH)
	var/datum/vehicle_part/hardpoint/grenade_launcher/launcher = new(0, 0)
	TEST_ASSERT(car.install_part(launcher), "A grenade launcher could not be bolted on")
	TEST_ASSERT_EQUAL(launcher.ammo, 0, "The launcher started loaded")
	var/obj/item/grenade/empgrenade/pulse = allocate(/obj/item/grenade/empgrenade, driver.loc)
	var/obj/item/grenade/empgrenade/live = allocate(/obj/item/grenade/empgrenade, driver.loc)
	live.active = TRUE
	TEST_ASSERT(car.try_load_hardpoint(live, driver), "A primed grenade was not dealt with")
	TEST_ASSERT_EQUAL(launcher.ammo, 0, "A primed grenade went into the launcher")
	TEST_ASSERT(car.try_load_hardpoint(pulse, driver), "A grenade was not accepted by the launcher")
	TEST_ASSERT_EQUAL(launcher.ammo, 1, "A grenade did not load")
	TEST_ASSERT(!pulse.loc, "A loaded grenade was still lying around")
	TEST_ASSERT(launcher.fire(driver, locate(here.x, here.y + 5, here.z), null), "The launcher did not fire")
	TEST_ASSERT_EQUAL(launcher.ammo, 0, "A grenade was not used up")
	TEST_ASSERT(pulse.active, "A launched grenade was not primed")
	TEST_ASSERT(pulse.loc, "A launched grenade did not leave the launcher")

	var/obj/vehicle/sealed/modular/unit_test/victim = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x + 3, here.y + 3, here.z))
	var/obj/vehicle/sealed/modular/unit_test/grazed = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x + 3, here.y + 6, here.z))
	var/datum/vehicle_part/battery/battery = locate() in victim.parts
	var/datum/vehicle_part/battery/other_battery = locate() in grazed.parts
	TEST_ASSERT(battery && other_battery && victim.get_battery_charge() > 0, "The test vehicle has no charged battery")
	victim.headlights_on = TRUE
	TEST_ASSERT(!victim.is_emp_dead(), "The electrics were dead before any pulse")
	victim.emp_act(100)
	grazed.emp_act(30)
	TEST_ASSERT(victim.is_emp_dead(), "A pulse did not kill the electrics")
	TEST_ASSERT_EQUAL(victim.get_battery_charge(), 0, "A dead vehicle still showed charge")
	TEST_ASSERT_EQUAL(battery.charge, 0, "A full-strength pulse left charge in the battery")
	TEST_ASSERT_EQUAL(victim.draw_power(1), 0, "Power could be drawn from a vehicle with dead electrics")
	TEST_ASSERT_EQUAL(victim.add_power(5), 0, "Dead electrics took a charge")
	TEST_ASSERT(!victim.has_ignition_power(), "A vehicle with dead electrics could start")
	TEST_ASSERT(!victim.headlights_on, "A pulse left the headlights on")
	TEST_ASSERT(grazed.is_emp_dead(), "A weak pulse did nothing")
	TEST_ASSERT(grazed.emp_until < victim.emp_until, "A weak pulse killed the electrics as long as a strong one")
	TEST_ASSERT(other_battery.charge > 0 && other_battery.charge < other_battery.max_charge, "A weak pulse did not drain the battery by part")
	grazed.emp_until = 0
	TEST_ASSERT(grazed.get_battery_charge() > 0, "The electrics did not come back after the pulse")

/// An ammo rack feeds a gun that has run dry, makes it wait a moment, only takes ammo somebody's guns use, and blows up if it is wrecked loaded
/datum/unit_test/modular_vehicle_ammo_rack/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 4, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/car = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, locate(here.x + 5, here.y, here.z))
	car.setDir(NORTH)
	var/datum/vehicle_part/hardpoint/lmg/gun = new(0, 0)
	var/datum/vehicle_part/tool/ammo_rack/rack = new(1, 0)
	TEST_ASSERT(car.install_part(gun), "A machine gun could not be bolted on")
	TEST_ASSERT(!car.try_load_ammo_rack(allocate(/obj/item/ammo_casing/a556), driver), "Ammo was loaded into a rack that was not there")
	TEST_ASSERT(car.install_part(rack), "An ammo rack could not be bolted on")
	TEST_ASSERT_EQUAL(car.get_ammo_rack(), rack, "The vehicle did not find its rack")
	TEST_ASSERT(car.has_weapon_caliber(CALIBER_556), "The vehicle did not know its gun takes 5.56mm")
	TEST_ASSERT(!car.has_weapon_caliber(CALIBER_SHOTGUN), "The vehicle thought it had a shotgun")

	var/obj/item/ammo_casing/shell = allocate(/obj/item/ammo_casing/shotgun)
	TEST_ASSERT(car.try_load_ammo_rack(shell, driver), "A shotgun shell was not recognised as ammo")
	TEST_ASSERT_EQUAL(rack.get_stored(), 0, "The rack took ammo that nothing on the vehicle fires")
	var/obj/item/ammo_casing/a556/round = allocate(/obj/item/ammo_casing/a556)
	TEST_ASSERT(car.try_load_ammo_rack(round, driver), "A 5.56mm round was not loaded")
	TEST_ASSERT_EQUAL(rack.get_stored(), 1, "The rack did not store the round")
	TEST_ASSERT(!car.try_load_ammo_rack(allocate(/obj/item/stack/rods), driver), "Junk was loaded into the rack")

	rack.reserve = list(CALIBER_556 = 10)
	gun.ammo = 0
	gun.next_fire_time = 0
	gun.heat = 0
	TEST_ASSERT(gun.fire(driver, locate(here.x, here.y + 5, here.z), null), "A gun with a loaded rack behind it did not fire")
	TEST_ASSERT_EQUAL(gun.ammo, 9, "The rack did not feed the gun")
	TEST_ASSERT_EQUAL(rack.get_stored(), 0, "The rack kept ammo it had fed out")
	TEST_ASSERT_EQUAL(gun.next_fire_time, world.time + gun.cooldown + VEHICLE_RACK_RELOAD_TIME, "Feeding did not make the gun wait")

	rack.reserve = list(CALIBER_556 = 20)
	var/before = 0
	for(var/datum/vehicle_part/part in car.parts)
		if(part != rack)
			before += part.integrity
	rack.take_damage(rack.max_integrity)
	var/after = 0
	for(var/datum/vehicle_part/part in car.parts)
		after += part.integrity
	TEST_ASSERT_EQUAL(rack.get_stored(), 0, "A wrecked rack kept its ammo")
	TEST_ASSERT(after < before, "A wrecked loaded rack did not hurt the vehicle")

/// A flame burst bakes whoever is inside a vehicle it catches, and plating that turns heat aside keeps the riders cooler
/datum/unit_test/modular_vehicle_cabin_cooking/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 5, run_loc_bottom_left.y + 2, run_loc_bottom_left.z)
	var/obj/vehicle/sealed/modular/unit_test/bare = allocate(/obj/vehicle/sealed/modular/unit_test, here)
	var/obj/vehicle/sealed/modular/unit_test/plated = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x + 3, here.y, here.z))
	var/obj/vehicle/sealed/modular/unit_test/empty = allocate(/obj/vehicle/sealed/modular/unit_test, locate(here.x + 6, here.y, here.z))
	var/mob/living/carbon/human/cooked = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/shielded = allocate(/mob/living/carbon/human, here)
	TEST_ASSERT(bare.mob_enter(cooked, TRUE) && plated.mob_enter(shielded, TRUE), "The riders could not climb in")

	var/list/old_plates = list()
	for(var/datum/vehicle_part/armor/plate in plated.parts)
		old_plates += plate
	for(var/datum/vehicle_part/armor/plate as anything in old_plates)
		TEST_ASSERT(plated.remove_part(plate), "A plate could not be taken off")
		TEST_ASSERT(plated.install_part(new /datum/vehicle_part/armor/heat(plate.x_offset, plate.y_offset)), "A heat plate could not be bolted on")
	TEST_ASSERT(plated.get_heat_resist() > bare.get_heat_resist(), "Heat plating did not turn any more heat aside")

	empty.cook_cabin(VEHICLE_COOK_TIME)
	TEST_ASSERT_EQUAL(empty.cook_left, 0, "An empty cabin was set baking")
	TEST_ASSERT(!bare.has_active_hazards(), "A cool cabin had hazards")
	bare.cook_cabin(VEHICLE_COOK_TIME)
	plated.cook_cabin(VEHICLE_COOK_TIME)
	TEST_ASSERT(bare.cook_left == VEHICLE_COOK_TIME && bare.has_active_hazards(), "A flame burst did not set the cabin baking")
	bare.cook_cabin(VEHICLE_COOK_MAX)
	TEST_ASSERT_EQUAL(bare.cook_left, VEHICLE_COOK_MAX, "Baking time was not capped")
	bare.cook_left = VEHICLE_COOK_TIME

	bare.run_hazards(2)
	plated.run_hazards(2)
	TEST_ASSERT(cooked.getFireLoss() > 0, "A baking cabin did not burn its rider")
	TEST_ASSERT(shielded.getFireLoss() < cooked.getFireLoss(), "Heat plating did not keep the rider cooler")
	TEST_ASSERT_EQUAL(bare.cook_left, VEHICLE_COOK_TIME - 2, "Baking did not wear off with time")
	var/burnt = cooked.getFireLoss()
	bare.run_hazards(VEHICLE_COOK_TIME)
	TEST_ASSERT_EQUAL(bare.cook_left, 0, "The cabin never cooled down")
	var/after = cooked.getFireLoss()
	bare.run_hazards(5)
	TEST_ASSERT_EQUAL(cooked.getFireLoss(), after, "A cabin that had cooled down kept burning its rider")
	TEST_ASSERT(after > burnt, "The rest of the baking did not burn the rider")

/// Burning inside hard armor bakes the wearer, more so the worse it turns fire away, and fire gear and soft clothes do not
/datum/unit_test/fire_armor_cooking/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 5, run_loc_bottom_left.y + 6, run_loc_bottom_left.z)
	var/mob/living/carbon/human/bare = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/plated = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/proofed = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/helmeted = allocate(/mob/living/carbon/human, here)
	var/obj/item/clothing/suit/armor/heavy/metal/hot = allocate(/obj/item/clothing/suit/armor/heavy/metal)
	var/obj/item/clothing/suit/armor/heavy/metal/proof = allocate(/obj/item/clothing/suit/armor/heavy/metal)
	var/obj/item/clothing/suit/armor/heavy/metal/cooler = allocate(/obj/item/clothing/suit/armor/heavy/metal)
	var/obj/item/clothing/head/helmet/hat = allocate(/obj/item/clothing/head/helmet)
	hot.armor = hot.armor.setRating(melee = 60, fire = 10)
	cooler.armor = cooler.armor.setRating(melee = 60, fire = 40)
	proof.armor = proof.armor.setRating(melee = 60, fire = 10)
	proof.max_heat_protection_temperature = FIRE_SUIT_MAX_TEMP_PROTECT
	hat.armor = hat.armor.setRating(melee = 60, fire = 10)
	plated.equip_to_slot(hot, SLOT_WEAR_SUIT)
	proofed.equip_to_slot(proof, SLOT_WEAR_SUIT)
	helmeted.equip_to_slot(hat, SLOT_HEAD)
	TEST_ASSERT(plated.wear_suit == hot && proofed.wear_suit == proof && helmeted.head == hat, "The test subjects could not be dressed")

	TEST_ASSERT_EQUAL(bare.get_heat_trap(), 0, "A bare person trapped heat")
	TEST_ASSERT(plated.get_heat_trap() > 0, "Hard armor trapped no heat")
	TEST_ASSERT_EQUAL(proofed.get_heat_trap(), 0, "Fireproofed armor trapped heat")
	TEST_ASSERT(helmeted.get_heat_trap() > 0 && helmeted.get_heat_trap() < plated.get_heat_trap(), "A helmet did not count for less than a suit")
	TEST_ASSERT(cooler.get_heat_trap() < hot.get_heat_trap(), "Armor that turns fire aside trapped as much heat as armor that does not")

	for(var/mob/living/carbon/human/victim as anything in list(bare, plated, proofed, helmeted))
		victim.adjust_fire_stacks(5)
		TEST_ASSERT(victim.IgniteMob(), "[victim] could not be set alight")
		victim.dna.species.handle_fire(victim)
	TEST_ASSERT_EQUAL(bare.getFireLoss(), 0, "A bare person was baked")
	TEST_ASSERT_EQUAL(proofed.getFireLoss(), 0, "Fireproofed armor baked its wearer")
	TEST_ASSERT(plated.getFireLoss() > 0, "Burning in hard armor did not bake its wearer")
	TEST_ASSERT(helmeted.getFireLoss() > 0 && helmeted.getFireLoss() < plated.getFireLoss(), "A burning helmet did not bake less than a suit")
	var/baked = plated.getFireLoss()
	plated.ExtinguishMob()
	plated.dna.species.handle_fire(plated)
	TEST_ASSERT_EQUAL(plated.getFireLoss(), baked, "Armor kept baking somebody who was no longer burning")

/// A flamethrower's jet sets alight whoever stands in the tile it sweeps
/datum/unit_test/flamethrower_scorches_mobs/Run()
	var/turf/here = locate(run_loc_bottom_left.x + 5, run_loc_bottom_left.y + 8, run_loc_bottom_left.z)
	var/obj/item/flamethrower/torch = allocate(/obj/item/flamethrower)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, here)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human, locate(here.x + 2, here.y, here.z))
	torch.scorch(here)
	TEST_ASSERT(victim.on_fire && victim.fire_stacks >= FLAMETHROWER_STACKS, "The jet did not set its target alight")
	TEST_ASSERT(!bystander.on_fire, "The jet set a mob in another tile alight")
