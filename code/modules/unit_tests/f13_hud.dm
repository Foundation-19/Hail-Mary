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

	check_weapon(H, hud)
	check_layout()
	check_title()
	TEST_ASSERT_EQUAL(f13_click_params(list("button" = "2", "shift" = "1")), "icon-x=16;icon-y=16;right=1;shift=1", "A press on the terminal lost its modifiers")

	// Chat sent before its page loads is held, not lost, and only the newest is kept.
	var/datum/f13_terminal/terminal = new(null)
	var/list/state_item = f13_item("<b>A &amp; B</b>")
	TEST_ASSERT_EQUAL(f13_plain(state_item["text"]), "A & B", "Markup reached the terminal page")
	TEST_ASSERT_EQUAL(terminal.bind("party", list("kick", "x")), "party|kick&x", "A list argument doesn't make a stable key")
	qdel(terminal)
	check_actions()
	check_terminal()
	check_windows()
	check_lobby()
	check_staff()
	check_panels()
	check_tools()
	check_pipboy()
	check_menu()
	check_build()
	check_verbs()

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

/// A gun's controls are only there while it is in the active hand, and do what the floating buttons did
/datum/unit_test/f13_hud/proc/check_weapon(mob/living/carbon/human/owner, datum/hud/human/hud)
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	H.hud_used = hud
	hud.mymob = H
	var/obj/screen/title = hud.f13_actions_title[1]
	hud.f13_refresh_weapon(H)
	TEST_ASSERT(!title.invisibility && !hud.f13_weapon_info.icon_state, "There are weapon controls without a weapon")

	var/obj/item/gun/gun = allocate(/obj/item/gun/ballistic/automatic/smg/smg10mm)
	H.put_in_active_hand(gun)
	gun.zoom_factor = 1
	gun.set_gun_light(new /obj/item/flashlight/seclite(gun))
	gun.alight = new(gun)
	hud.f13_refresh_weapon(H)
	check_states(hud)
	TEST_ASSERT(title.invisibility && hud.f13_weapon_info.icon_state, "The weapon controls don't take the place of the title")
	var/list/cells = list()
	for(var/obj/screen/f13/weapon/cell as anything in hud.f13_weapon_cells)
		if(cell.control)
			cells["[cell.control]"] = cell
	TEST_ASSERT_EQUAL(length(cells), 4, "A gun with a safety, fire modes, scope and light doesn't have a button for each")
	TEST_ASSERT(hud.f13_has_controls(gun), "A gun's buttons still float over the map")
	gun.alight.Grant(H)
	TEST_ASSERT(gun.alight.is_filed(), "The gunlight is on the bar as well as among the controls")

	usr = H
	var/was = gun.safety
	H.last_action = 0
	var/obj/screen/f13/weapon/safety = cells["safety"]
	safety.Click()
	TEST_ASSERT_NOTEQUAL(gun.safety, was, "The safety button doesn't switch it")
	TEST_ASSERT_EQUAL(findtext(safety.icon_state, "live") == 1, !gun.safety, "The safety button doesn't show what it is set to")
	var/obj/screen/f13/weapon/lamp = cells["[/datum/action/item_action/toggle_gunlight]"]
	was = gun.gun_light.on
	H.next_action = 0
	lamp.Click()
	TEST_ASSERT_NOTEQUAL(gun.gun_light.on, was, "The gunlight button doesn't switch it")
	was = gun.sel_mode
	gun.choose_firemode(length(gun.firemodes) + 1, H)
	TEST_ASSERT_EQUAL(gun.sel_mode, was, "A gun was set to a fire mode it doesn't have")
	usr = null

	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player
	var/datum/f13_window/weapon/page = new
	page.about(gun)
	terminal.open_window(page)
	check_cards(terminal, "a gun")
	var/other = (was == 1) ? 2 : 1
	terminal.act("mode", other)
	TEST_ASSERT_EQUAL(gun.sel_mode, other, "Picking a fire mode on a gun's page didn't set it")
	gun.forceMove(get_step(get_step(H, EAST), EAST))
	terminal.state()
	TEST_ASSERT(!length(terminal.windows), "The page of a gun that is out of reach stayed open")
	hud.f13_refresh_weapon(H)
	TEST_ASSERT(!title.invisibility && !hud.f13_weapon_info.icon_state, "The weapon controls stayed after it was put away")
	terminal.owner = null
	qdel(terminal)
	qdel(player.prefs)
	qdel(player)
	H.hud_used = null
	hud.mymob = owner

/datum/interview/unit_test
	owner_ckey = "f13newcomer"
	questions = list("Why?")
	responses = list("Because")

/datum/interview/unit_test/New()
	id = ++atomic_id

/datum/borgpanel/unit_test/New(to_user, mob/living/silicon/robot/to_borg)
	borg = to_borg

/// The panels that were windows of their own show what they are for, do what is pressed, and go when that does
/datum/unit_test/f13_hud/proc/check_panels()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	var/datum/admin_rank/rank = new("F13Test", R_EVERYTHING)
	var/datum/admins/admin = new(rank, "f13test")
	player.holder = admin
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player

	var/datum/interview/unit_test/I = new
	GLOB.interviews.open_interviews[I.owner_ckey] = I
	GLOB.interviews.enqueue(I)
	terminal.open_window(/datum/f13_window/staff/interviews)
	check_cards(terminal, "the interviews")
	TEST_ASSERT(terminal.keys["interview|[REF(I)]"], "An interview that waits isn't on the list")
	var/datum/f13_window/staff/interview/form = new
	form.subject = WEAKREF(I)
	terminal.open_window(form)
	check_cards(terminal, "an interview")
	terminal.act("verdict", FALSE)
	TEST_ASSERT_EQUAL(I.status, "interview_denied", "An interview can't be denied")
	terminal.act("verdict", TRUE)
	TEST_ASSERT_EQUAL(I.status, "interview_denied", "An interview was decided twice")
	GLOB.interviews.closed_interviews -= I
	GLOB.interviews.cooldown_ckeys -= I.owner_ckey

	var/list/rows_before = SSbccm.tgui_panel_wl_data
	SSbccm.tgui_panel_wl_data = list("displayData" = list(list("ckey" = "someone", "a_ckey" = "f13test", "timestamp" = "today")))
	terminal.open_window(/datum/f13_window/staff/bccm/keys)
	check_cards(terminal, "the whitelist")
	TEST_ASSERT(terminal.keys["remove|someone"], "A key can't be taken off the whitelist")
	SSbccm.tgui_panel_wl_data = rows_before
	terminal.open_window(/datum/f13_window/staff/bccm/providers)
	terminal.state()

	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot)
	var/datum/f13_window/staff/panel/borg/about_borg = new
	var/datum/borgpanel/unit_test/borgpanel = new(null, borg)
	about_borg.source = borgpanel
	terminal.open_window(about_borg)
	check_cards(terminal, "a cyborg")
	var/was = borg.lawupdate
	terminal.act("press", list("do" = "toggle_lawupdate"))
	TEST_ASSERT_NOTEQUAL(borg.lawupdate, was, "A switch on a cyborg's page does nothing")
	qdel(borg)
	terminal.state()
	TEST_ASSERT(QDELETED(about_borg) && QDELETED(borgpanel), "The page of a cyborg that is gone stayed open")

	var/datum/f13_window/staff/panel/shuttles/shuttles = new
	shuttles.source = SSshuttle
	terminal.open_window(shuttles)
	check_cards(terminal, "the shuttles")
	if(length(SSmapping.shuttle_templates))
		var/wanted = SSmapping.shuttle_templates[1]
		terminal.act("press", list("do" = "select_template", "shuttle_id" = wanted))
		TEST_ASSERT_EQUAL(SSshuttle.selected?.shuttle_id, wanted, "A shuttle can't be picked")
		check_cards(terminal, "the shuttles with one picked")
		terminal.query = wanted
		terminal.state()
		TEST_ASSERT(terminal.keys["press|do=select_template&shuttle_id=[wanted]"], "A shuttle can't be found")
		SSshuttle.selected = null
	terminal.close_window(shuttles)
	TEST_ASSERT(!QDELETED(SSshuttle), "Closing the page took the shuttles with it")

	var/datum/f13_window/staff/panel/pod/pod = new
	var/datum/centcom_podlauncher/launcher = new(H)
	pod.source = launcher
	terminal.open_window(pod)
	check_cards(terminal, "the supply pods")
	terminal.act("press", list("do" = "launchClone"))
	terminal.act("press", list("do" = "styleMissile"))
	TEST_ASSERT(launcher.launchClone && launcher.temp_pod.style == STYLE_MISSILE, "The switches for a supply pod do nothing")
	terminal.close_window(pod)
	TEST_ASSERT(QDELETED(launcher), "Closing the page left its pod behind")

	rank.rights = R_ADMIN
	terminal.open_window(/datum/f13_window/staff/bccm/providers)
	terminal.state()
	TEST_ASSERT(!(locate(/datum/f13_window/staff/bccm) in terminal.windows), "An admin has a list their rank isn't allowed to change")

	while(length(terminal.windows))
		terminal.close_window(terminal.windows[1])
	qdel(I)
	terminal.owner = null
	qdel(terminal)
	player.holder = null
	admin.deactivate()
	GLOB.deadmins -= "f13test"
	qdel(admin)
	qdel(player.prefs)
	qdel(player)

/// Every verb given a place on the terminal has a name of its own there, and the switches say what they are set to.
/datum/unit_test/f13_hud/proc/check_actions()
	var/list/named = list()
	var/list/registered = f13_registered_actions()
	for(var/path in registered)
		var/datum/f13_action/action = registered[path]
		TEST_ASSERT(length(action.name) && length(action.label), "[path] has no name on the terminal")
		var/name = "[action.page] [action.section] [action.full_name()]"
		if(path == /mob/camera/verb/ghost) // does for a camera what the one for living mobs does
			continue
		TEST_ASSERT(!named[name], "[path] and [named[name]] are both called \"[name]\"")
		named[name] = path
		if(findtext(action.hint, "key:") == 1)
			TEST_ASSERT(GLOB.keybindings_by_name[copytext(action.hint, 5)], "[path] shows the key of \"[action.hint]\", which isn't one")
	for(var/path in f13_dropped_actions())
		TEST_ASSERT(!registered[path] && !f13_action_for(path), "[path] is both left out of the terminal and on it")

	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot)
	for(var/procpath/P as anything in borg.verbs)
		if(P.name == "Activate Held Object")
			var/datum/f13_action/theirs = f13_action_for(P)
			TEST_ASSERT_EQUAL(theirs?.path, /mob/verb/mode, "A type's own version of a verb isn't where that verb is")

	var/datum/preferences/prefs = new(null)
	var/list/switches = f13_preference_switches()
	for(var/path in switches)
		var/list/entry = switches[path]
		TEST_ASSERT(registered[path], "The switch [path] isn't on the terminal")
		for(var/state in list(FALSE, TRUE, f13_preference_state(prefs, entry, TRUE)))
			f13_set_preference(prefs, entry, state)
			TEST_ASSERT_EQUAL(!!f13_preference_state(prefs, entry), !!state, "The switch [path] can't be set")
	for(var/variable in list("toggles", "chat_toggles", "cb_toggles"))
		TEST_ASSERT_EQUAL(prefs.vars[variable], initial(prefs.vars[variable]), "The switches put back to normal left [variable] changed")
	qdel(prefs)

	TEST_ASSERT(isnull(f13_clean_terminal_settings("nope")), "Terminal settings that aren't an object were kept")
	TEST_ASSERT_EQUAL(f13_clean_terminal_settings("{\"stars\":\[\"/client/verb/who\",\"/datum\",7],\"folds\":{\"notes\":1},\"x\":1}"), json_encode(list("stars" = list("/client/verb/who"), "folds" = list("notes" = TRUE))), "Terminal settings weren't cleaned")

/// A human only gets to see what a Pip-Boy measures with one on
/datum/unit_test/f13_hud/proc/check_pipboy()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player
	H.nutrition = 0
	terminal.show("STAT")
	TEST_ASSERT(has_dead_screen(terminal) && !has_bar(terminal), "Someone without a Pip-Boy knows their exact condition")
	TEST_ASSERT(length(H.f13_feelings()), "Someone who is starving doesn't feel it")
	terminal.open_window(/datum/f13_window/map)
	TEST_ASSERT(has_dead_screen(terminal), "The map works without a Pip-Boy")
	var/obj/item/pda/pipboy = allocate(/obj/item/pda)
	H.wear_id = pipboy
	TEST_ASSERT(!has_dead_screen(terminal), "The map stayed off with a Pip-Boy on")
	terminal.show("STAT")
	TEST_ASSERT(!has_dead_screen(terminal) && has_bar(terminal), "The condition isn't shown with a Pip-Boy on")
	H.wear_id = null
	terminal.owner = null
	qdel(terminal)
	qdel(player.prefs)
	qdel(player)

/datum/unit_test/f13_hud/proc/has_dead_screen(datum/f13_terminal/terminal)
	for(var/list/card as anything in terminal.state()["cards"])
		for(var/list/line as anything in card["rows"])
			if(line["dead"])
				return TRUE
	return FALSE

/datum/unit_test/f13_hud/proc/has_bar(datum/f13_terminal/terminal)
	for(var/list/card as anything in terminal.state()["cards"])
		for(var/list/line as anything in card["rows"])
			if(!isnull(line["bar"]))
				return TRUE
	return FALSE

/// A right click shows what the player can do, and nothing about who or what it is that they don't know
/datum/unit_test/f13_hud/proc/check_menu()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human)
	other.real_name = "Secret Person"
	other.name = "Secret Person"
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player
	var/datum/f13_menu/menu = new(terminal)

	var/list/state = menu.state(other)
	var/list/names = list()
	for(var/list/button as anything in state["buttons"])
		names += button["text"]
	for(var/name in list("EXAMINE", "POINT", "PULL", "SEARCH"))
		TEST_ASSERT(name in names, "[name] isn't in the menu of someone in reach: [jointext(names, ", ")]")
	TEST_ASSERT(!length(state["staff"]) && !state["who"], "A player was given the tools of staff")
	TEST_ASSERT(!findtext(json_encode(state), "Secret"), "The menu gave away the name of a stranger")
	H.remember_face(other, "Bob")
	TEST_ASSERT_EQUAL(menu.state(other)["name"], "Bob", "The menu doesn't use the name someone is remembered by")

	var/mob/dead/observer/ghost = allocate(/mob/dead/observer)
	ghost.add_overlay(mutable_appearance('icons/mob/mob.dmi', "ghost_red"))
	var/list/picture = menu.picture_of(ghost)
	TEST_ASSERT(picture["icon"] && !picture["full"], "The picture of a ghost is left to the client, which makes a mess of it")

	var/obj/item/pen/pen = allocate(/obj/item/pen)
	state = menu.state(pen)
	var/take
	for(var/list/button as anything in state["buttons"])
		if(button["text"] == "TAKE")
			take = button["key"]
	TEST_ASSERT(take, "Something in reach can't be taken")
	TEST_ASSERT(length(state["here"]) >= 2, "What lies on the same tile isn't listed")
	menu.target = WEAKREF(other)
	menu.state(other)
	menu.is_open = TRUE
	menu.use(take)
	TEST_ASSERT(menu.is_open && pen.loc != H, "A button of an older menu still did something")

	player.holder = player
	for(var/path in f13_registered_actions())
		player.verbs += path
	state = menu.state(other)
	TEST_ASSERT(length(state["staff"]) && findtext(state["who"], "Secret Person"), "Staff aren't told who it is, or have no tools")
	for(var/list/tool as anything in state["staff"])
		TEST_ASSERT_EQUAL(!!tool["ask"], (tool["text"] in list("Delete", "Heal completely")), "\"[tool["text"]]\" is asked about when it shouldn't be, or isn't when it should")

	// The middle of a 15x15 view that fills a map of 480 pixels, and its bottom left corner
	TEST_ASSERT_EQUAL(json_encode(f13_screen_pixel("8:17,8:17", 100, 480, 480, list(15, 15), FALSE)), json_encode(list(340, 240)), "The menu doesn't open at the mouse")
	TEST_ASSERT_EQUAL(json_encode(f13_screen_pixel("1:1,1:1", 100, 480, 480, list(15, 15), FALSE)), json_encode(list(100, 480)), "The menu doesn't open at the mouse in a corner")
	qdel(menu)
	terminal.owner = null
	qdel(terminal)
	qdel(player.prefs)
	qdel(player)

/// Build mode does what its window says, can undo it, and never deletes a player
/datum/unit_test/f13_hud/proc/check_build()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	player.player_details = new
	var/datum/admin_rank/rank = new("F13Test", R_EVERYTHING)
	var/datum/admins/admin = new(rank, "f13test")
	player.holder = admin
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player
	player.f13_terminal = terminal
	terminal.open_window(/datum/f13_window/staff/create/builder)
	terminal.state()
	TEST_ASSERT(!length(terminal.windows), "The build window is open outside of build mode")

	var/datum/buildmode/B = new(player)
	terminal.open_window(/datum/f13_window/staff/create/builder)
	for(var/tool in subtypesof(/datum/buildmode_mode))
		terminal.act("tool", tool)
		TEST_ASSERT_EQUAL(B.mode.type, tool, "[tool] can't be picked")
		check_cards(terminal, "building with [tool]")

	terminal.act("tool", /datum/buildmode_mode/advanced)
	terminal.act("pick", /obj/structure/closet)
	var/turf/last = run_loc_top_right // the test's own people stand in the other corner
	var/turf/first = locate(last.x - 2, last.y - 2, last.z)
	var/floor = first.type
	B.mode.handle_click(player, "left=1", first)
	TEST_ASSERT(locate(/obj/structure/closet) in first, "A click didn't place anything")
	B.undo()
	TEST_ASSERT(!(locate(/obj/structure/closet) in first), "What was placed can't be undone")

	terminal.act("pick", /turf/closed/wall)
	terminal.act("shape", "OUTLINE")
	B.mode.handle_click(player, "left=1", first)
	B.mode.handle_click(player, "right=1", last)
	TEST_ASSERT(!B.mode.cornerA && first.type == floor, "The other button didn't call the shape off")
	B.mode.handle_click(player, "left=1", first)
	B.mode.handle_click(player, "left=1", last)
	var/walls = 0
	for(var/turf/T as anything in block(first, last))
		walls += istype(T, /turf/closed/wall)
	TEST_ASSERT_EQUAL(walls, 8, "An outline of 3 by 3 has the wrong number of walls")
	B.undo()
	for(var/turf/T as anything in block(first, last))
		TEST_ASSERT_EQUAL(T.type, floor, "A wall wasn't turned back into floor")

	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human)
	other.ckey = "f13other"
	var/obj/structure/closet/closet = allocate(/obj/structure/closet, first)
	other.forceMove(closet)
	var/obj/item/pen/pen = allocate(/obj/item/pen, first)
	pen.name = "odd pen"
	terminal.act("shape", "BOX")
	terminal.act("removes", "CREATURES")
	B.mode.handle_click(player, "right=1", first)
	B.mode.handle_click(player, "right=1", last)
	TEST_ASSERT(!QDELETED(other) && !QDELETED(closet), "A player was deleted along with what they were in")
	TEST_ASSERT(QDELETED(pen), "A box wasn't cleared")
	B.undo()
	pen = locate(/obj/item/pen) in first
	TEST_ASSERT_EQUAL(pen?.name, "odd pen", "What was deleted didn't come back")
	qdel(pen)
	other.ckey = null

	terminal.act("tool", /datum/buildmode_mode/varedit)
	terminal.act("variable", null, null, "name")
	var/datum/buildmode_mode/varedit/setter = B.mode
	setter.valueholder = "Renamed"
	B.mode.handle_click(player, "left=1", closet)
	TEST_ASSERT_EQUAL(closet.name, "Renamed", "A variable wasn't set")
	B.undo()
	TEST_ASSERT(closet.name != "Renamed", "A variable wasn't put back")

	terminal.close_window(locate(/datum/f13_window/staff/create/builder) in terminal.windows)
	TEST_ASSERT(QDELETED(B) && !player.click_intercept && player.show_popup_menus, "Closing the window didn't leave build mode")
	player.f13_terminal = null
	terminal.owner = null
	qdel(terminal)
	player.holder = null
	qdel(admin)
	qdel(player.prefs)
	qdel(player)

/// Every verb someone can have is either on the terminal under a name that was thought about, or left out of it on purpose
/datum/unit_test/f13_hud/proc/check_verbs()
	var/list/lost = list()
	var/list/paths = typesof(/client/verb) + typesof(/client/proc)
	for(var/kind in typesof(/mob))
		paths |= typesof("[kind]/verb") + typesof("[kind]/proc")
	TEST_ASSERT(/mob/verb/say_verb in paths, "The verbs of mobs weren't looked through")
	for(var/procpath/P as anything in paths)
		var/datum/f13_action/action = f13_action_for(P)
		if(action && action.order == INFINITY && action.section != uppertext(P.category)) // what a creature can do is together in a card of its own
			lost += "[P] \[[P.category]] -> [action.page]/[action.section]"
	TEST_ASSERT(!length(lost), "Verbs without a place of their own: [lost.Join("; ")]")

/// As much of a client as the terminal needs
/datum/f13_stand_in
	var/mob/mob
	var/mob/eye
	var/datum/preferences/prefs
	var/datum/holder
	var/key = "F13Test"
	var/fakekey
	var/list/verbs = list()
	var/list/screen = list()
	var/list/images = list()
	var/ckey = "f13test"
	var/avgping = 0
	var/f13_chat_ready = FALSE
	var/f13_terminal
	var/is_fullscreen = FALSE
	var/show_popup_menus = TRUE
	var/click_intercept
	var/datum/player_details/player_details
	var/AI_Interact = FALSE
	var/stat_tab
	var/tgui_panel
	var/statusMessage
	var/view = "15x15"
	var/datum/admin_help/current_ticket
	var/datum/interviewee

/datum/f13_stand_in/proc/has_antag_hud()
	return FALSE

/datum/f13_stand_in/proc/is_mentor()
	return FALSE

/datum/f13_stand_in/proc/is_content_unlocked()
	return TRUE

/datum/f13_stand_in/proc/has_default_view()
	return TRUE

/// The tabs hold what they should, and folding, starring and searching do what they say.
/datum/unit_test/f13_hud/proc/check_terminal()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human)
	H.mind_initialize()
	var/obj/item/healthanalyzer/analyzer = new(H)
	H.put_in_hands(analyzer)
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	player.holder = player
	for(var/path in f13_registered_actions())
		player.verbs += path
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player

	var/list/seen = list()
	for(var/tab in terminal.tab_names)
		terminal.tab = tab
		terminal.state()
		for(var/id in terminal.opened)
			terminal.folds[id] = TRUE
		for(var/list/card as anything in terminal.state()["cards"])
			TEST_ASSERT(length(card["rows"]), "The [card["id"]] card on [tab] is empty")
		for(var/key in terminal.keys)
			if(findtext(key, "verb|") == 1)
				TEST_ASSERT(!seen[key] || tab == "ACTIONS" || tab == "PARTY", "[key] is on both [seen[key]] and [tab]")
				seen[key] = tab
	for(var/datum/f13_action/action as anything in terminal.available())
		if(isnull(f13_action_useful(action.path, player)) && action.page != "PARTY" && !length(terminal.choices(action.path)))
			TEST_ASSERT(seen["verb|[action.path]"], "[action.path] can't be found on any tab")

	terminal.show("ACTIONS")
	terminal.state()
	var/mode = analyzer.mode
	usr = H
	for(var/key in terminal.keys)
		if(findtext(key, "gear|") == 1)
			terminal.act("gear", terminal.keys[key][2])
	usr = null
	TEST_ASSERT_NOTEQUAL(analyzer.mode, mode, "What a held item can do isn't on the terminal")
	H.set_resting(TRUE, TRUE)
	terminal.state()
	var/rests = FALSE
	for(var/list/card as anything in terminal.cards)
		for(var/list/line as anything in card["rows"])
			for(var/list/chip as anything in line["chips"])
				rests |= (chip["text"] == "Rest" && chip["sw"])
	TEST_ASSERT(rests, "The button to rest doesn't say they are resting")
	TEST_ASSERT(terminal.opened["ACTIONS/HELP AND PLAYERS"], "A section that starts out open doesn't")
	terminal.act("fold", "ACTIONS/HELP AND PLAYERS")
	terminal.state()
	TEST_ASSERT(!terminal.opened["ACTIONS/HELP AND PLAYERS"], "A section didn't fold")
	terminal.act("fold", "ACTIONS/HELP AND PLAYERS")
	terminal.act("star", "/client/verb/who")
	TEST_ASSERT(findtext(player.prefs.f13_terminal_settings, "/client/verb/who"), "A star wasn't saved")
	terminal.state()
	TEST_ASSERT(terminal.keys["star|/client/verb/who"], "A starred action can't be unstarred")
	terminal.query = "ghostears" // what it used to be called
	terminal.state()
	TEST_ASSERT(terminal.keys["verb|/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_ears/verb/toggle_ghost_ears"], "An old name doesn't find the verb")
	TEST_ASSERT(length(terminal.cards[1]["rows"]) < 4, "A search found things that don't fit")

	terminal.show("DATA")
	TEST_ASSERT_EQUAL(terminal.query, "", "The search was still there on another tab")
	terminal.act("note", null, null, "<b>meet at the bar</b>")
	TEST_ASSERT(findtext(H.mind.memory, "meet at the bar") && !findtext(H.mind.memory, "<b>"), "A note wasn't written down clean")
	terminal.act("note", null, null, "buy water")
	terminal.state()
	var/written = splittext(H.mind.memory, regex("<br>", "i"))
	for(var/line in written)
		TEST_ASSERT(!length(line) || terminal.keys["open_note|[md5(line)]"], "The note \"[line]\" can't be opened")
		if(findtext(line, "meet at the bar"))
			terminal.act("open_note", md5(line))
	var/datum/f13_window/note/note = locate() in terminal.windows
	TEST_ASSERT(note, "A note didn't open")
	terminal.act("save", null, null, "meet at the <i>gate</i>", note)
	TEST_ASSERT(findtext(H.mind.memory, "gate") && !findtext(H.mind.memory, "<i>") && !findtext(H.mind.memory, "bar") && findtext(H.mind.memory, "buy water"), "A note wasn't changed, or others were: [H.mind.memory]")
	TEST_ASSERT(QDELETED(note), "A note stayed open after it was saved")
	H.mind.change_note("buy water", "")
	TEST_ASSERT(!findtext(H.mind.memory, "buy water") && findtext(H.mind.memory, "gate"), "A note wasn't deleted")

	terminal.act("preset", "quiet")
	TEST_ASSERT(!(player.prefs.toggles & (SOUND_LOBBY | SOUND_AMBIENCE | SOUND_ANNOUNCEMENTS)), "Quiet left sounds on")
	terminal.act("preset", "undo")
	TEST_ASSERT_EQUAL(player.prefs.toggles, initial(player.prefs.toggles), "The preset wasn't undone")

	H.special_c = 10
	other.invite("party", "Join?", CALLBACK(H, TYPE_PROC_REF(/mob/living, welcome_to_party), other))
	other.answer_invitation("party", TRUE)
	TEST_ASSERT(H.party && other.party == H.party, "Accepting an invitation didn't put them in the party")
	terminal.show("PARTY")
	terminal.state()
	TEST_ASSERT(terminal.keys["party|[list2params(list("kick", REF(other)))]"], "The leader can't kick a member")
	qdel(H.party)

	player.holder = null
	terminal.tab = "ADMIN"
	TEST_ASSERT_EQUAL(terminal.state()["view"], "STAT", "The admin tab was open to a player")
	terminal.owner = null
	qdel(terminal)
	qdel(player.prefs)
	qdel(player)

/// Windows show something, do what is clicked in them, and give their place back when they close.
/datum/unit_test/f13_hud/proc/check_windows()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	H.mind_initialize()
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	player.verbs += /client/verb/mentorhelp
	H.verbs += /mob/living/proc/creategang
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player
	terminal.show("DATA")

	var/mob/dead/observer/ghost = allocate(/mob/dead/observer)
	for(var/path in subtypesof(/datum/f13_window) - list(/datum/f13_window/note, /datum/f13_window/page, /datum/f13_window/nearby, /datum/f13_window/interview, /datum/f13_window/join, /datum/f13_window/polls, /datum/f13_window/flavor, /datum/f13_window/page/setup, /datum/f13_window/pai_card, /datum/f13_window/weapon) - typesof(/datum/f13_window/staff) - typesof(/datum/f13_window/ask))
		player.mob = H
		var/datum/f13_window/made = terminal.open_window(path)
		if(!made.usable())
			player.mob = ghost
		var/list/state = terminal.state()
		TEST_ASSERT(made in terminal.windows, "[path] didn't stay open")
		TEST_ASSERT(made.small || terminal.front == made, "[path] didn't come to the front")
		TEST_ASSERT(length(state["cards"]), "[path] has nothing in it")
		for(var/list/card as anything in state["cards"])
			TEST_ASSERT(length(card["rows"]) || !card["open"], "The [card["id"]] card of [path] is empty")
		if(made.small) // nothing was clicked for it, so it is above everything else
			TEST_ASSERT_EQUAL(state["cards"][1]["id"], "top[REF(made)]", "[path] isn't at the top")
			TEST_ASSERT(length(state["cards"][1]["rows"]) > 1, "[path] has nothing in it")
		var/large = 0
		for(var/datum/f13_window/window as anything in terminal.windows)
			large += !window.small
		TEST_ASSERT(large <= F13_MAX_WINDOWS, "More windows are open than fit")
		TEST_ASSERT_EQUAL(length(state["windows"]), large, "The strip doesn't have every window")
	player.mob = H
	terminal.state()
	for(var/datum/f13_window/window as anything in terminal.windows)
		TEST_ASSERT(window.usable(), "[window.type] stayed open for someone who can't use it")
	for(var/datum/f13_window/window as anything in terminal.windows.Copy())
		terminal.act("close", REF(window))
	TEST_ASSERT_EQUAL(terminal.state()["view"], "DATA", "Closing the windows didn't bring the tab back")

	var/datum/f13_window/gang = terminal.open_window(/datum/f13_window/gang)
	terminal.act("found", "gang", null, "The <b>Testers</b>", gang)
	var/datum/gang/made = H.gang
	TEST_ASSERT(istype(made) && !findtext(made.name, "<b>"), "Starting a gang didn't make one with a clean name")
	var/named = FALSE
	for(var/list/line as anything in terminal.state()["cards"][1]["rows"])
		named |= (line["text"] == "THE <B>TESTERS</B>")
	TEST_ASSERT(named, "The page wasn't given a name as it was typed")
	terminal.act("welcome", null, null, "Hello", gang)
	TEST_ASSERT_EQUAL(made.welcome_text, "Hello", "A gang's welcome wasn't saved")
	terminal.act("color", null, null, "red; something", gang)
	TEST_ASSERT(!findtext(made.color, "red"), "A gang took something that isn't a colour")
	terminal.act("leave", within = gang)
	TEST_ASSERT(!H.gang && (gang in terminal.windows), "Leaving a gang didn't work, or closed the window")

	// What a line asks unfolds right below it, and folds up when the line is clicked again
	terminal.show("ACTIONS")
	terminal.state()
	terminal.clicked = "verb|/client/verb/mentorhelp"
	terminal.clicked_card = "ACTIONS/HELP AND PLAYERS"
	terminal.clicked_at = world.time
	var/datum/f13_window/ask/question = ask(terminal, "list", list("apple" = 1, "pear" = 2))
	var/below = FALSE
	for(var/list/card as anything in terminal.state()["cards"])
		for(var/i in 2 to length(card["rows"]))
			var/list/line = card["rows"][i]
			if(!line["sub"] || card["rows"][i - 1]["sub"])
				continue
			for(var/list/chip as anything in card["rows"][i - 1]["chips"] || list(card["rows"][i - 1]))
				below |= (chip["key"] == "verb|/client/verb/mentorhelp" && chip["on"])
	TEST_ASSERT(below, "A question isn't below the line that asked it")
	terminal.show("DATA")
	for(var/list/card as anything in terminal.state()["cards"])
		for(var/list/line as anything in card["rows"])
			TEST_ASSERT(!line["sub"], "A question is on a tab it has nothing to do with")
	terminal.show("ACTIONS")
	terminal.fold_up("verb|/client/verb/mentorhelp")
	TEST_ASSERT(question.done && isnull(question.answer), "Clicking the line again didn't close what it asked")

	question = ask(terminal, "list", list("apple" = 1, "pear" = 2))
	terminal.state()
	terminal.act("answer", 2, within = question)
	TEST_ASSERT(question.done && question.answer == "pear", "Picking from a list gave \"[question.answer]\"")
	question = ask(terminal, "number")
	terminal.act("answer", null, null, "12", question)
	TEST_ASSERT_EQUAL(question.answer, 12, "A number wasn't read")
	question = ask(terminal, "color")
	terminal.act("answer", null, null, "#12AB3F", question)
	TEST_ASSERT_EQUAL(question.answer, "#12ab3f", "A colour wasn't read")
	question = ask(terminal, "text")
	terminal.act("close", REF(question))
	TEST_ASSERT(question.done && isnull(question.answer), "Closing a question left the verb waiting, or answered it")
	question = ask(terminal, "text")
	player.mob = ghost
	terminal.state()
	TEST_ASSERT(question.done && isnull(question.answer), "A question was still there for another mob")

	player.mob = H
	question = ask(terminal, "key")
	terminal.act("answer", null, null, "{\"key\":\"f\",\"shift\":\"1\"}", question)
	var/list/pressed = question.answer
	TEST_ASSERT(islist(pressed) && pressed["key"] == "f" && pressed["shift"] == "1", "A key wasn't read")

	var/datum/f13_window/ask/form/form = new
	form.settings = list("mainsettings" = list(
		"count" = list("desc" = "How many", "type" = "number", "value" = 3),
		"loud" = list("desc" = "Loud", "type" = "boolean", "value" = "No")))
	form.asked = WEAKREF(H)
	terminal.open_window(form)
	terminal.state()
	terminal.act("write", "count", null, "7", form)
	terminal.act("write", "count", null, "many", form)
	terminal.act("flip", "loud", within = form)
	TEST_ASSERT(form.settings["mainsettings"]["count"]["value"] == 7 && form.settings["mainsettings"]["loud"]["value"] == "Yes", "A form didn't take what was filled in")
	terminal.act("start", within = form)
	TEST_ASSERT(form.done && form.answer, "A form that was started told whatever asked that it wasn't")

	var/datum/f13_window/ask/values/values = new
	values.message = "Which?"
	values.names = list("ONE", "TWO")
	values.answers = list("ONE" = TRUE, "TWO" = TRUE)
	values.locked = list("TWO" = TRUE)
	values.asked = WEAKREF(H)
	terminal.open_window(values)
	terminal.state()
	TEST_ASSERT(terminal.keys["flip|ONE"] || terminal.keys["[REF(values)]|flip|ONE"], "A switch can't be used")
	terminal.act("flip", "ONE", within = values)
	terminal.act("flip", "TWO", within = values)
	TEST_ASSERT(!values.answers["ONE"] && values.answers["TWO"], "A switch didn't change, or a locked one did")
	terminal.act("cancel", within = values)
	TEST_ASSERT(values.done && !values.answer, "Switches that were cancelled were saved")

	player.f13_terminal = terminal
	check_setup(terminal)
	check_mannequin(terminal)
	check_loadout(terminal)
	player.f13_terminal = null
	terminal.owner = null
	qdel(terminal)
	qdel(player.prefs)
	qdel(player)

/// A ticket that nobody has to write
/datum/admin_help/unit_test/New()
	name = "Stuck in a wall"
	state = AHELP_ACTIVE
	opened_at = world.time
	initiator_ckey = "f13other"
	initiator_key_name = "F13Other"
	_interactions = list("<font color='red'>Stuck in a wall</font>")

/// Staff find the players and what they can do, and only what their rank is allowed to
/datum/unit_test/f13_hud/proc/check_staff()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human)
	other.name = "Tested Person"
	other.ckey = "f13other"
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	var/datum/admin_rank/rank = new("F13Test", R_ADMIN)
	var/datum/admins/admin = new(rank, "f13test")
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player

	terminal.open_window(/datum/f13_window/staff/secrets)
	terminal.state()
	TEST_ASSERT(!length(terminal.windows), "The secrets were open to a player")
	player.holder = admin
	for(var/path in f13_registered_actions())
		player.verbs += path
	for(var/path in f13_verb_needs())
		TEST_ASSERT(f13_registered_actions()[path], "[path] is asked about, but isn't on the terminal")
	for(var/path in f13_on_player_page())
		TEST_ASSERT(f13_registered_actions()[path], "[path] is said to be on a player's page, but isn't on the terminal")

	terminal.open_window(/datum/f13_window/staff/secrets)
	terminal.state()
	TEST_ASSERT(terminal.keys["link|secrets=manifest"], "An admin doesn't have the list of jobs")
	TEST_ASSERT(!terminal.keys["link|secrets=power"], "An admin has a secret their rank isn't allowed to use")
	rank.rights = R_EVERYTHING
	terminal.state()
	TEST_ASSERT(terminal.keys["link|secrets=power"], "A secret is missing for someone with every right")
	terminal.query = "disease outbreak"
	terminal.state()
	TEST_ASSERT(terminal.keys["link|secrets=virus"] && !terminal.keys["link|secrets=power"], "Searching the secrets didn't find just what fits")

	terminal.open_window(/datum/f13_window/staff/players)
	terminal.query = "tested person"
	terminal.state()
	TEST_ASSERT(terminal.keys["player|[REF(other)]"], "A player who lost connection isn't on the list")

	terminal.open_window(/datum/f13_window/staff/game)
	var/list/pages = list("secrets" = /datum/f13_window/staff/secrets, "the game panel" = /datum/f13_window/staff/game)
	for(var/name in pages)
		terminal.open_window(pages[name])
		check_cards(terminal, name)

	var/datum/f13_window/staff/player/page = new
	page.about(other)
	terminal.open_window(page)
	var/list/parts = page.get_parts(other)
	TEST_ASSERT(length(parts) >= 5, "The page of a player is missing a part")
	for(var/part in parts)
		terminal.act("part", part)
		check_cards(terminal, "a player's [part]")
		TEST_ASSERT(terminal.keys["link|[list2params(list("getmob" = REF(other)))]"], "A player can't be brought from the [part] part of their page")
	check_treatment(terminal, page, H, other)
	check_roles(terminal, page, other)
	TEST_ASSERT_EQUAL(page.title, "Tested Person", "A player's page isn't named after them")
	rank.rights = R_BAN
	other.adjustBruteLoss(30, TRUE, TRUE)
	page.act_health("treat", list("brute"))
	TEST_ASSERT(other.getBruteLoss() > 0, "Someone who isn't allowed to healed a player")
	terminal.state()
	TEST_ASSERT(!(page in terminal.windows), "A player's page stayed open for a rank that can't use it")
	rank.rights = R_EVERYTHING

	var/datum/admin_help/unit_test/ticket = new
	var/datum/f13_window/staff/ticket/about = new
	about.subject = WEAKREF(ticket)
	terminal.open_window(about)
	check_cards(terminal, "a ticket")
	TEST_ASSERT(terminal.keys["ticket_do|resolve"] && !terminal.keys["ticket_do|reopen"], "An open ticket can't be resolved, or can be reopened")
	check_ticket_status(terminal, ticket)
	qdel(ticket)
	terminal.state()
	TEST_ASSERT(!length(terminal.windows) || !(about in terminal.windows), "The page of a ticket that is gone stayed open")

	// What a verb is used on
	var/list/people = terminal.find_targets("human")
	var/found = 0
	for(var/name in people)
		var/datum/weakref/held = people[name]
		TEST_ASSERT(ishuman(held.resolve()), "[name] isn't a human")
		found += (held.resolve() == other)
	TEST_ASSERT_EQUAL(found, 1, "A human that verbs can be used on is listed [found] times")
	TEST_ASSERT_EQUAL(f13_unused_name("a", list("a", "a (2)")), "a (3)", "Two things of the same name can't be told apart")
	other.forceMove(get_step(H, EAST))
	terminal.call_verb(/mob/living/verb/pulled, list(other))
	TEST_ASSERT_EQUAL(H.pulling, other, "A verb wasn't given what it is used on")
	H.stop_pulling()
	H.verbs -= /mob/living/verb/pulled
	terminal.call_verb(/mob/living/verb/pulled, list(other))
	TEST_ASSERT(!H.pulling, "A verb was used by someone who doesn't have it")

	// Off duty the tab is only there to go back
	while(length(terminal.windows))
		terminal.close_window(terminal.windows[1])
	terminal.query = ""
	terminal.tab = "ADMIN"
	player.holder = null
	GLOB.deadmins["f13test"] = admin
	var/list/state = terminal.state()
	TEST_ASSERT_EQUAL(terminal.tab, "ADMIN", "An admin can't get to their tab while they are off duty")
	TEST_ASSERT(terminal.keys["duty"] || terminal.keys["duty|"], "There is no way back on duty")
	TEST_ASSERT_EQUAL(length(state["cards"]), 1, "An admin who is off duty is shown more than the way back")
	GLOB.deadmins -= "f13test"
	terminal.state()
	TEST_ASSERT(terminal.tab != "ADMIN", "A player got to the tab of the staff")

	other.ckey = null
	terminal.owner = null
	qdel(terminal)
	admin.deactivate()
	GLOB.deadmins -= "f13test"
	qdel(admin)
	qdel(player.prefs)
	qdel(player)

/// The list of tickets says how each of them is going, and the tab says so when someone is waiting
/datum/unit_test/f13_hud/proc/check_ticket_status(datum/f13_terminal/terminal, datum/admin_help/ticket)
	ticket.id = 4242
	GLOB.ahelp_tickets.active_tickets += ticket
	expect_status(terminal, ticket, "NEW", TRUE)
	ticket.HandleIssue("Bob")
	expect_status(terminal, ticket, "HANDLED", FALSE)
	ticket.staff_spoke("Alice")
	expect_status(terminal, ticket, "ANSWERED", FALSE)
	TEST_ASSERT_EQUAL(ticket.handler, "Bob", "A ticket was taken from who handles it by someone else's answer")
	ticket.player_spoke()
	expect_status(terminal, ticket, "NEEDS REPLY", TRUE)
	ticket.ICIssue("<b>Bob</b>")
	TEST_ASSERT_EQUAL(ticket.ended_by, "Bob", "A ticket doesn't say who ended it")
	expect_status(terminal, ticket, "IC ISSUE", FALSE)
	ticket.Reopen()
	expect_status(terminal, ticket, "NEW", TRUE)
	ticket.Resolve("Bob", TRUE)
	expect_status(terminal, ticket, "RESOLVED", FALSE)

/datum/unit_test/f13_hud/proc/expect_status(datum/f13_terminal/terminal, datum/admin_help/ticket, status, waiting)
	terminal.tab = "ADMIN"
	terminal.front = null
	terminal.query = ""
	terminal.folds = list("past" = TRUE)
	var/list/state = terminal.state()
	var/seen
	for(var/list/card as anything in state["cards"])
		for(var/list/item as anything in card["rows"])
			if(findtext(item["text"], "#[ticket.id] ") == 1)
				seen = item["tag"]
	TEST_ASSERT_EQUAL(seen, status, "A ticket in the list is shown as the wrong thing")
	for(var/list/tab as anything in state["tabs"])
		if(tab["name"] == "ADMIN")
			TEST_ASSERT_EQUAL(!!tab["hot"], waiting, "The tab of the staff is marked wrong for a ticket that is [status]")

/// Anything can be found to be made, and what something is made of is there to look at
/datum/unit_test/f13_hud/proc/check_tools()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human)
	var/datum/f13_stand_in/player = new
	player.mob = H
	player.eye = H
	player.prefs = new(null)
	var/datum/admin_rank/rank = new("F13Test", R_EVERYTHING)
	var/datum/admins/admin = new(rank, "f13test")
	player.holder = admin
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player

	var/datum/f13_window/staff/create/create = terminal.open_window(/datum/f13_window/staff/create, "ITEM")
	for(var/kind in create.get_kinds())
		terminal.act("kind", kind)
		check_cards(terminal, "making a [kind]")
		TEST_ASSERT_EQUAL(create.base, create.get_kinds()[kind], "Switching to [kind] shows something else")
	terminal.act("kind", "GUN")
	terminal.query = "item/gun/ballistic"
	terminal.state()
	TEST_ASSERT(length(create.found), "No guns were found by their path")
	for(var/path in create.found)
		TEST_ASSERT(ispath(path, /obj/item/gun), "[path] was found between the guns")
	TEST_ASSERT(terminal.keys["make|[create.found[1]]"], "What was found can't be made")
	for(var/typed in list("37" = 37, "500" = 100, "" = 1, "-4" = 1))
		terminal.act("count", null, null, typed)
		TEST_ASSERT_EQUAL(create.count, list("37" = 37, "500" = 100, "" = 1, "-4" = 1)[typed], "The wrong number is made after typing \"[typed]\"")
	terminal.act("into", /obj/item/gun/ballistic)
	terminal.state()
	TEST_ASSERT(terminal.keys["into|/obj/item/gun"] && terminal.keys["make|/obj/item/gun/ballistic"], "There is no way back up, or the type itself can't be made")

	var/datum/f13_window/staff/vars/vars = new
	vars.look_at(H)
	terminal.open_window(vars)
	H.name = "Some<b>one"
	check_cards(terminal, "the variables of a human")
	TEST_ASSERT_EQUAL(vars.get_subject(), H, "The window lost what it is about")
	TEST_ASSERT(length(vars.get_options(H)) > 1, "What can be done to a human isn't there")
	for(var/list/group as anything in vars.options)
		for(var/name in group)
			TEST_ASSERT(group[name]["_src_"] && !group[name]["admin_token"], "\"[name]\" wasn't read right")
	terminal.query = "real_name"
	terminal.state()
	TEST_ASSERT(terminal.keys["use|real_name"], "A variable wasn't found")
	terminal.act("use", "contents")
	TEST_ASSERT(vars.subject_list, "A list didn't open")
	check_cards(terminal, "a list")
	terminal.act("back")
	TEST_ASSERT_EQUAL(vars.get_subject(), H, "Going back didn't work")
	vars.exposed = TRUE
	vars.options = null
	terminal.state()
	for(var/key in terminal.keys)
		TEST_ASSERT(!findtext(key, "use|") && !findtext(key, "option|") && !findtext(key, "mode|"), "Someone who is only shown something can do [key]")
	TEST_ASSERT(!vars.act("use", "name"), "Someone who is only shown something can change it")
	terminal.close_window(vars)
	var/datum/f13_window/staff/vars/lost = new
	var/obj/item/gone = new /obj/item/pen
	lost.look_at(gone)
	gone = null
	lost.subject_type = /obj/item/gun // as if its reference was given to something else
	terminal.open_window(lost)
	TEST_ASSERT(isnull(lost.get_subject()), "Something else is shown in place of what is gone")
	check_cards(terminal, "something that is gone")

	GLOB.admin_datums["f13test"] = admin
	var/datum/f13_window/staff/permissions/permissions = terminal.open_window(/datum/f13_window/staff/permissions)
	permissions.picked = "f13test"
	terminal.state()
	TEST_ASSERT(terminal.keys["link|[list2params(list("editrights" = "rank", "key" = "f13test"))]"], "An admin can't be given another rank")
	for(var/page in list("ADMINS", "LOG", "RANKS"))
		terminal.act("page", page)
		check_cards(terminal, "permissions, [page]")
	rank.rights = R_ADMIN
	terminal.state()
	TEST_ASSERT(!(permissions in terminal.windows) && !(create in terminal.windows), "An admin has what their rank isn't allowed to use")
	TEST_ASSERT(f13_has_channel(terminal.type_channels(), "schat") && f13_has_channel(terminal.type_channels(), "asay"), "An admin can't talk to the staff")
	rank.rights = R_SPAWN
	TEST_ASSERT(f13_has_channel(terminal.type_channels(), "schat") && !f13_has_channel(terminal.type_channels(), "asay"), "Event staff can't talk to the staff, or can talk to only the admins")
	rank.rights = R_ADMIN
	GLOB.admin_datums -= "f13test"

	terminal.page_channels = list(list("say", "SAY"))
	TEST_ASSERT(!terminal.type_in("asay"), "What was meant for the staff would be said out loud")
	TEST_ASSERT(terminal.type_in("say"), "Nothing can be said")

	terminal.owner = null
	qdel(terminal)
	admin.deactivate()
	GLOB.deadmins -= "f13test"
	qdel(admin)
	qdel(player.prefs)
	qdel(player)

/// Healing and hurting changes what was asked for by as much as was asked for, and nothing else
/// Staff can give someone another job. Without a client that is as far as it goes: in the body they have, and keeping their things.
/datum/unit_test/f13_hud/proc/check_roles(datum/f13_terminal/terminal, datum/f13_window/staff/player/page, mob/living/carbon/human/other)
	TEST_ASSERT_EQUAL(other.f13_body(), other, "Someone alive isn't in their body")
	var/datum/job/first
	var/datum/job/second
	for(var/datum/job/job as anything in SSjob.occupations)
		if(!job.outfit || !job.faction || SSjob.GetJob(job.title) != job)
			continue
		if(!first)
			first = job
		else if(job.faction != first.faction)
			second = job
			break
	TEST_ASSERT(first && second, "There aren't two jobs to change between")

	terminal.act("part", "ROLE")
	terminal.state()
	page.put_states(other)
	page.put_jobs(other)
	TEST_ASSERT(terminal.keys["state|ghost"] && terminal.keys["state|lobby"], "A player can't be made a ghost or sent to the lobby")
	for(var/datum/job/job as anything in list(first, second))
		TEST_ASSERT(findtext(page.describe_job(other, job), job.title), "What giving them [job.title] does isn't told")
	terminal.query = second.title
	page.put_jobs(other)
	TEST_ASSERT(terminal.keys["job|[second.title]"], "[second.title] isn't found among the jobs")
	terminal.query = ""

	page.act_role("role_option", list("new_body", FALSE))
	TEST_ASSERT(page.keeps_body(other) && page.get_arrival(other) == "here", "Someone who keeps their body doesn't stay where they are")
	page.act_role("role_option", list("new_body", TRUE))
	TEST_ASSERT_EQUAL(page.get_arrival(other), "start", "A new body doesn't arrive where the job starts")
	page.put_role_options(other)
	TEST_ASSERT(findtext(page.describe_job(other, first), "and their loadout"), "It isn't told that someone gets their loadout")
	page.act_role("role_option", list("with_loadout", FALSE))
	TEST_ASSERT(findtext(page.describe_job(other, first), "without their loadout"), "A loadout can't be left out")
	page.act_role("role_option", list("with_loadout", TRUE))
	page.act_role("role_option", list("new_body", FALSE))
	page.act_role("role_option", list("belongings", "keep"))
	TEST_ASSERT(!findtext(page.describe_job(other, first), "loadout"), "Someone who keeps what they carry is told about a loadout")

	var/turf/place = get_turf(other)
	var/static/list/stats = list("special_s", "special_p", "special_e", "special_c", "special_i", "special_a", "special_l")
	var/list/special = list()
	for(var/stat in stats)
		special[stat] = other.vars[stat]
	var/list/old_special = second.modify_special
	second.modify_special = list("special_s" = 2)
	var/in_first = first.current_positions
	var/in_second = second.current_positions
	other.f13_change_job(first, "keep", place)
	TEST_ASSERT_EQUAL(other.mind.assigned_role, first.title, "A job wasn't given")
	TEST_ASSERT_EQUAL(first.current_positions, in_first + 1, "A job that was given isn't counted")
	other.f13_change_job(second, "keep", place)
	TEST_ASSERT_EQUAL(other.mind.assigned_role, second.title, "A job wasn't changed")
	TEST_ASSERT_EQUAL(other.special_s, special["special_s"] + 2, "A job didn't change the SPECIAL of who was given it")
	TEST_ASSERT(first.current_positions == in_first && second.current_positions == in_second + 1, "The place of the job someone left isn't free")
	TEST_ASSERT_EQUAL(get_turf(other), place, "Someone who stays where they are was moved")
	other.f13_leave_job()
	second.modify_special = old_special
	for(var/stat in stats)
		TEST_ASSERT_EQUAL(other.vars[stat], special[stat], "[stat] didn't go back after leaving a job")
	other.mind.assigned_role = null
	other.job = null

/datum/unit_test/f13_hud/proc/check_treatment(datum/f13_terminal/terminal, datum/f13_window/staff/player/page, mob/living/carbon/human/H, mob/living/carbon/human/other)
	terminal.act("part", "HEALTH")
	terminal.state()
	TEST_ASSERT(terminal.keys["link|[list2params(list("revive" = REF(other)))]"], "A player can't be healed completely from their page")
	other.adjustBruteLoss(40, TRUE, TRUE)
	other.adjustFireLoss(30, TRUE, TRUE)
	other.setToxLoss(20, TRUE, TRUE)
	var/brute = other.getBruteLoss()
	var/burn = other.getFireLoss()
	terminal.act("amount", 10)
	terminal.act("treat", list("brute"))
	TEST_ASSERT(abs(brute - 10 - other.getBruteLoss()) < 1, "Healing 10 brute went from [brute] to [other.getBruteLoss()]")
	TEST_ASSERT_EQUAL(other.getFireLoss(), burn, "Healing brute healed burns too")
	terminal.act("amount_is", null, null, "35")
	TEST_ASSERT_EQUAL(page.amount, 35, "Another amount wasn't taken")
	terminal.act("treat", list("health"))
	TEST_ASSERT(other.getBruteLoss() < 1 && other.getFireLoss() < burn && other.getFireLoss() > 0, "Healing any damage didn't go on with the next kind")
	terminal.act("amount", 0)
	terminal.act("treat", list("health"))
	TEST_ASSERT(other.health >= other.maxHealth - 1, "Healing everything left someone at [other.health]")
	terminal.act("amount", 25)
	for(var/kind in list("food", "water", "blood"))
		var/level = other.f13_measure(kind)
		TEST_ASSERT(!isnull(level), "A human has no [kind]")
		other.f13_change(kind, 50 - level)
		terminal.act("treat", list(kind))
		TEST_ASSERT(abs(other.f13_measure(kind) - 75) < 1, "Giving 25% of [kind] to someone with 50% made it [other.f13_measure(kind)]%")
	other.radiation = 600
	terminal.act("treat", list("rads"))
	TEST_ASSERT_EQUAL(other.radiation, 350, "Radiation wasn't healed by what was asked")
	terminal.act("harm", TRUE)
	terminal.act("treat", list("limb", BODY_ZONE_L_ARM))
	var/obj/item/bodypart/arm = other.get_bodypart(BODY_ZONE_L_ARM)
	TEST_ASSERT(arm.brute_dam > 0, "A limb couldn't be hurt")
	terminal.act("treat", list("food"))
	TEST_ASSERT(abs(other.f13_measure("food") - 50) < 1, "Food couldn't be taken away")
	terminal.act("harm", FALSE)
	terminal.act("amount", 0)
	terminal.act("treat", list("limb", BODY_ZONE_L_ARM))
	TEST_ASSERT_EQUAL(arm.brute_dam, 0, "A limb couldn't be healed")
	arm.drop_limb()
	TEST_ASSERT(other.f13_troubles()["limbs"], "A missing limb isn't shown")
	terminal.act("treat", list("limb", BODY_ZONE_L_ARM))
	TEST_ASSERT(other.get_bodypart(BODY_ZONE_L_ARM), "A limb couldn't be grown back")
	qdel(arm)
	other.reagents.add_reagent(/datum/reagent/water, 10)
	terminal.act("fix", "chemicals")
	TEST_ASSERT(!length(other.reagents.reagent_list), "Chemicals weren't removed")
	TEST_ASSERT(length(page.treated), "What was changed wasn't kept for the other admins")
	page.report()
	page.turn_page(1)
	page.about(other)

/// Opens every card of a page, and checks that they all have something in them
/datum/unit_test/f13_hud/proc/check_cards(datum/f13_terminal/terminal, name)
	terminal.state()
	for(var/id in terminal.opened)
		terminal.folds[id] = TRUE
	var/list/cards = terminal.state()["cards"]
	TEST_ASSERT(length(cards), "The page of [name] has nothing in it")
	for(var/list/card as anything in cards)
		TEST_ASSERT(length(card["rows"]), "The [card["id"]] card of [name] is empty")

/// The pages of character setup that the terminal puts together itself
/datum/unit_test/f13_hud/proc/check_setup(datum/f13_terminal/terminal)
	var/datum/preferences/prefs = terminal.owner.prefs
	var/datum/f13_window/page/setup/setup = terminal.open_window(new /datum/f13_window/page/setup)
	TEST_ASSERT(terminal.is_big, "Character setup didn't get more room")
	setup.settings = f13_settings("<b>FPS:</b> <a href='?_src_=prefs;preference=clientfps;task=input'>60</a><br>\
		<b>Flash Color:</b> <span style='border: 1px solid #161616; background-color: #ff0000;'>&nbsp;</span> <a href='?_src_=prefs;preference=hud_toggle_color;task=input'>Change</a><br>\
		<b>Widescreen:</b> <a href='?_src_=prefs;preference=widescreenpref'>Enabled (19x15)</a><br>\
		<b>Combo HUD Lighting:</b> <a href = '?_src_=prefs;preference=combohud_lighting'>No Change</a><br>\
		<b>Auto stand:</b> <a href='?_src_=prefs;preference=autostand'>Enabled</a><br>")
	var/list/screen = setup.settings["SCREEN"]
	TEST_ASSERT_EQUAL(length(screen), 2, "Settings of the screen weren't all found")
	TEST_ASSERT_EQUAL(screen[1]["right"], "60", "A setting lost its value")
	TEST_ASSERT_EQUAL(screen[1]["arg"]["task"], "input", "A setting lost part of its link")
	TEST_ASSERT_EQUAL(screen[2]["swatch"], "#ff0000", "A setting lost its color")
	TEST_ASSERT_EQUAL(length(setup.settings["STAFF"]), 1, "A setting of staff wasn't found")
	TEST_ASSERT_EQUAL(length(setup.settings["PLAYING"]), 1, "A setting without a use was kept, or one with a use wasn't")
	for(var/page in list("special", "jobs", "heirloom", SETTINGS_TAB, APPEARANCE_TAB, GAME_PREFERENCES_TAB, LOADOUT_TAB, KEYBINDINGS_TAB))
		setup.page = istext(page) ? page : "main"
		prefs.current_tab = isnum(page) ? page : SETTINGS_TAB
		var/list/state = terminal.state()
		var/lines = 0
		for(var/list/card as anything in state["cards"])
			lines += length(card["rows"])
			for(var/list/line as anything in card["rows"])
				var/list/used = list()
				for(var/list/chip as anything in line["chips"])
					TEST_ASSERT(!chip["key"] || !used[chip["key"]], "Two buttons of \"[line["text"]]\" on [page] do the same")
					used[chip["key"]] = TRUE
		TEST_ASSERT(lines > 4, "The [page] page of character setup is empty")
	setup.page = "special"
	var/stat = special_stats()[1]
	var/before = prefs.vars["special_[stat]"]
	terminal.act("stat", list(stat, -1))
	TEST_ASSERT_EQUAL(prefs.vars["special_[stat]"], before - 1, "SPECIAL couldn't be lowered")
	terminal.act("stat", list(stat, -99))
	TEST_ASSERT_EQUAL(prefs.vars["special_[stat]"], SPECIAL_MIN_ATTR_VALUE, "SPECIAL went below what it can be")
	check_looks(terminal, setup)
	qdel(setup)
	TEST_ASSERT(!terminal.is_big, "The terminal stayed large without a window that needs it")

/// Everything there is a picture for is found, and what is picked ends up in the preferences
/datum/unit_test/f13_hud/proc/check_looks(datum/f13_terminal/terminal, datum/f13_window/page/setup/setup)
	var/datum/preferences/prefs = terminal.owner.prefs
	var/list/gallery = f13_gallery()
	TEST_ASSERT(gallery, "There are no pictures to choose looks from")
	for(var/name in gallery["sheets"])
		var/datum/asset_cache_item/sheet = SSassets.cache[name]
		fcopy(sheet.resource, "data/f13_test.png")
		TEST_ASSERT(!islist(rustg_dmi_read_metadata("data/f13_test.png")), "[name] is an icon, which BYOND cuts down to its first frame for a page")
		fdel("data/f13_test.png")
	TEST_ASSERT(length(gallery[MALE]) >= 8 && length(gallery[FEMALE]) >= 8, "The body in the pictures is missing parts")
	for(var/what in list("hair", "beard", "underwear", "undershirt", "socks"))
		var/list/all = f13_styles(what)
		TEST_ASSERT_EQUAL(length(gallery[what]), length(all), "Not every kind of [what] can be picked")
		for(var/list/thing as anything in gallery[what])
			var/datum/sprite_accessory/kind = all[thing[1]]
			if(istype(kind) && kind.icon && kind.icon_state && (kind.icon_state in icon_states(kind.icon)))
				TEST_ASSERT(length(thing) > 1, "The picture of the [what] \"[thing[1]]\" wasn't found")

	setup.page = "main"
	prefs.current_tab = APPEARANCE_TAB
	terminal.stocked = TRUE
	prefs.split_eye_colors = FALSE // a new character's are random
	prefs.right_eye_color = prefs.left_eye_color
	for(var/what in list("hair", "hair color", "gradient", "limbs", "bag", "eyes"))
		terminal.act("show", what)
		var/folded = 0
		for(var/list/card as anything in terminal.state()["cards"])
			for(var/list/line as anything in card["rows"])
				folded += !!line["sub"]
		TEST_ASSERT(folded, "Nothing unfolded for [what]")
	terminal.act("show", "eyes")
	TEST_ASSERT(!setup.shown, "A second click didn't fold it up")

	var/list/styles = f13_styles("hair")
	terminal.act("pick", "hair", null, styles[3])
	TEST_ASSERT_EQUAL(prefs.hair_style, styles[3], "Hair couldn't be picked")
	terminal.act("pick", "hair", null, "a hat")
	TEST_ASSERT_EQUAL(prefs.hair_style, styles[3], "Something that isn't hair was picked")
	terminal.act("step", list("hair", 1))
	TEST_ASSERT_EQUAL(prefs.hair_style, styles[4], "The next hair wasn't picked")
	prefs.hair_style = styles[1]
	terminal.act("step", list("hair", -1))
	TEST_ASSERT_EQUAL(prefs.hair_style, styles[length(styles)], "Going back from the first hair didn't end at the last")
	terminal.act("paint", "hair", null, "#12ab3f")
	TEST_ASSERT_EQUAL(setup.paint_of("hair"), "#12ab3f", "Hair couldn't be given a colour")
	terminal.act("limb", list(BODY_ZONE_L_ARM, LOADOUT_LIMB_PROSTHETIC))
	TEST_ASSERT(prefs.modified_limbs[BODY_ZONE_L_ARM], "A limb wasn't replaced")
	terminal.act("limb", list(BODY_ZONE_L_ARM, LOADOUT_LIMB_NORMAL))
	TEST_ASSERT(!prefs.modified_limbs[BODY_ZONE_L_ARM], "A limb wasn't put back")

	var/smallest = CONFIG_GET(number/body_size_min)
	CONFIG_SET(number/body_size_min, 0.8)
	prefs.features["body_size"] = RESIZE_DEFAULT_SIZE
	terminal.act("step", list("size", -1))
	TEST_ASSERT_EQUAL(body_size_rows(prefs.features["body_size"]), -1, "One step didn't make them one row of pixels smaller")
	TEST_ASSERT_EQUAL(length(setup.looks.filters), 1, "The character that is shown didn't get smaller")
	for(var/i in 1 to 10)
		terminal.act("step", list("size", -1))
	TEST_ASSERT_EQUAL(prefs.features["body_size"], 0.8, "They could get smaller than is allowed")
	for(var/i in 1 to 6)
		terminal.act("step", list("size", 1))
	TEST_ASSERT_EQUAL(prefs.features["body_size"], RESIZE_DEFAULT_SIZE, "They didn't get back to the usual size")
	TEST_ASSERT(!length(setup.looks.filters), "The character that is shown didn't get back to the usual size")

	var/mob/living/carbon/human/tall = allocate(/mob/living/carbon/human)
	tall.add_filter("glow", 2, list("type" = "outline", "size" = 1))
	tall.dna.features["body_size"] = 1.2
	tall.dna.update_body_size(RESIZE_DEFAULT_SIZE)
	TEST_ASSERT(tall.get_filter("body_size") && tall.get_filter("body_size_room"), "Someone tall wasn't drawn taller")
	TEST_ASSERT_EQUAL(tall.filter_data.Find("glow"), length(tall.filters), "A glow was put around someone before they got taller")
	TEST_ASSERT_EQUAL(tall.transform.e, 1, "Someone tall was stretched")
	tall.dna.features["body_size"] = 0.7
	tall.dna.update_body_size(1.2)
	TEST_ASSERT(tall.get_filter("body_size") && !tall.get_filter("body_size_room"), "Someone small wasn't drawn smaller")
	TEST_ASSERT(tall.has_movespeed_modifier(/datum/movespeed_modifier/small_stride), "Someone small wasn't slower")
	tall.dna.features["body_size"] = RESIZE_DEFAULT_SIZE
	tall.dna.update_body_size(0.7)
	TEST_ASSERT(!tall.get_filter("body_size") && !tall.has_movespeed_modifier(/datum/movespeed_modifier/small_stride), "Someone of the usual size was still drawn or slowed as if they were small")
	CONFIG_SET(number/body_size_min, smallest)

/// The character next to character setup puts on what is tried on, and turns
/datum/unit_test/f13_hud/proc/check_mannequin(datum/f13_terminal/terminal)
	var/datum/job/job
	var/datum/outfit/kit
	for(var/datum/job/other as anything in SSjob.occupations)
		for(var/datum/outfit/option as anything in other.loadout_options)
			if(initial(option.suit) && !job)
				job = other
				kit = option
	TEST_ASSERT(job, "No job has a starting kit with a suit")
	var/datum/f13_window/page/setup/setup = terminal.open_window(new /datum/f13_window/page/setup)
	setup.page = "jobs"
	setup.shows_character = TRUE
	terminal.state()
	TEST_ASSERT(!terminal.keys["kit|[kit]"], "A kit was there without its job")
	terminal.act("try", job.title)
	terminal.state()
	TEST_ASSERT(setup.looks && length(terminal.stage) == 4, "Trying on a job didn't show the character")
	TEST_ASSERT(terminal.keys["kit|[kit]"], "The kits of a job that is tried on aren't there")
	var/before = setup.looks
	terminal.act("kit", kit)
	TEST_ASSERT(setup.kit == kit && setup.looks != before, "Trying on a kit didn't dress the character again")
	terminal.act("wear", "job")
	terminal.state()
	TEST_ASSERT(!setup.kit && !terminal.keys["kit|[kit]"], "The kit stayed on without the job")
	var/obj/screen/figure = terminal.stage[2]
	terminal.spin(90)
	TEST_ASSERT_EQUAL(figure.dir, EAST, "The character didn't turn")
	terminal.spin(-90)
	TEST_ASSERT_EQUAL(figure.dir, SOUTH, "The character didn't turn back")
	qdel(setup)
	terminal.pose()
	TEST_ASSERT(!terminal.stage, "The character stayed without the window")
	for(var/atom/movable/left as anything in terminal.owner.screen)
		TEST_ASSERT(!istype(left, /obj/screen/f13_stage) && !istype(left, /obj/screen/f13_figure) && !istype(left, /obj/screen/f13_turn), "[left.type] stayed on the screen without the window")

	var/mob/living/carbon/human/dummy/mannequin = allocate(/mob/living/carbon/human/dummy)
	mannequin.equip_to_slot_or_del(new /obj/item/clothing/suit/apron(mannequin), SLOT_WEAR_SUIT)
	mannequin.change_into(kit)
	TEST_ASSERT(istype(mannequin.wear_suit, initial(kit.suit)), "A kit didn't take the place of what was worn")

/// The kit of a job can be taken once
/datum/unit_test/f13_hud/proc/check_loadout(datum/f13_terminal/terminal)
	var/mob/living/carbon/human/H = terminal.owner.mob
	var/datum/mind/old_mind = H.mind
	H.mind = new("f13test")
	for(var/datum/job/job as anything in SSjob.occupations)
		if(length(job.loadout_options))
			H.mind.assigned_role = job.title
			break
	H.enable_loadout_select()
	var/datum/component/loadout_selector/selector = H.GetComponent(/datum/component/loadout_selector)
	TEST_ASSERT(selector, "A job with kits didn't let them pick one")
	var/datum/f13_window/loadout/page = terminal.open_window(new /datum/f13_window/loadout)
	page.act("pick", selector.data_names[1])
	terminal.state()
	for(var/i in 1 to 3)
		page.act("take")
		selector.finish()
	var/bags = 0
	for(var/obj/item/storage/backpack/duffelbag/equipment/bag in H.contents + H.loc.contents)
		bags++
		qdel(bag)
	TEST_ASSERT_EQUAL(bags, 1, "Taking a kit more than once didn't give one of them")
	TEST_ASSERT(!H.GetComponent(/datum/component/loadout_selector), "Someone who took their kit can still pick one")
	TEST_ASSERT(!locate(/obj/item/loadout_token) in H, "The token to pick a kit stayed after one was taken")
	TEST_ASSERT(!page.usable(), "The kits stay open after one was taken")
	qdel(page)
	QDEL_NULL(H.mind)
	H.mind = old_mind

/datum/unit_test/f13_hud/proc/ask(datum/f13_terminal/terminal, kind, list/choices)
	var/datum/f13_window/ask/question = new
	question.kind = kind
	question.message = "Which one?"
	question.choices = choices
	question.asked = WEAKREF(terminal.owner.mob)
	return terminal.open_window(question)

/// The console of the lobby points at what is in the way of joining, and its windows let them deal with it.
/datum/unit_test/f13_hud/proc/check_lobby()
	var/mob/dead/new_player/newcomer = allocate(/mob/dead/new_player)
	var/mob/dead/new_player/other = allocate(/mob/dead/new_player)
	var/datum/f13_stand_in/player = new
	player.mob = newcomer
	player.eye = newcomer
	player.prefs = new(null)
	player.prefs.real_name = "Jerry Hale"
	player.prefs.features["flavor_text"] = "Too short"
	player.prefs.rules_accepted = FALSE
	var/datum/f13_terminal/terminal = new(null)
	terminal.owner = player

	var/state = SSticker.current_state
	var/list/queue = SSticker.queued_players
	var/time_left = SSticker.timeLeft
	SSticker.current_state = GAME_STATE_PLAYING
	SSticker.queued_players = list()
	var/list/shown = terminal.lobby_state()
	TEST_ASSERT_EQUAL(shown["name"], "JERRY HALE", "The console doesn't say who they are")
	TEST_ASSERT_EQUAL(shown["keys"]["rules"], 2, "The rules aren't what comes first")
	TEST_ASSERT_EQUAL(shown["join"][2], "RULES FIRST", "The key to join doesn't say the rules come first")

	var/datum/f13_window/rules/rules = terminal.open_window(/datum/f13_window/rules)
	TEST_ASSERT(length(terminal.state()["cards"]), "The rules are empty")
	for(var/i in 1 to length(server_rules()))
		TEST_ASSERT(!terminal.keys["accept|"], "The rules can be accepted without ticking number [i]")
		TEST_ASSERT(terminal.keys["tick|[i]"], "Rule [i] can't be ticked")
		terminal.act("tick", i)
		terminal.state()
	TEST_ASSERT(terminal.keys["accept|"], "The rules can't be accepted: [jointext(terminal.keys, ", ")]")
	terminal.close_window(rules)

	player.prefs.rules_accepted = TRUE
	shown = terminal.lobby_state()
	TEST_ASSERT_EQUAL(shown["keys"]["character"], 2, "A short flavor text isn't pointed out")
	TEST_ASSERT(findtext(shown["note"], "9 of [MIN_FLAVOR_LEN]"), "It doesn't say how short the flavor text is: [shown["note"]]")
	player.prefs.features["flavor_text"] = "A drifter who has seen better days. " + "Has a scar on the left cheek and a limp that gets worse in the rain."
	shown = terminal.lobby_state()
	TEST_ASSERT_EQUAL(shown["join"][1], "JOIN", "The key to join isn't for joining")
	TEST_ASSERT(shown["join"][3] && shown["join"][2] == "" && shown["tone"] == "", "Something is in the way of joining: [shown["note"]]")

	SSticker.queued_players = list(other, newcomer)
	shown = terminal.lobby_state()
	TEST_ASSERT(shown["join"][1] == "IN LINE" && shown["join"][2] == "NUMBER 2" && !shown["join"][3], "Their place in line isn't shown: [jointext(shown["join"], ", ")]")
	SSticker.queued_players = list(newcomer)
	TEST_ASSERT(terminal.lobby_state()["join"][3], "They can't join when it is their turn")
	SSticker.queued_players = list()

	SSticker.current_state = GAME_STATE_PREGAME
	SSticker.timeLeft = 65 SECONDS
	shown = terminal.lobby_state()
	TEST_ASSERT(shown["join"][1] == "STARTS IN" && shown["join"][2] == "1:05" && !shown["join"][3], "The countdown is wrong: [jointext(shown["join"], ", ")]")
	SSticker.timeLeft = -1
	TEST_ASSERT_EQUAL(terminal.lobby_state()["join"][1], "STANDBY", "A delayed start counts down")
	SSticker.timeLeft = time_left
	SSticker.current_state = GAME_STATE_PLAYING

	var/datum/f13_window/join/jobs = new
	jobs.jobs = list(list("Wasteland", list("Wastelander" = null, "Vigilante" = list(list("Wasteland hours", 60, 240)))))
	jobs.jobs_until = INFINITY
	terminal.open_window(jobs)
	terminal.state()
	TEST_ASSERT(terminal.keys["job|Wastelander"], "An open job can't be joined as")
	TEST_ASSERT(!terminal.keys["job|Vigilante"], "A locked job can be joined as")
	terminal.act("about", "Vigilante")
	var/progress
	for(var/list/card as anything in terminal.state()["cards"])
		for(var/list/line as anything in card["rows"])
			progress = progress || line["bar"]
	TEST_ASSERT_EQUAL(progress, 25, "A locked job doesn't show how far along they are")
	terminal.query = "vigilante"
	terminal.state()
	TEST_ASSERT(!terminal.keys["about|Wastelander"] && terminal.keys["about|Vigilante"], "Looking for a job doesn't find just that")

	terminal.polls = list(list("id" = 7, "question" = "Which?", "type" = POLLTYPE_MULTI, "max" = 2, "ends" = "1 Jan", "answered" = 0))
	TEST_ASSERT_EQUAL(terminal.lobby_state()["keys"]["polls"], 2, "A new poll isn't pointed out")
	var/datum/f13_window/polls/polls = terminal.open_window(/datum/f13_window/polls, "7")
	polls.options = list(list(1, "One"), list(2, "Two"), list(3, "Three"))
	for(var/id in list("1", "2", "3", "1"))
		terminal.act("pick", id)
	TEST_ASSERT_EQUAL(jointext(polls.picked, ","), "2", "Picking more than the poll allows worked")
	terminal.state()
	TEST_ASSERT(terminal.keys["send|"], "An answer can't be sent")

	player.mob = allocate(/mob/living/carbon/human)
	terminal.state()
	TEST_ASSERT(!length(terminal.windows), "What belongs to the lobby stayed open after it")
	SSticker.current_state = state
	SSticker.queued_players = queue
	terminal.owner = null
	qdel(terminal)
	qdel(player.prefs)
	qdel(player)

/// The title picture covers the whole map in any window, without being stretched, and keeps what is at its top
/datum/unit_test/f13_hud/proc/check_title()
	for(var/list/art in list(list(480, 480), list(672, 480), list(1920, 1080), list(300, 700)))
		for(var/aspect in list(0.6, 1, 1.27, 1.53, 2.4))
			var/where = "[art[1]]x[art[2]] art on a map [aspect] times as wide as it is high"
			var/list/cut = f13_trim(15, 15, aspect)
			var/list/fit = f13_fill(art[1], art[2], list(cut[1], cut[2], 480 - cut[1] * 2, 480 - cut[2] * 2))
			var/left = art[1] / 2 * (1 - fit[1]) + fit[2]
			var/bottom = art[2] / 2 * (1 - fit[1]) + fit[3]
			var/over_left = cut[1] - left
			var/over_right = left + art[1] * fit[1] - (480 - cut[1])
			var/over_bottom = cut[2] - bottom
			var/over_top = bottom + art[2] * fit[1] - (480 - cut[2])
			TEST_ASSERT(min(over_left, over_right, over_bottom, over_top) > 0, "There is a gap around [where]: [over_left], [over_right], [over_bottom], [over_top]")
			TEST_ASSERT(min(over_left + over_right, over_bottom + over_top) < 2.1, "More than needed is cut off [where]")
			TEST_ASSERT(abs(over_left - over_right) < 0.1, "The middle isn't in the middle of [where]")
			TEST_ASSERT(over_top < over_bottom, "More is cut off the top than the bottom of [where]")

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
