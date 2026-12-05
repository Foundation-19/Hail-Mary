
//////////////////////////
//Movable Screen Objects//
//   By RemieRichards	//
//////////////////////////


//Movable Screen Object
//Not tied to the grid, places it's center where the cursor is

/// How far in pixels the mouse can wander between pressing and letting go on a movable screen object and still count as a click
#define SCREEN_DRAG_THRESHOLD 8

/obj/screen/movable
	var/snap2grid = FALSE
	var/moved = FALSE
	var/locked = FALSE
	var/x_off = -16
	var/y_off = -16
	/// The screen-loc the mouse went down at on this, so a drop close by is taken as a click rather than a move
	var/drag_origin

//Snap Screen Object
//Tied to the grid, snaps to the nearest turf

/obj/screen/movable/snap
	snap2grid = TRUE

/**
 * Splits one axis of a screen-loc from the mouse ("7:12", or "mapwindow.map:7:12" on a secondary map) into list(tile, pixel).
 * Returns null if it can't be read.
 */
/proc/split_screen_axis(axis)
	var/list/pieces = splittext(axis, ":")
	var/count = length(pieces)
	if(!count)
		return null
	var/tile = text2num(pieces[count >= 2 ? count - 1 : count])
	var/pixel = count >= 2 ? text2num(pieces[count]) : 0
	if(isnull(tile) || isnull(pixel))
		return null
	return list(tile, pixel)

/// Turns a screen-loc from the mouse into list(x, y) in pixels from the bottom left of the map, or null if it can't be read
/proc/screen_loc_to_pixels(screen_loc)
	if(!istext(screen_loc))
		return null
	var/list/axes = splittext(screen_loc, ",")
	if(length(axes) != 2)
		return null
	var/list/x_axis = split_screen_axis(axes[1])
	var/list/y_axis = split_screen_axis(axes[2])
	if(!x_axis || !y_axis)
		return null
	return list((x_axis[1] - 1) * world.icon_size + x_axis[2], (y_axis[1] - 1) * world.icon_size + y_axis[2])

/**
 * Whether letting go of this over that, with these params, was a click with a shaky hand rather than a drag. BYOND calls
 * MouseDrop instead of Click as soon as the mouse moves at all while held, so without this a button pressed with the
 * slightest wobble would hop to the cursor and swallow the click.
 */
/obj/screen/movable/proc/is_click_drop(over_object, params)
	if(over_object == src)
		return TRUE
	var/list/start = screen_loc_to_pixels(drag_origin)
	var/list/finish = screen_loc_to_pixels(params2list(params)?["screen-loc"])
	if(!start || !finish)
		return FALSE
	return abs(finish[1] - start[1]) <= SCREEN_DRAG_THRESHOLD && abs(finish[2] - start[2]) <= SCREEN_DRAG_THRESHOLD

/obj/screen/movable/MouseDrop(over_object, src_location, over_location, src_control, over_control, params)
	var/clicked = is_click_drop(over_object, params)
	drag_origin = null
	if(clicked)
		return usr?.client?.Click(src, src_location, src_control, params)
	if(locked) //no! I am locked! begone!
		return
	var/list/PM = params2list(params)

	//No screen-loc information? abort.
	if(!PM || !PM["screen-loc"])
		return

	var/list/screen_loc_params = splittext(PM["screen-loc"], ",")
	if(length(screen_loc_params) != 2)
		return
	var/list/screen_loc_X = split_screen_axis(screen_loc_params[1])
	var/list/screen_loc_Y = split_screen_axis(screen_loc_params[2])
	if(!screen_loc_X || !screen_loc_Y)
		return

	if(snap2grid) //Discard Pixel Values
		screen_loc = "[screen_loc_X[1]],[screen_loc_Y[1]]"

	else //Normalise Pixel Values (So the object drops at the center of the mouse, not 16 pixels off)
		var/pix_X = screen_loc_X[2] + x_off
		var/pix_Y = screen_loc_Y[2] + y_off
		screen_loc = "[screen_loc_X[1]]:[pix_X],[screen_loc_Y[1]]:[pix_Y]"

	moved = screen_loc

#undef SCREEN_DRAG_THRESHOLD


//Debug procs
/client/proc/test_movable_UI()
	set category = "Debug"
	set name = "Spawn Movable UI Object"

	var/obj/screen/movable/M = new()
	M.name = "Movable UI Object"
	M.icon_state = "block"
	M.maptext = "Movable"
	M.maptext_width = 64

	var/screen_l = input(usr,"Where on the screen? (Formatted as 'X,Y' e.g: '1,1' for bottom left)","Spawn Movable UI Object") as text
	if(!screen_l)
		return

	M.screen_loc = screen_l

	screen += M


/client/proc/test_snap_UI()
	set category = "Debug"
	set name = "Spawn Snap UI Object"

	var/obj/screen/movable/snap/S = new()
	S.name = "Snap UI Object"
	S.icon_state = "block"
	S.maptext = "Snap"
	S.maptext_width = 64

	var/screen_l = input(usr,"Where on the screen? (Formatted as 'X,Y' e.g: '1,1' for bottom left)","Spawn Snap UI Object") as text
	if(!screen_l)
		return

	S.screen_loc = screen_l

	screen += S
