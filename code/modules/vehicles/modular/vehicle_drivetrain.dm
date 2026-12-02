/**
 * Gearbox, throttle and engine revs for modular vehicles.
 *
 * The lever moves through Park, Reverse, Neutral and Drive. A vehicle can't be driven in Park or Neutral,
 * and an idling engine keeps running either way. Speed builds up tile by tile toward whatever the throttle
 * and the gear allow, so a vehicle pulls away slowly and runs at its full top speed only once it has got going.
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
	/// How far down the pedal is pressed, as a share of the speed the gear allows
	var/throttle = 1
	/// Share of its top speed the vehicle was last doing
	var/speed_frac = 0
	var/last_drive_time = 0
	var/last_drive_delay = 0
	var/rev_until = 0
	var/next_engine_noise = 0
	var/next_reverse_beep = 0

/// The share of its top speed the vehicle is doing right now, which falls to nothing a moment after it stops moving
/obj/vehicle/sealed/modular/proc/get_speed_fraction()
	if(!has_transmission || world.time > last_drive_time + last_drive_delay + VEHICLE_COAST_TIME)
		return 0
	return speed_frac

/// The speed share the throttle and gear are asking for
/obj/vehicle/sealed/modular/proc/get_speed_target()
	switch(gear)
		if(VGEAR_REVERSE)
			return min(throttle, VEHICLE_REVERSE_SPEED_CAP)
		if(VGEAR_DRIVE)
			return min(throttle, manual_mode ? gear_caps[manual_gear] : 1)
	return 0

/// The speed share the next tile is driven at: a push off from standstill, then a steady build up
/obj/vehicle/sealed/modular/proc/get_next_speed_frac()
	var/target = get_speed_target()
	if(target <= 0)
		return 1
	var/current = get_speed_fraction()
	var/next_frac = current <= 0 ? min(target, VEHICLE_LAUNCH_FRACTION) : min(target, current + VEHICLE_ACCEL_STEP)
	return max(next_frac, 0.1)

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
		return VEHICLE_REVERSE_SPEED_CAP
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

/// Engine revs per minute: nothing when off, idling in Park or Neutral, climbing with speed through each gear
/obj/vehicle/sealed/modular/proc/get_rpm()
	if(!engine_on)
		return 0
	var/rpm = VEHICLE_IDLE_RPM
	var/speed = get_speed_fraction()
	if(has_transmission && speed > 0 && (gear == VGEAR_DRIVE || gear == VGEAR_REVERSE))
		var/load = speed / get_gear_cap()
		if(gear == VGEAR_DRIVE && get_gear_number() == length(gear_caps))
			load /= VEHICLE_TOP_GEAR_RPM_RELIEF
		rpm += (VEHICLE_REDLINE_RPM * 0.92 - VEHICLE_IDLE_RPM) * load
	if(world.time < rev_until)
		rpm = max(rpm, VEHICLE_REDLINE_RPM * 0.75)
	return clamp(round(rpm), VEHICLE_IDLE_RPM, VEHICLE_REDLINE_RPM)

/// With nobody at the wheel the lever drops into Park. The engine is left idling.
/obj/vehicle/sealed/modular/proc/park_unattended()
	speed_frac = 0
	if(has_transmission)
		gear = VGEAR_PARK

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
	var/speed = get_speed_fraction()
	if(speed <= VEHICLE_SHIFT_SPEED_LIMIT)
		return null
	if(new_gear == VGEAR_PARK)
		return "You can't put it in Park while it is still rolling!"
	if(new_gear == VGEAR_REVERSE || (new_gear == VGEAR_DRIVE && gear == VGEAR_REVERSE))
		return "The gearbox grinds. Slow down before changing direction!"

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
	gear = new_gear
	if(new_gear == VGEAR_DRIVE)
		manual_gear = get_auto_gear()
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
	if(manual_mode && gear == VGEAR_DRIVE)
		manual_gear = get_auto_gear()
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	if(user)
		to_chat(user, span_notice("The gearbox is now [manual_mode ? "manual. Pull away in a low gear or it will stall" : "automatic"]."))
	return manual_mode

/// Sets the pedal to one of four positions
/obj/vehicle/sealed/modular/proc/set_throttle(value)
	throttle = clamp(round(value, 0.25), 0.25, 1)
	return throttle

/// Pedal positions in turn, wrapping from full back to a quarter
/obj/vehicle/sealed/modular/proc/cycle_throttle(mob/user)
	set_throttle(throttle >= 1 ? 0.25 : throttle + 0.25)
	if(user)
		to_chat(user, span_notice("Throttle set to [round(throttle * 100)]%."))
	return throttle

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

//Driving

/// Called just before a step with the delay at top speed. Returns the delay this step should take, or 0 if the step should not happen at all.
/obj/vehicle/sealed/modular/proc/begin_drive_step(mob/driver, top_delay)
	if(!has_transmission)
		return top_delay
	if(stalls_on_pull_away())
		stall(driver)
		return 0
	return top_delay / get_next_speed_frac()

/// Called after a successful step: remembers the speed reached and puts the vehicle in the right pose for its gear
/obj/vehicle/sealed/modular/proc/finish_drive_step(direction, step_delay, new_speed_frac)
	if(!has_transmission)
		return
	var/standing_start = get_speed_fraction() <= 0
	speed_frac = new_speed_frac
	last_drive_time = world.time
	last_drive_delay = step_delay
	if(standing_start && isturf(loc))
		new /obj/effect/temp_visual/small_smoke(loc)
	if(gear != VGEAR_REVERSE)
		return
	if(!strafing)
		setDir(turn(direction, 180))
	if(world.time >= next_reverse_beep)
		next_reverse_beep = world.time + 15
		playsound(src, 'sound/machines/twobeep.ogg', 35, FALSE)

/// Shows the gear in the examine text
/obj/vehicle/sealed/modular/proc/describe_gear()
	if(!has_transmission || !engine_on)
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
	desc = "Open the throttle on the spot."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_thrusters_on"

/datum/action/vehicle/sealed/modular/rev/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.rev_engine(owner)

/datum/action/vehicle/sealed/modular/throttle
	name = "Set Throttle"
	desc = "Step the throttle between 25%, 50%, 75% and full."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_overload_off"

/datum/action/vehicle/sealed/modular/throttle/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.cycle_throttle(owner)
