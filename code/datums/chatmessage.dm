#define CHAT_MESSAGE_SPAWN_TIME		0.2 SECONDS
#define CHAT_MESSAGE_LIFESPAN		5 SECONDS
#define CHAT_MESSAGE_LIFESPAN_MAX	9 SECONDS // The longest a message is held up for, however long it is
#define CHAT_MESSAGE_READ_FREE		40 // Characters that can be read in the base lifespan
#define CHAT_MESSAGE_READ_TIME		0.06 SECONDS // Extra time a message is held up for each character past the free ones
#define CHAT_MESSAGE_EOL_FADE		0.7 SECONDS
#define CHAT_MESSAGE_EXP_DECAY		0.7 // Messages decay at pow(factor, idx in stack)
#define CHAT_MESSAGE_HEIGHT_DECAY	0.9 // Increase message decay based on the height of the message
#define CHAT_MESSAGE_APPROX_LHEIGHT	11 // Approximate height in pixels of an 'average' line, used for height decay
#define CHAT_MESSAGE_MAX_LINES		10 // Lines a stack of messages can reach before the ones pushed past the top fade out at once
#define CHAT_MESSAGE_WIDTH			96 // pixels
#define CHAT_MESSAGE_MAX_LENGTH		110 // characters
#define CHAT_LAYER_Z_STEP			0.0001 // Layer step between messages, so a newer one is drawn over an older one it overlaps
#define CHAT_LAYER_MAX_Z			1000 // Messages before the layer steps wrap back round
#define WXH_TO_HEIGHT(x)			text2num(copytext((x), findtextEx((x), "x") + 1)) // thanks lummox

/**
 * # Chat Message Overlay
 *
 * Datum for generating a message overlay on the map
 *
 * A message is normally drawn over whoever said it. A speaker riding inside something that keeps its riders in view, such
 * as somebody in a vehicle, can't be drawn on the map, so the message is drawn on that host instead: over the speaker's
 * place in it, in one stack shared by everyone aboard so that a crew talking over each other never overlap, labelled
 * with who said it when there is more than one of them, and muffled for listeners shut out of it.
 */
/datum/chatmessage
	/// The visual element of the chat messsage
	var/image/message
	/// The location in which the message is appearing: the speaker, or the host it rides in
	var/atom/message_loc
	/// The client who heard this message
	var/client/owned_by
	/// Contains the scheduled destruction time
	var/scheduled_destruction
	/// Contains the approximate amount of lines for height decay
	var/approx_lines

/**
 * Constructs a chat message overlay
 *
 * Arguments:
 * * text - The text content of the overlay
 * * target - The speaker, whose colour the message takes
 * * owner - The mob that owns this overlay, only this mob will be able to view it
 * * extra_classes - Extra classes to apply to the span that holds the text
 * * lifespan - The lifespan of the message in deciseconds, or null for long enough to read it
 * * host - What the message is drawn on instead of the speaker, such as the vehicle the speaker rides in
 */
/datum/chatmessage/New(text, atom/target, mob/owner, list/extra_classes = list(), lifespan, atom/movable/host)
	. = ..()
	if (!istype(target))
		CRASH("Invalid target given for chatmessage")
	if(QDELETED(owner) || !istype(owner) || !owner.client)
		stack_trace("/datum/chatmessage created with [isnull(owner) ? "null" : "invalid"] mob owner")
		qdel(src)
		return
	INVOKE_ASYNC(src, PROC_REF(generate_image), text, target, owner, extra_classes, lifespan, host)

/datum/chatmessage/Destroy()
	if (owned_by)
		if (owned_by.seen_messages)
			LAZYREMOVEASSOC(owned_by.seen_messages, message_loc, src)
		owned_by.images.Remove(message)
	owned_by = null
	message_loc = null
	message = null
	return ..()

/**
 * Calls qdel on the chatmessage when its parent is deleted, used to register qdel signal
 */
/datum/chatmessage/proc/on_parent_qdel()
	SIGNAL_HANDLER
	qdel(src)

/// How long a message is held up: the base lifespan, and longer for a long one so there is time to read it
/proc/get_chat_message_lifespan(text)
	return min(CHAT_MESSAGE_LIFESPAN + max(0, length_char(text) - CHAT_MESSAGE_READ_FREE) * CHAT_MESSAGE_READ_TIME, CHAT_MESSAGE_LIFESPAN_MAX)

/**
 * Generates a chat message image representation
 *
 * Arguments:
 * * text - The text content of the overlay
 * * target - The speaker, whose colour the message takes
 * * owner - The mob that owns this overlay, only this mob will be able to view it
 * * extra_classes - Extra classes to apply to the span that holds the text
 * * lifespan - The lifespan of the message in deciseconds, or null for long enough to read it
 * * host - What the message is drawn on instead of the speaker
 */
/datum/chatmessage/proc/generate_image(text, atom/target, mob/owner, list/extra_classes, lifespan, atom/movable/host)
	// Register client who owns this message
	owned_by = owner.client
	RegisterSignal(owned_by, COMSIG_PARENT_QDELETING, PROC_REF(on_parent_qdel))

	// Clip message
	var/maxlen = owned_by.prefs.max_chat_length
	if (length_char(text) > maxlen)
		text = copytext_char(text, 1, maxlen + 1) + "..." // BYOND index moment
	if (isnull(lifespan))
		lifespan = get_chat_message_lifespan(text)

	// Calculate target color if not already present
	if (!target.chat_color || target.chat_color_name != target.name)
		if(iscarbon(target))
			var/mob/living/carbon/C = target
			var/chatcolor = C.dna.features["chat_color"]
			if(chatcolor == "whoopsie")
				target.chat_color = colorize_string(target.name)
				target.chat_color_darkened = colorize_string(target.name, 0.85, 0.85)
				target.chat_color_name = target.name
			else
				target.chat_color = "#[chatcolor]"
				target.chat_color_darkened = "#[chatcolor]"
				target.chat_color_name = target.name
		else
			target.chat_color = colorize_string(target.name)
			target.chat_color_darkened = colorize_string(target.name, 0.85, 0.85)
			target.chat_color_name = target.name

	// Get rid of any URL schemes that might cause BYOND to automatically wrap something in an anchor tag
	var/static/regex/url_scheme = new(@"[A-Za-z][A-Za-z0-9+-\.]*:\/\/", "g")
	text = replacetext(text, url_scheme, "")

	// Reject whitespace
	var/static/regex/whitespace = new(@"^\s*$")
	if (whitespace.Find(text))
		qdel(src)
		return

	// Non mobs speakers can be small
	if (!ismob(target))
		extra_classes |= "small"

	// Emphasis only applies to what was said, never to the name or icons put in front of it
	text = owner.say_emphasis(text)

	// A speaker drawn on a host, such as one of a vehicle's crew, is told apart by name, and is heard muffled by a
	// listener with something shut between them
	var/muffled = FALSE
	if (host)
		var/label = host.get_runechat_label(target, owner)
		if (label)
			text = "<b>[label]</b>[extra_classes.Find("emote") ? " " : ": "][text]"
		muffled = host.is_runechat_muffled(target, owner)
		if (muffled)
			extra_classes |= "italics"
			text = "<i>[text]</i>"

	var/list/prefixes

	// Append radio icon if from a virtual speaker
	if (extra_classes.Find("virtual-speaker"))
		var/image/r_icon = image('icons/ui_icons/chat/chat_icons.dmi', icon_state = "radio")
		LAZYADD(prefixes, "\icon[r_icon]")
	else if (extra_classes.Find("emote"))
		var/image/r_icon = image('icons/ui_icons/chat/chat_icons.dmi', icon_state = "emote")
		LAZYADD(prefixes, "\icon[r_icon]")

	if(prefixes)
		text = "[prefixes.Join("&nbsp;")][text]"

	// We dim italicized and muffled text to make it more distinguishable from regular text
	var/tgt_color = (muffled || extra_classes.Find("italics")) ? target.chat_color_darkened : target.chat_color

	// Approximate text height
	// Note we have to replace HTML encoded metacharacters otherwise MeasureText will return a zero height
	// BYOND Bug #2563917
	// Construct text
	var/static/regex/html_metachars = new(@"&[A-Za-z]{1,7};", "g")
	var/complete_text = "<span class='center maptext [extra_classes.Join(" ")]' style='color: [tgt_color]'>[text]</span>"
	var/mheight = WXH_TO_HEIGHT(owned_by?.MeasureText(replacetext(complete_text, html_metachars, "m"), null, CHAT_MESSAGE_WIDTH))
	approx_lines = max(1, mheight / CHAT_MESSAGE_APPROX_LHEIGHT)

	// Translate any existing messages upwards, apply exponential decay factors to timers. Messages pushed past the top of
	// a tall stack, such as a whole crew talking at once, fade out at once.
	message_loc = host || target
	if(!owned_by || QDELETED(message_loc))
		qdel(src)
		return
	RegisterSignal(message_loc, COMSIG_PARENT_QDELETING, PROC_REF(on_parent_qdel))
	if (owned_by.seen_messages)
		var/idx = 1
		var/combined_height = approx_lines
		for(var/msg in owned_by.seen_messages[message_loc])
			var/datum/chatmessage/m = msg
			animate(m.message, pixel_y = m.message.pixel_y + mheight, time = CHAT_MESSAGE_SPAWN_TIME)
			combined_height += m.approx_lines
			var/sched_remaining = m.scheduled_destruction - world.time
			if (sched_remaining > CHAT_MESSAGE_SPAWN_TIME)
				var/remaining_time = (sched_remaining) * (CHAT_MESSAGE_EXP_DECAY ** idx++) * (CHAT_MESSAGE_HEIGHT_DECAY ** combined_height)
				if (combined_height > CHAT_MESSAGE_MAX_LINES)
					remaining_time = CHAT_MESSAGE_SPAWN_TIME
				m.scheduled_destruction = world.time + remaining_time
				addtimer(CALLBACK(m, PROC_REF(end_of_life)), remaining_time, TIMER_UNIQUE|TIMER_OVERRIDE)

	// Build message image. Each message is layered over the last, so where two stacks overlap the newest line reads on top.
	var/static/current_z_idx = 0
	message = image(loc = message_loc, layer = CHAT_LAYER + CHAT_LAYER_Z_STEP * current_z_idx)
	current_z_idx = (current_z_idx + 1) % CHAT_LAYER_MAX_Z
	message.plane = CHAT_PLANE
	message.appearance_flags = APPEARANCE_UI_IGNORE_ALPHA | KEEP_APART
	message.alpha = 0
	var/list/anchor = message_loc.get_runechat_offset(target)
	message.pixel_y = anchor[2]
	message.maptext_width = CHAT_MESSAGE_WIDTH
	message.maptext_height = mheight
	message.maptext_x = anchor[1] - CHAT_MESSAGE_WIDTH * 0.5
	message.maptext = complete_text

	// View the message
	LAZYADDASSOC(owned_by.seen_messages, message_loc, src)
	owned_by.images |= message
	animate(message, alpha = 255, time = CHAT_MESSAGE_SPAWN_TIME)

	// Prepare for destruction
	scheduled_destruction = world.time + (lifespan - CHAT_MESSAGE_EOL_FADE)
	addtimer(CALLBACK(src, PROC_REF(end_of_life)), lifespan - CHAT_MESSAGE_EOL_FADE, TIMER_UNIQUE|TIMER_OVERRIDE)

/**
 * Applies final animations to overlay CHAT_MESSAGE_EOL_FADE deciseconds prior to message deletion
 */
/datum/chatmessage/proc/end_of_life(fadetime = CHAT_MESSAGE_EOL_FADE)
	animate(message, alpha = 0, time = fadetime, flags = ANIMATION_PARALLEL)
	QDEL_IN(src, fadetime)

/**
 * Creates a message overlay at a defined location for a given speaker
 *
 * Arguments:
 * * speaker - The atom who is saying this message
 * * message_language - The language that the message is said in
 * * raw_message - The text content of the message
 * * spans - Additional classes to be added to the message
 */
/mob/proc/create_chat_message(atom/movable/speaker, datum/language/message_language, raw_message, list/spans, runechat_flags = NONE)
	// Ensure the list we are using, if present, is a copy so we don't modify the list provided to us
	spans = spans ? spans.Copy() : list()

	// Check for virtual speakers (aka hearing a message through a radio)
	var/atom/movable/originalSpeaker = speaker
	if (istype(speaker, /atom/movable/virtualspeaker))
		var/atom/movable/virtualspeaker/v = speaker
		speaker = v.source
		spans |= "virtual-speaker"

	// Ignore virtual speaker (most often radio messages) from ourself
	if (originalSpeaker != src && speaker == src)
		return

	// A rider the map can't show is drawn on what they ride in, and what they do there is only seen by those who can see them
	var/atom/movable/host = speaker.get_runechat_host()
	if (host && (runechat_flags & RUNECHAT_VISUAL) && !host.runechat_shows_speaker(speaker, src))
		return

	// Display visual above source
	if(runechat_flags & EMOTE_MESSAGE)
		new /datum/chatmessage(raw_message, speaker, src, list("emote", "italics"), null, host)
	else
		new /datum/chatmessage(lang_treat(speaker, message_language, raw_message, spans, null, TRUE), speaker, src, spans, null, host)

//Hosts: what a message is drawn on, where on it, and how it reads to each listener

/// Where on this a runechat message from the speaker sits, as list(x, y) in pixels from the corner the atom is drawn
/// from: the middle of the bottom line of the text
/atom/proc/get_runechat_offset(atom/movable/speaker)
	return list(world.icon_size * 0.5, world.icon_size * 0.95)

/atom/movable/get_runechat_offset(atom/movable/speaker)
	return list(bound_width * 0.5, bound_height * 0.95)

/// What this atom's runechat is drawn on instead of itself, or null to draw it on itself as usual: whatever it rides in, if
/// that keeps its riders in view
/atom/movable/proc/get_runechat_host()
	RETURN_TYPE(/atom/movable)
	var/atom/movable/holder = loc
	if (ismovable(holder) && holder.hosts_runechat_of(src))
		return holder
	return null

/// Whether something inside this has its runechat drawn on this
/atom/movable/proc/hosts_runechat_of(atom/movable/speaker)
	return FALSE

/// The name a message from a speaker hosted here is labelled with for the viewer, or null for none
/atom/movable/proc/get_runechat_label(atom/movable/speaker, mob/viewer)
	return null

/// Whether a speaker hosted here is heard muffled by the viewer
/atom/movable/proc/is_runechat_muffled(atom/movable/speaker, mob/viewer)
	return FALSE

/// Whether the viewer can see a speaker hosted here, for what the speaker does rather than says
/atom/movable/proc/runechat_shows_speaker(atom/movable/speaker, mob/viewer)
	return TRUE

// Tweak these defines to change the available color ranges
#define CM_COLOR_SAT_MIN	0.6
#define CM_COLOR_SAT_MAX	0.7
#define CM_COLOR_LUM_MIN	0.65
#define CM_COLOR_LUM_MAX	0.75

/**
 * Gets a color for a name, will return the same color for a given string consistently within a round.atom
 *
 * Note that this proc aims to produce pastel-ish colors using the HSL colorspace. These seem to be favorable for displaying on the map.
 *
 * Arguments:
 * * name - The name to generate a color for
 * * sat_shift - A value between 0 and 1 that will be multiplied against the saturation
 * * lum_shift - A value between 0 and 1 that will be multiplied against the luminescence
 */
/datum/chatmessage/proc/colorize_string(name, sat_shift = 1, lum_shift = 1)
	// seed to help randomness
	var/static/rseed = rand(1,26)

	// get hsl using the selected 6 characters of the md5 hash
	var/hash = copytext(md5(name + GLOB.round_id), rseed, rseed + 6)
	var/h = hex2num(copytext(hash, 1, 3)) * (360 / 255)
	var/s = (hex2num(copytext(hash, 3, 5)) >> 2) * ((CM_COLOR_SAT_MAX - CM_COLOR_SAT_MIN) / 63) + CM_COLOR_SAT_MIN
	var/l = (hex2num(copytext(hash, 5, 7)) >> 2) * ((CM_COLOR_LUM_MAX - CM_COLOR_LUM_MIN) / 63) + CM_COLOR_LUM_MIN

	// adjust for shifts
	s *= clamp(sat_shift, 0, 1)
	l *= clamp(lum_shift, 0, 1)

	// convert to rgb
	var/h_int = round(h/60) // mapping each section of H to 60 degree sections
	var/c = (1 - abs(2 * l - 1)) * s
	var/x = c * (1 - abs((h / 60) % 2 - 1))
	var/m = l - c * 0.5
	x = (x + m) * 255
	c = (c + m) * 255
	m *= 255
	switch(h_int)
		if(0)
			return "#[num2hex(c, 2)][num2hex(x, 2)][num2hex(m, 2)]"
		if(1)
			return "#[num2hex(x, 2)][num2hex(c, 2)][num2hex(m, 2)]"
		if(2)
			return "#[num2hex(m, 2)][num2hex(c, 2)][num2hex(x, 2)]"
		if(3)
			return "#[num2hex(m, 2)][num2hex(x, 2)][num2hex(c, 2)]"
		if(4)
			return "#[num2hex(x, 2)][num2hex(m, 2)][num2hex(c, 2)]"
		if(5)
			return "#[num2hex(c, 2)][num2hex(m, 2)][num2hex(x, 2)]"
