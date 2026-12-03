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
#define VEHICLE_RUNOVER_MPH 5 //speed from which a vehicle hits anybody in its way, whatever the driver's intent
#define VEHICLE_RUNOVER_THROW_MPH 15 //speed from which somebody hit is flung ahead of the vehicle
#define VEHICLE_RUNOVER_DRAG 0.75 //share of its speed a vehicle keeps after plowing through somebody
#define VEHICLE_CRASH_MPH 8 //speed below which hitting something is a thud and no more
#define VEHICLE_CRASH_DAMAGE 1.2 //damage to the vehicle per mph over that
#define VEHICLE_CRASH_BODY_DAMAGE 1 //damage to each person aboard per mph over that, before a seatbelt
#define VEHICLE_CRASH_HEAVY_MPH 20 //speed from which a crash throws sparks and rattles everybody
#define VEHICLE_EJECT_MPH 25 //speed from which a crash throws out anybody not belted in
#define VEHICLE_SEATBELT_FACTOR 0.3 //share of the crash a belted rider takes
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
#define VEHICLE_REVERSE_SPEED_CAP 0.35 //most of its top speed a vehicle manages backwards, however slow it is
#define VEHICLE_REVERSE_MPH 12 //the speed the reverse gear tops out at
#define VEHICLE_METERS_PER_TILE 4.47 //a tile is this long, which makes a speed of one tile per second exactly 10 mph
#define VEHICLE_MPH_PER_TILE_SPEED 10
#define VEHICLE_ZERO_SIXTY_FACTOR 8 //seconds a flat out vehicle takes to reach 60 mph for each decisecond of its top speed delay (a 1.4 delay pickup: 11 seconds)
#define VEHICLE_ZERO_SIXTY_MPH 60
#define VEHICLE_ZERO_SIXTY_MAX_REACH 0.9 //a vehicle that can't reach 60 mph is timed to this share of its top speed instead
#define VEHICLE_LIMITER_MARGIN 1.04 //the engine's pull only dies away this far above the speed the pedal is asking for, so that speed is actually reached
#define VEHICLE_MIN_TILE_SPEED 0.5 //slowest a moving vehicle goes, in tiles per second. A tile can't take much longer than two seconds or the vehicle stops answering the controls
#define VEHICLE_CREEP_MPH 4 //where an automatic box in gear idles along with nobody on the pedal
#define VEHICLE_CREEP_THROTTLE 0.3 //how much pull the torque converter has at idle
#define VEHICLE_CREEP_DELAY 5 //deciseconds after the lever goes into gear or the brake comes off before an automatic box starts to creep
#define VEHICLE_COAST_TIME 6 //deciseconds without a move before a vehicle counts as stopped
#define VEHICLE_STALL_GEAR_CAP 0.55 //a manual gearbox stalls if the vehicle pulls away from rest in a gear taller than this
#define VEHICLE_SHIFT_MPH 8 //fastest a vehicle can be going and still be put in Park or swapped between Drive and Reverse
#define VEHICLE_OVERREV_SPEED_RATIO 1.6 //downshifting into a gear this far below the current speed over-revs the engine
#define VEHICLE_OVERREV_WEAR 3
#define VEHICLE_REV_TIME 10 //deciseconds an engine stays revved after the rev action
#define VEHICLE_TOP_GEAR_RPM_RELIEF 1.45 //the top gear is an overdrive: the engine turns this much slower for the same speed
#define VEHICLE_AUTO_SHIFT_POINT 0.85 //an automatic gearbox changes up once the vehicle passes this share of the gear's top speed
#define VEHICLE_DRIVER_AIM_GRACE 10 //deciseconds after a move that the driver still counts as steering with both hands

//Pedal, brakes, rolling and cruise control
#define VEHICLE_PEDAL_START 0.25 //how far down the pedal goes the moment the driver asks for power
#define VEHICLE_PEDAL_RISE 0.4 //further pedal travel for each second the driver keeps asking for power
#define VEHICLE_PEDAL_MAX_DT 1.5 //longest stretch, in seconds, a single tile counts toward the pedal's travel
#define VEHICLE_ROLL_DRAG 1.5 //m/s^2 a vehicle sheds to rolling resistance when nothing is driving it, before its weight
#define VEHICLE_AERO_DRAG 2.5 //m/s^2 the air takes at top speed, growing with the square of the speed
#define VEHICLE_ENGINE_BRAKE 2 //extra m/s^2 shed by an engine in gear with the pedal released, before the gear's pull
#define VEHICLE_BRAKE_DECEL 8 //m/s^2 the brakes shed with the pedal stamped on
#define VEHICLE_BRAKE_HOLD 4 //deciseconds one brake input keeps the brake pressed
#define VEHICLE_KEY_GRACE 2 //deciseconds past the end of a step before a driver who hasn't moved again counts as having let go
#define VEHICLE_CRUISE_MIN 0.2 //slowest speed share cruise control can hold
#define VEHICLE_CRUISE_STEP 0.05
#define VEHICLE_STEER_SCRUB 0.06 //share of its speed a vehicle sheds for turning through 45 degrees, before grip and differential
#define VEHICLE_STEER_MAX_ANGLE 35 //degrees the road wheels turn either way from straight at a standstill
#define VEHICLE_STEER_MIN_ANGLE 6 //the least lock a vehicle keeps however fast it goes
#define VEHICLE_STEER_LOCK_MPH 65 //speed at which the lock is down to half: a wheel wound far at speed would only skid
#define VEHICLE_GRIP_MPH 40 //speed at which full lock asks for as much grip as good tyres on a dry road have. The ask grows with the square of the speed
#define VEHICLE_SLIDE_SCRUB 0.25 //share of its speed a vehicle sheds per tile for each point of grip it asks for beyond what it has (understeer)
#define VEHICLE_SLIDE_WEAR 6 //tyre wear, in moves' worth, for each point of grip asked for beyond what there is
#define VEHICLE_SLIDE_YAW 2 //how fast the nose stops answering the wheel as the grip runs out: the yaw is divided by 1 + this * the shortfall
#define VEHICLE_SLIP_PER_SLOWDOWN 0.12 //grip a point of ground slowdown (sand, mud, wet) takes off, before off-road treads
#define VEHICLE_MAX_SLIP 0.5 //most of its grip the ground can take away
#define VEHICLE_SPINOUT_SHORTFALL 0.6 //grip asked for beyond what there is that sends the vehicle spinning
#define VEHICLE_SPIN_DEGREES 90 //how far a spin-out swings the nose
#define VEHICLE_SPIN_TIME 12 //deciseconds the driver has no say in a spin-out
#define VEHICLE_SPIN_SPEED 0.35 //share of its speed a vehicle keeps through a spin-out
#define VEHICLE_HANDBRAKE_MPH 12 //slowest a vehicle can be going for the handbrake to throw its tail out. Slower, it just stops
#define VEHICLE_HANDBRAKE_STOP 0.5 //share of its speed a vehicle keeps when the handbrake is pulled with the wheel straight
#define VEHICLE_DRIFT_TILES 3 //tiles a handbrake turn lasts
#define VEHICLE_DRIFT_YAW 1.8 //how much further the nose swings per tile in a drift, before slippery ground adds to it
#define VEHICLE_DRIFT_SCRUB 0.03 //share of its speed a drifting vehicle sheds per tile: most of it is kept
#define VEHICLE_DRIFT_WEAR 4 //tyre wear, in moves' worth, per tile of drift
#define VEHICLE_DRIFT_HEAVY_AGILITY 0.9 //a vehicle with less steer_agility than this can't hold a drift above the heavy speed
#define VEHICLE_DRIFT_HEAVY_MPH 30
#define VEHICLE_JUKE_MPH 25 //slowest a double tap of left or right swerves a vehicle a tile sideways
#define VEHICLE_JUKE_WINDOW 3 //deciseconds within which a second tap of the same steering key counts as a double tap
#define VEHICLE_JUKE_COOLDOWN 10 //deciseconds before the next swerve
#define VEHICLE_JUKE_SCRUB 0.12 //share of its speed a swerve costs
#define VEHICLE_JUKE_ROLL_MPH 60 //a swerve above this speed times the vehicle's agility spins it out. Slippery ground lowers it
#define VEHICLE_SKID_COOLDOWN 8 //deciseconds between skid noises and smoke puffs
#define VEHICLE_STEER_WIND 50 //degrees per second the driver turns the road wheels while a steering key is held
#define VEHICLE_STEER_RETURN 100 //degrees per second the wheels straighten themselves once the driver lets go
#define VEHICLE_STEER_HOLD 1.5 //deciseconds a left or right key counts as still held after it was last pressed
#define VEHICLE_WHEELBASE 5 //metres between the axles that a vehicle with a steer_agility of 1 turns as if it had
#define VEHICLE_FLIP_DELAY 5 //deciseconds an automatic's driver holds the brake at a standstill before it shifts into Reverse, or out of it
#define VEHICLE_ALIGN_STEP 45 //the headings a vehicle settles onto, in degrees: the eight directions the tiles run in
#define VEHICLE_ALIGN_WHEEL 6 //degrees of wheel turn that count as the wheels being straight, with play in the steering below it
#define VEHICLE_ALIGN_RATE 15 //most degrees per tile that a vehicle with straight wheels swings onto the nearest of its headings
#define VEHICLE_ALIGN_NOTCH 5 //degrees a released turn must have swung from the heading it started on to count as a deliberate turn, finishing on the next heading rather than falling back
#define VEHICLE_FLIP_GRACE 2 //deciseconds without the key before that wait starts over
#define VEHICLE_UI_PUSH_DELAY 3 //deciseconds between refreshes of the driver's open vehicle window while the wheel is turning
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
