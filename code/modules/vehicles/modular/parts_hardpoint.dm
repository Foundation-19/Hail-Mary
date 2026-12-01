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
		shot.firer = user
		shot.original = target
		var/spread = variance ? round((i / projectiles_per_shot - 0.5) * variance) : 0
		shot.preparePixelProjectile(target, user, params, spread)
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
