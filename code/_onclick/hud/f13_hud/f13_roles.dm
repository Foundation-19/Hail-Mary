// Changing what a player is from their page: a ghost, back in the lobby, or any job of the map in a new body or the one they have.
#ifdef F13_HUD_V13

/datum/f13_window/staff/player
	/// Whether a job is given to them in a new body, or in the one they have
	var/new_body = TRUE
	/// Whether the body they leave goes with everything on it
	var/clear_body = FALSE
	/// What happens to what they have on them if they keep their body: "keep", "drop" or "delete"
	var/belongings = "delete"
	/// Whether they get the loadout of their character on top of the job's equipment
	var/with_loadout = TRUE
	/// Where they end up: "start", "here" or "me". Null is where that body would be expected.
	var/arrive

/// What they are now, as a word for set_state()
/datum/f13_window/staff/player/proc/get_state(mob/M)
	if(isnewplayer(M))
		return "lobby"
	return isobserver(M) ? "ghost" : "body"

/datum/f13_window/staff/player/proc/keeps_body(mob/M)
	return !new_body && ishuman(M)

/// Whether a job comes with its equipment, which it doesn't if they keep what they carry
/datum/f13_window/staff/player/proc/gets_gear(mob/M)
	return !keeps_body(M) || belongings != "keep"

/datum/f13_window/staff/player/proc/get_arrival(mob/M)
	if(arrive == "me" && M != terminal.owner.mob)
		return "me"
	if(!isnewplayer(M) && (arrive == "here" || (isnull(arrive) && keeps_body(M))))
		return "here"
	return "start"

/// Buttons of which one is chosen. Each is a name and what it stands for.
/datum/f13_window/staff/player/proc/choices(text, setting, list/ways, chosen)
	var/list/chips = list()
	for(var/way in ways)
		var/list/chip = f13_item(way, "role_option", list(setting, ways[way]))
		chip["on"] = (ways[way] == chosen)
		chips += list(chip)
	buttons(text, chips)

/datum/f13_window/staff/player/proc/put_roles(mob/M)
	if(!M.client)
		card("player/state", "ROLE")
		say("They have to be connected to be given another role.")
		return
	var/searching = length(terminal.query)
	if(!searching)
		put_states(M)
	if(!check_rights_for(terminal.owner, R_SPAWN))
		return
	if(!SSticker.IsRoundInProgress())
		card("player/jobs")
		say("Jobs can be given once the round is going.")
		return
	if(!searching)
		put_role_options(M)
	put_jobs(M)

/datum/f13_window/staff/player/proc/put_states(mob/M)
	card("player/state", "STATE")
	var/state = get_state(M)
	var/list/chips = list()
	var/list/ways = list()
	if(M.f13_body())
		ways["IN THEIR BODY"] = "body"
	if(state != "lobby" || SSticker.HasRoundStarted())
		ways["GHOST"] = "ghost"
	ways["LOBBY"] = "lobby"
	for(var/way in ways)
		var/list/chip = f13_item(way, "state", ways[way])
		if(ways[way] == state)
			chip["on"] = TRUE
		else if(state == "body")
			chip["ask"] = (ways[way] == "ghost") ? "Make [M.name] a ghost? They can go back into their body." : "Send [M.name] to the lobby? Their body stays behind."
		chips += list(chip)
	buttons("Make them", chips)

/datum/f13_window/staff/player/proc/put_role_options(mob/M)
	card("player/how", "HOW THEY GET A JOB")
	var/keeps = keeps_body(M)
	if(ishuman(M))
		choices("Body", "new_body", list("NEW" = TRUE, "THE ONE THEY HAVE" = FALSE), !keeps)
	if(keeps)
		choices("What they carry", "belongings", list("DELETE" = "delete", "DROP" = "drop", "KEEP" = "keep"), belongings)
	else if(M.f13_body())
		choices("Old body", "clear_body", list("LEAVE" = FALSE, "DELETE" = TRUE), clear_body)
	if(gets_gear(M))
		choices("Their loadout", "with_loadout", list("GIVE" = TRUE, "LEAVE OUT" = FALSE), with_loadout)
	var/list/places = list("JOB'S START" = "start")
	if(!isnewplayer(M))
		places["WHERE THEY ARE"] = "here"
	if(M != terminal.owner.mob)
		places["NEXT TO ME"] = "me"
	if(length(places) > 1)
		choices("Arrives at", "arrive", places, get_arrival(M))
	if(!keeps)
		say("A new body is the character they have set up.")
	else if(belongings == "keep")
		say("They get no equipment, but their ID is changed.")

/// Every job there is, in groups that open. What the map left out is at the end.
/datum/f13_window/staff/player/proc/put_jobs(mob/M)
	var/searching = length(terminal.query)
	var/list/groups = list()
	var/list/elsewhere = list()
	var/list/seen = list()
	for(var/category in GLOB.position_categories)
		for(var/title in GLOB.position_categories[category]["jobs"])
			var/datum/job/job = SSjob.name_occupations[title]
			if(!job || seen[job.title])
				continue
			seen[job.title] = TRUE
			if(job.left_out())
				elsewhere += job
			else
				LAZYADD(groups[category], job)
	for(var/datum/job/job as anything in SSjob.occupations)
		if(!seen[job.title])
			seen[job.title] = TRUE
			if(job.left_out())
				elsewhere += job
			else
				LAZYADD(groups["Other"], job)
	if(length(elsewhere))
		groups["Not on this map"] = elsewhere
	var/found = FALSE
	for(var/name in groups)
		var/list/rows = list()
		for(var/datum/job/job as anything in groups[name])
			if(sought("[job.title] [name]"))
				rows += job
		if(!length(rows))
			continue
		found = TRUE
		if(!card("player/jobs/[name]", uppertext(name), length(rows), open = FALSE) && !searching)
			continue
		for(var/datum/job/job as anything in rows)
			var/list/item = f13_item(job.title, "job", job.title)
			item["right"] = (job.total_positions == -1) ? "[job.current_positions] in" : "[job.current_positions]/[job.total_positions]"
			if(job.title in GLOB.command_positions)
				item["color"] = F13_AMBER
			item["on"] = (isliving(M) && M.mind?.assigned_role == job.title)
			item["ask"] = describe_job(M, job)
			put(item)
	if(!found)
		card("none")
		say("No job is called that.")

/// What giving them a job is going to do, as a question
/datum/f13_window/staff/player/proc/describe_job(mob/M, datum/job/job)
	var/list/told = list()
	if(keeps_body(M))
		told += "Make [M.name] a [job.title] in the body they have?"
		if(belongings != "keep")
			told += (belongings == "drop") ? "They drop everything they carry." : "Everything they carry is deleted."
	else
		told += "Put [M.key || M.name] in a new body as a [job.title]?"
		if(M.f13_body())
			told += clear_body ? "Their old body is deleted." : "Their old body stays behind."
	if(gets_gear(M))
		told += with_loadout ? "They get the job's equipment and their loadout." : "They get the job's equipment, without their loadout."
	return told.Join(" ")

/datum/f13_window/staff/player/proc/act_role(action, arg)
	switch(action)
		if("state")
			INVOKE_ASYNC(src, PROC_REF(set_state), arg)
		if("job")
			INVOKE_ASYNC(src, PROC_REF(give_job), arg)
		if("role_option")
			switch(arg[1])
				if("new_body")
					new_body = arg[2]
				if("clear_body")
					clear_body = arg[2]
				if("with_loadout")
					with_loadout = arg[2]
				if("belongings")
					belongings = arg[2]
				if("arrive")
					arrive = arg[2]
		else
			return FALSE
	return TRUE

/// Goes on with who they are now, and lets the other admins know
/// * admin - who did it. Not usr, which is gone if they did it to themselves
/// * was - key_name() of who they were, as that can be gone
/datum/f13_window/staff/player/proc/changed_role(client/admin, mob/now, was, what)
	log_admin("[key_name(admin)] made [was] [what].")
	message_admins(span_adminnotice("[key_name_admin(admin)] made [was] [what]. [ADMIN_PP(now)] [ADMIN_FLW(now)]"))
	admin_ticket_log(now, "[key_name_admin(admin)] made them [what].")
	if(!QDELETED(src))
		about(now)
		done()

/datum/f13_window/staff/player/proc/set_state(state)
	var/mob/M = get_subject()
	if(!M?.client || state == get_state(M) || !check_rights_for(terminal.owner, R_ADMIN))
		return
	var/client/admin = terminal.owner
	var/was = key_name(M)
	var/mob/now
	switch(state)
		if("ghost")
			if(isnewplayer(M))
				var/mob/dead/new_player/waiting = M
				now = waiting.become_observer()
			else
				now = M.ghostize(TRUE, TRUE)
		if("lobby")
			now = M.f13_to_lobby()
		if("body")
			var/mob/dead/observer/ghost = M
			var/mob/living/body = M.f13_body()
			if(body && istype(ghost))
				ghost.can_reenter_corpse = TRUE
				if(ghost.reenter_corpse())
					now = body
	if(QDELETED(now))
		to_chat(admin, span_warning("[was] can't be moved out of where they are."))
		return
	var/static/list/called = list("ghost" = "a ghost", "lobby" = "go back to the lobby", "body" = "go back into their body")
	changed_role(admin, now, was, called[state])

/datum/f13_window/staff/player/proc/give_job(title)
	var/mob/M = get_subject()
	var/client/player = M?.client
	var/client/admin = terminal?.owner
	var/datum/job/job = SSjob.name_occupations[title]
	if(!player || !job || !SSticker.IsRoundInProgress() || !check_rights_for(terminal.owner, R_SPAWN))
		return
	var/keeps = keeps_body(M)
	var/clear = clear_body
	var/carried = belongings
	var/loadout = with_loadout
	var/turf/place
	switch(get_arrival(M))
		if("here")
			place = get_turf(M)
		if("me")
			place = get_turf(terminal.owner.mob)
	if(jobban_isbanned(M, job.title))
		terminal?.agreed_until = 0 // what they agreed to didn't say this
		if(!f13_confirm(usr, "[M.key] is banned from being a [job.title]. Make them one anyway?", "Job ban"))
			return
	if(QDELETED(player) || QDELETED(M) || player.mob != M)
		return
	var/was = key_name(M)
	var/mob/now
	if(keeps)
		var/mob/living/carbon/human/H = M
		H.f13_change_job(job, carried, place, loadout)
		now = H
	else
		now = f13_spawn_as(player, job, place, clear, loadout)
	if(QDELETED(now))
		to_chat(admin, span_warning("[was] can't be moved out of where they are."))
		return
	changed_role(admin, now, was, "a [job.title][keeps ? "" : " in a new body"]")

/// The body they are in or left behind, if nobody else is in it now
/mob/proc/f13_body()
	if(isliving(src))
		return src
	var/mob/living/body = mind?.current
	if(!isliving(body) || QDELETED(body) || (body.key && body.key[1] != "@")) // an admin who left theirs for a moment has an @
		return
	return body

/// Whether the map goes without this one
/datum/job/proc/left_out()
	var/datum/map_config/map = SSmapping?.config
	if(!length(map?.removed_jobs))
		return FALSE
	return (title in map.removed_jobs) || (("#all#" in map.removed_jobs) && length(map.added_jobs) && !(title in map.added_jobs))

/// Sends whoever plays this back to the lobby. Returns who they are there, or null if they can't leave.
/mob/proc/f13_to_lobby()
	var/mob/leaving = src
	if(isliving(src))
		leaving = ghostize(TRUE, TRUE)
		if(!leaving)
			return
	var/mob/dead/new_player/waiting = new
	waiting.ckey = leaving.ckey
	qdel(leaving)
	return waiting

/// Puts a player in a new body of the character they have set up, as a job. Doesn't look at whether they could have joined as it.
/// Returns who they are then, or null if they can't leave what they are in.
/// * place - null for where the job starts
/// * clear_old - whether the body they had goes, with everything on it
/// * loadout - whether they get their loadout too
/proc/f13_spawn_as(client/player, datum/job/job, turf/place, clear_old = FALSE, loadout = TRUE)
	var/mob/old = player.mob
	var/mob/living/body = old.f13_body()
	var/mob/living/character = old.make_character(place || (length(GLOB.newplayer_start) ? pick(GLOB.newplayer_start) : get_turf(old)))
	if(!character)
		return
	if(isliving(old))
		old = old.ghostize(FALSE, TRUE)
		if(!old)
			qdel(character)
			return
	if(isnewplayer(old))
		var/mob/dead/new_player/waiting = old
		waiting.close_spawn_windows()
		SSticker.queued_players -= waiting
		QDEL_NULL(waiting.mind)
	old.transfer_ckey(character, FALSE)
	qdel(old)
	if(QDELETED(player) || player.mob != character)
		qdel(character)
		return
	character.stop_sound_channel(CHANNEL_LOBBYMUSIC)
	if(!character.mind)
		character.mind_initialize()
	if(clear_old && !QDELETED(body))
		SSjob.FreeRole(body.mind?.assigned_role)
		for(var/datum/data/record/record as anything in GLOB.data_core.medical + GLOB.data_core.security + GLOB.data_core.general)
			if(record.fields["name"] == body.real_name)
				qdel(record)
		qdel(body)

	character.mind.late_joiner = TRUE
	character.mind.original_character = character
	job.current_positions++
	var/mob/equipped = SSjob.EquipRank(character, job.title, TRUE, loadout)
	if(isliving(equipped)) // becoming a machine makes another body
		character = equipped
	if(place)
		character.forceMove(place)
	else if(!job.override_latejoin_spawn(character))
		SSjob.SendToLateJoin(character)
	character.update_parallax_teleport()
	job.standard_assign_skills(character.mind)
	SSticker.minds |= character.mind

	if(ishuman(character) && character.client)
		GLOB.data_core.manifest_inject(character, character.client, character.client.prefs)
		character.client.prefs.post_copy_to(character)
		if(CONFIG_GET(flag/roundstart_traits))
			SSquirks.AssignQuirks(character, character.client, TRUE, FALSE, job, FALSE)
	GLOB.joined_player_list |= character.ckey
	GLOB.latejoiners |= character
	log_manifest(character.mind.key, character.mind, character, latejoin = TRUE)
	return character

/// Takes away what came with the job they have: its place, factions, SPECIAL and what it taught them
/mob/living/carbon/human/proc/f13_leave_job()
	disable_loadout_select()
	for(var/trait in status_traits)
		for(var/source in status_traits[trait])
			if(istype(source, /datum/outfit))
				REMOVE_TRAIT(src, trait, source)
	var/static/list/taught = list(TRAIT_CHEMWHIZ = "chemwhiz", TRAIT_PA_WEAR = "pa_wear", TRAIT_GUNSMITH_ONE = "gunsmith_one", TRAIT_GUNSMITH_TWO = "gunsmith_two", TRAIT_GUNSMITH_THREE = "gunsmith_three", TRAIT_GUNSMITH_FOUR = "gunsmith_four")
	for(var/trait in taught)
		REMOVE_TRAIT(src, trait, taught[trait])
	var/datum/job/old = SSjob.GetJob(mind?.assigned_role || job)
	if(!old)
		return
	SSjob.FreeRole(old.title)
	for(var/trait in old.mind_traits)
		REMOVE_TRAIT(mind, trait, JOB_TRAIT)
	faction -= old.faction
	social_faction = null
	f13_shift_special(old.modify_special, -1)

/mob/living/carbon/human/proc/f13_shift_special(list/by, way = 1)
	for(var/stat in by)
		vars[stat] = clamp(vars[stat] + by[stat] * way, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)

/// Gives them another job in the same body
/// * carried - what happens to what they have on them: "keep", "drop" or "delete". They only get equipment if they don't keep it.
/// * place - null for where the job starts
/// * loadout - whether they get their loadout with that equipment
/mob/living/carbon/human/proc/f13_change_job(datum/job/new_job, carried = "delete", turf/place, loadout = TRUE)
	if(!mind)
		mind_initialize()
	f13_leave_job()
	switch(carried)
		if("drop")
			unequip_everything()
		if("delete")
			for(var/obj/item/thing in get_equipped_items(TRUE) + held_items)
				qdel(thing)
	new_job.current_positions++
	if(carried == "keep")
		job = new_job.title
		mind.assigned_role = new_job.title
		f13_shift_special(new_job.modify_special)
		faction |= new_job.faction
		social_faction = new_job.social_faction
		if(new_job.outfit)
			var/datum/outfit/outfit = new new_job.outfit // what it teaches comes with it
			outfit.pre_equip(src, FALSE, client)
			outfit.post_equip(src, FALSE, client)
		var/obj/item/card/id/card = wear_id?.GetID()
		if(card && card.assignment != new_job.title)
			card.access = new_job.get_access()
			card.assignment = new_job.title
			card.update_label()
			sec_hud_set_ID()
		new_job.after_spawn(src, src, TRUE)
		to_chat(src, "<b>You are now the [new_job.title].</b>")
	else
		SSjob.EquipRank(src, new_job.title, TRUE, loadout)
	new_job.standard_assign_skills(mind)
	GLOB.data_core.manifest_modify(real_name, new_job.title)
	if(place != get_turf(src))
		buckled?.unbuckle_mob(src, TRUE)
		if(place)
			forceMove(place)
		else if(!new_job.override_latejoin_spawn(src))
			SSjob.SendToLateJoin(src)
		update_parallax_teleport()

#endif
