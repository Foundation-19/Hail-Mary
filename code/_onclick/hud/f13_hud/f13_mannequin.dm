// The character next to the windows that change how they look: one large figure, with an arrow on each side to turn it.
// The game draws them in a map control of their own, in the room that the terminal's page leaves for it.

#ifdef F13_HUD_V13

/datum/f13_window
	/// Whether the character is shown next to it
	var/shows_character = FALSE
	/// What they look like in it, once they were dressed. An image for the jobs that aren't human.
	var/mutable_appearance/looks
	/// Whether that is too wide for one tile
	var/looks_wide = FALSE

/// Adds the lines below the character, for what they wear
/datum/f13_window/proc/build_worn()
	return

/// Does what was clicked on those lines. Returns whether it was one of them.
/datum/f13_window/proc/change_outfit(action, arg)
	return FALSE

/datum/f13_terminal
	/// What is behind the figure, the figure and its arrows, while they are shown
	var/list/stage
	/// The looks they have now
	var/posed
	/// The side of them that is in front
	var/facing = SOUTH
	var/stage_color = "#e6dcc0"
	var/stage_lit = "#ffdf9a"

/// The window whose character is shown. They stay there while it asks something.
/datum/f13_terminal/proc/character_window()
	return front?.shows_character ? front : null

/// Shows the character of the window in front, or none
/datum/f13_terminal/proc/pose()
	var/datum/f13_window/window = character_window()
	if(!window?.looks)
		clear_stage()
		return
	if(!stage)
		stage = list(new /obj/screen/f13_stage, new /obj/screen/f13_figure, new /obj/screen/f13_turn, new /obj/screen/f13_turn/right)
	owner.screen |= stage // some mobs clear the screen on their own
	if(posed != window.looks)
		posed = window.looks
		draw_stage()

/datum/f13_terminal/proc/clear_stage()
	if(!stage)
		return
	owner?.screen -= stage
	QDEL_LIST(stage)
	stage = null
	posed = null

/datum/f13_terminal/proc/draw_stage()
	var/datum/f13_window/window = character_window()
	if(!stage || !window?.looks)
		return
	var/obj/screen/backdrop = stage[1]
	backdrop.color = stage_color
	for(var/obj/screen/f13_turn/arrow in stage)
		if(arrow.color != stage_lit) // it is pointed at
			arrow.color = stage_color
	var/obj/screen/figure = stage[2]
	figure.appearance = window.looks
	figure.plane = ABOVE_HUD_PLANE
	figure.layer = ABOVE_HUD_LAYER
	figure.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	figure.render_target = null
	figure.dir = facing
	figure.screen_loc = "f13_character:2:16,2:16"
	var/matrix/shape = matrix(figure.transform)
	// four times larger than life. Anyone who would stick out is made to fit, with their feet where they were.
	var/fit = (window.looks_wide ? 0.5 : 1) / max(1, shape.e)
	shape.Scale(4 * fit, 4 * fit)
	shape.Translate(0, -world.icon_size * 2 * (1 - fit))
	figure.transform = shape

/// Turns the figure a quarter, by that many degrees
/datum/f13_terminal/proc/spin(angle)
	facing = turn(facing, angle)
	draw_stage()

/// Puts the map control with the character where the page left room for it, in the colours of the page
/datum/f13_terminal/proc/place_character(list/at)
	if(!owner)
		return
	var/width = text2num(at["w"])
	var/height = text2num(at["h"])
	if(!isnum(width) || !isnum(height) || width < 8 || height < 8)
		winset(owner, "f13_termwindow.f13_character", "is-visible=false")
		return
	stage_color = f13_color(at["text"]) || initial(stage_color)
	stage_lit = f13_color(at["lit"]) || initial(stage_lit)
	draw_stage()
	winset(owner, "f13_termwindow.f13_character", "pos=[round(text2num(at["x"]))],[round(text2num(at["y"]))];size=[round(width)]x[round(height)];background-color=[f13_color(at["color"]) || "#1b1712"];is-visible=true")

/// What is behind the figure
/obj/screen/f13_stage
	icon = 'icons/UI/f13_hud/f13_hud_stage.dmi'
	icon_state = "backdrop"
	screen_loc = "f13_character:1,1"
	plane = HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/f13_figure

/// The arrows that turn it
/obj/screen/f13_turn
	icon = 'icons/UI/f13_hud/f13_hud_turn.dmi'
	icon_state = "left"
	screen_loc = "f13_character:1,1"
	plane = ABOVE_HUD_PLANE
	layer = ABOVE_HUD_LAYER + 1
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	mouse_over_pointer = MOUSE_HAND_POINTER
	/// How far they turn, which puts the side of them that faces the arrow in front
	var/angle = -90

/obj/screen/f13_turn/right
	icon_state = "right"
	screen_loc = "f13_character:4,1"
	angle = 90

/obj/screen/f13_turn/Click(location, control, params)
	var/datum/f13_terminal/terminal = usr?.client?.f13_terminal
	terminal?.spin(angle)

/obj/screen/f13_turn/MouseEntered(location, control, params)
	color = usr?.client?.f13_terminal?.stage_lit || color

/obj/screen/f13_turn/MouseExited(location, control, params)
	color = usr?.client?.f13_terminal?.stage_color || color

// ---------------------------------------------------------------- what they wear in character setup

/datum/f13_window/page/setup
	/// The title of a job they try on, which needn't be one they can have
	var/tried
	/// The kit of that job they try on
	var/kit
	/// Whether their job's outfit and their loadout are on, by page. LOOKS starts without either, as they would hide what is changed there.
	var/list/outfits = list()
	/// The saved character that the above is about
	var/slot
	/// What they were dressed in last
	var/dressed

/datum/f13_window/page/setup/proc/outfit()
	var/datum/preferences/prefs = terminal.owner.prefs
	var/tab = (page == "main") ? prefs.current_tab : null
	var/which = "[page][tab]"
	if(!outfits[which])
		outfits[which] = list("job" = (tab != APPEARANCE_TAB && tab != LOADOUT_TAB), "loadout" = (tab != APPEARANCE_TAB))
	return outfits[which]

/// The job whose outfit is shown: the one they try on, or else the one they want most
/datum/f13_window/page/setup/proc/shown_job()
	return (tried && SSjob.GetJob(tried)) || terminal.owner.prefs.get_highest_job()

/datum/f13_window/page/setup/build_worn()
	var/datum/job/job = shown_job()
	var/list/outfit = outfit()
	var/list/chips = list()
	for(var/part in outfit)
		var/list/chip = f13_item(uppertext(part), "wear", part)
		chip["sw"] = !!outfit[part]
		chips += list(chip)
	buttons("", chips)
	if(!outfit["job"])
		return
	say(job ? job.title : "You have no job set yet.", job ? F13_AMBER : F13_DIM)
	if(!length(job?.loadout_options))
		return
	say("Starting kits")
	chips = list()
	for(var/datum/outfit/option as anything in job.loadout_options)
		var/list/chip = f13_item(initial(option.name), "kit", option)
		chip["on"] = (option == kit)
		chips += list(chip)
	buttons("", chips)

/// Dresses them for the page that is open
/datum/f13_window/page/setup/proc/dress()
	var/datum/preferences/prefs = terminal.owner.prefs
	if(slot && slot != prefs.default_slot)
		tried = null
		kit = null
		dressed = null
	slot = prefs.default_slot
	var/list/outfit = outfit()
	var/datum/job/job = outfit["job"] ? shown_job() : null
	if(!job || !(kit in job.loadout_options))
		kit = null
	var/wanted = "[job?.title]|[kit]|[outfit["loadout"]]"
	if(page == "jobs" && looks && dressed == wanted) // nothing else about them changes there
		return
	dressed = wanted
	var/made = prefs.update_preview_icon(null, list("job" = job, "kit" = kit, "loadout" = outfit["loadout"]))
	if(QDELETED(src) || dressed != wanted)
		return
	looks = made
	looks_wide = f13_is_wide(prefs.features)
	terminal.pose()

/datum/f13_window/page/setup/change_outfit(action, arg)
	switch(action)
		if("wear")
			var/list/outfit = outfit()
			outfit[arg] = !outfit[arg]
		if("try")
			var/datum/job/job = shown_job()
			tried = (job?.title == arg) ? null : arg
			kit = null
			var/list/outfit = outfit()
			outfit["job"] = TRUE
		if("kit")
			kit = (kit == arg) ? null : arg
		else
			return FALSE
	INVOKE_ASYNC(src, PROC_REF(dress))
	return TRUE

/// Whether someone with these features takes up two tiles
/proc/f13_is_wide(list/features)
	return features && features["taur"] && features["taur"] != "None"

#endif
