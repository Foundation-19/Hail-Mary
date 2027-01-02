/datum/buildmode_mode/mapgen
	key = "mapgen"
	title = "GENERATE"
	help = "Left click two corners, and it is filled with what you picked. It can't be undone."
	right_picks = TRUE
	shape = "BOX"
	var/generator_path

/// Every generator by its name
/datum/buildmode_mode/mapgen/proc/get_generators()
	var/static/list/generators
	if(!generators)
		generators = list()
		for(var/datum/mapGenerator/path as anything in subtypesof(/datum/mapGenerator))
			generators[initial(path.buildmode_name)] = path
		generators = sortList(generators)
	return generators

/datum/buildmode_mode/mapgen/change_settings(client/c)
	set_generator(f13_ask_list(c, "Select Generator Type", "Type", get_generators()))

/datum/buildmode_mode/mapgen/proc/set_generator(name)
	var/path = get_generators()[name]
	if(path)
		generator_path = path
		deselect_region()

/datum/buildmode_mode/mapgen/handle_click(client/c, params, atom/object)
	if(!generator_path)
		BM.tell("Pick a generator first.", TRUE)
		return
	..()

/datum/buildmode_mode/mapgen/use_region(client/c, list/region, right)
	var/datum/mapGenerator/G = new generator_path
	if(istype(G, /datum/mapGenerator/repair/reload_station_map) && GLOB.reloading_map)
		BM.tell("An area is being reloaded already. Wait until that is done.", TRUE)
		return
	var/turf/first = region[1]
	var/turf/last = region[length(region)]
	G.defineRegion(first, last, 1)
	highlight_region(G.map)
	var/go_ahead = f13_confirm(c, "Run [G.buildmode_name] on these [length(region)] tiles?", "Run generator")
	if(QDELETED(src))
		return
	deselect_region()
	if(!go_ahead)
		return
	log_admin("Build Mode: [key_name(c)] ran the map generator '[G.buildmode_name]' in the region from [AREACOORD(first)] to [AREACOORD(last)]")
	G.generate()
	if(!QDELETED(src))
		BM.tell("Done.")
