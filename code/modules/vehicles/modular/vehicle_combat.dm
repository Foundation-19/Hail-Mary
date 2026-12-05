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
