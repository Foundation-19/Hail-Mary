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
	move_resist = MOVE_FORCE_VERY_STRONG
	move_force = MOVE_FORCE_VERY_STRONG
	pull_force = MOVE_FORCE_VERY_STRONG
	// Headlights are a beam that follows the way the vehicle faces, not a lantern
	light_system = MOVABLE_LIGHT_DIRECTIONAL
	light_on = FALSE
	/// Part types to install on spawn. Entries are either a type or list(type, x, y)
	var/list/starting_parts
	/// Dropped from starting_parts, so a variant can leave out a seat or trunk without repeating the whole list. Entries are an exact part type or list(type, x, y)
	var/list/skip_part_types
	/// Entries added after starting_parts, in the same format
	var/list/extra_parts
	var/list/datum/vehicle_part/parts
	var/total_mass = 0
	/// Part of total_mass that is the people aboard and what they wear
	var/occupant_mass = 0
	/// Whether every seat is roomy enough for somebody in power armor or of a large build
	var/roomy_cabin = FALSE
	var/total_power = 0
	var/functional_wheels = 0
	var/wheel_count = 0
	var/wheel_capacity = 0
	/// How much of each wheel's load rating this vehicle makes use of: light vehicles have flimsy axles, trucks heavy ones
	var/wheel_load_mult = 1
	var/load_warned = FALSE
	var/min_functional_wheels = 2
	var/engine_on = FALSE
	var/last_blocker_message = 0
	var/next_ram_time = 0
	/// Kind of wreck left behind. Recipes can ask for a specific kind of wreck.
	var/wreck_type = /obj/structure/vehicle_wreck
	/// Look of the wreck left behind when the vehicle is destroyed
	var/wreck_icon = 'icons/obj/structures/rubish.dmi'
	var/wreck_icon_state = "car_rubish17"
	/// Sound the horn action plays. No horn action is granted when null.
	var/horn_sound
	var/next_horn_time = 0
	/// Light range of the headlights. No headlight action is granted when 0.
	var/headlight_range = 0
	var/headlights_on = FALSE
	/// Pixel offset of the wreck, for vehicles with oversized sprites
	var/wreck_pixel_x = 0
	var/wreck_pixel_y = 0
	/// Trait a mob needs to take a driver's seat. Passengers need nothing.
	var/driver_trait
	/// Sound the siren action plays. No siren action is granted when null.
	var/siren_sound
	var/next_siren_time = 0
	/// Lets the driver move without turning to face where they go
	var/can_strafe = FALSE
	var/strafing = FALSE
	/// Long-range optics: the driver can zoom out, which holds the vehicle still, and a gunner's sight zooms out as far
	var/can_zoom = FALSE
	/// Whether the driver is zoomed out, which holds the vehicle still
	var/zoomed = FALSE
	/// Everybody inside who is zoomed out
	var/list/zoomers
	/// Lets the driver drop a smoke screen
	var/has_smoke = FALSE
	var/next_smoke_time = 0
	/// Lets the driver climb or descend a z-level. Landed vehicles crawl.
	var/can_land = FALSE
	var/landed = FALSE
	/// Aircraft that are shot down take their crew with them
	var/crash_on_destroy = FALSE
	/// The vehicle hitched behind this one, and the one this one is hitched behind
	var/obj/vehicle/sealed/modular/towing
	var/obj/vehicle/sealed/modular/towed_by
	/// The joints of the body, worked out from the part grid the first time they are wanted and forgotten when the parts change. See vehicle_rig.dm.
	var/list/rig
	/// Joints that sit somewhere other than the grid says, for sprites drawn differently: name = list(x, y)
	var/list/rig_overrides
	/// Where the middle of the sprite is, in pixels from the middle of the tile
	var/list/sprite_centre
	/// How many tiles long the body is. The home tile is the front of it and the rest trails behind along the nose. Worked out from the length of the part grid when null.
	var/body_tiles
	/// body_tiles, or the length of the part grid, kept until the parts change
	var/body_length
	/// Where the sprite is drawn before it is slid back along the body, remembered when the vehicle is made
	var/base_pixel_x
	var/base_pixel_y
	var/next_tail_warning = 0
	/// Set while the vehicle turns to its nose, so the sprite slides back along its body with the lean instead of jumping
	var/steering_to_nose = FALSE
	/// The wider view the driver has been given, who has it, and the timer that keeps it in step with the vehicle
	var/look_view
	var/datum/weakref/look_driver_ref
	var/look_timer
	/// Set while the vehicle takes the damage of running into something, which hits the bodywork and not the tyres
	var/body_impact = FALSE
	/// Whether the vehicle has a battery and electrics at all. Cleared on its own for rigs with nothing that uses one, like animal carts.
	var/uses_electrics = TRUE
	/// Battery fitted at the first engine that wants one, when the vehicle has none of its own
	var/default_battery = /datum/vehicle_part/battery
	/// What the weather does to the vehicle, remembered for a moment
	var/list/weather_effects
	var/weather_effects_time = 0
	/// Mean wear of the wheels, 0 to 1
	var/average_wheel_wear = 0
	/// Mean flatness of the working tyres, 0 (hard) to 1 (no air in them), which makes the vehicle drag
	var/average_deflation = 0
	/// Whether the vehicle is on fire, and for how many more seconds
	var/blazing = FALSE
	var/blaze_left = 0
	/// Seconds the cabin keeps baking its riders after a flame burst
	var/cook_left = 0
	/// How cooked the brakes are, 0 to 1. Cooked brakes bite less.
	var/brake_heat = 0
	var/brakes_warned = FALSE
	/// How worn the suspension is, 0 to 1. It is what holds the wheels to the road in a corner.
	var/suspension_wear = 0
	var/suspension_warned = FALSE
	var/next_rim_noise = 0
	var/next_shake_time = 0
	/// Whether the nitrous is flowing, when the lines are ready for the next charge, and the timer that shuts it off
	var/nitro_active = FALSE
	var/nitro_ready_at = 0
	var/nitro_timer
	/// The vehicle this one has hooked and the one that has hooked it, when the harpoon was fired, how long it holds, and the chain between them
	var/obj/vehicle/sealed/modular/hook_target
	var/obj/vehicle/sealed/modular/hooked_by
	var/harpoon_ready_at = 0
	var/harpoon_expires = 0
	var/harpoon_timer
	var/datum/beam/hook_chain

/obj/vehicle/sealed/modular/Initialize(mapload)
	. = ..()
	base_pixel_x = pixel_x
	base_pixel_y = pixel_y
	parts = list()
	for(var/entry in starting_parts)
		install_spec(entry, TRUE)
	for(var/entry in extra_parts)
		install_spec(entry, FALSE)
	install_default_battery()
	recalculate_stats()
	apply_body_shift(0)
	refresh_light_offset()

/// Builds and installs one starting_parts entry
/obj/vehicle/sealed/modular/proc/install_spec(entry, skippable)
	var/part_type = entry
	var/part_x = 0
	var/part_y = 0
	if(islist(entry))
		var/list/spec = entry
		part_type = spec[1]
		part_x = length(spec) >= 2 ? spec[2] : 0
		part_y = length(spec) >= 3 ? spec[3] : 0
	if(skippable && is_part_skipped(part_type, part_x, part_y))
		return
	var/datum/vehicle_part/part = new part_type(part_x, part_y)
	if(!install_part(part))
		stack_trace("[type] could not install starting part [part_type] at [part_x],[part_y]")
		qdel(part)

/// A skip entry is either a part type, which skips every part of that exact type, or list(type, x, y), which skips only that cell.
/obj/vehicle/sealed/modular/proc/is_part_skipped(part_type, part_x, part_y)
	for(var/skip in skip_part_types)
		if(!islist(skip))
			if(skip == part_type)
				return TRUE
			continue
		var/list/spec = skip
		if(spec[1] == part_type && spec[2] == part_x && spec[3] == part_y)
			return TRUE
	return FALSE

/obj/vehicle/sealed/modular/Destroy()
	STOP_PROCESSING(SSobj, src)
	release_look_view(look_driver_ref?.resolve())
	look_driver_ref = null
	if(look_timer)
		deltimer(look_timer)
		look_timer = null
	if(coast_timer)
		deltimer(coast_timer)
		coast_timer = null
	if(nitro_timer)
		deltimer(nitro_timer)
		nitro_timer = null
	if(control_refresh_timer)
		deltimer(control_refresh_timer)
		control_refresh_timer = null
	release_harpoon(TRUE)
	hooked_by?.release_harpoon()
	stop_towing(TRUE)
	towed_by?.stop_towing(TRUE)
	for(var/mob/living/pusher as anything in pushers?.Copy())
		drop_pusher(pusher)
	pushers = null
	push_signs = null
	push_walkers = null
	jump_lead_ref = null
	clear_body_blockers()
	for(var/datum/vehicle_part/part in parts)
		part.on_vehicle_destroy(src)
	. = ..()
	QDEL_LIST(parts)
	zoomers = null
	weapon_choice = null
	recent_attackers = null

/obj/vehicle/sealed/modular/generate_actions()
	. = ..()
	initialize_passenger_action_type(/datum/action/vehicle/sealed/modular/console)
	initialize_passenger_action_type(/datum/action/vehicle/sealed/modular/seatbelt)
	initialize_controller_action_type(/datum/action/vehicle/sealed/modular/toggle_engine, VEHICLE_CONTROL_DRIVE)
	if(key_type)
		initialize_controller_action_type(/datum/action/vehicle/sealed/remove_key, VEHICLE_CONTROL_DRIVE)
	if(has_transmission)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/shift_up, VEHICLE_CONTROL_DRIVE)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/shift_down, VEHICLE_CONTROL_DRIVE)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/rev, VEHICLE_CONTROL_DRIVE)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/cruise, VEHICLE_CONTROL_DRIVE)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/handbrake, VEHICLE_CONTROL_DRIVE)
		if(drive_layout == VDRIVE_4WD)
			initialize_controller_action_type(/datum/action/vehicle/sealed/modular/four_wheel, VEHICLE_CONTROL_DRIVE)
		if(has_diff_lock)
			initialize_controller_action_type(/datum/action/vehicle/sealed/modular/diff_lock, VEHICLE_CONTROL_DRIVE)
	if(horn_sound)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/horn, VEHICLE_CONTROL_DRIVE)
	if(headlight_range || starting_parts_include(/datum/vehicle_part/tool/floodlight))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/headlights, VEHICLE_CONTROL_DRIVE)
	if(siren_sound)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/siren, VEHICLE_CONTROL_DRIVE)
	if(can_strafe)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/strafe, VEHICLE_CONTROL_DRIVE)
	if(can_zoom)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/zoom, VEHICLE_CONTROL_DRIVE)
	if(has_smoke)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/smoke, VEHICLE_CONTROL_DRIVE)
	if(can_land)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/landing, VEHICLE_CONTROL_DRIVE)
	if(starting_parts_include(/datum/vehicle_part/door))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/doors, VEHICLE_CONTROL_DRIVE)
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/locks, VEHICLE_CONTROL_DRIVE)
	if(starting_parts_include(/datum/vehicle_part/window))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/windows, VEHICLE_CONTROL_DRIVE)
	if(starting_parts_include(/datum/vehicle_part/cargo) || starting_parts_include(/datum/vehicle_part/tool/hazard_rack))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/hazard, VEHICLE_CONTROL_DRIVE)
	if(starting_parts_include(/datum/vehicle_part/hitch))
		initialize_controller_action_type(/datum/action/vehicle/sealed/modular/hitch, VEHICLE_CONTROL_DRIVE)

/obj/vehicle/sealed/modular/examine(mob/user)
	. = ..()
	if(!length(parts))
		return
	if(get_functional_engines().len)
		. += span_notice("The engine is [engine_on ? "running" : "off"].")
		var/gear_text = describe_gear()
		if(gear_text)
			. += gear_text
		for(var/datum/vehicle_part/engine/engine in get_functional_engines())
			var/status = engine.get_status_text()
			if(status)
				. += span_notice("The [engine.name] looks [status].")
		var/list/fuel_names = list()
		for(var/fuel_type in get_usable_fuels())
			var/datum/vehicle_fuel/fuel = get_vehicle_fuel(fuel_type)
			if(fuel)
				fuel_names += fuel.name
		if(length(fuel_names))
			. += span_notice("It burns [english_list(fuel_names, and_text = " or ")]. A container held in <b>grab intent</b> can siphon it out.")
	else
		. += span_warning("It has no working engine.")
	for(var/datum/vehicle_part/engine/animal/animals in parts)
		. += span_notice("It is pulled by [animals.name], who can be fed.")
		break
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		if(engine.get_integrity_ratio() < VEHICLE_DAMAGE_SMOKE_FRACTION)
			. += span_warning("The [engine.name] looks badly damaged.")
			break
	if(towing)
		. += span_notice("It is hauling [towing].")
	if(towed_by)
		. += span_notice("It is hitched to [towed_by].")
	if(uses_electrics)
		if(get_battery_capacity())
			. += span_notice("The battery is [round(get_battery_charge() / get_battery_capacity() * 100)]% charged.")
			if(!has_ignition_power() && !engine_on)
				. += span_warning("The battery is flat. [get_flat_battery_advice()].")
		else
			. += span_warning("It has no working battery.")
	var/list/weather = get_weather_effects()
	if(length(weather["names"]))
		. += span_warning("It is being hammered by the [english_list(weather["names"])].")
	var/list/conditions = list()
	for(var/datum/vehicle_part/part in parts)
		if(part.slot != VPART_SLOT_FRAME)
			conditions += part.get_condition_text()
	if(length(conditions))
		. += span_notice("Parts: [conditions.Join(", ")].")
	if(wheel_count > functional_wheels)
		. += span_warning("[wheel_count - functional_wheels] of its wheels [wheel_count - functional_wheels == 1 ? "is" : "are"] broken.")
	var/flat_tyres = count_flat_tyres()
	if(flat_tyres)
		. += span_warning("[flat_tyres] of its tyres [flat_tyres == 1 ? "is" : "are"] flat or leaking. <b>Sticky tape</b> patches one for a while; a <b>crowbar</b> and a new tire replace it, or bolt on a spare wheel.")
	. += describe_cabin()
	. += describe_hazards()
	. += describe_armor()
	if(occupant_amount() && !is_occupant(user))
		. += describe_occupants(user)
	. += describe_service(user)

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

/// Returns TRUE if the part was removed. Frames cannot be removed while other parts sit on them, unless forced.
/obj/vehicle/sealed/modular/proc/remove_part(datum/vehicle_part/part, delete = FALSE, force = FALSE)
	if(!(part in parts))
		return FALSE
	if(!force && part.slot == VPART_SLOT_FRAME && length(get_parts_at(part.x_offset, part.y_offset)) > 1)
		return FALSE
	parts -= part
	part.on_remove(src)
	SEND_SIGNAL(src, COMSIG_VEHICLE_PART_REMOVED, part)
	recalculate_stats()
	if(delete)
		qdel(part)
	return TRUE

/**
 * Finds where a part could be fitted: a free spot on a frame, or failing that a broken (or flat) part of
 * the same slot to swap out, the worst one when there are several. Frames can only replace broken frames.
 * Returns list(x, y, replaced_part) or null when there is nowhere to put it.
 */
/obj/vehicle/sealed/modular/proc/find_install_spot(datum/vehicle_part/part)
	var/list/frames = get_parts_by_slot(VPART_SLOT_FRAME)
	if(part.slot == VPART_SLOT_FRAME)
		for(var/datum/vehicle_part/frame in frames)
			if(!frame.is_functional())
				return list(frame.x_offset, frame.y_offset, frame)
		return null
	var/cabin_part = part.slot == VPART_SLOT_DOOR || part.slot == VPART_SLOT_WINDOW
	if(cabin_part)
		// Doors and windows belong on the cells people sit in
		for(var/datum/vehicle_part/frame in frames)
			if(!get_part_at(frame.x_offset, frame.y_offset, part.slot) && get_part_at(frame.x_offset, frame.y_offset, VPART_SLOT_SEAT))
				return list(frame.x_offset, frame.y_offset, null)
	var/list/placed
	if(part.slot == VPART_SLOT_ARMOR)
		placed = find_armor_spot()
	else if(istype(part, /datum/vehicle_part/guard))
		// A guard is only any use over the part it covers, so it never goes anywhere else
		placed = find_guard_spot(part)
	if(placed)
		return placed
	if(!istype(part, /datum/vehicle_part/guard))
		for(var/datum/vehicle_part/frame in frames)
			if(!get_part_at(frame.x_offset, frame.y_offset, part.slot))
				return list(frame.x_offset, frame.y_offset, null)
	var/list/worst_spot
	var/worst_urgency = -1
	for(var/datum/vehicle_part/frame in frames)
		var/datum/vehicle_part/existing = get_part_at(frame.x_offset, frame.y_offset, part.slot)
		if(!existing || !existing.needs_swap())
			continue
		var/urgency = existing.get_swap_urgency()
		if(urgency > worst_urgency)
			worst_urgency = urgency
			worst_spot = list(frame.x_offset, frame.y_offset, existing)
	return worst_spot

/**
 * Fits a part into the spot find_install_spot picked. A part that gets swapped out is returned
 * so the caller can hand it back to the player. Returns FALSE if nothing could be fitted.
 */
/obj/vehicle/sealed/modular/proc/fit_part(datum/vehicle_part/part)
	var/list/spot = find_install_spot(part)
	if(!spot)
		return FALSE
	var/datum/vehicle_part/replaced = spot[3]
	if(replaced)
		remove_part(replaced, FALSE, TRUE)
	part.x_offset = spot[1]
	part.y_offset = spot[2]
	if(!install_part(part))
		if(replaced)
			install_part(replaced)
		return FALSE
	return replaced || TRUE

//Stats

/obj/vehicle/sealed/modular/proc/recalculate_stats()
	rig = null
	body_length = null
	total_mass = 0
	total_power = 0
	functional_wheels = 0
	wheel_count = 0
	wheel_capacity = 0
	var/seat_count = 0
	var/driver_seat_count = 0
	var/wheel_wear = 0
	var/wheel_deflation = 0
	for(var/datum/vehicle_part/part in parts)
		total_mass += part.get_mass()
		if(istype(part, /datum/vehicle_part/wheel))
			var/datum/vehicle_part/wheel/tyre = part
			wheel_count++
			wheel_wear += part.get_wear_ratio()
			wheel_deflation += tyre.get_deflation()
		if(!part.is_functional())
			continue
		if(istype(part, /datum/vehicle_part/engine))
			var/datum/vehicle_part/engine/engine = part
			engine.select_fuel()
			total_power += engine.get_rated_power()
		else if(istype(part, /datum/vehicle_part/wheel))
			var/datum/vehicle_part/wheel/wheel = part
			functional_wheels++
			wheel_capacity += wheel.max_load * wheel_load_mult
		else if(istype(part, /datum/vehicle_part/seat))
			var/datum/vehicle_part/seat/seat = part
			seat_count++
			if(seat.is_driver_seat())
				driver_seat_count++
	max_occupants = seat_count
	max_drivers = driver_seat_count
	occupant_mass = 0
	for(var/mob/living/rider in occupants)
		occupant_mass += get_occupant_mass(rider)
	total_mass += occupant_mass
	average_wheel_wear = wheel_count ? wheel_wear / wheel_count : 0
	average_deflation = functional_wheels ? wheel_deflation / functional_wheels : 0
	if(towing && !QDELETED(towing))
		total_mass += towing.total_mass
	movedelay = calculate_movedelay()
	accel_rate = calculate_accel()
	if(engine_on && !length(get_functional_engines()))
		stop_engine()
	update_enclosure()
	refresh_headlights()
	check_wear_notices()
	check_load_warning()
	SEND_SIGNAL(src, COMSIG_VEHICLE_STATS_UPDATED)

/// How much of what its wheels are rated for the vehicle weighs, 1 being exactly that much
/obj/vehicle/sealed/modular/proc/get_load_ratio()
	return wheel_capacity > 0 ? total_mass / wheel_capacity : 0

/// How much faster than usual a heavy load wears the tyres, brakes and suspension: 1 until the load is a good part of what the wheels are rated for
/obj/vehicle/sealed/modular/proc/get_load_strain()
	return min(1 + max(0, get_load_ratio() - VEHICLE_LOAD_STRAIN_START) * VEHICLE_LOAD_STRAIN, VEHICLE_LOAD_STRAIN_MAX)

/// Tells the driver once when the wheels are carrying more than they are rated for, and again after the load has gone down
/obj/vehicle/sealed/modular/proc/check_load_warning()
	var/ratio = get_load_ratio()
	if(ratio > 1 && !load_warned)
		load_warned = TRUE
		tell_driver(span_warning("[src] is overloaded. It labours and the tyres, brakes and suspension take a beating."))
	else if(ratio < 0.9)
		load_warned = FALSE

/obj/vehicle/sealed/modular/proc/calculate_movedelay()
	if(total_power <= 0 || total_mass <= 0)
		return VEHICLE_MAX_MOVEDELAY
	var/delay = VEHICLE_POWER_DELAY_CONSTANT / (total_power / total_mass)
	if(landed)
		delay *= VEHICLE_LANDED_SLOWDOWN
	if(wheel_capacity > 0 && total_mass > wheel_capacity)
		delay *= total_mass / wheel_capacity
	// Each broken wheel drags the whole vehicle
	if(functional_wheels > 0 && wheel_count > functional_wheels)
		delay *= wheel_count / functional_wheels
	// Bald tyres roll hard
	delay *= 1 + average_wheel_wear * VEHICLE_WEAR_ROLLING_DRAG
	// Flat ones roll harder still
	delay *= 1 + average_deflation * VEHICLE_FLAT_DRAG
	if(nitro_active)
		delay /= VEHICLE_NITRO_SPEED
	if(hooked_by)
		delay *= VEHICLE_HARPOON_DRAG
	if(hook_target)
		delay *= VEHICLE_HARPOON_PULL_DRAG
	return clamp(delay, VEHICLE_MIN_MOVEDELAY, VEHICLE_MAX_MOVEDELAY)

/obj/vehicle/sealed/modular/proc/get_functional_engines()
	RETURN_TYPE(/list)
	. = list()
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.is_functional())
			. += engine

//Fuel

/obj/vehicle/sealed/modular/proc/get_fuel_amount(fuel_type)
	. = 0
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.is_functional())
			. += tank.get_fuel(fuel_type)

/// Every reagent some engine on the vehicle can burn
/obj/vehicle/sealed/modular/proc/get_usable_fuels()
	. = list()
	for(var/datum/vehicle_part/engine/engine in parts)
		. |= engine.fuel_types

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
		. += tank.remove_fuel(amount - ., fuel_type)

/**
 * Runs every working engine for a stretch of time, or for one tile when per_move is set.
 * Returns FALSE and stalls the vehicle if no engine could be fed.
 */
/obj/vehicle/sealed/modular/proc/burn_fuel(seconds, per_move = FALSE)
	var/fed = FALSE
	var/datum/vehicle_part/engine/stalled
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		if(engine.run_cycle(seconds, per_move))
			fed = TRUE
		else
			stalled ||= engine
	if(!fed)
		out_of_fuel(stalled)
	return fed

/obj/vehicle/sealed/modular/proc/out_of_fuel(datum/vehicle_part/engine/stalled)
	if(!engine_on)
		return
	stop_engine()
	SEND_SIGNAL(src, COMSIG_VEHICLE_OUT_OF_FUEL)
	visible_message(span_warning("[src] [stalled ? stalled.get_stall_text() : "sputters and dies"]."))

//Maintenance

/obj/vehicle/sealed/modular/attackby(obj/item/I, mob/user, params)
	if(user.a_intent == INTENT_HARM)
		return ..()
	if(I.tool_behaviour in list(TOOL_WELDER, TOOL_WRENCH, TOOL_SCREWDRIVER, TOOL_WIRECUTTER, TOOL_CROWBAR, TOOL_MULTITOOL))
		do_tool_job(I, user)
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/vehicle_field_kit))
		field_fix_with(I, user)
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/stack/sticky_tape) && patch_tyre_with(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/stack/medical) && tend_animals_with(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/stack/sheet/metal) || istype(I, /obj/item/stack/sheet/plasteel))
		patch_plating_with(I, user)
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/stock_parts/cell) && user.a_intent != INTENT_GRAB)
		charge_from_cell(I, user)
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/stack/cable_coil) && (bonnet_open || !has_bonnet()))
		use_jump_leads(I, user)
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/vehicle_part))
		bolt_on(I, user)
		return STOP_ATTACK_PROC_CHAIN
	if(user.a_intent == INTENT_GRAB && try_load_ammo_rack(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(try_load_hardpoint(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(try_load_special(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(try_load_rack(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(try_load_nitro(I, user))
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/fuel_nozzle))
		var/obj/item/fuel_nozzle/nozzle = I
		nozzle.pump_into_vehicle(src, user)
		return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/reagent_containers))
		var/obj/item/reagent_containers/container = I
		if(user.a_intent == INTENT_GRAB && siphon_fuel(container, user))
			return STOP_ATTACK_PROC_CHAIN
		if(try_fill_fluids(container, user))
			return STOP_ATTACK_PROC_CHAIN
		if(try_refuel(container, user))
			return STOP_ATTACK_PROC_CHAIN
	if(istype(I, /obj/item/reagent_containers/food/snacks) && try_feed_animals(I, user))
		return STOP_ATTACK_PROC_CHAIN
	var/datum/vehicle_part/cargo/trunk = get_cargo_part()
	if(trunk && !is_occupant(user) && trunk.insert(I, user))
		return STOP_ATTACK_PROC_CHAIN
	return ..()

/// Bolts a loose part onto the vehicle, swapping out a broken part of the same kind if the slots are full.
/obj/vehicle/sealed/modular/proc/bolt_on(obj/item/vehicle_part/item, mob/user)
	if(!item.part)
		return FALSE
	if(is_occupant(user))
		to_chat(user, span_warning("You can't work on [src] from the inside."))
		return FALSE
	var/list/spot = find_install_spot(item.part)
	if(!spot)
		to_chat(user, span_warning("There is nowhere on [src] to fit [item]."))
		return FALSE
	user.visible_message(span_notice("[user] starts fitting [item] onto [src]."), span_notice("You start fitting [item] onto [src]."))
	if(!do_after(user, 30, target = src) || QDELETED(item) || !item.part)
		return FALSE
	if(!user.transferItemToLoc(item, src))
		return FALSE
	var/datum/vehicle_part/fitted = item.part
	item.part = null
	var/result = fit_part(fitted)
	if(!result)
		item.part = fitted
		item.forceMove(drop_location())
		to_chat(user, span_warning("[item] doesn't fit onto [src] any more."))
		return FALSE
	if(istype(result, /datum/vehicle_part))
		var/datum/vehicle_part/old_part = result
		var/swap_state = old_part.is_functional() ? "flat" : "broken"
		var/obj/item/vehicle_part/old_item = old_part.create_item(drop_location())
		to_chat(user, span_notice("You swap out the [swap_state] [old_item.name]."))
	qdel(item)
	to_chat(user, span_notice("You fit [fitted.name] onto [src]."))
	return TRUE

//Weapons

/obj/vehicle/sealed/modular/proc/try_load_hardpoint(obj/item/I, mob/user)
	for(var/datum/vehicle_part/hardpoint/weapon in parts)
		if(weapon.reload(I, user))
			return TRUE
	return FALSE

/// Fires every working hardpoint at the target for a gunner clicking from inside. Returns TRUE if the click was used.
/// Somebody inside can click at things outside to shoot them. Their reach stops at the bodywork, so this only opens up the ranged click.
/obj/vehicle/sealed/modular/AllowClick()
	return TRUE

/obj/vehicle/sealed/modular/proc/gunner_click(mob/user, atom/target, params)
	if(!(occupants[user] & VEHICLE_CONTROL_EQUIPMENT))
		return FALSE
	// Only what is out in the world is shot at. What the gunner carries, and anybody or anything else inside, is clicked as usual.
	if(target == src || (!isturf(target) && !isturf(target.loc)))
		return FALSE
	var/fired = FALSE
	var/out_of_arc = FALSE
	var/list/weapons = get_selected_weapons(user)
	for(var/datum/vehicle_part/hardpoint/weapon as anything in weapons)
		if(!weapon.can_reach(target))
			out_of_arc = TRUE
			continue
		fired = weapon.fire(user, target, params) || fired
	if(out_of_arc && !fired && world.time >= last_arc_warning + 10)
		last_arc_warning = world.time
		to_chat(user, span_warning("Nothing you have picked can swing round to aim there. It covers: [get_arc_summary(weapons)]."))
	return TRUE

/// The directions these guns cover, or all the ones a gunner aims, in words
/obj/vehicle/sealed/modular/proc/get_arc_summary(list/weapons)
	var/list/labels = list()
	for(var/datum/vehicle_part/hardpoint/weapon as anything in weapons || get_manual_weapons())
		labels |= weapon.get_aim_label()
	return length(labels) ? english_list(labels) : "nothing"

//Wreckage

/**
 * Turns the vehicle into a wreck. Working parts come out at half condition at best, broken parts
 * mostly don't survive, and frames are only recovered once everything on them is gone.
 */
/obj/vehicle/sealed/modular/proc/create_wreck()
	var/burning = leaves_burning_wreck()
	DumpMobs()
	for(var/datum/vehicle_part/part in parts)
		part.on_vehicle_destroy(src)
	var/obj/structure/vehicle_wreck/wreck = new wreck_type(drop_location())
	wreck.name = "wrecked [initial(name)]"
	wreck.icon = wreck_icon
	wreck.icon_state = wreck_icon_state
	wreck.dir = dir
	wreck.pixel_x = wreck_pixel_x
	wreck.pixel_y = wreck_pixel_y
	var/list/removal_order = list()
	for(var/datum/vehicle_part/part in parts)
		if(part.slot != VPART_SLOT_FRAME)
			removal_order += part
	removal_order += get_parts_by_slot(VPART_SLOT_FRAME)
	for(var/datum/vehicle_part/part in removal_order)
		var/keep = TRUE
		if(!part.is_functional())
			keep = prob(VEHICLE_SALVAGE_BROKEN_CHANCE)
		var/was_functional = part.is_functional()
		if(!remove_part(part, FALSE, TRUE))
			continue
		if(!keep)
			qdel(part)
			continue
		if(was_functional)
			part.integrity = min(part.integrity, max(1, round(part.max_integrity * VEHICLE_SALVAGE_INTEGRITY)))
		else
			part.integrity = 0
		wreck.add_salvage(part)
	if(!length(wreck.get_salvage()))
		qdel(wreck)
	else if(burning)
		wreck.start_burning()
	return wreck

/obj/vehicle/sealed/modular/deconstruct(disassembled = TRUE)
	if(!disassembled && !QDELETED(src))
		create_wreck()
	return ..()

/obj/vehicle/sealed/modular/obj_destruction(damage_flag)
	if(!crash_on_destroy)
		return ..()
	for(var/mob/living/crew in occupants.Copy())
		to_chat(crew, span_brass("[src] is going to crash!"))
		mob_exit(crew, TRUE)
		crew.dust()
	playsound(src, 'sound/f13machines/vertibird_crash.ogg', 100, FALSE)
	visible_message(span_userdanger("[src]'s reactor has gone critical, it's going to blow!"))
	explosion(get_turf(src))
	return ..()

/obj/vehicle/sealed/modular/attack_hand(mob/user)
	if(user.a_intent == INTENT_GRAB && !is_occupant(user) && hitch_by_hand(user))
		return
	if(user.a_intent == INTENT_HELP && !is_occupant(user))
		var/datum/vehicle_part/cargo/trunk = get_cargo_part()
		if(trunk?.open_for(user))
			return
	return ..()

/obj/vehicle/sealed/modular/proc/get_cargo_part()
	RETURN_TYPE(/datum/vehicle_part/cargo)
	for(var/datum/vehicle_part/cargo/trunk in parts)
		if(trunk.is_functional())
			return trunk

/// Why this vehicle can't be taken apart by a recipe right now, or null if it can. Taking it apart destroys whatever is inside.
/obj/vehicle/sealed/modular/proc/get_consume_blocker()
	if(occupant_amount())
		return "Everyone has to get out of [src] first."
	for(var/datum/vehicle_part/cargo/trunk in parts)
		if(length(trunk.holder?.contents))
			return "Empty the trunk of [src] first."

/// A vehicle handed to a recipe as a part is converted, not dismantled: its wear and fuel carry over and it is consumed.
/obj/vehicle/sealed/modular/CheckParts(list/parts_list, datum/crafting_recipe/R)
	for(var/obj/vehicle/sealed/modular/old in parts_list)
		parts_list -= old
		inherit_condition(old)
		qdel(old)
	return ..()

/obj/vehicle/sealed/modular/proc/inherit_condition(obj/vehicle/sealed/modular/old)
	obj_integrity = clamp(round(max_integrity * old.obj_integrity / old.max_integrity), 1, max_integrity)
	suspension_wear = old.suspension_wear
	for(var/datum/vehicle_part/part in parts)
		var/datum/vehicle_part/match = 		old.get_part_at(part.x_offset, part.y_offset, part.slot)
		if(!match || match.type != part.type)
			continue
		part.integrity = clamp(round(part.max_integrity * match.get_integrity_ratio()), 0, part.max_integrity)
		part.wear = match.wear
		if(istype(part, /datum/vehicle_part/engine))
			var/datum/vehicle_part/engine/motor = part
			var/datum/vehicle_part/engine/old_motor = match
			motor.oil_level = old_motor.oil_level
			motor.oil_quality = old_motor.oil_quality
			motor.coolant = old_motor.coolant
			motor.antifreeze_mix = old_motor.antifreeze_mix
			motor.seized = old_motor.seized
		if(istype(part, /datum/vehicle_part/wheel))
			var/datum/vehicle_part/wheel/tyre = part
			var/datum/vehicle_part/wheel/old_tyre = match
			tyre.pressure = old_tyre.pressure
			tyre.leak = old_tyre.leak
		if(istype(part, /datum/vehicle_part/armor))
			var/datum/vehicle_part/armor/plating = part
			var/datum/vehicle_part/armor/old_plating = match
			plating.dents = old_plating.dents
		if(istype(part, /datum/vehicle_part/battery))
			var/datum/vehicle_part/battery/battery = part
			var/datum/vehicle_part/battery/old_battery = match
			battery.charge = clamp(old_battery.charge, 0, battery.max_charge)
		if(istype(part, /datum/vehicle_part/fuel_tank))
			var/datum/vehicle_part/fuel_tank/tank = part
			var/datum/vehicle_part/fuel_tank/old_tank = match
			tank.drain()
			for(var/fuel_type in old_tank.fuel_stock)
				tank.add_fuel(fuel_type, old_tank.fuel_stock[fuel_type], TRUE)
	recalculate_stats()

/obj/vehicle/sealed/modular/proc/toggle_headlights()
	if(!headlights_on && uses_electrics && get_battery_charge() <= 0)
		tell_occupants(span_warning("The headlights stay dark: the battery is flat."))
		return
	headlights_on = !headlights_on
	refresh_headlights()
	update_processing()
	playsound(src, headlights_on ? 'sound/f13items/flashlight_on.ogg' : 'sound/f13items/flashlight_off.ogg', 25, TRUE)

//Abilities

/obj/vehicle/sealed/modular/proc/toggle_strafe()
	strafing = !strafing
	return strafing

/// Zooms an occupant's view out or back in. A driver zoomed out can't drive; a gunner looking through the sight doesn't hold
/// the vehicle up, and sees as far as the pilot only on a vehicle with long-range optics.
/obj/vehicle/sealed/modular/proc/set_zoom(mob/M, enable)
	if(enable)
		LAZYOR(zoomers, M)
	else
		LAZYREMOVE(zoomers, M)
	zoomed = FALSE
	for(var/mob/zoomer as anything in zoomers)
		if(is_driver(zoomer))
			zoomed = TRUE
			break
	if(!M.client)
		return
	M.client.change_view(enable ? get_zoom_view(M) : CONFIG_GET(string/default_view))
	if(enable)
		SEND_SOUND(M, sound('sound/mecha/imag_enh.ogg', volume = 50))

/obj/vehicle/sealed/modular/proc/is_zoomed(mob/M)
	return !!(LAZYFIND(zoomers, M))

/// How far an occupant sees when zoomed out
/obj/vehicle/sealed/modular/proc/get_zoom_view(mob/M)
	return (can_zoom || is_driver(M)) ? VEHICLE_ZOOM_VIEW : VEHICLE_SIGHT_VIEW

/obj/vehicle/sealed/modular/proc/release_smoke()
	if(world.time < next_smoke_time)
		return FALSE
	next_smoke_time = world.time + VEHICLE_SMOKE_COOLDOWN
	var/datum/effect_system/smoke_spread/smoke = new
	smoke.set_up(3, src)
	smoke.start()
	return TRUE

/// Climbs or descends a z-level. Returns FALSE if there is no open air to move into.
/obj/vehicle/sealed/modular/proc/toggle_landing(mob/user)
	var/going_down = !landed
	var/turf/destination = going_down ? SSmapping.get_turf_below(src) : SSmapping.get_turf_above(src)
	var/move_dir = going_down ? DOWN : UP
	if(!destination || !canZMove(move_dir, get_turf(src), destination) || !canZMove(going_down ? UP : DOWN, destination, get_turf(src)))
		to_chat(user, span_warning("There is no open space to [going_down ? "land" : "take off"]."))
		return FALSE
	if(!do_after(user, 15, target = src))
		return FALSE
	zMove(move_dir, destination)
	landed = going_down
	recalculate_stats()
	to_chat(user, span_notice((landed ? "You land." : "You take off.")))
	return TRUE

/// Returns TRUE if the container held fuel for this vehicle (whether or not any fit).
/obj/vehicle/sealed/modular/proc/try_refuel(obj/item/reagent_containers/container, mob/user)
	var/found = FALSE
	for(var/fuel_type in get_usable_fuels())
		var/available = container.reagents.get_reagent_amount(fuel_type)
		if(available <= 0)
			continue
		found = TRUE
		var/added = add_fuel(fuel_type, available)
		if(!added)
			to_chat(user, span_warning("[src]'s fuel tank is full."))
			return TRUE
		container.reagents.remove_reagent(fuel_type, added)
		var/datum/vehicle_fuel/fuel = get_vehicle_fuel(fuel_type)
		to_chat(user, span_notice("You pour [round(added)] units of [fuel.name] into [src]."))
	return found

/// Feeds the vehicle's draft animals. Returns TRUE if it had animals and the item was food for them.
/obj/vehicle/sealed/modular/proc/try_feed_animals(obj/item/reagent_containers/food/snacks/food, mob/user)
	for(var/datum/vehicle_part/engine/animal/animals in parts)
		if(animals.is_functional() && animals.feed(food, user))
			return TRUE
	return FALSE

/**
 * Draws fuel out of the tanks into an open container. Returns TRUE if the container was dealt with,
 * so that a container with nothing to siphon into still falls through to the other interactions.
 */
/obj/vehicle/sealed/modular/proc/siphon_fuel(obj/item/reagent_containers/container, mob/user)
	var/list/tanks = list()
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		if(tank.is_functional() && tank.fuel_amount > 0)
			tanks += tank
	if(!length(tanks))
		return FALSE
	if(is_occupant(user))
		to_chat(user, span_warning("You can't reach the fuel tank from the inside."))
		return TRUE
	if(engine_on)
		to_chat(user, span_warning("Switch the engine off before you siphon [src]'s fuel."))
		return TRUE
	if(!container.is_refillable())
		to_chat(user, span_warning("[container] is closed."))
		return TRUE
	if(container.reagents.total_volume >= container.reagents.maximum_volume)
		to_chat(user, span_warning("[container] is full."))
		return TRUE
	user.visible_message(span_notice("[user] starts siphoning fuel out of [src]."), span_notice("You start siphoning fuel out of [src]."))
	if(!do_after(user, 40, target = src) || engine_on || QDELETED(container))
		return TRUE
	var/space = container.reagents.maximum_volume - container.reagents.total_volume
	var/drawn = 0
	for(var/datum/vehicle_part/fuel_tank/tank in tanks)
		for(var/fuel_type in tank.fuel_stock.Copy())
			if(space <= 0)
				break
			var/taken = tank.remove_fuel(space, fuel_type)
			if(taken <= 0)
				continue
			container.reagents.add_reagent(fuel_type, taken)
			space -= taken
			drawn += taken
	if(drawn <= 0)
		to_chat(user, span_warning("There is nothing left to siphon."))
		return TRUE
	recalculate_stats()
	to_chat(user, span_notice("You siphon [round(drawn)] units of fuel into [container]."))
	return TRUE

//Engine

/obj/vehicle/sealed/modular/proc/start_engine(mob/user)
	if(engine_on)
		return TRUE
	if(towed_by)
		to_chat(user, span_warning("[src] is hitched to [towed_by]."))
		return FALSE
	if(key_type && !is_key(inserted_key))
		to_chat(user, span_warning("[src] has no key inserted!"))
		return FALSE
	var/list/engines = get_functional_engines()
	if(!length(engines))
		for(var/datum/vehicle_part/engine/stuck in parts)
			if(stuck.seized)
				to_chat(user, span_warning("The starter groans against [src]'s [stuck.name], but it is seized solid. It needs rebuilding."))
				return FALSE
		to_chat(user, span_warning("[src] has no working engine."))
		return FALSE
	var/has_fuel = FALSE
	for(var/datum/vehicle_part/engine/engine in engines)
		if(engine.can_start())
			has_fuel = TRUE
			break
	if(!has_fuel)
		var/datum/vehicle_part/engine/first = engines[1]
		to_chat(user, span_warning("[src] [first.get_no_start_text()]."))
		return FALSE
	var/datum/vehicle_part/engine/lead_engine = engines[1]
	if(lead_engine.needs_ignition)
		draw_power(VEHICLE_BATTERY_START_COST)
	fire_up_engine(lead_engine)
	return TRUE

/// The engine catches and runs, however it was turned over
/obj/vehicle/sealed/modular/proc/fire_up_engine(datum/vehicle_part/engine/lead_engine)
	engine_on = TRUE
	update_processing()
	playsound(src, lead_engine.engine_sound, 75, TRUE)
	SEND_SIGNAL(src, COMSIG_VEHICLE_ENGINE_STARTED)

/// Whether anything on the vehicle needs it to keep ticking
/obj/vehicle/sealed/modular/proc/needs_processing()
	if(engine_on || headlights_on || has_active_hazards())
		return TRUE
	for(var/datum/vehicle_part/hardpoint/turret/turret in parts)
		if(turret.armed)
			return TRUE
	return FALSE

/obj/vehicle/sealed/modular/proc/update_processing()
	if(needs_processing())
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)

/obj/vehicle/sealed/modular/proc/stop_engine()
	if(!engine_on)
		return
	engine_on = FALSE
	rev_until = 0
	rpm = 0
	rpm_time = 0
	pedal = 0
	shift_until = 0
	silence_engine_noise()
	cancel_cruise()
	update_processing()
	SEND_SIGNAL(src, COMSIG_VEHICLE_ENGINE_STOPPED)

/obj/vehicle/sealed/modular/process(wait)
	if(!needs_processing())
		return PROCESS_KILL
	var/seconds = wait * 0.1
	var/restat = FALSE
	if(engine_on)
		restat = burn_fuel(seconds)
		restat = wear_down_engines(seconds) || restat
		smoke_if_damaged()
		engine_noise()
		idle_shudder()
	run_electrics(seconds)
	restat = run_hazards(seconds) || restat
	for(var/datum/vehicle_part/hardpoint/turret/turret in parts)
		turret.scan_and_fire()
	if(restat)
		recalculate_stats()

/// A badly damaged engine trails smoke while it runs
/obj/vehicle/sealed/modular/proc/smoke_if_damaged()
	if(!isturf(loc))
		return
	for(var/datum/vehicle_part/engine/engine in get_functional_engines())
		if(engine.get_integrity_ratio() < VEHICLE_DAMAGE_SMOKE_FRACTION)
			emit_at(/obj/effect/temp_visual/small_smoke, get_part_point(engine))
			return

/// Sparks fly when a part is hit, and a lot more when it gives out
/obj/vehicle/sealed/modular/proc/show_part_damage(datum/vehicle_part/part, broke)
	if(!isturf(loc) || (!broke && !prob(30)))
		return
	do_sparks(broke ? 4 : 1, FALSE, src)

//Movement

/// Returns why the vehicle cannot move, or null if it can.
/obj/vehicle/sealed/modular/proc/get_drive_blocker()
	if(towed_by)
		return "[src] is hitched to [towed_by] and can't move on its own."
	if(!engine_on)
		return "The engine is off."
	if(bonnet_open)
		return "The bonnet is up. Shut it before driving off."
	if(has_transmission && gear == VGEAR_PARK)
		return "[src] is in Park. Shift into Drive or Reverse first."
	if(has_transmission && gear == VGEAR_NEUTRAL)
		return "[src] is in Neutral. Shift into Drive or Reverse first."
	for(var/datum/vehicle_part/part in parts)
		if((part.part_flags & VPART_ESSENTIAL) && !part.is_functional())
			return "The [part.name] is broken."
	if(functional_wheels < min_functional_wheels)
		return "There aren't enough working wheels."
	if(zoomed)
		return "You can't drive while zoomed out."
	if(world.time < spin_until)
		return "[src] is spinning out of control!"

/obj/vehicle/sealed/modular/driver_move(mob/user, direction)
	if(gear == VGEAR_PARK)
		engage_from_park(user, direction)
	// Rolling or pushed in Neutral, the driver still has the wheel and the brake, just no engine
	if(has_transmission && gear == VGEAR_NEUTRAL && !towed_by && !strafing)
		var/steer_key = get_steer_key(direction)
		if(steer_key)
			hold_wheel(steer_key, !note_steer_tap(steer_key))
		if(is_brake_key(direction))
			brake_input(user)
			return FALSE
		if(steer_key && !(direction & (NORTH | SOUTH)))
			return FALSE
	var/blocker = get_drive_blocker()
	if(blocker)
		var/braking = steers_by_wheel() ? is_brake_key(direction) : (last_travel_dir && abs(get_steer_angle(direction, last_travel_dir)) > 90)
		if(has_transmission && braking && get_speed_fraction() > 0)
			brake_input(user)
			return FALSE
		if(world.time > last_blocker_message + 20)
			last_blocker_message = world.time
			to_chat(user, span_warning(blocker))
		return FALSE
	return ..()

/// Tells the driver, now and then, that the ground ahead is slowing the vehicle
/obj/vehicle/sealed/modular/proc/warn_bogged_down(turf/destination)
	if(world.time <= last_blocker_message + 20)
		return
	last_blocker_message = world.time
	for(var/mob/living/rider in occupants)
		if(occupants[rider] & VEHICLE_CONTROL_DRIVE)
			to_chat(rider, span_warning("[src] labours through the [destination.name]."))

/// How many times longer a step onto that turf takes, from its slowdown and how well the wheels grip it
/obj/vehicle/sealed/modular/proc/get_terrain_drag(turf/destination)
	if(!wheel_count || !istype(destination, /turf/open))
		return 1
	var/turf/open/ground = destination
	var/list/weather = get_weather_effects()
	var/slowdown = max(0, ground.slowdown) + weather["drag"]
	if(slowdown <= 0)
		return 1
	var/grip = get_drive_grip()
	return clamp(1 + slowdown * VEHICLE_TERRAIN_DRAG * (1 - grip), 1, VEHICLE_MAX_TERRAIN_DRAG)

/obj/vehicle/sealed/modular/vehicle_move(direction)
	var/facing = dir
	var/turf/vacated = get_rear_turf()
	var/steered = steers_by_wheel()
	var/pedal_down = !inertia_step && !cruise_speed
	var/turn_angle = 0
	var/list/steer
	var/saved_from = steer_from
	var/saved_target = steer_target
	var/saved_tap = steer_tap
	if(steered)
		// A rolling vehicle has nobody's hands on the wheel, so it carries on along its heading as the wheels straighten
		if(!inertia_step)
			if(!latched_step)
				var/steer_key = get_steer_key(direction)
				// The second tap of a swerve has done its work and doesn't turn the nose as well
				hold_wheel(steer_key, !note_steer_tap(steer_key))
			if(is_brake_key(direction))
				var/mob/driver = get_driver()
				brake_input(driver)
				hold_brake_at_standstill(driver)
				return FALSE
			flip_since = 0
			if(!is_gas_key(direction))
				return FALSE
			if(!latched_step)
				held_dir = direction & (NORTH | SOUTH)
				held_time = world.time
	// The next step comes once the last one is over, a diagonal being the longer way across, and the sprite is across its
	// tile. Working the step out any sooner would use up a tap on the key for nothing.
	if(get_step_wait() > 0)
		return FALSE
	// A shove sets its own pace: the vehicle is pushed along, not rolling on what it had
	var/next_frac = shove_speed || (has_transmission ? get_next_speed_frac(pedal_down) : 1)
	var/step_delay = begin_drive_step(get_driver(), movedelay, next_frac)
	if(!step_delay)
		return FALSE
	if(steered)
		steer = slide_steer_step(plan_steer_step())
		direction = steer[1]
		turn_angle = steer[5]
	var/turf/destination = get_step(src, direction)
	plowed = FALSE
	collision_handled = FALSE
	// The people pushing walk along with a shove and the roll on after it, so the body swinging past them as it turns doesn't run into them
	var/list/walkers = (shove_speed || (inertia_step && gear == VGEAR_NEUTRAL && last_shove_time && world.time <= last_shove_time + VEHICLE_PUSH_DELAY + VEHICLE_PUSH_WINDOW)) ? get_walking_pushers(is_rolling_backwards() ? -1 : 1) : null
	push_walkers = walkers
	// Something the body would run into stops the step, whichever part of the body meets it
	var/new_nose = steer ? steer[2] : ((strafing || inertia_step) ? get_nose_angle() : (dir2angle(direction) || 0))
	var/atom/obstacle = destination && get_hitbox_blocker(destination, new_nose)
	push_walkers = null
	if(obstacle)
		if(steer && swing_off_obstacle(get_nose_angle()))
			return FALSE
		steer_from = saved_from
		steer_target = saved_target
		steer_tap = saved_tap
		run_into(obstacle, direction)
		if(has_transmission && !plowed && !QDELETED(src))
			crash_stop()
		return FALSE
	var/scraped = hitbox_scrape
	// Rough ground makes the tile itself take longer, so the vehicle crawls across it instead of crossing at speed and sitting there
	var/drag = get_terrain_drag(destination)
	if(drag > 1)
		warn_bogged_down(destination)
	var/step_time = get_step_time(step_delay, direction) * drag
	// The sprite slides across the tile in just the time until the next step can come, so it never stops between tiles or lags behind
	var/glide_time = step_time - get_step_lateness()
	var/glide = get_step_glide(glide_time, direction)
	set_glide_size(glide)
	// The riders' view follows them, so it has to glide at the vehicle's pace or the screen moves in jerks
	for(var/mob/rider as anything in occupants)
		rider.set_glide_size(glide)
	// The wait for the last step to be over has been checked above, which the base vehicle's check on the top speed knows nothing of
	lastmove = min(lastmove, world.time - movedelay)
	hitbox_cleared = TRUE
	. = ..()
	hitbox_cleared = FALSE
	if(!.)
		if(steered || inertia_step || strafing)
			setDir(facing)
		if(has_transmission && !plowed)
			crash_stop()
		return
	if(steered)
		commit_steer_step(steer, glide_time)
	else if(strafing || inertia_step)
		setDir(facing)
	if(scraped)
		scrape_tail(FALSE)
	walk_pushers(walkers, direction, glide)
	finish_drive_step(direction, step_time, next_frac, turn_angle)
	if(steered)
		skid_step(turn_angle)
	run_over_prone()
	if(!inertia_step || cruise_speed)
		burn_fuel(0, TRUE)
	wear_down_wheels(get_turf(src))
	roll_chassis()
	pull_trailer(vacated)
	close_doors_for_travel()
	engine_noise()
	update_look_ahead()
//Seating

/// The seat a mob would be given on boarding, or null if there is none it may use.
/obj/vehicle/sealed/modular/proc/find_seat_for(mob/M, ignore_size = FALSE)
	var/datum/vehicle_part/seat/chosen
	for(var/datum/vehicle_part/seat/seat in parts)
		if(!seat.is_functional() || !seat.is_free())
			continue
		if(M == loading_mob && (seat.control_flags & (VEHICLE_CONTROL_DRIVE | VEHICLE_CONTROL_EQUIPMENT)))
			continue
		if(driver_trait && seat.is_driver_seat() && !HAS_TRAIT(M, driver_trait))
			continue
		if(!ignore_size && !seat_fits(M, seat))
			continue
		if(!chosen || seat.get_priority() > chosen.get_priority())
			chosen = seat
	return chosen

/// How much of the vehicle's weight a person is: their body by size, what they wear, and a great deal more for power armor
/obj/vehicle/sealed/modular/proc/get_occupant_mass(mob/living/rider)
	if(!istype(rider))
		return 0
	. = VEHICLE_OCCUPANT_MASS * max(rider.mob_size, MOB_SIZE_SMALL) / MOB_SIZE_HUMAN
	for(var/obj/item/worn in rider.get_equipped_items())
		. += worn.w_class * VEHICLE_GEAR_MASS
	if(wears_power_armor(rider))
		. += VEHICLE_POWER_ARMOR_MASS

/obj/vehicle/sealed/modular/proc/wears_power_armor(mob/living/rider)
	var/mob/living/carbon/human/person = rider
	return istype(person) && istype(person.wear_suit, /obj/item/clothing/suit/armor/power_armor)

/// Whether somebody is too big for an ordinary seat: power armor, or a large build
/obj/vehicle/sealed/modular/proc/is_bulky(mob/living/rider)
	if(!istype(rider))
		return FALSE
	return rider.mob_size >= MOB_SIZE_LARGE || wears_power_armor(rider)

/// Whether somebody can sit in this seat. Bulky people need a roomy one.
/obj/vehicle/sealed/modular/proc/seat_fits(mob/M, datum/vehicle_part/seat/seat)
	return roomy_cabin || seat.roomy || !is_bulky(M)

/// Weighs the people aboard again and keeps the speed in miles per hour where it was
/obj/vehicle/sealed/modular/proc/refresh_load()
	if(QDELETED(src))
		return
	var/old_delay = movedelay
	recalculate_stats()
	rescale_speed(old_delay)

/obj/vehicle/sealed/modular/get_enter_blocker(mob/M, mob/user)
	. = ..()
	if(!. && is_locked() && !has_open_entry())
		return "[src]'s doors are locked."
	if(. || find_seat_for(M))
		return
	if(is_bulky(M) && find_seat_for(M, TRUE))
		return "[M == user ? "You are" : "[M] is"] too bulky for the seats in [src]."
	if(driver_trait && !HAS_TRAIT(M, driver_trait))
		return "[M == user ? "You don't" : "[M] doesn't"] know how to pilot [src], and there is no other seat free."
	return "There is no free seat in [src]."

/obj/vehicle/sealed/modular/mob_enter(mob/M, silent = FALSE)
	if(!find_seat_for(M))
		return FALSE
	. = ..()
	if(. && !QDELETED(src))
		open_entry_door()

/obj/vehicle/sealed/modular/auto_assign_occupant_flags(mob/M)
	var/datum/vehicle_part/seat/chosen = find_seat_for(M)
	if(!chosen)
		return
	chosen.seat_occupant(M)
	add_control_flags(M, chosen.control_flags)

/// Why an occupant can't slide over into this seat, or null if they can.
/obj/vehicle/sealed/modular/proc/get_seat_blocker(mob/M, datum/vehicle_part/seat/seat)
	if(!is_occupant(M))
		return "You are not inside [src]."
	if(!(seat in parts))
		return "That seat is not part of [src]."
	if(seat.get_occupant() == M)
		return "You are already sitting there."
	if(get_seat_of(M)?.belted)
		return "Unbuckle your seatbelt first."
	if(!seat.is_functional())
		return "The [seat.name] is wrecked."
	if(!seat.is_free())
		return "[seat.get_occupant()] is sitting in the [seat.name]."
	if(driver_trait && seat.is_driver_seat() && !HAS_TRAIT(M, driver_trait))
		return "You don't know how to pilot [src]."
	if(!seat_fits(M, seat))
		return "You are too bulky for the [seat.name]."
	var/mob/living/living_mob = M
	if(istype(living_mob) && living_mob.incapacitated())
		return "You can't move right now."

/// Moves an occupant over to another free seat, handing them that seat's controls. Returns TRUE if they moved.
/obj/vehicle/sealed/modular/proc/change_seat(mob/M, datum/vehicle_part/seat/seat)
	var/error = get_seat_blocker(M, seat)
	if(error)
		to_chat(M, span_warning(error))
		return FALSE
	for(var/datum/vehicle_part/seat/old_seat in parts)
		if(old_seat.get_occupant() == M)
			old_seat.clear_occupant()
	remove_control_flags(M, ALL)
	seat.seat_occupant(M)
	add_control_flags(M, seat.control_flags)
	if(is_zoomed(M))
		set_zoom(M, FALSE)
	LAZYREMOVE(weapon_choice, M)
	if(engine_on && !driver_amount())
		park_unattended()
	to_chat(M, span_notice("You move to the [seat.name]."))
	update_look_ahead()
	return TRUE

/// The turf an occupant can step out onto without falling: the vehicle's own turf, else a solid open neighbour.
/obj/vehicle/sealed/modular/proc/find_safe_exit()
	var/turf/here = get_turf(src)
	if(!here)
		return null
	if(!isgroundlessturf(here))
		return here
	for(var/turf/neighbour in orange(1, here))
		if(!isgroundlessturf(neighbour) && !neighbour.density && !is_blocked_turf(neighbour, TRUE))
			return neighbour
	return null

/obj/vehicle/sealed/modular/exit_location(M)
	return find_safe_exit() || ..()

/obj/vehicle/sealed/modular/get_exit_blocker(mob/M)
	. = ..()
	if(!. && get_seat_of(M)?.belted)
		return "Unbuckle your seatbelt first."
	if(!. && !find_safe_exit())
		return "There is nothing solid to step out onto. Land first."

/// Whoever pulls somebody out of a vehicle undoes their seatbelt first
/obj/vehicle/sealed/modular/mob_try_extract(mob/target, mob/user)
	var/datum/vehicle_part/seat/seat = get_seat_of(target)
	if(seat?.belted && is_occupant(target) && !is_occupant(user))
		seat.belted = FALSE
		to_chat(user, span_notice("You unbuckle [target]'s seatbelt."))
	return ..()

/obj/vehicle/sealed/modular/after_add_occupant(mob/M)
	. = ..()
	refresh_load()
	update_look_ahead()

/obj/vehicle/sealed/modular/after_remove_occupant(mob/M)
	. = ..()
	if(is_zoomed(M))
		set_zoom(M, FALSE)
	LAZYREMOVE(weapon_choice, M)
	for(var/datum/vehicle_part/seat/seat in parts)
		if(seat.get_occupant() == M)
			seat.clear_occupant()
	refresh_load()
	if(!driver_amount())
		park_unattended(M)
	update_look_ahead()

//Crewed mounts

/// The first gun mount a creature could be strapped into
/obj/vehicle/sealed/modular/proc/get_free_crew_mount()
	for(var/datum/vehicle_part/hardpoint/turret/crewed/mount in parts)
		if(mount.is_functional() && !mount.crew)
			return mount

/// Straps a creature into a free gun mount without any fuss, for mapping and spawners. Returns TRUE if it took.
/obj/vehicle/sealed/modular/proc/mount_crew(mob/living/simple_animal/hostile/gunner)
	var/datum/vehicle_part/hardpoint/turret/crewed/mount = get_free_crew_mount()
	return mount ? mount.mount_crew(gunner) : FALSE

/// Why this creature can't be strapped in, or null if it can.
/obj/vehicle/sealed/modular/proc/get_crew_blocker(mob/living/simple_animal/gunner, mob/user)
	if(!istype(gunner, /mob/living/simple_animal/hostile) || gunner.client)
		return "[gunner] can't man a gun mount."
	if(gunner.stat == DEAD)
		return "[gunner] is in no state to man a gun mount."
	if(!gunner.faction_check_mob(user))
		return "[gunner] would never fight for you."
	if(is_occupant(user) || user.incapacitated())
		return "You can't do that right now."
	var/has_mount = FALSE
	for(var/datum/vehicle_part/hardpoint/turret/crewed/mount in parts)
		has_mount = TRUE
		break
	if(!has_mount)
		return "[src] has no gun mount with a harness."
	if(!get_free_crew_mount())
		return "Every gun mount on [src] is manned or wrecked."

/obj/vehicle/sealed/modular/proc/mount_crew_by(mob/living/simple_animal/gunner, mob/user)
	var/blocker = get_crew_blocker(gunner, user)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	user.visible_message(span_notice("[user] starts strapping [gunner] into a gun mount on [src]."), span_notice("You start strapping [gunner] into a gun mount on [src]."))
	if(!do_after(user, 40, FALSE, src, TRUE) || QDELETED(gunner) || !gunner.Adjacent(src) || get_crew_blocker(gunner, user))
		return FALSE
	var/datum/vehicle_part/hardpoint/turret/crewed/mount = get_free_crew_mount()
	if(!mount?.mount_crew(gunner))
		to_chat(user, span_warning("[gunner] can't be fitted into the mount."))
		return FALSE
	user.visible_message(span_notice("[user] straps [gunner] in behind the guns of [src]."), span_notice("You strap [gunner] in behind the guns of [src]."))
	return TRUE

/// Unstraps a gunner. Anybody next to the vehicle or inside it may do so.
/obj/vehicle/sealed/modular/proc/dismount_crew(datum/vehicle_part/hardpoint/turret/crewed/mount, mob/user)
	if(!(mount in parts) || !mount.crew)
		return FALSE
	var/mob/gunner = mount.crew
	mount.release_crew()
	user.visible_message(span_notice("[user] unstraps [gunner] from [src]."), span_notice("You unstrap [gunner] from [src]."))
	return TRUE

/obj/vehicle/sealed/modular/MouseDrop_T(atom/dropping, mob/M)
	if(isanimal(dropping) && istype(M) && dropping != M && M.Adjacent(src) && get_free_crew_mount())
		var/mob/living/simple_animal/gunner = dropping
		if(!gunner.client)
			mount_crew_by(gunner, M)
			return
	return ..()

/obj/vehicle/sealed/modular/attack_hand(mob/user)
	if(user.a_intent == INTENT_GRAB && !is_occupant(user) && !length(occupants))
		for(var/datum/vehicle_part/hardpoint/turret/crewed/mount in parts)
			if(mount.crew)
				dismount_crew(mount, user)
				return TRUE
	return ..()

//Damage

/// The side of the vehicle, in its own frame, that a hit from that world direction comes in on. Returns list(x, y), each -1, 0 or 1.
/obj/vehicle/sealed/modular/proc/get_attack_axes(attack_dir)
	RETURN_TYPE(/list)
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
	return list(axis_x, axis_y)

/// The outermost cells on the side a hit from that world direction comes in on, as "x,y" keys each with one part standing in the cell
/obj/vehicle/sealed/modular/proc/get_exposed_cells(attack_dir)
	RETURN_TYPE(/list)
	var/list/best_cells = list()
	var/list/axes = get_attack_axes(attack_dir)
	var/axis_x = axes[1]
	var/axis_y = axes[2]
	var/best_score
	for(var/datum/vehicle_part/part in parts)
		var/score = part.x_offset * axis_x + part.y_offset * axis_y
		if(isnull(best_score) || score > best_score)
			best_score = score
			best_cells = list()
		if(score == best_score)
			best_cells["[part.x_offset],[part.y_offset]"] = part
	return best_cells

/**
 * Picks the part a hit lands on. attack_dir is the world direction from the vehicle towards
 * the attacker. The outermost cell on that side is chosen, and inside it armor soaks the hit
 * before other parts, with the frame as the last thing left to damage.
 */
/obj/vehicle/sealed/modular/proc/get_exposed_part(attack_dir)
	if(!length(parts))
		return null
	var/list/best_cells = get_exposed_cells(attack_dir)
	var/datum/vehicle_part/anchor = best_cells[pick(best_cells)]
	var/list/stack = get_parts_at(anchor.x_offset, anchor.y_offset)
	var/list/armor_parts = list()
	var/list/inner_parts = list()
	var/datum/vehicle_part/frame
	for(var/datum/vehicle_part/part in stack)
		if(!part.is_functional() || (body_impact && part.slot == VPART_SLOT_WHEEL))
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

/// Damages the part exposed on that side, returns the part that was hit. Bullets sometimes go for a tyre instead.
/obj/vehicle/sealed/modular/proc/damage_part_from_direction(amount, attack_dir, damage_type = BRUTE, damage_flag = 0)
	var/datum/vehicle_part/target
	if(damage_flag == "bullet" && prob(VEHICLE_TIRE_SHOT_CHANCE))
		target = get_exposed_wheel(attack_dir)
	target ||= get_exposed_part(attack_dir)
	// A guard takes the hit meant for the tyre, engine or tank it covers
	var/datum/vehicle_part/guard/shield = target ? get_guard_for(target) : null
	if(shield)
		target = shield
	if(target)
		var/absorbed = body_impact ? amount * VEHICLE_CRASH_PART_SHARE : amount
		target.take_damage(absorbed)
		on_part_hit(target, absorbed, damage_type, damage_flag)
	return target

/obj/vehicle/sealed/modular/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir, armour_penetration = 0, atom/attacked_by)
	if(attacked_by)
		note_attacker(attacked_by)
	. = ..()
	if(!. || QDELETED(src))
		return
	if(attack_dir)
		damage_part_from_direction(., attack_dir, damage_type, damage_flag)
		return
	// Hits with no direction (explosions, fire) still rattle something loose, and a blast hits the plating before what is behind it
	var/list/working = list()
	var/list/plating = list()
	for(var/datum/vehicle_part/part in parts)
		if(part.is_functional() && part.slot != VPART_SLOT_FRAME)
			working += part
			if(part.slot == VPART_SLOT_ARMOR)
				plating += part
	if(damage_flag == "bomb" && length(plating))
		var/datum/vehicle_part/armor/blasted = pick(plating)
		blasted.take_damage(. * 0.5)
		on_part_hit(blasted, . * 0.5, damage_type, damage_flag)
		return
	if(length(working))
		var/datum/vehicle_part/victim = pick(working)
		victim.take_damage(. * 0.5)

//Ramming

/obj/vehicle/sealed/modular/Bump(atom/A)
	. = ..()
	last_bump_dir = get_dir(src, A)
	if(!QDELETED(A) && istype(A, /obj/vehicle/sealed/modular) && collide_with_vehicle(A))
		return
	if(!engine_on || QDELETED(A) || isturf(A))
		return
	var/mob/living/driver = get_driver()
	if(!driver)
		return
	if(isliving(A))
		run_over(A, driver)
		return
	if(world.time < next_ram_time || driver.a_intent != INTENT_HARM || !(isstructure(A) || ismachinery(A)))
		return
	var/damage = VEHICLE_RAM_DAMAGE * clamp(total_mass / 200, 0.5, 3) * get_ram_multiplier()
	next_ram_time = world.time + VEHICLE_RAM_COOLDOWN
	var/obj/target = A
	target.take_damage(damage * 2, BRUTE, "melee", FALSE)
	visible_message(span_danger("[src] crashes into [A]!"))
	playsound(src, 'sound/effects/bang.ogg', 50, TRUE)
	take_impact_damage(damage * 0.25 * get_recoil_multiplier() / get_ram_multiplier(), get_dir(src, A))

//Actions

/datum/action/vehicle/sealed/modular
	icon_icon = VEHICLE_CONTROLS_ICON
	button_icon_state = "horn"

/datum/action/vehicle/sealed/modular/toggle_engine
	name = "Toggle Engine"
	desc = "Start or stop the engine."
	button_icon_state = "engine"
	control_order = 10
	lights_up = TRUE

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
	button_icon_state = "horn"
	drawer_type = /datum/action/drawer/vehicle/lights
	control_order = 2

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
	button_icon_state = "headlights"
	drawer_type = /datum/action/drawer/vehicle/lights
	control_order = 1
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/headlights/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.toggle_headlights()
	to_chat(owner, span_notice("You switch the headlights [modular_vehicle.headlights_on ? "on" : "off"]."))

/datum/action/vehicle/sealed/modular/siren
	name = "Sirens"
	desc = "Wail the sirens."
	button_icon_state = "siren"
	drawer_type = /datum/action/drawer/vehicle/lights
	control_order = 3
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/siren/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(world.time < modular_vehicle.next_siren_time)
		return
	// Long enough for the siren clip to finish before it can be stacked
	modular_vehicle.next_siren_time = world.time + 300
	playsound(modular_vehicle, modular_vehicle.siren_sound, 50, TRUE)

/datum/action/vehicle/sealed/modular/strafe
	name = "Toggle Strafing"
	desc = "Move without turning to face where you are going."
	button_icon_state = "strafe"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 7
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/strafe/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	to_chat(owner, span_notice("Strafing [modular_vehicle.toggle_strafe() ? "on" : "off"]."))

/datum/action/vehicle/sealed/modular/zoom
	name = "Zoom"
	desc = "Zoom your view out. A driver can't drive while zoomed, but a gunner's sight doesn't hold the vehicle up."
	button_icon_state = "zoom"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 6
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/zoom/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.set_zoom(owner, !modular_vehicle.is_zoomed(owner))

/datum/action/vehicle/sealed/modular/smoke
	name = "Smoke Screen"
	desc = "Vent a cloud of smoke."
	button_icon_state = "smoke"
	drawer_type = /datum/action/drawer/vehicle/weapons
	control_order = 5

/datum/action/vehicle/sealed/modular/smoke/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	if(!modular_vehicle.release_smoke())
		to_chat(owner, span_warning("The smoke generator is still recharging."))

/datum/action/vehicle/sealed/modular/landing
	name = "Land / Take Off"
	desc = "Descend to the ground below, or climb back up."
	button_icon_state = "landing"
	drawer_type = /datum/action/drawer/vehicle/drive
	control_order = 8
	lights_up = TRUE

/datum/action/vehicle/sealed/modular/landing/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.toggle_landing(owner)
