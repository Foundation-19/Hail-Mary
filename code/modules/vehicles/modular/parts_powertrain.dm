/datum/vehicle_part/engine
	name = "engine"
	desc = "Turns fuel into motion."
	slot = VPART_SLOT_ENGINE
	part_flags = VPART_ESSENTIAL
	max_integrity = 120
	mass = 120
	/// Rated output, compared against total vehicle mass to get the move delay
	var/power_output = 60
	var/fuel_type = /datum/reagent/fuel
	/// Fuel burned per second while the engine runs
	var/idle_fuel_rate = 0.05
	/// Fuel burned per tile moved
	var/fuel_per_move = 0.1
	var/engine_sound = 'sound/vehicles/carrev.ogg'
	item_icon = 'icons/trash.dmi'
	item_icon_state = "engine"

/// Damaged engines lose power proportionally
/datum/vehicle_part/engine/proc/get_rated_power()
	return is_functional() ? power_output * get_integrity_ratio() : 0

/datum/vehicle_part/engine/small
	name = "small engine"
	power_output = 30
	mass = 70
	idle_fuel_rate = 0.03
	fuel_per_move = 0.06

/datum/vehicle_part/engine/v8
	name = "V8 engine"
	power_output = 120
	mass = 180
	idle_fuel_rate = 0.08
	fuel_per_move = 0.18

/datum/vehicle_part/fuel_tank
	name = "fuel tank"
	desc = "Holds fuel. Heavier when full."
	slot = VPART_SLOT_FUEL_TANK
	max_integrity = 80
	mass = 25
	var/fuel_type = /datum/reagent/fuel
	var/capacity = 300
	var/fuel_amount = 0
	/// Fraction of capacity the tank holds when the vehicle is built
	var/starting_fuel_fraction = 0.5

/datum/vehicle_part/fuel_tank/New(x = 0, y = 0)
	. = ..()
	fuel_amount = capacity * starting_fuel_fraction

/datum/vehicle_part/fuel_tank/get_mass()
	return mass + fuel_amount * VEHICLE_FUEL_MASS

/// Returns how much fuel was actually added.
/datum/vehicle_part/fuel_tank/proc/add_fuel(type, amount)
	if(type != fuel_type || amount <= 0 || !is_functional())
		return 0
	var/added = min(amount, capacity - fuel_amount)
	fuel_amount += added
	return added

/// Returns how much fuel was actually drained.
/datum/vehicle_part/fuel_tank/proc/remove_fuel(amount)
	if(amount <= 0 || !is_functional())
		return 0
	var/removed = min(amount, fuel_amount)
	fuel_amount -= removed
	return removed

/datum/vehicle_part/fuel_tank/get_condition_text()
	. = ..()
	return "[.] ([round(fuel_amount)]/[capacity])"

/datum/vehicle_part/wheel
	name = "wheel"
	desc = "Round, thankfully."
	slot = VPART_SLOT_WHEEL
	max_integrity = 50
	mass = 20
	/// Total vehicle mass this wheel can carry before the vehicle slows down
	var/max_load = 600
