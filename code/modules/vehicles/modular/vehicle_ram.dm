// Vehicle against vehicle. A collision is worked out from how fast the two are closing and how heavy each is, the way a
// real one is: each takes a jolt in proportion to the other's share of the mass, so the lighter one is thrown about the most
// while a truck barely feels a buggy. A plow makes the hit harder on whatever is in the way. A glancing blow at speed spins
// the other vehicle round, and a heavy one shoves a light one aside and carries on through.

/obj/vehicle/sealed/modular
	/// When this vehicle can next be in a collision with another
	var/next_collision_time = 0
	/// Set when a collision has already dealt with the impact, so the stop that follows isn't counted as a second crash
	var/collision_handled = FALSE

/// The heading the vehicle is moving along, in degrees clockwise from north
/obj/vehicle/sealed/modular/proc/get_travel_angle()
	return dir2angle(last_travel_dir || dir) || 0

/// How fast this vehicle is closing on another along its own line of travel, in mph. Head on adds the two speeds together,
/// and a vehicle ahead going the same way takes its own speed off.
/obj/vehicle/sealed/modular/proc/get_closing_speed(obj/vehicle/sealed/modular/other)
	var/relative = get_heading_error(other.get_travel_angle(), get_travel_angle())
	return get_speed_mph() - other.get_speed_mph() * cos(relative)

/// How much of a collision with something this heavy this vehicle takes, from 0 to 1: the lighter one feels the most of it
/obj/vehicle/sealed/modular/proc/get_crash_share(other_mass)
	return other_mass / max(total_mass + other_mass, 1)

/// Whether this vehicle hit the other across its path rather than straight on or straight behind it. Only such a blow can spin it round.
/obj/vehicle/sealed/modular/proc/is_glancing_blow(obj/vehicle/sealed/modular/other)
	var/angle = abs(get_heading_error(other.get_nose_angle(), get_travel_angle()))
	return angle >= VEHICLE_PIT_MIN_ANGLE && angle <= VEHICLE_PIT_MAX_ANGLE

/// Whether this vehicle is heavy enough to clip the other one round, given the closing speed
/obj/vehicle/sealed/modular/proc/can_spin_out(obj/vehicle/sealed/modular/other, closing)
	return closing >= VEHICLE_PIT_MPH && other.has_transmission && total_mass >= other.total_mass * VEHICLE_PIT_MASS_RATIO && is_glancing_blow(other)

/// Whether this vehicle is heavy enough to push the other aside and carry on
/obj/vehicle/sealed/modular/proc/can_shove(obj/vehicle/sealed/modular/other, closing)
	return closing >= VEHICLE_SHOVE_MPH && total_mass >= other.total_mass * VEHICLE_SHOVE_MASS_RATIO

/**
 * This vehicle has run into another. Each is jolted by crash_impact at the speed it actually feels, so the seatbelts, the
 * ejections and the damage on the side that took it all follow. Returns TRUE if the collision was dealt with here, FALSE for
 * a vehicle being towed, which is left to the ordinary stop.
 */
/obj/vehicle/sealed/modular/proc/collide_with_vehicle(obj/vehicle/sealed/modular/other)
	if(other == towing || other == towed_by)
		return FALSE
	collision_handled = TRUE
	if(world.time < next_collision_time || world.time < other.next_collision_time)
		return TRUE
	next_collision_time = world.time + VEHICLE_COLLISION_COOLDOWN
	other.next_collision_time = next_collision_time
	var/closing = max(0, get_closing_speed(other))
	var/mine = closing * get_crash_share(other.total_mass)
	var/theirs = closing * other.get_crash_share(total_mass) * get_ram_multiplier()
	var/mob/living/driver = get_driver()
	var/mob/living/other_driver = other.get_driver()
	if(driver && other_driver)
		log_combat(driver, other_driver, "rammed [other] with", src)
	if(closing >= VEHICLE_CRASH_MPH)
		visible_message(span_danger("[src] rams into [other]!"))
	var/side = get_heading_error(other.get_nose_angle(), get_travel_angle()) > 0 ? -1 : 1
	var/spin = can_spin_out(other, closing)
	var/shove = can_shove(other, closing)
	var/direction = last_travel_dir || dir
	// Blades on either vehicle's flank rake the other one, whoever drove into whom
	if(!QDELETED(other))
		rake_with_blades(other, closing)
	if(!QDELETED(other) && !QDELETED(src))
		other.rake_with_blades(src, closing)
	if(QDELETED(other) || QDELETED(src))
		collision_handled = TRUE
		return TRUE
	other.crash_impact(theirs, get_dir(other, src))
	if(!QDELETED(other))
		if(other.get_speed_fraction() > 0)
			other.speed_frac = max(other.get_min_speed_frac(), other.speed_frac * VEHICLE_COLLISION_SCRUB)
		if(spin)
			other.spin_out(side, "[src] clips [other] and sends it spinning!")
		if(shove && other.shove_aside(direction))
			plowed = TRUE
			speed_frac = max(get_min_speed_frac(), speed_frac * VEHICLE_SHOVE_DRAG)
	collision_handled = !plowed
	if(!QDELETED(src))
		crash_impact(mine, get_dir(src, other))
	return TRUE

/// Pushed one tile along by something heavier, keeping the way it is facing. Returns TRUE if it moved.
/obj/vehicle/sealed/modular/proc/shove_aside(direction)
	var/facing = dir
	var/turf/start = loc
	step(src, direction)
	setDir(facing)
	return loc != start
