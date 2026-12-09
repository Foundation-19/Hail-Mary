/proc/__hitch_test_busy(ds)
	world.loop_checks = FALSE
	var/end = REALTIMEOFDAY + ds
	var/x = 0
	while(REALTIMEOFDAY < end)
		x++
	log_game("HITCHTEST: busy loop of [ds / 10]s done ([x] iterations)")

/proc/__hitch_test_spawned()
	set waitfor = FALSE
	sleep(40 SECONDS)
	log_game("HITCHTEST: starting spawned (non-MC) freeze")
	__hitch_test_busy(70)

/datum/controller/subsystem/persistence/Initialize()
	. = ..()
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(__hitch_test_busy), 70), 15 SECONDS)
	__hitch_test_spawned()
