/// Places things of any type and removes them, on one tile or many
/datum/buildmode_mode/advanced
	key = "advanced"
	title = "PLACE"
	help = "Left click places it, right click removes what you click, middle click picks what to place."
	shapes = list("TILE", "LINE", "BOX", "OUTLINE")
	var/objholder = null
	/// What the right button removes. Players are always left alone.
	var/remove_things = TRUE
	var/remove_creatures = FALSE
	var/remove_floors = FALSE

/datum/buildmode_mode/advanced/change_settings(client/c)
	var/target_path = f13_ask_text(c, "Enter typepath:", "Typepath", "/obj/structure/closet")
	if(!target_path)
		return
	set_path(text2path(target_path) || pick_closest_path(target_path))

/// Returns whether it can be placed
/datum/buildmode_mode/advanced/proc/set_path(path)
	if(!ispath(path, /turf) && !ispath(path, /obj) && !ispath(path, /mob))
		BM.tell("That can't be placed.", TRUE)
		return FALSE
	objholder = path
	deselect_region()
	return TRUE

/datum/buildmode_mode/advanced/pick_up(client/c, atom/object)
	if(set_path(object.type))
		BM.tell("Placing [initial(object.name)] from now on.")

/datum/buildmode_mode/advanced/use_on(client/c, atom/object, right)
	var/turf/T = get_turf(object)
	if(!T)
		return
	if(!right)
		if(has_path())
			log_admin("Build Mode: [key_name(c)] placed [objholder] at [AREACOORD(T)]")
			BM.place(objholder, T, BM.begin())
		return
	if(isturf(object))
		if(!remove_floors)
			BM.tell("Removing tiles is off.", TRUE)
			return
		log_admin("Build Mode: [key_name(c)] took down [object] at [AREACOORD(T)]")
		BM.scrape(T, BM.begin())
		return
	if(ismob(object) && !remove_creatures)
		BM.tell("Removing creatures is off.", TRUE)
		return
	log_admin("Build Mode: [key_name(c)] deleted [object] at [AREACOORD(T)]")
	if(!BM.remove(object, BM.begin()))
		BM.tell("That is a player, or has one in it.", TRUE)

/datum/buildmode_mode/advanced/proc/has_path()
	if(objholder)
		return TRUE
	BM.tell("Pick what to place first.", TRUE)
	return FALSE

/datum/buildmode_mode/advanced/use_region(client/c, list/region, right)
	if(!right && !has_path())
		return
	var/turf/first = region[1]
	var/turf/last = region[length(region)]
	var/path = objholder
	var/datum/buildmode/mine = BM // they can switch to something else in the meantime
	var/list/done = mine.begin()
	if(!right)
		log_admin("Build Mode: [key_name(c)] with path [path], filled [length(region)] tiles from [AREACOORD(first)] through [AREACOORD(last)]")
		for(var/turf/T as anything in region)
			mine.place(path, T, done)
			CHECK_TICK
		if(!QDELETED(mine))
			mine.tell("Filled [length(region)] tile\s.")
		return

	log_admin("Build Mode: [key_name(c)] cleared [length(region)] tiles from [AREACOORD(first)] through [AREACOORD(last)]")
	var/things = remove_things
	var/creatures = remove_creatures
	var/floors = remove_floors
	for(var/turf/T as anything in region)
		for(var/atom/movable/thing as anything in T)
			if((isobj(thing) && things) || (ismob(thing) && creatures))
				mine.remove(thing, done)
		if(floors)
			mine.scrape(T, done, INFINITY, CHANGETURF_DEFER_CHANGE)
		CHECK_TICK
	if(floors)
		for(var/turf/T as anything in region)
			T.AfterChange()
			CHECK_TICK
	if(!QDELETED(mine))
		mine.tell("Cleared [length(region)] tile\s.")
