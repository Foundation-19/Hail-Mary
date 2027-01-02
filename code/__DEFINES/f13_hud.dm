// The Fallout 13 HUD. Comment this out to get the old HUD back.
// It is here rather than with the rest of the HUD because anything compiled before it would quietly leave its F13 parts out.
#define F13_HUD_V13

/// The longest message a player can have next to their name in the list of players
#define F13_MAX_STATUS 86

/// The longest text that can be written in the terminal at once
#define F13_MAX_WRITTEN 8192

/// The longest page of html the terminal shows. Longer ones get a window of their own.
#define F13_MAX_PAGE 300000

/// How wide and high an uploaded profile picture can be, in pixels
#define PROFILE_PICTURE_MAX_DIMENSION 320
