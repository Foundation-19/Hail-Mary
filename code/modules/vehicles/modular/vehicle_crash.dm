// Running people over, crashing and seatbelts. Speeds are in miles per hour, as get_speed_mph gives them.

/obj/vehicle/sealed/modular
	/// The way the last thing the vehicle ran into lay, for a crash to throw people towards
	var/last_bump_dir
	/// Set when the move that just failed was somebody being run over, which slows the vehicle without stopping it
	var/plowed = FALSE

//Seatbelts

/// Fastens or unbuckles the seatbelt of whoever is sitting in a seat. Returns TRUE if it changed.
/obj/vehicle/sealed/modular/proc/toggle_seatbelt(mob/user)
	var/datum/vehicle_part/seat/seat = get_seat_of(user)
	if(!seat)
		to_chat(user, span_warning("You are not strapped into a seat."))
		return FALSE
	if(user.incapacitated())
		to_chat(user, span_warning("You can't do that right now."))
		return FALSE
	seat.belted = !seat.belted
	playsound(src, 'sound/effects/plastic_click.ogg', 40, TRUE)
	to_chat(user, span_notice("You [seat.belted ? "fasten" : "unbuckle"] your seatbelt."))
	return TRUE

/datum/action/vehicle/sealed/modular/seatbelt
	name = "Toggle Seatbelt"
	desc = "Buckle up or unbuckle. A seatbelt keeps you in your seat in a crash, but you can't leave or change seats while it's fastened."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_overload_off"

/datum/action/vehicle/sealed/modular/seatbelt/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(modular_vehicle.toggle_seatbelt(owner))
		button_icon_state = "mech_overload_[modular_vehicle.get_seat_of(owner)?.belted ? "on" : "off"]"
		UpdateButtonIcon()

//Running people over

/**
 * Hits somebody in the way of the vehicle. Anyone in the way at a run is hit whatever the driver means, while at a crawl
 * only a driver on harm intent does it. A hit that doesn't stop the vehicle is a vehicle plowing through, slowing it a
 * little, instead of crashing it. Returns TRUE if the victim was hit.
 */
/obj/vehicle/sealed/modular/proc/run_over(mob/living/victim, mob/living/driver, prone = FALSE)
	if(victim == driver || is_occupant(victim) || victim.stat == DEAD)
		return FALSE
	var/mph = get_speed_mph()
	if(mph < VEHICLE_RUNOVER_MPH && (prone || driver.a_intent != INTENT_HARM))
		return FALSE
	if(!prone)
		plowed = TRUE
	if(world.time < next_ram_time)
		return FALSE
	next_ram_time = world.time + VEHICLE_RAM_COOLDOWN
	var/speed_factor = clamp(max(mph, VEHICLE_RUNOVER_MPH) / 20, 0.25, 3)
	var/damage = VEHICLE_RAM_DAMAGE * clamp(total_mass / 200, 0.5, 3) * get_ram_multiplier() * get_runover_multiplier() * speed_factor
	victim.apply_damage(damage, BRUTE)
	victim.DefaultCombatKnockdown(mph >= VEHICLE_RUNOVER_THROW_MPH ? 40 : 20)
	if(damage >= 10)
		victim.add_splatter_floor(get_turf(victim))
	log_combat(driver, victim, prone ? "ran over" : "rammed", src)
	var/travel_dir = last_travel_dir || dir
	if(prone)
		visible_message(span_danger("[src] runs over [victim]!"), span_userdanger("You feel [victim] go under the wheels!"))
		to_chat(victim, span_userdanger("[src] rolls right over you!"))
	else
		visible_message(span_danger("[src] slams into [victim]!"))
		to_chat(victim, span_userdanger("[src] slams into you!"))
		if(mph >= VEHICLE_RUNOVER_THROW_MPH)
			victim.throw_at(get_ranged_target_turf(victim, travel_dir, clamp(round(mph / 8), 1, 4)), 4, 2)
	playsound(src, 'sound/effects/bang.ogg', 50, TRUE)
	playsound(victim, pick('sound/effects/flesh_impact_1.ogg', 'sound/effects/flesh_impact_2.ogg'), 60, TRUE)
	speed_frac = max(get_min_speed_frac(), speed_frac * VEHICLE_RUNOVER_DRAG)
	take_impact_damage(damage * 0.25 * get_recoil_multiplier() / get_ram_multiplier(), get_dir(src, victim))
	return TRUE

/// Rolls over anybody lying where the vehicle has just got to
/obj/vehicle/sealed/modular/proc/run_over_prone()
	var/mob/living/driver = get_driver()
	if(!driver || !engine_on || !isturf(loc))
		return
	for(var/mob/living/victim in loc)
		if(!(victim.mobility_flags & MOBILITY_STAND))
			run_over(victim, driver, TRUE)

//Crashing

/**
 * The vehicle has hit something solid at a speed. Below VEHICLE_CRASH_MPH that's a thud. Above it the vehicle is
 * damaged on the side that took it, and everybody aboard is hurt and shaken, much less if they are belted in, while
 * anybody left unbelted at VEHICLE_EJECT_MPH is thrown out ahead.
 */
/obj/vehicle/sealed/modular/proc/crash_impact(mph, impact_dir)
	if(mph < VEHICLE_CRASH_MPH)
		if(mph >= 2)
			playsound(src, 'sound/effects/clangsmall1.ogg', 40, TRUE)
		return
	var/over = mph - VEHICLE_CRASH_MPH
	var/heavy = mph >= VEHICLE_CRASH_HEAVY_MPH
	playsound(src, heavy ? 'sound/effects/meteorimpact.ogg' : 'sound/effects/bang.ogg', heavy ? 60 : 50, TRUE)
	visible_message(span_danger("[src] [heavy ? "smashes" : "bumps"] into something and [heavy ? "crumples" : "jolts to a halt"]!"))
	if(heavy && isturf(loc))
		do_sparks(3, FALSE, src)
	var/list/riders = list()
	for(var/mob/living/rider in occupants)
		riders += rider
	take_impact_damage(over * VEHICLE_CRASH_DAMAGE * get_recoil_multiplier(), impact_dir)
	if(QDELETED(src))
		return
	crash_chassis(over, heavy, impact_dir)
	for(var/mob/living/rider in riders)
		crash_hurt(rider, mph, impact_dir)

/// What a crash does to one person aboard
/obj/vehicle/sealed/modular/proc/crash_hurt(mob/living/rider, mph, impact_dir)
	var/over = mph - VEHICLE_CRASH_MPH
	var/datum/vehicle_part/seat/seat = get_seat_of(rider)
	var/belted = seat?.belted
	var/hurt = over * VEHICLE_CRASH_BODY_DAMAGE * (belted ? VEHICLE_SEATBELT_FACTOR : 1) * get_crash_injury_factor() * get_armor_crash_factor(rider)
	shake_camera(rider, clamp(round(over / 2), 2, 10), clamp(round(over / 8), 1, 4))
	if(!belted && mph >= VEHICLE_EJECT_MPH)
		crash_eject(rider, mph, impact_dir, hurt)
		return
	rider.apply_damage(hurt, BRUTE)
	if(belted)
		to_chat(rider, span_userdanger("The seatbelt bites into you as [src] slams to a halt!"))
		return
	to_chat(rider, span_userdanger("You are thrown forward as [src] slams to a halt!"))
	if(mph >= VEHICLE_CRASH_HEAVY_MPH)
		rider.DefaultCombatKnockdown(30)

/// What is left of a crash after the armor somebody wears has taken its share
/obj/vehicle/sealed/modular/proc/get_armor_crash_factor(mob/living/rider)
	return 1 - clamp(rider.getarmor(null, "melee"), 0, 100) / 100 * VEHICLE_CRASH_ARMOR_SOFTEN

/// Throws somebody out of a crashing vehicle, ahead of it
/obj/vehicle/sealed/modular/proc/crash_eject(mob/living/rider, mph, impact_dir, hurt)
	mob_exit(rider, TRUE)
	rider.visible_message(span_danger("[rider] is thrown out of [src]!"), span_userdanger("You are thrown out of [src]!"))
	rider.apply_damage(hurt * 1.5, BRUTE)
	rider.DefaultCombatKnockdown(50)
	playsound(rider, pick('sound/effects/flesh_impact_1.ogg', 'sound/effects/flesh_impact_2.ogg'), 70, TRUE)
	if(impact_dir && isturf(rider.loc))
		rider.throw_at(get_ranged_target_turf(rider, impact_dir, clamp(round(mph / 8), 2, 5)), 5, 3)
