#define PROFILER_FILENAME "profiler.json"
/// Seconds a proc must have run past the end of the tick to be blamed for a freeze
#define PROFILER_HITCH_MIN_OVERTIME 1
/// Raw profiles saved to the log folder per round for freezes, so they can be compared by hand
#define PROFILER_MAX_HITCH_CAPTURES 3

SUBSYSTEM_DEF(profiler)
	name = "Profiler"
	init_order = INIT_ORDER_PROFILER
	runlevels = RUNLEVELS_DEFAULT | RUNLEVEL_LOBBY
	wait = 3000
	var/fetch_cost = 0
	var/write_cost = 0
	/// Profile json from the last dump, compared against a fresh one when the failsafe sees a freeze
	var/last_profile_json
	var/last_profile_realtime = 0
	var/hitch_captures = 0

/datum/controller/subsystem/profiler/stat_entry(msg)
	msg += "F:[round(fetch_cost,1)]ms"
	msg += "|W:[round(write_cost,1)]ms"
	return msg

/datum/controller/subsystem/profiler/Initialize()
	if(CONFIG_GET(flag/auto_profile))
		StartProfiling()
		set_hitch_baseline(world.Profile(PROFILE_REFRESH, format = "json"))
	else
		StopProfiling() //Stop the early start from world/New
	return ..()

/datum/controller/subsystem/profiler/fire()
	if(CONFIG_GET(flag/auto_profile))
		DumpFile()

/datum/controller/subsystem/profiler/Shutdown()
	if(CONFIG_GET(flag/auto_profile))
		DumpFile()
	return ..()

/datum/controller/subsystem/profiler/proc/StartProfiling()
	world.Profile(PROFILE_START)

/datum/controller/subsystem/profiler/proc/StopProfiling()
	world.Profile(PROFILE_STOP)

/datum/controller/subsystem/profiler/proc/DumpFile()
	var/timer = TICK_USAGE_REAL
	var/current_profile_data = world.Profile(PROFILE_REFRESH,format="json")
	fetch_cost = MC_AVERAGE(fetch_cost, TICK_DELTA_TO_MS(TICK_USAGE_REAL - timer))
	CHECK_TICK
	if(!length(current_profile_data)) //Would be nice to have explicit proc to check this
		stack_trace("Warning, profiling stopped manually before dump.")
	set_hitch_baseline(current_profile_data)
	var/json_file = wrap_file("[GLOB.log_directory]/[PROFILER_FILENAME]")
	if(fexists(json_file))
		fdel(json_file)
	timer = TICK_USAGE_REAL
	WRITE_FILE(json_file, current_profile_data)
	write_cost = MC_AVERAGE(write_cost, TICK_DELTA_TO_MS(TICK_USAGE_REAL - timer))

/// BYOND can list the same proc name more than once with different numbers, so entries are summed per name
/// before diffing; matching them one-to-one pairs up the wrong copies and blames procs that never ran.
/datum/controller/subsystem/profiler/proc/sum_profile_by_name(profile_json)
	var/list/totals = list()
	for(var/list/entry as anything in json_decode(profile_json))
		var/list/sum = totals[entry["name"]]
		if(!sum)
			totals[entry["name"]] = list("over" = entry["over"], "total" = entry["total"], "calls" = entry["calls"])
			continue
		sum["over"] += entry["over"]
		sum["total"] += entry["total"]
		sum["calls"] += entry["calls"]
	return totals

/datum/controller/subsystem/profiler/proc/set_hitch_baseline(profile_json)
	last_profile_json = profile_json
	last_profile_realtime = REALTIMEOFDAY

/// Called by the failsafe after a freeze that no subsystem fire owned.
/// Diffs the profiler against the last snapshot and logs the procs that ran past the end of the tick, which is where the frozen time went.
/datum/controller/subsystem/profiler/proc/report_hitch()
	if(!CONFIG_GET(flag/auto_profile))
		log_game("HITCH PROFILE: unavailable. Enable AUTO_PROFILE in config.txt to log which proc caused freezes like this.")
		return
	if(!last_profile_json)
		return
	var/current_json = world.Profile(PROFILE_REFRESH, format = "json")
	var/before_json = last_profile_json
	var/window = "[round((REALTIMEOFDAY - last_profile_realtime) / (1 MINUTES), 0.1)] min window"
	set_hitch_baseline(current_json)

	var/list/before = sum_profile_by_name(before_json)
	var/list/after = sum_profile_by_name(current_json)

	var/list/overtime = list()
	var/list/overtime_info = list()
	var/list/callers = list()
	var/list/caller_info = list()
	for(var/name in after)
		var/list/entry = after[name]
		var/list/old = before[name]
		var/d_over = entry["over"] - (old ? old["over"] : 0)
		var/d_total = entry["total"] - (old ? old["total"] : 0)
		var/d_calls = entry["calls"] - (old ? old["calls"] : 0)
		if(d_over >= PROFILER_HITCH_MIN_OVERTIME)
			overtime[name] = d_over
			overtime_info[name] = "[name] (+[round(d_over, 0.1)]s past tick, [d_calls] calls)"
		// Procs that returned a few times in the window with lots of inclusive time are the call chain above whatever blocked
		else if(d_total >= PROFILER_HITCH_MIN_OVERTIME && d_calls >= 1 && d_calls <= 10)
			callers[name] = d_total
			caller_info[name] = "[name] (+[round(d_total, 0.1)]s total, [d_calls] calls)"

	if(!length(overtime))
		log_game("HITCH PROFILE ([window]): no game code ran long. The freeze was outside DM: BYOND itself (e.g. sending files to a connecting player) or the host machine stalling DreamDaemon.")
	else
		sortTim(overtime, GLOBAL_PROC_REF(cmp_numeric_dsc), TRUE)
		sortTim(callers, GLOBAL_PROC_REF(cmp_numeric_asc), TRUE)
		var/list/blamed = list()
		for(var/name in overtime.Copy(1, min(length(overtime), 3) + 1))
			blamed += overtime_info[name]
		var/list/chain = list()
		for(var/name in callers.Copy(1, min(length(callers), 4) + 1))
			chain += caller_info[name]
		log_game("HITCH PROFILE ([window]): ran long: [blamed.Join("; ")][length(chain) ? " | called from: [chain.Join("; ")]" : ""]")

	if(hitch_captures >= PROFILER_MAX_HITCH_CAPTURES)
		return
	hitch_captures++
	WRITE_FILE(wrap_file("[GLOB.log_directory]/profiler-hitch-[hitch_captures]-before.json"), before_json)
	WRITE_FILE(wrap_file("[GLOB.log_directory]/profiler-hitch-[hitch_captures]-after.json"), current_json)

#undef PROFILER_HITCH_MIN_OVERTIME
#undef PROFILER_MAX_HITCH_CAPTURES
