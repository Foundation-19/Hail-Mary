/**
 * A single component of a /obj/vehicle/sealed/modular.
 *
 * Parts sit on a logical grid (x_offset, y_offset) relative to the vehicle facing NORTH:
 * x grows towards the vehicle's right, y grows towards its front. Each cell holds at most
 * one part per slot, and every non-frame part needs a frame in its cell.
 * Parts never touch the vehicle directly except through the hooks below, so new part
 * types only need to override on_install/on_remove/on_break/on_repair.
 */
/datum/vehicle_part
	var/name = "vehicle part"
	var/desc = "A vehicle part."
	var/slot
	var/part_flags = NONE
	var/max_integrity = 100
	var/integrity
	var/mass = 10
	var/x_offset = 0
	var/y_offset = 0
	var/obj/vehicle/sealed/modular/vehicle
	/// Whether use grinds this part down. Worn parts work worse, and a service sets them right.
	var/wears_down = FALSE
	/// 0 to VEHICLE_WEAR_MAX
	var/wear = 0
	/// Share of its performance a fully worn part loses
	var/wear_penalty = 0.5
	/// The wear notice level (see get_wear_notice_level) the driver has already been told about
	var/wear_notice = 0
	/// Look of the item this part turns into when it is taken off the vehicle
	var/item_icon = 'icons/obj/stock_parts.dmi'
	var/item_icon_state = "complex_gearwork"

/datum/vehicle_part/New(x = 0, y = 0)
	. = ..()
	x_offset = x
	y_offset = y
	integrity = max_integrity

/datum/vehicle_part/Destroy()
	vehicle = null
	return ..()

/datum/vehicle_part/proc/is_functional()
	return integrity > 0

/// Whether this part is as good as useless, so that a good one may be fitted in its place
/datum/vehicle_part/proc/needs_swap()
	return !is_functional()

/// How badly this part wants replacing, from 0 to 1, for picking the one to swap out when several could go
/datum/vehicle_part/proc/get_swap_urgency()
	return 1 - get_integrity_ratio()

/// 0 for a part in good order, 1 once it is getting tired and 2 once it badly needs a service
/datum/vehicle_part/proc/get_wear_notice_level()
	if(!wears_down || !is_functional())
		return 0
	var/ratio = get_wear_ratio()
	if(ratio >= VEHICLE_WEAR_WARN_HIGH)
		return 2
	return ratio >= VEHICLE_WEAR_WARN_LOW ? 1 : 0

/// What the driver is told when the part reaches a wear notice level. Null says nothing.
/datum/vehicle_part/proc/get_wear_notice(level)
	return null

/datum/vehicle_part/proc/get_integrity_ratio()
	return max_integrity ? clamp(integrity / max_integrity, 0, 1) : 0

/datum/vehicle_part/proc/get_wear_ratio()
	return clamp(wear / VEHICLE_WEAR_MAX, 0, 1)

/// Multiplier on whatever this part does, 1 when new
/datum/vehicle_part/proc/get_wear_efficiency()
	return 1 - get_wear_ratio() * wear_penalty

/// Returns TRUE when the part crossed into a new tenth of wear, which is when the vehicle should work its stats out again.
/datum/vehicle_part/proc/add_wear(amount)
	if(!wears_down || amount <= 0 || !is_functional())
		return FALSE
	var/before = round(wear / (VEHICLE_WEAR_MAX * 0.1))
	wear = min(VEHICLE_WEAR_MAX, wear + amount)
	return round(wear / (VEHICLE_WEAR_MAX * 0.1)) != before

/// Returns how much wear was taken off
/datum/vehicle_part/proc/service(amount)
	if(amount <= 0 || wear <= 0)
		return 0
	. = min(amount, wear)
	wear -= .

/datum/vehicle_part/proc/get_mass()
	return mass

/// Applies damage, returns how much of it the part actually absorbed.
/datum/vehicle_part/proc/take_damage(amount)
	if(amount <= 0 || integrity <= 0)
		return 0
	var/absorbed = min(amount, integrity)
	integrity -= absorbed
	if(vehicle)
		SEND_SIGNAL(vehicle, COMSIG_VEHICLE_PART_DAMAGED, src, absorbed)
		vehicle.show_part_damage(src, integrity <= 0)
	if(integrity <= 0)
		on_break()
	return absorbed

/// Restores integrity, returns how much was actually restored.
/datum/vehicle_part/proc/repair(amount)
	if(amount <= 0 || integrity >= max_integrity)
		return 0
	var/was_broken = !is_functional()
	var/restored = min(amount, max_integrity - integrity)
	integrity += restored
	if(was_broken && is_functional())
		on_repair()
	return restored

/datum/vehicle_part/proc/on_install(obj/vehicle/sealed/modular/V)
	vehicle = V

/datum/vehicle_part/proc/on_remove(obj/vehicle/sealed/modular/V)
	vehicle = null

/// Called before the vehicle is deleted, while it still has a location. Parts holding items spill them here.
/datum/vehicle_part/proc/on_vehicle_destroy(obj/vehicle/sealed/modular/V)
	return

/datum/vehicle_part/proc/on_break()
	if(vehicle)
		SEND_SIGNAL(vehicle, COMSIG_VEHICLE_PART_BROKEN, src)
		vehicle.recalculate_stats()

/datum/vehicle_part/proc/on_repair()
	if(vehicle)
		SEND_SIGNAL(vehicle, COMSIG_VEHICLE_PART_REPAIRED, src)
		vehicle.recalculate_stats()

/// Wraps this part in a carryable item. The item takes ownership of the part, so it must not be on a vehicle.
/datum/vehicle_part/proc/create_item(atom/location)
	return new /obj/item/vehicle_part(location, src)

/datum/vehicle_part/proc/get_condition_text()
	if(!is_functional())
		return "[name]: broken"
	if(get_wear_ratio() >= VEHICLE_WEAR_NOTICE_FRACTION)
		return "[name]: [round(get_integrity_ratio() * 100)]%, [round(get_wear_ratio() * 100)]% worn"
	return "[name]: [round(get_integrity_ratio() * 100)]%"
