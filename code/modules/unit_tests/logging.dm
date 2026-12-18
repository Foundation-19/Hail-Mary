/// Unplayed mob chatter stays out of game.log: random barks are dropped, other NPC speech goes to npc.log, player speech still goes to game.log
/datum/unit_test/npc_speech_logging
	var/old_log_say

/datum/unit_test/npc_speech_logging/Run()
	old_log_say = CONFIG_GET(flag/log_say)
	CONFIG_SET(flag/log_say, TRUE)

	var/mob/living/simple_animal/critter = allocate(/mob/living/simple_animal)
	var/bark = "npc-bark-[rand(100000, 999999)]"
	var/npc_line = "npc-line-[rand(100000, 999999)]"
	var/player_line = "player-line-[rand(100000, 999999)]"
	var/unlogged_line = "npc-unlogged-[rand(100000, 999999)]"

	critter.log_talk(bark, LOG_SAY, forced_by = "poly")
	critter.log_talk(npc_line, LOG_SAY)
	critter.ckey = "npcloggingtest"
	critter.log_talk(player_line, LOG_SAY)
	critter.ckey = null
	CONFIG_SET(flag/log_say, FALSE)
	critter.log_talk(unlogged_line, LOG_SAY)

	var/game_log = file2text(GLOB.world_game_log)
	var/npc_log = file2text(GLOB.world_npc_log)
	TEST_ASSERT(!findtext(game_log, bark) && !findtext(npc_log, bark), "A keyless random bark was logged")
	TEST_ASSERT(findtext(npc_log, npc_line), "Keyless mob speech did not reach npc.log")
	TEST_ASSERT(!findtext(game_log, npc_line), "Keyless mob speech still reached game.log")
	TEST_ASSERT(findtext(game_log, player_line), "Player speech did not reach game.log")
	TEST_ASSERT(!findtext(npc_log, player_line), "Player speech was routed to npc.log")
	TEST_ASSERT(!findtext(npc_log, unlogged_line) && !findtext(game_log, unlogged_line), "Keyless mob speech was logged with LOG_SAY disabled")

/datum/unit_test/npc_speech_logging/Destroy()
	CONFIG_SET(flag/log_say, old_log_say)
	return ..()
