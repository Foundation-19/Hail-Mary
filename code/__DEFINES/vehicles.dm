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
#define VPART_SLOT_WHEEL_GUARD "wheel_guard"
#define VPART_SLOT_ENGINE_GUARD "engine_guard"
#define VPART_SLOT_TANK_GUARD "tank_guard"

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
#define VEHICLE_COLLISION_COOLDOWN 10 //deciseconds before the same two vehicles can collide again
#define VEHICLE_COLLISION_SCRUB 0.5 //share of its speed a vehicle keeps after another runs into it
#define VEHICLE_PIT_MPH 15 //closing speed from which a glancing hit spins the other vehicle round
#define VEHICLE_PIT_MIN_ANGLE 25 //degrees between the two headings, below which the hit is from behind and only shoves
#define VEHICLE_PIT_MAX_ANGLE 155 //degrees between the two headings, above which the hit is head on
#define VEHICLE_PIT_MASS_RATIO 0.5 //how light a vehicle can be, against the one it spins out, and still manage it
#define VEHICLE_SHOVE_MASS_RATIO 1.5 //how much heavier than the other a vehicle must be to shove it aside and carry on
#define VEHICLE_SHOVE_MPH 15 //closing speed from which a heavy vehicle shoves a lighter one aside
#define VEHICLE_SHOVE_DRAG 0.6 //share of its speed a vehicle keeps after shoving another aside
#define VEHICLE_CRASH_MPH 15 //speed below which hitting something is a thud and no more, so a crawl into a wall is harmless
#define VEHICLE_CRASH_DAMAGE 0.8 //damage to the hull per mph over that
#define VEHICLE_CRASH_PART_SHARE 0.5 //share of a crash's damage that reaches the part on the side that took it: the bodywork crumples before the engine behind it does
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
#define VEHICLE_RUNECHAT_SEAT_SHIFT 16 //pixels at most a rider's runechat is slid off the middle of the vehicle toward their seat
#define VEHICLE_RUNECHAT_SINK 2 //pixels a rider's runechat overlaps the top of the vehicle's body, as one does a speaker's head

//Modular vehicle wear. Wear is separate from damage: repairs mend integrity, while oil changes, new tyres and rebuilds mend wear.
#define VEHICLE_WEAR_MAX 100
#define VEHICLE_ENGINE_WEAR_PER_SECOND 0.03 //wear an engine picks up for each second it runs
#define VEHICLE_WHEEL_WEAR_PER_MOVE 0.05 //wear a wheel picks up for each tile, before terrain and weather
#define VEHICLE_WEAR_POWER_LOSS 0.5 //share of its power a fully worn engine loses
#define VEHICLE_WEAR_FUEL_PENALTY 0.5 //extra fuel a fully worn engine burns
#define VEHICLE_WEAR_GRIP_LOSS 0.6 //share of its grip a fully worn wheel loses
#define VEHICLE_WEAR_ROLLING_DRAG 0.4 //extra movedelay when every wheel is fully worn
#define VEHICLE_WEAR_NOTICE_FRACTION 0.1 //a part has to be this worn before it is mentioned
#define VEHICLE_WEAR_WARN_LOW 0.5 //wear at which a part first tells the driver it is getting tired
#define VEHICLE_WEAR_WARN_HIGH 0.8 //wear at which a part tells the driver it badly needs a service

//Modular vehicle maintenance: engine fluids, the bonnet, diagnostics and the work orders on the console
#define VEHICLE_OIL_AGE_PER_SECOND 0.0005 //oil life an engine uses up per second it runs, more when it runs hot
#define VEHICLE_OIL_BURN_PER_SECOND 0.0003 //share of its oil a sound engine burns per second, more as it wears
#define VEHICLE_OIL_LEAK_PER_SECOND 0.002 //share of its oil a wrecked engine loses per second, scaled by its damage
#define VEHICLE_OIL_LOW 0.5 //oil level below which the engine is short of oil and wears much faster
#define VEHICLE_OIL_SEIZE 0.05 //oil level at which a running engine starts to run dry
#define VEHICLE_DRY_SEIZE_TIME 10 //seconds an engine can run dry before it seizes
#define VEHICLE_OIL_CHANGE_DUE 0.4 //oil life below which the oil wants changing
#define VEHICLE_OLD_OIL_WEAR 2 //extra wear, as a multiplier, from oil with no life left in it
#define VEHICLE_DRY_OIL_WEAR 8 //extra wear, as a multiplier, from an engine run with its oil all but gone
#define VEHICLE_OIL_CHANGE_SERVICE 50 //wear a full sump of fresh oil takes off an engine. Topping up takes off its share.
#define VEHICLE_COOLANT_BOIL_PER_SECOND 0.004 //coolant an engine in the red boils off per second
#define VEHICLE_COOLANT_LEAK_PER_SECOND 0.003 //coolant a wrecked engine loses per second, scaled by its damage
#define VEHICLE_COOLANT_HEAT 0.6 //extra working temperature an engine with an empty radiator runs at
#define VEHICLE_COOLANT_SEIZE 0.15 //coolant below which an engine that boils over seizes instead of cutting out
#define VEHICLE_FLUID_LOW 0.5 //fluid level at which the console and dashboard call it low
#define VEHICLE_USED_OIL_QUALITY 0.3 //oil life left in drained oil when it is poured back into a sump
#define VEHICLE_FRESH_DRAIN_QUALITY 0.8 //oil life above which oil drained from a sump is still clean enough to call fresh
#define VEHICLE_ANTIFREEZE_IDEAL 0.5 //share of antifreeze in the radiator that gives full protection. More does no more good.
#define VEHICLE_ANTIFREEZE_BOIL_CUT 0.6 //share of its boil-off a radiator at the ideal antifreeze mix is spared
#define VEHICLE_FIELD_KIT_CAP 0.6 //integrity, as a share, a field repair kit can bring a part up to and no further
#define VEHICLE_FIELD_KIT_REPAIR 0.3 //share of a part's integrity one charge of a field repair kit puts back
#define VEHICLE_FIELD_KIT_WEAR 3 //wear a field bodge adds to the part it holds together
#define VEHICLE_DIAGNOSTIC_TIME (3 MINUTES) //how long a multitool scan keeps the console reading exact figures
#define VEHICLE_MECH_REPAIR 40 //integrity one mechanical or electrical repair puts back
#define VEHICLE_SUSPENSION_REPAIR 0.5 //suspension wear new bushings and dampers take off
#define VEHICLE_ROTATE_SPREAD 15 //difference in wear between the most and least worn tyre before a rotation is worth it

//Ways a part is put right when it is damaged
#define VREPAIR_WELD "weld" //bodywork, frames, plating and mounts: a welding tool
#define VREPAIR_MECHANICAL "mechanical" //engines and wheels: spanners and metal parts
#define VREPAIR_ELECTRICAL "electrical" //batteries and motors: wirecutters, cable and electronics
#define VREPAIR_GLASS "glass" //windows: new panes
#define VREPAIR_TEND "tend" //draft animals: dressings

//Modular vehicle electrics, in battery units. One unit is VEHICLE_CELL_UNIT_CHARGE of a power cell.
#define VEHICLE_BATTERY_START_COST 10
#define VEHICLE_ALTERNATOR_RATE 1.5 //charge per second a running combustion engine puts back
#define VEHICLE_HEADLIGHT_DRAW 0.4 //charge per second the headlights take, plus whatever extra lamps ask for
#define VEHICLE_CELL_UNIT_CHARGE 20
#define VEHICLE_BUMP_START_MPH 8 //slowest a manual box can be rolling for dropping it into gear to turn a dead engine over
#define VEHICLE_BUMP_START_JOLT 0.7 //share of its speed a vehicle keeps through the jolt of the gear biting as it bump-starts
#define VEHICLE_JUMP_RANGE 2 //tiles apart two vehicles can be for jump leads to reach between them
#define VEHICLE_JUMP_TIME 30 //deciseconds to run jump leads between two vehicles and let the charge across
#define VEHICLE_JUMP_CHARGE 3 //starts' worth of charge jump leads give a flat battery, VEHICLE_BATTERY_START_COST each
#define VEHICLE_JUMP_CABLE 5 //lengths of cable coil it takes to make up jump leads
#define VEHICLE_JUMP_MEMORY 600 //deciseconds one end of the jump leads stays clipped on, waiting for the other end to go on another vehicle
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
#define VEHICLE_MIN_TILE_SPEED 0.5 //slowest a moving vehicle goes, in tiles per second: a walking pace of 5 mph, the crawl of a low gear at idle revs. Steering only acts once a tile, so much slower leaves the controls feeling dead
#define VEHICLE_CREEP_MPH 5 //where an automatic box in gear idles along with nobody on the pedal
#define VEHICLE_CREEP_THROTTLE 0.3 //how much pull the torque converter has at idle
#define VEHICLE_CREEP_DELAY 5 //deciseconds after the lever goes into gear or the brake comes off before an automatic box starts to creep
#define VEHICLE_COAST_TIME 6 //deciseconds without a move before a vehicle counts as stopped
#define VEHICLE_STALL_GEAR_CAP 0.55 //a manual gearbox stalls if the vehicle pulls away from rest in a gear taller than this
#define VEHICLE_SHIFT_MPH 12 //fastest a vehicle can be going and still be put in Park or swapped between Drive and Reverse
#define VEHICLE_OVERREV_RPM_RATIO 1.1 //a manual downshift that would spin the engine this far past the redline over-revs it
#define VEHICLE_OVERREV_WEAR 3
#define VEHICLE_REV_TIME 10 //deciseconds an engine stays revved after the rev action
#define VEHICLE_GEAR_TOP_RPM 5520 //revs the wheels turn the engine at when a gear is at its top speed, a little short of the redline
#define VEHICLE_TOP_GEAR_RPM_RELIEF 1.45 //the top gear is an overdrive: the engine turns this much slower for the same speed
#define VEHICLE_UPSHIFT_RPM_LIGHT 2300 //revs an automatic changes up at with the pedal up, so it settles into a tall gear to cruise
#define VEHICLE_UPSHIFT_RPM_FULL 5200 //revs it changes up at with the pedal on the floor, near the top of the power band. Between the two it follows the square of the pedal
#define VEHICLE_DOWNSHIFT_RPM_LIGHT 900 //revs an automatic changes down at with the pedal up, so coasting it drops gears without the revs flaring
#define VEHICLE_DOWNSHIFT_RPM_FULL 2100 //revs it changes down at with the pedal on the floor: a kickdown. Each must stay under half its upshift revs, or the box would hunt
#define VEHICLE_FORCED_UPSHIFT 0.97 //share of the redline at which an automatic changes up however recently it last shifted
#define VEHICLE_SHIFT_SETTLE 10 //deciseconds an automatic holds a gear after changing before it will change again
#define VEHICLE_SHIFT_TIME 3 //deciseconds an automatic's shift takes, the drive easing off while it does
#define VEHICLE_SHIFT_PULL 0.4 //share of its pull an automatic keeps through a shift
#define VEHICLE_CLUTCH_TIME 4 //deciseconds a manual shift has the clutch in, with no drive at all
#define VEHICLE_RPM_SHIFT 9000 //rpm per second the revs swing to the new gear's while it goes in
#define VEHICLE_CONVERTER_RPM 0.55 //share of the redline the torque converter lets an automatic rev to with the pedal down and the wheels slow
#define VEHICLE_CLUTCH_SLIP_RPM 0.3 //share of the redline a manual's driver slips the clutch at to pull away
#define VEHICLE_LUG_RPM 1500 //revs below which a manual box in too tall a gear lugs and pulls weakly
#define VEHICLE_LUG_MIN 0.3 //least of its pull a lugging engine keeps
#define VEHICLE_CONVERTER_BRAKE 0.5 //share of the engine's braking an automatic's torque converter passes on to the wheels
#define VEHICLE_ENGINE_PITCH_STEP 0.03 //change in the engine note's pitch that is worth retuning the clip already playing for
#define VEHICLE_DRIVER_AIM_GRACE 10 //deciseconds after a move that the driver still counts as steering with both hands

//Pedal, brakes, rolling and cruise control
#define VEHICLE_PEDAL_START 0.25 //how far down the pedal goes the moment the driver asks for power
#define VEHICLE_PEDAL_RISE 0.4 //further pedal travel for each second the driver keeps asking for power
#define VEHICLE_PEDAL_CURVE 2 //how progressive the pedal is: the speed it asks for is its travel to this power, so a light touch is a crawl and the top end comes late
#define VEHICLE_PEDAL_MAX_DT 1.5 //longest stretch, in seconds, a single tile counts toward the pedal's travel
#define VEHICLE_THROTTLE_CURVE 1.25 //the engine's pull is the pedal's travel to this power, so a light touch pulls away gently while a hard one still launches
#define VEHICLE_ROLL_DRAG 1.5 //m/s^2 a vehicle sheds to rolling resistance when nothing is driving it, before its weight
#define VEHICLE_AERO_DRAG 2.5 //m/s^2 the air takes at top speed, growing with the square of the speed
#define VEHICLE_ENGINE_BRAKE 2 //extra m/s^2 shed by an engine in gear with the pedal released at the redline, before the gear's pull. It falls with the revs
#define VEHICLE_BRAKE_DECEL 8 //m/s^2 the brakes shed with the pedal stamped on
#define VEHICLE_BRAKE_HOLD 4 //deciseconds one brake input keeps the brake pressed
#define VEHICLE_HOLD_LATCH 3 //deciseconds after a gas key was last seen that it still counts as held when its next repeat is late
#define VEHICLE_KEY_GRACE 3 //deciseconds past the end of a step before a driver who hasn't moved again counts as having let go. Held keys repeat unevenly on a laggy connection, so it is more than a tick or two
#define VEHICLE_STEP_TOLERANCE 0.05 //deciseconds a step may come before the last one is quite over. Tick times are not exact sums, and a step due on a tick must not slip to the next one
#define VEHICLE_CRUISE_MIN 0.2 //slowest speed share cruise control can hold
#define VEHICLE_CRUISE_STEP 0.05
#define VEHICLE_STEER_SCRUB 0.06 //share of its speed a vehicle sheds for turning through 45 degrees, before grip and differential
#define VEHICLE_STEER_MAX_ANGLE 35 //degrees the road wheels turn either way from straight at a standstill
#define VEHICLE_STEER_MIN_ANGLE 6 //the least lock a vehicle keeps however fast it goes
#define VEHICLE_STEER_LOCK_MPH 65 //speed at which the lock is down to half: a wheel wound far at speed would only skid
#define VEHICLE_GRIP_MPH 45 //speed at which full lock asks for as much grip as good tyres on a dry road have. The ask grows with the square of the speed
#define VEHICLE_SLIDE_SCRUB 0.2 //share of its speed a vehicle sheds per tile for each point of grip it asks for beyond what it has (understeer)
#define VEHICLE_SLIDE_WEAR 6 //tyre wear, in moves' worth, for each point of grip asked for beyond what there is
#define VEHICLE_SLIDE_YAW 2 //how fast the nose stops answering the wheel as the grip runs out: the yaw is divided by 1 + this * the shortfall
#define VEHICLE_SLIP_PER_SLOWDOWN 0.12 //grip a point of ground slowdown (sand, mud, wet) takes off, before off-road treads
#define VEHICLE_MAX_SLIP 0.5 //most of its grip the ground can take away
#define VEHICLE_SPINOUT_SHORTFALL 0.8 //grip asked for beyond what there is that sends the vehicle spinning. Short of it the vehicle only understeers and scrubs speed
#define VEHICLE_SPIN_DEGREES 90 //how far a spin-out swings the nose
#define VEHICLE_SPIN_TIME 12 //deciseconds the driver has no say in a spin-out
#define VEHICLE_SPIN_SPEED 0.35 //share of its speed a vehicle keeps through a spin-out
#define VEHICLE_HANDBRAKE_MPH 12 //slowest a vehicle can be going for the handbrake to throw its tail out. Slower, it just stops
#define VEHICLE_HANDBRAKE_STOP 0.5 //share of its speed a vehicle keeps when the handbrake is pulled with the wheel straight
#define VEHICLE_DRIFT_KICK 25 //degrees a pull on the handbrake swings the tail out at once, the nose turning that far off the way the vehicle is going
#define VEHICLE_DRIFT_ANGLE 30 //degrees a drift settles at on the throttle with the driver's hands off the wheel
#define VEHICLE_DRIFT_STEER_ANGLE 25 //degrees more a drift opens up to with the wheel wound all the way into it
#define VEHICLE_DRIFT_COUNTER_ANGLE 60 //degrees less a drift holds with the wheel wound all the way against it, enough to swing it through straight
#define VEHICLE_DRIFT_RATE 12 //degrees per tile a drift on the throttle swings toward the angle the wheel and pedal ask for
#define VEHICLE_DRIFT_RECOVER 16 //degrees per tile a drift straightens once the driver lifts off and the rear tyres bite
#define VEHICLE_DRIFT_BEND 0.4 //share of the drift angle the vehicle's path bends toward the nose per tile, which is what carries it round the corner
#define VEHICLE_DRIFT_SCRUB 0.08 //share of its speed a drift sideways at 90 degrees sheds per tile, less at a shallower angle and half on the throttle
#define VEHICLE_DRIFT_KICK_SCRUB 0.05 //share of its speed a pull on the handbrake costs
#define VEHICLE_DRIFT_KICK_COOLDOWN 5 //deciseconds before another pull on the handbrake kicks a drift under way out further
#define VEHICLE_DRIFT_EXIT_ANGLE 6 //degrees off straight at which a drift is over and the tyres grip again
#define VEHICLE_DRIFT_TRANSITION 0.75 //share of full counter-lock, held on the throttle as the drift swings through straight, that flicks it into one the other way
#define VEHICLE_DRIFT_SPIN_ANGLE 75 //degrees off its path past which a drift can't be held and the vehicle spins out
#define VEHICLE_DRIFT_WEAR 4 //tyre wear, in moves' worth, per tile of drift
#define VEHICLE_DRIFT_HEAVY_AGILITY 0.9 //a vehicle with less steer_agility than this holds a drift above the heavy speed only at a shallower angle
#define VEHICLE_DRIFT_HEAVY_MPH 30
#define VEHICLE_SKID_MARK_LIFE 1500 //deciseconds the rubber a drift leaves on the ground takes to fade
#define VEHICLE_SKID_MARKS_PER_TILE 4 //most skid marks kept on one tile, the oldest wiped as more are laid
#define VEHICLE_SKID_MARK_MAX 400 //most skid marks kept on the whole map, the oldest wiped as more are laid
#define VEHICLE_JUKE_MPH 25 //slowest a double tap of left or right swerves a vehicle a tile sideways
#define VEHICLE_JUKE_WINDOW 4 //deciseconds within which a second tap of the same steering key counts as a double tap
#define VEHICLE_JUKE_TAP_CALLS 3 //most key repeats a press can have before it is a held key rather than a tap, which a gap in a laggy connection must not turn into half of a double tap
#define VEHICLE_JUKE_COOLDOWN 10 //deciseconds before the next swerve
#define VEHICLE_JUKE_STEP_TIME 2 //deciseconds the sideways hop of a swerve takes
#define VEHICLE_JUKE_SCRUB 0.12 //share of its speed a swerve costs
#define VEHICLE_JUKE_ROLL_MPH 60 //a swerve above this speed times the vehicle's agility spins it out. Slippery ground lowers it
#define VEHICLE_SKID_COOLDOWN 8 //deciseconds between skid noises and smoke puffs
#define VEHICLE_STEER_WIND 50 //degrees per second the driver turns the road wheels while a steering key is held
#define VEHICLE_STEER_RETURN 100 //degrees per second the wheels straighten themselves once the driver lets go
#define VEHICLE_STEER_HOLD 1 //deciseconds a left or right key counts as still held after it was last seen. Held keys are seen every tick, so a bare tap winds the wheels less than VEHICLE_ALIGN_WHEEL
#define VEHICLE_STEER_TAP_MEMORY 25 //deciseconds a tap on a steering key waits for the next tile to turn the nose on, longer than a tile takes at a crawl
#define VEHICLE_STEER_GRIP_CAP 1.1 //how far past the grip the tyres have the driver winds the wheels at speed. Beyond that more lock only skids, so the driver doesn't spin a car on a dry road by holding a key
#define VEHICLE_WHEELBASE 5 //metres between the axles of a vehicle with only one row of wheels to measure, about what a two-tile car has
#define VEHICLE_MIN_WHEELBASE 8 //pixels the axles must be apart on the rig to count as two axles
#define VEHICLE_FLIP_DELAY 4 //deciseconds an automatic's driver holds the brake at a standstill before it shifts into Reverse, or out of it
#define VEHICLE_ALIGN_STEP 45 //the headings a stopped vehicle settles onto, in degrees: the eight directions the tiles run in
#define VEHICLE_HEADING_STEP 45 //the headings a moving vehicle with straight wheels settles onto, and how far one tap on a steering key turns it: the directions the tiles and the body follow
#define VEHICLE_ALIGN_WHEEL 6 //degrees of wheel turn that count as the wheels being straight, with play in the steering below it
#define VEHICLE_ALIGN_RATE 14 //most degrees per tile that a vehicle with straight wheels swings onto a heading, and never more than its wheels could turn it at that speed
#define VEHICLE_ALIGN_NOTCH 5 //degrees a released turn must have swung from the heading it started on to count as a deliberate turn, finishing on a heading past it rather than falling back
#define VEHICLE_ALIGN_OVERSHOOT 15 //most degrees a released turn swings back to finish on a heading. Swung further past one, it carries on to the next
#define VEHICLE_UNSTICK_MPH 6 //speed below which a vehicle pressed against something with its nose between two directions swings round onto a clear one

//Modular vehicle rig: the joints a body turns and hangs on, in pixels from the middle of its sprite with the nose pointing up
#define VRIG_REAR_AXLE "rear_axle" //the body turns about this when it steers
#define VRIG_FRONT_AXLE "front_axle"
#define VRIG_TOW_BAR "tow_bar" //where a trailer is hooked on, at the back
#define VRIG_TOW_EYE "tow_eye" //where it hooks on to whatever hauls it, at the front
#define VEHICLE_RIG_CELL 32 //pixels a cell of the part grid is across
#define VEHICLE_RIG_AXLE_INSET 2 //pixels the axles sit outside the middle of the end cells
#define VEHICLE_HITBOX_ALPHA 160 //alpha a pixel of a sprite needs to be solid enough to run into, so shadows, glass and haze are left out
#define VEHICLE_HITBOX_SLOP 1 //pixels a vehicle may push further into something it is already into, so rounding never stops it
#define VEHICLE_HITBOX_GRAZE 4 //pixels a vehicle may brush into anything without being stopped, like paint scraping a post
#define VEHICLE_TAIL_SCRAPE 16 //pixels the trailing end of a body may swing into scenery as it turns, scraping along it rather than stopping dead, as a real car's overhang does
#define VEHICLE_FOOTPRINT_CELL 4 //pixels across the squares a sprite's solid parts are traced out in
#define VEHICLE_FOOTPRINT_CACHE_MAX 2048 //footprints kept before the cache is emptied and refilled as they are wanted, so pixel offsets can't grow it forever
#define VEHICLE_SPRITE_CACHE_MAX 256 //sprites whose solid pixels are kept before that cache is emptied and refilled the same way
#define VEHICLE_MOB_HITBOX 20 //pixels across the middle of their tile a person takes up, whatever they wear
#define VEHICLE_HITBOX_REACH 2 //tiles beyond the ones a vehicle's box lies across that another vehicle's body could reach in from
#define VEHICLE_TRAILER_MAX_ANGLE 80 //most degrees a trailer folds in against what hauls it, short of jackknifing
#define VEHICLE_TAIL_WARN_DELAY 20 //deciseconds between complaints that the back of the body has caught on something
#define VEHICLE_LOOK_AHEAD_TILES 2 //tiles the driver's view is widened by on every side, and pushed ahead of the vehicle by at top speed
#define VEHICLE_LOOK_REFRESH 4 //deciseconds between checks on the driver's view, and what its movement takes
#define VEHICLE_FLIP_GRACE 3 //deciseconds without the key before that wait starts over
#define VEHICLE_UI_PUSH_DELAY 3 //deciseconds between refreshes of the driver's open vehicle window while the wheel is turning
#define VEHICLE_PUSH_CAPACITY 1600 //vehicle mass an ordinary person keeps rolling on flat ground: a stripped car alone, an armored one with a friend to get it going. Mud, flat tyres and a dead start all ask for more, and a crowd adds up
#define VEHICLE_PUSH_BREAKAWAY 1.5 //how many times harder it is to get a vehicle standing still rolling than to keep it rolling
#define VEHICLE_PUSH_STRENGTH_STEP 0.1 //share of VEHICLE_PUSH_CAPACITY each point of Strength above or below the norm adds or takes away
#define VEHICLE_PUSH_POWER_ARMOR 2.5 //how many times harder somebody in power armor pushes
#define VEHICLE_PUSH_STAMINA 4 //stamina a shove costs everyone pushing when the crowd only just manages, down to a quarter of that when it is easy
#define VEHICLE_PUSH_WINDOW 15 //deciseconds a shove counts toward the crowd pushing together, and a pushed vehicle counts as still rolling
#define VEHICLE_PUSH_DELAY 10 //deciseconds a shoved tile takes when the crowd only just manages, down to 70% of that when they have plenty to spare. A walking pace, slow enough that running into something is only a thud
#define VEHICLE_RPM_RISE 6000 //rpm per second an engine gains when it is asked for more revs
#define VEHICLE_RPM_FALL 3500 //rpm per second an engine loses when it is let off

//Driveline: which wheels the engine drives, and how it shares power across an axle
#define VDRIVE_RWD "rwd"
#define VDRIVE_FWD "fwd"
#define VDRIVE_AWD "awd" //full-time: a centre differential lets the front and rear axles turn at their own speeds
#define VDRIVE_4WD "4wd" //part-time: rear-wheel drive until the driver locks the front axle in, then both turn together
#define VDIFF_OPEN "open"
#define VDIFF_LIMITED "limited"
#define VDIFF_LOCKED "locked"
#define VEHICLE_AWD_GRIP_BONUS 0.3 //share of the remaining rough-ground drag that driving every wheel shrugs off
#define VEHICLE_FWD_GRIP_BONUS 0.1
#define VEHICLE_LIMITED_GRIP_BONUS 0.07
#define VEHICLE_LOCKED_GRIP_BONUS 0.15
#define VEHICLE_AWD_FRONT_SHARE 0.4 //share of the pull a full-time centre differential sends to the front axle
#define VEHICLE_WEIGHT_TRANSFER 0.2 //share of the weight that moves onto the rear axle for each g of pull: the centre of mass sits about a fifth of the wheelbase up
#define VEHICLE_SCRUB_FLOOR 0.3 //share of VEHICLE_STEER_SCRUB a turn costs at a crawl. The rest grows with how hard the turn works the tyres
#define VEHICLE_BIND_SCRUB 0.05 //share of its speed a locked axle sheds for turning through 45 degrees on ground that grips, its inside and outside wheels forced round together
#define VEHICLE_BIND_CENTRE_SCRUB 0.04 //the same for front and rear axles locked together, the front one having further to go round a turn
#define VEHICLE_BIND_PUSH 0.12 //share of the turn a locked axle on ground that grips takes off, the tyres fighting it
#define VEHICLE_BIND_WEAR 3 //tyre wear, in moves' worth, for each point of binding
#define VEHICLE_BIND_NOTICE 15 //degrees a tile has to swing the nose for a locked driveline to make itself felt
#define VEHICLE_BIND_NOTICE_DELAY 80 //deciseconds between complaints from a locked driveline
#define VEHICLE_OVERSTEER_YAW 1.5 //how much further the nose swings for each point of grip the back wheels are short of
#define VEHICLE_POWERSLIDE_SHORTFALL 0.25 //grip the back wheels are short of under power that throws the tail out into a slide
#define VEHICLE_POWERSLIDE_KICK 15 //degrees the tail steps out when the throttle breaks the rear tyres loose, the start of a drift held for as long as the driver stays on the gas
#define VEHICLE_DIFF_LOCK_MPH 10 //fastest the differential lock can be put in: the dogs have to line up. It comes out at any speed
#define VEHICLE_FOUR_WHEEL_MPH 45 //fastest the front axle of a part-time four-wheel drive can be locked in or out

//Modular vehicle combat
#define VEHICLE_EXPOSED_HIT_CHANCE 65 //percent of the shots that line up with an open window or door that find the person behind it

//Tyres: a tyre holds pressure from 1 (full) to 0 (flat). Above VEHICLE_FLAT_PRESSURE it grips as well as ever.
#define VEHICLE_FLAT_PRESSURE 0.5 //pressure below which a tyre counts as flat and starts to lose its grip
#define VEHICLE_FLAT_GRIP 0.3 //share of its grip a tyre with no air in it keeps
#define VEHICLE_FLAT_DRAG 0.6 //extra movedelay when every tyre has no air in it
#define VEHICLE_LEAK_PER_TILE 0.02 //pressure a punctured tyre loses for each tile rolled
#define VEHICLE_PATCHED_PRESSURE 0.7 //pressure a patched tyre is brought back up to
#define VEHICLE_PATCH_TILES 150 //tiles a tyre taped up on the vehicle rolls before the tape lets go and it leaks again
#define VEHICLE_SOFT_PRESSURE 0.8 //pressure below which the driver feels a leaking tyre go soft
#define VEHICLE_TIRE_SHOT_CHANCE 20 //percent of the bullets that hit a vehicle's side that are aimed at a tyre
#define VEHICLE_PUNCTURE_CHANCE 40 //percent chance a tyre hit that doesn't wreck it lets the air out slowly
#define VEHICLE_CRASH_WHEEL_WEAR 1.2 //wear the wheel on the side that took a heavy crash picks up per mph over the crash speed: knocked out of true, it pulls to one side, but the tyre holds its air
#define VEHICLE_BLUNT_WHEEL_WEAR 0.6 //wear a wheel picks up per point of damage from a blow that can't pierce a tyre
#define VEHICLE_BLOWOUT_FRACTION 0.4 //a hit of this share of a tyre's integrity bursts it at once
#define VEHICLE_BLOWOUT_SPIN_MPH 55 //speed from which a burst tyre spins the vehicle out
#define VEHICLE_RIM_WEAR 0.5 //wear per tile a wheel picks up riding on its rim, times how flat it is
#define VEHICLE_RIM_NOISE_COOLDOWN 6 //deciseconds between the sparks and screech of a rim on the road

//Steering: a wheel that grips less than its partner on the other side drags the vehicle toward it
#define VEHICLE_PULL_DEGREES 36 //degrees of wheel turn a dead wheel at the front on one side pulls with, at speed
#define VEHICLE_PULL_MPH 20 //speed at which that pull is felt in full
#define VEHICLE_STEER_FRONT_WEIGHT 1.5 //how much more a front wheel counts for in pulling the vehicle off line
#define VEHICLE_SHOT_JOLT 12 //degrees the wheel jerks when the driver is hit
#define VEHICLE_SHARD_DAMAGE 6 //brute damage to whoever sits behind a window that shatters

//Fuel, fire and heat
#define VEHICLE_LEAK_CHANCE 30 //percent chance a hit on a fuel tank that still holds fuel splits it
#define VEHICLE_FUEL_LEAK_RATE 1.5 //fuel per second a split tank loses
#define VEHICLE_IGNITE_CHANCE 8 //percent chance a hit on a leaking tank sets it alight. Burns and lasers triple it
#define VEHICLE_FIRE_DURATION 25 //seconds a fire on a vehicle burns for
#define VEHICLE_FIRE_DAMAGE 3 //damage per second a burning vehicle takes, spread over its parts
#define VEHICLE_FIRE_STACKS 3 //fire stacks a blaze keeps on everybody inside
#define VEHICLE_WRECK_FIRE_TIME 40 //seconds the wreck of a vehicle that was burning or leaking fuel goes on burning
#define VEHICLE_CRASH_IGNITE_CHANCE 30 //percent chance a heavy crash sets a vehicle with a split tank alight
#define VEHICLE_TANK_EXPLODE_CHANCE 25 //percent chance a leaking tank that gives out blows up. One in a fire always does
#define VEHICLE_TANK_BLAST_FACTOR 0.4 //hull damage per unit of fuel when a tank blows up on a vehicle that doesn't explode on its own
#define VEHICLE_HEAT_WARN 0.75 //engine heat from which the gauge is in the red and the engine loses power
#define VEHICLE_HEAT_RESTART 0.6 //heat an engine that has boiled over has to cool to before it will start again
#define VEHICLE_HEAT_RATE 0.08 //heat per second an engine gains toward its working temperature
#define VEHICLE_COOL_RATE 0.04 //heat per second an engine loses toward its working temperature
#define VEHICLE_HEAT_POWER_LOSS 0.25 //share of its power an engine in the red loses
#define VEHICLE_LIMP_FRACTION 0.35 //an engine below this share of its integrity is limping

//Brakes and suspension
#define VEHICLE_BRAKE_HEAT_PER_TILE 0.12 //brake heat per tile braked at 100 mph
#define VEHICLE_BRAKE_COOL_PER_TILE 0.015 //heat the brakes lose for each tile rolled without braking
#define VEHICLE_BRAKE_FADE_START 0.5 //brake heat from which the brakes begin to fade
#define VEHICLE_BRAKE_FADE 0.6 //share of their bite fully cooked brakes lose
#define VEHICLE_SUSPENSION_WEAR_PER_TILE 0.0006 //suspension wear per tile on rough ground at 40 mph, per point of slowdown
#define VEHICLE_SUSPENSION_CRASH_WEAR 0.005 //suspension wear per mph over the crash speed
#define VEHICLE_SUSPENSION_GRIP_LOSS 0.3 //share of its cornering grip a ruined suspension loses
#define VEHICLE_SUSPENSION_NOTICE 0.25 //suspension wear from which it is mentioned

//Armor: plating that has taken a beating turns less of the next blows
#define VEHICLE_ARMOR_SOAK 0.35 //share of the damage hitting plating the hull is spared, when the plating is undented
#define VEHICLE_PLATE_DEFLECTION 3 //damage each undented plate turns aside from every blow of claws, fists and clubs, on top of what the hull's own armor does
#define VEHICLE_PLATE_BULLET_DEFLECTION 5 //damage each undented plate turns aside from every bullet, before armor penetration
#define VEHICLE_HEAVY_PLATE_DEFLECTION 5 //the same for a blow of claws, fists and clubs, on heavy plating
#define VEHICLE_HEAVY_PLATE_BULLET_DEFLECTION 9 //and for a bullet
#define VEHICLE_HEAVY_PLATE_SOAK 0.5 //share of the damage hitting heavy plating the hull is spared
#define VEHICLE_MELEE_FACTOR 0.6 //share of a swung or clawed blow that gets through steel bodywork, after armor
#define VEHICLE_MIN_HIT_SHARE 0.2 //share of a blow that always gets through however much it is deflected, so nothing is immune
#define VEHICLE_MIN_BULLET_SHARE 0.25 //the same for a bullet
#define VEHICLE_PLATE_ENERGY_DEFLECTION 3 //damage each undented plate turns aside from every laser or energy bolt
#define VEHICLE_HEAVY_PLATE_ENERGY_DEFLECTION 5 //the same on heavy plating
#define VEHICLE_HEAVY_PLATE_BLAST_RESIST 0.15 //share of an explosion that heavy plating, over every cell of the vehicle, turns aside
#define VEHICLE_MAX_BLAST_RESIST 0.6 //most of an explosion that plating can ever turn aside
#define VEHICLE_SCRAP_PLATE_SOAK 0.2 //share of the damage hitting scrap plating the hull is spared
#define VEHICLE_SCRAP_PLATE_DEFLECTION 2 //damage scrap plating turns aside from a blow
#define VEHICLE_SCRAP_PLATE_BULLET_DEFLECTION 3 //and from a bullet
#define VEHICLE_SCRAP_PLATE_ENERGY_DEFLECTION 2 //and from a laser or energy bolt
#define VEHICLE_ABLATIVE_PLATE_DEFLECTION 2 //damage ablative plating turns aside from a blow
#define VEHICLE_ABLATIVE_PLATE_BULLET_DEFLECTION 4 //and from a bullet
#define VEHICLE_ABLATIVE_PLATE_ENERGY_DEFLECTION 12 //and from a laser or energy bolt
#define VEHICLE_ABLATIVE_DENT_RATE 2 //how many times faster ablative plating cracks than steel
#define VEHICLE_BLAST_PLATE_SOAK 0.45 //share of the damage hitting blast plating the hull is spared
#define VEHICLE_BLAST_PLATE_DEFLECTION 4 //damage blast plating turns aside from a blow
#define VEHICLE_BLAST_PLATE_BULLET_DEFLECTION 6 //and from a bullet
#define VEHICLE_BLAST_PLATE_ENERGY_DEFLECTION 4 //and from a laser or energy bolt
#define VEHICLE_BLAST_PLATE_BLAST_RESIST 0.4 //share of an explosion that blast plating, over every cell of the vehicle, turns aside
#define VEHICLE_SPIKED_PLATE_SOAK 0.3 //share of the damage hitting spiked plating the hull is spared
#define VEHICLE_SPIKED_PLATE_DAMAGE 12 //damage spiked plating deals back to whatever claws at the side it is on
#define VEHICLE_SPIKE_RAM_PER_POINT 0.02 //extra ramming damage, as a share, for each point of spike damage on the front
#define VEHICLE_HEAT_PLATE_SOAK 0.3 //share of the damage hitting heat-shielded plating the hull is spared
#define VEHICLE_HEAT_PLATE_HEAT_RESIST 0.5 //share of fire damage that heat-shielded plating, over every cell of the vehicle, turns aside
#define VEHICLE_MAX_HEAT_RESIST 0.7 //most of a fire that plating can ever turn aside
#define VEHICLE_PLATE_COVER 0.6 //share of the shots that would reach somebody inside that a fully plated side stops
#define VEHICLE_SHEET_REPAIR 50 //integrity a sheet of steel puts back into plating. Plasteel puts back twice as much
#define VEHICLE_PLATE_SCRAP_SHEETS 2 //sheets of steel left behind by a plate that is torn off
#define VEHICLE_RUNFLAT_BLOWOUT 2.5 //how many times harder a hit has to be to burst a run-flat tyre
#define VEHICLE_RUNFLAT_LEAK 0.25 //share of the usual air a punctured run-flat tyre loses
#define VEHICLE_RUNFLAT_GRIP 0.7 //share of its grip a run-flat tyre with no air in it keeps
#define VEHICLE_RUNFLAT_DRAG 0.4 //share of the drag of a flat tyre that a flat run-flat one has
#define VEHICLE_CAGE_CRASH_FACTOR 0.55 //share of a crash's injury a roll cage lets through to the people inside
#define VEHICLE_ARMOR_DENT_RATE 2 //dents gained for each point of plating integrity a hit takes, per point of plating integrity
#define VEHICLE_ARMOR_NOTICE 0.2 //dents from which plating is described as dented
#define VEHICLE_GUARD_INTEGRITY 90 //how much a guard over a tyre, engine or fuel tank takes before it gives way

//Oil slicks, mines and the rack that drops them
#define VEHICLE_OIL_MIN_MPH 8 //slower than this a vehicle crosses an oil slick without trouble
#define VEHICLE_OIL_SPIN_MPH 30 //from this speed an oil slick spins the vehicle out
#define VEHICLE_OIL_JOLT 18 //degrees the wheel is thrown by an oil slick below that speed
#define VEHICLE_OIL_LIFETIME 3000 //deciseconds before a slick of oil dries up
#define VEHICLE_MINE_DAMAGE 70 //damage a mine does to the vehicle's hull, on top of its tyres
#define VEHICLE_MINE_WHEELS 2 //tyres a mine bursts
#define VEHICLE_MINE_MOB_DAMAGE 45 //damage a mine does to somebody on foot
#define VEHICLE_RACK_CAPACITY 6 //road hazards a hazard rack holds

//Nitrous boost
#define VEHICLE_NITRO_SPEED 1.4 //how much higher the top speed is while the nitrous is flowing
#define VEHICLE_NITRO_DURATION 50 //deciseconds a charge of nitrous lasts
#define VEHICLE_NITRO_COOLDOWN 200 //deciseconds before the lines are ready for the next charge
#define VEHICLE_NITRO_HEAT 0.3 //heat a charge of nitrous adds to every engine at once
#define VEHICLE_NITRO_FUEL_BURN 10 //seconds of idling an engine burns in fuel when a charge goes in
#define VEHICLE_NITRO_WEAR 2 //wear a charge puts on every engine
#define VEHICLE_NITRO_CAPACITY 3 //charges a nitrous tank holds

//Tail gun and harpoon
#define VEHICLE_TAIL_GUN_RANGE 8 //tiles behind the vehicle a tail gun shoots toward
#define VEHICLE_DRIVER_BURST_TIME 15 //deciseconds the driver's Fire Weapons button holds the trigger of automatic weapons down
#define VEHICLE_DRY_FIRE_DELAY 5 //deciseconds a gun that clicked empty or jammed waits before it tries again, so a held trigger does not spam
#define VEHICLE_SPIN_HOLD 8 //deciseconds a rotary gun keeps spinning after its last shot
#define VEHICLE_HARPOON_RANGE 6 //tiles a harpoon reaches
#define VEHICLE_HARPOON_ARC 100 //degrees across the nose a harpoon can find a target in
#define VEHICLE_HARPOON_SNAP_EXTRA 3 //tiles past its range the chain stretches before it snaps
#define VEHICLE_HARPOON_HOLD 80 //deciseconds the harpoon stays hooked
#define VEHICLE_HARPOON_COOLDOWN 200 //deciseconds before a harpoon can be fired again
#define VEHICLE_HARPOON_DRAG 1.5 //how much slower a hooked vehicle's delay gets
#define VEHICLE_HARPOON_PULL_DRAG 1.15 //how much slower the vehicle holding the chain gets
#define VEHICLE_HARPOON_DAMAGE 15 //damage the harpoon does where it lands

//Weapon heat, jams and special rounds
#define VEHICLE_GUN_JAM_HEAT 1 //heat at which a gun jams after the shot that reached it
#define SPECIAL_AMMO_AP "ap"
#define SPECIAL_AMMO_INCENDIARY "incendiary"
#define VEHICLE_GUN_UNJAM_HEAT 0.4 //heat a jammed gun has to cool to before it frees itself
#define VEHICLE_GUN_CLEARED_HEAT 0.7 //most heat a gun is left with after somebody clears the jam by hand
#define VEHICLE_GUN_WARN_HEAT 0.75 //heat at which whoever fires the gun is warned it is close to jamming
#define VEHICLE_GUN_CLEAR_TIME 50 //deciseconds a gunner takes to clear the jams by reaching out of an open seat
#define VEHICLE_GUN_SPREAD_HEAT 0.3 //heat from which a gun starts to throw its shots wide
#define VEHICLE_GUN_HEAT_SPREAD 20 //extra degrees of spread at full heat
#define VEHICLE_GUN_MOVING_SPREAD 8 //degrees either way a moving vehicle throws its guns' shots at VEHICLE_GUN_SPREAD_MPH and above, on a good road
#define VEHICLE_GUN_SPREAD_MPH 50 //speed at which the guns scatter their full VEHICLE_GUN_MOVING_SPREAD
#define VEHICLE_GUN_ROUGH_SPREAD 0.5 //how much more a moving gun scatters for each point of the ground's slowdown
#define VEHICLE_GUN_SLIDE_SPREAD 10 //extra degrees either way while the vehicle slides sideways in a drift or a spin
#define VEHICLE_TURRET_STEADYING 0.5 //share of the vehicle's motion a powered turret's gyros take out of its aim
#define VEHICLE_SPECIAL_AMMO_SHARE 0.5 //share of a gun's magazine special rounds can fill
#define VEHICLE_SPECIAL_AMMO_BELT 30 //rounds in a belt of special ammunition
#define VEHICLE_AP_PENETRATION 0.6 //armour penetration armor-piercing rounds add
#define VEHICLE_AP_DAMAGE 0.9 //what armor-piercing rounds do compared with the standard round
#define VEHICLE_INCENDIARY_CHANCE 35 //chance an incendiary round sets a vehicle alight when its tank is sound

//Flamethrower
#define VEHICLE_FLAME_RANGE 5 //tiles a flamethrower reaches
#define VEHICLE_FLAME_FUEL 0.6 //units of fuel each pulse of the jet takes
#define VEHICLE_FLAME_STACKS 5 //fire stacks whoever the jet catches is topped up to each pulse, on top of what the flames on the ground add
#define VEHICLE_FLAME_BURN 3 //burn damage each pulse does to whoever it catches, through their fire armor
#define VEHICLE_FLAME_DAMAGE 6 //burn damage each pulse does to a vehicle it catches
#define VEHICLE_FLAME_IGNITE_CHANCE 10 //chance each pulse sets a vehicle with a sound tank alight
#define VEHICLE_FLAME_TEMPERATURE 900 //how hot the burning fuel left on the ground is
#define VEHICLE_FLAME_VOLUME 80
#define VEHICLE_COOK_TIME 3 //seconds each pulse of flame keeps a vehicle's cabin baking
#define VEHICLE_COOK_MAX 20 //most seconds of baking a cabin can have stored up
#define VEHICLE_COOK_DAMAGE 4 //burn damage per second to each rider of a baking cabin, before the plating takes its share

//Ordnance, recoil, ammo racks and pulses
#define VEHICLE_ROCKET_CALIBER "vehicle rocket" //what a rocket pod and an ammo rack call a rocket
#define VEHICLE_ROCKET_DAMAGE 70 //damage of a rocket that hits something, taken as a blast
#define VEHICLE_ROCKET_CAPACITY 4 //rockets a pod holds
#define VEHICLE_ROCKET_ARM_RANGE 3 //tiles a rocket flies before its warhead arms; one that hits anything closer is a dud
#define VEHICLE_ROCKET_DUD_DAMAGE 0.3 //share of its damage a dud rocket does, as a heavy blunt hit
#define VEHICLE_GRENADE_CAPACITY 6 //grenades a launcher holds
#define VEHICLE_GRENADE_RANGE 7 //tiles a launched grenade flies
#define VEHICLE_GRENADE_FUSE 15 //deciseconds a launched grenade burns before it goes off
#define VEHICLE_RECOIL_SLOW 0.06 //share of its speed a forward gun costs per point of recoil, on a vehicle of VEHICLE_RECOIL_MASS
#define VEHICLE_RECOIL_MASS 1000 //mass at which a point of recoil costs the full VEHICLE_RECOIL_SLOW; heavier vehicles shrug it off
#define VEHICLE_RECOIL_MAX_SLOW 0.5 //most of its speed one shot can cost
#define VEHICLE_RECOIL_JOLT 2 //degrees the wheel is jerked per point of recoil above 1
#define VEHICLE_AMMO_RACK_CAPACITY 120 //casings an ammo rack holds
#define VEHICLE_RACK_RELOAD_TIME 15 //deciseconds a gun waits while the rack feeds it
#define VEHICLE_RACK_BLAST 1.5 //blast damage per stored casing when a loaded rack is wrecked
#define VEHICLE_RACK_FIRE_CHANCE 60 //chance a wrecked loaded rack sets the vehicle alight
#define VEHICLE_EMP_TIME 300 //deciseconds the electrics stay dead after a full-strength pulse
#define VEHICLE_EMP_DRAIN 1 //share of the battery a full-strength pulse drains

//Side blades
#define VEHICLE_BLADE_MPH 8 //closing speed from which a blade scrapes a tyre
#define VEHICLE_BLADE_BURST_MPH 30 //closing speed from which the blades burst a tyre rather than letting it leak
#define VEHICLE_BLADE_WHEELS 2 //most tyres the blades of one vehicle can get at in one collision
#define VEHICLE_BLADE_DAMAGE 20 //damage the blades do to the bodywork they rake
#define VEHICLE_BLADE_WEAR 6 //damage a blade takes from raking a vehicle
#define VEHICLE_BLADE_RUNOVER 1.4 //how much more the blades do to somebody the vehicle hits

//Occupant weight
#define VEHICLE_OCCUPANT_MASS 12 //mass of an average person's body, scaled by their size
#define VEHICLE_GEAR_MASS 1 //mass of what somebody wears, per weight class of each piece
#define VEHICLE_POWER_ARMOR_MASS 60 //mass a suit of power armor adds on top of its weight class
#define VEHICLE_CRASH_ARMOR_SOFTEN 0.5 //most of a crash that worn armor can soak, at full melee protection

//Load
#define VEHICLE_LOAD_STRAIN_START 0.6 //share of the wheels' rating from which a load starts to wear the vehicle faster
#define VEHICLE_LOAD_STRAIN 1.5 //extra wear and brake heat for each whole wheel rating of load over that
#define VEHICLE_LOAD_STRAIN_MAX 3 //most the load multiplies wear and brake heat

//Mounted turrets
#define VEHICLE_TURRET_RANGE 7
#define VEHICLE_TURRET_SHOT_DRAW 0.25 //battery charge each turret shot takes
#define VEHICLE_TURRET_BURST_TIME 6 //deciseconds a turret keeps firing once it opens up on a target
#define VEHICLE_TURRET_MODE_CREATURES "creatures" //a turret that only shoots hostile creatures
#define VEHICLE_TURRET_MODE_DEFEND "defend" //a turret that also shoots back at anybody who has just attacked the vehicle
#define VEHICLE_TURRET_GRUDGE_TIME 300 //deciseconds a turret set to defend keeps somebody who attacked the vehicle marked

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
#define COMSIG_VEHICLE_TANK_EXPLODED "vehicle_tank_exploded" //from /obj/vehicle/sealed/modular/tank_explodes(): (datum/vehicle_part/fuel_tank/tank, fuel)
#define COMSIG_VEHICLE_HARDPOINT_FIRED "vehicle_hardpoint_fired" //from /datum/vehicle_part/hardpoint/fire(): (datum/vehicle_part/hardpoint/weapon, atom/target)

//Modular vehicle controls
#define VEHICLE_CONTROLS_ICON 'icons/mob/actions/actions_vehicle_controls.dmi'
/// How often, in deciseconds, the buttons of a vehicle with somebody in it are checked for a light or reading that changed
#define VEHICLE_CONTROLS_REFRESH 3
/// Colours of a button's reading: as normal, getting near a limit, and at it
#define VEHICLE_READOUT_NORMAL "#ffffff"
#define VEHICLE_READOUT_WARN "#ffc440"
#define VEHICLE_READOUT_BAD "#ff5c5c"
/// View range a pilot zooms out to, and what a gunner's sight gives on a vehicle with no long-range optics
#define VEHICLE_ZOOM_VIEW 16
#define VEHICLE_SIGHT_VIEW 11
