/datum/buildmode_mode/boom
	key = "boom"
	title = "EXPLODE"
	help = "Left click sets one off there. It can't be undone."
	right_picks = TRUE // so the right button does nothing

	var/devastation = -1
	var/heavy = -1
	var/light = -1
	var/flash = -1
	var/flames = -1

/// Its ranges, and what they are called
/datum/buildmode_mode/boom/proc/get_ranges()
	var/static/list/ranges = list(
		"devastation" = "Destroys everything",
		"heavy" = "Heavy damage",
		"light" = "Light damage",
		"flames" = "Fire",
		"flash" = "Flash")
	return ranges

/datum/buildmode_mode/boom/proc/set_range(name, tiles)
	if(name in get_ranges())
		vars[name] = isnum(tiles) ? clamp(round(tiles), -1, 99) : -1

/datum/buildmode_mode/boom/change_settings(client/c)
	var/list/ranges = get_ranges()
	for(var/name in ranges)
		set_range(name, f13_ask_number(c, "[ranges[name]], in tiles around it. -1 for none."))

/datum/buildmode_mode/boom/use_on(client/c, atom/object, right)
	if(max(devastation, heavy, light, flash, flames) < 0)
		BM.tell("Say how far it reaches first.", TRUE)
		return
	explosion(object, devastation, heavy, light, flash, FALSE, TRUE, flames, credit_to = isliving(c.mob) ? c.mob : null)
	log_admin("Build Mode: [key_name(c)] caused an explosion(dev=[devastation], hvy=[heavy], lgt=[light], flash=[flash], flames=[flames]) at [AREACOORD(object)]")
