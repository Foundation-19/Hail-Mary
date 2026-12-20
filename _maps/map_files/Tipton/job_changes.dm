#define JOB_MODIFICATION_MAP_NAME "Tipton"

/datum/job/New()
	..()
	MAP_JOB_CHECK

MAP_REMOVE_JOB(atlantic)
MAP_REMOVE_JOB(f13followers)
MAP_REMOVE_JOB(f13atlanticcap)
MAP_REMOVE_JOB(f13atlanticdoc)
MAP_REMOVE_JOB(f13atlanticsailor)
MAP_REMOVE_JOB(f13atlanticmarines)
MAP_REMOVE_JOB(locust_point)
MAP_REMOVE_JOB(f13baltimoredockmaster)
MAP_REMOVE_JOB(f13baltimorecouncil)
MAP_REMOVE_JOB(f13baltimoreconstable)
MAP_REMOVE_JOB(f13baltimorepolice)
MAP_REMOVE_JOB(f13baltimorefarmer)
MAP_REMOVE_JOB(f13baltimorebarkeep)
MAP_REMOVE_JOB(baltimorecitizen)
MAP_REMOVE_JOB(f13baltimoreradiohort)
MAP_REMOVE_JOB(f13baltimorepreacher)
MAP_REMOVE_JOB(f13baltimoremechanic)
MAP_REMOVE_JOB(f13baltimoreshopclerc)
MAP_REMOVE_JOB(f13baltimorepilot)
MAP_REMOVE_JOB(f13minutemen)
MAP_REMOVE_JOB(f13minutemencaptain)
MAP_REMOVE_JOB(f13minutemenmajor)
MAP_REMOVE_JOB(f13minutemenveteran)
MAP_REMOVE_JOB(baltimore_bos)
// Removing only the warlord/mercenary subtypes left the base baltimore_outlaw/baltimoreoutlaws job
// active alongside the generic outlaw/outlaws job, both titled "Outlaw" - showing it twice in
// Occupation Preferences. Every other map keeps exactly one outlaw family active (Baltimore removes
// outlaw, Pahrump-AB removes baltimore_outlaw entirely), so Tipton should match Pahrump-AB here.
MAP_REMOVE_JOB(baltimore_outlaw)
MAP_REMOVE_JOB(enclave)
MAP_REMOVE_JOB(smutant_boss)
MAP_REMOVE_JOB(smutant)

// for future referance,  map remove job works via job path. e.g (eastwood/f13mayor) kills just the mayor, but (eastwood) will kill everything with eastwood at the start
MAP_REMOVE_JOB(eastwood)
MAP_REMOVE_JOB(ncr)
MAP_REMOVE_JOB(whitelegs)
MAP_REMOVE_JOB(eighties)
MAP_REMOVE_JOB(latterdaysaints)
MAP_REMOVE_JOB(usps)
MAP_REMOVE_JOB(bos)
