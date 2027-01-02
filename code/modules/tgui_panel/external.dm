/*!
 * Copyright (c) 2020 Aleksej Komarov
 * SPDX-License-Identifier: MIT
 */

/client/var/datum/tgui_panel/tgui_panel

/// Sends the stat panel page, with the urls of its frame art filled in.
/client/proc/show_statbrowser()
	var/datum/asset/simple/f13_statpanel/art = get_asset_datum(/datum/asset/simple/f13_statpanel)
	art.send(src)
	var/page = file2text('html/statbrowser.html')
	var/list/urls = art.get_url_mappings()
	for(var/asset_name in urls)
		page = replacetext(page, "{{[asset_name]}}", urls[asset_name])
	src << browse(page, "window=statbrowser")

/client/proc/load_statbrowser()
#ifdef F13_HUD_V13
	if(mob)
		mob.listed_turf = null
	if(!f13_terminal)
		f13_terminal = new(src)
	f13_terminal.setup_window()
#else
	// Clear the subsystem's cached images for this client
	if(mob?.listed_turf)
		mob.listed_turf = null
	
	// Clear the global image cache in the statpanels subsystem
	SSstatpanels.cached_images.Cut()
	
	// Close the old window completely to clear all cached data
	src << browse(null, "window=statbrowser")
	
	// Small delay to ensure window closes
	sleep(3)
	
	// Reload the statbrowser fresh
	show_statbrowser()
	
	// Wait for HTML to load, then reinitialize everything
	spawn(15)
		init_verbs(force = TRUE) // Force rebuild on manual reload
		
		// Restore admin tabs if they're an admin
		if(holder)
			src << output("[url_encode(holder.href_token)]", "statbrowser:add_admin_tabs")
		
		// Set theme to fallout (RobCo terminal aesthetic)
		src << output("fallout", "statbrowser:set_theme")
		INVOKE_ASYNC(src, PROC_REF(force_map_redraw))
#endif

/**
 * tgui panel / chat troubleshooting verb
 */
/client/verb/fix_tgui_panel()
	set name = "Fix chat"
	set category = "OOC"
#ifndef F13_HUD_V13
	var/action
#endif
	log_tgui(src, "Started fixing.", context = "verb/fix_tgui_panel")

	nuke_chat()
	
	// Also fix statpanel at the same time
	load_statbrowser()

#ifndef F13_HUD_V13
	// Failed to fix, using tgalert as fallback
	action = tgalert(src, "Did that work?", "", "Yes", "No, switch to old ui")
	if (action == "No, switch to old ui")
		winset(src, "output", "is-disabled=0;is-visible=1")
		winset(src, "browseroutput", "is-disabled=1;is-visible=0")
		log_tgui(src, "Failed to fix.", context = "verb/fix_tgui_panel")
#endif

/client/verb/fix_statpanel()
	set name = "Fix Statpanel"
	set category = "OOC"
	
	load_statbrowser()
	to_chat(src, span_notice("Statpanel reloaded. Icons should load correctly now when you alt+click."))

/client/proc/nuke_chat()
	// Catch all solution (kick the whole thing in the pants)
	winset(src, "output", "is-disabled=0;is-visible=1")
	winset(src, "browseroutput", "is-disabled=1;is-visible=0")
	if(!tgui_panel || !istype(tgui_panel))
		log_tgui(src, "tgui_panel datum is missing",
			context = "verb/fix_tgui_panel")
		tgui_panel = new(src)
	tgui_panel.initialize(force = TRUE)
	// Force show the panel to see if there are any errors
	winset(src, "output", "is-disabled=1;is-visible=0")
	winset(src, "browseroutput", "is-disabled=0;is-visible=1")
	INVOKE_ASYNC(src, PROC_REF(force_map_redraw))
