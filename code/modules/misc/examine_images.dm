// Profile pictures are uploaded directly from the player's computer (via BYOND's native file upload,
// capped by /client/AllowUpload() in client_procs.dm) and stored as a real /icon, instead of being a
// hotlinked Discord CDN URL. Discord's CDN now requires a signed, expiring query string on every
// attachment link, which broke the old link-based system outright (links either failed validation or
// rendered as broken images, and even "working" links would go stale on their own after a while).
// Storing the actual image server-side means it can never rot, expire, or depend on a 3rd party host.

// Registers the icon with the viewing client's resource cache (if not already cached) and returns the
// name it was registered under, suitable for use in an <img src='...'> tag shown to that client.
// `unique_ref` should uniquely identify the picture's owner (e.g. a mob REF() or a client REF()) so that
// one viewer examining multiple different people doesn't have their cache entries collide/overwrite each
// other, and `revision` should change whenever the picture itself changes so stale cached copies aren't
// shown after an update.
/proc/show_profile_picture(client/viewer, icon/profilePicture, unique_ref, revision)
	if(!viewer || !profilePicture)
		return
	var/rsc_name = "pfp_[unique_ref]_[revision].png"
	viewer << browse_rsc(profilePicture, rsc_name)
	return rsc_name

// Mob definitions!!!
/mob/living/carbon/human
	var/icon/profilePicture
	var/profilePictureRevision = 0 // Bumped whenever profilePicture changes, see show_profile_picture().

/mob/living/carbon/human/verb/SetProfilePic()
	set name = "Set Profile Picture"
	set category = "OOC"

	if(!client)
		return

	if(!f13_open(src, "picture"))
		client.prefs.choose_profile_picture(src)

/mob/living/carbon/human/proc/RemoveProfilePic()
	profilePicture = null
	profilePictureRevision++
	client?.prefs.set_profile_picture(null, src)

// Preference code + saving! The rest of the code is located in preferences.dm where the UI is.
/datum/preferences
	var/icon/profilePicture
	var/profilePictureRevision = 0

/// Asks for a file to use as their picture
/datum/preferences/proc/choose_profile_picture(mob/user)
	var/icon/picture = f13_ask_file(user, "icon", "Upload an image to use as your profile picture. Max size [PROFILE_PICTURE_MAX_DIMENSION]x[PROFILE_PICTURE_MAX_DIMENSION] pixels.[f13_owner(user) ? "" : " Leave the file dialog empty and press OK to remove your current picture instead."]", "Profile picture")
	if(!picture)
		if(profilePicture && !f13_owner(user) && f13_confirm(user, "Do you wish to remove your profile picture?", "Profile picture"))
			set_profile_picture(null, user)
		return
	if(picture.Width() > PROFILE_PICTURE_MAX_DIMENSION || picture.Height() > PROFILE_PICTURE_MAX_DIMENSION)
		to_chat(user, span_warning("That image is too large. Profile pictures can be at most [PROFILE_PICTURE_MAX_DIMENSION]x[PROFILE_PICTURE_MAX_DIMENSION] pixels."))
		return
	set_profile_picture(picture, user)
	to_chat(user, span_notice("Your profile picture has been updated."))

/// Gives the character a picture, or none. Also the one they are playing, if it is the same.
/datum/preferences/proc/set_profile_picture(icon/picture, mob/user)
	profilePicture = picture
	profilePictureRevision++
	save_character()
	var/mob/living/carbon/human/H = user
	if(istype(H) && H.real_name == real_name)
		H.profilePicture = picture
		H.profilePictureRevision = profilePictureRevision


// Moved this to preferences_savefile.dm as we're having issues with overriding the function I think.
// My speculation is that us trying to open the save file multiple times with multiple users is causing a memory overflow on the server end and refusing to open it
// Though surely it would alteast warn us?? IDK. There's no way to debug this live. That's atleast what I think is happening, as it's strange that it works locally, but not server side.

/*
/datum/preferences/load_character(slot)
	. = ..()
	if(!(. == 1))
		return . // There's an error!!

	var/savefile/S = new /savefile(path)
	S.cd = "/character[slot]"

	S["profilePicture"] >> profilePicture

	//profilePicture = sanitize_text(profilePicture) // Its treating it like the text is invalid and is outputting null, best just to remove it for now as it's already sanitised enough...ish. Don't you dare fucking break.

	return 1


/datum/preferences/save_character()
	. = ..()

	if(!(. == TRUE))
		return . // erroooooooooooorrrrrrrrrrr

	var/savefile/S = new /savefile(path)
	if(!S)
		return 0

	S.cd = "/character[default_slot]"

	//Character
	WRITE_FILE(S["profilePicture"], profilePicture)

	return 1
*/


/datum/preferences/process_link(mob/user, list/href_list)
	switch(href_list["task"])
		if("input")
			switch(href_list["preference"])
				if("ProfilePicture")
					if(f13_open(user, "picture"))
						return
					choose_profile_picture(user)

	..()


/datum/preferences/copy_to(mob/living/carbon/human/character, icon_updates = 1, roundstart_checks = TRUE, initial_spawn = FALSE)
	..()
	character.profilePicture = profilePicture
	character.profilePictureRevision = profilePictureRevision
