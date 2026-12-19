/// The "good trait book spawner" family's dynamic anti-clump throttle should scale an item's
/// effective weight down by how many times it's already spawned this round, proportional to its
/// own static weight, while never dropping below a floor of 1 or affecting untouched items.
/datum/unit_test/f13_traitbook_dynamic_throttle
	var/list/old_tally

/datum/unit_test/f13_traitbook_dynamic_throttle/Run()
	old_tally = GLOB.f13_traitbook_spawn_tally
	GLOB.f13_traitbook_spawn_tally = list()

	var/list/base_loot = list(
		/obj/item/book/granter/trait/chemistry = 5,
		/obj/item/book/granter/trait/rank/toughness = 1,
	)

	var/list/fresh = f13_traitbook_effective_loot(base_loot)
	TEST_ASSERT_EQUAL(fresh[/obj/item/book/granter/trait/chemistry], 5, "An untouched item's effective weight did not start at its base weight")
	TEST_ASSERT_EQUAL(fresh[/obj/item/book/granter/trait/rank/toughness], 1, "An untouched item's effective weight did not start at its base weight")

	// Simulate 3 copies of the weight-5 book already spawning this round.
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)

	var/list/throttled = f13_traitbook_effective_loot(base_loot)
	TEST_ASSERT_EQUAL(throttled[/obj/item/book/granter/trait/chemistry], 2, "A book that spawned 3 times did not have its weight reduced proportionally to its base weight")
	TEST_ASSERT_EQUAL(throttled[/obj/item/book/granter/trait/rank/toughness], 1, "An untouched item's weight changed even though it was never recorded as spawned")

	// Spawning well past the base weight should floor the effective weight at 1, never fully excluding the item.
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)
	f13_traitbook_record_spawn(/obj/item/book/granter/trait/chemistry)

	var/list/floored = f13_traitbook_effective_loot(base_loot)
	TEST_ASSERT_EQUAL(floored[/obj/item/book/granter/trait/chemistry], 1, "A heavily-duplicated book's effective weight dropped below the floor of 1")

/datum/unit_test/f13_traitbook_dynamic_throttle/Destroy()
	GLOB.f13_traitbook_spawn_tally = old_tally
	return ..()
