/**
 * Stores the charge the starter, the lights and any turrets run on. Combustion engines top it up
 * with their alternator while they run, and a power cell can charge it by hand.
 */
/datum/vehicle_part/battery
	name = "battery"
	desc = "Stores charge for the starter, the lights and anything else that plugs in."
	slot = VPART_SLOT_BATTERY
	max_integrity = 60
	mass = 25
	item_icon = 'icons/obj/power.dmi'
	item_icon_state = "hcell"
	var/max_charge = 100
	var/charge = 100

/// A broken battery gives nothing
/datum/vehicle_part/battery/proc/get_charge()
	return is_functional() ? charge : 0

/// Returns how much was drawn, which is less than asked for when the battery runs dry
/datum/vehicle_part/battery/proc/draw(amount)
	if(amount <= 0 || !is_functional())
		return 0
	. = min(amount, charge)
	charge -= .

/// Returns how much was stored
/datum/vehicle_part/battery/proc/store(amount)
	if(amount <= 0 || !is_functional())
		return 0
	. = min(amount, max_charge - charge)
	charge += .

/datum/vehicle_part/battery/on_break()
	charge = 0
	return ..()

/datum/vehicle_part/battery/get_condition_text()
	. = ..()
	if(!is_functional())
		return .
	return "[.] ([round(charge)]/[max_charge] charge)"

/// A bank of cells for vehicles that carry a lot of electrics
/datum/vehicle_part/battery/heavy
	name = "heavy battery"
	desc = "A bank of cells that holds three times the charge."
	max_integrity = 90
	mass = 55
	max_charge = 300
	charge = 300

/**
 * A motor that runs off the battery instead of fuel. It drains the battery as it works and has no
 * alternator, so a power cell is how it gets topped up.
 */
/datum/vehicle_part/engine/electric
	name = "electric motor"
	desc = "Runs quietly on the vehicle's battery, and goes nowhere without charge."
	power_output = 80
	mass = 90
	fuel_types = list()
	needs_ignition = FALSE
	charges_battery = FALSE
	idle_sound = FALSE
	runs_hot = FALSE
	uses_fluids = FALSE
	/// Charge burned per second the motor runs
	idle_fuel_rate = 0.3
	/// Charge burned per tile moved
	fuel_per_move = 0.25
	/// Charge the vehicle needs to have to start the motor at all
	var/start_charge = 5

/datum/vehicle_part/engine/electric/get_usable_fuel()
	return null

/datum/vehicle_part/engine/electric/can_start()
	return is_functional() && vehicle?.get_battery_charge() >= start_charge

/datum/vehicle_part/engine/electric/get_no_start_text()
	return "has no charge left in its battery"

/datum/vehicle_part/engine/electric/get_stall_text()
	return "whines down as the battery runs dry"

/datum/vehicle_part/engine/electric/run_cycle(seconds, per_move = FALSE)
	if(!vehicle)
		return FALSE
	var/needed = (per_move ? fuel_per_move : idle_fuel_rate * seconds) * (1 + get_wear_ratio() * VEHICLE_WEAR_FUEL_PENALTY)
	if(needed <= 0)
		return TRUE
	return vehicle.draw_power(needed) >= needed - 0.001

/datum/vehicle_part/engine/electric/get_status_text()
	return "[round(vehicle?.get_battery_charge() / max(1, vehicle?.get_battery_capacity()) * 100)]% charged"

//Vehicle side

/obj/vehicle/sealed/modular/proc/get_batteries()
	. = list()
	for(var/datum/vehicle_part/battery/battery in parts)
		if(battery.is_functional())
			. += battery

/obj/vehicle/sealed/modular/proc/get_battery_charge()
	. = 0
	if(is_emp_dead())
		return
	for(var/datum/vehicle_part/battery/battery in get_batteries())
		. += battery.get_charge()

/obj/vehicle/sealed/modular/proc/get_battery_capacity()
	. = 0
	for(var/datum/vehicle_part/battery/battery in get_batteries())
		. += battery.max_charge

/// Whether there is enough charge to turn an engine over
/obj/vehicle/sealed/modular/proc/has_ignition_power()
	return !uses_electrics || get_battery_charge() >= VEHICLE_BATTERY_START_COST

/// Takes charge out of the batteries. Returns how much was actually drawn. A pulse has cut them out of the circuit.
/obj/vehicle/sealed/modular/proc/draw_power(amount)
	. = 0
	if(is_emp_dead())
		return
	for(var/datum/vehicle_part/battery/battery in get_batteries())
		if(. >= amount)
			break
		. += battery.draw(amount - .)

/// Puts charge into the batteries. Returns how much was stored.
/obj/vehicle/sealed/modular/proc/add_power(amount)
	. = 0
	if(is_emp_dead())
		return
	for(var/datum/vehicle_part/battery/battery in get_batteries())
		if(. >= amount)
			break
		. += battery.store(amount - .)

/// Fits a battery next to the first engine that wants one, unless the vehicle was built without
/obj/vehicle/sealed/modular/proc/install_default_battery()
	if(length(get_parts_by_slot(VPART_SLOT_BATTERY)))
		return
	for(var/datum/vehicle_part/engine/engine in parts)
		if(!engine.uses_battery())
			continue
		if(!is_part_skipped(default_battery, engine.x_offset, engine.y_offset))
			install_part(new default_battery(engine.x_offset, engine.y_offset))
		return
	uses_electrics = FALSE

/// Charge per second the lamps are asking for
/obj/vehicle/sealed/modular/proc/get_lighting_draw()
	. = VEHICLE_HEADLIGHT_DRAW
	for(var/datum/vehicle_part/tool/tool in parts)
		if(tool.is_functional())
			. += tool.power_draw

/// Runs the electrics for a stretch of time: alternators charge, lamps drain, and lamps go dark when the charge runs out
/obj/vehicle/sealed/modular/proc/run_electrics(seconds)
	if(!uses_electrics)
		return
	if(engine_on)
		for(var/datum/vehicle_part/engine/engine in get_functional_engines())
			if(engine.charges_battery)
				add_power(VEHICLE_ALTERNATOR_RATE * seconds)
				break
	if(!headlights_on)
		return
	var/wanted = get_lighting_draw() * seconds
	if(draw_power(wanted) < wanted - 0.001)
		headlights_on = FALSE
		refresh_headlights()
		tell_occupants(span_warning("The headlights flicker and die as the battery runs flat."))

/obj/vehicle/sealed/modular/proc/tell_occupants(message)
	for(var/mob/living/rider in occupants)
		to_chat(rider, message)

/// Tops the batteries up from a power cell. Returns TRUE, because a cell is never used on a vehicle for anything else.
/obj/vehicle/sealed/modular/proc/charge_from_cell(obj/item/stock_parts/cell/cell, mob/user)
	if(!length(get_batteries()))
		to_chat(user, span_warning("[src] has no working battery to charge."))
		return TRUE
	if(get_battery_charge() >= get_battery_capacity())
		to_chat(user, span_notice("[src]'s battery is already full."))
		return TRUE
	if(cell.charge <= 0)
		to_chat(user, span_warning("[cell] is flat."))
		return TRUE
	user.visible_message(span_notice("[user] hooks [cell] up to [src]'s battery."), span_notice("You hook [cell] up to [src]'s battery."))
	if(!do_after(user, 20, target = src) || QDELETED(cell))
		return TRUE
	var/units = min(get_battery_capacity() - get_battery_charge(), cell.charge / VEHICLE_CELL_UNIT_CHARGE)
	var/taken = cell.use(units * VEHICLE_CELL_UNIT_CHARGE)
	var/stored = add_power(taken / VEHICLE_CELL_UNIT_CHARGE)
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	to_chat(user, span_notice("You put [round(stored)] units of charge into [src]'s battery. It is at [round(get_battery_charge())]/[round(get_battery_capacity())]."))
	return TRUE

//Jump leads

/// The ways to get a vehicle with a flat battery going again, for whoever is looking at it. A sentence without its full stop.
/obj/vehicle/sealed/modular/proc/get_flat_battery_advice()
	var/list/ways = list("hook a power cell up to it", "put the bonnet up and run jump leads of cable from another vehicle's battery")
	if(get_bump_start_engine())
		ways += "push it along in Neutral with a manual box and drop it into gear at a run to bump-start it"
	return "To get it going, [english_list(ways, and_text = ", or ")]"

/obj/vehicle/sealed/modular
	/// Whoever clipped jump leads onto this vehicle's battery and is taking the other end to another vehicle
	var/datum/weakref/jump_lead_ref
	/// When they clipped them on
	var/jump_lead_time = 0

/// Whether a running engine's alternator is keeping the batteries topped up, so it has charge to spare for another vehicle
/obj/vehicle/sealed/modular/proc/is_charging()
	if(!engine_on || !uses_electrics || is_emp_dead())
		return FALSE
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		if(engine.charges_battery)
			return TRUE
	return FALSE

/// How near the bodies of two vehicles come, in tiles
/obj/vehicle/sealed/modular/proc/get_body_gap(obj/vehicle/sealed/modular/other)
	. = INFINITY
	for(var/turf/mine as anything in get_body_tile_set())
		for(var/turf/theirs as anything in other.get_body_tile_set())
			if(mine.z == theirs.z)
				. = min(., get_dist(mine, theirs))

/// Why jump leads can't go on this vehicle's battery right now, or null if they can
/obj/vehicle/sealed/modular/proc/get_jump_blocker()
	if(!uses_electrics || !length(get_batteries()))
		return "[src] has no working battery to clip onto."
	if(has_bonnet() && !bonnet_open)
		return "Open [src]'s bonnet to get at the battery."
	if(is_emp_dead())
		return "[src]'s electrics are dead from the pulse."

/// The vehicle this person already clipped jump leads onto, if it is close enough for the other end to reach this one
/obj/vehicle/sealed/modular/proc/find_jump_partner(mob/user)
	for(var/obj/vehicle/sealed/modular/other in range(VEHICLE_JUMP_RANGE + 4, user))
		if(other == src || other.jump_lead_ref?.resolve() != user || world.time > other.jump_lead_time + VEHICLE_JUMP_MEMORY)
			continue
		if(other.get_jump_blocker() || get_body_gap(other) > VEHICLE_JUMP_RANGE)
			continue
		return other

/// Gives a flat vehicle's battery a jump from this one's: a few starts' worth, taken from the alternator if the engine is
/// running and otherwise from the battery, keeping enough back to start this one. Returns how much it got.
/obj/vehicle/sealed/modular/proc/jump_battery(obj/vehicle/sealed/modular/flat)
	var/wanted = min(VEHICLE_JUMP_CHARGE * VEHICLE_BATTERY_START_COST, flat.get_battery_capacity() - flat.get_battery_charge())
	if(!is_charging())
		wanted = draw_power(max(0, min(wanted, get_battery_charge() - VEHICLE_BATTERY_START_COST)))
	return flat.add_power(wanted)

/**
 * Jump leads made from a length of cable coil: clipped onto one vehicle's battery, then another's close by, the charge
 * flows from whichever has some to the other, which is enough to turn a flat battery's engine over a few times. The
 * donor gives freely with its engine running and its alternator charging, and otherwise only what it can spare while
 * keeping enough to start itself. The cable is only borrowed. Returns TRUE, as cable is never used on a vehicle for
 * anything else.
 */
/obj/vehicle/sealed/modular/proc/use_jump_leads(obj/item/stack/cable_coil/coil, mob/user)
	if(is_occupant(user))
		to_chat(user, span_warning("You can't reach the battery from in here."))
		return TRUE
	var/blocker = get_jump_blocker()
	if(blocker)
		to_chat(user, span_warning(blocker))
		return TRUE
	if(coil.get_amount() < VEHICLE_JUMP_CABLE)
		to_chat(user, span_warning("You need [VEHICLE_JUMP_CABLE] lengths of cable to make up jump leads."))
		return TRUE
	var/obj/vehicle/sealed/modular/other = find_jump_partner(user)
	if(!other)
		jump_lead_ref = WEAKREF(user)
		jump_lead_time = world.time
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
		to_chat(user, span_notice("You clip one end of the cable onto [src]'s battery terminals. Clip the other end onto another vehicle's battery, no more than [VEHICLE_JUMP_RANGE] tiles away, to jump one from the other."))
		return TRUE
	var/obj/vehicle/sealed/modular/donor = src
	var/obj/vehicle/sealed/modular/flat = other
	if(other.is_charging() || (!is_charging() && other.get_battery_charge() > get_battery_charge()))
		donor = other
		flat = src
	if(flat.get_battery_charge() >= flat.get_battery_capacity())
		to_chat(user, span_notice("Both batteries are already full."))
		return TRUE
	if(!donor.is_charging() && donor.get_battery_charge() <= VEHICLE_BATTERY_START_COST)
		to_chat(user, span_warning("[donor]'s battery hasn't the charge to spare. Get its engine running first, so its alternator can carry the load."))
		return TRUE
	user.visible_message(span_notice("[user] runs jump leads from [donor]'s battery to [flat]'s."), span_notice("You run the leads from [donor]'s battery to [flat]'s and let the charge flow."))
	playsound(src, 'sound/effects/sparks1.ogg', 40, TRUE)
	if(!do_after(user, VEHICLE_JUMP_TIME, target = src))
		return TRUE
	if(QDELETED(donor) || QDELETED(flat) || QDELETED(coil) || coil.get_amount() < VEHICLE_JUMP_CABLE || donor.get_jump_blocker() || flat.get_jump_blocker() || donor.get_body_gap(flat) > VEHICLE_JUMP_RANGE)
		to_chat(user, span_warning("The leads come loose."))
		return TRUE
	var/given = donor.jump_battery(flat)
	donor.jump_lead_ref = null
	flat.jump_lead_ref = null
	do_sparks(1, FALSE, flat)
	to_chat(user, span_notice("The charge flows across. [flat]'s battery is at [round(flat.get_battery_charge())]/[round(flat.get_battery_capacity())][given > 0 && flat.has_ignition_power() ? ", enough to try the starter" : ""]. You coil the leads back up."))
	return TRUE
