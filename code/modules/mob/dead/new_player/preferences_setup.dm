
	//The mob should have a gender you want before running this proc. Will run fine without H
/datum/preferences/proc/random_character(gender_override)
	if(gender_override)
		gender = gender_override
	else
		gender = MALE
	underwear = "Boxers"
	undie_color = random_clothing_dye()
	undershirt = "Shirt - Short Sleeved"
	shirt_color = random_clothing_dye()
	socks = "Short"
	socks_color = random_clothing_dye()
	use_custom_skin_tone = FALSE
	skin_tone = pick("latino", "mediterranean")
	hair_style = pick("Trimmed", "Fade (Low)")
	facial_hair_style = pick("Beard (5 o\'Clock)", "Beard (3 o\'Clock)")
	hair_color = random_hair_shade()
	facial_hair_color = random_hair_shade()
	left_eye_color = random_dark_shade()
	right_eye_color = random_dark_shade()
	age = (rand(20, 25))


/// Shows the character next to the window of character setup
/// * worn - what to dress them in, for somewhere else that shows them: a "job", a "kit" that job can pick from, and whether their "loadout" is on. Returns what they look like then.
/datum/preferences/proc/update_preview_icon(current_tab, list/worn)
	var/equip_job = TRUE
	switch(current_tab)
		if(APPEARANCE_TAB)
			equip_job = FALSE
		if(ERP_TAB)
			equip_job = FALSE
	// Determine what job is marked as 'High' priority, and dress them up as such.
	var/datum/job/previewJob = worn ? worn["job"] : get_highest_job()

	if(previewJob)
		// Silicons only need a very basic preview since there is no customization for them.
		if(istype(previewJob,/datum/job/ai))
			var/image/core = image('icons/mob/ai.dmi', icon_state = resolve_ai_icon(preferred_ai_core_display), dir = SOUTH)
			if(worn)
				return core
			parent.show_character_previews(core)
			return
		if(istype(previewJob,/datum/job/cyborg))
			var/image/robot = image('icons/mob/robots.dmi', icon_state = "robot", dir = SOUTH)
			if(worn)
				return robot
			parent.show_character_previews(robot)
			return

	// Set up the dummy for its photoshoot
	var/mob/living/carbon/human/dummy/mannequin = generate_or_wait_for_human_dummy(DUMMY_HUMAN_SLOT_PREFERENCES)
	
	// ALWAYS CLEAR EVERYTHING FIRST - regardless of tab
	mannequin.cut_overlays()
	
	// Strip all equipment from previous character/preview
	for(var/obj/item/I in mannequin.get_all_gear())
		mannequin.dropItemToGround(I, TRUE)
		qdel(I)
	mannequin.delete_equipment()
	
	// Apply the Dummy's preview background first so we properly layer everything else on top of it.
	if(!worn)
		mannequin.add_overlay(mutable_appearance('icons/ui/backgrounds.dmi', bgstate, layer = SPACE_LAYER))
	
	if(worn)
		copy_to(mannequin, initial_spawn = TRUE)
		mannequin.job = previewJob?.title
		var/loadout = worn["loadout"] && parent?.mob?.client
		if(loadout && !previewJob?.dresscodecompliant) // in the order of AssignRole()
			SSjob.equip_loadout(parent.mob, mannequin, FALSE, bypass_prereqs = !previewJob, can_drop = FALSE)
		previewJob?.equip(mannequin, TRUE, preference_source = parent)
		if(loadout && previewJob?.dresscodecompliant)
			SSjob.equip_loadout(parent.mob, mannequin, FALSE, can_drop = FALSE)
		if(worn["kit"])
			mannequin.change_into(worn["kit"], parent)
	else if(current_tab == LOADOUT_TAB)
		// For loadout tab: apply appearance WITHOUT job equipment, then add loadout
		copy_to(mannequin, initial_spawn = FALSE)
		
		// Equip ONLY loadout items
		SSjob.equip_loadout(parent.mob, mannequin, FALSE, bypass_prereqs = TRUE, can_drop = FALSE)
	else
		// For other tabs: apply full character with job equipment
		copy_to(mannequin, initial_spawn = TRUE)
		if(previewJob && equip_job)
			mannequin.job = previewJob.title
			previewJob.equip(mannequin, TRUE, preference_source = parent)

	mannequin.regenerate_icons()

	COMPILE_OVERLAYS(mannequin)
	if(worn)
		. = new /mutable_appearance(mannequin)
	else
		parent.show_character_previews(new /mutable_appearance(mannequin))
	unset_busy_human_dummy(DUMMY_HUMAN_SLOT_PREFERENCES)

/datum/preferences/proc/get_highest_job()
	var/highest_pref = 0
	var/datum/job/highest_job
	for(var/job in job_preferences)
		if(job_preferences["[job]"] > highest_pref)
			highest_job = SSjob.GetJob(job)
			highest_pref = job_preferences["[job]"]
	return highest_job
