// Fallout 13 HUD v13 positions, generated from LAYOUT.txt (native 960x502).
// Comment out F13_HUD_V13 to get the old HUD back.
#define F13_HUD_V13

#ifdef F13_HUD_V13
// Item positions. Every equip proc already uses these macros, so worn items follow the new grid.
// Written as whole tiles plus 0-31 pixels (see f13_loc), so big item icons don't stretch the screen.
#undef ui_ears
#define ui_ears "WEST-4:16,NORTH-2:7"
#undef ui_head
#define ui_head "WEST-3:20,NORTH-2:7"
#undef ui_glasses
#define ui_glasses "WEST-2:24,NORTH-2:7"
#undef ui_neck
#define ui_neck "WEST-4:16,NORTH-3:8"
#undef ui_mask
#define ui_mask "WEST-3:20,NORTH-3:8"
#undef ui_back
#define ui_back "WEST-2:24,NORTH-3:8"
#undef ui_gloves
#define ui_gloves "WEST-4:16,NORTH-4:9"
#undef ui_sstore1
#define ui_sstore1 "WEST-3:20,NORTH-4:9"
#undef ui_oclothing
#define ui_oclothing "WEST-2:24,NORTH-4:9"
#undef ui_belt
#define ui_belt "WEST-4:16,NORTH-5:10"
#undef ui_iclothing
#define ui_iclothing "WEST-3:20,NORTH-5:10"
#undef ui_id
#define ui_id "WEST-2:24,NORTH-5:10"
#undef ui_storage1
#define ui_storage1 "WEST-4:16,NORTH-6:11"
#undef ui_shoes
#define ui_shoes "WEST-3:20,NORTH-6:11"
#undef ui_storage2
#define ui_storage2 "WEST-2:24,NORTH-6:11"
#endif
