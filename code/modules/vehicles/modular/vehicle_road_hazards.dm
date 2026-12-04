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

/obj/structure/road_hazard/examine(mob/user)
	. = ..()
	. += span_notice("It looks good for [charges] more vehicle\s.")

/obj/structure/road_hazard/attack_hand(mob/user)
	if(user.a_intent == INTENT_HARM)
		return ..()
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

/// Throws a road hazard out of the back of the vehicle. Returns TRUE if one went.
/obj/vehicle/sealed/modular/proc/drop_hazard(mob/user, obj/item/road_hazard/kit)
	kit ||= find_hazard(user)
	if(!kit)
		to_chat(user, span_warning("You have no spike strips or caltrops, in your hands or in the trunk."))
		return FALSE
	var/turf/behind = get_step(src, turn(last_travel_dir || dir, 180))
	if(!kit.lay(behind, user))
		return FALSE
	return TRUE

/datum/action/vehicle/sealed/modular/hazard
	name = "Drop Road Hazard"
	desc = "Throw a spike strip or a bag of caltrops out of the back, from your hands or the trunk."
	icon_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_smoke"

/datum/action/vehicle/sealed/modular/hazard/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.drop_hazard(owner)
