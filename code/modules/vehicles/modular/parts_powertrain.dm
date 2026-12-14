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
	/// How hot the engine runs, from 0 (cold) to 1 (boiled over). It cools down on its own once it is worked less or switched off.
	var/heat = 0
	/// Whether the engine has boiled over and will stay dead until it cools off
	var/overheated = FALSE
	/// Whether the engine can run hot at all. Motors and animals do their own kind of tiring.
	var/runs_hot = TRUE
	/// Whether the engine has a sump of oil and a radiator to look after. Motors and animals don't.
	var/uses_fluids = TRUE
	/// Units of oil a full sump holds
	var/oil_capacity = 20
	/// How full the sump is, 0 to 1
	var/oil_level = 1
	/// How much life is left in the oil, 0 (sludge) to 1 (fresh)
	var/oil_quality = 1
	/// Units of water a full radiator holds
	var/coolant_capacity = 15
	/// How full the radiator is, 0 to 1
	var/coolant = 1
	/// Share of the radiator that is antifreeze rather than water, 0 to 1. Half and half boils off far slower.
	var/antifreeze_mix = 0
	/// Seconds the engine has been running with its sump all but dry
	var/dry_running = 0
	/// Whether the engine has seized solid. Only a rebuild frees it.
	var/seized = FALSE
	item_icon = 'icons/trash.dmi'
	item_icon_state = "engine"

/// Damaged and worn engines lose power proportionally, and a thinner fuel costs more
/datum/vehicle_part/engine/proc/get_rated_power()
	if(!is_functional())
		return 0
	var/datum/vehicle_fuel/fuel = get_vehicle_fuel(active_fuel || (length(fuel_types) ? fuel_types[1] : null))
	return power_output * get_integrity_ratio() * get_wear_efficiency() * get_heat_factor() * (fuel ? fuel.power_mult : 1)

/// An engine in the red gives up part of its power to stay in one piece
/datum/vehicle_part/engine/proc/get_heat_factor()
	return heat >= VEHICLE_HEAT_WARN ? 1 - VEHICLE_HEAT_POWER_LOSS : 1

/// How hot the engine settles at under that load, 0 (idling) to 1 (flat out). A healthy engine stays out of the red.
/datum/vehicle_part/engine/proc/get_target_heat(load)
	. = clamp(load, 0, 1) * (0.5 + 0.7 * (1 - get_integrity_ratio())) + get_wear_ratio() * 0.2
	// A radiator running low can't carry the heat away
	if(uses_fluids)
		. += (1 - coolant) * VEHICLE_COOLANT_HEAT

/// 0 when the engine runs cool, 1 in the red, 2 once it has boiled over
/datum/vehicle_part/engine/proc/get_heat_tier()
	if(overheated)
		return 2
	return heat >= VEHICLE_HEAT_WARN ? 1 : 0

/**
 * Warms or cools the engine for a stretch of time, under a load from 0 to 1. A running engine heads for
 * the temperature that load gives, a stopped one for cold. Returns TRUE when it moved into another tier.
 */
/datum/vehicle_part/engine/proc/update_heat(seconds, load, running)
	if(!runs_hot)
		return FALSE
	var/before = get_heat_tier()
	var/target = (running && is_functional()) ? get_target_heat(load) : 0
	if(heat < target)
		heat = min(target, heat + VEHICLE_HEAT_RATE * seconds)
	else
		heat = max(target, heat - VEHICLE_COOL_RATE * seconds * (running ? 1 : 2))
	if(heat >= 1)
		overheated = TRUE
	else if(overheated && heat < VEHICLE_HEAT_RESTART)
		overheated = FALSE
	return get_heat_tier() != before

/// Heats the engine up at once. Returns TRUE when it moved into another tier.
/datum/vehicle_part/engine/proc/add_heat(amount)
	if(!runs_hot)
		return FALSE
	var/before = get_heat_tier()
	heat = min(1, heat + amount)
	if(heat >= 1)
		overheated = TRUE
	return get_heat_tier() != before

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
	return !overheated && !!get_usable_fuel() && (!needs_ignition || vehicle?.has_ignition_power())

/// Whether this engine is part of the vehicle's electrical system, and so wants a battery fitted
/datum/vehicle_part/engine/proc/uses_battery()
	return TRUE

/// What the vehicle says when this engine can't be started
/datum/vehicle_part/engine/proc/get_no_start_text()
	if(overheated)
		return "is too hot to start, and needs to cool off"
	if(needs_ignition && get_usable_fuel() && !vehicle?.has_ignition_power())
		return "clicks, but the battery is too flat to turn it over. [vehicle.get_flat_battery_advice()]"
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

/datum/vehicle_part/engine/get_wear_notice(level)
	if(level >= 2)
		return "The [name] is knocking and drinking fuel. Change the oil or rebuild it before it seizes."
	return "The [name] is running rough."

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
	runs_hot = FALSE
	uses_fluids = FALSE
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
	/// Whether the tank is split and what is in it is running out
	var/leaking = FALSE

/datum/vehicle_part/fuel_tank/New(x = 0, y = 0)
	. = ..()
	fuel_stock = list()
	if(starting_fuel && starting_fuel_fraction > 0)
		add_fuel(starting_fuel, capacity * starting_fuel_fraction, TRUE)

/datum/vehicle_part/fuel_tank/get_mass()
	return mass + fuel_amount * VEHICLE_FUEL_MASS

/// Fuel lost through a split, a bit of everything the tank holds. It works on a broken tank too. Returns how much ran out.
/datum/vehicle_part/fuel_tank/proc/leak_out(amount)
	if(amount <= 0 || fuel_amount <= 0)
		return 0
	var/lost = min(amount, fuel_amount)
	var/share = lost / fuel_amount
	for(var/type in fuel_stock.Copy())
		fuel_stock[type] -= fuel_stock[type] * share
		if(fuel_stock[type] <= 0.001)
			fuel_stock -= type
	fuel_amount = max(fuel_amount - lost, 0)
	if(fuel_amount <= 0.001)
		drain()
	return lost

/// A tank that gives out with fuel in it may go up
/datum/vehicle_part/fuel_tank/on_break()
	. = ..()
	vehicle?.tank_gives_out(src)

/// Any repair patches the split
/datum/vehicle_part/fuel_tank/repair(amount)
	. = ..()
	if(. > 0)
		leaking = FALSE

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
	return "[.] ([round(fuel_amount)]/[capacity][length(held) ? ": [held.Join(", ")]" : ""][leaking ? ", leaking" : ""])"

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
	/// Air in the tyre, from 1 (full) to 0 (flat)
	var/pressure = 1
	/// Pressure lost for each tile rolled, while the tyre is punctured
	var/leak = 0
	/// Tiles the tape on a taped-up puncture has left before it lets go, or 0 when there is no tape on the tyre
	var/patch_life = 0
	/// Whether the driver has been told this leaking tyre is going soft
	var/soft_warned = FALSE
	/// How many times harder a hit has to be to burst this tyre, compared with an ordinary one
	var/blowout_resist = 1
	/// Share of the usual air a punctured tyre loses for each tile
	var/leak_mult = 1
	/// Share of its grip the tyre keeps with no air in it
	var/flat_grip = VEHICLE_FLAT_GRIP
	/// Share of the drag and rim wear of an ordinary flat tyre that this one has when flat
	var/flat_drag = 1

/// Treads wear smooth, and smooth treads let go of the ground
/datum/vehicle_part/wheel/proc/get_grip()
	return grip * get_wear_efficiency()

/// A tyre with the air going out of it grips less and less, down to its flat grip when it is empty
/datum/vehicle_part/wheel/proc/get_pressure_factor()
	if(pressure >= VEHICLE_FLAT_PRESSURE)
		return 1
	return flat_grip + (1 - flat_grip) * pressure / VEHICLE_FLAT_PRESSURE

/datum/vehicle_part/wheel/get_wear_efficiency()
	return ..() * get_pressure_factor()

/// How well the wheel holds the road, 0 when it is gone
/datum/vehicle_part/wheel/proc/get_road_efficiency()
	return is_functional() ? get_wear_efficiency() : 0

/datum/vehicle_part/wheel/proc/is_flat()
	return is_functional() && pressure < VEHICLE_FLAT_PRESSURE

/// How flat the tyre is, from 0 (hard) to 1 (no air at all)
/datum/vehicle_part/wheel/proc/get_deflation()
	if(!is_functional())
		return 0
	return (1 - clamp(pressure / VEHICLE_FLAT_PRESSURE, 0, 1)) * flat_drag

/datum/vehicle_part/wheel/needs_swap()
	return ..() || is_flat()

/datum/vehicle_part/wheel/get_swap_urgency()
	return max(..(), get_deflation())

/datum/vehicle_part/wheel/get_wear_notice(level)
	if(level >= 2)
		return "The tyres are nearly bald and barely hold the road. They badly need replacing."
	return "The tread is wearing thin and the tyres are losing their bite."

/// Lets the air out, slowly when slow is set and all at once when it is not
/datum/vehicle_part/wheel/proc/puncture(slow = TRUE)
	patch_life = 0
	soft_warned = FALSE
	if(slow)
		leak = max(leak, VEHICLE_LEAK_PER_TILE * leak_mult)
		return
	pressure = 0
	leak = 0

/// Loses a tile's worth of air. Returns TRUE if the tyre is leaking.
/datum/vehicle_part/wheel/proc/leak_air()
	if(leak <= 0 || pressure <= 0)
		return FALSE
	pressure = max(0, pressure - leak)
	return TRUE

/// Whether the tyre has a puncture, tape or too little air, and so would gain from a proper repair
/datum/vehicle_part/wheel/proc/needs_plug()
	return is_functional() && (leak > 0 || patch_life > 0 || pressure < 1)

/// Tapes up a puncture and puts some air back. The tape only holds for a while. Returns FALSE when there was nothing to mend.
/datum/vehicle_part/wheel/proc/patch()
	if(!is_functional() || (leak <= 0 && pressure >= VEHICLE_PATCHED_PRESSURE))
		return FALSE
	leak = 0
	pressure = max(pressure, VEHICLE_PATCHED_PRESSURE)
	patch_life = VEHICLE_PATCH_TILES
	soft_warned = FALSE
	return TRUE

/// A proper repair, done with the wheel off the vehicle: the puncture is plugged and the tyre pumped up hard. Returns FALSE when there was nothing to mend.
/datum/vehicle_part/wheel/proc/plug()
	if(!needs_plug())
		return FALSE
	leak = 0
	patch_life = 0
	pressure = 1
	soft_warned = FALSE
	return TRUE

/// Wears the tape on a taped-up tyre down by a tile. Returns TRUE when it lets go and the tyre starts to leak again.
/datum/vehicle_part/wheel/proc/age_patch()
	if(patch_life <= 0)
		return FALSE
	if(!is_functional())
		patch_life = 0
		return FALSE
	patch_life--
	if(patch_life > 0)
		return FALSE
	leak = VEHICLE_LEAK_PER_TILE * leak_mult
	soft_warned = FALSE
	return TRUE

/datum/vehicle_part/wheel/on_repair()
	pressure = 1
	leak = 0
	patch_life = 0
	soft_warned = FALSE
	return ..()

/datum/vehicle_part/wheel/get_condition_text()
	. = ..()
	if(!is_functional())
		return .
	if(is_flat())
		return "[.] (flat)"
	if(leak > 0)
		return "[.] (leaking)"
	if(patch_life > 0)
		return "[.] (taped)"

/// Fat treads that bite into mud, sand and shallows, at the cost of weight
/datum/vehicle_part/wheel/offroad
	name = "off-road wheel"
	desc = "Deep treads that keep a vehicle moving through mud and water."
	mass = 35
	max_integrity = 70
	grip = 0.6
	max_load = 800

/// A tyre with a stiff reinforced sidewall: it takes a lot to burst, loses air slowly and still rolls when it is flat
/datum/vehicle_part/wheel/runflat
	name = "run-flat wheel"
	desc = "A tyre with a stiff reinforced sidewall. It takes a lot to burst it, it loses air slowly, and it still carries the vehicle when it is flat."
	mass = 30
	max_integrity = 70
	max_load = 700
	blowout_resist = VEHICLE_RUNFLAT_BLOWOUT
	leak_mult = VEHICLE_RUNFLAT_LEAK
	flat_grip = VEHICLE_RUNFLAT_GRIP
	flat_drag = VEHICLE_RUNFLAT_DRAG
