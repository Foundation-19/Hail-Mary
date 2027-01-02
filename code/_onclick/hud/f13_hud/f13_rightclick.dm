#ifdef F13_HUD_V13

/*
 * What a right click on something opens: its picture, what you can do with it, what else lies there, and a tray of tools for staff.
 * The page is html/f13_menu.html, a browser control over the map. Until that has loaded, or in combat mode, BYOND does what it always did.
 */

/// How many of the things on the same tile are listed
#define F13_MENU_HERE 7

/datum/f13_menu
	var/datum/f13_terminal/terminal
	var/datum/weakref/target
	/// key -> list(action, argument) for what can be pressed. The keys are new every time, so a late press can't do something else.
	var/list/keys = list()
	var/serial = 0
	var/is_open = FALSE
	/// Where it was asked for and the size of the window there, in pixels
	var/list/place

/datum/f13_menu/New(datum/f13_terminal/terminal)
	src.terminal = terminal

/datum/f13_menu/Destroy()
	terminal = null
	target = null
	return ..()

/datum/f13_menu/proc/open(atom/thing, list/place)
	src.place = place
	is_open = TRUE
	target = WEAKREF(thing)
	terminal.owner << output(url_encode(json_encode(state(thing))), "mapwindow.f13_menu:f13menu")

/// * told - whether the page already went away by itself
/datum/f13_menu/proc/close(told = FALSE)
	if(!is_open)
		return
	is_open = FALSE
	target = null
	keys = list()
	if(!told)
		winset(terminal.owner, "mapwindow.f13_menu", "is-visible=false")

/// Goes away along with what it is about
/datum/f13_menu/proc/check()
	var/atom/thing = target?.resolve()
	if(is_open && (!thing || !can_see_it(thing)))
		close()

/// Whether the player still sees it, or has it on them
/datum/f13_menu/proc/can_see_it(atom/thing)
	var/mob/M = terminal.owner.mob
	if(!M || get(thing, /mob) == M)
		return TRUE
	var/turf/T = get_turf(thing)
	return T && (terminal.owner.eye != M || (T in view(terminal.owner.view, M)))

/datum/f13_menu/proc/bind(action, argument)
	var/key = "[serial].[length(keys) + 1]"
	keys[key] = list(action, argument)
	return key

/datum/f13_menu/proc/button(text, icon, action, argument, ask = FALSE)
	return list("text" = text, "icon" = icon, "key" = bind(action, argument), "ask" = ask)

/// A button for a verb, or null if the player doesn't have it
/datum/f13_menu/proc/verb_button(text, icon, path, ask = FALSE)
	var/client/C = terminal.owner
	if((path in C.verbs) || (path in C.mob.verbs))
		return button(text, icon, "verb", path, ask)

/datum/f13_menu/proc/state(atom/thing)
	serial++
	keys = list()
	var/list/known = about(thing)
	known["buttons"] = without_nulls(buttons(thing))
	known["rows"] = own_verbs(thing)
	known["here"] = same_tile(thing)
	known["staff"] = without_nulls(staff_tools(thing))
	if(length(known["staff"]))
		known["who"] = staff_line(thing)
	known["place"] = place
	return known

/datum/f13_menu/proc/without_nulls(list/given)
	. = list()
	for(var/entry in given)
		if(entry)
			. += list(entry)

/// Its picture and what it is, as the player knows it
/datum/f13_menu/proc/about(atom/thing)
	var/mob/M = terminal.owner.mob
	var/kind = "thing"
	var/art = "box"
	if(isturf(thing))
		kind = "ground"
		if(thing.density)
			kind = "wall"
		art = "tile"
	else if(thing == M)
		kind = "you"
		art = "player"
	else if(ishuman(thing))
		kind = "person"
		art = "player"
	else if(ismob(thing))
		kind = "creature"
		art = "man"
	else if(ismachinery(thing))
		kind = "machine"
	else if(isitem(thing))
		kind = "item"
	var/where
	if(thing != M)
		if(get(thing, /mob) == M)
			where = "on you"
		else
			var/distance = get_dist(M, get_turf(thing))
			where = (distance <= 0) ? "under you" : ((distance == 1) ? "within reach" : "[distance] steps away")
			if(!distance && !isturf(thing))
				where = "right here"
	var/name = name_of(thing)
	return list("name" = name, "sub" = where ? "[kind] - [where]" : kind, "art" = art) + picture_of(thing)

/// Where the page gets its picture: the plain icon, which always loads, and how it looks with everything on it if that is different.
/// The client draws the latter when it is asked to, and sometimes gives back an empty one. It is south as an icon without the dir asked for gives nothing.
/// Ghosts make do with the plain one: what the client draws for them is neither empty nor a ghost.
/datum/f13_menu/proc/picture_of(atom/thing)
	. = list()
	if(thing.icon)
		.["icon"] = "\ref[thing.icon]?state=[url_encode(thing.icon_state)]&dir=2"
	if(isobserver(thing))
		return
	if(!thing.icon || thing.color || length(thing.overlays) || length(thing.underlays))
		.["full"] = "\ref[thing.appearance]"

/datum/f13_menu/proc/name_of(atom/thing)
	var/mob/living/L = thing
	return capitalize(f13_plain(istype(L) && ishuman(L) ? L.get_display_name(terminal.owner.mob) : thing.name) || "something")

/// The large buttons: what anyone could do with it right now
/datum/f13_menu/proc/buttons(atom/thing)
	. = list()
	var/mob/M = terminal.owner.mob
	. += list(verb_button("EXAMINE", "look", /mob/verb/examinate))
	if(thing != M)
		. += list(verb_button("POINT", "point", /mob/verb/pointed))
	if(isobserver(M))
		if(ismovable(thing) && thing != M)
			. += list(button("FOLLOW", "ghost", "follow"))
		return
	var/mob/living/L = M
	if(!istype(L) || L.incapacitated())
		return
	if(thing == L)
		. += list(verb_button("REST", "sleep", /mob/living/proc/lay_down))
		if(L.pulling)
			. += list(verb_button("LET GO", "drop", /mob/living/verb/stop_pulling1))
		return
	if(isitem(thing) && get(thing, /mob) == L)
		if(thing in L.held_items)
			. += list(button("DROP", "drop", "drop"))
			if(thing == L.get_active_held_item())
				. += list(button("USE", "use", "use"))
		return
	var/near = L.Adjacent(thing)
	var/atom/movable/AM = thing
	if(near && ismovable(AM) && isturf(AM.loc))
		if(isitem(AM) && !AM.anchored && !L.get_active_held_item() && L.can_hold_items())
			. += list(button("TAKE", "take", "take"))
		if(L.pulling == AM)
			. += list(verb_button("LET GO", "drop", /mob/living/verb/stop_pulling1))
		else if(!AM.anchored)
			. += list(verb_button("PULL", "pull", /mob/living/verb/pulled))
	var/obj/structure/climbed = thing
	if(near && istype(climbed) && climbed.climbable && iscarbon(L) && CHECK_MOBILITY(L, MOBILITY_MOVE))
		. += list(button("CLIMB", "climb", "climb"))
	var/mob/living/other = thing
	if(!istype(other))
		return
	if(near && iscarbon(other))
		. += list(button("SEARCH", "search", "search"))
	if(near && L.get_active_held_item() && other.can_hold_items())
		. += list(button("GIVE", "give", "give"))
	if(ishuman(other) && !other.is_currently_unrecognizable())
		. += list(button(L.knows_face(other) ? "RENAME" : "REMEMBER", "pin", "remember"))
	if(ishuman(other) && length(L.faction - "neutral") && get_dist(L, other) <= 7)
		. += list(button("CREDENTIALS", "star", "credentials"))
	if(L.can_ask_into_party(other))
		. += list(button("INVITE", "party", "invite"))

/// Verbs of things that work for anyone standing next to them, by the type that has them
/proc/f13_touch_verbs()
	var/static/list/verbs = list(
		/atom/movable = list("simple_rotate_flip", "simple_rotate_clockwise", "simple_rotate_counterclockwise", "simple_rotate_eightdir"),
		/obj/structure/chalkboard = list("honk", "wrtite", "cleanup"),
		/obj/structure/newchalkboard = list("honk", "wrtite", "cleanup"),
		/obj/structure/fireaxecabinet = list("toggle_open"),
		/obj/structure/windoor_assembly = list("flip"),
		/obj/structure/closet = list("verb_toggleopen"),
		/obj/structure/closetundense = list("verb_toggleopen"),
		/obj/machinery/iv_drip = list("eject_beaker", "toggle_mode"),
		/obj/machinery/pdapainter = list("ejectpda"),
		/obj/machinery/atmospherics/components/binary/circulator = list("circulator_flip"),
		/obj/machinery/gibber = list("eject"),
		/obj/machinery/processor = list("eject"),
		/obj/item/pipe = list("flip"),
		/obj/item/construction/rcd = list("toggle_window_type_verb"),
		/obj/item/toy/cards/singlecard = list("Flip"),
		/obj/item/flashlight/lamp = list("toggle_light"),
		/obj/item/modular_computer/laptop = list("open_computer"),
		/obj/vehicle/sealed/modular = list("toggle_doors_from_outside", "inspect_systems", "toggle_bonnet_verb"),
		/obj/vehicle/ridden/fuel = list("ToggleFuelTank"),
	)
	return verbs

/// What the thing itself offers, for what the player carries or stands next to
/datum/f13_menu/proc/own_verbs(atom/thing)
	. = list()
	var/mob/living/M = terminal.owner.mob
	if(!istype(M) || M.incapacitated() || !isobj(thing))
		return
	var/carried = get(thing, /mob) == M
	if(!carried && !M.Adjacent(thing))
		return
	var/static/list/of_any_item = list(/obj/item/verb/verb_pickup, /obj/item/verb/move_to_top)
	var/list/touched = list()
	if(!carried)
		var/list/offered = f13_touch_verbs()
		for(var/kind in offered)
			if(istype(thing, kind))
				touched |= offered[kind]
	var/list/named = list()
	for(var/procpath/P as anything in (thing.verbs - of_any_item))
		if(P.hidden || named[P.name])
			continue
		if(carried ? (P.category != "Object" && P.category != "Hardsuit") : !(f13_last_part(P) in touched))
			continue
		named[P.name] = TRUE
		. += list(list("text" = capitalize(P.name), "key" = bind("own", P)))

/// "/obj/structure/closet/verb/verb_toggleopen" -> "verb_toggleopen"
/proc/f13_last_part(path)
	var/list/parts = splittext("[path]", "/")
	return parts[length(parts)]

/// The other things on its tile, and the ground itself
/datum/f13_menu/proc/same_tile(atom/thing)
	. = list()
	var/turf/T = isturf(thing) ? thing : thing.loc
	if(!isturf(T) || (terminal.owner.eye == terminal.owner.mob && !(T in view(terminal.owner.view, terminal.owner.mob))))
		return
	var/list/things = terminal.tile_contents(T) - thing
	var/list/shown = list()
	for(var/mob/living/L in things) // people are easiest to lose in a pile
		shown += L
	shown |= things
	if(T != thing)
		shown += T
	for(var/atom/other as anything in shown)
		if(length(.) == F13_MENU_HERE && length(shown) > F13_MENU_HERE + 1)
			. += list(list("name" = "[length(shown) - F13_MENU_HERE] more", "art" = "tile", "key" = bind("tile", WEAKREF(T))))
			return
		. += list(list("name" = name_of(other), "art" = isturf(other) ? "tile" : (ismob(other) ? "player" : "box"), "key" = bind("other", WEAKREF(other))) + picture_of(other))

/// Who it is really, for staff
/datum/f13_menu/proc/staff_line(atom/thing)
	var/mob/M = thing
	if(!istype(M))
		return "[thing.type]"
	return M.key ? "[M.real_name] - [M.key][M.client ? "" : ", gone"]" : "[M.real_name] - no player"

/datum/f13_menu/proc/staff_tools(atom/thing)
	. = list()
	if(!terminal.owner.holder)
		return
	var/mob/M = thing
	if(ismob(M))
		. += list(verb_button("Player panel", "player", /datum/admins/proc/show_player_panel))
		if(M.client)
			. += list(verb_button("Private message", "mail", /client/proc/cmd_admin_pm_context))
			. += list(verb_button("Voice in their head", "talk", /client/proc/cmd_admin_subtle_message))
			. += list(verb_button("Narrate to them", "tile", /client/proc/cmd_admin_direct_narrate))
			if(ishuman(M))
				. += list(verb_button("Message on their headset", "radio", /client/proc/cmd_admin_headset_message))
		if(M != terminal.owner.mob)
			. += list(verb_button("Bring here", "get", /client/proc/Getmob))
			. += list(verb_button("Jump to", "jump", /client/proc/jumptomob))
		if(isliving(M))
			. += list(verb_button("Sleep or wake", "sleep", /datum/admins/proc/toggle_sleep))
			. += list(verb_button("Heal completely", "heal", /client/proc/cmd_admin_rejuvenate, TRUE))
			. += list(verb_button("What they carry", "box", /client/proc/cmd_admin_check_contents))
			. += list(verb_button("Man up", "man", /client/proc/cmd_admin_man_up))
		if(ishuman(M))
			. += list(verb_button("Smite", "bolt", /client/proc/smite))
	else
		. += list(verb_button("Narrate around it", "talk", /client/proc/cmd_admin_local_narrate))
		if(isobj(thing))
			. += list(verb_button("Speak as it", "mail", /client/proc/object_say))
		if(isturf(thing))
			. += list(verb_button("Jump to", "jump", /client/proc/jumptoturf))
	. += list(verb_button("Variables", "vars", /client/proc/debug_variables))
	. += list(verb_button("Mark", "pin", /client/proc/mark_datum_mapview))
	. += list(verb_button("Call a proc", "code", /client/proc/callproc_datum))
	if(thing != terminal.owner.mob)
		. += list(verb_button("Delete", "bin", /client/proc/cmd_admin_delete, TRUE))

/// Does what was pressed. Everything checks for itself whether it is still possible.
/// * sure - whether they were asked and pressed it again
/datum/f13_menu/proc/use(key, sure = FALSE)
	var/list/entry = keys[key]
	var/atom/thing = target?.resolve()
	if(!entry || !is_open)
		return
	var/action = entry[1]
	var/argument = entry[2]
	if(action == "other")
		var/datum/weakref/ref = argument
		var/atom/other = ref.resolve()
		if(other && can_see_it(other))
			open(other, place)
		else
			close()
		return
	close(TRUE)
	if(!thing || !can_see_it(thing))
		return
	var/mob/M = terminal.owner.mob
	switch(action)
		if("verb")
			terminal.agreed_until = sure ? world.time + 3 SECONDS : 0
			var/static/list/alone = list(/mob/living/verb/stop_pulling1, /mob/living/proc/lay_down) // these don't take the thing
			INVOKE_ASYNC(terminal, TYPE_PROC_REF(/datum/f13_terminal, call_verb), argument, (argument in alone) ? list() : list(thing))
			return
		if("tile")
			M.listed_turf = get_turf(thing)
			terminal.show("TILE")
			return
		if("follow")
			var/mob/dead/observer/ghost = M
			if(istype(ghost))
				ghost.ManualFollow(thing)
			return
	var/mob/living/L = M
	if(!istype(L) || L.incapacitated())
		return
	var/carried = get(thing, /mob) == L
	if(action == "own")
		if((argument in thing.verbs) && (carried || L.Adjacent(thing)))
			INVOKE_ASYNC(thing, argument)
		return
	var/mob/living/other = thing
	switch(action) // from a distance
		if("remember")
			if(istype(other))
				INVOKE_ASYNC(L, "Topic", "", list("remember_face" = REF(other)))
			return
		if("credentials")
			if(istype(other))
				L.check_credentials(other)
			return
		if("invite")
			if(istype(other))
				L.ask_into_party(other)
			return
	if(!carried && !L.Adjacent(thing))
		return
	switch(action)
		if("take")
			if(isitem(thing) && !L.get_active_held_item())
				L.UnarmedAttack(thing)
		if("drop")
			if(thing in L.held_items)
				L.dropItemToGround(thing)
		if("use")
			if(thing == L.get_active_held_item())
				INVOKE_ASYNC(L, "mode")
		if("give")
			INVOKE_ASYNC(L, TYPE_PROC_REF(/mob/living, do_give), thing)
		if("search")
			other.show_inv(L)
		if("climb")
			var/obj/structure/climbed = thing
			if(climbed.climbable && iscarbon(L) && CHECK_MOBILITY(L, MOBILITY_MOVE))
				INVOKE_ASYNC(climbed, TYPE_PROC_REF(/obj/structure, climb_structure), L)

// ---------------------------------------------------------------- clicks

/// Whether the right mouse button opens this menu for the player now. It doesn't in combat mode, or while something else takes the clicks.
/client/proc/f13_has_menu()
	return f13_terminal?.menu_ready && show_popup_menus && !click_intercept && !mob?.click_intercept

/// Whether these are the params of a right click that is for the menu, and so for nothing else
/client/proc/f13_is_menu_click(params)
	return f13_has_menu() && findtext(params, "right=1") && params2list(params)["right"]

/// Opens the menu for what was clicked
/client/proc/f13_open_menu(atom/object, params)
	if(!mob || isnewplayer(mob))
		return
	var/screen_loc = params2list(params)["screen-loc"]
	if(istype(object, /obj/screen))
		if(!istype(object, /obj/screen/click_catcher))
			return
		object = params2turf(screen_loc, get_turf(eye), src)
	if(!isatom(object) || isarea(object))
		return
	closeToolTip(mob)
	var/datum/f13_menu/menu = f13_terminal.menu
	if(menu.can_see_it(object))
		menu.open(object, f13_terminal.menu_place(screen_loc))
	else
		menu.close()

#undef F13_MENU_HERE

#endif
