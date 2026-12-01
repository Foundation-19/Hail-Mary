/**
 * A vehicle built out of /datum/vehicle_part instances placed on a grid.
 *
 * Everything the vehicle can do (speed, seating, range, load) is derived from its parts in
 * recalculate_stats(), so content is defined by listing parts in starting_parts instead of
 * overriding procs. Parts are installed in order, so list each frame before the parts on it.
 */
/obj/vehicle/sealed/modular
	name = "modular vehicle"
	desc = "Built piece by piece."
	default_driver_move = TRUE
	/// Part types to install on spawn. Entries are either a type or list(type, x, y)
	var/list/starting_parts
	var/list/datum/vehicle_part/parts
	var/total_mass = 0
	var/total_power = 0
	var/functional_wheels = 0
	var/wheel_capacity = 0
	var/min_functional_wheels = 2
	var/engine_on = FALSE
	var/last_enginesound_time = 0
	var/last_blocker_message = 0
	/// Sound the horn action plays. No horn action is granted when null.
	var/horn_sound
	var/next_horn_time = 0
	/// Light range of the headlights. No headlight action is granted when 0.
	var/headlight_range = 0
	var/headlights_on = FALSE

/obj/vehicle/sealed/modular/Initialize(mapload)
	. = ..()
	parts = list()
	for(var/entry in starting_parts)
		var/part_type = entry
		var/part_x = 0
		var/part_y = 0
		if(islist(entry))
			var/list/spec = entry
			part_type = spec[1]
			part_x = length(spec) >= 2 ? spec[2] : 0
			part_y = length(spec) >= 3 ? spec[3] : 0
		var/datum/vehicle_part/part = new part_type(part_x, part_y)
		if(!install_part(part))
			stack_trace("[type] could not install starting part [part_type] at [part_x],[part_y]")
			qdel(part)
	recalculate_stats()

/obj/vehicle/sealed/modular/Destroy()
	STOP_PROCESSING(SSobj, src)
	for(var/datum/vehicle_part/part in parts)
		part.on_vehicle_destroy(src)
	. = ..()
	QDEL_LIST(parts)

/obj/vehicle/sealed/modular/generate_actions()
	. = ..()
	initialize_controller_action_type(/datum/action/vehicle/sealed/modular/toggle_engine, VEHICLE_CONTROL_DRIVE)
	initialize_controller_action_type(/datum/action/vehicle/sealed/remove_key, VEHICLE_CONTROL_DRIVE)
	if(horn_sound)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/horn, VEHICLE_CONTROL_DRIVE)
	if(headlight_range)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/headlights, VEHICLE_CONTROL_DRIVE)

/obj/vehicle/sealed/modular/examine(mob/user)
	. = ..()
	if(!length(parts))
		return
	var/list/conditions = list()
	for(var/datum/vehicle_part/part in parts)
		if(part.slot != VPART_SLOT_FRAME)
			conditions += part.get_condition_text()
	if(length(conditions))
		. += span_notice("Parts: [conditions.Join(", ")].")

//Part management

/obj/vehicle/sealed/modular/proc/get_parts_at(x, y)
	. = list()
	for(var/datum/vehicle_part/part in parts)
		if(part.x_offset == x && part.y_offset == y)
			. += part

/obj/vehicle/sealed/modular/proc/get_part_at(x, y, slot)
	for(var/datum/vehicle_part/part in parts)
		if(part.x_offset == x && part.y_offset == y && part.slot == slot)
			return part

/obj/vehicle/sealed/modular/proc/get_parts_by_slot(slot)
	. = list()
	for(var/datum/vehicle_part/part in parts)
		if(part.slot == slot)
			. += part

/// Returns TRUE if the part was installed. The caller keeps ownership of parts that fail to install.
/obj/vehicle/sealed/modular/proc/install_part(datum/vehicle_part/part)
	if(!istype(part) || part.vehicle || !part.slot || (part in parts))
		return FALSE
	if(get_part_at(part.x_offset, part.y_offset, part.slot))
		return FALSE
	if(part.slot != VPART_SLOT_FRAME && !get_part_at(part.x_offset, part.y_offset, VPART_SLOT_FRAME))
		return FALSE
	parts += part
	part.on_install(src)
	SEND_SIGNAL(src, COMSIG_VEHICLE_PART_INSTALLED, part)
	recalculate_stats()
	return TRUE

/// Returns TRUE if the part was removed. Frames cannot be removed while other parts sit on them.
/obj/vehicle/sealed/modular/proc/remove_part(datum/vehicle_part/part, delete = FALSE)
	if(!(part in parts))
		return FALSE
	if(part.slot == VPART_SLOT_FRAME && length(get_parts_at(part.x_offset, part.y_offset)) > 1)
		return FALSE
	parts -= part
	part.on_remove(src)
	SEND_SIGNAL(src, COMSIG_VEHICLE_PART_REMOVED, part)
	recalculate_stats()
	if(delete)
		qdel(part)
	return TRUE

//Stats

/obj/vehicle/sealed/modular/proc/recalculate_stats()
	total_mass = 0
	total_power = 0
	functional_wheels = 0
	wheel_capacity = 0
	var/seat_count = 0
	var/driver_seat_count = 0
	for(var/datum/vehicle_part/part in parts)
		total_mass += part.get_mass()
		if(!part.is_functional())
			continue
		if(istype(part, /datum/vehicle_part/engine))
			var/datum/vehicle_part/engine/engine = part
			total_power += engine.get_rated_power()
		else if(istype(part, /datum/vehicle_part/wheel))
			var/datum/vehicle_part/wheel/wheel = part
			functional_wheels++
			wheel_capacity += wheel.max_load
		else if(istype(part, /datum/vehicle_part/seat))
			var/datum/vehicle_part/seat/seat = part
			seat_count++
			if(seat.is_driver_seat())
				driver_seat_count++
	max_occupants = seat_count
	max_drivers = driver_seat_count
	movedelay = calculate_movedelay()
	if(engine_on && !length(get_functional_engines()))
		stop_engine()
	SEND_SIGNAL(src, COMSIG_VEHICLE_STATS_UPDATED)

/obj/vehicle/sealed/modular/proc/calculate_movedelay()
	if(total_power <= 0 || total_mass <= 0)
		return VEHICLE_MAX_MOVEDELAY
	var/delay = VEHICLE_POWER_DELAY_CONSTANT / (total_power / total_mass)
	if(wheel_capacity > 0 && total_mass > wheel_capacity)
		delay *= total_mass / wheel_capacity
	return clamp(delay, VEHICLE_MIN_MOVEDELAY, VEHICLE_MAX_MOVEDELAY)

/obj/vehicle/sealed/modular/proc/get_functional_engines()
	. = list()
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.is_functional())
			. += engine

//Fuel

/obj/vehicle/sealed/modular/proc/get_fuel_amount(fuel_type)
	. = 0
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.fuel_type == fuel_type && tank.is_functional())
			. += tank.fuel_amount

/// Returns how much fuel was actually added.
/obj/vehicle/sealed/modular/proc/add_fuel(fuel_type, amount)
	. = 0
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(. >= amount)
			break
		. += tank.add_fuel(fuel_type, amount - .)
	if(.)
		recalculate_stats()

/// Returns how much fuel was actually drained.
/obj/vehicle/sealed/modular/proc/consume_fuel(fuel_type, amount)
	. = 0
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(. >= amount)
			break
		if(tank.fuel_type == fuel_type)
			. += tank.remove_fuel(amount - .)

/// Burns fuel for every working engine. Returns FALSE and stalls the engine if none could be fed.
/obj/vehicle/sealed/modular/proc/burn_fuel(seconds, per_move = FALSE)
	var/fed = FALSE
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		var/needed = per_move ? engine.fuel_per_move : engine.idle_fuel_rate * seconds
		if(consume_fuel(engine.fuel_type, needed) >= needed)
			fed = TRUE
	if(!fed)
		out_of_fuel()
	return fed

/obj/vehicle/sealed/modular/proc/out_of_fuel()
	if(!engine_on)
		return
	stop_engine()
	SEND_SIGNAL(src, COMSIG_VEHICLE_OUT_OF_FUEL)
	visible_message(span_warning("[src] sputters and dies."))

/obj/vehicle/sealed/modular/attackby(obj/item/I, mob/user, params)
	if(user.a_intent != INTENT_HARM)
		if(istype(I, /obj/item/reagent_containers) && try_refuel(I, user))
			return
		var/datum/vehicle_part/cargo/trunk = get_cargo_part()
		if(trunk && !is_occupant(user))
			if(trunk.insert(I, user))
				return
		else if(!trunk && istype(I, /obj/item/reagent_containers))
			to_chat(user, span_warning("[I] has nothing [src] can burn."))
			return
	return ..()

/obj/vehicle/sealed/modular/attack_hand(mob/user)
	if(user.a_intent == INTENT_HELP && !is_occupant(user))
		var/datum/vehicle_part/cargo/trunk = get_cargo_part()
		if(trunk?.open_for(user))
			return
	return ..()

/obj/vehicle/sealed/modular/proc/get_cargo_part()
	for(var/datum/vehicle_part/cargo/trunk in parts)
		if(trunk.is_functional())
			return trunk

/obj/vehicle/sealed/modular/proc/toggle_headlights()
	headlights_on = !headlights_on
	set_light(headlights_on ? headlight_range : 0)
	playsound(src, headlights_on ? 'sound/f13items/flashlight_on.ogg' : 'sound/f13items/flashlight_off.ogg', 25, TRUE)

/// Returns TRUE if the container held fuel for this vehicle (whether or not any fit).
/obj/vehicle/sealed/modular/proc/try_refuel(obj/item/reagent_containers/container, mob/user)
	var/list/fuel_types = list()
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		fuel_types |= tank.fuel_type
	for(var/fuel_type in fuel_types)
		var/available = container.reagents.get_reagent_amount(fuel_type)
		if(available <= 0)
			continue
		var/added = add_fuel(fuel_type, available)
		if(!added)
			to_chat(user, span_warning("[src]'s fuel tank is full."))
			return TRUE
		container.reagents.remove_reagent(fuel_type, added)
		to_chat(user, span_notice("You pour [round(added)] units of fuel into [src]."))
		return TRUE
	return FALSE

//Engine

/obj/vehicle/sealed/modular/proc/start_engine(mob/user)
	if(engine_on)
		return TRUE
	if(key_type && !is_key(inserted_key))
		to_chat(user, span_warning("[src] has no key inserted!"))
		return FALSE
	var/list/engines = get_functional_engines()
	if(!length(engines))
		to_chat(user, span_warning("[src] has no working engine."))
		return FALSE
	var/has_fuel = FALSE
	for(var/datum/vehicle_part/engine/engine in engines)
		if(get_fuel_amount(engine.fuel_type) > 0)
			has_fuel = TRUE
			break
	if(!has_fuel)
		to_chat(user, span_warning("[src] is out of fuel."))
		return FALSE
	engine_on = TRUE
	START_PROCESSING(SSobj, src)
	var/datum/vehicle_part/engine/lead_engine = engines[1]
	playsound(src, lead_engine.engine_sound, 75, TRUE)
	SEND_SIGNAL(src, COMSIG_VEHICLE_ENGINE_STARTED)
	return TRUE

/obj/vehicle/sealed/modular/proc/stop_engine()
	if(!engine_on)
		return
	engine_on = FALSE
	STOP_PROCESSING(SSobj, src)
	SEND_SIGNAL(src, COMSIG_VEHICLE_ENGINE_STOPPED)

/obj/vehicle/sealed/modular/process(wait)
	if(!engine_on)
		return PROCESS_KILL
	if(burn_fuel(wait * 0.1))
		recalculate_stats()

//Movement

/// Returns why the vehicle cannot move, or null if it can.
/obj/vehicle/sealed/modular/proc/get_drive_blocker()
	if(!engine_on)
		return "The engine is off."
	for(var/datum/vehicle_part/part in parts)
		if((part.part_flags & VPART_ESSENTIAL) && !part.is_functional())
			return "The [part.name] is broken."
	if(functional_wheels < min_functional_wheels)
		return "There aren't enough working wheels."

/obj/vehicle/sealed/modular/driver_move(mob/user, direction)
	var/blocker = get_drive_blocker()
	if(blocker)
		if(world.time > last_blocker_message + 20)
			last_blocker_message = world.time
			to_chat(user, span_warning(blocker))
		return FALSE
	return ..()

/obj/vehicle/sealed/modular/vehicle_move(direction)
	. = ..()
	if(!.)
		return
	burn_fuel(0, TRUE)
	var/list/engines = get_functional_engines()
	if(length(engines) && world.time > last_enginesound_time + 20)
		last_enginesound_time = world.time
		var/datum/vehicle_part/engine/lead_engine = engines[1]
		playsound(src, lead_engine.engine_sound, 100, TRUE)

//Seating

/obj/vehicle/sealed/modular/auto_assign_occupant_flags(mob/M)
	var/datum/vehicle_part/seat/chosen
	for(var/datum/vehicle_part/seat/seat in parts)
		if(!seat.is_functional() || !seat.is_free())
			continue
		if(!chosen || (seat.is_driver_seat() && !chosen.is_driver_seat()))
			chosen = seat
	if(!chosen)
		return
	chosen.seat_occupant(M)
	add_control_flags(M, chosen.control_flags)

/obj/vehicle/sealed/modular/after_remove_occupant(mob/M)
	. = ..()
	for(var/datum/vehicle_part/seat/seat in parts)
		if(seat.get_occupant() == M)
			seat.clear_occupant()

//Damage

/**
 * Picks the part a hit lands on. attack_dir is the world direction from the vehicle towards
 * the attacker. The outermost cell on that side is chosen, and inside it armor soaks the hit
 * before other parts, with the frame as the last thing left to damage.
 */
/obj/vehicle/sealed/modular/proc/get_exposed_part(attack_dir)
	if(!length(parts))
		return null
	var/local_dir = turn(attack_dir, dir2angle(dir))
	var/axis_x = 0
	var/axis_y = 0
	if(local_dir & EAST)
		axis_x = 1
	else if(local_dir & WEST)
		axis_x = -1
	if(local_dir & NORTH)
		axis_y = 1
	else if(local_dir & SOUTH)
		axis_y = -1
	var/best_score
	var/list/best_cells = list()
	for(var/datum/vehicle_part/part in parts)
		var/score = part.x_offset * axis_x + part.y_offset * axis_y
		if(isnull(best_score) || score > best_score)
			best_score = score
			best_cells = list()
		if(score == best_score)
			best_cells["[part.x_offset],[part.y_offset]"] = part
	var/datum/vehicle_part/anchor = best_cells[pick(best_cells)]
	var/list/stack = get_parts_at(anchor.x_offset, anchor.y_offset)
	var/list/armor_parts = list()
	var/list/inner_parts = list()
	var/datum/vehicle_part/frame
	for(var/datum/vehicle_part/part in stack)
		if(!part.is_functional())
			continue
		if(part.slot == VPART_SLOT_ARMOR)
			armor_parts += part
		else if(part.slot == VPART_SLOT_FRAME)
			frame = part
		else
			inner_parts += part
	if(length(armor_parts))
		return pick(armor_parts)
	if(length(inner_parts))
		return pick(inner_parts)
	return frame

/// Damages the part exposed on that side, returns the part that was hit.
/obj/vehicle/sealed/modular/proc/damage_part_from_direction(amount, attack_dir)
	var/datum/vehicle_part/target = get_exposed_part(attack_dir)
	target?.take_damage(amount)
	return target

/obj/vehicle/sealed/modular/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir, armour_penetration = 0, atom/attacked_by)
	. = ..()
	if(. && attack_dir)
		damage_part_from_direction(., attack_dir)

//Actions

/datum/action/vehicle/sealed/modular
	button_icon_state = "car_horn"

/datum/action/vehicle/sealed/modular/toggle_engine
	name = "Toggle Engine"
	desc = "Start or stop the engine."

/datum/action/vehicle/sealed/modular/toggle_engine/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(modular_vehicle.engine_on)
		modular_vehicle.stop_engine()
		to_chat(owner, span_notice("You switch off the engine."))
	else if(modular_vehicle.start_engine(owner))
		to_chat(owner, span_notice("You start the engine."))

/datum/action/vehicle/sealed/modular/horn
	name = "Horn"
	desc = "Honk."

/datum/action/vehicle/sealed/modular/horn/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(world.time < modular_vehicle.next_horn_time)
		return
	modular_vehicle.next_horn_time = world.time + 18
	playsound(modular_vehicle, modular_vehicle.horn_sound, 50, TRUE)

/datum/action/vehicle/sealed/modular/headlights
	name = "Toggle Headlights"
	desc = "Turn the headlights on or off."
	button_icon_state = "car_rtd"

/datum/action/vehicle/sealed/modular/headlights/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.toggle_headlights()
	to_chat(owner, span_notice("You switch the headlights [modular_vehicle.headlights_on ? "on" : "off"]."))
