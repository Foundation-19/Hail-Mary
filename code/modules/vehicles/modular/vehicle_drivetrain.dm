/**
 * Gearbox, pedal, brakes, revs and cruise control for modular vehicles.
 *
 * The lever moves through Park, Reverse, Neutral and Drive. A vehicle can't be driven in Park or Neutral,
 * and an idling engine keeps running either way.
 *
 * Holding a move key presses the accelerator. The pedal goes down a little further with each second the key is held, and
 * the engine's revs lag behind it like a flywheel. How hard the vehicle pulls follows the pedal, the gear and the grip,
 * and each tile's speed comes from the one before it by v^2 = u^2 + 2as, so a vehicle takes its time getting up to speed:
 * about 11 seconds from 0 to 60 mph for a pickup, under 6 for a highwayman. A tile a second is 10 mph. The pedal is progressive,
 * like a throttle in a low gear: a light touch asks for a crawl of about 5 mph (the slowest a vehicle goes, a tile every two
 * seconds) and a driver feathers it up from there, the speed it asks for growing with the square of the travel. Going back
 * on the pedal while rolling picks up at the speed the vehicle is doing. Let go and the
 * vehicle keeps rolling on its own momentum: rolling resistance, the air and, in gear, the engine drag it down, in Neutral
 * it coasts, and the brake key stops it quicker. An automatic box in Drive or Reverse with nobody on the pedal or the
 * brake idles along at a few mph, as a torque converter does. Cruise control holds a speed with no key held.
 *
 * Steering works like a car's, and the keys are the driver's own whichever way the sprite faces. Up is the accelerator
 * and down the brake (the other way about in Reverse), and left and right only turn the wheel. The wheel is an angle in
 * degrees: a held key winds the road wheels toward that side over time and letting go lets them straighten, the same
 * standing still or moving. How far they can turn shrinks with speed (35 degrees parked, half that at 50 mph), and the
 * nose swings every tile by the arc a car of that wheelbase takes at that angle, so the vehicle drives a smooth curve
 * and can't turn on the spot. Grip and mud cut the turn. The map is a grid, so with the wheels straight the nose is
 * drawn onto the nearest of the eight directions (a little play in the wheel is ignored) and a vehicle that stops sits
 * square on one, instead of drifting along at an angle that sends it off course. Steering is assisted the same way: let go
 * of the key partway through a turn, or just tap it, and the nose finishes the turn on the next of the eight directions
 * the way it was going, so 45 degree headings are one tap or a short hold away. The sprite leans the rest of the way
 * between the four it has. In Reverse the same wheel angle swings
 * the tail the way the wheels point.
 *
 * Automatic boxes pick their own gear, and a driver needs no lever for the everyday things: either pedal moves a
 * vehicle in Park into Drive or Reverse, and holding the brake once stopped swaps between Drive and Reverse. The box
 * shifts by the revs and the pedal like a real one: a light foot changes up early and settles into top gear to cruise,
 * a heavy one holds each gear near the redline, flooring it in a tall gear kicks it down one, and letting off it changes
 * down quietly as the vehicle slows, without flaring the revs. It holds each gear a moment after changing, so it never
 * hunts between two. A change takes a moment, the drive easing off while it goes in and the revs dropping to the new gear's.
 * The revs follow the road speed through the gear, and the engine's drag on the wheels grows with them.
 *
 * Manual boxes leave it all to the driver. The clutch is in for a moment each change, with no drive at all. They can
 * stall if they pull away in a tall gear, lug and pull weakly in a gear too tall for the speed, and are punished for
 * dropping into a gear that would spin the engine past its redline.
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
	/// The gear an automatic box is holding. It changes up and down by revs and pedal, one gear at a time, and holds each a moment so it never hunts
	var/auto_gear = 1
	/// When the box last changed gear, and until when that change is still going in
	var/shift_time = -1000
	var/shift_until = 0
	/// Whether the change going in is a manual one, with the clutch in and no drive at all
	var/shift_clutch = FALSE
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
	/// Where the road wheels point, in degrees from straight: negative is left, positive right. It follows the driver's keys over time
	var/wheel_angle = 0
	/// Which way the driver last turned the wheel (-1, 0 or 1), and until when they count as still holding it
	var/steer_hold = 0
	var/steer_hold_until = 0
	/// When the wheel was last brought up to date
	var/steer_time = 0
	/// When the driver of an automatic started holding the brake at a standstill, and when the key was last seen held
	var/flip_since = 0
	var/flip_seen = 0
	var/next_ui_push = 0
	/// Exactly where the nose points, in degrees clockwise from north. The vehicle's dir is this rounded to the nearest of the eight directions
	var/nose_angle
	/// The way the sprite faced and the nose angle it was last leant to, so a sprite swapped for the next facing turns on from where it was
	var/drawn_dir
	var/drawn_nose
	/// The angle the headlight cone was last turned to, so a cone swapped onto its next drawn direction turns on from where it was
	var/drawn_beam
	/// How far the path actually driven has fallen behind the path the nose asked for, in tiles
	var/steer_err_x = 0
	var/steer_err_y = 0
	/// The heading the nose was lined up on when the wheels were wound into a turn, or null when no turn is under way. Letting go finishes the turn on a heading past it
	var/steer_from
	/// The heading the nose is being brought onto with the wheels straight, or null once it is there
	var/steer_target
	/// The side (-1 or 1) of a steering key pressed whose notch hasn't turned the nose yet, and until when it waits for a tile to do it on
	var/steer_tap = 0
	var/steer_tap_until = 0
	/// How readily this vehicle turns: long, heavy ones swing their noses round more slowly
	var/steer_agility = 1
	/// How quickly this vehicle gets going compared with a car of its power: heavy trucks pull away slower, 1 is the norm
	var/accel_scale = 1
	/// The pull of the engine with the pedal on the floor, in shares of the top speed gained per second. Worked out from the top speed in recalculate_stats()
	var/accel_rate = 0
	/// Everyone shoving the vehicle along in Neutral, and when each last put a shoulder to it
	var/list/pushers
	/// Which way along the vehicle each of them is shoving: 1 for forward, -1 for back, 0 into its side
	var/list/push_signs
	/// When a shove last got the vehicle rolling. For a moment after, keeping it going takes less than starting it did
	var/last_shove_time = 0
	/// Set while the people pushing are being walked along with the vehicle, so their steps don't count as fresh shoves
	var/carrying_pushers = FALSE
	/// The people pushing who walk along with the step being made. The body brushing them as it turns is no crash.
	var/list/push_walkers
	var/rev_until = 0
	/// Engine revs, which chase whatever the pedal and wheels ask for rather than jumping to it
	var/rpm = 0
	var/rpm_time = 0
	var/coast_timer
	/// Set while the rolling loop is making the step, so the move isn't treated as the driver's
	var/inertia_step = FALSE
	/// Set while the rolling loop makes a step for a driver whose key is still down, because the key's repeat came late
	var/latched_step = FALSE
	/// Set while a shove makes the step, to the share of the top speed it pushes the vehicle at
	var/shove_speed = 0
	/// When the last step was meant to happen. Steps can only come on the server's ticks, so one that came late gives the lateness back to the next
	var/step_due = 0
	/// The gas or brake key the driver last pressed and when, so a late key repeat doesn't leave the vehicle coasting
	var/held_dir = 0
	var/held_time = 0
	var/next_engine_noise = 0
	/// The two sound channels the engine's clips take turns on, so the one playing can be retuned to the revs
	var/list/engine_channels
	var/engine_channel_index = 0
	/// The pitch and volume the engine's clips were last played or retuned at
	var/engine_frequency = 0
	var/engine_volume = 0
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
/// A driver who goes back on the pedal while rolling picks up where the speed already is, rather than asking for a crawl and slowing until the pedal catches up.
/obj/vehicle/sealed/modular/proc/get_pedal_after_step()
	if(pedal < VEHICLE_PEDAL_START)
		var/cap = gear == VGEAR_REVERSE ? get_reverse_cap() : get_forward_cap()
		return max(VEHICLE_PEDAL_START, min(1, sqrt(get_speed_fraction() / max(cap, 0.01))))
	var/seconds = clamp((world.time - last_drive_time) * 0.1, 0, VEHICLE_PEDAL_MAX_DT)
	return min(1, pedal + VEHICLE_PEDAL_RISE * seconds)

/// The share of the gear's speed a pedal this far down is asking for. The pedal is progressive: the first part of its travel
/// opens the throttle only a little, so low revs in a low gear is a crawl, and the speed comes on as it goes down.
/obj/vehicle/sealed/modular/proc/get_pedal_speed(amount)
	return clamp(amount, 0, 1) ** VEHICLE_PEDAL_CURVE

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
			return max(get_pedal_speed(get_pedal_after_step()) * get_reverse_cap(), get_min_speed_frac())
		if(VGEAR_DRIVE)
			var/cap = get_forward_cap()
			if(cruise_speed)
				return min(cruise_speed, cap)
			if(!pedal_down)
				return get_creep_target()
			return min(cap, max(get_pedal_speed(get_pedal_after_step()) * cap, get_min_speed_frac()))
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
		// An engine drags harder the faster it is spun, and a torque converter only passes some of that on
		var/engine_brake = VEHICLE_ENGINE_BRAKE * get_gear_pull() * get_rpm() / VEHICLE_REDLINE_RPM
		if(!manual_mode)
			engine_brake *= VEHICLE_CONVERTER_BRAKE
		loss += engine_brake
	var/braking = world.time < brake_until
	if(braking || !driver_amount())
		var/turf/ground = get_turf(src)
		loss += VEHICLE_BRAKE_DECEL * (braking ? 1 : 0.5) * get_brake_efficiency() / (ground ? get_terrain_drag(ground) : 1)
	return loss

/**
 * The speed share the next tile is driven at: a build up while the pedal asks for more, and a slow down when it asks for less.
 *
 * A tile is a known distance, so the speed at its end follows from the one at its start as v^2 = u^2 + 2as. The pull
 * comes from the pedal, the gear, the revs and the grip, and fades as the speed reaches the one the pedal is asking for.
 * Leaving a standstill, a light pedal pulls away gently: a tap on the pedal is a walking-pace crawl of about 5 mph for the first tile.
 * An automatic box picks its gear for the tile first. While a gear is going in the drive eases off, or stops altogether
 * with a manual's clutch in, for the share of the tile the change takes. A manual box in too tall a gear lugs and pulls weakly.
 */
/obj/vehicle/sealed/modular/proc/get_next_speed_frac(pedal_down = TRUE)
	update_auto_gear()
	var/target = get_speed_target(pedal_down)
	var/current = get_speed_fraction()
	if(target > current)
		var/throttle = pedal_down ? clamp(get_pedal_after_step(), 0, 1) ** VEHICLE_THROTTLE_CURVE : (cruise_speed ? 0.6 : VEHICLE_CREEP_THROTTLE)
		var/ratio = current / (target * VEHICLE_LIMITER_MARGIN)
		var/pull = accel_rate * get_gear_pull() * get_torque_factor() * throttle * (0.25 + 0.75 * get_drive_traction()) * max(0, 1 - ratio * ratio)
		if(manual_mode && current > 0 && gear == VGEAR_DRIVE)
			pull *= clamp(get_wheel_rpm() / VEHICLE_LUG_RPM, VEHICLE_LUG_MIN, 1)
		var/shift_left = shift_until - world.time
		if(shift_left > 0)
			var/tile_time = movedelay / max(current, get_min_speed_frac())
			var/kept = shift_clutch ? 0 : VEHICLE_SHIFT_PULL
			pull *= 1 - (1 - kept) * min(1, shift_left / tile_time)
		// Asked for more pull than they can grip, the driven wheels spin and the rest of it goes up in smoke
		drive_force = get_pull_g(pull)
		var/grip_kept = get_launch_grip()
		pull *= grip_kept
		wheelspin = 1 - grip_kept
		var/new_speed = max(sqrt(current * current + 0.2 * movedelay * pull), get_min_speed_frac())
		if(new_speed >= target * 0.985)
			return target
		return new_speed
	drive_force = 0
	wheelspin = 0
	var/squared = current * current - get_decel() * movedelay * movedelay / (50 * VEHICLE_METERS_PER_TILE)
	return max(target, sqrt(max(0, squared)))

/// The revs the wheels would turn the engine at through a gear at a speed share. They are in proportion to the road
/// speed, so a gear too tall for the speed would take the engine below idle, and one too low for it past the redline.
/obj/vehicle/sealed/modular/proc/get_wheel_rpm(number, speed)
	if(isnull(number))
		number = get_gear_number()
	if(isnull(speed))
		speed = get_speed_fraction()
	var/cap = gear == VGEAR_REVERSE ? get_reverse_cap() : (number ? gear_caps[number] : 0)
	if(cap <= 0)
		return 0
	. = VEHICLE_GEAR_TOP_RPM * speed / cap
	if(gear != VGEAR_REVERSE && number == length(gear_caps))
		. /= VEHICLE_TOP_GEAR_RPM_RELIEF

/// The revs an automatic changes up at for a pedal this far down: early and gentle with a light foot, late with a heavy one
/obj/vehicle/sealed/modular/proc/get_upshift_rpm(amount)
	amount = clamp(isnull(amount) ? pedal : amount, 0, 1)
	return VEHICLE_UPSHIFT_RPM_LIGHT + (VEHICLE_UPSHIFT_RPM_FULL - VEHICLE_UPSHIFT_RPM_LIGHT) * amount * amount

/// The revs an automatic changes down at for a pedal this far down. Low with the pedal up, so it drops gears without
/// flaring the revs as it slows. Higher with the pedal down, so flooring it at a low speed in a tall gear kicks it down.
/obj/vehicle/sealed/modular/proc/get_downshift_rpm(amount)
	amount = clamp(isnull(amount) ? pedal : amount, 0, 1)
	return VEHICLE_DOWNSHIFT_RPM_LIGHT + (VEHICLE_DOWNSHIFT_RPM_FULL - VEHICLE_DOWNSHIFT_RPM_LIGHT) * amount * amount

/// The gear an automatic would settle in at this speed and pedal: the lowest one that isn't revving past its upshift point
/obj/vehicle/sealed/modular/proc/get_natural_gear(amount)
	var/speed = get_speed_fraction()
	var/limit = get_upshift_rpm(amount)
	for(var/index in 1 to length(gear_caps))
		if(get_wheel_rpm(index, speed) <= limit)
			return index
	return length(gear_caps)

/**
 * An automatic box picks its gear for the next tile from the revs and the pedal, the way a real one does.
 *
 * It changes up once the revs pass the upshift point for the pedal and down once they fall below the downshift point,
 * one gear at a time, and holds a gear for VEHICLE_SHIFT_SETTLE after a change. The downshift point is always under
 * half the upshift point, and with the stock ratios a change moves the revs by no more than a factor of two, so the gear
 * a change lands in is never one it wants straight out of again: the box can't hunt between two gears however the speed
 * wavers through turns and rough ground. It only skips the wait to change up if the engine is about to hit the redline.
 */
/obj/vehicle/sealed/modular/proc/update_auto_gear()
	if(!has_transmission || manual_mode || gear != VGEAR_DRIVE)
		return
	var/speed = get_speed_fraction()
	var/top = length(gear_caps)
	if(speed <= 0)
		auto_gear = 1
		return
	auto_gear = clamp(auto_gear, 1, top)
	var/revs = get_wheel_rpm(auto_gear, speed)
	var/forced = auto_gear < top && revs > VEHICLE_REDLINE_RPM * VEHICLE_FORCED_UPSHIFT
	if(!forced && world.time < shift_time + VEHICLE_SHIFT_SETTLE)
		return
	if(auto_gear < top && (forced || revs > get_upshift_rpm()))
		auto_gear++
		begin_shift()
	else if(auto_gear > 1 && revs < get_downshift_rpm())
		auto_gear--
		begin_shift()

/// A gear is going in: the drive eases off, or with a manual's clutch in stops, for a moment, and the revs swing to the new gear's
/obj/vehicle/sealed/modular/proc/begin_shift(clutch = FALSE)
	shift_time = world.time
	shift_clutch = clutch
	if(get_speed_fraction() > 0)
		shift_until = world.time + (clutch ? VEHICLE_CLUTCH_TIME : VEHICLE_SHIFT_TIME)
	else
		shift_until = 0

/// Whether a change of gear is still going in
/obj/vehicle/sealed/modular/proc/is_shifting()
	return world.time < shift_until

/// The gear number a driving vehicle is in, or 0 for anything else
/obj/vehicle/sealed/modular/proc/get_gear_number()
	if(gear != VGEAR_DRIVE)
		return 0
	return manual_mode ? manual_gear : clamp(auto_gear, 1, length(gear_caps))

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
	return manual_mode ? "[manual_gear]" : "D[get_gear_number()]"

/**
 * The revs the engine is being pulled toward. In gear the wheels turn it in proportion to the road speed. An automatic's
 * torque converter lets the pedal rev it up ahead of slow wheels. A manual's driver slips the clutch to pull away, but
 * once the clutch is out a gear too tall for the speed drags the revs down and lugs the engine. A rev holds it high.
 */
/obj/vehicle/sealed/modular/proc/get_target_rpm()
	var/target = VEHICLE_IDLE_RPM
	var/wheel_rpm = 0
	if(has_transmission && get_speed_fraction() > 0 && (gear == VGEAR_DRIVE || gear == VGEAR_REVERSE))
		wheel_rpm = get_wheel_rpm()
		target = max(target, wheel_rpm)
	if(!manual_mode)
		target = max(target, VEHICLE_IDLE_RPM + (VEHICLE_REDLINE_RPM * VEHICLE_CONVERTER_RPM - VEHICLE_IDLE_RPM) * pedal)
	else if(wheel_rpm < VEHICLE_IDLE_RPM)
		target = max(target, VEHICLE_IDLE_RPM + (VEHICLE_REDLINE_RPM * VEHICLE_CLUTCH_SLIP_RPM - VEHICLE_IDLE_RPM) * pedal)
	if(world.time < rev_until)
		target = max(target, VEHICLE_REDLINE_RPM * 0.75)
	return clamp(target, VEHICLE_IDLE_RPM, VEHICLE_REDLINE_RPM)

/// Lets the revs catch up with the time that has passed. They climb fast and drop slower, like a flywheel, and swing
/// quickly to the new gear's while one goes in.
/obj/vehicle/sealed/modular/proc/settle_rpm()
	var/seconds = rpm_time ? clamp((world.time - rpm_time) * 0.1, 0, 2) : 2
	rpm_time = world.time
	var/target = get_target_rpm()
	var/shifting = is_shifting()
	if(rpm < target)
		rpm = min(target, rpm + (shifting ? VEHICLE_RPM_SHIFT : VEHICLE_RPM_RISE) * seconds)
	else
		rpm = max(target, rpm - (shifting ? VEHICLE_RPM_SHIFT : VEHICLE_RPM_FALL) * seconds)

/// Engine revs per minute: nothing when off, idling in Park or Neutral, climbing with the pedal and with speed through each gear
/obj/vehicle/sealed/modular/proc/get_rpm()
	if(!engine_on)
		return 0
	settle_rpm()
	return clamp(round(rpm), VEHICLE_IDLE_RPM, VEHICLE_REDLINE_RPM)

/**
 * With nobody at the wheel the lever is left as the driver had it, the way a real gearbox is: Neutral stays Neutral so
 * the vehicle can be pushed, and a manual box stays in its gear. Only an automatic left in Drive or Reverse goes into Park,
 * or into Neutral to roll to a stop if it is going too fast for that. The engine is left idling.
 */
/obj/vehicle/sealed/modular/proc/park_unattended(mob/user)
	cancel_cruise()
	pedal = 0
	if(!has_transmission)
		speed_frac = 0
		return
	if(gear == VGEAR_PARK || gear == VGEAR_NEUTRAL || manual_mode)
		if(user && gear == VGEAR_NEUTRAL)
			to_chat(user, span_notice("You leave [src] in Neutral."))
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
	// The lever and the steering wheel are separate things: a driver backing out of a turn keeps the wheel where it is
	forget_steer_path()
	gear = new_gear
	if(new_gear == VGEAR_DRIVE)
		// Put into Drive on the move, the box picks up in the gear that suits the speed rather than first
		auto_gear = get_natural_gear()
		manual_gear = auto_gear
		begin_shift(manual_mode)
	if(new_gear == VGEAR_DRIVE || new_gear == VGEAR_REVERSE)
		addtimer(CALLBACK(src, PROC_REF(start_creep)), VEHICLE_CREEP_DELAY, TIMER_UNIQUE | TIMER_OVERRIDE)
	if(!silent)
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
		if(user)
			to_chat(user, span_notice("You shift into [get_gear_name()]."))
	if(new_gear == VGEAR_DRIVE && !engine_on)
		try_bump_start(user)
	return TRUE

/// The engine rolling the vehicle in gear would turn over, or null: a working engine fired by a spark, which an electric
/// motor and a team of animals are not
/obj/vehicle/sealed/modular/proc/get_bump_start_engine()
	if(!has_transmission)
		return null
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		if(engine.needs_ignition)
			return engine

/**
 * Bump-starting. A manual box dropped into gear while the vehicle rolls forward turns the engine over with the wheels
 * instead of the starter, so a flat battery doesn't matter. It takes a fair pace, VEHICLE_BUMP_START_MPH, which a crowd
 * pushing it in Neutral can reach, and the engine still needs fuel and the key. Rolling slower, the gear only bites and
 * brings the vehicle up short. An automatic box can't do it. Returns TRUE if the engine caught.
 */
/obj/vehicle/sealed/modular/proc/try_bump_start(mob/user)
	if(engine_on || towed_by || get_speed_fraction() <= 0 || is_rolling_backwards())
		return FALSE
	var/datum/vehicle_part/engine/engine = get_bump_start_engine()
	if(!engine)
		return FALSE
	if(!manual_mode)
		if(user)
			to_chat(user, span_warning("An automatic box won't turn a dead engine over. Only a manual can be bump-started."))
		return FALSE
	if(get_speed_mph() < VEHICLE_BUMP_START_MPH)
		visible_message(span_warning("[src] lurches to a stop as the gear bites. It wasn't rolling fast enough to turn the engine over."))
		playsound(src, 'sound/effects/clangsmall1.ogg', 30, TRUE)
		come_to_rest()
		return FALSE
	var/failure
	if(key_type && !is_key(inserted_key))
		failure = "there's no key in to fire it"
	else if(engine.overheated)
		failure = "it is too hot to fire"
	else if(!engine.get_usable_fuel())
		failure = "it is out of fuel"
	if(failure)
		visible_message(span_warning("[src] judders to a stop as the gear bites and the engine turns over, but [failure]."))
		come_to_rest()
		return FALSE
	speed_frac *= VEHICLE_BUMP_START_JOLT
	fire_up_engine(engine)
	visible_message(span_notice("[src] jolts as the gear bites, and the engine coughs into life!"))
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
	var/over_revved = speed > 0 && get_wheel_rpm(number, speed) > VEHICLE_REDLINE_RPM * VEHICLE_OVERREV_RPM_RATIO
	manual_gear = number
	begin_shift(TRUE)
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
	if(gear == VGEAR_DRIVE)
		if(manual_mode)
			manual_gear = clamp(auto_gear, 1, length(gear_caps))
		else
			auto_gear = manual_gear
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	if(user)
		to_chat(user, span_notice("The gearbox is now [manual_mode ? "manual. Pull away in a low gear or it will stall" : "automatic"]."))
	return manual_mode

//Brakes, cruise control and rolling

/// The driver stands on the brake: the pedal comes up and cruise control lets go
/obj/vehicle/sealed/modular/proc/brake_input(mob/user)
	pedal = 0
	held_dir = 0
	brake_until = world.time + VEHICLE_BRAKE_HOLD
	// Let off the brake and an automatic box in gear starts to idle along again
	addtimer(CALLBACK(src, PROC_REF(start_creep)), VEHICLE_BRAKE_HOLD + VEHICLE_CREEP_DELAY, TIMER_UNIQUE | TIMER_OVERRIDE)
	cancel_cruise(user, "You touch the brake and cruise control lets go.")
	if(user && manual_mode && get_speed_fraction() <= 0 && gear == VGEAR_DRIVE && world.time > last_blocker_message + 20)
		last_blocker_message = world.time
		to_chat(user, span_notice("The vehicle stays put. Shift into Reverse to back up."))

/// The driver of an automatic keeps the brake held down. Once the vehicle has been stopped under it for a moment the
/// box takes that as wanting to go the other way and swaps between Drive and Reverse, so the same key becomes the gas.
/// It is one smooth motion, as a driver backing out of a space would make it: the foot comes off the brake, the lever
/// clunks over and the wheel stays where it was, with the dashboard showing the gear rather than a line in the chat.
/obj/vehicle/sealed/modular/proc/hold_brake_at_standstill(mob/user)
	if(!has_transmission || manual_mode || get_speed_fraction() > 0 || (gear != VGEAR_DRIVE && gear != VGEAR_REVERSE))
		flip_since = 0
		return
	var/now = world.time
	if(!flip_since || now > flip_seen + VEHICLE_FLIP_GRACE)
		flip_since = now
	flip_seen = now
	if(now < flip_since + VEHICLE_FLIP_DELAY)
		return
	flip_since = 0
	var/new_gear = gear == VGEAR_DRIVE ? VGEAR_REVERSE : VGEAR_DRIVE
	var/error = get_shift_blocker(new_gear)
	if(error)
		if(user && now > last_blocker_message + 20)
			last_blocker_message = now
			to_chat(user, span_warning(error))
		return
	if(!set_gear(new_gear, user, TRUE))
		return
	// The key held is the gas now, so the brake lets go at once rather than dragging on the first tile
	brake_until = 0
	playsound(src, 'sound/machines/click.ogg', 15, TRUE)
	push_driver_ui()

/// An automatic box in Park takes the first pedal the driver touches as the direction they want: gas for Drive, the other
/// pedal for Reverse. Returns TRUE if it went into gear.
/obj/vehicle/sealed/modular/proc/engage_from_park(mob/user, direction)
	if(!has_transmission || manual_mode || gear != VGEAR_PARK || !engine_on || towed_by)
		return FALSE
	var/new_gear
	if(direction & NORTH)
		new_gear = VGEAR_DRIVE
	else if(direction & SOUTH)
		new_gear = VGEAR_REVERSE
	if(!new_gear || !set_gear(new_gear, user, TRUE))
		return FALSE
	playsound(src, 'sound/machines/click.ogg', 15, TRUE)
	push_driver_ui()
	return TRUE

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
	coast_timer = addtimer(CALLBACK(src, PROC_REF(coast_tick)), max(world.tick_lag, wait), TIMER_STOPPABLE)

/// The vehicle has stopped dead: nothing is rolling it on
/obj/vehicle/sealed/modular/proc/come_to_rest()
	if(coast_timer)
		deltimer(coast_timer)
		coast_timer = null
	speed_frac = 0
	pedal = 0
	held_dir = 0
	auto_gear = 1
	shift_until = 0
	drive_force = 0
	wheelspin = 0
	end_drift()
	forget_steer_path()
	// Stopped on the brake, the driver may be about to back out of the turn they are in, so the vehicle stays at the angle
	// it stopped at until they leave it standing
	if(world.time < brake_until && steers_by_wheel())
		addtimer(CALLBACK(src, PROC_REF(settle_at_rest)), VEHICLE_BRAKE_HOLD + 1, TIMER_UNIQUE | TIMER_OVERRIDE)
		return
	align_to_tile()

/// A vehicle that stopped on the brake squares up once the driver is off the brake and it is still standing
/obj/vehicle/sealed/modular/proc/settle_at_rest()
	if(QDELETED(src) || get_speed_fraction() > 0 || coast_timer)
		return
	// Still on the brake, or the box has just swapped direction under the key and the first step the other way is coming
	var/wait = max(brake_until, flip_seen + VEHICLE_FLIP_GRACE + 1) - world.time
	if(wait > 0)
		addtimer(CALLBACK(src, PROC_REF(settle_at_rest)), wait, TIMER_UNIQUE | TIMER_OVERRIDE)
		return
	align_to_tile()

/// A vehicle that has stopped settles square onto the nearest of the eight directions, as a driver would park it, rather
/// than sitting at an angle the map can't show
/obj/vehicle/sealed/modular/proc/align_to_tile()
	if(!steers_by_wheel())
		return
	var/nose = get_nose_angle()
	var/aligned = SIMPLIFY_DEGREES(round(nose, VEHICLE_ALIGN_STEP))
	if(aligned == nose)
		return
	nose_angle = aligned
	face_nose()
	lean_to_nose(2)

/// The vehicle has run into something
/obj/vehicle/sealed/modular/proc/crash_stop()
	var/mph = get_speed_mph()
	var/impact_dir = last_bump_dir || last_travel_dir
	last_bump_dir = null
	cancel_cruise(get_driver(), "Cruise control cuts out.")
	come_to_rest()
	if(collision_handled)
		collision_handled = FALSE
		return
	crash_impact(mph, impact_dir)

/// Called when no key has moved the vehicle for a moment. Lets it roll on a tile, slowing as it goes, or holds it at its cruise speed.
/obj/vehicle/sealed/modular/proc/coast_tick()
	coast_timer = null
	if(QDELETED(src))
		return
	var/mob/living/driver = get_driver()
	var/driven = is_key_latched(driver)
	if(!driven)
		pedal = 0
	if(cruise_speed && (!driver || driver.incapacitated() || !engine_on || gear != VGEAR_DRIVE))
		cancel_cruise(driver, "Cruise control cuts out.")
	if(!isturf(loc) || !last_travel_dir || towed_by || zoomed || functional_wheels < min_functional_wheels)
		come_to_rest()
		return
	var/wait = get_step_wait()
	if(wait > 0)
		schedule_coast(wait)
		return
	var/next_frac = get_next_speed_frac(!driven)
	if(next_frac < get_min_speed_frac())
		come_to_rest()
		return
	update_cruise_pedal()
	var/attempted_from = lastmove
	var/moved
	if(driven)
		latched_step = TRUE
		moved = vehicle_move(get_latched_dir())
		latched_step = FALSE
	else
		inertia_step = TRUE
		moved = vehicle_move(last_travel_dir)
		inertia_step = FALSE
	if(!moved && lastmove == attempted_from)
		schedule_coast(1)

/// Whether the driver's gas key was down a moment ago and its next repeat simply hasn't arrived. Key repeats come unevenly
/// over a laggy connection, and a vehicle that coasted in the gaps would lurch, lose speed and drop its turns.
/obj/vehicle/sealed/modular/proc/is_key_latched(mob/living/driver)
	if(!held_dir || !driver || cruise_speed || !steers_by_wheel() || world.time > held_time + VEHICLE_HOLD_LATCH)
		return FALSE
	if(driver.incapacitated() || get_drive_blocker())
		return FALSE
	return is_gas_key(held_dir)

/// The direction a latched key drives in: the gas key and, while the wheel is still being held, the way it was turned
/obj/vehicle/sealed/modular/proc/get_latched_dir()
	var/turning = world.time < steer_hold_until ? steer_hold : 0
	return held_dir | (turning > 0 ? EAST : (turning < 0 ? WEST : 0))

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

/// Why the vehicle can't be shoved along right now, or null if it can
/obj/vehicle/sealed/modular/proc/get_push_blocker()
	if(!isturf(loc))
		return "[src] has nowhere to roll."
	if(gear == VGEAR_PARK)
		return "[src] is in Park and the wheels are locked. Somebody at the wheel has to put it in Neutral first."
	if(gear != VGEAR_NEUTRAL)
		return "[src] is in gear and the engine holds it still. It would have to be in Neutral."
	if(towed_by)
		return "[src] is hitched to [towed_by]."
	if(functional_wheels < min_functional_wheels)
		return "There aren't enough working wheels to roll it."
	if(world.time < brake_until)
		return "Somebody inside is standing on the brake."

/// Whether somebody is in a state to push: on their feet, outside the vehicle and with their wits about them
/obj/vehicle/sealed/modular/proc/can_push(mob/living/pusher)
	return isliving(pusher) && isturf(pusher.loc) && !is_occupant(pusher) && !pusher.incapacitated() && CHECK_MOBILITY(pusher, MOBILITY_STAND)

/// How hard somebody pushes, as the vehicle mass they could keep rolling on flat ground by themselves: Strength, their
/// build and power armor all count, and it fades as they tire
/obj/vehicle/sealed/modular/proc/get_push_strength(mob/living/pusher)
	. = VEHICLE_PUSH_CAPACITY * clamp(1 + (pusher.special_s - SPECIAL_DEFAULT_ATTR_VALUE) * VEHICLE_PUSH_STRENGTH_STEP, 0.4, 2)
	if(pusher.mob_size >= MOB_SIZE_LARGE)
		. *= 2
	else if(pusher.mob_size == MOB_SIZE_SMALL)
		. *= 0.4
	else if(pusher.mob_size < MOB_SIZE_SMALL)
		. *= 0.1
	if(wears_power_armor(pusher))
		. *= VEHICLE_PUSH_POWER_ARMOR
	. *= clamp(1 - pusher.getStaminaLoss() / 200, 0.3, 1)

/// How much pushing it takes to roll the vehicle onto a turf: its weight, made harder by soft ground, flat tyres and
/// broken wheels, and harder again to get it going from a standstill than to keep it going
/obj/vehicle/sealed/modular/proc/get_push_load(turf/ground, rolling)
	. = total_mass * get_terrain_drag(ground)
	. *= 1 + average_deflation * VEHICLE_FLAT_DRAG * 2
	if(functional_wheels > 0 && wheel_count > functional_wheels)
		. *= wheel_count / functional_wheels
	if(!rolling)
		. *= VEHICLE_PUSH_BREAKAWAY

/// Whether the vehicle still has way on it, from a shove a moment ago or from being driven, so it takes less to keep going
/obj/vehicle/sealed/modular/proc/is_push_rolling()
	return get_speed_fraction() > 0 || (last_shove_time && world.time <= last_shove_time + VEHICLE_PUSH_DELAY + VEHICLE_PUSH_WINDOW)

/// Whether somebody is right up against the body, on any of the tiles it lies across
/obj/vehicle/sealed/modular/proc/is_touching_body(mob/living/pusher, list/body)
	if(!isturf(pusher.loc))
		return FALSE
	for(var/turf/tile as anything in body || get_body_tile_set())
		if(tile.z == pusher.z && get_dist(pusher, tile) <= 1)
			return TRUE
	return FALSE

/// Which end of the body somebody stands at: 1 behind it, -1 in front of it, 0 alongside. Measured along the way the
/// nose points, so it holds for a vehicle left at an angle.
/obj/vehicle/sealed/modular/proc/get_push_end(mob/living/pusher)
	var/turf/front = get_turf(src)
	if(!front)
		return 0
	var/nose = peek_nose_angle()
	var/along = (pusher.x - front.x) * sin(nose) + (pusher.y - front.y) * cos(nose)
	if(along >= 0.7)
		return -1
	if(along <= 0.3 - get_body_tiles())
		return 1
	return 0

/// Which way along the vehicle somebody pushes it: 1 forward, -1 back, or 0 into its side. From either end it is away
/// from them. From the side it is whichever way they angle the push, or neither if they push straight in.
/obj/vehicle/sealed/modular/proc/get_push_sign(mob/living/pusher, contact, key)
	var/end = get_push_end(pusher)
	if(end)
		return end
	if(key == contact)
		return 0
	var/angle = abs(get_steer_angle(key, dir))
	return angle < 90 ? 1 : (angle > 90 ? -1 : 0)

/// Drops somebody from the crowd pushing the vehicle
/obj/vehicle/sealed/modular/proc/drop_pusher(mob/living/pusher)
	LAZYREMOVE(pushers, pusher)
	LAZYREMOVE(push_signs, pusher)
	if(!QDELETED(pusher))
		UnregisterSignal(pusher, COMSIG_MOB_CLIENT_PRE_MOVE)

/// Everyone still pushing: they shoved within VEHICLE_PUSH_WINDOW, are still up against the body and can still push.
/// Anyone else drops out of the crowd.
/obj/vehicle/sealed/modular/proc/get_active_pushers()
	RETURN_TYPE(/list)
	. = list()
	if(!LAZYLEN(pushers))
		return
	var/list/body = get_body_tile_set()
	for(var/mob/living/pusher as anything in pushers.Copy())
		if(QDELETED(pusher) || world.time > pushers[pusher] + VEHICLE_PUSH_WINDOW || !can_push(pusher) || !is_touching_body(pusher, body))
			drop_pusher(pusher)
			continue
		. += pusher

/// How many people are pushing the vehicle together right now
/obj/vehicle/sealed/modular/proc/get_pusher_count()
	return length(get_active_pushers())

/// The crowd pushing the vehicle, added up: list(force pushing it forward, force pushing it back, force pushing into its sides)
/obj/vehicle/sealed/modular/proc/get_push_crowd()
	RETURN_TYPE(/list)
	var/list/crowd = list(0, 0, 0)
	for(var/mob/living/pusher as anything in get_active_pushers())
		var/force = get_push_strength(pusher)
		switch(LAZYACCESS(push_signs, pusher))
			if(1)
				crowd[1] += force
			if(-1)
				crowd[2] += force
			else
				crowd[3] += force
	return crowd

/// Tells somebody pushing why it isn't going, now and then rather than on every shove
/obj/vehicle/sealed/modular/proc/tell_pusher(mob/living/pusher, message)
	if(world.time <= last_blocker_message + 20)
		return
	last_blocker_message = world.time
	to_chat(pusher, span_warning(message))

/// What somebody is told when the crowd can't shift the vehicle: roughly how many more like them it would take, and why
/obj/vehicle/sealed/modular/proc/get_push_shortfall_text(mob/living/pusher, load, force, rolling, turf/ground)
	var/more = max(1, CEILING((load - force) / max(get_push_strength(pusher), 1), 1))
	var/helpers = more == 1 ? "one more person" : "about [more] more people"
	if(!rolling && load / VEHICLE_PUSH_BREAKAWAY <= force)
		. = "[src] rocks on its wheels but won't get going. Getting it rolling takes more than keeping it rolling: [helpers] would do it."
	else
		. = "[src] won't budge[LAZYLEN(pushers) > 1 ? " even with all of you pushing" : ""]. It would take [helpers] pushing as hard as you."
	if(get_terrain_drag(ground) > 1.2)
		. += " The soft ground is holding its wheels."
	if(average_deflation > 0.3)
		. += " Its flat tyres drag."
	if(functional_wheels > 0 && wheel_count > functional_wheels)
		. += " A broken wheel is dragging."

/**
 * Somebody puts their shoulder to the vehicle in Neutral. Returns TRUE if it rolled.
 *
 * contact is the way they lean into the body and key the way they push, the same unless they angle the push. From
 * behind or in front they push it along its length away from them, and an angled push turns the road wheels so they
 * can steer it. From the side they help it along whichever way it is going, or angle the push to choose the way.
 * Everyone pushing together within VEHICLE_PUSH_WINDOW adds up, less those pushing against the rest. A person of
 * ordinary Strength keeps VEHICLE_PUSH_CAPACITY of vehicle rolling on flat ground. Getting it going from a standstill
 * takes VEHICLE_PUSH_BREAKAWAY times that, and mud, flat tyres and broken wheels more again. Each shove rolls it a tile
 * at a walking pace, quicker the more the crowd has to spare, and tires everyone pushing.
 */
/obj/vehicle/sealed/modular/proc/push_along(mob/living/pusher, contact, key)
	if(!key)
		key = contact
	var/blocker = get_push_blocker()
	if(blocker)
		tell_pusher(pusher, blocker)
		return FALSE
	var/sign = get_push_sign(pusher, contact, key)
	LAZYSET(pushers, pusher, world.time)
	LAZYSET(push_signs, pusher, sign)
	var/list/crowd = get_push_crowd()
	if(!(pusher in pushers))
		return FALSE
	var/net = crowd[1] - crowd[2]
	var/travel = net > 0 ? 1 : (net < 0 ? -1 : 0)
	if(!travel)
		if(crowd[1])
			tell_pusher(pusher, "You are all pushing against each other.")
			return FALSE
		// Pushed only from the side, it goes on the way it was rolling, or forward
		travel = (is_push_rolling() && is_rolling_backwards()) ? -1 : 1
	if(sign && sign != travel)
		tell_pusher(pusher, "You are pushing against the others.")
	var/push_dir = travel > 0 ? dir : turn(dir, 180)
	// Leaning on the front or back at an angle turns the wheels that way. Going backwards the tail goes the way the wheels point.
	if(sign == travel && key != contact && get_push_end(pusher))
		var/side = get_steer_angle(key, contact) > 0 ? 1 : -1
		hold_wheel(travel > 0 ? side : -side, FALSE)
	var/turf/ground = get_step(src, push_dir)
	var/rolling = is_push_rolling()
	var/force = abs(net) + crowd[3]
	var/load = get_push_load(ground, rolling)
	if(load > force)
		tell_pusher(pusher, get_push_shortfall_text(pusher, load, force, rolling, ground))
		return FALSE
	var/push_interval = VEHICLE_PUSH_DELAY * (1 - 0.3 * (1 - load / force))
	// A shove waits for the last step to be over as well, slowed by rough ground or rolling on from the last shove, so it never cuts a slide short
	if(world.time < lastmove + push_interval || get_step_wait() > 0)
		return FALSE
	var/strain = VEHICLE_PUSH_STAMINA * max(0.25, load / force)
	for(var/mob/living/helper as anything in pushers)
		helper.adjustStaminaLoss(strain)
	// However weak its engine, the vehicle crosses the tile at the pace of the push. The speed it is left with is that pace
	// as a share of its own top speed.
	var/real_delay = movedelay
	movedelay = min(real_delay, push_interval)
	var/shove = movedelay / push_interval
	speed_frac = shove
	last_drive_time = world.time
	last_drive_delay = 0
	last_travel_dir = push_dir
	inertia_step = TRUE
	shove_speed = shove
	. = vehicle_move(push_dir)
	shove_speed = 0
	inertia_step = FALSE
	movedelay = real_delay
	if(!.)
		last_shove_time = 0
		come_to_rest()
		return FALSE
	last_shove_time = world.time
	return TRUE

/// The people pushing who would walk along with the vehicle as it rolls the way given, 1 forward or -1 back: everyone
/// up against the body bar those in its way, pushing against it
/obj/vehicle/sealed/modular/proc/get_walking_pushers(travel)
	if(!LAZYLEN(pushers))
		return null
	. = list()
	for(var/mob/living/pusher as anything in get_active_pushers())
		if(LAZYACCESS(push_signs, pusher) != -travel)
			. += pusher

/// Walks the people pushing a step along with the vehicle, so they keep their shoulders to it rather than having to catch
/// it up. Whoever can't take the step is left behind.
/obj/vehicle/sealed/modular/proc/walk_pushers(list/walkers, direction, glide)
	if(!LAZYLEN(walkers))
		return
	carrying_pushers = TRUE
	// Somebody stepping into a tile another walker is about to leave gets a second go once that one has moved
	var/list/left = walkers.Copy()
	for(var/attempt in 1 to 2)
		for(var/mob/living/walker as anything in left.Copy())
			if(QDELETED(walker) || !isturf(walker.loc))
				left -= walker
				continue
			var/facing = walker.dir
			if(walker.Move(get_step(walker, direction), direction, glide))
				left -= walker
			walker.setDir(facing)
	carrying_pushers = FALSE

/// The way somebody pressing a direction leans into the body, or 0 if the key leads away from it. A diagonal key from
/// behind, in front or beside the body leans into it along one side of the diagonal and angles the push along the other.
/obj/vehicle/sealed/modular/proc/get_push_contact(mob/living/pusher, direction, list/body)
	if(direction & (direction - 1))
		for(var/part in list(direction & (NORTH | SOUTH), direction & (EAST | WEST)))
			if(body[get_step(pusher, part)])
				return part
	if(body[get_step(pusher, direction)])
		return direction
	return 0

/// Starts listening to somebody's movement keys, so a key pressed toward or across the body pushes it instead of
/// stepping round it
/obj/vehicle/sealed/modular/proc/watch_pusher(mob/living/pusher)
	if(pusher.client)
		RegisterSignal(pusher, COMSIG_MOB_CLIENT_PRE_MOVE, PROC_REF(on_pusher_move), TRUE)

/// Somebody up against the vehicle pressed a movement key. Toward the body, or at an angle across it, they push it.
/// Anything else lets them walk off and stops listening to them.
/obj/vehicle/sealed/modular/proc/on_pusher_move(mob/living/source, list/move_args)
	SIGNAL_HANDLER
	var/direction = move_args[MOVE_ARG_DIRECTION]
	if(QDELETED(src) || !(source in pushers) || source.a_intent != INTENT_DISARM || !can_push(source))
		drop_pusher(source)
		return
	var/contact = get_push_contact(source, direction, get_body_tile_set())
	if(!contact)
		drop_pusher(source)
		return
	INVOKE_ASYNC(src, PROC_REF(push_along), source, contact, direction)
	return COMSIG_MOB_CLIENT_BLOCK_PRE_MOVE

/obj/vehicle/sealed/modular/Bumped(atom/movable/AM)
	. = ..()
	if(carrying_pushers || !has_transmission || !isliving(AM) || is_occupant(AM))
		return
	var/mob/living/pusher = AM
	if(pusher.a_intent != INTENT_DISARM || !can_push(pusher))
		return
	// The second half of a diagonal step would only carry them round the corner of the body
	if(pusher.moving_diagonally == FIRST_DIAG_STEP)
		pusher.moving_diagonally = 0
	var/contact = get_push_contact(pusher, pusher.dir, get_body_tile_set()) || pusher.dir
	push_along(pusher, contact, pusher.dir)
	if(pusher in pushers)
		watch_pusher(pusher)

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

/**
 * Plays the engine, at a pitch and volume that follow the revs. Each clip is queued to follow the last so it sounds
 * continuous. The clips take turns on two channels the vehicle keeps for itself, so between clips the one playing can
 * be retuned whenever the revs move: a shift is heard as the note dropping, not several seconds later.
 */
/obj/vehicle/sealed/modular/proc/engine_noise(forced = FALSE)
	if(!engine_on)
		return
	var/datum/vehicle_part/engine/lead_engine = get_engine_voice()
	if(!lead_engine)
		return
	if(!forced && world.time + 10 < next_engine_noise)
		retune_engine_noise()
		return
	var/rev_ratio = get_rpm() / VEHICLE_REDLINE_RPM
	engine_frequency = get_engine_frequency(rev_ratio)
	engine_volume = get_engine_volume(rev_ratio)
	next_engine_noise = world.time + lead_engine.engine_sound_length / engine_frequency
	playsound(src, lead_engine.engine_sound, engine_volume, FALSE, frequency = engine_frequency, channel = get_engine_channel())

/// The engine the vehicle is heard by, or null if none of its working ones can be heard
/obj/vehicle/sealed/modular/proc/get_engine_voice()
	RETURN_TYPE(/datum/vehicle_part/engine)
	var/list/engines = get_functional_engines()
	if(!length(engines))
		return null
	var/datum/vehicle_part/engine/lead_engine = engines[1]
	return lead_engine.idle_sound ? lead_engine : null

/obj/vehicle/sealed/modular/proc/get_engine_frequency(rev_ratio)
	return 0.7 + rev_ratio * 0.9

/obj/vehicle/sealed/modular/proc/get_engine_volume(rev_ratio)
	return 35 + rev_ratio * 65

/// The next of the engine's two channels, kept for it the first time it is heard. Returns 0 if none could be had, for any free channel.
/obj/vehicle/sealed/modular/proc/get_engine_channel()
	if(!length(engine_channels))
		engine_channels = list()
		for(var/i in 1 to 2)
			var/channel = SSsounds.reserve_sound_channel(src)
			if(!channel)
				break
			engine_channels += channel
	if(!length(engine_channels))
		return 0
	engine_channel_index = engine_channel_index % length(engine_channels) + 1
	return engine_channels[engine_channel_index]

/// Everyone near enough to be hearing the engine: the players about on its level, and the riders inside. A retune only bends
/// a clip already playing on the engine's own channels, so this skips the costly hearing check playsound() makes: anyone it
/// reaches who isn't hearing a clip is left alone.
/obj/vehicle/sealed/modular/proc/get_engine_listeners(turf/source)
	. = list()
	for(var/mob/listener as anything in SSmobs.clients_by_zlevel[source.z] | SSmobs.dead_players_by_zlevel[source.z])
		if(get_dist(listener, source) <= SOUND_RANGE)
			. += listener
	for(var/mob/occupant as anything in occupants)
		. |= occupant

/// Bends the clips playing to the pitch and volume of the revs now, if they have moved far enough to be heard
/obj/vehicle/sealed/modular/proc/retune_engine_noise()
	if(!length(engine_channels) || !engine_frequency || world.time >= next_engine_noise)
		return
	var/turf/source = get_turf(src)
	if(!source)
		return
	var/rev_ratio = get_rpm() / VEHICLE_REDLINE_RPM
	var/frequency = get_engine_frequency(rev_ratio)
	if(abs(frequency - engine_frequency) < VEHICLE_ENGINE_PITCH_STEP)
		return
	// A clip played faster ends sooner, so the next one is queued for when this one now runs out
	next_engine_noise = world.time + (next_engine_noise - world.time) * engine_frequency / frequency
	engine_frequency = frequency
	engine_volume = get_engine_volume(rev_ratio)
	var/sound/update = sound(null)
	update.status = SOUND_UPDATE
	for(var/mob/listener as anything in get_engine_listeners(source))
		for(var/channel in engine_channels)
			listener.playsound_local(source, null, engine_volume, FALSE, frequency, SOUND_FALLOFF_EXPONENT, channel, FALSE, update, SOUND_RANGE)

/// Cuts the engine's clips off when it stops, rather than letting it be heard running for seconds after, and gives back its channels
/obj/vehicle/sealed/modular/proc/silence_engine_noise()
	next_engine_noise = 0
	engine_frequency = 0
	if(!length(engine_channels))
		return
	var/turf/source = get_turf(src)
	if(source)
		var/list/listeners = SSmobs.clients_by_zlevel[source.z] | SSmobs.dead_players_by_zlevel[source.z]
		for(var/mob/occupant as anything in occupants)
			listeners |= occupant
		for(var/mob/listener as anything in listeners)
			for(var/channel in engine_channels)
				SEND_SOUND(listener, sound(null, channel = channel))
	for(var/channel in engine_channels)
		SSsounds.free_sound_channel(channel)
	engine_channels = null
	engine_channel_index = 0

/// A running engine shakes a vehicle standing still a little. On the move the road hides it, and a shake would only jar the sprite's slide.
/obj/vehicle/sealed/modular/proc/idle_shudder()
	if(!engine_on || !isturf(loc) || get_speed_fraction() > 0 || !get_engine_voice())
		return
	// Parallel, so it plays alongside a lean or a slide of the sprite instead of freezing it part way
	animate(src, pixel_y = 1, time = 1, flags = ANIMATION_RELATIVE | ANIMATION_PARALLEL)
	animate(pixel_y = -2, time = 1, flags = ANIMATION_RELATIVE)
	animate(pixel_y = 1, time = 1, flags = ANIMATION_RELATIVE)

//Steering

/// Whether the vehicle is steered like a car, turning a little with each tile, rather than stepping any way the keys point
/obj/vehicle/sealed/modular/proc/steers_by_wheel()
	return has_transmission && !strafing && (gear == VGEAR_DRIVE || gear == VGEAR_REVERSE || gear == VGEAR_NEUTRAL)

/// Whether the vehicle goes tail first: in Reverse, or rolling backwards in Neutral
/obj/vehicle/sealed/modular/proc/is_travelling_backwards()
	if(gear == VGEAR_REVERSE)
		return TRUE
	return gear == VGEAR_NEUTRAL && is_rolling_backwards()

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
		steer_from = null
		steer_target = null
	return nose_angle

/// Whether a movement key is the brake. Keys work like a car's pedals, whichever way the vehicle faces: up is the gas
/// and down the brake in Drive, the other way about in Reverse. Left and right alone only turn the wheel.
/obj/vehicle/sealed/modular/proc/is_brake_key(direction)
	var/fore = (direction & NORTH) ? 1 : ((direction & SOUTH) ? -1 : 0)
	return fore && fore == (is_travelling_backwards() ? 1 : -1)

/// Whether a movement key presses the accelerator
/obj/vehicle/sealed/modular/proc/is_gas_key(direction)
	var/fore = (direction & NORTH) ? 1 : ((direction & SOUTH) ? -1 : 0)
	return fore && fore == (gear == VGEAR_REVERSE ? -1 : 1)

/// Which way a movement key turns the wheel: -1 for left, 1 for right, 0 for straight. Left and right are the driver's
/// own, so they keep their meaning however the vehicle is facing.
/obj/vehicle/sealed/modular/proc/get_steer_key(direction)
	return (direction & EAST) ? 1 : ((direction & WEST) ? -1 : 0)

/// The driver's hands on the wheel: the key they hold turns the road wheels toward that side and letting go lets them
/// straighten. The wheels follow the keys over time rather than per tile, so they answer the same standing still or at speed.
/// A fresh press is also remembered as a tap, which turns the nose a notch on the next tile whenever that comes, unless
/// can_tap is FALSE because the press did something else.
/obj/vehicle/sealed/modular/proc/hold_wheel(steer_key, can_tap = TRUE)
	settle_wheel()
	if(steer_key && can_tap && (steer_key != steer_hold || world.time >= steer_hold_until))
		steer_tap = steer_key
		steer_tap_until = world.time + VEHICLE_STEER_TAP_MEMORY
	steer_hold = steer_key
	steer_hold_until = world.time + VEHICLE_STEER_HOLD
	push_driver_ui()

/// How far the road wheels can be turned either way at the speed the vehicle is doing: a car at 50 mph has half the lock
/// it has parked. The driver's hands keep within this; only something else can leave the wheels wound further.
/obj/vehicle/sealed/modular/proc/get_wheel_limit()
	return max(VEHICLE_STEER_MIN_ANGLE, VEHICLE_STEER_MAX_ANGLE * (0.6 + 0.4 * get_steer_lock_factor()) / (1 + get_speed_mph() / VEHICLE_STEER_LOCK_MPH))

/// How far the driver winds the road wheels at the speed the vehicle is doing: the full lock it has, but at speed no
/// further than the tyres have grip for, as more would only make the nose turn less and the vehicle skid
/obj/vehicle/sealed/modular/proc/get_steer_lock()
	var/lock = get_wheel_limit()
	var/speed_ratio = get_speed_mph() / VEHICLE_GRIP_MPH
	if(speed_ratio > 0)
		lock = min(lock, VEHICLE_STEER_MAX_ANGLE * VEHICLE_STEER_GRIP_CAP * get_cornering_grip() / (speed_ratio * speed_ratio))
	return max(VEHICLE_STEER_MIN_ANGLE, lock)

/// Brings the road wheels up to date: they turn toward the key the driver has been holding at VEHICLE_STEER_WIND degrees
/// a second and, for as long as it wasn't held, straighten at VEHICLE_STEER_RETURN
/obj/vehicle/sealed/modular/proc/settle_wheel()
	var/now = world.time
	var/elapsed = now - steer_time
	steer_time = now
	if(elapsed > 0)
		var/held = steer_hold ? clamp(steer_hold_until - (now - elapsed), 0, elapsed) : 0
		if(held > 0)
			var/wind = VEHICLE_STEER_WIND * held * 0.1
			wheel_angle += clamp(steer_hold * get_steer_lock() - wheel_angle, -wind, wind)
		var/free = VEHICLE_STEER_RETURN * (elapsed - held) * 0.1
		wheel_angle += clamp(get_wheel_rest() - wheel_angle, -free, free)
	var/limit = get_wheel_limit()
	wheel_angle = clamp(wheel_angle, -limit, limit)

/// Where the road wheels go when the driver lets go of the wheel. The caster swings them to trail the way the vehicle is
/// really going: straight ahead normally, and against a drift, which is the counter-steer that catches it.
/obj/vehicle/sealed/modular/proc/get_wheel_rest()
	if(!drift_dir)
		return 0
	var/limit = get_wheel_limit()
	return clamp(-drift_angle, -limit, limit)

/// Where the road wheels point right now, in degrees from straight with right as positive
/obj/vehicle/sealed/modular/proc/get_wheel_angle()
	settle_wheel()
	return wheel_angle

/// Shows whoever has the vehicle's window open the wheel as it turns, which the window would only catch up with once a second otherwise
/obj/vehicle/sealed/modular/proc/push_driver_ui()
	if(world.time < next_ui_push)
		return
	next_ui_push = world.time + VEHICLE_UI_PUSH_DELAY
	SStgui.update_uis(src)

/// How far the nose swings per tile travelled with the road wheels at an angle, from the way a vehicle on its wheelbase
/// turns: the rear axle follows an arc whose radius is the wheelbase over the tangent of the angle, so a longer vehicle
/// needs more room. steer_agility stands for the rest of its steering geometry, a nimble buggy's quick, deep lock or a
/// truck's slow one. At a crawl that is all there is to it; grip only comes into it with speed (get_slide_yaw_factor).
/obj/vehicle/sealed/modular/proc/get_yaw_per_tile(angle)
	return 57.2958 * VEHICLE_METERS_PER_TILE * tan(angle) * max(steer_agility, 0.1) / get_wheelbase()

/// The heading a turn let go of finishes on. Swung only a little from the heading it began on, the nose goes back to the
/// nearest; past that it carries on the way it was going, to the next heading it hasn't swung more than
/// VEHICLE_ALIGN_OVERSHOOT degrees past, so it never swings back far.
/obj/vehicle/sealed/modular/proc/get_release_heading(nose)
	var/swung = get_heading_error(nose, steer_from)
	if(abs(swung) < VEHICLE_ALIGN_NOTCH)
		return SIMPLIFY_DEGREES(round(nose, VEHICLE_HEADING_STEP))
	var/notches = max(1, CEILING((abs(swung) - VEHICLE_ALIGN_OVERSHOOT) / VEHICLE_HEADING_STEP, 1))
	return SIMPLIFY_DEGREES(steer_from + (swung > 0 ? notches : -notches) * VEHICLE_HEADING_STEP)

/// The heading a tap toward a side (-1 or 1) sends the nose to: the next heading that way, or one further if the nose is
/// already being brought round that way, though never more than a quarter turn off where it points
/obj/vehicle/sealed/modular/proc/get_tap_heading(nose, target, side)
	if(!isnull(target) && get_heading_error(target, nose) * side > 0)
		var/further = SIMPLIFY_DEGREES(target + side * VEHICLE_HEADING_STEP)
		return abs(get_heading_error(further, nose)) <= 2 * VEHICLE_HEADING_STEP ? further : target
	if(nose == FLOOR(nose, VEHICLE_HEADING_STEP))
		return SIMPLIFY_DEGREES(nose + side * VEHICLE_HEADING_STEP)
	return SIMPLIFY_DEGREES(side > 0 ? CEILING(nose, VEHICLE_HEADING_STEP) : FLOOR(nose, VEHICLE_HEADING_STEP))

/**
 * Works out where the next tile goes and how far the nose turns for it. Returns list(direction, new nose angle, error x,
 * error y, yaw). Once the step is made, commit_steer_step records it. The turn under way (steer_from, steer_target and
 * steer_tap) is brought up to date, so vehicle_move puts those back if the step isn't made after all.
 *
 * With the road wheels wound past a few degrees of play, the nose swings by the yaw their angle gives for a tile and the
 * vehicle carves a smooth arc. A tile-based map can't show a vehicle pointing 93 degrees, and a path that wanders off the
 * grid is hard to keep on course, so with the wheels straight the nose is brought onto one of the eight headings, as
 * quickly as the wheels could turn it at that speed and no more than VEHICLE_ALIGN_RATE a tile. Which heading:
 * - a tap on a steering key is a notch, the next heading that way, whenever the next tile comes;
 * - a turn the driver let go of finishes on a heading past where it began (get_release_heading);
 * - otherwise, the nearest.
 * In Reverse the same wheel angle swings the nose the other way, which is the tail going the way the wheels point. The
 * tile is whichever of the two directions either side of the heading keeps the vehicle closest to the path it asked for,
 * a diagonal tile being the longer way across. A drift goes its own way (plan_drift_step), with the drift angle added to the end of the list.
 */
/obj/vehicle/sealed/modular/proc/plan_steer_step()
	// A drift slides on its own line rather than being steered by the front tyres, until it is caught
	if(drift_dir && !check_drift_caught())
		return plan_drift_step()
	var/nose = get_nose_angle()
	var/wheel = get_wheel_angle()
	var/reverse = is_travelling_backwards()
	// A wheel that grips less than the one across from it drags the vehicle toward its side
	wheel = clamp(wheel + get_wheel_pull(), -VEHICLE_STEER_MAX_ANGLE, VEHICLE_STEER_MAX_ANGLE)
	var/base_x = steer_err_x
	var/base_y = steer_err_y
	// Steering, the nose swings by rate for every tile's length travelled. Straightening, it swings toward align_target
	// by up to align_limit a tile's length.
	var/rate = 0
	var/align_target = null
	var/align_limit = 0
	if(abs(wheel) >= VEHICLE_ALIGN_WHEEL)
		if(isnull(steer_from))
			steer_from = SIMPLIFY_DEGREES(round(nose, VEHICLE_HEADING_STEP))
		steer_target = null
		rate = get_yaw_per_tile(wheel) * get_slide_yaw_factor(wheel) * (reverse ? -1 : 1)
	else
		var/target = steer_target
		var/released = !isnull(steer_from)
		if(released)
			target = get_release_heading(nose)
		if(steer_tap && world.time <= steer_tap_until)
			var/side = reverse ? -steer_tap : steer_tap
			var/swung = released ? get_heading_error(nose, steer_from) : 0
			if(released && (abs(swung) < VEHICLE_ALIGN_NOTCH || swung * side > 0))
				// The press that began the turn: however little the wheels were wound, it is at least a notch
				var/least = SIMPLIFY_DEGREES(steer_from + side * VEHICLE_HEADING_STEP)
				if(get_heading_error(least, target) * side > 0)
					target = least
			else
				// A tap the other way as the turn is let go of stops it on the heading just passed
				target = get_tap_heading(nose, released ? null : target, side)
		steer_tap = 0
		steer_from = null
		if(isnull(target))
			target = SIMPLIFY_DEGREES(round(nose, VEHICLE_HEADING_STEP))
		align_target = target
		// No quicker than the wheels could swing it, or a heavy vehicle at speed would snap round a corner it couldn't make
		align_limit = min(VEHICLE_ALIGN_RATE, get_yaw_per_tile(get_steer_lock()))
	// The two directions either side of where a straight tile would take it. A diagonal tile is further across, so the
	// vehicle goes further along its arc, and the nose swings further, crossing one: otherwise a held turn would come out
	// an octagon, tighter on the diagonals than on the straights.
	var/guess = nose
	if(isnull(align_target))
		guess += rate
	else
		guess += clamp(get_heading_error(align_target, nose), -align_limit, align_limit)
	var/low = FLOOR(SIMPLIFY_DEGREES(guess + (reverse ? 180 : 0)), VEHICLE_HEADING_STEP)
	var/step_dir
	var/best_miss
	var/best_nose
	var/best_len = 1
	var/arrived = FALSE
	var/err_x
	var/err_y
	for(var/heading in list(low, low + VEHICLE_HEADING_STEP))
		var/option = angle2dir(SIMPLIFY_DEGREES(heading))
		var/step_x = (option & EAST) ? 1 : ((option & WEST) ? -1 : 0)
		var/step_y = (option & NORTH) ? 1 : ((option & SOUTH) ? -1 : 0)
		var/step_len = (step_x && step_y) ? SQRT_2 : 1
		var/new_nose
		var/lined_up = FALSE
		if(isnull(align_target))
			new_nose = SIMPLIFY_DEGREES(nose + rate * step_len)
		else
			var/reach = align_limit * step_len
			var/error = get_heading_error(align_target, nose)
			if(abs(error) <= reach)
				new_nose = align_target
				lined_up = TRUE
			else
				new_nose = SIMPLIFY_DEGREES(nose + (error > 0 ? reach : -reach))
		var/travel = SIMPLIFY_DEGREES(new_nose + (reverse ? 180 : 0))
		// Lined up on a heading the tiles follow exactly, there is no drift left to make up
		var/miss_x = (lined_up ? 0 : base_x) + sin(travel) * step_len - step_x
		var/miss_y = (lined_up ? 0 : base_y) + cos(travel) * step_len - step_y
		var/miss = miss_x * miss_x + miss_y * miss_y
		if(isnull(best_miss) || miss < best_miss - 0.0001)
			best_miss = miss
			step_dir = option
			best_nose = new_nose
			best_len = step_len
			arrived = lined_up
			err_x = miss_x
			err_y = miss_y
	var/yaw = 0
	if(isnull(align_target))
		yaw = abs(rate * best_len)
		// A turn held all the way round keeps its start within reach, or how far it has swung would wrap round
		var/swung = get_heading_error(best_nose, steer_from)
		if(abs(swung) > 2 * VEHICLE_HEADING_STEP)
			steer_from = SIMPLIFY_DEGREES(steer_from + (swung > 0 ? VEHICLE_HEADING_STEP : -VEHICLE_HEADING_STEP))
	else
		steer_target = arrived ? null : align_target
	return list(step_dir, best_nose, err_x, err_y, yaw)

/**
 * A heading between the eight directions takes the odd diagonal tile, and a diagonal into a corner, fence or wall would
 * only stop the vehicle dead. Steer assist slides along it instead: the diagonal becomes whichever of its two straight
 * steps is clear and nearer the heading, and the error left over is kept within a tile so the vehicle doesn't lurch
 * sideways once the way is open. Returns the plan, changed if it had to be.
 */
/obj/vehicle/sealed/modular/proc/slide_steer_step(list/plan)
	var/direction = plan[1]
	if(!(direction & (direction - 1)))
		return plan
	var/turf/ahead = get_step(src, direction)
	if(!ahead || !get_hitbox_blocker(ahead, plan[2]))
		return plan
	var/travel = SIMPLIFY_DEGREES(plan[2] + (is_travelling_backwards() ? 180 : 0))
	// A drift's nose points off the way it is going
	if(length(plan) >= 6)
		travel = SIMPLIFY_DEGREES(plan[2] - plan[6])
	var/dir_a = direction & (NORTH | SOUTH)
	var/dir_b = direction & (EAST | WEST)
	if(abs(get_heading_error(dir2angle(dir_b), travel)) < abs(get_heading_error(dir2angle(dir_a), travel)))
		var/swap = dir_a
		dir_a = dir_b
		dir_b = swap
	for(var/option in list(dir_a, dir_b))
		var/turf/slide = get_step(src, option)
		if(!slide || get_hitbox_blocker(slide, plan[2]))
			continue
		var/old_x = (direction & EAST) ? 1 : ((direction & WEST) ? -1 : 0)
		var/old_y = (direction & NORTH) ? 1 : ((direction & SOUTH) ? -1 : 0)
		var/new_x = (option & EAST) ? 1 : ((option & WEST) ? -1 : 0)
		var/new_y = (option & NORTH) ? 1 : ((option & SOUTH) ? -1 : 0)
		// Undo the diagonal, which went the longer way across, and make the straight step instead
		var/err_x = clamp(plan[3] + old_x + (1 - SQRT_2) * sin(travel) - new_x, -1, 1)
		var/err_y = clamp(plan[4] + old_y + (1 - SQRT_2) * cos(travel) - new_y, -1, 1)
		var/list/slid = plan.Copy()
		slid[1] = option
		slid[3] = err_x
		slid[4] = err_y
		return slid
	return plan

/**
 * A vehicle that has ended up against something with its nose between two of the eight directions would stay there, as
 * the nose only turns with a tile made. Pressing the gas swings it round instead, onto whichever of the two directions
 * either side of the nose has open road, the nearer one first. Returns TRUE if the nose was swung.
 */
/obj/vehicle/sealed/modular/proc/swing_off_obstacle(nose)
	if(get_speed_mph() > VEHICLE_UNSTICK_MPH)
		return FALSE
	var/near = round(nose, VEHICLE_ALIGN_STEP)
	if(near == nose)
		return FALSE
	var/far = near + (nose > near ? VEHICLE_ALIGN_STEP : -VEHICLE_ALIGN_STEP)
	for(var/heading in list(near, far))
		heading = SIMPLIFY_DEGREES(heading)
		var/turf/ahead = get_step(src, angle2dir(heading))
		if(!ahead || get_hitbox_blocker(ahead, heading))
			continue
		var/swung = SIMPLIFY_DEGREES(nose + clamp(get_heading_error(heading, nose), -VEHICLE_HEADING_STEP, VEHICLE_HEADING_STEP))
		if(get_hitbox_blocker(get_turf(src), swung))
			continue
		nose_angle = swung
		forget_steer_path()
		face_nose()
		lean_to_nose(2)
		return TRUE
	return FALSE

/// Records a planned step as made: the nose turns and the sprite follows
/obj/vehicle/sealed/modular/proc/commit_steer_step(list/plan, time = 2)
	nose_angle = plan[2]
	steer_err_x = plan[3]
	steer_err_y = plan[4]
	if(length(plan) >= 6 && drift_dir)
		drift_angle = plan[6]
	face_nose()
	lean_to_nose(time)

/// Straightens the wheels and forgets the line the vehicle was being kept to
/obj/vehicle/sealed/modular/proc/centre_wheel()
	wheel_angle = 0
	steer_time = world.time
	forget_steer_path()

/// Forgets the line the vehicle was being kept to and any turn under way
/obj/vehicle/sealed/modular/proc/forget_steer_path()
	steer_err_x = 0
	steer_err_y = 0
	steer_from = null
	steer_target = null
	steer_tap = 0

/// The way the sprite faces for a nose angle. The vehicle sprites only have the four compass points, so the dir is the
/// nearest of those and lean_to_nose turns the sprite the rest of the way.
/obj/vehicle/sealed/modular/proc/get_facing_for(angle)
	return angle2dir(SIMPLIFY_DEGREES(round(angle, 90)))

/// Turns the sprite from the way it faces to the exact nose angle, never more than 45 degrees, about the joint it hangs on
/obj/vehicle/sealed/modular/proc/lean_to_nose(time = 2)
	var/facing = dir2angle(dir) || 0
	var/nose = get_nose_angle()
	// The sprite has just been swapped for the next way it faces while still leant for the last one, which would show it a
	// quarter turn out for a moment. It is put back where it was drawn, leant from the new facing, to turn on from there.
	if(!isnull(drawn_nose) && drawn_dir != dir)
		transform = get_lean_matrix(get_heading_error(drawn_nose, facing))
	drawn_dir = dir
	drawn_nose = nose
	animate(src, transform = get_lean_matrix(get_heading_error(nose, facing)), time = time, flags = ANIMATION_PARALLEL)
	apply_body_shift(time, nose)

/// How long a step in a direction takes for a vehicle at a delay: a diagonal tile is the longer way across
/obj/vehicle/sealed/modular/proc/get_step_time(delay, direction = last_travel_dir)
	return (direction & (direction - 1)) ? delay * SQRT_2 : delay

/// How long, in deciseconds, until the vehicle may make its next step. That is once the last step is over, as until then
/// the sprite is still sliding across the tile. Zero or less if it may step now.
/obj/vehicle/sealed/modular/proc/get_step_wait()
	return lastmove + last_drive_delay - world.time - VEHICLE_STEP_TOLERANCE

/// How far after it was due a step made now comes. Steps can only happen on the server's ticks, so one due between two ticks
/// comes on the later one, and the time is given back by starting the next step that much sooner. A step after a pause is owed nothing.
/obj/vehicle/sealed/modular/proc/get_step_lateness()
	if(!step_due)
		return 0
	var/late = world.time - step_due
	return (late >= -VEHICLE_STEP_TOLERANCE && late <= world.tick_lag) ? late : 0

/**
 * The glide that carries the sprite across a step in a direction in just the time given, rounded up to the tick the next
 * step comes on. It arrives as the next step begins, rather than early and waiting there, or late and jumping. A glide
 * runs along the straight line between the tiles, so a diagonal one has further to go in its time.
 */
/obj/vehicle/sealed/modular/proc/get_step_glide(time, direction)
	var/ticks = max(1, CEILING((time - VEHICLE_STEP_TOLERANCE) / world.tick_lag, 1))
	var/length = (direction & (direction - 1)) ? SQRT_2 : 1
	return world.icon_size * length / ticks * GLOB.glide_size_multiplier

//Driving

/// Called just before a step with the delay at top speed and the speed share the step is made at. Returns the delay this step should take, or 0 if the step should not happen at all.
/obj/vehicle/sealed/modular/proc/begin_drive_step(mob/driver, top_delay, next_frac = 1)
	if(!has_transmission)
		return top_delay
	if(!inertia_step && stalls_on_pull_away())
		stall(driver)
		return 0
	return top_delay / max(next_frac, get_min_speed_frac())

/// Called after a successful step taking step_time deciseconds: paces the next one, remembers the speed reached, schedules the roll on and puts the vehicle in the right pose for its gear
/obj/vehicle/sealed/modular/proc/finish_drive_step(direction, step_time, new_speed_frac, turn_angle = 0)
	// Without the lateness credited back, every tile would cost up to a tick extra and a vehicle would never quite reach
	// the speed it is rated for (a 60 mph delay of 1.67 ds became 2 ds)
	lastmove -= get_step_lateness()
	step_due = lastmove + step_time
	if(!has_transmission)
		last_drive_delay = step_time
		return
	var/standing_start = get_speed_fraction() <= 0
	var/new_pedal = (!inertia_step && !cruise_speed) ? get_pedal_after_step() : pedal
	if(turn_angle)
		new_speed_frac *= max(0.1, 1 - get_turn_scrub(turn_angle, get_wheel_angle()))
	speed_frac = new_speed_frac
	last_drive_time = world.time
	last_drive_delay = step_time
	last_travel_dir = direction
	pedal = new_pedal
	update_cruise_pedal()
	// The roll on wakes on the tick the next step is due, the one the glide was sized to end on
	schedule_coast(step_due - world.time - VEHICLE_STEP_TOLERANCE + (steers_by_wheel() ? 0 : VEHICLE_KEY_GRACE))
	if(standing_start)
		emit_tyre_smoke()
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
		return span_notice("It is in Neutral, free to roll. Walk into it on disarm intent to push it, from any side: push at an angle from the front or back to steer, and get more hands on it if it's heavy. Whoever is at the wheel can still steer and brake.")
	if(!engine_on)
		return null
	return span_notice("It is in [get_gear_name()].")

//Actions

/datum/action/vehicle/sealed/modular/shift_up
	name = "Shift Up"
	desc = "Move the gear lever up: Park, Reverse, Neutral, Drive, then through the gears on a manual box."
	button_icon_state = "shift_up"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 1

/datum/action/vehicle/sealed/modular/shift_up/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.shift_lever(owner, 1)

/datum/action/vehicle/sealed/modular/shift_down
	name = "Shift Down"
	desc = "Move the gear lever back toward Park."
	button_icon_state = "shift_down"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 2

/datum/action/vehicle/sealed/modular/shift_down/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.shift_lever(owner, -1)

/datum/action/vehicle/sealed/modular/rev
	name = "Rev Engine"
	desc = "Press the accelerator hard on the spot."
	button_icon_state = "rev"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 5
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/rev/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.rev_engine(owner)

/datum/action/vehicle/sealed/modular/cruise
	name = "Cruise Control"
	desc = "Hold the speed you are doing, or let go of it. With the speed too low to set, resumes the last one."
	button_icon_state = "cruise"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 3
	lights_up = TRUE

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
