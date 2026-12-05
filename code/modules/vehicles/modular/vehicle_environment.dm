//Weather, terrain and wear: what the ground and the sky do to a vehicle's parts and speed

/// Adds up what a set of weathers does to something standing under them. Returns list("drag", "wear", "names").
/proc/calculate_vehicle_weather(list/weathers, atom/under)
	var/drag = 0
	var/wear = 0
	var/list/names = list()
	for(var/datum/weather/storm as anything in weathers)
		if(!storm.vehicle_drag && !storm.vehicle_wear)
			continue
		var/intensity = storm.get_intensity(under)
		drag += storm.vehicle_drag * intensity
		wear += storm.vehicle_wear * intensity
		names |= storm.name
	return list("drag" = drag, "wear" = wear, "names" = names)

/// What the weather over the vehicle is doing to it, remembered for a moment so moving and running don't keep asking
/obj/vehicle/sealed/modular/proc/get_weather_effects()
	if(weather_effects && world.time < weather_effects_time)
		return weather_effects
	weather_effects = calculate_vehicle_weather(isturf(loc) ? get_active_weathers(src) : list(), src)
	weather_effects_time = world.time + VEHICLE_WEATHER_CACHE_TIME
	return weather_effects

/// Grinds the engines down for a stretch of running and works their oil and coolant. Returns TRUE if any of them wore enough to change how the vehicle drives.
/obj/vehicle/sealed/modular/proc/wear_down_engines(seconds)
	var/list/weather = get_weather_effects()
	var/changed = FALSE
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		// A battered engine wears faster than a sound one, and old or missing oil grinds it down faster still
		var/strain = 2 - engine.get_integrity_ratio()
		changed = engine.add_wear(VEHICLE_ENGINE_WEAR_PER_SECOND * seconds * strain * (1 + weather["wear"]) * engine.get_oil_wear_mult()) || changed
		var/was_dry = engine.dry_running > 0
		if(engine.run_fluids(seconds))
			seize_engine(engine, "The [engine.name] runs dry, screams and seizes solid!")
			changed = TRUE
		else if(engine.wears_down && engine.wear >= VEHICLE_WEAR_MAX)
			seize_engine(engine, "The [engine.name] knocks itself to pieces and seizes solid!")
			changed = TRUE
		else if(!was_dry && engine.dry_running > 0)
			tell_occupants(span_userdanger("The oil light flares and the [engine.name] starts knocking. It is out of oil: switch it off!"))
	return changed

/// Grinds the wheels down for one tile of travel. Rough ground and bad weather wear them faster.
/obj/vehicle/sealed/modular/proc/wear_down_wheels(turf/ground)
	if(can_land && !landed)
		return
	var/list/weather = get_weather_effects()
	var/roughness = 1
	if(istype(ground, /turf/open))
		var/turf/open/open_ground = ground
		roughness += max(0, open_ground.slowdown)
	var/amount = VEHICLE_WHEEL_WEAR_PER_MOVE * roughness * (1 + weather["wear"]) * get_load_strain()
	var/changed = FALSE
	for(var/datum/vehicle_part/wheel/wheel in parts)
		changed = wheel.add_wear(amount) || changed
	if(changed)
		recalculate_stats()

/// Tells the driver when a part has worn past a notice level for the first time since it was last serviced
/obj/vehicle/sealed/modular/proc/check_wear_notices()
	var/list/told = list()
	for(var/datum/vehicle_part/part in parts)
		var/level = part.get_wear_notice_level()
		if(level == part.wear_notice)
			continue
		var/gone_up = level > part.wear_notice
		part.wear_notice = level
		if(!gone_up)
			continue
		var/notice = part.get_wear_notice(level)
		if(notice && !told[notice])
			told[notice] = TRUE
			tell_driver(span_warning(notice))
