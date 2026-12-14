/**
 * Causes weather to occur in a patch of sky over certain area types
 *
 * Weather is a localized cell (see weather_cell.dm) that forms somewhere, grows, drifts with the wind and fades, instead of blanketing
 * every outdoor area at once. Only outdoor areas under the cell are affected, and only people in or near it see, hear or feel it.
 * Weather that really is everywhere (like the floor is lava) sets localized to FALSE and keeps working per area.
 * Can have custom durations, targets, and can automatically protect indoor areas.
 *
 */

/datum/weather
	/// name of weather
	var/name = "space wind"
	/// description of weather
	var/desc = "Heavy gusts of wind blanket the area, periodically knocking down anyone caught in the open."

	/// The message displayed in chat to foreshadow the weather's beginning
	var/telegraph_message = span_warning("The wind begins to pick up.")

	/// In deciseconds, how long from the beginning of the telegraph until the weather begins
	var/telegraph_duration = 300
	/// The sound file played to everyone on an affected z-level
	var/telegraph_sound
	/// The overlay applied to all tiles on the z-level
	var/telegraph_overlay
	/// Displayed in chat once the weather begins in earnest
	var/weather_message = span_userdanger("The wind begins to blow ferociously!")
	///In deciseconds, how long the weather lasts once it begins
	var/weather_duration = 1200
	///See above - this is the lowest possible duration
	var/weather_duration_lower = 1200
	///See above - this is the highest possible duration
	var/weather_duration_upper = 1500
	/// Looping sound while weather is occuring
	var/weather_sound
	/// Area overlay while the weather is occuring
	var/weather_overlay
	/// Color to apply to the area while weather is occuring
	var/weather_color = null
	/// Color applied to the fullscreen blur shown to anyone caught in weather that obscures_sight. Left null, the blur is a flat white "whiteout" - set this so a sandstorm reads as a wall of dust rather than snow
	var/obscure_color = null

	/// Displayed once the weather is over
	var/end_message = span_danger("The wind relents its assault.")
	/// In deciseconds, how long the "wind-down" graphic will appear before vanishing entirely
	var/end_duration = 300
	/// Sound that plays while weather is ending
	var/end_sound
	/// Area overlay while weather is ending
	var/end_overlay

	/// Types of area(s) to affect
	var/area_types = list(/area/space)
	/// Pulls a list of areas that are set as valid to have this weather, and uses that! see [code\__DEFINES\weather.dm] for details~
	var/tag_weather
	/// TRUE value protects areas with outdoors marked as false, regardless of area type
	var/protect_indoors = TRUE
	/// Areas to be affected by the weather, calculated when the weather begins. Area to TRUE, so checking whether an area is affected is a lookup and not a scan: use add_impacted_area() and set_impacted_areas() to fill it
	var/list/impacted_areas = list()
	/// Is the weather particularly dangerous?
	var/is_dangerous = TRUE // most are tbh
	/// Does this make the area impossible to see through? Like walking through smoke
	var/obscures_sight = FALSE
	/// Whether a mob immune to this weather (a silicon, say) sees through what obscures_sight, instead of being blinded all the same
	var/immunity_clears_sight = FALSE
	/// How much of the view loss from obscures_sight someone with eye protection still suffers, 0 to 1. Goggles keep dust out of the eyes, but not out of the air
	var/protected_view_loss = 0
	/// Whether goggles or a mask against dust help with the blur and view loss from obscures_sight. Dust is kept out of the eyes, but fog is just in the way
	var/eye_protection_helps = TRUE
	/// Areas that are protected and excluded from the affected areas.
	var/list/protected_areas = list()
	/// The list of z-levels that can reasonably see the weather coming and get messages about it
	var/list/impacted_z_levels = ABOVE_GROUND_Z_LEVELS

	/// Since it's above everything else, this is the layer used by default. TURF_LAYER is below mobs and walls if you need to use that.
	/// Used for the non-localized /area overlay in update_areas() and the localized turf-by-turf overlay in update_turf_visuals(); the screen haze some one standing near it sees keeps its own FULLSCREEN plane and layer
	var/overlay_layer = AREA_LAYER
	/// If the weather has no purpose but aesthetics. 
	var/aesthetic = FALSE
	/// Used by mobs to prevent them from being affected by the weather 
	var/immunity_type = "storm"
	/// Further immunity types that also shield a mob from this weather, so a type can be renamed without stripping the mobs that were immune to its old name
	var/list/extra_immunity_types
	/// Whether this counts towards WEATHER_MAX_CONCURRENT. Minigames that are not really weather opt out so they do not crowd the natural ones out
	var/counts_toward_concurrency = TRUE
	/// Space separated weather_family values this weather cannot be out alongside, on top of its own family. Checked both ways
	var/conflicting_families = ""
	/// How strongly the ground's dryness steers how often this is rolled, 0 ignores the ground. 1 makes it as likely as the ground is dry, so soaked land all but rules it out
	var/dryness_weight = 0
	/// Like dryness_weight but for damp ground: 1 makes this as likely as the ground is wet, so it follows rain
	var/wetness_weight = 0
	/// How strongly the sky's cloud cover steers how often this is rolled, 0 ignores it. 1 scales it from half to one and a half times
	var/cloud_weight = 0
	/// The overall cloud cover, 0 to 1, the sky heads towards while this is out or on its way. Null has no say in it
	var/cloud_cover_goal
	/// Whether people outside the patch see a shadow creep over the ground as it nears. A cloud overhead casts one, a bank of fog on the ground does not
	var/shades_outsiders = TRUE
	/// What a barometer says this weather does, in place of the generic line. Empty falls back to the danger and aesthetic wording
	var/barometer_note = ""
	/// Turns the overlay painted on the ground to run along the wind, in quarter turns, instead of always falling straight down
	var/rotate_with_wind = FALSE

	/// The stage of the weather, from 1-4
	var/stage = END_STAGE

	/// Weight amongst other eligible weather. if zero, will never happen randomly.
	var/probability = 0
	/// The z-level trait to affect when run randomly or when not overridden.
	var/target_trait = ZTRAIT_STATION

	/// Weathers of the same family can't be out together, like a heat wave and a cold wave. Empty means just this type
	var/weather_family = ""
	/// Whether a barometer can predict when the weather will happen
	var/barometer_predictable = FALSE
	/// For barometers to know when the next storm will hit
	var/next_hit_time = 0
	
	var/affects_turfs = FALSE //Does this weather affect turfs at all?
	var/turfs_impacted = FALSE // Did this weather already impact turfs?
	var/carbons_only = FALSE //Does this weather affect only carbon mobs?
	/// Kelvin added to the outdoor ambient temperature while this weather is in its main stage, see code/modules/mob/living/carbon/human/climate.dm
	var/climate_temp_shift = 0
	/// Multiplies how far hostile mobs can spot anyone standing in the affected areas. Below 1 gives rushers cover to close in
	var/visibility_mult = 1
	/// Wetness per second gained by carbons caught outside, see climate.dm
	var/wetness_rate = 0
	/// Puts out campfires and bonfires standing in the affected areas
	var/extinguishes_fires = FALSE
	/// Multiplies this weather's chance of being rolled by the phase of the day it would arrive in: space separated numbers, one per NIGHTCYCLE_PHASE_* in order (sunrise, morning, late morning, daytime, afternoon, late afternoon, sunset, full sunset, night). Empty means no preference. Text because initial() cannot read a list off a type path
	var/phase_weights = ""

	/// Weather forms as a patch of sky instead of covering every area that can have it
	var/localized = TRUE
	/// Radius of the patch at full size, as a fraction of the smaller side of the map
	var/cell_radius_lower = 0.15
	var/cell_radius_upper = 0.25
	/// How lopsided the patch is, 0 is a circle
	var/cell_stretch = 0.35
	/// Tiles per second the patch drifts downwind
	var/drift_speed = 0.1
	/// Tiles beyond the edge where people can still see or hear it gathering
	var/forecast_range = 30
	/// Where the patch of sky is, by z level. Stacked levels share one
	var/list/cells = list()
	var/list/datum/weather_cell/unique_cells = list()
	/// Where an admin or a staff wanted the weather to form
	var/turf/epicenter
	var/last_cell_update = 0
	var/next_turf_sweep = 0
	var/next_turf_visual_update = 0
	/// The chunks the ground has been painted in since the last whole repaint, in the same form as get_active_chunks(), so ground someone has just come near is painted straight away rather than at the next repaint
	var/list/painted_chunks = list()
	/// Turfs a drifting patch has already acted on, so nothing is done twice
	var/list/turfs_done = list()
	/// Turf to the /obj/effect/particle_effect/weather_overlay shown on it right now, so the weather itself can be seen on the ground by anyone with line of sight, not only felt by people standing in or near it
	var/list/turf/turf_overlays = list()
	/// Bumped every time update_turf_visuals() is entered, so a call that yielded mid-repaint (CHECK_TICK) can tell a newer call - from a timer-driven end()/wind_down() firing while it slept, say - has already settled turf_overlays, and bail out instead of clobbering that with its own stale result
	var/turf_visual_epoch = 0
	/// Players who were somewhere under the patch, indoors or out, on the last update
	var/list/covered_mobs = list()
	/// Mob to the world.time the next sweeps over / moved past message may be sent, so someone at the ragged edge of a patch is not spammed
	var/list/cover_messages = list()
	/// Players with the weather's blur applied
	var/list/blurred_mobs = list()
	/// Players with the ground darkened by the weather's cloud shadow
	var/list/shaded_mobs = list()
	/// Players whose sight range is currently reduced by this weather's obscures_sight, mapped to how many steps in their view is, so it can be restored once they leave, or the weather ends
	var/list/view_reduced_mobs = list()
	/// Players who have already been told about the gust ahead of the patch on this approach
	var/list/gusted_mobs = list()
	/// When the main stage began, for working out how far through its life the weather is
	var/main_started = 0
	var/next_shelter_check = 0

	/// Told to people out in the open as the gust ahead of the patch reaches them. Empty means this weather has no notable gust
	var/gust_message = ""
	/// Chance per second, at full vigor, of lightning striking somewhere under each patch
	var/lightning_rate = 0
	/// How dark the ground gets under the patch, 1 is the usual, 0 casts no shadow
	var/cloud_shadow = 0.4
	/// What colour that shadow is. A storm lit from within throws a tinted gloom rather than a plain grey one
	var/shade_color = "#000000"
	/// Deciseconds the ground stays wet after it has been rained on, 0 leaves it dry
	var/wet_ground_time = 0
	/// Deciseconds before a turf the weather already acted on is acted on again while it is still under the patch. 0 acts once per turf, which would let wet ground dry out under a storm that outlasts wet_ground_time
	var/turf_reapply_interval = 0
	/// Moisture per minute the ground takes up at the heart of the weather, see geoclimate. 0 leaves the land as dry as it was
	var/soak_rate = 0
	/// Vegetation per minute the weather kills off at its heart, for blight and acid
	var/vegetation_harm = 0
	/// Rads per minute the ground soaks up at the heart of the weather, see geoclimate. 0 leaves the land clean
	var/ground_contamination_rate = 0
	/// Tame animals out in this weather go looking for cover
	var/animals_seek_shelter = FALSE
	/// Extra drag, in turf slowdown, this weather puts on a vehicle's wheels that lack grip
	var/vehicle_drag = 0
	/// Extra wear, as a multiple of the usual, that vehicle parts pick up under this weather
	var/vehicle_wear = 0

/// Every weather in full force over this atom right now
/proc/get_active_weathers(atom/A)
	. = list()
	var/area/place = get_area(A)
	if(!place)
		return
	for(var/datum/weather/W as anything in SSweather.processing)
		if(W.stage == MAIN_STAGE && W.impacted_areas[place] && W.in_cell(A))
			. += W

/// The weather hitting this atom hardest right now, if any
/proc/get_active_weather(atom/A)
	var/best_intensity = 0
	for(var/datum/weather/W as anything in get_active_weathers(A))
		var/intensity = W.get_intensity(A)
		if(!. || intensity > best_intensity)
			. = W
			best_intensity = intensity

/proc/is_rained_on(atom/A)
	for(var/datum/weather/W as anything in get_active_weathers(A))
		if(W.extinguishes_fires)
			return TRUE
	return FALSE

/datum/weather/New(list/z_levels, duration, turf/epicenter)
	..()
	impacted_z_levels = z_levels ? z_levels.Copy() : list()
	src.epicenter = epicenter
	if(duration)
		weather_duration_lower = duration
		weather_duration_upper = duration
	telegraph()

/datum/weather/Destroy(force, ...)
	STOP_PROCESSING(SSweather, src)
	clear_presence()
	if(stage != END_STAGE) // deleted mid-run, so end() never restored the area overlays
		stage = END_STAGE
		update_areas()
	cells = null
	unique_cells = null
	epicenter = null
	. = ..()

/// Whether this atom is under the patch of sky the weather is in, margin pushes the edge out by that many tiles. Everyone is, for weather that is not localized
/datum/weather/proc/in_cell(atom/A, margin = 0)
	if(!localized)
		return TRUE
	var/turf/T = get_turf(A)
	if(!T)
		return FALSE
	var/datum/weather_cell/C = cells["[T.z]"]
	return C ? C.covers(T, margin) : FALSE

/// 0 at the edge of the weather up to 1 deeper in, how hard it is hitting this atom
/datum/weather/proc/get_intensity(atom/A)
	if(!localized)
		return 1
	var/turf/T = get_turf(A)
	if(!T)
		return 0
	var/datum/weather_cell/C = cells["[T.z]"]
	return C ? C.intensity(T) : 0

/// How thick the weather looks from where this atom is, as an alpha, 0 when it is too far off to see
/datum/weather/proc/get_screen_alpha(atom/A)
	var/turf/T = get_turf(A)
	if(!T)
		return 0
	var/datum/weather_cell/C = cells["[T.z]"]
	return C ? C.screen_alpha(T) : 0

/// Where the weather is relative to a turf, for barometers
/datum/weather/proc/describe_position(turf/T)
	var/datum/weather_cell/C = cells["[T.z]"]
	if(!C)
		return null
	var/dx = C.x - T.x
	var/dy = C.y - T.y
	var/distance = max(0, round(sqrt(dx * dx + dy * dy) - (C.radius_x + C.radius_y) * 0.5 * C.scale))
	var/turf/centre = locate(clamp(round(C.x), 1, world.maxx), clamp(round(C.y), 1, world.maxy), T.z)
	var/heading = dir2text(get_dir(T, centre))
	. = "[distance] tiles to the [heading]"
	if(-dx * C.vx - dy * C.vy > 0)
		. += ", drifting your way"

/// Forms a patch of sky for each z level the weather can reach
/datum/weather/proc/form_cells()
	cells = list()
	unique_cells = list()
	if(epicenter && !(epicenter.z in impacted_z_levels))
		impacted_z_levels |= epicenter.z
	var/map_size = min(world.maxx, world.maxy)
	var/heading = SSweather.wind_angle + rand(-30, 30)
	var/list/stacked = list()
	for(var/z in impacted_z_levels)
		if(z > world.maxz)
			continue
		if(z != epicenter?.z && SSmapping.level_trait(z, ZTRAIT_ABOVE))
			stacked += z
			continue
		form_cell(z, map_size, heading)
	// Levels above another look up at the same sky, so they share its patch
	for(var/z in stacked)
		var/datum/space_level/level = SSmapping.get_level(z)
		var/datum/space_level/below = level?.neigbours[TEXT_DOWN]
		var/datum/weather_cell/shared = below ? cells["[below.z_value]"] : null
		if(shared)
			shared.z_levels += z
			cells["[z]"] = shared
		else
			form_cell(z, map_size, heading)

/datum/weather/proc/form_cell(z, map_size, heading)
	var/turf/centre = (epicenter?.z == z) ? epicenter : pick_cell_centre(z)
	if(!centre)
		return
	var/radius = map_size * (cell_radius_lower + rand() * (cell_radius_upper - cell_radius_lower))
	var/stretch = 1 + rand() * cell_stretch
	var/radius_x = prob(50) ? radius * stretch : radius / stretch
	var/radius_y = radius * radius / radius_x
	var/datum/weather_cell/C = new(list(z), centre.x, centre.y, radius_x, radius_y, sin(heading) * drift_speed, cos(heading) * drift_speed)
	cells["[z]"] = C
	unique_cells += C

/// Adds areas to the ones this weather affects
/datum/weather/proc/add_impacted_areas(list/areas)
	for(var/area/A as anything in areas)
		impacted_areas[A] = TRUE

/// Makes these the only areas this weather affects
/datum/weather/proc/set_impacted_areas(list/areas)
	impacted_areas = list()
	add_impacted_areas(areas)

/// A random spot on this z level that is under open sky and can have this weather
/datum/weather/proc/pick_cell_centre(z)
	for(var/i in 1 to 40)
		var/turf/T = locate(rand(1, world.maxx), rand(1, world.maxy), z)
		if(T && impacted_areas[T.loc])
			return T

/// Grows, drifts and shrinks the patch of sky. It is steered by the wind, which swings over time, and strengthens towards the middle of the weather's life
/datum/weather/proc/update_cells()
	var/elapsed = (world.time - last_cell_update) * 0.1
	last_cell_update = world.time
	var/target_scale = 1
	var/target_vigor = 1
	switch(stage)
		if(STARTUP_STAGE)
			target_scale = WEATHER_CELL_FORMING_SCALE
			target_vigor = 0.5
		if(MAIN_STAGE)
			var/progress = clamp((world.time - main_started) / max(1, weather_duration), 0, 1)
			target_vigor = 0.75 + 0.25 * sin(180 * progress)
		if(WIND_DOWN_STAGE)
			target_scale = WEATHER_CELL_FADING_SCALE
			target_vigor = 0.3
	var/steer = min(1, WEATHER_CELL_STEER * elapsed)
	var/wind_vx = sin(SSweather.wind_angle) * drift_speed
	var/wind_vy = cos(SSweather.wind_angle) * drift_speed
	for(var/datum/weather_cell/C as anything in unique_cells)
		C.drift(elapsed)
		C.scale += (target_scale - C.scale) * min(1, WEATHER_CELL_GROW_RATE * elapsed)
		C.vigor += (target_vigor - C.vigor) * min(1, WEATHER_CELL_GROW_RATE * elapsed)
		C.vx += (wind_vx - C.vx) * steer
		C.vy += (wind_vy - C.vy) * steer
		C.aim()

/**
 * Telegraphs the beginning of the weather on the impacted z levels
 *
 * Sends sounds and details to mobs in the area
 * Calculates duration and hit areas, and makes a callback for the actual weather to start
 *
 */
/datum/weather/proc/telegraph()
	if(stage == STARTUP_STAGE || !tag_weather)
		abort()
		return
	if(tag_weather == WEATHER_ALL_AREAS) // pretty much just for the floor is lava, which works in theory
		var/list/affectareas = list()
		for(var/V in get_areas(/area))
			var/area/A = V
			affectareas |= A
			if(A.sub_areas)
				affectareas |= A.sub_areas
		for(var/V in protected_areas)
			affectareas -= get_areas(V)
		for(var/V in affectareas)
			var/area/A = V
			if(protect_indoors && !A.outdoors)
				continue
			if(A.z in impacted_z_levels)
				impacted_areas[A] = TRUE
	else if(LAZYLEN(GLOB.area_weather_list[tag_weather]))
		add_impacted_areas(GLOB.area_weather_list[tag_weather])
	if(!LAZYLEN(impacted_areas))
		abort()
		return
	filter_impacted_areas()
	if(!LAZYLEN(impacted_areas))
		abort()
		return
	if(localized)
		form_cells()
		if(!length(unique_cells))
			abort()
			return
		last_cell_update = world.time
	stage = STARTUP_STAGE
	weather_duration = rand(weather_duration_lower, weather_duration_upper)
	next_hit_time = world.time + telegraph_duration
	START_PROCESSING(SSweather, src) //The reason this doesn't start and stop at main stage is because processing list is also used to see active running weathers (for example, you wouldn't want two ash storms starting at once.)
	update_areas()
	update_turf_visuals()
	update_presence()
	alert_players(telegraph_message, telegraph_sound, forecast_range)
	addtimer(CALLBACK(src, PROC_REF(start)), telegraph_duration)

/// The weather has nowhere to happen. It never ran, so whoever made it has to throw it away
/datum/weather/proc/abort()
	stage = END_STAGE

/// Lets a weather narrow the areas it picked up from its tag, before cells are formed
/datum/weather/proc/filter_impacted_areas()
	return

/**
 * Starts the actual weather and effects from it
 *
 * Updates area overlays and sends sounds and messages to mobs to notify them
 * Begins dealing effects from weather to mobs in the area
 *
 */
/datum/weather/proc/start()
	if(stage >= MAIN_STAGE)
		return
	stage = MAIN_STAGE
	main_started = world.time
	update_areas()
	update_turf_visuals()
	alert_players(weather_message, weather_sound)
	addtimer(CALLBACK(src, PROC_REF(wind_down)), weather_duration)

/**
 * Weather enters the winding down phase, stops effects
 *
 * Updates areas to be in the winding down phase
 * Sends sounds and messages to mobs to notify them
 *
 */
/datum/weather/proc/wind_down()
	if(stage >= WIND_DOWN_STAGE)
		return
	stage = WIND_DOWN_STAGE
	update_areas()
	update_turf_visuals()
	alert_players(end_message, end_sound)
	addtimer(CALLBACK(src, PROC_REF(end)), end_duration)

/// Tells the players under the weather, or within margin tiles of it, with a message and a sound
/datum/weather/proc/alert_players(message, sound_play, margin = 0)
	if(!message && !sound_play)
		return FALSE
	for(var/M in GLOB.player_list)
		var/turf/mob_turf = get_turf(M)
		if(mob_turf && (mob_turf.z in impacted_z_levels) && in_cell(mob_turf, margin))
			if(message)
				to_chat(M, message)
			if(sound_play)
				SEND_SOUND(M, sound(sound_play))

/**
 * Fully ends the weather
 *
 * Effects no longer occur and area overlays are removed
 * Removes weather from processing completely
 *
 */
/datum/weather/proc/end(forced)
	if(stage == END_STAGE)
		return 1
	stage = END_STAGE
	STOP_PROCESSING(SSweather, src)
	update_areas()
	update_turf_visuals()
	clear_presence()
	if(forced)
		alert_players(end_message, end_sound)
	qdel(src)

/datum/weather/process()
	if(stage == END_STAGE)
		return
	var/started
	if(localized)
		update_cells()
		started = TICK_USAGE
		if(world.time >= next_turf_visual_update)
			next_turf_visual_update = world.time + get_turf_visual_interval()
			update_turf_visuals()
		else
			paint_new_chunks()
		SSweather.cost_visuals = MC_AVERAGE(SSweather.cost_visuals, TICK_DELTA_TO_MS(TICK_USAGE - started))
	started = TICK_USAGE
	update_presence()
	SSweather.cost_presence = MC_AVERAGE(SSweather.cost_presence, TICK_DELTA_TO_MS(TICK_USAGE - started))
	if(stage == MAIN_STAGE && localized)
		if(lightning_rate)
			lightning_tick()
		if(animals_seek_shelter && world.time >= next_shelter_check)
			next_shelter_check = world.time + WEATHER_SHELTER_INTERVAL
			started = TICK_USAGE
			animals_find_shelter()
			SSweather.cost_shelter = MC_AVERAGE(SSweather.cost_shelter, TICK_DELTA_TO_MS(TICK_USAGE - started))
	if(aesthetic || (stage != MAIN_STAGE))
		return
	if(affects_turfs)
		sweep_turfs()
	for(var/i in (carbons_only ? GLOB.carbon_list : GLOB.mob_living_list))
		var/mob/living/L = i
		if(can_weather_act(L))
			weather_act(L)

/// The key a chunk is stored under in get_active_chunks() for the tile at x, y. Text, since a number would index the list instead of keying it
/proc/get_weather_chunk_key(x, y)
	return "[CEILING(x / WEATHER_CHUNK_SIZE, 1) + CEILING(y / WEATHER_CHUNK_SIZE, 1) * 256]"

/// The parts of the map near a player, by z level: "z" to an assoc of chunk number to TRUE. Weather far from everyone is not painted or swept.
/// Enough chunks are taken around each player that the edge of what is done can never come into their view, wherever they stand in their chunk.
/// Someone on the move also has the chunks taken around where they will be by the time the weather next looks, so even a car at speed never outruns it.
/// Observers only count for what is seen, so a ghost looking on sees the weather on the ground but does not have it act on anything
/datum/weather/proc/get_active_chunks(include_observers = FALSE)
	. = list()
	for(var/mob/M as anything in GLOB.player_list)
		if(!isliving(M) && !(include_observers && isobserver(M)))
			continue
		var/turf/T = get_turf(M.client?.eye || M)
		if(!T || !(T.z in impacted_z_levels))
			continue
		var/reach = WEATHER_ACTIVE_CHUNKS
		if(M.client)
			var/list/size = getviewsize(M.client.view)
			var/sight = max(size[1], size[2]) / 2 + max(abs(M.client.pixel_x), abs(M.client.pixel_y)) / world.icon_size
			reach = clamp(CEILING(sight / WEATHER_CHUNK_SIZE, 1), WEATHER_ACTIVE_CHUNKS, WEATHER_ACTIVE_CHUNKS_MAX)
		var/list/level_chunks = .["[T.z]"]
		if(!level_chunks)
			level_chunks = list()
			.["[T.z]"] = level_chunks
		var/chunk_x = CEILING(T.x / WEATHER_CHUNK_SIZE, 1)
		var/chunk_y = CEILING(T.y / WEATHER_CHUNK_SIZE, 1)
		var/ahead_x = chunk_x
		var/ahead_y = chunk_y
		var/list/lead = SSweather.viewer_leads[REF(M)]
		if(lead)
			ahead_x = CEILING(clamp(T.x + lead[1], 1, world.maxx) / WEATHER_CHUNK_SIZE, 1)
			ahead_y = CEILING(clamp(T.y + lead[2], 1, world.maxy) / WEATHER_CHUNK_SIZE, 1)
		for(var/x in max(min(chunk_x, ahead_x) - reach, 1) to max(chunk_x, ahead_x) + reach)
			for(var/y in max(min(chunk_y, ahead_y) - reach, 1) to max(chunk_y, ahead_y) + reach)
				level_chunks["[x + y * 256]"] = TRUE // text, a number would index the list instead of keying it

/// The turfs of this patch's bounding box on a z level that are in the active chunks
/datum/weather/proc/get_active_turfs(datum/weather_cell/C, z, list/active_chunks)
	. = list()
	var/list/level_chunks = active_chunks["[z]"]
	if(!level_chunks)
		return
	var/reach_x = C.get_reach_x()
	var/reach_y = C.get_reach_y()
	var/min_x = round(C.x) - reach_x
	var/max_x = round(C.x) + reach_x
	var/min_y = round(C.y) - reach_y
	var/max_y = round(C.y) + reach_y
	for(var/chunk_key in level_chunks)
		var/chunk = text2num(chunk_key)
		var/chunk_x = chunk % 256
		var/chunk_y = (chunk - chunk_x) / 256
		var/low_x = max(min_x, (chunk_x - 1) * WEATHER_CHUNK_SIZE + 1, 1)
		var/high_x = min(max_x, chunk_x * WEATHER_CHUNK_SIZE, world.maxx)
		var/low_y = max(min_y, (chunk_y - 1) * WEATHER_CHUNK_SIZE + 1, 1)
		var/high_y = min(max_y, chunk_y * WEATHER_CHUNK_SIZE, world.maxy)
		if(low_x > high_x || low_y > high_y)
			continue
		. += block(locate(low_x, low_y, z), locate(high_x, high_y, z))

/// The opacity the ground overlay is shown at for a screen alpha, rounded up to one of WEATHER_ALPHA_BUCKETS steps so the patch shares a few looks
/proc/get_weather_alpha_bucket(alpha)
	var/step = WEATHER_SCREEN_MAX_ALPHA / WEATHER_ALPHA_BUCKETS
	return min(WEATHER_SCREEN_MAX_ALPHA, round(max(1, CEILING(alpha / step, 1)) * step))

/// Acts on every turf the weather has reached near a player, once each. A drifting patch keeps reaching new ground, so this runs every few seconds
/datum/weather/proc/sweep_turfs()
	if(!localized)
		if(turfs_impacted)
			return
		turfs_impacted = TRUE
		for(var/i in impacted_areas)
			var/area/A = i
			for(var/turf/T in get_area_turfs(A))
				weather_act_turf(T)
		return
	if(world.time < next_turf_sweep)
		return
	next_turf_sweep = world.time + WEATHER_TURF_SWEEP_INTERVAL
	var/started = TICK_USAGE
	var/list/active_chunks = get_active_chunks()
	for(var/datum/weather_cell/C as anything in unique_cells)
		for(var/z in C.z_levels)
			for(var/turf/T as anything in get_active_turfs(C, z, active_chunks))
				if(!impacted_areas[T.loc] || !C.covers(T))
					continue
				var/last_acted = turfs_done[T]
				if(last_acted && (!turf_reapply_interval || world.time < last_acted + turf_reapply_interval))
					continue
				turfs_done[T] = world.time
				weather_act_turf(T)
				CHECK_TICK
	sweep_remote()
	SSweather.cost_sweep = MC_AVERAGE(SSweather.cost_sweep, TICK_DELTA_TO_MS(TICK_USAGE - started))

/// Acts on the few things that matter wherever the weather reaches them, even where nobody is near enough for the chunked sweep to look. Nothing by default
/datum/weather/proc/sweep_remote()
	return

/// How long to wait before the next turf-visual repaint. A patch's bounding box can be many times bigger than another's (a heat wave's huge, barely-moving dome versus a small, fast-drifting rain cell), so this scales the wait with how many tiles a repaint would actually have to scan, instead of re-scanning a massive area just as often as a small one
/datum/weather/proc/get_turf_visual_interval()
	var/tiles = 0
	for(var/datum/weather_cell/C as anything in unique_cells)
		tiles += (2 * C.get_reach_x() + 1) * (2 * C.get_reach_y() + 1) * length(C.z_levels)
	if(tiles <= WEATHER_TURF_VISUAL_BASELINE_TILES)
		return WEATHER_TURF_VISUAL_INTERVAL
	return min(WEATHER_TURF_VISUAL_INTERVAL * (tiles / WEATHER_TURF_VISUAL_BASELINE_TILES), WEATHER_TURF_VISUAL_INTERVAL_MAX)

/// Ground-level weather visual painted turf-by-turf in update_turf_visuals(). A real atom rather than a turf-owned
/// overlay image, same as /obj/effect/particle_effect/fancy_smoke: mobs sit on MOB_PLANE and items on OBJITEM_PLANE,
/// both separate, higher planes than FLOOR_PLANE, so MOB_PLANE is needed to visually drape this over them like rain or
/// snow actually would. A turf-owned image elevated onto MOB_PLANE used to do that, but its mouse_opacity didn't
/// reliably cede clicks to a different atom on a lower plane underneath it, stealing clicks off items (e.g. out of
/// hydroponics trays) standing under the weather. Being its own atom instead, competing fairly for the click like the
/// smoke it's modeled on, lets its inherited MOUSE_OPACITY_TRANSPARENT correctly pass clicks through to whatever's below
/obj/effect/particle_effect/weather_overlay
	name = "weather"
	icon = 'icons/effects/weather_effects.dmi'
	layer = AREA_LAYER // matches /datum/weather's overlay_layer default, well above mobs/vehicles so it still composites over them within MOB_PLANE
	plane = MOB_PLANE
	/// The quarter turns this is rotated by right now, so a repaint can tell when it has not changed
	var/applied_turn = 0

/// The look the ground takes for the stage the weather is at, or null once there is nothing to paint
/datum/weather/proc/get_ground_state()
	switch(stage)
		if(STARTUP_STAGE)
			return telegraph_overlay
		if(MAIN_STAGE)
			return weather_overlay
		if(WIND_DOWN_STAGE)
			return end_overlay

/// The overlay streaks fall straight down the screen, so for weather that is blown sideways they are turned to run with the wind, in quarter turns so the tiles still line up
/datum/weather/proc/get_overlay_turn()
	return rotate_with_wind ? round(SIMPLIFY_DEGREES(SSweather.wind_angle - 180), 90) : 0

/// How thick the weather lies on the ground in these chunks, as turf to the opacity of its overlay. Null if a newer repaint started while this one was waiting its turn
/datum/weather/proc/get_ground_cover(list/chunks, epoch)
	. = list()
	var/density_mult = get_density_mult()
	for(var/datum/weather_cell/C as anything in unique_cells)
		for(var/z in C.z_levels)
			for(var/turf/T as anything in get_active_turfs(C, z, chunks))
				if(!impacted_areas[T.loc])
					continue
				// As thick as it would look on the screen of someone stood right there, feathered off at the rim so from outside it has no hard edge
				var/alpha = C.ground_alpha(T) * density_mult
				if(alpha > 0)
					.[T] = get_weather_alpha_bucket(alpha)
				CHECK_TICK
				if(epoch != turf_visual_epoch)
					return null

/// Puts the weather's overlay on a turf, or brings the one already there up to date
/datum/weather/proc/paint_turf(turf/T, state, alpha, overlay_turn)
	var/obj/effect/particle_effect/weather_overlay/W = turf_overlays[T]
	if(!W)
		W = new(T)
		turf_overlays[T] = W
	// Most turfs are the same as last time, and touching a visible atom's looks costs every client that sees it
	if(W.icon_state != state)
		W.icon_state = state
	if(W.color != weather_color)
		W.color = weather_color
	if(W.alpha != alpha)
		W.alpha = alpha
	if(W.applied_turn != overlay_turn)
		W.applied_turn = overlay_turn
		W.transform = overlay_turn ? turn(matrix(), overlay_turn) : matrix()

/// Paints the weather's overlay directly onto every turf the patch currently covers, the same way update_areas() does for weather that blankets a whole area, so the storm itself is visible to anyone looking at those tiles, not only to people standing in or watching near it
/datum/weather/proc/update_turf_visuals()
	if(!localized)
		return
	// process() and end()/wind_down() can both reach this proc for the same weather on separate call stacks (a per-tick call versus a timer firing),
	// and CHECK_TICK below can let either one sleep mid-repaint. Claim this epoch so a stale call that resumes after a newer one already finished knows to stand down
	var/my_epoch = ++turf_visual_epoch
	var/new_state = get_ground_state()
	var/list/active_chunks = new_state ? get_active_chunks(TRUE) : list()
	// Kept apart from active_chunks, since paint_new_chunks() adds to it while this repaint may be waiting its turn
	painted_chunks = list()
	for(var/z in active_chunks)
		var/list/level_chunks = active_chunks[z]
		painted_chunks[z] = level_chunks.Copy()
	var/list/turf/covered = list()
	if(new_state)
		covered = get_ground_cover(active_chunks, my_epoch)
		if(!covered)
			return
	// Published straight into turf_overlays turf-by-turf as each one is actually touched, instead of being batched into a
	// throwaway local and swapped in only once every turf is done. A call that gets superseded mid-loop (CHECK_TICK below
	// can let that happen) still leaves every turf it already repainted correctly tracked, so nothing it already applied
	// is ever orphaned - stuck on the ground with no record of it left for a later cleanup pass to find and remove
	var/overlay_turn = get_overlay_turn()
	for(var/turf/T as anything in covered)
		paint_turf(T, new_state, covered[T], overlay_turn)
		// A big patch (a heat wave's huge dome, say) can cover thousands of turfs - spread this across ticks instead of doing it all in one go, or the whole server hitches every repaint no matter how rarely it happens
		CHECK_TICK
		if(my_epoch != turf_visual_epoch)
			return
	// Anything still tracked that fell out of the covered set (the patch moved on or is winding down) gets deleted. Copy first:
	// turf_overlays was just written to above, and removing keys from it while iterating it directly is not safe
	var/list/turf/stale = turf_overlays.Copy()
	for(var/turf/T in covered)
		stale -= T
	for(var/turf/T as anything in stale)
		// Ground painted for someone who came near it after this repaint began is not this repaint's to clear
		var/key = get_weather_chunk_key(T.x, T.y)
		var/list/painted_level = painted_chunks["[T.z]"]
		var/list/own_level = active_chunks["[T.z]"]
		if(painted_level && painted_level[key] && !(own_level && own_level[key]))
			continue
		qdel(turf_overlays[T])
		turf_overlays -= T
		CHECK_TICK
		if(my_epoch != turf_visual_epoch)
			return

/// Paints the ground in chunks that have only just come near someone, without waiting for the next repaint of the whole patch, so walking or driving into a storm never shows ground it has not been painted on.
/// Ground nobody is near any more keeps its overlay until the next whole repaint clears it, out of anyone's sight
/datum/weather/proc/paint_new_chunks()
	if(!localized)
		return
	var/new_state = get_ground_state()
	if(!new_state)
		return
	var/list/fresh = list()
	var/list/active_chunks = get_active_chunks(TRUE)
	for(var/z in active_chunks)
		var/list/level_chunks = active_chunks[z]
		var/list/painted_level = painted_chunks[z]
		if(!painted_level)
			painted_level = list()
			painted_chunks[z] = painted_level
		for(var/key in level_chunks)
			if(painted_level[key])
				continue
			painted_level[key] = TRUE
			var/list/fresh_level = fresh[z]
			if(!fresh_level)
				fresh_level = list()
				fresh[z] = fresh_level
			fresh_level[key] = TRUE
	if(!length(fresh))
		return
	// A whole repaint starting while this waits its turn takes these chunks in with the rest, so this stands down
	var/epoch = turf_visual_epoch
	var/list/turf/covered = get_ground_cover(fresh, epoch)
	if(!covered)
		return
	var/overlay_turn = get_overlay_turn()
	for(var/turf/T as anything in covered)
		paint_turf(T, new_state, covered[T], overlay_turn)
		CHECK_TICK
		if(epoch != turf_visual_epoch)
			return

/**
 * Works out who is out in the weather and keeps what they see, hear and are told in step with it
 *
 * Players out in the open under the patch get the weather's overlay and sound, the ones indoors under it hear it muffled
 */
/datum/weather/proc/update_presence()
	var/list/outside = list()
	var/list/inside = list()
	var/list/covered = list()
	var/list/watching = list()
	if(stage != END_STAGE)
		for(var/mob/M as anything in GLOB.player_list)
			var/turf/T = get_turf(M)
			if(!T)
				continue
			if(!in_cell(T))
				// Someone out in the open near the patch can see it from where they stand
				if(localized && impacted_areas[T.loc] && in_cell(T, WEATHER_CELL_HALO))
					watching += M
				continue
			covered += M
			if(impacted_areas[T.loc])
				outside += M
			else
				inside += M
	if(localized)
		update_screens(outside, covered, watching)
		update_gusts(watching)
	update_listeners(outside, inside)

/// Tells people out in the open when the gust ahead of the patch reaches them, once for each time it comes at them
/datum/weather/proc/update_gusts(list/watching)
	var/list/gusting = list()
	if(length(gust_message) && (stage == STARTUP_STAGE || stage == MAIN_STAGE))
		for(var/mob/M as anything in watching)
			if(get_gust(M) <= 0)
				continue
			gusting += M
			if(!(M in gusted_mobs))
				to_chat(M, gust_message)
	gusted_mobs = gusting

/// 0 to 1, how hard the gust ahead of the patch is blowing at this atom
/datum/weather/proc/get_gust(atom/A)
	if(!localized)
		return 0
	var/turf/T = get_turf(A)
	if(!T)
		return 0
	var/datum/weather_cell/C = cells["[T.z]"]
	return C ? C.gust(T) : 0

/// Kelvin the gust ahead of the patch adds to the air at this atom: the patch's own shift carried ahead of it, weaker, to someone out in the open
/datum/weather/proc/get_gust_shift(atom/A)
	if(!climate_temp_shift || !localized || (stage != STARTUP_STAGE && stage != MAIN_STAGE))
		return 0
	if(!impacted_areas[get_area(A)])
		return 0
	return climate_temp_shift * WEATHER_GUST_STRENGTH * get_gust(A)

/// How much sun there is for a cloud to block, 0 at night and 1 in full day
/datum/weather/proc/get_daylight()
	return SSweather.get_daylight()

/// How thick the weather is compared with its full strength, 1 unless something thins it. Fog burns off as the sun climbs
/datum/weather/proc/get_density_mult()
	return 1

/// Blurs the sight of those caught in weather that obscures it, shades the ground under the patch, and tells people as it passes them
/datum/weather/proc/update_screens(list/outside, list/covered, list/watching = list())
	var/list/blurred = list()
	var/list/shaded = list()
	var/list/view_reduced = list()
	var/shade_scale = cloud_shadow * get_daylight()
	var/density_mult = get_density_mult()
	for(var/mob/M as anything in covered + watching)
		var/client/C = M.client
		if(!C)
			continue
		// The weather is a gradient: a haze out beyond the patch, thickening towards its heart
		var/fade = get_screen_alpha(M) * density_mult
		if(fade <= 0)
			continue
		// The patch also shades the open ground, and it is darker the thicker it is overhead. Someone under cover sees it through the window, as it only falls outside
		var/shade_alpha = round(WEATHER_SHADE_MAX_ALPHA * shade_scale * fade / WEATHER_SCREEN_MAX_ALPHA)
		if(shade_alpha > 0 && (shades_outsiders || (M in covered)))
			var/obj/screen/fullscreen/shade = M.overlay_fullscreen("cloud_shadow_[type]", /obj/screen/fullscreen/cloud_shadow)
			if(shade)
				if(shade.color != shade_color)
					shade.color = shade_color
				if(!(M in shaded_mobs))
					shade.alpha = 0
				animate(shade, alpha = shade_alpha, time = 1 SECONDS)
				shaded += M
		if(obscures_sight && (stage == MAIN_STAGE || stage == WIND_DOWN_STAGE) && (M in outside) && !(immunity_clears_sight && isliving(M) && is_immune(M)))
			var/protected = eye_protection_helps && M.has_dust_eye_protection()
			var/obj/screen/fullscreen/blur = M.overlay_fullscreen("weather_[type]", /obj/screen/fullscreen/blurry)
			if(blur)
				blur.color = obscure_color
				if(!(M in blurred_mobs))
					blur.alpha = 0
				animate(blur, alpha = protected ? 0 : fade, time = 1 SECONDS)
			blurred += M
			// Dust in the air cuts how far anyone can see, thicker the deeper in they are. Goggles keep it out of the eyes, but not out of the air between you and what you are looking at
			var/density = (fade / WEATHER_SCREEN_MAX_ALPHA) * (protected ? protected_view_loss : 1)
			var/old_step = view_reduced_mobs[M]
			var/new_step = get_view_step(density, old_step)
			if(old_step)
				// Whatever changed the view since is in charge of it now, so let go instead of overwriting it
				if(C.view == get_view_at_step(old_step))
					if(new_step != old_step)
						C.change_view(get_view_at_step(new_step))
					if(new_step)
						view_reduced[M] = new_step
			else if(new_step && (C.view == CONFIG_GET(string/default_view) || C.has_vehicle_look_view()))
				C.change_view(get_view_at_step(new_step))
				view_reduced[M] = new_step
	for(var/mob/M as anything in blurred_mobs - blurred)
		if(QDELETED(M))
			continue
		M.clear_fullscreen("weather_[type]")
	for(var/mob/M as anything in shaded_mobs - shaded)
		if(QDELETED(M))
			continue
		M.clear_fullscreen("cloud_shadow_[type]")
	for(var/mob/M as anything in view_reduced_mobs)
		if(QDELETED(M) || view_reduced[M])
			continue
		restore_view(M, view_reduced_mobs[M])
	if(stage == MAIN_STAGE || stage == WIND_DOWN_STAGE)
		for(var/mob/M as anything in covered - covered_mobs)
			if(world.time >= cover_messages[M])
				cover_messages[M] = world.time + WEATHER_COVER_MESSAGE_COOLDOWN
				to_chat(M, span_notice("The [name] sweeps over you."))
		for(var/mob/M as anything in covered_mobs - covered)
			if(world.time >= cover_messages[M])
				cover_messages[M] = world.time + WEATHER_COVER_MESSAGE_COOLDOWN
				to_chat(M, span_notice("The [name] has moved past you."))
	covered_mobs = covered
	blurred_mobs = blurred
	shaded_mobs = shaded
	view_reduced_mobs = view_reduced

/// How tightly a dust-blinded mob's sight should close in at the heart of this weather, scaled off visibility_mult relative to the server's normal view size
/datum/weather/proc/get_reduced_view()
	var/list/base_view = getviewsize(CONFIG_GET(string/default_view))
	var/view_x = max(5, round(base_view[1] * visibility_mult))
	var/view_y = max(5, round(base_view[2] * visibility_mult))
	if(!(view_x % 2))
		view_x++
	if(!(view_y % 2))
		view_y++
	return "[view_x]x[view_y]"

/// How many two-tile steps the view can close in by between the normal size and get_reduced_view()
/datum/weather/proc/get_view_steps()
	var/list/base_view = getviewsize(CONFIG_GET(string/default_view))
	var/list/reduced = getviewsize(get_reduced_view())
	return max(1, round(max(base_view[1] - reduced[1], base_view[2] - reduced[2]) / 2))

/// The view size at this many steps in, 0 being the normal view
/datum/weather/proc/get_view_at_step(step)
	if(step <= 0)
		return CONFIG_GET(string/default_view)
	var/list/base_view = getviewsize(CONFIG_GET(string/default_view))
	var/list/reduced = getviewsize(get_reduced_view())
	return "[max(reduced[1], base_view[1] - 2 * step)]x[max(reduced[2], base_view[2] - 2 * step)]"

/// Which step the view should be at for a dust density of 0 to 1. It only moves once the density has clearly left the current step, so someone at the lumpy edge of the weather does not flicker between two sizes
/datum/weather/proc/get_view_step(density, current_step = 0)
	var/steps = get_view_steps()
	var/wanted = clamp(density, 0, 1) * steps
	if(abs(wanted - current_step) < WEATHER_VIEW_HYSTERESIS)
		return current_step
	return clamp(round(wanted), 0, steps)

/// Gives back the normal view to someone this weather closed in, unless something else has changed it since
/datum/weather/proc/restore_view(mob/M, step)
	var/client/C = M.client
	if(C && C.view == get_view_at_step(step))
		C.change_view(CONFIG_GET(string/default_view))

/// Lightning strikes somewhere under a patch now and then. Storms are livelier at their peak
/datum/weather/proc/lightning_tick()
	for(var/datum/weather_cell/C as anything in unique_cells)
		if(!prob(lightning_rate * C.vigor * 100))
			continue
		var/turf/strike = C.random_point()
		if(strike)
			lightning_strike(strike)

/// A flash for everyone out in the open who can see it and, after the time sound takes to travel, thunder for everyone in earshot, muffled indoors
/datum/weather/proc/lightning_strike(turf/strike)
	for(var/mob/M as anything in GLOB.player_list)
		var/turf/T = get_turf(M)
		if(!T || T.z != strike.z)
			continue
		var/dist = sqrt((T.x - strike.x) ** 2 + (T.y - strike.y) ** 2)
		if(dist > WEATHER_LIGHTNING_RANGE)
			continue
		var/area/place = T.loc
		var/outdoors = place.outdoors
		if(outdoors && dist <= WEATHER_LIGHTNING_FLASH_RANGE)
			var/obj/screen/fullscreen/flash = M.overlay_fullscreen("lightning", /obj/screen/fullscreen/flash)
			if(flash)
				flash.alpha = round(clamp(170 - dist * 3, 30, 170))
				M.clear_fullscreen("lightning", 6)
		var/volume = clamp(100 - dist * 1.1, 20, 100) * (outdoors ? 1 : 0.5)
		addtimer(CALLBACK(M, TYPE_PROC_REF(/mob, playsound_local), strike, 'sound/weather/thunder.ogg', volume, TRUE), round(dist * WEATHER_THUNDER_DELAY))

/// Tame animals caught out in this weather head for the nearest ground it does not reach
/datum/weather/proc/animals_find_shelter()
	for(var/mob/living/simple_animal/A as anything in GLOB.simple_animals[AI_ON])
		if(ishostile(A) || A.client || A.mind || A.stat != CONSCIOUS || A.buckled || A.resting || length(A.buckled_mobs))
			continue
		if(!can_weather_act(A))
			continue
		var/turf/shelter
		var/best = WEATHER_SHELTER_RANGE + 1
		for(var/turf/open/T in view(WEATHER_SHELTER_RANGE, A))
			if(impacted_areas[T.loc])
				continue
			var/dist = get_dist(A, T)
			if(dist < best && !is_blocked_turf(T, TRUE))
				best = dist
				shelter = T
		if(shelter)
			walk_to(A, shelter, 0, max(2, round(A.movement_delay())))
		CHECK_TICK

/datum/weather/proc/update_listeners(list/outside, list/inside)
	return

/// Takes the weather's blur and shading off everyone who has them
/datum/weather/proc/clear_presence()
	for(var/mob/M as anything in blurred_mobs)
		if(QDELETED(M))
			continue
		M.clear_fullscreen("weather_[type]")
	for(var/mob/M as anything in shaded_mobs)
		if(QDELETED(M))
			continue
		M.clear_fullscreen("cloud_shadow_[type]")
	for(var/mob/M as anything in view_reduced_mobs)
		if(QDELETED(M))
			continue
		restore_view(M, view_reduced_mobs[M])
	var/list/overlays_to_clear = turf_overlays
	turf_overlays = list()
	covered_mobs = list()
	cover_messages = list()
	blurred_mobs = list()
	shaded_mobs = list()
	view_reduced_mobs = list()
	gusted_mobs = list()
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(qdel_weather_overlays), overlays_to_clear)

/// Removes a storm's ground overlays a few at a time. Run on its own so a storm ending, or being deleted, never waits on it
/proc/qdel_weather_overlays(list/turf_overlays)
	for(var/turf/T as anything in turf_overlays)
		qdel(turf_overlays[T])
		CHECK_TICK

/**
 * Returns TRUE if the living mob can be affected by the weather
 *
 */
/datum/weather/proc/can_weather_act(mob/living/L)
/* 	var/turf/mob_turf = get_turf(L)
	if(mob_turf && !(mob_turf.z in impacted_z_levels))
		return */
	if(is_immune(L))
		return
	if(!impacted_areas[get_area(L)])
		return
	if(!in_cell(L))
		return
	return TRUE

/// Whether this mob is made immune to the weather by its weather_immunities
/datum/weather/proc/is_immune(mob/living/L)
	if(immunity_type in L.weather_immunities)
		return TRUE
	for(var/extra in extra_immunity_types)
		if(extra in L.weather_immunities)
			return TRUE
	return FALSE

/// How much of its full effect the weather has on this atom, from min_scale at the very edge of the patch to 1 deeper in, so the rim of a storm can be survived and the heart cannot
/datum/weather/proc/get_effect_scale(atom/A, min_scale = 0.25)
	return min_scale + (1 - min_scale) * get_intensity(A)

/**
 * Affects the mob with whatever the weather does
 *
 */
/datum/weather/proc/weather_act(mob/living/L)
	return

/**
 * Affects a turf, ONCE, with whatever the weather does
 *
 */
/datum/weather/proc/weather_act_turf(turf/T)
	return


/**
 * Updates the overlays on impacted areas
 *
 */
/datum/weather/proc/update_areas()
	if(localized) // a patch of sky is drawn on the players' screens, painting the whole area would put it everywhere
		return
	for(var/V in impacted_areas)
		var/area/N = V
		N.layer = overlay_layer
		N.icon = 'icons/effects/weather_effects.dmi'
		N.color = weather_color
		switch(stage)
			if(STARTUP_STAGE)
				N.icon_state = telegraph_overlay
			if(MAIN_STAGE)
				N.icon_state = weather_overlay
				if(obscures_sight)
					N.set_opacity(TRUE)
			if(WIND_DOWN_STAGE)
				N.icon_state = end_overlay
				if(obscures_sight)
					N.set_opacity(FALSE)
			if(END_STAGE)
				N.color = null
				N.icon_state = ""
				N.icon = 'icons/turf/areas.dmi'
				N.layer = AREA_LAYER //Just default back to normal area stuff since I assume setting a var is faster than initial
				if(obscures_sight) // just in case
					N.set_opacity(FALSE)

