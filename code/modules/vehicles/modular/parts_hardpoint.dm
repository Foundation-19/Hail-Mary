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

/datum/vehicle_part/hardpoint/New(x = 0, y = 0)
	. = ..()
	ammo = round(max_ammo * starting_ammo_fraction)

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
	if(ammo <= 0)
		to_chat(user, span_warning("The [name] is out of ammo!"))
		playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	ammo--
	for(var/i in 1 to projectiles_per_shot)
		var/obj/item/projectile/shot = new projectile_type(start)
		shot.firer = user || vehicle
		shot.original = target
		var/spread = variance ? round((i / projectiles_per_shot - 0.5) * variance) : 0
		shot.preparePixelProjectile(target, user || vehicle, params, spread)
		shot.fire()
	if(fire_sound)
		playsound(vehicle, fire_sound, 50, TRUE)
	SEND_SIGNAL(vehicle, COMSIG_VEHICLE_HARDPOINT_FIRED, src, target)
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
	return "[.] ([ammo]/[max_ammo] rounds)"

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

/datum/vehicle_part/hardpoint/scattershot/tail/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	V.ensure_tail_action()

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

//Tail guns

/// Makes sure the driver has the button for the tail gun, for a vehicle that was fitted with one later
/obj/vehicle/sealed/modular/proc/ensure_tail_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/tail_gun in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/tail_gun, VEHICLE_CONTROL_DRIVE)

/// Fires every working weapon that points at the road behind, straight back along the vehicle. Returns TRUE if one fired.
/obj/vehicle/sealed/modular/proc/fire_tail_guns(mob/user)
	var/turf/aim = get_ranged_target_turf(src, angle2dir(SIMPLIFY_DEGREES(get_nose_angle() + 180)), VEHICLE_TAIL_GUN_RANGE)
	var/fired = FALSE
	var/found = FALSE
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(!weapon.driver_fired)
			continue
		found = TRUE
		fired = weapon.fire(user, aim, null) || fired
	if(!found)
		to_chat(user, span_warning("[src] has no tail gun."))
	return fired

/datum/action/vehicle/sealed/modular/tail_gun
	name = "Fire Tail Gun"
	desc = "Fire the guns that point out of the back, at whoever is on your tail."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_cycle_equip_on"

/datum/action/vehicle/sealed/modular/tail_gun/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.fire_tail_guns(owner)
