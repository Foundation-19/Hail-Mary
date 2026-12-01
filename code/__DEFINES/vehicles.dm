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
