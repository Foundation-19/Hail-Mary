/**
 * Failsafe
 *
 * Pretty much pokes the MC to make sure it's still alive.
**/

GLOBAL_REAL(Failsafe, /datum/controller/failsafe)

/// Real time (deciseconds) the server can go without advancing game time before failsafe reports a freeze
#define FAILSAFE_HITCH_THRESHOLD (5 SECONDS)

/datum/controller/failsafe // This thing pretty much just keeps poking the master controller
	name = "Failsafe"

	// The length of time to check on the MC (in deciseconds).
	// Set to 0 to disable.
	var/processing_interval = 20
	// The alert level. For every failed poke, we drop a DEFCON level. Once we hit DEFCON 1, restart the MC.
	var/defcon = 5
	//the world.time of the last check, so the mc can restart US if we hang.
	var/lasttick = 0

	// Track the MC iteration to make sure its still on track.
	var/master_iteration = 0
	var/running = TRUE
	/// REALTIMEOFDAY of the previous loop, used to spot freezes where game time stopped advancing
	var/last_check_realtime = 0
	/// Set when the server empties; an empty world may be paused by BYOND, which isn't a freeze
	var/world_was_empty = FALSE
	COOLDOWN_DECLARE(hitch_admin_alert_cooldown)

/datum/controller/failsafe/New()
	// Highlander-style: there can only be one! Kill off the old and replace it with the new.
	if(Failsafe != src)
		if(istype(Failsafe))
			qdel(Failsafe)
	Failsafe = src
	Initialize()

/datum/controller/failsafe/Initialize()
	set waitfor = FALSE
	Failsafe.Loop()
	if (!Master || defcon == 0) //Master is gone/not responding and Failsafe just exited its loop
		defcon = 3 //Reset defcon level as its used inside the emergency loop
		while (defcon > 0)
			var/recovery_result = emergency_loop()
			if (recovery_result == 1) //Exit emergency loop and delete self if it was able to recover MC
				break
			else if (defcon == 1) //Exit Failsafe if we weren't able to recover the MC in the last stage
				log_game("FailSafe: Failed to recover MC while in emergency state. Failsafe exiting.")
				message_admins(span_boldannounce("Failsafe failed criticaly while trying to recreate broken MC. Please manually fix the MC or reboot the server. Failsafe exiting now."))
				message_admins(span_boldannounce("You can try manually calling these two procs:."))
				message_admins(span_boldannounce("/proc/recover_all_SS_and_recreate_master: Most stuff should still function but expect instability/runtimes/broken stuff."))
				message_admins(span_boldannounce("/proc/delete_all_SS_and_recreate_master: Most stuff will be broken but basic stuff like movement and chat should still work."))
			else if (recovery_result == -1) //Failed to recreate MC
				defcon--
			sleep(initial(processing_interval)) //Wait a bit until the next try

	if(!QDELETED(src))
		qdel(src) //when Loop() returns, we delete ourselves and let the mc recreate us

/datum/controller/failsafe/Destroy()
	running = FALSE
	..()
	return QDEL_HINT_HARDDEL_NOW

/// Records who the MC was last running and which subsystems are costliest, so DEFCON drops can be attributed after the fact.
/datum/controller/failsafe/proc/log_stall_context()
	var/list/costly = list()
	var/list/busy = list()
	var/list/overrunning = list()
	for(var/datum/controller/subsystem/SS as anything in Master.subsystems)
		if(SS.cost >= 20)
			costly += "[SS.name]=[round(SS.cost, 1)]ms(tick_overrun=[round(SS.tick_overrun, 0.1)])"
		switch(SS.state)
			if(SS_RUNNING)
				busy += "[SS.name]=running"
			if(SS_PAUSED, SS_PAUSING)
				busy += "[SS.name]=paused"
			if(SS_SLEEPING)
				busy += "[SS.name]=sleeping"
		if(SS.tick_overrun >= 25)
			overrunning += "[SS.name]=[round(SS.tick_overrun, 0.1)]"
	log_game("FailSafe: MC stalled (DEFCON [defcon_pretty()], iteration [Master.iteration]). last_processed=[Master.last_type_processed || "none"] world.time=[world.time] runlevel=[Master.current_runlevel] ticklimit=[Master.current_ticklimit] sleep_delta=[round(Master.sleep_delta, 0.1)] cpu=[round(world.cpu, 1)] tick_usage=[round(world.tick_usage, 1)] clients=[length(GLOB.clients)] ai_on=[length(GLOB.simple_animals[AI_ON])] ai_idle=[length(GLOB.simple_animals[AI_IDLE])] timers=[length(SStimer.timer_id_dict)](second_queue=[length(SStimer.second_queue)],buckets=[SStimer.bucket_count]) not_idle_ss=[busy.Join(", ") || "none"] overrunning_ss=[overrunning.Join(", ") || "none"] costly_ss=[costly.Join(", ")]")

/// Detects freezes where the whole server stopped (no ticks ran), which the DEFCON check can't see because it freezes too.
/datum/controller/failsafe/proc/check_for_hitch(previous_tick)
	var/now = REALTIMEOFDAY
	var/previous_check = last_check_realtime
	last_check_realtime = now
	var/empty_now = !length(GLOB.clients)
	// BYOND pauses an empty world (sleep_offline), so time lost while nobody was connected isn't a freeze anyone felt
	var/was_empty = empty_now || world_was_empty
	world_was_empty = empty_now
	if(!previous_check || !Master.current_runlevel || was_empty)
		return
	var/lost_time = (now - previous_check) - (world.time - previous_tick)
	if(lost_time < FAILSAFE_HITCH_THRESHOLD)
		return
	var/cause
	var/subsystem_hitch = Master.last_hitch_realtime >= previous_check
	if(subsystem_hitch)
		cause = "subsystem fire: [Master.last_hitch_source]"
	else
		cause = "not a subsystem fire (a verb, Topic or async proc ran long, or the host stalled DreamDaemon)"
	var/msg = "HITCH: server froze for [round(lost_time / 10, 0.1)]s. Cause: [cause]. clients=[length(GLOB.clients)] cpu=[round(world.cpu, 1)] mc_last=[Master.last_type_processed || "none"]"
	log_game(msg)
	if(!subsystem_hitch)
		SSprofiler?.report_hitch()
	if(COOLDOWN_FINISHED(src, hitch_admin_alert_cooldown))
		COOLDOWN_START(src, hitch_admin_alert_cooldown, 1 MINUTES)
		message_admins(msg)

/datum/controller/failsafe/proc/Loop()
	while(running)
		var/previous_tick = lasttick
		lasttick = world.time
		if(!Master)
			// Break out of the main loop so we go into emergency state
			break
		check_for_hitch(previous_tick)
		// Only poke it if overrides are not in effect.
		if(processing_interval > 0)
			if(Master.processing && Master.iteration)
				if (defcon > 1 && (!Master.stack_end_detector || !Master.stack_end_detector.check()))

					to_chat(GLOB.admins, span_boldannounce("ERROR: The Master Controller code stack has exited unexpectedly, Restarting..."))
					defcon = 0
					var/rtn = Recreate_MC()
					if(rtn > 0)
						master_iteration = 0
						to_chat(GLOB.admins, span_adminnotice("MC restarted successfully"))
					else if(rtn < 0)
						log_game("FailSafe: Could not restart MC, runtime encountered. Entering defcon 0")
						to_chat(GLOB.admins, span_boldannounce("ERROR: DEFCON [defcon_pretty()]. Could not restart MC, runtime encountered. I will silently keep retrying."))
				// Check if processing is done yet.
				if(Master.iteration == master_iteration)
					log_stall_context()
					switch(defcon)
						if(4,5)
							--defcon

						if(3)
							message_admins(span_adminnotice("Notice: DEFCON [defcon_pretty()]. The Master Controller has not fired in the last [(5-defcon) * processing_interval] ticks."))
							--defcon

						if(2)
							to_chat(GLOB.admins, span_boldannounce("Warning: DEFCON [defcon_pretty()]. The Master Controller has not fired in the last [(5-defcon) * processing_interval] ticks. Automatic restart in [processing_interval] ticks."))
							--defcon

						if(1)
							to_chat(GLOB.admins, span_boldannounce("Warning: DEFCON [defcon_pretty()]. The Master Controller has still not fired within the last [(5-defcon) * processing_interval] ticks. Killing and restarting..."))
							--defcon
							var/rtn = Recreate_MC()
							if(rtn > 0)
								defcon = 4
								master_iteration = 0
								to_chat(GLOB.admins, span_adminnotice("MC restarted successfully"))
							else if(rtn < 0)
								log_game("FailSafe: Could not restart MC, runtime encountered. Entering defcon 0")
								to_chat(GLOB.admins, span_boldannounce("ERROR: DEFCON [defcon_pretty()]. Could not restart MC, runtime encountered. I will silently keep retrying."))
							//if the return number was 0, it just means the mc was restarted too recently, and it just needs some time before we try again
							//no need to handle that specially when defcon 0 can handle it

						if(0) //DEFCON 0! (mc failed to restart)
							var/rtn = Recreate_MC()
							if(rtn > 0)
								defcon = 4
								master_iteration = 0
								to_chat(GLOB.admins, span_adminnotice("MC restarted successfully"))
				else
					defcon = min(defcon + 1,5)
					master_iteration = Master.iteration
			if (defcon <= 1)
				sleep(processing_interval*2)
			else
				sleep(processing_interval)
		else
			defcon = 5
			sleep(initial(processing_interval))

//Emergency loop used when Master got deleted or the main loop exited while Defcon == 0
//Loop is driven externally so runtimes only cancel the current recovery attempt
/datum/controller/failsafe/proc/emergency_loop()
	//The code in this proc should be kept as simple as possible, anything complicated like to_chat might rely on master existing and runtime
	//The goal should always be to get a new Master up and running before anything else
	. = -1
	switch (defcon) //The lower defcon goes the harder we try to fix the MC
		if (2 to 3) //Try to normally recreate the MC two times
			. = Recreate_MC()
		if (1) //Delete the old MC first so we don't transfer any info, in case that caused any issues
			del(Master)
			. = Recreate_MC()

	if (. == 1) //We were able to create a new master
		master_iteration = 0
		SSticker.Recover(); //Recover the ticket system so the Masters runlevel gets set
		Master.Initialize(10, FALSE, TRUE) //Need to manually start the MC, normally world.new would do this
		to_chat(GLOB.admins, span_adminnotice("Failsafe recovered MC while in emergency state [defcon_pretty()]"))
	else
		log_game("FailSafe: Failsafe in emergency state and was unable to recreate MC while in defcon state [defcon_pretty()].")
		message_admins(span_boldannounce("Failsafe in emergency state and master down, trying to recreate MC while in defcon level [defcon_pretty()] failed."))

///Recreate all SSs which will still cause data survive due to Recover(), the new Master will then find and take them from global.vars
/proc/recover_all_SS_and_recreate_master()
	del(Master)
	var/list/subsytem_types = subtypesof(/datum/controller/subsystem)
	sortTim(subsytem_types, GLOBAL_PROC_REF(cmp_subsystem_init))
	for(var/I in subsytem_types)
		new I
	. = Recreate_MC()
	if (. == 1) //We were able to create a new master
		SSticker.Recover(); //Recover the ticket system so the Masters runlevel gets set
		Master.Initialize(10, FALSE, TRUE) //Need to manually start the MC, normally world.new would do this
		to_chat(GLOB.admins, span_adminnotice("MC successfully recreated after recovering all subsystems!"))
	else
		message_admins(span_boldannounce("Failed to create new MC!"))

///Delete all existing SS to basically start over
/proc/delete_all_SS_and_recreate_master()
	del(Master)
	for(var/global_var in global.vars)
		if (istype(global.vars[global_var], /datum/controller/subsystem))
			del(global.vars[global_var])
	. = Recreate_MC()
	if (. == 1) //We were able to create a new master
		SSticker.Recover(); //Recover the ticket system so the Masters runlevel gets set
		Master.Initialize(10, FALSE, TRUE) //Need to manually start the MC, normally world.new would do this
		to_chat(GLOB.admins, span_adminnotice("MC successfully recreated after deleting and recreating all subsystems!"))
	else
		message_admins(span_boldannounce("Failed to create new MC!"))

/datum/controller/failsafe/proc/defcon_pretty()
	return defcon

/datum/controller/failsafe/stat_entry(msg)
	msg = "Defcon: [defcon_pretty()] (Interval: [Failsafe.processing_interval] | Iteration: [Failsafe.master_iteration])"
	return msg

#undef FAILSAFE_HITCH_THRESHOLD
