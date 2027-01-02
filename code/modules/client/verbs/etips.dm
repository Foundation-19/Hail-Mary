/client/verb/toggle_tips()
	set name = "Toggle examine tooltips"
	set desc = "Toggles examine hover-over tooltips"
	set category = "Preferences"

	prefs.enable_tips = !prefs.enable_tips
	prefs.save_preferences()
	to_chat(usr, span_danger("Examine tooltips [prefs.enable_tips ? "en" : "dis"]abled."))

/client/verb/change_tip_delay()
	set name = "Set examine tooltip delay"
	set desc = "Sets the delay in milliseconds before examine tooltips appear"
	set category = "Preferences"

	var/indelay = f13_ask_number(src, "How many milliseconds before examine tooltips appear? It is 500 by default.", "Tooltip delay", prefs.tip_delay)
	if(!isnull(indelay))
		prefs.tip_delay = max(0, indelay)
		prefs.save_preferences()
		to_chat(src, span_notice("Tooltip delay set to [prefs.tip_delay] milliseconds."))
