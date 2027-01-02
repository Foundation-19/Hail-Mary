// Windows that open inside the terminal, in place of the ones verbs used to pop up. Any number can be open: they have a strip of
// their own under the tabs, and stay until the player closes them. The ones made for a certain verb are in f13_menus.dm.
//
// Small ones don't take the terminal over: they unfold below the line that was clicked, and fold up again when it is clicked
// once more. One that nothing was clicked for is a card at the top instead.
//
// A verb that only needs an answer uses f13_ask_text() and the others here. They wait for it like input() does, and fall back on
// input() for anyone without a working terminal, so they are safe to use anywhere.

// ---------------------------------------------------------------- asking

/// The terminal of a client, mob or admin datum, if it can show something
/proc/f13_owner(who)
#ifdef F13_HUD_V13
	var/client/C = f13_client(who)
	var/datum/f13_terminal/terminal = C?.f13_terminal
	return terminal?.terminal_ready ? terminal : null
#else
	return null
#endif

/proc/f13_client(who)
	if(istype(who, /datum/admins))
		var/datum/admins/holder = who
		who = holder.owner
	if(ismob(who))
		var/mob/M = who
		who = M.client
	return istype(who, /client) ? who : null

/// Opens one of the windows by the last part of its path. Returns FALSE if it can't, for the caller to do it the old way.
/// * at - the page of it to open
/proc/f13_open(who, id, at)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	var/path = text2path("/datum/f13_window/[id]")
	if(!terminal || !path)
		return FALSE
	return !!terminal.open_window(path, at)
#else
	return FALSE
#endif

/// Opens a window with a key, or closes it if that is what they are looking at. Returns FALSE if it can't be opened.
/proc/f13_toggle(who, id)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	var/datum/f13_window/front = terminal?.front
	if(front?.type == text2path("/datum/f13_window/[id]") && terminal.is_side_open() && !(terminal.hidden & F13_PANEL_TERMINAL))
		terminal.close_window(front)
		return TRUE
#endif
	return f13_open(who, id)

/// Asks something in the terminal and waits. Returns the answer in a list, or null if it can't be asked there.
/proc/f13_ask(who, kind, message, title, default, list/extra)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(!terminal)
		return null
	for(var/datum/f13_window/ask/other in terminal.windows)
		if(other.message == message && other.title == (title || initial(other.title))) // the verb was used again
			terminal.open_window(other)
			return list(null)
	var/datum/f13_window/ask/question = new
	question.kind = kind
	question.message = message
	question.title = title || initial(question.title)
	question.default = default
	question.asked = WEAKREF(terminal.owner.mob)
	var/list/choices = extra && extra["choices"]
	question.typed_in = (kind == "text" || kind == "number" || kind == "key" || (kind == "list" && length(choices) > F13_SIFTED))
	for(var/name in extra)
		question.vars[name] = extra[name]
	terminal.open_window(question)
	if(question.timeout)
		addtimer(CALLBACK(terminal, TYPE_PROC_REF(/datum/f13_terminal, close_window), question), question.timeout)
	UNTIL(question.done)
	return list(question.answer)
#else
	return null
#endif

/// Asks for text. It comes back as it was typed, so it still has to be cleaned. Null if they thought better of it.
/proc/f13_ask_text(user, message, title, default = "", max = MAX_MESSAGE_LEN, multiline = FALSE)
	var/list/told = f13_ask(user, "text", message, title, default, list("max" = max, "multiline" = multiline))
	if(told)
		return told[1]
	return multiline ? (input(user, message, title, default) as message|null) : (input(user, message, title, default) as text|null)

/proc/f13_ask_number(user, message, title, default)
	var/list/told = f13_ask(user, "number", message, title, default)
	return told ? told[1] : (input(user, message, title, default) as num|null)

/// Asks to pick something from a list. Returns what was picked, or the key of it if the list has those.
/proc/f13_ask_list(user, message, title, list/choices, default)
	if(!length(choices))
		return null
	choices = choices.Copy() // what was picked comes back as its place in this
	var/list/told = f13_ask(user, "list", message, title, default, list("choices" = choices))
	return told ? told[1] : (input(user, message, title, default) as null|anything in choices)

/proc/f13_ask_color(user, message, title, default)
	var/list/told = f13_ask(user, "color", message, title, default)
	return told ? told[1] : (input(user, message, title, default) as color|null)

/// A colour that was sent by the page as #rrggbb, or null if it isn't one
/proc/f13_color(text)
	var/static/regex/color = regex("^#\[0-9a-f]{6}$", "i")
	return (istext(text) && color.Find(text)) ? lowertext(text) : null

/// Asks to go ahead with something
/proc/f13_confirm(user, message, title = "Sure?", yes = "Yes", no = "No")
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(user)
	if(terminal && world.time < terminal.agreed_until) // the line they clicked asked already
		terminal.agreed_until = 0
		return TRUE
#endif
	var/list/told = f13_ask(user, "confirm", message, title, extra = list("choices" = list(yes, no)))
	return told ? !!told[1] : (alert(user, message, title, yes, no) == yes)

/// Takes the place of alert(), with the same arguments: who it is for if that isn't usr, the message, a title and up to three buttons.
/// Returns the button that was pressed. Closing it is the same as pressing the one that calls it off.
/// One without a choice to make is just told in the chat.
/proc/f13_alert(...)
	var/list/given = args.Copy()
	var/who = usr
	if(length(given) && !istext(given[1]) && !isnull(given[1]) && !isnum(given[1]))
		who = given[1]
		given.Cut(1, 2)
	given.len = 5
	var/message = given[1]
	var/title = given[2]
	var/list/buttons = list()
	for(var/i in 3 to 5)
		if(length(given[i]))
			buttons += given[i]
	if(length(buttons) <= 1)
		var/client/C = f13_client(who)
		if(C)
			to_chat(C, span_warning("[message]"))
		return length(buttons) ? buttons[1] : "Ok"

	var/static/list/refusals = list("cancel", "no", "abort", "nothing", "never mind", "nevermind")
	var/refusal
	for(var/button in buttons)
		var/word = lowertext(button)
		if(!refusal && ((word in refusals) || findtext(word, "abort") == 1 || findtext(word, "no,") == 1 || findtext(word, "cancel") == 1))
			refusal = button
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(who)
	if(terminal && refusal && length(buttons) == 2 && world.time < terminal.agreed_until) // the line they clicked asked already
		terminal.agreed_until = 0
		return (buttons[1] == refusal) ? buttons[2] : buttons[1]
#endif
	var/list/told = f13_ask(who, "choice", message, title, extra = list("choices" = buttons))
	if(told)
		return told[1] || refusal || buttons[length(buttons)]
	var/client/asked = f13_client(who)
	if(!asked)
		return refusal || buttons[length(buttons)]
	return alert(asked, message, title, buttons[1], buttons[2], length(buttons) > 2 ? buttons[3] : null)

/// Shows a page of html in the terminal, or in a window of its own if it can't be. Not for ones with scripts.
/// * options - the size of that, like "size=400x600"
/proc/f13_browse(user, id, title, html, options)
	if(length(html) > F13_MAX_PAGE || !f13_page(user, id, title, html)) // a whole log would hold the terminal up
		user << browse(html, "window=[id];[options]")

/// Shows a page of html in a window. Returns FALSE if it can't.
/// * id - opening another with the same one replaces it
/// * quiet - only brings an open one up to date
/proc/f13_page(user, id, title, html, quiet = FALSE)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(user)
	if(!terminal || !length(html))
		return FALSE
	var/datum/f13_window/page/page
	for(var/datum/f13_window/page/other in terminal.windows)
		if(other.id == id)
			page = other
	if(!page)
		if(quiet)
			return TRUE
		page = new
		page.id = id
	page.title = title
	page.html = html
	page.sent = FALSE
	page.version++
	if(quiet)
		terminal.send()
		return TRUE
	return !!terminal.open_window(page)
#else
	return FALSE
#endif

#ifndef F13_HUD_V13
/proc/f13_setup(mob/user, page, html)
	return FALSE
#endif

/proc/f13_close_page(user, id)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(user)
	for(var/datum/f13_window/page/page in terminal?.windows)
		if(page.id == id)
			terminal.close_window(page)
#endif

#ifdef F13_HUD_V13

// ---------------------------------------------------------------- windows

/datum/f13_window
	/// What the strip calls it
	var/title = "WINDOW"
	var/datum/f13_terminal/terminal
	/// What its search field says, if it has one. The text is in terminal.query, or its own if it is small.
	var/search
	var/query = ""
	/// Whether it is typed in right away
	var/typed_in = FALSE
	/// Which of its pages is shown. Null is the first.
	var/at
	/// What was in front of it, to go back to
	var/datum/f13_window/from
	/// Whether the terminal gets more room while this is in front
	var/big = FALSE
	/// Whether it is shown on what was there already, instead of taking its place
	var/small = FALSE
	/// The key of the line a small one is below and the card that is in, and what has to be looked at for it to show. Null for the top of anything.
	var/anchor
	var/anchor_card
	var/home

/datum/f13_window/Destroy()
	terminal?.forget_window(src)
	terminal = null
	from = null
	return ..()

/// Whether there is still a reason for it to be open
/datum/f13_window/proc/usable()
	return TRUE

/// Puts its cards together, with the terminal's card() and put()
/datum/f13_window/proc/build()
	return

/// Does what was clicked in it. Returns whether it knew what that was.
/datum/f13_window/proc/act(action, arg, params, text)
	return FALSE

/datum/f13_window/proc/card(id, name, badge, open = TRUE)
	return terminal.card(id, name, badge, open)

/datum/f13_window/proc/put(list/item)
	terminal.put(item)

/// A line that says something, over as many rows as it needs
/datum/f13_window/proc/say(text, color = F13_DIM)
	var/list/item = f13_item(text, color = color)
	item["note"] = TRUE
	put(item)

/// A field to write in, and the button that sends it
/// * limit - how many characters it takes
/datum/f13_window/proc/field(placeholder, action, arg, value, limit = 250, button, area = FALSE)
	var/list/item = f13_item("", action, arg)
	item["input"] = placeholder
	item["max"] = limit
	if(!isnull(value))
		item["value"] = "[value]"
	if(button)
		item["button"] = button
	if(area)
		item["area"] = TRUE
	put(item)

/// Buttons next to each other, after a name for them
/datum/f13_window/proc/buttons(text, list/chips, color = F13_DIM)
	var/list/item = f13_item(text, color = color)
	item["chips"] = chips
	put(item)

/// A line that asks first
/datum/f13_window/proc/asking(text, question, action, arg, color = F13_TEXT, right)
	var/list/item = f13_item(text, action, arg, color, right)
	item["ask"] = question
	return item

/// Whether this is among what is being looked for
/datum/f13_window/proc/sought(text)
	var/wanted = small ? query : terminal.query
	for(var/word in splittext(wanted, " "))
		if(!findtext(text, word))
			return FALSE
	return TRUE

/// Another page of the same window
/datum/f13_window/proc/turn_to(page)
	at = page
	if(small)
		query = ""
	else
		terminal.query = ""

// ---------------------------------------------------------------- the terminal's side of them

/datum/f13_terminal
	/// Open windows in the order they were opened, and the one being looked at, if it isn't a tab
	var/list/windows = list()
	var/datum/f13_window/front
	/// Panels that were put away, and are again once the last window closes
	var/revealed = 0
	/// Nothing is sent before this, as a verb often has something else to ask right after an answer
	var/hold_until = 0
	/// Until when the next f13_confirm() was answered already, by the line that was clicked
	var/agreed_until = 0
	/// The start of a text too long to arrive in one piece
	var/written = ""
	/// The small window being put together, for bind()
	var/datum/f13_window/inner
	/// The key of what was clicked last, the card it is in, and when that was
	var/clicked
	var/clicked_card
	var/clicked_at = 0

/// Brings a window to the front, and opens it first if it is a path. Returns it.
/datum/f13_terminal/proc/open_window(datum/f13_window/window, at)
	if(ispath(window))
		var/wanted = window
		window = null
		for(var/datum/f13_window/other as anything in windows)
			if(other.type == wanted)
				window = other
		if(!window)
			window = new wanted
	if(!(window in windows))
		window.terminal = src
		windows += window
	else if(window != front) // so the first of them is the one that wasn't used for longest
		windows -= window
		windows += window
	window.at = at
	if(window.small)
		put_below(window)
	else
		if(front != window)
			window.from = front
			front = window
		query = ""
		var/list/others = list()
		for(var/datum/f13_window/other as anything in windows)
			if(other != front && !other.small)
				others += other
		if(length(others) >= F13_MAX_WINDOWS)
			qdel(others[1])
	hold_until = 0
	if(!is_side_open())
		revealed |= F13_PANEL_SIDE
		toggle_panel(F13_PANEL_SIDE)
	if(hidden & F13_PANEL_TERMINAL)
		revealed |= F13_PANEL_TERMINAL
		toggle_panel(F13_PANEL_TERMINAL)
	fit_front()
	if(window.typed_in && terminal_ready)
		owner.ForceAllKeysUp() // the page gets the key-up events from here on
		winset(owner, "f13_termwindow.f13_terminal", "focus=true")
	send()
	return window

/// Gives a small window its place: below what was clicked just now, or at the top if this wasn't because of that
/datum/f13_terminal/proc/put_below(datum/f13_window/window)
	var/below = (world.time < clicked_at + 3 SECONDS) ? clicked : null
	clicked = null
	window.anchor = below
	window.anchor_card = clicked_card
	window.home = below ? view_id() : null
	window.from = below ? front : null
	window.query = ""
	if(!below)
		return
	for(var/datum/f13_window/other as anything in windows) // one at a time, but what asks something goes back to what it is about
		if(other != window && other.small && other.home == window.home && !(other.anchor == below && istype(window, /datum/f13_window/ask)))
			qdel(other)

/// Whether a small window can be seen on what the player is looking at
/datum/f13_terminal/proc/is_unfolded(datum/f13_window/window)
	if(!window.home)
		return TRUE
	if(window.home != view_id())
		return FALSE
	for(var/i in windows.Find(window) + 1 to length(windows))
		var/datum/f13_window/later = windows[i]
		if(later.small && later.home == window.home && later.anchor == window.anchor)
			return FALSE
	return TRUE

/// Closes what is below a line that was clicked again. Returns whether there was something.
/datum/f13_terminal/proc/fold_up(key)
	var/view = view_id()
	for(var/datum/f13_window/window as anything in windows)
		if(window.small && window.anchor == key && window.home == view)
			qdel(window)
			. = TRUE
	if(.)
		send()

/// Puts the lines of a small window below the one it belongs to
/datum/f13_terminal/proc/unfold(datum/f13_window/window)
	var/list/page = cards
	inner = window
	cards = list()
	window.build()
	var/list/parts = cards
	if(window.search && length(parts))
		card("sift")
		var/list/item = f13_item("", "sift")
		item["input"] = window.search
		item["value"] = window.query
		item["max"] = 60
		item["quick"] = TRUE
		item["focus"] = window.typed_in
		put(item)
		var/list/first = parts[1]["rows"]
		var/index = 1
		while(index <= length(first) && first[index]["note"])
			index++
		first.Insert(index, card["rows"])
		parts -= list(card)

	var/list/spot
	var/index
	for(var/list/part as anything in window.anchor ? page : null)
		if(spot && part["id"] != window.anchor_card)
			continue
		var/list/rows = part["rows"]
		for(var/i in 1 to length(rows))
			var/list/row = rows[i]
			var/found = (row["key"] == window.anchor)
			if(found)
				row["on"] = TRUE
			for(var/list/chip as anything in row["chips"])
				if(chip["key"] == window.anchor)
					found = TRUE
					chip["on"] = TRUE
			if(found)
				spot = part
				index = i
				break

	var/list/lines = list()
	if(!spot && !istype(window, /datum/f13_window/ask)) // nothing above it says what it is
		card("name")
		var/list/item = f13_item(uppertext(f13_plain(window.title)), color = F13_AMBER)
		item["chips"] = list(f13_item("CLOSE", "cancel"))
		put(item)
		lines += card["rows"]
		cards.len--
	for(var/list/part as anything in parts)
		if(part["title"] && length(parts) > 1)
			lines += list(list("text" = part["title"], "color" = F13_DIM, "right" = part["badge"]))
		lines += part["rows"]
	cards = page
	inner = null
	if(spot)
		for(var/list/line as anything in lines)
			line["sub"] = TRUE
		var/list/rows = spot["rows"]
		rows.Insert(index + 1, lines)
	else
		cards.Insert(1, list(list("id" = "top[REF(window)]", "rows" = lines)))

/// Takes a window that is being deleted out of the strip
/datum/f13_terminal/proc/forget_window(datum/f13_window/window)
	windows -= window
	if(front == window)
		front = (window.from in windows) ? window.from : null
		query = ""
	else if(!window.small)
		window.typed_in = FALSE // it wasn't what they were typing in
	if(window.typed_in && terminal_ready && owner)
		winset(owner, "mapwindow.map", "focus=true")
	for(var/datum/f13_window/other as anything in windows)
		if(other.from != window)
			continue
		other.from = null
		if(other.small && other.home) // the line it was below is gone
			qdel(other)
	if(owner?.f13_terminal == src) // else the terminal itself is going
		fit_front()
	if(!length(windows) && revealed)
		addtimer(CALLBACK(src, PROC_REF(put_back)), 0.3 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/f13_terminal/proc/close_window(datum/f13_window/window)
	if(window in windows)
		qdel(window)
	send()

/// Puts away what was only opened to show a window
/datum/f13_terminal/proc/put_back()
	if(length(windows) || !revealed || !owner)
		return
	var/panels = revealed
	revealed = 0
	toggle_panel(panels, TRUE)

// ---------------------------------------------------------------- a question

/datum/f13_window/ask
	title = "QUESTION"
	small = TRUE
	/// text, number, list, color, confirm, choice (a button for each), key (one they press) or file
	var/kind
	var/message
	var/default
	var/max = 250
	var/multiline = FALSE
	var/list/choices
	/// What the choices are called, and which of them fit what is being looked for
	var/list/names
	var/list/fitting
	var/fits
	/// For a file, what sort of file and where the game has those
	var/file_kind
	var/folder
	/// How long it waits for an answer, if not forever
	var/timeout
	var/answer
	var/done = FALSE
	/// The mob that was asked. Becoming another calls it off.
	var/datum/weakref/asked

/datum/f13_window/ask/Destroy()
	done = TRUE
	return ..()

/datum/f13_window/ask/usable()
	return asked?.resolve() == terminal.owner.mob

/datum/f13_window/ask/build()
	card("ask")
	var/list/head = f13_item(message || title, color = F13_AMBER)
	head["note"] = TRUE
	var/list/chips = list()
	switch(kind)
		if("confirm")
			head["chips"] = list(f13_item(uppertext(choices[1]), "answer", TRUE), f13_item(uppertext(choices[2]), "cancel"))
			put(head)
			return
		if("choice")
			put(head)
			for(var/i in 1 to length(choices))
				chips += list(f13_item(uppertext(choices[i]), "answer", i))
			buttons("", chips)
			return
		if("list")
			if(length(choices) > F13_SIFTED)
				search = "Find"
			head["chips"] = list(f13_item("CANCEL", "cancel"))
			put(head)
			put_choices()
		if("key")
			put(head)
			var/list/item = f13_item("", "answer")
			item["input"] = "Press a key"
			item["keys"] = TRUE
			item["focus"] = TRUE
			put(item)
			buttons("", list(f13_item("UNBIND", "answer", "clear"), f13_item("CANCEL", "cancel")))
		if("color")
			head["chips"] = list(f13_item("CANCEL", "cancel"))
			put(head)
			var/list/item = f13_item("", "answer")
			item["swatches"] = default || "#ffffff"
			put(item)
		if("file")
			head["chips"] = list(f13_item("BROWSE", "answer", F13_BROWSE), f13_item("CANCEL", "cancel"))
			put(head)
			put_files()
		else
			head["chips"] = list(f13_item("CANCEL", "cancel"))
			put(head)
			var/list/item = f13_item("", "answer")
			item["input"] = (kind == "number") ? "Number" : "Type here"
			item["value"] = isnull(default) ? "" : "[default]"
			item["max"] = max
			item["button"] = "OK"
			item["focus"] = TRUE
			item["empty"] = TRUE // an empty line can be the answer
			if(kind == "number")
				item["number"] = TRUE
			if(multiline)
				item["area"] = TRUE
			put(item)

/// What can be picked, next to each other if the names are short enough for that
/datum/f13_window/ask/proc/put_choices()
	if(!names) // there can be thousands, and this is done again every time anything in the terminal changes
		names = list()
		for(var/i in 1 to length(choices))
			names += "[choices[i]]"
	if(!fitting || fits != query)
		fits = query
		fitting = list()
		for(var/i in 1 to length(names))
			if(sought(names[i]))
				fitting += i
	var/list/found = list()
	var/short = (length(names) <= F13_MAX_LINES)
	for(var/i in fitting)
		if(length(found) >= F13_MAX_LINES)
			break
		var/list/item = f13_item(names[i], "answer", i)
		item["on"] = (!isnull(default) && choices[i] == default)
		found += list(item)
		if(length_char(names[i]) > 26)
			short = FALSE
	if(!length(found))
		put(f13_item("Nothing found.", color = F13_DIM))
		return
	var/more = length(fitting) - length(found)
	if(short)
		buttons("", found)
	else
		for(var/list/item as anything in found)
			put(item)
	if(more > 0)
		put(f13_item("[more] more. Type part of a name to find it.", color = F13_DIM))

/// The ones they used before, and for staff the ones that are in the game
/datum/f13_window/ask/proc/put_files()
	var/list/recent = terminal.recent_files[file_kind]
	if(!length(query))
		for(var/i in 1 to length(recent))
			put(f13_item("[recent[i]]", "recent", i, right = "used before"))
	if(!folder || !terminal.owner.holder)
		return
	search = "Or find one in the game"
	if(!length(query))
		return
	if(!names)
		names = f13_game_files(folder)
	var/found = 0
	for(var/i in 1 to length(names))
		if(!sought(names[i]))
			continue
		if(++found > 20)
			put(f13_item("There are more. Type more of the name.", color = F13_DIM))
			break
		put(f13_item(copytext(names[i], length(folder) + 1), "game", i))
	if(!found)
		put(f13_item("Nothing found.", color = F13_DIM))

/// Every file in a folder of the game. It is only looked through once.
/proc/f13_game_files(folder)
	var/static/list/folders = list()
	if(!folders[folder])
		folders[folder] = sortList(pathwalk(folder))
	return folders[folder]

/datum/f13_window/ask/act(action, arg, params, text)
	switch(action)
		if("recent")
			var/list/recent = terminal.recent_files[file_kind]
			answer = (arg <= length(recent)) ? recent[arg] : null
		if("game")
			if(!terminal.owner.holder || !fexists(names[arg]))
				return TRUE
			answer = fcopy_rsc(names[arg])
		if("cancel")
			answer = null
		if("answer")
			switch(kind)
				if("confirm")
					answer = TRUE
				if("list", "choice")
					answer = choices[arg]
				if("file")
					answer = F13_BROWSE
				if("key")
					answer = arg || safe_json_decode(text)
				if("color")
					answer = f13_color(text)
				if("number")
					answer = text2num(text)
				else
					answer = copytext_char(text, 1, max + 1)
		else
			return FALSE
	finish()
	return TRUE

// ---------------------------------------------------------------- a page of html

/datum/f13_window/page
	var/id
	var/html
	var/version = 0
	/// Whether the terminal has this version of it
	var/sent = FALSE

/datum/f13_window/page/page_loaded()
	sent = FALSE

/datum/f13_window/page/build()
	var/key = "[REF(src)]-[version]"
	if(!sent && terminal.terminal_ready)
		sent = TRUE
		terminal.owner << output(list2params(list(key, html)), "f13_termwindow.f13_terminal:f13page")
	card("page")
	put(list("text" = "", "html" = key))

#endif

// ---------------------------------------------------------------- invitations

/// How long an invitation waits for an answer
#define F13_INVITE_TIME (60 SECONDS)

/mob
	/// What we were asked to join and didn't answer yet, by kind
	var/list/invitations

/datum/f13_invitation
	var/text
	/// Called when it is accepted, and when it is turned down
	var/datum/callback/accepted
	var/datum/callback/declined

/// Asks this mob to join something. It can go on playing, and answer in its terminal or chat within a minute.
/// * kind - what it is for. A new one takes the place of an old one of the same kind.
/mob/proc/invite(kind, text, datum/callback/accepted, datum/callback/declined)
	var/datum/f13_invitation/invitation = new
	invitation.text = text
	invitation.accepted = accepted
	invitation.declined = declined
	LAZYSET(invitations, kind, invitation)
	addtimer(CALLBACK(src, PROC_REF(drop_invitation), kind, invitation), F13_INVITE_TIME)
#ifdef F13_HUD_V13
	var/datum/f13_terminal/terminal = f13_owner(src)
	if(terminal)
		var/link = "byond://?src=[REF(terminal)];f13=invitation;id=[url_encode(kind)];answer="
		to_chat(src, span_notice("[text] <a href='[link]yes'>Join</a> <a href='[link]no'>Decline</a>"))
		terminal.send()
		return
#endif
	INVOKE_ASYNC(src, PROC_REF(ask_invitation), kind, text)

/mob/proc/ask_invitation(kind, text)
	answer_invitation(kind, alert(src, text, "Invitation", "Yes", "No") == "Yes")

/mob/proc/drop_invitation(kind, datum/f13_invitation/invitation)
	if(LAZYACCESS(invitations, kind) == invitation)
		LAZYREMOVE(invitations, kind)

/mob/proc/answer_invitation(kind, accept)
	var/datum/f13_invitation/invitation = LAZYACCESS(invitations, kind)
	if(!invitation || stat)
		to_chat(src, span_warning("That invitation is no longer open."))
		return
	LAZYREMOVE(invitations, kind)
	var/datum/callback/told = accept ? invitation.accepted : invitation.declined
	told?.Invoke()

#undef F13_INVITE_TIME
