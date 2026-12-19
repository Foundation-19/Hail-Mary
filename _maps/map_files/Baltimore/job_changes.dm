#define JOB_MODIFICATION_MAP_NAME "Baltimore"

MAP_REMOVE_JOB(ncr)
MAP_REMOVE_JOB(CaesarsLegion)
MAP_REMOVE_JOB(eastwood) 
MAP_REMOVE_JOB(khan)
MAP_REMOVE_JOB(outlaw)
MAP_REMOVE_JOB(enclave)
MAP_REMOVE_JOB(khan)
MAP_REMOVE_JOB(eastwood)
MAP_REMOVE_JOB(bos)
// holiday's map_check() is defined once in code/modules/jobs/job_types/holiday.dm instead of here,
// since Pahrump-AB/job_changes.dm also needs to exclude it and BYOND silently lets the second
// MAP_REMOVE_JOB(holiday) definition fully replace the first with no compiler warning.
MAP_REMOVE_JOB(ranger)
MAP_REMOVE_JOB(whitelegs)
MAP_REMOVE_JOB(eighties)
MAP_REMOVE_JOB(latterdaysaints)
MAP_REMOVE_JOB(usps)


// for future referance,  map remove job works via job path. e.g (eastwood/f13mayor) kills just the mayor, but (eastwood) will kill everything with eastwood at the start
