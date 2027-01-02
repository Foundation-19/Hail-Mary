/datum/buildmode_mode/basic
	key = "basic"
	title = "WALLS"
	help = "Left click builds a tile up from floor to wall to strong wall, right click takes it down. With ctrl it makes a window, with alt a door."

/datum/buildmode_mode/basic/handle_click(client/c, params, atom/object)
	var/list/pa = params2list(params)
	var/turf/T = get_turf(object)
	if(!T)
		return
	if(pa["right"])
		if(isturf(object))
			log_admin("Build Mode: [key_name(c)] took down [object] at [AREACOORD(object)]")
			BM.scrape(T, BM.begin())
		else if(isobj(object))
			log_admin("Build Mode: [key_name(c)] deleted [object] at [AREACOORD(object)]")
			if(!BM.remove(object, BM.begin()))
				BM.tell("There is a player in it.", TRUE)
		return
	if(!pa["left"])
		return
	if(pa["alt"])
		log_admin("Build Mode: [key_name(c)] built an airlock at [AREACOORD(T)]")
		BM.place(/obj/machinery/door/airlock, T, BM.begin())
	else if(pa["ctrl"])
		log_admin("Build Mode: [key_name(c)] built a window at [AREACOORD(T)]")
		BM.place((BM.build_dir == NORTHWEST) ? /obj/structure/window/reinforced/fulltile : /obj/structure/window/reinforced, T, BM.begin())
	else if(isturf(object))
		var/path
		var/flags = CHANGETURF_INHERIT_AIR
		if(isplatingturf(T))
			path = /turf/open/floor/plasteel
		else if(isfloorturf(T))
			path = /turf/closed/wall
			flags = null
		else if(istype(T, /turf/closed/wall/r_wall))
			return
		else if(iswallturf(T))
			path = /turf/closed/wall/r_wall
			flags = null
		else if(!T.density) // space, and the bare ground of the wasteland
			path = /turf/open/floor/plating
		else
			return
		BM.note_turf(T, BM.begin())
		T = T.PlaceOnTop(path, flags = flags)
		log_admin("Build Mode: [key_name(c)] built [T] at [AREACOORD(T)]")
