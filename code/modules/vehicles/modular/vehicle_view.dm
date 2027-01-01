//The driver's view: wider than a walker's, and pushed ahead of the vehicle the faster it goes, so there is time to steer for
//what is coming up

/// Whether this client has the normal view of the server, not one that something has zoomed or dimmed
/client/proc/has_default_view()
#ifdef F13_HUD_V13
	if(f13_terminal)
		return f13_terminal.is_base_view(view)
#endif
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
		// Whatever has changed the view since, such as a zoom, is in charge of it now
		if(look_view && viewer.view != look_view)
			release_look_view(driver)
		if(!look_view && !zoomed && viewer.has_default_view())
			var/list/size = getviewsize(viewer.view)
			look_view = "[size[1] + 2 * VEHICLE_LOOK_AHEAD_TILES]x[size[2] + 2 * VEHICLE_LOOK_AHEAD_TILES]"
			viewer.change_view(look_view)
			look_view = viewer.view // it may have been cut to the shape of their map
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

//Runechat

/// The crew are seen through a window or an open door, as they are on examine
/obj/vehicle/sealed/modular/runechat_shows_speaker(atom/movable/speaker, mob/viewer)
	return isobserver(viewer) || is_occupant(viewer) || can_see_inside(viewer)

/// A cabin shut all round muffles the crew. An open frame with no doors or windows has nothing to muffle them.
/obj/vehicle/sealed/modular/muffles_speech()
	return has_shell() && ..()

/**
 * A rider's line sits just over the top of the body as it is drawn now, turned however the nose points, and slid toward
 * their seat, so the driver's lines rise from the driver's side and a passenger's from theirs. The message is drawn from
 * the vehicle's own corner, which moves with the sprite as it slides along its tiles, so the offset is taken back off.
 */
/obj/vehicle/sealed/modular/get_runechat_offset(atom/movable/speaker)
	var/angle = peek_nose_angle()
	var/list/middle = get_point_offset(list(0, 0))
	var/across = middle[1]
	var/datum/vehicle_part/seat/seat = ismob(speaker) ? get_seat_of(speaker) : null
	if(seat)
		var/list/at_seat = get_point_offset(get_part_point(seat))
		across += clamp(at_seat[1] - middle[1], -VEHICLE_RUNECHAT_SEAT_SHIFT, VEHICLE_RUNECHAT_SEAT_SHIFT)
	var/list/grid = get_grid_size()
	var/half_width = grid[1] * VEHICLE_RIG_CELL / 2
	var/half_length = get_body_tiles() * VEHICLE_RIG_CELL / 2
	var/top = middle[2] + half_width * abs(sin(angle)) + half_length * abs(cos(angle))
	var/half_tile = world.icon_size / 2
	return list(half_tile + across - pixel_x, half_tile + top - pixel_y - VEHICLE_RUNECHAT_SINK)
