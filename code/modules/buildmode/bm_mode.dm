/// From how many tiles on it asks first
#define BM_MANY_TILES 900

/datum/buildmode_mode
	var/key = "oops"
	/// What the window calls it, and what the mouse does with it
	var/title = "OOPS"
	var/help = ""

	var/datum/buildmode/BM

	/// What it can be used on at once, if they can choose: TILE, LINE, BOX or OUTLINE. All but the first go between two clicks.
	var/list/shapes
	var/shape = "TILE"
	/// Whether the right button picks something, instead of doing the opposite of the left one
	var/right_picks = FALSE
	var/list/preview
	var/turf/cornerA
	/// Whether it was the right button that began the shape
	var/corner_right = FALSE

/datum/buildmode_mode/New(datum/buildmode/BM)
	src.BM = BM
	preview = list()
	return ..()

/datum/buildmode_mode/Destroy()
	deselect_region()
	preview = null
	BM = null
	return ..()

/datum/buildmode_mode/proc/enter_mode(datum/buildmode/BM)
	return

/datum/buildmode_mode/proc/exit_mode(datum/buildmode/BM)
	return

/datum/buildmode_mode/proc/get_button_iconstate()
	return "buildmode_[key]"

/datum/buildmode_mode/proc/show_help(client/c)
	to_chat(c, span_notice("[title]: [help]"))

/// Asks for what it needs, for those without the window
/datum/buildmode_mode/proc/change_settings(client/c)
	to_chat(c, span_warning("There is no configuration available for this mode"))

/datum/buildmode_mode/proc/set_shape(new_shape)
	if(new_shape in shapes)
		shape = new_shape
		deselect_region()

/datum/buildmode_mode/proc/select_tile(turf/T, overlaystate)
	BM.holder.images -= preview
	var/image/I = image('icons/turf/overlays.dmi', T, overlaystate)
	I.plane = ABOVE_LIGHTING_PLANE
	preview += I
	BM.holder.images += preview
	return T

/datum/buildmode_mode/proc/highlight_region(region)
	BM.holder.images -= preview
	for(var/t in region)
		var/image/I = image('icons/turf/overlays.dmi', t, "redOverlay")
		I.plane = ABOVE_LIGHTING_PLANE
		preview += I
	BM.holder.images += preview

/datum/buildmode_mode/proc/deselect_region()
	BM?.holder?.images -= preview
	preview?.Cut()
	cornerA = null

/// The tiles of a shape between two of them
/datum/buildmode_mode/proc/get_region(turf/first, turf/last)
	switch(shape)
		if("LINE")
			return getline(first, last)
		if("OUTLINE")
			var/list/outline = list()
			for(var/turf/T as anything in block(first, last))
				if(T.x == first.x || T.x == last.x || T.y == first.y || T.y == last.y)
					outline += T
			return outline
	return block(first, last)

/datum/buildmode_mode/proc/handle_click(client/c, params, atom/object)
	var/list/pa = params2list(params)
	var/right = !!pa["right"]
	if(pa["middle"] || (pa["alt"] && pa["left"]))
		pick_up(c, object)
		return
	if(!right && !pa["left"])
		return
	if(cornerA ? (right != corner_right) : (right && right_picks))
		if(cornerA)
			deselect_region()
			BM.tell("Called off.")
		else
			pick_up(c, object)
		return
	if(shape == "TILE")
		use_on(c, object, right)
		return

	var/turf/T = get_turf(object)
	if(!T)
		return
	if(cornerA && cornerA.z != T.z)
		deselect_region()
	if(!cornerA)
		corner_right = right
		cornerA = select_tile(T, right ? "redOverlay" : "greenOverlay")
		return
	var/list/region = get_region(cornerA, T)
	deselect_region()
	if(length(region) > BM_MANY_TILES && !f13_confirm(c, "That is [length(region)] tiles. Go ahead?", "Build mode"))
		return
	if(!QDELETED(src) && BM?.holder)
		use_region(c, region, right)

/// Does what it does to one thing
/datum/buildmode_mode/proc/use_on(client/c, atom/object, right)
	return

/// Does what it does to many tiles
/datum/buildmode_mode/proc/use_region(client/c, list/region, right)
	return

/// Takes what was clicked as what to use from now on
/datum/buildmode_mode/proc/pick_up(client/c, atom/object)
	return

#undef BM_MANY_TILES
