/**
 * Which wheels the engine drives, how it shares its power between them, and what that does to the handling.
 *
 * Rear-wheel drive pushes through the back axles and front-wheel drive pulls through the front one. Full-time all-wheel
 * drive turns every axle through a centre differential, so the front and rear can turn at their own speeds through a
 * bend. Part-time four-wheel drive is rear-wheel drive until the driver locks the front axle in, which then turns with
 * the rear one: great on loose ground, but on ground that grips the front axle, which has further to go round a bend,
 * fights the rear one and the driveline winds up.
 *
 * Across an axle, an open differential sends the power to whichever wheel offers the least resistance, so one dead or
 * slipping wheel leaves the axle with hardly any traction. A limited-slip differential holds up better, and a locked one
 * turns both wheels together and shares the power evenly, at the cost of dragging the inside wheel round a tight turn.
 * Some vehicles have a differential lock the driver can put in for bad ground and take out again for the road.
 *
 * The tyres have only so much grip, shared between pulling and turning (the friction circle). Which axle pulls decides
 * what happens when a vehicle is pushed: front-wheel drive runs wide under power, rear-wheel drive lets its tail step out,
 * and all-wheel drive shares the load.
 */
/obj/vehicle/sealed/modular
	var/drive_layout = VDRIVE_RWD
	/// The differentials across the axles
	var/differential = VDIFF_OPEN
	/// Whether the front axle of a part-time four-wheel drive is locked in
	var/four_wheel_engaged = FALSE
	/// Whether the driver can lock the differentials from the seat, and whether they are locked. Locked, every axle and the centre turn together.
	var/has_diff_lock = FALSE
	var/diff_lock_engaged = FALSE
	/// The engine's pull through the wheels over the last tile, in g, which takes its share of the tyres' grip
	var/drive_force = 0
	/// How much of the engine's pull the driven wheels lost spinning over the last tile, from 0 to 1
	var/wheelspin = 0
	/// When a locked driveline can next make itself felt in a turn
	var/next_bind_notice = 0

/// Whether the engine is turning every axle right now
/obj/vehicle/sealed/modular/proc/drives_all_wheels()
	return drive_layout == VDRIVE_AWD || (drive_layout == VDRIVE_4WD && four_wheel_engaged)

/// Whether the driven axles are made to turn at the same speed: a part-time four-wheel drive with its front axle in, or an all-wheel drive with its centre locked
/obj/vehicle/sealed/modular/proc/is_centre_locked()
	if(drive_layout == VDRIVE_4WD)
		return four_wheel_engaged
	return drive_layout == VDRIVE_AWD && diff_lock_engaged

/// The differential across the axles right now: locked while the driver has them locked
/obj/vehicle/sealed/modular/proc/get_differential()
	return diff_lock_engaged ? VDIFF_LOCKED : differential

/// The wheels the engine turns, working or not
/obj/vehicle/sealed/modular/proc/get_powered_wheels()
	var/list/all_wheels = list()
	var/front = null
	for(var/datum/vehicle_part/wheel/wheel in parts)
		all_wheels += wheel
		if(isnull(front) || wheel.y_offset > front)
			front = wheel.y_offset
	if(drives_all_wheels())
		return all_wheels
	var/list/powered = list()
	for(var/datum/vehicle_part/wheel/wheel in all_wheels)
		if((drive_layout == VDRIVE_FWD) == (wheel.y_offset == front))
			powered += wheel
	return length(powered) ? powered : all_wheels

/**
 * How much of its full pull the driven wheels can put on the ground, from 0 to 1. A dead or worn wheel costs its whole
 * axle more under an open differential than under a locked one. With more than one driven axle the power goes through a
 * centre differential (or a tandem's interaxle one), which lets a weak axle take a share of the others' pull unless it is locked.
 */
/obj/vehicle/sealed/modular/proc/get_drive_traction()
	var/list/wheels = get_powered_wheels()
	if(!length(wheels))
		return 1
	var/list/axles = list()
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		var/axle = "[wheel.y_offset]"
		if(!axles[axle])
			axles[axle] = list()
		var/list/axle_grips = axles[axle]
		axle_grips += wheel.is_functional() ? wheel.get_wear_efficiency() : 0
	var/diff = get_differential()
	var/total = 0
	var/weakest = 1
	for(var/axle in axles)
		var/list/grips = axles[axle]
		var/lowest = 1
		var/sum = 0
		for(var/value in grips)
			lowest = min(lowest, value)
			sum += value
		var/held
		switch(diff)
			if(VDIFF_LIMITED)
				held = length(grips) * lowest * 0.4 + sum * 0.6
			if(VDIFF_LOCKED)
				held = sum
			else
				held = length(grips) * lowest * 0.7 + sum * 0.3
		total += held
		weakest = min(weakest, held / length(grips))
	var/traction = total / length(wheels)
	if(length(axles) > 1 && !is_centre_locked())
		traction = traction * 0.6 + weakest * 0.4
	return clamp(traction, 0, 1)

/// How well the driven wheels hold rough ground, from 0 to 1: their treads, plus what driving more wheels and sharing the power better adds
/obj/vehicle/sealed/modular/proc/get_drive_grip()
	var/grip = 0
	var/count = 0
	for(var/datum/vehicle_part/wheel/wheel in get_powered_wheels())
		if(!wheel.is_functional())
			continue
		count++
		grip += wheel.get_grip()
	if(!count)
		return 0
	grip /= count
	var/bonus = 0
	if(drives_all_wheels())
		bonus += VEHICLE_AWD_GRIP_BONUS
	else if(drive_layout == VDRIVE_FWD)
		bonus += VEHICLE_FWD_GRIP_BONUS
	switch(get_differential())
		if(VDIFF_LIMITED)
			bonus += VEHICLE_LIMITED_GRIP_BONUS
		if(VDIFF_LOCKED)
			bonus += VEHICLE_LOCKED_GRIP_BONUS
	return clamp(grip + bonus * get_drive_traction() * (1 - grip), 0, 1)

//Sharing the grip between pulling and turning

/// Turns a pull worked out in get_next_speed_frac, in speed shares squared per tile, into g
/obj/vehicle/sealed/modular/proc/get_pull_g(pull)
	if(movedelay <= 0)
		return 0
	return pull * VEHICLE_METERS_PER_TILE * 10 / (9.81 * movedelay)

/**
 * How much of the grip of the front (TRUE) or the rear wheels the engine's pull takes, 1 being all of it. Each end
 * carries part of the weight, and pulling away moves some of it onto the back wheels, which helps a rear-wheel drive
 * put its power down and leaves a front-wheel drive's tyres lighter. A full-time all-wheel drive sends a fixed share
 * forward; with the axles locked together, each axle pulls in proportion to the weight on it.
 */
/obj/vehicle/sealed/modular/proc/get_axle_pull(front)
	if(drive_force <= 0)
		return 0
	if(is_centre_locked())
		return drive_force
	var/share
	if(drives_all_wheels())
		share = VEHICLE_AWD_FRONT_SHARE
	else
		share = drive_layout == VDRIVE_FWD ? 1 : 0
	if(!front)
		share = 1 - share
	if(share <= 0)
		return 0
	var/rear_load = clamp(0.5 + VEHICLE_WEIGHT_TRANSFER * drive_force, 0.2, 0.8)
	return drive_force * share / (front ? 1 - rear_load : rear_load)

/// How much of the engine's pull the driven wheels can put down, from 0 to 1: asked for more than their grip, they spin
/obj/vehicle/sealed/modular/proc/get_launch_grip()
	if(drive_force <= 0)
		return 1
	var/slip = get_surface_slip()
	if(is_centre_locked())
		return clamp((get_axle_grip(TRUE, slip) + get_axle_grip(FALSE, slip)) / (2 * drive_force), 0, 1)
	var/kept = 1
	for(var/front in list(TRUE, FALSE))
		var/used = get_axle_pull(front)
		if(used > 0)
			kept = min(kept, get_axle_grip(front, slip) / used)
	return clamp(kept, 0, 1)

//Binding: a locked driveline turning on ground that grips

/// How well the ground lets a locked driveline's tyres slip to make up the difference in a turn: 1 on a dry road, nothing in deep mud or sand
/obj/vehicle/sealed/modular/proc/get_ground_bite()
	return 1 - clamp(get_ground_slowdown() * VEHICLE_SLIP_PER_SLOWDOWN / VEHICLE_MAX_SLIP, 0, 1)

/// How much the driveline fights a turn, from the axles and centre that are locked, on the ground the vehicle is on
/obj/vehicle/sealed/modular/proc/get_bind()
	var/bind = 0
	switch(get_differential())
		if(VDIFF_LOCKED)
			bind += VEHICLE_BIND_SCRUB
		if(VDIFF_LIMITED)
			bind += VEHICLE_BIND_SCRUB * 0.25
	if(is_centre_locked())
		bind += VEHICLE_BIND_CENTRE_SCRUB
	return bind * get_ground_bite()

/// How much of the turn the wheels ask for a locked driveline lets the vehicle make: on ground that grips it pushes the nose wide
/obj/vehicle/sealed/modular/proc/get_bind_yaw_factor()
	var/push = 0
	if(get_differential() == VDIFF_LOCKED)
		push += VEHICLE_BIND_PUSH
	if(is_centre_locked())
		push += VEHICLE_BIND_PUSH * 0.5
	return 1 - push * get_ground_bite()

/**
 * The share of its speed a tile's turn of turn_angle degrees costs. Tyres turning a vehicle drag a little even at a
 * crawl, and more the harder the turn works them. A locked axle drags more on ground that grips, its inside and outside
 * wheels made to turn together though the outside one has further to go, and so does a front axle locked to the rear one.
 */
/obj/vehicle/sealed/modular/proc/get_turn_scrub(turn_angle, wheel)
	var/turns = turn_angle / 45
	var/grip = get_cornering_grip()
	var/work = grip > 0 ? min(1, get_grip_demand(wheel) / grip) : 1
	return turns * (VEHICLE_STEER_SCRUB * (VEHICLE_SCRUB_FLOOR + (1 - VEHICLE_SCRUB_FLOOR) * work) + get_bind())

/// The tyres of a locked driveline hop and scrub round a tight turn, felt every so often
/obj/vehicle/sealed/modular/proc/bind_effects()
	if(world.time < next_bind_notice)
		return
	next_bind_notice = world.time + VEHICLE_BIND_NOTICE_DELAY
	playsound(src, 'sound/vehicles/carrev.ogg', 20, TRUE)
	shake_riders(2, 1)
	var/message = "The tyres hop and scrub as the locked driveline fights the turn."
	if(is_centre_locked() && get_differential() != VDIFF_LOCKED)
		message = "The driveline winds up and the tyres hop through the turn. The front axle is locked in on ground that grips."
	else if(diff_lock_engaged)
		message = "The locked axle hops and scrubs through the tight turn. Unlock it on ground that grips."
	tell_driver(span_warning(message))

//Driver's controls

/// Locks the front axle of a part-time four-wheel drive in, or takes it out. Returns TRUE if it changed.
/obj/vehicle/sealed/modular/proc/toggle_four_wheel(mob/user)
	if(drive_layout != VDRIVE_4WD)
		return FALSE
	if(user && !(occupants[user] & VEHICLE_CONTROL_DRIVE))
		return FALSE
	if(get_speed_mph() > VEHICLE_FOUR_WHEEL_MPH)
		if(user)
			to_chat(user, span_warning("The transfer case grinds. Slow below [VEHICLE_FOUR_WHEEL_MPH] mph to shift it."))
		return FALSE
	four_wheel_engaged = !four_wheel_engaged
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	if(user)
		var/message = four_wheel_engaged ? "You shift into four-wheel drive. The front axle now turns with the rear one, best kept for loose ground." : "You shift back into two-wheel drive."
		to_chat(user, span_notice(message))
	SStgui.update_uis(src)
	return TRUE

/// Locks the differentials, or unlocks them. They only go in at a crawl, as the dogs have to line up, but come out at any speed. Returns TRUE if it changed.
/obj/vehicle/sealed/modular/proc/toggle_diff_lock(mob/user)
	if(!has_diff_lock)
		return FALSE
	if(user && !(occupants[user] & VEHICLE_CONTROL_DRIVE))
		return FALSE
	if(!diff_lock_engaged && get_speed_mph() > VEHICLE_DIFF_LOCK_MPH)
		if(user)
			to_chat(user, span_warning("The lockers won't engage. Slow below [VEHICLE_DIFF_LOCK_MPH] mph first."))
		return FALSE
	diff_lock_engaged = !diff_lock_engaged
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	if(user)
		var/message = diff_lock_engaged ? "You lock the differentials. Every driven wheel now turns together, so they pull on bad ground but fight tight turns on good ground." : "You unlock the differentials."
		to_chat(user, span_notice(message))
	SStgui.update_uis(src)
	return TRUE

/// The drive layout and differential in words
/obj/vehicle/sealed/modular/proc/describe_driveline()
	var/layout = "Rear-wheel drive"
	switch(drive_layout)
		if(VDRIVE_FWD)
			layout = "Front-wheel drive"
		if(VDRIVE_AWD)
			layout = "All-wheel drive"
		if(VDRIVE_4WD)
			layout = four_wheel_engaged ? "Four-wheel drive (4H)" : "Part-time four-wheel drive (2H)"
	var/diff = "open differential"
	switch(differential)
		if(VDIFF_LIMITED)
			diff = "limited-slip differential"
		if(VDIFF_LOCKED)
			diff = "locked differential"
	if(has_diff_lock)
		diff += diff_lock_engaged ? ", locked" : " with a locker"
	return "[layout], [diff]"

/datum/action/vehicle/sealed/modular/four_wheel
	name = "Four-Wheel Drive"
	desc = "Lock the front axle in for loose ground, or take it out for the road. Shifts below 45 mph."
	button_icon_state = "four_wheel"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 9
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/four_wheel/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.toggle_four_wheel(owner)

/datum/action/vehicle/sealed/modular/diff_lock
	name = "Differential Lock"
	desc = "Lock the differentials so every driven wheel turns together, for mud, sand and rocks. Locks below 10 mph, and fights tight turns on good ground."
	button_icon_state = "diff_lock"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 10
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/diff_lock/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.toggle_diff_lock(owner)
