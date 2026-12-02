/**
 * A kind of fuel a vehicle can burn, keyed by the reagent that carries it.
 * Add a subtype to teach vehicles a new fuel, then list its reagent in the fuel_types of every engine that can burn it.
 */
/datum/vehicle_fuel
	var/name = "fuel"
	var/reagent
	/// Multiplies the rated power of an engine burning it
	var/power_mult = 1
	/// Multiplies how much of it an engine burns for the same work
	var/use_mult = 1

/datum/vehicle_fuel/gasoline
	name = "welding fuel"
	reagent = /datum/reagent/fuel

/// Cleaner and cheaper to make, but it carries less energy
/datum/vehicle_fuel/ethanol
	name = "ethanol"
	reagent = /datum/reagent/consumable/ethanol
	power_mult = 0.8
	use_mult = 1.5

/// Crude, thick, and fine for engines built for it
/datum/vehicle_fuel/oil
	name = "oil"
	reagent = /datum/reagent/oil
	power_mult = 0.9
	use_mult = 1.25

GLOBAL_LIST_INIT(vehicle_fuels, init_vehicle_fuels())

/proc/init_vehicle_fuels()
	. = list()
	for(var/fuel_path in subtypesof(/datum/vehicle_fuel))
		var/datum/vehicle_fuel/fuel = new fuel_path
		.[fuel.reagent] = fuel

/// The fuel a reagent counts as, or null if it is not a vehicle fuel
/proc/get_vehicle_fuel(reagent)
	return GLOB.vehicle_fuels[reagent]

/datum/vehicle_part/engine
	name = "engine"
	desc = "Turns fuel into motion."
	slot = VPART_SLOT_ENGINE
	part_flags = VPART_ESSENTIAL
	max_integrity = 120
	mass = 120
	wears_down = TRUE
	wear_penalty = VEHICLE_WEAR_POWER_LOSS
	/// Whether the engine turns over on battery power. Engines that don't can start with a dead battery.
	var/needs_ignition = TRUE
	/// Whether running the engine puts charge back in the battery
	var/charges_battery = TRUE
	/// Rated output, compared against total vehicle mass to get the move delay
	var/power_output = 60
	/// Reagents this engine can burn, best first. It burns the first one the vehicle has any of.
	var/list/fuel_types = list(/datum/reagent/fuel, /datum/reagent/consumable/ethanol)
	/// What the engine is burning right now, kept up to date by the vehicle's stats
	var/active_fuel
	/// Fuel burned per second while the engine runs
	var/idle_fuel_rate = 0.05
	/// Fuel burned per tile moved
	var/fuel_per_move = 0.1
	var/engine_sound = 'sound/vehicles/carrev.ogg'
	/// How long engine_sound plays in deciseconds, so the idle loop can follow itself without gaps
	var/engine_sound_length = 19
	/// Whether the engine can be heard turning over. Draft animals can't.
	var/idle_sound = TRUE
	item_icon = 'icons/trash.dmi'
	item_icon_state = "engine"

/// Damaged and worn engines lose power proportionally, and a thinner fuel costs more
/datum/vehicle_part/engine/proc/get_rated_power()
	if(!is_functional())
		return 0
	var/datum/vehicle_fuel/fuel = get_vehicle_fuel(active_fuel || (length(fuel_types) ? fuel_types[1] : null))
	return power_output * get_integrity_ratio() * get_wear_efficiency() * (fuel ? fuel.power_mult : 1)

/// The first fuel this engine burns that the vehicle has any of, or null
/datum/vehicle_part/engine/proc/get_usable_fuel()
	if(!vehicle)
		return null
	for(var/fuel_path in fuel_types)
		if(vehicle.get_fuel_amount(fuel_path) > 0)
			return fuel_path

/datum/vehicle_part/engine/proc/select_fuel()
	active_fuel = get_usable_fuel()

/// Whether the engine has what it needs to be started
/datum/vehicle_part/engine/proc/can_start()
	return !!get_usable_fuel() && (!needs_ignition || vehicle?.has_ignition_power())

/// Whether this engine is part of the vehicle's electrical system, and so wants a battery fitted
/datum/vehicle_part/engine/proc/uses_battery()
	return TRUE

/// What the vehicle says when this engine can't be started
/datum/vehicle_part/engine/proc/get_no_start_text()
	if(needs_ignition && get_usable_fuel() && !vehicle?.has_ignition_power())
		return "clicks, but the battery is too flat to turn it over"
	return "is out of fuel"

/// What the vehicle says when this engine gives out
/datum/vehicle_part/engine/proc/get_stall_text()
	return "sputters and dies"

/**
 * Burns what the engine runs on for a stretch of time, or for one tile when per_move is set.
 * It burns the first fuel it likes that the vehicle still has, and a fuel that runs out part way
 * is made up from the next one. Returns TRUE if the engine was fully fed.
 */
/datum/vehicle_part/engine/proc/run_cycle(seconds, per_move = FALSE)
	if(!vehicle)
		return FALSE
	var/base = (per_move ? fuel_per_move : idle_fuel_rate * seconds) * (1 + get_wear_ratio() * VEHICLE_WEAR_FUEL_PENALTY)
	if(base <= 0)
		return TRUE
	var/owed = 1
	for(var/fuel_path in fuel_types)
		var/datum/vehicle_fuel/fuel = get_vehicle_fuel(fuel_path)
		if(!fuel)
			continue
		var/rate = base * fuel.use_mult
		var/burned = vehicle.consume_fuel(fuel_path, rate * owed)
		if(burned > 0)
			owed -= burned / rate
		if(owed <= 0.001)
			return TRUE
	return FALSE

/// A word on how the engine is doing, for examine text. Null when there is nothing to add.
/datum/vehicle_part/engine/proc/get_status_text()
	return null

/datum/vehicle_part/engine/on_remove(obj/vehicle/sealed/modular/V)
	active_fuel = null
	return ..()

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

/**
 * An engine made of animals. It burns no fuel: it tires as it pulls and recovers while standing,
 * and can be fed to get it going again. Tired animals pull more slowly.
 */
/datum/vehicle_part/engine/animal
	name = "draft animal"
	desc = "Not an engine at all. It needs feeding, not fuel."
	fuel_types = list()
	wears_down = FALSE
	needs_ignition = FALSE
	charges_battery = FALSE
	idle_sound = FALSE
	var/max_energy = 100
	var/energy = 100
	/// Energy spent per tile pulled
	var/energy_per_move = 1.5
	/// Energy recovered per second of rest
	var/recovery_per_second = 0.5
	/// The animal won't set off again until it has caught its breath
	var/start_threshold = 15
	/// Below this fraction of its energy the animal slows down
	var/tired_fraction = 0.25
	/// Energy gained per unit of nutriment in the food it is given
	var/energy_per_nutriment = 4
	var/last_energy_update = 0

/datum/vehicle_part/engine/animal/New(x = 0, y = 0)
	. = ..()
	last_energy_update = world.time

/// Catches up on the rest the animal has had since it was last looked at
/datum/vehicle_part/engine/animal/proc/update_energy()
	var/elapsed = world.time - last_energy_update
	last_energy_update = world.time
	if(elapsed > 0 && is_functional())
		energy = min(max_energy, energy + recovery_per_second * elapsed * 0.1)
	return energy

/datum/vehicle_part/engine/animal/proc/is_tired()
	return update_energy() < max_energy * tired_fraction

/datum/vehicle_part/engine/animal/get_rated_power()
	if(!is_functional())
		return 0
	return power_output * get_integrity_ratio() * (is_tired() ? 0.5 : 1)

/datum/vehicle_part/engine/animal/get_usable_fuel()
	return null

/datum/vehicle_part/engine/animal/uses_battery()
	return FALSE

/datum/vehicle_part/engine/animal/can_start()
	return is_functional() && update_energy() >= start_threshold

/datum/vehicle_part/engine/animal/get_no_start_text()
	return "has animals too tired to pull"

/datum/vehicle_part/engine/animal/get_stall_text()
	return "comes to a halt as the animals can't pull any further"

/datum/vehicle_part/engine/animal/run_cycle(seconds, per_move = FALSE)
	update_energy()
	if(per_move)
		energy = max(0, energy - energy_per_move)
	return energy > 0

/datum/vehicle_part/engine/animal/get_status_text()
	var/fraction = update_energy() / max_energy
	if(fraction >= 0.75)
		return "fresh"
	if(fraction >= tired_fraction)
		return "working hard"
	return "exhausted"

/datum/vehicle_part/engine/animal/get_condition_text()
	. = ..()
	return "[.] ([get_status_text()])"

/// Feeds the animals, using the food up. Returns TRUE if the item was food for them, whether or not they ate it.
/datum/vehicle_part/engine/animal/proc/feed(obj/item/reagent_containers/food/snacks/food, mob/user)
	var/nutrition = food.reagents?.get_reagent_amount(/datum/reagent/consumable/nutriment) || 0
	if(nutrition <= 0)
		return FALSE
	if(update_energy() >= max_energy - 1)
		to_chat(user, span_notice("The animals aren't hungry or tired."))
		return TRUE
	energy = min(max_energy, energy + nutrition * energy_per_nutriment)
	if(vehicle)
		playsound(vehicle, 'sound/items/eatfood.ogg', 30, TRUE)
	to_chat(user, span_notice("You feed [food] to the animals. They look [get_status_text()]."))
	qdel(food)
	vehicle?.recalculate_stats()
	return TRUE

/datum/vehicle_part/fuel_tank
	name = "fuel tank"
	desc = "Holds fuel. Heavier when full."
	slot = VPART_SLOT_FUEL_TANK
	max_integrity = 80
	mass = 25
	/// What the tank is filled with when the vehicle is built
	var/starting_fuel = /datum/reagent/fuel
	var/capacity = 300
	/// Total fuel held, whatever it is. fuel_stock holds the breakdown.
	var/fuel_amount = 0
	/// Reagent type = units. A tank can hold a mix, and engines burn whichever they prefer first.
	var/list/fuel_stock
	/// Fraction of capacity the tank holds when the vehicle is built
	var/starting_fuel_fraction = 0.5

/datum/vehicle_part/fuel_tank/New(x = 0, y = 0)
	. = ..()
	fuel_stock = list()
	if(starting_fuel && starting_fuel_fraction > 0)
		add_fuel(starting_fuel, capacity * starting_fuel_fraction, TRUE)

/datum/vehicle_part/fuel_tank/get_mass()
	return mass + fuel_amount * VEHICLE_FUEL_MASS

/datum/vehicle_part/fuel_tank/proc/get_fuel(type)
	return fuel_stock[type] || 0

/// Returns how much fuel was actually added. Only fuels vehicles know how to burn go in, and a broken tank holds nothing unless force is set.
/datum/vehicle_part/fuel_tank/proc/add_fuel(type, amount, force = FALSE)
	if(!get_vehicle_fuel(type) || amount <= 0 || (!force && !is_functional()))
		return 0
	var/added = min(amount, capacity - fuel_amount)
	if(added <= 0)
		return 0
	fuel_stock[type] = get_fuel(type) + added
	fuel_amount += added
	return added

/// Returns how much of that fuel was actually drained.
/datum/vehicle_part/fuel_tank/proc/remove_fuel(amount, type)
	if(amount <= 0 || !is_functional())
		return 0
	var/removed = min(amount, get_fuel(type))
	if(removed <= 0)
		return 0
	fuel_stock[type] = get_fuel(type) - removed
	if(fuel_stock[type] <= 0)
		fuel_stock -= type
	fuel_amount = max(fuel_amount - removed, 0)
	return removed

/// Empties the tank, returns how much was in it
/datum/vehicle_part/fuel_tank/proc/drain()
	. = fuel_amount
	fuel_stock = list()
	fuel_amount = 0

/datum/vehicle_part/fuel_tank/get_condition_text()
	. = ..()
	var/list/held = list()
	for(var/type in fuel_stock)
		var/datum/vehicle_fuel/fuel = get_vehicle_fuel(type)
		held += "[round(fuel_stock[type])] [fuel ? fuel.name : "fuel"]"
	return "[.] ([round(fuel_amount)]/[capacity][length(held) ? ": [held.Join(", ")]" : ""])"

/datum/vehicle_part/wheel
	name = "wheel"
	desc = "Round, thankfully."
	slot = VPART_SLOT_WHEEL
	max_integrity = 50
	mass = 20
	wears_down = TRUE
	wear_penalty = VEHICLE_WEAR_GRIP_LOSS
	/// Total vehicle mass this wheel can carry before the vehicle slows down
	var/max_load = 600
	/// How much of a rough surface's drag this wheel shrugs off, from 0 (none) to 1 (all of it)
	var/grip = 0

/// Treads wear smooth, and smooth treads let go of the ground
/datum/vehicle_part/wheel/proc/get_grip()
	return grip * get_wear_efficiency()

/// Fat treads that bite into mud, sand and shallows, at the cost of weight
/datum/vehicle_part/wheel/offroad
	name = "off-road wheel"
	desc = "Deep treads that keep a vehicle moving through mud and water."
	mass = 35
	max_integrity = 70
	grip = 0.6
