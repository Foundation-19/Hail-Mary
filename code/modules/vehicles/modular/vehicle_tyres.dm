// Flat tyres, the pull of a wheel that has lost its grip, and the wear of brakes and suspension. Tyres are shot out or
// burst by hits (see on_part_hit in vehicle_hazards.dm), leak as the vehicle rolls, and can be taped up on the vehicle (the
// tape lets go after a while), plugged properly with the wheel off, or swapped for a spare. A vehicle drags toward the side
// that holds the road less, and it handles worse with ruined front
// tyres, a worn suspension and brakes that have cooked.

//Tyres

/// Which side of the vehicle a wheel is on: -1 left, 1 right, 0 along the middle
/obj/vehicle/sealed/modular/proc/get_wheel_side(datum/vehicle_part/wheel/wheel)
	var/total = 0
	var/count = 0
	for(var/datum/vehicle_part/wheel/other in parts)
		total += other.x_offset
		count++
	if(!count)
		return 0
	var/offset = wheel.x_offset - total / count
	if(abs(offset) < 0.01)
		return 0
	return offset > 0 ? 1 : -1

/// The wheels on the front axle, or every wheel when there is only one axle
/obj/vehicle/sealed/modular/proc/get_front_wheels()
	RETURN_TYPE(/list)
	var/front
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(isnull(front) || wheel.y_offset > front)
			front = wheel.y_offset
	. = list()
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(wheel.y_offset == front)
			. += wheel

/// How well the front wheels hold the road, from 0 to 1. It is the front wheels that turn the vehicle.
/obj/vehicle/sealed/modular/proc/get_steer_traction()
	var/list/wheels = get_front_wheels()
	if(!length(wheels))
		return 1
	var/total = 0
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		total += wheel.get_road_efficiency()
	return clamp(total / length(wheels), 0, 1)

/// How much of its steering lock the vehicle has: tyres that have lost their air or are gone leave less of it, ordinary wear doesn't
/obj/vehicle/sealed/modular/proc/get_steer_lock_factor()
	var/list/wheels = get_front_wheels()
	if(!length(wheels))
		return 1
	var/total = 0
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		total += wheel.is_functional() ? wheel.get_pressure_factor() : 0
	return clamp(total / length(wheels), 0, 1)

/// The grip a vehicle turns on: it gets no more than its front wheels can hold, and no more than its driven wheels can
/obj/vehicle/sealed/modular/proc/get_handling_traction()
	return min(get_drive_traction(), get_steer_traction())

/**
 * How many degrees the road wheels are dragged off straight by the wheels that grip less than the others. A flat or
 * wrecked wheel pulls the vehicle toward its own side, the front ones most, and the pull grows with speed. Tyres worn
 * evenly on both sides pull nowhere.
 */
/obj/vehicle/sealed/modular/proc/get_wheel_pull()
	var/mph = get_speed_mph()
	if(mph <= 0)
		return 0
	var/list/front_wheels = get_front_wheels()
	var/pull = 0
	var/weight = 0
	for(var/datum/vehicle_part/wheel/wheel in parts)
		var/share = (wheel in front_wheels) ? VEHICLE_STEER_FRONT_WEIGHT : 1
		weight += share
		pull += share * (1 - wheel.get_road_efficiency()) * get_wheel_side(wheel)
	if(weight <= 0)
		return 0
	return pull / weight * VEHICLE_PULL_DEGREES * min(1, mph / VEHICLE_PULL_MPH)

/// Jerks the road wheels by some degrees, right being positive
/obj/vehicle/sealed/modular/proc/jolt_wheel(degrees)
	settle_wheel()
	wheel_angle = clamp(wheel_angle + degrees, -VEHICLE_STEER_MAX_ANGLE, VEHICLE_STEER_MAX_ANGLE)
	push_driver_ui()

/// A shake for everybody aboard, spaced out so a run of hits doesn't pile them up
/obj/vehicle/sealed/modular/proc/shake_riders(duration, strength)
	if(world.time < next_shake_time)
		return
	next_shake_time = world.time + VEHICLE_SKID_COOLDOWN
	for(var/mob/living/rider in occupants)
		shake_camera(rider, duration, strength)

/// The tyre has just been hit. Called once the hit has left it in one piece, with blowout set when it burst at once.
/obj/vehicle/sealed/modular/proc/on_tyre_hit(datum/vehicle_part/wheel/wheel, blowout)
	var/speed_before = get_speed_mph()
	var/message = "A tyre of [src] is punctured and starts to leak!"
	if(blowout)
		message = "A tyre of [src] bursts!"
	playsound(src, blowout ? 'sound/effects/bang.ogg' : 'sound/machines/hiss.ogg', 50, TRUE)
	visible_message(span_danger(message))
	recalculate_stats()
	if(!has_transmission || !isturf(loc))
		return
	var/side = get_wheel_side(wheel) || 1
	if(blowout && speed_before >= VEHICLE_BLOWOUT_SPIN_MPH)
		spin_out(side, "A tyre blows out and [src] spins out of control!")
		return
	shake_riders(3, 1)
	if(blowout)
		jolt_wheel(side * VEHICLE_SHOT_JOLT)

/// Called each tile: leaking tyres lose air and flat ones grind on their rims
/obj/vehicle/sealed/modular/proc/roll_tyres()
	var/changed = FALSE
	var/rim_riding = FALSE
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(wheel.age_patch())
			changed = TRUE
			tell_driver(span_warning("The tape on a tyre of [src] peels away, and the tyre starts to leak again!"))
		var/was_flat = wheel.is_flat()
		if(wheel.leak_air())
			if(wheel.pressure < VEHICLE_FLAT_PRESSURE)
				changed = TRUE
			if(!was_flat && wheel.is_flat())
				visible_message(span_warning("A tyre of [src] goes flat!"))
				tell_driver(span_userdanger("A tyre has gone flat, and [src] pulls to one side!"))
			else if(!was_flat && !wheel.soft_warned && wheel.pressure < VEHICLE_SOFT_PRESSURE)
				wheel.soft_warned = TRUE
				tell_driver(span_warning("[src] feels soft on one side. A tyre is losing air."))
		if(wheel.is_flat())
			rim_riding = TRUE
			changed = wheel.add_wear(VEHICLE_RIM_WEAR * wheel.get_deflation()) || changed
	if(rim_riding && world.time >= next_rim_noise)
		next_rim_noise = world.time + VEHICLE_RIM_NOISE_COOLDOWN
		do_sparks(1, FALSE, src)
		playsound(src, 'sound/effects/clangsmall1.ogg', 40, TRUE)
		shake_riders(2, 1)
	if(changed)
		recalculate_stats()

/// How many tyres are flat or losing air
/obj/vehicle/sealed/modular/proc/count_flat_tyres()
	. = 0
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(wheel.is_flat() || (wheel.is_functional() && wheel.leak > 0))
			.++

/// The tyre that most needs mending, or null when every tyre is sound
/obj/vehicle/sealed/modular/proc/get_patchable_wheel()
	var/datum/vehicle_part/wheel/worst
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(!wheel.is_functional() || (wheel.leak <= 0 && wheel.pressure >= VEHICLE_PATCHED_PRESSURE))
			continue
		if(!worst || wheel.pressure < worst.pressure)
			worst = wheel
	return worst

/// Patches the tyre that needs it most with a strip of tape. Returns FALSE when there is nothing to patch, so the tape goes on to do whatever else it does.
/obj/vehicle/sealed/modular/proc/patch_tyre_with(obj/item/stack/sticky_tape/tape, mob/user)
	var/datum/vehicle_part/wheel/target = get_patchable_wheel()
	if(!target)
		return FALSE
	if(is_occupant(user))
		to_chat(user, span_warning("You can't work on [src] from the inside."))
		return TRUE
	user.visible_message(span_notice("[user] starts taping up a tyre of [src]."), span_notice("You start taping up a tyre of [src]."))
	if(!do_after(user, 30, target = src) || !(target in parts) || !tape.use(1))
		return TRUE
	if(target.patch())
		recalculate_stats()
		to_chat(user, span_notice("You tape up the tyre, which holds air again. The tape won't last: plug it properly with the wheel off, or fit a spare."))
	return TRUE

//Brakes

/// How much bite the brakes have left, from 1 (cool) to 1 - VEHICLE_BRAKE_FADE (cooked)
/obj/vehicle/sealed/modular/proc/get_brake_efficiency()
	return 1 - VEHICLE_BRAKE_FADE * clamp((brake_heat - VEHICLE_BRAKE_FADE_START) / (1 - VEHICLE_BRAKE_FADE_START), 0, 1)

/// Called each tile: stamping on the brakes at speed heats them, rolling lets them cool
/obj/vehicle/sealed/modular/proc/update_brakes()
	if(!has_transmission)
		return
	var/mph = get_speed_mph()
	if(world.time < brake_until && mph > 0)
		brake_heat = min(1, brake_heat + mph / 100 * VEHICLE_BRAKE_HEAT_PER_TILE * get_load_strain())
	else
		brake_heat = max(0, brake_heat - VEHICLE_BRAKE_COOL_PER_TILE)
	if(brake_heat >= VEHICLE_BRAKE_FADE_START + 0.2 && !brakes_warned)
		brakes_warned = TRUE
		tell_driver(span_warning("The brakes are smoking and starting to fade!"))
	else if(brake_heat < VEHICLE_BRAKE_FADE_START * 0.6)
		brakes_warned = FALSE

//Suspension

/// Wears the suspension out a little, and says so the first time it is bad enough to notice
/obj/vehicle/sealed/modular/proc/add_suspension_wear(amount)
	if(amount <= 0)
		return
	suspension_wear = min(1, suspension_wear + amount)
	if(suspension_wear >= VEHICLE_SUSPENSION_NOTICE && !suspension_warned)
		suspension_warned = TRUE
		tell_driver(span_warning("The suspension groans, and [src] wallows through the bends."))

/// Called each tile: rough ground at speed beats up the suspension
/obj/vehicle/sealed/modular/proc/wear_suspension()
	if(!istype(loc, /turf/open))
		return
	var/turf/open/ground = loc
	var/mph = get_speed_mph()
	if(ground.slowdown <= 0 || mph < 5)
		return
	add_suspension_wear(ground.slowdown * mph / 40 * VEHICLE_SUSPENSION_WEAR_PER_TILE * get_load_strain())

/// Tunes the suspension up with a screwdriver
/obj/vehicle/sealed/modular/proc/service_suspension(obj/item/screwdriver, mob/user)
	user.visible_message(span_notice("[user] starts servicing [src]'s suspension."), span_notice("You start servicing [src]'s suspension."))
	if(!screwdriver.use_tool(src, user, 40, volume = 50))
		return
	suspension_wear = max(0, suspension_wear - VEHICLE_SERVICE_AMOUNT / VEHICLE_WEAR_MAX)
	if(suspension_wear < VEHICLE_SUSPENSION_NOTICE)
		suspension_warned = FALSE
	to_chat(user, span_notice("You tune up [src]'s suspension, which is now [round(suspension_wear * 100)]% worn."))

/// Everything a tile of travel does to the tyres, brakes and suspension
/obj/vehicle/sealed/modular/proc/roll_chassis()
	hit_road_hazards()
	roll_tyres()
	update_brakes()
	wear_suspension()
