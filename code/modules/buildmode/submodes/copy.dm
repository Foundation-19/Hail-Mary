/datum/buildmode_mode/copy
	key = "copy"
	title = "COPY"
	help = "Right click what to copy, left click where it goes."
	right_picks = TRUE
	var/datum/weakref/stored

/datum/buildmode_mode/copy/Destroy()
	stored = null
	return ..()

/datum/buildmode_mode/copy/pick_up(client/c, atom/object)
	if(!isobj(object) && !ismob(object))
		BM.tell("Only things and creatures can be copied.", TRUE)
		return
	stored = WEAKREF(object)
	BM.tell("Copying [object] from now on.")

/datum/buildmode_mode/copy/use_on(client/c, atom/object, right)
	var/turf/T = get_turf(object)
	var/atom/movable/original = stored?.resolve()
	if(!original)
		BM.tell(stored ? "What you were copying is gone." : "Right click what to copy first.", TRUE)
		return
	if(!T)
		return
	var/atom/movable/made = DuplicateObject(original, perfectcopy = TRUE, sameloc = FALSE, newloc = T)
	if(made)
		if(BM.build_dir)
			made.setDir(BM.build_dir)
		BM.note_made(made, BM.begin())
	log_admin("Build Mode: [key_name(c)] copied [original] to [AREACOORD(T)]")
