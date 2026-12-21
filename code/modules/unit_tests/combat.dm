/datum/unit_test/harm_punch/Run()
	var/mob/living/carbon/human/puncher = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)

	// Avoid all randomness in tests
	ADD_TRAIT(puncher, TRAIT_PERFECT_ATTACKER, INNATE_TRAIT)

	puncher.a_intent_change(INTENT_HARM)
	victim.attack_hand(puncher)

	TEST_ASSERT(victim.getBruteLoss() > 0, "Victim took no brute damage after being punched")

/datum/unit_test/harm_melee/Run()
	var/mob/living/carbon/human/tider = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)

	tider.put_in_active_hand(toolbox, forced = TRUE)
	tider.a_intent_change(INTENT_HARM)
	victim.attackby(toolbox, tider)

	TEST_ASSERT(victim.getBruteLoss() > 0, "Victim took no brute damage after being hit by a toolbox")

/datum/unit_test/harm_different_damage/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	var/obj/item/weldingtool/welding_tool = allocate(/obj/item/weldingtool)

	attacker.put_in_active_hand(welding_tool, forced = TRUE)
	attacker.a_intent_change(INTENT_HARM)
	welding_tool.attack_self(attacker) // Turn it on
	victim.attackby(welding_tool, attacker)

	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 0, "Victim took brute damage from a lit welding tool")
	TEST_ASSERT(victim.getFireLoss() > 0, "Victim took no burn damage after being hit by a lit welding tool")

/datum/unit_test/attack_chain
	var/attack_hit
	var/post_attack_hit
	var/pre_attack_hit

/datum/unit_test/attack_chain/proc/attack_hit()
	attack_hit = TRUE

/datum/unit_test/attack_chain/proc/post_attack_hit()
	post_attack_hit = TRUE

/datum/unit_test/attack_chain/proc/pre_attack_hit()
	pre_attack_hit = TRUE

/datum/unit_test/attack_chain/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)

	RegisterSignal(toolbox, COMSIG_ITEM_PRE_ATTACK, PROC_REF(pre_attack_hit))
	RegisterSignal(toolbox, COMSIG_ITEM_ATTACK, PROC_REF(attack_hit))
	RegisterSignal(toolbox, COMSIG_ITEM_AFTERATTACK, PROC_REF(post_attack_hit))

	attacker.put_in_active_hand(toolbox, forced = TRUE)
	attacker.a_intent_change(INTENT_HARM)
	toolbox.melee_attack_chain(attacker, victim)

	TEST_ASSERT(pre_attack_hit, "Pre-attack signal was not fired")
	TEST_ASSERT(attack_hit, "Attack signal was not fired")
	TEST_ASSERT(post_attack_hit, "Post-attack signal was not fired")

/datum/unit_test/kill_credit
	var/hits = 0
	var/kills = 0

/datum/unit_test/kill_credit/proc/on_hit(datum/source, mob/living/victim, damage, atom/hit_source)
	hits++

/datum/unit_test/kill_credit/proc/on_kill(datum/source, mob/living/victim)
	kills++

/datum/unit_test/kill_credit/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/victim = allocate(/mob/living/simple_animal/hostile)
	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)

	ADD_TRAIT(attacker, TRAIT_PERFECT_ATTACKER, INNATE_TRAIT)
	victim.maxHealth = 20
	victim.health = 20
	RegisterSignal(attacker, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))
	RegisterSignal(attacker, COMSIG_MOB_KILLED_MOB, PROC_REF(on_kill))
	attacker.put_in_active_hand(toolbox, forced = TRUE)
	attacker.a_intent_change(INTENT_HARM)

	victim.attackby(toolbox, attacker)
	TEST_ASSERT_EQUAL(hits, 1, "A damaging melee hit did not send COMSIG_MOB_LANDED_HIT exactly once")
	TEST_ASSERT_EQUAL(kills, 0, "COMSIG_MOB_KILLED_MOB fired for a hit that did not kill")
	for(var/i in 1 to 10)
		if(victim.stat == DEAD)
			break
		victim.attackby(toolbox, attacker)
	TEST_ASSERT_EQUAL(victim.stat, DEAD, "The toolbox never killed the victim")
	TEST_ASSERT_EQUAL(kills, 1, "The killing blow did not credit the attacker exactly once")

/datum/unit_test/kill_credit_expiry
	var/kills = 0

/datum/unit_test/kill_credit_expiry/proc/on_kill(datum/source, mob/living/victim)
	kills++

/datum/unit_test/kill_credit_expiry/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/no_damage = allocate(/mob/living/simple_animal/hostile)
	var/mob/living/simple_animal/hostile/stale = allocate(/mob/living/simple_animal/hostile)
	var/mob/living/simple_animal/hostile/fresh = allocate(/mob/living/simple_animal/hostile)
	RegisterSignal(attacker, COMSIG_MOB_KILLED_MOB, PROC_REF(on_kill))

	// An interaction that did no damage must not leave kill credit behind
	no_damage.prime_damage_credit(attacker)
	no_damage.register_damage_from(attacker, 0)
	no_damage.death()
	TEST_ASSERT_EQUAL(kills, 0, "A zero-damage interaction was credited with a kill")

	stale.register_damage_from(attacker, 5)
	stale.last_damager_time = world.time - KILL_CREDIT_WINDOW - 1
	stale.death()
	TEST_ASSERT_EQUAL(kills, 0, "A hit older than KILL_CREDIT_WINDOW was credited with a kill")

	fresh.register_damage_from(attacker, 5)
	fresh.death()
	TEST_ASSERT_EQUAL(kills, 1, "A recent damager was not credited when the victim died of something else")

/datum/unit_test/hostile_stagger/Run()
	var/mob/living/simple_animal/hostile/victim = allocate(/mob/living/simple_animal/hostile)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human)

	victim.ai_stagger(15)
	TEST_ASSERT(world.time < victim.ai_stagger_until, "ai_stagger() did not set a stagger window")
	TEST_ASSERT(!COOLDOWN_FINISHED(victim, melee_cooldown), "ai_stagger() did not delay the next melee swing")
	TEST_ASSERT(!victim.AttackingTarget(), "A staggered mob was still allowed to attack")
	TEST_ASSERT(!victim.OpenFire(target), "A staggered mob was still allowed to fire")

/// A mob whose bullet_act never reaches the parent, like the renegade
/mob/living/simple_animal/hostile/unit_test_bullet_eater/bullet_act(obj/item/projectile/P, def_zone)
	adjustBruteLoss(5)
	return BULLET_ACT_HIT

/datum/unit_test/attack_credit
	var/hits = 0
	var/kills = 0

/datum/unit_test/attack_credit/proc/on_hit(datum/source, mob/living/victim, damage, atom/hit_source)
	hits++

/datum/unit_test/attack_credit/proc/on_kill(datum/source, mob/living/victim)
	kills++

/datum/unit_test/attack_credit/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/victim = allocate(/mob/living/simple_animal/hostile)
	var/mob/living/simple_animal/hostile/unit_test_bullet_eater/eater = allocate(/mob/living/simple_animal/hostile/unit_test_bullet_eater)
	var/mob/living/simple_animal/hostile/burning = allocate(/mob/living/simple_animal/hostile)
	for(var/mob/living/simple_animal/hostile/M in list(victim, eater, burning))
		M.maxHealth = 20
		M.health = 20
	RegisterSignal(attacker, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))
	RegisterSignal(attacker, COMSIG_MOB_KILLED_MOB, PROC_REF(on_kill))

	// Damage dealt by an attack path with no attribution of its own is credited by the wrapper
	var/list/snapshot = attacker.start_attack_credit(victim)
	victim.adjustBruteLoss(5)
	attacker.end_attack_credit(snapshot)
	TEST_ASSERT_EQUAL(hits, 1, "The attack credit wrapper did not report a landed hit")

	// An attack that already registered its own damage is not reported twice
	snapshot = attacker.start_attack_credit(victim)
	victim.adjustBruteLoss(5)
	victim.register_damage_from(attacker, 5)
	attacker.end_attack_credit(snapshot)
	TEST_ASSERT_EQUAL(hits, 2, "A hit that was already attributed was signalled twice")

	snapshot = attacker.start_attack_credit(victim)
	victim.adjustBruteLoss(100)
	attacker.end_attack_credit(snapshot)
	TEST_ASSERT_EQUAL(victim.stat, DEAD, "The victim survived lethal damage")
	TEST_ASSERT_EQUAL(kills, 1, "A killing blow through the attack credit wrapper did not credit the attacker")

	// A bullet_act that skips the parent is still attributed through deliver_to()
	var/obj/item/projectile/bullet = allocate(/obj/item/projectile)
	bullet.firer = attacker
	var/before = hits
	bullet.deliver_to(eater, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(hits, before + 1, "A projectile hit on a mob with its own bullet_act was not attributed")

	// Burning gets a longer kill window than a normal hit
	burning.register_damage_from(attacker, 5)
	burning.on_fire = TRUE
	burning.last_damager_time = world.time - KILL_CREDIT_WINDOW - 1
	burning.death()
	TEST_ASSERT_EQUAL(kills, 2, "A mob that burned to death was not credited to the person who set it alight")

/datum/unit_test/rank_book_quirk_conflict/Run()
	var/mob/living/carbon/human/reader = allocate(/mob/living/carbon/human)
	var/obj/item/book/granter/trait/rank/fleet_footed/book = allocate(/obj/item/book/granter/trait/rank/fleet_footed)
	TEST_ASSERT(isnull(SSquirks.get_conflicting_quirk(reader, /datum/quirk/modular/fleet_footed)), "A human with no quirks reported a conflict")

	reader.add_quirk(SSquirks.quirks["Slow Poke"], FALSE)
	TEST_ASSERT_EQUAL(SSquirks.get_conflicting_quirk(reader, /datum/quirk/modular/fleet_footed), "Slow Poke", "Slow Poke did not conflict with Fleet Footed")
	reader.special_a = 10
	TEST_ASSERT(book.already_known(reader), "A skill book could be read despite a conflicting quirk")

/datum/unit_test/legacy_trait_book_rank_overlap/Run()
	var/mob/living/carbon/human/reader = allocate(/mob/living/carbon/human)
	reader.mind = new /datum/mind()
	reader.special_i = 5
	reader.add_quirk(SSquirks.quirks["Chemist I"], FALSE)
	TEST_ASSERT(reader.has_quirk(/datum/quirk/chemwhiz_rank1), "Chemist I was not granted")

	// A Chemist I holder finding the legacy "Big Book of Science" should rank up, not get blocked.
	var/obj/item/book/granter/trait/chemistry/legacy_book = allocate(/obj/item/book/granter/trait/chemistry)
	TEST_ASSERT(!legacy_book.already_known(reader), "A Chemist I holder was blocked from reading the legacy chemistry book")
	legacy_book.on_reading_finished(reader)
	TEST_ASSERT(reader.has_quirk(/datum/quirk/chemwhiz_rank2), "Chemist II was not granted after reading the legacy chemistry book")
	TEST_ASSERT(!reader.has_quirk(/datum/quirk/chemwhiz_rank1), "Chemist I was left behind after ranking up via the legacy book")

	// A fresh reader with no Chemist rank yet should still get the book's original one-shot grant.
	var/mob/living/carbon/human/virgin_reader = allocate(/mob/living/carbon/human)
	var/obj/item/book/granter/trait/chemistry/fresh_book = allocate(/obj/item/book/granter/trait/chemistry)
	TEST_ASSERT(!fresh_book.already_known(virgin_reader), "A reader with no Chemist rank was blocked from the legacy chemistry book")
	fresh_book.on_reading_finished(virgin_reader)
	TEST_ASSERT(HAS_TRAIT(virgin_reader, TRAIT_CHEMWHIZ), "The legacy chemistry book did not grant its flat trait to a first-time reader")
	TEST_ASSERT(!virgin_reader.has_quirk(/datum/quirk/chemwhiz_rank1), "The legacy chemistry book unexpectedly granted a rank quirk to a first-time reader")

/datum/unit_test/climate_exposure/Run()
	var/mob/living/carbon/human/normal = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/intolerant = allocate(/mob/living/carbon/human)
	intolerant.physiology.cold_mod = 1.4
	// Whatever the time of day, aim for a fixed ambient temperature
	var/base = normal.get_climate_ambient()
	normal.climate_temp_offset = CLIMATE_COMFORT_MIN - 20 - base
	intolerant.climate_temp_offset = CLIMATE_COMFORT_MIN - 20 - base

	TEST_ASSERT(normal.get_climate_target() < 0, "A freezing ambient did not produce cold exposure")
	TEST_ASSERT(intolerant.get_climate_target() < normal.get_climate_target(), "Cold Intolerant did not make cold exposure worse")

	normal.handle_climate()
	TEST_ASSERT(normal.climate_exposure < 0 && normal.bodytemperature < BODYTEMP_NORMAL, "Cold exposure did not chill the body")

	normal.climate_temp_offset = CLIMATE_INDOOR_TEMP - base
	for(var/i in 1 to 200)
		normal.handle_climate()
	TEST_ASSERT_EQUAL(normal.climate_exposure, 0, "Exposure did not wear off in a comfortable ambient")
	TEST_ASSERT_EQUAL(normal.bodytemperature, BODYTEMP_NORMAL, "Body temperature did not recover")

/datum/unit_test/climate_effects/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	victim.climate_temp_offset = -100
	victim.climate_exposure = -CLIMATE_EXPOSURE_MAX
	victim.handle_climate()
	TEST_ASSERT(victim.getFireLoss() > 0, "Severe cold did not cause frostbite damage")
	TEST_ASSERT(victim.has_movespeed_modifier(/datum/movespeed_modifier/cold), "Severe cold did not slow the victim")

	victim.adjustFireLoss(victim.maxHealth * 0.8 - victim.getFireLoss())
	var/before = victim.getFireLoss()
	victim.handle_climate()
	TEST_ASSERT_EQUAL(victim.getFireLoss(), before, "Climate damage went past the health floor")

/datum/unit_test/climate_heat_source/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	var/obj/structure/campfire/fire = allocate(/obj/structure/campfire, get_turf(victim))
	victim.climate_temp_offset = -40
	var/cold = victim.get_climate_ambient()
	fire.fire()
	var/warmed = victim.get_climate_ambient()
	TEST_ASSERT(warmed > cold, "A lit campfire did not warm someone standing next to it")
	TEST_ASSERT(warmed <= CLIMATE_HEAT_SOURCE_CAP, "A fire pushed the ambient temperature past its cap")

	fire.fuel = 0
	fire.process()
	TEST_ASSERT(!fire.fired, "A campfire that ran out of fuel kept burning")
	TEST_ASSERT(!(fire in GLOB.climate_heat_sources), "A burnt out campfire stayed in the heat source registry")
	fire.fuel = 300
	TEST_ASSERT_EQUAL(victim.get_climate_ambient(), cold, "A refuelled campfire warmed someone without being relit")
	fire.fire()
	TEST_ASSERT(victim.get_climate_ambient() > cold, "Relighting a refuelled campfire did not warm someone again")

/datum/unit_test/climate_indoor_drift/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	var/area/A = get_area(victim)
	var/old_outdoors = A.outdoors
	var/old_leak = A.climate_leak
	var/old_lag = A.climate_lag
	var/old_temp = A.climate_indoor_temp
	var/old_stamp = A.climate_indoor_stamp
	A.outdoors = FALSE

	var/outdoor = climate_phase_temp(SSnightcycle.current_time)
	A.climate_leak = 1
	A.climate_lag = CLIMATE_LAG_DEFAULT
	A.climate_indoor_temp = CLIMATE_INDOOR_TEMP
	A.climate_indoor_stamp = world.time - 60 SECONDS
	var/drifted = A.get_climate_temp()
	if(outdoor != CLIMATE_INDOOR_TEMP)
		TEST_ASSERT((drifted - CLIMATE_INDOOR_TEMP) * (outdoor - CLIMATE_INDOOR_TEMP) > 0, "A room did not drift towards the outdoor temperature")
		TEST_ASSERT(abs(drifted - CLIMATE_INDOOR_TEMP) < abs(outdoor - CLIMATE_INDOOR_TEMP), "A room matched the outdoors instantly instead of lagging behind it")
	TEST_ASSERT_EQUAL(victim.get_climate_ambient(), drifted + victim.climate_temp_offset + victim.get_climate_warmth(), "Someone indoors did not feel the temperature of the room")

	A.climate_leak = 0
	A.climate_indoor_temp = CLIMATE_INDOOR_TEMP
	A.climate_indoor_stamp = world.time - 600 SECONDS
	TEST_ASSERT_EQUAL(A.get_climate_temp(), CLIMATE_INDOOR_TEMP, "A sealed room changed temperature")

	A.outdoors = old_outdoors
	A.climate_leak = old_leak
	A.climate_lag = old_lag
	A.climate_indoor_temp = old_temp
	A.climate_indoor_stamp = old_stamp

/datum/unit_test/climate_wetness/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	victim.climate_temp_offset = CLIMATE_COMFORT_MIN - 10 - victim.get_climate_ambient()
	var/dry_cold = victim.get_climate_target()
	victim.adjust_climate_wetness(CLIMATE_WET_MAX * 2)
	TEST_ASSERT_EQUAL(victim.climate_wetness, CLIMATE_WET_MAX, "Wetness went past its cap")
	TEST_ASSERT(victim.get_climate_target() < dry_cold, "Being soaked did not make the cold worse")

	victim.climate_temp_offset = 0
	victim.climate_temp_offset = CLIMATE_COMFORT_MAX + 5 - victim.get_climate_ambient()
	var/wet_heat = victim.get_climate_target()
	victim.climate_wetness = 0
	TEST_ASSERT(wet_heat < victim.get_climate_target(), "Being soaked did not take the edge off the heat")

	victim.adjust_climate_wetness(CLIMATE_WET_MAX)
	victim.dry_off()
	TEST_ASSERT(victim.climate_wetness < CLIMATE_WET_MAX, "A soaked person never dried off")
	TEST_ASSERT(isnull(get_active_weather(victim)), "A weather was reported with none running")

/datum/unit_test/climate_clothing/Run()
	var/mob/living/carbon/human/bare = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/coated = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/armored = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/ragged = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/duster = allocate(/mob/living/carbon/human)
	for(var/mob/living/carbon/human/H in list(coated, armored, duster))
		H.equip_to_slot(allocate(/obj/item/clothing/under/color/grey), SLOT_W_UNIFORM)
	ragged.equip_to_slot(allocate(/obj/item/clothing/under/f13/rag), SLOT_W_UNIFORM)
	coated.equip_to_slot(allocate(/obj/item/clothing/suit/hooded/wintercoat), SLOT_WEAR_SUIT)
	armored.equip_to_slot(allocate(/obj/item/clothing/suit/armor/heavy), SLOT_WEAR_SUIT)
	duster.equip_to_slot(allocate(/obj/item/clothing/suit/armor/light/duster), SLOT_WEAR_SUIT)

	TEST_ASSERT(coated.get_climate_insulation() > bare.get_climate_insulation(), "A winter coat added no insulation")
	TEST_ASSERT(coated.get_climate_insulation() >= armored.get_climate_insulation(), "A winter coat kept the cold out worse than heavy armor")
	TEST_ASSERT(ragged.get_climate_insulation() < duster.get_climate_insulation(), "Rags insulated as well as a proper outfit")
	TEST_ASSERT(armored.get_climate_heat_trap() > duster.get_climate_heat_trap(), "Heavy armor did not trap more heat than a duster")
	TEST_ASSERT(coated.get_climate_insulation() <= CLIMATE_INSULATION_MAX, "Insulation went past its cap")

	var/before = coated.get_climate_insulation()
	coated.equip_to_slot(allocate(/obj/item/clothing/neck/scarf), SLOT_NECK)
	var/with_scarf = coated.get_climate_insulation()
	TEST_ASSERT(with_scarf > before, "A scarf around the neck added no insulation")
	coated.equip_to_slot(allocate(/obj/item/clothing/mask/balaclava), SLOT_WEAR_MASK)
	TEST_ASSERT(coated.get_climate_insulation() > with_scarf, "A balaclava added no insulation")

	bare.climate_temp_offset = -40
	coated.climate_temp_offset = -40
	TEST_ASSERT(coated.get_climate_target() > bare.get_climate_target(), "Warm clothing did not soften the cold")

/datum/unit_test/climate_species/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/ghoul = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/mutant = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/robot = allocate(/mob/living/carbon/human)
	ghoul.set_species(/datum/species/ghoul)
	mutant.set_species(/datum/species/smutant)
	robot.set_species(/datum/species/c27)
	var/list/everyone = list(human, ghoul, mutant, robot)
	// Whatever area the arena is in, aim for fixed absolute temperatures
	var/base = human.get_climate_ambient()

	for(var/mob/living/carbon/human/H in everyone)
		TEST_ASSERT(H.climate_applies(), "[H.dna.species.name] was exempt from the climate")
		H.climate_temp_offset = CLIMATE_COMFORT_MIN - 10 - base
	TEST_ASSERT(human.get_climate_target() < 0, "A human felt no cold")
	TEST_ASSERT(ghoul.get_climate_target() > human.get_climate_target(), "A ghoul did not feel the cold less than a human")
	TEST_ASSERT(mutant.get_climate_target() > ghoul.get_climate_target(), "A super mutant did not feel the cold less than a ghoul")
	TEST_ASSERT_EQUAL(robot.get_climate_target(), 0, "A C-27 felt the cold")

	for(var/mob/living/carbon/human/H in everyone)
		H.climate_temp_offset = CLIMATE_COMFORT_MAX + 10 - base
	TEST_ASSERT(human.get_climate_target() > 0, "A human felt no heat")
	TEST_ASSERT(ghoul.get_climate_target() > human.get_climate_target(), "A ghoul did not feel the heat more than a human")
	TEST_ASSERT(mutant.get_climate_target() > human.get_climate_target(), "A super mutant did not feel the heat more than a human")
	TEST_ASSERT(robot.get_climate_target() > 0, "A C-27 never overheated")

	robot.physiology.heat_mod = 0.5
	TEST_ASSERT(robot.get_climate_target() < human.get_climate_target(), "Heat resistance did nothing for a C-27")

	robot.nutrition = NUTRITION_LEVEL_FED
	robot.climate_exposure = CLIMATE_EXPOSURE_MAX
	robot.climate_temp_offset = 100
	robot.handle_climate()
	TEST_ASSERT(robot.nutrition < NUTRITION_LEVEL_FED, "An overheating C-27 did not burn charge")

/datum/unit_test/credit_ref_projectile
	var/hits = 0

/datum/unit_test/credit_ref_projectile/proc/on_hit(datum/source, mob/living/victim, damage, atom/hit_source)
	hits++

/datum/unit_test/credit_ref_projectile/Run()
	var/mob/living/carbon/human/placer = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/victim = allocate(/mob/living/simple_animal/hostile)
	RegisterSignal(placer, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))
	// Shrapnel from a mine has no firer, only the person who planted it
	var/obj/item/projectile/pellet = allocate(/obj/item/projectile)
	pellet.credit_ref = WEAKREF(placer)
	pellet.deliver_to(victim, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(hits, 1, "A projectile carrying only a credit reference did not credit its owner")
	var/obj/item/projectile/stray = allocate(/obj/item/projectile)
	stray.deliver_to(victim, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(hits, 1, "A projectile with nobody to credit signalled a hit")

/datum/unit_test/late_damage_credit
	var/hits = 0

/datum/unit_test/late_damage_credit/proc/on_hit(datum/source, mob/living/victim, damage, atom/hit_source)
	hits++

/datum/unit_test/late_damage_credit/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/victim = allocate(/mob/living/simple_animal/hostile)
	victim.maxHealth = 50
	victim.health = 50
	attacker.a_intent = INTENT_HARM
	RegisterSignal(attacker, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))

	// The attack slept before dealing damage, so the wrapper saw nothing and the damage lands afterwards
	var/list/snapshot = attacker.start_attack_credit(victim)
	attacker.end_attack_credit(snapshot)
	TEST_ASSERT_EQUAL(hits, 0, "A hit that had not landed yet was signalled")
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(hits, 1, "Damage landing just after an attack was not attributed to the attacker")

	victim.late_damager_until = world.time - 1
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(hits, 1, "Damage long after an attack was still attributed to the attacker")

	// One attack lands one hit
	victim.watch_late_damage(attacker)
	victim.apply_damage(5, BRUTE)
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(hits, 2, "A single sleeping attack was credited with more than one hit")

	// Damage from something out of reach is not the attack that was being waited on
	victim.watch_late_damage(attacker)
	attacker.forceMove(run_loc_top_right)
	victim.forceMove(run_loc_bottom_left)
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(hits, 2, "Damage far from the attacker was credited to it")

	// A bullet that was blocked or missed must not open a window for unrelated damage
	victim.late_damager_until = 0
	attacker.forceMove(run_loc_bottom_left)
	var/list/blocked = attacker.start_attack_credit(victim)
	attacker.end_attack_credit(blocked, attacker)
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(hits, 2, "A blocked attack with a weapon opened a late-damage window")

/datum/unit_test/sunset_phases/Run()
	TEST_ASSERT_EQUAL(SSnightcycle.phase_for_station_time(700000), NIGHTCYCLE_PHASE_LATEAFTERNOON, "Late afternoon is not reached by the clock")
	TEST_ASSERT_EQUAL(SSnightcycle.phase_for_station_time(720000), NIGHTCYCLE_PHASE_SUNSET, "Sunset is not reached by the clock")
	TEST_ASSERT_EQUAL(SSnightcycle.phase_for_station_time(790000), NIGHTCYCLE_PHASE_FULLSUNSET, "Full sunset is not reached by the clock")
	TEST_ASSERT_EQUAL(SSnightcycle.phase_for_station_time(820000), NIGHTCYCLE_PHASE_NIGHTTIME, "Night does not follow full sunset")

/datum/unit_test/explosion_credit
	var/hits = 0

/datum/unit_test/explosion_credit/proc/on_hit(datum/source, mob/living/victim, damage, atom/hit_source)
	hits++

/datum/unit_test/explosion_credit/proc/wait_for_hit()
	for(var/i in 1 to 40)
		if(hits)
			return
		sleep(5)

/datum/unit_test/explosion_credit/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human)
	var/mob/living/simple_animal/hostile/victim = allocate(/mob/living/simple_animal/hostile)
	victim.maxHealth = 500
	victim.health = 500
	RegisterSignal(attacker, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))
	var/turf/arena = run_loc_bottom_left
	attacker.forceMove(run_loc_top_right)
	victim.forceMove(arena)

	// Whoever last shot or hit a fuel tank owns the blast, even when something else detonates it
	var/obj/structure/reagent_dispensers/fueltank/tank = allocate(/obj/structure/reagent_dispensers/fueltank, arena)
	tank.take_damage(1, BRUTE, "melee", 0, attacked_by = attacker)
	tank.boom()
	wait_for_hit()
	TEST_ASSERT(hits > 0, "A fuel tank blast was not credited to whoever damaged it")

	// A blast set off by another explosion inherits that explosion's culprit
	hits = 0
	victim.health = 500
	victim.forceMove(arena) // explosions can knock the victim off the epicenter turf, so put it back before the next blast
	var/obj/structure/reagent_dispensers/fueltank/chained = allocate(/obj/structure/reagent_dispensers/fueltank, arena)
	GLOB.explosion_chain_credit = WEAKREF(attacker)
	chained.boom()
	GLOB.explosion_chain_credit = null
	wait_for_hit()
	TEST_ASSERT(hits > 0, "A chained explosion did not inherit the credit of the blast that set it off")

	// Reagent explosions can be credited too
	hits = 0
	victim.health = 500
	victim.forceMove(arena)
	var/datum/effect_system/reagents_explosion/boom = new
	boom.set_up(4, arena, 0, 0)
	boom.set_credit(attacker)
	boom.start()
	wait_for_hit()
	TEST_ASSERT(hits > 0, "A reagent explosion was not credited")

	// A mine nobody armed credits whoever set it off, or whoever shot it
	var/obj/item/mine/explosive/mine = allocate(/obj/item/mine/explosive, arena)
	TEST_ASSERT_EQUAL(mine.get_credit(attacker), attacker, "A map mine did not credit the one who stepped on it")
	mine.note_damager(victim)
	TEST_ASSERT_EQUAL(mine.get_credit(attacker), victim, "A map mine did not credit the one who shot it")

	// A tank set off by a fire credits whoever started the fire
	hits = 0
	victim.health = 500
	victim.forceMove(arena)
	allocate(/obj/structure/reagent_dispensers/fueltank, arena)
	new /obj/effect/hotspot(arena, null, null, null, attacker)
	wait_for_hit()
	TEST_ASSERT(hits > 0, "A fuel tank that blew up from a fire was not credited to whoever lit it")

	// A tank shot long ago (well past the 30 second mark) still blames the shooter
	hits = 0
	victim.health = 500
	var/obj/structure/reagent_dispensers/fueltank/stale = allocate(/obj/structure/reagent_dispensers/fueltank, arena)
	stale.take_damage(1, BRUTE, "bullet", 0, attacked_by = attacker)
	stale.damaged_by_time = world.time - 2 MINUTES
	TEST_ASSERT(!stale.get_recent_damager(), "The 30 second damager window did not expire")
	TEST_ASSERT_EQUAL(stale.get_explosion_credit(), attacker, "A tank that was shot minutes ago lost its blame")
	stale.damaged_by_time = world.time - EXPLOSION_BLAME_WINDOW - 1 SECONDS
	TEST_ASSERT(!stale.get_explosion_credit(), "An explosion blamed someone long after the window")

	// The flamethrower stream credits whoever is holding it, both for the hit and for the fire it leaves
	hits = 0
	victim.health = 500
	victim.forceMove(arena)
	var/obj/item/ammo_casing/caseless/flamethrower/stream = allocate(/obj/item/ammo_casing/caseless/flamethrower)
	stream.ignite_turf(arena, attacker)
	TEST_ASSERT(hits > 0, "A flamethrower stream hit was not credited to its user")
	var/obj/effect/hotspot/stream_fire = locate() in arena
	TEST_ASSERT(stream_fire && RESOLVEWEAKREF(stream_fire.credit_ref) == attacker, "The fire a flamethrower stream leaves does not carry its user's credit")

/datum/unit_test/weather_time_of_day/Run()
	var/old_time = SSnightcycle.current_time
	var/old_frozen = SSnightcycle.admin_frozen
	SSnightcycle.admin_frozen = TRUE
	SSnightcycle.current_time = NIGHTCYCLE_PHASE_NIGHTTIME
	var/list/night = SSweather.get_weather_weights(0)
	SSnightcycle.current_time = NIGHTCYCLE_PHASE_DAYTIME
	var/list/noon = SSweather.get_weather_weights(0)
	SSnightcycle.current_time = old_time
	SSnightcycle.admin_frozen = old_frozen

	TEST_ASSERT(night[/datum/weather/cold_wave] > noon[/datum/weather/cold_wave] * 10, "Cold waves are not much likelier at night than at noon")
	TEST_ASSERT(noon[/datum/weather/heat_wave] > night[/datum/weather/heat_wave] * 10, "Heat waves are not much likelier at noon than at night")

/datum/unit_test/weather_cell_locality/Run()
	var/turf/here = run_loc_bottom_left
	var/datum/weather/storm = allocate(/datum/weather, list(here.z))
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
	cell.scale = 1
	storm.cells = list("[here.z]" = cell)
	storm.unique_cells = list(cell)
	START_PROCESSING(SSweather, storm)

	TEST_ASSERT(storm.in_cell(here), "The middle of a weather patch is not in it")
	TEST_ASSERT_EQUAL(storm.get_intensity(here), 1, "The middle of a weather patch is not at full strength")
	TEST_ASSERT(get_active_weather(here) == storm, "Weather is not felt under its patch")

	// The edge is lumpy, so test well inside and well outside it
	cell.x = here.x + 15
	TEST_ASSERT(!storm.in_cell(here), "A turf outside the patch counted as in it")
	TEST_ASSERT(storm.in_cell(here, 10), "The forecast range did not reach a turf just outside the patch")
	TEST_ASSERT(isnull(get_active_weather(here)), "Weather is felt outside its patch")
	TEST_ASSERT(findtext(storm.describe_position(here), "east"), "The weather patch was not described as lying to the east")
	cell.radius_x = 20
	cell.radius_y = 20
	var/intensity = storm.get_intensity(here)
	TEST_ASSERT(intensity > 0 && intensity < 1, "Weather is not weaker towards the edge of its patch")
	cell.x = here.x + 100
	TEST_ASSERT_EQUAL(storm.get_intensity(here), 0, "Weather has strength far outside its patch")

	// The overlay is a haze before the patch, and never a wall at its heart
	TEST_ASSERT_EQUAL(storm.get_screen_alpha(here), 0, "A patch far away showed on the screen")
	cell.x = here.x
	var/heart = storm.get_screen_alpha(here)
	TEST_ASSERT(heart > WEATHER_SCREEN_MIN_ALPHA && heart <= WEATHER_SCREEN_MAX_ALPHA, "The heart of a patch was not thicker than its edge, or went past the overlay's peak")
	cell.x = here.x + 30
	var/haze = storm.get_screen_alpha(here)
	TEST_ASSERT(!storm.in_cell(here) && haze > 0 && haze < WEATHER_SCREEN_MIN_ALPHA, "Someone just outside a patch could not see it coming")
	// Weather that is not a patch covers everyone
	storm.localized = FALSE
	TEST_ASSERT(storm.in_cell(here), "Weather that is not localized missed someone")
	TEST_ASSERT_EQUAL(storm.get_intensity(here), 1, "Weather that is not localized was weak")

	STOP_PROCESSING(SSweather, storm)

/datum/unit_test/weather_realism/Run()
	var/turf/here = run_loc_bottom_left
	var/datum/weather/storm = allocate(/datum/weather, list(here.z))
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	// A long thin cloud heading east, with the test turf 20 tiles along its path from the middle
	var/datum/weather_cell/cell = new(list(here.z), here.x - 20, here.y, 30, 6, 0.1, 0)
	cell.scale = 1
	storm.cells = list("[here.z]" = cell)
	storm.unique_cells = list(cell)

	TEST_ASSERT(cell.covers(here), "A cloud was not stretched along the way it is going")
	cell.vx = 0
	cell.vy = 0.1
	cell.aim()
	TEST_ASSERT(!cell.covers(here), "A cloud did not turn when it changed course")

	// Fronts: the ground ahead of a cloud is told apart from the ground behind it
	cell.x = here.x - 15
	cell.y = here.y
	cell.vx = 0.1
	cell.vy = 0
	cell.radius_x = 10
	cell.radius_y = 10
	cell.aim()
	TEST_ASSERT(cell.trail(here) < 0, "The ground ahead of a cloud was counted as behind it")
	TEST_ASSERT(cell.gust(here) > 0 && storm.get_gust(here) > 0, "No gust blew ahead of an approaching cloud")
	cell.x = here.x + 15
	TEST_ASSERT(cell.trail(here) > 0, "The ground behind a cloud was counted as ahead of it")
	TEST_ASSERT_EQUAL(cell.gust(here), 0, "A gust blew behind a cloud that had passed")
	cell.x = here.x - 15
	cell.vx = 0
	cell.aim()
	TEST_ASSERT_EQUAL(cell.gust(here), 0, "A gust blew ahead of a cloud that is going nowhere")

	// Clumps and gaps are bounded and never push the opacity out of range
	cell.x = here.x
	cell.radius_x = 20
	cell.radius_y = 20
	for(var/i in 1 to 24)
		cell.churn = i * 31
		var/patch = cell.patchiness(here)
		TEST_ASSERT(patch >= 1 - WEATHER_CELL_PATCHINESS - 0.001 && patch <= 1 + WEATHER_CELL_PATCHINESS + 0.001, "Clumps in a cloud went past their bounds")
		var/alpha = cell.screen_alpha(here)
		TEST_ASSERT(alpha >= WEATHER_SCREEN_MIN_ALPHA && alpha <= WEATHER_SCREEN_MAX_ALPHA, "The opacity of a cloud went out of range")
	cell.vigor = 0
	TEST_ASSERT_EQUAL(cell.screen_alpha(here), WEATHER_SCREEN_MIN_ALPHA, "A spent cloud was still thick at its heart")

	// Lightning falls inside the cloud
	cell.radius_x = 30
	cell.radius_y = 30
	for(var/i in 1 to 20)
		TEST_ASSERT(cell.covers(cell.random_point()), "Lightning struck outside its cloud")
	storm.lightning_strike(here)

	// The wind swings by degrees rather than jumping a quarter
	var/old_angle = SSweather.wind_angle
	SSweather.wind_angle = 350
	SSweather.set_wind_direction(20)
	TEST_ASSERT_EQUAL(SSweather.wind_angle, 10, "The wind did not swing round through north")
	TEST_ASSERT_EQUAL(SSweather.wind_direction, NORTH, "The wind direction did not follow its angle")
	SSweather.wind_angle = old_angle
	SSweather.set_wind_direction(0)

	// Rain leaves the ground wet for a while
	var/old_colour = here.color
	SSweather.wet_turf(here, 100)
	TEST_ASSERT(SSweather.is_wet_ground(here), "Ground that was rained on is not wet")
	SSweather.wet_turfs[here] = world.time - 1
	SSweather.dry_turfs()
	TEST_ASSERT(!SSweather.is_wet_ground(here), "Wet ground never dried")
	TEST_ASSERT(!(here in SSweather.wet_turfs), "Dried ground was still kept track of")
	TEST_ASSERT_EQUAL(here.color, old_colour, "The wet tint was left on ground that dried")

	// A cloud casts no shadow at night
	var/old_time = SSnightcycle.current_time
	SSnightcycle.current_time = NIGHTCYCLE_PHASE_NIGHTTIME
	TEST_ASSERT_EQUAL(storm.get_daylight(), 0, "A cloud had a shadow to cast at night")
	SSnightcycle.current_time = NIGHTCYCLE_PHASE_DAYTIME
	TEST_ASSERT_EQUAL(storm.get_daylight(), 1, "A cloud cast no shadow in broad daylight")
	SSnightcycle.current_time = old_time

	// Tame animals looking for cover must not choke on a spot with none
	allocate(/mob/living/simple_animal, here)
	storm.animals_find_shelter()

/datum/unit_test/weather_concurrent/Run()
	var/turf/here = run_loc_bottom_left
	var/list/storms = list()
	for(var/i in 1 to 2)
		var/datum/weather/storm = allocate(/datum/weather, list(here.z))
		storm.set_impacted_areas(list(here.loc))
		storm.stage = MAIN_STAGE
		var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
		cell.scale = 1
		storm.cells = list("[here.z]" = cell)
		storm.unique_cells = list(cell)
		START_PROCESSING(SSweather, storm)
		storms += storm
	var/datum/weather/outside = allocate(/datum/weather, list(here.z))
	outside.set_impacted_areas(list(here.loc))
	outside.stage = MAIN_STAGE
	var/datum/weather_cell/far = new(list(here.z), here.x + 100, here.y, 10, 10, 0, 0)
	far.scale = 1
	outside.cells = list("[here.z]" = far)
	outside.unique_cells = list(far)
	START_PROCESSING(SSweather, outside)

	TEST_ASSERT_EQUAL(length(get_active_weathers(here)), 2, "Weather patches overlapping a spot were not all counted")
	TEST_ASSERT(!(outside in get_active_weathers(here)), "A patch somewhere else was counted over this spot")

	// A patch winding down is no longer in full force
	var/datum/weather/fading = storms[1]
	fading.stage = WIND_DOWN_STAGE
	TEST_ASSERT_EQUAL(length(get_active_weathers(here)), 1, "Weather winding down was still counted as in full force")

	for(var/datum/weather/storm as anything in storms + outside)
		STOP_PROCESSING(SSweather, storm)

	// A system never forecasts two clouds of one family, and busy families are left out
	var/old_rolls = SSweather.weather_rolls
	SSweather.weather_rolls = list(/datum/weather/heat_wave = 10, /datum/weather/cold_wave = 10, /datum/weather/rain = 10)
	TEST_ASSERT_EQUAL(get_weather_family(/datum/weather/heat_wave), get_weather_family(/datum/weather/cold_wave), "Heat and cold waves are not in the same family")
	var/list/weights = SSweather.get_weather_weights(0, list(get_weather_family(/datum/weather/heat_wave)))
	TEST_ASSERT(!(/datum/weather/heat_wave in weights) && !(/datum/weather/cold_wave in weights), "A busy family was still rolled")
	TEST_ASSERT(/datum/weather/rain in weights, "A free family was left out of the roll")
	SSweather.weather_rolls = old_rolls

/datum/unit_test/weather_conflicts/Run()
	// Weather that cannot share the sky is left out of the roll along with the busy family
	var/old_rolls = SSweather.weather_rolls
	SSweather.weather_rolls = list(/datum/weather/sandstorm = 10, /datum/weather/fog = 10, /datum/weather/rain = 10)
	var/list/weights = SSweather.get_weather_weights(0, list(get_weather_family(/datum/weather/fog)))
	TEST_ASSERT(!(/datum/weather/fog in weights), "Fog was rolled while fog was already out")
	TEST_ASSERT(!(/datum/weather/sandstorm in weights), "A sandstorm was rolled while fog was out")
	TEST_ASSERT(/datum/weather/rain in weights, "Rain was left out because of fog, though they can share the sky")
	weights = SSweather.get_weather_weights(0, list(get_weather_family(/datum/weather/rain)))
	TEST_ASSERT(!(/datum/weather/sandstorm in weights), "A sandstorm was rolled while it was raining")
	SSweather.weather_rolls = list(/datum/weather/acid_rain = 10, /datum/weather/rain = 10)
	weights = SSweather.get_weather_weights(0, list(get_weather_family(/datum/weather/fog)))
	TEST_ASSERT(!(/datum/weather/acid_rain in weights), "Acid rain was rolled while fog was out")
	TEST_ASSERT(/datum/weather/rain in weights, "Rain was left out because of fog, though they can share the sky")
	weights = SSweather.get_weather_weights(0, list(get_weather_family(/datum/weather/rain)))
	TEST_ASSERT(!(/datum/weather/acid_rain in weights), "Acid rain was rolled while it was already raining")
	SSweather.weather_rolls = old_rolls

	// Something that is not really weather does not use up one of the slots
	var/turf/here = run_loc_bottom_left
	var/datum/weather/minigame = allocate(/datum/weather, list(here.z))
	minigame.stage = MAIN_STAGE
	minigame.counts_toward_concurrency = FALSE
	START_PROCESSING(SSweather, minigame)
	TEST_ASSERT(minigame in SSweather.get_active_weathers(), "A running weather was not counted as active")
	TEST_ASSERT(!(minigame in SSweather.get_concurrent_weathers()), "A weather that opts out still used up a weather slot")
	STOP_PROCESSING(SSweather, minigame)

/datum/unit_test/weather_immunity_types/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human)
	var/datum/weather/storm = allocate(/datum/weather, list(run_loc_bottom_left.z))
	storm.immunity_type = "heat"
	person.weather_immunities = list("lava")
	TEST_ASSERT(!storm.is_immune(person), "Lava immunity protected against heat on its own")
	storm.extra_immunity_types = list("lava")
	TEST_ASSERT(storm.is_immune(person), "An extra immunity type did not protect")
	person.weather_immunities = list("heat")
	storm.extra_immunity_types = list()
	TEST_ASSERT(storm.is_immune(person), "The main immunity type did not protect")

/datum/unit_test/weather_wall_steps/Run()
	var/datum/weather/storm = allocate(/datum/weather, list(run_loc_bottom_left.z))
	storm.visibility_mult = 0.5
	TEST_ASSERT_EQUAL(storm.get_sight_range(0), WEATHER_SIGHT_RANGE, "Clear air cut how far anyone can see")
	TEST_ASSERT_EQUAL(storm.get_sight_range(1), WEATHER_SIGHT_RANGE * 0.5, "The heart of the weather did not cut sight by its visibility")
	// The wall goes solid about as many tiles out on a wide view as on a square one, though it is scaled up further to cover the wide one
	var/square = storm.get_wall_step(5, "15x15")
	var/wide = storm.get_wall_step(5, "19x15")
	TEST_ASSERT_EQUAL((square + 1) * WEATHER_WALL_STEP_TILES, 5, "The wall did not go solid where sight runs out on a square view")
	var/wide_range = (wide + 1) * WEATHER_WALL_STEP_TILES * 19 / FULLSCREEN_OVERLAY_RESOLUTION_X
	TEST_ASSERT(abs(wide_range - 5) <= WEATHER_WALL_STEP_TILES, "The wall went solid [wide_range] tiles out on a wide view, not about 5")
	TEST_ASSERT_EQUAL(storm.get_wall_step(100, "15x15"), WEATHER_WALL_STEPS, "Sight past the screen's edge did not pick the widest wall")
	TEST_ASSERT_EQUAL(storm.get_wall_step(0, "15x15"), 1, "No sight at all did not pick the tightest wall")
	// Hovering around the line between two states must not flicker between them
	TEST_ASSERT_EQUAL(storm.get_wall_step(5.2, "15x15", 9), 9, "The wall left a state it had barely drifted from")
	TEST_ASSERT_EQUAL(storm.get_wall_step(5.2, "15x15", 10), 10, "The wall left a state it had barely drifted from")
	TEST_ASSERT_EQUAL(storm.get_wall_step(6, "15x15", 9), 11, "The wall stayed put after the air cleared")

/datum/unit_test/weather_sandstorm_protection/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human)
	TEST_ASSERT(!person.has_dust_airway_protection(), "A bare face counted as protected from dust")
	var/obj/item/clothing/mask/gas/mask = allocate(/obj/item/clothing/mask/gas)
	person.equip_to_slot(mask, SLOT_WEAR_MASK)
	TEST_ASSERT(person.has_dust_airway_protection(), "A gas mask did not protect the airway from dust")
	TEST_ASSERT(!person.has_dust_eye_protection(), "A gas mask protected the eyes from dust")
	mask.adjustmask(person)
	TEST_ASSERT(!person.has_dust_airway_protection(), "A gas mask pulled down still protected the airway")
	mask.adjustmask(person)
	TEST_ASSERT(person.has_dust_airway_protection(), "A gas mask put back on did not protect the airway again")
	var/obj/item/clothing/glasses/night/polarizing/goggles = allocate(/obj/item/clothing/glasses/night/polarizing)
	person.equip_to_slot(goggles, SLOT_GLASSES)
	TEST_ASSERT(person.has_dust_eye_protection(), "Polarizing goggles did not protect the eyes from dust")
	goggles.visor_toggling()
	TEST_ASSERT(!person.has_dust_eye_protection(), "Polarizing goggles pushed up still protected the eyes")
	goggles.visor_toggling()
	TEST_ASSERT(person.has_dust_eye_protection(), "Polarizing goggles pulled back down did not protect the eyes")
	var/mob/living/carbon/human/armored = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/head/helmet/f13/power_armor/t51b/helmet = allocate(/obj/item/clothing/head/helmet/f13/power_armor/t51b)
	armored.equip_to_slot(helmet, SLOT_HEAD)
	TEST_ASSERT(armored.has_dust_eye_protection(), "A power armor helmet did not protect the eyes from dust")
	TEST_ASSERT(armored.has_dust_airway_protection(), "A power armor helmet did not protect the airway from dust")
	var/datum/weather/sandstorm/sandstorm_type = /datum/weather/sandstorm
	var/protected_loss = initial(sandstorm_type.protected_view_loss)
	TEST_ASSERT(protected_loss > 0 && protected_loss < 1, "Goggles should cut the loss of sight, not remove or ignore it")
	TEST_ASSERT(get_weather_family(/datum/weather/sandstorm) != get_weather_family(/datum/weather/ash_storm), "The sandstorm still shares the ash storm's family")
	TEST_ASSERT(!initial(sandstorm_type.aesthetic), "The sandstorm is still treated as harmless scenery")

/datum/unit_test/weather_turf_visuals/Run()
	var/turf/here = run_loc_bottom_left
	var/mob/living/carbon/human/onlooker = allocate(/mob/living/carbon/human)
	GLOB.player_list |= onlooker // the ground is only painted near someone who could see it
	var/datum/weather/storm = allocate(/datum/weather, list(here.z))
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
	cell.scale = 1
	storm.cells = list("[here.z]" = cell)
	storm.unique_cells = list(cell)
	storm.telegraph_overlay = "rain_gathering"
	storm.weather_overlay = "thunderstorm"
	storm.end_overlay = "rain_gathering"
	START_PROCESSING(SSweather, storm)

	// A tile under the storm gets the storm's own look painted onto it, not just a haze on someone's screen - as a
	// real /obj/effect (the same technique /obj/effect/particle_effect/fancy_smoke uses) rather than a turf-owned
	// overlay image, so it drapes over mobs/items standing on the tile instead of stealing their clicks
	storm.update_turf_visuals()
	TEST_ASSERT(here in storm.turf_overlays, "A tile under a storm was not given a weather overlay of its own")
	var/obj/effect/particle_effect/weather_overlay/painted = storm.turf_overlays[here]
	TEST_ASSERT(painted && painted.loc == here, "The storm's overlay was tracked but never actually placed on the tile")
	TEST_ASSERT_EQUAL(painted.icon_state, storm.weather_overlay, "The tile's overlay did not use the storm's weather icon state")

	// The cloud drifts away, and the tile it left behind should lose its overlay rather than keep showing weather that isn't there any more
	cell.x = here.x + 100
	storm.update_turf_visuals()
	TEST_ASSERT(!(here in storm.turf_overlays), "A tile the storm had already left kept its weather overlay")
	TEST_ASSERT(QDELETED(painted), "A tile the storm had already left still displayed its old weather overlay")

	// Winding down swaps the look for the dissipating one, and ending the weather clears every overlay it painted
	cell.x = here.x
	storm.update_turf_visuals()
	TEST_ASSERT(here in storm.turf_overlays, "A tile back under the storm was not given its overlay back")
	storm.stage = WIND_DOWN_STAGE
	storm.update_turf_visuals()
	TEST_ASSERT(here in storm.turf_overlays, "A tile under a dissipating storm lost its overlay too soon")
	painted = storm.turf_overlays[here]
	TEST_ASSERT_EQUAL(painted.icon_state, storm.end_overlay, "A dissipating storm did not swap the tile to its winding-down look")
	storm.stage = END_STAGE
	storm.update_turf_visuals()
	TEST_ASSERT(!length(storm.turf_overlays), "Ending a storm left its overlays behind on the ground")
	TEST_ASSERT(!(locate(/obj/effect/particle_effect/weather_overlay) in here), "Ending a storm left a stray overlay object on a tile")

	STOP_PROCESSING(SSweather, storm)
	GLOB.player_list -= onlooker

/datum/unit_test/weather_turf_visuals_near_players/Run()
	var/turf/here = run_loc_bottom_left
	var/mob/living/carbon/human/onlooker = allocate(/mob/living/carbon/human)
	var/datum/weather/storm = allocate(/datum/weather, list(here.z))
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
	cell.scale = 1
	storm.cells = list("[here.z]" = cell)
	storm.unique_cells = list(cell)
	storm.weather_overlay = "thunderstorm"
	TEST_ASSERT(storm.impacted_areas[here.loc], "set_impacted_areas did not make the area a lookup")

	GLOB.player_list -= onlooker
	storm.update_turf_visuals()
	TEST_ASSERT(!length(storm.turf_overlays), "Ground nobody was near was painted anyway")
	GLOB.player_list |= onlooker
	storm.update_turf_visuals()
	TEST_ASSERT(here in storm.turf_overlays, "Ground beside a player was not painted")
	var/obj/effect/particle_effect/weather_overlay/painted = storm.turf_overlays[here]
	var/first_alpha = painted.alpha
	storm.update_turf_visuals()
	TEST_ASSERT(storm.turf_overlays[here] == painted, "A repaint replaced an overlay that had not changed")
	TEST_ASSERT_EQUAL(painted.alpha, first_alpha, "A repaint changed an overlay that had not changed")
	GLOB.player_list -= onlooker
	storm.stage = END_STAGE
	storm.update_turf_visuals()

/datum/unit_test/weather_ground_edges/Run()
	var/turf/base = run_loc_bottom_left
	var/cx = base.x + 25
	var/cy = base.y + 25
	var/datum/weather_cell/cell = new(list(base.z), cx, cy, 20, 20, 0, 0)
	cell.scale = 1
	var/turf/heart = locate(cx, cy, base.z)
	TEST_ASSERT_EQUAL(cell.ground_alpha(heart), cell.screen_alpha(heart), "The heart of a storm was thinned as if it were its rim")
	var/turf/rim
	var/turf/beyond
	for(var/dx in 1 to 40)
		var/turf/T = locate(cx + dx, cy, base.z)
		if(!cell.covers(T))
			beyond = T
			break
		rim = T
	TEST_ASSERT(rim && beyond, "Could not find the edge of the patch")
	TEST_ASSERT(cell.ground_alpha(rim) < WEATHER_SCREEN_MIN_ALPHA, "The rim of a storm on the ground was a hard edge at [cell.ground_alpha(rim)] alpha instead of feathering out")
	TEST_ASSERT_EQUAL(cell.ground_alpha(beyond), 0, "The ground past the edge of a storm was painted")

	// Stretched along the way it is heading, north here, so it reaches further up than across
	var/datum/weather_cell/stretched = new(list(base.z), cx, cy, 20, 5, 0, 1)
	stretched.scale = 1
	TEST_ASSERT(stretched.get_reach_y() >= 20, "A patch heading north was cut short along its length, leaving a straight edge on the ground")
	TEST_ASSERT(stretched.get_reach_x() < 20, "A patch heading north was given its length across the map")

	// A ghost looking on sees the storm painted on the ground around it, but the weather does not act there for its sake
	var/datum/weather/storm = allocate(/datum/weather, list(base.z))
	var/mob/dead/observer/ghost = allocate(/mob/dead/observer)
	ghost.forceMove(heart)
	var/old_players = GLOB.player_list.Copy()
	GLOB.player_list = list(ghost)
	var/list/seen = storm.get_active_chunks(TRUE)
	var/list/acted = storm.get_active_chunks()
	GLOB.player_list = old_players
	TEST_ASSERT(length(seen["[base.z]"]), "The ground around a ghost was not painted, so it saw the weather stop dead in a straight line")
	TEST_ASSERT(!length(acted), "Weather acted on the ground around a ghost")
/datum/unit_test/weather_chunks_load_ahead/Run()
	var/turf/here = run_loc_bottom_left
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human)
	var/datum/weather/storm = allocate(/datum/weather, list(here.z))
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	storm.weather_overlay = "thunderstorm"
	var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
	cell.scale = 1
	storm.cells = list("[here.z]" = cell)
	storm.unique_cells = list(cell)
	var/old_players = GLOB.player_list.Copy()
	var/old_tracks = SSweather.viewer_tracks
	var/old_leads = SSweather.viewer_leads
	SSweather.viewer_tracks = list()
	SSweather.viewer_leads = list()
	GLOB.player_list = list(walker)
	var/towards = here.x > 4 * WEATHER_CHUNK_SIZE ? 1 : -1
	var/turf/far = locate(here.x - towards * 3 * WEATHER_CHUNK_SIZE, here.y, here.z)
	walker.forceMove(far)
	storm.update_turf_visuals()
	TEST_ASSERT(!(here in storm.turf_overlays), "Ground three chunks from anyone was painted")

	// Walking up to the storm, its ground is painted the next time the weather looks, without waiting for a whole repaint
	walker.forceMove(locate(here.x - towards * WEATHER_CHUNK_SIZE, here.y, here.z))
	storm.paint_new_chunks()
	TEST_ASSERT(here in storm.turf_overlays, "Ground someone had just come near was left bare until the next whole repaint")
	walker.forceMove(far)
	storm.update_turf_visuals()
	TEST_ASSERT(!(here in storm.turf_overlays), "Ground nobody was near any more kept its overlay through a whole repaint")

	// Driving at the storm at 200 mph, the ground ahead is painted before they are near it
	SSweather.viewer_tracks[REF(walker)] = list(far.x - towards * 10, far.y, far.z, world.time - 5)
	SSweather.track_viewers()
	TEST_ASSERT(SSweather.viewer_leads[REF(walker)], "Someone driving fast was not looked ahead of")
	storm.paint_new_chunks()
	TEST_ASSERT(here in storm.turf_overlays, "The ground ahead of someone driving into a storm was not painted before they got there")

	// A ghost jumping across the map has not travelled, so nothing ahead of it is made ready
	SSweather.viewer_tracks[REF(walker)] = list(far.x - towards * 40, far.y, far.z, world.time - 5)
	SSweather.track_viewers()
	TEST_ASSERT(!SSweather.viewer_leads[REF(walker)], "A jump across the map was taken for someone on the move")

	GLOB.player_list = old_players
	SSweather.viewer_tracks = old_tracks
	SSweather.viewer_leads = old_leads
	storm.stage = END_STAGE
	storm.update_turf_visuals()

/datum/unit_test/weather_cloud_follows_viewer/Run()
	var/turf/base = run_loc_bottom_left
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human)
	var/obj/screen/plane_master/ambient_clouds/clouds = allocate(/obj/screen/plane_master/ambient_clouds)
	clouds.lay_tiles(WEATHER_CLOUD_MIN_RADIUS)
	walker.forceMove(locate(5, base.y, base.z))
	clouds.follow(walker)
	TEST_ASSERT_EQUAL(clouds.offset_x, get_cloud_offset(5), "The cloud shadows were not slid to the ground under the viewer")
	TEST_ASSERT(abs(clouds.offset_x) <= WEATHER_CLOUD_TILE_SIZE / 2, "The cloud shadows were slid more than half a tile of the texture off the middle, so the edge of the sheet could come into view")
	var/before = clouds.offset_x
	walker.forceMove(locate(6, base.y, base.z))
	TEST_ASSERT_EQUAL(clouds.offset_x, before - world.icon_size, "The cloud shadows did not follow a step east")
	walker.forceMove(locate(5, base.y, base.z))
	TEST_ASSERT_EQUAL(clouds.offset_x, before, "The cloud shadows did not follow a step back west")
	walker.forceMove(locate(5 + WEATHER_CLOUD_TILE_SIZE / world.icon_size, base.y, base.z))
	TEST_ASSERT_EQUAL(clouds.offset_x, before, "The texture did not repeat after one whole tile of walking")
	var/obj/structure/closet/ride = allocate(/obj/structure/closet, locate(5, base.y, base.z))
	walker.forceMove(ride)
	clouds.follow(walker)
	ride.forceMove(locate(6, base.y, base.z))
	TEST_ASSERT_EQUAL(clouds.offset_x, before - world.icon_size, "The cloud shadows did not follow what the viewer was riding in")
	TEST_ASSERT_EQUAL(clouds.sheet?.loc, ride, "The cloud shadows were not carried on what the viewer was riding in")
	TEST_ASSERT_EQUAL(length(clouds.sheet?.overlays), (WEATHER_CLOUD_MIN_RADIUS * 2 + 1) ** 2, "The cloud shadows were not laid out as a square of tiles")
	// Each filter is a whole extra texture the client keeps, which ran clients out of memory when the tiles were filters
	TEST_ASSERT_EQUAL(length(clouds.filters), 1, "The cloud shadows were drawn with more than the sky mask filter")
	clouds.set_drift(list(1, 0))
	clouds.set_drift(list(0, 1))
	var/relaid_at = world.time
	sleep(1)
	TEST_ASSERT(world.time > relaid_at, "Laying drifting cloud shadows out afresh stopped the server")
	TEST_ASSERT_EQUAL(length(clouds.sheet?.overlays), (WEATHER_CLOUD_MIN_RADIUS * 2 + 1) ** 2, "Turning the wind did not lay the cloud shadows out afresh")
	TEST_ASSERT_EQUAL(get_cloud_tile_radius(48 * world.icon_size), WEATHER_CLOUD_MIN_RADIUS, "Two tiles each way did not cover a 48 tile view")
	TEST_ASSERT(get_cloud_tile_radius(49 * world.icon_size) > WEATHER_CLOUD_MIN_RADIUS, "A view too wide for the cloud shadows did not get more of them")
	clouds.alpha = 0
	clouds.faded_at = 0
	clouds.hide_clouds()
	TEST_ASSERT(!clouds.sheet && !clouds.tile_radius, "Faded out cloud shadows left the client drawing the texture")
	walker.forceMove(locate(5, base.y + 1, base.z))
	var/area/A = get_area(walker)
	var/old_outdoors = A.outdoors
	var/old_zlevels = SSweather.eligible_zlevels
	A.outdoors = FALSE
	SSweather.eligible_zlevels = list(base.z)
	var/openness = SSweather.get_sky_openness(walker)
	SSweather.eligible_zlevels = old_zlevels
	A.outdoors = old_outdoors
	TEST_ASSERT_EQUAL(openness, 1, "Cloud shadows vanished from the ground outside for someone indoors")
	TEST_ASSERT(length(SSnightcycle.sunlight_source_object.overlays), "Open ground does not mark where cloud shadows may fall")

/datum/unit_test/weather_remote_trays/Run()
	var/turf/here = run_loc_bottom_left
	var/obj/machinery/hydroponics/constructable/tray = allocate(/obj/machinery/hydroponics/constructable, here)
	tray.waterlevel = 0
	var/datum/weather/rain/storm = allocate(/datum/weather/rain, list(here.z))
	storm.set_impacted_areas(list(here.loc))
	storm.stage = MAIN_STAGE
	var/datum/weather_cell/cell = new(list(here.z), here.x, here.y, 10, 10, 0, 0)
	cell.scale = 1
	storm.unique_cells = list(cell)
	// Only this tray, so the sweep doesn't stop to wait for the next tick partway through every tray on a full map before it gets here
	var/list/old_bins = GLOB.plant_bins
	GLOB.plant_bins = list(tray)
	storm.sweep_remote()
	var/watered = tray.waterlevel
	storm.sweep_remote()
	var/watered_twice = tray.waterlevel
	cell.x = here.x + 100
	tray.waterlevel = 0
	storm.turfs_done = list()
	storm.sweep_remote()
	var/out_of_reach = tray.waterlevel
	GLOB.plant_bins = old_bins
	TEST_ASSERT(watered > 0, "Rain did not water a tray nobody was near")
	TEST_ASSERT_EQUAL(watered_twice, watered, "Rain watered the same tray twice in one pass")
	TEST_ASSERT_EQUAL(out_of_reach, 0, "Rain watered a tray it had not reached")

/datum/unit_test/weather_sandstorm_details/Run()
	var/datum/weather/sandstorm/storm = allocate(/datum/weather/sandstorm, list(run_loc_bottom_left.z))
	var/mob/living/carbon/human/dead_man = allocate(/mob/living/carbon/human)
	dead_man.stat = DEAD
	for(var/i in 1 to 40)
		storm.weather_act(dead_man)
	TEST_ASSERT_EQUAL(dead_man.eye_blurry, 0, "A sandstorm blurred the eyes of the dead")
	TEST_ASSERT(initial(storm.immunity_clears_sight), "Mobs immune to a sandstorm are blinded by it all the same")

/datum/unit_test/weather_alpha_buckets/Run()
	var/list/seen = list()
	for(var/alpha in 1 to WEATHER_SCREEN_MAX_ALPHA)
		var/bucket = get_weather_alpha_bucket(alpha)
		TEST_ASSERT(bucket >= alpha && bucket <= WEATHER_SCREEN_MAX_ALPHA, "Alpha [alpha] was bucketed to [bucket], which is not at least as thick and no thicker than the maximum")
		seen["[bucket]"] = TRUE
	TEST_ASSERT(length(seen) <= WEATHER_ALPHA_BUCKETS, "Overlays use [length(seen)] different opacities, more than the [WEATHER_ALPHA_BUCKETS] they should share")
	TEST_ASSERT_EQUAL(get_weather_alpha_bucket(WEATHER_SCREEN_MAX_ALPHA), WEATHER_SCREEN_MAX_ALPHA, "The thickest weather was not shown at full strength")

/datum/unit_test/weather_fog/Run()
	var/old_effective = SSnightcycle.effective_sun_power
	SSnightcycle.effective_sun_power = SSnightcycle.nighttime_sun_power
	var/night_density = get_fog_density()
	SSnightcycle.effective_sun_power = SSnightcycle.daytime_sun_power
	var/day_density = get_fog_density()
	SSnightcycle.effective_sun_power = old_effective
	TEST_ASSERT(night_density > day_density, "Fog was no thinner in the day than at night")
	TEST_ASSERT(day_density < FOG_BURN_OFF_ENDS, "Full sun left enough fog that it would never wind down")
	var/datum/weather/fog/fog_type = /datum/weather/fog
	TEST_ASSERT(!initial(fog_type.shades_outsiders), "Fog casts a shadow on people looking at it from outside")
	TEST_ASSERT(initial(fog_type.obscures_sight), "Fog does not cut how far anyone can see")
	TEST_ASSERT(!initial(fog_type.eye_protection_helps), "Goggles clear fog from the air")
	var/datum/weather/rain/rain_type = /datum/weather/rain
	TEST_ASSERT(initial(rain_type.shades_outsiders), "Rain no longer casts a shadow outsiders can see coming")

/datum/unit_test/weather_cloud_cover/Run()
	var/old_cover = SSweather.cloud_cover
	var/old_effective = SSnightcycle.effective_sun_power
	var/old_power = SSnightcycle.current_sun_power
	SSweather.cloud_cover = 0
	SSnightcycle.update_effective_sun_power()
	TEST_ASSERT_EQUAL(SSnightcycle.effective_sun_power, SSnightcycle.current_sun_power, "A clear sky dimmed the sun")
	SSweather.cloud_cover = 1
	SSnightcycle.update_effective_sun_power()
	TEST_ASSERT(SSnightcycle.effective_sun_power < SSnightcycle.current_sun_power, "An overcast sky did not dim the sun")
	TEST_ASSERT(SSnightcycle.effective_sun_power >= SSnightcycle.current_sun_power * (1 - WEATHER_CLOUD_SUN_DIM) - 1, "Cloud dimmed the sun by more than its limit")
	SSnightcycle.current_sun_power = SSnightcycle.daytime_sun_power
	var/day_shift = climate_cloud_shift()
	SSnightcycle.current_sun_power = SSnightcycle.nighttime_sun_power
	var/night_shift = climate_cloud_shift()
	SSnightcycle.current_sun_power = old_power
	SSnightcycle.effective_sun_power = old_effective
	TEST_ASSERT(day_shift < 0, "Cloud did not take the edge off a sunny day")
	TEST_ASSERT(night_shift > 0, "Cloud did not keep the night warm")
	SSweather.cloud_cover = old_cover
	for(var/i in 1 to 40)
		SSweather.update_cloud_cover()
		TEST_ASSERT(SSweather.cloud_cover >= 0 && SSweather.cloud_cover <= 1, "Cloud cover left the range of 0 to 1")
	SSweather.cloud_cover = old_cover
	SSnightcycle.apply_cloud_cover()
	var/list/drift = SSweather.get_cloud_drift()
	TEST_ASSERT(abs(drift[1]) <= 1 && abs(drift[2]) <= 1 && (drift[1] || drift[2]), "The cloud shadows drift by something other than whole tiles of the texture, or not at all")
	TEST_ASSERT(("cloud_shadow" in icon_states('icons/effects/cloud_shadow.dmi')), "The cloud shadow texture has no cloud_shadow state")
	var/icon/texture = icon('icons/effects/cloud_shadow.dmi', "cloud_shadow")
	var/vector/texture_size = texture.Size()
	TEST_ASSERT(texture_size.x == 512 && texture_size.y == 512, "The cloud shadow texture is not read as a single 512 pixel tile, so its metadata is wrong")

/datum/unit_test/weather_wet_dries_off/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human)
	person.adjust_climate_wetness(CLIMATE_WET_MAX)
	person.handle_climate()
	TEST_ASSERT(person.climate_wetness < CLIMATE_WET_MAX, "Living did not dry anyone off, so a soaking never wears off")

/datum/unit_test/abomhorror_rupture_armor/Run()
	var/mob/living/simple_animal/hostile/abomhorror/nsb/horror = allocate(/mob/living/simple_animal/hostile/abomhorror/nsb)
	var/mob/living/simple_animal/hostile/abomhorror/nsb/sibling = allocate(/mob/living/simple_animal/hostile/abomhorror/nsb)
	var/normal_dt = horror.getarmor(null, "damage_threshold")

	horror.start_rupture()
	TEST_ASSERT(istype(horror.mob_armor, /datum/armor), "Rupturing replaced the armor with something that isn't armor")
	TEST_ASSERT_EQUAL(horror.getarmor(null, "melee"), 0, "A ruptured failed experiment kept its melee armor")
	horror.end_flare()
	TEST_ASSERT(istype(horror.mob_armor, /datum/armor), "Recovering from a rupture left something that isn't armor")
	TEST_ASSERT_EQUAL(horror.getarmor(null, "damage_threshold"), normal_dt, "Armor was not restored after a rupture")
	TEST_ASSERT(!horror.CanAttack(sibling), "Failed experiments target each other")
	deltimer(horror.flare_timer_id)
	deltimer(sibling.flare_timer_id)

/datum/unit_test/acid_rain_exposure/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	// A quick dash through the rain does nothing
	for(var/i in 1 to 2)
		victim.acid_rain_tick()
	TEST_ASSERT_EQUAL(victim.getFireLoss(), 0, "Acid rain burned someone during the grace period")
	for(var/i in 1 to 6)
		victim.acid_rain_tick()
	TEST_ASSERT(victim.getFireLoss() > 0, "Lingering in acid rain did not burn")

	// Shelter washes it off
	victim.acid_exposure = ACID_EXPOSURE_MAX
	victim.acid_decay()
	TEST_ASSERT_EQUAL(victim.acid_exposure, ACID_EXPOSURE_MAX, "Exposure faded while still in the rain")
	victim.acid_last_exposed = world.time - ACID_EXPOSURE_DECAY_DELAY - 1
	victim.acid_decay()
	TEST_ASSERT(victim.acid_exposure < ACID_EXPOSURE_MAX, "Exposure did not fade once out of the rain")

	// It never kills on its own
	victim.adjustFireLoss(victim.maxHealth * 0.8 - victim.getFireLoss())
	var/before = victim.getFireLoss()
	victim.acid_exposure = ACID_EXPOSURE_MAX
	victim.acid_rain_tick()
	TEST_ASSERT_EQUAL(victim.getFireLoss(), before, "Acid rain went past the health floor")

/datum/unit_test/acid_rain_protection/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	TEST_ASSERT_EQUAL(victim.get_acid_protection(BODY_ZONE_CHEST, CHEST), 0, "A naked person had acid protection")
	var/obj/item/clothing/suit/coat = allocate(/obj/item/clothing/suit)
	coat.body_parts_covered = CHEST
	victim.equip_to_slot(coat, SLOT_WEAR_SUIT)
	TEST_ASSERT(victim.get_acid_protection(BODY_ZONE_CHEST, CHEST) >= ACID_COVER_PROTECTION, "A coat did not shield the chest from acid rain")
	TEST_ASSERT_EQUAL(victim.get_acid_protection(BODY_ZONE_HEAD, HEAD), 0, "A coat shielded an uncovered head")

/datum/unit_test/shock_value_melee/Run()
	var/mob/living/simple_animal/hostile/mob = allocate(/mob/living/simple_animal/hostile)
	mob.ai_get_shaken(SHOCK_VALUE_SHAKEN_TIME, SHOCK_VALUE_FLINCH)
	TEST_ASSERT(mob.ai_shaken_until > world.time, "A shaken melee mob was not allowed to fall back")
	TEST_ASSERT(mob.ai_stagger_until > world.time, "A shaken melee mob did not flinch")
	mob.ai_stagger_until = 0
	mob.ai_get_shaken(SHOCK_VALUE_SHAKEN_TIME, SHOCK_VALUE_FLINCH)
	TEST_ASSERT_EQUAL(mob.ai_stagger_until, 0, "A mob flinched again inside the flinch cooldown")

