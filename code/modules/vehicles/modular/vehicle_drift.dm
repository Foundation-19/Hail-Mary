// Cornering grip, handbrake drifts, swerving and spinning out. The tyres have only so much grip to spend: how hard a turn
// asks for it grows with the square of the speed, and the ground and the state of the tyres decide how much there is.

/obj/vehicle/sealed/modular
	/// Which way the nose is turned into a drift (-1 left, 1 right), the tail being out the other way, or 0 when the tyres are gripping
	var/drift_dir = 0
	/// How far the nose points off the way the vehicle is actually going in a drift, in degrees with right as positive
	var/drift_angle = 0
	/// When another pull on the handbrake can kick the drift out further
	var/next_drift_kick = 0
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
/// the rear ones are, and less again when a locked driveline fights the turn. A drift steers its own way (plan_drift_step).
/obj/vehicle/sealed/modular/proc/get_slide_yaw_factor(wheel)
	var/slip = get_surface_slip()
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
/// the way the wheels point. It is a drift from there: held on the gas, caught by lifting off or a tap the other way.
/obj/vehicle/sealed/modular/proc/power_slide(side)
	if(!start_drift(side, VEHICLE_POWERSLIDE_KICK))
		return
	tell_driver(span_warning("The rear tyres break loose under the throttle and the tail steps out! Stay on the gas to hold the slide, or lift off to catch it."))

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

//Handbrake and drifting

/**
 * The driver pulls the handbrake. With the wheel turned at speed the rear wheels lock, the tail swings out and the
 * vehicle drifts: on the throttle it holds the slide and carries round the corner on it, the wheel opening it up or
 * closing it down, and a pull mid-drift kicks the tail out further. With the wheel straight, or going slowly, it is a
 * skidding stop. Returns TRUE if this was the driver's to do, so the key doesn't go on to do something else.
 */
/obj/vehicle/sealed/modular/proc/handbrake_input(mob/user)
	if(!(occupants[user] & VEHICLE_CONTROL_DRIVE))
		return FALSE
	if(!has_transmission || user.incapacitated() || world.time < spin_until)
		return TRUE
	if(drift_dir)
		kick_drift(user)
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
	if(!side || mph < VEHICLE_HANDBRAKE_MPH || gear != VGEAR_DRIVE || !start_drift(side, VEHICLE_DRIFT_KICK))
		brake_input(user)
		speed_frac = max(get_min_speed_frac(), speed_frac * VEHICLE_HANDBRAKE_STOP)
		skid_effects(TRUE)
		to_chat(user, span_warning("You yank the handbrake and the tyres skid."))
		return TRUE
	speed_frac = max(get_min_speed_frac(), speed_frac * (1 - VEHICLE_DRIFT_KICK_SCRUB))
	cancel_cruise(user, "Cruise control cuts out.")
	to_chat(user, span_warning("You yank the handbrake and throw the tail out! Stay on the gas to hold the drift and steer to open it up or close it down. Lift off or tap the other way to straighten up."))
	return TRUE

/// Another pull on the handbrake mid-drift locks the rear wheels again and swings the tail out wider. Returns TRUE if it did.
/obj/vehicle/sealed/modular/proc/kick_drift(mob/user)
	if(world.time < next_drift_kick || !set_drift_angle(drift_angle + drift_dir * VEHICLE_DRIFT_KICK * 0.5))
		return FALSE
	next_drift_kick = world.time + VEHICLE_DRIFT_KICK_COOLDOWN
	speed_frac = max(get_min_speed_frac(), speed_frac * (1 - VEHICLE_DRIFT_KICK_SCRUB))
	skid_effects(TRUE)
	to_chat(user, span_warning("You yank the handbrake again and the tail swings out wider."))
	return TRUE

/// Breaks the rear tyres loose and throws the tail out, the nose swinging kick degrees toward side (-1 or 1) off the way
/// the vehicle is going. Returns FALSE if the body has no room to swing there.
/obj/vehicle/sealed/modular/proc/start_drift(side, kick)
	if(!side || !isturf(loc))
		return FALSE
	drift_angle = 0
	if(!set_drift_angle(side * kick))
		return FALSE
	drift_dir = side
	next_drift_kick = world.time + VEHICLE_DRIFT_KICK_COOLDOWN
	// The turn under way is over, and the press that pointed the drift is spent on it rather than saved for a notch once it ends
	steer_from = null
	steer_target = null
	steer_tap = 0
	skid_effects(TRUE)
	return TRUE

/// Swings the nose to a new angle off the way a drifting vehicle is going, if the body has room for it. Returns TRUE if it did.
/obj/vehicle/sealed/modular/proc/set_drift_angle(angle, time = 2)
	angle = clamp(angle, -120, 120)
	var/nose = get_nose_angle()
	var/new_nose = SIMPLIFY_DEGREES(nose - drift_angle + angle)
	if(new_nose != nose && get_hitbox_blocker(get_turf(src), new_nose))
		return FALSE
	drift_angle = angle
	nose_angle = new_nose
	face_nose()
	lean_to_nose(time)
	return TRUE

/// How far the driver has the wheel wound into the drift, from -1 (full lock against it) to 1 (full lock into it)
/obj/vehicle/sealed/modular/proc/get_drift_steer()
	return clamp(get_wheel_angle() / max(get_steer_lock(), 1), -1, 1) * drift_dir

/// Whether the driver is on the throttle with the power going to the back wheels, which keeps them spinning and the drift
/// alive. A front-wheel drive's power pulls the nose straight instead, so it can only skid round on the handbrake.
/obj/vehicle/sealed/modular/proc/is_drift_powered()
	return engine_on && gear == VGEAR_DRIVE && !inertia_step && !cruise_speed && drive_layout != VDRIVE_FWD

/// Whether the driver is holding the wheel against the drift, rather than the caster having swung it there
/obj/vehicle/sealed/modular/proc/is_counter_steering()
	return steer_hold == -drift_dir && world.time < steer_hold_until + VEHICLE_HOLD_LATCH

/// The furthest off its path a drift can swing before the vehicle spins out. A heavy vehicle at speed can only hold a shallower one.
/obj/vehicle/sealed/modular/proc/get_drift_spin_limit()
	if(steer_agility < VEHICLE_DRIFT_HEAVY_AGILITY && get_speed_mph() >= VEHICLE_DRIFT_HEAVY_MPH)
		return VEHICLE_DRIFT_SPIN_ANGLE * steer_agility / VEHICLE_DRIFT_HEAVY_AGILITY
	return VEHICLE_DRIFT_SPIN_ANGLE

/// A quick tap the other way, let go of before the next tile, catches the slide, and a drift is only held in Drive.
/// Returns TRUE if the drift is over.
/obj/vehicle/sealed/modular/proc/check_drift_caught()
	if(gear != VGEAR_DRIVE)
		straighten_drift()
		return TRUE
	if(steer_tap != -drift_dir || world.time > steer_tap_until || steer_run > VEHICLE_JUKE_TAP_CALLS)
		return FALSE
	// A key held against the slide is counter-steer, worked out tile by tile in plan_drift_step
	if(steer_hold == -drift_dir && world.time < steer_hold_until)
		return FALSE
	straighten_drift(span_notice("You catch the slide."))
	return TRUE

/**
 * Works out the next tile of a drift, as plan_steer_step does for a vehicle its tyres are steering. The nose points
 * drift_angle off the way the vehicle is actually going, and the path bends toward the nose by a share of that each
 * tile, which is what carries a drifting vehicle round the corner. On the throttle the angle swings toward
 * VEHICLE_DRIFT_ANGLE, further with the wheel wound into the slide and less, or through straight, with it wound against
 * it. A driver who lets go of the wheel has the caster swing it against the slide (get_wheel_rest), so a drift is only
 * held by steering into it. Loose ground lets it swing further. Off the throttle the rear tyres bite and it straightens.
 * Returns the plan with the new drift angle added on the end.
 */
/obj/vehicle/sealed/modular/proc/plan_drift_step()
	var/travel = get_nose_angle() - drift_angle
	var/slip = get_surface_slip()
	var/target = 0
	var/rate = VEHICLE_DRIFT_RECOVER
	if(is_drift_powered())
		var/steering = get_drift_steer()
		target = (VEHICLE_DRIFT_ANGLE + VEHICLE_DRIFT_STEER_ANGLE * max(0, steering) - VEHICLE_DRIFT_COUNTER_ANGLE * max(0, -steering)) * (1 + slip)
		rate = VEHICLE_DRIFT_RATE
	rate *= clamp(steer_agility, 0.5, 1.5)
	var/held = drift_angle * drift_dir
	var/bend = VEHICLE_DRIFT_BEND * (1 - 0.5 * slip)
	var/low = FLOOR(SIMPLIFY_DEGREES(travel + drift_angle * bend), VEHICLE_HEADING_STEP)
	var/best_miss
	var/list/best
	for(var/heading in list(low, low + VEHICLE_HEADING_STEP))
		var/option = angle2dir(SIMPLIFY_DEGREES(heading))
		var/step_x = (option & EAST) ? 1 : ((option & WEST) ? -1 : 0)
		var/step_y = (option & NORTH) ? 1 : ((option & SOUTH) ? -1 : 0)
		var/step_len = (step_x && step_y) ? SQRT_2 : 1
		var/angle = drift_dir * (held + clamp(target - held, -rate * step_len, rate * step_len))
		var/new_travel = travel + angle * bend * step_len
		var/miss_x = steer_err_x + sin(new_travel) * step_len - step_x
		var/miss_y = steer_err_y + cos(new_travel) * step_len - step_y
		var/miss = miss_x * miss_x + miss_y * miss_y
		if(isnull(best_miss) || miss < best_miss - 0.0001)
			best_miss = miss
			best = list(option, SIMPLIFY_DEGREES(new_travel + angle), miss_x, miss_y, 0, angle)
	steer_tap = 0
	return best

/**
 * One more tile of a drift: smoke, rubber on the ground, worn tyres and some speed lost, the more the further sideways
 * and half as much on the throttle. Too slow and the tyres bite. Swung too far and the vehicle spins out. Swung back
 * through straight with the wheel held against it on the throttle, the weight flicks it into a drift the other way;
 * otherwise the vehicle straightens out.
 */
/obj/vehicle/sealed/modular/proc/drift_tick()
	var/depth = drift_angle * drift_dir
	var/powered = is_drift_powered()
	var/scrub = VEHICLE_DRIFT_SCRUB * abs(sin(clamp(depth, -90, 90)))
	if(powered)
		scrub *= 0.5
	speed_frac = max(get_min_speed_frac(), speed_frac * (1 - scrub))
	wear_tyres(VEHICLE_DRIFT_WEAR)
	emit_tyre_smoke()
	lay_skid_marks()
	skid_effects()
	if(depth > get_drift_spin_limit())
		spin_out(drift_dir, "You swing the tail out too far and [src] spins out!")
		return
	if(get_speed_mph() < VEHICLE_HANDBRAKE_MPH)
		straighten_drift(span_notice("[src] slows and the tyres bite again."))
		return
	if(depth >= VEHICLE_DRIFT_EXIT_ANGLE)
		return
	if(powered && is_counter_steering() && -get_drift_steer() >= VEHICLE_DRIFT_TRANSITION)
		var/side = -drift_dir
		if(set_drift_angle(side * VEHICLE_DRIFT_KICK))
			drift_dir = side
			skid_effects(TRUE)
			tell_driver(span_notice("The weight swings across and [src] flicks into a drift the other way!"))
			return
	straighten_drift(span_notice("You straighten out of the drift."))

/// The tyres grip again and the body swings back in line with the way the vehicle is going, then onto a heading as usual
/obj/vehicle/sealed/modular/proc/straighten_drift(message)
	var/angle = drift_angle
	end_drift()
	steer_from = null
	steer_target = null
	steer_tap = 0
	if(angle)
		var/new_nose = SIMPLIFY_DEGREES(get_nose_angle() - angle)
		if(!get_hitbox_blocker(get_turf(src), new_nose))
			nose_angle = new_nose
			face_nose()
			lean_to_nose(2)
	if(message)
		tell_driver(message)

/// The tyres grip again
/obj/vehicle/sealed/modular/proc/end_drift()
	drift_dir = 0
	drift_angle = 0

/// Rubber left on the ground behind each rear tyre for the tile just crossed, laid along the way the vehicle is going
/obj/vehicle/sealed/modular/proc/lay_skid_marks()
	if(!isopenturf(loc))
		return
	var/step_x = (last_travel_dir & EAST) ? 1 : ((last_travel_dir & WEST) ? -1 : 0)
	var/step_y = (last_travel_dir & NORTH) ? 1 : ((last_travel_dir & SOUTH) ? -1 : 0)
	var/matrix/streak = matrix()
	streak.Scale(1, (step_x && step_y) ? SQRT_2 : 1)
	streak.Turn(get_nose_angle() - drift_angle)
	for(var/list/point in get_rear_wheel_points())
		var/obj/effect/decal/skid_mark/mark = emit_at(/obj/effect/decal/skid_mark, point)
		if(QDELETED(mark))
			continue
		mark.transform = streak
		// It runs back from where the tyre is now to where it was a tile ago
		mark.pixel_x -= step_x * 16
		mark.pixel_y -= step_y * 16

/// Every skid mark on the map, oldest first, so the oldest can be cleared once there are too many
GLOBAL_LIST_EMPTY(vehicle_skid_marks)

/// Rubber a drifting tyre burns onto the ground, which fades after a while. Only so many are kept on a tile and on the
/// map, the oldest going first, so however much anybody drifts they never pile up.
/obj/effect/decal/skid_mark
	name = "skid marks"
	desc = "Black streaks of tyre rubber burnt onto the ground."
	icon = 'icons/effects/vehicle_skid.dmi'
	icon_state = "skid"
	layer = ABOVE_NORMAL_TURF_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/decal/skid_mark/Initialize(mapload)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	var/on_tile = 0
	for(var/obj/effect/decal/skid_mark/other in loc)
		if(other != src)
			on_tile++
	if(on_tile >= VEHICLE_SKID_MARKS_PER_TILE)
		for(var/obj/effect/decal/skid_mark/other in loc)
			if(other != src)
				qdel(other)
				break
	GLOB.vehicle_skid_marks += src
	while(length(GLOB.vehicle_skid_marks) > VEHICLE_SKID_MARK_MAX)
		var/obj/effect/decal/skid_mark/oldest = GLOB.vehicle_skid_marks[1]
		GLOB.vehicle_skid_marks.Cut(1, 2)
		qdel(oldest)
	addtimer(CALLBACK(src, PROC_REF(fade_out)), VEHICLE_SKID_MARK_LIFE)

/obj/effect/decal/skid_mark/Destroy()
	GLOB.vehicle_skid_marks -= src
	return ..()

/obj/effect/decal/skid_mark/proc/fade_out()
	animate(src, alpha = 0, time = 3 SECONDS)
	QDEL_IN(src, 3 SECONDS)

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
	if(!steers_by_wheel() || gear != VGEAR_DRIVE || drift_dir || world.time < swerve_ready || world.time < spin_until)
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
	desc = "Pull the handbrake (Space). Turning at speed throws the tail out into a drift: stay on the gas to hold it, steer to open it up or close it down, pull again to kick it wider, and lift off or tap the other way to straighten up. With the wheel straight it is a skidding stop."
	button_icon_state = "handbrake"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 4
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/handbrake/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.handbrake_input(owner)
