/// A trunk. Items live in a hidden storage item inside the vehicle, so the regular storage UI does the work.
/datum/vehicle_part/cargo
	name = "trunk"
	desc = "Room for bags, crates and loot."
	slot = VPART_SLOT_CARGO
	max_integrity = 100
	mass = 30
	item_icon = 'icons/mecha/mecha_equipment.dmi'
	item_icon_state = "car_trunk"
	var/holder_type = /obj/item/storage/backpack/duffelbag
	var/storage_volume = STORAGE_VOLUME_DUFFLEBAG * 4
	var/storage_items = 40
	var/obj/item/storage/holder
	/// Set while the trunk is emptying itself, so every item falling out doesn't recalculate the vehicle
	var/spilling = FALSE

/datum/vehicle_part/cargo/Destroy()
	QDEL_NULL(holder)
	return ..()

/datum/vehicle_part/cargo/on_install(obj/vehicle/sealed/modular/V)
	. = ..()
	holder = new holder_type(V)
	var/datum/component/storage/STR = holder.GetComponent(/datum/component/storage)
	STR.max_w_class = WEIGHT_CLASS_GIGANTIC
	STR.max_volume = storage_volume
	STR.max_combined_w_class = storage_volume
	STR.max_items = storage_items
	STR.cant_hold = typecacheof(list(/obj/item/fuel_nozzle))
	RegisterSignal(holder, COMSIG_ATOM_ENTERED, .proc/on_contents_changed)
	RegisterSignal(holder, COMSIG_ATOM_EXITED, .proc/on_contents_changed)

/datum/vehicle_part/cargo/on_remove(obj/vehicle/sealed/modular/V)
	spill(V)
	QDEL_NULL(holder)
	return ..()

/datum/vehicle_part/cargo/on_vehicle_destroy(obj/vehicle/sealed/modular/V)
	spill(V)

/// Loot weighs the vehicle down, so the trunk's weight is its own plus that of everything in it
/datum/vehicle_part/cargo/get_mass()
	. = mass
	if(!holder)
		return
	for(var/obj/item/I in holder.GetAllContents())
		. += I.w_class * VEHICLE_CARGO_ITEM_MASS

/datum/vehicle_part/cargo/proc/on_contents_changed(datum/source)
	SIGNAL_HANDLER
	if(!spilling && vehicle && !QDELETED(vehicle))
		vehicle.recalculate_stats()

/datum/vehicle_part/cargo/proc/spill(obj/vehicle/sealed/modular/V)
	if(!holder || !V)
		return
	spilling = TRUE
	var/turf/drop_turf = get_turf(V)
	for(var/atom/movable/AM in holder.contents)
		AM.forceMove(drop_turf)
	spilling = FALSE

/// Opens the trunk for a mob that can reach the vehicle.
/datum/vehicle_part/cargo/proc/open_for(mob/user)
	if(!holder || !is_functional())
		return FALSE
	SEND_SIGNAL(holder, COMSIG_TRY_STORAGE_SHOW, user)
	return TRUE

/datum/vehicle_part/cargo/proc/insert(obj/item/I, mob/user, silent = FALSE)
	if(!holder || !is_functional())
		return FALSE
	return SEND_SIGNAL(holder, COMSIG_TRY_STORAGE_INSERT, I, user, silent, FALSE)
