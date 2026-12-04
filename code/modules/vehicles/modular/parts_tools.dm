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

/// A heavy blade that shoves things out of the way, and takes the impact so the vehicle doesn't have to
/datum/vehicle_part/tool/plow
	name = "plow blade"
	desc = "A reinforced blade that hits harder and shields the front from the recoil."
	mass = 60
	max_integrity = 160
	ram_damage_mult = 1.5
	recoil_mult = 0.5

/// A bank of lamps that lights up a long way
/datum/vehicle_part/tool/floodlight
	name = "floodlight"
	desc = "A bank of lamps that throws the headlights further."
	mass = 15
	max_integrity = 50
	light_bonus = 3
	power_draw = 0.6

//Vehicle side

/// How hard the vehicle hits when it rams, from its mounted tools
/obj/vehicle/sealed/modular/proc/get_ram_multiplier()
	. = 1
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. *= tool.ram_damage_mult

/// How much of its own ramming the vehicle feels, from its mounted tools
/obj/vehicle/sealed/modular/proc/get_recoil_multiplier()
	. = 1
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. *= tool.recoil_mult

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
	button_icon_state = "car_rtd"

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
