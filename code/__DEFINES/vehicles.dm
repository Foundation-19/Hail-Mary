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

//Modular vehicle drivetrain
#define VGEAR_PARK "park"
#define VGEAR_REVERSE "reverse"
#define VGEAR_NEUTRAL "neutral"
#define VGEAR_DRIVE "drive"
#define VEHICLE_IDLE_RPM 800
#define VEHICLE_REDLINE_RPM 6000
#define VEHICLE_REVERSE_SPEED_CAP 0.35 //most of its top speed a vehicle manages backwards
#define VEHICLE_LAUNCH_FRACTION 0.4 //share of the target speed a vehicle pulls away at before it builds up speed
#define VEHICLE_ACCEL_STEP 0.15 //speed fraction gained with each tile while accelerating
#define VEHICLE_COAST_TIME 6 //deciseconds without a move before a vehicle counts as stopped
#define VEHICLE_STALL_GEAR_CAP 0.55 //a manual gearbox stalls if the vehicle pulls away from rest in a gear taller than this
#define VEHICLE_SHIFT_SPEED_LIMIT 0.25 //fastest a vehicle can be going and still be put in Park or swapped between Drive and Reverse
#define VEHICLE_OVERREV_SPEED_RATIO 1.6 //downshifting into a gear this far below the current speed over-revs the engine
#define VEHICLE_OVERREV_WEAR 3
#define VEHICLE_REV_TIME 10 //deciseconds an engine stays revved after the rev action
#define VEHICLE_TOP_GEAR_RPM_RELIEF 1.45 //the top gear is an overdrive: the engine turns this much slower for the same speed
#define VEHICLE_AUTO_SHIFT_POINT 0.85 //an automatic gearbox changes up once the vehicle passes this share of the gear's top speed
#define VEHICLE_DRIVER_AIM_GRACE 10 //deciseconds after a move that the driver still counts as steering with both hands

//Pedal, brakes, rolling and cruise control
#define VEHICLE_PEDAL_START 0.45 //how far down the pedal goes the moment the driver asks for power
#define VEHICLE_PEDAL_RISE 0.18 //further pedal travel for each tile the driver keeps asking for power
#define VEHICLE_ROLL_DRAG 0.03 //share of its top speed a vehicle sheds per tile when nothing is driving it, before its weight
#define VEHICLE_ENGINE_BRAKE 0.045 //extra share shed per tile by an engine in gear with the pedal released, before the gear's pull
#define VEHICLE_BRAKE_STEP 0.2 //extra share shed per tile with the brake held down
#define VEHICLE_BRAKE_HOLD 4 //deciseconds one brake input keeps the brake pressed
#define VEHICLE_KEY_GRACE 2 //deciseconds past the end of a step before a driver who hasn't moved again counts as having let go
#define VEHICLE_MIN_ROLL_SPEED 0.1 //a rolling vehicle that would slow below this share of its top speed comes to rest
#define VEHICLE_CRUISE_MIN 0.2 //slowest speed share cruise control can hold
#define VEHICLE_CRUISE_STEP 0.05
#define VEHICLE_STEER_SCRUB 0.06 //share of its speed a vehicle sheds for turning through 45 degrees, before grip and differential
#define VEHICLE_WHEEL_LOCK 8 //notches the wheel turns either way from centre
#define VEHICLE_WHEEL_RATE 2 //notches the wheel moves per tile driven under the driver's hands, toward wherever the key asks for
#define VEHICLE_WHEEL_RETURN 2 //notches the wheel straightens by per tile once the driver lets go of it
#define VEHICLE_WHEEL_FULL_ANGLE 60 //degrees between the nose and a key at which the driver puts the wheel on full lock. Nearer than that, less lock
#define VEHICLE_YAW_PER_TILE 36 //degrees the nose swings in a tile at full lock and a crawl
#define VEHICLE_STEER_SPEED_LOCK 0.5 //share of its lock a vehicle loses at top speed, because the wheel can't be wound that far without skidding
#define VEHICLE_PUSH_CAPACITY 400 //vehicle mass one person can shove along flat ground. Mud and rough going cut it, and a crowd adds up
#define VEHICLE_PUSH_WINDOW 10 //deciseconds a shove counts toward the crowd pushing together
#define VEHICLE_PUSH_DELAY 8 //deciseconds between shoves when the crowd only just manages, down to half of that when they have plenty to spare
#define VEHICLE_PUSH_STEP_DELAY 6 //the delay a shoved vehicle takes a tile at before its speed is counted in
#define VEHICLE_RPM_RISE 6000 //rpm per second an engine gains when it is asked for more revs
#define VEHICLE_RPM_FALL 3500 //rpm per second an engine loses when it is let off

//Driveline: which wheels the engine drives, and how it shares power across an axle
#define VDRIVE_RWD "rwd"
#define VDRIVE_FWD "fwd"
#define VDRIVE_AWD "awd"
#define VDIFF_OPEN "open"
#define VDIFF_LIMITED "limited"
#define VDIFF_LOCKED "locked"
#define VEHICLE_AWD_GRIP_BONUS 0.3 //share of the remaining rough-ground drag that driving every wheel shrugs off
#define VEHICLE_FWD_GRIP_BONUS 0.1
#define VEHICLE_LIMITED_GRIP_BONUS 0.07
#define VEHICLE_LOCKED_GRIP_BONUS 0.15

//Modular vehicle combat
#define VEHICLE_EXPOSED_HIT_CHANCE 65 //percent of the shots that line up with an open window or door that find the person behind it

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
