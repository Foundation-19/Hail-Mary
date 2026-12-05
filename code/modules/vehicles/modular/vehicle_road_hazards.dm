// Spike strips and caltrops: things to leave on the road for whoever is following. A vehicle that rolls over them has its
// tyres punctured. They are carried as items, thrown out of the back of a vehicle from the trunk or the driver's hands, or
// laid by somebody on foot, and can be picked up again. A person who walks over them gets hurt too.

/// Something that goes on the road in a vehicle's way. This is the carried item, which becomes a /obj/structure/road_hazard when laid.
/obj/item/road_hazard
	name = "road hazard"
	desc = "Something to leave on the road for whoever is following."
	icon = 'icons/structures/barricades.dmi'
	icon_state = "barbed_end"
	w_class = WEIGHT_CLASS_NORMAL
	/// What it becomes when laid
	var/structure_type = /obj/structure/road_hazard
	/// How many vehicles it can cripple before it is spent
	var/charges = 3

/obj/item/road_hazard/attack_self(mob/user)
	var/obj/vehicle/sealed/modular/car = user.loc
	if(istype(car))
		car.drop_hazard(user, src)
		return
	lay(get_turf(user), user)

/obj/item/road_hazard/afterattack(atom/target, mob/user, proximity, params)
	. = ..()
	if(!proximity || !isturf(target) || isturf(loc))
		return
	lay(target, user)

/// Lays it on a turf. Returns the structure, or null if there was no room for it.
/obj/item/road_hazard/proc/lay(turf/where, mob/user)
	if(!isturf(where) || where.density || locate(/obj/structure/road_hazard) in where)
		if(user)
			to_chat(user, span_warning("There is no room to lay [src] there."))
		return null
	var/obj/structure/road_hazard/hazard = new structure_type(where)
	hazard.charges = charges
	if(user)
		user.visible_message(span_notice("[user] lays [hazard] on the road."), span_notice("You lay [hazard] on the road."))
	qdel(src)
	return hazard

/obj/item/road_hazard/spikes
	name = "spike strip"
	desc = "A folding strip of hardened steel spikes. A vehicle that rolls over it will have its front tyres shredded."
	structure_type = /obj/structure/road_hazard/spikes
	charges = 3

/obj/item/road_hazard/caltrops
	name = "bag of caltrops"
	desc = "Four-pointed iron spikes that land point up however they fall. Scatter them in front of a vehicle's tyres."
	icon_state = "barbed"
	structure_type = /obj/structure/road_hazard/caltrops
	charges = 4

/obj/item/road_hazard/oil
	name = "oil slick canister"
	desc = "A pressurised can of thick, cheap oil. Empty it on the road and a vehicle that hits the slick at speed loses its grip."
	icon = 'icons/mecha/mech_bay.dmi'
	icon_state = "jerrycan"
	structure_type = /obj/structure/road_hazard/oil
	charges = 2

/obj/item/road_hazard/mine
	name = "road mine"
	desc = "A flat charge that goes off under the weight of a vehicle. It bursts tyres, buckles the underside and spins the vehicle round. Don't step on it."
	icon = 'icons/obj/items_and_weapons.dmi'
	icon_state = "uglymine"
	structure_type = /obj/structure/road_hazard/mine
	charges = 1

/// A spike strip or a scatter of caltrops lying on the road
/obj/structure/road_hazard
	name = "road hazard"
	desc = "Something nasty on the road."
	icon = 'icons/structures/barricades.dmi'
	icon_state = "barbed_end"
	anchored = TRUE
	density = FALSE
	layer = LOW_OBJ_LAYER
	max_integrity = 40
	/// What picking it up gives back
	var/item_type = /obj/item/road_hazard
	/// How many vehicles it can cripple before it is spent
	var/charges = 3
	/// How many tyres it can catch on one vehicle
	var/wheel_hits = 2
	/// Percent chance each of those tyres is caught
	var/catch_chance = 100
	/// From this speed a caught tyre bursts at once instead of leaking
	var/blowout_mph = 20
	/// Whether somebody can pick it back up
	var/gatherable = TRUE

/obj/structure/road_hazard/examine(mob/user)
	. = ..()
	. += span_notice("It looks good for [charges] more vehicle\s.")

/obj/structure/road_hazard/attack_hand(mob/user)
	if(user.a_intent == INTENT_HARM)
		return ..()
	if(!gatherable)
		to_chat(user, span_warning("There is no gathering [src] back up."))
		return
	user.visible_message(span_notice("[user] starts gathering up [src]."), span_notice("You start gathering up [src]."))
	if(!do_after(user, 15, target = src) || QDELETED(src))
		return
	var/obj/item/road_hazard/kit = new item_type(drop_location())
	kit.charges = charges
	user.put_in_hands(kit)
	qdel(src)

/// A vehicle has rolled over it. Returns how many tyres it caught.
/obj/structure/road_hazard/proc/catch_vehicle(obj/vehicle/sealed/modular/car)
	var/list/targets = car.get_front_wheels()
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		targets |= wheel
	var/speed = car.get_speed_mph()
	var/caught = 0
	for(var/datum/vehicle_part/wheel/wheel in targets)
		if(caught >= wheel_hits)
			break
		if(!wheel.is_functional() || wheel.is_flat() || !prob(catch_chance))
			continue
		var/burst = speed >= blowout_mph
		wheel.puncture(!burst)
		car.on_tyre_hit(wheel, burst)
		caught++
	if(!caught)
		return 0
	charges--
	if(charges <= 0)
		visible_message(span_warning("[src] is bent and broken by [car]."))
		qdel(src)
	return caught

/obj/structure/road_hazard/spikes
	name = "spike strip"
	desc = "A strip of steel spikes laid across the road."
	item_type = /obj/item/road_hazard/spikes
	charges = 3
	wheel_hits = 2
	catch_chance = 100
	blowout_mph = 20

/obj/structure/road_hazard/spikes/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/caltrop, 10, 20, 100, CALTROP_BYPASS_SHOES | CALTROP_IGNORE_WALKERS)

/obj/structure/road_hazard/caltrops
	name = "caltrops"
	desc = "A scatter of iron spikes, every one pointing up."
	icon_state = "barbed"
	item_type = /obj/item/road_hazard/caltrops
	charges = 4
	wheel_hits = 2
	catch_chance = 60
	blowout_mph = 1000

/obj/structure/road_hazard/caltrops/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/caltrop, 5, 12, 100, CALTROP_IGNORE_WALKERS)

/// A pool of oil. A vehicle fast enough to feel it loses its grip, and a person who runs through it falls.
/obj/structure/road_hazard/oil
	name = "oil slick"
	desc = "A wide, black pool of oil. Slow down."
	icon = 'icons/mob/robots.dmi'
	icon_state = "floor1"
	item_type = /obj/item/road_hazard/oil
	charges = 2
	gatherable = FALSE

/obj/structure/road_hazard/oil/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/slippery, 40, NO_SLIP_WHEN_WALKING)
	QDEL_IN(src, VEHICLE_OIL_LIFETIME)

/obj/structure/road_hazard/oil/catch_vehicle(obj/vehicle/sealed/modular/car)
	var/speed = car.get_speed_mph()
	if(speed < VEHICLE_OIL_MIN_MPH || !car.has_transmission)
		return 0
	var/side = pick(-1, 1)
	if(speed >= VEHICLE_OIL_SPIN_MPH)
		car.spin_out(side, "[car] hits a slick of oil and the tyres lose the road!")
	else
		car.jolt_wheel(side * VEHICLE_OIL_JOLT)
		car.shake_riders(3, 1)
		car.tell_driver(span_warning("The wheel goes light as [car] crosses a slick of oil!"))
	charges--
	if(charges <= 0)
		qdel(src)
	return 1

/// A buried charge. It bursts the tyres of a vehicle that rolls over it, buckles its underside and throws it round, and it
/// hurts anybody who steps on it.
/obj/structure/road_hazard/mine
	name = "road mine"
	desc = "A flat charge half buried in the road."
	icon = 'icons/obj/items_and_weapons.dmi'
	icon_state = "uglymine"
	item_type = /obj/item/road_hazard/mine
	charges = 1

/obj/structure/road_hazard/mine/Initialize(mapload)
	. = ..()
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/structure/road_hazard/mine/proc/blast_effects()
	var/turf/here = get_turf(src)
	playsound(here, 'sound/effects/explosion1.ogg', 60, TRUE)
	new /obj/effect/temp_visual/explosion/fast(here)

/obj/structure/road_hazard/mine/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER
	if(!isliving(arrived) || (arrived.movement_type & FLYING))
		return
	var/mob/living/victim = arrived
	blast_effects()
	victim.visible_message(span_danger("[victim] steps on [src], and it goes off!"), span_userdanger("You step on [src], and it goes off!"))
	victim.apply_damage(VEHICLE_MINE_MOB_DAMAGE, BRUTE, pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
	victim.Knockdown(40)
	qdel(src)

/obj/structure/road_hazard/mine/catch_vehicle(obj/vehicle/sealed/modular/car)
	blast_effects()
	var/burst = 0
	var/list/targets = car.get_front_wheels()
	for(var/datum/vehicle_part/wheel/wheel in car.parts)
		targets |= wheel
	for(var/datum/vehicle_part/wheel/wheel in targets)
		if(burst >= VEHICLE_MINE_WHEELS)
			break
		if(!wheel.is_functional() || wheel.is_flat())
			continue
		wheel.puncture(FALSE)
		car.on_tyre_hit(wheel, TRUE)
		burst++
	car.shake_riders(6, 3)
	car.spin_out(pick(-1, 1), "A mine goes off under [car] and throws it round!")
	charges--
	car.take_damage(VEHICLE_MINE_DAMAGE, BRUTE, "bomb", FALSE)
	if(charges <= 0)
		qdel(src)
	return max(burst, 1)

/// Rolling over anything laid on the road
/obj/vehicle/sealed/modular/proc/hit_road_hazards()
	if(!isturf(loc) || (can_land && !landed))
		return
	for(var/obj/structure/road_hazard/hazard in loc)
		hazard.catch_vehicle(src)

/// The kit at hand: whatever the user is holding, or else what is in the trunk
/obj/vehicle/sealed/modular/proc/find_hazard(mob/user)
	RETURN_TYPE(/obj/item/road_hazard)
	for(var/obj/item/road_hazard/kit in user.held_items)
		return kit
	var/datum/vehicle_part/cargo/trunk = get_cargo_part()
	for(var/obj/item/road_hazard/kit in trunk?.holder?.contents)
		return kit

/obj/vehicle/sealed/modular/proc/get_hazard_rack()
	RETURN_TYPE(/datum/vehicle_part/tool/hazard_rack)
	for(var/datum/vehicle_part/tool/hazard_rack/rack in parts)
		if(rack.is_functional())
			return rack

/// Makes sure the driver has the button for dropping road hazards, for a vehicle that was given a way to carry them later
/obj/vehicle/sealed/modular/proc/ensure_hazard_action()
	var/list/granted = autogrant_actions_controller["[VEHICLE_CONTROL_DRIVE]"]
	if(!(/datum/action/vehicle/sealed/modular/hazard in granted))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/hazard, VEHICLE_CONTROL_DRIVE)

/// Slides a road hazard into the rack. Returns TRUE if the item was used.
/obj/vehicle/sealed/modular/proc/try_load_rack(obj/item/I, mob/user)
	if(!istype(I, /obj/item/road_hazard))
		return FALSE
	var/datum/vehicle_part/tool/hazard_rack/rack = get_hazard_rack()
	if(!rack)
		return FALSE
	var/obj/item/road_hazard/kit = I
	var/kit_name = kit.name
	if(!rack.load_kit(kit))
		to_chat(user, span_warning("The [rack.name] is full."))
		return TRUE
	to_chat(user, span_notice("You slide [kit_name] into the [rack.name]."))
	return TRUE

/// Throws a road hazard out of the back of the vehicle, from the rack first. Returns TRUE if one went.
/obj/vehicle/sealed/modular/proc/drop_hazard(mob/user, obj/item/road_hazard/kit)
	var/datum/vehicle_part/tool/hazard_rack/rack
	if(!kit)
		rack = get_hazard_rack()
		kit = rack?.take_kit()
		if(!kit)
			rack = null
			kit = find_hazard(user)
	if(!kit)
		to_chat(user, span_warning("You have no road hazards, in the rack, your hands or the trunk."))
		return FALSE
	var/turf/behind = get_step(src, turn(last_travel_dir || dir, 180))
	if(!kit.lay(behind, user))
		rack?.load_kit(kit)
		return FALSE
	return TRUE

/datum/action/vehicle/sealed/modular/hazard
	name = "Drop Road Hazard"
	desc = "Throw a spike strip, caltrops, an oil canister or a mine out of the back, from the rack, your hands or the trunk."
	button_icon_state = "hazard"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 4

/datum/action/vehicle/sealed/modular/hazard/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.drop_hazard(owner)
