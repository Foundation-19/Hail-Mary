/**
 * Maintenance: the oil and coolant an engine runs on, the bonnet, multitool diagnostics, and the work orders
 * the console's Service tab lists. Every job names the tool it takes and the spares it uses up, so a vehicle
 * is kept running with the right tool for each job rather than one tool for everything.
 */

/obj/vehicle/sealed/modular
	/// Whether the bonnet is up. Engine bay work needs it open, and nobody drives off with it up.
	var/bonnet_open = FALSE
	/// Until when a multitool scan keeps the console reading exact figures and fault codes
	var/diagnostic_until = 0
	/// Mobs partway through a job on this vehicle, so nobody starts two at once
	var/list/mechanics_working

//Engine fluids

/// Works the oil and coolant for a stretch of running. Returns TRUE once the engine has run dry long enough to seize.
/datum/vehicle_part/engine/proc/run_fluids(seconds)
	if(!uses_fluids || !is_functional() || seconds <= 0)
		return FALSE
	var/damage = 1 - get_integrity_ratio()
	oil_quality = max(0, oil_quality - VEHICLE_OIL_AGE_PER_SECOND * seconds * (1 + heat))
	oil_level = max(0, oil_level - seconds * (VEHICLE_OIL_BURN_PER_SECOND * (0.5 + get_wear_ratio()) + VEHICLE_OIL_LEAK_PER_SECOND * damage))
	var/coolant_loss = VEHICLE_COOLANT_LEAK_PER_SECOND * damage
	if(heat >= VEHICLE_HEAT_WARN)
		coolant_loss += VEHICLE_COOLANT_BOIL_PER_SECOND * (1 - VEHICLE_ANTIFREEZE_BOIL_CUT * get_antifreeze_protection())
	coolant = max(0, coolant - coolant_loss * seconds)
	if(oil_level <= VEHICLE_OIL_SEIZE)
		dry_running += seconds
	else
		dry_running = 0
	return dry_running >= VEHICLE_DRY_SEIZE_TIME

/// How many times faster the engine wears for the state of its oil. Old oil wears it a little faster, too little oil a lot faster.
/datum/vehicle_part/engine/proc/get_oil_wear_mult()
	if(!uses_fluids)
		return 1
	. = 1 + (1 - oil_quality) * VEHICLE_OLD_OIL_WEAR
	if(oil_level < VEHICLE_OIL_LOW)
		. += VEHICLE_DRY_OIL_WEAR * (1 - oil_level / VEHICLE_OIL_LOW)

/**
 * Pours oil into the sump, mixing with what is there. quality is how much life the new oil has, 1 for fresh
 * and less for oil that has been drained from an engine before. Fresh oil takes some wear off, tired oil hardly any.
 * Returns how many units went in.
 */
/datum/vehicle_part/engine/proc/add_oil(units, quality = 1)
	if(!uses_fluids || units <= 0 || oil_capacity <= 0)
		return 0
	var/held = oil_level * oil_capacity
	var/added = min(units, oil_capacity - held)
	if(added <= 0)
		return 0
	oil_quality = (oil_quality * held + quality * added) / (held + added)
	oil_level = min(1, (held + added) / oil_capacity)
	dry_running = 0
	service(VEHICLE_OIL_CHANGE_SERVICE * added / oil_capacity * quality)
	return added

/// Fills the radiator. antifreeze is the share of what goes in that is antifreeze rather than water. Returns how many units went in.
/datum/vehicle_part/engine/proc/add_coolant(units, antifreeze = 0)
	if(!uses_fluids || units <= 0 || coolant_capacity <= 0)
		return 0
	var/held = coolant * coolant_capacity
	var/added = min(units, coolant_capacity - held)
	if(added <= 0)
		return 0
	antifreeze_mix = clamp((antifreeze_mix * held + antifreeze * added) / (held + added), 0, 1)
	coolant = min(1, (held + added) / coolant_capacity)
	return added

/// How well the antifreeze in the radiator holds off boiling, 0 for plain water and 1 at half and half or richer
/datum/vehicle_part/engine/proc/get_antifreeze_protection()
	return clamp(antifreeze_mix / VEHICLE_ANTIFREEZE_IDEAL, 0, 1)

/// Locks the engine up for good. Only a rebuild frees it. Returns FALSE if it had already seized.
/datum/vehicle_part/engine/proc/seize()
	if(seized)
		return FALSE
	seized = TRUE
	dry_running = 0
	wear = VEHICLE_WEAR_MAX
	take_damage(integrity)
	return TRUE

/datum/vehicle_part/engine/on_repair()
	seized = FALSE
	dry_running = 0
	return ..()

/datum/vehicle_part/engine/get_condition_text()
	if(seized)
		return "[name]: seized"
	return ..()

/// Locks an engine up, tells everyone aboard, and stops the vehicle if nothing else can drive it
/obj/vehicle/sealed/modular/proc/seize_engine(datum/vehicle_part/engine/engine, message)
	if(!engine.seize())
		return
	playsound(src, 'sound/effects/bang.ogg', 60, TRUE)
	emit_at(/obj/effect/temp_visual/small_smoke, get_part_point(engine))
	tell_occupants(span_userdanger(message))
	if(engine_on && !length(get_functional_engines()))
		stop_engine()

//The bonnet

/// Whether the vehicle has an engine bay to open. Carts pulled by animals don't.
/obj/vehicle/sealed/modular/proc/has_bonnet()
	for(var/datum/vehicle_part/engine/engine in parts)
		if(!istype(engine, /datum/vehicle_part/engine/animal))
			return TRUE
	return FALSE

/// Opens or shuts the bonnet. Returns TRUE if it moved.
/obj/vehicle/sealed/modular/proc/toggle_bonnet(mob/user)
	if(!has_bonnet())
		return FALSE
	if(is_occupant(user))
		to_chat(user, span_warning("You can't reach the bonnet from in here."))
		return FALSE
	if(!user.Adjacent(src))
		return FALSE
	if(!bonnet_open && get_speed_mph() >= 1)
		to_chat(user, span_warning("Not while [src] is moving."))
		return FALSE
	bonnet_open = !bonnet_open
	if(bonnet_open)
		playsound(src, 'sound/machines/click.ogg', 50, TRUE)
		user.visible_message(span_notice("[user] pops the bonnet of [src] and props it up."), span_notice("You pop the bonnet and prop it up."))
	else
		playsound(src, 'sound/effects/bang.ogg', 25, TRUE)
		user.visible_message(span_notice("[user] slams the bonnet of [src] shut."), span_notice("You slam the bonnet shut."))
	SStgui.update_uis(src)
	return TRUE

//Diagnostics

/// Whether a recent multitool scan lets the console read exact figures
/obj/vehicle/sealed/modular/proc/has_diagnostics()
	return world.time < diagnostic_until

/// Whether the oil and coolant can be read at all: on the dipstick with the bonnet up, or through a scan
/obj/vehicle/sealed/modular/proc/can_check_fluids()
	return bonnet_open || has_diagnostics()

/// What a fluid level reads: an exact figure off a scan, or what the dipstick shows
/obj/vehicle/sealed/modular/proc/describe_fluid(level)
	if(has_diagnostics())
		return "[round(level * 100)]%"
	return vehicle_dipstick_text(level)

/proc/vehicle_dipstick_text(level)
	if(level >= 0.9)
		return "full"
	if(level >= VEHICLE_FLUID_LOW)
		return "fine"
	if(level >= 0.2)
		return "low"
	if(level > VEHICLE_OIL_SEIZE)
		return "very low"
	return "dry"

/// How worn a part looks or sounds without a scan to put a figure on it
/proc/vehicle_wear_band(ratio)
	if(ratio < 0.15)
		return "fresh"
	if(ratio < 0.5)
		return "run in"
	if(ratio < 0.8)
		return "tired"
	return "worn out"

/// Fault code = what it means, for everything a scan would turn up. Each code is only listed once.
/obj/vehicle/sealed/modular/proc/get_fault_codes()
	var/list/codes = list()
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.seized)
			codes["P1000"] ||= "[engine.name] seized"
			continue
		if(!engine.is_functional())
			continue
		if(engine.uses_fluids)
			if(engine.oil_level < VEHICLE_OIL_LOW)
				codes["P0520"] ||= "oil level low"
			if(engine.oil_quality < VEHICLE_OIL_CHANGE_DUE)
				codes["P0521"] ||= "oil change due"
			if(engine.coolant < VEHICLE_FLUID_LOW)
				codes["P0128"] ||= "coolant low"
		if(engine.get_heat_tier() >= 1)
			codes["P0217"] ||= "engine overheating"
		if(engine.wears_down && engine.get_wear_ratio() >= 0.5)
			codes["P0300"] ||= "misfire, [engine.name] [round(engine.get_wear_ratio() * 100)]% worn"
	if(uses_electrics)
		var/capacity = get_battery_capacity()
		if(!capacity || get_battery_charge() / capacity < 0.2)
			codes["P0562"] ||= "battery voltage low"
	if(brake_heat >= VEHICLE_BRAKE_FADE_START)
		codes["C0040"] ||= "brakes overheating"
	if(suspension_wear >= VEHICLE_SUSPENSION_NOTICE)
		codes["C0710"] ||= "suspension worn"
	if(count_flat_tyres())
		codes["C0750"] ||= "tyre pressure low"
	return codes

//Work orders

/**
 * One job that wants doing. id is stable for as long as the job is wanted, so the console can ask for it by name.
 * materials is a list of list(path, amount, name) taken from the worker's hands or the floor at their feet.
 * urgency picks which job a tool goes to when it is simply used on the vehicle, and only auto jobs are picked that way.
 * bonnet jobs need the bonnet up, and engine_off jobs need the engine stopped.
 */
/proc/vehicle_job(kind, datum/vehicle_part/part, title, detail, tool, time, list/materials, urgency = 0.5, auto = TRUE, bonnet = FALSE, engine_off = FALSE)
	return list(
		"id" = part ? "[kind]:[REF(part)]" : kind,
		"kind" = kind,
		"part" = part,
		"title" = title,
		"detail" = detail,
		"tool" = tool,
		"time" = time,
		"materials" = materials,
		"urgency" = urgency,
		"auto" = auto,
		"bonnet" = bonnet,
		"engine_off" = engine_off,
	)

/// What a job tool is called in a sentence
/proc/vehicle_tool_name(tool)
	switch(tool)
		if(TOOL_WELDER)
			return "a welding tool"
		if(TOOL_WRENCH)
			return "a wrench"
		if(TOOL_SCREWDRIVER)
			return "a screwdriver"
		if(TOOL_WIRECUTTER)
			return "wirecutters"
		if(TOOL_CROWBAR)
			return "a crowbar"
		if(TOOL_MULTITOOL)
			return "a multitool"
		if("oil")
			return "a container of motor oil"
		if("coolant")
			return "a container of water or antifreeze"
		if("field_kit")
			return "a field repair kit"
	return "your hands"

/// What a job tool is called on a console label
/proc/vehicle_tool_label(tool)
	switch(tool)
		if(TOOL_WELDER)
			return "Welder"
		if(TOOL_WRENCH)
			return "Wrench"
		if(TOOL_SCREWDRIVER)
			return "Screwdriver"
		if(TOOL_WIRECUTTER)
			return "Wirecutters"
		if(TOOL_CROWBAR)
			return "Crowbar"
		if(TOOL_MULTITOOL)
			return "Multitool"
		if("oil")
			return "Oil"
		if("coolant")
			return "Coolant"
		if("field_kit")
			return "Field kit"
	return "Hands"

/// Whether an item does the job of that tool
/proc/vehicle_item_fits_tool(obj/item/I, tool)
	if(!I || !tool)
		return FALSE
	switch(tool)
		if("oil")
			return istype(I, /obj/item/reagent_containers) && (I.reagents?.get_reagent_amount(/datum/reagent/oil) > 0 || I.reagents?.get_reagent_amount(/datum/reagent/used_oil) > 0)
		if("coolant")
			return istype(I, /obj/item/reagent_containers) && (I.reagents?.get_reagent_amount(/datum/reagent/water) > 0 || I.reagents?.get_reagent_amount(/datum/reagent/engine_antifreeze) > 0)
		if("field_kit")
			var/obj/item/vehicle_field_kit/kit = I
			return istype(kit) && kit.charges > 0
	return I.tool_behaviour == tool

/// The item in a mob's hands that does the job of that tool, the active hand first
/proc/vehicle_find_tool(mob/user, tool)
	if(!tool)
		return null
	var/obj/item/active = user.get_active_held_item()
	if(vehicle_item_fits_tool(active, tool))
		return active
	for(var/obj/item/held in user.held_items)
		if(vehicle_item_fits_tool(held, tool))
			return held
	return null

/// Where a worker can lay their hands on spares: their own hands, and the floor at their feet
/proc/vehicle_material_sources(mob/user)
	. = list()
	for(var/obj/item/held in user.held_items)
		. += held
	var/turf/feet = get_turf(user)
	if(feet)
		for(var/obj/item/lying in feet)
			. += lying

/proc/vehicle_count_material(mob/user, path)
	. = 0
	for(var/obj/item/source in vehicle_material_sources(user))
		if(!istype(source, path))
			continue
		var/obj/item/stack/stack = source
		. += istype(stack) ? stack.get_amount() : 1

/// Uses up that many of a spare. Returns FALSE if there were not enough, in which case nothing is taken.
/proc/vehicle_use_material(mob/user, path, amount)
	if(vehicle_count_material(user, path) < amount)
		return FALSE
	for(var/obj/item/source in vehicle_material_sources(user))
		if(amount <= 0)
			break
		if(!istype(source, path))
			continue
		var/obj/item/stack/stack = source
		if(istype(stack))
			var/take = min(amount, stack.get_amount())
			if(stack.use(take))
				amount -= take
		else
			amount--
			qdel(source)
	return amount <= 0

/// Why the worker can't supply a job's spares, or null when they can
/proc/vehicle_material_blocker(mob/user, list/materials)
	for(var/list/material in materials)
		var/have = vehicle_count_material(user, material[1])
		if(have < material[2])
			return "Need [material[2]] [material[3]] in hand or at your feet (have [have])."
	return null

/// Takes every spare a job uses. Returns FALSE, having taken nothing, if any is short.
/proc/vehicle_take_materials(mob/user, list/materials)
	if(vehicle_material_blocker(user, materials))
		return FALSE
	for(var/list/material in materials)
		vehicle_use_material(user, material[1], material[2])
	return TRUE

/// The spares a job wants, in words
/proc/vehicle_materials_text(list/materials)
	var/list/words = list()
	for(var/list/material in materials)
		words += "[material[2]] [material[3]]"
	return english_list(words, nothing_text = "")

//Part jobs

/// How the part is mended
/datum/vehicle_part/proc/get_repair_method()
	return VREPAIR_WELD

/// The heading the part's jobs are listed under
/datum/vehicle_part/proc/get_service_area()
	switch(slot)
		if(VPART_SLOT_ENGINE, VPART_SLOT_BATTERY, VPART_SLOT_FUEL_TANK, VPART_SLOT_ENGINE_GUARD, VPART_SLOT_TANK_GUARD)
			return "Engine bay"
		if(VPART_SLOT_WHEEL, VPART_SLOT_WHEEL_GUARD)
			return "Wheels"
		if(VPART_SLOT_SEAT, VPART_SLOT_WINDOW)
			return "Cabin"
		if(VPART_SLOT_HARDPOINT)
			return "Weapons"
		if(VPART_SLOT_TOOL)
			return "Fittings"
	return "Body"

/// Every job this part wants. They are the same whether it is on a vehicle or lying loose on the bench.
/datum/vehicle_part/proc/get_service_jobs()
	. = list()
	if(get_repair_method() == VREPAIR_WELD && integrity < max_integrity)
		. += list(vehicle_job("weld", src, "Weld the [name]", "[round(get_integrity_ratio() * 100)]% intact", TOOL_WELDER, 30, null, 1 - get_integrity_ratio()))

/// Why this part can't have that job done right now, or null
/datum/vehicle_part/proc/get_job_blocker(kind)
	return null

/// Does a job on this part, once the tool and spares have been dealt with. Returns what the worker is told, or null if nothing came of it.
/datum/vehicle_part/proc/apply_service_job(kind, mob/user, obj/item/held)
	switch(kind)
		if("weld")
			if(!repair(VEHICLE_REPAIR_AMOUNT))
				return null
			return "You weld the [name]. It is [round(get_integrity_ratio() * 100)]% intact."
	return null

/datum/vehicle_part/engine/get_repair_method()
	return VREPAIR_MECHANICAL

/datum/vehicle_part/engine/get_service_jobs()
	. = ..()
	. += get_engine_jobs()

/// The jobs only this kind of engine has
/datum/vehicle_part/engine/proc/get_engine_jobs()
	. = list()
	if(seized || !is_functional())
		var/rebuild_text = seized ? "Seized solid. Strip it, fit new bearings and rings, and fill it with oil after." : "Wrecked. Strip it down and rebuild it."
		. += list(vehicle_job("rebuild", src, "Rebuild the [name]", rebuild_text, TOOL_WRENCH, 150,
			list(list(/obj/item/stack/crafting/goodparts, 3, "good parts"), list(/obj/item/stack/crafting/metalparts, 4, "metal parts")), 2, TRUE, TRUE, TRUE))
		return
	if(integrity < max_integrity)
		. += list(vehicle_job("repair", src, "Repair the [name]", "[round(get_integrity_ratio() * 100)]% intact",
			TOOL_WRENCH, 50, list(list(/obj/item/stack/crafting/metalparts, 2, "metal parts")), 1 - get_integrity_ratio(), TRUE, TRUE, TRUE))
	if(!uses_fluids)
		return
	// On a vehicle the fluids can only be seen with the bonnet up or through a scan. A loose engine shows them plainly.
	var/visible = !vehicle || vehicle.can_check_fluids()
	if(oil_level > 0 && (visible || oil_quality < VEHICLE_OIL_CHANGE_DUE))
		var/due = oil_quality < VEHICLE_OIL_CHANGE_DUE
		var/catch_text = "Hold a container or stand one at your feet to catch it, or it goes on the ground."
		. += list(vehicle_job("oil_drain", src, "Drain the [name]'s oil", due ? "The oil is black and thin. Drain it, then fill it with fresh oil. [catch_text]" : "Drain the sump. [catch_text]",
			TOOL_WRENCH, 30, null, due ? 0.6 + (VEHICLE_OIL_CHANGE_DUE - oil_quality) : 0.05, due, FALSE, TRUE))
	if(oil_level < 0.99 && (visible || oil_level < VEHICLE_OIL_LOW))
		. += list(vehicle_job("oil_fill", src, "Fill the [name] with oil", "Oil is [describe_fluid_here(oil_level)]. It takes [round((1 - oil_level) * oil_capacity)] units. Used oil works, but wears out fast.",
			"oil", 20, null, oil_level < VEHICLE_OIL_LOW ? 1.2 - oil_level : 0.2, TRUE, TRUE, TRUE))
	if(coolant < 0.99 && (visible || coolant < VEHICLE_FLUID_LOW))
		var/mix_text = visible ? " The radiator is [round(antifreeze_mix * 100)]% antifreeze. Half and half boils off far slower." : ""
		. += list(vehicle_job("coolant_fill", src, "Top up the [name]'s radiator", "Coolant is [describe_fluid_here(coolant)]. It takes [round((1 - coolant) * coolant_capacity)] units of water or antifreeze.[mix_text]",
			"coolant", 20, null, coolant < VEHICLE_FLUID_LOW ? 1 - coolant : 0.15, TRUE, TRUE))

/// A fluid level read the way whoever is looking can read it
/datum/vehicle_part/engine/proc/describe_fluid_here(level)
	return vehicle ? vehicle.describe_fluid(level) : "[round(level * 100)]%"

/datum/vehicle_part/engine/get_job_blocker(kind)
	if(kind == "coolant_fill" && get_heat_tier() >= 1)
		return "The radiator is too hot to open. Let it cool first."
	return ..()

/datum/vehicle_part/engine/apply_service_job(kind, mob/user, obj/item/held)
	switch(kind)
		if("repair")
			if(!repair(VEHICLE_MECH_REPAIR))
				return null
			return "You strip and refit the worst of the [name]. It is [round(get_integrity_ratio() * 100)]% intact."
		if("rebuild")
			repair(max_integrity)
			seized = FALSE
			dry_running = 0
			wear = 0
			wear_notice = 0
			heat = 0
			overheated = FALSE
			if(uses_fluids)
				oil_level = 0
				oil_quality = 1
			vehicle?.recalculate_stats()
			return uses_fluids ? "You rebuild the [name] with new bearings and rings. The sump is empty: fill it with oil before you start it." : "You rebuild the [name]."
		if("oil_drain")
			return drain_oil(user)
		if("oil_fill")
			return pour_oil(held)
		if("coolant_fill")
			return pour_coolant(held)
	return ..()

/**
 * Pulls the sump plug. The oil runs into a container the worker holds or has at their feet, as used oil unless
 * it was still clean, and whatever does not fit goes on the ground. Returns what the worker is told.
 */
/datum/vehicle_part/engine/proc/drain_oil(mob/user)
	var/units = oil_level * oil_capacity
	var/reagent = oil_quality >= VEHICLE_FRESH_DRAIN_QUALITY ? /datum/reagent/oil : /datum/reagent/used_oil
	oil_level = 0
	var/caught = 0
	var/obj/item/reagent_containers/pan = user ? vehicle_find_drain_pan(user) : null
	if(pan && units > 0)
		caught = min(units, pan.reagents.maximum_volume - pan.reagents.total_volume)
		pan.reagents.add_reagent(reagent, caught)
	var/fluid = reagent == /datum/reagent/oil ? "oil" : "used oil"
	if(caught > 0 && caught >= units - 0.5)
		return "You pull the sump plug and catch [round(caught)] units of [fluid] in [pan]. Fill it with fresh oil before you start it."
	var/turf/spill = get_turf(vehicle || user)
	if(spill && !(locate(/obj/effect/decal/cleanable/oil) in spill))
		new /obj/effect/decal/cleanable/oil(spill)
	if(caught > 0)
		return "You pull the sump plug. [pan] catches [round(caught)] units of [fluid] and the rest runs over the ground. Fill it with fresh oil before you start it."
	return "You pull the sump plug and let the old oil run out over the ground. Fill it with fresh oil before you start it."

/// Pours oil from a container into the sump: fresh oil first, then any used oil. Returns the message, or null if none went in.
/datum/vehicle_part/engine/proc/pour_oil(obj/item/reagent_containers/container)
	if(!istype(container))
		return null
	var/fresh = add_oil(container.reagents.get_reagent_amount(/datum/reagent/oil))
	if(fresh > 0)
		container.reagents.remove_reagent(/datum/reagent/oil, fresh)
	var/used = add_oil(container.reagents.get_reagent_amount(/datum/reagent/used_oil), VEHICLE_USED_OIL_QUALITY)
	if(used > 0)
		container.reagents.remove_reagent(/datum/reagent/used_oil, used)
	if(fresh + used <= 0)
		return null
	. = "You pour [round(fresh + used)] units of oil into the [name]. The sump is [round(oil_level * 100)]% full."
	if(used > 0)
		. += " [round(used)] units of it were used oil, so it will want changing sooner."

/// Pours water and antifreeze from a container into the radiator, in the mix they are in. Returns the message, or null if none went in.
/datum/vehicle_part/engine/proc/pour_coolant(obj/item/reagent_containers/container)
	if(!istype(container))
		return null
	var/water = container.reagents.get_reagent_amount(/datum/reagent/water)
	var/antifreeze = container.reagents.get_reagent_amount(/datum/reagent/engine_antifreeze)
	var/total = water + antifreeze
	if(total <= 0)
		return null
	var/added = add_coolant(total, antifreeze / total)
	if(added <= 0)
		return null
	if(water > 0)
		container.reagents.remove_reagent(/datum/reagent/water, added * water / total)
	if(antifreeze > 0)
		container.reagents.remove_reagent(/datum/reagent/engine_antifreeze, added * antifreeze / total)
	return "You pour [round(added)] units of coolant into the radiator. It is [round(coolant * 100)]% full and [round(antifreeze_mix * 100)]% antifreeze."

/// A container the worker can drain oil into: one in their hands with room, else one at their feet. Only empty ones or ones already holding oil will do, so a drink or a can of fresh coolant is not spoiled.
/proc/vehicle_find_drain_pan(mob/user)
	for(var/obj/item/reagent_containers/held in user.held_items)
		if(vehicle_is_drain_pan(held))
			return held
	var/turf/feet = get_turf(user)
	if(!feet)
		return null
	for(var/obj/item/reagent_containers/lying in feet)
		if(vehicle_is_drain_pan(lying))
			return lying
	return null

/proc/vehicle_is_drain_pan(obj/item/reagent_containers/container)
	if(!container.is_refillable() || !container.reagents || container.reagents.holder_full())
		return FALSE
	for(var/datum/reagent/inside as anything in container.reagents.reagent_list)
		if(!istype(inside, /datum/reagent/oil) && !istype(inside, /datum/reagent/used_oil))
			return FALSE
	return TRUE

/datum/vehicle_part/engine/electric/get_repair_method()
	return VREPAIR_ELECTRICAL

/datum/vehicle_part/engine/electric/get_engine_jobs()
	. = list()
	if(!is_functional())
		. += list(vehicle_job("rewind", src, "Rewind the [name]", "Burnt out. It needs new windings.", TOOL_WIRECUTTER, 100,
			list(list(/obj/item/stack/crafting/electronicparts, 3, "electronic parts"), list(/obj/item/stack/cable_coil, 10, "cable")), 2, TRUE, TRUE, TRUE))
	else if(integrity < max_integrity)
		. += list(vehicle_job("rewire", src, "Rewire the [name]", "[round(get_integrity_ratio() * 100)]% intact", TOOL_WIRECUTTER, 40,
			list(list(/obj/item/stack/cable_coil, 5, "cable"), list(/obj/item/stack/crafting/electronicparts, 1, "electronic parts")), 1 - get_integrity_ratio(), TRUE, TRUE, TRUE))

/datum/vehicle_part/engine/electric/apply_service_job(kind, mob/user, obj/item/held)
	switch(kind)
		if("rewire")
			if(!repair(VEHICLE_MECH_REPAIR))
				return null
			return "You strip out the scorched wiring and lay in new cable. The [name] is [round(get_integrity_ratio() * 100)]% intact."
		if("rewind")
			repair(max_integrity)
			wear = 0
			wear_notice = 0
			vehicle?.recalculate_stats()
			return "You rewind the [name]. It hums like new."
	return ..()

/datum/vehicle_part/engine/animal/get_repair_method()
	return VREPAIR_TEND

/datum/vehicle_part/engine/animal/get_service_area()
	return "Animals"

/datum/vehicle_part/engine/animal/get_engine_jobs()
	. = list()
	if(integrity < max_integrity)
		. += list(vehicle_job("tend", src, "Tend the [name]", "[round(get_integrity_ratio() * 100)]% healthy", null, 30,
			list(list(/obj/item/stack/medical, 1, "dressing")), 1 - get_integrity_ratio()))

/datum/vehicle_part/engine/animal/apply_service_job(kind, mob/user, obj/item/held)
	if(kind == "tend")
		if(!repair(VEHICLE_MECH_REPAIR))
			return null
		return "You dress the [name]'s wounds. They are [round(get_integrity_ratio() * 100)]% healthy."
	return ..()

/datum/vehicle_part/wheel/get_repair_method()
	return VREPAIR_MECHANICAL

/datum/vehicle_part/wheel/get_service_jobs()
	. = ..()
	if(is_functional() && integrity < max_integrity)
		. += list(vehicle_job("repair", src, "True up the [name]", "Bent rim, [round(get_integrity_ratio() * 100)]% intact", TOOL_WRENCH, 40,
			list(list(/obj/item/stack/crafting/metalparts, 1, "metal parts")), (1 - get_integrity_ratio()) * 0.8))
	if(!is_functional() || is_flat() || get_wear_ratio() >= VEHICLE_WEAR_WARN_LOW)
		var/why = !is_functional() ? "Wrecked." : (is_flat() ? "Flat." : "Tread [round(get_wear_ratio() * 100)]% worn.")
		. += list(vehicle_job("tyre_replace", src, "Fit a new tyre to the [name]", "[why] Lever the old tyre off and seat a new one.", TOOL_CROWBAR, 60,
			list(list(/obj/item/mecha_parts/part/car_tire, 1, "tire")), !is_functional() ? 1.5 : (is_flat() ? 1 : get_wear_ratio()), TRUE, FALSE, TRUE))
	if(is_functional() && (leak > 0 || pressure < VEHICLE_PATCHED_PRESSURE))
		. += list(vehicle_job("tyre_patch", src, "Tape the [name]'s puncture", "A quick patch that holds for a while.", null, 30,
			list(list(/obj/item/stack/sticky_tape, 1, "sticky tape")), 0.8, FALSE))

/datum/vehicle_part/wheel/apply_service_job(kind, mob/user, obj/item/held)
	switch(kind)
		if("repair")
			if(!repair(VEHICLE_MECH_REPAIR))
				return null
			return "You true up the [name]'s rim. It is [round(get_integrity_ratio() * 100)]% intact."
		if("tyre_replace")
			repair(max_integrity)
			wear = 0
			wear_notice = 0
			pressure = 1
			leak = 0
			patch_life = 0
			soft_warned = FALSE
			var/turf/drop = get_turf(user || vehicle)
			if(drop)
				new /obj/item/scrap_tyre(drop)
			return "You lever the old tyre off the [name] and seat a new one, pumped up hard. The old carcass is only good for retreading."
		if("tyre_patch")
			if(!patch())
				return null
			return "You tape up the [name]'s puncture. It holds air again, for now."
	return ..()

/datum/vehicle_part/battery/get_repair_method()
	return VREPAIR_ELECTRICAL

/datum/vehicle_part/battery/get_service_jobs()
	. = ..()
	if(!is_functional())
		. += list(vehicle_job("replace", src, "Replace the [name]", "Dead and cracked. Unbolt it and fit a new one.", null, 0, null, 1, FALSE))
		return
	if(vehicle && !vehicle.engine_on && !vehicle.has_ignition_power())
		. += list(vehicle_job("recharge", src, "Recharge the [name]", "Flat, at [round(charge)]/[max_charge]. Too little to turn the engine over.", null, 0, null, 0.9, FALSE))
	if(integrity < max_integrity)
		. += list(vehicle_job("rewire", src, "Rewire the [name]", "Corroded terminals, [round(get_integrity_ratio() * 100)]% intact", TOOL_WIRECUTTER, 40,
			list(list(/obj/item/stack/cable_coil, 5, "cable"), list(/obj/item/stack/crafting/electronicparts, 1, "electronic parts")), 1 - get_integrity_ratio(), TRUE, TRUE))

/datum/vehicle_part/battery/get_job_blocker(kind)
	if(kind == "replace")
		return "It is beyond repair. Unbolt it and bolt on a new one."
	if(kind == "recharge")
		return "[vehicle ? vehicle.get_flat_battery_advice() : "Hook a power cell up to it"]."
	return ..()

/datum/vehicle_part/battery/apply_service_job(kind, mob/user, obj/item/held)
	if(kind == "rewire")
		if(!repair(VEHICLE_MECH_REPAIR))
			return null
		return "You clean the terminals and replace the cracked leads. The [name] is [round(get_integrity_ratio() * 100)]% intact."
	return ..()

/datum/vehicle_part/window/get_repair_method()
	return VREPAIR_GLASS

/datum/vehicle_part/window/get_service_jobs()
	. = ..()
	if(integrity < max_integrity)
		. += list(vehicle_job("glaze", src, "Reglaze the [name]", !is_functional() ? "Smashed." : "Cracked, [round(get_integrity_ratio() * 100)]% intact", TOOL_SCREWDRIVER, 40,
			list(list(pane_type, 2, pane_name)), 1 - get_integrity_ratio()))

/datum/vehicle_part/window/apply_service_job(kind, mob/user, obj/item/held)
	if(kind == "glaze")
		repair(max_integrity)
		return "You fit new glass to the [name] and screw the trim back down."
	return ..()

//Vehicle jobs

/// Every job the vehicle wants, the part jobs headed by where on the vehicle they are
/obj/vehicle/sealed/modular/proc/get_service_jobs()
	var/list/jobs = list()
	for(var/datum/vehicle_part/part in parts)
		var/area = part.get_service_area()
		for(var/list/job in part.get_service_jobs())
			job["area"] = area
			jobs += list(job)
	var/list/extra = list()
	if(obj_integrity < max_integrity)
		extra += list(vehicle_job("hull", null, "Weld the hull", "[round(obj_integrity / max_integrity * 100)]% intact", TOOL_WELDER, 30, null, (1 - obj_integrity / max_integrity) * 0.5))
	if(suspension_wear > 0.05)
		extra += list(vehicle_job("suspension", null, "Rebuild the suspension", "New bushings and dampers. It is [round(suspension_wear * 100)]% worn.", TOOL_WRENCH, 60,
			list(list(/obj/item/stack/crafting/metalparts, 2, "metal parts")), suspension_wear))
	var/spread = get_tyre_wear_spread()
	if(spread >= VEHICLE_ROTATE_SPREAD)
		extra += list(vehicle_job("tyre_rotate", null, "Rotate the tyres", "Swap them round so they wear evenly. They are [round(spread)]% apart.", TOOL_WRENCH, 80, null, 0.3, FALSE, FALSE, TRUE))
	if(has_jammed_guns())
		var/list/unjam = vehicle_job("unjam", null, "Clear the jammed guns", "Strip the breech and clear the round.", TOOL_SCREWDRIVER, 30, null, 1)
		unjam["area"] = "Weapons"
		jobs += list(unjam)
	for(var/list/job in extra)
		job["area"] = job["kind"] == "tyre_rotate" ? "Wheels" : "Body"
		jobs += list(job)
	var/bodge_target = get_field_fix_target()
	if(bodge_target)
		var/list/bodge = vehicle_job("field_fix", null, "Field-fix the worst damage", "A kit bodge on [get_field_fix_name(bodge_target)]. It holds a part together up to [round(VEHICLE_FIELD_KIT_CAP * 100)]% and no further. Proper repairs still want doing.",
			"field_kit", 40, null, 0.1, FALSE)
		bodge["area"] = "Body"
		jobs += list(bodge)
	if(has_bonnet() || uses_electrics)
		var/list/scan = vehicle_job("diagnose", null, "Run diagnostics", has_diagnostics() ? "Scanned. The console reads exact figures for a while." : "Plug in a multitool to read fault codes and exact figures.", TOOL_MULTITOOL, 30, null, 0)
		scan["area"] = "Electrics"
		jobs += list(scan)
	return jobs

/// Difference in wear between the most and least worn working tyre, in percent
/obj/vehicle/sealed/modular/proc/get_tyre_wear_spread()
	var/low
	var/high
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(!wheel.is_functional())
			continue
		var/worn = wheel.get_wear_ratio() * 100
		low = isnull(low) ? worn : min(low, worn)
		high = isnull(high) ? worn : max(high, worn)
	return isnull(low) ? 0 : high - low

/obj/vehicle/sealed/modular/proc/find_job(id)
	for(var/list/job in get_service_jobs())
		if(job["id"] == id)
			return job
	return null

/// Why that mob can't do that job right now, or null if they can. held is the tool to use, or null to look in their hands.
/obj/vehicle/sealed/modular/proc/job_blocker(list/job, mob/user, obj/item/held)
	if(is_occupant(user))
		return "You can't work on it from the inside."
	if(!user.Adjacent(src))
		return "You need to stand next to it."
	if(LAZYFIND(mechanics_working, user))
		return "You are already working on it."
	var/datum/vehicle_part/part = job["part"]
	if(part)
		if(!(part in parts))
			return "That part is gone."
		var/part_reason = part.get_job_blocker(job["kind"])
		if(part_reason)
			return part_reason
	if(job["bonnet"] && has_bonnet() && !bonnet_open)
		return "Open the bonnet first."
	if(job["engine_off"] && engine_on)
		return "Switch the engine off first."
	var/tool = job["tool"]
	if(tool && !(held ? vehicle_item_fits_tool(held, tool) : vehicle_find_tool(user, tool)))
		return "You need [vehicle_tool_name(tool)] in hand."
	return vehicle_material_blocker(user, job["materials"])

/// Starts a job and sees it through. held is the tool to use, or null to look in the worker's hands. Returns TRUE if the job got done.
/obj/vehicle/sealed/modular/proc/perform_job(mob/user, id, obj/item/held)
	var/list/job = find_job(id)
	if(!job)
		to_chat(user, span_warning("That no longer needs doing."))
		return FALSE
	var/tool = job["tool"]
	if(tool && !vehicle_item_fits_tool(held, tool))
		held = vehicle_find_tool(user, tool)
	var/blocker = job_blocker(job, user, held)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	if(tool == TOOL_WELDER && !held.tool_start_check(user, 1))
		return FALSE
	LAZYADD(mechanics_working, user)
	user.visible_message(span_notice("[user] starts working on [src]."), span_notice("You start work: [job["title"]]."))
	var/done
	if(tool && held.tool_behaviour == tool)
		done = held.use_tool(src, user, job["time"], amount = tool == TOOL_WELDER ? 1 : 0, volume = 50)
	else
		done = do_after(user, job["time"], target = src)
	LAZYREMOVE(mechanics_working, user)
	if(!done || QDELETED(src))
		return FALSE
	job = find_job(id)
	if(!job)
		return FALSE
	blocker = job_blocker(job, user, held)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	return complete_job(job, user, held)

/// Finishes a job: uses up its spares and does what it does. Returns TRUE if it got done.
/obj/vehicle/sealed/modular/proc/complete_job(list/job, mob/user, obj/item/held)
	var/tool = job["tool"]
	if(tool && !vehicle_item_fits_tool(held, tool))
		held = vehicle_find_tool(user, tool)
	if(!vehicle_take_materials(user, job["materials"]))
		to_chat(user, span_warning("You are short of spares for that."))
		return FALSE
	var/datum/vehicle_part/part = job["part"]
	var/message = part ? part.apply_service_job(job["kind"], user, held) : apply_vehicle_job(job["kind"], user, held)
	if(!message)
		return FALSE
	recalculate_stats()
	SStgui.update_uis(src)
	to_chat(user, span_notice(message))
	return TRUE

/// Does a job that belongs to the whole vehicle. Returns what the worker is told, or null if nothing came of it.
/obj/vehicle/sealed/modular/proc/apply_vehicle_job(kind, mob/user, obj/item/held)
	switch(kind)
		if("hull")
			var/restored = min(VEHICLE_REPAIR_AMOUNT, max_integrity - obj_integrity)
			if(restored <= 0)
				return null
			obj_integrity += restored
			update_icon()
			return "You weld up the worst of the hull. It is [round(obj_integrity / max_integrity * 100)]% intact."
		if("suspension")
			suspension_wear = max(0, suspension_wear - VEHICLE_SUSPENSION_REPAIR)
			if(suspension_wear < VEHICLE_SUSPENSION_NOTICE)
				suspension_warned = FALSE
			return "You fit new bushings and dampers. The suspension is [round(suspension_wear * 100)]% worn."
		if("tyre_rotate")
			var/list/wheels = list()
			var/total = 0
			for(var/datum/vehicle_part/wheel/wheel in parts)
				if(wheel.is_functional())
					wheels += wheel
					total += wheel.wear
			if(length(wheels) < 2)
				return null
			for(var/datum/vehicle_part/wheel/wheel as anything in wheels)
				wheel.wear = total / length(wheels)
			return "You swap the wheels round. The tread is evenly worn now."
		if("unjam")
			if(!clear_jams())
				return null
			return "You clear the jam. The barrel is still hot, so go easy on it."
		if("field_fix")
			return apply_field_fix(held)
		if("diagnose")
			diagnostic_until = world.time + VEHICLE_DIAGNOSTIC_TIME
			var/list/codes = get_fault_codes()
			if(!length(codes))
				return "You plug the multitool into [src]. No fault codes are stored."
			var/list/lines = list()
			for(var/code in codes)
				lines += "[code] ([codes[code]])"
			return "You plug the multitool into [src]. It reads: [lines.Join(", ")]."
	return null

/// Uses a tool on the vehicle: it goes to the most pressing job that tool does. Anything else opens the console.
/obj/vehicle/sealed/modular/proc/do_tool_job(obj/item/I, mob/user)
	if(is_occupant(user))
		to_chat(user, span_warning("You can't work on [src] from the inside."))
		return
	var/list/best
	var/list/blocked
	var/blocked_reason
	for(var/list/job in get_service_jobs())
		if(!job["auto"] || !vehicle_item_fits_tool(I, job["tool"]))
			continue
		var/reason = job_blocker(job, user, I)
		if(reason)
			if(!blocked || job["urgency"] > blocked["urgency"])
				blocked = job
				blocked_reason = reason
			continue
		if(!best || job["urgency"] > best["urgency"])
			best = job
	if(best)
		perform_job(user, best["id"], I)
		return
	if(blocked)
		to_chat(user, span_warning("[blocked["title"]]: [blocked_reason]"))
		ui_interact(user)
		return
	to_chat(user, span_notice("There is nothing on [src] that needs [vehicle_tool_name(I.tool_behaviour)] right now. The console's Service tab lists what does."))
	if(I.tool_behaviour == TOOL_WRENCH)
		ui_interact(user)

/// Oil or water poured in with the bonnet up goes into the engine. Returns TRUE if the container was used for it.
/obj/vehicle/sealed/modular/proc/try_fill_fluids(obj/item/reagent_containers/container, mob/user)
	if(!bonnet_open || is_occupant(user))
		return FALSE
	for(var/list/job in get_service_jobs())
		if((job["kind"] == "oil_fill" || job["kind"] == "coolant_fill") && vehicle_item_fits_tool(container, job["tool"]))
			perform_job(user, job["id"], container)
			return TRUE
	return FALSE

/// Dresses the draft animals' wounds. Returns TRUE if they needed it.
/obj/vehicle/sealed/modular/proc/tend_animals_with(obj/item/stack/medical/dressing, mob/user)
	for(var/list/job in get_service_jobs())
		if(job["kind"] == "tend")
			perform_job(user, job["id"], dressing)
			return TRUE
	return FALSE

//Taking parts off

/// Why that mob can't take that part off right now, or null if they can
/obj/vehicle/sealed/modular/proc/get_unbolt_blocker(mob/user, datum/vehicle_part/part, check_tool = TRUE)
	if(is_occupant(user))
		return "You can't work on it from the inside."
	if(!user.Adjacent(src))
		return "You need to stand next to it."
	if(LAZYFIND(mechanics_working, user))
		return "You are already working on it."
	if(part.slot == VPART_SLOT_FRAME && length(get_parts_at(part.x_offset, part.y_offset)) > 1)
		return "Take off what is mounted on it first."
	var/datum/vehicle_part/seat/seat = part
	if(istype(seat) && seat.get_occupant())
		return "Somebody is sitting in it."
	if(part.slot in list(VPART_SLOT_ENGINE, VPART_SLOT_BATTERY, VPART_SLOT_FUEL_TANK, VPART_SLOT_WHEEL))
		if(engine_on)
			return "Switch the engine off first."
		if(part.slot != VPART_SLOT_WHEEL && has_bonnet() && !bonnet_open && !istype(part, /datum/vehicle_part/engine/animal))
			return "Open the bonnet first."
	if(check_tool && !vehicle_find_tool(user, TOOL_WRENCH))
		return "You need a wrench in hand."
	return null

/// Unbolts one part with a wrench and hands it to the worker. Returns TRUE if it came off.
/obj/vehicle/sealed/modular/proc/perform_unbolt(mob/user, datum/vehicle_part/part)
	if(!(part in parts))
		return FALSE
	var/blocker = get_unbolt_blocker(user, part)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	var/obj/item/wrench = vehicle_find_tool(user, TOOL_WRENCH)
	LAZYADD(mechanics_working, user)
	user.visible_message(span_notice("[user] starts unbolting [part.name] from [src]."), span_notice("You start unbolting [part.name] from [src]."))
	var/done = wrench.use_tool(src, user, 40, volume = 50)
	LAZYREMOVE(mechanics_working, user)
	if(!done || QDELETED(src) || !(part in parts))
		return FALSE
	blocker = get_unbolt_blocker(user, part)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	if(!remove_part(part))
		to_chat(user, span_warning("[part.name] is stuck fast."))
		return FALSE
	var/obj/item/vehicle_part/item = part.create_item(drop_location())
	user.put_in_hands(item)
	to_chat(user, span_notice("You take [item] off [src]."))
	SStgui.update_uis(src)
	return TRUE

//Examining

/obj/vehicle/sealed/modular/proc/describe_service(mob/user)
	. = list()
	if(bonnet_open)
		. += span_notice("Its bonnet is up.")
	var/waiting = 0
	for(var/list/job in get_service_jobs())
		if(job["kind"] != "diagnose")
			waiting++
	if(waiting)
		. += span_notice("It has [waiting] job[waiting == 1 ? "" : "s"] waiting. The console's <b>Service</b> tab lists them, or use the right tool on it.")
	. += span_notice("Parts come off with a <b>wrench</b> from the console's Service tab, and spare parts bolt on by hand.")
