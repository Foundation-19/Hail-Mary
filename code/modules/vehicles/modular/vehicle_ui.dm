//The vehicle console: one window to read every system on a vehicle and to run the ones you have the controls for

/// People inside a vehicle can always reach its console, whatever the distance to the object they are in. Everyone else has to stand next to it.
GLOBAL_DATUM_INIT(vehicle_state, /datum/ui_state/vehicle, new)

/datum/ui_state/vehicle/can_use_topic(src_object, mob/user)
	var/obj/vehicle/sealed/modular/vehicle = src_object
	if(istype(vehicle) && vehicle.is_occupant(user))
		return user.shared_ui_interaction(src_object)
	return user.default_can_use_topic(src_object)

/obj/vehicle/sealed/modular/ui_state(mob/user)
	return GLOB.vehicle_state

/obj/vehicle/sealed/modular/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Vehicle", name)
		ui.open()

/// Whether this mob is sitting at the controls
/obj/vehicle/sealed/modular/proc/has_headlights()
	return headlight_range || starting_parts_include(/datum/vehicle_part/tool/floodlight)

/obj/vehicle/sealed/modular/ui_data(mob/user)
	var/list/data = list()
	data["name"] = name
	data["isOccupant"] = is_occupant(user)
	data["isDriver"] = is_driver(user)
	data["engineOn"] = engine_on
	data["driveBlocker"] = get_drive_blocker()
	data["hasHeadlights"] = !!has_headlights()
	data["headlightsOn"] = headlights_on
	data["usesElectrics"] = uses_electrics
	data["batteryCharge"] = round(get_battery_charge(), 0.1)
	data["batteryCapacity"] = get_battery_capacity()
	data["electricDraw"] = headlights_on ? round(get_lighting_draw(), 0.1) : 0
	data["hullIntegrity"] = obj_integrity
	data["hullMax"] = max_integrity
	data["mass"] = round(total_mass)
	data["occupantMass"] = round(occupant_mass)
	data["loadStrain"] = round(get_load_strain(), 0.01)
	data["power"] = round(total_power)
	data["wheelCapacity"] = round(wheel_capacity)
	data["speed"] = movedelay > 0 ? round(10 / movedelay, 0.1) : 0
	data["topMph"] = round(get_top_mph())
	data["speedMph"] = round(get_speed_mph())
	data["wheels"] = functional_wheels
	data["wheelCount"] = wheel_count
	data["minWheels"] = min_functional_wheels
	data["wheelWear"] = round(average_wheel_wear * 100)
	data["tyresFlat"] = count_flat_tyres()
	data["engineHeat"] = round(get_peak_engine_heat() * 100)
	data["brakeHeat"] = round(brake_heat * 100)
	data["suspensionWear"] = round(suspension_wear * 100)
	data["armorSides"] = get_armor_coverage()
	data["blastResist"] = round(get_blast_resist() * 100)
	data["heatResist"] = round(get_heat_resist() * 100)
	data["onFire"] = blazing

	var/list/doors = get_doors()
	var/open_doors = 0
	for(var/datum/vehicle_part/door/door in doors)
		if(door.is_functional() && door.open)
			open_doors++
	data["hasDoors"] = length(doors) > 0
	data["doorsOpen"] = open_doors
	data["doorsLocked"] = is_locked()

	var/list/window_list = list()
	for(var/datum/vehicle_part/window/window in get_windows())
		window_list += list(list(
			"ref" = REF(window),
			"name" = window.name,
			"open" = window.is_functional() && window.open,
			"broken" = !window.is_functional(),
		))
	data["windows"] = window_list

	data["heading"] = steers_by_wheel() ? round(get_nose_angle(), 1) : (dir2angle(dir) || 0)
	data["hasTransmission"] = has_transmission
	if(has_transmission)
		data["gear"] = gear
		data["gearLabel"] = get_gear_label()
		data["gearName"] = get_gear_name()
		data["manual"] = manual_mode
		data["manualGear"] = manual_gear
		data["gearCount"] = length(gear_caps)
		data["speedFraction"] = round(get_speed_fraction(), 0.01)
		data["pedal"] = round(pedal, 0.01)
		data["braking"] = world.time < brake_until
		data["steerAngle"] = round(get_wheel_angle(), 0.1)
		data["steerLock"] = round(get_steer_lock(), 0.1)
		data["steerMax"] = VEHICLE_STEER_MAX_ANGLE
		data["cruise"] = round(cruise_speed, 0.01)
		data["cruiseResume"] = round(cruise_resume, 0.01)
		data["canCruise"] = !get_cruise_blocker()
		data["cruiseMin"] = VEHICLE_CRUISE_MIN
		data["driveline"] = describe_driveline()
		data["traction"] = round(get_drive_traction() * 100)
		data["canFourWheel"] = drive_layout == VDRIVE_4WD
		data["fourWheel"] = four_wheel_engaged
		data["canDiffLock"] = has_diff_lock
		data["diffLock"] = diff_lock_engaged
		data["wheelspin"] = round(wheelspin * 100)
	data["rpm"] = get_rpm()
	data["redline"] = VEHICLE_REDLINE_RPM
	data["idleRpm"] = VEHICLE_IDLE_RPM
	data["canStopFromOutside"] = engine_on && !is_occupant(user) && !get_engine_stop_blocker(user)

	var/fuel_total = 0
	var/fuel_capacity = 0
	var/list/fuels = list()
	for(var/datum/vehicle_part/fuel_tank/tank in parts)
		fuel_capacity += tank.capacity
		for(var/fuel_type in tank.fuel_stock)
			var/datum/vehicle_fuel/fuel = get_vehicle_fuel(fuel_type)
			fuels += list(list("name" = fuel ? fuel.name : "fuel", "amount" = round(tank.fuel_stock[fuel_type])))
			fuel_total += tank.fuel_stock[fuel_type]
	data["fuels"] = fuels
	data["fuelAmount"] = round(fuel_total)
	data["fuelCapacity"] = fuel_capacity

	var/list/weather = get_weather_effects()
	data["weather"] = weather["names"]
	data["weatherDrag"] = round(weather["drag"], 0.01)
	data["weatherWear"] = round(weather["wear"], 0.01)
	var/turf/here = get_turf(src)
	data["terrain"] = here ? here.name : "nowhere"
	data["terrainDrag"] = round(here ? get_terrain_drag(here) : 1, 0.01)

	data["towing"] = towing ? towing.name : null
	data["towedBy"] = towed_by ? towed_by.name : null
	data["canHitch"] = !!get_hitch()

	var/list/riders = list()
	for(var/mob/living/rider in occupants)
		riders += list(list("name" = rider.name, "driver" = !!(occupants[rider] & VEHICLE_CONTROL_DRIVE), "gunner" = !!(occupants[rider] & VEHICLE_CONTROL_EQUIPMENT)))
	data["occupants"] = riders
	data["seats"] = max_occupants

	var/list/seat_list = list()
	for(var/datum/vehicle_part/seat/seat in parts)
		var/mob/seated = seat.get_occupant()
		seat_list += list(list(
			"ref" = REF(seat),
			"name" = seat.name,
			"role" = seat.is_driver_seat() ? "driver" : ((seat.control_flags & VEHICLE_CONTROL_EQUIPMENT) ? "gunner" : "passenger"),
			"occupant" = seated?.name,
			"you" = !!seated && seated == user,
			"broken" = !seat.is_functional(),
			"belted" = seat.belted,
			"blocker" = is_occupant(user) ? get_seat_blocker(user, seat) : null,
		))
	data["seatList"] = seat_list
	data["inSeat"] = is_occupant(user)

	var/role = "outside"
	if(is_driver(user))
		role = "driver"
	else if(is_occupant(user))
		role = (occupants[user] & VEHICLE_CONTROL_EQUIPMENT) ? "gunner" : "passenger"
	data["role"] = role

	var/scanned = has_diagnostics()
	var/list/part_list = list()
	var/list/turrets = list()
	var/list/weapons = list()
	var/list/picked_weapons = (occupants[user] & VEHICLE_CONTROL_EQUIPMENT) ? get_selected_weapons(user) : list()
	var/list/driver_weapons = get_driver_weapons()
	for(var/datum/vehicle_part/part in parts)
		var/list/entry = list(
			"ref" = REF(part),
			"name" = part.name,
			"slot" = part.slot,
			"x" = part.x_offset,
			"y" = part.y_offset,
			"integrity" = round(part.integrity),
			"maxIntegrity" = part.max_integrity,
			// Engine wear is only a guess from the sound of it until a scan reads the real figure
			"wear" = (scanned || !istype(part, /datum/vehicle_part/engine)) ? round(part.get_wear_ratio() * 100) : null,
			"wearBand" = part.wears_down ? vehicle_wear_band(part.get_wear_ratio()) : null,
			"worn" = part.wears_down,
			"broken" = !part.is_functional(),
			"area" = part.get_service_area(),
		)
		if(istype(part, /datum/vehicle_part/battery))
			var/datum/vehicle_part/battery/battery = part
			entry["meterLabel"] = "Charge"
			entry["meter"] = round(battery.charge)
			entry["meterMax"] = battery.max_charge
		else if(istype(part, /datum/vehicle_part/fuel_tank))
			var/datum/vehicle_part/fuel_tank/tank = part
			entry["meterLabel"] = "Fuel"
			entry["meter"] = round(tank.fuel_amount)
			entry["meterMax"] = tank.capacity
		else if(istype(part, /datum/vehicle_part/hardpoint))
			var/datum/vehicle_part/hardpoint/weapon = part
			entry["meterLabel"] = "Ammo"
			entry["meter"] = weapon.ammo
			entry["meterMax"] = weapon.max_ammo
			weapons += list(list(
				"ref" = REF(part),
				"name" = part.name,
				"broken" = !part.is_functional(),
				"ammo" = weapon.ammo,
				"maxAmmo" = weapon.max_ammo,
				"usesFuel" = istype(part, /datum/vehicle_part/hardpoint/flamethrower),
				"specialKind" = weapon.special_kind,
				"specialAmmo" = weapon.special_ammo,
				"specialSelected" = weapon.uses_special(),
				"heat" = round(weapon.get_heat() * 100),
				"jammed" = weapon.is_jammed(),
				"aim" = weapon.get_aim_label(),
				"arc" = weapon.aim_arc,
				"driverFired" = (weapon in driver_weapons),
				"auto" = weapon.auto_fire,
				"picked" = (weapon in picked_weapons),
			))
			if(istype(part, /datum/vehicle_part/hardpoint/turret))
				var/datum/vehicle_part/hardpoint/turret/turret = part
				var/datum/vehicle_part/hardpoint/turret/crewed/crewed_mount = turret
				var/is_crewed = istype(crewed_mount)
				turrets += list(list(
					"ref" = REF(part),
					"name" = part.name,
					"armed" = turret.armed,
					"mode" = turret.target_mode,
					"broken" = !part.is_functional(),
					"ammo" = turret.ammo,
					"maxAmmo" = turret.max_ammo,
					"crewed" = is_crewed,
					"crew" = is_crewed && crewed_mount.crew ? "[crewed_mount.crew]" : null,
				))
		else if(istype(part, /datum/vehicle_part/wheel))
			var/datum/vehicle_part/wheel/tyre = part
			entry["meterLabel"] = "Air"
			entry["meter"] = round(tyre.pressure * 100)
			entry["meterMax"] = 100
			entry["tyre"] = TRUE
			entry["flat"] = tyre.is_flat()
			entry["leaking"] = tyre.is_functional() && tyre.leak > 0
			entry["taped"] = tyre.patch_life > 0
		else if(istype(part, /datum/vehicle_part/cargo))
			var/datum/vehicle_part/cargo/trunk = part
			entry["meterLabel"] = "Items"
			entry["meter"] = length(trunk.holder?.contents)
			entry["meterMax"] = trunk.storage_items
		part_list += list(entry)
	data["parts"] = part_list
	data["turrets"] = turrets
	data["weapons"] = weapons
	data["hasSpecialAmmo"] = has_special_ammo()

	// Maintenance: the bonnet, what the dipstick or a scan shows, and the work orders
	var/fluids_visible = can_check_fluids()
	data["hasBonnet"] = has_bonnet()
	data["bonnetOpen"] = bonnet_open
	data["canWork"] = !is_occupant(user) && user.Adjacent(src)
	data["diagnostics"] = scanned
	data["diagnosticsLeft"] = scanned ? round((diagnostic_until - world.time) / 10) : 0
	var/list/engine_list = list()
	var/check_engine = FALSE
	var/hot = FALSE
	var/oil_light = FALSE
	var/service_light = FALSE
	for(var/datum/vehicle_part/engine/engine in parts)
		if(engine.seized || !engine.is_functional() || (engine.wears_down && engine.get_wear_ratio() >= 0.5))
			check_engine = TRUE
		if(engine.get_heat_tier() >= 1)
			hot = TRUE
		if(!engine.uses_fluids)
			continue
		if(engine.oil_level < VEHICLE_OIL_LOW)
			oil_light = TRUE
		if(engine.oil_quality < VEHICLE_OIL_CHANGE_DUE)
			service_light = TRUE
		engine_list += list(list(
			"name" = engine.name,
			"seized" = engine.seized,
			"oil" = scanned ? round(engine.oil_level * 100) : null,
			"oilText" = fluids_visible ? describe_fluid(engine.oil_level) : null,
			"oilQuality" = scanned ? round(engine.oil_quality * 100) : null,
			"oilDirty" = fluids_visible && engine.oil_quality < VEHICLE_OIL_CHANGE_DUE,
			"coolant" = scanned ? round(engine.coolant * 100) : null,
			"coolantText" = fluids_visible ? describe_fluid(engine.coolant) : null,
		))
	data["fluids"] = engine_list
	data["fluidsVisible"] = fluids_visible

	var/list/fault_list = list()
	if(scanned)
		var/list/codes = get_fault_codes()
		for(var/code in codes)
			fault_list += list(list("code" = code, "text" = codes[code]))
	data["faults"] = fault_list

	var/tyre_trouble = count_flat_tyres() > 0
	for(var/datum/vehicle_part/wheel/wheel in parts)
		if(wheel.is_functional() && wheel.leak > 0)
			tyre_trouble = TRUE
	var/unbelted = FALSE
	for(var/datum/vehicle_part/seat/seat in parts)
		if(seat.get_occupant() && !seat.belted)
			unbelted = TRUE
	var/battery_capacity = get_battery_capacity()
	data["lights"] = list(
		"engine" = check_engine,
		"temp" = hot,
		"oil" = oil_light,
		"service" = service_light,
		"battery" = uses_electrics && (!battery_capacity || get_battery_charge() / battery_capacity < 0.2),
		"park" = has_transmission && gear == VGEAR_PARK,
		"brakeHot" = brake_heat >= VEHICLE_BRAKE_FADE_START,
		"tyre" = tyre_trouble,
		"fuel" = fuel_capacity > 0 && fuel_total / fuel_capacity < 0.15,
		"door" = open_doors > 0,
		"belt" = unbelted,
		"fire" = !!blazing,
		"bonnet" = bonnet_open,
	)

	var/list/job_list = list()
	var/waiting = 0
	for(var/list/job in get_service_jobs())
		if(job["kind"] != "diagnose")
			waiting++
		var/list/needs = list()
		var/short = job["tool"] && !vehicle_find_tool(user, job["tool"])
		for(var/list/material in job["materials"])
			var/have = vehicle_count_material(user, material[1])
			if(have < material[2])
				short = TRUE
			needs += list(list("name" = material[3], "need" = material[2], "have" = have))
		var/blocker = job_blocker(job, user)
		job_list += list(list(
			"id" = job["id"],
			"kind" = job["kind"],
			"title" = job["title"],
			"detail" = job["detail"],
			"area" = job["area"],
			"tool" = job["tool"] ? vehicle_tool_label(job["tool"]) : null,
			"materials" = needs,
			"seconds" = round(job["time"] / 10),
			"urgency" = round(job["urgency"], 0.01),
			"blocker" = blocker,
			"hint" = short ? vehicle_supply_hint(job) : null,
		))
	data["jobs"] = job_list
	data["needsService"] = waiting > 0

	var/list/removable = list()
	if(!is_occupant(user))
		for(var/datum/vehicle_part/part in parts)
			removable += list(list(
				"ref" = REF(part),
				"name" = part.name,
				"area" = part.get_service_area(),
				"blocker" = get_unbolt_blocker(user, part),
			))
	data["removable"] = removable
	return data

/obj/vehicle/sealed/modular/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(!istype(user))
		return
	// Whatever the console just did, the buttons should show it straight away
	queue_control_refresh()
	var/inside = is_occupant(user)
	switch(action)
		if("engine")
			if(!engine_on && !is_driver(user))
				return
			if(engine_on)
				var/stop_blocker = get_engine_stop_blocker(user)
				if(stop_blocker)
					to_chat(user, span_warning(stop_blocker))
					return TRUE
				stop_engine()
				to_chat(user, span_notice("You switch off the engine."))
			else if(start_engine(user))
				to_chat(user, span_notice("You start the engine."))
			return TRUE
		if("gear")
			if(!is_driver(user))
				return
			var/wanted_gear = params["gear"]
			if(wanted_gear in list(VGEAR_PARK, VGEAR_REVERSE, VGEAR_NEUTRAL, VGEAR_DRIVE))
				set_gear(wanted_gear, user)
			return TRUE
		if("manual_gear")
			if(!is_driver(user))
				return
			set_manual_gear(text2num(params["number"]), user)
			return TRUE
		if("manual")
			if(!is_driver(user))
				return
			toggle_manual(user)
			return TRUE
		if("four_wheel")
			if(!is_driver(user))
				return
			toggle_four_wheel(user)
			return TRUE
		if("diff_lock")
			if(!is_driver(user))
				return
			toggle_diff_lock(user)
			return TRUE
		if("cruise")
			if(!is_driver(user))
				return
			switch(params["mode"])
				if("set")
					set_cruise(user)
				if("cancel")
					cancel_cruise(user, "You switch cruise control off.")
				if("up")
					adjust_cruise(VEHICLE_CRUISE_STEP, user)
				if("down")
					adjust_cruise(-VEHICLE_CRUISE_STEP, user)
				if("resume")
					resume_cruise(user)
			return TRUE
		if("rev")
			if(!is_driver(user))
				return
			rev_engine(user)
			return TRUE
		if("windows")
			if(!inside || !length(get_windows()))
				return
			var/datum/vehicle_part/window/single = params["ref"] ? locate(params["ref"]) : null
			if(istype(single) && (single in parts))
				if(!single.set_open(!single.open))
					to_chat(user, span_warning("The [single.name] is smashed."))
			else
				toggle_windows()
			return TRUE
		if("headlights")
			if(!is_driver(user) || !has_headlights())
				return
			toggle_headlights()
			return TRUE
		if("doors")
			if(!length(get_doors()))
				return
			if(is_locked())
				to_chat(user, span_warning("The doors are locked."))
				return
			if(!inside && get_dist(user, src) > 1)
				return
			toggle_doors()
			return TRUE
		if("locks")
			if(!inside || !length(get_doors()))
				return
			if(!toggle_locks() && !is_locked())
				to_chat(user, span_warning("Shut the doors first."))
			return TRUE
		if("hitch")
			if(!is_driver(user))
				return
			if(towing)
				stop_towing()
				return TRUE
			var/error = hitch_nearby()
			if(error)
				to_chat(user, span_warning(error))
			return TRUE
		if("seat")
			var/datum/vehicle_part/seat/seat = locate(params["ref"])
			if(!inside || !istype(seat) || !(seat in parts))
				return
			change_seat(user, seat)
			return TRUE
		if("seatbelt")
			if(!inside)
				return
			toggle_seatbelt(user)
			return TRUE
		if("turret")
			if(!is_driver(user))
				return
			var/datum/vehicle_part/hardpoint/turret/turret = locate(params["ref"])
			if(!istype(turret) || !(turret in parts))
				return
			if(!turret.is_functional())
				to_chat(user, span_warning("The [turret.name] is wrecked."))
				return TRUE
			var/datum/vehicle_part/hardpoint/turret/crewed/crewed_mount = turret
			if(istype(crewed_mount) && !crewed_mount.has_crew())
				to_chat(user, span_warning("Nobody is manning the [turret.name]."))
				return TRUE
			turret.set_armed(!turret.armed)
			playsound(src, 'sound/machines/click.ogg', 40, TRUE)
			return TRUE
		if("turret_mode")
			if(!is_driver(user))
				return
			var/datum/vehicle_part/hardpoint/turret/turret = locate(params["ref"])
			if(!istype(turret) || !(turret in parts))
				return
			if(turret.toggle_target_mode() == VEHICLE_TURRET_MODE_DEFEND)
				to_chat(user, span_notice("The [turret.name] will also shoot back at anybody who attacks [src]."))
			else
				to_chat(user, span_notice("The [turret.name] will only shoot hostile creatures."))
			playsound(src, 'sound/machines/click.ogg', 40, TRUE)
			return TRUE
		if("ammo")
			if(!inside || !(occupants[user] & (VEHICLE_CONTROL_DRIVE | VEHICLE_CONTROL_EQUIPMENT)))
				return
			cycle_ammo(user)
			return TRUE
		if("dismount")
			var/datum/vehicle_part/hardpoint/turret/crewed/mount = locate(params["ref"])
			if(!istype(mount) || !(mount in parts) || (!inside && get_dist(user, src) > 1))
				return
			dismount_crew(mount, user)
			return TRUE
		if("job")
			if(inside)
				return
			INVOKE_ASYNC(src, PROC_REF(perform_job), user, params["id"])
			return TRUE
		if("bonnet")
			toggle_bonnet(user)
			return TRUE
		if("unbolt")
			var/datum/vehicle_part/part = locate(params["ref"]) in parts
			if(inside || !part)
				return
			INVOKE_ASYNC(src, PROC_REF(perform_unbolt), user, part)
			return TRUE

/// Opens the console from the right-click menu for people standing next to the vehicle
/obj/vehicle/sealed/modular/verb/inspect_systems()
	set name = "Inspect Systems"
	set category = "Object"
	set src in oview(1)
	var/mob/living/user = usr
	if(!istype(user) || user.incapacitated() || is_occupant(user))
		return
	ui_interact(user)

/// Pops or shuts the bonnet from the right-click menu
/obj/vehicle/sealed/modular/verb/toggle_bonnet_verb()
	set name = "Open/Shut Bonnet"
	set category = "Object"
	set src in oview(1)
	var/mob/living/user = usr
	if(!istype(user) || user.incapacitated())
		return
	if(!has_bonnet())
		to_chat(user, span_warning("[src] has no bonnet."))
		return
	toggle_bonnet(user)

/datum/action/vehicle/sealed/modular/console
	name = "Vehicle Console"
	desc = "Read the vehicle's gauges, parts and weapons."
	button_icon_state = "console"
	control_order = 90

/datum/action/vehicle/sealed/modular/console/Trigger()
	if(!..() || !istype(vehicle_entered_target, /obj/vehicle/sealed/modular))
		return
	var/obj/vehicle/sealed/modular/modular_vehicle = vehicle_entered_target
	modular_vehicle.ui_interact(owner)
