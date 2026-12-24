/datum/unit_test/f13_generator_wear_load/Run()
	var/obj/machinery/f13/faction_generator/diesel/diesel = allocate(/obj/machinery/f13/faction_generator/diesel)
	var/obj/machinery/f13/faction_generator/fusion/fusion = allocate(/obj/machinery/f13/faction_generator/fusion)
	STOP_PROCESSING(SSobj, diesel)
	STOP_PROCESSING(SSobj, fusion)

	TEST_ASSERT(diesel.get_wear_stress(1) > diesel.get_wear_stress(0.5), "Full load does not wear a diesel harder than half load")
	TEST_ASSERT(diesel.get_wear_stress(0) > diesel.get_wear_stress(0.4), "A diesel idling on no load does not wet stack")
	TEST_ASSERT(fusion.get_wear_stress(0) < fusion.get_wear_stress(0.4), "A fusion generator wet stacks at light load")

	diesel.wear = 0
	for(var/i in 1 to 100)
		diesel._run_engine(1)
	var/full_load_wear = diesel.wear
	diesel.wear = 0
	for(var/i in 1 to 100)
		diesel._run_engine(0.5)
	TEST_ASSERT(full_load_wear > diesel.wear, "Running at full load did not build more wear than half load")
	TEST_ASSERT(diesel.wear > 0, "Running the engine built no wear")

	diesel.wear = 0
	TEST_ASSERT(diesel.get_fuel_burn(0) > 0, "An idling diesel burns no fuel")
	TEST_ASSERT_EQUAL(diesel.get_fuel_burn(1), 1, "A fresh diesel at full load does not burn its rated fuel")
	TEST_ASSERT_EQUAL(diesel._get_available_watts(), diesel.watts_per_fuel_unit, "A fresh diesel does not make its rated output")
	diesel.wear = 80
	TEST_ASSERT(diesel.get_fuel_burn(1) > 1, "A worn diesel burns no more fuel than a fresh one")
	TEST_ASSERT(diesel._get_available_watts() < diesel.watts_per_fuel_unit, "A badly worn diesel still makes full rated output")

/datum/unit_test/f13_generator_seize/Run()
	var/obj/machinery/f13/faction_generator/diesel/gen = allocate(/obj/machinery/f13/faction_generator/diesel)
	STOP_PROCESSING(SSobj, gen)
	TEST_ASSERT(gen.powered && gen.engine_running, "A fresh diesel did not start out running")

	gen.add_wear(FGEN_WEAR_MAX)
	TEST_ASSERT(gen.stat & BROKEN, "A fully worn engine did not seize")
	TEST_ASSERT(!gen.powered, "A seized generator is still supplying power")
	TEST_ASSERT(!gen.engine_running, "A seized engine is still running")
	TEST_ASSERT(!gen.is_engine_running(), "A seized engine could be restarted")

/datum/unit_test/f13_generator_engine_state/Run()
	var/obj/machinery/f13/faction_generator/diesel/gen = allocate(/obj/machinery/f13/faction_generator/diesel)
	STOP_PROCESSING(SSobj, gen)

	// An overload trip opens the breaker but leaves the engine idling on fuel.
	gen.overloaded = TRUE
	gen.set_power_state(FALSE)
	TEST_ASSERT(gen.engine_running, "An overload trip stopped the engine instead of just opening the breaker")
	var/fuel_before = gen.fuel
	gen.process()
	TEST_ASSERT(gen.fuel < fuel_before, "An engine idling behind a tripped breaker burned no fuel")

	// A manual stop actually stops it, and stays stopped with fuel in the tank.
	gen.manually_shutdown = TRUE
	gen.overloaded = FALSE
	gen.set_power_state(FALSE)
	gen._update_engine_state()
	TEST_ASSERT(!gen.engine_running, "A manual shutdown left the engine running")
	gen.process()
	TEST_ASSERT(gen.manually_shutdown, "process() cleared a manual shutdown on a fuelled generator")
	TEST_ASSERT(!gen.engine_running, "A manually stopped engine restarted by itself")

	// Starting costs wear; a warm restart costs less than a cold one.
	gen.wear = 0
	gen.shutdown_time = world.time - FGEN_WARM_START_WINDOW - 1
	gen.manually_shutdown = FALSE
	gen.set_power_state(TRUE)
	TEST_ASSERT(gen.engine_running, "Starting the generator did not start the engine")
	var/cold_start_wear = gen.wear
	TEST_ASSERT(abs(cold_start_wear - gen.wear_per_start) < 0.001, "A cold start did not add the start wear")

	gen.manually_shutdown = TRUE
	gen.set_power_state(FALSE)
	gen.manually_shutdown = FALSE
	gen.set_power_state(TRUE)
	TEST_ASSERT(abs((gen.wear - cold_start_wear) - gen.wear_per_start / 2) < 0.001, "A warm restart did not add half the start wear")
