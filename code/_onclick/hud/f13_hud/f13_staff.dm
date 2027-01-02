// The staff's windows: the players, one of them, a ticket, the secrets and the game panel, and what a verb that needs something
// to work on asks for. What they do is still done by /datum/admins/Topic() and the verbs, which check the rights for it and write
// it down. A button only isn't there for someone without the rights.

/// Opens the page of a player, or of anything else with a mob. Returns FALSE if it can't.
/proc/f13_show_player(who, mob/M)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal || QDELETED(M))
		return FALSE
	var/datum/f13_window/staff/player/page
	for(var/datum/f13_window/staff/player/other in terminal.windows)
		if(other.get_subject() == M)
			page = other
	if(!page)
		page = new
	page.about(M)
	return !!terminal.open_window(page)
#else
	return FALSE
#endif

/// Opens a ticket. Returns FALSE if it can't.
/proc/f13_show_ticket(who, datum/admin_help/ticket)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal || !check_rights_for(terminal.owner, R_ADMIN))
		return FALSE
	var/datum/f13_window/staff/ticket/page
	for(var/datum/f13_window/staff/ticket/other in terminal.windows)
		if(other.subject?.resolve() == ticket)
			page = other
	if(!page)
		page = new
		page.subject = WEAKREF(ticket)
	return !!terminal.open_window(page)
#else
	return FALSE
#endif

/// Brings a window up to date if it is open already, and opens it otherwise. Returns FALSE if it can't.
/proc/f13_refresh(who, id)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	var/wanted = text2path("/datum/f13_window/[id]")
	for(var/datum/f13_window/window as anything in terminal?.windows)
		if(window.type == wanted && (window.small ? terminal.is_unfolded(window) : terminal.front == window))
			terminal.send()
			return TRUE
#endif
	return f13_open(who, id)

#ifdef F13_HUD_V13

/datum/f13_window/staff
	/// What rights are needed for it. Any admin can use it if this is 0.
	var/rights = R_ADMIN

/datum/f13_window/staff/usable()
	return !!check_rights_for(terminal.owner, rights)

/// A button that does what a link in the old panels did. Null for someone who isn't allowed to.
/datum/f13_window/staff/proc/by_link(text, list/query, needs = R_ADMIN, ask)
	if(!check_rights_for(terminal.owner, needs))
		return null
	var/list/item = f13_item(text, "link", query)
	if(ask)
		item["ask"] = ask
	return item

/// A button that uses a verb on something. Null for someone who doesn't have that verb.
/datum/f13_window/staff/proc/by_verb(text, path, datum/target, ask, extra)
	if(!(path in terminal.owner.verbs))
		return null
	var/list/item = f13_item(text, "call", list("[path]", REF(target), extra))
	if(ask)
		item["ask"] = ask
	return item

/// Buttons after a name for them, without the ones that came back as null
/datum/f13_window/staff/proc/row(text, list/chips)
	var/list/allowed = list()
	for(var/list/chip as anything in chips)
		if(chip)
			allowed += list(chip)
	if(length(allowed))
		buttons(text, allowed)

/datum/f13_window/staff/proc/fact(name, value, color = F13_DIM)
	put(f13_item(name, color = color, right = "[value]"))

/datum/f13_window/staff/act(action, arg, params, text)
	switch(action)
		if("link")
			follow(arg)
		if("call")
			use_verb(text2path(arg[1]), arg[2], arg[3])
		else
			return FALSE
	terminal.last_state = null // a switch on the page shows what it expects to happen, and that may not have
	return TRUE

/datum/f13_window/staff/proc/follow(list/query)
	set waitfor = FALSE
	var/datum/admins/holder = terminal.owner.holder
	query = query.Copy()
	query["admin_token"] = holder.href_token
	holder.Topic("", query)
	done()

/datum/f13_window/staff/proc/use_verb(path, ref, extra)
	set waitfor = FALSE
	var/datum/target = locate(ref)
	if(QDELETED(target))
		return
	terminal.call_verb(path, isnull(extra) ? list(target) : list(target, extra))
	done()

/// What was clicked has been done, which can be a lot later if it asked something first
/datum/f13_window/staff/proc/done()
	if(!QDELETED(src))
		terminal.last_state = null
		terminal.send()

// ---------------------------------------------------------------- the players

/datum/f13_window/staff/players
	title = "PLAYERS"
	search = "Find a name, key or job"

/datum/f13_window/staff/players/build()
	if(!length(terminal.query))
		card("links")
		row("", list(
			by_link("ANTAGONISTS", list("check_antagonist" = "1")),
			by_link("KICK THE LOBBY", list("kick_all_from_lobby" = "1", "afkonly" = "0")),
			by_link("KICK AFK LOBBY", list("kick_all_from_lobby" = "1", "afkonly" = "1"))))
	var/list/playing = list()
	var/list/away = list()
	var/list/ghosts = list()
	var/list/lobby = list()
	for(var/mob/M as anything in GLOB.player_list)
		if(isnewplayer(M))
			lobby += M
		else if(isobserver(M))
			ghosts += M
		else
			playing += M
	for(var/mob/living/M as anything in GLOB.carbon_list + GLOB.silicon_mobs)
		if(M.ckey && !M.client && M.stat != DEAD)
			away += M
	var/list/groups = list("IN THE WORLD" = playing, "DISCONNECTED" = away, "GHOSTS" = ghosts, "LOBBY" = lobby)
	var/found = FALSE
	for(var/name in groups)
		var/list/rows = list()
		for(var/mob/M as anything in sortNames(groups[name]))
			var/job = isliving(M) ? (M.mind?.assigned_role || M.job) : null
			if(!sought("[M.name] [M.real_name] [M.key] [job]"))
				continue
			var/list/item = f13_item(M.name, "player", REF(M), right = (M.name == M.key) ? job : "[M.key][job ? ", [job]" : ""]")
			if(is_special_character(M))
				item["color"] = F13_AMBER
			rows += list(item)
		if(!length(rows))
			continue
		found = TRUE
		if(!card("players/[name]", name, length(rows)) && !length(terminal.query))
			continue
		for(var/i in 1 to min(length(rows), F13_MAX_LINES))
			put(rows[i])
		if(length(rows) > F13_MAX_LINES)
			say("[length(rows) - F13_MAX_LINES] more. Type part of a name to find them.")
	if(!found)
		card("none")
		say("Nobody found.")

/datum/f13_window/staff/players/act(action, arg, params, text)
	if(action != "player")
		return ..()
	var/mob/M = locate(arg) in GLOB.mob_list
	if(M)
		terminal.owner.holder.show_player_panel(M)
	return TRUE

// ---------------------------------------------------------------- one of them

/datum/f13_window/staff/player
	title = "PLAYER"
	var/datum/weakref/subject
	/// Who it is the page of, as they can end up in another body
	var/ckey
	/// Which part of it is shown. Null is the first there is for them.
	var/part
	/// What they are banned from using. Looked up when that can have changed, as it can take the database.
	var/list/bans

/datum/f13_window/staff/player/proc/about(mob/M)
	subject = WEAKREF(M)
	ckey = M.ckey || ckey
	title = M.name
	load_bans()

/datum/f13_window/staff/player/proc/get_subject()
	var/mob/M = subject?.resolve()
	if(!M && ckey)
		var/client/player = GLOB.directory[ckey]
		M = player?.mob
		if(M)
			about(M)
	return M

/datum/f13_window/staff/player/proc/load_bans()
	set waitfor = FALSE
	var/mob/M = subject.resolve()
	var/list/found = list()
	for(var/kind in list("OOC", "LOOC", "emote"))
		if(!QDELETED(M) && jobban_isbanned(M, kind))
			found += kind
	bans = found
	terminal?.send()

/datum/f13_window/staff/player/done()
	if(!QDELETED(src) && get_subject())
		load_bans()
	return ..()

/// The parts there are for them: what each is called
/datum/f13_window/staff/player/proc/get_parts(mob/M)
	. = list()
	if(isliving(M))
		. += "HEALTH"
	if(M.ckey)
		. += "ROLE"
	. += "TALK"
	if(!isnewplayer(M))
		. += "CHARACTER"
	if(M.ckey)
		. += "PUNISH"
	. += "ACCOUNT"

/datum/f13_window/staff/player/build()
	var/mob/M = get_subject()
	if(!M)
		card("gone")
		say("They are gone.")
		row("", list(f13_item("ALL PLAYERS", "everyone")))
		return
	title = M.name
	put_head(M)
	var/list/parts = get_parts(M)
	var/shown = (part in parts) ? part : parts[1]
	search = (shown == "ROLE") ? "Look for a job" : null
	var/list/chips = list()
	for(var/name in parts)
		var/list/chip = f13_item(name, "part", name)
		chip["on"] = (name == shown)
		chips += list(chip)
	buttons("", chips)
	switch(shown)
		if("HEALTH")
			put_health(M)
		if("ROLE")
			put_roles(M)
		if("TALK")
			put_messages(M)
		if("CHARACTER")
			put_character(M)
			if(isliving(M))
				put_bodies(M)
		if("PUNISH")
			put_punishments(M)
		if("ACCOUNT")
			put_account(M)

/// Who they are and how they are doing, above every part
/datum/f13_window/staff/player/proc/put_head(mob/M)
	var/client/player = M.client
	var/ref = REF(M)
	card("facts")
	var/list/back = f13_item("<", "step", -1)
	back["desc"] = "The player before them"
	var/list/onward = f13_item(">", "step", 1)
	onward["desc"] = "The player after them"
	buttons("", list(back, f13_item("ALL PLAYERS", "everyone"), onward))
	if(M.key)
		var/rank = player?.holder ? "[player.holder.rank]" : "player"
		var/list/item = by_link("Key", list("editrights" = (GLOB.admin_datums[M.ckey] || GLOB.deadmins[M.ckey]) ? "rank" : "add", "key" = M.key, "close" = "1"), R_PERMISSIONS) || f13_item("Key")
		item["color"] = F13_DIM
		item["right"] = "[M.key], [player ? rank : "away"]"
		put(item)
	var/datum/admin_help/ticket = player?.current_ticket
	if(ticket)
		var/list/item = f13_item("Asked for help", "ticket", color = f13_ticket_color(ticket), right = "ticket #[ticket.id]")
		item["tag"] = ticket.status()[1]
		put(item)
	if(isliving(M))
		var/mob/living/L = M
		var/static/list/states = list("[CONSCIOUS]" = "awake", "[SOFT_CRIT]" = "in crit", "[UNCONSCIOUS]" = "out cold", "[DEAD]" = "dead")
		put_role_line(M, "State", "[states["[L.stat]"]], [round(L.health)] of [L.maxHealth]", L.stat ? F13_BADC : F13_DIM)
		put_role_line(M, "Role", M.mind?.assigned_role || M.job || "none")
		if(M.mind?.special_role)
			fact("Antagonist", M.mind.special_role, F13_AMBER)
		var/mob/attacker = L.getLAssailant()
		if(attacker && attacker != L)
			put(f13_item("Last hurt by", "other", REF(attacker), F13_DIM, attacker.ckey ? "[attacker.name] ([attacker.ckey])" : attacker.name))
	else
		put_role_line(M, "State", isnewplayer(M) ? "in the lobby" : (isobserver(M) ? "a ghost" : "[M.type]"))
	var/idle = player ? round(player.inactivity / (1 MINUTES)) : 0
	if(idle >= 5)
		fact("Hasn't done anything for", "[idle] minutes")
	if(M.name != M.real_name && M.real_name)
		fact("Real name", M.real_name)
	var/mob/other = M.mind?.current
	if(!M.client && ckey)
		var/client/now = GLOB.directory[ckey]
		other = now?.mob
	if(other && other != M)
		put(f13_item(M.client ? "Their body" : "They are someone else now", "other", REF(other), F13_AMBER, other.name))
	var/turf/place = get_turf(M)
	if(place)
		fact(get_area_name(M, TRUE), "[place.x], [place.y], [place.z]")
		var/needed = isobserver(terminal.owner.mob) ? 0 : R_SPAWN
		row("Move", list(
			by_link("GO", list("jumpto" = ref), needed),
			by_link("FOLLOW", list("adminplayerobservefollow" = ref), needed),
			by_link("BRING", list("getmob" = ref), R_SPAWN),
			by_link("SEND", list("sendmob" = ref))))
	row("See", list(
		isliving(M) ? by_verb("CARRIES", /client/proc/cmd_admin_check_contents, M) : null,
		by_link("LOGS", list("individuallog" = ref, "log_src" = M.client ? LOGSRC_CLIENT : LOGSRC_MOB)),
		M.ckey ? by_link("NOTES", list("showmessageckey" = M.ckey)) : null,
		by_verb("VARIABLES", /client/proc/debug_variables, M)))

/// A fact about what they are, which leads to where that can be changed
/datum/f13_window/staff/player/proc/put_role_line(mob/M, name, value, color = F13_DIM)
	put(f13_item(name, M.ckey ? "part" : null, "ROLE", color, value))

/datum/f13_window/staff/player/proc/put_messages(mob/M)
	card("player/talk", "TALK")
	if(M.client)
		field("Message as an admin", "message", limit = MAX_MESSAGE_LEN, button = "SEND")
	var/ref = REF(M)
	row("", list(
		by_link("VOICE IN HEAD", list("subtlemessage" = ref), R_SPAWN),
		(ishuman(M) && M.mind) ? by_link("HEADSET", list("HeadsetMessage" = ref)) : null,
		by_link("NARRATE", list("narrateto" = ref), R_SPAWN),
		by_link("SPEAK AS THEM", list("forcespeech" = ref), R_FUN)))

/datum/f13_window/staff/player/proc/put_character(mob/M)
	if(!card("player/character", "CHARACTER"))
		return
	var/ref = REF(M)
	put((M.mind ? by_link("Antagonist roles and objectives", list("traitor" = ref)) : by_link("Give them a mind", list("initmind" = ref))) || f13_item("None"))
	if(iscyborg(M))
		put(by_link("Robot panel", list("borgpanel" = ref)) || f13_item("Robot"))
	row("Change", list(
		by_verb("OUTFIT", /client/proc/cmd_admin_dress, M),
		iscarbon(M) ? by_verb("ORGANS", /client/proc/manipulate_organs, M) : null,
		by_link("LANGUAGES", list("languagemenu" = ref)),
		ishuman(M) ? by_verb("FULL ACCESS", /client/proc/cmd_admin_grantfullaccess, M) : null))
	row("Spell", list(by_verb("GIVE", /client/proc/give_spell, M), by_verb("REMOVE", /client/proc/remove_spell, M)))
	row("Control", list(
		by_verb("TAKE", /client/proc/cmd_assume_direct_control, M),
		by_verb("GIVE", /client/proc/cmd_give_direct_control, M),
		M.client ? by_verb("BUILD MODE", /proc/togglebuildmode, M) : null))
	if(isliving(M))
		row("Thunderdome", list(
			by_link("TEAM 1", list("tdome1" = ref), R_FUN),
			by_link("TEAM 2", list("tdome2" = ref), R_FUN),
			by_link("ADMIN", list("tdomeadmin" = ref), R_FUN),
			by_link("WATCH", list("tdomeobserve" = ref), R_FUN)))
	fact("Type", M.type)

/datum/f13_window/staff/player/proc/put_punishments(mob/M)
	if(!card("player/punish", "PUNISH"))
		return
	var/ref = REF(M)
	row("", list(
		M.client ? by_link("KICK", list("boot2" = ref)) : null,
		by_link("BAN", list("newban" = ref), R_BAN),
		by_link("JOB BANS", list("jobban2" = ref), R_BAN),
		by_link("IDENTITY BAN", list("appearanceban" = ref), R_BAN)))
	var/list/barred = list()
	for(var/kind in list("OOC", "LOOC", "emote"))
		var/list/chip = by_link((kind == "emote") ? "EMOTES" : kind, list("jobban3" = kind, "jobban4" = ref), R_BAN)
		if(chip)
			chip["sw"] = (kind in bans)
			barred += list(chip)
	row("Banned from", barred)
	if(!M.client)
		return
	var/static/list/mutes = list("IC" = MUTE_IC, "OOC" = MUTE_OOC, "PRAY" = MUTE_PRAY, "HELP" = MUTE_ADMINHELP, "DEADCHAT" = MUTE_DEADCHAT, "ALL" = MUTE_ALL)
	var/muted = M.client.prefs.muted
	var/list/chips = list()
	for(var/name in mutes)
		var/list/chip = by_link(name, list("mute" = M.ckey, "mute_type" = num2text(mutes[name], 12)))
		if(chip)
			chip["sw"] = ((muted & mutes[name] & 31) == (mutes[name] & 31))
			chips += list(chip)
	row("Muted in", chips)
	row("Send to", list(
		isAI(M) ? null : by_link("PRISON", list("sendtoprison" = ref)),
		by_verb("OUT OF PRISON", /datum/admins/proc/unprison, M)))

/datum/f13_window/staff/player/proc/put_bodies(mob/M)
	if(!check_rights_for(terminal.owner, R_SPAWN) || !card("player/bodies", "TURN THEM INTO", open = FALSE))
		return
	var/ref = REF(M)
	var/list/chips = list()
	if(ishuman(M))
		var/static/list/made = list("MONKEY" = "monkeyone", "CORGI" = "corgione", "AI" = "makeai", "ROBOT" = "makerobot", "ALIEN" = "makealien", "SLIME" = "makeslime", "BLOB" = "makeblob")
		for(var/name in made)
			chips += list(by_link(name, list(made[name] = ref), R_SPAWN, "Turn [M.name] into this: [lowertext(name)]?"))
	else if(ismonkey(M))
		chips += list(by_link("HUMAN", list("humanone" = ref), R_SPAWN, "Turn [M.name] into a human?"))
	chips += list(by_link("ANIMAL", list("makeanimal" = ref), R_SPAWN))
	buttons("Properly", chips)
	say("These only make the new body and move them into it:")
	var/static/list/simple = list(
		"People" = list("HUMAN" = "human", "MONKEY" = "monkey", "ROBOT" = "robot"),
		"Aliens" = list("DRONE" = "drone", "HUNTER" = "hunter", "SENTINEL" = "sentinel", "PRAETORIAN" = "praetorian", "QUEEN" = "queen", "LARVA" = "larva"),
		"Slimes" = list("BABY" = "slime", "ADULT" = "adultslime"),
		"Pets" = list("CAT" = "cat", "RUNTIME" = "runtime", "CORGI" = "corgi", "IAN" = "ian", "CRAB" = "crab", "COFFEE" = "coffee"),
		"Constructs" = list("JUGGERNAUT" = "constructarmored", "ARTIFICER" = "constructbuilder", "WRAITH" = "constructwraith", "SHADE" = "shade"))
	for(var/kind in simple)
		chips = list()
		for(var/name in simple[kind])
			chips += list(by_link(name, list("simplemake" = simple[kind][name], "mob" = ref), R_SPAWN))
		buttons(kind, chips)

/datum/f13_window/staff/player/proc/put_account(mob/M)
	if(!card("player/account", "ACCOUNT"))
		return
	var/client/player = M.client
	var/ref = REF(M)
	if(player)
		fact("First seen", player.player_join_date || "unknown")
		fact("BYOND account made", player.account_join_date || "unknown")
		fact("BYOND version", player.byond_version ? "[player.byond_version].[player.byond_build || "?"]" : "unknown")
		if(CONFIG_GET(flag/use_exp_tracking))
			var/list/time = by_link("Playtime", list("getplaytimewindow" = ref))
			if(time)
				time["right"] = player.get_exp_living()
				put(time)
		row("Accounts with the same", list(
			by_link("COMPUTER", list("showrelatedacc" = "cid", "client" = REF(player))),
			by_link("ADDRESS", list("showrelatedacc" = "ip", "client" = REF(player)))))
		if(CONFIG_GET(string/centcom_ban_db))
			put(by_link("Bans on other servers", list("centcomlookup" = player.ckey)) || f13_item("Bans on other servers"))
		var/list/item = f13_item("Antagonist reputation", color = F13_DIM, right = "[SSpersistence.antag_rep[M.ckey] || 0]")
		var/list/chips = list()
		var/static/list/ways = list("MORE" = "add", "LESS" = "subtract", "SET" = "set", "ZERO" = "zero")
		for(var/way in ways)
			var/list/chip = by_link(way, list("modantagrep" = ways[way], "mob" = ref))
			if(chip)
				chips += list(chip)
		if(length(chips))
			item["chips"] = chips
		put(item)
	if(M.ckey)
		row("Mentor", list(
			by_link("MAKE", list("makementor" = M.ckey), 0, "Make [M.key] a mentor?"),
			by_link("REMOVE", list("removementor" = M.ckey), 0, "Stop [M.key] being a mentor?")))
		row("Let them", list(by_link("JOIN AGAIN", list("makeeligible" = ref))))
	if(player)
		row("Make them", list(by_link("READ THE RULES", list("forcerules" = ref), ask = "Have [M.key] accept the rules again?")))
	row("Profile picture", list(by_link("REMOVE", list("removeProfilePic" = ref))))

/// The player after them in the alphabet, or before them
/datum/f13_window/staff/player/proc/turn_page(way)
	var/list/playing = list()
	for(var/mob/living/L in GLOB.player_list)
		playing += L
	if(!length(playing))
		return
	playing = sortNames(playing)
	var/place = playing.Find(get_subject())
	if(!place && way < 0)
		place = 1
	about(playing[WRAP(place + way, 1, length(playing) + 1)])

/datum/f13_window/staff/player/act(action, arg, params, text)
	switch(action)
		if("message")
			if(length(text) && ckey)
				INVOKE_ASYNC(terminal.owner, TYPE_PROC_REF(/client, cmd_admin_pm), ckey, text)
		if("other")
			var/mob/M = locate(arg) in GLOB.mob_list
			if(M)
				report()
				about(M)
		if("step")
			report()
			turn_page(arg)
		if("everyone")
			terminal.open_window(/datum/f13_window/staff/players)
		if("part")
			part = arg
			terminal.query = ""
		if("ticket")
			var/mob/M = get_subject()
			if(M?.client?.current_ticket)
				f13_show_ticket(terminal.owner, M.client.current_ticket)
		else
			if(!act_role(action, arg) && !act_health(action, arg, text))
				return ..()
	terminal.last_state = null
	return TRUE

// ---------------------------------------------------------------- a ticket

/datum/f13_window/staff/ticket
	title = "TICKET"
	var/datum/weakref/subject

/datum/f13_window/staff/ticket/usable()
	return ..() && subject?.resolve()

/datum/f13_window/staff/ticket/build()
	var/datum/admin_help/ticket = subject.resolve()
	var/list/status = ticket.status()
	title = "TICKET #[ticket.id]"
	card("about")
	var/list/head = f13_item(ticket.name, color = F13_AMBER)
	head["note"] = TRUE
	put(head)
	put(f13_item(f13_plain(ticket.initiator_key_name), ticket.initiator?.mob ? "player" : null, right = ticket.initiator ? null : "disconnected"))
	fact("Status", "[lowertext(status[1])][status[2] ? " [ticket.waiting && ticket.state == AHELP_ACTIVE ? "from" : "by"] [status[2]]" : ""]", f13_ticket_color(ticket))
	fact("Opened", time_since(ticket.opened_at))
	if(ticket.closed_at)
		fact("Closed", time_since(ticket.closed_at))
	var/list/chips = list()
	var/list/ways = (ticket.state == AHELP_ACTIVE) ? list("HANDLE" = "handleissue", "RESOLVE" = "resolve", "CLOSE" = "close", "REJECT" = "reject", "IC ISSUE" = "icissue") : list("REOPEN" = "reopen")
	ways["RENAME"] = "retitle"
	for(var/way in ways)
		chips += list(f13_item(way, "ticket_do", ways[way]))
	buttons("", chips)
	card("log", "WHAT WAS SAID")
	for(var/line in ticket._interactions)
		say(replacetext(f13_plain(line), " (?)", ""), F13_TEXT)
	if(ticket.initiator)
		field("Answer them", "answer", limit = MAX_MESSAGE_LEN, button = "SEND")

/// In minutes, as the page is sent again whenever it changes
/datum/f13_window/staff/ticket/proc/time_since(moment)
	var/minutes = round((world.time - moment) / (1 MINUTES))
	return minutes ? "[minutes] minute\s ago" : "just now"

/datum/f13_window/staff/ticket/act(action, arg, params, text)
	var/datum/admin_help/ticket = subject.resolve()
	switch(action)
		if("player")
			if(ticket.initiator?.mob)
				terminal.owner.holder.show_player_panel(ticket.initiator.mob)
		if("ticket_do")
			INVOKE_ASYNC(ticket, TYPE_PROC_REF(/datum/admin_help, Action), arg)
		if("answer")
			if(length(text))
				INVOKE_ASYNC(terminal.owner, TYPE_PROC_REF(/client, cmd_admin_pm), ticket.initiator_ckey, text)
		else
			return ..()
	return TRUE

// ---------------------------------------------------------------- the secrets

/datum/f13_window/staff/secrets
	title = "SECRETS"
	search = "Find a secret"
	rights = 0

/// The secrets by section: what it is called, with a group like a verb can have, the rights for it, and what to ask first if it doesn't itself
/datum/f13_window/staff/secrets/proc/get_secrets()
	var/static/list/secrets = list(
		"LISTS" = list(
			"admin_log" = list("Log>Admins", 0),
			"mentor_log" = list("Log>Mentors", 0),
			"list_bombers" = list("Log>Bombs", R_ADMIN),
			"list_signalers" = list("Log>Signallers", R_ADMIN),
			"list_lawchanges" = list("Log>AI laws", R_ADMIN),
			"manifest" = list("People>Jobs", R_ADMIN),
			"DNA" = list("People>Blood", R_ADMIN),
			"fingerprints" = list("People>Fingerprints", R_ADMIN),
			"showgm" = list("What mode this round is", R_ADMIN)),
		"WORLD" = list(
			"power" = list("Power>Everywhere", R_FUN, "Power every area?"),
			"unpower" = list("Power>Nowhere", R_FUN, "Cut the power to every area?"),
			"quickpower" = list("Power>Fill storage", R_FUN, "Fill every power storage unit?"),
			"blackout" = list("Lights>Break", R_FUN, "Break every light?"),
			"whiteout" = list("Lights>Fix", R_FUN, "Fix every light?"),
			"night_shift_set" = list("Lights>Night shift", R_ADMIN),
			"set_name" = list("Name of the place>Change", R_ADMIN),
			"reset_name" = list("Name of the place>Reset", R_ADMIN, "Put the name back to what it was?"),
			"floorlava" = list("The floor is lava", R_FUN),
			"customportal" = list("Portal storm", R_FUN),
			"changebombcap" = list("Largest bomb", R_FUN)),
		"EVERYONE" = list(
			"clear_virus" = list("Disease>Cure all", R_ADMIN),
			"virus" = list("Disease>Outbreak", R_FUN),
			"guns" = list("Summon>Guns", R_FUN),
			"magic" = list("Summon>Magic", R_FUN),
			"events" = list("Summon>Events", R_FUN),
			"ak47s" = list("An AK-47 for everyone", R_FUN, "Give everyone an AK-47?"),
			"allspecies" = list("Turn all humans into>Another species", R_FUN),
			"monkey" = list("Turn all humans into>Monkeys", R_FUN, "Turn all humans into monkeys?"),
			"anime" = list("Turn all humans into>Anime", R_FUN),
			"masspurrbation" = list("Cat people>All", R_FUN, "Turn everyone into cat people?"),
			"massremovepurrbation" = list("Cat people>None", R_FUN, "Turn the cat people back?"),
			"stupify" = list("Make everyone stupid", R_FUN, "Make everyone stupid?"),
			"ancap" = list("Make everything cost money, or not", R_FUN, "Switch whether everything costs money?"),
			"traitor_all" = list("Everyone is a traitor", R_FUN),
			"onlyone" = list("There can only be one>Now", R_FUN, "Make everyone fight to the last?"),
			"delayed_onlyone" = list("There can only be one>In 40 seconds", R_FUN, "Make everyone fight to the last in 40 seconds?")),
		"DOORS" = list(
			"eagles" = list("No access needed anywhere", R_FUN, "Open the doors to everyone?"),
			"maint_access_engiebrig" = list("Maintenance only for>Engineers and guards", R_DEBUG, "Change every maintenance door?"),
			"maint_access_brig" = list("Maintenance only for>Guards", R_DEBUG, "Change every maintenance door?"),
			"infinite_sec" = list("No limit on guards", R_DEBUG, "Let any number of people be a guard?")),
		"SHUTTLES AND ARENAS" = list(
			"moveferry" = list("Move>Ferry", R_ADMIN),
			"moveminingshuttle" = list("Move>Mining", R_ADMIN),
			"movelaborshuttle" = list("Move>Labor", R_ADMIN),
			"togglearrivals" = list("Arrivals ferry on or off", R_ADMIN),
			"ctfbutton" = list("Capture the flag on or off", R_ADMIN),
			"tdomereset" = list("Reset the Thunderdome", R_ADMIN)))
	return secrets

/datum/f13_window/staff/secrets/build()
	var/list/secrets = get_secrets()
	var/searching = length(terminal.query)
	var/found = FALSE
	if(searching)
		card("found")
	for(var/section in secrets)
		var/list/lines = list()
		for(var/id in secrets[section])
			var/list/secret = secrets[section][id]
			var/list/parts = splittext(secret[1], ">")
			var/grouped = (length(parts) > 1)
			var/name = (grouped && searching) ? "[parts[1]]: [parts[2]]" : parts[length(parts)]
			if(searching && !sought("[name] [id]"))
				continue
			var/list/item = by_link(name, list("secrets" = id), secret[2], length(secret) > 2 ? secret[3] : null)
			if(!item)
				continue
			if(!grouped || searching)
				lines += list(item)
				continue
			item["text"] = uppertext(name)
			var/list/last = length(lines) ? lines[length(lines)] : null
			if(last?["text"] == parts[1])
				last["chips"] += list(item)
				continue
			last = f13_item(parts[1], color = F13_DIM)
			last["chips"] = list(item)
			lines += list(last)
		if(!length(lines) || (!searching && !card("secrets/[section]", section)))
			continue
		found = TRUE
		for(var/list/line as anything in lines)
			put(line)
	if(searching && !found)
		say("Nothing found.")

// ---------------------------------------------------------------- the round

/datum/f13_window/staff/game
	title = "GAME"
	small = TRUE
	rights = 0

/datum/f13_window/staff/game/build()
	card("game")
	fact("Mode", config.mode_names[GLOB.master_mode] || GLOB.master_mode)
	if(!SSticker.HasRoundStarted())
		put_modes("Change to", "c_mode2", GLOB.master_mode, list("secret" = "Secret", "random" = "Random"))
		if(GLOB.master_mode == "secret")
			put_modes("Secretly", "f_secret2", GLOB.secret_force_mode, list("secret" = "Random"))
	if(GLOB.master_mode == "dynamic")
		put_dynamic()
	if(SSticker.IsRoundInProgress())
		put(by_link("Edit this round's mode", list("gamemode_panel" = "1")) || f13_item("The round has started.", color = F13_DIM))
	row("Create", list(
		by_link("OBJECT", list("create_object" = "1"), R_SPAWN),
		by_link("ITEM", list("quick_create_object" = "1"), R_SPAWN),
		by_link("TURF", list("create_turf" = "1"), R_SPAWN),
		by_link("CREATURE", list("create_mob" = "1"), R_SPAWN),
		isatom(terminal.owner.holder.marked_datum) ? by_link("COPY OF WHAT IS MARKED", list("dupe_marked_datum" = "1"), R_SPAWN) : null))

/datum/f13_window/staff/game/proc/put_modes(text, key, picked, list/extra)
	var/list/chips = list()
	for(var/mode in config.modes + extra)
		var/list/chip = by_link(extra[mode] || config.mode_names[mode] || mode, list("[key]" = mode), R_ADMIN | R_SERVER)
		if(chip)
			chip["on"] = (mode == picked)
			chips += list(chip)
	row(text, chips)

/datum/f13_window/staff/game/proc/put_dynamic()
	if(SSticker.current_state <= GAME_STATE_PREGAME)
		var/list/chips = list(by_link("ADD", list("f_dynamic_roundstart" = "1")))
		for(var/datum/dynamic_ruleset/roundstart/rule as anything in GLOB.dynamic_forced_roundstart_ruleset)
			chips += list(by_link("[rule.name] x", list("f_dynamic_roundstart_remove" = REF(rule))))
		if(length(GLOB.dynamic_forced_roundstart_ruleset))
			chips += list(by_link("CLEAR", list("f_dynamic_roundstart_clear" = "1")))
		row("Start with", chips)
		var/datum/dynamic_storyteller/teller = GLOB.dynamic_forced_storyteller
		row("Storyteller", list(
			by_link(teller ? initial(teller.name) : "CHOOSE", list("f_dynamic_storyteller" = "1")),
			teller ? by_link("CLEAR", list("f_dynamic_storyteller_clear" = "1")) : null))
		row("Dynamic", list(by_link("OPTIONS", list("f_dynamic_options" = "1"))))
	else if(SSticker.IsRoundInProgress())
		var/datum/game_mode/dynamic/mode = SSticker.mode
		var/datum/dynamic_ruleset/next = istype(mode) ? mode.forced_latejoin_rule : null
		row("Who joins next", list(
			by_link(next ? next.name : "CHOOSE", list("f_dynamic_latejoin" = "1")),
			next ? by_link("CLEAR", list("f_dynamic_latejoin_clear" = "1")) : null))
		row("Right now", list(by_link("START A RULESET", list("f_dynamic_midround" = "1"))))

// ---------------------------------------------------------------- verbs that need something to work on

/// What those need, which BYOND would otherwise want typed out: one of the kinds in ask_for(), and what to ask after a colon.
/// A list is for a verb that needs more than one thing.
/proc/f13_verb_needs()
	var/static/list/needs = list(
		/client/verb/aooc = "text:What do you say?",
		/proc/togglebuildmode = "player",
		/datum/admins/proc/show_player_panel = "mob",
		/datum/admins/proc/show_traitor_panel = "mob",
		/client/proc/cmd_admin_mod_antag_rep = list("client", "pick:add,subtract,set,zero"),
		/client/proc/cmd_admin_check_contents = "living",
		/datum/admins/proc/unprison = "mob",
		/client/proc/Getmob = "mob",
		/client/proc/sendmob = "mob",
		/client/proc/cmd_admin_rejuvenate = "living",
		/client/proc/cmd_admin_godmode = "mob",
		/client/proc/cmd_admin_dress = "mob",
		/client/proc/manipulate_organs = "carbon",
		/client/proc/give_spell = "mob",
		/client/proc/remove_spell = "mob",
		/client/proc/give_disease = "living",
		/client/proc/cmd_assume_direct_control = "mob",
		/client/proc/cmd_give_direct_control = "mob",
		/datum/admins/proc/open_borgopanel = "silicon",
		/client/proc/cmd_admin_robotize = "human",
		/client/proc/cmd_admin_animalize = "mob",
		/client/proc/cmd_admin_alienize = "human",
		/client/proc/cmd_admin_slimeize = "human",
		/client/proc/cmd_admin_blobize = "human",
		/client/proc/makepAI = "here",
		/client/proc/smite = "human",
		/client/proc/cmd_admin_gib = "mob",
		/client/proc/cmd_admin_man_up = "mob",
		/client/proc/jumptoarea = "area",
		/client/proc/jumptomob = "mob",
		/client/proc/jumptocoord = "place",
		/client/proc/force_bounty_event = "bounty board",
		/client/proc/toggle_nuke = "nuke",
		/client/proc/cmd_admin_explosion = "atom:Where?",
		/client/proc/cmd_admin_emp = "atom:Where?",
		/client/proc/cmd_admin_local_narrate = "here",
		/client/proc/cmd_admin_direct_narrate = "mob",
		/client/proc/cmd_admin_subtle_message = "mob",
		/client/proc/cmd_admin_headset_message = "human",
		/client/proc/object_say = "object",
		/client/proc/set_ooc = "color",
		/client/proc/set_aooc = "color",
		/client/proc/cmd_admin_grantfullaccess = "human",
		/datum/admins/proc/spawn_atom = "text:Part of its path",
		/datum/admins/proc/podspawn_atom = "text:Part of its path",
		/datum/admins/proc/spawn_cargo = "text:Part of its path",
		/datum/admins/proc/spawn_objasmob = "text:Part of the object's path",
		/client/proc/cmd_admin_delete = "atom",
		/client/proc/cmd_debug_del_all = "text:Part of its path",
		/client/proc/populate_world = "number:How many?",
		/client/proc/debug_variables = "atom",
		/client/proc/cmd_mass_modify_object_variables = "atom:One of them",
		/client/proc/mark_datum_mapview = "atom",
		/client/proc/SDQL2_query = "long text:The query",
		/client/proc/callproc_datum = "atom:On what?",
		/client/proc/restart_controller = "pick:Master,Failsafe",
		/client/proc/debug_huds = "number:Which, by its number?",
		/client/proc/air_status = "here",
		/proc/machine_upgrade = "machine",
		/proc/givetestverbs = "mob",
		/proc/possess = "object")
	return needs

/// Asks for what a verb needs, and then uses it
/datum/f13_terminal/proc/run_asking(datum/f13_action/action)
	set waitfor = FALSE
	var/needs = f13_verb_needs()[action.path]
	var/list/given = list()
	for(var/need in islist(needs) ? needs : list(needs))
		var/list/got = ask_for(need, action.full_name())
		if(!got)
			return
		given += got
	call_verb(action.path, given)
	if(!QDELETED(src))
		last_state = null
		send()

/// Uses a verb of the player the way BYOND would, for one it would ask about first
/datum/f13_terminal/proc/call_verb(path, list/given)
	if(!(path in owner.verbs) && !(path in owner.mob.verbs))
		return
	var/static/list/belongs = list("/client/", "/mob/", "/datum/admins/")
	for(var/kind in belongs)
		if(findtext("[path]", kind) != 1)
			continue
		var/datum/whose = (kind == "/client/") ? owner : ((kind == "/mob/") ? owner.mob : owner.holder)
		return call(whose, path)(arglist(given))
	return call(path)(arglist(given))

/// Asks for one of the things in f13_verb_needs(). Returns it in a list, or null if they thought better of it.
/datum/f13_terminal/proc/ask_for(need, title)
	var/colon = findtext(need, ":")
	var/kind = colon ? copytext(need, 1, colon) : need
	var/question = colon ? copytext(need, colon + 1) : null
	var/turf/here = get_turf(owner.eye)
	var/answer
	switch(kind)
		if("here")
			answer = here
		if("text", "long text")
			answer = f13_ask_text(owner, question, title, "", F13_MAX_WRITTEN, kind == "long text")
			if(!length(answer))
				return null
		if("number")
			answer = f13_ask_number(owner, question, title)
		if("color")
			answer = f13_ask_color(owner, "Which color?", title)
		if("pick")
			answer = f13_ask_list(owner, title, title, splittext(question, ","))
		if("area")
			answer = f13_ask_list(owner, "Where?", title, GLOB.sortedAreas)
		if("place")
			var/list/numbers = splittext(f13_ask_text(owner, "Where? As x, y, z", title, here ? "[here.x], [here.y], [here.z]" : "", 30) || "", ",")
			if(length(numbers) < 2)
				return null
			. = list()
			for(var/number in numbers)
				. += text2num(trim(number))
			if(length(.) < 3)
				. += here?.z
			return
		else
			var/list/found = find_targets(kind)
			if(!length(found))
				to_chat(owner, span_warning("There is nothing here to use that on."))
				return null
			var/picked = f13_ask_list(owner, question || ((kind in list("atom", "object", "machine", "nuke", "bounty board")) ? "Which one?" : "Who?"), title, found)
			answer = picked && found[picked]
			if(istype(answer, /datum/weakref))
				var/datum/weakref/held = answer
				answer = held.resolve()
	return isnull(answer) ? null : list(answer)

/// The name, with a number if the list has it already
/proc/f13_unused_name(name, list/taken)
	. = name
	for(var/i = 2, (. in taken), i++)
		. = "[name] ([i])"

/// What there is of a kind, by name. Players come first, and for things it is what can be seen.
/datum/f13_terminal/proc/find_targets(kind)
	var/static/list/types = list("player" = /mob, "client" = /mob, "mob" = /mob, "living" = /mob/living, "carbon" = /mob/living/carbon, "human" = /mob/living/carbon/human, "silicon" = /mob/living/silicon,
		"atom" = /atom, "object" = /obj, "machine" = /obj/machinery)
	. = list()
	var/wanted = types[kind]
	if(ispath(wanted, /mob))
		for(var/mob/M as anything in sortNames(GLOB.player_list.Copy()))
			if(istype(M, wanted))
				.[f13_unused_name("[M.name] ([M.key])", .)] = (kind == "client") ? M.client : WEAKREF(M)
		if(kind == "player" || kind == "client")
			return
		var/list/near = view(7, owner.eye)
		var/list/others = list()
		for(var/mob/living/M as anything in GLOB.mob_living_list)
			if(M.client || !istype(M, wanted) || (M in GLOB.dummy_mob_list))
				continue
			if(M in near)
				var/steps = get_dist(owner.eye, M)
				.[f13_unused_name("[M.name], [steps ? "[steps] [dir2text(get_dir(owner.eye, M))]" : "here"]", .)] = WEAKREF(M)
			else
				others += M
		for(var/mob/living/M as anything in others)
			.[f13_unused_name("[M.name], [get_area_name(M, TRUE) || "nowhere"]", .)] = WEAKREF(M)
		return
	if(kind == "nuke" || kind == "bounty board")
		for(var/obj/thing as anything in (kind == "nuke") ? GLOB.nuke_list : GLOB.bounty_boards)
			.[f13_unused_name("[thing.name], [get_area_name(thing, TRUE)]", .)] = WEAKREF(thing)
		return
	var/atom/marked = owner.holder?.marked_datum
	if(istype(marked, wanted))
		.["[marked.name], which is marked"] = WEAKREF(marked)
	var/turf/here = get_turf(owner.eye)
	if(!here)
		return
	if(wanted == /atom)
		.["This spot"] = here
	for(var/atom/movable/thing in view(7, here))
		if(!istype(thing, wanted) || !length(thing.name) || istype(thing, /atom/movable/lighting_object))
			continue
		var/steps = get_dist(here, thing)
		.[f13_unused_name("[thing.name], [steps ? "[steps] [dir2text(get_dir(here, thing))]" : "here"]", .)] = WEAKREF(thing)

/// Verbs for one person, which are on that person's page. They are only found by searching for someone who has that.
/proc/f13_on_player_page()
	var/static/list/verbs = list(
		/proc/togglebuildmode = TRUE,
		/datum/admins/proc/show_player_panel = TRUE,
		/datum/admins/proc/show_traitor_panel = TRUE,
		/client/proc/cmd_admin_mod_antag_rep = TRUE,
		/client/proc/cmd_admin_check_contents = TRUE,
		/datum/admins/proc/unprison = TRUE,
		/client/proc/Getmob = TRUE,
		/client/proc/Getkey = TRUE,
		/client/proc/sendmob = TRUE,
		/client/proc/cmd_admin_rejuvenate = TRUE,
		/client/proc/cmd_admin_godmode = TRUE,
		/client/proc/cmd_admin_dress = TRUE,
		/client/proc/manipulate_organs = TRUE,
		/client/proc/give_spell = TRUE,
		/client/proc/remove_spell = TRUE,
		/client/proc/give_disease = TRUE,
		/client/proc/cmd_assume_direct_control = TRUE,
		/client/proc/cmd_give_direct_control = TRUE,
		/datum/admins/proc/open_borgopanel = TRUE,
		/client/proc/cmd_admin_robotize = TRUE,
		/client/proc/cmd_admin_animalize = TRUE,
		/client/proc/cmd_admin_alienize = TRUE,
		/client/proc/cmd_admin_slimeize = TRUE,
		/client/proc/cmd_admin_blobize = TRUE,
		/client/proc/smite = TRUE,
		/client/proc/cmd_admin_gib = TRUE,
		/client/proc/cmd_admin_man_up = TRUE,
		/client/proc/jumptomob = TRUE,
		/client/proc/jumptokey = TRUE,
		/client/proc/cmd_admin_direct_narrate = TRUE,
		/client/proc/cmd_admin_subtle_message = TRUE,
		/client/proc/cmd_admin_headset_message = TRUE,
		/client/proc/cmd_admin_grantfullaccess = TRUE)
	return verbs

#endif
