/obj/vehicle/sealed
	enclosed = TRUE // you're in a sealed vehicle dont get dinked idiot
	var/enter_delay = 20
	/// How long somebody loaded against their will needs to force their way out
	var/escape_delay = 60
	/// How long it takes to haul somebody out from the outside
	var/extract_delay = 30
	/// Set while somebody is being loaded against their will, so they are never handed a seat that controls anything
	var/mob/loading_mob
	var/explodes_on_destroy = TRUE
	flags_1 = BLOCK_FACE_ATOM_1

/obj/vehicle/sealed/generate_actions()
	. = ..()
	initialize_passenger_action_type(/datum/action/vehicle/sealed/climb_out)

/obj/vehicle/sealed/generate_action_type()
	var/datum/action/vehicle/sealed/E = ..()
	. = E
	if(istype(E))
		E.vehicle_entered_target = src

/obj/vehicle/sealed/MouseDrop_T(atom/dropping, mob/M)
	if(!istype(dropping) || !istype(M))
		return ..()
	if(M == dropping)
		mob_try_enter(M)
	else if(isliving(dropping))
		mob_try_load(dropping, M)
	return ..()

/// Why this mob cannot get in right now, or null if it can. user is whoever is doing the work, which is M when boarding alone.
/obj/vehicle/sealed/proc/get_enter_blocker(mob/M, mob/user)
	if(QDELETED(src))
		return "[src] is wrecked."
	if(is_occupant(M))
		return "[M] is already inside."
	if(user.incapacitated())
		return "You can't do that right now."
	if(M.buckled)
		return "[M] can't get in while buckled."
	if(M.has_buckled_mobs())
		return "[M] can't get in with other creatures attached."
	if(occupant_amount() >= max_occupants)
		return "[src] is full."

/obj/vehicle/sealed/proc/mob_try_enter(mob/M)
	if(!istype(M))
		return FALSE
	var/blocker = get_enter_blocker(M, M)
	if(blocker)
		to_chat(M, span_warning(blocker))
		return FALSE
	if(!do_after(M, get_enter_delay(M), FALSE, src, TRUE))
		return FALSE
	blocker = get_enter_blocker(M, M)
	if(blocker)
		to_chat(M, span_warning(blocker))
		return FALSE
	mob_enter(M)
	return TRUE

/// Same as get_enter_blocker, but judged for somebody who would be loaded as cargo and so can never take a controlling seat.
/obj/vehicle/sealed/proc/get_load_blocker(mob/target, mob/user)
	loading_mob = target
	. = get_enter_blocker(target, user)
	loading_mob = null

/// Puts somebody who did not climb in by themselves into the vehicle. They must be helpless or held in an aggressive grab, and will have to resist to get out.
/obj/vehicle/sealed/proc/mob_try_load(mob/living/target, mob/user)
	if(!istype(user) || !istype(target) || target == user || is_occupant(user))
		return FALSE
	var/grabbed = target.pulledby == user && user.grab_state >= GRAB_AGGRESSIVE
	if(!grabbed && !target.incapacitated())
		to_chat(user, span_warning("[target] has to climb in alone, or you need a firm grip on [target.p_them()]."))
		return FALSE
	var/blocker = get_load_blocker(target, user)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	user.visible_message(span_warning("[user] starts loading [target] into [src]."), span_notice("You start loading [target] into [src]."))
	if(!do_after(user, get_enter_delay(target) * 1.5, FALSE, src, TRUE))
		return FALSE
	if(QDELETED(target) || !target.Adjacent(src) || get_load_blocker(target, user))
		to_chat(user, span_warning("You can't get [target] into [src] after all."))
		return FALSE
	if(user.pulling == target)
		user.stop_pulling()
	loading_mob = target
	var/loaded = mob_enter(target, TRUE)
	loading_mob = null
	if(!loaded)
		to_chat(user, span_warning("There is no room for [target] in [src]."))
		return FALSE
	add_control_flags(target, VEHICLE_CONTROL_KIDNAPPED)
	user.visible_message(span_warning("[user] loads [target] into [src]."), span_notice("You load [target] into [src]."))
	return TRUE

/// Lets somebody on the outside choose an occupant and haul them out.
/obj/vehicle/sealed/proc/pull_out_occupant(mob/user)
	if(is_occupant(user) || user.incapacitated() || !length(occupants))
		return FALSE
	var/mob/target
	if(length(occupants) == 1)
		target = occupants[1]
	else
		var/list/options = list()
		for(var/mob/rider as anything in occupants)
			options["[rider]"] = rider
		var/choice = input(user, "Who do you want to pull out?", "Pull out") as null|anything in options
		target = options[choice]
	if(!target || !user.Adjacent(src))
		return FALSE
	return mob_try_extract(target, user)

/obj/vehicle/sealed/proc/mob_try_extract(mob/target, mob/user)
	if(!is_occupant(target) || is_occupant(user))
		return FALSE
	var/blocker = get_exit_blocker(target)
	if(blocker)
		to_chat(user, span_warning(blocker))
		return FALSE
	user.visible_message(span_warning("[user] starts pulling [target] out of [src]."), span_notice("You start pulling [target] out of [src]."))
	if(!do_after(user, extract_delay, FALSE, src, TRUE) || !is_occupant(target))
		return FALSE
	if(!mob_exit(target, TRUE))
		return FALSE
	user.visible_message(span_warning("[user] pulls [target] out of [src]."), span_notice("You pull [target] out of [src]."))
	return TRUE

/obj/vehicle/sealed/attack_hand(mob/user)
	if(user.a_intent == INTENT_GRAB && !is_occupant(user) && length(occupants))
		pull_out_occupant(user)
		return TRUE
	return ..()

/// Resisting is how anybody gets out of a vehicle without the climb out button, including people who were loaded against their will.
/obj/vehicle/sealed/container_resist(mob/living/user)
	mob_try_exit(user, user)

/// Whoever leaves the vehicle by any means other than mob_exit() still has to be forgotten by it.
/obj/vehicle/sealed/Exited(atom/movable/gone, atom/newloc)
	. = ..()
	if(occupants && ismob(gone) && !isnull(occupants[gone]))
		remove_occupant(gone)

/obj/vehicle/sealed/proc/get_enter_delay(mob/M)
	return enter_delay

/obj/vehicle/sealed/proc/mob_enter(mob/M, silent = FALSE)
	if(!istype(M) || is_occupant(M))
		return FALSE
	if(!silent)
		M.visible_message(span_notice("[M] climbs into \the [src]!"))
	M.stop_pulling()
	M.forceMove(src)
	add_occupant(M)
	return TRUE

/// Why this mob cannot get out right now, or null if it can
/obj/vehicle/sealed/proc/get_exit_blocker(mob/M)
	return null

/obj/vehicle/sealed/proc/mob_try_exit(mob/M, mob/user, silent = FALSE, randomstep = FALSE)
	if(!is_occupant(M))
		return FALSE
	var/blocker = get_exit_blocker(M)
	if(blocker)
		if(user)
			to_chat(user, span_warning(blocker))
		return FALSE
	if(M == user && (occupants[M] & VEHICLE_CONTROL_KIDNAPPED))
		to_chat(user, span_notice("You start forcing your way out of [src]..."))
		if(!do_after(user, escape_delay, FALSE, src, TRUE) || !is_occupant(M))
			return FALSE
	return mob_exit(M, silent, randomstep)

/obj/vehicle/sealed/proc/mob_exit(mob/M, silent = FALSE, randomstep = FALSE)
	if(!istype(M))
		return FALSE
	remove_occupant(M)
	M.forceMove(exit_location(M))
	if(randomstep)
		var/turf/target_turf = get_step(exit_location(M), pick(GLOB.cardinals))
		M.throw_at(target_turf, 5, 10)

	if(!silent)
		M.visible_message(span_notice("[M] drops out of \the [src]!"))
	return TRUE

/obj/vehicle/sealed/proc/exit_location(M)
	return drop_location()

/obj/vehicle/sealed/attackby(obj/item/I, mob/user, params)
	if(key_type && !is_key(inserted_key) && is_key(I))
		if(user.transferItemToLoc(I, src))
			to_chat(user, span_notice("You insert [I] into [src]."))
			if(inserted_key)	//just in case there's an invalid key
				inserted_key.forceMove(drop_location())
			inserted_key = I
		else
			to_chat(user, span_notice("[I] seems to be stuck to your hand!"))
		return
	return ..()

/obj/vehicle/sealed/proc/remove_key(mob/user)
	if(!inserted_key)
		to_chat(user, span_notice("There is no key in [src]!"))
		return
	if(!is_occupant(user) || !(occupants[user] & VEHICLE_CONTROL_DRIVE))
		to_chat(user, span_notice("You must be driving [src] to remove [src]'s key!"))
		return
	to_chat(user, span_notice("You remove [inserted_key] from [src]."))
	inserted_key.forceMove(drop_location())
	user.put_in_hands(inserted_key)
	inserted_key = null

/obj/vehicle/sealed/Destroy()
	DumpMobs()
	if(explodes_on_destroy)
		explosion(loc, 0, 1, 2, 3, 0)
	return ..()

/obj/vehicle/sealed/proc/DumpMobs(randomstep = TRUE)
	for(var/i in occupants)
		mob_exit(i, null, randomstep)
		if(iscarbon(i))
			var/mob/living/carbon/Carbon = i
			Carbon.DefaultCombatKnockdown(40)

/obj/vehicle/sealed/proc/DumpSpecificMobs(flag, randomstep = TRUE)
	for(var/i in occupants)
		if((occupants[i] & flag))
			mob_exit(i, null, randomstep)
			if(iscarbon(i))
				var/mob/living/carbon/C = i
				C.DefaultCombatKnockdown(40)


/obj/vehicle/sealed/AllowDrop()
	return FALSE

/obj/vehicle/sealed/setDir(newdir)
	. = ..()
	for(var/k in occupants)
		var/mob/M = k
		M.setDir(newdir)

//Runechat: the crew can't be drawn on the map, so what they say is drawn over the vehicle, in one stack shared by the whole
//crew. With more than one aboard each line is labelled with who said it, as far as the listener can tell. A cabin shut all
//round keeps talk in and out (get_speech_barrier), so a listener on the other side of it only hears shouts, muffled.

/obj/vehicle/sealed/hosts_runechat_of(atom/movable/speaker)
	return ismob(speaker) && is_occupant(speaker)

/// Whether the cabin is shut all round, so talk inside can't be heard out of it, nor talk outside in it. A shout gets through muffled.
/obj/vehicle/sealed/proc/muffles_speech()
	return enclosed

/obj/vehicle/sealed/runechat_shows_speaker(atom/movable/speaker, mob/viewer)
	return !enclosed || isobserver(viewer) || is_occupant(viewer)

/obj/vehicle/sealed/is_runechat_muffled(atom/movable/speaker, mob/viewer)
	return muffles_speech() && !isobserver(viewer) && !is_occupant(viewer)

/// The shut vehicle cabin that stands between a speaker and a listener, or null if they can hear each other plainly: both
/// in the same place, or neither shut in
/proc/get_speech_barrier(atom/movable/speaker, atom/movable/listener)
	if(!istype(speaker) || !istype(listener) || speaker.loc == listener.loc || isobserver(listener))
		return null
	for(var/obj/vehicle/sealed/shell in list(speaker.loc, listener.loc))
		if(shell.muffles_speech())
			return shell
	return null

/// Labelled by the name the listener knows the speaker by: their face if the listener can see them, or else a voice they
/// have made a note of. A voice they don't know comes out of the vehicle unlabelled.
/obj/vehicle/sealed/get_runechat_label(atom/movable/speaker, mob/viewer)
	if(length(occupants) < 2)
		return null
	if(!isliving(speaker))
		return "[speaker]"
	var/mob/living/rider = speaker
	if(runechat_shows_speaker(speaker, viewer))
		return rider.get_display_name(viewer)
	if(isliving(viewer))
		var/mob/living/listener = viewer
		return listener.knows_voice(rider)
	return null
