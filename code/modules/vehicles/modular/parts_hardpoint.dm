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

/datum/vehicle_part/hardpoint/New(x = 0, y = 0)
	. = ..()
	ammo = round(max_ammo * starting_ammo_fraction)

/datum/vehicle_part/hardpoint/proc/can_fire()
	return is_functional() && vehicle && world.time >= next_fire_time

/// Returns TRUE if a shot was fired.
/datum/vehicle_part/hardpoint/proc/fire(mob/user, atom/target, params)
	if(!can_fire())
		return FALSE
	var/turf/start = get_turf(vehicle)
	var/turf/destination = get_turf(target)
	if(!start || !destination || start == destination)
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
	for(var/mob/living/simple_animal/hostile/enemy in view(scan_range, vehicle))
		if(enemy.stat == DEAD || commander.faction_check_mob(enemy))
			continue
		var/distance = get_dist(vehicle, enemy)
		if(distance < best_distance)
			best = enemy
			best_distance = distance
	return best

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
	if(vehicle.uses_electrics && vehicle.draw_power(VEHICLE_TURRET_SHOT_DRAW) < VEHICLE_TURRET_SHOT_DRAW - 0.001)
		set_armed(FALSE)
		vehicle.tell_occupants(span_warning("The [name] powers down: the battery has nothing left to give."))
		return FALSE
	return fire(commander, target, null)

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
