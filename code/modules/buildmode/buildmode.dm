#define BM_SWITCHSTATE_NONE	0
#define BM_SWITCHSTATE_MODE	1
#define BM_SWITCHSTATE_DIR	2

/// How many things that were done can be undone
#define BM_MAX_STEPS 20

/datum/buildmode
	/// Where what is built faces. 0 leaves everything the way it is made.
	var/build_dir = 0
	var/datum/buildmode_mode/mode
	var/client/holder
	/// Whether they may do this by themselves, or were let in by someone who may
	var/own_rights = FALSE

	/// What was done, each a list of what to do to undo it
	var/list/steps = list()
	/// The last thing they were told, and whether something was wrong
	var/told
	var/told_bad = FALSE

	// login callback
	var/li_cb
	var/datum/player_details/details

	// SECTION UI
	// With the terminal there is just one button, and everything else is in its BUILD window (f13_build.dm).
	var/list/buttons

	// Switching management
	var/switch_state = BM_SWITCHSTATE_NONE
	var/switch_width = 5
	// modeswitch UI
	var/obj/screen/buildmode/mode/modebutton
	var/list/modeswitch_buttons = list()
	// dirswitch UI
	var/obj/screen/buildmode/bdir/dirbutton
	var/list/dirswitch_buttons = list()

/datum/buildmode/New(client/c)
	mode = new /datum/buildmode_mode/advanced(src)
	holder = c
	own_rights = !!check_rights_for(holder, R_BUILDMODE)
	buttons = list()
	li_cb = CALLBACK(src, PROC_REF(post_login))
	details = holder.player_details
	details?.post_login_callbacks += li_cb
	holder.show_popup_menus = FALSE
	holder.click_intercept = src
	create_buttons(open_window())
	holder.screen += buttons
	mode.enter_mode(src)

/// Shows the window with the tools. Returns whether there is one.
/datum/buildmode/proc/open_window()
	return f13_open(holder, "staff/create/builder")

/datum/buildmode/proc/quit()
	if(QDELETED(src))
		return
	if(holder)
		log_admin("[key_name(holder)] has left build mode.")
		mode.exit_mode(src)
		holder.screen -= buttons
		holder.click_intercept = null
		holder.show_popup_menus = TRUE
		var/mob/living/L = holder.mob
		if(istype(L))
			L.HandlePopupMenu() // not in combat mode
		f13_close_build(holder)
	qdel(src)

/datum/buildmode/Destroy()
	close_switchstates()
	details?.post_login_callbacks -= li_cb
	details = null
	QDEL_NULL(mode)
	holder = null
	steps = null
	QDEL_LIST(modeswitch_buttons)
	QDEL_LIST(dirswitch_buttons)
	QDEL_LIST(buttons)
	modebutton = null
	dirbutton = null
	return ..()

/datum/buildmode/proc/post_login()
	// since these will get wiped upon login
	if(!holder)
		return
	holder.screen += buttons
	holder.show_popup_menus = FALSE
	// re-open the according switch mode
	switch(switch_state)
		if(BM_SWITCHSTATE_MODE)
			open_modeswitch()
		if(BM_SWITCHSTATE_DIR)
			open_dirswitch()

/datum/buildmode/proc/create_buttons(has_window)
	// keep a reference so we can update it upon mode switch
	modebutton = new /obj/screen/buildmode/mode(src)
	modebutton.update_icon()
	buttons += modebutton
	if(has_window)
		return
	buttons += new /obj/screen/buildmode/help(src)
	// keep a reference so we can update it upon dir switch
	dirbutton = new /obj/screen/buildmode/bdir(src)
	buttons += dirbutton
	buttons += new /obj/screen/buildmode/quit(src)
	// build the lists of switching buttons
	build_options_grid(subtypesof(/datum/buildmode_mode), modeswitch_buttons, /obj/screen/buildmode/modeswitch)
	build_options_grid(list(SOUTH,EAST,WEST,NORTH,NORTHWEST), dirswitch_buttons, /obj/screen/buildmode/dirswitch)

// this creates a nice offset grid for choosing between buildmode options,
// because going "click click click ah hell" sucks.
/datum/buildmode/proc/build_options_grid(list/elements, list/buttonslist, buttontype)
	var/pos_idx = 0
	for(var/thing in elements)
		var/x = pos_idx % switch_width
		var/y = FLOOR(pos_idx / switch_width, 1)
		var/obj/screen/buildmode/B = new buttontype(src, thing)
		// extra .5 for a nice offset look
		B.screen_loc = "NORTH-[(1 + 0.5 + y*1.5)],WEST+[0.5 + x*1.5]"
		buttonslist += B
		pos_idx++

/datum/buildmode/proc/close_switchstates()
	switch(switch_state)
		if(BM_SWITCHSTATE_MODE)
			close_modeswitch()
		if(BM_SWITCHSTATE_DIR)
			close_dirswitch()

/datum/buildmode/proc/toggle_modeswitch()
	if(switch_state == BM_SWITCHSTATE_MODE)
		close_modeswitch()
	else
		close_switchstates()
		open_modeswitch()

/datum/buildmode/proc/open_modeswitch()
	if(!holder)
		return
	switch_state = BM_SWITCHSTATE_MODE
	holder.screen += modeswitch_buttons

/datum/buildmode/proc/close_modeswitch()
	switch_state = BM_SWITCHSTATE_NONE
	holder?.screen -= modeswitch_buttons

/datum/buildmode/proc/toggle_dirswitch()
	if(switch_state == BM_SWITCHSTATE_DIR)
		close_dirswitch()
	else
		close_switchstates()
		open_dirswitch()

/datum/buildmode/proc/open_dirswitch()
	switch_state = BM_SWITCHSTATE_DIR
	holder.screen += dirswitch_buttons

/datum/buildmode/proc/close_dirswitch()
	switch_state = BM_SWITCHSTATE_NONE
	holder?.screen -= dirswitch_buttons

/datum/buildmode/proc/change_mode(newmode)
	if(mode.type == newmode)
		return
	mode.exit_mode(src)
	QDEL_NULL(mode)
	close_switchstates()
	told = null
	mode = new newmode(src)
	mode.enter_mode(src)
	modebutton.update_icon()

/datum/buildmode/proc/change_dir(newdir)
	build_dir = newdir
	close_dirswitch()
	dirbutton?.update_icon()
	return 1

/datum/buildmode/proc/InterceptClickOn(mob/user, params, atom/object)
	if(own_rights && !check_rights_for(holder, R_BUILDMODE)) // they aren't staff anymore
		quit()
		return TRUE
	mode.handle_click(user.client, params, object)
	return TRUE // no doing underlying actions

/// Says how it went, in the window if that is open
/datum/buildmode/proc/tell(text, bad = FALSE)
	told = text
	told_bad = bad
	if(!f13_show_build(holder))
		to_chat(holder, (bad ? span_warning(text) : span_notice(text)))

// ---------------------------------------------------------------- doing things so that they can be undone

/// Starts something that can be undone. Returns the list the procs below need, to write down what they did.
/datum/buildmode/proc/begin()
	var/list/done = list()
	steps += list(done)
	if(length(steps) > BM_MAX_STEPS)
		steps.Cut(1, 2)
	return done

/// Places something of this type, or makes the tile into it
/datum/buildmode/proc/place(path, turf/T, list/done)
	if(!ispath(path, /turf))
		var/atom/movable/made = new path(T)
		if(QDELETED(made)) // some only do something and are gone
			return
		if(build_dir)
			made.setDir(build_dir)
		note_made(made, done)
		return made
	if(T.type != path)
		note_turf(T, done)
		T = isclosedturf(T) ? T.ChangeTurf(path) : T.PlaceOnTop(path, flags = CHANGETURF_INHERIT_AIR)
	else if(build_dir && T.dir != build_dir)
		note_turf(T, done)
	if(build_dir && T.dir != build_dir)
		T.setDir(build_dir)
	return T

/datum/buildmode/proc/note_made(atom/movable/made, list/done)
	done += list(list("made", WEAKREF(made)))

/datum/buildmode/proc/note_turf(turf/T, list/done)
	var/list/below = T.baseturfs
	done += list(list("turf", T, T.type, islist(below) ? below.Copy() : below, T.dir))

/// Takes layers off a tile
/datum/buildmode/proc/scrape(turf/T, list/done, amount = 1, flags = CHANGETURF_INHERIT_AIR)
	note_turf(T, done)
	return T.ScrapeAway(amount, flags)

/// Deletes something, unless that would take a player with it. Returns whether it did.
/datum/buildmode/proc/remove(atom/movable/thing, list/done)
	if(has_player(thing))
		return FALSE
	var/turf/T = get_turf(thing)
	if(T)
		done += list(list("gone", T, thing.type, thing.dir, thing.name, thing.pixel_x, thing.pixel_y, thing.color))
	qdel(thing)
	return TRUE

/datum/buildmode/proc/has_player(atom/movable/thing)
	var/mob/M = thing
	if(istype(M) && M.ckey)
		return TRUE
	for(var/mob/inside in thing.GetAllContents())
		if(inside.ckey)
			return TRUE
	return FALSE

/datum/buildmode/proc/paint(turf/T, area/new_area, list/done)
	var/area/old_area = T.loc
	if(old_area == new_area)
		return
	done += list(list("area", T, old_area))
	move_turf(T, new_area)

/datum/buildmode/proc/move_turf(turf/T, area/new_area)
	var/area/old_area = T.loc
	new_area.contents.Add(T)
	T.change_area(old_area, new_area)

/// Undoes the last thing that was done. What was deleted comes back as a new one of its type.
/datum/buildmode/proc/undo()
	if(!length(steps))
		return
	var/list/done = steps[length(steps)]
	steps.len--
	log_admin("Build Mode: [key_name(holder)] undid the last thing they did ([length(done)] changes)")
	for(var/i = length(done); i >= 1; i--)
		var/list/entry = done[i]
		switch(entry[1])
			if("made")
				var/datum/weakref/made = entry[2]
				var/atom/movable/thing = made.resolve()
				if(thing && !has_player(thing))
					qdel(thing)
			if("turf")
				var/turf/T = entry[2]
				T = T.ChangeTurf(entry[3], entry[4], CHANGETURF_INHERIT_AIR)
				if(T && T.dir != entry[5])
					T.setDir(entry[5])
			if("gone")
				var/path = entry[3]
				var/atom/movable/thing = new path(entry[2])
				if(QDELETED(thing))
					continue
				thing.setDir(entry[4])
				thing.name = entry[5]
				thing.pixel_x = entry[6]
				thing.pixel_y = entry[7]
				thing.color = entry[8]
			if("area")
				var/area/old_area = entry[3]
				if(!QDELETED(old_area))
					move_turf(entry[2], old_area)
			if("var")
				var/datum/weakref/changed = entry[2]
				var/datum/thing = istype(changed) ? changed.resolve() : changed
				thing?.vv_edit_var(entry[3], entry[4])
		CHECK_TICK
	if(!QDELETED(src))
		tell("Undone.")

/proc/togglebuildmode(mob/M as mob in GLOB.player_list)
	set name = "Toggle Build Mode"
	set category = "Event"

	if(M.client)
		if(istype(M.client.click_intercept,/datum/buildmode))
			var/datum/buildmode/B = M.client.click_intercept
			B.quit()
			if(usr != M)
				log_admin("[key_name(usr)] took [key_name(M)] out of build mode.")
		else
			new /datum/buildmode(M.client)
			message_admins("[key_name_admin(usr)] has entered build mode.")
			log_admin("[key_name(usr)] has entered build mode.")

#undef BM_SWITCHSTATE_NONE
#undef BM_SWITCHSTATE_MODE
#undef BM_SWITCHSTATE_DIR
#undef BM_MAX_STEPS
