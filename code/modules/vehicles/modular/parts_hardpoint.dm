/**
 * A weapon mounted on the vehicle. Whoever sits in a seat with VEHICLE_CONTROL_EQUIPMENT fires
 * every working hardpoint by clicking. Ammo is held by the hardpoint itself and refilled by
 * using matching casings or ammo boxes on the vehicle.
 */
/datum/vehicle_part/hardpoint
	name = "hardpoint"
	desc = "A weapon bolted to the frame."
	slot = VPART_SLOT_HARDPOINT
	max_integrity = 80
	mass = 40
	var/projectile_type
	var/fire_sound
	var/projectiles_per_shot = 1
	/// Total spread, in degrees, the projectiles of one shot are fanned across
	var/variance = 0
	var/cooldown = 10
	var/next_fire_time = 0
	var/ammo = 0
	var/max_ammo = 30
	/// Caliber of the ammo casings this weapon can be reloaded with. Nothing can reload it when null.
	var/ammo_caliber
	/// Shots one casing is worth
	var/rounds_per_casing = 1
	var/starting_ammo_fraction = 1
	/// Picks its own targets instead of firing when a gunner clicks
	var/auto_fire = FALSE
	/// Where the weapon points, in degrees clockwise from the nose (180 is straight back), and the width of the cone it can swing across
	var/aim_offset = 0
	var/aim_arc = 360
	/// Whether the driver fires it from the seat, straight along its aim, with a button
	var/driver_fired = FALSE
	/// How hard a shot kicks the vehicle: it shakes the riders, jerks the wheel, and a gun aimed forward also slows the vehicle
	var/recoil = 0
	/// How hot the barrel is, from 0 to 1, as of heat_time. Use get_heat() to read it.
	var/heat = 0
	var/heat_time = 0
	var/heat_per_shot = 0.1
	/// Heat shed every second
	var/cooling = 0.04
	/// A jammed gun won't fire until it has cooled down or somebody clears it
	var/jammed = FALSE
	/// Whether special rounds can be loaded
	var/takes_special = TRUE
	/// Special rounds in the magazine, and what they are ("ap" or "incendiary"). They are fired ahead of the standard rounds while selected.
	var/special_ammo = 0
	var/special_kind
	var/special_selected = FALSE

/datum/vehicle_part/hardpoint/New(x = 0, y = 0)
	. = ..()
	ammo = round(max_ammo * starting_ammo_fraction)

/// Sheds the heat the barrel lost since it was last looked at, and frees a jam that has cooled enough
/datum/vehicle_part/hardpoint/proc/cool_down()
	var/lost = (world.time - heat_time) * 0.1 * cooling
	heat_time = world.time
	heat = max(0, heat - lost)
	if(jammed && heat <= VEHICLE_GUN_UNJAM_HEAT)
		jammed = FALSE
		vehicle?.tell_occupants(span_notice("The [name] has cooled and works again."))

/datum/vehicle_part/hardpoint/proc/get_heat()
	cool_down()
	return heat

/datum/vehicle_part/hardpoint/proc/is_jammed()
	cool_down()
	return jammed

/// Degrees of extra scatter a hot barrel adds, at most
/datum/vehicle_part/hardpoint/proc/get_heat_spread()
	var/excess = get_heat() - VEHICLE_GUN_SPREAD_HEAT
	if(excess <= 0)
		return 0
	return round(excess / (1 - VEHICLE_GUN_SPREAD_HEAT) * VEHICLE_GUN_HEAT_SPREAD)

/// Clears a jam by hand, leaving the barrel hot
/datum/vehicle_part/hardpoint/proc/clear_jam()
	cool_down()
	jammed = FALSE
	heat = min(heat, VEHICLE_GUN_CLEARED_HEAT)

/// The aim of the gun in words
/datum/vehicle_part/hardpoint/proc/get_aim_label()
	if(aim_arc >= 360)
		return "All-round"
	var/offset = SIMPLIFY_DEGREES(aim_offset)
	if(offset <= 45 || offset >= 315)
		return "Forward"
	if(offset >= 135 && offset <= 225)
		return "Rear"
	return offset < 180 ? "Right" : "Left"

/// Whether this belt of special rounds could go into the gun
/datum/vehicle_part/hardpoint/proc/can_take_special(obj/item/vehicle_ammo/belt)
	if(!ammo_caliber || !takes_special || !is_functional())
		return FALSE
	if(special_ammo > 0 && special_kind != belt.kind)
		return FALSE
	return special_ammo < round(max_ammo * VEHICLE_SPECIAL_AMMO_SHARE)

/// Feeds rounds from a belt into the magazine. Returns the number loaded.
/datum/vehicle_part/hardpoint/proc/load_special(obj/item/vehicle_ammo/belt, mob/user)
	var/room = round(max_ammo * VEHICLE_SPECIAL_AMMO_SHARE) - special_ammo
	var/loaded = min(room, belt.rounds)
	if(loaded <= 0)
		return 0
	special_ammo += loaded
	special_kind = belt.kind
	special_selected = TRUE
	belt.rounds -= loaded
	to_chat(user, span_notice("You feed [loaded] [belt.kind_name] round[loaded == 1 ? "" : "s"] into the [name]."))
	playsound(vehicle, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	if(belt.rounds <= 0)
		qdel(belt)
	vehicle?.ensure_ammo_action()
	return loaded

/// Whether the next shot is a special round
/datum/vehicle_part/hardpoint/proc/uses_special()
	return special_selected && special_ammo > 0

/// Gives the driver the button for a weapon they fire from the seat
/datum/vehicle_part/hardpoint/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	if(driver_fired)
		V.ensure_tail_action()

/// Whether the weapon points ahead of the vehicle rather than all round or to the side or back
/datum/vehicle_part/hardpoint/proc/fires_forward()
	var/offset = SIMPLIFY_DEGREES(aim_offset)
	return aim_arc < 360 && (offset <= 45 || offset >= 315)

/// Takes ammo from an ammo rack when the gun has run dry. Returns TRUE if the rack fed it.
/datum/vehicle_part/hardpoint/proc/try_rack_feed()
	if(!ammo_caliber || ammo > 0)
		return FALSE
	return vehicle?.get_ammo_rack()?.feed(src)

/// Whether the target is inside the cone the weapon can swing across
/datum/vehicle_part/hardpoint/proc/can_reach(atom/target)
	if(aim_arc >= 360 || !vehicle || !target)
		return TRUE
	if(get_turf(vehicle) == get_turf(target))
		return FALSE
	return abs(vehicle.get_heading_error(Get_Angle(vehicle, target), vehicle.get_nose_angle() + aim_offset)) <= aim_arc * 0.5

/datum/vehicle_part/hardpoint/proc/can_fire()
	return is_functional() && vehicle && world.time >= next_fire_time

/// Returns TRUE if a shot was fired.
/datum/vehicle_part/hardpoint/proc/fire(mob/user, atom/target, params)
	if(!can_fire())
		return FALSE
	var/turf/start = get_turf(vehicle)
	var/turf/destination = get_turf(target)
	if(!start || !destination || start == destination || !can_reach(target))
		return FALSE
	next_fire_time = world.time + cooldown
	if(is_jammed())
		if(!auto_fire)
			to_chat(user, span_warning("The [name] is jammed! Let it cool, or clear it with a screwdriver."))
			playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	if(!discharge(user, target, params, start))
		return FALSE
	if(fire_sound)
		playsound(vehicle, fire_sound, 50, TRUE)
	heat = min(1, get_heat() + heat_per_shot)
	if(heat >= VEHICLE_GUN_JAM_HEAT)
		jammed = TRUE
		vehicle.tell_occupants(span_userdanger("The [name] overheats and jams!"))
		playsound(vehicle, 'sound/machines/hiss.ogg', 30, TRUE)
	vehicle.gun_recoil(src)
	SEND_SIGNAL(vehicle, COMSIG_VEHICLE_HARDPOINT_FIRED, src, target)
	return TRUE

/// Spends the ammo and sends the projectiles off. Returns FALSE if there was nothing to fire.
/datum/vehicle_part/hardpoint/proc/discharge(mob/user, atom/target, params, turf/start)
	var/special = uses_special()
	if(!special)
		try_rack_feed()
	if(!special && ammo <= 0)
		to_chat(user, span_warning("The [name] is out of ammo!"))
		playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	var/kind = special ? special_kind : null
	if(special)
		special_ammo--
		if(special_ammo <= 0)
			special_kind = null
			special_selected = FALSE
			to_chat(user, span_notice("The [name] is out of special rounds and goes back to standard ones."))
	else
		ammo--
	var/extra_spread = get_heat_spread()
	var/shot_type = projectile_type
	if(kind == SPECIAL_AMMO_INCENDIARY)
		shot_type = /obj/item/projectile/bullet/incendiary/vehicle
	for(var/i in 1 to projectiles_per_shot)
		var/obj/item/projectile/shot = new shot_type(start)
		if(kind == SPECIAL_AMMO_AP)
			shot.armour_penetration = min(1, shot.armour_penetration + VEHICLE_AP_PENETRATION)
			shot.damage *= VEHICLE_AP_DAMAGE
		shot.firer = user || vehicle
		shot.original = target
		var/spread = variance ? round((i / projectiles_per_shot - 0.5) * variance) : 0
		if(extra_spread)
			spread += rand(-extra_spread, extra_spread)
		shot.preparePixelProjectile(target, user || vehicle, params, spread)
		shot.fire()
	return TRUE

/// Returns TRUE if the item was ammo for this weapon (whether or not any of it fit).
/datum/vehicle_part/hardpoint/proc/reload(obj/item/I, mob/user)
	if(!ammo_caliber)
		return FALSE
	var/obj/item/ammo_box/box
	var/list/casings
	if(istype(I, /obj/item/ammo_casing))
		casings = list(I)
	else if(istype(I, /obj/item/ammo_box))
		box = I
		casings = box.stored_ammo.Copy()
	else
		return FALSE
	var/matched = FALSE
	var/loaded = 0
	for(var/obj/item/ammo_casing/casing in casings)
		if(casing.caliber != ammo_caliber)
			continue
		matched = TRUE
		if(!casing.BB)
			continue
		if(ammo >= max_ammo)
			break
		ammo = min(max_ammo, ammo + rounds_per_casing)
		loaded++
		if(box)
			box.stored_ammo -= casing
		qdel(casing)
	if(!matched)
		return FALSE
	box?.update_icon()
	if(loaded)
		to_chat(user, span_notice("You load [loaded] round[loaded == 1 ? "" : "s"] into the [name]."))
		playsound(vehicle, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	else if(ammo >= max_ammo)
		to_chat(user, span_warning("The [name] is already full."))
	else
		to_chat(user, span_warning("There is nothing left in [I] to load."))
	return TRUE

/datum/vehicle_part/hardpoint/get_condition_text()
	. = ..()
	var/list/notes = list()
	if(max_ammo > 0)
		notes += "[ammo]/[max_ammo] rounds"
	if(special_ammo > 0)
		notes += "[special_ammo] [special_kind] loaded[special_selected ? " and selected" : ""]"
	if(is_jammed())
		notes += "JAMMED"
	else if(round(get_heat() * 100) >= 10)
		notes += "barrel at [round(get_heat() * 100)]%"
	if(length(notes))
		. = "[.] ([notes.Join(", ")])"

/// The shotgun cannon fitted to the armed buggies
/datum/vehicle_part/hardpoint/scattershot
	name = "scattershot cannon"
	desc = "A vehicle-mounted shotgun that sprays a wide pattern of pellets."
	projectile_type = /obj/item/projectile/bullet/scattershot
	fire_sound = 'sound/weapons/sound_weapons_mech_shotgun.ogg'
	projectiles_per_shot = 4
	variance = 25
	cooldown = 20
	max_ammo = 40
	ammo_caliber = CALIBER_SHOTGUN
	rounds_per_casing = 2
	heat_per_shot = 0.14
	cooling = 0.03
	recoil = 1

/// A shotgun bolted to the back, aimed behind the vehicle, that the driver fires from the seat at whoever is on their tail
/datum/vehicle_part/hardpoint/scattershot/tail
	name = "tail gun"
	desc = "A shotgun cannon bolted to the back and aimed behind the vehicle. The driver fires it with a button, and a gunner can swing it across the rear."
	mass = 35
	max_ammo = 24
	aim_offset = 180
	aim_arc = 140
	driver_fired = TRUE
	variance = 18

/// The belt-fed machine gun fitted to the armed pickup and the combat vertibirds. One round is a three-shot burst.
/datum/vehicle_part/hardpoint/lmg
	name = "mounted machine gun"
	desc = "A vehicle-mounted light machine gun that fires in short bursts."
	projectile_type = /obj/item/projectile/bullet/lmg
	fire_sound = 'sound/weapons/sound_weapons_mech_autocannon.ogg'
	projectiles_per_shot = 3
	variance = 6
	cooldown = 10
	max_ammo = 100
	ammo_caliber = CALIBER_556
	heat_per_shot = 0.09
	cooling = 0.04
	recoil = 0.4

/**
 * A gun on a swivel that shoots at hostile animals on its own while it is armed. It needs a driver
 * to take orders from, spends battery charge on every shot, and ignores the gunner's clicks.
 */
/datum/vehicle_part/hardpoint/turret
	name = "auto-turret"
	desc = "A powered gun mount that tracks and fires on hostile creatures. Arm it from the vehicle console."
	projectile_type = /obj/item/projectile/bullet/lmg
	fire_sound = 'sound/weapons/sound_weapons_mech_autocannon.ogg'
	projectiles_per_shot = 2
	variance = 4
	cooldown = 15
	max_ammo = 60
	ammo_caliber = CALIBER_556
	auto_fire = TRUE
	heat_per_shot = 0.06
	var/armed = FALSE
	var/scan_range = VEHICLE_TURRET_RANGE

/datum/vehicle_part/hardpoint/turret/get_condition_text()
	. = ..()
	return "[.], [armed ? "armed" : "safe"]"

/datum/vehicle_part/hardpoint/turret/proc/set_armed(arm)
	if(armed == arm)
		return
	armed = arm
	vehicle?.update_processing()

/// The driver whose side the turret fights for, or null when nobody is at the controls
/datum/vehicle_part/hardpoint/turret/proc/get_commander()
	for(var/mob/living/rider in vehicle?.occupants)
		if(vehicle.occupants[rider] & VEHICLE_CONTROL_DRIVE)
			return rider

/datum/vehicle_part/hardpoint/turret/proc/find_target(mob/living/commander)
	var/mob/living/simple_animal/hostile/best
	var/best_distance = INFINITY
	// range() and not view(): the sensor does not care how well lit the target's tile is
	for(var/mob/living/simple_animal/hostile/enemy in range(scan_range, vehicle))
		if(enemy.stat == DEAD || commander.faction_check_mob(enemy) || get_line_blocker(enemy))
			continue
		var/distance = get_dist(vehicle, enemy)
		if(distance < best_distance)
			best = enemy
			best_distance = distance
	return best

/// Walks the tiles between the vehicle and the target. Returns whatever opaque turf or object stands in the way, if anything.
/// Mobs never block a line: a turret fires over the heads of whoever is in between.
/datum/vehicle_part/hardpoint/turret/proc/get_line_blocker(atom/target)
	var/turf/current = get_turf(vehicle)
	var/turf/target_turf = get_turf(target)
	if(!current || !target_turf)
		return target
	var/steps = 0
	current = get_step_towards(current, target_turf)
	while(current && current != target_turf)
		if(++steps > scan_range)
			return current
		if(current.opacity)
			return current
		for(var/obj/blocker in current)
			if(blocker.opacity && blocker != vehicle)
				return blocker
		current = get_step_towards(current, target_turf)
	return null

/// Looks for something to shoot. Returns TRUE if it fired.
/datum/vehicle_part/hardpoint/turret/proc/scan_and_fire()
	if(!armed || !can_fire() || ammo <= 0 || !isturf(vehicle.loc))
		return FALSE
	var/mob/living/commander = get_commander()
	if(!commander)
		return FALSE
	var/mob/living/simple_animal/hostile/target = find_target(commander)
	if(!target)
		return FALSE
	if(!pay_for_shot())
		return FALSE
	return fire(commander, target, null)

/// Takes whatever a shot costs. Returns FALSE, with the turret safed, if it can't be paid.
/datum/vehicle_part/hardpoint/turret/proc/pay_for_shot()
	if(vehicle.uses_electrics && vehicle.draw_power(VEHICLE_TURRET_SHOT_DRAW) < VEHICLE_TURRET_SHOT_DRAW - 0.001)
		set_armed(FALSE)
		vehicle.tell_occupants(span_warning("The [name] powers down: the battery has nothing left to give."))
		return FALSE
	return TRUE

/**
 * A gun mount worked by a creature instead of a computer. A hostile mob strapped in here
 * fights on its own faction's side, shooting with its own weapon when it has one, needing
 * neither a driver nor battery charge. It bails out if the mount is wrecked, or when it dies.
 */
/datum/vehicle_part/hardpoint/turret/crewed
	name = "crewed gun mount"
	desc = "A swivel mount with a harness for a gunner. Drag a friendly creature onto the vehicle to man it."
	max_integrity = 70
	mass = 35
	projectiles_per_shot = 1
	variance = 0
	cooldown = 15
	takes_special = FALSE
	var/mob/living/simple_animal/hostile/crew
	var/crew_ai_status

/datum/vehicle_part/hardpoint/turret/crewed/Destroy()
	release_crew()
	return ..()

/datum/vehicle_part/hardpoint/turret/crewed/get_condition_text()
	. = ..()
	return "[.], [crew ? "manned by [crew]" : "unmanned"]"

/datum/vehicle_part/hardpoint/turret/crewed/proc/has_crew()
	return crew && !QDELETED(crew) && crew.stat != DEAD && crew.loc == vehicle

/datum/vehicle_part/hardpoint/turret/crewed/can_fire()
	return ..() && has_crew()

/datum/vehicle_part/hardpoint/turret/crewed/get_commander()
	return has_crew() ? crew : null

/datum/vehicle_part/hardpoint/turret/crewed/pay_for_shot()
	return TRUE

/// Straps the creature in. Returns FALSE if it can't man the mount.
/datum/vehicle_part/hardpoint/turret/crewed/proc/mount_crew(mob/living/simple_animal/hostile/gunner)
	if(!vehicle || !is_functional() || has_crew() || !istype(gunner) || gunner.stat == DEAD || gunner.client)
		return FALSE
	release_crew()
	crew = gunner
	crew_ai_status = gunner.AIStatus
	gunner.forceMove(vehicle)
	gunner.toggle_ai(AI_OFF)
	if(gunner.projectiletype)
		projectile_type = gunner.projectiletype
		fire_sound = gunner.projectilesound
	RegisterSignal(gunner, COMSIG_MOB_DEATH, .proc/on_crew_lost)
	RegisterSignal(gunner, COMSIG_PARENT_QDELETING, .proc/on_crew_lost)
	set_armed(TRUE)
	return TRUE

/datum/vehicle_part/hardpoint/turret/crewed/proc/on_crew_lost(datum/source)
	SIGNAL_HANDLER
	if(source == crew)
		release_crew()

/// Unstraps the gunner, setting them down at the location or beside the vehicle
/datum/vehicle_part/hardpoint/turret/crewed/proc/release_crew(atom/location)
	if(!crew)
		return
	var/mob/living/simple_animal/hostile/gunner = crew
	crew = null
	UnregisterSignal(gunner, list(COMSIG_MOB_DEATH, COMSIG_PARENT_QDELETING))
	projectile_type = initial(projectile_type)
	fire_sound = initial(fire_sound)
	if(!QDELETED(gunner))
		if(gunner.loc == vehicle && vehicle)
			gunner.forceMove(location || get_turf(vehicle) || vehicle.drop_location())
		if(gunner.stat != DEAD && !isnull(crew_ai_status))
			gunner.toggle_ai(crew_ai_status)
	crew_ai_status = null
	set_armed(FALSE)

/datum/vehicle_part/hardpoint/turret/crewed/scan_and_fire()
	if(crew && !has_crew())
		release_crew()
		return FALSE
	ammo = max(ammo, 1)
	return ..()

/datum/vehicle_part/hardpoint/turret/crewed/on_break()
	release_crew()
	return ..()

/datum/vehicle_part/hardpoint/turret/crewed/on_remove(obj/vehicle/sealed/modular/V)
	release_crew(get_turf(V))
	return ..()

/datum/vehicle_part/hardpoint/turret/crewed/on_vehicle_destroy(obj/vehicle/sealed/modular/V)
	release_crew(get_turf(V))

/// A lighter mount that a cheap rig can carry
/datum/vehicle_part/hardpoint/turret/light
	name = "light auto-turret"
	desc = "A compact powered gun mount with a short belt."
	max_integrity = 60
	mass = 30
	projectiles_per_shot = 1
	variance = 0
	cooldown = 10
	max_ammo = 40

//Flamethrower

/**
 * A flame projector fed from the vehicle's own fuel tank. The driver fires it with a button, and a gunner can swing it
 * across the front. It scorches everything in a short line, whoever's it is, and sets alight any vehicle it catches.
 */
/datum/vehicle_part/hardpoint/flamethrower
	name = "flamethrower"
	desc = "A fuel-fed flame projector on the nose. It burns whatever fuel the vehicle carries."
	mass = 30
	max_integrity = 60
	fire_sound = 'sound/weapons/flamethrower.ogg'
	cooldown = 25
	max_ammo = 0
	takes_special = FALSE
	aim_arc = 70
	driver_fired = TRUE
	heat_per_shot = 0.3
	cooling = 0.06

/// A fuel the tank has enough of for a burst, or null
/datum/vehicle_part/hardpoint/flamethrower/proc/get_fuel_type()
	if(!vehicle)
		return null
	for(var/fuel_type in vehicle.get_usable_fuels())
		if(vehicle.get_fuel_amount(fuel_type) >= VEHICLE_FLAME_FUEL)
			return fuel_type

/datum/vehicle_part/hardpoint/flamethrower/discharge(mob/user, atom/target, params, turf/start)
	var/fuel_type = get_fuel_type()
	if(!fuel_type)
		to_chat(user, span_warning("The [name] sputters: there is not enough fuel in the tank."))
		playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	vehicle.consume_fuel(fuel_type, VEHICLE_FLAME_FUEL)
	vehicle.recalculate_stats()
	var/list/flames = get_flame_turfs(start, get_turf(target))
	for(var/turf/burning as anything in flames)
		new /obj/effect/temp_visual/fire/vehicle(burning)
		for(var/mob/living/victim in burning)
			if(victim == user)
				continue
			victim.apply_damage(5, BURN)
			vehicle_ignite_mob(victim, VEHICLE_FLAME_STACKS)
	for(var/obj/vehicle/sealed/modular/other in orange(VEHICLE_FLAME_RANGE, vehicle))
		for(var/turf/occupied in other.locs)
			if(occupied in flames)
				other.take_damage(VEHICLE_FLAME_DAMAGE, BURN, "fire", FALSE, get_dir(other, vehicle))
				if(!QDELETED(other))
					other.cook_cabin(VEHICLE_COOK_TIME)
					other.catch_incendiary(VEHICLE_INCENDIARY_CHANCE * 2)
				break
	return TRUE

/// The tiles in a line from the vehicle toward the target, as far as the flame reaches or until something solid is in the way
/datum/vehicle_part/hardpoint/flamethrower/proc/get_flame_turfs(turf/start, turf/destination)
	var/list/result = list()
	var/dx = destination.x - start.x
	var/dy = destination.y - start.y
	var/scale = VEHICLE_FLAME_RANGE / max(abs(dx), abs(dy), 1)
	var/turf/end = locate(start.x + round(dx * scale), start.y + round(dy * scale), start.z) || destination
	var/first = TRUE
	for(var/turf/tile as anything in getline(start, end))
		if(first)
			first = FALSE
			continue
		if(tile.density || length(result) >= VEHICLE_FLAME_RANGE)
			break
		result += tile
	return result

/datum/vehicle_part/hardpoint/flamethrower/get_condition_text()
	. = ..()
	return "[.], burns vehicle fuel"

//Special ammunition

/// What an incendiary round from a mounted gun fires: lighter than a normal round, but it sets people and leaking vehicles alight
/obj/item/projectile/bullet/incendiary/vehicle
	damage = 16
	fire_stacks = 3

/obj/item/projectile/bullet/incendiary/vehicle/on_hit(atom/target, blocked = FALSE)
	. = ..()
	if(istype(target, /obj/vehicle/sealed/modular))
		var/obj/vehicle/sealed/modular/car = target
		car.catch_incendiary(VEHICLE_INCENDIARY_CHANCE)

/// A belt of special rounds that can be fed into any gun that takes standard ones
/obj/item/vehicle_ammo
	name = "belt of special rounds"
	desc = "Use it on a vehicle to feed it into a mounted gun."
	icon = 'icons/obj/ammo.dmi'
	icon_state = "ammobox"
	w_class = WEIGHT_CLASS_NORMAL
	var/kind
	/// What the rounds are called in messages
	var/kind_name = "special"
	var/rounds = VEHICLE_SPECIAL_AMMO_BELT

/obj/item/vehicle_ammo/examine(mob/user)
	. = ..()
	. += span_notice("It holds [rounds] round[rounds == 1 ? "" : "s"].")

/obj/item/vehicle_ammo/armor_piercing
	name = "belt of armor-piercing rounds"
	desc = "Hardened-core rounds that go through plating, at the cost of a little stopping power. Use it on a vehicle to feed it into a mounted gun."
	kind = SPECIAL_AMMO_AP
	kind_name = "armor-piercing"

/obj/item/vehicle_ammo/incendiary
	name = "belt of incendiary rounds"
	desc = "Rounds packed with a burning compound. They set people alight, and a vehicle with a leaking tank will go up. Use it on a vehicle to feed it into a mounted gun."
	icon_state = "45box"
	kind = SPECIAL_AMMO_INCENDIARY
	kind_name = "incendiary"

/// Feeds a belt into the first gun that can take it. Returns TRUE if the item was a belt.
/obj/vehicle/sealed/modular/proc/try_load_special(obj/item/I, mob/user)
	if(!istype(I, /obj/item/vehicle_ammo))
		return FALSE
	var/obj/item/vehicle_ammo/belt = I
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.can_take_special(belt))
			weapon.load_special(belt, user)
			return TRUE
	to_chat(user, span_warning("None of the guns on [src] can take [belt] right now."))
	return TRUE

/// Whether any gun holds special rounds
/obj/vehicle/sealed/modular/proc/has_special_ammo()
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.special_ammo > 0)
			return TRUE
	return FALSE

/// Switches every gun with special rounds between them and the standard ones. Returns TRUE if there was a gun to switch.
/obj/vehicle/sealed/modular/proc/cycle_ammo(mob/user)
	var/list/loaded = list()
	var/selected = FALSE
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.special_ammo > 0)
			loaded += weapon
			selected ||= weapon.special_selected
	if(!length(loaded))
		to_chat(user, span_warning("No gun on [src] has special rounds loaded."))
		return FALSE
	for(var/datum/vehicle_part/hardpoint/weapon as anything in loaded)
		weapon.special_selected = !selected
	to_chat(user, span_notice("You switch to [selected ? "standard" : "special"] rounds."))
	return TRUE

/// Makes sure everybody in a gun seat has the button for switching rounds
/obj/vehicle/sealed/modular/proc/ensure_ammo_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_EQUIPMENT]"]
	if(!(/datum/action/vehicle/sealed/modular/ammo in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/ammo, VEHICLE_CONTROL_EQUIPMENT)
	granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/ammo in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/ammo, VEHICLE_CONTROL_DRIVE)

/datum/action/vehicle/sealed/modular/ammo
	name = "Cycle Ammo"
	desc = "Switch the mounted guns between their standard and special rounds."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_cycle_equip_off"

/datum/action/vehicle/sealed/modular/ammo/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.cycle_ammo(owner)

//Weapon heat

/// Clears every jammed gun with a screwdriver. Returns TRUE if there was one.
/obj/vehicle/sealed/modular/proc/clear_jams_with(obj/item/screwdriver, mob/user)
	var/list/jammed = list()
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.is_jammed())
			jammed += weapon
	if(!length(jammed))
		return FALSE
	user.visible_message(span_notice("[user] starts clearing a jam on [src]."), span_notice("You start clearing the jammed guns on [src]."))
	if(!screwdriver.use_tool(src, user, 30, volume = 50))
		return TRUE
	for(var/datum/vehicle_part/hardpoint/weapon as anything in jammed)
		if(weapon in parts)
			weapon.clear_jam()
	to_chat(user, span_notice("You clear the jam. The barrel is still hot, so go easy on it."))
	return TRUE

//Driver-fired weapons

/// Makes sure the driver has the button for the weapons they fire from the seat, for a vehicle that was fitted with one later
/obj/vehicle/sealed/modular/proc/ensure_tail_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/tail_gun in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/tail_gun, VEHICLE_CONTROL_DRIVE)

/// Fires every working weapon the driver controls, each along its own aim. Returns TRUE if one fired.
/obj/vehicle/sealed/modular/proc/fire_tail_guns(mob/user)
	var/fired = FALSE
	var/found = FALSE
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(!weapon.driver_fired)
			continue
		found = TRUE
		var/turf/aim = get_ranged_target_turf(src, angle2dir(SIMPLIFY_DEGREES(get_nose_angle() + weapon.aim_offset)), VEHICLE_TAIL_GUN_RANGE)
		fired = weapon.fire(user, aim, null) || fired
	if(!found)
		to_chat(user, span_warning("[src] has no weapon you can fire from the seat."))
	return fired

/datum/action/vehicle/sealed/modular/tail_gun
	name = "Fire Weapons"
	desc = "Fire the weapons you control from the seat: tail guns at whoever is on your tail, flamethrowers straight ahead."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_cycle_equip_on"

/datum/action/vehicle/sealed/modular/tail_gun/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.fire_tail_guns(owner)
