// Cornering grip, handbrake drifts, swerving and spinning out. The tyres have only so much grip to spend: how hard a turn
// asks for it grows with the square of the speed, and the ground and the state of the tyres decide how much there is.

/obj/vehicle/sealed/modular
	/// Which way the tail is out in a handbrake drift (-1 left, 1 right), or 0 when the tyres are gripping
	var/drift_dir = 0
	/// Tiles the drift has left before the tyres bite again
	var/drift_tiles_left = 0
	/// Until when the driver has no say, having spun out
	var/spin_until = 0
	/// The steering key last tapped, and when, for spotting a double tap
	var/swerve_key = 0
	var/swerve_time = 0
	/// How many times the steering key now held has been seen, to tell a tap from a key held down
	var/steer_run = 0	/// When the vehicle can next swerve
	var/swerve_ready = 0
	var/next_skid = 0

//Grip

/// How much of its grip the ground under the vehicle takes away, from 0 to VEHICLE_MAX_SLIP: soft or wet going lets the
/// tyres slide, and off-road treads cope with it better
/obj/vehicle/sealed/modular/proc/get_surface_slip()
	if(!wheel_count || !istype(loc, /turf/open))
		return 0
	var/turf/open/ground = loc
	var/slowdown = max(0, ground.slowdown) + get_weather_effects()["drag"]
	if(slowdown <= 0)
		return 0
	return clamp(slowdown * VEHICLE_SLIP_PER_SLOWDOWN * (1 - get_drive_grip()), 0, VEHICLE_MAX_SLIP)

/// How much cornering grip there is to spend, 1 being good tyres on a dry road. Flat or wrecked front tyres and a
/// worn-out suspension leave less of it.
/obj/vehicle/sealed/modular/proc/get_cornering_grip()
	return get_handling_traction() * (1 - get_surface_slip()) * (1 - VEHICLE_SUSPENSION_GRIP_LOSS * suspension_wear)

/// How much grip holding the wheels at an angle asks for at the speed being driven
/obj/vehicle/sealed/modular/proc/get_grip_demand(wheel)
	var/speed_ratio = get_speed_mph() / VEHICLE_GRIP_MPH
	return speed_ratio * speed_ratio * abs(wheel) / VEHICLE_STEER_MAX_ANGLE

/// How much more grip the wheels ask for than there is, which is what makes a vehicle understeer, skid and spin
/obj/vehicle/sealed/modular/proc/get_grip_shortfall(wheel)
	return max(0, get_grip_demand(wheel) - get_cornering_grip())

/// How much of the yaw the wheels ask for the nose actually swings: less when the tyres are out of grip, more in a drift
/obj/vehicle/sealed/modular/proc/get_slide_yaw_factor(wheel)
	if(drift_dir)
		return VEHICLE_DRIFT_YAW * (1 + get_surface_slip())
	return 1 / (1 + get_grip_shortfall(wheel) * VEHICLE_SLIDE_YAW)

/// Wears the tyres by some number of tiles' worth
/obj/vehicle/sealed/modular/proc/wear_tyres(amount)
	var/changed = FALSE
	for(var/datum/vehicle_part/wheel/wheel in parts)
		changed = wheel.add_wear(VEHICLE_WHEEL_WEAR_PER_MOVE * amount) || changed
	if(changed)
		recalculate_stats()

/// Smoke, noise and a shake for a tyre losing its grip. Without force it comes at most every VEHICLE_SKID_COOLDOWN.
/obj/vehicle/sealed/modular/proc/skid_effects(force = FALSE)
	if(!force && world.time < next_skid)
		return
	next_skid = world.time + VEHICLE_SKID_COOLDOWN
	emit_tyre_smoke()
	playsound(src, 'sound/vehicles/carrev.ogg', 30, TRUE)
	for(var/mob/living/rider in occupants)
		shake_camera(rider, 2, 1)

/// Called after each tile a steered vehicle has made: tyres asked for more grip than they have scrub speed and wear, and
/// well beyond it send the vehicle spinning. A drift under way is carried on instead.
/obj/vehicle/sealed/modular/proc/skid_step()
	if(!has_transmission || !isturf(loc) || world.time < spin_until)
		return
	if(drift_dir)
		drift_tick()
		return
	var/shortfall = get_grip_shortfall(get_wheel_angle())
	if(shortfall <= 0)
		return
	speed_frac *= max(0.1, 1 - shortfall * VEHICLE_SLIDE_SCRUB)
	wear_tyres(shortfall * VEHICLE_SLIDE_WEAR)
	skid_effects()
	if(shortfall >= VEHICLE_SPINOUT_SHORTFALL)
		spin_out(get_wheel_angle() >= 0 ? 1 : -1, "The tyres let go and [src] spins out!")

/// The vehicle spins round, out of the driver's hands for a moment, and loses much of its speed. The side is the way the
/// nose swings, -1 or 1.
/obj/vehicle/sealed/modular/proc/spin_out(side, message)
	if(world.time < spin_until)
		return
	spin_until = world.time + VEHICLE_SPIN_TIME
	end_drift()
	nose_angle = SIMPLIFY_DEGREES(get_nose_angle() + side * VEHICLE_SPIN_DEGREES)
	speed_frac = max(get_min_speed_frac(), speed_frac * VEHICLE_SPIN_SPEED)
	centre_wheel()
	face_nose()
	lean_to_nose(VEHICLE_SPIN_TIME)
	wear_tyres(VEHICLE_SLIDE_WEAR)
	skid_effects(TRUE)
	playsound(src, 'sound/effects/clangsmall1.ogg', 40, TRUE)
	visible_message(span_danger("[src] skids and spins round!"))
	for(var/mob/living/rider in occupants)
		shake_camera(rider, 4, 2)
		to_chat(rider, span_userdanger(message))

//Handbrake

/**
 * The driver pulls the handbrake. With the wheel turned at speed the tail breaks loose and the vehicle drifts round the
 * corner, keeping most of its speed. With the wheel straight, or going slowly, it is a skidding stop. Returns TRUE if
 * this was the driver's to do, so the key doesn't go on to do something else.
 */
/obj/vehicle/sealed/modular/proc/handbrake_input(mob/user)
	if(!(occupants[user] & VEHICLE_CONTROL_DRIVE))
		return FALSE
	if(!has_transmission || user.incapacitated() || world.time < spin_until || drift_dir)
		return TRUE
	var/mph = get_speed_mph()
	if(mph <= 0)
		to_chat(user, span_notice("The vehicle is already still."))
		return TRUE
	var/side = 0
	var/wheel = get_wheel_angle()
	if(abs(wheel) >= VEHICLE_ALIGN_WHEEL)
		side = wheel > 0 ? 1 : -1
	else if(steer_hold && world.time < steer_hold_until)
		side = steer_hold
	else if(steer_tap && world.time <= steer_tap_until)
		side = steer_tap
	if(!side || mph < VEHICLE_HANDBRAKE_MPH || gear != VGEAR_DRIVE)
		brake_input(user)
		speed_frac = max(get_min_speed_frac(), speed_frac * VEHICLE_HANDBRAKE_STOP)
		skid_effects(TRUE)
		to_chat(user, span_warning("You yank the handbrake and the tyres skid."))
		return TRUE
	drift_dir = side
	drift_tiles_left = VEHICLE_DRIFT_TILES
	// The press that pointed the drift is spent on it, not saved for a notch once it ends
	steer_tap = 0
	skid_effects(TRUE)
	to_chat(user, span_warning("You yank the handbrake and the tail swings out! Steer the other way to catch it."))
	return TRUE

/// One more tile of a drift: most of the speed is kept, the tyres wear, and the slide ends when the driver counter-steers
/// or the tiles are used up
/obj/vehicle/sealed/modular/proc/drift_tick()
	drift_tiles_left--
	speed_frac *= 1 - VEHICLE_DRIFT_SCRUB
	wear_tyres(VEHICLE_DRIFT_WEAR)
	skid_effects(TRUE)
	if(get_speed_mph() < VEHICLE_HANDBRAKE_MPH)
		end_drift()
		return
	if((steer_hold && steer_hold == -drift_dir && world.time < steer_hold_until) || (steer_tap == -drift_dir && world.time <= steer_tap_until))
		steer_tap = 0
		end_drift()
		tell_driver(span_notice("You catch the slide."))
		return
	if(drift_tiles_left > 0)
		return
	var/side = drift_dir
	end_drift()
	if(steer_agility < VEHICLE_DRIFT_HEAVY_AGILITY && get_speed_mph() >= VEHICLE_DRIFT_HEAVY_MPH)
		spin_out(side, "[src] is too heavy to hold the slide and spins out!")
	else
		tell_driver(span_notice("The tyres bite again."))

/// The tyres grip again
/obj/vehicle/sealed/modular/proc/end_drift()
	drift_dir = 0
	drift_tiles_left = 0

/// Says something to whoever is driving
/obj/vehicle/sealed/modular/proc/tell_driver(message)
	var/mob/living/driver = get_driver()
	if(driver)
		to_chat(driver, message)

//Swerving

/**
 * Notes a steering key being pressed. A second tap of the same key straight after the first, at speed, swerves the
 * vehicle a tile sideways. Does nothing while the key is only being held. Returns TRUE if the vehicle swerved.
 */
/obj/vehicle/sealed/modular/proc/note_steer_tap(steer_key)
	if(!steer_key)
		return FALSE
	if(steer_key == steer_hold && world.time < steer_hold_until)
		steer_run++
		return FALSE
	var/now = world.time
	var/was_tap = steer_run <= VEHICLE_JUKE_TAP_CALLS
	steer_run = 1
	var/double_tap = was_tap && steer_key == swerve_key && now <= swerve_time + VEHICLE_JUKE_WINDOW
	swerve_key = double_tap ? 0 : steer_key
	swerve_time = now
	return double_tap && swerve(steer_key)

/// Snaps the vehicle a tile to one side without turning it. Fast, and the vehicle spins out if it is too heavy or the
/// ground too loose for the speed.
/obj/vehicle/sealed/modular/proc/swerve(steer_key)
	if(!steers_by_wheel() || gear != VGEAR_DRIVE || world.time < swerve_ready || world.time < spin_until)
		return FALSE
	var/mph = get_speed_mph()
	if(mph < VEHICLE_JUKE_MPH || !isturf(loc))
		return FALSE
	// The first of the two taps has started the nose round toward the next heading. The swerve keeps the one it was on.
	var/nose = get_nose_angle()
	if(!isnull(steer_target))
		var/heading = SIMPLIFY_DEGREES(steer_target - steer_key * VEHICLE_HEADING_STEP)
		if(abs(get_heading_error(nose, heading)) < VEHICLE_HEADING_STEP)
			nose = heading
	var/turf/vacated = get_rear_turf()
	var/facing = dir
	var/side_dir = angle2dir(SIMPLIFY_DEGREES(round(nose + 90 * steer_key, VEHICLE_ALIGN_STEP)))
	if(get_hitbox_blocker(get_step(src, side_dir), nose))
		return FALSE
	plowed = FALSE
	set_glide_size(get_step_glide(VEHICLE_JUKE_STEP_TIME, side_dir))
	hitbox_cleared = TRUE
	var/moved = step(src, side_dir)
	hitbox_cleared = FALSE
	setDir(facing)
	if(!moved)
		return FALSE
	swerve_ready = world.time + VEHICLE_JUKE_COOLDOWN
	// The next step waits for the swerve's own to be over
	lastmove = world.time
	step_due = world.time + VEHICLE_JUKE_STEP_TIME
	last_drive_delay = VEHICLE_JUKE_STEP_TIME
	speed_frac = max(get_min_speed_frac(), speed_frac * (1 - VEHICLE_JUKE_SCRUB))
	centre_wheel()
	if(nose != get_nose_angle())
		nose_angle = nose
		face_nose()
		lean_to_nose(VEHICLE_JUKE_STEP_TIME)
	skid_effects(TRUE)
	run_over_prone()
	pull_trailer(vacated)
	if(mph > VEHICLE_JUKE_ROLL_MPH * steer_agility * get_cornering_grip())
		spin_out(steer_key, "You swerve too hard and [src] spins out!")
	return TRUE

//Controls

/datum/action/vehicle/sealed/modular/handbrake
	name = "Handbrake"
	desc = "Pull the handbrake (Space). Turning at speed swings the tail out in a drift. With the wheel straight it is a skidding stop."
	button_icon_state = "handbrake"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 4
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/handbrake/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.handbrake_input(owner)
