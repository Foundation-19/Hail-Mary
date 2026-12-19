/// Catalog-wide sanity checks for the perk/trait/liability system, so a typo in a blacklist or a rank chain fails CI instead of silently doing nothing in chargen
/datum/unit_test/quirk_catalog_integrity/Run()
	var/static/list/species_ids = list("ghoul", "smutant", "c27")
	TEST_ASSERT_EQUAL(length(SSquirks.quirks), length(SSquirks.quirk_names_by_path), "Two quirks share a name, so one of them can never be picked")

	for(var/list/group in SSquirks.quirk_blacklist)
		TEST_ASSERT(length(group) >= 2, "A quirk_blacklist group has fewer than two entries: [english_list(group)]")
		for(var/entry in group)
			if(isnull(SSquirks.quirks[entry]))
				TEST_FAIL("quirk_blacklist names '[entry]', which is not a quirk")

	for(var/name in SSquirks.quirks)
		var/datum/quirk/Q = SSquirks.quirks[name]
		var/requires = initial(Q.requires_quirk)
		TEST_ASSERT(!(requires && initial(Q.prereq_names)), "'[name]' sets both requires_quirk and prereq_names")
		if(requires)
			TEST_ASSERT(!isnull(SSquirks.quirks[requires]), "'[name]' requires '[requires]', which is not a quirk")
			var/datum/quirk/parent = SSquirks.quirks[requires]
			if(parent)
				TEST_ASSERT(initial(Q.value) >= initial(parent.value), "'[name]' costs less than the rank it replaces, '[requires]'")
			var/cur = name
			for(var/guard in 1 to 10)
				var/datum/quirk/step = SSquirks.quirks[cur]
				cur = step ? initial(step.requires_quirk) : null
				if(!cur)
					break
			TEST_ASSERT(!cur, "The rank chain of '[name]' never ends")
		for(var/prereq in SSquirks.prereq_list(name))
			TEST_ASSERT(!isnull(SSquirks.quirks[prereq]), "'[name]' lists the prerequisite '[prereq]', which is not a quirk")
		var/species = initial(Q.species_whitelist)
		TEST_ASSERT(!species || (species in species_ids), "'[name]' is whitelisted to the unknown species '[species]'")
		var/faction = initial(Q.faction_lock)
		if(faction)
			TEST_ASSERT(!isnull(GLOB.perk_faction_tabs[faction]), "'[name]' is locked to '[faction]', which has no entry in GLOB.perk_faction_tabs")
			for(var/f in splittext(faction, "|"))
				TEST_ASSERT((f in GLOB.faction_list) || f == FACTION_FOLLOWERS, "'[name]' is locked to the unknown faction '[f]'")
		if(initial(Q.is_trait))
			TEST_ASSERT_EQUAL(initial(Q.value), 0, "'[name]' is a trait but is not free")

/datum/unit_test/quirk_conflicts_and_prereqs/Run()
	TEST_ASSERT_EQUAL(SSquirks.find_conflict(list("Night Owl"), "Early Bird"), "Night Owl", "Early Bird did not conflict with Night Owl")
	TEST_ASSERT_EQUAL(SSquirks.find_conflict(list("Early Bird"), "Night Owl"), "Early Bird", "The blacklist is not symmetric")
	TEST_ASSERT(isnull(SSquirks.find_conflict(list("Early Bird"), "Early Bird")), "A quirk conflicted with itself")
	TEST_ASSERT(isnull(SSquirks.find_conflict(list("Rad Resistant I"), "Early Bird")), "Unrelated quirks conflicted")
	TEST_ASSERT(isnull(SSquirks.find_conflict(list("Rad Resistant I"), "Radiation Prone", "Rad Resistant I")), "The rank being replaced was still counted as a conflict")
	TEST_ASSERT_EQUAL(SSquirks.find_conflict(list("Tribal Roots"), "Khan Past"), "Tribal Roots", "Two backgrounds could be taken together")

	TEST_ASSERT(SSquirks.prereqs_met(list(), "Entomologist I"), "A quirk with no prerequisites was locked")
	TEST_ASSERT(!SSquirks.prereqs_met(list("Toughness I"), "Mutant Hide"), "Mutant Hide unlocked without Hulking Frame")
	TEST_ASSERT(SSquirks.prereqs_met(list("Hulking Frame"), "Mutant Hide"), "Hulking Frame did not unlock Mutant Hide")
	TEST_ASSERT(SSquirks.prereqs_met(list("Hulking Frame II"), "Mutant Hide"), "A higher rank of Hulking Frame did not unlock Mutant Hide")
	TEST_ASSERT(SSquirks.prereqs_met(list("Ferocious Loyalty"), "Cult of Personality"), "Any one prerequisite should unlock a quirk")
	TEST_ASSERT(SSquirks.prereqs_met(list("Leader II"), "Cult of Personality"), "Leader II did not satisfy a Leader I prerequisite")
	TEST_ASSERT(!SSquirks.prereqs_met(list("Trader I"), "Cult of Personality"), "An unrelated perk satisfied a prerequisite")

	TEST_ASSERT_EQUAL(SSquirks.prereq_dependent(list("Hulking Frame", "Mutant Hide"), "Hulking Frame"), "Mutant Hide", "Dropping Hulking Frame did not orphan Mutant Hide")
	TEST_ASSERT(isnull(SSquirks.prereq_dependent(list("Hulking Frame", "Mutant Hide"), "Hulking Frame", "Hulking Frame II")), "Ranking Hulking Frame up wrongly orphaned Mutant Hide")
	TEST_ASSERT(isnull(SSquirks.prereq_dependent(list("Leader I", "Ferocious Loyalty", "Cult of Personality"), "Leader I")), "Cult of Personality lost its prerequisite despite a second one")

	var/datum/job/legionary = new
	legionary.faction = FACTION_LEGION
	var/datum/job/ranger = new
	ranger.faction = FACTION_RANGER
	TEST_ASSERT(SSquirks.job_in_factions(legionary, FACTION_LEGION), "A Legion job did not match a Legion lock")
	TEST_ASSERT(!SSquirks.job_in_factions(legionary, FACTION_LOCK_NCR_RANGERS), "A Legion job matched an NCR lock")
	TEST_ASSERT(SSquirks.job_in_factions(ranger, FACTION_LOCK_NCR_RANGERS), "A Ranger job did not match the NCR-and-Rangers lock")
	TEST_ASSERT(SSquirks.job_in_factions(ranger, null), "An unlocked quirk rejected a job")
	qdel(legionary)
	qdel(ranger)

/datum/unit_test/quirk_conditional_special/Run()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	H.add_quirk(SSquirks.quirks["Claustrophobia"], FALSE)
	var/datum/quirk/modular/trait_claustrophobia/Q
	for(var/datum/quirk/held in H.roundstart_quirks)
		if(istype(held, /datum/quirk/modular/trait_claustrophobia))
			Q = held
	TEST_ASSERT(Q, "Claustrophobia was not added")
	var/agility = H.special_a
	var/perception = H.special_p
	Q.set_cond_special("indoors", list("p" = -1, "a" = -1))
	TEST_ASSERT_EQUAL(H.special_a, agility - 1, "The conditional Agility penalty was not applied")
	TEST_ASSERT_EQUAL(H.special_p, perception - 1, "The conditional Perception penalty was not applied")
	Q.set_cond_special("indoors", list("p" = -1, "a" = -1))
	TEST_ASSERT_EQUAL(H.special_a, agility - 1, "Repeating the same state stacked the penalty")
	Q.set_cond_special("outdoors", null)
	TEST_ASSERT_EQUAL(H.special_a, agility, "Leaving the state did not undo the penalty")
	Q.set_cond_special("indoors", list("p" = -1, "a" = -1))
	H.remove_quirk(/datum/quirk/modular/trait_claustrophobia)
	TEST_ASSERT_EQUAL(H.special_a, agility, "Removing the quirk left an Agility penalty behind")
	TEST_ASSERT_EQUAL(H.special_p, perception, "Removing the quirk left a Perception penalty behind")

/datum/unit_test/quirk_party_perks/Run()
	var/mob/living/carbon/human/A = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/B = allocate(/mob/living/carbon/human)
	A.add_quirk(SSquirks.quirks["Ferocious Loyalty"], FALSE)
	A.add_quirk(SSquirks.quirks["Centurion's Eye"], FALSE)
	var/datum/quirk/modular/ferocious_loyalty/loyalty
	var/datum/quirk/modular/centurions_eye/eye
	for(var/datum/quirk/held in A.roundstart_quirks)
		if(istype(held, /datum/quirk/modular/ferocious_loyalty))
			loyalty = held
		if(istype(held, /datum/quirk/modular/centurions_eye))
			eye = held
	TEST_ASSERT(loyalty && eye, "The party perks were not added")
	var/resistance = A.physiology.damage_resistance
	var/stun = B.physiology.stun_mod
	A.health = 20
	loyalty.on_process()
	TEST_ASSERT_EQUAL(A.physiology.damage_resistance, resistance, "Ferocious Loyalty worked without a party")
	var/datum/party/P = new(A)
	P.add_member(B)
	loyalty.on_process()
	TEST_ASSERT(A.physiology.damage_resistance > resistance, "Ferocious Loyalty did not work with a party member nearby")
	eye.on_process()
	TEST_ASSERT(B.physiology.stun_mod < stun, "Centurion's Eye did not shield a party member")
	P.remove_member(B, TRUE)
	loyalty.on_process()
	TEST_ASSERT_EQUAL(A.physiology.damage_resistance, resistance, "Ferocious Loyalty stayed active after the party member left")
	B.remove_status_effect(/datum/status_effect/centurion_ward)
	TEST_ASSERT_EQUAL(B.physiology.stun_mod, stun, "Centurion's ward did not restore stun resistance")
	P.remove_member(A, TRUE)

/datum/unit_test/quirk_hook_traits/Run()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/list/expected = list(
		"Fast Shot" = TRAIT_FAST_SHOT,
		"One Hander" = TRAIT_ONE_HANDER,
		"Loose Cannon" = TRAIT_LOOSE_CANNON,
		"Chem Reliant" = TRAIT_CHEM_RELIANT,
		"Chem Resistant" = TRAIT_CHEM_RESISTANT,
		"Field Surgeon" = TRAIT_FIELD_SURGEON,
		"Doctrine of the Apocalypse" = TRAIT_DOCTRINE,
		"Rapid Reload" = TRAIT_RAPID_RELOAD,
		"Run n' Gun" = TRAIT_RUN_N_GUN,
		"Shotgun Surgeon" = TRAIT_SHOTGUN_SURGEON,
		"Laser Commander" = TRAIT_LASER_COMMANDER,
		"Opening Shot" = TRAIT_OPENING_SHOT,
		"Piercing Strike" = TRAIT_PIERCING_STRIKE,
		"Super Slam!" = TRAIT_SUPER_SLAM,
		"Paralyzing Palm" = TRAIT_PARALYZING_PALM,
		"Riposte" = TRAIT_RIPOSTE,
		"Grenadier" = TRAIT_GRENADIER,
		"Hit the Deck" = TRAIT_HIT_THE_DECK,
		"Breaker" = TRAIT_BREAKER,
		"Iron Grip" = TRAIT_IRON_GRIP,
		"Snap Swing" = TRAIT_SNAP_SWING,
		"Conserve Strength" = TRAIT_CONSERVE_STRENGTH,
		"Momentum" = TRAIT_MOMENTUM,
		"Sweeping Arc" = TRAIT_SWEEPING_ARC,
		"Headsman" = TRAIT_HEADSMAN,
		"Concussive Blow" = TRAIT_CONCUSSIVE_BLOW,
		"Pounce" = TRAIT_POUNCE,
		"Addictive Personality" = TRAIT_ADDICTIVE_PERSONALITY,
		"Shell-Shocked" = TRAIT_SHELL_SHOCKED,
	)
	for(var/quirk_name in expected)
		var/trait = expected[quirk_name]
		var/quirk_path = SSquirks.quirks[quirk_name]
		TEST_ASSERT(quirk_path, "[quirk_name] is not a registered quirk")
		H.add_quirk(quirk_path, FALSE)
		TEST_ASSERT(HAS_TRAIT(H, trait), "[quirk_name] did not apply its trait")
		H.remove_quirk(quirk_path)
		TEST_ASSERT(!HAS_TRAIT(H, trait), "Removing [quirk_name] left its trait behind")

/datum/unit_test/quirk_combat_hooks/Run()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/dummy = allocate(/mob/living/carbon/human)

	var/reload_before = H.get_agility_gun_speed_multiplier()
	ADD_TRAIT(H, TRAIT_RAPID_RELOAD, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(H.get_agility_gun_speed_multiplier(), reload_before * 0.75, "Rapid Reload did not shorten reload time by 25%")
	REMOVE_TRAIT(H, TRAIT_RAPID_RELOAD, TRAIT_GENERIC)

	ADD_TRAIT(H, TRAIT_OPENING_SHOT, TRAIT_GENERIC)
	H.os_last_shot_time = world.time - 100
	TEST_ASSERT_EQUAL(H.get_shot_perk_damage_mult(dummy), 1.25, "Opening Shot did not boost the first shot after a pause")
	TEST_ASSERT_EQUAL(H.get_shot_perk_damage_mult(dummy), 1.25, "Opening Shot did not boost every pellet of the opening volley")
	H.os_last_shot_time = world.time - 5
	TEST_ASSERT_EQUAL(H.get_shot_perk_damage_mult(dummy), 1, "Opening Shot boosted a follow-up shot")

	var/obj/item/grenade/nade = allocate(/obj/item/grenade)
	TEST_ASSERT_EQUAL(nade.get_fuse_time(H, null), nade.det_time, "A non-Grenadier got a modified fuse")
	ADD_TRAIT(H, TRAIT_GRENADIER, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(nade.get_fuse_time(H, null), round(nade.det_time * 0.6), "Grenadier did not shorten the fuse")
	TEST_ASSERT_EQUAL(nade.get_fuse_time(H, 7), 7, "Grenadier overrode an explicit fuse delay")

	var/windup_before = H.get_power_attack_windup_multiplier()
	ADD_TRAIT(H, TRAIT_SNAP_SWING, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(H.get_power_attack_windup_multiplier(), windup_before * POWER_ATTACK_SNAP_SWING_WINDUP_MULT, "Snap Swing did not shorten Power Attack windups")

	var/stamina_before = H.get_strength_power_attack_stamina_multiplier()
	ADD_TRAIT(H, TRAIT_CONSERVE_STRENGTH, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(H.get_strength_power_attack_stamina_multiplier(), stamina_before * POWER_ATTACK_CONSERVE_STAMINA_MULT, "Conserve Strength did not cut Power Attack stamina cost")

	var/flinch_before = H.get_power_attack_flinch_threshold()
	var/shrugs_before = H.get_power_attack_max_shrugs()
	ADD_TRAIT(H, TRAIT_IRON_GRIP, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(H.get_power_attack_flinch_threshold(), flinch_before * POWER_ATTACK_IRON_GRIP_THRESHOLD_MULT, "Iron Grip did not raise the flinch threshold")
	TEST_ASSERT_EQUAL(H.get_power_attack_max_shrugs(), shrugs_before + POWER_ATTACK_IRON_GRIP_EXTRA_SHRUGS, "Iron Grip did not allow extra gritted hits")

	var/obj/item/lunge_weapon = allocate(/obj/item)
	var/datum/power_attack/lunge/lunge = return_power_attack_datum(/datum/power_attack/lunge)
	var/lunge_before = lunge.get_lunge_range(lunge_weapon, H)
	ADD_TRAIT(H, TRAIT_POUNCE, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(lunge.get_lunge_range(lunge_weapon, H), lunge_before + 1, "Pounce did not extend Lunge range")

	ADD_TRAIT(H, TRAIT_HEADSMAN, TRAIT_GENERIC)
	var/datum/power_attack/execute/execute = return_power_attack_datum(/datum/power_attack/execute)
	var/execute_with_perk = execute.get_effective_damage_multiplier(H, lunge_weapon, dummy, 1)
	REMOVE_TRAIT(H, TRAIT_HEADSMAN, TRAIT_GENERIC)
	TEST_ASSERT(execute_with_perk > execute.get_effective_damage_multiplier(H, lunge_weapon, dummy, 1), "Headsman did not lift Execute against a healthy target")

/datum/unit_test/quirk_radiation_prone/Run()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/before = H.get_special_rad_resist_multiplier()
	H.add_quirk(SSquirks.quirks["Radiation Prone"], FALSE)
	TEST_ASSERT_EQUAL(H.get_special_rad_resist_multiplier(), before * 1.25, "Radiation Prone did not raise radiation uptake by 25%")
	H.remove_quirk(/datum/quirk/modular/radiation_prone)
	TEST_ASSERT_EQUAL(H.get_special_rad_resist_multiplier(), before, "Removing Radiation Prone did not restore radiation uptake")

/// A liability (negative-value Perk, e.g. Haggler's Curse) must never be blocked by the max-beneficial-Perks cap, which should only gate positive-value Perks
/datum/unit_test/quirk_liability_beneficial_cap
	var/old_quirk_points

/datum/unit_test/quirk_liability_beneficial_cap/Run()
	old_quirk_points = CONFIG_GET(number/quirk_points)
	CONFIG_SET(number/quirk_points, 999) //keep the Perk Point balance comfortably positive so only the beneficial-Perk cap is under test

	var/datum/preferences/P = new
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)

	var/list/filler = list()
	for(var/name in SSquirks.quirk_points)
		if(SSquirks.quirk_points[name] <= 0 || name == "Trader I" || name == "Trader II" || name == "Toughness I")
			continue //skip liabilities/traits, Haggler's Curse's blacklisted partners, and the perk reserved below for the cap sanity check
		filler += name
		if(length(filler) >= P.GetMaxQuirks())
			break
	TEST_ASSERT_EQUAL(length(filler), P.GetMaxQuirks(), "Not enough beneficial Perks exist in the catalog to fill the beneficial Perk cap for this test")
	P.all_quirks = filler.Copy()
	TEST_ASSERT(P.GetPositiveQuirkCount() >= P.GetMaxQuirks(), "Test setup did not actually reach the beneficial Perk cap")

	P.process_link(H, list("preference" = "trait", "task" = "update", "trait" = "Haggler's Curse"))
	TEST_ASSERT(("Haggler's Curse" in P.all_quirks), "A liability was wrongly blocked by the beneficial Perk cap")

	P.process_link(H, list("preference" = "trait", "task" = "update", "trait" = "Toughness I"))
	TEST_ASSERT(!("Toughness I" in P.all_quirks), "The beneficial Perk cap no longer blocks a genuine beneficial Perk")

/datum/unit_test/quirk_liability_beneficial_cap/Destroy()
	CONFIG_SET(number/quirk_points, old_quirk_points)
	return ..()
