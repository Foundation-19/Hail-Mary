/**
 * Heavy weapons and what goes with them: rocket pods and grenade launchers, the ammo rack that
 * keeps the guns fed, the kick of the guns on the vehicle, and what a pulse does to the electrics.
 */

//Recoil

/// Kicks the vehicle after a shot. The riders are shaken, a heavy gun jerks the wheel, and a gun that points ahead slows the vehicle, heavy vehicles less than light ones.
/obj/vehicle/sealed/modular/proc/gun_recoil(datum/vehicle_part/hardpoint/weapon)
	var/kick = weapon.recoil
	if(kick <= 0)
		return
	shake_riders(2, max(1, round(kick)))
	if(speed_frac <= 0)
		return
	if(weapon.fires_forward())
		var/slow = clamp(kick * VEHICLE_RECOIL_SLOW * VEHICLE_RECOIL_MASS / max(total_mass, 1), 0, VEHICLE_RECOIL_MAX_SLOW)
		speed_frac = max(get_min_speed_frac(), speed_frac * (1 - slow))
	if(kick > 1)
		jolt_wheel(pick(-1, 1) * (kick - 1) * VEHICLE_RECOIL_JOLT)

//Rockets

/// A rocket for a rocket pod, for crafting and mapping. It can be loaded into a pod or slid into an ammo rack.
/obj/item/vehicle_rocket
	name = "vehicle rocket"
	desc = "A short, fat rocket for a vehicle-mounted pod. Use it on a vehicle to load a pod, or on grab intent to slide it into an ammo rack."
	icon = 'icons/obj/ammo.dmi'
	icon_state = "ammobox"
	w_class = WEIGHT_CLASS_NORMAL

/// A rocket's warhead only arms once it has flown VEHICLE_ROCKET_ARM_RANGE tiles, so one fired into something close is a
/// dud that hits like a thrown brick instead of blowing up the vehicle that fired it
/obj/item/projectile/bullet/vehicle_rocket
	name = "rocket"
	desc = "Incoming."
	icon_state = "84mm-hedp"
	damage = VEHICLE_ROCKET_DAMAGE
	flag = "bomb"
	ricochets_max = 0
	/// Whether it struck before its warhead had armed
	var/dud = FALSE

/// Whether the warhead has flown far enough to arm by the time it reaches the target
/obj/item/projectile/bullet/vehicle_rocket/proc/is_armed_at(atom/target)
	var/turf/impact = get_turf(target)
	return !starting || !impact || get_dist(starting, impact) >= VEHICLE_ROCKET_ARM_RANGE

/obj/item/projectile/bullet/vehicle_rocket/prehit(atom/target)
	. = ..()
	if(. && !dud && !is_armed_at(target))
		dud = TRUE
		damage = round(damage * VEHICLE_ROCKET_DUD_DAMAGE)
		flag = "melee"

/obj/item/projectile/bullet/vehicle_rocket/on_hit(atom/target, blocked = FALSE)
	. = ..()
	if(dud)
		target.visible_message(span_warning("The rocket slams into [target] without going off: it hadn't flown far enough to arm!"))
		return
	explosion(target, -1, 0, 2, credit_to = isliving(firer) ? firer : null)

/// A pod of unguided rockets. They hit hard, and the pod kicks the vehicle hard enough to slow it.
/datum/vehicle_part/hardpoint/rocket_pod
	name = "rocket pod"
	desc = "A pod of unguided rockets aimed ahead of the vehicle. Fired by whoever sits in a gunner's seat, once they pick it with Weapon Select. Slow to reload and it kicks hard. The warheads only arm a few tiles out, so nothing too close gets blown up."
	mass = 55
	max_integrity = 70
	projectile_type = /obj/item/projectile/bullet/vehicle_rocket
	fire_sound = 'sound/weapons/rocketlaunch.ogg'
	cooldown = 60
	max_ammo = VEHICLE_ROCKET_CAPACITY
	ammo_caliber = VEHICLE_ROCKET_CALIBER
	takes_special = FALSE
	aim_arc = 100
	ordnance = TRUE
	heat_per_shot = 0.4
	cooling = 0.05
	recoil = 3

/datum/vehicle_part/hardpoint/rocket_pod/reload(obj/item/I, mob/user)
	if(!istype(I, /obj/item/vehicle_rocket))
		return FALSE
	if(ammo >= max_ammo)
		to_chat(user, span_warning("The [name] is already full."))
		return TRUE
	ammo++
	qdel(I)
	to_chat(user, span_notice("You load a rocket into the [name]."))
	playsound(vehicle, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	return TRUE

/datum/vehicle_part/hardpoint/rocket_pod/discharge(mob/user, atom/target, params, list/muzzle, aim_angle)
	try_rack_feed()
	if(ammo <= 0)
		to_chat(user, span_warning("The [name] is out of rockets!"))
		playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	ammo--
	var/obj/item/projectile/shot = new projectile_type(muzzle[1])
	var/spread = get_spread()
	aim_shot(shot, user, target, params, muzzle, aim_angle, spread ? rand(-spread, spread) : 0)
	return TRUE

//Grenades

/**
 * A tube that lobs grenades. Any ordinary grenade can be loaded, so what it does is up to what it is loaded
 * with: fragmentation for people, a pulse grenade to cook a vehicle's electrics, smoke to cover a getaway.
 */
/datum/vehicle_part/hardpoint/grenade_launcher
	name = "grenade launcher"
	desc = "A tube that lobs grenades in any direction. Fired by whoever sits in a gunner's seat, once they pick it with Weapon Select. Use any grenade on the vehicle to load it, the one loaded last goes first."
	mass = 35
	max_integrity = 70
	fire_sound = 'sound/weapons/grenadelaunch.ogg'
	cooldown = 30
	max_ammo = VEHICLE_GRENADE_CAPACITY
	starting_ammo_fraction = 0
	takes_special = FALSE
	ordnance = TRUE
	heat_per_shot = 0.2
	cooling = 0.05
	recoil = 1.5
	/// The grenades in the tube, which are nowhere else
	var/list/loaded = list()

/datum/vehicle_part/hardpoint/grenade_launcher/Destroy()
	QDEL_LIST(loaded)
	return ..()

/datum/vehicle_part/hardpoint/grenade_launcher/on_vehicle_destroy(obj/vehicle/sealed/modular/V)
	var/turf/where = get_turf(V)
	for(var/obj/item/grenade/nade as anything in loaded)
		nade.forceMove(where)
	loaded.Cut()
	ammo = 0

/datum/vehicle_part/hardpoint/grenade_launcher/reload(obj/item/I, mob/user)
	if(!istype(I, /obj/item/grenade))
		return FALSE
	var/obj/item/grenade/nade = I
	if(nade.active)
		to_chat(user, span_warning("[nade] is already primed!"))
		return TRUE
	if(length(loaded) >= max_ammo)
		to_chat(user, span_warning("The [name] is already full."))
		return TRUE
	if(user?.is_holding(nade))
		user.temporarilyRemoveItemFromInventory(nade, TRUE)
	nade.moveToNullspace()
	loaded += nade
	ammo = length(loaded)
	to_chat(user, span_notice("You drop [nade] into the [name]."))
	playsound(vehicle, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	return TRUE

/datum/vehicle_part/hardpoint/grenade_launcher/discharge(mob/user, atom/target, params, list/muzzle, aim_angle)
	if(!length(loaded))
		to_chat(user, span_warning("The [name] is empty!"))
		playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	var/obj/item/grenade/nade = loaded[length(loaded)]
	loaded.len--
	ammo = length(loaded)
	var/turf/launch = vehicle.get_launch_turf(muzzle[1], get_turf(target))
	nade.forceMove(launch)
	nade.preprime(null, VEHICLE_GRENADE_FUSE, FALSE)
	nade.primed_by = user
	nade.throw_at(target, min(get_dist(launch, target), VEHICLE_GRENADE_RANGE), 2, user)
	return TRUE

//Ammo rack

/**
 * A rack of spare ammunition. Load it with casings, boxes and rockets on grab intent, and it
 * feeds any gun that runs dry. It makes the vehicle a bomb: wrecking a loaded rack blows up what is in it.
 */
/datum/vehicle_part/tool/ammo_rack
	name = "ammo rack"
	desc = "A rack of spare ammunition that feeds any gun that runs dry. Use ammo on the vehicle with grab intent to load it. Do not let it get hit."
	mass = 30
	max_integrity = 90
	/// Casings held, by caliber
	var/list/reserve = list()
	var/max_reserve = VEHICLE_AMMO_RACK_CAPACITY

/datum/vehicle_part/tool/ammo_rack/proc/get_stored()
	. = 0
	for(var/caliber in reserve)
		. += reserve[caliber]

/datum/vehicle_part/tool/ammo_rack/get_condition_text()
	return "[..()], holding [get_stored()]/[max_reserve]"

/// A gun that has run dry takes what it needs from the rack, and waits a moment while it is fed. Returns TRUE if it was fed.
/datum/vehicle_part/tool/ammo_rack/proc/feed(datum/vehicle_part/hardpoint/weapon)
	var/stored = reserve[weapon.ammo_caliber]
	if(!is_functional() || !vehicle || stored <= 0)
		return FALSE
	var/needed = CEILING((weapon.max_ammo - weapon.ammo) / weapon.rounds_per_casing, 1)
	var/taken = min(stored, needed)
	reserve[weapon.ammo_caliber] -= taken
	if(reserve[weapon.ammo_caliber] <= 0)
		reserve -= weapon.ammo_caliber
	weapon.ammo = min(weapon.max_ammo, weapon.ammo + taken * weapon.rounds_per_casing)
	weapon.next_fire_time += VEHICLE_RACK_RELOAD_TIME
	vehicle.tell_occupants(span_notice("The [name] feeds the [weapon.name]."))
	playsound(vehicle, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	return TRUE

/// Loads casings, a box or a rocket into the rack. Returns TRUE if the item was ammo (whether or not any of it fit).
/datum/vehicle_part/tool/ammo_rack/proc/stock_up(obj/item/I, mob/user)
	if(istype(I, /obj/item/vehicle_rocket))
		if(!vehicle.has_weapon_caliber(VEHICLE_ROCKET_CALIBER))
			to_chat(user, span_warning("[vehicle] has nothing that fires rockets."))
		else if(get_stored() >= max_reserve)
			to_chat(user, span_warning("The [name] is full."))
		else
			reserve[VEHICLE_ROCKET_CALIBER]++
			qdel(I)
			to_chat(user, span_notice("You slide a rocket into the [name]."))
		return TRUE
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
	var/stocked = 0
	for(var/obj/item/ammo_casing/casing in casings)
		if(!vehicle.has_weapon_caliber(casing.caliber))
			continue
		matched = TRUE
		if(!casing.BB)
			continue
		if(get_stored() >= max_reserve)
			break
		reserve[casing.caliber]++
		stocked++
		if(box)
			box.stored_ammo -= casing
		qdel(casing)
	box?.update_icon()
	if(stocked)
		to_chat(user, span_notice("You load [stocked] round[stocked == 1 ? "" : "s"] into the [name]."))
		playsound(vehicle, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	else if(matched)
		to_chat(user, span_warning((get_stored() >= max_reserve ? "The [name] is full." : "There is nothing left in [I] to load.")))
	else
		to_chat(user, span_warning("None of the guns on [vehicle] take that."))
	return TRUE

/// Wrecking a loaded rack sets off what is in it
/datum/vehicle_part/tool/ammo_rack/on_break()
	var/stored = get_stored()
	var/obj/vehicle/sealed/modular/car = vehicle
	if(stored > 0 && car)
		reserve.Cut()
		car.visible_message(span_userdanger("The ammo rack of [car] cooks off!"))
		playsound(car, 'sound/effects/bang.ogg', 60, TRUE)
		car.tell_occupants(span_userdanger("The ammo rack blows!"))
		if(prob(VEHICLE_RACK_FIRE_CHANCE))
			car.ignite_vehicle()
		car.take_damage(stored * VEHICLE_RACK_BLAST, BRUTE, "bomb", FALSE)
	return ..()

/obj/vehicle/sealed/modular/proc/get_ammo_rack()
	RETURN_TYPE(/datum/vehicle_part/tool/ammo_rack)
	for(var/datum/vehicle_part/tool/ammo_rack/rack in parts)
		if(rack.is_functional())
			return rack

/// Whether any gun on the vehicle takes this caliber
/obj/vehicle/sealed/modular/proc/has_weapon_caliber(caliber)
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.ammo_caliber == caliber)
			return TRUE
	return FALSE

/// Slides ammo into the rack. Returns TRUE if the item was used.
/obj/vehicle/sealed/modular/proc/try_load_ammo_rack(obj/item/I, mob/user)
	if(!istype(I, /obj/item/ammo_casing) && !istype(I, /obj/item/ammo_box) && !istype(I, /obj/item/vehicle_rocket))
		return FALSE
	var/datum/vehicle_part/tool/ammo_rack/rack = get_ammo_rack()
	if(!rack)
		return FALSE
	return rack.stock_up(I, user)

//Pulses

/obj/vehicle/sealed/modular
	/// When the electrics come back after a pulse
	var/emp_until = 0

/// Whether a pulse has fried the electrics for now
/obj/vehicle/sealed/modular/proc/is_emp_dead()
	return world.time < emp_until

/// A pulse drains the battery, cuts the electrics for a while in proportion to its strength, and takes the lights, the turrets and any electric motor with it
/obj/vehicle/sealed/modular/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	var/share = clamp(severity / 100, 0, 1)
	if(share <= 0 || !uses_electrics)
		return
	emp_until = max(emp_until, world.time + share * VEHICLE_EMP_TIME)
	for(var/datum/vehicle_part/battery/battery in parts)
		battery.charge = max(0, battery.charge - battery.max_charge * share * VEHICLE_EMP_DRAIN)
	if(headlights_on)
		headlights_on = FALSE
		refresh_headlights()
	for(var/datum/vehicle_part/hardpoint/turret/turret in parts)
		if(!istype(turret, /datum/vehicle_part/hardpoint/turret/crewed))
			turret.set_armed(FALSE)
	if(engine_on)
		for(var/datum/vehicle_part/engine/electric/motor in get_functional_engines())
			stop_engine()
			break
	do_sparks(3, TRUE, src)
	tell_occupants(span_userdanger("A pulse washes over [src] and the electrics go dead!"))
