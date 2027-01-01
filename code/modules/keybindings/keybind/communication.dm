/datum/keybinding/client/communication
	category = CATEGORY_COMMUNICATION

// Run by the client itself. The F13 HUD has a chat bar of its own, others start the verb in BYOND's input.
#ifdef F13_HUD_V13
#define TYPE_COMMAND(channel) ("\"F13-Type " + channel + "\"")
#else
#define TYPE_COMMAND(channel) channel
#endif

/datum/keybinding/client/communication/say
	hotkey_keys = list("CtrlT")
	classic_keys = list("Unbound")
	name = "Say"
	full_name = "IC Say"
	clientside = TYPE_COMMAND("say")

/datum/keybinding/client/communication/ooc
	hotkey_keys = list("O")
	name = "OOC"
	full_name = "Out Of Character Say (OOC)"
	clientside = TYPE_COMMAND("ooc")

/datum/keybinding/client/communication/me
	hotkey_keys = list("CtrlM")
	classic_keys = list("Unbound")
	name = "Me"
	full_name = "Me (emote)"
	clientside = TYPE_COMMAND("me")

//indicators
/datum/keybinding/client/communication/say_with_indicator
	hotkey_keys = list("T")
	name = "say_with_indicator"
	full_name = "Say with Typing Indicator"

/datum/keybinding/client/communication/say_with_indicator/down(client/user)
#ifdef F13_HUD_V13
	user.f13_terminal?.type_in("say")
#else
	var/mob/M = user.mob
	M.say_typing_indicator()
#endif
	return TRUE

/datum/keybinding/client/communication/me_with_indicator
	hotkey_keys = list("M")
	name = "me_with_indicator"
	full_name = "Me (emote) with Typing Indicator"

/datum/keybinding/client/communication/me_with_indicator/down(client/user)
#ifdef F13_HUD_V13
	user.f13_terminal?.type_in("me")
#else
	var/mob/M = user.mob
	M.me_typing_indicator()
#endif
	return TRUE

/datum/keybinding/client/communication/whisper
	hotkey_keys = list("Y")
	name = "Whisper"
	full_name = "Whisper"
	clientside = TYPE_COMMAND("whisper")

/datum/keybinding/client/communication/looc
	hotkey_keys = list("L")
	name = "LOOC"
	full_name = "Local Out of Character chat"
	clientside = TYPE_COMMAND("looc")

/datum/keybinding/client/communication/toggle_indicator
	hotkey_keys = list("N")
	name = "toggle_indicator"
	full_name = "Toggle Typing Indicator"
	description = ""

/datum/keybinding/client/communication/toggle_indicator/down(client/user)
	var/mob/M = user.mob
	M.toggle_typing_indicator()
	return TRUE

#undef TYPE_COMMAND
