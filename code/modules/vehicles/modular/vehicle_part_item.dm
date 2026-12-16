/// A vehicle part taken off a vehicle, or found loose. Use it on a vehicle to bolt it back on.
/obj/item/vehicle_part
	name = "vehicle part"
	desc = "A part for a vehicle."
	icon = 'icons/obj/stock_parts.dmi'
	icon_state = "complex_gearwork"
	w_class = WEIGHT_CLASS_BULKY
	/// Spawns a fresh part of this type when no part is handed over
	var/part_type
	var/datum/vehicle_part/part

/obj/item/vehicle_part/Initialize(mapload, datum/vehicle_part/stored_part)
	. = ..()
	if(stored_part)
		part = stored_part
	else if(part_type)
		part = new part_type
	if(part)
		name = part.name
		desc = part.desc
		icon = part.item_icon
		icon_state = part.item_icon_state
		w_class = part.mass >= 100 ? WEIGHT_CLASS_HUGE : WEIGHT_CLASS_BULKY

/obj/item/vehicle_part/Destroy()
	QDEL_NULL(part)
	return ..()

/obj/item/vehicle_part/examine(mob/user)
	. = ..()
	if(!part)
		return
	. += span_notice("[part.get_condition_text()].")
	for(var/list/job in part.get_service_jobs())
		if(job["kind"] == "replace")
			. += span_warning("[job["detail"]]")
			continue
		var/needs = vehicle_materials_text(job["materials"])
		. += span_notice("[job["title"]]: <b>[vehicle_tool_name(job["tool"])]</b>[needs ? " and [needs]" : ""].")
	var/datum/vehicle_part/wheel/tyre = part
	if(istype(tyre) && tyre.needs_plug())
		. += span_notice("With the wheel off, the tyre could be plugged and pumped up for good with a strip of <b>sticky tape</b>.")

/obj/item/vehicle_part/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/stack/sticky_tape) && istype(part, /datum/vehicle_part/wheel) && plug_with(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(part && user.a_intent != INTENT_HARM && bench_job_with(I, user))
		return STOP_ATTACK_PROC_CHAIN
	return ..()

/// Plugs a wheel that is off the vehicle with a strip of tape and pumps it up. Returns FALSE when the tyre needs nothing, so the tape goes on to do whatever else it does.
/obj/item/vehicle_part/proc/plug_with(obj/item/stack/sticky_tape/tape, mob/user)
	var/datum/vehicle_part/wheel/tyre = part
	if(!tyre.needs_plug())
		return FALSE
	user.visible_message(span_notice("[user] starts plugging the tyre of [src]."), span_notice("You start plugging the tyre of [src]."))
	if(!do_after(user, 50, target = src) || QDELETED(src) || part != tyre || !tape.use(1))
		return TRUE
	if(tyre.plug())
		to_chat(user, span_notice("You plug the puncture and pump the tyre up hard. It will hold."))
	return TRUE

/// The job on this loose part that item does, or null
/obj/item/vehicle_part/proc/find_bench_job(obj/item/I)
	var/list/best
	for(var/list/job in part.get_service_jobs())
		if(!vehicle_item_fits_tool(I, job["tool"]))
			continue
		if(!best || job["urgency"] > best["urgency"])
			best = job
	return best

/// Works on the part off the vehicle with whatever tool is used on it. Returns TRUE if the tool was for one of its jobs.
/obj/item/vehicle_part/proc/bench_job_with(obj/item/I, mob/user)
	var/list/job = find_bench_job(I)
	if(!job)
		return FALSE
	var/reason = part.get_job_blocker(job["kind"]) || vehicle_material_blocker(user, job["materials"])
	if(reason)
		to_chat(user, span_warning(reason))
		return TRUE
	if(job["tool"] == TOOL_WELDER && !I.tool_start_check(user, 1))
		return TRUE
	var/datum/vehicle_part/working = part
	user.visible_message(span_notice("[user] starts working on [src]."), span_notice("You start work: [job["title"]]."))
	var/done
	if(I.tool_behaviour == job["tool"])
		done = I.use_tool(src, user, job["time"], amount = job["tool"] == TOOL_WELDER ? 1 : 0, volume = 50)
	else
		done = do_after(user, job["time"], target = src)
	if(!done || QDELETED(src) || part != working)
		return TRUE
	return finish_bench_job(job["id"], user, I)

/// Finishes a job on the loose part, if it still wants doing. Returns TRUE either way, as the tool was used for it.
/obj/item/vehicle_part/proc/finish_bench_job(id, mob/user, obj/item/held)
	var/list/job
	for(var/list/wanted in part.get_service_jobs())
		if(wanted["id"] == id)
			job = wanted
			break
	if(!job || part.get_job_blocker(job["kind"]))
		return TRUE
	if(!vehicle_take_materials(user, job["materials"]))
		to_chat(user, span_warning("You are short of spares for that."))
		return TRUE
	var/message = part.apply_service_job(job["kind"], user, held)
	if(message)
		to_chat(user, span_notice(message))
	return TRUE

/// A spare seat, for crafting and mapping
/obj/item/vehicle_part/seat
	part_type = /datum/vehicle_part/seat

/// A spare gunner's seat: whoever sits in it fires the vehicle's guns, rocket pods and grenade launchers by clicking
/obj/item/vehicle_part/gunner_seat
	part_type = /datum/vehicle_part/seat/gunner

/// A spare trunk, for crafting and mapping
/obj/item/vehicle_part/trunk
	part_type = /datum/vehicle_part/cargo

/// A spare door, for crafting and mapping
/obj/item/vehicle_part/door
	part_type = /datum/vehicle_part/door

/// A spare window, for crafting and mapping
/obj/item/vehicle_part/window
	part_type = /datum/vehicle_part/window

/// A spare tow hitch, for crafting and mapping
/obj/item/vehicle_part/hitch
	part_type = /datum/vehicle_part/hitch

/// A spare plow blade, for crafting and mapping
/obj/item/vehicle_part/plow
	part_type = /datum/vehicle_part/tool/plow

/// A spare floodlight, for crafting and mapping
/obj/item/vehicle_part/floodlight
	part_type = /datum/vehicle_part/tool/floodlight

/// A spare bull bar, for crafting and mapping
/obj/item/vehicle_part/bull_bar
	part_type = /datum/vehicle_part/tool/bull_bar

/// A spare roll cage, for crafting and mapping
/obj/item/vehicle_part/roll_cage
	part_type = /datum/vehicle_part/tool/roll_cage

/// A spare tail gun, for crafting and mapping
/obj/item/vehicle_part/tail_gun
	part_type = /datum/vehicle_part/hardpoint/scattershot/tail

/// A spare 5.56 machine gun mount, for crafting and mapping
/obj/item/vehicle_part/machine_gun
	part_type = /datum/vehicle_part/hardpoint/lmg

/// A spare .50 heavy machine gun mount, for crafting and mapping
/obj/item/vehicle_part/heavy_machine_gun
	part_type = /datum/vehicle_part/hardpoint/lmg/heavy

/// A spare rotary gun, for crafting and mapping
/obj/item/vehicle_part/rotary_gun
	part_type = /datum/vehicle_part/hardpoint/lmg/rotary

/// A spare set of side blades, for crafting and mapping
/obj/item/vehicle_part/side_blades
	part_type = /datum/vehicle_part/tool/side_blades

/// A spare harpoon launcher, for crafting and mapping
/obj/item/vehicle_part/harpoon
	part_type = /datum/vehicle_part/tool/harpoon

/// A spare flamethrower, for crafting and mapping
/obj/item/vehicle_part/flamethrower
	part_type = /datum/vehicle_part/hardpoint/flamethrower

/// A spare rocket pod, for crafting and mapping
/obj/item/vehicle_part/rocket_pod
	part_type = /datum/vehicle_part/hardpoint/rocket_pod

/// A spare grenade launcher, for crafting and mapping
/obj/item/vehicle_part/grenade_launcher
	part_type = /datum/vehicle_part/hardpoint/grenade_launcher

/// A spare ammo rack, for crafting and mapping
/obj/item/vehicle_part/ammo_rack
	part_type = /datum/vehicle_part/tool/ammo_rack

/// A spare nitrous system, for crafting and mapping
/obj/item/vehicle_part/nitro
	part_type = /datum/vehicle_part/tool/nitro

/// A spare hazard rack, for crafting and mapping
/obj/item/vehicle_part/hazard_rack
	part_type = /datum/vehicle_part/tool/hazard_rack

/// A spare plate of armor, for crafting and mapping
/obj/item/vehicle_part/armor_plate
	part_type = /datum/vehicle_part/armor

/// A spare plate of heavy armor, for crafting and mapping
/obj/item/vehicle_part/heavy_armor_plate
	part_type = /datum/vehicle_part/armor/heavy

/// A spare plate of scrap armor, for crafting and mapping
/obj/item/vehicle_part/scrap_armor_plate
	part_type = /datum/vehicle_part/armor/scrap

/// A spare plate of ablative armor, for crafting and mapping
/obj/item/vehicle_part/ablative_armor_plate
	part_type = /datum/vehicle_part/armor/ablative

/// A spare plate of blast armor, for crafting and mapping
/obj/item/vehicle_part/blast_armor_plate
	part_type = /datum/vehicle_part/armor/blast

/// A spare heat-shielded armor plate, for crafting and mapping
/obj/item/vehicle_part/heat_armor_plate
	part_type = /datum/vehicle_part/armor/heat

/// A spare spiked armor plate, for crafting and mapping
/obj/item/vehicle_part/spiked_armor_plate
	part_type = /datum/vehicle_part/armor/spiked

/// A spare tyre guard, for crafting and mapping
/obj/item/vehicle_part/wheel_guard
	part_type = /datum/vehicle_part/guard/wheel

/// A spare armored hood, for crafting and mapping
/obj/item/vehicle_part/engine_guard
	part_type = /datum/vehicle_part/guard/engine

/// A spare fuel tank guard, for crafting and mapping
/obj/item/vehicle_part/tank_guard
	part_type = /datum/vehicle_part/guard/tank

/// A spare run-flat wheel, for crafting and mapping
/obj/item/vehicle_part/runflat_wheel
	part_type = /datum/vehicle_part/wheel/runflat

/// A spare armored window, for crafting and mapping
/obj/item/vehicle_part/armored_window
	part_type = /datum/vehicle_part/window/armored

/// A spare set of off-road tires, for crafting and mapping
/obj/item/vehicle_part/offroad_wheel
	part_type = /datum/vehicle_part/wheel/offroad

/// A spare road wheel, for crafting and mapping
/obj/item/vehicle_part/road_wheel
	part_type = /datum/vehicle_part/wheel

/// A spare battery, for crafting and mapping
/obj/item/vehicle_part/battery
	part_type = /datum/vehicle_part/battery

/// A spare heavy battery, for crafting and mapping
/obj/item/vehicle_part/heavy_battery
	part_type = /datum/vehicle_part/battery/heavy

/// A spare electric motor, for crafting and mapping
/obj/item/vehicle_part/electric_motor
	part_type = /datum/vehicle_part/engine/electric

/// A spare auto-turret, for crafting and mapping
/obj/item/vehicle_part/turret
	part_type = /datum/vehicle_part/hardpoint/turret

/// A spare light auto-turret, for crafting and mapping
/obj/item/vehicle_part/light_turret
	part_type = /datum/vehicle_part/hardpoint/turret/light

/// A spare crewed gun mount, for crafting and mapping
/obj/item/vehicle_part/crewed_mount
	part_type = /datum/vehicle_part/hardpoint/turret/crewed

/// What is left of a destroyed vehicle. Its surviving parts can be pulled out with a wrench.
/obj/structure/vehicle_wreck
	name = "vehicle wreck"
	desc = "The burnt-out remains of a vehicle."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish17"
	density = TRUE
	anchored = FALSE
	resistance_flags = INDESTRUCTIBLE
	/// Seconds the wreck has left to burn, for one that was alight or leaking fuel when it was destroyed
	var/fire_left = 0

/// Sets the wreck alight, which burns anybody standing in it until it burns out
/obj/structure/vehicle_wreck/proc/start_burning()
	if(fire_left > 0)
		return
	fire_left = VEHICLE_WRECK_FIRE_TIME
	START_PROCESSING(SSobj, src)
	visible_message(span_danger("[src] goes up in flames!"))

/obj/structure/vehicle_wreck/proc/is_burning()
	return fire_left > 0

/obj/structure/vehicle_wreck/process(wait)
	fire_left -= wait * 0.1
	if(fire_left <= 0)
		burn_out()
		return PROCESS_KILL
	for(var/turf/burning in locs)
		new /obj/effect/temp_visual/fire/vehicle(burning)
		for(var/mob/living/victim in burning)
			vehicle_ignite_mob(victim, VEHICLE_FIRE_STACKS)

/obj/structure/vehicle_wreck/proc/burn_out()
	fire_left = 0
	STOP_PROCESSING(SSobj, src)
	visible_message(span_notice("The flames on [src] die down."))

/obj/structure/vehicle_wreck/extinguish()
	. = ..()
	if(fire_left > 0)
		burn_out()

/// The remains of a truck, which the caravan recipe is built around
/obj/structure/vehicle_wreck/truck

/// Wrecks of the car families. Scavenged scenery wrecks turn into these, and the rebuild recipes take them.
/obj/structure/vehicle_wreck/pickup
	icon_state = "car_rubish13"
	bound_width = 64

/obj/structure/vehicle_wreck/jeep
	icon_state = "car_rubish14"
	bound_width = 64

/obj/structure/vehicle_wreck/highwayman
	icon_state = "car_rubish15"
	bound_width = 64

/obj/structure/vehicle_wreck/corvega
	icon_state = "car_rubish16"
	bound_width = 64

/obj/structure/vehicle_wreck/buggy
	icon_state = "car_rubish17"
	bound_width = 64

/obj/structure/vehicle_wreck/Destroy()
	STOP_PROCESSING(SSobj, src)
	var/turf/drop_turf = get_turf(src)
	for(var/obj/item/vehicle_part/salvage in contents)
		salvage.forceMove(drop_turf)
	return ..()

/obj/structure/vehicle_wreck/ex_act(severity, target)
	return

/obj/structure/vehicle_wreck/examine(mob/user)
	. = ..()
	if(is_burning())
		. += span_danger("It is still burning, and nobody should stand in it until the fire dies down.")
	var/list/salvage = get_salvage()
	if(!length(salvage))
		return
	var/list/names = list()
	for(var/obj/item/vehicle_part/item in salvage)
		names += item.name
	. += span_notice("Salvageable with a <b>wrench</b>: [names.Join(", ")].")

/obj/structure/vehicle_wreck/proc/get_salvage()
	. = list()
	for(var/obj/item/vehicle_part/item in contents)
		. += item

/// Takes ownership of a part that has been removed from its vehicle.
/obj/structure/vehicle_wreck/proc/add_salvage(datum/vehicle_part/part)
	return part.create_item(src)

/// Moves one part out of the wreck. The wreck is cleared away once nothing is left in it.
/obj/structure/vehicle_wreck/proc/salvage_part(obj/item/vehicle_part/item)
	if(!(item in contents))
		return FALSE
	item.forceMove(drop_location())
	if(!length(get_salvage()))
		visible_message(span_notice("There is nothing left worth taking from [src]."))
		qdel(src)
	return TRUE

/obj/structure/vehicle_wreck/attackby(obj/item/I, mob/user, params)
	if(I.tool_behaviour == TOOL_WRENCH && user.a_intent != INTENT_HARM)
		salvage_with(I, user)
		return STOP_ATTACK_PROC_CHAIN
	return ..()

/obj/structure/vehicle_wreck/proc/salvage_with(obj/item/wrench, mob/user)
	var/list/options = list()
	for(var/obj/item/vehicle_part/item in get_salvage())
		options["[item.name] ([item.part.get_condition_text()])"] = item
	if(!length(options))
		to_chat(user, span_warning("There is nothing left to salvage."))
		return
	var/choice = input(user, "Which part do you want to pull out?", "Salvage") as null|anything in options
	var/obj/item/vehicle_part/chosen = options[choice]
	if(!chosen || QDELETED(src) || !(chosen in contents) || !user.Adjacent(src))
		return
	user.visible_message(span_notice("[user] starts pulling [chosen] out of [src]."), span_notice("You start pulling [chosen] out of [src]."))
	if(!wrench.use_tool(src, user, 40, volume = 50) || !(chosen in contents))
		return
	user.visible_message(span_notice("[user] pulls [chosen] out of [src]."), span_notice("You pull [chosen] out of [src]."))
	salvage_part(chosen)
	user.put_in_hands(chosen)
