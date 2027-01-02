/datum/buildmode_mode/area_edit
	key = "areaedit"
	title = "AREAS"
	help = "Right click an area to paint with it, left click what should belong to it."
	right_picks = TRUE
	shapes = list("TILE", "LINE", "BOX")
	var/area/storedarea
	var/image/areaimage

/datum/buildmode_mode/area_edit/New()
	areaimage = image('icons/turf/areas.dmi', null, "yellow")
	..()

/datum/buildmode_mode/area_edit/enter_mode(datum/buildmode/BM)
	BM.holder.images += areaimage

/datum/buildmode_mode/area_edit/exit_mode(datum/buildmode/BM)
	areaimage.loc = null // de-color the area
	BM.holder.images -= areaimage
	return ..()

/datum/buildmode_mode/area_edit/Destroy()
	QDEL_NULL(areaimage)
	storedarea = null
	return ..()

/datum/buildmode_mode/area_edit/change_settings(client/c)
	make_area(f13_ask_text(c, "Enter area name:", "Area name", "Area", F13_MAX_WRITTEN))

/// Makes a new area to paint with. The F13 power grid only understands /area/f13 and what is below it.
/datum/buildmode_mode/area_edit/proc/make_area(areaname)
	areaname = trim(areaname)
	if(!length(areaname))
		return
	var/area/f13/new_area = new /area/f13/custom
	new_area.power_equip = 0
	new_area.power_light = 0
	new_area.power_environ = 0
	new_area.always_unpowered = 0
	new_area.name = areaname
	// Runtime-made areas are scoped by datum (not typepath) by junction boxes,
	// and should show up in the global area lists like any other area.
	new_area.f13_custom = TRUE
	new_area.addSorted()
	set_area(new_area)
	log_admin("Build Mode: [key_name(BM.holder)] made the area [areaname]")
	BM.tell("Painting with the new area [areaname].")

/datum/buildmode_mode/area_edit/proc/set_area(area/new_area)
	storedarea = new_area
	areaimage.loc = storedarea // color our area

/// Tiles owned by a live junction-box zone are off-limits: moving them would
/// silently orphan them from the box. Unbolt the box, edit, then re-bolt / rescan.
/datum/buildmode_mode/area_edit/proc/is_powered_zone(area/f13/zone)
	return istype(zone) && zone.f13_jbox_zone

/datum/buildmode_mode/area_edit/pick_up(client/c, atom/object)
	var/area/picked = get_area(object)
	if(!picked)
		return
	if(is_powered_zone(picked))
		BM.tell("That area is run by a junction box. Unbolt the box first.", TRUE)
		return
	set_area(picked)
	BM.tell("Painting with [picked].")

/datum/buildmode_mode/area_edit/use_on(client/c, atom/object, right)
	var/turf/T = get_turf(object)
	if(T)
		use_region(c, list(T))

/datum/buildmode_mode/area_edit/use_region(client/c, list/region, right)
	if(!storedarea)
		BM.tell("Pick an area or make one first.", TRUE)
		return
	if(is_powered_zone(storedarea))
		BM.tell("That area is run by a junction box. Unbolt the box first.", TRUE)
		return
	var/turf/first = region[1]
	var/turf/last = region[length(region)]
	var/area/painted = storedarea
	var/datum/buildmode/mine = BM
	var/list/done = mine.begin()
	var/skipped = 0
	for(var/turf/T as anything in region)
		if(is_powered_zone(T.loc))
			skipped++
		else
			mine.paint(T, painted, done)
		CHECK_TICK
	log_admin("Build Mode: [key_name(c)] added [length(done)] tiles to [painted], from [AREACOORD(first)] through [AREACOORD(last)]")
	if(!QDELETED(mine))
		mine.tell(skipped ? "Left out [skipped] tile\s run by a junction box. Unbolt the box first." : "[length(done)] more tile\s of [painted].", !!skipped)
