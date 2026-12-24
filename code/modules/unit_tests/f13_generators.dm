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
	diesel.filter_life = 1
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

/datum/unit_test/f13_generator_oil_change/Run()
	var/obj/machinery/f13/faction_generator/diesel/gen = allocate(/obj/machinery/f13/faction_generator/diesel)
	STOP_PROCESSING(SSobj, gen)
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human)

	var/list/drain = gen.find_job("oil_drain")
	TEST_ASSERT(drain && !drain["auto"], "Fresh oil was flagged as due a change")
	TEST_ASSERT(!gen.find_job("overhaul"), "A fresh engine wanted an overhaul")
	TEST_ASSERT_EQUAL(gen.get_condition_wear_mult(), 1, "A fresh engine wears faster than rated")

	gen.oil_quality = 0.2
	var/old_oil_wear = gen.get_condition_wear_mult()
	TEST_ASSERT(old_oil_wear > 1, "Old oil did not wear the engine faster")
	drain = gen.find_job("oil_drain")
	TEST_ASSERT(drain["auto"], "Old oil was not flagged as due a change")

	var/obj/item/wrench/wrench = allocate(/obj/item/wrench)
	mechanic.put_in_hands(wrench)
	TEST_ASSERT_EQUAL(gen.job_blocker(drain, mechanic, wrench), "Shut the engine down first.", "Oil was drained from a running engine")
	gen.manually_shutdown = TRUE
	gen.set_power_state(FALSE)
	gen._update_engine_state()
	TEST_ASSERT(!gen.job_blocker(drain, mechanic, wrench), "The mechanic could not drain a stopped engine: [gen.job_blocker(drain, mechanic, wrench)]")

	var/obj/item/reagent_containers/glass/beaker/pan = allocate(/obj/item/reagent_containers/glass/beaker, mechanic.loc)
	TEST_ASSERT(gen.complete_job(drain, mechanic, wrench), "Draining the oil did nothing")
	TEST_ASSERT_EQUAL(gen.oil_level, 0, "The sump still has oil in it after draining")
	TEST_ASSERT(abs(pan.reagents.get_reagent_amount(/datum/reagent/used_oil) - gen.oil_capacity) < 0.5, "The drain pan did not catch the old oil")
	gen.manually_shutdown = FALSE
	TEST_ASSERT(gen.get_start_blocker(), "A diesel with an empty sump could be started")

	var/obj/item/reagent_containers/glass/beaker/can = allocate(/obj/item/reagent_containers/glass/beaker)
	can.reagents.add_reagent(/datum/reagent/oil, gen.oil_capacity)
	var/list/fill = gen.find_job("oil_fill")
	TEST_ASSERT(fill && fill["auto"], "An empty sump did not want filling")
	TEST_ASSERT(gen.complete_job(fill, mechanic, can), "Pouring in oil did nothing")
	TEST_ASSERT(gen.oil_level > 0.99 && gen.oil_quality > 0.99, "The sump was not left full of fresh oil")
	TEST_ASSERT(can.reagents.get_reagent_amount(/datum/reagent/oil) < 0.5, "The oil was not taken from the can")
	TEST_ASSERT(gen.get_condition_wear_mult() < old_oil_wear, "Fresh oil wore the engine as fast as old oil")
	TEST_ASSERT(!gen.get_start_blocker(), "A serviced diesel could not be started: [gen.get_start_blocker()]")

/datum/unit_test/f13_generator_low_oil/Run()
	var/obj/machinery/f13/faction_generator/diesel/diesel = allocate(/obj/machinery/f13/faction_generator/diesel)
	var/obj/machinery/f13/faction_generator/wastelander/junker = allocate(/obj/machinery/f13/faction_generator/wastelander)
	STOP_PROCESSING(SSobj, diesel)
	STOP_PROCESSING(SSobj, junker)

	// The diesel's low-oil switch cuts it out before it can run dry.
	TEST_ASSERT(diesel.engine_running, "A fresh diesel did not start out running")
	diesel.oil_level = 0.1
	TEST_ASSERT(diesel.get_condition_wear_mult() > 1, "A low sump did not wear the engine faster")
	diesel._run_condition(0.5)
	TEST_ASSERT(!diesel.engine_running, "The low-oil switch did not stop the diesel")
	TEST_ASSERT(!(diesel.stat & BROKEN), "The diesel seized despite its low-oil switch")
	TEST_ASSERT(diesel.get_start_blocker(), "The diesel could be restarted with no oil")

	// The jury-rigged unit has no such switch and seizes.
	junker.manually_shutdown = FALSE
	junker.set_power_state(TRUE)
	TEST_ASSERT(junker.engine_running, "The jury-rigged generator would not start")
	junker.oil_level = 0
	for(var/i in 1 to FGEN_DRY_SEIZE_TICKS)
		junker._run_condition(0.5)
	TEST_ASSERT(junker.stat & BROKEN, "The jury-rigged generator ran dry without seizing")
	TEST_ASSERT(!junker.engine_running, "A seized engine is still running")

	// Rebuilding takes parts, a cool engine, and leaves the sump empty.
	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human)
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench)
	mechanic.put_in_hands(wrench)
	var/list/rebuild = junker.find_job("rebuild")
	TEST_ASSERT(rebuild, "A seized engine did not want rebuilding")
	TEST_ASSERT(findtext(junker.job_blocker(rebuild, mechanic, wrench), "too hot"), "A seized engine could be rebuilt while still hot")
	junker.shutdown_time = world.time - FGEN_COOLDOWN_TIME - 1
	TEST_ASSERT(findtext(junker.job_blocker(rebuild, mechanic, wrench), "good parts"), "An engine could be rebuilt without spares")
	allocate(/obj/item/stack/crafting/goodparts, mechanic.loc, 3)
	allocate(/obj/item/stack/crafting/metalparts, mechanic.loc, 4)
	TEST_ASSERT(!junker.job_blocker(rebuild, mechanic, wrench), "The mechanic had everything but still could not rebuild: [junker.job_blocker(rebuild, mechanic, wrench)]")
	TEST_ASSERT(junker.complete_job(rebuild, mechanic, wrench), "The rebuild did nothing")
	TEST_ASSERT(!(junker.stat & BROKEN) && junker.wear == 0, "The rebuild did not fix the engine")
	TEST_ASSERT_EQUAL(vehicle_count_material(mechanic, /obj/item/stack/crafting/goodparts), 0, "The rebuild did not use up its good parts")
	TEST_ASSERT_EQUAL(junker.oil_level, 0, "A rebuilt engine came back with oil in it")

/datum/unit_test/f13_generator_cell_upkeep/Run()
	var/obj/machinery/f13/faction_generator/fusion/gen = allocate(/obj/machinery/f13/faction_generator/fusion)
	STOP_PROCESSING(SSobj, gen)
	var/rated_watts = gen._get_available_watts()
	var/rated_burn = gen.get_fuel_burn(1)

	gen.contact_condition = 0.1
	gen.coil_calibration = 0.1
	TEST_ASSERT(gen._get_available_watts() < rated_watts, "Fouled contacts did not cost output")
	TEST_ASSERT(gen.get_fuel_burn(1) > rated_burn, "Drifted coils did not waste fuel")

	var/mob/living/carbon/human/mechanic = allocate(/mob/living/carbon/human)
	var/obj/item/multitool/multitool = allocate(/obj/item/multitool)
	mechanic.put_in_hands(multitool)
	var/list/calibrate = gen.find_job("calibrate")
	TEST_ASSERT(calibrate, "Drifted coils did not want recalibrating")
	TEST_ASSERT(!gen.job_blocker(calibrate, mechanic, multitool), "The coils could not be tuned with the field running: [gen.job_blocker(calibrate, mechanic, multitool)]")
	TEST_ASSERT(gen.complete_job(calibrate, mechanic, multitool), "Recalibrating did nothing")
	TEST_ASSERT_EQUAL(gen.coil_calibration, 1, "The coils were not recalibrated")

	var/list/contacts = gen.find_job("contacts")
	TEST_ASSERT(contacts, "Fouled contacts did not want cleaning")
	TEST_ASSERT_EQUAL(gen.job_blocker(contacts, mechanic), "Shut the engine down first.", "Contacts were cleaned on a live core")
