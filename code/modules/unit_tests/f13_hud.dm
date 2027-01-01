#ifdef F13_HUD_V13
/// The F13 HUD only moves human slots, and every state it picks exists in its art.
/datum/unit_test/f13_hud/Run()
	var/mob/living/carbon/monkey/monkey = allocate(/mob/living/carbon/monkey)
	TEST_ASSERT_EQUAL(monkey.get_hand_screen_loc(1), ui_hand_position(1), "The F13 layout moved a non-human's hands")

	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	H.hud_used = new /datum/hud/human(H)
	var/datum/hud/human/hud = H.hud_used
	TEST_ASSERT_NOTEQUAL(H.get_hand_screen_loc(1), ui_hand_position(1), "Human hands weren't moved into the left column")

	// Item positions live in macros, so check the ones worn items use too.
	for(var/item_loc in list(ui_ears, ui_head, ui_storage2, H.get_hand_screen_loc(1), H.get_hand_screen_loc(2)))
		TEST_ASSERT_EQUAL(f13_loc(item_loc), item_loc, "Item position isn't in tile form")

	hud.f13_refresh(H)
	check_states(hud)

	H.radiation = RAD_MOB_VOMIT + 1
	H.nutrition = 0
	H.bodytemperature = 100
	H.hydration_tier = HYDRATION_TIER_CRITICAL
	H.adjustBruteLoss(H.maxHealth * 3)
	hud.f13_refresh(H)
	check_states(hud)

	hud.hud_version = HUD_STYLE_REDUCED
	TEST_ASSERT_EQUAL(H.get_hand_screen_loc(1), ui_hand_position(1), "Reduced HUD left the hands in a column that isn't drawn")

/datum/unit_test/f13_hud/proc/check_states(datum/hud/human/hud)
	for(var/obj/screen/S in (hud.static_inventory + hud.toggleable_inventory))
		if(!istype(S, /obj/screen/f13) && !istype(S, /obj/screen/inventory) && !istype(S, /obj/screen/zone_sel/f13))
			continue
		// BYOND only counts the tile part when sizing the map, so the offset must stay within a tile.
		for(var/part in splittext(S.screen_loc, ","))
			var/pixels = text2num(copytext(part, findtext(part, ":") + 1))
			if(pixels < 0 || pixels > 31)
				Fail("[S.type] \"[S.name]\" at \"[S.screen_loc]\" would be clipped or stretch the screen")
		if(S.icon && S.icon_state && !S.invisibility && !(S.icon_state in icon_states(S.icon)))
			Fail("[S.type] \"[S.name]\" uses missing icon state \"[S.icon_state]\" in [S.icon]")
#endif
