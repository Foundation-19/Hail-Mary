// The line a player types in, shared by the bar under the chat and the one over the map.

// Sends F1 to F12 on to the game, so they do the same wherever the player clicked last. Returns whether it was one of them.
function F13Key(event, link) {
	if(!/^F([1-9]|1[0-2])$/.test(event.key) || event.target.entry && event.target.entry.keys) // one that is asked for is an answer
		return false;
	event.preventDefault();
	event.stopPropagation();
	if(event.repeat)
		return true;
	var held = ["Alt", "Ctrl", "Shift"].filter(function(name) { return event[name.toLowerCase() + "Key"]; });
	held.concat(event.key).forEach(function(key) { link.command("keyDown \"" + key + "\""); });
	[event.key].concat(held).forEach(function(key) { link.command("keyUp \"" + key + "\""); });
	return true;
}

// Talks to the game and to the window. A navigation that hasn't left yet is lost to the next one, so they take turns.
function F13Link(ref) {
	var waiting = [];
	function next() {
		location.href = waiting[0];
		setTimeout(function() {
			waiting.shift();
			if(waiting.length)
				next();
		}, 40);
	}
	function later(href) {
		waiting.push(href);
		if(waiting.length === 1)
			setTimeout(next, 0);
	}
	var link = {
		later: later,
		command: function(text) { later("byond://winset?command=" + encodeURIComponent(text)); },
		server: function(action, args) {
			var href = "byond://?src=" + ref + ";f13=" + action;
			for(var name in args)
				href += ";" + name + "=" + encodeURIComponent(args[name]);
			later(href);
		}
	};
	document.addEventListener("keydown", function(event) { F13Key(event, link); }, true);
	return link;
}

// An address can only be so long, so a long text is sent in parts
function F13Pieces(text) {
	var PIECE = 1500, parts = [""], room = PIECE;
	Array.from(text).forEach(function(letter) {
		var size = encodeURIComponent(letter).length;
		if(size > room) {
			parts.push("");
			room = PIECE;
		}
		parts[parts.length - 1] += letter;
		room -= size;
	});
	return parts;
}

// The page has #entry, #to, #tag, #type and #count, and gives:
// channels - lists of an id and a label     link - its F13Link
// well() - the colour the text is on        fitted() - called when the height may have changed
// sent(text, stay) - called after Enter, with nothing if the line was empty
function F13Bar(page) {
	var COLORS = { say: "#e9e4d2", whisper: "#9fb4bd", me: "#e2b85c", looc: "#6fc7c1", ooc: "#7fa8ea", asay: "#f0806c", dsay: "#c79be6", schat: "#e69bc0", msay: "#8fd07a", cmd: "#d6c9a4" };
	var HINTS = { say: "Say something", whisper: "Whisper", me: "Describe what you do", looc: "Talk out of character, nearby", ooc: "Talk out of character", asay: "Talk to admins only", dsay: "Talk to the dead", schat: "Talk to all staff, event staff too", msay: "Talk to mentors and admins", cmd: "Type a command" };
	var SHORTHAND = { w: "whisper", e: "me", emote: "me", l: "looc", o: "ooc", s: "schat", staff: "schat", a: "asay", admin: "asay", m: "msay", mentor: "msay", d: "dsay", dead: "dsay" };
	var $ = function(id) { return document.getElementById(id); };
	var type = $("type"), entry = $("entry"), count = $("count"), tag = $("tag"), menu = $("to"), link = page.link;
	var target, keys = {}, history = [], recalled = -1, draft = "", indicating = false;

	function offer(channels) {
		keys = {};
		menu.textContent = "";
		channels.forEach(function(channel) {
			var button = keys[channel[0]] = document.createElement("button");
			button.label = channel[1];
			button.appendChild(document.createElement("b")).textContent = channel[1];
			button.appendChild(document.createElement("span")).textContent = button.title = HINTS[channel[0]];
			button.addEventListener("click", function() {
				aim(channel[0]);
				unfold(false);
				type.focus();
			});
			menu.appendChild(button);
		});
	}
	offer(page.channels);
	function unfold(open) {
		menu.classList.toggle("open", open);
		tag.classList.toggle("on", open);
		if(page.unfolded)
			page.unfolded(open);
	}
	function paint() {
		for(var name in keys)
			keys[name].style.setProperty("--to", F13.css(F13.readable(F13.parse(COLORS[name]), page.well(), F13.SMALL)));
		if(target)
			entry.style.setProperty("--to", keys[target].style.getPropertyValue("--to"));
	}
	function aim(name) {
		if(!keys[name] || name === target)
			return;
		if(target)
			keys[target].classList.remove("on");
		target = name;
		keys[name].classList.add("on");
		tag.textContent = keys[name].label;
		paint();
		type.placeholder = HINTS[name];
		indicate();
	}
	function turn(by) {
		var names = Object.keys(keys);
		aim(names[(names.indexOf(target) + by + names.length) % names.length]);
	}
	// others see that the character is about to speak
	function indicate() {
		var now = document.activeElement === type && !!type.value.trim() && (target === "say" || target === "me");
		if(now === indicating)
			return;
		indicating = now;
		link.server("typing", now ? { on: 1 } : {});
	}
	function fit() {
		type.style.height = "26px";
		type.style.height = Math.min(108, type.scrollHeight) + "px";
		var length = type.value.length;
		count.textContent = length > 200 ? length : "";
		count.classList.toggle("full", length >= type.maxLength);
		page.fitted();
	}
	function put(text) {
		type.value = text;
		type.setSelectionRange(text.length, text.length);
		fit();
		indicate();
	}
	function written() { return type.value.replace(/\s*\n\s*/g, " ").trim(); }
	function remember(text) {
		if(text && history[0] !== text)
			history.unshift(text);
		history.length = Math.min(history.length, 50);
	}
	function post(stay) {
		var text = written();
		remember(text);
		if(text && target === "cmd")
			link.command(text);
		else if(text) {
			indicating = false; // speaking clears it
			F13Pieces(text).forEach(function(part, index, parts) {
				link.server("type", index < parts.length - 1 ? { channel: target, text: part, more: 1 } : { channel: target, text: part });
			});
		}
		clear();
		page.sent(text, stay);
	}
	function clear() {
		recalled = -1;
		unfold(false);
		put("");
	}
	function recall(by) {
		var wanted = recalled + by;
		if(wanted < -1 || wanted >= history.length)
			return;
		if(recalled < 0)
			draft = type.value;
		recalled = wanted;
		put(wanted < 0 ? draft : history[wanted]);
	}
	type.addEventListener("input", function() {
		var slash = /^\/(\w+)\s/.exec(type.value);
		if(slash) {
			var name = SHORTHAND[slash[1].toLowerCase()] || slash[1].toLowerCase();
			if(keys[name]) {
				aim(name);
				type.value = type.value.slice(slash[0].length);
			}
		}
		recalled = -1;
		fit();
		indicate();
	});
	type.addEventListener("focus", indicate);
	type.addEventListener("blur", indicate);
	type.addEventListener("keydown", function(event) {
		if(event.isComposing)
			return;
		var key = event.key, open = menu.classList.contains("open");
		if(open && (key === "Enter" || key === "Escape"))
			unfold(false);
		else if(open && (key === "ArrowUp" || key === "ArrowDown"))
			turn(key === "ArrowUp" ? -1 : 1);
		else if(key === "Enter")
			post(event.shiftKey);
		else if(key === "Tab")
			turn(event.shiftKey ? -1 : 1);
		else if(key === "ArrowUp" && (recalled >= 0 || !type.value))
			recall(1);
		else if(key === "ArrowDown" && recalled >= 0)
			recall(-1);
		else
			return;
		event.preventDefault();
		event.stopPropagation();
	});
	tag.addEventListener("click", function() {
		unfold(!menu.classList.contains("open"));
		type.focus();
	});
	document.addEventListener("mousedown", function(event) {
		if(tag.contains(event.target) || menu.contains(event.target))
			event.preventDefault(); // stay in the bar
		else
			unfold(false);
	});

	return {
		aim: aim, paint: paint, fit: fit, post: post,
		target: function() { return target; },
		// Changes which channels there are
		offer: function(channels) {
			var had = target;
			target = null;
			offer(channels);
			if(had && !keys[had])
				this.drop(); // or what was meant for the staff would be said out loud
			aim(keys[had] ? had : "say");
		},
		// Starts the player typing. Any name that isn't a channel keeps the last one, and no text keeps what was already there.
		start: function(name, text) {
			var verb = /^(say|whisper|me|looc|ooc|asay|dsay|schat|msay) ?"?$/i.exec(text || "");
			if(verb) {
				name = verb[1].toLowerCase();
				text = "";
			}
			aim(name);
			window.focus();
			type.focus();
			if(text)
				put(text);
		},
		isEmpty: function() { return !written(); },
		// Empties the line. The up arrow gets it back.
		drop: function() {
			remember(written());
			clear();
		}
	};
}
