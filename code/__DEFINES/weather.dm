/// Stages a weather goes through, see datum/weather
#define STARTUP_STAGE 1
#define MAIN_STAGE 2
#define WIND_DOWN_STAGE 3
#define END_STAGE 4

/// Z levels that are more or less above ground and can see the sky
/// For telling players about the weather
#define Z_LEVEL_EASTWOOD_UNDERGROUND 3
#define Z_LEVEL_EASTWOOD_COMMON 4
#define Z_LEVEL_EASTWOOD_LVL2 5
#define Z_LEVEL_EASTWOOD_LVL3 6
#define Z_LEVEL_REDWATER 7
#define Z_LEVEL_REDLICK 8
#define Z_LEVEL_GARLAND 9
#define ABOVE_GROUND_Z_LEVELS list(\
	Z_LEVEL_EASTWOOD_COMMON,\
	Z_LEVEL_EASTWOOD_LVL2,\
	Z_LEVEL_EASTWOOD_LVL3,\
	Z_LEVEL_REDWATER,\
	Z_LEVEL_REDLICK,\
	Z_LEVEL_GARLAND)
#define COMMON_Z_LEVELS list(\
	Z_LEVEL_EASTWOOD_UNDERGROUND,\
	Z_LEVEL_EASTWOOD_COMMON,\
	Z_LEVEL_EASTWOOD_LVL2,\
	Z_LEVEL_EASTWOOD_LVL3,\
	Z_LEVEL_REDWATER,\
	Z_LEVEL_REDLICK,\
	Z_LEVEL_GARLAND)
#define CORE_Z_LEVELS list(\
	Z_LEVEL_EASTWOOD_UNDERGROUND,\
	Z_LEVEL_EASTWOOD_COMMON,\
	Z_LEVEL_EASTWOOD_LVL2,\
	Z_LEVEL_EASTWOOD_LVL3)

/* * * * * * * * * * * * *
 * THE Z LEVELS~
 * 3 = EASTWOOD UNDERGROUND
 * 4 = EASTWOOD CENTRAL
 * 5 = EASTWOOD LVL 2
 * 6 = EASTWOOD LVL 3
 * 7 = REDWATER
 * 8 = REDLICK
 * * * * * * * * * * * * */

/// Minimum time between weathers
#define WEATHER_WAIT_MIN 30 MINUTES
/// Maximum time between weathers
#define WEATHER_WAIT_MAX 45 MINUTES

/// Weather arrives as systems, the forecast holds the clouds of the next one. Each is rolled separately so a system can be one cloud or several
/// How many clouds can be out at the same time, any that would form past this dissipate
#define WEATHER_MAX_CONCURRENT 3
/// Clouds of one system arrive within this long of each other, so they can overlap
#define WEATHER_FRONT_SPREAD 12 MINUTES
/// Weights for how many clouds a system has, "clouds" = chance
#define WEATHER_FRONT_SIZES list("1" = 55, "2" = 30, "3" = 12, "4" = 3)
/// Barometers list at most this many incoming clouds
#define WEATHER_BAROMETER_FORECAST_MAX 4
/// Weather is a patch of sky (see code/datums/weather/weather_cell.dm), not a blanket over every outdoor area
/// How far an edge can bulge in or out, as a fraction of the patch's size
#define WEATHER_CELL_LUMP 0.12
/// A patch is at full strength this far in from its edge, as a fraction of its size, and fades to nothing at the edge
#define WEATHER_CELL_FADE 0.35
/// Tiles in from its edge over which a patch painted on the ground thins out to nothing, so seen from outside it has a soft rim. Wider behind a moving patch
#define WEATHER_CELL_FEATHER 6
/// Size of a forming patch as a fraction of its full size
#define WEATHER_CELL_START_SCALE 0.3
/// Size a patch grows to while the weather is still gathering
#define WEATHER_CELL_FORMING_SCALE 0.6
/// Size a patch shrinks to while the weather is winding down
#define WEATHER_CELL_FADING_SCALE 0.45
/// How much of the gap to its target size a patch closes every second
#define WEATHER_CELL_GROW_RATE 0.04
/// Seconds between sweeps for turf effects as a patch drifts over new ground
#define WEATHER_TURF_SWEEP_INTERVAL 10 SECONDS
/// Seconds between refreshing which turfs show the weather happening on them, as the patch drifts
#define WEATHER_TURF_VISUAL_INTERVAL 3 SECONDS
/// Below this many tiles in a patch's bounding box, turf visuals refresh at the normal WEATHER_TURF_VISUAL_INTERVAL rate. Above it, the interval is stretched out proportionally, so a huge, slow-drifting air mass (like a heat wave or cold snap) doesn't re-scan a massive area every few seconds for no visible gain
#define WEATHER_TURF_VISUAL_BASELINE_TILES 12000
/// However large a patch gets, turf visuals never wait longer than this between refreshes, so even the biggest, slowest storm still visibly creeps across the ground
#define WEATHER_TURF_VISUAL_INTERVAL_MAX 18 SECONDS
/// Weather is only painted on the ground and swept for turf effects near players. The map is cut into chunks this many tiles wide
#define WEATHER_CHUNK_SIZE 16
/// Chunks out from every player's chunk that still count as near them. 1 is a 3x3 block, at least a screen's width of margin in every direction
#define WEATHER_ACTIVE_CHUNKS 1
/// However far someone can see, no more chunks than this out from theirs count as near them
#define WEATHER_ACTIVE_CHUNKS_MAX 4
/// Seconds ahead of someone on the move that the ground is made ready, enough to cover the wait until the weather next looks at where everyone is
#define WEATHER_LOOKAHEAD_TIME 2
/// Furthest ahead of someone on the move, in tiles, that the ground is made ready
#define WEATHER_LOOKAHEAD_MAX_TILES 48
/// Tiles a second past which someone's eye is taken to have jumped rather than travelled, like a ghost teleporting, so nothing ahead of it is made ready
#define WEATHER_LOOKAHEAD_JUMP_SPEED 30
/// The ground overlay's opacity is rounded up to one of this many steps, so the whole patch shares a handful of looks instead of each tile having its own. Fine enough that a feathered rim fades out smoothly
#define WEATHER_ALPHA_BUCKETS 12
/// Opacity of the weather overlay at the heart of a patch, kept well under solid so the middle of a storm is still readable
#define WEATHER_SCREEN_MAX_ALPHA 150
/// How far, in steps, the wanted dust wall has to be from the one someone has before it changes, so the edge of a lumpy cloud does not flicker it back and forth
#define WEATHER_VIEW_HYSTERESIS 0.75
/// Tiles out at which the wall of weather that obscures sight goes solid, before its visibility_mult cuts it at the heart of the weather. Past the screen's edge, so thin weather only dims the far corners
#define WEATHER_SIGHT_RANGE 14
/// Icon states of /obj/screen/fullscreen/weather_wall, thinning out from the middle. State N goes solid (N + 1) * WEATHER_WALL_STEP_TILES tiles from the middle of its 15 tile icon
#define WEATHER_WALL_STEPS 14
#define WEATHER_WALL_STEP_TILES 0.5
/// Share of the weather's screen opacity laid evenly over everything, close by too. The wall does the hiding further out, so this is only a light tint
#define WEATHER_NEAR_HAZE 0.35
/// How much of the obscuring colour is left in full dark. Dust or fog lit by nothing should not glow over a black night
#define WEATHER_NIGHT_HAZE_BRIGHTNESS 0.2
/// Opacity of the weather overlay at the very fringe of a patch, so the edge never reads as a hard line
#define WEATHER_SCREEN_MIN_ALPHA 30
/// People out in the open see a patch coming from this many tiles beyond its edge, as a haze that thickens as they close in
#define WEATHER_CELL_HALO 20
/// How much softer the trailing edge of a moving patch is than its leading edge. The front arrives sharply and the rain tails off behind it
#define WEATHER_CELL_TRAIL 0.45
/// How far clumps and gaps inside a patch push its opacity up or down, as a fraction of it
#define WEATHER_CELL_PATCHINESS 0.3
/// Degrees per second the clumps and gaps churn around inside a patch
#define WEATHER_CELL_CHURN 1.5
/// Fraction of the gap to the wind's heading a patch's own heading closes every second
#define WEATHER_CELL_STEER 0.004
/// How far the wind can swing in one shift, in degrees
#define WEATHER_WIND_SWING 35
/// Minutes between wind shifts
#define WEATHER_WIND_SHIFT_MIN 2 MINUTES
#define WEATHER_WIND_SHIFT_MAX 6 MINUTES
/// A gust blows ahead of an approaching patch this many tiles from its edge, strongest at the edge
#define WEATHER_GUST_RANGE 12
/// Share of a weather's temperature shift that its gust carries ahead of it
#define WEATHER_GUST_STRENGTH 0.5
/// Lightning can be seen and thunder heard this many tiles from the strike
#define WEATHER_LIGHTNING_RANGE 70
/// Lightning only lights up the sky for people out in the open this close to it
#define WEATHER_LIGHTNING_FLASH_RANGE 45
/// Deciseconds thunder lags behind its flash for every tile of distance
#define WEATHER_THUNDER_DELAY 0.8
/// How dark the ground under a patch gets at most, as an alpha, before the time of day is taken into account
#define WEATHER_SHADE_MAX_ALPHA 55
/// How often wet ground is checked for drying out
#define WEATHER_WET_CHECK_INTERVAL 10 SECONDS
/// The colour wet ground is tinted
#define WEATHER_WET_COLOUR "#b9bdc9"
/// How often the sky's overall cloud cover is nudged
#define WEATHER_CLOUD_INTERVAL 20 SECONDS
/// Fraction of the gap to its goal the cloud cover closes every WEATHER_CLOUD_INTERVAL
#define WEATHER_CLOUD_RATE 0.08
/// How far ahead of a forecast cloud the sky starts to fill in
#define WEATHER_CLOUD_BUILDUP 20 MINUTES
/// Most of the sun that full cloud cover blocks, as a fraction
#define WEATHER_CLOUD_SUN_DIM 0.18
/// Kelvin full cloud cover takes off a day's air, and puts on a night's, as a blanket would
#define WEATHER_CLOUD_DAY_COOLING 3
#define WEATHER_CLOUD_NIGHT_WARMING 2
/// Cloud cover has to change by more than this per WEATHER_CLOUD_INTERVAL for a barometer to call the pressure rising or falling
#define WEATHER_CLOUD_TREND_THRESHOLD 0.006
/// Opacity of the drifting cloud shadows on the ground at full cover and full daylight
#define WEATHER_CLOUD_LAYER_MAX_ALPHA 70
/// Pixels the drifting cloud shadows are tiled at
#define WEATHER_CLOUD_TILE_SIZE 512
/// Seconds the shadows take to drift one tile of the texture
#define WEATHER_CLOUD_DRIFT_SECONDS 40
/// How far the cloud cover's slow wander can pull it off the level the ground's moisture sets
#define WEATHER_CLOUD_WANDER_MIN -0.2
#define WEATHER_CLOUD_WANDER_MAX 0.25
/// Most the wander moves in one WEATHER_CLOUD_INTERVAL
#define WEATHER_CLOUD_WANDER_STEP 0.03
/// Fewest and most tiles of the texture the cloud shadows are laid out each way from the middle of the screen. Two covers a view up to 48 tiles across however it is slid and drifted
#define WEATHER_CLOUD_MIN_RADIUS 2
#define WEATHER_CLOUD_MAX_RADIUS 4
/// How long the cloud shadows take to fade in or out as they thicken, thin or the view moves under more or less sky
#define WEATHER_CLOUD_FADE_TIME (2 SECONDS)
/// The cloud shadow layer is skipped for anything fainter than this alpha
#define WEATHER_CLOUD_LAYER_MIN_ALPHA 2
/// Animals out in the rain look for cover this often, and no farther than this many tiles
#define WEATHER_SHELTER_INTERVAL 4 SECONDS
#define WEATHER_SHELTER_RANGE 9
/// Someone is told a weather has swept over them or moved past them no more often than this
#define WEATHER_COVER_MESSAGE_COOLDOWN 30 SECONDS

/// How much of the fog the sun burns off at full strength, as a fraction
#define FOG_BURN_OFF_MAX 0.8
/// Fog thinner than this fraction of its full thickness is as good as gone
#define FOG_BURN_OFF_ENDS 0.35
/// How long fog has to stay that thin before it winds down
#define FOG_BURN_OFF_DELAY 2 MINUTES
/// Weather tags!

#define WEATHER_HEAT "heat_wave"
#define WEATHER_COLD "cold_snap"
#define WEATHER_SNOW "snow_storm"
#define WEATHER_RAIN "normal_ass_rain"
#define WEATHER_ACID "acid_rain"
#define WEATHER_SAND "sand_storm"
#define WEATHER_RADS "RADSTORM"
#define WEATHER_ALL_AREAS "all_of_em"

/// All weather tags
#define WEATHER_ALL WEATHER_HEAT,\
	WEATHER_COLD,\
	WEATHER_SNOW,\
	WEATHER_RAIN,\
	WEATHER_ACID,\
	WEATHER_SAND,\
	WEATHER_RADS

/// All weather tags,
#define WEATHER_ALL_MINUS_HEAT WEATHER_COLD,\
	WEATHER_SNOW,\
	WEATHER_RAIN,\
	WEATHER_ACID,\
	WEATHER_SAND,\
	WEATHER_RADS

