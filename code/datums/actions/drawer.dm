/**
 * A button that holds other buttons. The buttons filed in it are kept off the bar and only shown, in a column running off
 * the drawer, while it is open. Opening one drawer shuts the owner's others. It follows the drawer wherever the player
 * drags it, and opens upward when there isn't room below.
 *
 * Whoever grants the members decides what is filed where with add_member and remove_member. A member only counts as
 * filed while the drawer belongs to the same mob, so a drawer that is lost or never granted leaves its buttons on the bar.
 */
/datum/action/drawer
	name = "Drawer"
	desc = "Show or hide the buttons inside."
	required_mobility_flags = NONE
	/// The buttons filed in it, in the order they are shown
	var/list/datum/action/members = list()
	var/open = FALSE
	/// Whether it last opened upward, for drawing the arrow the right way
	var/opens_upward = FALSE

/datum/action/drawer/link_to(Target)
	if(Target)
		return ..()

/datum/action/drawer/Destroy()
	for(var/datum/action/member as anything in members.Copy())
		remove_member(member)
	return ..()

/datum/action/drawer/IsAvailable(silent = FALSE)
	return !!owner

/datum/action/drawer/Trigger()
	if(!owner)
		return FALSE
	set_open(!open)
	return TRUE

/datum/action/drawer/Remove(mob/M)
	open = FALSE
	. = ..()
	// The base redrew the bar while this still had its owner, so its members were still hidden as filed
	M?.update_action_buttons()

/datum/action/drawer/proc/set_open(state)
	if(open == state)
		return
	if(state && owner)
		for(var/datum/action/drawer/other in owner.actions)
			if(other != src && other.open)
				other.open = FALSE
	open = state
	owner?.update_action_buttons()

/// Files a button in this drawer, taking it out of any other
/datum/action/drawer/proc/add_member(datum/action/member)
	if(member == src || member.drawer == src)
		return
	member.drawer?.remove_member(member)
	member.drawer = src
	members += member

/datum/action/drawer/proc/remove_member(datum/action/member)
	if(member.drawer != src)
		return
	member.drawer = null
	members -= member
	if(member.button)
		member.button.layer = initial(member.button.layer)

/// Files exactly these buttons, in this order
/datum/action/drawer/proc/set_members(list/datum/action/wanted)
	for(var/datum/action/member as anything in members.Copy())
		if(!(member in wanted))
			remove_member(member)
	for(var/datum/action/member as anything in wanted)
		add_member(member)
	members = wanted.Copy()

/**
 * Puts the members on the screen in a column off the drawer while it is open, and hides them while it is shut. Called
 * by update_action_buttons once the drawer itself has been placed.
 */
/datum/action/drawer/proc/lay_out_members(view_height)
	var/list/axes = button.screen_loc ? splittext(button.screen_loc, ",") : null
	if(!open || length(axes) != 2)
		for(var/datum/action/member as anything in members)
			member.button.screen_loc = null
		return
	var/list/shown = list()
	for(var/datum/action/member as anything in members)
		if(member.owner == owner)
			shown += member
		else
			member.button.screen_loc = null
	var/needed = length(shown) * ACTION_DRAWER_SPACING
	var/height = screen_axis_height(axes[2], view_height)
	var/room_below = isnull(height) ? INFINITY : height
	var/room_above = isnull(height) ? 0 : (view_height - 1) * world.icon_size - height
	var/upward = room_below < needed && room_above > room_below
	if(upward != opens_upward)
		opens_upward = upward
		UpdateButtonIcon()
	for(var/index in 1 to length(shown))
		var/datum/action/member = shown[index]
		member.UpdateButtonIcon()
		member.button.layer = ABOVE_HUD_LAYER
		member.button.screen_loc = "[axes[1]],[offset_screen_axis(axes[2], (upward ? 1 : -1) * index * ACTION_DRAWER_SPACING)]"

/datum/action/drawer/ApplyIcon(obj/screen/movable/action_button/current_button, force = FALSE)
	var/key = "[icon_icon]:[button_icon_state]:[open]:[opens_upward]"
	if(!force && current_button.overlay_key == key)
		return
	current_button.overlay_key = key
	current_button.button_icon_state = button_icon_state
	current_button.cut_overlays()
	if(icon_icon && button_icon_state)
		current_button.add_overlay(mutable_appearance(icon_icon, button_icon_state))
	current_button.add_overlay(mutable_appearance(ACTION_DRAWER_ICON, opens_upward ? "drawer_up" : "drawer_down"))
	if(open)
		current_button.add_overlay(mutable_appearance(ACTION_DRAWER_ICON, "drawer_open"))

/**
 * Moves one axis of a HUD screen_loc ("NORTH-1:-6", "WEST+3:8", "7:12") along by a number of pixels, carrying whole tiles
 * into the tile offset so the pixel offset stays inside a tile. Returns the axis unchanged if it can't be read.
 */
/proc/offset_screen_axis(axis, pixels)
	var/static/regex/axis_format = regex(@"^([A-Za-z]*)([+-]?\d*)(?::(-?\d+))?$")
	if(!axis_format.Find(axis))
		return axis
	var/anchor = axis_format.group[1]
	var/tiles = text2num(axis_format.group[2]) || 0
	var/offset = text2num(axis_format.group[3]) || 0
	var/total = tiles * world.icon_size + offset + pixels
	var/new_tiles = round(total / world.icon_size)
	var/new_offset = total - new_tiles * world.icon_size
	if(!anchor)
		return "[new_tiles]:[new_offset]"
	return "[anchor][new_tiles >= 0 ? "+" : ""][new_tiles]:[new_offset]"

/// How many pixels a HUD screen_loc's vertical axis sits above the bottom of the view, or null if it can't be told
/proc/screen_axis_height(axis, view_height)
	var/static/regex/axis_format = regex(@"^([A-Za-z]*)([+-]?\d*)(?::(-?\d+))?$")
	if(!axis_format.Find(axis))
		return null
	var/tile
	switch(uppertext(axis_format.group[1]))
		if("NORTH", "TOP")
			tile = view_height
		if("SOUTH", "BOTTOM")
			tile = 1
		if("CENTER")
			tile = round((view_height + 1) / 2)
		if("")
			tile = 0
		else
			return null
	tile += text2num(axis_format.group[2]) || 0
	return (tile - 1) * world.icon_size + (text2num(axis_format.group[3]) || 0)
