/**
 * Where a driver gets what keeps a vehicle going: motor oil and antifreeze in cans from before the war, the dregs left
 * in wrecks and old drums, used oil filtered clean again, retreaded tyres and the field kit for a bodge on the road.
 */

//Fluids

/datum/reagent/used_oil
	name = "Used motor oil"
	description = "Black, gritty oil drained from an engine sump. It still lubricates, after a fashion. An oil reclaimer can strain it clean."
	reagent_state = LIQUID
	color = "#16110a"
	taste_description = "burnt grit"
	ghoulfriendly = TRUE

/datum/reagent/used_oil/on_mob_life(mob/living/carbon/M)
	M.adjustToxLoss(0.5, 0)
	..()
	. = TRUE

/datum/reagent/used_oil/reaction_turf(turf/T, reac_volume)
	if(!istype(T) || reac_volume < 5)
		return
	if(!(locate(/obj/effect/decal/cleanable/oil) in T))
		new /obj/effect/decal/cleanable/oil(T)

/datum/reagent/engine_antifreeze
	name = "Radiator antifreeze"
	description = "Bright green glycol coolant. Mixed half and half with water it keeps a radiator from boiling off. It tastes sweet, and it is poison."
	reagent_state = LIQUID
	color = "#3fd13a"
	taste_description = "sickly sweetness"
	ghoulfriendly = TRUE

/datum/reagent/engine_antifreeze/on_mob_life(mob/living/carbon/M)
	M.adjustToxLoss(1.5, 0)
	..()
	. = TRUE

//Cans

/obj/item/reagent_containers/glass/motor_oil
	name = "Red Rocket motor oil"
	desc = "A pre-war can of Red Rocket 10W-40, the oil that kept America's atomic highways moving. Settlement garages still trade them by the crate."
	icon = 'icons/obj/guns/tool_upgrades.dmi'
	icon_state = "canister"
	volume = 30
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5, 10, 30)
	list_reagents = list(/datum/reagent/oil = 30)
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = NONE
	custom_materials = list(/datum/material/iron = 500)

/obj/item/reagent_containers/glass/motor_oil/empty
	list_reagents = null

/obj/item/reagent_containers/glass/antifreeze
	name = "Poseidon antifreeze"
	desc = "A jug of Poseidon Energy radiator antifreeze. Mix it half and half with water. Keep away from children, ghouls, and anybody thirsty."
	icon = 'icons/obj/items.dmi'
	icon_state = "canister"
	volume = 30
	amount_per_transfer_from_this = 10
	possible_transfer_amounts = list(5, 10, 30)
	list_reagents = list(/datum/reagent/engine_antifreeze = 30)
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = NONE

//Tyres

/obj/item/scrap_tyre
	name = "worn-out tyre"
	desc = "A tyre carcass with the tread gone or the rubber perished. A workbench and some plastic will retread it."
	icon = 'icons/obj/structures.dmi'
	icon_state = "severedtire"
	w_class = WEIGHT_CLASS_BULKY
	force = 5
	throwforce = 5

//The field kit

/// A roadside bodge for a damaged vehicle. It patches the worst damage up to a point, but only a proper repair finishes the job.
/obj/item/vehicle_field_kit
	name = "vehicle field repair kit"
	desc = "Hose clamps, epoxy putty, baling wire and a roll of tape in a tin box. It will hold a damaged part together well enough to limp home, but no better."
	icon = 'icons/obj/tools_f13.dmi'
	icon_state = "repairkitarmor"
	w_class = WEIGHT_CLASS_NORMAL
	/// Bodges left in the box
	var/charges = 4
	var/max_charges = 4

/obj/item/vehicle_field_kit/examine(mob/user)
	. = ..()
	. += span_notice("It has enough left for [charges] bodge\s. Use it on a damaged vehicle to patch the worst of it, up to [round(VEHICLE_FIELD_KIT_CAP * 100)]%.")

/// The part, or the vehicle itself for its hull, that a field kit would go to: whatever is most badly hurt and still in one piece
/obj/vehicle/sealed/modular/proc/get_field_fix_target()
	var/best
	// A hair under the cap, so a part patched up to it is not left wanting another go for a rounding error
	var/best_ratio = VEHICLE_FIELD_KIT_CAP - 0.01
	for(var/datum/vehicle_part/part in parts)
		if(!part.is_functional() || !part.max_integrity)
			continue
		if(istype(part, /datum/vehicle_part/window) || istype(part, /datum/vehicle_part/engine/animal))
			continue
		var/datum/vehicle_part/engine/engine = part
		if(istype(engine) && engine.seized)
			continue
		var/ratio = part.get_integrity_ratio()
		if(ratio < best_ratio)
			best = part
			best_ratio = ratio
	if(max_integrity && obj_integrity / max_integrity < best_ratio)
		best = src
	return best

/// What the field kit would be patching, in words
/obj/vehicle/sealed/modular/proc/get_field_fix_name(target)
	var/datum/vehicle_part/part = target
	if(istype(part))
		return "the [part.name] ([round(part.get_integrity_ratio() * 100)]% intact)"
	return "the hull ([round(obj_integrity / max_integrity * 100)]% intact)"

/// Uses one charge of a field kit on the worst damage. Returns what the worker is told, or null if nothing came of it.
/obj/vehicle/sealed/modular/proc/apply_field_fix(obj/item/vehicle_field_kit/kit)
	if(!istype(kit) || kit.charges <= 0)
		return null
	var/target = get_field_fix_target()
	if(!target)
		return null
	var/datum/vehicle_part/part = target
	if(istype(part))
		var/amount = min(part.max_integrity * VEHICLE_FIELD_KIT_REPAIR, part.max_integrity * VEHICLE_FIELD_KIT_CAP - part.integrity)
		if(part.repair(amount) <= 0)
			return null
		part.add_wear(VEHICLE_FIELD_KIT_WEAR)
		. = "You clamp, wire and putty up the [part.name]. It will hold at [round(part.get_integrity_ratio() * 100)]%, but it wants a proper repair."
	else
		var/restored = min(max_integrity * VEHICLE_FIELD_KIT_REPAIR, max_integrity * VEHICLE_FIELD_KIT_CAP - obj_integrity)
		if(restored <= 0)
			return null
		obj_integrity += restored
		update_icon()
		. = "You wire and putty the worst holes in the hull shut. It will hold at [round(obj_integrity / max_integrity * 100)]%, but it wants welding."
	kit.charges--
	if(kit.charges <= 0)
		. += " That was the last of the kit."
		qdel(kit)

/// Uses a field kit on the vehicle, by way of its field fix job
/obj/vehicle/sealed/modular/proc/field_fix_with(obj/item/vehicle_field_kit/kit, mob/user)
	if(!get_field_fix_target())
		to_chat(user, span_notice("Nothing on [src] is bad enough for a field bodge. A kit only patches parts below [round(VEHICLE_FIELD_KIT_CAP * 100)]%."))
		return FALSE
	return perform_job(user, "field_fix", kit)

//Draining what is left in wrecks and old drums

/// The fluids left in a pre-war wreck: dregs in the tank, black oil in the sump, and old coolant if it had a radiator. Reagent path to units.
/proc/vehicle_roll_wreck_fluids(radiator = TRUE)
	var/list/stash = list()
	if(prob(60))
		stash[/datum/reagent/fuel] = rand(10, 50)
	if(prob(75))
		stash[/datum/reagent/used_oil] = rand(5, 15)
	if(radiator && prob(50))
		stash[/datum/reagent/engine_antifreeze] = rand(4, 10)
	return stash

/// The fluids left in a pile of old drums. Some are dry or rusted through, the rest hold whatever was stored in them.
/proc/vehicle_roll_drum_fluids(drums)
	var/list/stash = list()
	var/list/kinds = list(/datum/reagent/oil = 3, /datum/reagent/used_oil = 3, /datum/reagent/fuel = 2, /datum/reagent/water = 2, /datum/reagent/engine_antifreeze = 2)
	for(var/i in 1 to drums)
		if(!prob(55))
			continue
		var/kind = pickweight(kinds)
		stash[kind] = (stash[kind] || 0) + rand(20, 80)
	return stash

/// The fluids in a stash, in words
/proc/vehicle_stash_text(list/stash)
	var/list/words = list()
	for(var/path in stash)
		var/datum/reagent/kind = path
		words += "[lowertext(initial(kind.name))] ([round(stash[path])] units)"
	return english_list(words, nothing_text = "nothing")

/**
 * Draws one fluid of the worker's choosing from a stash into a container. stash is a list of reagent path to units
 * left, and what is drawn comes out of it. Returns TRUE if the container was used for it, even if nothing came out.
 */
/proc/vehicle_drain_stash(list/stash, obj/item/reagent_containers/container, mob/user, atom/source)
	if(!istype(container) || !container.is_refillable())
		return FALSE
	if(!length(stash))
		to_chat(user, span_warning("There is nothing left to drain from [source]."))
		return TRUE
	if(container.reagents.holder_full())
		to_chat(user, span_warning("[container] is full."))
		return TRUE
	var/choice = stash[1]
	if(length(stash) > 1)
		var/list/options = list()
		for(var/path in stash)
			var/datum/reagent/kind = path
			options["[initial(kind.name)] ([round(stash[path])] units)"] = path
		var/picked = tgui_input_list(user, "What do you drain from [source]?", "Drain", options)
		if(!picked || !(picked in options))
			return TRUE
		choice = options[picked]
	if(!user.Adjacent(source) || !(choice in stash))
		return TRUE
	var/datum/reagent/chosen = choice
	user.visible_message(span_notice("[user] starts draining [source] into [container]."), span_notice("You start draining [lowertext(initial(chosen.name))] from [source] into [container]."))
	if(!do_after(user, 3 SECONDS, target = source))
		return TRUE
	if(!(choice in stash) || QDELETED(container))
		return TRUE
	var/amount = vehicle_take_from_stash(stash, choice, container)
	if(amount <= 0)
		to_chat(user, span_warning("[container] is full."))
		return TRUE
	playsound(source, 'sound/effects/refill.ogg', 40, TRUE)
	to_chat(user, span_notice("You drain [round(amount)] units of [lowertext(initial(chosen.name))] into [container]."))
	return TRUE

/// Moves as much of one fluid from a stash into a container as it will hold. Returns how much went in.
/proc/vehicle_take_from_stash(list/stash, reagent, obj/item/reagent_containers/container)
	var/amount = min(stash[reagent], container.reagents.maximum_volume - container.reagents.total_volume)
	if(amount <= 0)
		return 0
	container.reagents.add_reagent(reagent, amount)
	stash[reagent] -= amount
	if(stash[reagent] < 1)
		stash -= reagent
	return amount

//The oil reclaimer

/// Strains used oil back into oil fit for an engine. It works by itself, with no power, as long as the filter holds out.
/obj/structure/vehicle_oil_reclaimer
	name = "oil reclaimer"
	desc = "A drum with a stack of cloth filters and a settling tank, rigged to strain the grit and sludge out of used motor oil so it can go back in an engine."
	icon = 'icons/obj/objects.dmi'
	icon_state = "vat"
	density = TRUE
	anchored = FALSE
	max_integrity = 150
	/// Units of used oil waiting to be strained
	var/dirty = 0
	/// Units of clean oil ready to draw off
	var/clean = 0
	/// What the drum holds, dirty and clean together
	var/capacity = 200
	/// Units of used oil the filter can strain before it clogs and wants new cloth
	var/filter_life = 200
	var/max_filter_life = 200
	/// Units strained each second
	var/strain_rate = 0.5
	/// Share of the used oil that comes out clean. The rest is sludge left in the filter.
	var/yield = 0.8
	/// When the straining was last worked out. It is worked out from the time that has passed whenever anybody looks, so it costs nothing while it sits.
	var/last_strain = 0

/obj/structure/vehicle_oil_reclaimer/Initialize(mapload)
	. = ..()
	last_strain = world.time

/// Catches the straining up to now
/obj/structure/vehicle_oil_reclaimer/proc/update_straining()
	var/seconds = (world.time - last_strain) / 10
	last_strain = world.time
	if(seconds <= 0 || dirty <= 0 || filter_life <= 0)
		return
	var/strained = min(dirty, filter_life, seconds * strain_rate)
	dirty -= strained
	filter_life -= strained
	clean += strained * yield

/obj/structure/vehicle_oil_reclaimer/examine(mob/user)
	. = ..()
	update_straining()
	. += span_notice("It holds [round(dirty)] units of used oil waiting and [round(clean)] units of clean oil ready to draw off.")
	if(filter_life <= 0)
		. += span_warning("The filter is clogged solid. Refit it with <b>cloth</b>.")
	else
		. += span_notice("The filter is good for about [round(filter_life)] more units. Fresh <b>cloth</b> renews it.")
	. += span_notice("Pour used oil in with a container, then come back with an empty one to draw the clean oil off.")

/obj/structure/vehicle_oil_reclaimer/attackby(obj/item/I, mob/living/user, params)
	if(user.a_intent == INTENT_HARM)
		return ..()
	if(istype(I, /obj/item/stack/sheet/cloth))
		refit_filter(I, user)
		return STOP_ATTACK_PROC_CHAIN
	var/obj/item/reagent_containers/container = I
	if(istype(container) && container.reagents)
		update_straining()
		var/used = container.reagents.get_reagent_amount(/datum/reagent/used_oil)
		if(used > 0)
			var/poured = min(used, capacity - dirty - clean)
			if(poured <= 0)
				to_chat(user, span_warning("[src] is full. Draw the clean oil off first."))
				return STOP_ATTACK_PROC_CHAIN
			container.reagents.remove_reagent(/datum/reagent/used_oil, poured)
			dirty += poured
			playsound(src, 'sound/effects/refill.ogg', 40, TRUE)
			to_chat(user, span_notice("You pour [round(poured)] units of used oil into [src]."))
			return STOP_ATTACK_PROC_CHAIN
		if(container.is_refillable())
			if(clean < 1)
				to_chat(user, span_warning("There is no clean oil ready yet.[dirty > 0 ? " Give it time to strain." : ""]"))
				return STOP_ATTACK_PROC_CHAIN
			var/drawn = min(clean, container.reagents.maximum_volume - container.reagents.total_volume)
			if(drawn <= 0)
				to_chat(user, span_warning("[container] is full."))
				return STOP_ATTACK_PROC_CHAIN
			container.reagents.add_reagent(/datum/reagent/oil, drawn)
			clean -= drawn
			playsound(src, 'sound/effects/refill.ogg', 40, TRUE)
			to_chat(user, span_notice("You draw [round(drawn)] units of clean oil off into [container]."))
			return STOP_ATTACK_PROC_CHAIN
	return ..()

/// Swaps the clogged filter for fresh cloth
/obj/structure/vehicle_oil_reclaimer/proc/refit_filter(obj/item/stack/sheet/cloth/cloth, mob/user)
	update_straining()
	if(filter_life >= max_filter_life)
		to_chat(user, span_notice("The filter is still clean."))
		return FALSE
	if(!do_after(user, 3 SECONDS, target = src))
		return FALSE
	if(!cloth.use(2))
		to_chat(user, span_warning("You need two lengths of cloth for a new filter."))
		return FALSE
	update_straining()
	filter_life = max_filter_life
	to_chat(user, span_notice("You pull out the black, sodden filter and stack fresh cloth in its place."))
	return TRUE

/obj/structure/vehicle_oil_reclaimer/wrench_act(mob/living/user, obj/item/I)
	. = TRUE
	default_unfasten_wrench(user, I)

/obj/structure/vehicle_oil_reclaimer/deconstruct(disassembled = TRUE)
	if(!(flags_1 & NODECONSTRUCT_1))
		var/turf/here = get_turf(src)
		new /obj/item/stack/sheet/metal(here, 4)
		if(dirty + clean >= 5)
			new /obj/effect/decal/cleanable/oil(here)
	qdel(src)

//Drums

/obj/structure/reagent_dispensers/barrel/motor_oil
	name = "Red Rocket oil drum"
	desc = "A drum of Red Rocket motor oil, still sealed when somebody found it. Settlements guard these jealously."
	tank_volume = 300
	reagent_id = /datum/reagent/oil
	color = "#c8584a"

/obj/structure/reagent_dispensers/barrel/antifreeze
	name = "Poseidon coolant drum"
	desc = "A drum of Poseidon Energy radiator antifreeze. Mix it half and half with water before it goes in a radiator."
	tank_volume = 300
	reagent_id = /datum/reagent/engine_antifreeze
	color = "#6fcf6a"

//Where to find things

/// Where a worker short of a tool or spare for a vehicle job might find it, or null if there is nothing to say
/proc/vehicle_supply_hint(list/job)
	var/list/hints = list()
	switch(job["tool"])
		if("oil")
			hints += "Red Rocket oil turns up in salvage and at tool vendors. Wrecks and old drums hold used oil, and an oil reclaimer strains it clean."
		if("coolant")
			hints += "Any water will do. Poseidon antifreeze comes from tool vendors, salvage and the radiators of wrecks."
		if("field_kit")
			hints += "Field repair kits come from tool vendors, or can be put together at a workbench."
	for(var/list/material in job["materials"])
		var/path = material[1]
		if(ispath(path, /obj/item/mecha_parts/part/car_tire))
			hints += "Lever tyres off wrecks with a crowbar, sort through tyre piles, or retread a worn-out tyre at a workbench."
		else if(ispath(path, /obj/item/stack/cable_coil) || ispath(path, /obj/item/stack/crafting/electronicparts))
			hints += "Strip the wiring out of wrecks and old machines with wirecutters."
		else if(ispath(path, /obj/item/stack/crafting))
			hints += "Cut wrecks apart with a welder for salvage, and break it down for parts."
	if(!length(hints))
		return null
	return jointext(uniqueList(hints), " ")
