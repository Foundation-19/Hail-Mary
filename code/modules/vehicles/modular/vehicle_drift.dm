// Cornering grip, handbrake drifts, swerving and spinning out. The tyres have only so much grip to spend: how hard a turn
// asks for it grows with the square of the speed, and the ground and the state of the tyres decide how much there is.

/obj/vehicle/sealed/modular
	/// Which way the tail is out in a handbrake drift (-1 left, 1 right), or 0 when the tyres are gripping
	var/drift_dir = 0
	/// Tiles the drift has left before the tyres bite again
	var/drift_tiles_left = 0
	/// Whether the drift was thrown by the throttle, so lifting off it lets the rear tyres bite again
	var/drift_powered = FALSE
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

/// How much the ground under the vehicle holds it back: its slowdown, and the weather's. 0 off the ground or without wheels.
/obj/vehicle/sealed/modular/proc/get_ground_slowdown()
	if(!wheel_count || !istype(loc, /turf/open))
		return 0
	var/turf/open/ground = loc
	return max(0, max(0, ground.slowdown) + get_weather_effects()["drag"])

/// How much of its grip the ground under the vehicle takes away, from 0 to VEHICLE_MAX_SLIP: soft or wet going lets the
/// tyres slide, and off-road treads cope with it better
/obj/vehicle/sealed/modular/proc/get_surface_slip()
	var/slowdown = get_ground_slowdown()
	if(slowdown <= 0)
		return 0
	return clamp(slowdown * VEHICLE_SLIP_PER_SLOWDOWN * (1 - get_drive_grip()), 0, VEHICLE_MAX_SLIP)

/// The grip the front (TRUE) or the rear tyres have, 1 being good tyres on a dry road. Pass the surface slip if it is already known.
/obj/vehicle/sealed/modular/proc/get_axle_grip(front, slip)
	if(isnull(slip))
		slip = get_surface_slip()
	var/traction = front ? get_steer_traction() : get_rear_traction()
	return traction * (1 - slip) * (1 - VEHICLE_SUSPENSION_GRIP_LOSS * suspension_wear)

/// How much cornering grip there is to spend, 1 being good tyres on a dry road: what the weaker end of the vehicle has.
/// Flat or wrecked tyres and a worn-out suspension leave less of it.
/obj/vehicle/sealed/modular/proc/get_cornering_grip()
	return get_handling_traction() * (1 - get_surface_slip()) * (1 - VEHICLE_SUSPENSION_GRIP_LOSS * suspension_wear)

/// How much grip holding the wheels at an angle asks for at the speed being driven
/obj/vehicle/sealed/modular/proc/get_grip_demand(wheel)
	var/speed_ratio = get_speed_mph() / VEHICLE_GRIP_MPH
	return speed_ratio * speed_ratio * abs(wheel) / VEHICLE_STEER_MAX_ANGLE

/**
 * How much more grip the front tyres are asked for than they have, which is what makes a vehicle understeer, skid and
 * spin. Turning and pulling share the same grip, so a front-wheel drive on the throttle runs wide sooner.
 */
/obj/vehicle/sealed/modular/proc/get_grip_shortfall(wheel, slip)
	if(isnull(slip))
		slip = get_surface_slip()
	var/turning = get_grip_demand(wheel)
	var/pulling = get_axle_pull(TRUE)
	return max(0, sqrt(turning * turning + pulling * pulling) - get_axle_grip(TRUE, slip))

/**
 * How much more grip the rear tyres are asked for than they have, which throws the tail out (oversteer). They only carry
 * as much of the turn as the front tyres manage to start, plus whatever pull the engine sends through them, so it is the
 * throttle that breaks a rear-wheel drive loose in a bend.
 */
/obj/vehicle/sealed/modular/proc/get_rear_shortfall(wheel, slip)
	if(isnull(slip))
		slip = get_surface_slip()
	var/front_grip = get_axle_grip(TRUE, slip)
	var/front_pull = get_axle_pull(TRUE)
	var/turning = min(get_grip_demand(wheel), sqrt(max(0, front_grip * front_grip - front_pull * front_pull)))
	var/pulling = get_axle_pull(FALSE)
	return max(0, sqrt(turning * turning + pulling * pulling) - get_axle_grip(FALSE, slip))

/// How much of the yaw the wheels ask for the nose actually swings: less when the front tyres are out of grip, more when
/// the rear ones are or in a drift, and less again when a locked driveline fights the turn
/obj/vehicle/sealed/modular/proc/get_slide_yaw_factor(wheel)
	var/slip = get_surface_slip()
	if(drift_dir)
		return VEHICLE_DRIFT_YAW * (1 + slip)
	var/factor = (1 + get_rear_shortfall(wheel, slip) * VEHICLE_OVERSTEER_YAW) / (1 + get_grip_shortfall(wheel, slip) * VEHICLE_SLIDE_YAW)
	return factor * get_bind_yaw_factor()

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

/**
 * Called after each tile a steered or driven vehicle has made. Driven wheels asked for more pull than they can grip
 * spin. Rear tyres short of grip under power throw the tail out into a slide, and far short spin the vehicle. Front tyres
 * short of grip scrub speed and wear (understeer), and far short spin it too. A locked driveline turning on ground that
 * grips scrubs and hops. A drift under way is carried on instead.
 */
/obj/vehicle/sealed/modular/proc/skid_step(turn_angle = 0)
	if(!has_transmission || !isturf(loc) || world.time < spin_until)
		return
	if(drift_dir)
		drift_tick()
		return
	var/wear = 0
	if(wheelspin > 0.1)
		wear += wheelspin * VEHICLE_SLIDE_WEAR * 0.5
		skid_effects()
	var/bind = turn_angle ? get_bind() * turn_angle / 45 : 0
	if(bind > 0)
		wear += bind * VEHICLE_BIND_WEAR
		if(turn_angle >= VEHICLE_BIND_NOTICE)
			bind_effects()
	var/wheel = get_wheel_angle()
	var/slip = get_surface_slip()
	var/side = wheel >= 0 ? 1 : -1
	var/rear = get_rear_shortfall(wheel, slip)
	if(rear > 0)
		wear += rear * VEHICLE_SLIDE_WEAR
		skid_effects()
		if(rear >= VEHICLE_SPINOUT_SHORTFALL)
			wear_tyres(wear)
			spin_out(side, "The tail steps out too far and [src] spins out!")
			return
		if(rear >= VEHICLE_POWERSLIDE_SHORTFALL && drive_force > 0 && abs(wheel) >= VEHICLE_ALIGN_WHEEL && gear == VGEAR_DRIVE && get_speed_mph() >= VEHICLE_HANDBRAKE_MPH)
			wear_tyres(wear)
			power_slide(side)
			return
	var/shortfall = get_grip_shortfall(wheel, slip)
	if(shortfall > 0)
		speed_frac *= max(0.1, 1 - shortfall * VEHICLE_SLIDE_SCRUB)
		wear += shortfall * VEHICLE_SLIDE_WEAR
		skid_effects()
	if(wear > 0)
		wear_tyres(wear)
	if(shortfall >= VEHICLE_SPINOUT_SHORTFALL)
		spin_out(side, "The tyres let go and [src] spins out!")

/// Too much throttle in a bend breaks the rear tyres loose and the tail swings out toward the outside of it, side being
/// the way the wheels point. Counter-steer catches it, and so does lifting off the throttle.
/obj/vehicle/sealed/modular/proc/power_slide(side)
	drift_dir = side
	drift_tiles_left = VEHICLE_POWERSLIDE_TILES
	drift_powered = TRUE
	steer_tap = 0
	skid_effects(TRUE)
	tell_driver(span_warning("The rear tyres break loose under the throttle and the tail steps out! Steer the other way or lift off to catch it."))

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
	if(drift_powered && drive_force <= 0)
		end_drift()
		tell_driver(span_notice("You lift off and the rear tyres bite again."))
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
	drift_powered = FALSE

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
