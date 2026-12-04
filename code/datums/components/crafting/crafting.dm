/datum/component/personal_crafting/Initialize()
	if(ismob(parent))
		RegisterSignal(parent, COMSIG_MOB_CLIENT_LOGIN, PROC_REF(create_mob_button))

/datum/component/personal_crafting/proc/create_mob_button(mob/user, client/CL)
	if(!user || !CL)
		return
	var/datum/hud/H = user.hud_used
	var/obj/screen/craft/C = new()
	C.icon = H.ui_style
	H.static_inventory += C
	CL.screen += C
	RegisterSignal(C, COMSIG_CLICK, PROC_REF(component_ui_interact))

/datum/component/personal_crafting
	var/busy
	var/viewing_category = 1 //typical powergamer starting on the Weapons tab
	var/viewing_subcategory = 1
	var/list/categories = list(
				CAT_WEAPONRY = list(
					CAT_WEAPON,
					CAT_AMMO,
					CAT_MISCWEP
				),
				CAT_CRAFTING = list(
					CAT_SCAVENGING,
					CAT_CONVERT,
					CAT_FORGING,
					CAT_TOOL,
					//CAT_ROBOT,
				),
				CAT_MISC = list(
					//CAT_FARMING,
					CAT_MISCELLANEOUS,
					//CAT_FURNITURE,
					//CAT_BOTTLE,
				),
				CAT_VEHICLES = list(
					CAT_VEHICLEPARTS,
					CAT_VEHICLECOREPARTS,
					CAT_VEHICLEHAZARDS,
					CAT_CARS,
					CAT_VERTIBIRD,
				),
				CAT_PRIMAL = CAT_NONE,
				CAT_FOOD = list(
					CAT_WASTEFOOD,
					CAT_BREAD,
					CAT_BURGER,
					CAT_MEAT,
					CAT_MISCFOOD,
					CAT_PASTRY,
					CAT_PIE,
					CAT_SOUP,
				),
				CAT_CLOTHING = list(
					CAT_GENCLOTHES,
					//CAT_SHOES,
					//CAT_MISCCLOTHING,
					CAT_ARMOR,
					//CAT_WASTELAND,
					//CAT_BELTS
				),
				CAT_MEDICAL = CAT_NONE,
				CAT_DRINK = CAT_NONE,
				//CAT_EXPLOSIVE = CAT_NONE,
			)

	var/cur_category = CAT_NONE
	var/cur_subcategory = CAT_NONE
	var/datum/action/innate/crafting/button
	var/display_craftable_only = FALSE
	var/display_compact = TRUE

/*	This is what procs do:
	get_environment - gets a list of things accessable for crafting by user
	get_surroundings - takes a list of things and makes a list of key-types to values-amounts of said type in the list
	check_contents - takes a recipe and a key-type list and checks if said recipe can be done with available stuff
	check_tools - takes recipe, a key-type list, and a user and checks if there are enough tools to do the stuff, checks bugs one level deep
	construct_item - takes a recipe and a user, call all the checking procs, calls do_after, checks all the things again, calls del_reqs, creates result, calls CheckParts of said result with argument being list returned by deel_reqs
	del_reqs - takes recipe and a user, loops over the recipes reqs var and tries to find everything in the list make by get_environment and delete it/add to parts list, then returns the said list
*/

/**
 * Check that the contents of the recipe meet the requirements.
 *
 * user: The /mob that initated the crafting.
 * R: The /datum/crafting_recipe being attempted.
 * contents: List of items to search for R's reqs.
 */
/datum/component/personal_crafting/proc/check_contents(atom/a, datum/crafting_recipe/R, list/contents)
	var/list/item_instances = contents["instances"]
	contents = contents["other"]

	var/list/requirements_list = list()

	// Process all requirements
	for(var/requirement_path in R.reqs)
		// Check we have the appropriate amount available in the contents list
		var/needed_amount = R.reqs[requirement_path]
		for(var/content_item_path in contents)
			// Right path and not blacklisted
			if(!ispath(content_item_path, requirement_path) || R.blacklist.Find(content_item_path))
				continue

			needed_amount -= contents[content_item_path]
			if(needed_amount <= 0)
				break

		if(needed_amount > 0)
			return FALSE

		// Store the instances of what we will use for R.check_requirements() for requirement_path
		var/list/instances_list = list()
		for(var/instance_path in item_instances)
			if(ispath(instance_path, requirement_path))
				instances_list += item_instances[instance_path]

		requirements_list[requirement_path] = instances_list

	for(var/requirement_path in R.chem_catalysts)
		if(contents[requirement_path] < R.chem_catalysts[requirement_path])
			return FALSE

	return R.check_requirements(a, requirements_list)

/datum/component/personal_crafting/proc/get_environment(atom/a, list/blacklist = null, radius_range = 1)
	. = list()

	if(!isturf(a.loc))
		return
	for(var/atom/movable/AM in range(radius_range, a))
		if(AM.flags_1 & HOLOGRAM_1 || LAZYISIN(blacklist, AM.type))
			continue
		if(istype(a, /mob/living/carbon/human))
			var/mob/living/carbon/human/user = a
			var/found = FALSE
			for(var/slot in ALL_EQUIP_SLOTS - list("l_store", "r_store"))
				if(user.vars[slot] == AM)
					found = TRUE
					break
			if(found)
				continue
		. += AM

/datum/component/personal_crafting/proc/get_surroundings(atom/a)
	. = list()
	.["tool_behaviour"] = list()
	.["other"] = list()
	.["instances"] = list()
	for(var/obj/item/I in get_environment(a))
		if(I.flags_1 & HOLOGRAM_1)
			continue
		if(.["instances"][I.type])
			.["instances"][I.type] += I
		else
			.["instances"][I.type] = list(I)
		if(istype(I, /obj/item/stack))
			var/obj/item/stack/S = I
			.["other"][I.type] += S.amount
		else if(I.tool_behaviour)
			.["tool_behaviour"] += I.tool_behaviour
			.["other"][I.type] += 1
		else
			if(istype(I, /obj/item/reagent_containers))
				var/obj/item/reagent_containers/RC = I
				if(RC.is_drainable())
					for(var/datum/reagent/A in RC.reagents.reagent_list)
						.["other"][A.type] += A.volume
			.["other"][I.type] += 1
	for(var/obj/machinery/M in get_environment(a))
		if(M.machine_tool_behaviour)
			.["tool_behaviour"] += M.machine_tool_behaviour
			.["other"][M.type] += 1
	// Vehicles and their wrecks can be ingredients, for conversions and rebuilds
	for(var/atom/movable/AM in get_environment(a))
		if(!istype(AM, /obj/vehicle/sealed/modular) && !istype(AM, /obj/structure/vehicle_wreck))
			continue
		if(.["instances"][AM.type])
			.["instances"][AM.type] += AM
		else
			.["instances"][AM.type] = list(AM)
		.["other"][AM.type] += 1

/datum/component/personal_crafting/proc/check_tools(atom/a, datum/crafting_recipe/R, list/contents)
	if(!R.tools.len)
		return TRUE
	var/list/possible_tools = list()
	var/list/present_qualities = list()
	present_qualities |= contents["tool_behaviour"]
	for(var/obj/item/I in a.contents)
		if(istype(I, /obj/item/storage))
			for(var/obj/item/SI in I.contents)
				possible_tools += SI.type
				if(SI.tool_behaviour)
					present_qualities.Add(SI.tool_behaviour)

		possible_tools += I.type

		if(I.tool_behaviour)
			present_qualities.Add(I.tool_behaviour)
	for(var/obj/machinery/M in a.contents)
		present_qualities.Add(M.machine_tool_behaviour)

	possible_tools |= contents["other"]

	main_loop:
		for(var/A in R.tools)
			if(A in present_qualities)
				continue
			else
				for(var/I in possible_tools)
					if(ispath(I, A))
						continue main_loop
			return FALSE
	return TRUE

/**
 * Describes which of R's item/reagent requirements are still short, for UI feedback.
 * Mirrors check_contents()'s logic but collects shortfalls instead of early-returning.
 */
/datum/component/personal_crafting/proc/get_missing_text(datum/crafting_recipe/R, list/contents)
	var/list/other = contents["other"]
	var/list/missing = list()

	for(var/requirement_path in R.reqs)
		var/needed_amount = R.reqs[requirement_path]
		for(var/content_item_path in other)
			if(!ispath(content_item_path, requirement_path) || R.blacklist.Find(content_item_path))
				continue
			needed_amount -= other[content_item_path]
			if(needed_amount <= 0)
				break
		if(needed_amount > 0)
			var/atom/A = requirement_path
			missing += "[needed_amount]x [initial(A.name)]"

	for(var/requirement_path in R.chem_catalysts)
		var/needed_amount = R.chem_catalysts[requirement_path] - other[requirement_path]
		if(needed_amount > 0)
			var/atom/A = requirement_path
			missing += "[needed_amount]x [initial(A.name)]"

	return missing.Join(", ")

/**
 * Describes which of R's tool requirements are still unmet, for UI feedback.
 * Mirrors check_tools()'s logic but collects shortfalls instead of early-returning.
 */
/datum/component/personal_crafting/proc/get_missing_tool_text(atom/a, datum/crafting_recipe/R, list/contents)
	if(!R.tools.len)
		return ""
	var/list/possible_tools = list()
	var/list/present_qualities = list()
	present_qualities |= contents["tool_behaviour"]
	for(var/obj/item/I in a.contents)
		if(istype(I, /obj/item/storage))
			for(var/obj/item/SI in I.contents)
				possible_tools += SI.type
				if(SI.tool_behaviour)
					present_qualities.Add(SI.tool_behaviour)

		possible_tools += I.type

		if(I.tool_behaviour)
			present_qualities.Add(I.tool_behaviour)
	for(var/obj/machinery/M in a.contents)
		present_qualities.Add(M.machine_tool_behaviour)

	possible_tools |= contents["other"]

	var/list/missing = list()
	main_loop:
		for(var/A in R.tools)
			if(A in present_qualities)
				continue
			else
				for(var/I in possible_tools)
					if(ispath(I, A))
						continue main_loop
			if(ispath(A, /obj/item))
				var/obj/item/b = A
				missing += initial(b.name)
			else
				missing += "[A]"
	return missing.Join(", ")

/datum/component/personal_crafting/proc/construct_item(atom/a, datum/crafting_recipe/R)
	var/list/contents = get_surroundings(a)
	var/datum/buildable/placement = R.get_buildable()
	if(!placement.has_placement_rules())
		placement = null
	if(placement && !placement.check_placement(ismob(a) ? a : null, get_turf(a), a.dir))
		return "."
	if(check_contents(a, R, contents))
		if(check_tools(a, R, contents))
			//If we're a mob we'll try a do_after; non mobs will instead instantly construct the item
			var/craft_time = R.get_craft_time(a)
			if(ismob(a) && !do_after(a, craft_time, target = a))
				return "."
			contents = get_surroundings(a)
			if(!check_contents(a, R, contents))
				return ", missing component."
			if(!check_tools(a, R, contents))
				return ", missing tool."
			if(placement && !placement.check_placement(ismob(a) ? a : null, get_turf(a), a.dir))
				return "."
			return spawn_crafted(a, R, get_turf(a.loc))
		return ", missing tool."
	return ", missing component."

/// Spends R's ingredients from a's surroundings and makes the result on T. Everything must have been checked already.
/datum/component/personal_crafting/proc/spawn_crafted(atom/a, datum/crafting_recipe/R, turf/T)
	var/list/parts = del_reqs(R, a)
	var/atom/movable/I = new R.result (T)
	I.CheckParts(parts, R)
	SSblackbox.record_feedback("tally", "object_crafted", 1, I.type)
	return I //Send the item back to whatever called this proc so it can handle whatever it wants to do with the new item

/// Why user can't craft R right now from what is around them, or null if they can.
/datum/component/personal_crafting/proc/get_blocker(mob/user, datum/crafting_recipe/R)
	var/list/surroundings = get_surroundings(user)
	var/has_contents = check_contents(user, R, surroundings)
	var/has_tools = check_tools(user, R, surroundings)
	if(has_contents && has_tools)
		return null
	var/list/reasons = list()
	if(!has_contents)
		reasons += get_missing_text(R, surroundings)
	if(!has_tools)
		reasons += get_missing_tool_text(user, R, surroundings)
	reasons -= ""
	return length(reasons) ? reasons.Join(", ") : "requirements not met"

/// Crafts R on T, for placement mode. Checks nothing: the caller has validated the tile and get_blocker() already.
/datum/component/personal_crafting/proc/place_crafted(mob/user, datum/crafting_recipe/R, turf/T, build_dir)
	var/atom/movable/made = spawn_crafted(user, R, T)
	if(!made || QDELETED(made))
		return null
	made.set_build_dir(R.get_place_buildable().get_build_dir(build_dir))
	made.add_fingerprint(user)
	log_craft("[made] crafted by [user] at [loc_name(made.loc)]")
	if(isstructure(made))
		var/obj/structure/built = made
		built.set_build_owner(user)
	return made

/*Del reqs works like this:

	Loop over reqs var of the recipe
	Set var amt to the value current cycle req is pointing to, its amount of type we need to delete
	Get var/surroundings list of things accessable to crafting by get_environment()
	Check the type of the current cycle req
		If its reagent then do a while loop, inside it try to locate() reagent containers, inside such containers try to locate needed reagent, if there isn't remove thing from surroundings
			If there is enough reagent in the search result then delete the needed amount, create the same type of reagent with the same data var and put it into deletion list
			If there isn't enough take all of that reagent from the container, put into deletion list, substract the amt var by the volume of reagent, remove the container from surroundings list and keep searching
			While doing above stuff check deletion list if it already has such reagnet, if yes merge instead of adding second one
		If its stack check if it has enough amount
			If yes create new stack with the needed amount and put in into deletion list, substract taken amount from the stack
			If no put all of the stack in the deletion list, substract its amount from amt and keep searching
			While doing above stuff check deletion list if it already has such stack type, if yes try to merge them instead of adding new one
		If its anything else just locate() in in the list in a while loop, each find --s the amt var and puts the found stuff in deletion loop

	Then do a loop over parts var of the recipe
		Do similar stuff to what we have done above, but now in deletion list, until the parts conditions are satisfied keep taking from the deletion list and putting it into parts list for return

	After its done loop over deletion list and delete all the shit that wasn't taken by parts loop

	del_reqs return the list of parts resulting object will receive as argument of CheckParts proc, on the atom level it will add them all to the contents, on all other levels it calls ..() and does whatever is needed afterwards but from contents list already
*/

/datum/component/personal_crafting/proc/del_reqs(datum/crafting_recipe/R, atom/a)
	var/list/surroundings
	var/list/Deletion = list()
	. = list()
	var/data
	var/amt
	main_loop:
		for(var/A in R.reqs)
			amt = R.reqs[A]
			surroundings = get_environment(a, R.blacklist)
			surroundings -= Deletion
			if(ispath(A, /datum/reagent))
				var/datum/reagent/RG = new A
				var/datum/reagent/RGNT
				while(amt > 0)
					var/obj/item/reagent_containers/RC = locate() in surroundings
					if(!RC)
						continue main_loop
					RG = RC.reagents.get_reagent(A)
					if(RG)
						if(!locate(RG.type) in Deletion)
							Deletion += new RG.type()
						if(RG.volume > amt)
							RG.volume -= amt
							data = RG.data
							RC.reagents.conditional_update(RC)
							RG = locate(RG.type) in Deletion
							RG.volume = amt
							RG.data += data
							continue main_loop
						else
							surroundings -= RC
							amt -= RG.volume
							RC.reagents.reagent_list -= RG
							RC.reagents.conditional_update(RC)
							RGNT = locate(RG.type) in Deletion
							RGNT.volume += RG.volume
							RGNT.data += RG.data
							qdel(RG)
						RC.on_reagent_change()
					else
						surroundings -= RC
			else if(ispath(A, /obj/item/stack))
				var/obj/item/stack/S
				var/obj/item/stack/SD
				while(amt > 0)
					S = locate(A) in surroundings
					if(S.amount >= amt)
						if(!locate(S.type) in Deletion)
							SD = new S.type()
							Deletion += SD
						S.use(amt)
						SD = locate(S.type) in Deletion
						SD.amount += amt
						continue main_loop
					else
						amt -= S.amount
						if(!locate(S.type) in Deletion)
							Deletion += S
						else
							data = S.amount
							S = locate(S.type) in Deletion
							S.add(data)
						surroundings -= S
			else
				var/atom/movable/I
				while(amt > 0)
					I = locate(A) in surroundings
					Deletion += I
					surroundings -= I
					amt--
	var/list/partlist = list(R.parts.len)
	for(var/M in R.parts)
		partlist[M] = R.parts[M]
	for(var/A in R.parts)
		if(istype(A, /datum/reagent))
			var/datum/reagent/RG = locate(A) in Deletion
			if(RG.volume > partlist[A])
				RG.volume = partlist[A]
			. += RG
			Deletion -= RG
			continue
		else if(istype(A, /obj/item/stack))
			var/obj/item/stack/ST = locate(A) in Deletion
			if(ST.amount > partlist[A])
				ST.amount = partlist[A]
			. += ST
			Deletion -= ST
			continue
		else
			while(partlist[A] > 0)
				var/atom/movable/AM = locate(A) in Deletion
				. += AM
				Deletion -= AM
				partlist[A] -= 1
	while(Deletion.len)
		var/DL = Deletion[Deletion.len]
		Deletion.Cut(Deletion.len)
		qdel(DL)

/datum/component/personal_crafting/proc/component_ui_interact(obj/screen/craft/image, location, control, params, mob/user)
	if(user != parent)
		return
	if(!special_crafting_check(user)) // S.P.E.C.I.A.L.
		return
	ui_interact(user)

/datum/component/personal_crafting/ui_state(mob/user)
	return GLOB.not_incapacitated_turf_state

//For the UI related things we're going to assume the user is a mob rather than typesetting it to an atom as the UI isn't generated if the parent is an atom
/datum/component/personal_crafting/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		cur_category = categories[1]
		if(islist(categories[cur_category]))
			var/list/subcats = categories[cur_category]
			cur_subcategory = subcats[1]
		else
			cur_subcategory = CAT_NONE
		ui = new(user, src, "PersonalCrafting")
		ui.open()

/datum/component/personal_crafting/ui_data(mob/user)
	var/list/data = list()
	data["busy"] = busy
	data["category"] = cur_category
	data["subcategory"] = cur_subcategory
	data["display_craftable_only"] = display_craftable_only
	data["display_compact"] = display_compact

	var/list/surroundings = get_surroundings(user)
	var/list/craftability = list()
	var/list/missing = list()
	for(var/rec in GLOB.crafting_recipes)
		var/datum/crafting_recipe/R = rec

		if(!R.always_available && !(R.type in user?.mind?.learned_recipes)) //User doesn't actually know how to make this.
			continue

		if((R.category != cur_category) || (R.subcategory != cur_subcategory))
			continue

		//Craftability must also account for tools (e.g. a nearby workbench), not just materials --
		//otherwise the Craft button can show "ready" while missing a required tool, only to fail
		//silently-looking later when actually clicked.
		var/has_contents = check_contents(user, R, surroundings)
		var/has_tools = check_tools(user, R, surroundings)
		craftability["[REF(R)]"] = has_contents && has_tools

		if(!has_contents || !has_tools)
			var/list/reasons = list()
			if(!has_contents)
				reasons += get_missing_text(R, surroundings)
			if(!has_tools)
				reasons += get_missing_tool_text(user, R, surroundings)
			reasons -= "" //Drop any empty entries (e.g. a custom check_requirements() failure with no missing item/tool)
			missing["[REF(R)]"] = reasons.len ? reasons.Join(", ") : "requirements not met"

	data["craftability"] = craftability
	data["missing"] = missing
	return data

/datum/component/personal_crafting/ui_static_data(mob/user)
	var/list/data = list()

	var/list/crafting_recipes = list()
	for(var/rec in GLOB.crafting_recipes)
		var/datum/crafting_recipe/R = rec

		if(R.name == "") //This is one of the invalid parents that sneaks in
			continue

		if(R.is_builder_recipe()) //Listed in the builder now
			continue

		if(!R.always_available && !(R.type in user?.mind?.learned_recipes)) //User doesn't actually know how to make this.
			continue

		if(isnull(crafting_recipes[R.category]))
			crafting_recipes[R.category] = list()

		if(R.subcategory == CAT_NONE)
			crafting_recipes[R.category] += list(build_recipe_data(R))
		else
			if(isnull(crafting_recipes[R.category][R.subcategory]))
				crafting_recipes[R.category][R.subcategory] = list()
				crafting_recipes[R.category]["has_subcats"] = TRUE
			crafting_recipes[R.category][R.subcategory] += list(build_recipe_data(R))

	data["crafting_recipes"] = crafting_recipes
	return data

/**
 * Crafts TR for user the way the crafting menu's make button does. The crafting menu and the builder both come through here.
 * Returns the thing made, or null if nothing was.
 * show_menu: redraws the crafting menu while busy, which the builder doesn't want.
 */
/datum/component/personal_crafting/proc/craft_recipe(mob/user, datum/crafting_recipe/TR, show_menu = TRUE)
	if(!TR)
		//Stale recipe ref (e.g. UI was left open across a server restart/hotswap). Without this
		//guard, construct_item() would dereference a null recipe and throw an uncaught runtime,
		//aborting before busy is ever reset to FALSE -- leaving the crafting menu permanently
		//"stuck" (busy) with no visible feedback to the player at all.
		to_chat(user, span_warning("That recipe is no longer valid. Please close and reopen the crafting menu."))
		busy = FALSE
		return null
	busy = TRUE
	CHECK_TICK
	if(show_menu)
		ui_interact(user)
	var/atom/movable/result
	try
		result = construct_item(user, TR)
	catch(var/exception/e)
		//Make absolutely sure a bug in construct_item()/check_contents()/del_reqs() can never
		//permanently strand the menu in a "busy" (unresponsive, no-feedback) state again.
		stack_trace("personal_crafting construct_item error: [e]")
		to_chat(user, span_warning("Construction failed, something went wrong."))
		busy = FALSE
		return null
	busy = FALSE
	if(istext(result))
		to_chat(user, span_warning("Construction failed[result]"))
		return null
	if(ismob(user) && isitem(result)) //In case the user is actually possessing a non mob like a machine
		user.put_in_hands(result)
	else
		result.forceMove(user.drop_location())
	if(isstructure(result))
		var/obj/structure/built = result
		built.set_build_owner(user)
	to_chat(user, span_notice("[TR.name] constructed."))
	return result

/datum/component/personal_crafting/ui_act(action, params)
	if(..())
		return
	switch(action)
		if("make")
			craft_recipe(usr, locate(params["recipe"]) in GLOB.crafting_recipes)
		if("toggle_recipes")
			display_craftable_only = !display_craftable_only
			. = TRUE
		if("toggle_compact")
			display_compact = !display_compact
			. = TRUE
		if("open_builder")
			open_build_menu(usr)
			. = TRUE
		if("set_category")
			cur_category = params["category"]
			cur_subcategory = params["subcategory"] || ""
			. = TRUE

/datum/component/personal_crafting/proc/build_recipe_data(datum/crafting_recipe/R)
	var/list/data = list()
	data["name"] = R.name
	data["ref"] = "[REF(R)]"
	var/req_text = ""
	var/tool_text = ""
	var/catalyst_text = ""

	for(var/a in R.reqs)
		//We just need the name, so cheat-typecast to /atom for speed (even tho Reagents are /datum they DO have a "name" var)
		//Also these are typepaths so sadly we can't just do "[a]"
		var/atom/A = a
		req_text += " [R.reqs[A]] [initial(A.name)],"
	req_text = replacetext(req_text,",","",-1)
	if(R.required_int) // S.P.E.C.I.A.L.
		req_text += R.generate_special_req_text()
	data["req_text"] = req_text

	for(var/a in R.chem_catalysts)
		var/atom/A = a //cheat-typecast
		catalyst_text += " [R.chem_catalysts[A]] [initial(A.name)],"
	catalyst_text = replacetext(catalyst_text,",","",-1)
	data["catalyst_text"] = catalyst_text

	for(var/a in R.tools)
		if(ispath(a, /obj/item))
			var/obj/item/b = a
			tool_text += " [initial(b.name)],"
		else
			tool_text += " [a],"
	tool_text = replacetext(tool_text,",","",-1)
	data["tool_text"] = tool_text

	return data

//Mind helpers

/datum/mind/proc/teach_crafting_recipe(R)
	if(!learned_recipes)
		learned_recipes = list()
	learned_recipes |= R
