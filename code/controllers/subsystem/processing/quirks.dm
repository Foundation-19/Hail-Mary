//Used to process and handle roundstart quirks
// - Quirk strings are used for faster checking in code
// - Quirk datums are stored and hold different effects, as well as being a vector for applying trait string
PROCESSING_SUBSYSTEM_DEF(quirks)
	name = "Quirks"
	init_order = INIT_ORDER_QUIRKS
	flags = SS_BACKGROUND
	wait = 10
	runlevels = RUNLEVEL_GAME

	var/list/quirks = list()		//Assoc. list of all roundstart quirk datum types; "name" = /path/
	var/list/quirk_names_by_path = list()
	var/list/quirk_points = list()	//Assoc. list of quirk names and their "point cost"; positive numbers are good traits, and negative ones are bad
	var/list/quirk_objects = list()	//A list of all quirk objects in the game, since some may process
	var/list/quirk_blacklist = list() //A list a list of quirks that can not be used with each other. Format: list(quirk1,quirk2),list(quirk3,quirk4)

/datum/controller/subsystem/processing/quirks/Initialize(timeofday)
	if(!quirks.len)
		SetupQuirks()
		quirk_blacklist = list(
			list("Blind","Nearsighted - Corrected","Nearsighted - No Glasses","Nearsighted - Trashed Vision"),
			list("Mood - Optimist","Apathetic","Mood - Pessimist", "Mood - Depressive"),
			list("Ageusia","Deviant Tastes"),
			list("Ananas Affinity","Ananas Aversion"),
			list("Alcohol Intolerance","Iron Liver"),
			list("Alcohol Intolerance","Drunken Resilience"),
			list("Nearsighted - Corrected","Nearsighted - No Glasses", "Nearsighted - Trashed Vision"),
			list("Big Leagues", "Big Leagues II", "Little Leagues", "Melee - Gentle", "Melee - Wimpy"),
			list("Iron Fist","Fists of Noodle"),
			list("Toughness I", "Toughness II", "Toughness III", "Health - Flimsy", "Health - Very Flimsy"),
			list("Wasteland Trekker","Wasteland Wanderer","Mobility - Wasteland Slug"),
			list("Cold Resistant", "Cold-blooded"),
			list("Vegetarian","Cannibal"),
			list("Unintelligible Speech","Mute"),
			list("Quick Carry","Slow Carry"),
			list("Quicker Carry","Slow Carry"),
			list("Heavy Sleeper","Can Not Sleep"),
			list("Beast Friend - Rats", "Beast Master - Rats"),
			list("Beast Friend - Small Critters", "Beast Master - Small Critters"),
			list("Pacifist", "Fists of Noodle"),
			list("Pacifist", "Melee - Gentle"),
			list("Pacifist", "Melee - Wimpy"),
			list("Pacifist", "Heavy Handed"),
			list("Pacifist", "Fat-Fingered"),
			list("Hot Blooded", "Cold Blooded"),
			list("Hot Blooded", "Cold Intolerant", "Cold-blooded"),
			list("Cold Blooded", "Heat Intolerant"),
			list("Loner", "Pack Mentality"),
			list("Four Eyes", "Blind","Nearsighted - Corrected","Nearsighted - No Glasses","Nearsighted - Trashed Vision"),
			list("Kamikaze", "Fragile"),
			list("Cool Under Fire", "Glass Jaw"),
			list("Steady Breather", "Chronic Pain"),
			list("Finesse", "Built to Destroy"),
			list("Weak Back", "Strong Back I", "Strong Back II", "Hoarder"),
			list("Pushover", "Finesse"),
			list("Haggler's Curse", "Trader I", "Trader II"),
			list("Unlucky", "Lucky Break", "Built to Destroy"),
			list("Shaky Aim", "Steady Aim", "Steady Hands"),
			list("Big Appetite", "Fast Metabolism", "Survivalist I", "Survivalist II", "Survivalist III"),
			list("Dehydrated", "Water Wise"),
			list("Iron Stomach", "Delicate Stomach"),
			list("Slow Poke", "Fleet Footed"),
			list("Slow Poke", "Wasteland Trekker", "Wasteland Wanderer", "Mobility - Wasteland Slug"),
			//one upbringing per character
			list("Vault Educated", "Tribal Roots", "Caravan Brat", "Ex-Legion Slave", "Bunker Bred", "Clinic Raised", "Khan Past"),
			list("Bunker Bred", "Former Tribal"),
			list("Bunker Bred", "Primitive"),
			list("Bunker Bred", "Luddite"),
			list("Bunker Bred", "Technophobe"),
			list("Khan Past", "Pacifist"),
			//Early Bird against everything that already keys off light
			list("Early Bird", "Night Owl"),
			list("Early Bird", "Night Terror"),
			list("Early Bird", "Phobia - The Dark"),
			//Desert Born against every other temperature trait
			list("Desert Born", "Hot Blooded"),
			list("Desert Born", "Cold Blooded"),
			list("Desert Born", "Heat Intolerant"),
			list("Desert Born", "Cold Intolerant"),
			list("Desert Born", "Heat Resistant"),
			list("Desert Born", "Cold Resistant"),
			list("Desert Born", "Cold-blooded"),
			list("Stoic", "Glass Jaw"),
			list("Claustrophobia", "Sheltered"),
			list("Radiation Prone", "Rad Resistant I"),
			list("Radiation Prone", "Rad Resistant II"),
			list("Radiation Prone", "Rad Resistant III"),
			list("Dust Lung", "Weak Lungs"),
			list("Dust Lung", "Steady Breather"),
			list("Cult of Personality", "Pushover"),
			list("Cult of Personality", "Socially Awkward"),
			list("Ferocious Loyalty", "Loner"),
			list("Fast Shot", "Steady Aim"),
			list("Fast Shot", "Concentrated Fire"),
			list("Fast Shot", "Sniper I"),
			list("Fast Shot", "Sniper II"),
			list("Fast Shot", "Pacifist"),
			list("Fast Shot", "Opening Shot"),
			list("One Hander", "Heavy Handed"),
			list("One Hander", "Heavy Gunner I"),
			list("One Hander", "Heavy Gunner II"),
			list("Loose Cannon", "Trigger Discipline"),
			list("Loose Cannon", "Steady Hands"),
			list("Loose Cannon", "Pacifist"),
			list("Chem Reliant", "Chem Resistant"),
			list("Chem Reliant", "Iron Liver"),
			list("Chem Reliant", "Clean Living"),
			list("Chem Reliant", "Careful Dosing"),
			list("Chem Resistant", "Seasoned Chem-User"),
			list("Chem Resistant", "Iron Liver"),
			list("Blood Oath", "Loner"),
			list("Addictive Personality", "Chem Resistant"),
			list("Addictive Personality", "Iron Liver"),
			list("Addictive Personality", "Clean Living"),
			list("Addictive Personality", "Careful Dosing"),
			list("Shell-Shocked", "Hit the Deck"),
			list("Shell-Shocked", "Cool Under Fire"),
			list("Shell-Shocked", "Steady Breather")
			)
	return ..()

/datum/controller/subsystem/processing/quirks/proc/SetupQuirks()
// Sort by Positive, Negative, Neutral; and then by name
	var/list/quirk_list = sortList(subtypesof(/datum/quirk), GLOBAL_PROC_REF(cmp_quirk_asc))

	for(var/V in quirk_list)
		var/datum/quirk/T = V
		if(initial(T.abstract_type) == T)
			continue
		quirks[initial(T.name)] = T
		quirk_points[initial(T.name)] = initial(T.value)
		quirk_names_by_path[T] = initial(T.name)

/datum/controller/subsystem/processing/quirks/proc/AssignQuirks(mob/living/user, client/cli, spawn_effects, roundstart = FALSE, datum/job/job, silent = FALSE, mob/to_chat_target)
	var/badquirk = FALSE
	var/list/my_quirks = cli.prefs.all_quirks.Copy()
	var/list/cut
	if(job?.blacklisted_quirks)
		cut = filter_quirks(my_quirks, job.blacklisted_quirks)
	var/list/applied = list()
	for(var/V in my_quirks)
		if(V in quirks)
			var/datum/quirk/Q = quirks[V]
			var/mob/living/carbon/human/species_holder = user
			var/species_id = istype(species_holder) ? species_holder.dna?.species?.id : null
			if(species_id && !quirk_allowed_for_species(Q, species_id))
				to_chat(to_chat_target || user, span_warning("Your perk '[V]' doesn't suit your body, so it has been skipped."))
				continue
			if(job && !job_in_factions(job, initial(Q.faction_lock)))
				to_chat(to_chat_target || user, span_warning("Your perk '[V]' is reserved for [faction_lock_text(initial(Q.faction_lock))] roles, so it has been skipped."))
				continue
			var/conflict = find_conflict(applied, V)
			if(conflict)
				to_chat(to_chat_target || user, span_warning("Your perk '[V]' clashes with '[conflict]', so it has been skipped."))
				continue
			if(!prereqs_met(my_quirks, V))
				to_chat(to_chat_target || user, span_warning("Your perk '[V]' needs [prereq_text(V)], so it has been skipped."))
				continue
			applied += V
			user.add_quirk(Q, spawn_effects)
		else
			log_admin("Invalid quirk \"[V]\" in client [cli.ckey] preferences")
			if(to_chat_target || user)
				to_chat(to_chat_target || user, span_boldwarning("Your quirk '[V]' no longer exists and has been removed from your character. Please reconfigure your quirks in the character menu."))
			cli.prefs.all_quirks -= V
			badquirk = TRUE
	if(badquirk)
		cli.prefs.save_character()
	if (!silent && LAZYLEN(cut))
		to_chat(to_chat_target || user, span_boldwarning("Some quirks have been cut from your character because of these quirks conflicting with your job assignment: [english_list(cut)]."))

/// Returns the name of a quirk the user already has that conflicts with quirk_path, or null. Used by sources that bypass chargen, like skill books.
/datum/controller/subsystem/processing/quirks/proc/get_conflicting_quirk(mob/living/user, quirk_path)
	var/name = quirk_names_by_path[quirk_path]
	if(!name)
		return null
	for(var/list/group in quirk_blacklist)
		if(!(name in group))
			continue
		for(var/other in group)
			if(other == name)
				continue
			var/other_path = quirks[other]
			if(other_path && user.has_quirk(other_path))
				return other
	return null

/// Returns the name of a quirk in the owned name list that conflicts with name through quirk_blacklist, or null. ignore is a name to skip, e.g. the rank being replaced
/datum/controller/subsystem/processing/quirks/proc/find_conflict(list/owned, name, ignore)
	for(var/list/group in quirk_blacklist)
		if(!(name in group))
			continue
		for(var/other in owned)
			if(other != name && other != ignore && (other in group))
				return other
	return null

/// TRUE if the owned name list holds the named quirk or any higher rank of its family
/datum/controller/subsystem/processing/quirks/proc/owns_rank(list/owned, name)
	if(name in owned)
		return TRUE
	for(var/held in owned)
		var/cur = held
		for(var/guard in 1 to 10)
			var/datum/quirk/Q = quirks[cur]
			cur = Q ? initial(Q.requires_quirk) : null
			if(!cur)
				break
			if(cur == name)
				return TRUE
	return FALSE

/// The names that would unlock the named quirk through prereq_names; empty if it has none
/datum/controller/subsystem/processing/quirks/proc/prereq_list(name)
	var/datum/quirk/Q = quirks[name]
	var/raw = Q ? initial(Q.prereq_names) : null
	return raw ? splittext(raw, "|") : list()

/// TRUE if the owned name list satisfies the named quirk's prerequisites (it has none, or holds any one of them or a higher rank)
/datum/controller/subsystem/processing/quirks/proc/prereqs_met(list/owned, name)
	var/list/need = prereq_list(name)
	if(!length(need))
		return TRUE
	for(var/req in need)
		if(owns_rank(owned, req))
			return TRUE
	return FALSE

/// Human-readable prerequisite text, e.g. "Brawler II or Blademaster II"
/datum/controller/subsystem/processing/quirks/proc/prereq_text(name)
	return english_list(prereq_list(name), and_text = " or ", comma_text = ", ", final_comma_text = ", or ")

/// Name of an owned quirk that would lose its prerequisites if the named one were dropped or replaced by lower, or null
/datum/controller/subsystem/processing/quirks/proc/prereq_dependent(list/owned, name, replacement)
	var/list/after = owned - name
	if(replacement)
		after += replacement
	for(var/other in after)
		if(!prereqs_met(after, other))
			return other
	return null

/// TRUE if the job belongs to any of the "|"-separated factions in lock; a null lock accepts every job
/datum/controller/subsystem/processing/quirks/proc/job_in_factions(datum/job/job, lock)
	if(!lock)
		return TRUE
	if(!job)
		return FALSE
	var/list/allowed = splittext(lock, "|")
	if(islist(job.faction))
		for(var/f in job.faction)
			if(f in allowed)
				return TRUE
		return FALSE
	return (job.faction in allowed)

/// TRUE if any job the preferences ask for (at any priority) belongs to the lock's factions
/datum/controller/subsystem/processing/quirks/proc/prefs_in_factions(datum/preferences/prefs, lock)
	if(!lock)
		return TRUE
	for(var/title in prefs.job_preferences)
		if(!prefs.job_preferences[title])
			continue
		if(job_in_factions(SSjob.GetJob(title), lock))
			return TRUE
	return FALSE

/// Display text for a faction lock, e.g. "Legion"
/datum/controller/subsystem/processing/quirks/proc/faction_lock_text(lock)
	return GLOB.perk_faction_tabs[lock] || lock

/datum/controller/subsystem/processing/quirks/proc/quirk_path_by_name(name)
	return quirks[name]

/datum/controller/subsystem/processing/quirks/proc/quirk_is_trait_by_name(name)
	var/datum/quirk/path = quirks[name]
	if(!path)
		return FALSE
	return initial(path.is_trait)

/datum/controller/subsystem/processing/quirks/proc/quirk_points_by_name(name)
	return quirk_points[name]

/datum/controller/subsystem/processing/quirks/proc/quirk_name_by_path(path)
	return quirk_names_by_path[path]

/datum/controller/subsystem/processing/quirks/proc/total_points(list/quirk_names)
	. = 0
	for(var/i in quirk_names)
		. += quirk_points_by_name(i)

/datum/controller/subsystem/processing/quirks/proc/filter_quirks(list/our_quirks, list/blacklisted_quirks)
	var/list/cut = list()
	var/list/banned_names = list()
	var/pointscut = 0
	for(var/i in blacklisted_quirks)
		var/name = quirk_name_by_path(i)
		if(name)
			banned_names += name
	var/list/blacklisted = our_quirks & banned_names
	if(length(blacklisted))
		for(var/i in blacklisted)
			our_quirks -= i
			cut += i
			pointscut += quirk_points_by_name(i)
	if (pointscut != 0)
		for (var/i in shuffle(our_quirks))
			if (quirk_points_by_name(i) < pointscut || (pointscut < 0) ? quirk_points_by_name(i) <= 0 : quirk_points_by_name(i) >= 0)
				continue
			else
				our_quirks -= i
				cut += i
				pointscut += quirk_points_by_name(i)
			if (pointscut >= 0)
				break
	/*	//Code to automatically reduce positive quirks until balance is even.
	var/points_used = total_points(our_quirks)
	if(points_used > 0)
		//they owe us points, let's collect.
		for(var/i in our_quirks)
			var/points = quirk_points_by_name(i)
			if(points > 0)
				cut += i
				our_quirks -= i
				points_used -= points
			if(points_used <= 0)
				break
	*/

	//Nah, let's null all non-neutrals out.
	if (pointscut < 0)// only if the pointscutting didn't work.
		if(cut.len)
			for(var/i in our_quirks)
				if(quirk_points_by_name(i) != 0)
					//cut += i		-- Commented out: Only show the ones that triggered the quirk purge.
					our_quirks -= i

	return cut
