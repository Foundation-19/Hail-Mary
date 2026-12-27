GLOBAL_LIST_INIT(engineering_positions, list(
	"Chief Engineer",
	"Station Engineer",
	"Atmospheric Technician",
	))


GLOBAL_LIST_INIT(medical_positions, list(
	"Chief Medical Officer",
	"Medical Doctor",
	"Geneticist",
	"Virologist",
	"Paramedic",
	"Chemist",
	))


GLOBAL_LIST_INIT(science_positions, list(
	"Research Director",
	"Scientist",
	"Roboticist",
	))

GLOBAL_LIST_INIT(supply_positions, list(
	"Quartermaster",
	"Cargo Technician",
	"Shaft Miner",
	))

GLOBAL_LIST_INIT(civilian_positions, list(
	"Head of Personnel",
	"Bartender",
	"Botanist",
	"Cook",
	"Janitor",
	"Curator",
	"Lawyer",
	"Chaplain",
	"Assistant",
	))


GLOBAL_LIST_INIT(nonhuman_positions, list(
	"AI",
	"Cyborg",
	ROLE_PAI,
	))

GLOBAL_LIST_INIT(command_positions, list(
	"Elder Envoy",
	"Paladin Commander",
	"Knight-Captain",
	"Lancer Captain",
	"Head Scribe", //Wasn't here before. Still technically command, I put it here - Kitsunemitsu

	"NCR Captain",

	"NCR Veteran Ranger",

	"Legion Centurion",

	"Chief of Police",

	"Enclave Captain",

	"Dockmaster of Locust Point",
	"Atlantic Cross Captain",
	"Minutemen Major",

	"Mercenary Warlord",
	))

GLOBAL_LIST_INIT(silicon_whitelist_positions, list(
"Death Machine"))
//Whitelisted positions list FO13 anything that shows up here requires that the user have an entry in the 'role_whitelist' table of id,ckey,"faction"
//NCR Assistant and Legion Camp Follower re-added to whitelisting.  BoS Initiate removed from whitelist.

GLOBAL_LIST_INIT(faction_whitelist_positions, list(
"Enclave Captain",
"Enclave Lieutenant",
"Enclave Sergeant",
"Enclave Corporal",
"Enclave Specialist",
"Enclave Scientist",
"Enclave Private",

"Cyborg",
"Overseer",
"Chief of Security",
"Vault-tec Doctor",
"Vault-tec Scientist",
"Vault-tec Security",
"Vault-tec Engineer",
))
//Brotherhood
GLOBAL_LIST_INIT(brotherhood_positions, list(
	"Elder Envoy",
	"Sentinel",
	"Paladin Commander",
	"Knight-Captain",
	"Head Scribe",
	"Star Paladin",
	"Paladin",
	"Senior Knight",
	"Knight Sergeant",
	"Knight",
	"Lancer Captain",
	"Lancer",
	"Senior Scribe",
	"Scribe",
	"Initiate",
))
//Eastwood/Eastwood
// Covers both /datum/job/eastwood (Pahrump-AB's legacy titles) and /datum/job/holiday
// (Tipton's renamed titles for the same roles) - they share subtype paths (e.g. f13mayor)
// but display different titles, and both are in use depending on the map. "Watchman" was
// previously misspelled "Watchmen" here, silently excluding that role from this category too.
GLOBAL_LIST_INIT(eastwood_positions, list(
	"Warden",
	"Mayor",
	"Secretary",
	"Head of the Watch",
	"Sheriff",
	"Watchman",
	"Deputy",
	"Farmer",
	"Blacksmith",
	"Prospector",
	"Apothecary",
	"Doctor",
	"Tavern Keeper",
	"Barkeep",
	"Citizen",
	"Jester",
	"Radio Host",
	"Detective",
	"Banker",
	"Merchant",
	"Quartermaster",
	"Merchants Mercenary",
	"Trade Worker",
	"Vertibird Pilot"
))

GLOBAL_LIST_INIT(legion_command_positions, list(
	"Legate",
	"Legion Orator",
	"Legion Centurion",
	"Legion Veteran Decanus",
	"Legion Lictor",
))

GLOBAL_LIST_INIT(legion_positions, list(
	"Legion Orator",
	"Legion Centurion",
	"Legion Lictor",
	"Legion Veteran Decanus",
	"Legion Prime Decanus",
	"Legion Recruit Decanus",
	"Legion Vexillarius",
	"Legion Explorer",
	"Legion Scout",
	"Veteran Legionnaire",
	"Prime Legionnaire",
	"Recruit Legionnaire",
	"Legion Forgemaster",
	"Legion Immune",
	"Legion Auxilia",
	"Legion Slave",
	"Legion Slavemaster"
))

//NCRA
GLOBAL_LIST_INIT(ncr_positions, list(
	"NCR Captain",
	"NCR Lieutenant",
	"NCR Brahmin Baron",
	"NCR Sergeant First Class",
	"NCR Heavy Trooper",
	"NCR Military Police",
	"NCR Drill Sergeant",
	"NCR Sergeant",
	"NCR Corporal",
	"NCR Combat Medic",
	"NCR Combat Engineer",
	"NCR Trooper",
	"NCR Conscript",
	"NCR Medical Officer",
	"NCR Logistics Officer",
	"NCR Rear Echelon",
))

GLOBAL_LIST_INIT(ranger_positions, list(
	"NCR Veteran Ranger",
	"NCR Patrol Ranger",
	"NCR Scout Ranger",
	"NCR Medic Ranger",
))

GLOBAL_LIST_INIT(vault_positions, list(
	"Overseer",
	"Chief of Security",
	"Vault-tec Doctor",
	"Vault-tec Scientist",
	"Vault-tec Security",
	"Vault-tec Engineer",
	"Vault Dweller",
	"Cyborg",
))

GLOBAL_LIST_INIT(wasteland_positions, list(
	"Den Mob Boss",
	"Den Mob Enforcer",
	"Den Doctor",
	"Faithful",
	"Vigilante",
	"Preacher",
	"Wastelander",
	"Far-Lands Tribals",
))

GLOBAL_LIST_INIT(outlaw_positions, list(
	"Outlaw"
))

GLOBAL_LIST_INIT(khan_positions, list(
	"Great Khans"
))

GLOBAL_LIST_INIT(enclave_positions, list(
	"Enclave Captain",
	"Enclave Lieutenant",
	"Enclave Sergeant",
	"Enclave Corporal",
	"Enclave Specialist",
	"Enclave Scientist",
	"Enclave Private",
))

GLOBAL_LIST_INIT(security_positions, list(
	"Vault-tec Security",
	"Officer",
))
GLOBAL_LIST_INIT(silicon_positions, list(
	"Sentient Machine",
))
//Tribls
GLOBAL_LIST_INIT(tribal_positions, list(
	"Chief",
	"Shaman",
	"Head Hunter",
	"Druid",
	"Villager",
	"Hunter",
	"Spirit-Pledged",
	"Guardian",
))
//bikrs
GLOBAL_LIST_INIT(biker_positions, list(
	"Hells Nomad",
))
//bikrs
GLOBAL_LIST_INIT(debug_positions, list(
	"oh my u shouldnt see this uwu~",
	"hi superlagg~",
))
//Followers
GLOBAL_LIST_INIT(followers_positions, list(
	"Senior Doctor",
	"Town Doctor",
	"Town Paramedic",
	"Nurse",
	"Town Scientist",
))

GLOBAL_LIST_INIT(mutant_positions, list(
	"Super Mutant Leader",
	"Super Mutant",
))

GLOBAL_LIST_INIT(atlantic_positions, list(
	"Atlantic Cross Captain",
	"Atlantic Cross Doctor",
	"Atlantic Cross Sailor",
	"Atlantic Cross Marines",
))

GLOBAL_LIST_INIT(locust_positions, list(
	"Dockmaster of Locust Point",
	"Port Councilor",
	"Locust Point Police Officer",
	"Indentured Farmhand",
	"Casablanca Barkeep",
	"Locust Point Citizen",
	"Pirate Radio Host",
	"Locust Point Priest",
	"Big Bill Hell's Mechanic",
	"Dealmaker's Shopclerk",
	"Airpoint Transport Pilot",
))

GLOBAL_LIST_INIT(minutemen_positions, list(
	"Minuteman",
	"Minuteman Captain",
	"Minuteman Veteran",
	"Minuteman Major",
))

GLOBAL_LIST_INIT(mercenary_positions, list(
	"Mercenary Warlord",
	"Mercenary Soldier",
))
GLOBAL_LIST_INIT(eighties_positions, list(
	"Warboss",
	"Arena Master",
	"Lay Mechanic",
	"Blackfinger",
	"Blue Team",
	"Red Team",
	"80",
))

GLOBAL_LIST_INIT(whitelegs_positions, list(
	"War Chief",
	"Light-bringer",
	"Sapper",
	"Bone-breaker",
	"Pain-maker",
	"Storm-drummer",
))

GLOBAL_LIST_INIT(lds_positions, list(
	"Temple President",
	"Missionary",
	"Temple Guard",
	"New Canaanite",
))

GLOBAL_LIST_INIT(usps_positions, list(
	"Postmaster General",
	"Mail Carrier",
))


// job categories for rendering the late join menu
GLOBAL_LIST_INIT(position_categories, list(
	EXP_TYPE_NCR = list("jobs" = ncr_positions, "color" = "#ffeeaa"),
	EXP_TYPE_RANGER = list("jobs" = ranger_positions, "color" = "#f3c400"),
	// EXP_TYPE_VAULT = list("jobs" = vault_positions, "color" = "##fdee00"),
	EXP_TYPE_FOLLOWERS = list("jobs" = followers_positions, "color" = "#ffeeaa"),
	EXP_TYPE_BROTHERHOOD = list("jobs" = brotherhood_positions, "color" = "#95a5a6"),
	EXP_TYPE_LEGION = list("jobs" = legion_positions, "color" = "#f81717"),
	EXP_TYPE_WASTELAND = list("jobs" = wasteland_positions, "color" = "#5a5a5a"),
	EXP_TYPE_ENCLAVE = list("jobs" = enclave_positions, "color" = "#323232"),
	EXP_TYPE_KHAN = list("jobs" = khan_positions, "color" = "#006666"),
	"Eastwood" = list("jobs" = eastwood_positions, "color" = "#d7b088"),
	EXP_TYPE_SILICON = list("jobs" = silicon_positions, "color" = "#4a4a4a"),
	EXP_TYPE_TRIBAL = list("jobs" = tribal_positions, "color" = "#006666"),
	EXP_TYPE_USPS = list("jobs" = usps_positions, "color" = "#0262b0"),
	EXP_TYPE_LDS = list("jobs" = lds_positions, "color" = "#ffffff"),
	EXP_TYPE_WHITELEGS = list("jobs" = whitelegs_positions, "color" = "#b60202"),
	EXP_TYPE_EIGHTIES = list("jobs" = eighties_positions, "color" = "#1858D9"),
	//EXP_TYPE_BIKER = list("jobs" = biker_positions, "color" = "#eb872f"),
	"Super Mutants" = list("jobs" = mutant_positions, "color" = "#26bf47"),
	//"debug" = list("jobs" = debug_positions, "color" = "#ff00ee"),
	"Outlaw" = list("jobs" = outlaw_positions, "color" = "#e25858"),
	"Atlantic Cross" = list("jobs" = atlantic_positions, "color" = "#ffeeaa"),
	"Locust Point" = list("jobs" = locust_positions, "color" = "#d7b088"),
	"Minutemen" = list("jobs" = minutemen_positions, "color" = "#81b3ff"),
	"Mercenary" = list("jobs" = mercenary_positions, "color" = "#ff0000"),
))

GLOBAL_LIST_INIT(exp_jobsmap, list(
	EXP_TYPE_CREW = list("titles" = command_positions | engineering_positions | medical_positions | science_positions | supply_positions | security_positions | civilian_positions | list("AI","Cyborg")), // crew positions
	EXP_TYPE_COMMAND = list("titles" = command_positions),
	EXP_TYPE_ENGINEERING = list("titles" = engineering_positions),
	EXP_TYPE_MEDICAL = list("titles" = medical_positions),
	EXP_TYPE_SCIENCE = list("titles" = science_positions),
	EXP_TYPE_SUPPLY = list("titles" = supply_positions),
	EXP_TYPE_SECURITY = list("titles" = security_positions),
	EXP_TYPE_SILICON = list("titles" = list("AI","Cyborg")),
	EXP_TYPE_SERVICE = list("titles" = civilian_positions),

	EXP_TYPE_FALLOUT = list("titles" = brotherhood_positions | eastwood_positions | legion_positions | ncr_positions | vault_positions | wasteland_positions | tribal_positions | followers_positions | usps_positions | lds_positions | whitelegs_positions | eighties_positions | enclave_positions),

	EXP_TYPE_OUTLAW = list("titles" = list("Outlaw","Den Mob Boss","Den Mob Enforcer","Den Doctor",)),
	EXP_TYPE_BROTHERHOOD = list("titles" = brotherhood_positions),
	EXP_TYPE_EASTWOOD = list("titles" = eastwood_positions ),
	EXP_TYPE_LEGION = list("titles" = legion_positions),
	EXP_TYPE_NCR = list("titles" = ncr_positions),
	EXP_TYPE_VAULT = list("titles" = vault_positions),
	EXP_TYPE_WASTELAND = list("titles" = wasteland_positions),
	EXP_TYPE_KHAN = list("titles" = khan_positions),
	//EXP_TYPE_FOLLOWERS = list("titles" = followers_positions),
	EXP_TYPE_ENCLAVE = list("titles" = enclave_positions),
	//EXP_TYPE_TRIBAL = list("titles" = tribal_positions),
	//EXP_TYPE_BIKER = list("titles" = biker_positions),
	"debug" = list("titles" = debug_positions),
	EXP_TYPE_RANGER = list("titles" = ranger_positions),
	EXP_TYPE_SCRIBE = list("titles" = list("Scribe")),
	EXP_TYPE_DECANUS = list("titles" = list("Legion Decanus")),
	EXP_TYPE_USPS = list("titles" = usps_positions),
	EXP_TYPE_LDS = list("titles" = lds_positions),
	EXP_TYPE_WHITELEGS = list("titles" = whitelegs_positions),
	EXP_TYPE_EIGHTIES = list("titles" = eighties_positions),

	EXP_TYPE_TRIBALCOMMAND = list("titles" = list("Chief","Shaman","Head Hunter")),
	EXP_TYPE_FOLLOWERSCOMMAND = list("titles" = list("Senior Doctor")),
	EXP_TYPE_NCRCOMMAND = list("titles" = list("NCR Lieutenant","NCR Sergeant First Class","NCR Captain", "NCR Veteran Ranger"))
))

GLOBAL_LIST_INIT(exp_specialmap, list(
	EXP_TYPE_LIVING = list(), // all living mobs
	EXP_TYPE_ANTAG = list(),
	EXP_TYPE_SPECIAL = list("Lifebringer","Ash Walker","Exile","Servant Golem","Free Golem","Hermit","Translocated Vet","Escaped Prisoner","Hotel Staff","SuperFriend","Space Syndicate","Ancient Crew","Space Doctor","Space Bartender","Beach Bum","Skeleton","Zombie","Space Bar Patron","Lavaland Syndicate","Ghost Role", "Ghost Cafe Visitor"), // Ghost roles
	EXP_TYPE_GHOST = list() // dead people, observers
))
GLOBAL_PROTECT(exp_jobsmap)
GLOBAL_PROTECT(exp_specialmap)

/// Maps "Faction/Tier" compound keys → list of job titles in that tier.
/// These compound keys are valid entries in exp_type_exempt alongside full-faction keys.
/// Tier names: Commander, Officer, Senior NCO, NCO, Misc, Enlisted.
GLOBAL_LIST_INIT(exp_tiermap, list(
	// NCR
	"NCR/Officer"     = list("NCR Captain", "NCR Lieutenant", "NCR Medical Officer", "NCR Logistics Officer"),
	"NCR/Senior NCO"  = list("NCR Sergeant First Class", "NCR Heavy Trooper", "NCR Drill Sergeant"),
	"NCR/NCO"         = list("NCR Sergeant", "NCR Corporal", "NCR Combat Medic", "NCR Combat Engineer"),
	"NCR/Misc"        = list("NCR Brahmin Baron", "NCR Military Police", "NCR Rear Echelon"),
	"NCR/Enlisted"    = list("NCR Trooper", "NCR Conscript"),
	// Ranger
	"Ranger/Officer"  = list("NCR Veteran Ranger"),
	"Ranger/Enlisted" = list("NCR Ranger"),
	// Brotherhood of Steel
	"Brotherhood of Steel/Commander"      = list("Elder Envoy", "Sentinel"),
	"Brotherhood of Steel/Officer"    = list("Paladin Commander", "Knight-Captain", "Proctor", "Star Paladin"),
	"Brotherhood of Steel/Senior NCO" = list("Paladin", "Senior Knight", "Senior Scribe"),
	"Brotherhood of Steel/NCO"        = list("Knight Sergeant", "Knight", "Scribe"),
	"Brotherhood of Steel/Enlisted"   = list("Initiate"),
	// Legion
	"Legion/Commander"      = list("Legion Orator", "Legion Centurion"),
	"Legion/Officer"    = list("Legion Lictor", "Legion Veteran Decanus"),
	"Legion/Senior NCO" = list("Legion Prime Decanus", "Legion Vexillarius"),
	"Legion/NCO"        = list("Legion Recruit Decanus", "Legion Scout", "Legion Explorer"),
	"Legion/Misc"       = list("Legion Forgemaster", "Legion Immune", "Legion Auxilia", "Legion Slavemaster"),
	"Legion/Enlisted"   = list("Veteran Legionnaire", "Prime Legionnaire", "Recruit Legionnaire", "Legion Slave"),
	// Vault
	"Vault/Commander"    = list("Overseer", "Chief of Security"),
	"Vault/Misc"     = list("Vault-tec Doctor", "Vault-tec Scientist", "Vault-tec Engineer"),
	"Vault/Enlisted" = list("Vault-tec Security", "Vault Dweller", "Cyborg"),
	// Enclave
	"Enclave/Officer"    = list("Enclave Captain", "Enclave Lieutenant"),
	"Enclave/Senior NCO" = list("Enclave Sergeant"),
	"Enclave/NCO"        = list("Enclave Corporal", "Enclave Specialist"),
	"Enclave/Misc"       = list("Enclave Scientist"),
	"Enclave/Enlisted"   = list("Enclave Private"),
	// Eastwood
	"Eastwood/Commander"    = list("Warden", "Secretary", "Head of the Watch"),
	"Eastwood/Officer"  = list("Detective", "Banker", "Merchant"),
	"Eastwood/Misc"     = list("Blacksmith", "Apothecary", "Tavern Keeper", "Merchants Mercenary", "Vertibird Pilot", "Jester"),
	"Eastwood/Enlisted" = list("Watchmen", "Farmer", "Citizen"),
	// Wasteland
	"Wasteland/Commander"    = list("Den Mob Boss", "Preacher"),
	"Wasteland/Misc"     = list("Den Mob Enforcer", "Den Doctor", "Faithful", "Vigilante"),
	"Wasteland/Enlisted" = list("Wastelander", "Far-Lands Tribals"),
	// Great Khans
	"Great Khans/Enlisted" = list("Great Khans"),
	// Tribal
	"Tribal/Commander"    = list("Chief", "Shaman"),
	"Tribal/NCO"      = list("Head Hunter"),
	"Tribal/Misc"     = list("Druid", "Guardian"),
	"Tribal/Enlisted" = list("Villager", "Hunter", "Spirit-Pledged"),
	// Followers
	"Followers/Commander"    = list("Senior Doctor"),
	"Followers/Misc"     = list("Town Doctor", "Town Scientist"),
	"Followers/Enlisted" = list("Town Paramedic", "Nurse"),
))
GLOBAL_PROTECT(exp_tiermap)

/// Ordered tier name chain from lowest to highest. "Misc" sits outside this chain.
GLOBAL_LIST_INIT(exp_tier_order, list(EXP_TIER_ENLISTED, EXP_TIER_NCO, EXP_TIER_SNCO, EXP_TIER_OFFICER, EXP_TIER_COMMANDER))

/// Per-tier requirements to access roles at that tier.
/// "faction" = minutes summed across ALL jobs in the target faction.
/// "wasteland" = minutes summed across all Wasteland jobs.
/// "other_faction" = minutes in the single best other faction (any faction except the target).
GLOBAL_LIST_INIT(exp_tier_requirements, list(
	EXP_TIER_ENLISTED = list("wasteland" = 720),                          // 12h Wasteland
	EXP_TIER_MISC     = list("faction" = 900),                            // 15h own faction
	EXP_TIER_NCO      = list("faction" = 1500),                           // 25h own faction
	EXP_TIER_SNCO     = list("faction" = 1800, "wasteland" = 1800),       // 30h own faction + 30h Wasteland
	EXP_TIER_OFFICER  = list("faction" = 3300, "other_faction" = 720),    // 55h own faction + 12h any other faction
	EXP_TIER_COMMANDER    = list("faction" = 4500, "other_faction" = 2100),   // 75h own faction + 35h any other faction
))

/proc/guest_jobbans(job)
	return ((job in GLOB.command_positions) || (job in GLOB.nonhuman_positions) || (job in GLOB.security_positions))



//this is necessary because antags happen before job datums are handed out, but NOT before they come into existence
//so I can't simply use job datum.department_head straight from the mind datum, laaaaame.
/proc/get_department_heads(job_title)
	if(!job_title)
		return list()

	for(var/datum/job/J in SSjob.occupations)
		if(J.title == job_title)
			return J.department_head //this is a list

/proc/get_full_job_name(job)
	var/static/regex/cap_expand = new("cap(?!tain)")
	var/static/regex/cmo_expand = new("cmo")
	var/static/regex/hos_expand = new("hos")
	var/static/regex/hop_expand = new("hop")
	var/static/regex/rd_expand = new("rd")
	var/static/regex/ce_expand = new("ce")
	var/static/regex/qm_expand = new("qm")
	var/static/regex/sec_expand = new("(?<!security )officer")
	var/static/regex/engi_expand = new("(?<!station )engineer")
	var/static/regex/atmos_expand = new("atmos tech")
	var/static/regex/doc_expand = new("(?<!medical )doctor|medic(?!al)")
	var/static/regex/mine_expand = new("(?<!shaft )miner")
	var/static/regex/chef_expand = new("chef")
	var/static/regex/borg_expand = new("(?<!cy)borg")

	job = lowertext(job)
	job = cap_expand.Replace(job, "captain")
	job = cmo_expand.Replace(job, "chief medical officer")
	job = hos_expand.Replace(job, "head of security")
	job = hop_expand.Replace(job, "head of personnel")
	job = rd_expand.Replace(job, "research director")
	job = ce_expand.Replace(job, "chief engineer")
	job = qm_expand.Replace(job, "quartermaster")
	job = sec_expand.Replace(job, "security officer")
	job = engi_expand.Replace(job, "station engineer")
	job = atmos_expand.Replace(job, "atmospheric technician")
	job = doc_expand.Replace(job, "medical doctor")
	job = mine_expand.Replace(job, "shaft miner")
	job = chef_expand.Replace(job, "cook")
	job = borg_expand.Replace(job, "cyborg")
	return job
