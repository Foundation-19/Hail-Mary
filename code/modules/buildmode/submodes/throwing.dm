/datum/buildmode_mode/throwing
	key = "throw"
	title = "THROW"
	help = "Right click what to throw, left click where to."
	right_picks = TRUE
	var/datum/weakref/thrown

/datum/buildmode_mode/throwing/Destroy()
	thrown = null
	return ..()

/datum/buildmode_mode/throwing/pick_up(client/c, atom/object)
	if(!isobj(object) && !ismob(object))
		BM.tell("Only things and creatures can be thrown.", TRUE)
		return
	thrown = WEAKREF(object)
	BM.tell("Throwing [object] from now on.")

/datum/buildmode_mode/throwing/use_on(client/c, atom/object, right)
	var/atom/movable/thing = thrown?.resolve()
	if(!thing)
		BM.tell(thrown ? "What you were throwing is gone." : "Right click what to throw first.", TRUE)
		return
	thing.throw_at(object, 10, 1, c.mob)
	log_admin("Build Mode: [key_name(c)] threw [thing] at [object] ([AREACOORD(object)])")
