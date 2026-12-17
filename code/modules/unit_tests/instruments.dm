/// Instruments are gated on reach and consciousness only, not on dexterity or the Musician perk
/datum/unit_test/instruments_no_dexterity_or_perk_gate/Run()
	var/mob/living/carbon/human/primitive = allocate(/mob/living/carbon/human)
	ADD_TRAIT(primitive, TRAIT_MONKEYLIKE, "unit_test")
	TEST_ASSERT(!primitive.IsAdvancedToolUser(), "TRAIT_MONKEYLIKE no longer blocks advanced tools, so this test proves nothing")

	var/obj/item/instrument/guitar/guitar = allocate(/obj/item/instrument/guitar)
	primitive.put_in_active_hand(guitar)
	guitar.attack_self(primitive)
	TEST_ASSERT_EQUAL(primitive.machine, guitar, "A primitive character could not open a held instrument")

	var/obj/structure/musician/piano/piano = allocate(/obj/structure/musician/piano)
	TEST_ASSERT(piano.can_interact(primitive), "A primitive character could not play a piano")

	var/mob/living/simple_animal/critter = allocate(/mob/living/simple_animal)
	critter.dextrous = FALSE
	TEST_ASSERT(piano.song.check_can_use(critter), "A non-dextrous mob could not use the song editor")

	TEST_ASSERT(!HAS_TRAIT(primitive, TRAIT_MUSICIAN), "Test mob unexpectedly has the Musician trait")
	var/obj/item/musicaltuner/tuner = allocate(/obj/item/musicaltuner)
	guitar.attackby(tuner, primitive)
	TEST_ASSERT(guitar.is_tuned(), "A character without the Musician perk could not tune an instrument")
