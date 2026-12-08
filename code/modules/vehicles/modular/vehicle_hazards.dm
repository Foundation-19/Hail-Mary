// Fuel leaks, fires and exploding tanks, engines that run too hot, and what bullets do to the people and parts behind
// the bodywork. The parts hold their own state (a tank's leak, an engine's heat, a plate's dents); this is what the
// vehicle does about it as it drives, burns and takes hits.

/// Sets somebody alight, or tops their fire up to that many stacks if they were already burning
/proc/vehicle_ignite_mob(mob/living/victim, stacks)
	if(victim.fire_stacks < stacks)
		victim.adjust_fire_stacks(stacks - victim.fire_stacks)
	victim.IgniteMob()

/// A fire that burns for as long as a vehicle's does
/obj/effect/temp_visual/fire/vehicle
	duration = 25

//Hits

/// The wheel a shot from that direction would catch, or null when no wheel is working. It is the one furthest out on that side.
/obj/vehicle/sealed/modular/proc/get_exposed_wheel(attack_dir)
	RETURN_TYPE(/datum/vehicle_part/wheel)
	var/list/axes = get_attack_axes(attack_dir)
	var/best_score
	var/datum/vehicle_part/wheel/best
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(!wheel.is_functional())
			continue
		var/score = wheel.x_offset * axes[1] + wheel.y_offset * axes[2]
		if(isnull(best_score) || score > best_score)
			best_score = score
			best = wheel
	return best

/**
 * A part has just taken a hit that was aimed at the vehicle from a direction. Plating spares the hull behind it and
 * gets dented, tyres are punctured or burst, and a fuel tank may split and, once split, catch fire.
 */
/obj/vehicle/sealed/modular/proc/on_part_hit(datum/vehicle_part/part, damage, damage_type, damage_flag)
	if(QDELETED(src) || !part || damage <= 0)
		return
	if(istype(part, /datum/vehicle_part/armor))
		var/datum/vehicle_part/armor/plating = part
		obj_integrity = min(max_integrity, obj_integrity + damage * plating.get_soak())
		plating.add_dents(damage)
		return
	if(istype(part, /datum/vehicle_part/wheel))
		hit_tyre(part, damage, damage_flag)
		return
	if(istype(part, /datum/vehicle_part/fuel_tank))
		hit_tank(part, damage_type, damage_flag)

/// Damage from the vehicle running into something rather than being shot at: it lands on the bodywork and never picks out a tyre
/obj/vehicle/sealed/modular/proc/take_impact_damage(amount, impact_dir)
	body_impact = TRUE
	take_damage(amount, BRUTE, "melee", FALSE, impact_dir)
	body_impact = FALSE

/// Average, over the cells a hit from that direction can land on, of what the plating standing in each cell turns aside,
/// for a kind of hit: "melee", "bullet" or "energy". A hit with no direction counts all four sides alike.
/obj/vehicle/sealed/modular/proc/get_plating_deflection(attack_dir, kind = "melee")
	var/total = 0
	if(!attack_dir)
		for(var/side in list(NORTH, SOUTH, EAST, WEST))
			total += get_plating_deflection(side, kind)
		return total / 4
	var/list/cells = get_exposed_cells(attack_dir)
	if(!length(cells))
		return 0
	for(var/cell in cells)
		var/datum/vehicle_part/anchor = cells[cell]
		for(var/datum/vehicle_part/armor/plating in get_parts_at(anchor.x_offset, anchor.y_offset))
			switch(kind)
				if("bullet")
					total += plating.get_bullet_deflection()
				if("energy")
					total += plating.get_energy_deflection()
				else
					total += plating.get_deflection()
	return total / length(cells)

/// How much damage the hull turns aside from every blow of a claw, fist or club: what its own armor gives, and the plating on the side it comes from
/obj/vehicle/sealed/modular/proc/get_melee_deflection(attack_dir)
	var/datum/armor/hull = armor
	return (istype(hull) ? hull.damage_threshold : 0) + get_plating_deflection(attack_dir)

/// How much damage the plating on the side a shot comes from turns aside from every bullet
/obj/vehicle/sealed/modular/proc/get_bullet_deflection(attack_dir)
	return get_plating_deflection(attack_dir, "bullet")

/// How much damage the plating on the side a beam comes from turns aside from every laser or energy bolt
/obj/vehicle/sealed/modular/proc/get_energy_deflection(attack_dir)
	return get_plating_deflection(attack_dir, "energy")

/// Share of an explosion the plating turns aside: each plate's resistance spread over every cell of the vehicle, so a
/// vehicle covered in blast plating is spared most and one with a single slab is spared little
/obj/vehicle/sealed/modular/proc/get_blast_resist()
	var/cells = length(get_parts_by_slot(VPART_SLOT_FRAME))
	if(!cells)
		return 0
	var/total = 0
	for(var/datum/vehicle_part/armor/plating in parts)
		total += plating.get_blast_resist()
	return clamp(total / cells, 0, VEHICLE_MAX_BLAST_RESIST)

/// Share of a fire the plating turns aside, worked out like the blast resistance
/obj/vehicle/sealed/modular/proc/get_heat_resist()
	var/cells = length(get_parts_by_slot(VPART_SLOT_FRAME))
	if(!cells)
		return 0
	var/total = 0
	for(var/datum/vehicle_part/armor/plating in parts)
		total += plating.get_heat_resist()
	return clamp(total / cells, 0, VEHICLE_MAX_HEAT_RESIST)

/// Steel bodywork doesn't take a swung or clawed blow like a wall of flesh would: some of it glances off, and what gets
/// through is less each plate that is still sound on the side it lands. Plating turns a share of every bullet aside too,
/// and of a laser or energy bolt, less so the more armor piercing it is. An explosion is eased by the plating all over
/// the vehicle. A crash is the vehicle's own weight, not a blow, so none of this applies to it.
/obj/vehicle/sealed/modular/run_obj_armor(damage_amount, damage_type, damage_flag = 0, attack_dir, armour_penetration = 0)
	. = ..()
	if(body_impact || . <= 0)
		return
	var/penetration = 1 - clamp(armour_penetration, 0, 1)
	if(damage_flag == "melee")
		var/blow = . * VEHICLE_MELEE_FACTOR
		return round(max(blow - get_melee_deflection(attack_dir) * penetration, blow * VEHICLE_MIN_HIT_SHARE), DAMAGE_PRECISION)
	if(damage_flag == "bullet")
		return round(max(. - get_bullet_deflection(attack_dir) * penetration, . * VEHICLE_MIN_BULLET_SHARE), DAMAGE_PRECISION)
	if(damage_flag == "laser" || damage_flag == "energy")
		return round(max(. - get_energy_deflection(attack_dir) * penetration, . * VEHICLE_MIN_BULLET_SHARE), DAMAGE_PRECISION)
	if(damage_flag == "bomb")
		return round(. * (1 - get_blast_resist()), DAMAGE_PRECISION)
	if(damage_flag == "fire")
		return round(. * (1 - get_heat_resist()), DAMAGE_PRECISION)

/// Rubber doesn't give way to a blunt blow, and a crash bends the wheel rather than letting its air out. The wheel is
/// knocked out of true, which shows as wear and a pull to one side, and the tyre keeps its air.
/obj/vehicle/sealed/modular/proc/knock_wheel(datum/vehicle_part/wheel/wheel, wear)
	if(!wheel || !wheel.add_wear(wear))
		return
	recalculate_stats()
	tell_driver(span_warning("The blow knocks a wheel of [src] out of true!"))

/// Only something sharp or fast lets the air out of a tyre: bullets and shrapnel do, a swung club or a crash does not
/obj/vehicle/sealed/modular/proc/can_pierce_tyre(damage_flag)
	return damage_flag == "bullet"

/// A hit that lands on a wheel. A bullet may puncture the tyre, and a big enough one bursts it at once. Any other blow
/// only knocks the wheel about.
/obj/vehicle/sealed/modular/proc/hit_tyre(datum/vehicle_part/wheel/wheel, damage, damage_flag)
	if(!can_pierce_tyre(damage_flag))
		knock_wheel(wheel, damage * VEHICLE_BLUNT_WHEEL_WEAR)
		return
	if(!wheel.is_functional() || damage >= wheel.max_integrity * VEHICLE_BLOWOUT_FRACTION * wheel.blowout_resist)
		wheel.puncture(FALSE)
		on_tyre_hit(wheel, TRUE)
	else if(prob(VEHICLE_PUNCTURE_CHANCE))
		wheel.puncture(TRUE)
		on_tyre_hit(wheel, FALSE)

/// A hit that lands on a fuel tank
/obj/vehicle/sealed/modular/proc/hit_tank(datum/vehicle_part/fuel_tank/tank, damage_type, damage_flag)
	if(tank.fuel_amount <= 0)
		return
	if(!tank.leaking)
		if(prob(VEHICLE_LEAK_CHANCE))
			tank.leaking = TRUE
			playsound(src, 'sound/machines/hiss.ogg', 50, TRUE)
			visible_message(span_warning("Fuel starts running out of [src]!"))
			update_processing()
		return
	var/chance = VEHICLE_IGNITE_CHANCE
	if(damage_type == BURN || damage_flag == "laser" || damage_flag == "energy")
		chance *= 3
	if(prob(chance * (1 - get_heat_resist())))
		ignite_vehicle()

/// Tries to set the vehicle alight from an incendiary hit. A leaking tank always goes up; otherwise there is only a chance.
/obj/vehicle/sealed/modular/proc/catch_incendiary(chance)
	if(blazing || QDELETED(src))
		return
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.leaking && tank.fuel_amount > 0)
			ignite_vehicle()
			return
	if(prob(chance * (1 - get_heat_resist())))
		ignite_vehicle()

/// Glass blown out of a window cuts whoever is sitting there
/obj/vehicle/sealed/modular/proc/glass_shards(x, y)
	for(var/datum/vehicle_part/seat/seat in get_parts_at(x, y))
		var/mob/living/victim = seat.get_occupant()
		if(!victim)
			continue
		victim.apply_damage(VEHICLE_SHARD_DAMAGE, BRUTE)
		to_chat(victim, span_userdanger("Glass sprays across you!"))

/// A bullet has hit somebody inside. It rattles the driver, who jerks the wheel and lifts off the gas.
/obj/vehicle/sealed/modular/on_occupant_shot(mob/victim, obj/item/projectile/shot)
	if(shot?.firer)
		note_attacker(shot.firer)
	if(!has_transmission || victim != get_driver())
		return
	pedal = max(0, pedal - 0.3)
	jolt_wheel(pick(-1, 1) * rand(VEHICLE_SHOT_JOLT / 2, VEHICLE_SHOT_JOLT))
	shake_camera(victim, 3, 2)
	to_chat(victim, span_userdanger("The hit throws your aim off the road!"))

/// What a crash does to the chassis beyond the hit itself: the suspension takes a beating, and a split tank may catch
/obj/vehicle/sealed/modular/proc/crash_chassis(over, heavy, impact_dir)
	add_suspension_wear(over * VEHICLE_SUSPENSION_CRASH_WEAR)
	if(!heavy)
		return
	var/datum/vehicle_part/wheel/wheel = impact_dir ? get_exposed_wheel(impact_dir) : null
	if(wheel)
		knock_wheel(wheel, over * VEHICLE_CRASH_WHEEL_WEAR)
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.leaking && tank.fuel_amount > 0 && prob(VEHICLE_CRASH_IGNITE_CHANCE))
			ignite_vehicle()
			return

//Fire

/// Sets the vehicle alight. It burns its parts and everybody inside until the fire dies down or is put out.
/obj/vehicle/sealed/modular/proc/ignite_vehicle()
	if(blazing || QDELETED(src))
		return
	blazing = TRUE
	blaze_left = VEHICLE_FIRE_DURATION
	visible_message(span_danger("[src] bursts into flames!"))
	tell_occupants(span_userdanger("[src] is on fire! Get out!"))
	update_processing()

/// A stretch of burning: the vehicle takes damage and everybody aboard catches
/obj/vehicle/sealed/modular/proc/burn_tick(seconds)
	blaze_left -= seconds
	take_damage(VEHICLE_FIRE_DAMAGE * seconds, BURN, "fire", FALSE)
	if(QDELETED(src))
		return
	if(isturf(loc))
		new /obj/effect/temp_visual/fire/vehicle(loc)
	for(var/mob/living/rider in occupants)
		vehicle_ignite_mob(rider, VEHICLE_FIRE_STACKS)
	if(blaze_left <= 0)
		douse_fire()
		visible_message(span_notice("The flames on [src] die down."))

/// Flames licking the bodywork heat the cabin. The riders bake for a while, and plating that turns heat aside keeps them cool.
/obj/vehicle/sealed/modular/proc/cook_cabin(seconds)
	if(!length(occupants))
		return
	if(cook_left <= 0)
		tell_occupants(span_userdanger("The hull is searing hot, the cabin is turning into an oven!"))
	cook_left = min(VEHICLE_COOK_MAX, cook_left + seconds)
	update_processing()

/// A stretch of baking: each rider burns, less the more heat the plating turns aside
/obj/vehicle/sealed/modular/proc/cook_tick(seconds)
	cook_left = max(0, cook_left - seconds)
	var/heat = VEHICLE_COOK_DAMAGE * seconds * (1 - get_heat_resist())
	for(var/mob/living/rider in occupants)
		rider.apply_damage(heat, BURN)
	if(cook_left <= 0)
		tell_occupants(span_notice("The hull cools down."))

/obj/vehicle/sealed/modular/proc/douse_fire()
	blazing = FALSE
	blaze_left = 0
	update_processing()

/obj/vehicle/sealed/modular/extinguish()
	. = ..()
	if(blazing)
		douse_fire()
		visible_message(span_notice("The flames on [src] are put out."))

/// A tank has broken. One that was burning, or that was already split, may go up with what is left in it.
/obj/vehicle/sealed/modular/proc/tank_gives_out(datum/vehicle_part/fuel_tank/tank)
	if(QDELETED(src) || tank.fuel_amount <= 0)
		return
	if(blazing || (tank.leaking && prob(VEHICLE_TANK_EXPLODE_CHANCE)))
		tank_explodes(tank)
		return
	tank.leaking = TRUE
	update_processing()

/// The fuel in a tank goes up all at once
/obj/vehicle/sealed/modular/proc/tank_explodes(datum/vehicle_part/fuel_tank/tank)
	var/fuel = tank.fuel_amount
	tank.drain()
	tank.leaking = FALSE
	SEND_SIGNAL(src, COMSIG_VEHICLE_TANK_EXPLODED, tank, fuel)
	visible_message(span_userdanger("The fuel tank of [src] explodes!"))
	for(var/mob/living/rider in occupants)
		vehicle_ignite_mob(rider, VEHICLE_FIRE_STACKS)
	if(explodes_on_destroy)
		explosion(get_turf(src), 0, round(fuel / 150), 1 + round(fuel / 100), 2, flame_range = 2)
	else
		take_damage(fuel * VEHICLE_TANK_BLAST_FACTOR, BURN, "bomb", FALSE)

//Hazards over time

/// Whether anything is going on that needs the vehicle to tick, even with the engine off
/obj/vehicle/sealed/modular/proc/has_active_hazards()
	if(blazing || cook_left > 0 || brake_heat > 0)
		return TRUE
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.leaking && tank.fuel_amount > 0)
			return TRUE
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.heat > 0)
			return TRUE
	return FALSE

/// The hottest any engine is running, from 0 to 1
/obj/vehicle/sealed/modular/proc/get_peak_engine_heat()
	. = 0
	for(var/datum/vehicle_part/engine/engine in parts)
		. = max(., engine.heat)

/// Whether the vehicle is on fire, or leaking fuel that will keep burning when it is wrecked
/obj/vehicle/sealed/modular/proc/leaves_burning_wreck()
	if(blazing)
		return TRUE
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.leaking && tank.fuel_amount > 0)
			return TRUE
	return FALSE

/// A stretch of time passes: fuel leaks out, fire burns, engines warm and cool. Returns TRUE if the vehicle's stats changed.
/obj/vehicle/sealed/modular/proc/run_hazards(seconds)
	var/restat = FALSE
	var/engine_hot = FALSE
	var/load = clamp(get_speed_fraction() * 0.7 + pedal * 0.3, 0, 1)
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.update_heat(seconds, load, engine_on))
			restat = TRUE
			heat_tier_changed(engine)
		if(engine.get_heat_tier() >= 1)
			engine_hot = TRUE
	restat = leak_fuel(seconds, engine_hot) || restat
	if(blazing)
		burn_tick(seconds)
	if(cook_left > 0)
		cook_tick(seconds)
	if(brake_heat > 0 && get_speed_fraction() <= 0)
		brake_heat = max(0, brake_heat - VEHICLE_BRAKE_COOL_PER_TILE * seconds)
	return restat

/// Split tanks lose fuel, leave a puddle, and the leak catches if an engine nearby is boiling. Returns TRUE if a tank ran dry.
/obj/vehicle/sealed/modular/proc/leak_fuel(seconds, engine_hot)
	var/ran_dry = FALSE
	var/leaked = FALSE
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(!tank.leaking)
			continue
		tank.leak_out(VEHICLE_FUEL_LEAK_RATE * seconds)
		leaked = TRUE
		if(tank.fuel_amount <= 0)
			tank.leaking = FALSE
			ran_dry = TRUE
	if(!leaked)
		return FALSE
	if(isturf(loc) && !(locate(/obj/effect/decal/cleanable/oil) in loc))
		new /obj/effect/decal/cleanable/oil(loc)
	if(engine_hot && !blazing && prob(VEHICLE_IGNITE_CHANCE))
		ignite_vehicle()
	return ran_dry

/// An engine has warmed into the red, boiled over, or cooled down again
/obj/vehicle/sealed/modular/proc/heat_tier_changed(datum/vehicle_part/engine/engine)
	switch(engine.get_heat_tier())
		if(1)
			tell_driver(span_warning("The engine is running hot. Ease off before it boils over!"))
		if(2)
			if(engine.uses_fluids && engine.coolant < VEHICLE_COOLANT_SEIZE)
				emit_at(/obj/effect/temp_visual/small_smoke, get_part_point(engine))
				seize_engine(engine, "The radiator is dry. The [engine.name] boils over and seizes solid!")
				return
			engine.add_wear(VEHICLE_WEAR_MAX * 0.1)
			emit_at(/obj/effect/temp_visual/small_smoke, get_part_point(engine))
			playsound(src, 'sound/machines/hiss.ogg', 60, TRUE)
			tell_occupants(span_userdanger("The engine boils over and cuts out!"))
			stop_engine()

//Examining

/// What an examiner can see is wrong with the vehicle, apart from the condition of its parts
/obj/vehicle/sealed/modular/proc/describe_hazards()
	. = list()
	if(blazing)
		. += span_danger("It is on fire!")
	if(cook_left > 0)
		. += span_warning("The bodywork is glowing hot.")
	if(is_emp_dead())
		. += span_warning("Its electrics are dead, fried by a pulse.")
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.leaking && tank.fuel_amount > 0)
			. += span_warning("Fuel is running out of it.")
			break
	var/flats = count_flat_tyres()
	if(flats)
		. += span_warning("[flats == 1 ? "A tyre is" : "[flats] tyres are"] flat or losing air.")
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.get_heat_tier() >= 1)
			. += span_warning("The engine is [engine.overheated ? "steaming, boiled over" : "running hot"].")
			break
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		if(engine.get_integrity_ratio() < VEHICLE_LIMP_FRACTION)
			. += span_warning("The engine is limping.")
			break
	if(brake_heat >= VEHICLE_BRAKE_FADE_START)
		. += span_warning("The brakes are smoking.")
	if(suspension_wear >= VEHICLE_SUSPENSION_NOTICE)
		. += span_warning("The suspension is sagging.")
	for(var/datum/vehicle_part/armor/plating in parts)
		if(plating.is_functional() && plating.dents >= VEHICLE_ARMOR_NOTICE)
			. += span_warning("Its armor plating is badly dented.")
			break
