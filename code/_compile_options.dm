/* To use the ref tracking debugging tool in game
1. Enable/uncomment the following before using debug tools on your local machine:

**TESTING

**REFERENCE_TRACKING

**REFERENCE_TRACKING_DEBUG

**GC_FAILURE_HARD_LOOKUP

2. Set return statement of the object you wish to ref track to QDEL_HINT_FINDREFERENCE or QDEL_HINT_IFFAIL_FINDREFERENCE (read qdel.dm for the difference between the two)


3. Start game up on your local machine and delete the object in question. Look at the daemon log for results.

*/

//#define TESTING
// Uncomment to write initialize_profile.log at shutdown with per-type atom init timing
//#define ATOM_INIT_PROFILE
#ifdef DEBUG
#define USE_CUSTOM_ERROR_HANDLER
#endif

#ifdef TESTING
//#define REFERENCE_TRACKING
#ifdef REFERENCE_TRACKING
//#define REFERENCE_TRACKING_DEBUG
//#define GC_FAILURE_HARD_LOOKUP
#ifdef GC_FAILURE_HARD_LOOKUP
#define FIND_REF_NO_CHECK_TICK
#endif
#endif
#endif

// Never preload the whole .rsc while a player connects: BYOND freezes the entire server for ~12s per
// player without a cached copy (new players, and everyone after a deploy). Files are fetched on demand
// instead, sounds are trickled after login by send_resources(), and EXTERNAL_RSC_URLS can serve a zip.
#ifndef PRELOAD_RSC
#define PRELOAD_RSC 0
#endif

#ifdef LOWMEMORYMODE
#define FORCE_MAP "_maps/runtimestation.json"
#endif

// ---------------------------------------------------------------------
// BYOND version requirements
// ---------------------------------------------------------------------
// When BYOND updates:
// 1. Bump BYOND_MAJOR/BYOND_MINOR in dependencies.sh. That's the version CI, Docker and the build tools use.
//    The live server's version is set separately in TGS, so update it there too.
// 2. Only raise MIN_COMPILER_* below if code now relies on a compiler fix or new builtin from that build.
// 3. Only raise MIN_CLIENT_* below if the build fixes something on the player's side (rendering, sound,
//    animation). Server-only fixes don't need it, and every raise kicks players until they update.
// Nothing else needs editing: the messages read these defines, and config CLIENT_ERROR_* can only raise the client floor.

// 516.1693 fixes miscompiles of ||=, ?. and labeled loops, and adds icon.Size().
#define MIN_COMPILER_VERSION 516
#define MIN_COMPILER_BUILD 1693

// SpacemanDMM reports its own older DM_BUILD, so only gate the real compiler.
#if !defined(SPACEMAN_DMM) && (DM_VERSION < MIN_COMPILER_VERSION || (DM_VERSION == MIN_COMPILER_VERSION && DM_BUILD < MIN_COMPILER_BUILD))
#error Your BYOND is older than MIN_COMPILER_VERSION.MIN_COMPILER_BUILD above. Install the version in dependencies.sh.
#endif

// 516.1693 fixes inverted sound priority, multi-step animation hangs and appearance reference bugs on the client.
#define MIN_CLIENT_VERSION 516
#define MIN_CLIENT_BUILD 1693

// Catches a typo'd client floor that no released BYOND could meet, which would lock every player out.
#if !defined(SPACEMAN_DMM) && (MIN_CLIENT_VERSION > DM_VERSION || (MIN_CLIENT_VERSION == DM_VERSION && MIN_CLIENT_BUILD > DM_BUILD))
#error MIN_CLIENT_VERSION.MIN_CLIENT_BUILD is newer than this compiler, so players couldn't connect. Update BYOND or lower it.
#endif

// ---------------------------------------------------------------------
// COMPATIBILITY SHIMS (MERGED — NOT A SECOND COMPILER)
// ---------------------------------------------------------------------

// 515+ external call split
#if DM_VERSION < 515
#define LIBCALL call
#else
#define LIBCALL call_ext
#endif

// PROC / VERB reference compatibility
#if DM_VERSION < 515

#define PROC_REF(X) (.proc/##X)
#define VERB_REF(X) (.verb/##X)

#define TYPE_PROC_REF(TYPE, X) (##TYPE.proc/##X)
#define TYPE_VERB_REF(TYPE, X) (##TYPE.verb/##X)

#define GLOBAL_PROC_REF(X) (/proc/##X)

#else

#define PROC_REF(X) (nameof(.proc/##X))
#define VERB_REF(X) (nameof(.verb/##X))

#define TYPE_PROC_REF(TYPE, X) (nameof(##TYPE.proc/##X))
#define TYPE_VERB_REF(TYPE, X) (nameof(##TYPE.verb/##X))

#define GLOBAL_PROC_REF(X) (/proc/##X)

#endif

// 515 Linux fcopy crash guard (safe no-op elsewhere)
#if DM_VERSION >= 515
/world/proc/__fcopy(Src, Dst)
	if (istext(Src) && !fexists(Src))
		return 0
	return fcopy(Src, Dst)

#define fcopy(Src, Dst) world.__fcopy(Src, Dst)
#endif

// ---------------------------------------------------------------------
// Build mode flags (ORIGINAL)
// ---------------------------------------------------------------------

#ifdef TESTING
#warn compiling in TESTING mode. testing() debug messages will be visible.
#endif

#ifdef CIBUILDING
#define UNIT_TESTS
#endif

#ifdef CITESTING
#define TESTING
#endif

#ifdef TGS
#define CBT
#endif

#ifdef CBT
#define ALL_MAPS
#endif

#define MAX_ATOM_OVERLAYS 100

#if !defined(CBT) && !defined(SPACEMAN_DMM)
#warn Building with Dream Maker directly is unsupported.
#warn Use BUILD.bat or VSCode build tasks.
#endif
