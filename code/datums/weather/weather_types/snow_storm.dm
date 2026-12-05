/datum/weather/snow_storm
	name = "snow storm"
	desc = "Harsh snowstorms roam the topside of this arctic planet, burying any area unfortunate enough to be in its path."
	probability = 0

	telegraph_message = span_warning("Drifting particles of snow begin to dust the surrounding area..")
	telegraph_duration = 300
	telegraph_overlay = "light_snow"

	weather_message = "<span class='userdanger'><i>Harsh winds pick up as dense snow begins to fall from the sky! Seek shelter!</i></span>"
	weather_overlay = "snow_storm"
	weather_duration_lower = 600
	weather_duration_upper = 1500

	end_duration = 100
	end_message = span_boldannounce("The snowfall dies down, it should be safe to go outside again.")
	end_overlay = "light_snow"

	tag_weather = WEATHER_SNOW
	area_types = list(/area)
	protect_indoors = TRUE
	target_trait = ZTRAIT_SNOWSTORM

	immunity_type = "snow"

	barometer_predictable = TRUE
	climate_temp_shift = -35
	vehicle_drag = 1.2
	vehicle_wear = 0.4
	soak_rate = 3

