//Aim. Every point here is in pixels from the bottom left corner of the map, as list(x, y).

/// The middle of a turf, in pixels from the corner of the map
/proc/get_turf_pixel_point(turf/tile)
	return list(tile.x * world.icon_size - world.icon_size / 2, tile.y * world.icon_size - world.icon_size / 2)

/// Where a part sits on the map: its place on the part grid, laid along the body behind the front tile and turned to the nose
/obj/vehicle/sealed/modular/proc/get_part_map_point(datum/vehicle_part/part)
	var/list/front = get_turf_pixel_point(get_turf(src))
	var/list/point = get_part_point(part)
	var/back = (get_body_tiles() - 1) * VEHICLE_RIG_CELL / 2
	var/list/turned = rotate_rig_point(list(point[1], point[2] - back), get_nose_angle())
	return list(front[1] + turned[1], front[2] + turned[2])

/**
 * Where the shots of a gun leave from, as list(turf, pixel_x, pixel_y, map_x, map_y): the tile of the body nearest the
 * mount and how far off its middle the mount is, then the same point on the map. A gun on a tile wedged into a wall fires
 * from the front tile instead.
 */
/obj/vehicle/sealed/modular/proc/get_muzzle(datum/vehicle_part/part)
	var/turf/front = get_turf(src)
	var/list/mount = get_part_map_point(part)
	var/turf/best = front
	var/best_distance = INFINITY
	for(var/turf/tile as anything in get_body_turfs(front, get_nose_angle()))
		var/list/tile_middle = get_turf_pixel_point(tile)
		var/distance = (tile_middle[1] - mount[1]) ** 2 + (tile_middle[2] - mount[2]) ** 2
		if(distance < best_distance)
			best = tile
			best_distance = distance
	if(best.density)
		best = front
	var/list/middle = get_turf_pixel_point(best)
	var/edge = world.icon_size / 2 - 1
	var/offset_x = round(clamp(mount[1] - middle[1], -edge, edge))
	var/offset_y = round(clamp(mount[2] - middle[2], -edge, edge))
	return list(best, offset_x, offset_y, middle[1] + offset_x, middle[2] + offset_y)

/// The point on the map under the mouse when the user clicked, or null if the click doesn't say. The view is centred on
/// the tile of whatever the user's eye is on, slid by the client's own pixel offset.
/obj/vehicle/sealed/modular/proc/get_click_point(mob/user, params)
	if(!params || !user?.client)
		return null
	var/list/mouse = params2list(params)
	if(!mouse["screen-loc"])
		return null
	var/list/screen_xy = splittext(mouse["screen-loc"], ",")
	if(length(screen_xy) < 2)
		return null
	var/list/screen_x = splittext(screen_xy[1], ":")
	var/list/screen_y = splittext(screen_xy[2], ":")
	if(length(screen_x) < 2 || length(screen_y) < 2)
		return null
	var/x = text2num(screen_x[length(screen_x) - 1]) * world.icon_size + text2num(screen_x[length(screen_x)]) - world.icon_size
	var/y = text2num(screen_y[length(screen_y) - 1]) * world.icon_size + text2num(screen_y[length(screen_y)]) - world.icon_size
	var/list/view_size = getviewsize(user.client.view)
	var/turf/eye = get_turf(user.client.eye) || get_turf(user)
	if(!eye)
		return null
	var/list/middle = get_turf_pixel_point(eye)
	return list(middle[1] + x - round(view_size[1] * world.icon_size / 2) + user.client.pixel_x, middle[2] + y - round(view_size[2] * world.icon_size / 2) + user.client.pixel_y)

/// The bearing, in degrees clockwise from north, from a point on the map to what was aimed at: the very spot clicked when
/// the click says where that was, or else the middle of the target's tile
/obj/vehicle/sealed/modular/proc/get_aim_bearing(list/from_point, mob/user, atom/target, params)
	var/list/aim_point = get_click_point(user, params)
	if(!aim_point)
		var/turf/target_turf = get_turf(target)
		if(!target_turf)
			return null
		aim_point = get_turf_pixel_point(target_turf)
	var/dx = aim_point[1] - from_point[1]
	var/dy = aim_point[2] - from_point[2]
	if(!dx && !dy)
		return null
	return SIMPLIFY_DEGREES(arctan(dy, dx))

/// Degrees either way the vehicle's motion throws its guns' aim off: more the faster it goes and more again over rough
/// ground, as the bumps come quicker and harder, and a lot while it slides sideways
/obj/vehicle/sealed/modular/proc/get_motion_spread()
	. = 0
	var/mph = get_speed_mph()
	if(mph > 0)
		. += VEHICLE_GUN_MOVING_SPREAD * min(1, mph / VEHICLE_GUN_SPREAD_MPH) * (1 + get_ground_slowdown() * VEHICLE_GUN_ROUGH_SPREAD)
	if(drift_dir || world.time < spin_until)
		. += VEHICLE_GUN_SLIDE_SPREAD

/// The seat a mob is sitting in, or null
/obj/vehicle/sealed/modular/proc/get_seat_of(mob/M)
	RETURN_TYPE(/datum/vehicle_part/seat)
	for(var/datum/vehicle_part/seat/seat in parts)
		if(seat.get_occupant() == M)
			return seat

/// A vehicle with doors or windows has a shell that can shield the crew. One with neither is just open frame and seats.
/obj/vehicle/sealed/modular/proc/has_shell()
	return length(get_doors()) || length(get_windows())

/// Whether a seat can be shot at, or shoot out: a door or window on its cell is open or smashed.
/// On a vehicle with a shell, a seat boxed in by solid panels is not exposed at all.
/obj/vehicle/sealed/modular/proc/is_seat_exposed(datum/vehicle_part/seat/seat)
	if(seat.open_air)
		return TRUE
	if(!has_shell())
		return !enclosed
	for(var/datum/vehicle_part/door/door in get_parts_at(seat.x_offset, seat.y_offset))
		if(door.is_open())
			return TRUE
	for(var/datum/vehicle_part/window/window in get_parts_at(seat.x_offset, seat.y_offset))
		if(window.is_open())
			return TRUE
	return FALSE

/// -1 for the left-most column of the vehicle, 1 for the right-most, 0 for any seat in between or on a single-wide vehicle
/obj/vehicle/sealed/modular/proc/get_seat_side(datum/vehicle_part/seat/seat)
	var/min_x = seat.x_offset
	var/max_x = seat.x_offset
	for(var/datum/vehicle_part/part in parts)
		min_x = min(min_x, part.x_offset)
		max_x = max(max_x, part.x_offset)
	if(min_x == max_x)
		return 0
	if(seat.x_offset == min_x)
		return -1
	if(seat.x_offset == max_x)
		return 1
	return 0

/// Which side of the vehicle a world direction falls on: -1 left, 1 right, 0 dead ahead or behind
/obj/vehicle/sealed/modular/proc/get_relative_side(world_dir)
	var/local_dir = turn(world_dir, dir2angle(dir))
	if(local_dir & EAST)
		return 1
	if(local_dir & WEST)
		return -1
	return 0

/**
 * Why somebody inside can't fire this weapon at that target, or null if they can.
 * A driver needs both hands on the wheel for anything big while the vehicle is moving, and
 * a passenger can only shoot out of a door or window that is open, and only to their own side.
 */
/obj/vehicle/sealed/modular/proc/get_fire_blocker(mob/user, atom/target, obj/item/gun/weapon)
	var/datum/vehicle_part/seat/seat = get_seat_of(user)
	if(!seat)
		return null
	if(seat.is_driver_seat() && weapon && weapon.weapon_weight >= GUN_TWO_HAND_ONLY && world.time <= last_drive_time + last_drive_delay + VEHICLE_DRIVER_AIM_GRACE)
		return "You can't keep [weapon] up and steer with it at the same time."
	if(!has_shell())
		return null
	if(!is_seat_exposed(seat))
		return "You can't shoot out of [src] with the windows up and the doors shut."
	var/target_dir = get_dir(src, target)
	if(!target_dir)
		return null
	var/seat_side = get_seat_side(seat)
	var/target_side = get_relative_side(target_dir)
	if(seat_side && target_side && seat_side != target_side)
		return "You can't shoot out of the other side of [src] from here."
	return null

/// The occupant a bullet reaches instead of the vehicle itself, or null if it hits the bodywork
/obj/vehicle/sealed/modular/get_bullet_occupant(obj/item/projectile/Proj)
	if(Proj.force_hit || (Proj.def_zone != BODY_ZONE_HEAD && Proj.def_zone != BODY_ZONE_CHEST))
		return null
	var/attack_side = get_relative_side(angle2dir(Proj.Angle + 180))
	var/list/exposed = list()
	for(var/mob/living/rider in occupants)
		var/datum/vehicle_part/seat/seat = get_seat_of(rider)
		if(!seat || !is_seat_exposed(seat))
			continue
		var/seat_side = get_seat_side(seat)
		if(seat_side && attack_side && seat_side != attack_side)
			continue
		exposed += rider
	if(!length(exposed) || !prob(VEHICLE_EXPOSED_HIT_CHANCE * (1 - get_side_cover(angle2dir(Proj.Angle + 180)))))
		return null
	return pick(exposed)
