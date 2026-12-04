//The driver's view: wider than a walker's, and pushed ahead of the vehicle the faster it goes, so there is time to steer for
//what is coming up

/// Whether this client has the normal view of the server, not one that something has zoomed or dimmed
/client/proc/has_default_view()
	return view == CONFIG_GET(string/default_view) || (prefs && !prefs.widescreenpref && view == "15x15")

/// Whether this client is looking through the wider view of a vehicle it is driving
/client/proc/has_vehicle_look_view()
	var/obj/vehicle/sealed/modular/car = mob?.loc
	return istype(car) && car.look_view && view == car.look_view

/// How far the driver's view is pushed from the vehicle, in pixels, ahead along the way it is travelling
/obj/vehicle/sealed/modular/proc/get_look_ahead_offset()
	var/reach = get_speed_fraction() * VEHICLE_LOOK_AHEAD_TILES * world.icon_size
	if(gear == VGEAR_REVERSE)
		reach = -reach
	var/angle = peek_nose_angle()
	return list(round(sin(angle) * reach), round(cos(angle) * reach))

/// Gives the driver the wider view and moves it ahead of the vehicle with its speed, and takes both back from a driver who has
/// gone. Called as the vehicle drives, and now and then while somebody is at the wheel.
/obj/vehicle/sealed/modular/proc/update_look_ahead()
	if(look_timer)
		deltimer(look_timer)
		look_timer = null
	var/mob/living/driver = (has_transmission && !QDELETED(src)) ? get_driver() : null
	var/mob/old_driver = look_driver_ref?.resolve()
	if(old_driver && old_driver != driver)
		release_look_view(old_driver)
	look_driver_ref = driver ? WEAKREF(driver) : null
	if(!driver)
		return
	var/client/viewer = driver.client
	if(viewer)
		// Whatever has changed the view since, such as dust in the air or a zoom, is in charge of it now
		if(look_view && viewer.view != look_view)
			release_look_view(driver)
		if(!look_view && !zoomed && viewer.has_default_view())
			var/list/size = getviewsize(viewer.view)
			look_view = "[size[1] + 2 * VEHICLE_LOOK_AHEAD_TILES]x[size[2] + 2 * VEHICLE_LOOK_AHEAD_TILES]"
			viewer.change_view(look_view)
		if(look_view)
			var/list/offset = get_look_ahead_offset()
			if(viewer.pixel_x != offset[1] || viewer.pixel_y != offset[2])
				animate(viewer, pixel_x = offset[1], pixel_y = offset[2], time = VEHICLE_LOOK_REFRESH)
	look_timer = addtimer(CALLBACK(src, PROC_REF(update_look_ahead)), VEHICLE_LOOK_REFRESH, TIMER_STOPPABLE)

/// Puts a driver's view back to normal
/obj/vehicle/sealed/modular/proc/release_look_view(mob/driver)
	var/client/viewer = driver?.client
	if(viewer && look_view)
		if(viewer.view == look_view)
			viewer.change_view(CONFIG_GET(string/default_view))
		animate(viewer, pixel_x = 0, pixel_y = 0, time = VEHICLE_LOOK_REFRESH)
	look_view = null
