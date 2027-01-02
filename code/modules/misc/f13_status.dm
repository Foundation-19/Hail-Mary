/mob
	var/status = "none"
	var/list/allow_recipes = list()

GLOBAL_LIST_EMPTY(human_status)

proc/get_status_datum(status)
	if(!GLOB.human_status[status])
		return null
	return GLOB.human_status[status]

proc/remove_everyone_from_status(status)
	var/datum/status/S = get_status_datum(status)
	if(!S)
		return 0
	for(var/mob/M in world)
		if(M.status == S.id)
			M.set_status("none")

proc/get_mobs_by_status(status)
	. = list()
	var/datum/status/S = get_status_datum(status)
	if(!S)
		return .
	for(var/mob/M in world)
		if(M.status == S.id)
			. += M


/datum/status
	var/name = "UNKNOWN"
	var/id = "none"

	var/desc = ""

	var/welcome_text = ""

	var/verbs = list()

	var/change_faction = 1

	var/purge_faction = null

	var/list/can_invite_to = new()

	var/can_invite_to_himself = 0

	var/color = "#171717"

	var/craft_recipes = list()

	var/flag = null

/datum/status/New()
	..()
	if(can_invite_to_himself)
		can_invite_to += "[name]"
	if(id != "none")
		verbs += /mob/proc/leave_faction
	if(can_invite_to.len)
		verbs += /mob/proc/convert_to_status

mob/proc/set_status(status)
	var/datum/status/S = get_status_datum(status)
	var/datum/status/last_S = get_status_datum(src.status)
	if(!S)
		return 0
	if(last_S)
		src.verbs -= last_S.verbs
		src.allow_recipes -= last_S.craft_recipes



	src.status = S.id
	var/text
	text += "<span class='notice'>Now you are <span style='color: [S.color];'>[S.name]</span>.</span>"
	if(S.welcome_text)
		text += "<br>[S.welcome_text]"
	to_chat(src, text)
	src.verbs += S.verbs
	src.allow_recipes += S.craft_recipes
	if(S.purge_faction != null)
		src.set_faction(S.purge_faction)

	return 1

/mob/proc/leave_faction()
	set name = "Leave Faction"
	set category = "Faction"
	if(status == "none" || f13_open(src, "faction"))
		return
	if(f13_confirm(src, "Are you sure you want to leave?", "Leave faction"))
		quit_faction()

/mob/proc/quit_faction()
	if(status == "none")
		return
	if(jobban_isbanned(src, "labor"))
		to_chat(src, span_warning("You are on corrections!"))
		return
	set_status("none")


/mob/proc/convert_to_status()
	set name = "Invite To"
	set category = "Faction"
	if(f13_open(src, "faction"))
		return
	var/mob/M = f13_ask_list(src, "Who do you want to invite?", "Invite", faction_targets())
	var/new_status = M && f13_ask_list(src, "What will they be?", "Invite", get_can_invite_status())
	if(new_status)
		invite_to_faction(M, new_status)

/// People in view who can be asked to join us
/mob/proc/faction_targets()
	. = list()
	for(var/mob/M in oview(src))
		if(M.mind && M.client && !isobserver(M))
			. += M

/mob/proc/invite_to_faction(mob/M, new_status)
	if(!(M in faction_targets()) || M.status == new_status || !(new_status in get_can_invite_status()))
		return
	M.invite("faction", "[src] invites you to be [new_status].", CALLBACK(M, PROC_REF(join_faction), src, new_status), CALLBACK(M, PROC_REF(refuse_faction), src))
	to_chat(src, span_notice("You invite [M] to be [new_status]."))

/mob/proc/join_faction(mob/recruiter, new_status)
	if(QDELETED(recruiter))
		return
	to_chat(recruiter, span_notice("[src] accepted the offer to join a faction."))
	var/datum/status/S = get_status_datum(new_status)
	if(S?.change_faction && social_faction != recruiter.social_faction)
		set_faction(recruiter.social_faction)
		var/datum/f13_faction/F = get_faction_datum(recruiter.social_faction)
		if(F)
			to_chat(src, span_notice("You have joined the <span style='color: [F.color];'>[F.name]</span> faction."))
			if(F.welcome_text)
				to_chat(src, "<br>[F.welcome_text]")
	set_status(new_status)

/mob/proc/refuse_faction(mob/recruiter)
	if(!QDELETED(recruiter))
		to_chat(recruiter, span_warning("[src] refused the offer to join a faction."))

/mob/proc/get_can_invite_status()
	var/datum/status/S = get_status_datum(status)
	return S ? S.can_invite_to : list()

//***Status***

/datum/status/recruit
	name = "Recruit"
	id = "recruit"
	change_faction = 1

/datum/status/prime
	name = "Prime"
	id = "prime"
	change_faction = 1
	color = "#A6423B"

/datum/status/decanus
	name = "Decanus"
	id = "decanus"
	change_faction = 1
	can_invite_to = list("recruit", "prime")
	color = "#A6423B"

/datum/status/vexillarius
	name = "Vexillarius"
	id = "vexillarius"
	change_faction = 1
	can_invite_to = list("recruit", "prime", "decanus")
//	craft_recipes = list(/datum/table_recipe/legion_vex_armor, /datum/table_recipe/legion_vex_helm)
	color = "#983C36"

/datum/status/centurion
	name = "Centurion"
	id = "centurion"
	change_faction = 1
	can_invite_to = list("recruit", "prime", "decanus", "vexillarius")
//	craft_recipes = list(/datum/table_recipe/legion_cent_armor, /datum/table_recipe/legion_cent_helm)
	color = "#8D3731"

/datum/status/legate
	name = "Legate"
	id = "legate"
	change_faction = 1
	can_invite_to = list("recruit", "prime", "decanus", "vexillarius", "centurion")
//	craft_recipes = list(/datum/table_recipe/legion_legat_armor, /datum/table_recipe/legion_legat_helm, /datum/table_recipe/legion_legat_gloves, /datum/table_recipe/legion_legat_shoes)
	color = "#7A302A"

/datum/status/vranger
	name = "Veteran Ranger"
	id = "vranger"
	change_faction = 1
	color = "#020070"

/datum/status/ncr_general
	name = "General"
	id = "ncr_general"
	change_faction = 1
	can_invite_to = list("recruit", "trooper", "ncr_sergeant")
	color = "#02005C"

/datum/status/ncr_sergeant
	name = "Sergeant"
	id = "ncr_sergeant"
	change_faction = 1
	color = "#02005C"

/datum/status/trooper
	name = "Trooper"
	id = "trooper"
	change_faction = 1
	color = "#02005C"

/datum/status/elite_trooper
	name = "Elite Trooper"
	id = "etrooper"
	change_faction = 1
	color = "#02005C"

/datum/status/raider
	name = "Raider"
	id = "raider"
	purge_faction = "raiders"
	color = "#FF0000"

/datum/status/gangleader
	name = "Gang Leader"
	id = "gangleader"
	purge_faction = "raiders"
	can_invite_to = list("raider")
	color = "#FF0000"

//	craft_recipes = list(/datum/table_recipe/raider_yankee_armor, /datum/table_recipe/raider_supafly_armor, /datum/table_recipe/raider_supafly_helmet, /datum/table_recipe/raider_yankee_helmet)

/datum/status/neutral
	name = "Neutral"
	id = "none"
	purge_faction = "none"

/datum/status/member
	name = "Member"
	id = "member"
	change_faction = 1

/datum/status/sheriff
	name = "Sheriff"
	id = "sheriff"
	can_invite_to = list("member")
	purge_faction = "city"
	color = "#704200"

/datum/status/mayor
	name = "Mayor"
	id = "mayor"
	can_invite_to = list("member", "sheriff")
	purge_faction = "city"
	color = "#704200"

/datum/status/overseer
	name = "Overseer"
	id = "overseer"
	can_invite_to = list("member")
	purge_faction = "vault"
	color = "#00491A"

//Acolytes

/datum/status/atom_master
	name = "Master"
	id = "master_atom"
	can_invite_to = list("hand_atom", "priest_atom")
	purge_faction = "acolytes"
	color = "#4fa102"

/datum/status/atom_hand
	name = "Hand"
	id = "hand_atom"
	purge_faction = "acolytes"
	color = "#438702"

/datum/status/atom_priest
	name = "Priest"
	id = "priest_atom"
	purge_faction = "acolytes"
	color = "#306300"

//Vault

/datum/status/overseer
	name = "Overmare"
	id = "overseer"
	can_invite_to = list("dweller")
	purge_faction = "vault"
	color = "#005A20"

/datum/status/dweller
	name = "Stable Dweller"
	id = "dweller"
	purge_faction = "vault"
	color = "#005A20"

//Enclave

/datum/status/colonel
	name = "Colonel"
	id = "colonel"
	can_invite_to = list("enclave_sergeant", "private", "volunteer")
	purge_faction = "enclave"
	color = "#000"

/datum/status/enclave_sergeant
	name = "Sergeant"
	id = "enclave_sergeant"
	purge_faction = "enclave"
	color = "#000"

/datum/status/private
	name = "Private"
	id = "private"
	purge_faction = "enclave"
	color = "#000"

/datum/status/volunteer
	name = "Volunteer"
	id = "volunteer"
	purge_faction = "enclave"
	color = "#000"

//Brotherhood

/datum/status/elder
	name = "Elder"
	id = "elder"
	can_invite_to = list("paladin", "knight", "scriber", "initiate")
	purge_faction = "bs"
	color = "#13306d"

/datum/status/paladin
	name = "Paladin"
	id = "paladin"
	purge_faction = "bs"
	color = "#13306d"

/datum/status/knight
	name = "Knight"
	id = "knight"
	purge_faction = "bs"
	color = "#13306d"

/datum/status/scriber
	name = "Scriber"
	id = "scriber"
	purge_faction = "bs"
	color = "#13306d"

/datum/status/initiate
	name = "Initiate"
	id = "initiate"
	purge_faction = "bs"
	color = "#13306d"

// FOA
/datum/status/follower
	name = "Follower"
	id = "follower"
	purge_faction = "followers"
	color = "#000"

// FOB
/datum/status/overseer
	name = "Overmare"
	id = "overseer"
	can_invite_to = list("dweller")
	purge_faction = "vault"
	color = "#005A20"

/datum/status/dweller
	name = "Stable Dweller"
	id = "dweller"
	purge_faction = "vault"
	color = "#005A20"

// COC
/datum/status/childofcathedral
	name = "The Children of the Cathedral"
	id = "childofcathedral"
	purge_faction = "coc"
	color = "#005A20"

/datum/status/preacher
	name = "Preacher of The Children of the Cathedral"
	id = "preacher"
	purge_faction = "coc"
	can_invite_to = list("childofcathedral", "supermutant")
	color = "#005A20"

/datum/status/supermutant
	name = "Supermutant"
	id = "supermutant"
	purge_faction = "coc"
	color = "#005A20"
