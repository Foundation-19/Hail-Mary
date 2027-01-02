// The colours of the F13 monitors. Both the chat and the terminal page are built with this inside, so they always match.
// A look is only a glass, a text and an accent colour. The rest is worked out from those, and anything that wouldn't be readable
// on the glass is made lighter or darker until it is.
var F13 = (function() {
	// name: [label, glass, text, accent]
	var LOOKS = {
		green: ["GREEN", "#08140a", "#a9dfa4", "#e2b85c"],
		amber: ["AMBER", "#1a1105", "#efc27a", "#fff0c4"],
		ice: ["ICE", "#08161d", "#b9d9e6", "#ffdf9a"],
		teal: ["TEAL", "#05191a", "#93ddd3", "#f0c674"],
		vault: ["VAULT", "#0b1a36", "#c4d6f5", "#ffd84a"],
		violet: ["VIOLET", "#150c24", "#cfbff3", "#f2c46a"],
		rose: ["ROSE", "#200b18", "#f2b8d8", "#ffd9a0"],
		crimson: ["CRIMSON", "#1f0708", "#f0b3a6", "#ffc35c"],
		rust: ["RUST", "#1f1008", "#e8b08a", "#8fd3c8"],
		slate: ["SLATE", "#1b2128", "#cfd6de", "#8fc0ff"],
		mono: ["MONO", "#0d0d0d", "#d6d6d6", "#ffffff"],
		contrast: ["CONTRAST", "#000000", "#ffffff", "#ffe600"],
		paper: ["PAPER", "#e6dbbd", "#33291a", "#8a4b00"],
		daylight: ["DAYLIGHT", "#f2f2ee", "#1e2226", "#0b57a4"]
	};
	var BODY = 5.5, SMALL = 4.5; // how far the brightness of text has to be from what is behind it

	function parse(color) {
		if(color.charAt(0) === "#")
			return [1, 3, 5].map(function(at) { return parseInt(color.substr(at, 2), 16) / 255; }).concat(1);
		var n = color.match(/[\d.]+/g);
		return n ? [n[0] / 255, n[1] / 255, n[2] / 255, n.length > 3 ? +n[3] : 1] : [0, 0, 0, 0];
	}
	function css(c, alpha) {
		return "rgba(" + [0, 1, 2].map(function(i) { return Math.round(c[i] * 255); }).join(",") + "," + (alpha === undefined ? 1 : alpha) + ")";
	}
	function mix(a, b, amount) {
		return [0, 1, 2].map(function(i) { return a[i] + (b[i] - a[i]) * amount; });
	}
	function light(c) {
		var f = function(v) { return v <= .04045 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4); };
		return .2126 * f(c[0]) + .7152 * f(c[1]) + .0722 * f(c[2]);
	}
	function contrast(a, b) {
		var x = light(a), y = light(b);
		return (Math.max(x, y) + .05) / (Math.min(x, y) + .05);
	}
	// whether what is on this should be lighter than it
	function isDark(c) { return light(c) < .179; }
	function hsl(hue, s, l) { // the hue goes from 0 to 6
		var a = s * Math.min(l, 1 - l);
		return [0, 8, 4].map(function(n) {
			var k = (n + hue * 2) % 12;
			return l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1));
		});
	}
	function toHsl(c) {
		var max = Math.max(c[0], c[1], c[2]), min = Math.min(c[0], c[1], c[2]), d = max - min, l = (max + min) / 2;
		var hue = !d ? 0 : max === c[0] ? ((c[1] - c[2]) / d + 6) % 6 : max === c[1] ? (c[2] - c[0]) / d + 2 : (c[0] - c[1]) / d + 4;
		return [hue, d ? d / (1 - Math.abs(2 * l - 1)) : 0, l];
	}
	function isGrey(c) { return Math.max(c[0], c[1], c[2]) - Math.min(c[0], c[1], c[2]) < .08; }

	// the colour itself if it can be read on `back`, else the nearest one of its hue that can
	function readable(c, back, ratio) {
		ratio = ratio || BODY;
		if(contrast(c, back) >= ratio)
			return c;
		var parts = toHsl(c), hue = parts[0], s = Math.min(parts[1], .78), l = parts[2], up = isDark(back);
		if(up && hue > 3.7 && hue < 4.6) // pure blue turns purple as it gets paler
			hue = 3.6;
		for(; l > 0 && l < 1; l += up ? .02 : -.02) {
			var better = hsl(hue, s, l);
			if(contrast(better, back) >= ratio)
				return better;
		}
		return up ? [1, 1, 1] : [0, 0, 0];
	}

	// [glass, text, accent] for what the player chose
	function colors(settings) {
		if(settings.phosphor === "custom") {
			var hue = (settings.hue || 0) / 60, shade = settings.shade || 0;
			// either a dark or a pale glass, as nothing reads well on one in between
			var glass = hsl(hue, .5, shade < 50 ? .03 + shade * .0034 : .8 + (shade - 50) * .003);
			var text = hsl((settings.ink || 0) / 60, .65, isDark(glass) ? .8 : .2);
			return [glass, text, parse(isDark(glass) ? "#ffdf9a" : "#8a4b00")];
		}
		return (LOOKS[settings.phosphor] || LOOKS.green).slice(1).map(parse);
	}

	// Gives a page its look. Returns the glass colour, for fitting other text to.
	function wear(settings) {
		var chosen = colors(settings), glass = chosen[0], dark = isDark(glass), root = document.documentElement;
		var far = dark ? [1, 1, 1] : [0, 0, 0];
		var text = readable(chosen[1], glass), lit = readable(chosen[2], glass), dim = readable(mix(text, glass, .45), glass, SMALL);
		var well = mix(glass, dark ? [0, 0, 0] : [1, 1, 1], .4);
		var vars = {
			glass: css(glass), well: css(well), fg: css(text), dim: css(dim), lit: css(lit),
			bright: css(mix(text, far, .5)),
			line: css(mix(glass, text, .3)),
			warn: css(readable(parse("#e59a55"), glass)),
			bad: css(readable(parse("#e8705c"), glass)),
			"on-dim": css(readable(glass, dim, SMALL)),
			"on-lit": css(readable(glass, lit, SMALL)),
			mark: css(lit, .17), veil: css(text, .09), "veil-2": css(text, .17), "veil-3": css(text, .32),
			glow: css(text, dark ? .2 : 0),
			edge: "rgba(0,0,0," + (dark ? .34 : .16) + ")",
			scan: "rgba(0,0,0," + (dark ? .13 : .045) + ")"
		};
		for(var name in vars)
			root.style.setProperty("--" + name, vars[name]);
		root.classList.toggle("lines", settings.lines !== false);
		return { glass: glass, well: well, text: text, lit: lit };
	}

	return { LOOKS: LOOKS, SMALL: SMALL, parse: parse, css: css, readable: readable, hsl: hsl, toHsl: toHsl, isGrey: isGrey, colors: colors, wear: wear };
})();
