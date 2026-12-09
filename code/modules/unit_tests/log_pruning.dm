/datum/unit_test/log_pruning/Run()
	var/root = "data/unit_test_log_pruning/"
	fdel(root)
	text2file("x", "[root]2019/12/31/round-1/game.log")
	text2file("x", "[root]2020/01/01/round-2/game.log")
	text2file("x", "[root]2020/01/03/round-3/game.log")
	text2file("x", "[root]ci/game.log")

	var/pruned = SSpersistence.prune_dated_dirs(root, 20200102)

	TEST_ASSERT_EQUAL(pruned, 2, "Wrong number of day folders pruned")
	TEST_ASSERT(!fexists("[root]2019/"), "A year left empty by pruning was not removed")
	TEST_ASSERT(!fexists("[root]2020/01/01/"), "A day folder older than the cutoff was kept")
	TEST_ASSERT(fexists("[root]2020/01/03/round-3/game.log"), "A day folder newer than the cutoff was deleted")
	TEST_ASSERT(fexists("[root]ci/game.log"), "A folder not laid out by date was deleted")
	fdel(root)
