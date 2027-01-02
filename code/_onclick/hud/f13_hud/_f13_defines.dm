// Fallout 13 HUD v13 positions, generated from LAYOUT.txt (native 960x502).
// F13_HUD_V13 is in code/__DEFINES/f13_hud.dm
#ifdef F13_HUD_V13
// The parts of the window a player can close. Saved in preferences, so don't renumber them.
#define F13_PANEL_GEAR (1<<0)
#define F13_PANEL_VITALS (1<<1)
#define F13_PANEL_SIDE (1<<2)
#define F13_PANEL_TERMINAL (1<<3)
#define F13_PANEL_CHAT (1<<4)
#define F13_PANEL_ALL (F13_PANEL_GEAR | F13_PANEL_VITALS | F13_PANEL_SIDE | F13_PANEL_TERMINAL | F13_PANEL_CHAT)

// How a line on the terminal is coloured
#define F13_TEXT ""
#define F13_DIM "dim"
#define F13_OFF "off" // as dim, but what is on the right is too: something they can't do
#define F13_AMBER "amber"
#define F13_GOOD "good"
#define F13_BADC "bad"

/// How many actions can be starred on the terminal
#define F13_MAX_STARS 12
/// How many choices a question can have before it gets a field to find one with
#define F13_SIFTED 12
/// The answer to f13_ask_file() that wants one from their computer
#define F13_BROWSE "browse"

/// The most windows a player can have open. The one that wasn't looked at for longest makes room.
#define F13_MAX_WINDOWS 6
/// The most lines a list in a window shows at once
#define F13_MAX_LINES 80

/// Height of the line to type in that opens over the map, in its page's own pixels
#define F13_SAY_HEIGHT 38
/// The same for the console below the title screen, and for when it is too narrow to have everything next to each other
#define F13_LOBBY_HEIGHT 104
#define F13_LOBBY_TALL 166
#define F13_LOBBY_NARROW 720

// Item positions on the gear panel, which is a map control of its own (see f13_loc). Every equip proc already uses these
// macros, so worn items follow the grid.
#undef ui_ears
#define ui_ears "f13_gear:1:11,14:2"
#undef ui_head
#define ui_head "f13_gear:2:15,14:2"
#undef ui_glasses
#define ui_glasses "f13_gear:3:19,14:2"
#undef ui_neck
#define ui_neck "f13_gear:1:11,13:3"
#undef ui_mask
#define ui_mask "f13_gear:2:15,13:3"
#undef ui_back
#define ui_back "f13_gear:3:19,13:3"
#undef ui_gloves
#define ui_gloves "f13_gear:1:11,12:4"
#undef ui_sstore1
#define ui_sstore1 "f13_gear:2:15,12:4"
#undef ui_oclothing
#define ui_oclothing "f13_gear:3:19,12:4"
#undef ui_belt
#define ui_belt "f13_gear:1:11,11:5"
#undef ui_iclothing
#define ui_iclothing "f13_gear:2:15,11:5"
#undef ui_id
#define ui_id "f13_gear:3:19,11:5"
#undef ui_storage1
#define ui_storage1 "f13_gear:1:11,10:6"
#undef ui_shoes
#define ui_shoes "f13_gear:2:15,10:6"
#undef ui_storage2
#define ui_storage2 "f13_gear:3:19,10:6"
#endif
