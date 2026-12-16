/*  Times below are in deciseconds of station time (1 second = 10 deciseconds)
	6:00 AM 	- 	216000
	6:45 AM 	- 	243000
	11:45 AM 	- 	423000
	4:45 PM 	- 	603000
	9:45 PM 	- 	783000
	10:30 PM 	- 	810000 */
#define CYCLE_SUNRISE 	216000
#define CYCLE_MORNING 	243000
#define CYCLE_LATEMORN	333000
#define CYCLE_DAYTIME 	423000
#define CYCLE_AFTERNOON 603000
#define CYCLE_LATEAFTERNOON 653500
#define CYCLE_FULLSUNSET 710000
#define CYCLE_SUNSET 	783000
#define CYCLE_NIGHTTIME 810000

#define NIGHTCYCLE_PHASE_SUNRISE 0
#define NIGHTCYCLE_PHASE_MORNING 1
#define NIGHTCYCLE_PHASE_LATEMORN 2
#define NIGHTCYCLE_PHASE_DAYTIME 3
#define NIGHTCYCLE_PHASE_AFTERNOON 4
#define NIGHTCYCLE_PHASE_LATEAFTERNOON 5
#define NIGHTCYCLE_PHASE_SUNSET 6
#define NIGHTCYCLE_PHASE_FULLSUNSET 7
#define NIGHTCYCLE_PHASE_NIGHTTIME 8
#define NIGHTCYCLE_PHASE_DAY_END 9

/// How long the shared sunlight objects take to fade to the next phase's color and power, long enough that dusk and dawn read as a slow change
#define NIGHTCYCLE_TRANSITION_TIME (90 SECONDS)
/// Cloud cover has to shift the sun's power by this much before the light objects are animated again
#define NIGHTCYCLE_CLOUD_MIN_STEP 3
/// How often a fade sets the light objects to the next value. The fade is stepped by hand instead of using animate(): the source
/// object sits in every sunlit turf's vis_contents, and an animate() on it stalls DreamDaemon's engine for 40+ seconds once it ends
#define NIGHTCYCLE_FADE_STEP (2 SECONDS)

SUBSYSTEM_DEF(nightcycle)
	name = "Day/Night Cycle"
	wait = 10 SECONDS
	// Control vars
	var/current_time = NIGHTCYCLE_PHASE_DAYTIME
	var/current_sun_color = "#FFFFFF"
	var/current_sun_power = 230
	/// current_sun_power after clouds have dimmed it: what the light objects and anything reading the sun's strength go by
	var/effective_sun_power = 230

	// The fade in progress, see AnimateTransition()
	var/fade_from_alpha = 0
	var/fade_to_alpha = 0
	var/fade_from_color = "#FFFFFF"
	var/fade_to_color = "#FFFFFF"
	var/fade_start = 0
	var/fade_end = 0
	/// TRUE while run_fade() is stepping the light objects
	var/fading = FALSE

	// Variables for badmining
	var/sunrise_sun_color = "#ffd1b3"
	var/sunrise_sun_power = 80
	var/morning_sun_color = "#fba52b"
	var/morning_sun_power = 130
	var/latemorn_sun_color = "#fba52b"
	var/latemorn_sun_power = 170
	var/daytime_sun_color = "#faf7cb"
	var/daytime_sun_power = 200
	var/afternoon_sun_color = "#faf7cb"
	var/afternoon_sun_power = 180
	var/lateafternoon_sun_color = "#faf7cb"
	var/lateafternoon_sun_power = 160
	var/sunset_sun_color = "#f5b151"
	var/sunset_sun_power = 120
	var/fullsunset_sun_color = "#f37588"
	var/fullsunset_sun_power = 70
	var/nighttime_sun_color = "#676b74"
	var/nighttime_sun_power = 40

	/// If defined with any number besides null it will determine how long each cycle lasts.
//	var/custom_cycle_wait = 1600 SECONDS
	var/custom_cycle_wait
	var/last_custom_cycle = 0

	/// Set by an admin forcing a phase - skips the normal STATION_TIME-driven cycling entirely until released.
	var/admin_frozen = FALSE

	// Light objects
	var/atom/movable/sunlight/sunlight_source_object = new()
	var/list/atom/movable/sunlight/sunlight_border_objects = list()


/datum/controller/subsystem/nightcycle/Initialize(start_timeofday)
	. = ..()
	update_effective_sun_power()
	sunlight_source_object.alpha = effective_sun_power
	sunlight_source_object.color = current_sun_color
	// Every outdoor turf carries the sunlight, so it also marks the open ground cloud shadows can fall on
	sunlight_source_object.overlays += mutable_appearance('icons/mob/screen_gen.dmi', "flash", plane = SKY_MASK_PLANE, appearance_flags = RESET_COLOR | RESET_ALPHA)


/datum/controller/subsystem/nightcycle/fire(resumed = FALSE)
	if(admin_frozen)
		return
	var/new_time

	if (!isnull(custom_cycle_wait))
		if(last_custom_cycle + custom_cycle_wait >= world.time)
			return
		last_custom_cycle = world.time
		new_time = (current_time + 1) % NIGHTCYCLE_PHASE_DAY_END
	else
		new_time = phase_for_station_time(STATION_TIME(FALSE, world.time))
		if (new_time == current_time)
			return

	log_game("Day/night cycle advanced to phase [new_time].")
	set_phase(new_time, announce = FALSE)
	CHECK_TICK

/// The NIGHTCYCLE_PHASE_* a STATION_TIME value falls in
/datum/controller/subsystem/nightcycle/proc/phase_for_station_time(station_time)
	switch (station_time)
		if (CYCLE_SUNRISE to CYCLE_MORNING)
			return NIGHTCYCLE_PHASE_SUNRISE
		if (CYCLE_MORNING to CYCLE_LATEMORN)
			return NIGHTCYCLE_PHASE_MORNING
		if (CYCLE_LATEMORN to CYCLE_DAYTIME)
			return NIGHTCYCLE_PHASE_LATEMORN
		if (CYCLE_DAYTIME to CYCLE_AFTERNOON)
			return NIGHTCYCLE_PHASE_DAYTIME
		if (CYCLE_AFTERNOON to CYCLE_LATEAFTERNOON)
			return NIGHTCYCLE_PHASE_AFTERNOON
		// Note the CYCLE_SUNSET/CYCLE_FULLSUNSET names are in the opposite order of the phases they start
		if (CYCLE_LATEAFTERNOON to CYCLE_FULLSUNSET)
			return NIGHTCYCLE_PHASE_LATEAFTERNOON
		if (CYCLE_FULLSUNSET to CYCLE_SUNSET)
			return NIGHTCYCLE_PHASE_SUNSET
		if (CYCLE_SUNSET to CYCLE_NIGHTTIME)
			return NIGHTCYCLE_PHASE_FULLSUNSET
	return NIGHTCYCLE_PHASE_NIGHTTIME

/// The phase it will be this many deciseconds from now. Falls back to the current phase when the cycle is not driven by the clock
/datum/controller/subsystem/nightcycle/proc/predict_phase(delta)
	if(admin_frozen || !isnull(custom_cycle_wait))
		return current_time
	return phase_for_station_time(STATION_TIME(FALSE, world.time + delta))

/// Applies the color/power for a phase and swaps to it. Shared by the automatic fire() cycling and by admins
/// forcing a phase directly, so both paths stay in sync instead of duplicating the color/power switch.
/datum/controller/subsystem/nightcycle/proc/set_phase(new_time, announce = TRUE)
	switch (new_time)
		if (NIGHTCYCLE_PHASE_SUNRISE)
			if(announce)
				message_admins("Transitioning into dawn...")
			current_sun_color = sunrise_sun_color
			current_sun_power = sunrise_sun_power
		if (NIGHTCYCLE_PHASE_MORNING)
			if(announce)
				message_admins("Transitioning into midmorning...")
			current_sun_color = morning_sun_color
			current_sun_power = morning_sun_power
		if (NIGHTCYCLE_PHASE_LATEMORN)
			if(announce)
				message_admins("Transitioning into late morning...")
			current_sun_color = latemorn_sun_color
			current_sun_power = latemorn_sun_power
		if (NIGHTCYCLE_PHASE_DAYTIME)
			if(announce)
				message_admins("Transitioning into midday...")
			current_sun_color = daytime_sun_color
			current_sun_power = daytime_sun_power
		if (NIGHTCYCLE_PHASE_AFTERNOON)
			if(announce)
				message_admins("Transitioning into midafternoon...")
			current_sun_color = afternoon_sun_color
			current_sun_power = afternoon_sun_power
		if (NIGHTCYCLE_PHASE_LATEAFTERNOON)
			if(announce)
				message_admins("Transitioning into late afternoon...")
			current_sun_color = lateafternoon_sun_color
			current_sun_power = lateafternoon_sun_power
		if (NIGHTCYCLE_PHASE_SUNSET)
			if(announce)
				message_admins("Transitioning into early sunset...")
			current_sun_color = sunset_sun_color
			current_sun_power = sunset_sun_power
		if (NIGHTCYCLE_PHASE_FULLSUNSET)
			if(announce)
				message_admins("Transitioning into full sunset...")
			current_sun_color = fullsunset_sun_color
			current_sun_power = fullsunset_sun_power
		if(NIGHTCYCLE_PHASE_NIGHTTIME)
			if(announce)
				message_admins("Transitioning into night...")
			current_sun_color = nighttime_sun_color
			current_sun_power = nighttime_sun_power
		else
			CRASH("Invalid new_time passed to set_phase()")

	current_time = new_time
	update_effective_sun_power()
	AnimateTransition()

/// The sun's power once the sky's cloud cover has dimmed it a little
/datum/controller/subsystem/nightcycle/proc/update_effective_sun_power()
	effective_sun_power = round(current_sun_power * (1 - WEATHER_CLOUD_SUN_DIM * SSweather.cloud_cover), 1)

/// Dims or brightens the sun as clouds build and clear, only bothering the shared light objects for a change anyone would notice
/datum/controller/subsystem/nightcycle/proc/apply_cloud_cover()
	var/old_power = effective_sun_power
	update_effective_sun_power()
	if(abs(effective_sun_power - old_power) < NIGHTCYCLE_CLOUD_MIN_STEP)
		effective_sun_power = old_power
		return
	AnimateTransition(WEATHER_CLOUD_INTERVAL)

/// Fades the shared light objects to the current sun over `time`. A fade already running carries on from wherever it got to
/datum/controller/subsystem/nightcycle/proc/AnimateTransition(time = NIGHTCYCLE_TRANSITION_TIME)
	fade_from_alpha = sunlight_source_object.alpha
	fade_from_color = sunlight_source_object.color || "#FFFFFF"
	fade_to_alpha = effective_sun_power
	fade_to_color = current_sun_color
	fade_start = world.time
	fade_end = world.time + max(time, 1)
	if(!fading)
		fading = TRUE
		INVOKE_ASYNC(src, PROC_REF(run_fade))

/// Steps the light objects toward the fade's target every NIGHTCYCLE_FADE_STEP until it is reached
/datum/controller/subsystem/nightcycle/proc/run_fade()
	while(TRUE)
		var/progress = clamp((world.time - fade_start) / (fade_end - fade_start), 0, 1)
		set_sun_light(round(LERP(fade_from_alpha, fade_to_alpha, progress), 1), BlendRGB(fade_from_color, fade_to_color, progress))
		if(progress >= 1)
			break
		sleep(NIGHTCYCLE_FADE_STEP)
	fading = FALSE

/// Sets every shared light object's alpha and color directly, spread over ticks with CHECK_TICK
/datum/controller/subsystem/nightcycle/proc/set_sun_light(alpha, color)
	if(sunlight_source_object.alpha != alpha || sunlight_source_object.color != color)
		sunlight_source_object.alpha = alpha
		sunlight_source_object.color = color
	for(var/key in sunlight_border_objects)
		var/atom/movable/sunlight/border = sunlight_border_objects[key]
		if(border && (border.alpha != alpha || border.color != color))
			border.alpha = alpha
			border.color = color
		CHECK_TICK

/datum/controller/subsystem/nightcycle/proc/get_border_object(object_key)
	. = sunlight_border_objects["[object_key]"]
	if(!.)
		. = new /atom/movable/sunlight(null, effective_sun_power, current_sun_color, object_key)
		sunlight_border_objects["[object_key]"] = .


/atom/movable/sunlight
	name = ""
	icon = 'icons/effects/light_overlays/sunlight_source.dmi'
	icon_state = "light"
	move_resist = INFINITY
	plane = O_LIGHTING_VISUAL_PLANE
	layer = SUNLIGHT_LAYER
	appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	invisibility = INVISIBILITY_LIGHTING
	alpha = 0
	vis_flags = NONE


/atom/movable/sunlight/Initialize(mapload, alpha = null, color = null, neighbors = null)
	. = ..()
	if(!isnull(neighbors))
		icon = 'icons/effects/light_overlays/border_lights.dmi'
		icon_state = "[neighbors]"
	if(!isnull(alpha))
		src.alpha = alpha
	if(!isnull(color))
		src.color = color


///Proc to initialize sunlight source turfs and affect non-source neighbors.
/turf/proc/setup_sunlight_source()
	vis_contents += SSnightcycle.sunlight_source_object
	luminosity = 1
	for(var/dir in GLOB.alldirs)
		var/turf/neighbor = get_step(src, dir)
		if(!neighbor || neighbor?.sunlight_state && neighbor?.sunlight_state != NO_SUNLIGHT)
			continue
		neighbor.sunlight_state = SUNLIGHT_BORDER
		if(neighbor.flags_1 & INITIALIZED_1)
			neighbor.smooth_sunlight_border()

//Proc to update the lighting of a single turf when a new plating is put down on a sunlight source turf
/turf/proc/setup_single_sunlight_source()
	vis_contents += SSnightcycle.sunlight_source_object
	luminosity = 1
	sunlight_state = SUNLIGHT_SOURCE //should be a value of 2

#define SUNLIGHT_ADJ_IN_DIR(source, junction, direction, direction_flag) \
	do { \
		var/turf/neighbor = get_step(source, direction); \
		if(!neighbor || neighbor.sunlight_state != SUNLIGHT_SOURCE) { \
			continue; \
		}; \
		junction |= direction_flag; \
	} while(FALSE)

/// Scans neighbors for sunlight sources and sets up the proper object to handle it.
/turf/proc/smooth_sunlight_border()
	var/new_junction = NONE
	for(var/direction in GLOB.cardinals) //Cardinal case first.
		SUNLIGHT_ADJ_IN_DIR(src, new_junction, direction, direction)
	SUNLIGHT_ADJ_IN_DIR(src, new_junction, NORTHWEST, NORTHWEST_JUNCTION)
	SUNLIGHT_ADJ_IN_DIR(src, new_junction, NORTHEAST, NORTHEAST_JUNCTION)
	SUNLIGHT_ADJ_IN_DIR(src, new_junction, SOUTHWEST, SOUTHWEST_JUNCTION)
	SUNLIGHT_ADJ_IN_DIR(src, new_junction, SOUTHEAST, SOUTHEAST_JUNCTION)
	if(new_junction == border_neighbors)
		return // No change.
	if(!isnull(border_neighbors)) // Different and non-null, there was a change.
		vis_contents -= SSnightcycle.get_border_object(border_neighbors)
	if(new_junction == NONE)
		border_neighbors = null // otherwise the same junction coming back later reads as "no change" and never gets its border object back
		if(sunlight_state == SUNLIGHT_BORDER)
			sunlight_state = NO_SUNLIGHT
		if(lighting_object)
			luminosity = 0 // Luminosity now depends on dynamic lighting.
		return // No longer a sunlight border.
	border_neighbors = new_junction
	luminosity = 1
	var/atom/movable/sunlight/light_object = SSnightcycle.get_border_object(new_junction)
	vis_contents += light_object


#define RE_SMOOTH_BORDER_NEIGHBORS(source) \
	do { \
		for(var/dir in GLOB.alldirs) { \
			var/turf/neighbor = get_step(source, dir); \
			if(!neighbor || neighbor.sunlight_state != SUNLIGHT_BORDER) { \
				continue; \
			} \
			if(neighbor.flags_1 & INITIALIZED_1) { \
				neighbor.smooth_sunlight_border(); \
			} \
		} \
	} while(FALSE)

/// Handles the cases of sunlight_state changing during ChangeTurf()
/turf/proc/handle_sunlight_state_change(old_sunlight_state)
	if(sunlight_state == old_sunlight_state)
		CRASH("handle_sunlight_state_change() called without an actual change.")
	switch(old_sunlight_state)
		if(NO_SUNLIGHT)
			switch(sunlight_state)
				if(SUNLIGHT_SOURCE)
					// The no-sunlight neighbors were turned into border during Initialize() already.
					//RE_SMOOTH_BORDER_NEIGHBORS(src)
					sunlight_state = NO_SUNLIGHT //you're indoors, behave and stop shining light everywhere
				//if(SUNLIGHT_BORDER)
				//	CRASH("Turf changed from no-sunlight to border on ChangeTurf(). No turf should be border by default.")
		if(SUNLIGHT_SOURCE)
			switch(sunlight_state)
				if(NO_SUNLIGHT)
					// Have them decide whether they're still border or not.
					//RE_SMOOTH_BORDER_NEIGHBORS(src)
					setup_single_sunlight_source() //light yourself up, but don't bother your neighbors
				//if(SUNLIGHT_BORDER)
				//	CRASH("Turf changed from sunlight-source to border on ChangeTurf(). No turf should be border by default.")
		if(SUNLIGHT_BORDER)
			switch(sunlight_state)
				if(NO_SUNLIGHT)
					sunlight_state = SUNLIGHT_BORDER
					border_neighbors = null // This is already null by default, but eh.
					smooth_sunlight_border() // Are we still a border neighbor?
				if(SUNLIGHT_SOURCE)
					// Only the no-sunlight neighbors were were updated during Initialize(). Let's update the rest.
					RE_SMOOTH_BORDER_NEIGHBORS(src)


#undef RE_SMOOTH_BORDER_NEIGHBORS
#undef SUNLIGHT_ADJ_IN_DIR
#undef CYCLE_SUNRISE
#undef CYCLE_MORNING
#undef CYCLE_LATEMORN
#undef CYCLE_DAYTIME
#undef CYCLE_AFTERNOON
#undef CYCLE_LATEAFTERNOON
#undef CYCLE_FULLSUNSET
#undef CYCLE_SUNSET
#undef CYCLE_NIGHTTIME
// NIGHTCYCLE_PHASE_* constants are intentionally NOT undef'd here (unlike the CYCLE_* time-of-day thresholds
// above) - they're referenced from the day/night admin verbs outside this file.
