// Fallout 13 HUD v13 positions, generated from LAYOUT.txt (native 960x502).
// Comment out F13_HUD_V13 to get the old HUD back.
#define F13_HUD_V13

#ifdef F13_HUD_V13
// The parts of the window a player can close. Saved in preferences, so don't renumber them.
#define F13_PANEL_GEAR (1<<0)
#define F13_PANEL_VITALS (1<<1)
#define F13_PANEL_SIDE (1<<2)
#define F13_PANEL_TERMINAL (1<<3)
#define F13_PANEL_CHAT (1<<4)
#define F13_PANEL_ALL (F13_PANEL_GEAR | F13_PANEL_VITALS | F13_PANEL_SIDE | F13_PANEL_TERMINAL | F13_PANEL_CHAT)

/// Height of the line to type in that opens over the map, in its page's own pixels
#define F13_SAY_HEIGHT 38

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
