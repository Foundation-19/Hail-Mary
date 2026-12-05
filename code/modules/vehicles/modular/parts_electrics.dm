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
