/**
 * A coupling that lets the vehicle haul another one. The hauled vehicle follows the tow vehicle
 * tile for tile, its mass counts against the tow vehicle's engine, and the hitch gives out if it breaks.
 */
/datum/vehicle_part/hitch
	name = "tow hitch"
	desc = "A heavy coupling for hauling another vehicle."
	slot = VPART_SLOT_HITCH
	max_integrity = 120
	mass = 40
	item_icon = 'icons/obj/stack_objects.dmi'
	item_icon_state = "sheet-metal"
	/// Heaviest vehicle this hitch can haul
	var/max_tow_mass = 1500

/datum/vehicle_part/hitch/on_break()
	vehicle?.stop_towing()
	return ..()

/datum/vehicle_part/hitch/on_remove(obj/vehicle/sealed/modular/V)
	V?.stop_towing()
	return ..()

/// Equipment bolted to the outside of the frame that changes how the vehicle behaves
/datum/vehicle_part/tool
	name = "mounted tool"
	desc = "Something useful bolted to the frame."
	slot = VPART_SLOT_TOOL
	max_integrity = 100
	mass = 30
	item_icon = 'icons/obj/stack_objects.dmi'
	item_icon_state = "sheet-metal"
	/// Multiplies the damage the vehicle deals when it rams something
	var/ram_damage_mult = 1
	/// Multiplies the damage the vehicle takes from its own ramming
	var/recoil_mult = 1
	/// Extra range the headlights reach
	var/light_bonus = 0
	/// Battery charge per second it asks for while the headlights are on
	var/power_draw = 0
	/// Multiplies the injury a crash does to the people aboard
	var/crash_factor = 1
	/// Multiplies the damage done to anybody the vehicle runs down
	var/runover_mult = 1

/// Blades along both flanks that rake whatever is alongside: tyres first, then the bodywork
/datum/vehicle_part/tool/side_blades
	name = "side blades"
	desc = "Steel blades and spikes along both flanks. They shred the tyres of a vehicle that gets alongside, and cut down whoever is in the way."
	mass = 35
	max_integrity = 120
	runover_mult = VEHICLE_BLADE_RUNOVER

/// A heavy blade that shoves things out of the way, and takes the impact so the vehicle doesn't have to
/datum/vehicle_part/tool/plow
	name = "plow blade"
	desc = "A reinforced blade that hits harder and shields the front from the recoil."
	mass = 60
	max_integrity = 160
	ram_damage_mult = 1.5
	recoil_mult = 0.5

/// A tubular steel guard across the nose: lighter than a plow, but it still bites and soaks up some of the recoil
/datum/vehicle_part/tool/bull_bar
	name = "bull bar"
	desc = "Welded steel tubing across the nose. It hits harder and takes some of the recoil of a ram."
	mass = 40
	max_integrity = 140
	ram_damage_mult = 1.25
	recoil_mult = 0.7

/// A welded tubular cage around the cabin that keeps the roof from folding in
/datum/vehicle_part/tool/roll_cage
	name = "roll cage"
	desc = "A welded steel cage around the cabin. It takes a lot of the injury out of a crash."
	mass = 50
	max_integrity = 150
	crash_factor = VEHICLE_CAGE_CRASH_FACTOR

/// A bank of lamps that lights up a long way
/datum/vehicle_part/tool/floodlight
	name = "floodlight"
	desc = "A bank of lamps that throws the headlights further."
	mass = 15
	max_integrity = 50
	light_bonus = 3
	power_draw = 0.6

/// A magazine of road hazards bolted to the back of the vehicle, that the driver drops without having to leave the seat
/datum/vehicle_part/tool/hazard_rack
	name = "hazard rack"
	desc = "A chute at the back that holds spike strips, caltrops, oil canisters and mines, and drops them on the road at the pull of a lever."
	mass = 25
	max_integrity = 80
	/// What it holds, as entries of list(item type, charges), the one loaded last first out
	var/list/stock = list()

/datum/vehicle_part/tool/hazard_rack/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	V.ensure_hazard_action()

/datum/vehicle_part/tool/hazard_rack/on_remove(obj/vehicle/sealed/modular/V)
	spill(V?.drop_location())
	return ..()

/datum/vehicle_part/tool/hazard_rack/on_vehicle_destroy(obj/vehicle/sealed/modular/V)
	spill(V?.drop_location())

/datum/vehicle_part/tool/hazard_rack/get_condition_text()
	return "[..()], holding [length(stock)]/[VEHICLE_RACK_CAPACITY]"

/// Puts a kit in. The kit is used up. Returns TRUE if there was room.
/datum/vehicle_part/tool/hazard_rack/proc/load_kit(obj/item/road_hazard/kit)
	if(length(stock) >= VEHICLE_RACK_CAPACITY)
		return FALSE
	stock += list(list(kit.type, kit.charges))
	qdel(kit)
	return TRUE

/// Takes the kit loaded last out of the rack as an item that is not anywhere yet, or null if the rack is empty
/datum/vehicle_part/tool/hazard_rack/proc/take_kit()
	RETURN_TYPE(/obj/item/road_hazard)
	if(!length(stock))
		return null
	var/list/entry = stock[length(stock)]
	stock.len--
	var/kit_type = entry[1]
	var/obj/item/road_hazard/kit = new kit_type(null)
	kit.charges = entry[2]
	return kit

/// Everything in the rack falls out onto the ground
/datum/vehicle_part/tool/hazard_rack/proc/spill(atom/where)
	while(length(stock))
		var/obj/item/road_hazard/kit = take_kit()
		if(where)
			kit.forceMove(where)
		else
			qdel(kit)

/// A bottle of nitrous oxide plumbed into the intake. A charge is a few seconds of extra top speed, paid for in fuel, heat and engine wear.
/datum/vehicle_part/tool/nitro
	name = "nitrous system"
	desc = "A bottle of nitrous oxide plumbed into the intake, for a few seconds of terrifying speed."
	mass = 20
	max_integrity = 60
	/// Charges left in the bottle
	var/charges = 0
	var/max_charges = VEHICLE_NITRO_CAPACITY

/datum/vehicle_part/tool/nitro/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	V.ensure_nitro_action()

/datum/vehicle_part/tool/nitro/on_remove(obj/vehicle/sealed/modular/V)
	V?.end_nitro()
	return ..()

/datum/vehicle_part/tool/nitro/on_break()
	vehicle?.end_nitro()
	return ..()

/datum/vehicle_part/tool/nitro/get_condition_text()
	return "[..()], holding [charges]/[max_charges] charges"

/// A refill for a nitrous system
/obj/item/vehicle_nitro_canister
	name = "nitrous canister"
	desc = "A small canister of compressed nitrous oxide. Use it on a vehicle with a nitrous system to refill it."
	icon = 'icons/mecha/mech_bay.dmi'
	icon_state = "jerrycan"
	w_class = WEIGHT_CLASS_NORMAL

//Nitrous

/obj/vehicle/sealed/modular/proc/get_nitro()
	RETURN_TYPE(/datum/vehicle_part/tool/nitro)
	for(var/datum/vehicle_part/tool/nitro/nitro in parts)
		if(nitro.is_functional())
			return nitro

/// Makes sure the driver has the button for the nitrous, for a vehicle that was fitted with it later
/obj/vehicle/sealed/modular/proc/ensure_nitro_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/nitro in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/nitro, VEHICLE_CONTROL_DRIVE)

/// Pours a canister into the nitrous system. Returns TRUE if the item was used.
/obj/vehicle/sealed/modular/proc/try_load_nitro(obj/item/I, mob/user)
	if(!istype(I, /obj/item/vehicle_nitro_canister))
		return FALSE
	var/datum/vehicle_part/tool/nitro/nitro = get_nitro()
	if(!nitro)
		return FALSE
	if(nitro.charges >= nitro.max_charges)
		to_chat(user, span_warning("The [nitro.name] is already full."))
		return TRUE
	nitro.charges++
	to_chat(user, span_notice("You refill the [nitro.name] from [I]."))
	qdel(I)
	return TRUE

/// Why the nitrous can't be fired right now, or null if it can
/obj/vehicle/sealed/modular/proc/get_nitro_blocker()
	var/datum/vehicle_part/tool/nitro/nitro = get_nitro()
	if(!nitro)
		return "[src] has no working nitrous system."
	if(nitro_active)
		return "The nitrous is already flowing."
	if(world.time < nitro_ready_at)
		return "The nitrous lines are still recharging."
	if(nitro.charges <= 0)
		return "The nitrous bottle is empty."
	return get_drive_blocker()

/// Opens the nitrous: a few seconds of higher top speed. Returns TRUE if it fired.
/obj/vehicle/sealed/modular/proc/start_nitro(mob/user)
	var/blocker = get_nitro_blocker()
	if(blocker)
		if(user)
			to_chat(user, span_warning(blocker))
		return FALSE
	if(!burn_fuel(VEHICLE_NITRO_FUEL_BURN))
		return FALSE
	var/datum/vehicle_part/tool/nitro/nitro = get_nitro()
	nitro.charges--
	var/old_delay = movedelay
	nitro_active = TRUE
	nitro_ready_at = world.time + VEHICLE_NITRO_COOLDOWN
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		engine.add_wear(VEHICLE_NITRO_WEAR)
		if(engine.add_heat(VEHICLE_NITRO_HEAT))
			heat_tier_changed(engine)
	recalculate_stats()
	rescale_speed(old_delay)
	nitro_timer = addtimer(CALLBACK(src, PROC_REF(end_nitro)), VEHICLE_NITRO_DURATION, TIMER_STOPPABLE)
	playsound(src, 'sound/machines/hiss.ogg', 70, TRUE)
	shake_riders(4, 2)
	tell_occupants(span_userdanger("Nitrous! [src] lunges forward!"))
	return TRUE

/// The nitrous runs out, or the system is lost
/obj/vehicle/sealed/modular/proc/end_nitro()
	if(!nitro_active)
		return
	nitro_active = FALSE
	if(nitro_timer)
		deltimer(nitro_timer)
		nitro_timer = null
	if(QDELETED(src))
		return
	var/old_delay = movedelay
	recalculate_stats()
	rescale_speed(old_delay)
	tell_driver(span_notice("The nitrous runs out."))

/// Keeps the speed in miles per hour where it was after the top speed changed from a different delay
/obj/vehicle/sealed/modular/proc/rescale_speed(old_delay)
	if(old_delay > 0 && movedelay > 0)
		speed_frac = clamp(speed_frac * movedelay / old_delay, 0, 1)

/datum/action/vehicle/sealed/modular/nitro
	name = "Nitrous Boost"
	desc = "Open the nitrous for a few seconds of extra top speed. It burns fuel, heats the engine and wears it."
	button_icon_state = "nitro"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 6
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/nitro/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.start_nitro(owner)

/// A launcher on the nose that fires a barbed harpoon on a chain into another vehicle. The vehicle on the end of the chain
/// drags, and so does the one holding it, until the chain comes loose, is stretched too far or breaks off with the launcher.
/datum/vehicle_part/tool/harpoon
	name = "harpoon launcher"
	desc = "A chain gun for a barbed harpoon. It hooks a vehicle ahead and drags at it until the chain comes loose."
	mass = 45
	max_integrity = 90

/datum/vehicle_part/tool/harpoon/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	V.ensure_harpoon_action()

/datum/vehicle_part/tool/harpoon/on_remove(obj/vehicle/sealed/modular/V)
	V?.release_harpoon()
	return ..()

/datum/vehicle_part/tool/harpoon/on_break()
	vehicle?.release_harpoon()
	return ..()

/datum/vehicle_part/tool/harpoon/get_condition_text()
	return "[..()], [vehicle?.hook_target ? "hooked on" : "ready"]"

//Harpoon

/obj/vehicle/sealed/modular/proc/get_harpoon()
	RETURN_TYPE(/datum/vehicle_part/tool/harpoon)
	for(var/datum/vehicle_part/tool/harpoon/harpoon in parts)
		if(harpoon.is_functional())
			return harpoon

/// Makes sure the driver has the button for the harpoon, for a vehicle that was fitted with one later
/obj/vehicle/sealed/modular/proc/ensure_harpoon_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/harpoon in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/harpoon, VEHICLE_CONTROL_DRIVE)

/// Whether a straight line of tiles from this vehicle to the other is clear of walls
/obj/vehicle/sealed/modular/proc/harpoon_line_clear(obj/vehicle/sealed/modular/other)
	var/turf/origin = get_turf(src)
	var/turf/destination = get_turf(other)
	for(var/turf/step in getline(origin, destination))
		if(step == origin || step == destination)
			continue
		if(step.density || step.opacity)
			return FALSE
	return TRUE

/// The closest vehicle ahead, inside range and the cone in front of the nose, with a clear line to it
/obj/vehicle/sealed/modular/proc/find_harpoon_target()
	RETURN_TYPE(/obj/vehicle/sealed/modular)
	var/obj/vehicle/sealed/modular/best
	var/best_distance = INFINITY
	for(var/obj/vehicle/sealed/modular/other in range(VEHICLE_HARPOON_RANGE, src))
		if(other == src || other.hooked_by || other.z != z || get_turf(other) == get_turf(src))
			continue
		if(abs(get_heading_error(Get_Angle(src, other), get_nose_angle())) > VEHICLE_HARPOON_ARC * 0.5)
			continue
		var/distance = get_dist(src, other)
		if(distance >= best_distance || !harpoon_line_clear(other))
			continue
		best = other
		best_distance = distance
	return best

/// Why the harpoon can't be fired right now, or null if it can
/obj/vehicle/sealed/modular/proc/get_harpoon_blocker()
	if(!get_harpoon())
		return "[src] has no working harpoon launcher."
	if(hook_target)
		return "The harpoon is already hooked on."
	if(world.time < harpoon_ready_at)
		return "The harpoon is still being reeled in."

/// Fires the harpoon at the closest vehicle ahead. Returns TRUE if it hooked something.
/obj/vehicle/sealed/modular/proc/fire_harpoon(mob/user)
	var/blocker = get_harpoon_blocker()
	if(blocker)
		if(user)
			to_chat(user, span_warning(blocker))
		return FALSE
	var/obj/vehicle/sealed/modular/other = find_harpoon_target()
	if(!other)
		if(user)
			to_chat(user, span_warning("There is no vehicle ahead in reach of the harpoon."))
		return FALSE
	harpoon_ready_at = world.time + VEHICLE_HARPOON_COOLDOWN
	harpoon_expires = world.time + VEHICLE_HARPOON_HOLD
	hook_target = other
	other.hooked_by = src
	hook_chain = Beam(other, icon_state = "chain", time = INFINITY, maxdistance = INFINITY)
	harpoon_timer = addtimer(CALLBACK(src, PROC_REF(check_harpoon)), 10, TIMER_STOPPABLE)
	var/old_delay = movedelay
	recalculate_stats()
	rescale_speed(old_delay)
	old_delay = other.movedelay
	other.recalculate_stats()
	other.rescale_speed(old_delay)
	playsound(src, 'sound/weapons/sound_weapons_mech_autocannon.ogg', 60, TRUE)
	visible_message(span_danger("[src] fires a harpoon into [other]!"))
	other.take_damage(VEHICLE_HARPOON_DAMAGE, BRUTE, "melee", FALSE)
	other.tell_occupants(span_userdanger("A harpoon slams into [other] and the chain goes taut!"))
	other.shake_riders(5, 2)
	other.jolt_wheel(SIGN(get_heading_error(Get_Angle(other, src), other.get_nose_angle())) * VEHICLE_SHOT_JOLT)
	tell_driver(span_notice("The harpoon bites into [other]."))
	return TRUE

/// Once a second while hooked: the chain snaps if it is stretched too far or the line is lost, and comes loose when its time is up
/obj/vehicle/sealed/modular/proc/check_harpoon()
	harpoon_timer = null
	var/obj/vehicle/sealed/modular/other = hook_target
	if(!other || QDELETED(other))
		release_harpoon()
		return
	if(world.time >= harpoon_expires)
		release_harpoon()
		return
	if(other.z != z || get_dist(src, other) > VEHICLE_HARPOON_RANGE + VEHICLE_HARPOON_SNAP_EXTRA || !harpoon_line_clear(other))
		release_harpoon(FALSE, TRUE)
		return
	harpoon_timer = addtimer(CALLBACK(src, PROC_REF(check_harpoon)), 10, TIMER_STOPPABLE)

/// Lets go of the vehicle on the end of the chain. The chain comes loose by itself, or snaps when snapped is set.
/obj/vehicle/sealed/modular/proc/release_harpoon(quiet = FALSE, snapped = FALSE)
	var/obj/vehicle/sealed/modular/other = hook_target
	if(harpoon_timer)
		deltimer(harpoon_timer)
		harpoon_timer = null
	QDEL_NULL(hook_chain)
	if(!other)
		return
	hook_target = null
	other.hooked_by = null
	if(!QDELETED(other))
		var/old_delay = other.movedelay
		other.recalculate_stats()
		other.rescale_speed(old_delay)
		other.tell_driver(span_notice("The harpoon chain falls away from [other]."))
	if(quiet)
		return
	var/old_self = movedelay
	recalculate_stats()
	rescale_speed(old_self)
	tell_driver(span_notice("[snapped ? "The harpoon chain snaps!" : "The harpoon comes loose and the chain reels in."]"))

/datum/action/vehicle/sealed/modular/harpoon
	name = "Fire Harpoon"
	desc = "Hook the closest vehicle ahead with a barbed harpoon. Both vehicles drag while the chain holds."
	button_icon_state = "harpoon"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 3
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/harpoon/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.fire_harpoon(owner)

//Vehicle side

/// How much more the vehicle does to somebody it runs down, from its blades
/obj/vehicle/sealed/modular/proc/get_runover_multiplier()
	. = 1
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. *= tool.runover_mult

/// Whether the other vehicle is alongside this one rather than dead ahead or behind, so a blade on the flank can reach it
/obj/vehicle/sealed/modular/proc/is_alongside(obj/vehicle/sealed/modular/other)
	return get_relative_side(get_dir(src, other)) != 0

/**
 * Rakes the other vehicle with the blades along this one's flanks. The tyres on the side that met the blades are cut, and burst
 * when the closing speed is high, and the bodywork on that side is gouged. Does nothing if the other isn't alongside or
 * the vehicles are barely touching.
 */
/obj/vehicle/sealed/modular/proc/rake_with_blades(obj/vehicle/sealed/modular/other, closing)
	if(closing < VEHICLE_BLADE_MPH || !is_alongside(other))
		return FALSE
	var/datum/vehicle_part/tool/side_blades/blades
	for(var/datum/vehicle_part/tool/side_blades/candidate in parts)
		if(candidate.is_functional())
			blades = candidate
			break
	if(!blades)
		return FALSE
	var/hit_dir = get_dir(other, src)
	var/side = other.get_relative_side(hit_dir)
	var/burst = closing >= VEHICLE_BLADE_BURST_MPH
	var/shredded = 0
	for(var/datum/vehicle_part/wheel/wheel in other.parts)
		if(shredded >= VEHICLE_BLADE_WHEELS)
			break
		if(!wheel.is_functional() || wheel.is_flat())
			continue
		var/wheel_side = other.get_wheel_side(wheel)
		if(wheel_side && wheel_side != side)
			continue
		wheel.puncture(!burst)
		other.on_tyre_hit(wheel, burst)
		shredded++
	playsound(other, 'sound/effects/bang.ogg', 40, TRUE)
	do_sparks(2, FALSE, other)
	visible_message(span_danger("[src]'s blades rake along [other]!"))
	other.take_damage(VEHICLE_BLADE_DAMAGE, BRUTE, "melee", FALSE, hit_dir)
	blades.take_damage(VEHICLE_BLADE_WEAR)
	return TRUE

/// How hard the vehicle hits when it rams, from its mounted tools and any spikes on its front
/obj/vehicle/sealed/modular/proc/get_ram_multiplier()
	. = 1 + get_spike_damage(dir) * VEHICLE_SPIKE_RAM_PER_POINT
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. *= tool.ram_damage_mult

/// How much of its own ramming the vehicle feels, from its mounted tools
/obj/vehicle/sealed/modular/proc/get_recoil_multiplier()
	. = 1
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. *= tool.recoil_mult

/// How much of a crash's injury the people aboard still feel, from the cage around them
/obj/vehicle/sealed/modular/proc/get_crash_injury_factor()
	. = 1
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. *= tool.crash_factor

/// How far the headlights reach with every working floodlight added in
/obj/vehicle/sealed/modular/proc/get_headlight_range()
	. = headlight_range
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. += tool.light_bonus

/// Changes the light to match the lamps that are still working. The light is a beam in the way the vehicle faces.
/obj/vehicle/sealed/modular/proc/refresh_headlights()
	var/powered = !uses_electrics || get_battery_charge() > 0
	var/wanted = headlights_on && powered ? get_headlight_range() : 0
	if(!wanted)
		set_light_on(FALSE)
		set_light_range(0)
		return
	set_light_range(wanted)
	set_light_on(TRUE)

//Towing

/obj/vehicle/sealed/modular/proc/get_hitch()
	for(var/datum/vehicle_part/hitch/hitch in parts)
		if(hitch.is_functional())
			return hitch

/// Why other cannot be hitched behind this vehicle, or null if it can
/obj/vehicle/sealed/modular/proc/get_tow_blocker(obj/vehicle/sealed/modular/other)
	var/datum/vehicle_part/hitch/hitch = get_hitch()
	if(!hitch)
		return "[src] has no working tow hitch."
	if(other == src)
		return "[src] can't tow itself."
	if(towing)
		return "[src] is already towing [towing]."
	if(towed_by)
		return "[src] is being towed itself."
	if(other.towing || other.towed_by)
		return "[other] is already hitched to something."
	if(other.z != z || get_dist(src, other) > 1)
		return "[other] is too far away."
	if(other.total_mass > hitch.max_tow_mass)
		return "[other] is too heavy for [src]'s hitch."

/// Hitches other behind this vehicle. Returns TRUE if it was hitched.
/obj/vehicle/sealed/modular/proc/start_towing(obj/vehicle/sealed/modular/other)
	if(get_tow_blocker(other))
		return FALSE
	other.stop_engine()
	towing = other
	other.towed_by = src
	RegisterSignal(other, COMSIG_VEHICLE_STATS_UPDATED, .proc/on_trailer_changed)
	RegisterSignal(other, COMSIG_PARENT_QDELETING, .proc/on_trailer_deleted)
	recalculate_stats()
	playsound(src, 'sound/items/ratchet.ogg', 50, TRUE)
	visible_message(span_notice("[src] is hitched to [other]."))
	return TRUE

/// Lets go of the vehicle being towed. Returns TRUE if there was one.
/obj/vehicle/sealed/modular/proc/stop_towing(silent = FALSE)
	if(!towing)
		return FALSE
	var/obj/vehicle/sealed/modular/other = towing
	towing = null
	UnregisterSignal(other, list(COMSIG_VEHICLE_STATS_UPDATED, COMSIG_PARENT_QDELETING))
	other.towed_by = null
	if(!QDELETED(src))
		recalculate_stats()
		if(!silent)
			visible_message(span_notice("[src] is unhitched from [other]."))
	return TRUE

/obj/vehicle/sealed/modular/proc/on_trailer_changed(datum/source)
	SIGNAL_HANDLER
	recalculate_stats()

/obj/vehicle/sealed/modular/proc/on_trailer_deleted(datum/source)
	SIGNAL_HANDLER
	stop_towing(TRUE)

/// Drags the trailer into the tile this vehicle just left. The tow line snaps if it can't follow.
/obj/vehicle/sealed/modular/proc/pull_trailer(turf/vacated)
	if(!towing || !vacated)
		return
	var/obj/vehicle/sealed/modular/trailer = towing
	if(trailer.z == vacated.z && get_dist(trailer, vacated) <= 1)
		var/step_dir = get_dir(trailer, vacated)
		var/step_metres = VEHICLE_METERS_PER_TILE * ((step_dir & (step_dir - 1)) ? SQRT_2 : 1)
		// Moving turns the trailer to face the step, so where its nose pointed has to be noted first
		var/trailer_nose = trailer.get_nose_angle()
		// The trailer's step takes as long as the one that pulled it, however much further one of them went
		var/step_time = max(world.tick_lag, step_due - world.time)
		trailer.set_glide_size(get_step_glide(step_time, step_dir))
		// A trailer already on that turf has the tail of this vehicle clear of it once the vehicle has moved on
		if(trailer.loc != vacated)
			trailer.Move(vacated, step_dir)
		if(trailer.loc == vacated)
			trailer.swing_to_follow(get_nose_angle(), step_metres, trailer_nose)
			trailer.lean_to_nose(step_time)
			return
	visible_message(span_warning("The tow line between [src] and [trailer] snaps!"))
	stop_towing(TRUE)

/// Hitches the nearest vehicle that can be towed, preferring the one directly behind. Returns an error for the user, or null.
/obj/vehicle/sealed/modular/proc/hitch_nearby()
	var/list/candidates = list()
	for(var/obj/vehicle/sealed/modular/other in get_step(src, turn(dir, 180)))
		candidates += other
	for(var/obj/vehicle/sealed/modular/other in orange(1, src))
		candidates |= other
	if(!length(candidates))
		return "There is no vehicle next to [src] to hitch."
	var/first_error
	for(var/obj/vehicle/sealed/modular/other in candidates)
		var/blocker = get_tow_blocker(other)
		if(!blocker)
			start_towing(other)
			return null
		first_error ||= blocker
	return first_error

/// Hitches or unhitches by hand from outside, with grab intent. Returns TRUE if the click was used.
/obj/vehicle/sealed/modular/proc/hitch_by_hand(mob/user)
	var/obj/vehicle/sealed/modular/tower = towed_by || (towing && src)
	if(tower)
		var/obj/vehicle/sealed/modular/trailer = tower.towing
		user.visible_message(span_notice("[user] unhooks [trailer] from [tower]."), span_notice("You unhook [trailer] from [tower]."))
		tower.stop_towing(TRUE)
		return TRUE
	for(var/obj/vehicle/sealed/modular/candidate in orange(1, src))
		if(candidate.get_hitch() && !candidate.get_tow_blocker(src))
			user.visible_message(span_notice("[user] starts hooking [src] up to [candidate]."), span_notice("You start hooking [src] up to [candidate]."))
			if(!do_after(user, 20, target = src) || candidate.get_tow_blocker(src))
				return TRUE
			candidate.start_towing(src)
			return TRUE
	return FALSE

/datum/action/vehicle/sealed/modular/hitch
	name = "Hitch / Unhitch"
	desc = "Hitch the vehicle next to you behind this one, or let go of the one it is hauling."
	button_icon_state = "hitch"
	drawer_type = /datum/action/drawer/vehicle/cabin
	control_order = 5
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/hitch/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(modular_vehicle.towing)
		modular_vehicle.stop_towing()
		return
	var/error = modular_vehicle.hitch_nearby()
	if(error)
		to_chat(owner, span_warning(error))
