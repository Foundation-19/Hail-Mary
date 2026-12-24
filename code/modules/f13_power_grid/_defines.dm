// ============================================================
// FUSION CORE POWER GRID — DEFINES
// ============================================================

// ── Generator / Fabricator lock modes

/// No lock — anyone can interact with this machine.
#define GENERATOR_LOCK_NONE     0
/// Personal lock — only the registered owner_ckey can interact.
#define GENERATOR_LOCK_PERSONAL 1
/// Faction lock — only members of the registered owner_faction can interact.
#define GENERATOR_LOCK_FACTION  2

// ── Fuel constants

/// Fuel ticks added per fusion core (SSobj wait=20 = ~2s/tick; 900 ticks ≈ 30 min per core —
/// two slots = ~1 hour full tank).
#define FUSION_CORE_FUEL        900
/// Fuel ticks added per 1 reagent-volume unit of diesel poured into a liquid-fuel generator.
/// At 1:1 a full standard jerrycan (500 vol) = 500 ticks ≈ 16.7 min.
#define DIESEL_TICKS_PER_VOLUME  1
/// Litres drained per pump cycle when manually siphoning a liquid-fuel generator's tank —
/// a gradual hand-pump action rather than instantly dumping the whole reservoir.
#define GENERATOR_SYPHON_RATE        100
/// Deciseconds between siphon pump cycles (1 second per pump stroke).
#define GENERATOR_SYPHON_CYCLE_TIME  10
// ── Wear & tear
// Wear is a 0..FGEN_WEAR_MAX percentage that builds every tick the engine turns over, at a rate
// set by how hard it's working (see /obj/machinery/f13/faction_generator/proc/get_wear_stress()),
// plus a lump for every start and overload trip, and faster still when the oil, coolant or coil
// calibration has been neglected. Only an overhaul work order clears it; a seized unit needs a
// rebuild. See generator_maintenance.dm for the work orders.

/// Wear percentage at which the unit is fully worn out and seizes.
#define FGEN_WEAR_MAX                   100
/// SSobj ticks of running at a wear stress of 1.0 (roughly half load on a diesel) to go from 0 to
/// FGEN_WEAR_MAX. 14400 ticks x 2 s = 8 h, so service falls due after ~2.4 h at that load.
#define FGEN_WEAR_RATED_LIFE            14400
/// Wear at which an overhaul (combustion) or coil rewind (cell units) falls due.
#define FGEN_WEAR_SERVICE_DUE           30
/// Wear below which an overhaul isn't offered — there's nothing worth stripping down for yet.
#define FGEN_WEAR_SERVICE_MIN           10
/// Wear at which lost compression / tired coils start derating the unit's output.
#define FGEN_WEAR_DERATE_START          50
/// Fraction of rated output lost at FGEN_WEAR_MAX (linear from FGEN_WEAR_DERATE_START).
#define FGEN_WEAR_DERATE_MAX_LOSS       0.25
/// Wear at which a type-specific hazard (on_maintenance_hazard()) becomes possible.
#define FGEN_WEAR_HAZARD_THRESHOLD      60
/// Percent chance per wear check of a hazard at FGEN_WEAR_MAX, ramping linearly up from 0 at the
/// threshold and scaled by the unit's wear_hazard_multiplier.
#define FGEN_WEAR_HAZARD_CHANCE_MAX     1
/// Wear at which the engine can stall by itself (needs a manual restart).
#define FGEN_WEAR_STALL_THRESHOLD       75
/// Percent chance per wear check of a stall at FGEN_WEAR_MAX, ramping up from 0 at the threshold.
#define FGEN_WEAR_STALL_CHANCE_MAX      3
/// SSobj ticks between hazard/stall rolls. 30 ticks x 2 s = 1 min.
#define FGEN_WEAR_CHECK_INTERVAL        30
/// Wear added by an overload trip — a sudden full load dump shocks the engine and alternator.
#define FGEN_WEAR_PER_TRIP              1
/// Wear multiplier for a combustion engine running without ventilation (it runs hot).
#define FGEN_WEAR_UNVENTED_MULT         1.3
/// Deciseconds after a stop within which a restart is a warm start (half the start wear). 5 min.
#define FGEN_WARM_START_WINDOW          3000
/// Deciseconds after the engine stops before it's cool enough to refuel or work on. 30 s.
#define FGEN_COOLDOWN_TIME              300
/// Deciseconds for an overhaul or coil rewind on a worn (not seized) unit.
#define FGEN_SERVICE_TIME               100
/// Deciseconds to strip down and rebuild a seized or broken unit.
#define FGEN_OVERHAUL_TIME              150

// ── Running condition: the consumables that work orders keep topped up (generator_maintenance.dm)
// Per-tick rates assume a reference factor of (0.5 + load), so half load = 1.0. 1800 ticks = 1 h.

/// Oil life lost per tick at half load. Change falls due (FGEN_OIL_CHANGE_DUE) after ~2.5 h.
#define FGEN_OIL_AGE_PER_TICK           0.00013
/// Share of the sump a sound engine burns per tick, scaled up as it wears.
#define FGEN_OIL_BURN_PER_TICK          0.00004
/// Share of the sump a cracked casing leaks per tick, scaled by its damage.
#define FGEN_OIL_LEAK_PER_TICK          0.001
/// Oil life below which an oil change is due.
#define FGEN_OIL_CHANGE_DUE             0.4
/// Oil level below which the engine is short of oil and wears much faster.
#define FGEN_OIL_LOW                    0.5
/// Oil level at which an engine with a low-oil switch cuts out and refuses to start.
#define FGEN_OIL_CUTOUT                 0.2
/// Oil level at which a running engine is running dry.
#define FGEN_OIL_DRY                    0.05
/// Ticks an engine can run dry before it seizes. 5 x 2 s = 10 s.
#define FGEN_DRY_SEIZE_TICKS            5
/// Extra wear (as a multiplier) from oil with no life left in it.
#define FGEN_OLD_OIL_WEAR               2
/// Extra wear (as a multiplier) from an engine with its oil all but gone.
#define FGEN_DRY_OIL_WEAR               8
/// Coolant lost per tick at half load, vented, on plain water. Low after ~4 h.
#define FGEN_COOLANT_LOSS_PER_TICK      0.00009
/// Coolant a cracked casing leaks per tick, scaled by its damage.
#define FGEN_COOLANT_LEAK_PER_TICK      0.0015
/// Coolant level the panel calls low; below it the engine runs warm and wears faster.
#define FGEN_COOLANT_LOW                0.5
/// Coolant level at which the engine overheats.
#define FGEN_COOLANT_OVERHEAT           0.15
/// Extra wear (as a multiplier) from an engine running with its radiator empty.
#define FGEN_LOW_COOLANT_WEAR           3
/// Coolant loss multiplier for a combustion engine with nowhere for its heat to go.
#define FGEN_COOLANT_UNVENTED_MULT      1.5
/// Air/fuel filter life lost per tick at half load. Due (FGEN_FILTER_DUE) after ~4 h.
#define FGEN_FILTER_CLOG_PER_TICK       0.0001
/// Filter life below which new filters are due and the clogged ones start choking output.
#define FGEN_FILTER_DUE                 0.3
/// Output lost with fully clogged filters.
#define FGEN_FILTER_OUTPUT_LOSS         0.15
/// Extra fuel burned with fully clogged filters (scaled linearly from fresh).
#define FGEN_FILTER_FUEL_PENALTY        0.15
/// Core contact condition lost per tick at half load. Due (FGEN_CONTACTS_DUE) after ~3 h.
#define FGEN_CONTACT_WEAR_PER_TICK      0.00011
/// Contact condition below which cleaning is due and arcing starts costing output.
#define FGEN_CONTACTS_DUE               0.4
/// Output lost with completely fouled contacts.
#define FGEN_CONTACTS_OUTPUT_LOSS       0.2
/// Contact condition below which the field can drop out on its own.
#define FGEN_CONTACTS_DROPOUT           0.2
/// Percent chance per wear check of a dropout with fully fouled contacts.
#define FGEN_CONTACTS_DROPOUT_CHANCE    5
/// Field-coil calibration lost per tick at half load. Due (FGEN_COILS_DUE) after ~3.3 h.
#define FGEN_COIL_DRIFT_PER_TICK        0.0001
/// Calibration below which a recalibration is due.
#define FGEN_COILS_DUE                  0.4
/// Extra fuel burned with completely drifted coils (scaled linearly from calibrated).
#define FGEN_COIL_FUEL_PENALTY          0.3
/// Extra wear (as a multiplier) from completely drifted coils.
#define FGEN_COIL_DRIFT_WEAR            1
/// Share of max integrity one weld puts back on the casing.
#define FGEN_WELD_REPAIR                0.25
/// Integrity share the casing needs before the safety cut-out can be reset.
#define FGEN_CUTOUT_RESET_INTEGRITY     0.5
/// Default starting fuel for a generator (1800 ticks ≈ 60 min — capped to each type's own
/// max_fuel, so this only matters for types whose tank is at least that big).
#define FGEN_DEFAULT_FUEL       1800
/// Fuel level at which a low-power warning is broadcast to the faction (~3 min remaining).
#define FGEN_LOW_FUEL_WARN      90
/// SSobj ticks between automatic re-validation of wired links (cable path re-checked against
/// the live map). 5 ticks × 2 s = 10 s, so a cable severed by an explosion (or anything else)
/// stops being powered shortly after, without needing a manual rescan.
#define FGEN_LINK_PRUNE_INTERVAL 5
/// Safety-net: force a prune after this many ticks even if nothing known to break a link happened
/// (e.g. a wall built across a diagonal). 60 ticks x 2 s = 2 min.
#define FGEN_LINK_PRUNE_FORCE_INTERVAL 60
/// SSobj ticks between recalc_draw() relay-tree walks. This recursively sums every downstream
/// relay/client's watt draw, so with many generators/relays live it's one of the costliest
/// things SSobj does every tick -- throttled instead of running every 2 s. 5 ticks x 2 s = 10 s
/// of staleness on current_draw/overload detection, same tradeoff as FGEN_LINK_PRUNE_INTERVAL.
#define FGEN_DRAW_RECALC_INTERVAL 5
/// SSobj ticks between automatic retry attempts for a generator tripped from overload (not
/// out of fuel, not manually shut down). Retries are fully silent on failure — only a success
/// is announced — so this can stay short: 10 ticks × 2 s = 20 s.
#define FGEN_OVERLOAD_RETRY_INTERVAL 10
/// Ceiling for the overload-retry backoff (the interval doubles after each failed attempt):
/// 30 ticks x 2 s = 60 s.
#define FGEN_OVERLOAD_RETRY_MAX 30
/// Deciseconds a pending ID-card lock registration stays open before it expires (60 s).
#define F13_LOCK_REG_TIMEOUT 600
/// Minimum fraction of rated fuel burn a running generator always pays per powered area it
/// owns, even at 0 tracked watts of draw — accounts for the vanilla area equipment (lights/
/// doors/APCs) that stamp_zone() powers directly and isn't metered through current_draw.
/// A generator that owns no powered areas AND has no custom wiring pays 0 — there's nothing
/// unmetered left for it to be secretly running.
#define FGEN_MIN_LOAD_FRACTION_PER_AREA  0.03
/// Hard ceiling on the per-area baseline above, so a generator with a huge base attached
/// never gets floored above half its rated capacity just from unmetered area equipment.
#define FGEN_MIN_LOAD_FRACTION_CAP       0.6

// ── Fabricator crafting constants

/// SSobj ticks required to craft one fusion core (60 ticks × 2s = ~2 minutes per core).
#define FAB_CRAFT_TICKS         60

/// Materials required per core (full cost, no depleted shell in the buffer).
#define FAB_REQ_URANIUM         2
#define FAB_REQ_METALPARTS      5
#define FAB_REQ_ELECTRONICPARTS       3

/// Material cost when a depleted fusion core shell is in the buffer (50% reduction).
#define FAB_REQ_URANIUM_RECYCLE   1
#define FAB_REQ_METALPARTS_RECYCLE 3
#define FAB_REQ_ELECTRONICPARTS_RECYCLE  2

// ── Fabricator states
#define FAB_STATE_IDLE      0   // Not crafting; waiting for materials / start command.
#define FAB_STATE_CRAFTING  1   // Actively crafting; SSobj processing is running.

// ── Wattage budget — Factorio-style power accounting
//    Everything that draws from a generator reduces its available_watts pool.
//    If total_draw > available_watts the generator trips the circuit breaker
//    and calls set_power_state(FALSE) until the overload is cleared.

/// Watts produced per fusion core slot.
/// Bumped from 1000 -> 1500 so a single loaded core comfortably covers a
/// larger multi-zone junction box (7+ zones) without tripping load-shedding.
#define FGEN_WATTS_PER_CORE     1500

/// Continuous watt draw of each directly-wired relay (transmission overhead).
#define RELAY_WATT_DRAW         50

/// Watt draw of a core fabricator while actively crafting.
#define FAB_WATT_DRAW_ACTIVE    300
/// Watt draw of a core fabricator while idle but wired and powered.
#define FAB_WATT_DRAW_IDLE      50

/// Watt draw of each turret managed by a relay or generator.
#define TURRET_WATT_DRAW        100

/// Default watt draw for a generic /obj/machinery/f13/grid_client.
/// Override grid_watt_draw on the subtype for anything non-standard.
#define GRID_CLIENT_WATT_DEFAULT 100

/// Fixed overhead watt draw for a junction box, independent of size (panel/transformer
/// standby losses) — charged once per box, not per zone. Total draw = JUNCTION_BOX_WATT_DRAW_BASE
/// + (JUNCTION_BOX_WATT_PER_TILE * total tiles across all claimed zones). Larger panels
/// carry more overhead but a lower per-tile rate, so one large box undercuts a chain of
/// small boxes once a building is big enough (e.g. a BOS-sized multi-room compound) --
/// without this, small boxes are strictly cheaper than large ones at every scale.
#define JUNCTION_BOX_WATT_DRAW_BASE 60

/// Watt draw PER TILE across every zone a standard /obj/machinery/f13/junction_box claims —
/// the entire cost of powering a building scales with its actual floor area, not a flat
/// per-room charge. Kept small: a 2500-tile bunker should cost a few hundred watts, not
/// eat an entire generator's rated output by itself. Use /junction_box/small (0.3 W/tile,
/// 25 W base) for shacks, /junction_box/large (0.1 W/tile, 150 W base) for compounds.
#define JUNCTION_BOX_WATT_PER_TILE 0.18

// ── Logic gate types
#define GATE_OR   1
#define GATE_AND  2
#define GATE_NOT  3
#define GATE_NAND 4
#define GATE_NOR  5
#define GATE_XOR  6
#define GATE_XNOR 7

// ── Relay repair constants
/// HP restored per wrench hit on a damaged relay.
#define RELAY_REPAIR_AMOUNT     50
/// Tool required to repair a relay — TOOL_WRENCH matches the existing wrench-to-anchor verb.
/// Relay must be offline (relay_powered == FALSE) to be repaired from destroyed state.

// ── Power-channel shorthand (mirrors SS13 EQUIP/LIGHT/ENVIRON)
// Calls the proc below rather than inlining to avoid the async sub_area timing bug.
#define F13_STAMP_AREA_POWER(area_ref, state) f13_stamp_area_power((area_ref), (state))

// ============================================================
// POWER-GRID TRACE LOG
// Rolling log of the last 50 power-grid events.  After an MC
// stall/restart, use the "F13 Power Trace Dump" admin verb to
// read out what was running when the server locked up.
// ============================================================

GLOBAL_LIST_EMPTY(f13_trace_log)

/// Live registries of every grid machine, so hot paths never have to scan `world`.
GLOBAL_LIST_EMPTY(f13_generators)
GLOBAL_LIST_EMPTY(f13_relays)
GLOBAL_LIST_EMPTY(f13_jboxes)

/// Bumped whenever something that can invalidate a cable link happens (cable removed, grid machine
/// moved). Generators skip their periodic dead-link prune while this is unchanged.
GLOBAL_VAR_INIT(f13_cable_version, 0)

/// Append a timestamped message to the rolling trace log AND to
/// power.log so it also shows up in the log files on disk.
/proc/f13_log_op(msg)
	var/entry = "[world.time]ds: [msg]"
	GLOB.f13_trace_log += entry
	// Keep the list capped at 50 entries (trim from the front).
	if(GLOB.f13_trace_log.len > 50)
		GLOB.f13_trace_log.Cut(1, GLOB.f13_trace_log.len - 49)
	log_power(msg)

// ── area/f13/power_change() override
// The base area/power_change() iterates machines with no yield points.
// For large zones (hundreds–thousands of machines) that loop blocks the
// MC for 80+ ticks, triggering SSobj watchdog restarts.
// This override inserts CHECK_TICK every 25 machines so BYOND can let
// the MC fire between batches, and logs begin/end for post-mortem diagnosis.
/area/f13/power_change()
	f13_log_op("power_change BEGIN [name] equip=[power_equip]")
	var/mcount = 0
	var/last_type = "none"
	for(var/obj/machinery/M in src)
		last_type = M.type
		M.power_change()
		if(++mcount % 25 == 0)
			CHECK_TICK
	if(sub_areas)
		for(var/i in sub_areas)
			var/area/A = i
			A.power_light   = power_light
			A.power_equip   = power_equip
			A.power_environ = power_environ
			INVOKE_ASYNC(A, PROC_REF(power_change))
	update_icon()
	f13_log_op("power_change END [name] machines=[mcount] last=[last_type]")

// Power-off iteration for f13 areas.  Called via INVOKE_ASYNC so CHECK_TICK is safe here.
// Lights are handled directly to suppress SS13's emergency-red path.
/area/f13/proc/f13_power_off_async()
	f13_log_op("stamp_area OFF [name] (start)")
	var/count = 0
	// One pass over the area (it was walked twice, and the light pass never yielded).
	for(var/obj/machinery/M in src)
		if(istype(M, /obj/machinery/light))
			var/obj/machinery/light/L = M
			if(!QDELETED(L))
				L.on = FALSE
				L.emergency_mode = FALSE
				L.set_light(0)
				L.update_icon()
		else
			M.power_change()
		if(++count % 25 == 0)
			CHECK_TICK
			// Re-powered while we slept; the ON pass owns the area now, don't black it out again.
			if(power_light)
				f13_log_op("stamp_area OFF [name] (aborted, re-powered)")
				return
	if(sub_areas)
		for(var/area/sub in sub_areas)
			f13_stamp_area_power(sub, FALSE)
	update_icon()
	f13_log_op("stamp_area OFF [name] (done, [count] machines)")

/// Stamp power onto an area and kick off async machine iteration.
/// Both on and off paths use INVOKE_ASYNC so this proc never directly sleeps.
/proc/f13_stamp_area_power(area/A, state)
	if(QDELETED(A))
		return
	A.power_equip   = state
	A.power_light   = state
	A.power_environ = state
	if(state)
		f13_log_op("stamp_area ON [A.name] (async queued)")
		INVOKE_ASYNC(A, TYPE_PROC_REF(/area, power_change))
	else
		f13_log_op("stamp_area OFF [A.name] (async queued)")
		INVOKE_ASYNC(A, TYPE_PROC_REF(/area/f13, f13_power_off_async))

// F13 area lights have no backup cells — delete the emergency cell after parent creates it.
/obj/machinery/light/Initialize(mapload)
	. = ..()
	if(istype(get_area(src), /area/f13) && cell)
		qdel(cell)
		cell = null

// ============================================================
// SHARED TERMINAL-STYLE UI HELPERS
// Mirrors terminal.dm's get_terminal_css / get_terminal_header so that all
// f13 power-grid machine UIs use a consistent Fallout terminal aesthetic.
// ============================================================

/obj/machinery/f13/proc/get_terminal_css()
	var/css = "<head><style>"
	css += "body{padding:0;margin:15px;background-color:#062113;color:#4aed92;line-height:170%;font-family:'Courier New',Courier,monospace;}"
	css += "a,a:link,a:visited,a:active{color:#4aed92;text-decoration:none;background:#062113;border:none;padding:1px 4px;margin:0 2px;cursor:default;}"
	css += "a:hover{color:#062113;background:#4aed92;}"
	css += "table{border-spacing:6px 3px;}"
	css += ".good{color:#4aed92;font-weight:bold;}"
	css += ".bad{color:#c0392b;font-weight:bold;animation:blink 1s step-start infinite;}"
	css += ".dim{color:#2a7a52;}"
	css += ".warn{color:#e8a020;font-weight:bold;}"
	css += ".head{color:#4aed92;letter-spacing:2px;font-weight:bold;}"
	css += ".sep{color:#2a7a52;}"
	css += "@keyframes blink{0%,100%{opacity:1}50%{opacity:0.3}}"
	css += "</style></head>"
	return css

/obj/machinery/f13/proc/get_terminal_header(title_line)
	var/h = "<center><b>ROBCO INDUSTRIES UNIFIED OPERATING SYSTEM v.85</b><br>"
	h += "<b>COPYRIGHT 2075-2077 ROBCO INDUSTRIES</b><br>"
	h += "= [title_line] =</center><br>"
	return h

// F13 machines manage their own power — never let APC power_change() set NOPOWER on them.
/obj/machinery/f13/power_change()
	return

/obj/machinery/f13/Moved(atom/old_loc, movement_dir, forced = FALSE, list/old_locs)
	. = ..()
	f13_cable_topology_changed()

/// Splits a comma-separated mapper tag string into an assoc list of tag -> TRUE (blanks dropped),
/// so a single pass over world can match every tag at once.
/proc/f13_split_tags(tag_text)
	var/list/tags = list()
	if(!tag_text)
		return tags
	for(var/raw_tag in splittext(tag_text, ","))
		var/target_tag = trim(raw_tag)
		if(length(target_tag))
			tags[target_tag] = TRUE
	return tags

