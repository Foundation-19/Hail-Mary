/**
 * Gearbox, pedal, brakes, revs and cruise control for modular vehicles.
 *
 * The lever moves through Park, Reverse, Neutral and Drive. A vehicle can't be driven in Park or Neutral,
 * and an idling engine keeps running either way.
 *
 * Holding a move key presses the accelerator. The pedal goes down a little further with each second the key is held, and
 * the engine's revs lag behind it like a flywheel. How hard the vehicle pulls follows the pedal, the gear and the grip,
 * and each tile's speed comes from the one before it by v^2 = u^2 + 2as, so a vehicle takes its time getting up to speed:
 * about 11 seconds from 0 to 60 mph for a pickup, under 6 for a highwayman. A tile a second is 10 mph. Let go and the
 * vehicle keeps rolling on its own momentum: rolling resistance, the air and, in gear, the engine drag it down, in Neutral
 * it coasts, and the brake key stops it quicker. An automatic box in Drive or Reverse with nobody on the pedal or the
 * brake idles along at a few mph, as a torque converter does. Cruise control holds a speed with no key held.
 *
 * Steering works like a car's, and the keys are the driver's own whichever way the sprite faces. Up is the accelerator
 * and down the brake (the other way about in Reverse), and left and right only turn the wheel. A held key winds the
 * wheel a
 * little more with each tile and the nose swings by the wheel's angle every tile, so the vehicle drives a smooth arc
 * rather than snapping between directions; let go of left or right and the wheel straightens itself. The wheel is
 * worth less at speed and in the mud, and the vehicle can't turn on the spot. Tiles are laid along the exact heading,
 * so a nose between two directions alternates between them, and the sprite leans the rest of the way. The brake key
 * stops the vehicle rather than reversing it, so back up by shifting into Reverse, where the tail swings the way the
 * key points.
 *
 * Automatic boxes pick their own gear. Manual boxes leave it to the driver, can stall if they pull away in a tall gear,
 * and are punished for dropping into a gear far too low for the speed.
 *
 * Draft animals and aircraft have no gearbox: set has_transmission to FALSE and none of this applies.
 */
/obj/vehicle/sealed/modular
	/// Whether the vehicle has a gearbox at all
	var/has_transmission = TRUE
	var/gear = VGEAR_PARK
	/// Manual boxes leave the choice of gear to the driver
	var/manual_mode = FALSE
	var/manual_gear = 1
	/// Share of the top speed each forward gear can reach, lowest gear first
	var/list/gear_caps = list(0.25, 0.5, 0.75, 1)
	/// How hard each forward gear pulls, lowest first: short gears accelerate and drag the vehicle down harder, tall ones are lazy
	var/list/gear_pull = list(1.6, 1.25, 1, 0.8)
	/// How far down the accelerator is, from 0 to 1
	var/pedal = 0
	var/brake_until = 0
	/// The speed share cruise control is holding, or 0 when it is off
	var/cruise_speed = 0
	/// The speed cruise control was last holding, for resuming
	var/cruise_resume = 0
	/// Share of its top speed the vehicle was last doing
	var/speed_frac = 0
	var/last_drive_time = 0
	var/last_drive_delay = 0
	/// The direction of the last step, which a rolling vehicle carries on in
	var/last_travel_dir
	/// Where the steering wheel is, from -VEHICLE_WHEEL_LOCK (full left) to VEHICLE_WHEEL_LOCK (full right)
	var/steer_wheel = 0
	/// Which way the driver last turned the wheel with no pedal down (-1, 0 or 1), and until when they count as still holding it
	var/steer_hold = 0
	var/steer_hold_until = 0
	/// When the wheel next turns a notch for a driver winding it while standing still
	var/wheel_time = 0
	/// Exactly where the nose points, in degrees clockwise from north. The vehicle's dir is this rounded to the nearest of the eight directions
	var/nose_angle
	/// How far the path actually driven has fallen behind the path the nose asked for, in tiles
	var/steer_err_x = 0
	var/steer_err_y = 0
	/// How readily this vehicle turns: long, heavy ones swing their noses round more slowly
	var/steer_agility = 1
	/// How quickly this vehicle gets going compared with a car of its power: heavy trucks pull away slower, 1 is the norm
	var/accel_scale = 1
	/// The pull of the engine with the pedal on the floor, in shares of the top speed gained per second. Worked out from the top speed in recalculate_stats()
	var/accel_rate = 0
	/// Everyone shoving the vehicle along in Neutral, and when each last put a shoulder to it
	var/list/pushers
	var/rev_until = 0
	/// Engine revs, which chase whatever the pedal and wheels ask for rather than jumping to it
	var/rpm = 0
	var/rpm_time = 0
	var/coast_timer
	/// Set while the rolling loop is making the step, so the move isn't treated as the driver's
	var/inertia_step = FALSE
	var/next_engine_noise = 0
	var/next_reverse_beep = 0

/// The share of its top speed the vehicle is doing right now. A vehicle that nothing is moving any more counts as stopped.
/obj/vehicle/sealed/modular/proc/get_speed_fraction()
	if(!has_transmission)
		return 0
	if(!coast_timer && world.time > last_drive_time + last_drive_delay + VEHICLE_COAST_TIME)
		return 0
	return speed_frac

/// The top speed in miles per hour. A tile a second is 10 mph, so a vehicle's top speed delay in deciseconds is 100 / its top speed.
/obj/vehicle/sealed/modular/proc/get_top_mph()
	return movedelay > 0 ? VEHICLE_MPH_PER_TILE_SPEED * 10 / movedelay : 0

/// The speed the vehicle is doing right now in miles per hour
/obj/vehicle/sealed/modular/proc/get_speed_mph()
	return get_speed_fraction() * get_top_mph()

/// The slowest share of its top speed a moving vehicle goes at. A tile that takes longer than a couple of seconds leaves the driver with no say in it.
/obj/vehicle/sealed/modular/proc/get_min_speed_frac()
	return movedelay > 0 ? min(1, VEHICLE_MIN_TILE_SPEED * movedelay / 10) : 1

/// Share of its top speed the reverse gear manages: a walking pace however fast the vehicle is
/obj/vehicle/sealed/modular/proc/get_reverse_cap()
	return max(get_min_speed_frac(), min(VEHICLE_REVERSE_SPEED_CAP, VEHICLE_REVERSE_MPH / max(get_top_mph(), 1)))

/**
 * Works out accel_rate from the vehicle's top speed so that it takes a known time to get up to 60 mph.
 *
 * Flat out, the engine's pull dies away as the speed nears the top, a * (1 - f^2) for a speed of f of the top, and the
 * gears multiply it by 1.6 down to 0.8 on the way up. Integrating 1 / a from a standstill gives the time to reach f
 * as about (0.55 + 0.5f) * atanh(f) / accel_rate, so accel_rate is that over the time wanted. The time is
 * VEHICLE_ZERO_SIXTY_FACTOR times the top speed delay, which is 11 seconds for a pickup and under 6 for a highwayman,
 * and accel_scale stretches it for heavy trucks. A vehicle that can't reach 60 mph is timed to 90% of its top speed.
 */
/obj/vehicle/sealed/modular/proc/calculate_accel()
	if(movedelay <= 0 || movedelay >= VEHICLE_MAX_MOVEDELAY)
		return 0
	var/reach = min(VEHICLE_ZERO_SIXTY_MAX_REACH, VEHICLE_ZERO_SIXTY_MPH / get_top_mph())
	var/ramp = (0.55 + 0.5 * reach) * 0.5 * log((1 + reach) / (1 - reach))
	return ramp * accel_scale / (VEHICLE_ZERO_SIXTY_FACTOR * movedelay)

/// How far down the pedal goes with the next tile of driving. It opens with time, not distance: a driver who keeps asking for power puts the pedal down a little more each second.
/obj/vehicle/sealed/modular/proc/get_pedal_after_step()
	if(pedal < VEHICLE_PEDAL_START)
		return VEHICLE_PEDAL_START
	var/seconds = clamp((world.time - last_drive_time) * 0.1, 0, VEHICLE_PEDAL_MAX_DT)
	return min(1, pedal + VEHICLE_PEDAL_RISE * seconds)

/// Share of its top speed the gear lets a vehicle reach going forward
/obj/vehicle/sealed/modular/proc/get_forward_cap()
	return manual_mode ? gear_caps[manual_gear] : 1

/// Whether an automatic box in gear would idle along by itself: with the engine running, nobody on the brake and a driver aboard
/obj/vehicle/sealed/modular/proc/can_creep()
	if(!has_transmission || !engine_on || manual_mode || (gear != VGEAR_DRIVE && gear != VGEAR_REVERSE))
		return FALSE
	if(world.time < brake_until || !isturf(loc) || zoomed || towed_by || get_drive_blocker())
		return FALSE
	var/mob/living/driver = get_driver()
	return driver && !driver.incapacitated()

/// An automatic box in gear that is standing still starts to idle along once nothing is holding it
/obj/vehicle/sealed/modular/proc/start_creep()
	if(QDELETED(src) || coast_timer || get_speed_fraction() > 0 || !can_creep())
		return
	last_travel_dir = gear == VGEAR_REVERSE ? turn(dir, 180) : dir
	schedule_coast(1)

/// The speed share a vehicle idles along at with the pedal up, or 0 if it doesn't
/obj/vehicle/sealed/modular/proc/get_creep_target()
	if(!can_creep())
		return 0
	var/cap = gear == VGEAR_REVERSE ? get_reverse_cap() : 1
	return min(cap, max(VEHICLE_CREEP_MPH / max(get_top_mph(), 1), get_min_speed_frac()))

/// The speed share the pedal, cruise control and gear are asking for
/obj/vehicle/sealed/modular/proc/get_speed_target(pedal_down = TRUE)
	switch(gear)
		if(VGEAR_REVERSE)
			if(!pedal_down)
				return get_creep_target()
			return max(get_pedal_after_step() * get_reverse_cap(), get_min_speed_frac())
		if(VGEAR_DRIVE)
			var/cap = get_forward_cap()
			if(cruise_speed)
				return min(cruise_speed, cap)
			if(!pedal_down)
				return get_creep_target()
			return min(cap, max(get_pedal_after_step() * cap, get_min_speed_frac()))
	return 0

/// How hard the gear pulls: low gears pull hard and drag the vehicle down hard
/obj/vehicle/sealed/modular/proc/get_gear_pull()
	switch(gear)
		if(VGEAR_REVERSE)
			return 1.2
		if(VGEAR_DRIVE)
			return gear_pull[get_gear_number()]
	return 1

/// How much of its full pull the engine has at these revs: weak near idle, strongest through the middle, tailing off toward the redline
/obj/vehicle/sealed/modular/proc/get_torque_factor()
	var/revs = get_rpm()
	if(revs < 1500)
		return 0.6 + 0.4 * max(0, revs - VEHICLE_IDLE_RPM) / (1500 - VEHICLE_IDLE_RPM)
	if(revs > 4500)
		return 1 - 0.3 * (revs - 4500) / (VEHICLE_REDLINE_RPM - 4500)
	return 1

/// How hard, in m/s^2, the vehicle slows when nothing is driving it: rolling resistance, the air, the engine in gear and the brakes
/obj/vehicle/sealed/modular/proc/get_decel()
	var/speed = get_speed_fraction()
	var/loss = VEHICLE_ROLL_DRAG * clamp(300 / max(total_mass, 1), 0.5, 1.5) + VEHICLE_AERO_DRAG * speed * speed
	if(engine_on && (gear == VGEAR_DRIVE || gear == VGEAR_REVERSE))
		loss += VEHICLE_ENGINE_BRAKE * get_gear_pull()
	var/braking = world.time < brake_until
	if(braking || !driver_amount())
		var/turf/ground = get_turf(src)
		loss += VEHICLE_BRAKE_DECEL * (braking ? 1 : 0.5) / (ground ? get_terrain_drag(ground) : 1)
	return loss

/**
 * The speed share the next tile is driven at: a build up while the pedal asks for more, and a slow down when it asks for less.
 *
 * A tile is a known distance, so the speed at its end follows from the one at its start as v^2 = u^2 + 2as. The pull
 * comes from the pedal, the gear, the revs and the grip, and fades as the speed reaches the one the pedal is asking for.
 * Leaving a standstill, a light pedal pulls away gently: a tap on the pedal of a pickup is about 8 mph for the first tile.
 */
/obj/vehicle/sealed/modular/proc/get_next_speed_frac(pedal_down = TRUE)
	var/target = get_speed_target(pedal_down)
	var/current = get_speed_fraction()
	if(target > current)
		var/throttle = pedal_down ? get_pedal_after_step() : (cruise_speed ? 0.6 : VEHICLE_CREEP_THROTTLE)
		var/ratio = current / (target * VEHICLE_LIMITER_MARGIN)
		var/pull = accel_rate * get_gear_pull() * get_torque_factor() * throttle * (0.25 + 0.75 * get_drive_traction()) * max(0, 1 - ratio * ratio)
		var/new_speed = max(sqrt(current * current + 0.2 * movedelay * pull), get_min_speed_frac())
		if(new_speed >= target * 0.985)
			return target
		return new_speed
	var/squared = current * current - get_decel() * movedelay * movedelay / (50 * VEHICLE_METERS_PER_TILE)
	return max(target, sqrt(max(0, squared)))

/// The gear an automatic box would be in at this speed
/obj/vehicle/sealed/modular/proc/get_auto_gear()
	var/speed = get_speed_fraction()
	for(var/index in 1 to length(gear_caps))
		if(gear_caps[index] * VEHICLE_AUTO_SHIFT_POINT >= speed)
			return index
	return length(gear_caps)

/// The gear number a driving vehicle is in, or 0 for anything else
/obj/vehicle/sealed/modular/proc/get_gear_number()
	if(gear != VGEAR_DRIVE)
		return 0
	return manual_mode ? manual_gear : get_auto_gear()

/// Top speed share of the gear the vehicle is in
/obj/vehicle/sealed/modular/proc/get_gear_cap()
	if(gear == VGEAR_REVERSE)
		return get_reverse_cap()
	var/number = get_gear_number()
	return number ? gear_caps[number] : 1

/obj/vehicle/sealed/modular/proc/get_gear_name()
	switch(gear)
		if(VGEAR_PARK)
			return "Park"
		if(VGEAR_REVERSE)
			return "Reverse"
		if(VGEAR_NEUTRAL)
			return "Neutral"
	return manual_mode ? "gear [manual_gear]" : "Drive"

/// The letter or number on the gear indicator
/obj/vehicle/sealed/modular/proc/get_gear_label()
	switch(gear)
		if(VGEAR_PARK)
			return "P"
		if(VGEAR_REVERSE)
			return "R"
		if(VGEAR_NEUTRAL)
			return "N"
	return manual_mode ? "[manual_gear]" : "D[get_auto_gear()]"

/// The revs the engine is being pulled toward: the wheels turn it in gear, the pedal opens it up, and a rev holds it high
/obj/vehicle/sealed/modular/proc/get_target_rpm()
	var/target = VEHICLE_IDLE_RPM
	var/speed = get_speed_fraction()
	if(has_transmission && speed > 0 && (gear == VGEAR_DRIVE || gear == VGEAR_REVERSE))
		var/load = speed / get_gear_cap()
		if(gear == VGEAR_DRIVE && get_gear_number() == length(gear_caps))
			load /= VEHICLE_TOP_GEAR_RPM_RELIEF
		target += (VEHICLE_REDLINE_RPM * 0.92 - VEHICLE_IDLE_RPM) * load
	target = max(target, VEHICLE_IDLE_RPM + (VEHICLE_REDLINE_RPM * 0.55 - VEHICLE_IDLE_RPM) * pedal)
	if(world.time < rev_until)
		target = max(target, VEHICLE_REDLINE_RPM * 0.75)
	return clamp(target, VEHICLE_IDLE_RPM, VEHICLE_REDLINE_RPM)

/// Lets the revs catch up with the time that has passed. They climb fast and drop slower, like a flywheel.
/obj/vehicle/sealed/modular/proc/settle_rpm()
	var/seconds = rpm_time ? clamp((world.time - rpm_time) * 0.1, 0, 2) : 2
	rpm_time = world.time
	var/target = get_target_rpm()
	if(rpm < target)
		rpm = min(target, rpm + VEHICLE_RPM_RISE * seconds)
	else
		rpm = max(target, rpm - VEHICLE_RPM_FALL * seconds)

/// Engine revs per minute: nothing when off, idling in Park or Neutral, climbing with the pedal and with speed through each gear
/obj/vehicle/sealed/modular/proc/get_rpm()
	if(!engine_on)
		return 0
	settle_rpm()
	return clamp(round(rpm), VEHICLE_IDLE_RPM, VEHICLE_REDLINE_RPM)

/// With nobody at the wheel the lever drops into Park, or into Neutral to roll to a stop if the vehicle is going too fast for that. The engine is left idling.
/obj/vehicle/sealed/modular/proc/park_unattended()
	cancel_cruise()
	pedal = 0
	if(!has_transmission)
		speed_frac = 0
		return
	if(get_speed_mph() > VEHICLE_SHIFT_MPH)
		gear = VGEAR_NEUTRAL
		return
	gear = VGEAR_PARK
	come_to_rest()

/// Why the engine can't be switched off from where this mob is, or null if it can
/obj/vehicle/sealed/modular/proc/get_engine_stop_blocker(mob/user)
	if(is_driver(user))
		return null
	if(is_occupant(user))
		return "Only the driver can switch the engine off."
	if(get_dist(user, src) > 1)
		return "You are too far away."
	if(key_type && !is_key(inserted_key))
		return "Without the key in, there is no way to switch it off."

//Shifting

/// Whoever is at the wheel, or null
/obj/vehicle/sealed/modular/proc/get_driver()
	RETURN_TYPE(/mob/living)
	for(var/mob/living/rider in occupants)
		if(occupants[rider] & VEHICLE_CONTROL_DRIVE)
			return rider

/// Why the lever can't go to that gear right now, or null if it can
/obj/vehicle/sealed/modular/proc/get_shift_blocker(new_gear)
	if(!has_transmission)
		return "[src] has no gearbox."
	if(new_gear == VGEAR_REVERSE && towing)
		return "You can't back up with [towing] in tow."
	if(get_speed_mph() <= VEHICLE_SHIFT_MPH)
		return null
	if(new_gear == VGEAR_PARK)
		return "You can't put it in Park while it is still rolling!"
	if(new_gear == VGEAR_REVERSE || (new_gear == VGEAR_DRIVE && (gear == VGEAR_REVERSE || is_rolling_backwards())))
		return "The gearbox grinds. Slow down before changing direction!"

/// Whether the vehicle is rolling tail first
/obj/vehicle/sealed/modular/proc/is_rolling_backwards()
	return last_travel_dir && abs(get_steer_angle(last_travel_dir, dir)) > 90

/// Puts the lever in a gear. Returns TRUE if it went in.
/obj/vehicle/sealed/modular/proc/set_gear(new_gear, mob/user, silent = FALSE)
	if(!has_transmission || new_gear == gear)
		return FALSE
	var/error = get_shift_blocker(new_gear)
	if(error)
		if(user)
			to_chat(user, span_warning(error))
		playsound(src, 'sound/effects/bang.ogg', 25, TRUE)
		return FALSE
	cancel_cruise(user)
	centre_wheel()
	gear = new_gear
	if(new_gear == VGEAR_DRIVE)
		manual_gear = get_auto_gear()
	if(new_gear == VGEAR_DRIVE || new_gear == VGEAR_REVERSE)
		addtimer(CALLBACK(src, PROC_REF(start_creep)), VEHICLE_CREEP_DELAY, TIMER_UNIQUE | TIMER_OVERRIDE)
	if(!silent)
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
		if(user)
			to_chat(user, span_notice("You shift into [get_gear_name()]."))
	return TRUE

/// Picks a forward gear on a manual box. Returns TRUE if it went in.
/obj/vehicle/sealed/modular/proc/set_manual_gear(number, mob/user)
	if(!has_transmission || !manual_mode)
		return FALSE
	number = clamp(round(number), 1, length(gear_caps))
	if(gear == VGEAR_DRIVE && number == manual_gear)
		return FALSE
	var/speed = get_speed_fraction()
	if(!set_gear(VGEAR_DRIVE, user, TRUE) && gear != VGEAR_DRIVE)
		return FALSE
	cancel_cruise(user)
	var/over_revved = speed > gear_caps[number] * VEHICLE_OVERREV_SPEED_RATIO
	manual_gear = number
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	if(user)
		to_chat(user, span_notice("You shift into [get_gear_name()]."))
	if(over_revved)
		over_rev(user)
	return TRUE

/// Dropping into a gear far too low for the speed makes the engine scream and wear
/obj/vehicle/sealed/modular/proc/over_rev(mob/user)
	rev_until = world.time + VEHICLE_REV_TIME
	var/restat = FALSE
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		restat = engine.add_wear(VEHICLE_OVERREV_WEAR) || restat
	if(restat)
		recalculate_stats()
	engine_noise(TRUE)
	if(user)
		to_chat(user, span_warning("The engine screams as the gear bites too hard!"))

/// Moves the lever one place along: Park, Reverse, Neutral, Drive, then up through the gears on a manual box. Pass -1 to go back.
/obj/vehicle/sealed/modular/proc/shift_lever(mob/user, step)
	if(!has_transmission)
		return FALSE
	if(manual_mode && gear == VGEAR_DRIVE)
		var/wanted = manual_gear + step
		if(wanted < 1)
			return set_gear(VGEAR_NEUTRAL, user)
		if(wanted > length(gear_caps))
			to_chat(user, span_notice("It is already in top gear."))
			return FALSE
		return set_manual_gear(wanted, user)
	var/list/order = list(VGEAR_PARK, VGEAR_REVERSE, VGEAR_NEUTRAL, VGEAR_DRIVE)
	var/index = order.Find(gear) + step
	if(index < 1 || index > length(order))
		to_chat(user, span_notice("The lever can't go any further."))
		return FALSE
	return set_gear(order[index], user)

/// Swaps between an automatic and a manual box. Returns TRUE if the box is now manual.
/obj/vehicle/sealed/modular/proc/toggle_manual(mob/user)
	if(!has_transmission)
		return FALSE
	manual_mode = !manual_mode
	cancel_cruise(user)
	if(manual_mode && gear == VGEAR_DRIVE)
		manual_gear = get_auto_gear()
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	if(user)
		to_chat(user, span_notice("The gearbox is now [manual_mode ? "manual. Pull away in a low gear or it will stall" : "automatic"]."))
	return manual_mode

//Brakes, cruise control and rolling

/// The driver stands on the brake: the pedal comes up and cruise control lets go
/obj/vehicle/sealed/modular/proc/brake_input(mob/user)
	pedal = 0
	brake_until = world.time + VEHICLE_BRAKE_HOLD
	// Let off the brake and an automatic box in gear starts to idle along again
	addtimer(CALLBACK(src, PROC_REF(start_creep)), VEHICLE_BRAKE_HOLD + VEHICLE_CREEP_DELAY, TIMER_UNIQUE | TIMER_OVERRIDE)
	cancel_cruise(user, "You touch the brake and cruise control lets go.")
	if(user && get_speed_fraction() <= 0 && gear == VGEAR_DRIVE && world.time > last_blocker_message + 20)
		last_blocker_message = world.time
		to_chat(user, span_notice("The vehicle stays put. Shift into Reverse to back up."))

/// Why cruise control can't be set right now, or null if it can
/obj/vehicle/sealed/modular/proc/get_cruise_blocker()
	if(!has_transmission)
		return "[src] has no cruise control."
	if(!engine_on)
		return "The engine is off."
	if(gear != VGEAR_DRIVE)
		return "Cruise control only works in Drive."
	if(get_speed_fraction() < VEHICLE_CRUISE_MIN)
		return "You need to be going faster before cruise control can hold the speed."

/// Holds the speed the vehicle is doing now. Returns TRUE if cruise control took it.
/obj/vehicle/sealed/modular/proc/set_cruise(mob/user)
	var/error = get_cruise_blocker()
	if(error)
		if(user)
			to_chat(user, span_warning(error))
		return FALSE
	cruise_speed = clamp(round(get_speed_fraction(), VEHICLE_CRUISE_STEP), VEHICLE_CRUISE_MIN, get_forward_cap())
	cruise_resume = cruise_speed
	update_cruise_pedal()
	if(user)
		to_chat(user, span_notice("Cruise control is holding [round(cruise_speed * 100)]% speed. Touch the brake to cancel."))
	return TRUE

/// Raises or lowers the speed cruise control is holding
/obj/vehicle/sealed/modular/proc/adjust_cruise(step, mob/user)
	if(!cruise_speed)
		if(user)
			to_chat(user, span_warning("Cruise control isn't on."))
		return FALSE
	cruise_speed = clamp(round(cruise_speed + step, VEHICLE_CRUISE_STEP), VEHICLE_CRUISE_MIN, get_forward_cap())
	cruise_resume = cruise_speed
	if(user)
		to_chat(user, span_notice("Cruise control is holding [round(cruise_speed * 100)]% speed."))
	return TRUE

/// Takes cruise control back up to the speed it was last holding, pulling away if need be
/obj/vehicle/sealed/modular/proc/resume_cruise(mob/user)
	if(cruise_speed)
		return FALSE
	var/error
	if(!cruise_resume)
		error = "There is no speed to resume."
	else if(!has_transmission || !engine_on || gear != VGEAR_DRIVE)
		error = "Cruise control only works with the engine running and the lever in Drive."
	else if(get_drive_blocker())
		error = get_drive_blocker()
	if(error)
		if(user)
			to_chat(user, span_warning(error))
		return FALSE
	cruise_speed = min(cruise_resume, get_forward_cap())
	last_travel_dir ||= dir
	update_cruise_pedal()
	if(!coast_timer)
		schedule_coast(1)
	if(user)
		to_chat(user, span_notice("Cruise control resumes [round(cruise_speed * 100)]% speed."))
	return TRUE

/// Lets go of cruise control. Returns TRUE if it was on.
/obj/vehicle/sealed/modular/proc/cancel_cruise(mob/user, reason)
	if(!cruise_speed)
		return FALSE
	cruise_speed = 0
	if(user && reason)
		to_chat(user, span_notice(reason))
	return TRUE

/// While cruise control is working the pedal sits part way down, and nearer the floor while it is still getting up to speed
/obj/vehicle/sealed/modular/proc/update_cruise_pedal()
	if(cruise_speed)
		pedal = get_speed_fraction() < cruise_speed - 0.02 ? 0.6 : 0.25

/// Starts the loop that carries a vehicle on after the driver lets off the keys, or carries on the one that is running
/obj/vehicle/sealed/modular/proc/schedule_coast(wait)
	if(coast_timer)
		deltimer(coast_timer)
	coast_timer = addtimer(CALLBACK(src, PROC_REF(coast_tick)), max(1, ROUND_UP(wait)), TIMER_STOPPABLE)

/// The vehicle has stopped dead: nothing is rolling it on
/obj/vehicle/sealed/modular/proc/come_to_rest()
	if(coast_timer)
		deltimer(coast_timer)
		coast_timer = null
	speed_frac = 0
	pedal = 0
	centre_wheel()

/// The vehicle has run into something
/obj/vehicle/sealed/modular/proc/crash_stop()
	cancel_cruise(get_driver(), "Cruise control cuts out.")
	come_to_rest()

/// Called when no key has moved the vehicle for a moment. Lets it roll on a tile, slowing as it goes, or holds it at its cruise speed.
/obj/vehicle/sealed/modular/proc/coast_tick()
	coast_timer = null
	pedal = 0
	if(QDELETED(src))
		return
	var/mob/living/driver = get_driver()
	if(cruise_speed && (!driver || driver.incapacitated() || !engine_on || gear != VGEAR_DRIVE))
		cancel_cruise(driver, "Cruise control cuts out.")
	if(!isturf(loc) || !last_travel_dir || towed_by || zoomed || functional_wheels < min_functional_wheels)
		come_to_rest()
		return
	var/next_frac = get_next_speed_frac(FALSE)
	if(next_frac < get_min_speed_frac())
		come_to_rest()
		return
	update_cruise_pedal()
	var/needed = lastmove + (movedelay / next_frac) * get_terrain_drag(get_step(src, last_travel_dir))
	if(world.time < needed)
		schedule_coast(needed - world.time)
		return
	var/attempted_from = lastmove
	inertia_step = TRUE
	var/moved = vehicle_move(last_travel_dir)
	inertia_step = FALSE
	if(!moved && lastmove == attempted_from)
		schedule_coast(1)

/// Stamps on the pedal with nothing in gear, or just to hear it
/obj/vehicle/sealed/modular/proc/rev_engine(mob/user)
	if(!engine_on)
		if(user)
			to_chat(user, span_warning("The engine is off."))
		return FALSE
	if(world.time < rev_until)
		return FALSE
	rev_until = world.time + VEHICLE_REV_TIME
	if(!burn_fuel(0.5))
		return FALSE
	engine_noise(TRUE)
	if(isturf(loc))
		new /obj/effect/temp_visual/small_smoke(loc)
	return TRUE

//Pushing

/// Why this mob can't shove the vehicle along right now, or null if it can
/obj/vehicle/sealed/modular/proc/get_push_blocker(mob/living/pusher, direction)
	if(!isturf(loc))
		return "[src] has nowhere to roll."
	if(gear == VGEAR_PARK)
		return "[src] is in Park and the wheels are locked."
	if(gear != VGEAR_NEUTRAL)
		return "[src] is in gear and the engine holds it still. It would have to be in Neutral."
	if(towed_by)
		return "[src] is hitched to [towed_by]."
	if(functional_wheels < min_functional_wheels)
		return "There aren't enough working wheels to roll it."
	var/angle = abs(get_steer_angle(direction, dir))
	if(angle > 45 && angle < 135)
		return "The wheels won't roll sideways. Push it from the front or the back."

/// How many people are shoving the vehicle together right now
/obj/vehicle/sealed/modular/proc/get_pusher_count()
	var/count = 0
	for(var/mob/living/pusher in pushers?.Copy())
		if(QDELETED(pusher) || world.time > pushers[pusher] + VEHICLE_PUSH_WINDOW)
			LAZYREMOVE(pushers, pusher)
			continue
		count++
	return count

/**
 * One person puts their shoulder to a vehicle in Neutral. Returns TRUE if it rolled.
 *
 * A vehicle only rolls along its own length, and only if the crowd pushing it together can shift its weight:
 * each person takes VEHICLE_PUSH_CAPACITY of it on flat ground, less in mud. Each shove sends it a tile or two,
 * further the lighter it is, and tires whoever gave it.
 */
/obj/vehicle/sealed/modular/proc/push_along(mob/living/pusher, direction)
	var/blocker = get_push_blocker(pusher, direction)
	if(blocker)
		if(world.time > last_blocker_message + 20)
			last_blocker_message = world.time
			to_chat(pusher, span_warning(blocker))
		return FALSE
	LAZYSET(pushers, pusher, world.time)
	var/push_dir = abs(get_steer_angle(direction, dir)) <= 45 ? dir : turn(dir, 180)
	var/crew = get_pusher_count()
	var/force = crew * VEHICLE_PUSH_CAPACITY / get_terrain_drag(get_step(src, push_dir))
	if(total_mass > force)
		if(world.time > last_blocker_message + 20)
			last_blocker_message = world.time
			to_chat(pusher, span_warning("[src] is too heavy to budge[crew > 1 ? " even with all of you pushing" : ""]. It takes more people."))
		return FALSE
	var/spare = 1 - total_mass / force
	if(world.time < lastmove + VEHICLE_PUSH_DELAY * (1 - 0.5 * spare))
		return FALSE
	pusher.adjustStaminaLoss(clamp(total_mass / crew / 100, 1, 8))
	var/push_speed = 0.2 + 0.2 * spare
	speed_frac = push_speed
	last_drive_time = world.time
	last_drive_delay = 0
	var/old_delay = movedelay
	movedelay = VEHICLE_PUSH_STEP_DELAY
	inertia_step = TRUE
	. = vehicle_move(push_dir)
	inertia_step = FALSE
	movedelay = old_delay
	if(!.)
		come_to_rest()
		return
	speed_frac = push_speed

/obj/vehicle/sealed/modular/Bumped(atom/movable/AM)
	. = ..()
	if(!has_transmission || !isliving(AM) || is_occupant(AM))
		return
	var/mob/living/pusher = AM
	if(pusher.a_intent != INTENT_DISARM || pusher.incapacitated())
		return
	push_along(pusher, pusher.dir)

//Stalling

/// A manual box stalls if the vehicle is pulled away from rest in a gear too tall for it
/obj/vehicle/sealed/modular/proc/stalls_on_pull_away()
	return has_transmission && manual_mode && gear == VGEAR_DRIVE && get_speed_fraction() <= 0 && gear_caps[manual_gear] > VEHICLE_STALL_GEAR_CAP

/obj/vehicle/sealed/modular/proc/stall(mob/user)
	stop_engine()
	playsound(src, 'sound/effects/bang.ogg', 25, TRUE)
	visible_message(span_warning("[src] shudders and stalls!"))
	if(user)
		to_chat(user, span_warning("You let the clutch out in too tall a gear and the engine stalls. Start it again and pull away in a lower one."))

//Sound and shaking

/// Plays the engine, at a pitch and volume that follow the revs. Each clip is queued to follow the last, so it sounds continuous.
/obj/vehicle/sealed/modular/proc/engine_noise(forced = FALSE)
	if(!engine_on || (!forced && world.time + 10 < next_engine_noise))
		return
	var/list/engines = get_functional_engines()
	if(!length(engines))
		return
	var/datum/vehicle_part/engine/lead_engine = engines[1]
	if(!lead_engine.idle_sound)
		return
	var/rev_ratio = get_rpm() / VEHICLE_REDLINE_RPM
	var/frequency = 0.7 + rev_ratio * 0.9
	next_engine_noise = world.time + lead_engine.engine_sound_length / frequency
	playsound(src, lead_engine.engine_sound, 35 + rev_ratio * 65, FALSE, frequency = frequency)

/// A running engine shakes the whole vehicle a little
/obj/vehicle/sealed/modular/proc/idle_shudder()
	if(!engine_on || !isturf(loc))
		return
	var/list/engines = get_functional_engines()
	if(!length(engines))
		return
	var/datum/vehicle_part/engine/lead_engine = engines[1]
	if(!lead_engine.idle_sound)
		return
	animate(src, pixel_y = 1, time = 1, flags = ANIMATION_RELATIVE)
	animate(pixel_y = -2, time = 1, flags = ANIMATION_RELATIVE)
	animate(pixel_y = 1, time = 1, flags = ANIMATION_RELATIVE)

//Steering

/// Whether the vehicle is steered like a car, turning a little with each tile, rather than stepping any way the keys point
/obj/vehicle/sealed/modular/proc/steers_by_wheel()
	return has_transmission && !strafing && (gear == VGEAR_DRIVE || gear == VGEAR_REVERSE)

/// How far round from the reference direction a key points, from -180 to 179, with clockwise as positive
/obj/vehicle/sealed/modular/proc/get_steer_angle(direction, reference)
	return ((dir2angle(direction) - dir2angle(reference) + 540) % 360) - 180

/// How far round from one heading to another, in degrees from -180 to 180, with clockwise as positive
/obj/vehicle/sealed/modular/proc/get_heading_error(target, reference)
	var/error = SIMPLIFY_DEGREES(target - reference)
	return error > 180 ? error - 360 : error

/// Exactly where the nose points. If something else turned the vehicle, the nose is taken to point straight along the direction it was left facing.
/obj/vehicle/sealed/modular/proc/get_nose_angle()
	if(isnull(nose_angle) || get_facing_for(nose_angle) != dir)
		nose_angle = dir2angle(dir) || 0
		steer_err_x = 0
		steer_err_y = 0
	return nose_angle

/// Whether a movement key is the brake. Keys work like a car's pedals, whichever way the vehicle faces: up is the gas
/// and down the brake in Drive, the other way about in Reverse. Left and right alone only turn the wheel.
/obj/vehicle/sealed/modular/proc/is_brake_key(direction)
	var/fore = (direction & NORTH) ? 1 : ((direction & SOUTH) ? -1 : 0)
	return fore && fore == (gear == VGEAR_REVERSE ? 1 : -1)

/// Whether a movement key presses the accelerator
/obj/vehicle/sealed/modular/proc/is_gas_key(direction)
	var/fore = (direction & NORTH) ? 1 : ((direction & SOUTH) ? -1 : 0)
	return fore && fore == (gear == VGEAR_REVERSE ? -1 : 1)

/// Which way a movement key turns the wheel: -1 for left, 1 for right, 0 for straight. Left and right are the driver's
/// own, so they keep their meaning however the vehicle is facing.
/obj/vehicle/sealed/modular/proc/get_steer_key(direction)
	return (direction & EAST) ? 1 : ((direction & WEST) ? -1 : 0)

/// The driver turns the wheel without touching the pedal. A vehicle that is rolling takes the turn as it goes, a notch
/// with each tile, and one that is standing still has the wheel wound at a steady rate.
/obj/vehicle/sealed/modular/proc/hold_wheel(steer_key)
	steer_hold = steer_key
	steer_hold_until = world.time + VEHICLE_STEER_HOLD
	if(get_speed_fraction() > 0 || world.time < wheel_time)
		return
	wheel_time = world.time + VEHICLE_WHEEL_REST_TIME
	steer_wheel = get_wheel_after(steer_key * VEHICLE_WHEEL_LOCK * (gear == VGEAR_REVERSE ? -1 : 1))

/// The way the driver is still turning the wheel while the vehicle rolls on by itself, or null if they have let go
/obj/vehicle/sealed/modular/proc/get_held_steer_key()
	return world.time < steer_hold_until ? steer_hold : null

/// How far the nose swings in a tile at the wheel's full lock, given how fast the vehicle is going and how well the wheels grip
/obj/vehicle/sealed/modular/proc/get_yaw_per_tile()
	return VEHICLE_YAW_PER_TILE * steer_agility * (1 - VEHICLE_STEER_SPEED_LOCK * get_speed_fraction()) * (0.4 + 0.6 * get_drive_traction())

/// Where the wheel would be after moving it toward a notch. The driver winds it on at VEHICLE_WHEEL_RATE; with no
/// steering key held, it straightens by itself at VEHICLE_WHEEL_RETURN.
/obj/vehicle/sealed/modular/proc/get_wheel_after(target, hands_off = FALSE)
	var/rate = hands_off ? VEHICLE_WHEEL_RETURN : VEHICLE_WHEEL_RATE
	return steer_wheel + clamp(target - steer_wheel, -rate, rate)

/**
 * Works out where the next tile goes and how far the wheel and nose turn for it, without changing anything: a step
 * that is refused must not leave the wheel wound. The key is which way the driver is steering (-1 left, 1 right,
 * 0 straight), or null with their hands off the wheel. Returns list(direction, new nose angle, error x, error y, yaw,
 * new wheel). Once the step is made, commit_steer_step records it.
 *
 * A held key winds the wheel a little further with each tile and the nose swings by the wheel's angle, so the vehicle
 * carves a smooth arc and straightens out once the key is let go. In Reverse the same key swings the tail the same way,
 * so the nose goes the other. The tile is whichever of the eight directions keeps the vehicle closest to the path the
 * heading asked for.
 */
/obj/vehicle/sealed/modular/proc/plan_steer_step(steer_key)
	var/nose = get_nose_angle()
	var/wheel = steer_key ? get_wheel_after(steer_key * VEHICLE_WHEEL_LOCK * (gear == VGEAR_REVERSE ? -1 : 1)) : get_wheel_after(0, TRUE)
	var/yaw = get_yaw_per_tile() * wheel / VEHICLE_WHEEL_LOCK
	nose = SIMPLIFY_DEGREES(nose + yaw)
	var/travel = SIMPLIFY_DEGREES(nose + (gear == VGEAR_REVERSE ? 180 : 0))
	var/err_x = steer_err_x + sin(travel)
	var/err_y = steer_err_y + cos(travel)
	var/step_dir = angle2dir(90 - ATAN2(err_x, err_y))
	// A diagonal tile is a unit of distance along its diagonal, not a unit along each axis
	var/step_x = (step_dir & EAST) ? 1 : ((step_dir & WEST) ? -1 : 0)
	var/step_y = (step_dir & NORTH) ? 1 : ((step_dir & SOUTH) ? -1 : 0)
	var/step_len = (step_x && step_y) ? 0.7071 : 1
	return list(step_dir, nose, err_x - step_x * step_len, err_y - step_y * step_len, abs(yaw), wheel)

/// Records a planned step as made: the wheel and the nose turn and the sprite follows
/obj/vehicle/sealed/modular/proc/commit_steer_step(list/plan, time = 2)
	nose_angle = plan[2]
	steer_err_x = plan[3]
	steer_err_y = plan[4]
	steer_wheel = plan[6]
	setDir(get_facing_for(nose_angle))
	lean_to_nose(time)

/// Straightens the wheel and forgets the line the vehicle was being kept to
/obj/vehicle/sealed/modular/proc/centre_wheel()
	steer_wheel = 0
	steer_err_x = 0
	steer_err_y = 0

/// The way the sprite faces for a nose angle. The vehicle sprites only have the four compass points, so the dir is the
/// nearest of those and lean_to_nose turns the sprite the rest of the way.
/obj/vehicle/sealed/modular/proc/get_facing_for(angle)
	return angle2dir(SIMPLIFY_DEGREES(round(angle, 90)))

/// Turns the sprite from the way it faces to the exact nose angle, never more than 45 degrees
/obj/vehicle/sealed/modular/proc/lean_to_nose(time = 2)
	var/lean = get_heading_error(get_nose_angle(), dir2angle(dir) || 0)
	animate(src, transform = turn(matrix(), lean), time = time, flags = ANIMATION_PARALLEL)

//Driving

/// Called just before a step with the delay at top speed and the speed share the step is made at. Returns the delay this step should take, or 0 if the step should not happen at all.
/obj/vehicle/sealed/modular/proc/begin_drive_step(mob/driver, top_delay, next_frac = 1)
	if(!has_transmission)
		return top_delay
	if(!inertia_step && stalls_on_pull_away())
		stall(driver)
		return 0
	return top_delay / max(next_frac, get_min_speed_frac())

/// Called after a successful step: remembers the speed reached, schedules the roll on and puts the vehicle in the right pose for its gear
/obj/vehicle/sealed/modular/proc/finish_drive_step(direction, step_delay, new_speed_frac, turn_angle = 0)
	if(!has_transmission)
		return
	var/standing_start = get_speed_fraction() <= 0
	var/new_pedal = (!inertia_step && !cruise_speed) ? get_pedal_after_step() : pedal
	if(turn_angle)
		new_speed_frac *= max(0.1, 1 - VEHICLE_STEER_SCRUB * (turn_angle / 45) * get_steer_scrub())
	speed_frac = new_speed_frac
	last_drive_time = world.time
	last_drive_delay = step_delay
	last_travel_dir = direction
	pedal = new_pedal
	update_cruise_pedal()
	schedule_coast(step_delay + VEHICLE_KEY_GRACE)
	if(standing_start && isturf(loc))
		new /obj/effect/temp_visual/small_smoke(loc)
	if(gear != VGEAR_REVERSE)
		return
	if(world.time >= next_reverse_beep)
		next_reverse_beep = world.time + 15
		playsound(src, 'sound/machines/twobeep.ogg', 35, FALSE)

/// Shows the gear in the examine text
/obj/vehicle/sealed/modular/proc/describe_gear()
	if(!has_transmission)
		return null
	if(gear == VGEAR_NEUTRAL)
		return span_notice("It is in Neutral, free to roll. Walk into it on disarm intent to push it, from the front or the back.")
	if(!engine_on)
		return null
	return span_notice("It is in [get_gear_name()].")

//Actions

/datum/action/vehicle/sealed/modular/shift_up
	name = "Shift Up"
	desc = "Move the gear lever up: Park, Reverse, Neutral, Drive, then through the gears on a manual box."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_cycle_equip_on"

/datum/action/vehicle/sealed/modular/shift_up/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.shift_lever(owner, 1)

/datum/action/vehicle/sealed/modular/shift_down
	name = "Shift Down"
	desc = "Move the gear lever back toward Park."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_cycle_equip_off"

/datum/action/vehicle/sealed/modular/shift_down/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.shift_lever(owner, -1)

/datum/action/vehicle/sealed/modular/rev
	name = "Rev Engine"
	desc = "Press the accelerator hard on the spot."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_thrusters_on"

/datum/action/vehicle/sealed/modular/rev/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.rev_engine(owner)

/datum/action/vehicle/sealed/modular/cruise
	name = "Cruise Control"
	desc = "Hold the speed you are doing, or let go of it. With the speed too low to set, resumes the last one."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_overload_off"

/datum/action/vehicle/sealed/modular/cruise/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(modular_vehicle.cancel_cruise(owner, "You switch cruise control off."))
		return
	if(modular_vehicle.get_speed_fraction() < VEHICLE_CRUISE_MIN && modular_vehicle.cruise_resume)
		modular_vehicle.resume_cruise(owner)
		return
	modular_vehicle.set_cruise(owner)
