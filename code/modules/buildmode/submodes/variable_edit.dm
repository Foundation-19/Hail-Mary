/datum/buildmode_mode/varedit
	key = "edit"
	title = "VARIABLE"
	help = "Left click sets it, right click puts it back to normal, middle click takes the value of what you click."
	// Varedit mode
	var/varholder = null
	var/valueholder = null

/datum/buildmode_mode/varedit/Destroy()
	varholder = null
	valueholder = null
	return ..()

/datum/buildmode_mode/varedit/change_settings(client/c)
	if(set_name(f13_ask_text(c, "Enter variable name:", "Name", "name")))
		ask_value(c)

/datum/buildmode_mode/varedit/proc/set_name(name)
	name = trim(name)
	if(!length(name) || !vv_varname_lockcheck(name))
		return FALSE
	if(name != varholder)
		varholder = name
		valueholder = null
	return TRUE

/datum/buildmode_mode/varedit/proc/ask_value(client/c)
	set waitfor = FALSE
	var/list/given = c.vv_get_value()
	if(QDELETED(src) || isnull(given["class"]))
		return
	valueholder = given["value"]
	BM.tell("Value set.")

/datum/buildmode_mode/varedit/proc/has_var(atom/object)
	if(!varholder)
		BM.tell("Say which variable first.", TRUE)
		return FALSE
	if(!(varholder in object.vars))
		BM.tell("[initial(object.name)] has no variable called [varholder].", TRUE)
		return FALSE
	return TRUE

/datum/buildmode_mode/varedit/pick_up(client/c, atom/object)
	if(has_var(object))
		valueholder = object.vars[varholder]
		BM.tell("Took the value from [object].")

/datum/buildmode_mode/varedit/use_on(client/c, atom/object, right)
	if(!has_var(object))
		return
	var/value = right ? initial(object.vars[varholder]) : valueholder
	var/old_value = object.vars[varholder]
	if(object.vv_edit_var(varholder, value) == FALSE)
		BM.tell("[object] doesn't allow that.", TRUE)
		return
	if(!QDELETED(object))
		var/list/done = BM.begin()
		done += list(list("var", isturf(object) ? object : WEAKREF(object), varholder, old_value))
	log_admin("Build Mode: [key_name(c)] modified [object.name]'s [varholder] to [value]")
