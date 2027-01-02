// The console below the title screen, for whoever isn't in the round yet, and the windows its keys open. The page is
// html/f13_lobby.html. It says what is in the way of joining, and lights the key that does something about it.
#ifdef F13_HUD_V13

/// How long the jobs someone can have are good for. Finding out takes a while.
#define F13_JOBS_KEPT (5 SECONDS)
#define F13_WIKI "https://sites.google.com/view/f13mechanisediron/menu?authuser=0"

/datum/f13_terminal
	/// Whether the window was last laid out for the title screen
	var/in_lobby = FALSE
	/// Whether the console's page is loaded, and what it was told last
	var/lobby_ready = FALSE
	/// The title picture, in the size that fills their map
	var/image/title
	/// Where they were when it was fitted. Who connects during startup is put in the lobby later.
	var/atom/title_from
	var/last_lobby
	/// The polls that are running, as lists with their id, question, type, max, ends and answered. Null until they were looked up.
	var/list/polls
	var/finding_polls = FALSE

/// How much of what has to be cut off the height of a title picture goes from its top. What it is about is usually up there.
#define F13_TITLE_TOP 0.2

/**
 * How to draw a picture so that it fills a space, whatever shape either of them is. Returns its scale, and the pixels that its left
 * and bottom side have to move to be drawn there when it is scaled from its middle.
 *
 * * space - left, bottom, width and height
 */
/proc/f13_fill(width, height, list/space)
	var/scale = max((space[3] + 2) / width, (space[4] + 2) / height) // a pixel over each edge, so rounding leaves no gap
	var/left = space[1] - (width * scale - space[3]) / 2
	var/bottom = space[2] - (height * scale - space[4]) * (1 - F13_TITLE_TOP)
	return list(scale, left + width * (scale - 1) / 2, bottom + height * (scale - 1) / 2)

/// Draws the title picture over its turf in the size that fills this player's map
/datum/f13_terminal/proc/fit_title()
	if(!owner)
		return
	var/turf/wall = SStitle.splash_turf
	var/turf/middle = get_turf(owner.mob)
	title_from = owner.mob?.loc
	if(!in_lobby || !SStitle.size || !wall || wall.z != middle?.z)
		if(title)
			owner.images -= title
			title = null
		return
	if(!title)
		title = image(wall.icon, wall, "", wall.layer)
		title.plane = wall.plane
		title.override = TRUE
	title.icon = wall.icon
	var/list/size = getviewsize(owner.view)
	var/list/fit = f13_fill(SStitle.size[1], SStitle.size[2], list(
		(middle.x - round(size[1] / 2) - wall.x) * world.icon_size + trim[1],
		(middle.y - round(size[2] / 2) - wall.y) * world.icon_size + trim[2],
		size[1] * world.icon_size - trim[1] * 2,
		size[2] * world.icon_size - trim[2] * 2))
	title.transform = matrix(fit[1], 0, fit[2], 0, fit[1], fit[3])
	owner.images |= title

#undef F13_TITLE_TOP

/// How many are playing, which is counted for everyone in the lobby at once
/proc/f13_playing()
	var/static/count = 0
	var/static/good_until = 0
	if(world.time >= good_until)
		good_until = world.time + 5 SECONDS
		count = living_player_count()
	return count

/// Shows what someone who just came to the lobby should see
/datum/f13_terminal/proc/enter_lobby()
	var/mob/dead/new_player/player = owner?.mob
	if(!istype(player))
		return
	if(lobby_ready)
		player << browse(null, "window=playersetup")
		player << browse(null, "window=rules_panel")
	if(terminal_ready)
		if(owner.interviewee)
			open_window(/datum/f13_window/interview)
		else if(!owner.prefs?.rules_accepted)
			open_window(/datum/f13_window/rules)
	send_lobby()
	if(isnull(polls) && !finding_polls)
		INVOKE_ASYNC(src, PROC_REF(find_polls))

/datum/f13_terminal/proc/send_lobby()
	if(!lobby_ready || !isnewplayer(owner?.mob))
		return
	var/json = json_encode(lobby_state())
	if(json == last_lobby)
		return
	last_lobby = json
	owner << output(url_encode(json), "mapwindow.f13_lobby:f13state")

/// What the console says. Each of the keys is 0 if it does nothing, and 2 if it is what they should press.
/datum/f13_terminal/proc/lobby_state()
	var/mob/dead/new_player/player = owner.mob
	var/datum/preferences/prefs = owner.prefs
	var/state = SSticker.current_state
	var/list/keys = list("character" = 1, "observe" = (state >= GAME_STATE_PREGAME) ? 1 : 0, "rules" = 1, "wiki" = 1, "polls" = 0)
	. = list(
		"name" = prefs?.be_random_name ? "WANDERER" : (uppertext(prefs?.real_name) || "WANDERER"),
		"round" = (state == GAME_STATE_PLAYING) ? "ROUND [f13_clock(world.time - SSticker.round_start_time)]" : "",
		"note" = SSmapping.config?.map_name,
		"tone" = "",
		"crowd" = "[f13_playing()] PLAYING \u00b7 [length(GLOB.clients)] ON",
		"keys" = keys,
	)
	if(owner.interviewee)
		.["note"] = "An interview comes first on this server"
		.["tone"] = "warn"
		.["join"] = list("INTERVIEW", "", TRUE)
		for(var/key in keys - "wiki")
			keys[key] = 0
		return
	for(var/list/poll as anything in polls)
		keys["polls"] = max(keys["polls"], poll["answered"] ? 1 : 2)

	var/list/join = join_key(player)
	.["join"] = join
	if(length(join) > 3) // why it is like that
		.["note"] = join[4]
		.["tone"] = join[5]
		join.Cut(4)
	var/obstacle = lobby_obstacle(player, prefs)
	if(obstacle)
		.["note"] = obstacle[1]
		.["tone"] = "warn"
		keys[obstacle[2]] = 2
		if(join[3])
			join[2] = "[uppertext(obstacle[2])] FIRST"

/// What they have to do before they can play, as a list of how to say that and the key for it. Null if there is nothing.
/datum/f13_terminal/proc/lobby_obstacle(mob/dead/new_player/player, datum/preferences/prefs)
	if(!prefs?.rules_accepted)
		return list("Read and accept the rules to play", "rules")
	var/written = length_char(prefs.features["flavor_text"])
	if(written < MIN_FLAVOR_LEN)
		return list("Flavor text is too short: [written] of [MIN_FLAVOR_LEN] characters", "character")
	if(player.is_name_taken(prefs))
		return list("Someone is already playing by this name", "character")

/// What is on the key to join: two lines and whether it does something. May have a note for the screen and the tone of it as well.
/datum/f13_terminal/proc/join_key(mob/dead/new_player/player)
	switch(SSticker.current_state)
		if(GAME_STATE_STARTUP, GAME_STATE_PREGAME)
			var/left = SSticker.GetTimeLeft()
			if(left < 0)
				return list("STANDBY", "START DELAYED", FALSE)
			return left ? list("STARTS IN", f13_clock(left, TRUE), FALSE) : list("STANDBY", "STARTING", FALSE)
		if(GAME_STATE_SETTING_UP)
			return list("STANDBY", "STARTING", FALSE)
		if(GAME_STATE_FINISHED)
			return list("ROUND OVER", "", FALSE, "The next round starts soon", "")
	if(!GLOB.enter_allowed || SSticker.late_join_disabled)
		return list("LOCKED", "", FALSE, "Joining was turned off for now", "bad")
	var/place = SSticker.queued_players.Find(player)
	if(place)
		if(place == 1 && player.is_their_turn())
			return list("JOIN", "YOUR TURN", TRUE, "There is room for you now", "good")
		return list("IN LINE", "NUMBER [place]", FALSE, "The server is full. You'll hear it when there is room", "warn")
	if(player.has_to_queue())
		return list("JOIN", "GET IN LINE", TRUE, "The server is full", "warn")
	return list("JOIN", "", TRUE)

/// A time as h:mm, or as m:ss
/proc/f13_clock(time, seconds = FALSE)
	time = round(time / (seconds ? 1 SECONDS : 1 MINUTES))
	return "[round(time / 60)]:[add_leading("[time % 60]", 2, "0")]"

/// A key of the console was pressed
/datum/f13_terminal/proc/press_lobby(what)
	var/mob/dead/new_player/player = owner.mob
	if(!istype(player) || player.spawning)
		return
	if(what == "wiki")
		owner << link(F13_WIKI)
		return
	if(owner.interviewee)
		if(what == "join")
			open_window(/datum/f13_window/interview)
		return
	if(what == "polls")
		open_window(/datum/f13_window/polls)
		return
	if(what == "rules" || !owner.prefs?.rules_accepted)
		open_window(/datum/f13_window/rules)
		return
	switch(what)
		if("character")
			owner.prefs.ShowChoices(player)
		if("observe")
			if(SSticker.current_state >= GAME_STATE_PREGAME)
				agreed_until = world.time + 3 SECONDS // the key asked already
				INVOKE_ASYNC(player, TYPE_PROC_REF(/mob/dead/new_player, make_me_an_observer))
		if("join")
			if(lobby_obstacle(player, owner.prefs))
				owner.prefs.current_tab = APPEARANCE_TAB
				owner.prefs.ShowChoices(player)
			else
				player.try_join(called = length(SSticker.queued_players) && player.is_their_turn())
	send_lobby()

// ---------------------------------------------------------------- joining

/datum/f13_window/join
	title = "JOIN"
	search = "Look for a job"
	big = TRUE
	/// Lists of the name of a group and the jobs in it that they can have or could work towards, and until when that is right
	var/list/jobs
	var/jobs_until = 0
	/// The jobs that are unfolded
	var/list/shown = list()

/datum/f13_window/join/usable()
	return isnewplayer(terminal.owner.mob) && SSticker.IsRoundInProgress()

/datum/f13_window/join/proc/find_jobs(mob/dead/new_player/player)
	jobs = list()
	jobs_until = world.time + F13_JOBS_KEPT
	for(var/category in GLOB.position_categories)
		var/list/group = list()
		for(var/title in GLOB.position_categories[category]["jobs"])
			var/datum/job/job = SSjob.name_occupations[title]
			if(!job || (job.faction && (job.faction in SSjob.disabled_factions)))
				continue
			var/obstacle = player.IsJobUnavailable(job.title, TRUE)
			if(obstacle == JOB_AVAILABLE)
				group[job.title] = null
			else if(obstacle == JOB_UNAVAILABLE_PLAYTIME)
				group[job.title] = player.playtime_needed(job)
		if(length(group))
			jobs += list(list(category, group))

/datum/f13_window/join/build()
	if(!jobs || world.time >= jobs_until)
		find_jobs(terminal.owner.mob)
	var/searching = length(terminal.query)
	if(!searching)
		card("round")
		put(f13_item("Round time", color = F13_DIM, right = f13_clock(world.time - SSticker.round_start_time)))
		if(SSshuttle.emergency?.mode == SHUTTLE_ESCAPE)
			say("The area has been evacuated.", F13_BADC)
		else if(SSshuttle.emergency?.mode == SHUTTLE_CALL && !SSshuttle.canRecall())
			say("The area is being evacuated.", F13_BADC)
	var/found = FALSE
	for(var/list/group as anything in jobs)
		var/list/rows = list()
		var/open_jobs = 0
		for(var/title in group[2])
			if(!isnull(group[2][title]))
				if(sought("[title] [group[1]]"))
					rows += title
				continue
			open_jobs++
			if(sought("[title] [group[1]]"))
				rows.Insert(open_jobs, title) // what they can have goes first
		if(!length(rows))
			continue
		found = TRUE
		if(!card("jobs/[group[1]]", uppertext(group[1]), open_jobs ? "[open_jobs] open" : "locked", open_jobs > 0))
			continue
		for(var/title in rows)
			put_job(SSjob.name_occupations[title], group[2][title])
	if(!found)
		card("none")
		say(searching ? "No job is called that." : "There is nothing you can join as right now.")

/// * needed - what it takes to unlock it, see playtime_needed()
/datum/f13_window/join/proc/put_job(datum/job/job, list/needed)
	var/list/item = f13_item(job.title, "about", job.title)
	if(islist(needed))
		item["color"] = F13_OFF
		item["right"] = "LOCKED"
	else
		if(job.title in GLOB.command_positions)
			item["color"] = F13_AMBER
		item["right"] = (job.total_positions == -1) ? "[job.current_positions] in" : "[job.current_positions]/[job.total_positions]"
		item["chips"] = list(f13_item("JOIN", "job", job.title))
	item["on"] = (job.title in shown)
	put(item)
	if(!(job.title in shown))
		return
	for(var/list/need as anything in needed)
		var/list/bar = f13_item(need[1], color = F13_DIM, right = "[get_exp_format(need[2])] of [get_exp_format(need[3])]")
		bar["bar"] = clamp(round(need[2] / max(need[3], 1) * 100), 0, 100)
		bar["sub"] = TRUE
		put(bar)
	var/list/facts = list(job.description, job.supervisors && "You answer to [job.supervisors].", job.enforces, job.forbids)
	for(var/i in 1 to length(facts))
		if(length(facts[i]))
			tell(facts[i], i > 2 ? F13_AMBER : F13_DIM)
	if(!length(needed) && !length(job.description) && !length(job.supervisors) && !length(job.enforces) && !length(job.forbids))
		tell("Nobody wrote anything about this one.")

/// say(), as part of the line above it
/datum/f13_window/join/proc/tell(text, color = F13_DIM)
	var/list/item = f13_item(text, color = color)
	item["note"] = TRUE
	item["sub"] = TRUE
	put(item)

/datum/f13_window/join/act(action, arg, params, text)
	switch(action)
		if("about")
			shown ^= arg
		if("job")
			INVOKE_ASYNC(terminal.owner.mob, TYPE_PROC_REF(/mob/dead/new_player, take_job), arg)
			jobs_until = 0
		else
			return FALSE
	return TRUE

// ---------------------------------------------------------------- the rules

/datum/f13_window/rules
	title = "RULES"
	/// The numbers of the ones they ticked
	var/list/ticked = list()

/// Whether they still have to agree to them
/datum/f13_window/rules/proc/accepting()
	return isnewplayer(terminal.owner.mob) && !terminal.owner.prefs?.rules_accepted

/datum/f13_window/rules/build()
	var/accepting = accepting()
	var/list/rules = server_rules()
	card("rules", accepting ? "TICK EACH RULE TO PLAY" : "SERVER RULES", accepting ? "[length(ticked)]/[length(rules)]" : null)
	for(var/i in 1 to length(rules))
		var/list/rule = rules[i]
		var/list/item = f13_item("[i]. [html_encode(rule[1])]", accepting ? "tick" : null, i)
		item["note"] = TRUE
		if(accepting)
			item["sw"] = (i in ticked)
		put(item)
		for(var/line in rule.Copy(2))
			item = f13_item(html_encode(line), color = F13_DIM)
			item["note"] = TRUE
			item["sub"] = TRUE
			put(item)
	card("rulings", "FOR THE TIME BEING")
	for(var/line in server_rulings())
		say(html_encode(line), F13_AMBER)
	if(accepting)
		card("accept")
		if(length(ticked) >= length(rules))
			buttons("", list(f13_item("I ACCEPT", "accept")))
		else
			say("[length(rules) - length(ticked)] left to tick.")

/datum/f13_window/rules/act(action, arg, params, text)
	switch(action)
		if("tick")
			ticked ^= arg
		if("accept")
			if(accepting() && length(ticked) >= length(server_rules()))
				var/datum/f13_terminal/where = terminal
				var/mob/dead/new_player/player = terminal.owner.mob
				player.accept_rules()
				where.close_window(src)
		else
			return FALSE
	return TRUE

// ---------------------------------------------------------------- polls

/// Looks up the polls that are running
/datum/f13_terminal/proc/find_polls()
	if(finding_polls || IsGuestKey(owner.key) || !SSdbcore.IsConnected())
		return
	finding_polls = TRUE
	var/datum/db_query/query = SSdbcore.NewQuery({"
		SELECT q.id, q.question, q.polltype, q.multiplechoiceoptions, DATE_FORMAT(q.endtime, '%e %b'),
			EXISTS(SELECT 1 FROM [format_table_name("poll_vote")] v WHERE v.pollid = q.id AND v.ckey = :ckey)
			OR EXISTS(SELECT 1 FROM [format_table_name("poll_textreply")] t WHERE t.pollid = q.id AND t.ckey = :ckey)
		FROM [format_table_name("poll_question")] q
		WHERE Now() BETWEEN q.starttime AND q.endtime AND (q.adminonly = 0 OR :isadmin = 1)
		ORDER BY q.endtime
	"}, list("ckey" = owner.ckey, "isadmin" = owner.holder ? 1 : 0))
	var/list/found = list()
	if(query.Execute(async = TRUE))
		while(query.NextRow(async = TRUE))
			found += list(list(
				"id" = text2num(query.item[1]),
				"question" = query.item[2],
				"type" = query.item[3],
				"max" = text2num(query.item[4]),
				"ends" = query.item[5],
				"answered" = text2num(query.item[6]),
			))
	qdel(query)
	finding_polls = FALSE
	if(QDELETED(src) || !owner)
		return
	polls = found
	send_lobby()
	send()

/datum/f13_window/polls
	title = "POLLS"
	/// What can be picked in the poll that is shown, as lists of an id, the text, the lowest and highest rating and what those mean.
	/// Null until it was looked up.
	var/list/options
	/// The poll that is being looked up, or answered
	var/busy
	/// The ids of what they picked. For one with ratings they have those.
	var/list/picked = list()
	/// What they wrote
	var/reply

/datum/f13_window/polls/proc/poll()
	for(var/list/poll as anything in terminal.polls)
		if("[poll["id"]]" == at)
			return poll

/datum/f13_window/polls/build()
	var/list/poll = poll()
	if(poll)
		put_poll(poll)
		return
	card("polls")
	for(var/list/one as anything in terminal.polls)
		put(f13_item(one["question"], "poll", "[one["id"]]", one["answered"] ? F13_OFF : F13_TEXT, "[one["answered"] ? "answered, " : ""]until [one["ends"]]"))
	if(!length(terminal.polls))
		say(isnull(terminal.polls) && terminal.finding_polls ? "Looking them up..." : "There are no polls right now.")

/datum/f13_window/polls/proc/put_poll(list/poll)
	card("question")
	buttons("", list(f13_item("\u2039 BACK", "poll")))
	say(poll["question"], F13_AMBER)
	if(isnull(options))
		say("Looking it up...")
		return
	var/type = poll["type"]
	// these can be changed for as long as the poll runs
	var/final = poll["answered"] && type != POLLTYPE_IRV && type != POLLTYPE_TEXT
	card("options")
	if(type == POLLTYPE_TEXT)
		field("What do you think?", "reply", value = reply, limit = 2000, button = poll["answered"] ? "CHANGE IT" : "SEND", area = TRUE)
		return
	switch(type)
		if(POLLTYPE_MULTI)
			say("Pick up to [poll["max"]].")
		if(POLLTYPE_IRV)
			say("Click them in order, with what you like best first.")
	for(var/list/option as anything in options)
		var/key = "[option[1]]"
		var/list/item = f13_item(option[2], final ? null : "pick", key)
		if(type == POLLTYPE_RATING)
			item["action"] = null
			if(final)
				item["right"] = isnull(picked[key]) ? "-" : "[picked[key]]"
			else
				var/list/chips = list()
				for(var/rating in option[3] to option[4])
					var/list/chip = f13_item("[rating]", "rate", list(key, rating))
					chip["on"] = (picked[key] == rating)
					chips += list(chip)
				item["chips"] = chips
		else
			item["on"] = (key in picked)
			if(type == POLLTYPE_IRV && (key in picked))
				item["right"] = "[picked.Find(key)]"
		put(item)
		if(type == POLLTYPE_RATING && !final && (option[5] || option[6]))
			var/list/meaning = list()
			if(option[5])
				meaning += "[option[3]] is [option[5]]"
			if(option[6])
				meaning += "[option[4]] is [option[6]]"
			say(jointext(meaning, ", "))
	if(final)
		say("You answered this one.", F13_GOOD)
	else if(length(picked))
		buttons("", list((type == POLLTYPE_IRV) ? f13_item(poll["answered"] ? "CHANGE IT" : "SEND", "send") : asking("SEND", "Send it? You can't change it later.", "send")))

/datum/f13_window/polls/act(action, arg, params, text)
	var/list/poll = poll()
	if(action == "poll")
		turn_to(arg)
		options = null
		picked = list()
		reply = null
		if(arg)
			INVOKE_ASYNC(src, PROC_REF(find_options))
		return TRUE
	if(!(action in list("pick", "rate", "reply", "send")))
		return FALSE
	if(!poll || busy)
		return TRUE
	switch(action)
		if("pick")
			if(arg in picked)
				picked -= arg
			else if(poll["type"] == POLLTYPE_OPTION)
				picked = list(arg)
			else if(poll["type"] != POLLTYPE_MULTI || length(picked) < poll["max"])
				picked += arg
		if("rate")
			picked[arg[1]] = arg[2]
		if("reply")
			reply = text
			INVOKE_ASYNC(src, PROC_REF(answer), poll)
		if("send")
			INVOKE_ASYNC(src, PROC_REF(answer), poll)
	return TRUE

/// Looks up what can be picked in the poll that is shown, and what they picked before
/datum/f13_window/polls/proc/find_options()
	var/list/poll = poll()
	if(!poll || !SSdbcore.IsConnected())
		return
	var/id = poll["id"]
	var/list/found = list()
	var/list/had = list()
	var/wrote
	if(poll["type"] == POLLTYPE_TEXT)
		var/datum/db_query/query = SSdbcore.NewQuery("SELECT replytext FROM [format_table_name("poll_textreply")] WHERE pollid = :id AND ckey = :ckey", list("id" = id, "ckey" = terminal.owner.ckey))
		if(query.Execute(async = TRUE) && query.NextRow(async = TRUE))
			wrote = html_decode(query.item[1])
		qdel(query)
	else
		var/datum/db_query/query = SSdbcore.NewQuery("SELECT id, text, minval, maxval, descmin, descmax FROM [format_table_name("poll_option")] WHERE pollid = :id ORDER BY id", list("id" = id))
		var/list/votes_args = list("id" = id, "ckey" = terminal.owner.ckey)
		if(query.Execute(async = TRUE))
			while(query.NextRow(async = TRUE))
				found += list(list(text2num(query.item[1]), query.item[2], text2num(query.item[3]), text2num(query.item[4]), query.item[5], query.item[6]))
		qdel(query)
		query = SSdbcore.NewQuery("SELECT optionid, rating FROM [format_table_name("poll_vote")] WHERE pollid = :id AND ckey = :ckey ORDER BY id", votes_args)
		if(query.Execute(async = TRUE))
			while(query.NextRow(async = TRUE))
				had["[query.item[1]]"] = text2num(query.item[2])
		qdel(query)
	if(QDELETED(src) || at != "[id]")
		return
	options = found
	picked = had
	reply = wrote
	terminal.send()

/// Votes, or sends what they wrote
/datum/f13_window/polls/proc/answer(list/poll)
	var/mob/dead/new_player/player = terminal.owner.mob
	if(!istype(player))
		return
	busy = TRUE
	var/id = poll["id"]
	var/worked = FALSE
	switch(poll["type"])
		if(POLLTYPE_TEXT)
			worked = player.log_text_poll_reply(id, reply)
		if(POLLTYPE_OPTION)
			worked = player.vote_on_poll(id, text2num(picked[1]))
		if(POLLTYPE_IRV)
			worked = player.vote_on_irv_poll(id, picked)
		if(POLLTYPE_MULTI)
			worked = TRUE
			for(var/key in picked)
				if(player.vote_on_multi_poll(id, text2num(key)))
					worked = FALSE
		if(POLLTYPE_RATING) // the ones they skipped count as well, as having no opinion
			worked = TRUE
			for(var/list/option as anything in options)
				if(!player.vote_on_numval_poll(id, option[1], picked["[option[1]]"]))
					worked = FALSE
					break
	if(QDELETED(src))
		return
	busy = FALSE
	if(worked)
		poll["answered"] = TRUE
	else
		to_chat(player, span_danger("Your answer didn't get through. Try again, or ask an admin about it."))
	terminal.send_lobby()
	terminal.send()

/datum/f13_window/polls/usable()
	return isnewplayer(terminal.owner.mob)

#undef F13_JOBS_KEPT
#undef F13_WIKI

#endif
