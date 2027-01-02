// How the F13 window is shared out. The gear and vitals panels are map controls beside the game's own, the chat and terminal are
// a pane to the right, and each of them can be put away. The game then takes the room, by being given a view of the right shape
// for it, so there are never bars around the map.
#ifdef F13_HUD_V13

/// Rows of tiles in the normal view
#define F13_VIEW_HEIGHT 15
/// Fewest columns the map is squeezed down to showing. The view itself never gets smaller than normal, as the overlays that fill it
/// are made for that: BYOND makes room for what sticks out of a view, as a black strip along the map. The map trims it instead.
#define F13_SHOWN_MIN 9
/// Height of a side panel's art over its width
#define F13_GEAR_ASPECT 4
#define F13_VITALS_ASPECT 8
/// How many tiles high those two are
#define F13_PANEL_ROWS 16
/// Share of the window the chat asks for until the player drags it
#define F13_SIDE_SHARE 0.3
/// Narrowest the chat gets, in pixels
#define F13_SIDE_MIN 300
/// Share of the chat column the terminal asks for until the player drags it
#define F13_TERMINAL_SHARE 0.36
/// The same two while a window that needs room is in front
#define F13_BIG_SIDE_SHARE 0.5
#define F13_BIG_TERMINAL_SHARE 0.75
/// Height of the terminal when only its tabs are showing, and of the chat when only its newest line and the chat bar are
#define F13_TERMINAL_CLOSED 44
#define F13_CHAT_CLOSED 126
/// Pixels of a split pane that go to the divider, on its first and second side
#define F13_DIVIDER_BEFORE 3
#define F13_DIVIDER_AFTER 1
/// How far off a reported size can be before it means the player dragged a divider
#define F13_DRAG_TOLERANCE 8
/// The usual width of the line to type in that opens over the map, and the gap it leaves at the sides
#define F13_SAY_WIDTH 440
#define F13_SAY_MARGIN 8
/// How far that is above the middle of the character, in tiles
#define F13_SAY_ABOVE 1.1

/// The most columns of tiles a player is shown, however wide their window is
/datum/config_entry/number/f13_max_view_width
	config_entry_value = 25
	min_val = 15

/datum/f13_terminal
	/// The side panels this player has put away
	var/hidden = NONE
	/// Share of the window's width and the column's height the player dragged the chat and terminal to, if they did
	var/side_share
	var/terminal_share
	/// The same for while a window that needs room is in front, and whether one is
	var/big_side_share
	var/big_terminal_share
	var/is_big = FALSE
	/// Size of the area everything is laid out in
	var/window_width = 0
	var/window_height = 0
	/// world.time the window last changed size, as the pages report the in-between sizes too
	var/last_resize = -INFINITY
	var/resize_pending = FALSE
	/// The latest size the terminal page reported, and whether it is waiting to be looked at
	var/list/page_size
	var/page_pending = FALSE
	/// Pixels of the screen to one of the pages', as Windows scales those up
	var/page_scale = 1
	/// The panels that next_view() put away, to bring the same ones back
	var/put_away = NONE
	/// What the lines to type in were told they can talk on
	var/list/page_channels = list()
	/// Width over height of the space the map has
	var/map_aspect = 1
	/// The view to use when nothing has zoomed
	var/base_view = "15x15"
	/// What the chat column was last made, to notice when the player drags it
	var/side_width
	var/terminal_height
	/// The last settings sent for the panes and for the maps, so nothing is sent twice
	var/last_panes
	var/last_maps
	/// Where the map starts and how wide it is, in pixels of the window
	var/map_left = 0
	var/map_width = 0
	var/map_height = 0
	/// Where the line to type in last went
	var/last_say_place
	/// Pixels of the view, as it is drawn on tiles, that don't fit the map: on its left and right, and on its top and bottom
	var/list/trim = list(0, 0)
	var/list/obj/screen/f13/grip/grips

/**
 * Shares a window out. Returns the width of each part, and the view for the map: as many whole tiles as fit next to a chat of
 * about the width asked for, which then takes up the remainder. Without a chat, or with one the player gave a width, there is
 * nothing to take up a remainder. The view is then the nearest shape there is and the map trims what is over.
 *
 * Views are always an odd number of tiles, as an even one puts the player off centre and throws aiming off by half a tile.
 *
 * * side_want - width for the chat in pixels, 0 if it is closed
 * * fixed_columns - show this many columns whatever the space, for the title screen. Its picture is made to fit that.
 * * exact - the chat gets just the width asked for, as far as there is room
 */
/proc/f13_layout(width, height, gear, vitals, side_want, max_columns, fixed_columns, exact = FALSE)
	var/list/layout = list("gear" = gear ? round(height / F13_GEAR_ASPECT, 1) : 0, "vitals" = vitals ? round(height / F13_VITALS_ASPECT, 1) : 0)
	var/space = width - layout["gear"] - layout["vitals"]
	var/columns
	var/best
	if(side_want && !exact)
		for(var/option in F13_SHOWN_MIN to max_columns step 2)
			var/side = space - round(height * option / F13_VIEW_HEIGHT, 1)
			if(side < F13_SIDE_MIN && columns)
				break
			var/score = (option == fixed_columns) ? -1 : abs(side - side_want)
			if(isnull(best) || score < best)
				best = score
				columns = option
		layout["map"] = min(round(height * columns / F13_VIEW_HEIGHT, 1), max(space - F13_SIDE_MIN, 1))
		layout["side"] = space - layout["map"]
	else
		if(side_want)
			var/most = max(space - round(height * F13_SHOWN_MIN / F13_VIEW_HEIGHT), F13_SIDE_MIN)
			layout["side"] = min(clamp(round(side_want, 1), F13_SIDE_MIN, most), space - 1)
		else
			layout["side"] = 0
		layout["map"] = space - layout["side"]
		var/aspect = layout["map"] / height
		for(var/option in (fixed_columns || F13_VIEW_HEIGHT) to (fixed_columns || max_columns) step 2)
			var/shape = option / F13_VIEW_HEIGHT
			var/score = 1 - min(shape / aspect, aspect / shape) // how much would be trimmed
			if(isnull(best) || score < best)
				best = score
				columns = option
	layout["view"] = "[max(columns, F13_VIEW_HEIGHT)]x[F13_VIEW_HEIGHT]"
	return layout

/// Cuts a view down to the shape of the map, never showing more than was asked for in either direction nor going below the normal view
/proc/f13_shape_view(view, aspect)
	var/list/size = getviewsize(view)
	var/columns = size[1]
	var/rows = size[2]
	if(columns / rows > aspect)
		columns = round((rows * aspect - 1) / 2, 1) * 2 + 1
	else
		rows = round((columns / aspect - 1) / 2, 1) * 2 + 1
	return "[clamp(columns, min(F13_VIEW_HEIGHT, size[1]), size[1])]x[clamp(rows, min(F13_VIEW_HEIGHT, size[2]), size[2])]"

/// How much of a view a map of this shape trims, in pixels of the tiles: from the left and the right, and from the top and the bottom
/proc/f13_trim(columns, rows, aspect)
	return list(round(max(columns - rows * aspect, 0) * world.icon_size / 2, 1), round(max(rows - columns / aspect, 0) * world.icon_size / 2, 1))

/// Moves a place that is measured from an edge of the map inward, to stay clear of what is trimmed
/proc/f13_inset_loc(loc, x, y)
	if(!loc || (!x && !y))
		return loc
	var/static/regex/parts = regex(@"^(EAST|WEST|NORTH|SOUTH)([+-]\d+)?(?::([+-]?\d+))?$")
	var/list/places = splittext(replacetext(loc, " ", ""), ",")
	for(var/i in 1 to length(places))
		if(!parts.Find(places[i]))
			continue
		var/edge = parts.group[1]
		var/pixels = text2num(parts.group[2] || "0") * 32 + text2num(parts.group[3] || "0")
		switch(edge)
			if("EAST")
				pixels -= x
			if("WEST")
				pixels += x
			if("NORTH")
				pixels -= y
			if("SOUTH")
				pixels += y
		var/tiles = round(pixels / 32)
		places[i] = "[edge][tiles < 0 ? "" : "+"][tiles]:[pixels - tiles * 32]"
	return places.Join(",")

/**
 * Where the line to type in goes: just over the character, who is always in the middle of the map. Returns its left side, its
 * bottom, as it grows upward, and its width, all in pixels of the window.
 *
 * * covers - whether the view fills the map and is trimmed, instead of fitting inside it
 * * scale - pixels of the screen to one of the page's
 */
/proc/f13_say_place(left, width, height, list/view, covers, scale = 1)
	var/tile = covers ? max(width / view[1], height / view[2]) : min(width / view[1], height / view[2])
	var/wide = min(round(F13_SAY_WIDTH * scale), max(width - 2 * F13_SAY_MARGIN, 1))
	var/bottom = max(round(height / 2 - tile * F13_SAY_ABOVE), round(F13_SAY_HEIGHT * scale))
	return list(round(left + (width - wide) / 2), bottom, wide)

/// Where that is for this player now, or null before the window is laid out
/datum/f13_terminal/proc/say_place()
	if(map_width)
		return f13_say_place(map_left, map_width, map_height, getviewsize(owner.view), can_trim(), page_scale)

/**
 * Where a click was, in pixels of the window from its top left corner, or null if the click wasn't on a map.
 *
 * * screen_loc - from the params of the click, like "3:16,5:2" or "f13_gear:3:16,5:2"
 * * left, width, height - where that map is
 * * covers - whether the view fills the map and is trimmed, instead of fitting inside it
 */
/proc/f13_screen_pixel(screen_loc, left, width, height, list/view, covers)
	var/list/halves = splittext(screen_loc || "", ",")
	if(length(halves) != 2)
		return
	var/list/across = splittext(halves[1], ":")
	var/list/up = splittext(halves[2], ":")
	if(length(across) < 2 || length(up) != 2)
		return
	var/last = length(across)
	var/tile = covers ? max(width / view[1], height / view[2]) : min(width / view[1], height / view[2])
	var/x = text2num(across[last - 1]) - 1 + (text2num(across[last]) - 1) / world.icon_size
	var/y = text2num(up[1]) - 1 + (text2num(up[2]) - 1) / world.icon_size
	return list(round(left + width / 2 + (x - view[1] / 2) * tile, 1), round(height / 2 - (y - view[2] / 2) * tile, 1))

/// The same for this player, followed by the width and height there is for the maps. What wasn't clicked on a map goes at the right.
/datum/f13_terminal/proc/menu_place(screen_loc)
	var/shown_width = window_width - (is_side_open() ? side_width + F13_DIVIDER_BEFORE + F13_DIVIDER_AFTER : 0)
	var/list/spot
	if(findtext(screen_loc, "f13_gear:") == 1)
		spot = f13_screen_pixel(screen_loc, 0, map_left, window_height, list(F13_PANEL_ROWS / F13_GEAR_ASPECT, F13_PANEL_ROWS), TRUE)
	else if(findtext(screen_loc, "f13_vitals:") == 1)
		spot = f13_screen_pixel(screen_loc, map_left + map_width, shown_width - map_left - map_width, window_height, list(F13_PANEL_ROWS / F13_VITALS_ASPECT, F13_PANEL_ROWS), TRUE)
	else if(map_width)
		spot = f13_screen_pixel(screen_loc, map_left, map_width, map_height, getviewsize(owner.view), can_trim())
	return (spot || list(shown_width, 0)) + list(shown_width, window_height)

/// Has right clicks on the maps sent to the game, instead of opening BYOND's menu
/datum/f13_terminal/proc/set_right_click(on)
	for(var/map in list("map", "f13_gear", "f13_vitals"))
		winset(owner, "mapwindow.[map]", "right-click=[on ? "true" : "false"]")

/// Whether this HUD already shows what a warning in this category would say
/datum/hud/proc/f13_shows(category)
	return FALSE

/// Whether this HUD has a place for the buttons an item brings along, see f13_weapon.dm
/datum/hud/proc/f13_has_controls(obj/item/I)
	return FALSE

/datum/hud/proc/f13_inset(loc)
	var/list/trim = mymob?.client?.f13_terminal?.trim
	return trim ? f13_inset_loc(loc, trim[1], trim[2]) : loc

/// How many columns and rows of tiles can be seen, without what is trimmed
/datum/hud/proc/f13_shown()
	var/list/size = getviewsize(mymob?.client?.view || world.view)
	var/list/trim = mymob?.client?.f13_terminal?.trim || list(0, 0)
	return list(size[1] - trim[1] * 2 / world.icon_size, size[2] - trim[2] * 2 / world.icon_size)

/// Whether what is at the edges of the map moves with the trimming. Other mobs' HUDs don't, so those get the whole view between bars.
/// The title screen has nothing at its edges, and its picture is made to fit.
/datum/f13_terminal/proc/can_trim()
	if(isnewplayer(owner.mob))
		return TRUE
	var/datum/hud/hud = owner.mob?.hud_used
	return istype(hud, /datum/hud/human) || istype(hud, /datum/hud/ghost)

/// Works out what the map trims from the current view, and keeps what is at its edges in sight
/datum/f13_terminal/proc/find_trim(rearrange = FALSE)
	var/list/size = getviewsize(owner.view)
	var/list/new_trim = can_trim() ? f13_trim(size[1], size[2], map_aspect) : list(0, 0)
	if(!rearrange && new_trim[1] == trim[1] && new_trim[2] == trim[2])
		return
	trim = new_trim
	attach()
	var/datum/hud/hud = owner.mob?.hud_used
	if(!hud)
		return
	if(istype(hud, /datum/hud/human))
		var/datum/hud/human/human_hud = hud
		human_hud.f13_arrange()
	else if(istype(hud, /datum/hud/ghost))
		var/datum/hud/ghost/ghost_hud = hud
		ghost_hud.f13_arrange()
	hud.reorganize_alerts()
	owner.mob.update_action_buttons()
	owner.mob.active_storage?.ui_show(owner.mob)

/// What to show for a view the game asks for: the normal view is the one that suits the window, and zooms take its shape
/datum/f13_terminal/proc/get_view(view)
	if(view == CONFIG_GET(string/default_view) || view == CONFIG_GET(string/default_view_square))
		return base_view
	return f13_shape_view(view, map_aspect)

/datum/f13_terminal/proc/is_base_view(view)
	var/list/size = getviewsize(view)
	return "[size[1]]x[size[2]]" == base_view

/// The human HUD the player is looking through, if it is one
/datum/f13_terminal/proc/get_human_hud()
	var/mob/M = owner.mob
	if(isobserver(M))
		var/mob/dead/observer/ghost = M
		M = ghost.observetarget
	var/datum/hud/human/hud = M?.hud_used
	return istype(hud) ? hud : null

/// The same, if it has the side panels on it
/datum/f13_terminal/proc/get_panel_hud()
	var/datum/hud/human/hud = get_human_hud()
	return (hud?.hud_version == HUD_STYLE_STANDARD) ? hud : null

/// The title screen keeps the chat whatever the player chose, as the windows its console opens are in there
/datum/f13_terminal/proc/is_side_open()
	return !(hidden & F13_PANEL_SIDE) || isnewplayer(owner?.mob)

/// * placed - the width and height the player just dragged the terminal to, to leave the dividers alone if that is where they go
/datum/f13_terminal/proc/layout(list/placed)
	attach()
	if(!owner || window_width < 200 || window_height < 200) // minimised, or not reported yet
		return
	var/has_panels = !!get_panel_hud()
	var/gear = has_panels && !(hidden & F13_PANEL_GEAR)
	var/vitals = has_panels && !(hidden & F13_PANEL_VITALS)
	var/side = is_side_open()
	var/share = side_share || F13_SIDE_SHARE
	if(is_big)
		share = big_side_share || max(share, F13_BIG_SIDE_SHARE)
	in_lobby = isnewplayer(owner.mob)
	map_height = window_height - (in_lobby ? round(F13_LOBBY_HEIGHT * page_scale, 1) : 0) // the console is below the title screen
	var/list/layout = f13_layout(
		window_width - (side ? F13_DIVIDER_BEFORE + F13_DIVIDER_AFTER : 0), map_height, gear, vitals,
		side ? window_width * share : 0,
		CONFIG_GET(number/f13_max_view_width), in_lobby ? F13_VIEW_HEIGHT : null, !!(is_big ? big_side_share : side_share))
	if(in_lobby && layout["map"] < F13_LOBBY_NARROW * page_scale)
		map_height = window_height - round(F13_LOBBY_TALL * page_scale, 1)
	map_aspect = layout["map"] / map_height
	map_left = layout["gear"]
	map_width = layout["map"]
	side_width = layout["side"]
	share = terminal_share || F13_TERMINAL_SHARE
	if(is_big)
		share = big_terminal_share || max(share, F13_BIG_TERMINAL_SHARE)
	terminal_height = f13_terminal_height(window_height, hidden, share, page_scale)

	var/map_end = layout["gear"] + layout["map"]
	// the panes first: moving them carries what is anchored inside along
	var/panes = "mainwindow.split.splitter=[side ? 100 * (map_end + layout["vitals"] + F13_DIVIDER_BEFORE) / window_width : 100];\
		mainwindow.split.show-splitter=[side ? "true" : "false"];\
		f13side.f13_stack.splitter=[100 * (window_height - terminal_height) / window_height]"
	var/maps = "mapwindow.f13_gear.is-visible=[gear ? "true" : "false"];mapwindow.f13_vitals.is-visible=[vitals ? "true" : "false"];\
		mapwindow.map.pos=[layout["gear"]],0;mapwindow.map.size=[layout["map"]]x[map_height];\
		mapwindow.map.letterbox=[can_trim() ? "false" : "true"];mapwindow.f13_lobby.is-visible=[in_lobby ? "true" : "false"]"
	if(in_lobby)
		maps += ";mapwindow.f13_lobby.pos=[layout["gear"]],[map_height];mapwindow.f13_lobby.size=[layout["map"]]x[window_height - map_height]"
	if(gear)
		maps += ";mapwindow.f13_gear.pos=0,0;mapwindow.f13_gear.size=[layout["gear"]]x[window_height]"
	if(vitals)
		maps += ";mapwindow.f13_vitals.pos=[map_end],0;mapwindow.f13_vitals.size=[layout["vitals"]]x[window_height]"
	if(placed && abs(placed[1] - side_width) <= 2 && abs(placed[2] - terminal_height) <= 2)
		last_panes = panes
	if(last_panes != panes)
		last_panes = panes
		winset(owner, null, panes)
		last_maps = null
	if(last_maps != maps)
		last_maps = maps
		winset(owner, null, maps)

	var/was_base = is_base_view(owner.view)
	base_view = layout["view"]
	if(was_base && !is_base_view(owner.view))
		owner.change_view(CONFIG_GET(string/default_view))
		find_trim(TRUE) // what is on the map can depend on how wide that is
	else
		find_trim(istype(owner.mob?.hud_used, /datum/hud/ghost)) // as its HUD doesn't place itself when it is made
	fit_title()
	if(!say_ready)
		return
	var/say_place = list2params(say_place())
	if(say_place != last_say_place) // it may be open
		last_say_place = say_place
		owner << output(say_place, "mapwindow.f13_say:f13place")

/// How much of the chat column the terminal gets. Putting one of the two away gives the other its room.
/proc/f13_terminal_height(height, hidden, share, scale = 1)
	if(hidden & F13_PANEL_TERMINAL)
		return round(F13_TERMINAL_CLOSED * scale)
	if(hidden & F13_PANEL_CHAT)
		return max(round(height - F13_CHAT_CLOSED * scale), round(height / 2))
	return round(height * (share || F13_TERMINAL_SHARE))

/// Gives the terminal more room while a window that needs it is in front, and takes it back after
/datum/f13_terminal/proc/fit_front()
	var/datum/f13_window/shown = front
	if(istype(shown, /datum/f13_window/ask) && shown.from) // what asked comes back right after
		shown = shown.from
	if(is_big == !!shown?.big)
		return
	is_big = !is_big
	last_resize = world.time
	layout()
	last_state = null

/// Takes a new window size, as "1917,978" or "1917x978". Dragging the edge of the window sends a stream of them, so it waits for a gap.
/datum/f13_terminal/proc/window_resized(size)
	var/static/regex/numbers = regex(@"(\d+)\D+(\d+)")
	if(!numbers.Find("[size]"))
		return
	window_width = text2num(numbers.group[1])
	window_height = text2num(numbers.group[2])
	last_resize = world.time
	if(resize_pending)
		return
	resize_pending = TRUE
	spawn(1)
		resize_pending = FALSE
		layout()

/datum/f13_terminal/proc/set_page_scale(scale)
	scale = clamp(scale || 1, 1, 4)
	if(scale == page_scale)
		return
	page_scale = scale
	last_resize = world.time
	layout()

/// The terminal page reports its size whenever that changes. If it isn't what it was last made, the player dragged a divider.
/datum/f13_terminal/proc/page_resized(width, height)
	if(!isnum(width) || !isnum(height) || !window_width || !is_side_open())
		return
	page_size = list(width, height)
	if(world.time < last_resize + 1 SECONDS) // it may still be settling
		if(!page_pending)
			page_pending = TRUE
			spawn(1 SECONDS)
				page_pending = FALSE
				page_resized(page_size[1], page_size[2])
		return
	var/dragged = FALSE
	if(abs(width - side_width) > F13_DRAG_TOLERANCE)
		var/share = clamp(width / window_width, 0.1, 0.8)
		if(is_big)
			big_side_share = share
		else
			side_share = share
		dragged = TRUE
	if(abs(height - terminal_height) > F13_DRAG_TOLERANCE)
		hidden &= ~(F13_PANEL_TERMINAL | F13_PANEL_CHAT)
		if(height <= F13_TERMINAL_CLOSED * page_scale + F13_DRAG_TOLERANCE)
			hidden |= F13_PANEL_TERMINAL
		else if(height >= window_height - F13_CHAT_CLOSED * page_scale - F13_DRAG_TOLERANCE)
			hidden |= F13_PANEL_CHAT
		else
			var/share = clamp(height / window_height, 0.1, 0.9)
			if(is_big)
				big_terminal_share = share
			else
				terminal_share = share
		dragged = TRUE
	if(!dragged)
		return
	last_panes = null // nothing is where it was put
	last_maps = null
	last_state = null
	last_resize = world.time
	layout(page_size)
	send()
	remember()

/// * only_close - put every panel in `panel` away, whether it was open or not
/datum/f13_terminal/proc/toggle_panel(panel, only_close = FALSE)
	panel &= F13_PANEL_ALL
	if(!panel)
		return
	hidden = only_close ? (hidden | panel) : (hidden ^ panel)
	// one of these has to fill the column
	if(panel & hidden & F13_PANEL_CHAT)
		hidden &= ~F13_PANEL_TERMINAL
	else if(panel & hidden & F13_PANEL_TERMINAL)
		hidden &= ~F13_PANEL_CHAT
	var/datum/hud/human/hud = get_panel_hud()
	hud?.f13_arrange()
	owner.mob.active_storage?.ui_show(owner.mob)
	last_resize = world.time
	layout()
	last_state = null
	send()
	remember()

/// Clears the screen in steps: the side panels and the chat, then everything that is left on the map, and then it is all back.
/// Returns FALSE for those without side panels.
/datum/f13_terminal/proc/next_view()
	var/datum/hud/human/hud = get_human_hud()
	if(!hud)
		return FALSE
	if(hud.hud_version != HUD_STYLE_STANDARD)
		hud.show_hud(HUD_STYLE_STANDARD)
		toggle_panel(put_away & hidden)
		put_away = NONE
		return TRUE
	var/shown = (F13_PANEL_GEAR | F13_PANEL_VITALS | F13_PANEL_SIDE) & ~hidden
	if(shown && !(put_away & hidden))
		put_away = shown
		toggle_panel(shown, TRUE)
		return TRUE
	hud.show_hud(HUD_STYLE_NOHUD)
	to_chat(owner, span_info("Press [f13_key_for(owner, "minimal_hud") || "F12"] again to bring everything back."))
	return TRUE

/// Shows the terminal wherever it was, or puts it away
/datum/f13_terminal/proc/toggle_terminal()
	if(is_side_open())
		toggle_panel(F13_PANEL_TERMINAL)
	else
		toggle_panel(F13_PANEL_SIDE | (hidden & F13_PANEL_TERMINAL))

/// Keeps how the player left their window
/datum/f13_terminal/proc/remember()
	var/datum/preferences/prefs = owner?.prefs
	if(!prefs)
		return
	prefs.f13_hidden = hidden
	prefs.f13_side_share = side_share
	prefs.f13_terminal_share = terminal_share
	prefs.f13_big_side_share = big_side_share
	prefs.f13_big_terminal_share = big_terminal_share
	prefs.f13_fullscreen = owner.is_fullscreen
	addtimer(CALLBACK(prefs, TYPE_PROC_REF(/datum/preferences, save_preferences)), 10 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/f13_terminal/proc/recall()
	var/datum/preferences/prefs = owner?.prefs
	if(!prefs)
		return
	hidden = prefs.f13_hidden
	side_share = prefs.f13_side_share
	terminal_share = prefs.f13_terminal_share
	big_side_share = prefs.f13_big_side_share
	big_terminal_share = prefs.f13_big_terminal_share

/// Puts the grips on the screen that suit what is being looked through. Called whenever the screen was emptied.
/datum/f13_terminal/proc/attach()
	if(!owner)
		return
	if(!grips)
		grips = list(new /obj/screen/f13/grip/gear, new /obj/screen/f13/grip/vitals, new /obj/screen/f13/grip/side)
	var/datum/hud/human/hud = get_human_hud()
	var/has_panels = (hud?.hud_version == HUD_STYLE_STANDARD)
	var/plates = (hud && hud.hud_version != HUD_STYLE_NOHUD) ? hud.f13_hidden() : NONE
	for(var/obj/screen/f13/grip/grip as anything in grips)
		if(grip.panel == F13_PANEL_SIDE ? !isnewplayer(owner.mob) : has_panels)
			if(plates & grip.plate)
				grip.icon = grip.plate_icon
				grip.alpha = 255
				grip.screen_loc = hud.f13_plate_loc(grip.plate, grip.plate_x, grip.plate_y)
			else
				grip.icon = initial(grip.icon)
				grip.alpha = initial(grip.alpha)
				grip.screen_loc = f13_inset_loc(initial(grip.screen_loc), trim[1], trim[2])
			owner.screen |= grip
			grip.show_state(hidden & grip.panel, plates & grip.plate)
		else
			owner.screen -= grip

/// A tab that slides a panel away, or back. It is at the edge of the map, or joined to the plate that stands in for a closed panel.
/obj/screen/f13/grip
	icon = 'icons/UI/f13_hud/f13_hud_grip.dmi'
	layer = HUD_LAYER + 0.5
	alpha = 190
	mouse_over_pointer = MOUSE_HAND_POINTER
	tip_place = "beside"
	var/panel
	var/panel_name
	/// Its picture, and the start of its icon states
	var/glyph
	/// Which way the panel slides away
	var/away = "right"
	/// The panel whose plate it goes on while that is closed, and its place there
	var/plate
	var/plate_icon = 'icons/UI/f13_hud/f13_hud_grip_flat.dmi'
	var/plate_x = 0
	var/plate_y = 195

/obj/screen/f13/grip/gear
	panel = F13_PANEL_GEAR
	panel_name = "gear"
	glyph = "gear"
	away = "left"
	plate = F13_PANEL_GEAR
	plate_icon = 'icons/UI/f13_hud/f13_hud_grip_cap.dmi'
	plate_x = -14
	plate_y = 0
	screen_loc = "WEST,CENTER:-2"

/obj/screen/f13/grip/gear/get_tip()
	return "Equipment, actions and sprint"

/// On the end of the dock it points outward, as the other way would look like putting the dock away
/obj/screen/f13/grip/gear/show_state(closed, on_plate = FALSE)
	..()
	if(on_plate)
		icon_state = "gear_[closed ? "left" : "right"]"

// The two on the right are a pair, in the middle of the edge like the one on the left, or side by side on the rail
/obj/screen/f13/grip/vitals
	panel = F13_PANEL_VITALS
	panel_name = "vitals"
	glyph = "vitals"
	plate = F13_PANEL_VITALS
	screen_loc = "EAST:20,CENTER:16"

/obj/screen/f13/grip/vitals/get_tip()
	return "Condition, targeting, SPECIAL and stamina"

/obj/screen/f13/grip/side
	panel = F13_PANEL_SIDE
	panel_name = "chat and terminal"
	glyph = "side"
	plate = F13_PANEL_VITALS
	plate_x = 33
	screen_loc = "EAST:20,CENTER-1:12"

/obj/screen/f13/grip/side/get_tip()
	return "Everything to the right of the map"

/obj/screen/f13/grip/proc/show_state(closed, on_plate = FALSE)
	name = "[closed ? "show" : "hide"] [panel_name]"
	icon_state = "[glyph]_[closed ? (away == "left" ? "right" : "left") : away]"

/obj/screen/f13/grip/MouseEntered(location, control, params)
	..()
	icon_state = "[replacetext(icon_state, "_on", "")]_on"
	alpha = 255

/obj/screen/f13/grip/unlight()
	icon_state = replacetext(icon_state, "_on", "")
	alpha = (icon == plate_icon) ? 255 : initial(alpha)

/obj/screen/f13/grip/Click()
	closeToolTip(usr) // the tab moves out from under the mouse
	usr?.client?.f13_terminal?.toggle_panel(panel)
	return TRUE

/// Called by the window itself as it changes size
/client/verb/f13_resized(size as text)
	set name = "F13 Resized"
	set hidden = TRUE

	f13_terminal?.window_resized(size)

/// Builds the window: the two panel maps beside the game's, and a column holding the chat above the terminal.
/datum/f13_terminal/proc/setup_window()
	set waitfor = FALSE
	var/client/C = owner
	recall()
	C.f13_chat_ready = FALSE
	terminal_ready = FALSE
	say_ready = FALSE
	lobby_ready = FALSE
	menu_ready = FALSE
	menu.close()
	set_right_click(FALSE)
	last_say_place = null
	last_panes = null
	last_maps = null
	C << browse_rsc('icons/UI/f13_hud/f13_hud_crt.dmi', "f13_crt.png")
	C << browse_rsc('icons/UI/f13_hud/f13_hud_terminal.dmi', "f13_frame.png")
	C << browse_rsc('icons/UI/f13_hud/f13_hud_terminal_well.dmi', "f13_well.png")
	C << browse_rsc('icons/UI/f13_hud/f13_hud_tabs.dmi', "f13_tabs.png")
	C << browse_rsc('icons/UI/f13_hud/f13_hud_lobby.dmi', "f13_lobby.png")
	C << browse_rsc('icons/UI/f13_hud/f13_hud_lobby_keys.dmi', "f13_lobby_keys.png")
	C << browse_rsc('icons/UI/f13_hud/f13_hud_header.dmi', "f13_badge.png")
	winset(C, "infowindow.info", "left=")
	winset(C, "f13side.f13_stack", "left=outputwindow;right=f13_termwindow")
	winset(C, "mainwindow.split", "right=f13side;background-color=#1b1712")
	// tgui chat still loads for admin music and telemetry, squashed to nothing in the corner
	winset(C, "outputwindow.output", "size=1x1;anchor1=-1,-1;anchor2=-1,-1")
	winset(C, "outputwindow.browseroutput", "size=1x1;anchor1=-1,-1;anchor2=-1,-1")
	winset(C, "outputwindow.saybutton", "is-visible=false")
	// the chat bar replaces the input, but BYOND still fills it with verbs that want an argument (see run_verb)
	winset(C, "outputwindow.input", "size=1x1;pos=0,0;anchor1=-1,-1;anchor2=-1,-1;border=none;background-color=#1b1712;text-color=#1b1712")
	winset(C, "outputwindow", "background-color=#1b1712")
	winset(C, "outputwindow.f13_page", "is-visible=true")
	winset(C, "mapwindow", "background-color=#1b1712")
	winset(C, "mapwindow.map", "zoom=0;letterbox=false")
	winset(C, "mainwindow", "background-color=#1b1712;on-size=\"F13-Resized \[\[mainwindow.split.size as string\]\]\"")
	if(C.prefs?.f13_fullscreen && !C.is_fullscreen)
		C.set_fullscreen(TRUE)

	var/look = file2text('html/f13_look.js')
	var/bar = file2text('html/f13_bar.js')
	page_channels = type_channels()
	var/channels = json_encode(page_channels)
	var/settings = C.prefs?.f13_chat_settings || "{}"
	var/page = replacetext(file2text('html/f13_chat.html'), "{{REF}}", REF(src))
	page = replacetext(page, "{{STYLE}}", C.script)
	page = replacetext(page, "{{LOOK}}", look)
	page = replacetext(page, "{{BAR}}", bar)
	page = replacetext(page, "{{SETTINGS}}", settings)
	page = replacetext(page, "{{CHANNELS}}", channels)
	page = replacetext(page, "{{CHAT}}", "[F13_PANEL_CHAT]")
	page = replacetext(page, "{{SHUT}}", (hidden & F13_PANEL_CHAT) ? "true" : "false")
	C << browse(page, "window=outputwindow.f13_page")
	page = replacetext(file2text('html/f13_terminal.html'), "{{REF}}", REF(src))
	page = replacetext(page, "{{ART}}", file2text('html/f13_art.js'))
	page = replacetext(page, "{{LOOK}}", look)
	page = replacetext(page, "{{BAR}}", bar)
	page = replacetext(page, "{{SETTINGS}}", settings)
	C << browse(page, "window=f13_termwindow.f13_terminal")
	page = replacetext(file2text('html/f13_say.html'), "{{REF}}", REF(src))
	page = replacetext(page, "{{LOOK}}", look)
	page = replacetext(page, "{{BAR}}", bar)
	page = replacetext(page, "{{SETTINGS}}", settings)
	page = replacetext(page, "{{CHANNELS}}", channels)
	page = replacetext(page, "{{HEIGHT}}", "[F13_SAY_HEIGHT]")
	C << browse(page, "window=mapwindow.f13_say")
	page = replacetext(file2text('html/f13_lobby.html'), "{{REF}}", REF(src))
	page = replacetext(page, "{{LOOK}}", look)
	page = replacetext(page, "{{BAR}}", bar)
	page = replacetext(page, "{{SETTINGS}}", settings)
	C << browse(page, "window=mapwindow.f13_lobby")
	page = replacetext(file2text('html/f13_menu.html'), "{{REF}}", REF(src))
	page = replacetext(page, "{{ART}}", file2text('html/f13_art.js'))
	page = replacetext(page, "{{LOOK}}", look)
	page = replacetext(page, "{{BAR}}", bar)
	page = replacetext(page, "{{SETTINGS}}", settings)
	C << browse(page, "window=mapwindow.f13_menu")

	window_resized(winget(C, "mainwindow.split", "size"))

#undef F13_VIEW_HEIGHT
#undef F13_SHOWN_MIN
#undef F13_GEAR_ASPECT
#undef F13_VITALS_ASPECT
#undef F13_PANEL_ROWS
#undef F13_SIDE_SHARE
#undef F13_SIDE_MIN
#undef F13_TERMINAL_SHARE
#undef F13_BIG_SIDE_SHARE
#undef F13_BIG_TERMINAL_SHARE
#undef F13_TERMINAL_CLOSED
#undef F13_CHAT_CLOSED
#undef F13_DIVIDER_BEFORE
#undef F13_DIVIDER_AFTER
#undef F13_DRAG_TOLERANCE
#undef F13_SAY_WIDTH
#undef F13_SAY_MARGIN
#undef F13_SAY_ABOVE

#endif
