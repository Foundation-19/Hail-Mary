/**
 * Which wheels the engine drives, and how it shares its power across an axle.
 *
 * Rear-wheel drive pushes through the back axles, front-wheel drive pulls through the front one and all-wheel drive uses
 * every wheel, so it keeps pulling when a wheel or a whole axle is lost. An open differential sends the power to
 * whichever wheel offers the least resistance, so one dead or slipping wheel leaves its axle with hardly any traction.
 * A limited-slip differential holds up better and a locked one shares the power evenly, at the cost of scrubbing off
 * speed in the turns.
 */
/obj/vehicle/sealed/modular
	var/drive_layout = VDRIVE_RWD
	var/differential = VDIFF_OPEN

/// The wheels the engine turns, working or not
/obj/vehicle/sealed/modular/proc/get_powered_wheels()
	var/list/all_wheels = list()
	var/front = null
	for(var/datum/vehicle_part/wheel/wheel in parts)
		all_wheels += wheel
		if(isnull(front) || wheel.y_offset > front)
			front = wheel.y_offset
	if(drive_layout == VDRIVE_AWD)
		return all_wheels
	var/list/powered = list()
	for(var/datum/vehicle_part/wheel/wheel in all_wheels)
		if((drive_layout == VDRIVE_FWD) == (wheel.y_offset == front))
			powered += wheel
	return length(powered) ? powered : all_wheels

/// How much of its full pull the driven wheels can put on the ground, from 0 to 1. A dead or worn wheel costs its whole axle more under an open differential than under a locked one.
/obj/vehicle/sealed/modular/proc/get_drive_traction()
	var/list/wheels = get_powered_wheels()
	if(!length(wheels))
		return 1
	var/list/axles = list()
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		var/axle = "[wheel.y_offset]"
		if(!axles[axle])
			axles[axle] = list()
		axles[axle] += wheel.is_functional() ? wheel.get_wear_efficiency() : 0
	var/total = 0
	for(var/axle in axles)
		var/list/grips = axles[axle]
		var/lowest = 1
		var/sum = 0
		for(var/value in grips)
			lowest = min(lowest, value)
			sum += value
		switch(differential)
			if(VDIFF_LIMITED)
				total += length(grips) * lowest * 0.4 + sum * 0.6
			if(VDIFF_LOCKED)
				total += sum
			else
				total += length(grips) * lowest * 0.7 + sum * 0.3
	return clamp(total / length(wheels), 0, 1)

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
	switch(drive_layout)
		if(VDRIVE_AWD)
			bonus += VEHICLE_AWD_GRIP_BONUS
		if(VDRIVE_FWD)
			bonus += VEHICLE_FWD_GRIP_BONUS
	switch(differential)
		if(VDIFF_LIMITED)
			bonus += VEHICLE_LIMITED_GRIP_BONUS
		if(VDIFF_LOCKED)
			bonus += VEHICLE_LOCKED_GRIP_BONUS
	return clamp(grip + bonus * get_drive_traction() * (1 - grip), 0, 1)

/// How much speed a turn costs: locked differentials fight the turn, and wheels that can't hold the road skid
/obj/vehicle/sealed/modular/proc/get_steer_scrub()
	var/scrub = 1
	switch(differential)
		if(VDIFF_LIMITED)
			scrub = 1.2
		if(VDIFF_LOCKED)
			scrub = 1.6
	return scrub * (2 - get_drive_traction())

/// The drive layout and differential in words
/obj/vehicle/sealed/modular/proc/describe_driveline()
	var/layout = "Rear-wheel drive"
	switch(drive_layout)
		if(VDRIVE_FWD)
			layout = "Front-wheel drive"
		if(VDRIVE_AWD)
			layout = "All-wheel drive"
	var/diff = "open differential"
	switch(differential)
		if(VDIFF_LIMITED)
			diff = "limited-slip differential"
		if(VDIFF_LOCKED)
			diff = "locked differential"
	return "[layout], [diff]"
