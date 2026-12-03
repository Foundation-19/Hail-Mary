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

/// Grinds the engines down for a stretch of running. Returns TRUE if any of them wore enough to change how the vehicle drives.
/obj/vehicle/sealed/modular/proc/wear_down_engines(seconds)
	var/list/weather = get_weather_effects()
	var/changed = FALSE
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		// A battered engine wears faster than a sound one
		var/strain = 2 - engine.get_integrity_ratio()
		changed = engine.add_wear(VEHICLE_ENGINE_WEAR_PER_SECOND * seconds * strain * (1 + weather["wear"])) || changed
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
	var/amount = VEHICLE_WHEEL_WEAR_PER_MOVE * roughness * (1 + weather["wear"])
	var/changed = FALSE
	for(var/datum/vehicle_part/wheel/wheel in parts)
		changed = wheel.add_wear(amount) || changed
	if(changed)
		recalculate_stats()

//Servicing

/// The part that needs a service most, or null when everything is in good order
/obj/vehicle/sealed/modular/proc/get_service_target()
	var/datum/vehicle_part/worst
	for(var/datum/vehicle_part/part in parts)
		if(part.wear > 0 && (!worst || part.wear > worst.wear))
			worst = part
	return worst

/// Services the most worn part with a screwdriver
/obj/vehicle/sealed/modular/proc/service_with(obj/item/screwdriver, mob/user)
	if(is_occupant(user))
		to_chat(user, span_warning("You can't work on [src] from the inside."))
		return
	var/datum/vehicle_part/target = get_service_target()
	if(suspension_wear > 0 && (!target || suspension_wear > target.get_wear_ratio()))
		service_suspension(screwdriver, user)
		return
	if(!target)
		to_chat(user, span_notice("Nothing on [src] is worn enough to need servicing."))
		return
	user.visible_message(span_notice("[user] starts servicing [src]'s [target.name]."), span_notice("You start servicing [src]'s [target.name]."))
	if(!screwdriver.use_tool(src, user, 40, volume = 50) || !(target in parts))
		return
	target.service(VEHICLE_SERVICE_AMOUNT)
	recalculate_stats()
	to_chat(user, span_notice("You tune up [src]'s [target.name], which is now [round(target.get_wear_ratio() * 100)]% worn."))
