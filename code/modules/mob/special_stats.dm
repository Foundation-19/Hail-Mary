/mob
	var/flavor_text = "" //tired of fucking double checking this
	var/special_s = SPECIAL_DEFAULT_ATTR_VALUE // Strength modifies melee damage; certain guns can be STR locked
	var/special_p = SPECIAL_DEFAULT_ATTR_VALUE // +/- 5 degrees of innate gun spread for each level below/above 5 PER; with INT it is the Medicine skill that scales healing
	var/special_e = SPECIAL_DEFAULT_ATTR_VALUE // -50 to +130 maxHealth (non-linear, see get_special_endurance_health_bonus) plus increased poison and rad resistance for each level above/below 5 END; also slows waterborne illness buildup, shortens the combat chem crash, and improves how well healing takes
	var/special_c = SPECIAL_DEFAULT_ATTR_VALUE // Desc message + other people get moodlets about your demeanor/appearance when they examine you; caps how many followers you can lead in a pull chain
	var/special_i = SPECIAL_DEFAULT_ATTR_VALUE // Can't craft with INT under SPECIAL_MIN_INT_CRAFTING_REQUIREMENT, certain recipes can be INT locked, certain guns can be INT locked; with PER it scales healing and each point above 5 lowers the rushed-healing chance
	var/special_a = SPECIAL_DEFAULT_ATTR_VALUE // +/- 5 tiles sprint buffer, +/- 10% sprint regen, +/- 0.05 sprint speed, +/- 10% sprint stamina usage per lvl below/above 5 AGI
	var/special_l = SPECIAL_DEFAULT_ATTR_VALUE // Money from trash piles and chance to fumble/whiff an attack if it's 3 or below; a lucky healer is also less likely to botch a rushed heal
	/// world.time deadline before intimidating_presence() (low-Charisma's standalone ability) can be used again.
	var/intimidate_cooldown_until = 0
	/// world.time deadline before commanding_presence() (high-Charisma's standalone ability) can be used again.
	var/command_cooldown_until = 0

/// Canonical way to change Strength mid-round (chems, injuries, future debuffs, etc) - raw `special_s = X` assignment skips re-checking already-worn storage for overload, silently leaving bags stuck using whatever capacity multiplier applied when they were last equipped/filled.
/mob/living/proc/set_special_s(new_value)
	new_value = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	if(new_value == special_s)
		return
	special_s = new_value
	check_worn_storage_overload()

/// Canonical way to change Perception mid-round. No cached/derived state currently keys off this one (all Perception formulas read special_p live), but kept consistent with the other six setters so future Perception-dependent caching has somewhere safe to hook in.
/mob/living/proc/set_special_p(new_value)
	special_p = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)

/mob/proc/get_top_level_mob()
	if(istype(src.loc,/mob)&&src.loc!=src)
		var/mob/M=src.loc
		return M.get_top_level_mob()
	return src

proc/get_top_level_mob(mob/S)
	if(istype(S.loc,/mob)&&S.loc!=S)
		var/mob/M=S.loc
		return M.get_top_level_mob()
	return S

/mob/proc/initialize_special_stats()
	initialize_special_strength()
	initialize_special_perception()
	initialize_special_endurance()
	initialize_special_charisma()
	initialize_special_intelligence()
	initialize_special_agility()
	initialize_special_luck()

/mob/proc/initialize_special_strength()
	return

/mob/proc/initialize_special_perception()
	return

/mob/proc/initialize_special_endurance()
	return

/mob/proc/initialize_special_charisma()
	return

/mob/proc/initialize_special_intelligence()
	return

/mob/proc/initialize_special_agility()
	return

/mob/proc/initialize_special_luck()
	return



/// STRENGTH

/mob/living/proc/get_special_melee_damage_bonus()
	var/strength_difference = special_s - SPECIAL_DEFAULT_ATTR_VALUE
	var/strength_bonus = strength_difference * 1.1
	if(strength_difference > 3)
		// Keep full gains through Strength 8, then taper to +0.8 at 9 and +0.6 at 10.
		strength_bonus = (3 * 1.1) + (min(strength_difference - 3, 1) * 0.8) + (max(strength_difference - 4, 0) * 0.6)
	if(HAS_TRAIT(src, TRAIT_FINESSE))
		strength_bonus -= 2
	if(HAS_TRAIT(src, TRAIT_PUSHOVER))
		strength_bonus -= 2
	return strength_bonus + get_special_low_charisma_intimidation_dam_bonus()

/obj/item/proc/calc_melee_dam_mod_from_special(mob/living/user)
	return user.get_special_melee_damage_bonus()

/obj/item/gun/proc/gun_firing_str_check(mob/living/user)
	if(user.special_s >= required_str_to_fire)
		return TRUE
	to_chat(user, span_warning("You're too weak to use this properly."))
	return FALSE

/datum/species/proc/calc_unarmed_dam_mod_from_special(mob/living/user)
	return user.get_special_melee_damage_bonus()

/// Blurry/blinded vision can make a melee swing whiff entirely before it ever reaches attackby(); keen Perception compensates, poor Perception compounds it.
/mob/proc/check_vision_impaired_miss()
	if(!eye_blurry && !eye_blind)
		return FALSE
	var/miss_chance = (eye_blurry * MELEE_BLUR_MISS_CHANCE_PER_LEVEL) + (eye_blind ? MELEE_BLIND_MISS_CHANCE : 0)
	miss_chance += (SPECIAL_DEFAULT_ATTR_VALUE - special_p) * MELEE_MISS_CHANCE_PER_PERCEPTION_LEVEL
	miss_chance = clamp(miss_chance, 0, MELEE_VISION_MISS_CHANCE_CAP)
	if(!prob(miss_chance))
		return FALSE
	visible_message(span_danger("[src] swings wildly and misses!"), span_warning("Your vision fails you and you swing wildly, missing completely!"))
	return TRUE

/// Strong grip/control trims how badly a gun cook-off burns your hand
/mob/proc/get_strength_cookoff_burn_multiplier()
	return CLAMP(1 - ((special_s - SPECIAL_DEFAULT_ATTR_VALUE) * 0.05), 0.5, 1.5)

/// Brawnier fighters gas out less from winding up a Power Attack; weaklings pay more stamina for the same swing.
/mob/living/proc/get_strength_power_attack_stamina_multiplier()
	. = CLAMP(1 - ((special_s - SPECIAL_DEFAULT_ATTR_VALUE) * 0.06), 0.6, 1.6)
	if(HAS_TRAIT(src, TRAIT_CONSERVE_STRENGTH))
		. *= POWER_ATTACK_CONSERVE_STAMINA_MULT

/// Strength 9+ makes charging a Power Attack less restrictive to move through.
/mob/living/proc/get_strength_power_attack_windup_slowdown()
	var/slowdown_reduction = 0
	if(special_s >= 10)
		slowdown_reduction = POWER_ATTACK_STRENGTH_10_SLOWDOWN_REDUCTION
	else if(special_s >= 9)
		slowdown_reduction = POWER_ATTACK_STRENGTH_9_SLOWDOWN_REDUCTION
	return POWER_ATTACK_WINDUP_SLOWDOWN * (1 - slowdown_reduction)

/// Brawnier wasters can cram more combined weight class into their bags/pockets/belts before they're full. Strong Back perk stacks a flat bonus on top of the raw Strength scaling.
/mob/living/proc/get_strength_carry_capacity_multiplier()
	. = CLAMP(1 + ((special_s - SPECIAL_DEFAULT_ATTR_VALUE) * 0.15), 0.85, 1.75)
	. += get_carry_perk_bonus()

/// Flat carry bonus from Strong Back and Hoarder, minus Weak Back. Also stretches the volume and item slots of worn backpacks, belts and pouches, which Strength alone doesn't touch.
/mob/living/proc/get_carry_perk_bonus()
	. = 0
	if(HAS_TRAIT(src, TRAIT_STRONGBACK_RANK2))
		. += 0.45
	else if(HAS_TRAIT(src, TRAIT_STRONGBACK_RANK1))
		. += 0.2
	if(HAS_TRAIT(src, TRAIT_HOARDER))
		. += 0.2
	if(HAS_TRAIT(src, TRAIT_WEAK_BACK))
		. -= 0.15

/// Call after gaining or losing a carry perk. Waits a tick so the trait is really gone, then re-evaluates every worn container's overload slowdown.
/mob/living/proc/queue_storage_overload_check()
	addtimer(CALLBACK(src, PROC_REF(refresh_storage_overload)), 1)

/mob/living/proc/refresh_storage_overload()
	if(QDELETED(src))
		return
	check_worn_storage_overload()

/// Attacker-side: how hard a grapple/takedown (unarmed knockdowns, stuns, chokeholds) bites, scaled off raw muscle.
/mob/living/proc/get_strength_grapple_control_multiplier()
	return CLAMP(1 + ((special_s - SPECIAL_DEFAULT_ATTR_VALUE) * 0.1), 0.6, 1.6)

/// PERCEPTION

/obj/item/ammo_casing/proc/calc_bullet_spread_mod_from_special(mob/living/user)
	return ((user.special_p - SPECIAL_DEFAULT_ATTR_VALUE) * 2) // +/- 5 degrees of innate spread per lvl

/// A perceptive shooter manages fire discipline (bursts, cooldown) better, trimming heat-driven jam chance
/mob/proc/get_perception_gun_jam_multiplier()
	return CLAMP(1 - ((special_p - SPECIAL_DEFAULT_ATTR_VALUE) * 0.05), 0.5, 1.5)

/// ENDURANCE

/mob/living/carbon/human/var/applied_endurance_health_bonus = 0

/mob/living/carbon/human/initialize_special_endurance()
	applied_endurance_health_bonus = get_special_endurance_health_bonus()
	maxHealth = initial(maxHealth) + applied_endurance_health_bonus
	health = maxHealth

/// Canonical way to change Endurance mid-round - raw `special_e = X` leaves maxHealth stuck at whatever bonus applied at spawn/last recalc.
/mob/living/proc/set_special_e(new_value)
	new_value = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	if(new_value == special_e)
		return
	special_e = new_value
	recalculate_special_endurance_health()

/mob/living/proc/recalculate_special_endurance_health()
	return

/// Applies only the DELTA versus the previously-applied bonus, so other maxHealth modifiers (organs, traits, etc) aren't clobbered, and so this never force-heals/force-hurts by resetting health to the new max outright.
/mob/living/carbon/human/recalculate_special_endurance_health()
	var/new_bonus = get_special_endurance_health_bonus()
	maxHealth += (new_bonus - applied_endurance_health_bonus)
	applied_endurance_health_bonus = new_bonus
	health = min(health, maxHealth)
	updatehealth()

/// Non-linear so low END stays genuinely fragile and high END pays off hard, instead of a flat +/-5 per level
/// Keyed on SPECIAL_MIN/MAX_ATTR_VALUE and clamped, so a future stat-range change extends cleanly instead of silently returning 0
/mob/living/proc/get_special_endurance_health_bonus()
	// Index N corresponds directly to a special_e value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/endurance_health_bonus = list(-50, -35, -20, -10, 0, 15, 35, 60, 90, 130)
	var/clamped_e = CLAMP(special_e, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return endurance_health_bonus[clamped_e] || 0 // falls back to 0 if SPECIAL_MAX_ATTR_VALUE grows past the table without a matching row being added

/mob/living/proc/get_special_rad_resist_multiplier()
	. = ((special_e - SPECIAL_DEFAULT_ATTR_VALUE) * -0.1 + 1)
	if(HAS_TRAIT(src, TRAIT_RAD_PRONE))
		. *= 1.25

/mob/living/proc/get_special_poison_resist_multiplier()
	// Index N corresponds directly to a special_e value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/poison_resist_multiplier = list(2, 1.75, 1.5, 1.25, 1, 0.9, 0.8, 0.7, 0.6, 0.5)
	var/clamped_e = CLAMP(special_e, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return poison_resist_multiplier[clamped_e] || 1

/// Separate from raw Endurance - lets perks/traits (e.g. Life Giver) buff stamina-crit resilience without touching the special_e table.
/mob/living/var/special_stamina_mod_bonus = 1

/// Single shared knob for Endurance's effect on the whole combat stamina system: every softcrit/hardcrit threshold check AND passive
/// regen speed reads this same multiplier, so a sturdier build both shrugs off more exertion before buckling and bounces back faster -
/// and any future stamina-gated check only has to multiply by this instead of growing its own bolted-on Endurance handling later.
/mob/living/proc/get_special_endurance_stamina_mod()
	// Index N corresponds directly to a special_e value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/endurance_stamina_mod = list(0.7, 0.78, 0.86, 0.93, 1, 1.08, 1.16, 1.24, 1.35, 1.5)
	var/clamped_e = CLAMP(special_e, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return (endurance_stamina_mod[clamped_e] || 1) * special_stamina_mod_bonus

/// Defender-side counterpart to get_strength_grapple_control_multiplier() - a sturdier body shrugs off being grappled/choked/slammed faster.
/mob/living/proc/get_endurance_grapple_resist_multiplier()
	return CLAMP(1 - ((special_e - SPECIAL_DEFAULT_ATTR_VALUE) * 0.08), 0.6, 1.4)


/// CHARISMA

/// Canonical way to change Charisma mid-round. No cached/derived state currently keys off this one (pull-chain cap, party cap/buff tier and the examine moodlet are all read live), but kept consistent with the other six setters.
/mob/living/proc/set_special_c(new_value)
	special_c = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)

/mob/living/carbon/human/initialize_special_charisma()
	RegisterSignal(src, COMSIG_PARENT_EXAMINE, PROC_REF(handle_special_charisma_examine_moodlet), TRUE)

/mob/living/carbon/human/Destroy()
	UnregisterSignal(src, COMSIG_PARENT_EXAMINE)
	return ..()

/// Max number of living followers a charismatic leader can keep chained behind them in a pull line (conga line/marched prisoners/escorted squad).
/// Does not block a bare single grab (every value allows at least 1 follower) - only caps extending the line further.
/mob/living/proc/get_special_charisma_pull_chain_cap()
	// Index N corresponds directly to a special_c value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/charisma_pull_chain_cap = list(1, 1, 2, 2, 3, 3, 4, 4, 5, 6)
	var/clamped_c = CLAMP(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return charisma_pull_chain_cap[clamped_c] || 1

/// Walks to the front of this mob's pull line and returns whoever's leading it (the mob nothing is pulling further up the chain).
/mob/living/proc/get_pull_chain_leader()
	var/mob/living/leader = src
	while(isliving(leader.pulledby))
		var/mob/living/next_leader = leader.pulledby
		if(next_leader.pulling != leader)
			break
		leader = next_leader
	return leader

/// Counts how many living mobs (itself plus everyone trailing behind it) are currently chained in this mob's pull line.
/mob/living/proc/get_pull_chain_member_count()
	var/count = 1
	var/mob/living/current = src
	while(isliving(current.pulling))
		count++
		current = current.pulling
	return count

/// Max total members (including the leader) a charismatic leader can keep in their party.
/mob/living/proc/get_special_charisma_party_cap()
	// Index N corresponds directly to a special_c value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/charisma_party_cap = list(1, 2, 2, 3, 3, 4, 4, 5, 5, 6)
	var/clamped_c = CLAMP(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return (charisma_party_cap[clamped_c] || 1) + (get_perk_rank("leader") >= 2 ? 1 : 0)

/// Scales how strong a party leader's leadership buff is for the members following them.
/mob/living/proc/get_special_charisma_party_buff_tier()
	// Index N corresponds directly to a special_c value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/charisma_party_buff_tier = list(0, 0, 1, 1, 2, 2, 3, 3, 4, 5)
	var/clamped_c = CLAMP(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return min((charisma_party_buff_tier[clamped_c] || 0) + get_perk_rank("leader"), 5)

/// How readily THIS mob buys into someone ELSE's charismatic leadership while following them in a party - realistically, a skeptical/socially-closed-off low-Charisma follower reads the social cues less and gets proportionally less out of a leader's aura, while a sociable high-Charisma follower resonates with it and gets more. Multiplies against the leader's own get_special_charisma_party_buff_tier() result; it never substitutes for it.
/mob/living/proc/get_special_charisma_buyin_multiplier()
	// Index N corresponds directly to a special_c value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/charisma_buyin_multiplier = list(0.5, 0.6, 0.7, 0.85, 1, 1.1, 1.2, 1.3, 1.4, 1.5)
	var/clamped_c = CLAMP(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return charisma_buyin_multiplier[clamped_c] || 1

/// Low Charisma trades social grace for raw unsettling menace instead of being a pure dump stat - below-default Charisma adds bonus melee/unarmed damage, standalone from the party system entirely. Never a penalty for sociable high-CHA mobs; simply does nothing for them.
/mob/living/proc/get_special_low_charisma_intimidation_dam_bonus()
	if(special_c >= SPECIAL_DEFAULT_ATTR_VALUE)
		return 0
	return (SPECIAL_DEFAULT_ATTR_VALUE - special_c) * 0.9

/// Scales intimidating_presence()'s range/duration/cooldown - a dedicated path for low-Charisma mobs mirroring the leadership tier a high-Charisma leader gets, just aimed at unsettling others instead of inspiring them.
/mob/living/proc/get_special_low_charisma_intimidation_tier()
	// Index N corresponds directly to a special_c value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/charisma_intimidation_tier = list(3, 3, 2, 1, 1, 0, 0, 0, 0, 0)
	var/clamped_c = CLAMP(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return charisma_intimidation_tier[clamped_c] || 0

/// Scales commanding_presence()'s range/duration/cooldown - the high-Charisma mirror of get_special_low_charisma_intimidation_tier(), aimed at rallying nearby non-party people instead of unsettling them. Doesn't discriminate friend from foe any more than intimidation does - nearby hostiles get inspired too.
/mob/living/proc/get_special_high_charisma_command_tier()
	// Index N corresponds directly to a special_c value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/charisma_command_tier = list(0, 0, 0, 0, 0, 1, 1, 2, 2, 3)
	var/clamped_c = CLAMP(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return charisma_command_tier[clamped_c] || 0

/mob/proc/handle_special_charisma_examine_moodlet(mob/living/examinee, mob/living/examiner, text)
	if(!istype(examiner))
		return
	if(src == examiner)
		return
	switch(special_c)
		if(-INFINITY to 1)
			SEND_SIGNAL(examiner, COMSIG_ADD_MOOD_EVENT, "disgusting_char", /datum/mood_event/special_disgusting_char)
		if(2 to 3)
			SEND_SIGNAL(examiner, COMSIG_ADD_MOOD_EVENT, "bad_looking_char", /datum/mood_event/special_bad_looking_char)
		if(7 to 9)
			SEND_SIGNAL(examiner, COMSIG_ADD_MOOD_EVENT, "good_looking_char", /datum/mood_event/special_good_looking_char)
		if(10 to INFINITY)
			SEND_SIGNAL(examiner, COMSIG_ADD_MOOD_EVENT, "beautiful_char", /datum/mood_event/special_beautiful_char)

/datum/mood_event/special_disgusting_char
	description = span_boldwarning("I have struggled to comprehend an abomination given flesh. ")
	mood_change = -5
	timeout = 5 MINUTES

/datum/mood_event/special_bad_looking_char
	description = span_warning("I've had to endure seeing a face even a mother would struggle to love. ")
	mood_change = -2
	timeout = 4 MINUTES

/datum/mood_event/special_good_looking_char
	description = span_nicegreen("I've seen someone so good-looking that it made my day! ")
	mood_change = 2
	timeout = 4 MINUTES

/datum/mood_event/inspired_by_leader
	description = span_nicegreen("Someone's commanding presence has bolstered my resolve. ")
	mood_change = 2
	timeout = 20 SECONDS

/datum/mood_event/special_beautiful_char
	description = span_nicegreen("I have gazed upon the visage of perfection given form! ")
	mood_change = 5
	timeout = 6 MINUTES

/datum/mood_event/party_rally
	description = span_nicegreen("Following a charismatic leader is keeping my spirits up! ")
	mood_change = 2
	timeout = 20 SECONDS

/datum/mood_event/party_rally_guardian
	description = span_nicegreen("My leader's watchful presence is toughening me up! ")
	mood_change = 2
	timeout = 20 SECONDS

/datum/mood_event/party_rally_operative
	description = span_nicegreen("My leader's guidance has my hands feeling quick and sure! ")
	mood_change = 2
	timeout = 20 SECONDS

/datum/mood_event/party_bickering
	description = span_boldwarning("Nobody in this group has any people skills - we're grating on each other's nerves. ")
	mood_change = -2
	timeout = 20 SECONDS

/datum/mood_event/party_miscommunication
	description = span_boldwarning("Nobody in this group is on the same page - it's throwing off my focus. ")
	mood_change = -2
	timeout = 20 SECONDS

/datum/mood_event/intimidated
	description = span_boldwarning("Someone's unnerving presence has rattled me. ")
	mood_change = -2
	timeout = 20 SECONDS

/datum/mood_event/party_miscommunication
	description = span_warning("Nobody in this group can get on the same page - we keep fumbling over each other. ")
	mood_change = -1
	timeout = 20 SECONDS

/// INTELLIGENCE

/obj/item/gun/proc/gun_firing_int_check(mob/living/user)
	if(user.special_i >= required_int_to_fire)
		return TRUE
	to_chat(user, span_warning("You have no idea how to use this."))
	return FALSE

/datum/component/personal_crafting/proc/special_crafting_check(mob/living/user)
	if(!istype(user))
		return FALSE
	if(user.special_i <= SPECIAL_MIN_INT_CRAFTING_REQUIREMENT)
		to_chat(user,  "Your brain is too dumb to craft items.")
		return FALSE
	return TRUE

/datum/crafting_recipe/proc/special_crafting_requirements_check(mob/user)
	return (user.special_i >= required_int)

/datum/crafting_recipe/proc/generate_special_req_text()
	return ", [required_int] Intelligence"

/// Smarter field repairs restore more gun condition per wrench pass
/mob/proc/get_intelligence_gun_repair_multiplier()
	return CLAMP(1 + ((special_i - SPECIAL_DEFAULT_ATTR_VALUE) * 0.1), 0.5, 1.5)

/// Green Thumb: percent chance of a bonus on farming actions. Perception spots the ripe, healthy plants and Luck sweetens the odds; capped so it never snowballs.
/mob/proc/get_green_thumb_chance()
	if(!HAS_TRAIT(src, TRAIT_GREEN_THUMB))
		return 0
	return clamp(15 + (special_p - SPECIAL_DEFAULT_ATTR_VALUE) * 3 + (special_l - SPECIAL_DEFAULT_ATTR_VALUE) * 2, 10, 35)

/mob/proc/green_thumb_roll()
	return prob(get_green_thumb_chance())

/// Canonical way to change Intelligence mid-round. No cached/derived state currently keys off this one (crafting/gun-lock checks and the repair multiplier are all read live), but kept consistent with the other six setters.
/mob/living/proc/set_special_i(new_value)
	special_i = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)

/// AGILITY

/mob/living/proc/calc_sprint_stamina_mod_from_special()
	return

/mob/living/carbon/proc/calc_sprint_speed_mod_from_special()
	// BURST SPEED with double diminishing returns
	var/base_sprint_boost = CONFIG_GET(number/movedelay/sprint_speed_increase)
	var/agi_diff = special_a - SPECIAL_DEFAULT_ATTR_VALUE
	
	var/speed_bonus
	if(agi_diff > 3) // Agility above 8 (5 + 3)
		// First bracket: AGI 5-8
		var/first_bracket = sqrt(3) * 0.1344
		// Second bracket: AGI 9+
		var/second_bracket = sqrt(agi_diff - 3) * 0.067
		speed_bonus = base_sprint_boost + first_bracket + second_bracket
	else if(agi_diff > 0)
		speed_bonus = base_sprint_boost + (sqrt(agi_diff) * 0.1344)
	else
		speed_bonus = base_sprint_boost + (agi_diff * 0.1344)
	
	// Apply armor penalties to sprint speed with STRENGTH thresholds
	var/armor_penalty = 0
	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		if(istype(H.wear_suit))
			var/obj/item/clothing/suit/armor = H.wear_suit
			if(armor.slowdown == ARMOR_SLOWDOWN_SALVAGE)
				armor_penalty = 0.50
				if(special_s < 6)
					armor_penalty += 0.50
			else if(armor.slowdown == ARMOR_SLOWDOWN_PA)
				armor_penalty = 0.30
				if(special_s < 4)
					armor_penalty += 0.40
			else if(armor.slowdown == ARMOR_SLOWDOWN_HEAVY)
				armor_penalty = 0.30
				if(special_s < 6)
					armor_penalty += 0.40
			else if(armor.slowdown == ARMOR_SLOWDOWN_MEDIUM)
				if(special_s < 4)
					armor_penalty = 0.30
			else if(armor.slowdown == ARMOR_SLOWDOWN_LIGHT)
				if(special_s < 3)
					armor_penalty = 0.30
	
	return speed_bonus - armor_penalty

/mob/living/carbon/calc_sprint_stamina_mod_from_special()
	// Base stamina cost from agility
	var/agi_diff = special_a - SPECIAL_DEFAULT_ATTR_VALUE
	
	var/base_modifier
	if(agi_diff > 0)
		base_modifier = (1 - (sqrt(agi_diff) * 0.07)) * 0.65
	else
		base_modifier = (1 - (agi_diff * 0.07)) * 0.65

	// Armor penalties
	var/armor_multiplier = 1.0
	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		if(istype(H.wear_suit))
			var/obj/item/clothing/suit/armor = H.wear_suit
			if(armor.slowdown == ARMOR_SLOWDOWN_SALVAGE)
				armor_multiplier = 1.5
			else if(armor.slowdown == ARMOR_SLOWDOWN_PA)
				armor_multiplier = 1.4
			else if(armor.slowdown == ARMOR_SLOWDOWN_HEAVY)
				armor_multiplier = 1.4
			else if(armor.slowdown == ARMOR_SLOWDOWN_MEDIUM)
				armor_multiplier = 1.3
			else if(armor.slowdown == ARMOR_SLOWDOWN_LIGHT)
				armor_multiplier = 1.3
	
	return base_modifier * armor_multiplier

/mob/living/carbon/human/initialize_special_agility()
	var/base_regen = CONFIG_GET(number/movedelay/sprint_buffer_regen_per_ds)
	var/agi_diff = special_a - SPECIAL_DEFAULT_ATTR_VALUE
	
	// sprint_buffer_max is already set by update_config_movespeed() or initialize_sprint_stats()
	sprint_buffer = sprint_buffer_max  // Just reset buffer to max

	// Base regen from agility
	if(agi_diff > 0)
		sprint_buffer_regen_ds = base_regen * (1 + (sqrt(agi_diff) * 0.03))
	else
		sprint_buffer_regen_ds = base_regen * (1 + (agi_diff * 0.03))

	// Armor penalties
	var/regen_armor_modifier = 1.0
	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		if(istype(H.wear_suit))
			var/obj/item/clothing/suit/armor = H.wear_suit
			if(armor.slowdown == ARMOR_SLOWDOWN_SALVAGE)
				regen_armor_modifier = 0.2
			else if(armor.slowdown == ARMOR_SLOWDOWN_PA)
				regen_armor_modifier = 1.0
			else if(armor.slowdown == ARMOR_SLOWDOWN_HEAVY)
				regen_armor_modifier = 1.0
			else if(armor.slowdown == ARMOR_SLOWDOWN_MEDIUM)
				regen_armor_modifier = 0.6
			else if(armor.slowdown == ARMOR_SLOWDOWN_LIGHT)
				regen_armor_modifier = 0.15
		else
			regen_armor_modifier = 0.1

	// High agility bonus
	if(special_a >= 7)
		sprint_buffer_regen_ds *= (1.0 + (0.40 * regen_armor_modifier))
	if(special_a >= 9)
		sprint_buffer_regen_ds *= (1.0 + (0.30 * regen_armor_modifier))

/// Nimble hands clear gun jams and swap magazines faster - multiplies the relevant do_after duration
/mob/proc/get_agility_gun_speed_multiplier()
	. = CLAMP(1 - ((special_a - SPECIAL_DEFAULT_ATTR_VALUE) * 0.05), 0.5, 1.5)
	if(HAS_TRAIT(src, TRAIT_RAPID_RELOAD))
		. *= 0.75

/// Quick hands commit to a Power Attack windup faster/slower. Multiplies the required windup time.
/mob/living/proc/get_power_attack_windup_multiplier()
	. = CLAMP(1 - ((special_a - SPECIAL_DEFAULT_ATTR_VALUE) * 0.08), 0.5, 1.5)
	if(HAS_TRAIT(src, TRAIT_SNAP_SWING))
		. *= POWER_ATTACK_SNAP_SWING_WINDUP_MULT

/// Nimble fighters land basic melee swings faster too, not just Power Attacks. Multiplies the weapon's attack_speed.
/mob/living/proc/get_agility_melee_speed_multiplier()
	return CLAMP(1 - ((special_a - SPECIAL_DEFAULT_ATTR_VALUE) * 0.03), 0.8, 1.2)

/// Bare-fisted equivalent of a weapon's attack_speed * get_agility_melee_speed_multiplier() - keeps unarmed swing speed on the same Agility curve as armed melee instead of a flat constant.
/mob/proc/get_unarmed_melee_clickdelay()
	return CLICK_CD_MELEE

/mob/living/get_unarmed_melee_clickdelay()
	return CLICK_CD_MELEE * get_agility_melee_speed_multiplier()

/// Canonical way to change Agility mid-round - raw `special_a = X` leaves sprint_buffer_regen_ds stuck at whatever was computed at spawn/last recalc. Re-running initialize_special_agility() also tops up sprint_buffer to its max as a side effect, same as a fresh spawn.
/mob/living/proc/set_special_a(new_value)
	new_value = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	if(new_value == special_a)
		return
	special_a = new_value
	initialize_special_agility()

/// ENDURANCE (power attacks)

/// Tougher mobs shrug off getting interrupted mid-swing faster.
/mob/living/proc/get_power_attack_interrupt_stagger_duration()
	return CLAMP(3 SECONDS - ((special_e - SPECIAL_DEFAULT_ATTR_VALUE) * 0.3 SECONDS), 1 SECONDS, 5 SECONDS)

/// Damage (after armor) a hit must exceed to break a Power Attack windup. Endurance mostly, Strength a little.
/mob/living/proc/get_power_attack_flinch_threshold()
	. = 3 + (2 * special_e) + (0.5 * max(0, special_s - SPECIAL_DEFAULT_ATTR_VALUE))
	if(HAS_TRAIT(src, TRAIT_IRON_GRIP))
		. *= POWER_ATTACK_IRON_GRIP_THRESHOLD_MULT

/// How many light hits one Power Attack charge can grit through before the next one breaks it.
/mob/living/proc/get_power_attack_max_shrugs()
	. = POWER_ATTACK_MAX_SHRUGS
	if(HAS_TRAIT(src, TRAIT_IRON_GRIP))
		. += POWER_ATTACK_IRON_GRIP_EXTRA_SHRUGS

/// LUCK

/// Currently affects only money from trashpiles
/mob/proc/get_luck_loot_amt_multiplier()
	// Index N corresponds directly to a special_l value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/luck_loot_multiplier = list(0.5, 0.625, 0.75, 0.875, 1, 1.1, 1.2, 1.3, 1.4, 1.5)
	var/clamped_l = CLAMP(special_l, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return luck_loot_multiplier[clamped_l] || 1

/// Rank (0-3) of a ranked perk whose traits are named "<base>_rank1".."<base>_rank3".
/mob/proc/get_perk_rank(base)
	for(var/i = 3, i >= 1, i--)
		if(HAS_TRAIT(src, "[base]_rank[i]"))
			return i
	return 0

/// True if the shooter hasn't moved in the last second.
/mob/proc/is_standing_still()
	return !client || (world.time - client.last_move) >= 10

/// Combined spread multiplier from the gun-handling perks for the gun being fired.
/mob/proc/get_gun_perk_spread_mult(obj/item/gun/G)
	. = 1
	if(!istype(G))
		return
	if(G.zoomed || G.zoom_factor > 0)
		. *= 1 - (0.15 * get_perk_rank("sniper"))
	if(G.automatic || G.burst_size > 1)
		. *= 1 - (0.12 * get_perk_rank("commando"))
	if(G.weapon_weight < GUN_TWO_HAND_ONLY && G.w_class <= WEIGHT_CLASS_NORMAL)
		. *= 1 - (0.12 * get_perk_rank("gunslinger"))
	if(G.w_class >= WEIGHT_CLASS_BULKY)
		. *= 1 - (0.12 * get_perk_rank("heavy_gunner"))
	if(HAS_TRAIT(src, TRAIT_STEADY_AIM) && is_standing_still())
		. *= 0.85
	if(HAS_TRAIT(src, TRAIT_STEADY_HANDS))
		. *= 0.9
	if(HAS_TRAIT(src, TRAIT_SHAKY_AIM) && !is_standing_still())
		. *= 1.25
	if(HAS_TRAIT(src, TRAIT_ONE_HANDER))
		. *= (G.weapon_weight < GUN_TWO_HAND_ONLY) ? 0.8 : 1.2
	if(HAS_TRAIT(src, TRAIT_LOOSE_CANNON))
		. *= 1.1
	if(HAS_TRAIT(src, TRAIT_RUN_N_GUN) && G.weapon_weight < GUN_TWO_HAND_ONLY && !is_standing_still())
		. *= 0.8

/mob/living/var/os_last_shot_time = 0
/mob/living/var/os_volley_open = FALSE
/mob/living/var/cf_target_ref
/mob/living/var/cf_stacks = 0
/mob/living/var/cf_last_time = 0

/// Projectile damage multiplier from Concentrated Fire (+4% per consecutive shot at the same target, max 5 stacks) and Follow Through (+10% shortly after moving).
/mob/living/proc/get_shot_perk_damage_mult(atom/target)
	. = 1
	if(HAS_TRAIT(src, TRAIT_FINESSE))
		. -= 0.1
	if(HAS_TRAIT(src, TRAIT_PUSHOVER))
		. -= 0.1
	if(HAS_TRAIT(src, TRAIT_CONCENTRATED_FIRE))
		var/target_ref = REF(target)
		if(cf_target_ref == target_ref && world.time - cf_last_time <= 40)
			cf_stacks = min(cf_stacks + 1, 5)
		else
			cf_stacks = 0
			cf_target_ref = target_ref
		cf_last_time = world.time
		. += 0.04 * cf_stacks
	if(HAS_TRAIT(src, TRAIT_FOLLOW_THROUGH) && client && (world.time - client.last_move) <= 10)
		. += 0.1
	if(HAS_TRAIT(src, TRAIT_OPENING_SHOT))
		// Every pellet of one volley lands on the same tick and shares the verdict of its first pellet
		if(world.time != os_last_shot_time)
			os_volley_open = (world.time - os_last_shot_time) >= 30
		os_last_shot_time = world.time
		if(os_volley_open)
			. += 0.25

/// Critical hit chance in percent: 1% per point of Luck, plus 3% per More Criticals rank, +10% for Finesse or +6% for Built to Destroy.
/mob/proc/get_critical_hit_chance()
	. = clamp(special_l, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE) + (3 * get_perk_rank("more_criticals"))
	if(HAS_TRAIT(src, TRAIT_FINESSE))
		. += 10
	if(HAS_TRAIT(src, TRAIT_BUILT_TO_DESTROY))
		. += 6
	if(HAS_TRAIT(src, TRAIT_UNLUCKY))
		. = max(0, . - 5)

/// Damage multiplier for a critical hit, x1.5 normally and x2 with Better Criticals, +0.15 with Bloody Mess.
/mob/proc/get_critical_hit_multiplier()
	. = HAS_TRAIT(src, TRAIT_BETTER_CRITICALS) ? 2 : 1.5
	if(HAS_TRAIT(src, TRAIT_BLOODY_MESS))
		. += 0.15

/// Everything that happens on top of a critical hit landing. Called once per crit from the melee, unarmed, power fist and projectile paths.
/mob/proc/on_critical_hit(mob/living/target)
	wild_card_crit(target)
	if(HAS_TRAIT(src, TRAIT_BLOODY_MESS) && istype(target))
		target.add_splatter_floor(get_turf(target))
		target.visible_message(span_danger("[target] sprays blood across the ground!"), vision_distance = COMBAT_MESSAGE_RANGE)

/// Rolls for a critical hit. Returns the damage multiplier on a crit, or 1 if no crit.
/mob/proc/roll_critical_hit()
	if(prob(get_critical_hit_chance()))
		return get_critical_hit_multiplier()
	return 1

/// Super Slam!: 15% chance for a heavy blunt melee hit to put the target on the floor for 2 seconds.
/mob/proc/try_super_slam(mob/living/target, obj/item/I)
	if(!HAS_TRAIT(src, TRAIT_SUPER_SLAM) || target == src || !istype(target) || target.stat == DEAD)
		return
	if(I.damtype != BRUTE || I.sharpness != SHARP_NONE || I.w_class < WEIGHT_CLASS_BULKY || !prob(15))
		return
	target.visible_message(span_danger("[src] slams [target] off [target.p_their()] feet with [I]!"), span_userdanger("[src] slams you off your feet with [I]!"))
	target.DefaultCombatKnockdown(20)

/// Gametime (world.time) when Second Wind can save this mob again.
/mob/living/var/second_wind_ready_at = 0
/// While world.time is below this, Second Wind's grace window keeps this mob from dying outright.
/mob/living/var/second_wind_protected_until = 0

/mob/living/proc/is_second_wind_protected()
	return world.time < second_wind_protected_until

/// Second Wind: when a killing blow lands, Luck may let the mob cling on in critical condition instead. Heals just enough to climb back above the death threshold, grants a short window where follow-up hits can't kill them, and goes on a long cooldown. Returns TRUE if it saved the mob.
/mob/living/proc/try_second_wind()
	if(!HAS_TRAIT(src, TRAIT_SECOND_WIND) || world.time < second_wind_ready_at)
		return FALSE
	second_wind_ready_at = world.time + 10 MINUTES
	if(!prob(10 + (3 * special_l)))
		return FALSE
	second_wind_protected_until = world.time + SECOND_WIND_GRACE
	addtimer(CALLBACK(src, PROC_REF(end_second_wind)), SECOND_WIND_GRACE)
	var/remaining = max(0, HEALTH_THRESHOLD_DEAD - health) + 30
	var/amount = min(remaining, getBruteLoss())
	adjustBruteLoss(-amount, FALSE)
	remaining -= amount
	amount = min(remaining, getFireLoss())
	adjustFireLoss(-amount, FALSE)
	remaining -= amount
	amount = min(remaining, getOxyLoss())
	adjustOxyLoss(-amount, FALSE)
	remaining -= amount
	amount = min(remaining, getToxLoss())
	adjustToxLoss(-amount, FALSE)
	updatehealth()
	to_chat(src, span_userdanger("Against all odds, you cling to life! You can't be finished off for a few seconds."))
	visible_message(span_danger("[src] refuses to go down, dragging themselves back from the brink!"), ignored_mobs = list(src))
	return TRUE

/// The grace window is over, so anything still past the death threshold now actually kills.
/mob/living/proc/end_second_wind()
	if(QDELETED(src))
		return
	second_wind_protected_until = 0
	updatehealth()

/// Wild Card: a critical hit sometimes does something extra, either knocking the target off their feet or knocking what they're holding out of their hands.
/mob/proc/wild_card_crit(mob/living/target)
	if(!HAS_TRAIT(src, TRAIT_WILD_CARD) || !istype(target) || !prob(30))
		return
	var/obj/item/held = target.get_active_held_item()
	if(held && prob(50))
		target.dropItemToGround(held)
		to_chat(src, span_notice("Wild Card! You knock [held] out of [target]'s hands!"))
	else
		target.DefaultCombatKnockdown(30)
		to_chat(src, span_notice("Wild Card! You knock [target] off their feet!"))

/// Canonical way to change Luck mid-round. No cached/derived state currently keys off this one (loot multiplier and critfail/fumble chances are all read live), but kept consistent with the other six setters.
/mob/living/proc/set_special_l(new_value)
	special_l = clamp(new_value, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)

/// Fortune Finder rank (0-3) from the perk's mob traits.
/mob/proc/get_fortune_finder_rank()
	if(HAS_TRAIT(src, TRAIT_FORTUNE_FINDER_RANK3))
		return 3
	if(HAS_TRAIT(src, TRAIT_FORTUNE_FINDER_RANK2))
		return 2
	return HAS_TRAIT(src, TRAIT_FORTUNE_FINDER_RANK1) ? 1 : 0

/// Scrounger rank (0-3) from the perk's mob traits.
/mob/proc/get_scrounger_rank()
	if(HAS_TRAIT(src, TRAIT_SCROUNGER_RANK3))
		return 3
	if(HAS_TRAIT(src, TRAIT_SCROUNGER_RANK2))
		return 2
	return HAS_TRAIT(src, TRAIT_SCROUNGER_RANK1) ? 1 : 0

/// Fraction knocked off vending machine prices by the Trader perk. Negative for Haggler's Curse (a surcharge).
/mob/proc/get_trader_discount()
	if(HAS_TRAIT(src, TRAIT_HAGGLERS_CURSE))
		return -0.1
	if(HAS_TRAIT(src, TRAIT_TRADER_RANK2))
		return 0.15
	return HAS_TRAIT(src, TRAIT_TRADER_RANK1) ? 0.08 : 0

/// pickweight() that lets Fortune Finder reroll once (15% per rank) and keep whichever result is rarer.
/proc/pick_loot_with_fortune(list/table, mob/user)
	var/picked = pickweight(table)
	var/rank = user?.get_fortune_finder_rank()
	if(rank && prob(rank * 15))
		var/alt = pickweight(table)
		if(alt && (!picked || table[alt] < table[picked]))
			picked = alt
	return picked

/// Chance to fumble an attack entirely: a melee swing goes wide and misses, or a gun is fumbled and dropped before firing
/mob/proc/get_luck_critfail_chance()
	var/chance = 0
	switch(special_l)
		if(1)
			chance = 6
		if(2)
			chance = 3
		if(3)
			chance = 1
	return chance + get_jinxed_critfail_bonus()

/// Jinxed: whoever has the trait fumbles a lot more, and so does everyone within a few tiles of them.
/mob/proc/get_jinxed_critfail_bonus()
	if(HAS_TRAIT(src, TRAIT_JINXED))
		return 6
	for(var/mob/living/M in oview(5, src))
		if(HAS_TRAIT(M, TRAIT_JINXED))
			return 4
	return 0

/// Unlucky swingers risk fumbling (whiffing + a short self-stagger) on a Power Attack release.
/mob/living/proc/get_power_attack_fumble_chance()
	switch(special_l)
		if(1)
			return 8
		if(2)
			return 4
		if(3)
			return 2
	return 0

/// How much heat/condition-driven gun jam & cook-off chance gets scaled by luck - bad luck makes malfunctions more likely, good luck less
/mob/proc/get_luck_gun_jam_multiplier()
	// Index N corresponds directly to a special_l value of N (SPECIAL_MIN_ATTR_VALUE starts at 1)
	var/static/list/luck_jam_multiplier = list(1.8, 1.6, 1.4, 1.2, 1, 0.9, 0.8, 0.7, 0.6, 0.5)
	var/clamped_l = CLAMP(special_l, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	return (luck_jam_multiplier[clamped_l] || 1) * (HAS_TRAIT(src, TRAIT_LUCKY_BREAK) ? 0.6 : 1) * (HAS_TRAIT(src, TRAIT_BUILT_TO_DESTROY) ? 1.4 : 1) * (HAS_TRAIT(src, TRAIT_UNLUCKY) ? 1.4 : 1)

/// misc examine procs
/mob/proc/generate_special_examine_text()
	var/they = p_they()
	var/capital_they = capitalize(they)
	var/p_s = p_s()
	var/msg = "*---------*" //S:[special_s],P:[special_p],E:[special_e],C:[special_c],I:[special_i],A:[special_a],L:[special_l]<br>"
	msg += gen_strength_examine_text(capital_they, they, p_s)
	msg += gen_perception_examine_text(capital_they, they, p_s)
	msg += gen_endurance_examine_text(capital_they, they, p_s)
	msg += gen_charisma_examine_text(capital_they, they, p_s)
	msg += gen_intelligence_examine_text(capital_they, they, p_s)
	msg += gen_agility_examine_text(capital_they, they, p_s)
	msg += gen_luck_examine_text(capital_they, they, p_s)
	msg += "<br> *---------*"
	return msg

/mob/proc/gen_strength_examine_text(c_they, they, p_s)
	if(special_s <= 3)
		return "<br>This person looks puny, like a total noodle."
	if(special_s >= 7)
		return "<br>Simply built out of muscle, [they] could wrestle a deathclaw to death."

/mob/proc/gen_perception_examine_text(c_they, they, p_s)
	if(special_p <= 3)
		return "<br>Even with glasses, an elephant could easily sneak by [p_them()]."
	if(special_p >= 7)
		return "<br>A sharp and attentive gaze almost pierces through you, nothing gets past [p_them()] it seems."

/mob/proc/gen_endurance_examine_text(c_they, they, p_s)
	if(special_e <= 3)
		return "<br>It looks like a stiff breeze could tear [p_them()] in two."
	if(special_e >= 7)
		return "<br>As solid as an oak, [they] look[p_s] like [they] could run for miles on end."

/mob/proc/gen_charisma_examine_text(c_they, they, p_s)
	switch(special_c)
		if(1)
			return "<br>You struggle not to vomit looking at this horribly fugly creature."
		if(2)
			return "<br>[c_they] look[p_s] like a product of incest."
		if(3)
			return "<br>[c_they] look[p_s] kinda ugly."
		if(4)
			return "<br>[c_they] look[p_s] a little off appearance-wise."
		if(5)
			return "<br>[c_they] look[p_s] incredibly average."
		if(6)
			return "<br>[c_they] look[p_s] slightly better than your average waster."
		if(7)
			return "<br>[c_they] look[p_s] pretty damn good."
		if(8)
			return "<br>[c_they] look[p_s] strikingly great."
		if(9)
			return "<br>[c_they] look[p_s] exceptionally beautiful."
		if(10)
			return "<br>[c_they] [p_have()] a perfect beauty to [p_them()] leagues above the rest."

/mob/proc/gen_intelligence_examine_text(c_they, they, p_s)
	if(special_i <= 3)
		return "<br>[c_they] look[p_s] like [they]'d struggle to get water out of a boot with instructions printed on the heel."
	if(special_i >= 7)
		return "<br>A bright and careful gaze in [p_their()] eyes, [they] seem[p_s] to know much more than you."

/mob/proc/gen_agility_examine_text(c_they, they, p_s)
	if(special_a <= 3)
		return "<br>Maladroit and unbalanced, it is a wonder [they] can even stand straight."
	if(special_a >= 7)
		return "<br>Moving like a panther, it is a wonder you have even noticed that [they] [p_are()] here."

/mob/proc/gen_luck_examine_text(c_they, they, p_s)
	if(special_l <= 3)
		return "<br>Misfortune just seems to stick to [p_them()] like a fly to shit."
	if(special_l >= 7)
		return "<br>Somehow you just know that [they] [p_are()] as lucky as it gets."
