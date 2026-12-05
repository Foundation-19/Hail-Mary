/// Keys that only mean something to whoever is driving a modular vehicle, and do nothing for anybody else
/datum/keybinding/vehicle
	category = CATEGORY_VEHICLE
	weight = WEIGHT_LIVING

/// The modular vehicle this mob is driving, or null
/datum/keybinding/vehicle/proc/get_car(mob/user)
	RETURN_TYPE(/obj/vehicle/sealed/modular)
	var/obj/vehicle/sealed/modular/car = user?.loc
	if(istype(car) && car.is_driver(user))
		return car

/datum/keybinding/vehicle/can_use(client/user)
	return !!get_car(user.mob)

/datum/keybinding/vehicle/down(client/user)
	var/obj/vehicle/sealed/modular/car = get_car(user.mob)
	if(!car)
		return FALSE
	use_on(car, user.mob)
	return TRUE

/// What the key does once there is a vehicle to do it to
/datum/keybinding/vehicle/proc/use_on(obj/vehicle/sealed/modular/car, mob/user)
	return

/datum/keybinding/vehicle/gearbox

/datum/keybinding/vehicle/gearbox/use_on(obj/vehicle/sealed/modular/car, mob/user)
	if(!car.has_transmission)
		to_chat(user, span_warning("[car] has no gearbox."))
		return
	shift(car, user)

/// What the key does to a vehicle that has a gearbox
/datum/keybinding/vehicle/gearbox/proc/shift(obj/vehicle/sealed/modular/car, mob/user)
	return

/datum/keybinding/vehicle/gearbox/shift_up
	hotkey_keys = list("U")
	name = "vehicle_shift_up"
	full_name = "Shift Up"
	description = "Moves the gear lever up one place: Park, Reverse, Neutral, Drive, then up through the gears on a manual gearbox"

/datum/keybinding/vehicle/gearbox/shift_up/shift(obj/vehicle/sealed/modular/car, mob/user)
	car.shift_lever(user, 1)

/datum/keybinding/vehicle/gearbox/shift_down
	hotkey_keys = list("J")
	name = "vehicle_shift_down"
	full_name = "Shift Down"
	description = "Moves the gear lever down one place, back through the gears of a manual gearbox and on toward Park"

/datum/keybinding/vehicle/gearbox/shift_down/shift(obj/vehicle/sealed/modular/car, mob/user)
	car.shift_lever(user, -1)

/datum/keybinding/vehicle/gearbox/select
	/// The gear the lever goes straight to
	var/wanted_gear

/datum/keybinding/vehicle/gearbox/select/shift(obj/vehicle/sealed/modular/car, mob/user)
	if(car.gear == wanted_gear)
		to_chat(user, span_notice("It is already in [car.get_gear_name()]."))
		return
	car.set_gear(wanted_gear, user)

/datum/keybinding/vehicle/gearbox/select/park
	hotkey_keys = list("P")
	name = "vehicle_park"
	full_name = "Park"
	description = "Puts the gear lever straight into Park. The vehicle has to be nearly stopped."
	wanted_gear = VGEAR_PARK

/datum/keybinding/vehicle/gearbox/select/reverse
	hotkey_keys = list("Unbound")
	name = "vehicle_reverse"
	full_name = "Reverse"
	description = "Puts the gear lever straight into Reverse. The vehicle has to be nearly stopped."
	wanted_gear = VGEAR_REVERSE

/datum/keybinding/vehicle/gearbox/select/neutral
	hotkey_keys = list("Unbound")
	name = "vehicle_neutral"
	full_name = "Neutral"
	description = "Puts the gear lever straight into Neutral, so the vehicle rolls freely"
	wanted_gear = VGEAR_NEUTRAL

/datum/keybinding/vehicle/gearbox/select/drive
	hotkey_keys = list("Unbound")
	name = "vehicle_drive"
	full_name = "Drive"
	description = "Puts the gear lever straight into Drive. The vehicle has to be nearly stopped to go into Drive from Reverse."
	wanted_gear = VGEAR_DRIVE

/datum/keybinding/vehicle/gearbox/manual
	hotkey_keys = list("I")
	name = "vehicle_toggle_manual"
	full_name = "Toggle Manual Gearbox"
	description = "Swaps the gearbox between automatic and manual. A manual box stalls if you pull away in a high gear."

/datum/keybinding/vehicle/gearbox/manual/shift(obj/vehicle/sealed/modular/car, mob/user)
	car.toggle_manual(user)
