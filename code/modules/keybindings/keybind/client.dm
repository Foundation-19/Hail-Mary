/datum/keybinding/client
	category = CATEGORY_CLIENT
	weight = WEIGHT_HIGHEST

/datum/keybinding/client/admin_help
	hotkey_keys = list("F1")
	name = "admin_help"
	full_name = "Admin Help"
	description = "Ask an admin for help."

/datum/keybinding/client/admin_help/down(client/user)
	if(!f13_toggle(user, "help"))
		user.get_adminhelp()
	return TRUE

/datum/keybinding/client/screenshot
	hotkey_keys = list("F2")
	name = "screenshot"
	full_name = "Screenshot"
	description = "Take a screenshot. With Shift held you choose where it goes."

/datum/keybinding/client/screenshot/down(client/user)
	winset(user, null, "command=.screenshot [!user.keys_held["Shift"] ? "auto" : ""]")
	return TRUE

/datum/keybinding/client/minimal_hud
	hotkey_keys = list("F12")
	name = "minimal_hud"
	full_name = "Clear the screen"
	description = "Puts the panels away, then everything on the map, and then brings it all back."

/datum/keybinding/client/minimal_hud/down(client/user)
	user.mob.button_pressed_F12()
	return TRUE

/datum/keybinding/client/fullscreen
	hotkey_keys = list("F11")
	name = "fullscreen"
	full_name = "Toggle Fullscreen"
	description = "Fill the whole screen, or go back to a window."

/datum/keybinding/client/fullscreen/down(client/user)
	user.toggle_fullscreenwindow()
	return TRUE

/datum/keybinding/client/terminal
	hotkey_keys = list("F4")
	name = "f13_terminal"
	full_name = "Terminal"
	description = "Show the terminal, or put it away."

/datum/keybinding/client/terminal/can_use(client/user)
	return !!f13_owner(user)

/datum/keybinding/client/terminal/down(client/user)
#ifdef F13_HUD_V13
	user.f13_terminal?.toggle_terminal()
#endif
	return TRUE

/datum/keybinding/client/world_map
	hotkey_keys = list("F9")
	name = "f13_map"
	full_name = "World map"
	description = "Open the map, or close it again."

/datum/keybinding/client/world_map/down(client/user)
	if(!f13_toggle(user, "map"))
		user.show_station_minimap()
	return TRUE
