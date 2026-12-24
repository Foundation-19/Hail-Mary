/**
 * Generator maintenance: the oil, coolant, filters, core contacts and field coils a generator runs on,
 * and the work orders the terminal's SERVICE section lists. Built like modular vehicle maintenance
 * (vehicle_maintenance.dm) and sharing its helpers: every job names the tool it takes and the spares it
 * uses up, and a wrench or welder used on the unit goes to the most pressing job that tool does.
 */

//Running condition

/// One tick of running at `load` on the unit's consumables. May cut the engine out, or seize it.
/obj/machinery/f13/faction_generator/proc/_run_condition(load)
	var/factor = 0.5 + clamp(load, 0, 1)
	var/damage = max_integrity > 0 ? 1 - obj_integrity / max_integrity : 0
	if(uses_filters)
		filter_life = max(0, filter_life - FGEN_FILTER_CLOG_PER_TICK * factor)
	if(uses_cell_contacts)
		contact_condition = max(0, contact_condition - FGEN_CONTACT_WEAR_PER_TICK * factor)
		coil_calibration = max(0, coil_calibration - FGEN_COIL_DRIFT_PER_TICK * factor)
	if(uses_coolant)
		var/loss = FGEN_COOLANT_LOSS_PER_TICK * factor * (1 - VEHICLE_ANTIFREEZE_BOIL_CUT * get_antifreeze_protection())
		if(is_poorly_ventilated())
			loss *= FGEN_COOLANT_UNVENTED_MULT
		coolant = max(0, coolant - loss - FGEN_COOLANT_LEAK_PER_TICK * damage)
	if(uses_oil)
		oil_quality = max(0, oil_quality - FGEN_OIL_AGE_PER_TICK * factor * (is_overheating() ? 2 : 1))
		oil_level = max(0, oil_level - FGEN_OIL_BURN_PER_TICK * (0.5 + wear / FGEN_WEAR_MAX) - FGEN_OIL_LEAK_PER_TICK * damage)
		if(low_oil_cutout && oil_level < FGEN_OIL_CUTOUT)
			_stall("[src]'s low-oil-pressure switch trips and the engine cuts out.", "low oil")
			return
		if(oil_level <= FGEN_OIL_DRY)
			dry_running++
			if(dry_running >= FGEN_DRY_SEIZE_TICKS)
				_seize("[src] screams, then locks solid with a bang — it ran out of oil and seized!")
				return
		else
			dry_running = 0
	if(!is_overheating())
		overheat_warned = FALSE
		return
	if(overheat_cutout)
		_stall(combustion_engine ? "[src]'s temperature switch trips and the engine cuts out, ticking with heat." : "[src]'s coolant alarm blares and the reactor SCRAMs, dropping offline.", "overheat")
		return
	if(!overheat_warned)
		overheat_warned = TRUE
		audible_message(span_warning("[src] hisses and boils over — it's running hot with its coolant gone!"))

/obj/machinery/f13/faction_generator/proc/is_overheating()
	return uses_coolant && coolant < FGEN_COOLANT_OVERHEAT

/// How well the antifreeze holds off boiling, 0 for plain water and 1 at half and half or richer.
/obj/machinery/f13/faction_generator/proc/get_antifreeze_protection()
	return clamp(antifreeze_mix / VEHICLE_ANTIFREEZE_IDEAL, 0, 1)

/// How many times faster the unit wears for the state of its oil, coolant and coils.
/obj/machinery/f13/faction_generator/proc/get_condition_wear_mult()
	. = 1
	if(uses_oil)
		. += (1 - oil_quality) * FGEN_OLD_OIL_WEAR
		if(oil_level < FGEN_OIL_LOW)
			. += FGEN_DRY_OIL_WEAR * (1 - oil_level / FGEN_OIL_LOW)
	if(uses_coolant && coolant < FGEN_COOLANT_LOW)
		. += FGEN_LOW_COOLANT_WEAR * (1 - coolant / FGEN_COOLANT_LOW)
	if(uses_cell_contacts)
		. += (1 - coil_calibration) * FGEN_COIL_DRIFT_WEAR

/// Multiplier on fuel burn from clogged filters or drifted coils.
/obj/machinery/f13/faction_generator/proc/get_condition_fuel_mult()
	. = 1
	if(uses_filters)
		. += (1 - filter_life) * FGEN_FILTER_FUEL_PENALTY
	if(uses_cell_contacts)
		. += (1 - coil_calibration) * FGEN_COIL_FUEL_PENALTY

/// Multiplier on output from filters choking the engine or contacts arcing.
/obj/machinery/f13/faction_generator/proc/get_condition_output_mult()
	. = 1
	if(uses_filters && filter_life < FGEN_FILTER_DUE)
		. -= FGEN_FILTER_OUTPUT_LOSS * (1 - filter_life / FGEN_FILTER_DUE)
	if(uses_cell_contacts && contact_condition < FGEN_CONTACTS_DUE)
		. -= FGEN_CONTACTS_OUTPUT_LOSS * (1 - contact_condition / FGEN_CONTACTS_DUE)

/// Seconds until the engine is cool enough to work on, 0 once it is.
/obj/machinery/f13/faction_generator/proc/get_cooldown_left()
	if(engine_running || !shutdown_time)
		return 0
	return max(0, round((FGEN_COOLDOWN_TIME - (world.time - shutdown_time)) / 10, 1))

/// Why the engine can't be started right now, or null if it can.
/obj/machinery/f13/faction_generator/proc/get_start_blocker()
	if(stat & BROKEN)
		return combustion_engine ? "The engine is seized. Rebuild it before restarting." : "The core assembly has failed. Rebuild it before restarting."
	if(emergency_shutdown)
		return "The safety cut-out is latched. Reset it from the work orders before restarting."
	if(fuel <= 0)
		return fuel_is_liquid ? "No fuel. Pour in some diesel first." : "No fuel. Insert a [fuel_unit_name] first."
	if(uses_oil && low_oil_cutout && oil_level < FGEN_OIL_CUTOUT)
		return "The low-oil-pressure switch won't let it crank. Fill the sump with oil first."
	if(overheat_cutout && is_overheating())
		return "The temperature switch won't reset with the coolant this low. Top it up first."
	return null

/// Status lines for the terminal's diagnostics checklist, as list(level, text) pairs.
/obj/machinery/f13/faction_generator/proc/get_condition_diag()
	. = list()
	if(uses_oil)
		if(oil_level < FGEN_OIL_LOW)
			. += list(list("bad", "Oil level low ([round(oil_level * 100)]%) — engine wearing fast; top up the sump"))
		if(oil_quality < FGEN_OIL_CHANGE_DUE)
			. += list(list("warn", "Oil change due — the oil is black and thin"))
	if(uses_coolant)
		if(is_overheating())
			. += list(list("bad", overheat_cutout ? "Coolant critical — over-temperature lockout" : "Coolant critical — engine boiling over"))
		else if(coolant < FGEN_COOLANT_LOW)
			. += list(list("warn", "Coolant low ([round(coolant * 100)]%) — running warm; top it up"))
	if(uses_filters && filter_life < FGEN_FILTER_DUE)
		. += list(list("warn", "Filters clogged — output choked, fuel burn up"))
	if(uses_cell_contacts)
		if(contact_condition < FGEN_CONTACTS_DUE)
			. += list(list(contact_condition < FGEN_CONTACTS_DROPOUT ? "bad" : "warn", "Core contacts fouled — output derated[contact_condition < FGEN_CONTACTS_DROPOUT ? ", field dropouts likely" : ""]"))
		if(coil_calibration < FGEN_COILS_DUE)
			. += list(list("warn", "Field coils out of calibration — fuel burn and wear up"))

//Work orders

/// One work order, in the shape vehicle_job() builds, plus where it's listed and whether the unit must be cold.
/obj/machinery/f13/faction_generator/proc/make_job(kind, area, title, detail, tool, time, list/materials, urgency = 0.5, auto = TRUE, engine_off = TRUE, cold = FALSE)
	var/list/job = vehicle_job(kind, null, title, detail, tool, time, materials, urgency, auto, FALSE, engine_off)
	job["area"] = area
	job["cold"] = cold
	return job

/// Every job the unit wants right now.
/obj/machinery/f13/faction_generator/proc/get_service_jobs()
	. = list()
	if(stat & BROKEN)
		if(combustion_engine)
			. += list(make_job("rebuild", "Engine", "Rebuild the engine", "Seized solid. Strip it, fit new bearings and rings. The sump comes out empty, so fill it with oil after.",
				TOOL_WRENCH, FGEN_OVERHAUL_TIME, list(list(/obj/item/stack/crafting/goodparts, 3, "good parts"), list(/obj/item/stack/crafting/metalparts, 4, "metal parts")), 2, TRUE, TRUE, TRUE))
		else
			. += list(make_job("rebuild", "Electrics", "Rebuild the core assembly", "Burnt out. Strip the windings and contacts and lay in new ones.",
				TOOL_WIRECUTTER, FGEN_OVERHAUL_TIME, list(list(/obj/item/stack/crafting/electronicparts, 3, "electronic parts"), list(/obj/item/stack/cable_coil, 10, "cable")), 2, TRUE, TRUE, TRUE))
	else if(wear >= FGEN_WEAR_SERVICE_MIN)
		var/overdue = wear >= FGEN_WEAR_SERVICE_DUE
		if(combustion_engine)
			. += list(make_job("overhaul", "Engine", "Overhaul the engine", "[round(wear)]% worn. Strip the top end and fit new rings and bearings.",
				TOOL_WRENCH, FGEN_SERVICE_TIME, list(list(/obj/item/stack/crafting/goodparts, 1, "good parts"), list(/obj/item/stack/crafting/metalparts, 2, "metal parts")), wear / 50, overdue, TRUE, TRUE))
		else
			. += list(make_job("rewind", "Electrics", "Rewind the field coils", "[round(wear)]% worn. Strip out the tired windings and lay in new cable.",
				TOOL_WIRECUTTER, FGEN_SERVICE_TIME, list(list(/obj/item/stack/cable_coil, 5, "cable"), list(/obj/item/stack/crafting/electronicparts, 1, "electronic parts")), wear / 50, overdue, TRUE, TRUE))
	if(uses_oil)
		var/due = oil_quality < FGEN_OIL_CHANGE_DUE
		if(oil_level > 0)
			var/catch_text = "Hold a container or stand one at your feet to catch it, or it goes on the floor."
			. += list(make_job("oil_drain", "Engine", "Drain the oil", due ? "The oil is black and thin ([round(oil_quality * 100)]% life). Drain it, then fill with fresh. [catch_text]" : "The oil has [round(oil_quality * 100)]% life left. [catch_text]",
				TOOL_WRENCH, 30, null, due ? 0.6 + (FGEN_OIL_CHANGE_DUE - oil_quality) : 0.05, due))
		if(oil_level < 0.99)
			. += list(make_job("oil_fill", "Engine", "Fill the sump with oil", "Oil is at [round(oil_level * 100)]%. It takes [round((1 - oil_level) * oil_capacity)] units. Used oil works, but wears out fast.",
				"oil", 20, null, oil_level < FGEN_OIL_LOW ? 1.2 - oil_level : 0.2))
	if(uses_coolant && coolant < 0.99)
		. += list(make_job("coolant_fill", "Cooling", "Top up the coolant", "Coolant is at [round(coolant * 100)]%, [round(antifreeze_mix * 100)]% antifreeze. It takes [round((1 - coolant) * coolant_capacity)] units of water or antifreeze. Half and half boils off far slower.",
			"coolant", 20, null, coolant < FGEN_COOLANT_LOW ? 1 - coolant : 0.15, TRUE, TRUE, TRUE))
	if(uses_filters && filter_life < 0.9)
		var/clogged = filter_life < FGEN_FILTER_DUE
		. += list(make_job("filters", "Engine", "Replace the air and fuel filters", "[round((1 - filter_life) * 100)]% clogged[clogged ? " and choking the engine" : ""]. Cloth makes the new filter media.",
			TOOL_SCREWDRIVER, 40, list(list(/obj/item/stack/sheet/cloth, 1, "cloth"), list(/obj/item/stack/crafting/metalparts, 1, "metal parts")), clogged ? 1 - filter_life : 0.1, clogged))
	if(uses_cell_contacts)
		if(contact_condition < 0.9)
			var/fouled = contact_condition < FGEN_CONTACTS_DUE
			. += list(make_job("contacts", "Electrics", "Clean the core contacts", "[round((1 - contact_condition) * 100)]% fouled with scorch and corrosion[fouled ? ", and arcing" : ""].",
				TOOL_SCREWDRIVER, 30, list(list(/obj/item/stack/sheet/cloth, 1, "cloth")), fouled ? 1 - contact_condition : 0.1, fouled))
		if(coil_calibration < 0.9)
			. += list(make_job("calibrate", "Electrics", "Recalibrate the field coils", "[round((1 - coil_calibration) * 100)]% out of phase. Tune them with the field running.",
				TOOL_MULTITOOL, 50, null, coil_calibration < FGEN_COILS_DUE ? 1 - coil_calibration : 0.1, FALSE, FALSE))
	if(obj_integrity < max_integrity)
		. += list(make_job("weld", "Casing", "Weld the casing", "[round(obj_integrity / max_integrity * 100)]% intact.[uses_oil || uses_coolant ? " Cracks leak oil and coolant." : ""]",
			TOOL_WELDER, 30, null, 1 - obj_integrity / max_integrity))
	if(emergency_shutdown)
		. += list(make_job("reset_cutout", "Casing", "Reset the safety cut-out", "Tripped by blast damage. Check it over and reset it by hand.", null, 20, null, 1, FALSE))

/obj/machinery/f13/faction_generator/proc/find_job(id)
	for(var/list/job in get_service_jobs())
		if(job["id"] == id)
			return job
	return null

/// TRUE if any work order is pressing enough to call out (urgency 0.5 or more).
/obj/machinery/f13/faction_generator/proc/has_due_work()
	for(var/list/job in get_service_jobs())
		if(job["urgency"] >= 0.5)
			return TRUE
	return FALSE

/// Why that mob can't do that job right now, or null if they can. held is the tool to use, or null to look in their hands.
/obj/machinery/f13/faction_generator/proc/job_blocker(list/job, mob/user, obj/item/held)
	if(!user.Adjacent(src))
		return "You need to stand next to it."
	if(LAZYFIND(mechanics_working, user))
		return "You are already working on it."
	switch(job["kind"])
		if("calibrate")
			if(!engine_running)
				return "Start it up first. The coils can only be tuned with a field running."
		if("reset_cutout")
			if(obj_integrity < max_integrity * FGEN_CUTOUT_RESET_INTEGRITY)
				return "The casing is too badly damaged to trust. Weld it past [round(FGEN_CUTOUT_RESET_INTEGRITY * 100)]% first."
	if(job["engine_off"] && engine_running)
		return "Shut the engine down first."
	if(job["cold"])
		var/left = get_cooldown_left()
		if(left > 0)
			return "It's still too hot to work on. Give it about [left] more second[left != 1 ? "s" : ""]."
	var/tool = job["tool"]
	if(tool && !(held ? vehicle_item_fits_tool(held, tool) : vehicle_find_tool(user, tool)))
		return "You need [vehicle_tool_name(tool)] in hand."
	return vehicle_material_blocker(user, job["materials"])

/// Starts a job and sees it through. held is the tool to use, or null to look in the worker's hands. Returns TRUE if the job got done.
/obj/machinery/f13/faction_generator/proc/perform_job(mob/user, id, obj/item/held)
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
/obj/machinery/f13/faction_generator/proc/complete_job(list/job, mob/user, obj/item/held)
	var/tool = job["tool"]
	if(tool && !vehicle_item_fits_tool(held, tool))
		held = vehicle_find_tool(user, tool)
	if(!vehicle_take_materials(user, job["materials"]))
		to_chat(user, span_warning("You are short of spares for that."))
		return FALSE
	var/message = apply_service_job(job["kind"], user, held)
	if(!message)
		return FALSE
	available_watts = _get_available_watts()
	to_chat(user, span_notice(message))
	f13_log_op("GEN SERVICE: [key_name(user)] did '[job["title"]]' on [src] at [AREACOORD(src)]")
	return TRUE

/// Does a job, once the tool and spares have been dealt with. Returns what the worker is told, or null if nothing came of it.
/obj/machinery/f13/faction_generator/proc/apply_service_job(kind, mob/user, obj/item/held)
	switch(kind)
		if("rebuild")
			if(!(stat & BROKEN))
				return null
			stat &= ~BROKEN
			emergency_shutdown = FALSE
			obj_integrity = max_integrity
			dry_running = 0
			_reset_wear()
			if(uses_cell_contacts)
				contact_condition = 1
				coil_calibration = 1
			update_icon()
			if(uses_oil)
				oil_level = 0
				oil_quality = 1
				return "You rebuild [src]'s engine with new bearings and rings. The sump is empty: fill it with oil before you start it."
			return "You rebuild [src]'s core assembly with fresh windings and contacts. It should run again."
		if("overhaul")
			_reset_wear()
			return "You strip [src]'s top end, fit new rings and bearings, and button it back up. It runs like new."
		if("rewind")
			_reset_wear()
			return "You strip out [src]'s tired field windings and lay in new cable. It hums like new."
		if("oil_drain")
			return drain_oil(user)
		if("oil_fill")
			return pour_oil(held)
		if("coolant_fill")
			return pour_coolant(held)
		if("filters")
			filter_life = 1
			return "You swap in fresh air and fuel filters. [src] breathes easy again."
		if("contacts")
			contact_condition = 1
			return "You scrub the scorch and corrosion off [src]'s core contacts until they shine."
		if("calibrate")
			coil_calibration = 1
			return "You tune [src]'s field coils back into phase. The hum settles into a steady note."
		if("weld")
			var/restored = min(round(max_integrity * FGEN_WELD_REPAIR), max_integrity - obj_integrity)
			if(restored <= 0)
				return null
			obj_integrity += restored
			update_icon()
			return "You weld up the worst of [src]'s casing. It is [round(obj_integrity / max_integrity * 100)]% intact."
		if("reset_cutout")
			emergency_shutdown = FALSE
			return "You check [src] over and reset its safety cut-out. It can be started again."
	return null

/// The best job a tool would go to, as list(best, blocked, blocked_reason). best is null when every job it does is blocked.
/obj/machinery/f13/faction_generator/proc/_pick_tool_job(obj/item/I, mob/user)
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
	return list(best, blocked, blocked_reason)

/// Puts a tool to the most pressing job it does. Returns TRUE if there was one, whether or not it could be done yet.
/obj/machinery/f13/faction_generator/proc/do_tool_job(obj/item/I, mob/user)
	var/list/pick = _pick_tool_job(I, user)
	var/list/best = pick[1]
	var/list/blocked = pick[2]
	if(best)
		perform_job(user, best["id"], I)
		return TRUE
	if(blocked)
		to_chat(user, span_warning("[blocked["title"]]: [pick[3]]"))
		return TRUE
	return FALSE

/// Oil or water/antifreeze poured on the unit goes into the sump or radiator. Returns TRUE if the container was used for it.
/obj/machinery/f13/faction_generator/proc/try_fill_fluids(obj/item/reagent_containers/container, mob/user)
	if(!istype(container))
		return FALSE
	for(var/list/job in get_service_jobs())
		if((job["kind"] == "oil_fill" || job["kind"] == "coolant_fill") && vehicle_item_fits_tool(container, job["tool"]))
			perform_job(user, job["id"], container)
			return TRUE
	if(uses_oil && vehicle_item_fits_tool(container, "oil"))
		to_chat(user, span_notice("[src]'s sump is already full."))
		return TRUE
	if(uses_coolant && vehicle_item_fits_tool(container, "coolant") && !container.reagents.has_reagent(/datum/reagent/fuel))
		to_chat(user, span_notice("[src]'s coolant is already full."))
		return TRUE
	return FALSE

//Fluids

/// Pours oil into the sump, mixing with what is there. quality is how much life the new oil has. Returns how many units went in.
/obj/machinery/f13/faction_generator/proc/add_oil(units, quality = 1)
	if(!uses_oil || units <= 0 || oil_capacity <= 0)
		return 0
	var/held = oil_level * oil_capacity
	var/added = min(units, oil_capacity - held)
	if(added <= 0)
		return 0
	oil_quality = (oil_quality * held + quality * added) / (held + added)
	oil_level = min(1, (held + added) / oil_capacity)
	dry_running = 0
	return added

/// Fills the radiator. antifreeze is the share of what goes in that is antifreeze. Returns how many units went in.
/obj/machinery/f13/faction_generator/proc/add_coolant(units, antifreeze = 0)
	if(!uses_coolant || units <= 0 || coolant_capacity <= 0)
		return 0
	var/held = coolant * coolant_capacity
	var/added = min(units, coolant_capacity - held)
	if(added <= 0)
		return 0
	antifreeze_mix = clamp((antifreeze_mix * held + antifreeze * added) / (held + added), 0, 1)
	coolant = min(1, (held + added) / coolant_capacity)
	return added

/// Pulls the drain plug. The oil runs into a container the worker holds or has at their feet, and whatever doesn't fit goes on the floor.
/obj/machinery/f13/faction_generator/proc/drain_oil(mob/user)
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
		return "You pull the drain plug and catch [round(caught)] units of [fluid] in [pan]. Fill the sump with fresh oil before you start it."
	var/turf/spill = get_turf(src)
	if(spill && !(locate(/obj/effect/decal/cleanable/oil) in spill))
		new /obj/effect/decal/cleanable/oil(spill)
	if(caught > 0)
		return "You pull the drain plug. [pan] catches [round(caught)] units of [fluid] and the rest runs over the floor. Fill the sump with fresh oil before you start it."
	return "You pull the drain plug and let the old oil run out over the floor. Fill the sump with fresh oil before you start it."

/// Pours oil from a container into the sump: fresh oil first, then any used oil. Returns the message, or null if none went in.
/obj/machinery/f13/faction_generator/proc/pour_oil(obj/item/reagent_containers/container)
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
	. = "You pour [round(fresh + used)] units of oil into [src]. The sump is [round(oil_level * 100)]% full."
	if(used > 0)
		. += " [round(used)] units of it were used oil, so it will want changing sooner."

/// Pours water and antifreeze from a container into the radiator, in the mix they are in. Returns the message, or null if none went in.
/obj/machinery/f13/faction_generator/proc/pour_coolant(obj/item/reagent_containers/container)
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
	return "You pour [round(added)] units of coolant into [src]. It is [round(coolant * 100)]% full and [round(antifreeze_mix * 100)]% antifreeze."

//Terminal

/// The CONDITION gauges and SERVICE work orders for the terminal, as HTML.
/obj/machinery/f13/faction_generator/proc/get_service_html(mob/user)
	. = "<pre class='head'>  &#91;CONDITION&#93;</pre>"
	if(uses_oil)
		var/oil_color = oil_level < FGEN_OIL_LOW ? "bad" : (oil_quality < FGEN_OIL_CHANGE_DUE ? "warn" : "good")
		. += "<pre>  OIL      : <span class='[oil_color]'>[round(oil_level * 100)]% full, [round(oil_quality * 100)]% life</span>  <span class='dim'>([oil_capacity] unit sump[low_oil_cutout ? ", low-oil switch" : ", no low-oil switch"])</span></pre>"
	if(uses_coolant)
		var/coolant_color = is_overheating() ? "bad" : (coolant < FGEN_COOLANT_LOW ? "warn" : "good")
		. += "<pre>  COOLANT  : <span class='[coolant_color]'>[round(coolant * 100)]%</span>  <span class='dim'>([round(antifreeze_mix * 100)]% antifreeze[is_overheating() ? ", OVERHEATING" : ""])</span></pre>"
	if(uses_filters)
		. += "<pre>  FILTERS  : <span class='[filter_life < FGEN_FILTER_DUE ? "warn" : "good"]'>[round(filter_life * 100)]% life</span></pre>"
	if(uses_cell_contacts)
		. += "<pre>  CONTACTS : <span class='[contact_condition < FGEN_CONTACTS_DUE ? "warn" : "good"]'>[round(contact_condition * 100)]%</span></pre>"
		. += "<pre>  COIL CAL.: <span class='[coil_calibration < FGEN_COILS_DUE ? "warn" : "good"]'>[round(coil_calibration * 100)]%</span></pre>"
	var/wear_mult = get_condition_wear_mult()
	if(wear_mult > 1.05)
		. += "<pre>  <span class='warn'>Neglect is wearing the engine [round(wear_mult, 0.1)]x faster than normal.</span></pre>"
	. += "<pre class='sep'>  ----------------------------------------------------------------</pre>"
	. += "<pre class='head'>  &#91;SERVICE — WORK ORDERS&#93;</pre>"
	var/list/jobs = get_service_jobs()
	if(!length(jobs))
		. += "<pre class='dim'>    No work outstanding.</pre>"
		return
	for(var/area_name in list("Engine", "Cooling", "Electrics", "Casing"))
		var/header_done = FALSE
		for(var/list/job in jobs)
			if(job["area"] != area_name)
				continue
			if(!header_done)
				. += "<pre class='dim'>   [uppertext(area_name)]</pre>"
				header_done = TRUE
			var/urgency = job["urgency"]
			var/title_class = urgency >= 1 ? "bad" : (urgency >= 0.5 ? "warn" : "")
			var/list/needs = list(job["tool"] ? vehicle_tool_label(job["tool"]) : "Hands", "[round(job["time"] / 10)]s")
			for(var/list/material in job["materials"])
				var/have = vehicle_count_material(user, material[1])
				needs += "<span class='[have >= material[2] ? "good" : "bad"]'>[material[2]] [material[3]] ([have])</span>"
			. += "<pre>    &gt; <span class='[title_class]'>[job["title"]]</span>  <span class='dim'>([needs.Join(", ")])</span></pre>"
			. += "<pre class='dim'>      [job["detail"]]</pre>"
			var/blocker = job_blocker(job, user)
			if(blocker)
				. += "<pre>      <span class='warn'>[blocker]</span></pre>"
			else
				. += "<pre>      <a href='byond://?src=[REF(src)];job=[job["id"]]'>&#91; DO THIS JOB &#93;</a></pre>"
