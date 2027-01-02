/**
 * A lightweight social "party" grouping, formed by inviting nearby living mobs.
 * The leader's Charisma determines both how many people can follow them, and the
 * strength of the leadership buff radiated to members who stay near them.
 */
/datum/party
	var/mob/living/leader
	var/list/mob/living/members = list()
	/// Currently-radiated leadership aura. Swappable by the leader via the party panel's "set_aura" action once they've unlocked more than the default Vanguard.
	var/datum/party_aura/aura = new /datum/party_aura/vanguard()
	/// world.time deadline until which Rally Cry's temporary tier boost applies to every in-range member.
	var/rally_cry_pulse_until = 0
	/// world.time deadline before Rally Cry can be used again.
	var/rally_cry_cooldown_until = 0

/datum/party/New(mob/living/starting_leader)
	. = ..()
	leader = starting_leader
	members += starting_leader
	starting_leader.party = src
	starting_leader.apply_status_effect(STATUS_EFFECT_PARTY_FRICTION)
	add_verb(starting_leader, /mob/living/proc/open_party_menu)

/datum/party/proc/get_cap()
	return leader ? leader.get_special_charisma_party_cap() : 0 // can be briefly null between the leader leaving and the party qdel'ing itself

/// Picks the member with the highest Charisma (special_c), used for auto-succession when the leader leaves.
/datum/party/proc/get_highest_charisma_member()
	var/mob/living/best
	for(var/mob/living/candidate in members)
		if(!best || candidate.special_c > best.special_c)
			best = candidate
	return best

/// Hands leadership to new_leader, moving the leadership status effect and announcing it. Used both for leader-leaving auto-succession and the leader manually promoting someone.
/datum/party/proc/set_leader(mob/living/new_leader)
	if(!new_leader || !(new_leader in members) || new_leader == leader)
		return
	if(leader)
		leader.remove_status_effect(STATUS_EFFECT_PARTY_FRICTION)
	leader = new_leader
	leader.apply_status_effect(STATUS_EFFECT_PARTY_FRICTION)
	to_chat(leader, span_notice("You are now the leader of the party!"))
	for(var/mob/living/member in (members - leader))
		to_chat(member, span_notice("[leader] is now the leader of the party."))

/datum/party/ui_data(mob/user)
	var/list/data = list()
	var/is_leader = (leader == user)
	data["is_leader"] = is_leader
	data["cap"] = get_cap()
	data["aura_name"] = aura?.name

	var/list/member_list = list()
	for(var/mob/living/member in members)
		member_list += list(list(
			"ref" = REF(member),
			"name" = member.name,
			"is_leader" = (member == leader),
			"is_self" = (member == user),
		))
	data["members"] = member_list

	if(is_leader)
		var/tier = leader.get_special_charisma_party_buff_tier()
		var/list/aura_list = list()
		var/aura_index = 0
		for(var/datum/party_aura/aura_type as anything in subtypesof(/datum/party_aura))
			aura_index++
			aura_list += list(list(
				"index" = aura_index,
				"name" = initial(aura_type.name),
				"desc" = initial(aura_type.desc),
				"required_tier" = initial(aura_type.required_tier),
				"unlocked" = (initial(aura_type.required_tier) <= tier),
				"is_current" = (aura_type == aura.type),
			))
		data["auras"] = aura_list
		data["rally_ready"] = (world.time >= rally_cry_cooldown_until)
		data["rally_cooldown_seconds"] = max(0, round((rally_cry_cooldown_until - world.time) / 10))
		data["rally_tier"] = tier
	return data

/// Shared by the statbrowser Party tab's plain href actions - the single entry point for every party action now that there's no floating tgui panel.
/datum/party/proc/do_action(mob/living/user, action, list/params)
	switch(action)
		if("kick")
			if(leader != user)
				return FALSE
			var/mob/living/target = locate(params["ref"]) in (members - leader)
			if(!target)
				return FALSE
			to_chat(target, span_warning("[user] has removed you from the party."))
			remove_member(target, TRUE)
			return TRUE
		if("promote")
			if(leader != user)
				return FALSE
			var/mob/living/target = locate(params["ref"]) in (members - leader)
			if(!target)
				return FALSE
			set_leader(target)
			return TRUE
		if("leave")
			if(!(user in members))
				return FALSE
			remove_member(user)
			return TRUE
		if("set_aura")
			if(leader != user)
				return FALSE
			var/list/aura_types = subtypesof(/datum/party_aura)
			var/aura_index = text2num(params["aura_index"])
			if(!aura_index || aura_index < 1 || aura_index > length(aura_types))
				return FALSE
			var/datum/party_aura/new_aura_type = aura_types[aura_index]
			if(initial(new_aura_type.required_tier) > user.get_special_charisma_party_buff_tier())
				return FALSE
			if(new_aura_type == aura.type)
				return FALSE
			for(var/mob/living/member in members)
				aura.remove(member)
			aura = new new_aura_type()
			to_chat(user, span_notice("Your party now radiates the [aura.name] aura!"))
			return TRUE
		if("rally_cry")
			if(leader != user)
				return FALSE
			if(length(members) <= 1)
				to_chat(user, span_warning("There's nobody else in your party to rally!"))
				return FALSE
			var/tier = user.get_special_charisma_party_buff_tier()
			if(tier <= 0)
				to_chat(user, span_warning("You don't have the charisma to rally anyone!"))
				return FALSE
			if(world.time < rally_cry_cooldown_until)
				return FALSE
			user.visible_message(span_notice("[user] rallies the party!"), span_notice("You rally your party, boosting the [aura.name] aura for everyone nearby!"))
			rally_cry_pulse_until = world.time + (6 SECONDS + (tier * 1 SECONDS))
			rally_cry_cooldown_until = world.time + (60 SECONDS - (tier * 4 SECONDS))
			for(var/mob/living/member in (members - user))
				var/datum/status_effect/party_rally/rally = member.has_status_effect(STATUS_EFFECT_PARTY_RALLY)
				if(rally && rally.buffed)
					to_chat(member, span_notice("You feel a surge of extra strength as [user] rallies the party!"))
			return TRUE
	return FALSE

/// Lets the statbrowser Party tab invoke kick/leave/aura/rally without going through an href Topic() navigation, which was unreliable in the embedded browser control.
/mob/living/verb/party_kick(ref as text)
	set name = "Party Kick"
	set hidden = TRUE

	if(!party)
		return
	party.do_action(src, "kick", list("ref" = ref))

/mob/living/verb/party_leave()
	set name = "Party Leave"
	set hidden = TRUE

	if(!party)
		return
	party.do_action(src, "leave", list())

/mob/living/verb/party_promote(ref as text)
	set name = "Party Promote"
	set hidden = TRUE

	if(!party)
		return
	party.do_action(src, "promote", list("ref" = ref))

/mob/living/verb/party_set_aura(aura_index as text)
	set name = "Party Set Aura"
	set hidden = TRUE

	if(!party)
		return
	party.do_action(src, "set_aura", list("aura_index" = aura_index))

/mob/living/verb/party_rally_cry()
	set name = "Party Rally Cry"
	set hidden = TRUE

	if(!party)
		return
	party.do_action(src, "rally_cry", list())

/datum/party/proc/add_member(mob/living/new_member)
	members += new_member
	new_member.party = src
	new_member.apply_status_effect(STATUS_EFFECT_PARTY_RALLY, leader)
	add_verb(new_member, /mob/living/proc/open_party_menu)
	to_chat(new_member, span_notice("You are now part of [leader]'s party. Stay near [leader.p_them()] to benefit from [leader.p_their()] leadership."))

/// Removes a member from the party. If the leader leaves, leadership passes to the next member, or the party disbands if nobody's left.
/datum/party/proc/remove_member(mob/living/member, silent = FALSE)
	if(!(member in members))
		return
	members -= member
	member.party = null
	member.remove_status_effect(STATUS_EFFECT_PARTY_RALLY)
	remove_verb(member, /mob/living/proc/open_party_menu)
	if(member == leader)
		member.remove_status_effect(STATUS_EFFECT_PARTY_FRICTION)
		leader = null
		if(length(members))
			set_leader(get_highest_charisma_member())
	if(!silent)
		to_chat(member, span_warning("You are no longer part of the party."))
	if(!length(members))
		qdel(src)

// A real verb (not add_verb()'d) since it's the only entry point that creates a party in the first place - every mob needs it available from the start, not just existing leaders.
/mob/living/verb/invite_to_party()
	set name = "Invite To Party"
	set desc = "Invite a nearby player to your party. Only the party leader can invite."
	set category = "Party"

	if(party && party.leader != src)
		to_chat(src, span_warning("Only the party leader can invite new members!"))
		return

	// get_special_charisma_party_cap() counts the leader too, so a Charisma-1/2 mob with a cap of 1 has no room for anyone - reject before ever bothering a nearby target with a doomed invite.
	var/cap = party ? party.get_cap() : get_special_charisma_party_cap()
	var/current_count = party ? length(party.members) : 1
	if(current_count >= cap)
		to_chat(src, span_warning("You don't have the charisma to lead any more people!"))
		return

	var/list/possible_targets = list()
	for(var/mob/living/target in oview(src))
		if(target == src || target.stat || !target.mind || !target.client)
			continue
		if(target.party)
			continue
		possible_targets += target

	if(!length(possible_targets))
		to_chat(src, span_warning("There's nobody suitable nearby to invite."))
		return

	var/mob/living/chosen = f13_ask_list(src, "Who do you want in your party?", "Invite to party", possible_targets)
	if(chosen)
		ask_into_party(chosen)

/// Whether they could be asked to join us
/mob/living/proc/can_ask_into_party(mob/living/chosen)
	if(!istype(chosen) || QDELETED(chosen) || chosen == src || chosen.stat || !chosen.mind || !chosen.client || chosen.party || get_dist(src, chosen) > 7)
		return FALSE
	if(party)
		return party.leader == src && length(party.members) < party.get_cap()
	return get_special_charisma_party_cap() > 1

/mob/living/proc/ask_into_party(mob/living/chosen)
	if(!can_ask_into_party(chosen))
		to_chat(src, span_warning("They can't join you right now."))
		return
	chosen.invite("party", "[src] wants you in their party.", CALLBACK(src, PROC_REF(welcome_to_party), chosen), CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(to_chat), src, span_warning("[chosen] declined to join your party.")))
	to_chat(src, span_notice("You invite [chosen] to your party."))

/// Takes in someone who accepted our invitation, if that is still possible. Returns whether it was.
/mob/living/proc/welcome_to_party(mob/living/chosen)
	if(chosen.party || (party && party.leader != src))
		to_chat(chosen, span_warning("[src] can't take anyone else along."))
		return FALSE

	// Re-check the cap with the pre-accept math (not party.get_cap(), since no party may exist yet) BEFORE creating one, so a cap that's since been exceeded never leaves behind an orphaned leader-only party.
	var/cap = party ? party.get_cap() : get_special_charisma_party_cap()
	var/current_count = party ? length(party.members) : 1
	if(current_count >= cap)
		to_chat(src, span_warning("You don't have the charisma to lead any more people!"))
		to_chat(chosen, span_warning("[src] can't take anyone else along."))
		return FALSE

	if(!party)
		new /datum/party(src)
	party.add_member(chosen)
	to_chat(src, span_notice("[chosen] has joined your party!"))
	return TRUE

// Lets a solo player stand up a party of just themselves - handy for testing the Party stat tab's aura/rally UI without needing anyone else online, and a legitimate way to pre-set an aura before recruiting.
/mob/living/verb/create_party()
	set name = "Create Party"
	set desc = "Start a party led by yourself. Invite others later, or just use it to set up your aura in advance."
	set category = "Party"

	if(party)
		to_chat(src, span_warning("You're already in a party!"))
		return
	new /datum/party(src)
	to_chat(src, span_notice("You've started a party! Check the PARTY tab of your terminal."))

// Real verb (not add_verb()'d) since it's an innate low-Charisma ability, not something tied to leading a party - everyone has access to it, but only low-CHA mobs get anything out of using it.
/mob/living/verb/intimidating_presence()
	set name = "Intimidating Presence"
	set desc = "Let your unsettling demeanor wash over everyone nearby, rattling and slowing them down for a while."
	set category = "Party"

	var/tier = get_special_low_charisma_intimidation_tier()
	if(tier <= 0)
		to_chat(src, span_warning("You're too personable for anyone to find you unsettling."))
		return
	if(world.time < intimidate_cooldown_until)
		to_chat(src, span_warning("You need to wait [round((intimidate_cooldown_until - world.time) / 10)] more seconds before unsettling anyone again!"))
		return

	var/list/mob/living/targets = list()
	for(var/mob/living/target in oview(5, src))
		if(target == src || target.stat || (party && (target in party.members)))
			continue
		targets += target

	if(!length(targets))
		to_chat(src, span_warning("There's nobody nearby to unsettle."))
		return

	var/duration = 4 SECONDS + (tier * 2 SECONDS)
	intimidate_cooldown_until = world.time + (30 SECONDS - (tier * 5 SECONDS))
	visible_message(span_warning("[src] fixes everyone nearby with an unsettling glare!"), span_notice("You let your unnerving presence wash over everyone nearby!"))
	for(var/mob/living/target in targets)
		to_chat(target, span_userdanger("[src]'s presence rattles you, slowing your movements!"))
		target.apply_status_effect(STATUS_EFFECT_INTIMIDATED, duration, src)
	to_chat(src, span_notice("[length(targets)] nearby [length(targets) == 1 ? "person flinches" : "people flinch"] away from you."))

// Real verb (not add_verb()'d), mirroring intimidating_presence() - innate to everyone, but only high-CHA mobs get anything out of it. Doesn't discriminate party from non-party, friend from foe, same as its low-CHA counterpart.
/mob/living/verb/commanding_presence()
	set name = "Commanding Presence"
	set desc = "Let your natural authority wash over everyone nearby, rallying and quickening them for a while."
	set category = "Party"

	var/tier = get_special_high_charisma_command_tier()
	if(tier <= 0)
		to_chat(src, span_warning("You're not commanding enough for anyone to rally behind you."))
		return
	if(world.time < command_cooldown_until)
		to_chat(src, span_warning("You need to wait [round((command_cooldown_until - world.time) / 10)] more seconds before rallying anyone again!"))
		return

	var/list/mob/living/targets = list()
	for(var/mob/living/target in oview(5, src))
		if(target == src || target.stat || (party && (target in party.members)))
			continue
		targets += target

	if(!length(targets))
		to_chat(src, span_warning("There's nobody nearby to rally."))
		return

	var/duration = 4 SECONDS + (tier * 2 SECONDS)
	command_cooldown_until = world.time + (30 SECONDS - (tier * 5 SECONDS))
	visible_message(span_notice("[src] carries [src.p_them()]self with unshakable authority!"), span_notice("You let your commanding presence wash over everyone nearby!"))
	for(var/mob/living/target in targets)
		to_chat(target, span_nicegreen("[src]'s presence bolsters you, quickening your step!"))
		target.apply_status_effect(STATUS_EFFECT_INSPIRED, duration, src)
	to_chat(src, span_notice("[length(targets)] nearby [length(targets) == 1 ? "person stands" : "people stand"] a little taller."))

// Switches the stat panel to the Party tab, which is the sole UI for the party system now - no floating window, kick/leave/aura/rally all live there.
/mob/living/proc/open_party_menu()
	set name = "Party"
	set desc = "Jump to your party roster in the stat panel, where you can (if leading) manage members, aura, and Rally Cry."
	set category = "Party"

	if(!party)
		to_chat(src, span_warning("You aren't part of a party!"))
		return
#ifdef F13_HUD_V13
	client?.f13_terminal?.show("PARTY")
#else
	client << output("", "statbrowser:focus_party")
#endif

/mob/living/get_status_tab_items()
	. = ..()
	if(!party)
		return
	. += ""
	if(party.leader == src)
		var/rally_ready = world.time >= party.rally_cry_cooldown_until
		. += "Party: Leading [length(party.members)]/[party.get_cap()] member\s - [party.aura.name] aura - Rally Cry [rally_ready ? "ready" : "recharging ([round((party.rally_cry_cooldown_until - world.time) / 10)]s)"]"
		for(var/mob/living/member in (party.members - src))
			var/in_range = !QDELETED(member) && !member.stat && member.z == z && get_dist(src, member) <= 7
			. += "- [member.name][in_range ? "" : " (out of range)"]"
	else
		var/mob/living/leader = party.leader
		var/in_range = !QDELETED(leader) && !leader.stat && leader.z == z && get_dist(src, leader) <= 7
		var/datum/status_effect/party_rally/rally = has_status_effect(STATUS_EFFECT_PARTY_RALLY)
		var/rally_state = "out of range!"
		if(in_range)
			rally_state = (rally && rally.buffed) ? "buffed ([party.aura.name])" : "in range"
		. += "Party: Following [leader.name] ([rally_state])"

