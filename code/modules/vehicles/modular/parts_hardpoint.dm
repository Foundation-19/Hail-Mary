/**
 * A weapon mounted on the vehicle. Whoever sits in a seat with VEHICLE_CONTROL_EQUIPMENT fires the
 * working hardpoints they have picked by clicking: the guns together, or one weapon on its own. Ammo is
 * held by the hardpoint itself and refilled by using matching casings or ammo boxes on the vehicle.
 */
/datum/vehicle_part/hardpoint
	name = "hardpoint"
	desc = "A weapon bolted to the frame."
	slot = VPART_SLOT_HARDPOINT
	max_integrity = 80
	mass = 40
	var/projectile_type
	var/fire_sound
	/// Projectiles one round sends off: pellets for a shotgun
	var/projectiles_per_shot = 1
	/// Rounds each cycle of the action fires, for a rotary gun that fires faster than the server ticks
	var/rounds_per_shot = 1
	/// Total spread, in degrees, the projectiles of one shot are fanned across
	var/variance = 0
	/// Degrees either way each projectile wanders off its aim even from a cold gun on a parked vehicle: barrel whip and a loose mount
	var/dispersion = 0
	/// Deciseconds between cycles of the action. 600 / cooldown is the rate of fire in rounds a minute, times rounds_per_shot.
	var/cooldown = 10
	/// Keeps firing for as long as the trigger is held
	var/automatic = FALSE
	/// Deciseconds a rotary gun takes to spin up before it fires, and when it stops spinning
	var/spin_up = 0
	var/spun_until = 0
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
	/// Share of the vehicle's motion that the mount takes out of the aim. A powered turret's gyros take out some of it.
	var/steadying = 0
	/// Kept out of the guns a gunner's click fires together, so it only fires when picked on its own: rockets, grenades,
	/// and a flamethrower that burns the fuel the vehicle drives on
	var/ordnance = FALSE
	/// Whether whoever fires it has been told the barrel is close to jamming, since it last cooled below VEHICLE_GUN_WARN_HEAT
	var/heat_warned = FALSE

/datum/vehicle_part/hardpoint/New(x = 0, y = 0)
	. = ..()
	ammo = round(max_ammo * starting_ammo_fraction)

/// Sheds the heat the barrel lost since it was last looked at, and frees a jam that has cooled enough
/datum/vehicle_part/hardpoint/proc/cool_down()
	var/lost = (world.time - heat_time) * 0.1 * cooling
	heat_time = world.time
	heat = max(0, heat - lost)
	if(heat < VEHICLE_GUN_WARN_HEAT)
		heat_warned = FALSE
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

/// Degrees either way a shot can go off its aim: a hot barrel and a vehicle bouncing along both throw it wide
/datum/vehicle_part/hardpoint/proc/get_spread()
	var/motion = vehicle ? vehicle.get_motion_spread() * (1 - steadying) : 0
	return round(get_heat_spread() + motion)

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

/// Gives the driver the button for a weapon they fire from the seat, and the gunners theirs for one they aim. A gun a gunner
/// aims also gives the driver the button, for when there is no gunner aboard and the driver fires it locked forward.
/datum/vehicle_part/hardpoint/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	if(driver_fired || !auto_fire)
		V.ensure_tail_action()
	if(!auto_fire)
		V.ensure_gunner_actions()

/// A gunner who had picked it goes back to the guns together
/datum/vehicle_part/hardpoint/on_remove(obj/vehicle/sealed/modular/V)
	for(var/mob/gunner as anything in V.weapon_choice?.Copy())
		if(V.weapon_choice[gunner] == src)
			LAZYREMOVE(V.weapon_choice, gunner)
	return ..()

/// Whether the weapon points ahead of the vehicle rather than all round or to the side or back
/datum/vehicle_part/hardpoint/proc/fires_forward()
	var/offset = SIMPLIFY_DEGREES(aim_offset)
	return aim_arc < 360 && (offset <= 45 || offset >= 315)

/// Takes ammo from an ammo rack when the gun has run dry. Returns TRUE if the rack fed it.
/datum/vehicle_part/hardpoint/proc/try_rack_feed()
	if(!ammo_caliber || ammo > 0)
		return FALSE
	return vehicle?.get_ammo_rack()?.feed(src)

/// Whether the target is inside the cone the weapon can swing across, seen from where the weapon is mounted
/datum/vehicle_part/hardpoint/proc/can_reach(atom/target)
	if(aim_arc >= 360 || !vehicle || !target)
		return TRUE
	var/turf/here = get_turf(vehicle)
	if(!here || here == get_turf(target))
		return FALSE
	var/bearing = vehicle.get_aim_bearing(vehicle.get_part_map_point(src), null, target, null)
	if(isnull(bearing))
		return FALSE
	return abs(vehicle.get_heading_error(bearing, vehicle.get_nose_angle() + aim_offset)) <= aim_arc * 0.5

/datum/vehicle_part/hardpoint/proc/can_fire()
	return is_functional() && vehicle && world.time >= next_fire_time

/// Returns TRUE if a shot was fired. A bearing, in degrees clockwise from north, fires straight along it instead of at the target.
/datum/vehicle_part/hardpoint/proc/fire(mob/user, atom/target, params, aim_angle)
	if(!can_fire())
		return FALSE
	var/turf/here = get_turf(vehicle)
	var/turf/destination = get_turf(target)
	if(!here || !destination || here == destination || !can_reach(target))
		return FALSE
	var/list/muzzle = vehicle.get_muzzle(src)
	if(muzzle[1] == destination)
		return FALSE
	if(spin_up && world.time > spun_until)
		// The barrels have to come up to speed first; holding the trigger fires once they have
		spun_until = world.time + spin_up + VEHICLE_SPIN_HOLD
		next_fire_time = world.time + spin_up
		playsound(vehicle, 'sound/mecha/mechmove04.ogg', 40, TRUE)
		return FALSE
	// A gun kept firing holds its cadence even when its cooldown doesn't land on a server tick
	if(world.time - next_fire_time < world.tick_lag)
		next_fire_time += cooldown
	else
		next_fire_time = world.time + cooldown
	if(is_jammed())
		next_fire_time = max(next_fire_time, world.time + VEHICLE_DRY_FIRE_DELAY)
		if(!auto_fire)
			to_chat(user, span_warning("The [name] is jammed! Let it cool, clear it from a seat with an open window or door, or clear it from outside with a screwdriver."))
			playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	if(!discharge(user, target, params, muzzle, aim_angle))
		next_fire_time = max(next_fire_time, world.time + VEHICLE_DRY_FIRE_DELAY)
		return FALSE
	if(spin_up)
		spun_until = world.time + VEHICLE_SPIN_HOLD
	if(fire_sound)
		playsound(vehicle, fire_sound, 50, TRUE)
	heat = min(1, get_heat() + heat_per_shot)
	if(heat >= VEHICLE_GUN_JAM_HEAT)
		jammed = TRUE
		vehicle.tell_occupants(span_userdanger("The [name] overheats and jams!"))
		playsound(vehicle, 'sound/machines/hiss.ogg', 30, TRUE)
	else if(heat >= VEHICLE_GUN_WARN_HEAT && !heat_warned)
		heat_warned = TRUE
		if(user && !auto_fire)
			to_chat(user, span_warning("The [name]'s barrel is running hot. Ease off or it will jam."))
			SEND_SOUND(user, sound('sound/machines/twobeep.ogg', volume = 40))
	vehicle.gun_recoil(src)
	SEND_SIGNAL(vehicle, COMSIG_VEHICLE_HARDPOINT_FIRED, src, target)
	return TRUE

/// Spends the ammo and sends the projectiles off from the muzzle (see get_muzzle). Returns FALSE if there was nothing to fire.
/datum/vehicle_part/hardpoint/proc/discharge(mob/user, atom/target, params, list/muzzle, aim_angle)
	var/fired = 0
	var/extra_spread = get_spread()
	for(var/round_index in 1 to rounds_per_shot)
		var/special = uses_special()
		if(!special)
			try_rack_feed()
		if(!special && ammo <= 0)
			if(!fired)
				to_chat(user, span_warning("The [name] is out of ammo!"))
				playsound(vehicle, "gun_dry_fire", 30, TRUE)
			break
		var/kind = special ? special_kind : null
		if(special)
			special_ammo--
			if(special_ammo <= 0)
				special_kind = null
				special_selected = FALSE
				to_chat(user, span_notice("The [name] is out of special rounds and goes back to standard ones."))
		else
			ammo--
		fired++
		var/shot_type = projectile_type
		if(kind == SPECIAL_AMMO_INCENDIARY)
			shot_type = /obj/item/projectile/bullet/incendiary/vehicle
		for(var/i in 1 to projectiles_per_shot)
			var/obj/item/projectile/shot = new shot_type(muzzle[1])
			if(kind == SPECIAL_AMMO_AP)
				shot.armour_penetration = min(1, shot.armour_penetration + VEHICLE_AP_PENETRATION)
				shot.damage *= VEHICLE_AP_DAMAGE
			var/spread = variance ? round((i / projectiles_per_shot - 0.5) * variance) : 0
			var/wander = extra_spread + dispersion
			if(wander)
				spread += rand(-wander, wander)
			aim_shot(shot, user, target, params, muzzle, aim_angle, spread)
	return fired > 0

/// Sends a shot off from the muzzle at the exact spot clicked, or the target, or along the bearing given, turned by the spread
/datum/vehicle_part/hardpoint/proc/aim_shot(obj/item/projectile/shot, mob/user, atom/target, params, list/muzzle, aim_angle, spread = 0)
	shot.firer = user || vehicle
	shot.preparePixelProjectile(target, muzzle[1], null, 0)
	shot.pixel_x = muzzle[2]
	shot.pixel_y = muzzle[3]
	if(params)
		var/list/mouse = params2list(params)
		if(mouse["icon-x"])
			shot.p_x = text2num(mouse["icon-x"])
		if(mouse["icon-y"])
			shot.p_y = text2num(mouse["icon-y"])
	if(isnull(aim_angle))
		aim_angle = vehicle.get_aim_bearing(list(muzzle[4], muzzle[5]), user, target, params)
	if(isnull(aim_angle))
		aim_angle = shot.Angle
	shot.setAngle(SIMPLIFY_DEGREES(aim_angle + spread))
	shot.fire()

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

/// The drum-fed auto shotgun fitted to the armed buggies: a fist of buckshot every 0.6 seconds while the trigger is held
/datum/vehicle_part/hardpoint/scattershot
	name = "scattershot cannon"
	desc = "A drum-fed automatic shotgun on a pintle. It throws a wide spray of heavy buckshot about a hundred times a minute while the trigger is held: murderous up close, little use past a few car lengths."
	projectile_type = /obj/item/projectile/bullet/scattershot/vehicle
	fire_sound = 'sound/weapons/sound_weapons_mech_shotgun.ogg'
	projectiles_per_shot = 8
	variance = 28
	cooldown = 6
	automatic = TRUE
	max_ammo = 30
	ammo_caliber = CALIBER_SHOTGUN
	heat_per_shot = 0.05
	cooling = 0.03
	recoil = 0.6

/// A shotgun bolted to the back, aimed behind the vehicle, that the driver fires from the seat at whoever is on their tail
/datum/vehicle_part/hardpoint/scattershot/tail
	name = "tail gun"
	desc = "An automatic shotgun bolted to the back and aimed behind the vehicle. The driver fires it with a button, and a gunner can swing it across the rear."
	mass = 35
	max_ammo = 20
	aim_offset = 180
	aim_arc = 140
	driver_fired = TRUE
	variance = 20

/// The belt-fed machine gun fitted to the armed pickup and the combat vertibirds: 5.56 at about 600 rounds a minute
/datum/vehicle_part/hardpoint/lmg
	name = "mounted machine gun"
	desc = "A belt-fed 5.56mm machine gun on a pintle mount. It fires around six hundred rounds a minute for as long as the trigger is held and the barrel holds out. Fire it in bursts or it will overheat and jam."
	projectile_type = /obj/item/projectile/bullet/lmg/vehicle
	fire_sound = 'sound/weapons/sound_weapons_mech_autocannon.ogg'
	cooldown = 1
	automatic = TRUE
	dispersion = 2
	max_ammo = 200
	ammo_caliber = CALIBER_556
	heat_per_shot = 0.012
	cooling = 0.05
	recoil = 0.05

/// A .50 heavy machine gun: slower than the light gun, but every round goes through a man and most of a car
/datum/vehicle_part/hardpoint/lmg/heavy
	name = "heavy machine gun"
	desc = "A .50 caliber heavy machine gun on a reinforced mount, about five hundred rounds a minute. Each round punches through armor and bodywork, and it shakes the whole vehicle while it fires."
	mass = 65
	max_integrity = 100
	projectile_type = /obj/item/projectile/bullet/vehicle_hmg
	fire_sound = 'sound/f13weapons/antimaterielfire.ogg'
	cooldown = 1.2
	dispersion = 2
	max_ammo = 100
	ammo_caliber = CALIBER_50MG
	heat_per_shot = 0.016
	cooling = 0.05
	recoil = 0.15

/// A six-barrelled rotary gun: it spins up for a moment, then hoses 5mm at twelve hundred rounds a minute
/datum/vehicle_part/hardpoint/lmg/rotary
	name = "rotary gun"
	desc = "A motor-driven six-barrel 5mm rotary gun. It takes half a second to spin up, then fires twelve hundred rounds a minute in a wide, hungry cone. It eats belts and barrels alike."
	mass = 70
	max_integrity = 90
	projectile_type = /obj/item/projectile/bullet/m5mm
	fire_sound = 'sound/weapons/gunshot_smg.ogg'
	cooldown = 1
	rounds_per_shot = 2
	spin_up = 5
	dispersion = 4
	max_ammo = 300
	ammo_caliber = CALIBER_5MM
	heat_per_shot = 0.014
	cooling = 0.06
	recoil = 0.06

/**
 * A gun on a swivel that shoots at hostile animals on its own while it is armed, and when set to defend, at
 * anybody who has just attacked the vehicle. It needs a driver to take orders from, spends battery charge on
 * every shot, ignores the gunner's clicks, and holds its fire while somebody it shouldn't hit is in the way.
 */
/datum/vehicle_part/hardpoint/turret
	name = "auto-turret"
	desc = "A powered 5.56mm gun mount that tracks and fires short bursts on hostile creatures, or on anybody who attacks the vehicle when set to defend. It holds fire while a bystander is in the way. Arm it from the vehicle console."
	projectile_type = /obj/item/projectile/bullet/lmg/vehicle
	fire_sound = 'sound/weapons/sound_weapons_mech_autocannon.ogg'
	cooldown = 1
	dispersion = 2
	max_ammo = 150
	ammo_caliber = CALIBER_556
	auto_fire = TRUE
	heat_per_shot = 0.01
	cooling = 0.06
	steadying = VEHICLE_TURRET_STEADYING
	/// Deciseconds it keeps firing at a target once it has opened up on it
	var/burst_time = VEHICLE_TURRET_BURST_TIME
	/// Counts the bursts opened, so an older one stops when a new target is picked
	var/burst_serial = 0
	var/armed = FALSE
	var/scan_range = VEHICLE_TURRET_RANGE
	/// What it shoots at: VEHICLE_TURRET_MODE_CREATURES, or VEHICLE_TURRET_MODE_DEFEND to also shoot back at attackers
	var/target_mode = VEHICLE_TURRET_MODE_CREATURES

/datum/vehicle_part/hardpoint/turret/get_condition_text()
	. = ..()
	return "[.], [armed ? "armed" : "safe"][target_mode == VEHICLE_TURRET_MODE_DEFEND ? ", defending" : ""]"

/// Switches between shooting only hostile creatures and also shooting back at whoever attacks the vehicle
/datum/vehicle_part/hardpoint/turret/proc/toggle_target_mode()
	target_mode = target_mode == VEHICLE_TURRET_MODE_DEFEND ? VEHICLE_TURRET_MODE_CREATURES : VEHICLE_TURRET_MODE_DEFEND
	return target_mode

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

/// Whether the turret would shoot at this mob: a hostile creature not on the commander's side, or in defend mode anybody
/// who has just attacked the vehicle. Never whoever is riding in it.
/datum/vehicle_part/hardpoint/turret/proc/is_valid_target(mob/living/candidate, mob/living/commander)
	if(!istype(candidate) || candidate.stat == DEAD || candidate == commander || candidate.loc == vehicle)
		return FALSE
	if(target_mode == VEHICLE_TURRET_MODE_DEFEND && vehicle.is_recent_attacker(candidate))
		return TRUE
	return istype(candidate, /mob/living/simple_animal/hostile) && !commander.faction_check_mob(candidate)

/// The nearest mob the turret would shoot at that it has a clear line to, or null
/datum/vehicle_part/hardpoint/turret/proc/find_target(mob/living/commander)
	var/mob/living/best
	var/best_distance = INFINITY
	var/turf/muzzle = isturf(vehicle.loc) ? vehicle.get_muzzle(src)[1] : null
	// range() and not view(): the sensor does not care how well lit the target's tile is
	for(var/mob/living/candidate in range(scan_range, vehicle))
		var/distance = get_dist(vehicle, candidate)
		if(distance >= best_distance || !is_valid_target(candidate, commander))
			continue
		if(get_line_blocker(candidate) || get_bystander_in_line(candidate, commander, muzzle))
			continue
		best = candidate
		best_distance = distance
	return best

/// Whether a shot crossing this mob's tile would hit them rather than fly over: anybody up on their feet, the same way a
/// projectile decides it (see /obj/item/projectile/proc/can_hit_target)
/datum/vehicle_part/hardpoint/turret/proc/would_catch_shot(mob/living/bystander)
	if(bystander.density)
		return TRUE
	return (bystander.mobility_flags & (MOBILITY_USE | MOBILITY_STAND | MOBILITY_MOVE)) && bystander.stat == CONSCIOUS

/// Whoever the turret shouldn't shoot standing between the muzzle and the target, if anybody, so it holds its fire
/// rather than hit them. Somebody lying down is fired over.
/datum/vehicle_part/hardpoint/turret/proc/get_bystander_in_line(atom/target, mob/living/commander, turf/muzzle)
	var/turf/target_turf = get_turf(target)
	muzzle = muzzle || get_turf(vehicle)
	if(!muzzle || !target_turf)
		return null
	var/list/body = vehicle.get_body_tile_set()
	for(var/turf/tile as anything in getline(muzzle, target_turf))
		if(tile == target_turf)
			break
		// Shots from the vehicle's own guns pass out over its body
		if(body[tile])
			continue
		for(var/mob/living/bystander in tile)
			if(bystander != target && would_catch_shot(bystander) && !is_valid_target(bystander, commander))
				return bystander
	return null

/// Walks the tiles between the vehicle and the target. Returns whatever opaque turf or object stands in the way, if anything.
/// Mobs are left to get_bystander_in_line.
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

/// Looks for something to shoot. Returns TRUE if it fired, and keeps firing at the target for the rest of the burst.
/datum/vehicle_part/hardpoint/turret/proc/scan_and_fire()
	if(!armed || !can_fire() || ammo <= 0 || !isturf(vehicle.loc))
		return FALSE
	var/mob/living/commander = get_commander()
	if(!commander)
		return FALSE
	var/mob/living/target = find_target(commander)
	if(!target)
		return FALSE
	if(!pay_for_shot())
		return FALSE
	. = fire(commander, target, null)
	if(. && burst_time > cooldown)
		INVOKE_ASYNC(src, PROC_REF(fire_burst), WEAKREF(target), commander, world.time + burst_time, ++burst_serial)

/// Keeps firing at the target until the burst is over, or the target is down, out of the way or out of sight
/datum/vehicle_part/hardpoint/turret/proc/fire_burst(datum/weakref/target_ref, mob/living/commander, burst_end, serial)
	while(world.time < burst_end)
		sleep(world.tick_lag)
		if(QDELETED(src) || serial != burst_serial || QDELETED(vehicle) || !armed || !isturf(vehicle.loc) || get_commander() != commander)
			return
		if(!can_fire())
			if(!is_functional())
				return
			continue
		var/mob/living/target = target_ref.resolve()
		if(!target || !is_valid_target(target, commander) || get_dist(vehicle, target) > scan_range)
			return
		if(get_line_blocker(target) || get_bystander_in_line(target, commander, vehicle.get_muzzle(src)[1]))
			return
		if(!top_up_for_shot() || !pay_for_shot() || !fire(commander, target, null))
			return

/// Whether there is a round to fire
/datum/vehicle_part/hardpoint/turret/proc/top_up_for_shot()
	return ammo > 0 || try_rack_feed()

/// Takes whatever a shot costs. Returns FALSE, with the turret safed, if it can't be paid.
/datum/vehicle_part/hardpoint/turret/proc/pay_for_shot()
	if(vehicle.uses_electrics && vehicle.draw_power(VEHICLE_TURRET_SHOT_DRAW) < VEHICLE_TURRET_SHOT_DRAW - 0.001)
		set_armed(FALSE)
		vehicle.tell_occupants(span_warning("The [name] powers down: the battery has nothing left to give."))
		return FALSE
	return TRUE

//Attackers

/obj/vehicle/sealed/modular
	/// Weakrefs to those who have lately attacked the vehicle from outside, each with the world.time of their last attack,
	/// for a turret set to defend it
	var/list/recent_attackers

/// Marks whoever is behind a hit as an attacker, for the turrets set to defend the vehicle. A thrown thing counts against
/// its thrower. Somebody riding in the vehicle is never marked.
/obj/vehicle/sealed/modular/proc/note_attacker(atom/attacked_by)
	var/mob/living/attacker = attacked_by
	if(isitem(attacked_by))
		var/obj/item/thrown = attacked_by
		attacker = thrown.thrownby
	if(!isliving(attacker) || attacker.loc == src || QDELETED(attacker))
		return
	var/already_marked = is_recent_attacker(attacker)
	forget_old_attackers()
	LAZYSET(recent_attackers, WEAKREF(attacker), world.time)
	if(already_marked)
		return
	for(var/datum/vehicle_part/hardpoint/turret/turret in parts)
		if(turret.armed && turret.target_mode == VEHICLE_TURRET_MODE_DEFEND && turret.is_functional())
			tell_occupants(span_warning("The [turret.name] marks [attacker] as hostile."))
			return

/// Whether this mob has attacked the vehicle recently enough for a turret set to defend it to shoot back
/obj/vehicle/sealed/modular/proc/is_recent_attacker(mob/living/candidate)
	var/when = LAZYACCESS(recent_attackers, candidate?.weak_reference)
	return !isnull(when) && world.time - when <= VEHICLE_TURRET_GRUDGE_TIME

/// Drops the attackers that have been quiet long enough, or are gone
/obj/vehicle/sealed/modular/proc/forget_old_attackers()
	for(var/datum/weakref/ref as anything in recent_attackers?.Copy())
		if(!ref?.resolve() || world.time - recent_attackers[ref] > VEHICLE_TURRET_GRUDGE_TIME)
			LAZYREMOVE(recent_attackers, ref)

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
	dispersion = 0
	cooldown = 10
	burst_time = 0
	takes_special = FALSE
	steadying = 0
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
	desc = "A compact powered 5.56mm gun mount on a short belt. It fires shorter, slower bursts than a full-size turret."
	max_integrity = 60
	mass = 30
	cooldown = 1.5
	dispersion = 3
	burst_time = 5
	max_ammo = 100

//Flamethrower

/**
 * A flame projector fed from the vehicle's own fuel tank. The driver fires it with a button, and a gunner can swing it
 * across the front and hold the trigger down. It hoses a short jet of burning fuel that sets alight anybody it washes
 * over, whoever's side they are on, leaves the ground burning, and bakes and fires any vehicle it catches.
 */
/datum/vehicle_part/hardpoint/flamethrower
	name = "flamethrower"
	desc = "A fuel-fed flame projector on the nose. Hold the trigger to hose a jet of burning fuel: it sets people alight, bakes the cabins of the vehicles it catches and lights any with a leaking tank. It burns whatever fuel the vehicle carries."
	mass = 30
	max_integrity = 60
	fire_sound = 'sound/weapons/flamethrower.ogg'
	cooldown = 2
	automatic = TRUE
	max_ammo = 0
	takes_special = FALSE
	aim_arc = 70
	driver_fired = TRUE
	ordnance = TRUE
	heat_per_shot = 0.012
	cooling = 0.03
	/// When the roar of the jet was last played, so a held trigger doesn't stack it every pulse
	var/last_roar = 0

/// A fuel the tank has enough of for a pulse, or null
/datum/vehicle_part/hardpoint/flamethrower/proc/get_fuel_type()
	if(!vehicle)
		return null
	for(var/fuel_type in vehicle.get_usable_fuels())
		if(vehicle.get_fuel_amount(fuel_type) >= VEHICLE_FLAME_FUEL)
			return fuel_type

/datum/vehicle_part/hardpoint/flamethrower/fire(mob/user, atom/target, params, aim_angle)
	var/sound_to_play = fire_sound
	if(world.time < last_roar + 10)
		fire_sound = null
	. = ..()
	fire_sound = sound_to_play
	if(. && fire_sound && world.time >= last_roar + 10)
		last_roar = world.time

/datum/vehicle_part/hardpoint/flamethrower/discharge(mob/user, atom/target, params, list/muzzle, aim_angle)
	var/fuel_type = get_fuel_type()
	if(!fuel_type)
		to_chat(user, span_warning("The [name] sputters: there is not enough fuel in the tank."))
		playsound(vehicle, "gun_dry_fire", 30, TRUE)
		return FALSE
	vehicle.consume_fuel(fuel_type, VEHICLE_FLAME_FUEL)
	vehicle.recalculate_stats()
	var/list/flames = get_flame_turfs(muzzle[1], get_turf(target))
	var/list/vehicles_hit = list()
	for(var/turf/burning as anything in flames)
		burn_tile(burning, user)
		for(var/atom/movable/thing in burning)
			var/obj/vehicle/sealed/modular/other = thing
			if(istype(thing, /obj/effect/vehicle_body))
				var/obj/effect/vehicle_body/body = thing
				other = body.vehicle
			if(istype(other) && other != vehicle && !QDELETED(other))
				vehicles_hit |= other
	for(var/obj/vehicle/sealed/modular/other as anything in vehicles_hit)
		scorch_vehicle(other, user)
	if(length(flames))
		vehicle.Beam(flames[length(flames)], icon_state = "medbeam", time = 3, maxdistance = VEHICLE_FLAME_RANGE + 2, beam_type = /obj/effect/ebeam/flamethrower)
	return TRUE

/// Leaves burning fuel on the tile and sets alight everybody standing in it
/datum/vehicle_part/hardpoint/flamethrower/proc/burn_tile(turf/burning, mob/user)
	var/turf/open/floor = burning
	if(istype(floor) && QDELETED(floor.active_hotspot))
		// The flames on the ground burn whoever is in them, but leave the loot and furniture alone
		new /obj/effect/hotspot(floor, VEHICLE_FLAME_VOLUME, VEHICLE_FLAME_TEMPERATURE, FALSE, isliving(user) ? user : null)
	else
		new /obj/effect/temp_visual/fire/vehicle(burning)
	for(var/mob/living/victim in burning)
		if(victim != user)
			burn_victim(victim, user)

/// Douses somebody in burning fuel: fire stacks, a few seconds of afterburn and a burn through their fire armor
/datum/vehicle_part/hardpoint/flamethrower/proc/burn_victim(mob/living/victim, mob/user)
	var/mob/living/attacker = isliving(user) ? user : null
	var/list/credit_snapshot = attacker?.start_attack_credit(victim)
	vehicle_ignite_mob(victim, VEHICLE_FLAME_STACKS)
	victim.apply_status_effect(/datum/status_effect/flame_afterburn)
	victim.apply_damage(VEHICLE_FLAME_BURN, BURN, null, victim.run_armor_check(null, "fire"))
	attacker?.end_attack_credit(credit_snapshot, vehicle)

/// Burns the vehicle's plating, bakes its cabin, maybe lights it, and burns whoever is sitting where the flames can get in
/datum/vehicle_part/hardpoint/flamethrower/proc/scorch_vehicle(obj/vehicle/sealed/modular/other, mob/user)
	for(var/mob/living/rider in other.occupants)
		var/datum/vehicle_part/seat/seat = other.get_seat_of(rider)
		if(seat && other.is_seat_exposed(seat))
			burn_victim(rider, user)
	other.take_damage(VEHICLE_FLAME_DAMAGE, BURN, "fire", FALSE, get_dir(other, vehicle))
	if(QDELETED(other))
		return
	other.cook_cabin(VEHICLE_COOK_TIME)
	other.catch_incendiary(VEHICLE_FLAME_IGNITE_CHANCE)

/// The tiles in a line from the nozzle toward the target, as far as the flame reaches. It stops short of a wall, and splashes
/// against the first solid thing in its way (another vehicle, a crate) rather than going through. The flame goes out over
/// the vehicle's own tiles without lighting them, and washes over people.
/datum/vehicle_part/hardpoint/flamethrower/proc/get_flame_turfs(turf/start, turf/destination)
	var/list/result = list()
	var/dx = destination.x - start.x
	var/dy = destination.y - start.y
	var/scale = (VEHICLE_FLAME_RANGE + 2) / max(abs(dx), abs(dy), 1)
	var/end_x = clamp(start.x + round(dx * scale), 1, world.maxx)
	var/end_y = clamp(start.y + round(dy * scale), 1, world.maxy)
	var/turf/end = locate(end_x, end_y, start.z) || destination
	var/list/body = vehicle ? vehicle.get_body_tile_set() : list()
	for(var/turf/tile as anything in getline(start, end))
		if(tile == start || body[tile])
			continue
		if(tile.density || length(result) >= VEHICLE_FLAME_RANGE)
			break
		result += tile
		if(is_flame_stopper(tile))
			break
	return result

/// Whether something solid stands on the tile that the jet splashes against
/datum/vehicle_part/hardpoint/flamethrower/proc/is_flame_stopper(turf/tile)
	for(var/atom/movable/thing in tile)
		if(thing.density && !isliving(thing))
			return TRUE
	return FALSE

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
	button_icon_state = "ammo"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 2
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/ammo/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.cycle_ammo(owner)

//Weapon heat

/// Clears every jammed gun. Returns TRUE if there was one.
/obj/vehicle/sealed/modular/proc/clear_jams()
	. = FALSE
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.is_jammed())
			weapon.clear_jam()
			. = TRUE

/// Whether any gun is jammed
/obj/vehicle/sealed/modular/proc/has_jammed_guns()
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.is_jammed())
			return TRUE
	return FALSE

/// Whether this rider can reach the breech of the guns from where they sit: a gunner whose seat has a window or door open to the air
/obj/vehicle/sealed/modular/proc/can_reach_guns(mob/user)
	if(!(occupants[user] & VEHICLE_CONTROL_EQUIPMENT))
		return FALSE
	var/datum/vehicle_part/seat/seat = get_seat_of(user)
	return seat && is_seat_exposed(seat)

/// A gunner reaching out of an open seat to clear the jammed guns by hand, which takes a few seconds. Returns TRUE if they did.
/obj/vehicle/sealed/modular/proc/clear_jams_from_seat(mob/user)
	if(!has_jammed_guns())
		to_chat(user, span_notice("None of the guns are jammed."))
		return FALSE
	if(!can_reach_guns(user))
		to_chat(user, span_warning("You can't reach the breech from in here. Open a window or door by your seat, or clear it from outside with a screwdriver."))
		return FALSE
	if(src in user.do_afters)
		return FALSE
	to_chat(user, span_notice("You reach out and start stripping the breech..."))
	// The vehicle can keep moving: what matters is that the gunner is still in an open seat
	if(!do_after(user, VEHICLE_GUN_CLEAR_TIME, FALSE, src, TRUE, CALLBACK(src, PROC_REF(can_reach_guns), user), MOBILITY_USE, allow_movement = TRUE))
		return FALSE
	if(!clear_jams())
		return FALSE
	to_chat(user, span_notice("You clear the jam. The barrel is still hot, so go easy on it."))
	playsound(src, 'sound/weapons/shotgunpump.ogg', 40, TRUE)
	return TRUE

//Weapon select

/obj/vehicle/sealed/modular
	/// The weapon each gunner has picked to fire on its own, keyed by the gunner. A gunner with none fires the guns together.
	var/list/weapon_choice
	/// When a gunner was last told their pick can't aim where they clicked, so holding the trigger doesn't spam it
	var/last_arc_warning = 0
	/// Until when the driver's automatic weapons keep firing from the last press of Fire Weapons
	var/driver_trigger_until = 0
	/// Whether the driver's automatic weapons are firing a sustained burst right now
	var/driver_trigger_held = FALSE

/// How often a held mouse button re-fires for this rider, or null when nothing they have picked is automatic. It polls
/// every tick and leaves the rate of fire to the guns themselves.
/obj/vehicle/sealed/modular/proc/get_autoclick_delay(mob/user)
	if(!(occupants[user] & VEHICLE_CONTROL_EQUIPMENT))
		return null
	for(var/datum/vehicle_part/hardpoint/weapon as anything in get_selected_weapons(user))
		if(weapon.automatic && weapon.is_functional())
			return world.tick_lag
	return null

/// The weapons a gunner aims and fires by clicking, in the order they are fitted: everything but what aims itself
/obj/vehicle/sealed/modular/proc/get_manual_weapons()
	. = list()
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(!weapon.auto_fire)
			. += weapon

/// What a gunner fires with nothing picked: every gun but the ordnance, or the ordnance when there are no guns
/obj/vehicle/sealed/modular/proc/get_gun_group(list/manual)
	. = list()
	for(var/datum/vehicle_part/hardpoint/weapon as anything in manual)
		if(!weapon.ordnance)
			. += weapon
	if(!length(.))
		return manual.Copy()

/// The weapons a gunner's click fires: the one they picked, or the guns together
/obj/vehicle/sealed/modular/proc/get_selected_weapons(mob/user)
	var/list/manual = get_manual_weapons()
	var/datum/vehicle_part/hardpoint/choice = LAZYACCESS(weapon_choice, user)
	if(choice)
		if(choice in manual)
			return list(choice)
		LAZYREMOVE(weapon_choice, user)
	return get_gun_group(manual)

/// The weapons a gunner has picked, in words
/obj/vehicle/sealed/modular/proc/get_selection_text(mob/user)
	var/list/names = list()
	for(var/datum/vehicle_part/hardpoint/weapon as anything in get_selected_weapons(user))
		var/ammo_text = weapon.max_ammo > 0 ? " ([weapon.ammo]/[weapon.max_ammo])" : ""
		names += "the [weapon.name][ammo_text]"
	return length(names) ? english_list(names) : "nothing"

/// Moves a gunner on to the next weapon: the guns together first, then each weapon on its own. Returns TRUE if the pick changed.
/obj/vehicle/sealed/modular/proc/cycle_weapon_select(mob/user)
	var/list/manual = get_manual_weapons()
	if(!length(manual))
		to_chat(user, span_warning("[src] has no weapon you can aim."))
		return FALSE
	var/list/group = get_gun_group(manual)
	var/list/choices = list()
	for(var/datum/vehicle_part/hardpoint/weapon as anything in manual)
		// A lone gun is already the whole group, so it isn't offered twice
		if(length(group) > 1 || !(weapon in group))
			choices += weapon
	if(!length(choices))
		to_chat(user, span_notice("You only have [get_selection_text(user)]."))
		return FALSE
	var/datum/vehicle_part/hardpoint/current = LAZYACCESS(weapon_choice, user)
	var/next = (current ? choices.Find(current) : 0) + 1
	if(next > length(choices))
		LAZYREMOVE(weapon_choice, user)
	else
		LAZYSET(weapon_choice, user, choices[next])
	to_chat(user, span_notice("You switch to [get_selection_text(user)]."))
	SEND_SOUND(user, sound('sound/machines/click.ogg', volume = 40))
	return TRUE

/// What a weapon button reads for these weapons: JAM, the seconds until they can all fire again, or the rounds left in the
/// one that will run dry first
/obj/vehicle/sealed/modular/proc/get_weapons_readout(list/weapons)
	var/wait = 0
	var/rounds
	for(var/datum/vehicle_part/hardpoint/weapon as anything in weapons)
		if(!weapon.is_functional())
			continue
		if(weapon.is_jammed())
			return "JAM"
		wait = max(wait, weapon.next_fire_time - world.time)
		if(weapon.max_ammo > 0)
			var/left = weapon.ammo + (weapon.special_selected ? weapon.special_ammo : 0)
			rounds = isnull(rounds) ? left : min(rounds, left)
	if(wait >= 10)
		return "[CEILING(wait / 10, 1)]s"
	return isnull(rounds) ? null : "[rounds]"

/// The colour of that reading: red for a jam or an empty gun, amber for a barrel close to jamming
/obj/vehicle/sealed/modular/proc/get_weapons_readout_colour(list/weapons)
	var/hottest = 0
	for(var/datum/vehicle_part/hardpoint/weapon as anything in weapons)
		if(!weapon.is_functional())
			continue
		if(weapon.is_jammed() || (weapon.max_ammo > 0 && weapon.ammo + weapon.special_ammo <= 0))
			return VEHICLE_READOUT_BAD
		hottest = max(hottest, weapon.get_heat())
	return hottest >= VEHICLE_GUN_WARN_HEAT ? VEHICLE_READOUT_WARN : VEHICLE_READOUT_NORMAL

/// Makes sure everybody in a gun seat has the buttons for picking a weapon, the gun sight and clearing jams, for a vehicle
/// that was fitted with a gun later
/obj/vehicle/sealed/modular/proc/ensure_gunner_actions()
	for(var/action_type in list(/datum/action/vehicle/sealed/modular/weapon_select, /datum/action/vehicle/sealed/modular/zoom, /datum/action/vehicle/sealed/modular/clear_jam))
		var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_EQUIPMENT]"]
		if(!(action_type in granted))
			initialize_controller_action_type(action_type, VEHICLE_CONTROL_EQUIPMENT)

/// Stands on the bar by itself rather than in the weapons drawer, so the gunner can always read it
/datum/action/vehicle/sealed/modular/weapon_select
	name = "Weapon Select"
	desc = "Pick what your clicks fire: the guns together, or one weapon on its own. Rockets, grenades and flamethrowers only fire once picked on their own."
	button_icon_state = "weapon_select"
	control_order = 49

/datum/action/vehicle/sealed/modular/weapon_select/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(modular_vehicle.cycle_weapon_select(owner))
		UpdateButtonIcon()

/datum/action/vehicle/sealed/modular/clear_jam
	name = "Clear Jam"
	desc = "Reach out and clear a jammed gun by hand. A window or door by your seat has to be open."
	button_icon_state = "clear_jam"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 4
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/clear_jam/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.clear_jams_from_seat(owner)

//Driver-fired weapons

/// Makes sure the driver has the button for the weapons they fire from the seat, for a vehicle that was fitted with one later
/obj/vehicle/sealed/modular/proc/ensure_tail_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/tail_gun in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/tail_gun, VEHICLE_CONTROL_DRIVE)

/// Whether anybody aboard sits in a gun seat
/obj/vehicle/sealed/modular/proc/has_gunner()
	for(var/mob/rider as anything in occupants)
		if(occupants[rider] & VEHICLE_CONTROL_EQUIPMENT)
			return TRUE
	return FALSE

/// Whether the gun can swing to point straight over the nose
/datum/vehicle_part/hardpoint/proc/can_aim_ahead()
	return aim_arc >= 360 || abs(vehicle.get_heading_error(0, aim_offset)) <= aim_arc * 0.5

/// The weapons the driver fires from the seat. With nobody in a gun seat, that includes the guns a gunner would fire
/// together that can point ahead: the driver fires those locked straight over the nose.
/obj/vehicle/sealed/modular/proc/get_driver_weapons()
	. = list()
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.driver_fired)
			. += weapon
	if(has_gunner())
		return
	for(var/datum/vehicle_part/hardpoint/weapon as anything in get_gun_group(get_manual_weapons()))
		if(weapon.can_aim_ahead())
			. |= weapon

/// Which way off the nose the driver fires a weapon: a seat weapon along its own aim, a gunner's gun straight ahead
/obj/vehicle/sealed/modular/proc/get_driver_aim_offset(datum/vehicle_part/hardpoint/weapon)
	return weapon.driver_fired ? weapon.aim_offset : 0

/// Fires every working weapon the driver controls, each straight along its aim off the nose. Returns TRUE if one fired.
/// Automatic weapons keep firing for a moment after the press, as if the trigger were held; pressing again holds it longer.
/obj/vehicle/sealed/modular/proc/fire_tail_guns(mob/user)
	var/fired = FALSE
	var/has_automatic = FALSE
	var/list/weapons = get_driver_weapons()
	for(var/datum/vehicle_part/hardpoint/weapon as anything in weapons)
		fired = fire_driver_weapon(weapon, user) || fired
		if(weapon.automatic && weapon.is_functional())
			has_automatic = TRUE
	if(!length(weapons))
		if(length(get_manual_weapons()) && has_gunner())
			to_chat(user, span_warning("The guns are your gunner's to fire."))
		else
			to_chat(user, span_warning("[src] has no weapon you can fire from the seat."))
	if(has_automatic)
		driver_trigger_until = world.time + VEHICLE_DRIVER_BURST_TIME
		if(!driver_trigger_held)
			INVOKE_ASYNC(src, PROC_REF(hold_driver_trigger), user)
	return fired

/// Fires one of the driver's weapons straight along its aim off the nose. Returns TRUE if it fired.
/obj/vehicle/sealed/modular/proc/fire_driver_weapon(datum/vehicle_part/hardpoint/weapon, mob/user)
	var/turf/here = get_turf(src)
	if(!here)
		return FALSE
	var/bearing = SIMPLIFY_DEGREES(get_nose_angle() + get_driver_aim_offset(weapon))
	var/aim_x = clamp(here.x + round(sin(bearing) * VEHICLE_TAIL_GUN_RANGE), 1, world.maxx)
	var/aim_y = clamp(here.y + round(cos(bearing) * VEHICLE_TAIL_GUN_RANGE), 1, world.maxy)
	return weapon.fire(user, locate(aim_x, aim_y, here.z), null, bearing)

/// Keeps the driver's automatic weapons firing until the trigger is let go, the driver leaves the seat, or they all stop
/obj/vehicle/sealed/modular/proc/hold_driver_trigger(mob/user)
	driver_trigger_held = TRUE
	while(world.time < driver_trigger_until)
		sleep(world.tick_lag)
		if(QDELETED(src) || QDELETED(user) || !is_driver(user))
			break
		var/firing = FALSE
		for(var/datum/vehicle_part/hardpoint/weapon as anything in get_driver_weapons())
			if(!weapon.automatic || !weapon.is_functional() || weapon.is_jammed())
				continue
			firing = TRUE
			if(weapon.can_fire())
				fire_driver_weapon(weapon, user)
		if(!firing)
			break
	driver_trigger_held = FALSE

/datum/action/vehicle/sealed/modular/tail_gun
	name = "Fire Weapons"
	desc = "Fire the weapons you control from the seat: tail guns at whoever is on your tail, flamethrowers straight ahead, and with no gunner aboard, the guns locked straight ahead. Automatic weapons fire a sustained burst; press again to keep it going."
	button_icon_state = "fire"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 1

/datum/action/vehicle/sealed/modular/tail_gun/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.fire_tail_guns(owner)
