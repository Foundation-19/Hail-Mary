//Vehicle control flags

#define VEHICLE_CONTROL_PERMISSION 1
#define VEHICLE_CONTROL_DRIVE 2
#define VEHICLE_CONTROL_KIDNAPPED 4 //Can't leave vehicle voluntarily, has to resist.
#define VEHICLE_CONTROL_EQUIPMENT 8 //Can fire the vehicle's hardpoints.


//Car trait flags
#define CAN_KIDNAP 1

//Modular vehicle part slots. A cell of the vehicle grid holds at most one part per slot.
#define VPART_SLOT_FRAME "frame"
#define VPART_SLOT_ENGINE "engine"
#define VPART_SLOT_FUEL_TANK "fuel_tank"
#define VPART_SLOT_WHEEL "wheel"
#define VPART_SLOT_SEAT "seat"
#define VPART_SLOT_ARMOR "armor"
#define VPART_SLOT_CARGO "cargo"
#define VPART_SLOT_HARDPOINT "hardpoint"
#define VPART_SLOT_DOOR "door"
#define VPART_SLOT_WINDOW "window"
#define VPART_SLOT_HITCH "hitch"
#define VPART_SLOT_TOOL "tool"
#define VPART_SLOT_BATTERY "battery"

//Modular vehicle part flags
#define VPART_ESSENTIAL (1<<0) //The vehicle cannot be driven while this part is broken.

//Modular vehicle tuning
#define VEHICLE_POWER_DELAY_CONSTANT 0.4 //movedelay = this / (power / mass)
#define VEHICLE_MIN_MOVEDELAY 0.5
#define VEHICLE_MAX_MOVEDELAY 10
#define VEHICLE_FUEL_MASS 0.1 //mass of one unit of fuel
#define VEHICLE_REPAIR_AMOUNT 25 //integrity restored by one welder pass
#define VEHICLE_RAM_COOLDOWN 15
#define VEHICLE_RAM_DAMAGE 12 //damage dealt to whatever is rammed, before the vehicle's mass factor
#define VEHICLE_SALVAGE_BROKEN_CHANCE 25 //percent chance a broken part survives a wrecked vehicle
#define VEHICLE_SALVAGE_INTEGRITY 0.5 //most integrity (as a fraction) a part keeps when salvaged from a wreck
#define VEHICLE_LANDED_SLOWDOWN 8 //movedelay multiplier while an aircraft is on the ground
#define VEHICLE_SMOKE_COOLDOWN 100
#define VEHICLE_CARGO_ITEM_MASS 1 //mass of a trunk's contents per point of item weight class
#define VEHICLE_TERRAIN_DRAG 0.35 //fraction of a turf's slowdown that becomes extra movedelay on a wheel with no grip
#define VEHICLE_MAX_TERRAIN_DRAG 4 //most a rough surface can multiply the movedelay by
#define VEHICLE_DAMAGE_SMOKE_FRACTION 0.5 //an engine below this fraction of its integrity smokes while running
#define VEHICLE_WINDOW_SIGHT_RANGE 7 //how far away somebody can still make out who is behind a window

//Modular vehicle wear. Wear is separate from damage: welding mends integrity, a service with a screwdriver mends wear.
#define VEHICLE_WEAR_MAX 100
#define VEHICLE_ENGINE_WEAR_PER_SECOND 0.03 //wear an engine picks up for each second it runs
#define VEHICLE_WHEEL_WEAR_PER_MOVE 0.05 //wear a wheel picks up for each tile, before terrain and weather
#define VEHICLE_WEAR_POWER_LOSS 0.5 //share of its power a fully worn engine loses
#define VEHICLE_WEAR_FUEL_PENALTY 0.5 //extra fuel a fully worn engine burns
#define VEHICLE_WEAR_GRIP_LOSS 0.6 //share of its grip a fully worn wheel loses
#define VEHICLE_WEAR_ROLLING_DRAG 0.4 //extra movedelay when every wheel is fully worn
#define VEHICLE_SERVICE_AMOUNT 25 //wear removed by one pass with a screwdriver
#define VEHICLE_WEAR_NOTICE_FRACTION 0.1 //a part has to be this worn before it is mentioned

//Modular vehicle electrics, in battery units. One unit is VEHICLE_CELL_UNIT_CHARGE of a power cell.
#define VEHICLE_BATTERY_START_COST 10
#define VEHICLE_ALTERNATOR_RATE 1.5 //charge per second a running combustion engine puts back
#define VEHICLE_HEADLIGHT_DRAW 0.4 //charge per second the headlights take, plus whatever extra lamps ask for
#define VEHICLE_CELL_UNIT_CHARGE 20
#define VEHICLE_WEATHER_CACHE_TIME 20 //deciseconds the weather over a vehicle is remembered for

//Mounted turrets
#define VEHICLE_TURRET_RANGE 7
#define VEHICLE_TURRET_SHOT_DRAW 1 //battery charge each turret shot takes

//Modular vehicle signals
#define COMSIG_VEHICLE_PART_INSTALLED "vehicle_part_installed" //from base of /obj/vehicle/sealed/modular/install_part(): (datum/vehicle_part/part)
#define COMSIG_VEHICLE_PART_REMOVED "vehicle_part_removed" //from base of /obj/vehicle/sealed/modular/remove_part(): (datum/vehicle_part/part)
#define COMSIG_VEHICLE_PART_DAMAGED "vehicle_part_damaged" //from /datum/vehicle_part/take_damage(): (datum/vehicle_part/part, amount)
#define COMSIG_VEHICLE_PART_BROKEN "vehicle_part_broken" //from /datum/vehicle_part/take_damage(): (datum/vehicle_part/part)
#define COMSIG_VEHICLE_PART_REPAIRED "vehicle_part_repaired" //from /datum/vehicle_part/repair() when a broken part works again: (datum/vehicle_part/part)
#define COMSIG_VEHICLE_STATS_UPDATED "vehicle_stats_updated" //from /obj/vehicle/sealed/modular/recalculate_stats()
#define COMSIG_VEHICLE_ENGINE_STARTED "vehicle_engine_started"
#define COMSIG_VEHICLE_ENGINE_STOPPED "vehicle_engine_stopped"
#define COMSIG_VEHICLE_OUT_OF_FUEL "vehicle_out_of_fuel"
#define COMSIG_VEHICLE_HARDPOINT_FIRED "vehicle_hardpoint_fired" //from /datum/vehicle_part/hardpoint/fire(): (datum/vehicle_part/hardpoint/weapon, atom/target)
