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
		TEST_ASSERT(findtext(item_loc, "f13_gear:") == 1 && f13_nudge(item_loc, 0, 0) == item_loc, "Item position \"[item_loc]\" isn't a place on the gear panel")

	hud.f13_refresh(H)
	check_states(hud)
	for(var/key in hud.f13_vitals)
		var/obj/screen/vital = hud.f13_vitals[key]
		TEST_ASSERT(vital.name, "The [key] reading has no name to show in chat")
	for(var/obj/screen/f13/grip/grip as anything in list(new /obj/screen/f13/grip/gear, new /obj/screen/f13/grip/vitals, new /obj/screen/f13/grip/side))
		for(var/closed in list(FALSE, TRUE))
			for(var/art in list(grip.icon, grip.plate_icon))
				grip.show_state(closed, art == grip.plate_icon)
				TEST_ASSERT(grip.icon_state in icon_states(art), "[grip.type] has no art for \"[grip.icon_state]\" in [art]")
				TEST_ASSERT("[grip.icon_state]_on" in icon_states(art), "[grip.type] has no lit art for \"[grip.icon_state]\" in [art]")
		qdel(grip)

	// Old widgets that now have a home in the columns must not be drawn twice.
	for(var/obj/screen/S in (hud.static_inventory + hud.infodisplay))
		if(istype(S, /obj/screen/language_menu) || istype(S, /obj/screen/area_creator) || istype(S, /obj/screen/staminas) || istype(S, /obj/screen/staminabuffer))
			TEST_ASSERT_EQUAL(S.invisibility, INVISIBILITY_ABSTRACT, "[S.type] is still drawn over the map")

	TEST_ASSERT_EQUAL(hud.f13_stamina.percent, 100, "Fresh human doesn't read full stamina")
	H.adjustStaminaLoss(STAMINA_CRIT * 10)
	hud.f13_refresh(H)
	TEST_ASSERT_EQUAL(hud.f13_stamina.percent, 0, "Stamina readout didn't follow stamina loss")
	TEST_ASSERT_EQUAL(hud.f13_stamina_bar.percent, 0, "The rail's stamina bar doesn't read the same as the tube")

	var/list/condition = H.f13_condition()
	TEST_ASSERT_EQUAL(length(condition["bars"]), 5, "Condition panel is missing a bar")
	var/obj/item/bodypart/arm = H.get_bodypart(BODY_ZONE_R_ARM)
	arm.drop_limb()
	condition = H.f13_condition()
	var/list/arm_row = condition["limbs"][4]
	TEST_ASSERT_EQUAL(arm_row[2], "MISSING", "Severed arm isn't reported")
	qdel(arm)

	// The vitals replace these warnings, so they have to say the same thing. Weather warns long before the body's temperature shows it.
	var/obj/screen/f13/vital/temperature = hud.f13_vitals["temperature"]
	var/obj/screen/f13/vital/hunger = hud.f13_vitals["hunger"]
	for(var/exposure in list(CLIMATE_TIER_MILD, CLIMATE_TIER_MODERATE, CLIMATE_TIER_SEVERE))
		for(var/side in list(1, -1))
			H.climate_exposure = exposure * side
			H.bodytemperature = BODYTEMP_NORMAL + H.climate_exposure * CLIMATE_BODYTEMP_PER_EXPOSURE
			H.apply_climate_effects()
			hud.f13_refresh(H)
			var/list/expected = (side > 0) ? list("temp_hot", "temp_burning", "temp_burning_2") : list("temp_cold", "temp_freezing", "temp_freezing_2")
			TEST_ASSERT_EQUAL(temperature.icon_state, expected[1 + (exposure >= CLIMATE_TIER_MODERATE) + (exposure >= CLIMATE_TIER_SEVERE)], "The temperature icon plays down exposure of [exposure * side]")
	H.climate_exposure = 0
	H.bodytemperature = BODYTEMP_NORMAL
	H.apply_climate_effects()
	H.throw_alert("nutrition", /obj/screen/alert/starving)
	hud.f13_refresh(H)
	TEST_ASSERT_EQUAL(temperature.icon_state, "temp_ok", "The temperature icon didn't go back to normal")
	TEST_ASSERT_EQUAL(hunger.icon_state, "hunger_starving", "The hunger icon doesn't agree with its warning")
	for(var/category in H.alerts)
		TEST_ASSERT(hud.f13_shows(category), "The \"[category]\" warning is drawn as well as its vital")
	TEST_ASSERT(!hud.f13_shows("buckled"), "A warning the vitals don't show was hidden")

	H.radiation = RAD_MOB_VOMIT + 1
	H.nutrition = 0
	H.bodytemperature = 100
	H.hydration_tier = HYDRATION_TIER_CRITICAL
	H.adjustBruteLoss(H.maxHealth * 3)
	hud.f13_refresh(H)
	check_states(hud)

	check_layout()
	TEST_ASSERT_EQUAL(f13_click_params(list("button" = "2", "shift" = "1")), "icon-x=16;icon-y=16;right=1;shift=1", "A press on the terminal lost its modifiers")

	// Chat sent before its page loads is held, not lost, and only the newest is kept.
	var/datum/f13_terminal/terminal = new(null)
	var/list/state_item = f13_item("<b>A &amp; B</b>")
	TEST_ASSERT_EQUAL(f13_plain(state_item["text"]), "A & B", "Markup reached the terminal page")
	TEST_ASSERT_EQUAL(terminal.bind("party", list("kick", "x")), "party|kick|x", "A list argument doesn't make a stable key")
	qdel(terminal)

	TEST_ASSERT_EQUAL(f13_clean_chat_settings("{\"size\":99,\"font\":\"evil\",\"times\":1,\"other\":\"x\",\"words\":\"</script>\"}"), json_encode(list("size" = 8, "times" = TRUE, "words" = "&lt;/script&gt;")), "Chat settings from the client weren't cleaned")
	TEST_ASSERT_EQUAL(f13_clean_chat_settings("{\"phosphor\":\"custom\",\"hue\":900,\"shade\":20}"), json_encode(list("phosphor" = "custom", "hue" = 359, "shade" = 20)), "A custom colour wasn't kept")
	TEST_ASSERT_EQUAL(f13_clean_chat_settings("{\"phosphor\":\"a</script>\"}"), "\[]", "A colour that isn't a name was kept")
	TEST_ASSERT(isnull(f13_clean_chat_settings("not json")), "Chat settings that aren't an object were kept")

	var/mob/dead/observer/ghost = allocate(/mob/dead/observer)
	var/datum/hud/ghost/ghost_hud = new(ghost)
	check_states(ghost_hud)
	for(var/obj/screen/S in ghost_hud.static_inventory)
		TEST_ASSERT(istype(S, /obj/screen/f13), "[S.type] is left over on the ghost's HUD")
		TEST_ASSERT(f13_inset_loc(S.screen_loc, 0, 32) != S.screen_loc, "[S.type] \"[S.name]\" doesn't move clear of what is trimmed")
	qdel(ghost_hud)

	hud.hud_version = HUD_STYLE_REDUCED
	hud.f13_arrange()
	check_states(hud)
	TEST_ASSERT(!findtext(H.get_hand_screen_loc(1), "f13_gear"), "Reduced HUD left the hands in a column that isn't drawn")
	for(var/obj/screen/S as anything in hud.f13_places)
		TEST_ASSERT(!findtext(S.screen_loc, "f13_") && !S.invisibility, "[S.type] \"[S.name]\" went away with its panel")
		TEST_ASSERT(S in hud.infodisplay, "[S.type] \"[S.name]\" isn't part of the reduced HUD")
	for(var/obj/screen/old in list(hud.action_intent, hud.healths, hud.healthdoll, hud.staminas))
		TEST_ASSERT_EQUAL(old.invisibility, INVISIBILITY_ABSTRACT, "[old.type] is drawn as well as what replaced it")
	// The rail only goes on top of the dock where they would overlap
	for(var/columns in list(9, 11, 11.5, 12, 15, 25))
		var/list/rail = splittext(f13_rail_loc(0, 0, columns, TRUE), ",")
		var/beside = columns * 16 - 70 >= 113 // from the middle of the map: the rail's left side, and the dock's right
		TEST_ASSERT_EQUAL(rail[2] == "SOUTH+0:5", beside, "The rail is in the wrong place on a map [columns] wide")
	hud.hud_version = HUD_STYLE_STANDARD
	hud.f13_arrange()
	TEST_ASSERT(findtext(hud.zone_select.screen_loc, "f13_vitals") == 1, "Targeting didn't go back to the vitals panel")
	TEST_ASSERT_EQUAL(hud.f13_stamina_bar.invisibility, INVISIBILITY_ABSTRACT, "The rail is drawn while the vitals panel is open")

/// Whatever the window and whichever panels are open, the parts fill it exactly and the view has the shape of the map.
/datum/unit_test/f13_hud/proc/check_layout()
	var/list/full = f13_layout(1917, 978, TRUE, TRUE, 575, 25)
	TEST_ASSERT_EQUAL(full["view"], "15x15", "The normal window doesn't show the normal view")
	TEST_ASSERT_EQUAL(f13_layout(1917, 978, FALSE, FALSE, 575, 25)["view"], "21x15", "Closing both panels didn't give the game their room")
	TEST_ASSERT_EQUAL(f13_layout(1917, 978, FALSE, FALSE, 575, 25, 15)["view"], "15x15", "The title screen was given a view it doesn't fill")

	for(var/width in list(900, 1280, 1366, 1917, 2560, 3440))
		for(var/height in list(620, 978, 1340))
			for(var/open in 0 to 7)
				var/side = (open & 4) ? width * 0.3 : 0
				var/list/layout = f13_layout(width, height, open & 1, open & 2, side, 25)
				var/where = "[width]x[height] with panels [open]"
				TEST_ASSERT_EQUAL(layout["gear"] + layout["map"] + layout["vitals"] + layout["side"], width, "The parts don't add up to the window at [where]")
				var/list/view = getviewsize(layout["view"])
				TEST_ASSERT(view[1] % 2 && view[2] % 2, "An even view throws aiming off at [where]")
				TEST_ASSERT(view[1] >= 15 && view[2] >= 15, "Overlays stick out of the view and leave a black strip at [where]")
				var/aspect = layout["map"] / height
				var/spare = abs(layout["map"] - height * view[1] / view[2])
				// with a chat to take up the slack the map shows whole tiles, unless the window is too small for both
				if(side && layout["side"] > 300)
					TEST_ASSERT(abs(layout["map"] - height * round(aspect * 15, 1) / 15) <= 1, "The map doesn't show whole tiles at [where]")
				else if(aspect >= 1 && aspect <= 25 / 15) // outside that the limits on the view make more trimming certain
					TEST_ASSERT(spare / layout["map"] < 0.08, "Too much of the view is trimmed at [where]")

	// A chat the player dragged stays exactly where they let go of it, as long as the map has some room.
	for(var/side in list(310, 448, 575, 654, 718, 771, 850, 903))
		for(var/open in 0 to 3)
			var/list/layout = f13_layout(1917, 978, open & 1, open & 2, side, 25, null, TRUE)
			var/where = "a [side]px chat with panels [open]"
			TEST_ASSERT_EQUAL(layout["side"], side, "The divider moved off its place at [where]")
			TEST_ASSERT_EQUAL(layout["gear"] + layout["map"] + layout["vitals"] + layout["side"], 1917, "The parts don't add up to the window at [where]")
			var/list/view = getviewsize(layout["view"])
			TEST_ASSERT(view[1] % 2 && view[2] % 2, "An even view throws aiming off at [where]")
			TEST_ASSERT(view[1] >= 15 && view[2] >= 15, "Overlays stick out of the view and leave a black strip at [where]")
			if(layout["map"] >= 978)
				TEST_ASSERT(abs(layout["map"] - 978 * view[1] / view[2]) / layout["map"] < 0.08, "Too much of the view is trimmed at [where]")
	var/list/title = f13_layout(1917, 978, FALSE, FALSE, 718, 25, 15, TRUE)
	TEST_ASSERT_EQUAL("[title["side"]] [title["view"]]", "718 15x15", "The title screen didn't keep the chat's width or its own view")
	TEST_ASSERT_EQUAL(f13_layout(1917, 978, TRUE, TRUE, 1900, 25, null, TRUE)["map"], 586, "The chat could be dragged over the whole map")

	// 15 columns in a map 14 wide: half a tile goes on either side, and what is at the edges moves in by that
	TEST_ASSERT_EQUAL(json_encode(f13_trim(15, 15, 14 / 15)), json_encode(list(16, 0)), "The trimmed part is measured wrong")
	TEST_ASSERT_EQUAL(f13_inset_loc("EAST-1:28,CENTER+5:27", 16, 8), "EAST-1:12,CENTER+5:27", "Something at the right edge moved wrong")
	TEST_ASSERT_EQUAL(f13_inset_loc("WEST+0:4,NORTH+0:-6", 16, 8), "WEST+0:20,NORTH-1:18", "Something at the top left moved wrong")
	TEST_ASSERT_EQUAL(f13_inset_loc("SOUTH: 6, CENTER+2:24", 0, 30), "SOUTH+1:4,CENTER+2:24", "Something at the bottom moved wrong")
	TEST_ASSERT_EQUAL(f13_inset_loc("f13_gear:2:5,10:3", 16, 8), "f13_gear:2:5,10:3", "Something on a side panel moved with the map's trimming")

	// The line to type in stays on the map and off the character, whatever shape the map is and however Windows scales things.
	for(var/width in list(300, 586, 978, 1600))
		for(var/height in list(400, 978, 1340))
			for(var/scale in list(1, 1.5, 2))
				for(var/covers in list(FALSE, TRUE))
					var/list/place = f13_say_place(245, width, height, list(15, 15), covers, scale)
					var/where = "[width]x[height] at scale [scale]"
					TEST_ASSERT(place[1] >= 245 && place[1] + place[3] <= 245 + width, "The line to type in sticks out of the map at [where]")
					TEST_ASSERT(place[2] >= F13_SAY_HEIGHT * scale - 1, "The line to type in goes off the top at [where]")
					TEST_ASSERT(place[2] < height / 2 - (covers ? max(width, height) : min(width, height)) / 30 || height < 600, "The line to type in covers the character at [where]")

	TEST_ASSERT(f13_terminal_height(978, F13_PANEL_CHAT, 0.3) > 978 * 0.8, "Putting the chat away didn't give the terminal its room")
	TEST_ASSERT(f13_terminal_height(978, F13_PANEL_TERMINAL, 0.3) < 978 * 0.1, "Putting the terminal away left it open")
	TEST_ASSERT_EQUAL(f13_shape_view("31x31", 1.27), "31x25", "A zoomed view wasn't cut to the shape of the map")
	TEST_ASSERT_EQUAL(f13_shape_view("21x21", 0.6), "15x21", "A zoomed view wasn't cut to a tall map, or went below the normal view")

/datum/unit_test/f13_hud/proc/check_states(datum/hud/hud)
	for(var/obj/screen/S in (hud.static_inventory + hud.toggleable_inventory + hud.infodisplay))
		if(!istype(S, /obj/screen/f13) && !istype(S, /obj/screen/inventory) && !istype(S, /obj/screen/zone_sel/f13) && !istype(S, /obj/screen/action_bar))
			continue
		// BYOND only counts the tile part when sizing a map, so the offset must stay within a tile.
		if(findtext(S.screen_loc, "f13_") == 1 && f13_nudge(S.screen_loc, 0, 0) != S.screen_loc)
			Fail("[S.type] \"[S.name]\" at \"[S.screen_loc]\" would stretch its panel")
		if(S.icon && S.icon_state && !S.invisibility && !(S.icon_state in icon_states(S.icon)))
			Fail("[S.type] \"[S.name]\" uses missing icon state \"[S.icon_state]\" in [S.icon]")
#endif
