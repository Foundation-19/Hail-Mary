#define DEFAULT_SLOT_AMT	2
#define HANDS_SLOT_AMT		2
#define BACKPACK_SLOT_AMT	4

GLOBAL_LIST_EMPTY(preferences_datums)

/datum/preferences
	var/client/parent
	//doohickeys for savefiles
	var/path
	var/vr_path
	var/default_slot = 1				//Holder so it doesn't default to slot 1, rather the last one used
	var/max_save_slots = 30

	//non-preference stuff
	var/muted = 0
	var/last_ip
	var/last_id
	var/log_clicks = FALSE

	var/icon/custom_holoform_icon
	var/list/cached_holoform_icons
	var/last_custom_holoform = 0

	//Cooldowns for saving/loading. These are four are all separate due to loading code calling these one after another
	var/saveprefcooldown
	var/loadprefcooldown
	var/savecharcooldown
	var/loadcharcooldown

	//game-preferences
	var/lastchangelog = ""				//Saved changlog filesize to detect if there was a change
	var/rules_accepted = FALSE			//Whether the player has accepted the server rules (saved to disk)
	var/ooccolor = "#c43b23"
	var/aooccolor = "#ce254f"
	var/enable_tips = TRUE
	var/tip_delay = 500 //tip delay in milliseconds

	//Antag preferences
	var/list/be_special = list()		//Special role selection
	var/tmp/old_be_special = 0			//Bitflag version of be_special, used to update old savefiles and nothing more
										//If it's 0, that's good, if it's anything but 0, the owner of this prefs file's antag choices were,
										//autocorrected this round, not that you'd need to check that.

	var/UI_style = null
	var/buttons_locked = FALSE
	var/hotkeys = FALSE
	var/chat_on_map = TRUE
	var/max_chat_length = CHAT_MESSAGE_MAX_LENGTH
	var/see_chat_non_mob = TRUE
	///Whether emotes will be displayed on runechat. Requires chat_on_map to have effect. Boolean.
	var/see_rc_emotes = TRUE

	/// Custom Keybindings
	var/list/key_bindings = list()
	/// List with a key string associated to a list of keybindings. Unlike key_bindings, this one operates on raw key, allowing for binding a key that triggers regardless of if a modifier is depressed as long as the raw key is sent.
	var/list/modless_key_bindings = list()

	var/tgui_fancy = TRUE
	var/tgui_lock = TRUE
	var/windowflashing = TRUE
	var/toggles = TOGGLES_DEFAULT
	var/db_flags
	var/chat_toggles = TOGGLES_DEFAULT_CHAT
	var/ghost_form = "ghost"
	var/ghost_orbit = GHOST_ORBIT_CIRCLE
	var/ghost_accs = GHOST_ACCS_DEFAULT_OPTION
	var/ghost_others = GHOST_OTHERS_DEFAULT_OPTION
	var/ghost_hud = 1
	var/inquisitive_ghost = 1
	var/allow_midround_antag = 1
	var/preferred_map = null
	var/preferred_chaos = null
	var/pda_style = MONO
	var/pda_color = "#808000"
	var/pda_skin = PDA_SKIN_CLASSIC

	var/uses_glasses_colour = 0

	//character preferences
	var/real_name						//our character's name
	var/be_random_name = 0				//whether we'll have a random name every round
	var/be_random_body = 0				//whether we'll have a random body every round
	var/auto_identify_faction_radio = FALSE	//whether we automatically reveal our real name when speaking on our faction's secure radio channel
	var/gender = MALE					//gender of character (well duh)
	var/age = 30						//age of character
	var/underwear = "Nude"				//underwear type
	var/undie_color = "FFFFFF"
	var/undershirt = "Nude"				//undershirt type
	var/shirt_color = "FFFFFF"
	var/socks = "Nude"					//socks type
	var/socks_color = "FFFFFF"
	var/backbag = DBACKPACK				//backpack type
	var/jumpsuit_style = PREF_SUIT		//suit/skirt
	var/hair_style = "Bald"				//Hair type
	var/hair_color = "000000"				//Hair color
	var/facial_hair_style = "Shaved"	//Face hair type
	var/facial_hair_color = "000000"		//Facial hair color
	var/skin_tone = "caucasian1"		//Skin color
	var/use_custom_skin_tone = FALSE
	var/left_eye_color = "000000"		//Eye color
	var/right_eye_color = "000000"
	var/eye_type = DEFAULT_EYES_TYPE	//Eye type
	var/split_eye_colors = FALSE
	var/datum/species/pref_species = new /datum/species/human()	//Mutant race
	var/list/features = list(
		"flavor_text" = "",
		"silicon_flavor_text" = "",
		"ooc_notes" = "",
		"body_model" = MALE,
		"body_size" = RESIZE_DEFAULT_SIZE,
		"color_scheme" = OLD_CHARACTER_COLORING,
		"chat_color" = "whoopsie"
		)

	var/custom_speech_verb = "default" //if your say_mod is to be something other than your races
	var/custom_tongue = "default" //if your tongue is to be something other than your races
	var/modified_limbs = list() //prosthetic/amputated limbs
	var/chosen_limb_id //body sprite selected to load for the users limbs, null means default, is sanitized when loaded

	/// Security record note section
	var/security_records
	/// Medical record note section
	var/medical_records

	var/list/custom_names = list()
	var/preferred_ai_core_display = "Blue"
	var/prefered_security_department = SEC_DEPT_RANDOM
	var/custom_species = null

	//Quirk list
	var/list/all_quirks = list()

	//Chosen Family Heirloom item, stored as a 1-based index into GLOB.family_heirloom_choices; null/0 = random per job, legacy behavior
	var/heirloom_choice = null

	//Quirk category currently selected
	var/quirk_category = QUIRK_POSITIVE
	//S.P.E.C.I.A.L. stat tab currently shown in the Beneficial perk screen (a "special_x" var name)
	var/perk_stat_tab = "special_s"
	var/perk_faction_tab = "GENERAL" //sub-tab shown inside the OTHER perk tab
	//Scroll offset of the Traits & Perks window, so a click does not jump back to the top
	var/perk_scroll = 0

	//Job preferences 2.0 - indexed by job title , no key or value implies never
	var/list/job_preferences = list()

	// Want randomjob if preferences already filled - Donkie
	var/joblessrole = RETURNTOLOBBY  //defaults to returning to lobby

	// 0 = character settings, 1 = game preferences
	var/current_tab = SETTINGS_TAB

	var/unlock_content = 0

	var/list/ignoring = list()

	var/clientfps = 0

	var/parallax

	var/ambientocclusion = TRUE
	var/auto_fit_viewport = TRUE
#ifdef F13_HUD_V13
	/// The side panels put away (F13_PANEL_ flags), and the share of the window the chat and terminal were dragged to
	var/f13_hidden = 0
	var/f13_side_share
	var/f13_terminal_share
	/// The same while a window that needs room is open in the terminal
	var/f13_big_side_share
	var/f13_big_terminal_share
	var/f13_fullscreen = FALSE
	/// How the chat looks, as the json its page keeps
	var/f13_chat_settings
	/// What is starred and folded on the terminal, as json
	var/f13_terminal_settings
#endif

	var/uplink_spawn_loc = UPLINK_PDA

	var/hud_toggle_flash = TRUE
	var/hud_toggle_color = "#ffffff"

	var/list/exp = list()
	/// exp types for which this player is individually exempt from playtime requirements (assoc: type -> TRUE)
	var/list/exp_type_exempt = list()
	var/list/menuoptions

	var/list/job_whitelists = list()

	var/action_buttons_screen_locs = list()

	//good stuff
	var/cb_toggles = AIM_CURSOR_ON

	//backgrounds
	var/mutable_appearance/character_background
	var/icon/bgstate = "steel"
	var/list/bgstate_options = list("000", "midgrey", "FFF", "white", "steel", "techmaint", "dark", "plating", "reinforced")

	var/show_mismatched_markings = FALSE //determines whether or not the markings lists should show markings that don't match the currently selected species. Intentionally left unsaved.

	var/no_tetris_storage = FALSE

	///loadout stuff
	var/gear_points = 12
	var/list/gear_categories
	var/list/chosen_gear = list()
	var/list/loadout_data = list()
	var/loadout_slot = 1 //goes from 1 to MAXIMUM_LOADOUT_SAVES
	var/gear_category
	var/gear_subcategory

	var/screenshake = 100
	var/damagescreenshake = 2
	var/arousable = TRUE
	var/widescreenpref = FALSE
	var/end_of_round_deathmatch = FALSE
	var/autostand = TRUE
	var/auto_ooc = FALSE

	/// If we have persistent scars enabled
	var/persistent_scars = TRUE
	/// We have 5 slots for persistent scars, if enabled we pick a random one to load (empty by default) and scars at the end of the shift if we survived as our original person
	var/list/scars_list = list("1" = "", "2" = "", "3" = "", "4" = "", "5" = "")
	/// Which of the 5 persistent scar slots we randomly roll to load for this round, if enabled. Actually rolled in [/datum/preferences/proc/load_character(slot)]
	var/scars_index = 1

	var/hide_ckey = FALSE //pref for hiding if your ckey shows round-end or not

	var/special_s = SPECIAL_DEFAULT_ATTR_VALUE
	var/special_p = SPECIAL_DEFAULT_ATTR_VALUE
	var/special_e = SPECIAL_DEFAULT_ATTR_VALUE
	var/special_c = SPECIAL_DEFAULT_ATTR_VALUE
	var/special_i = SPECIAL_DEFAULT_ATTR_VALUE
	var/special_a = SPECIAL_DEFAULT_ATTR_VALUE
	var/special_l = SPECIAL_DEFAULT_ATTR_VALUE

	/// Associative list: matchmaking_prefs[/datum/matchmaking_pref subtype] -> number of desired matches
	var/list/matchmaking_prefs = list()


/datum/preferences/New(client/C)
	parent = C

	for(var/custom_name_id in GLOB.preferences_custom_names)
		custom_names[custom_name_id] = get_default_name(custom_name_id)

	UI_style = GLOB.available_ui_styles[1]
	if(istype(C))
		if(!IsGuestKey(C.key))
			load_path(C.ckey)
			unlock_content = C.IsByondMember() || C.is_staff()
			if(unlock_content)
				max_save_slots = 30
	var/loaded_preferences_successfully = load_preferences()
	if(loaded_preferences_successfully)
		if(load_character())
			return
	//we couldn't load character data so just randomize the character appearance + name
	random_character()		//let's create a random character then - rather than a fat, bald and naked man.
	key_bindings = deepCopyList(GLOB.hotkey_keybinding_list_by_key) // give them default keybinds and update their movement keys
	C?.ensure_keys_set(src)
	real_name = pref_species.random_name(gender,1)
	if(!loaded_preferences_successfully)
		save_preferences()
	save_character()		//let's save this new random character so it doesn't keep generating new ones.
	menuoptions = list()
	return

#define APPEARANCE_CATEGORY_COLUMN "<td valign='top' width='17%'>"
#define ERP_CATEGORY_ROW "<tr valign='top' width='17%'>"
#define MAX_MUTANT_ROWS 5

/datum/preferences/proc/ShowChoices(mob/user)
	if(!user || !user.client)
		return

	if(CONFIG_GET(flag/use_role_whitelist))
		user.client.set_job_whitelist_from_db()

	// Game Preferences/Keybindings never affect appearance, so skip the expensive
	// mannequin re-equip + icon regen
	var/nested = !!f13_owner(user) // the terminal's window has its own tabs, buttons and character
	if(!nested && current_tab != GAME_PREFERENCES_TAB && current_tab != KEYBINDINGS_TAB)
		update_preview_icon(current_tab)
	if(nested && (current_tab == SETTINGS_TAB || current_tab == APPEARANCE_TAB || current_tab == LOADOUT_TAB || current_tab == KEYBINDINGS_TAB) && f13_setup(user, "main")) // it puts these together itself
		return
	var/list/dat = list("<center>")

	if(!nested)
		dat += "<a href='?_src_=prefs;preference=tab;tab=[SETTINGS_TAB]' [current_tab == SETTINGS_TAB ? "class='linkOn'" : ""]>Character Settings</a>"
		dat += "<a href='?_src_=prefs;preference=tab;tab=[APPEARANCE_TAB]' [current_tab == APPEARANCE_TAB ? "class='linkOn'" : ""]>Character Appearance</a>"
		dat += "<a href='?_src_=prefs;preference=tab;tab=[LOADOUT_TAB]' [current_tab == LOADOUT_TAB ? "class='linkOn'" : ""]>Loadout</a>"
		dat += "<a href='?_src_=prefs;preference=tab;tab=[GAME_PREFERENCES_TAB]' [current_tab == GAME_PREFERENCES_TAB ? "class='linkOn'" : ""]>Game Preferences</a>"
		dat += "<a href='?_src_=prefs;preference=tab;tab=[KEYBINDINGS_TAB]' [current_tab == KEYBINDINGS_TAB ? "class='linkOn'" : ""]>Keybindings</a>"

	if(!path && !nested)
		dat += "<div class='notice'>Please create an account to save your preferences</div>"

	dat += "</center>"

	if(!nested)
		dat += "<HR>"

	switch(current_tab)
		if(SETTINGS_TAB) // Character Settings#
			if(path)
				var/savefile/S = new /savefile(path)
				if(S)
					dat += "<center>"
					var/name
					var/unspaced_slots = 0
					for(var/i=1, i<=max_save_slots, i++)
						unspaced_slots++
						if(unspaced_slots > 4)
							dat += "<br>"
							unspaced_slots = 0
						S.cd = "/character[i]"
						S["real_name"] >> name
						if(!name)
							name = "Character[i]"
						dat += "<a style='white-space:nowrap;' href='?_src_=prefs;preference=changeslot;num=[i];' [i == default_slot ? "class='linkOn'" : ""]>[name]</a> "
					dat += "</center>"

			dat += "<center><h2>Occupation Choices</h2>"
			dat += "<a href='?_src_=prefs;preference=job;task=menu'>Set Occupation Preferences</a><br></center>"
			if(CONFIG_GET(flag/roundstart_traits))
				dat += "<center><h2>Traits &amp; Perks</h2>"
				dat += "<a href='?_src_=prefs;preference=trait;task=menu'>Configure Traits &amp; Perks</a><br></center>"
				dat += "<center><b>On File:</b> [all_quirks.len ? all_quirks.Join(", ") : "None"]</center>"
			dat += "<center><h2>S.P.E.C.I.A.L</h2>"
			dat += "<a href='?_src_=prefs;preference=special;task=menu'>Allocate Points</a><br></center>"
			dat += "<table><tr><td width='340px' height='300px' valign='top'>"
			dat += "<h2>Identity</h2>"
			if(jobban_isbanned(user, "appearance"))
				dat += "<b>You are banned from using custom names and appearances. You can continue to adjust your characters, but you will be randomised once you join the game.</b><br>"
			dat += "<a style='display:block;width:100px' href='?_src_=prefs;preference=name;task=random'>Random Name</A> "
			dat += "<a style='display:block;width:150px' href='?_src_=prefs;preference=romanname;task=random'>Random Roman Name</A> "			
			dat += "<b>Always Random Name:</b><a style='display:block;width:30px' href='?_src_=prefs;preference=name'>[be_random_name ? "Yes" : "No"]</a><BR>"
			dat += "<b>Auto-identify on Faction Radio:</b><a style='display:block;width:30px' href='?_src_=prefs;preference=auto_identify_faction_radio'>[auto_identify_faction_radio ? "Yes" : "No"]</a><BR>"
			dat += "<span class='linkOff'>If enabled, your real name is automatically shown to others when you speak on your faction's own secure radio channel, instead of staying anonymous.</span><BR>"

			dat += "<b>Name:</b> "
			dat += "<a href='?_src_=prefs;preference=name;task=input'>[real_name]</a><BR>"

			dat += "<b>Gender:</b> <a href='?_src_=prefs;preference=gender;task=input'>[gender == MALE ? "Male" : (gender == FEMALE ? "Female" : (gender == PLURAL ? "Non-binary" : "Object"))]</a><BR>"
			dat += "<b>Age:</b> <a style='display:block;width:30px' href='?_src_=prefs;preference=age;task=input'>[age]</a><BR>"
			dat += "</td>"

			dat +="<td width='300px' height='300px' valign='top'>"
			dat += "<h2>Matchmaking preferences:</h2>"
			if(SSmatchmaking.initialized)
				for(var/datum/matchmaking_pref/match_pref as anything in SSmatchmaking.all_match_types)
					var/max_matches = initial(match_pref.max_matches)
					if(!max_matches)
						continue // Disabled.
					var/current_value = clamp((matchmaking_prefs[match_pref] || 0), 0, max_matches)
					var/set_name = !current_value ? "Disabled" : (max_matches == 1 ? "Enabled" : "[current_value]")
					dat += "<b>[initial(match_pref.pref_text)]:</b> <a href='?_src_=prefs;preference=set_matchmaking_pref;matchmake_type=[match_pref]'>[set_name]</a><br>"
			else
				dat += "<b>Loading matchmaking preferences...</b><br>"
				dat += "<b>Refresh once the game has finished setting up...</b><br>"
			dat += "</td>"

			dat += "<td valign='top'><b>Profile Picture:</b><BR>"
			if(profilePicture)
				var/rsc_name = show_profile_picture(user.client, profilePicture, "pref_[REF(parent)]", profilePictureRevision)
				dat += "<b>Picture:</b> <a href='?_src_=prefs;preference=ProfilePicture;task=input'><img src='[rsc_name]' width='125' height='auto' max-height='300'></a><BR>"
			else
				dat += "<b>Picture:</b> <a href='?_src_=prefs;preference=ProfilePicture;task=input'>Upload a picture!</a><BR>"
			dat += "</td>"

			/*
			dat += "<b>Special Names:</b><BR>"
			var/old_group
			for(var/custom_name_id in GLOB.preferences_custom_names)
				var/namedata = GLOB.preferences_custom_names[custom_name_id]
				if(!old_group)
					old_group = namedata["group"]
				else if(old_group != namedata["group"])
					old_group = namedata["group"]
					dat += "<br>"
				dat += "<a href ='?_src_=prefs;preference=[custom_name_id];task=input'><b>[namedata["pref_name"]]:</b> [custom_names[custom_name_id]]</a> "
			dat += "<br><br>"

			Records disabled until a use for them is found
			dat += "<b>Custom job preferences:</b><BR>"
			dat += "<a href='?_src_=prefs;preference=ai_core_icon;task=input'><b>Preferred AI Core Display:</b> [preferred_ai_core_display]</a><br>"
			dat += "<a href='?_src_=prefs;preference=sec_dept;task=input'><b>Preferred Security Department:</b> [prefered_security_department]</a><BR></td>"
			dat += "<br>Records</b><br>"
			dat += "<br><a href='?_src_=prefs;preference=security_records;task=input'><b>Security Records</b></a><br>"
			if(length_char(security_records) <= 40)
				if(!length(security_records))
					dat += "\[...\]"
				else
					dat += "[security_records]"
			else
				dat += "[TextPreview(security_records)]...<BR>"

			dat += "<br><a href='?_src_=prefs;preference=medical_records;task=input'><b>Medical Records</b></a><br>"
			if(length_char(medical_records) <= 40)
				if(!length(medical_records))
					dat += "\[...\]<br>"
				else
					dat += "[medical_records]"
			else
				dat += "[TextPreview(medical_records)]...<BR>"
			dat += "<br><b>Hide ckey: <a href='?_src_=prefs;preference=hide_ckey;task=input'>[hide_ckey ? "Enabled" : "Disabled"]</b></a><br>"
			*/
			dat += "</tr></table>"


		//Character Appearance
		if(APPEARANCE_TAB)
			if(path && !nested)
				var/savefile/S = new /savefile(path)
				if(S)
					dat += "<center>"
					var/name
					var/unspaced_slots = 0
					for(var/i=1, i<=max_save_slots, i++)
						unspaced_slots++
						if(unspaced_slots > 4)
							dat += "<br>"
							unspaced_slots = 0
						S.cd = "/character[i]"
						S["real_name"] >> name
						if(!name)
							name = "Character[i]"
						dat += "<a style='white-space:nowrap;' href='?_src_=prefs;preference=changeslot;num=[i];' [i == default_slot ? "class='linkOn'" : ""]>[name]</a> "
					dat += "</center>"

			dat += "<table><tr><td width='340px' height='300px' valign='top'>"
			dat += "<h2>Flavor Text</h2>"
			dat += "<a href='?_src_=prefs;preference=flavor_text;task=input'><b>Set Examine Text</b></a><br>"
			if(length(features["flavor_text"]) <= 40)
				if(!length(features["flavor_text"]))
					dat += "\[...\]"
				else
					dat += "[features["flavor_text"]]"
			else
				dat += "[TextPreview(features["flavor_text"])]...<BR>"
			dat += "<h2>Silicon Flavor Text</h2>"
			dat += "<a href='?_src_=prefs;preference=silicon_flavor_text;task=input'><b>Set Silicon Examine Text</b></a><br>"
			if(length(features["silicon_flavor_text"]) <= 40)
				if(!length(features["silicon_flavor_text"]))
					dat += "\[...\]"
				else
					dat += "[features["silicon_flavor_text"]]"
			else
				dat += "[TextPreview(features["silicon_flavor_text"])]...<BR>"
			dat += "<h2>OOC notes</h2>"
			dat += "<a href='?_src_=prefs;preference=ooc_notes;task=input'><b>Set OOC notes</b></a><br>"
			var/ooc_notes_len = length(features["ooc_notes"])
			if(ooc_notes_len <= 40)
				if(!ooc_notes_len)
					dat += "\[...\]"
				else
					dat += "[features["ooc_notes"]]"
			else
				dat += "[TextPreview(features["ooc_notes"])]...<BR>"
			dat += "<h2>Body</h2>"
			dat += "<b>Gender:</b><a style='display:block;width:100px' href='?_src_=prefs;preference=gender;task=input'>[gender == MALE ? "Male" : (gender == FEMALE ? "Female" : (gender == PLURAL ? "Non-binary" : "Object"))]</a><BR>"
			if(gender != NEUTER && pref_species.sexes)
				dat += "<b>Body Model:</b><a style='display:block;width:100px' href='?_src_=prefs;preference=body_model'>[features["body_model"] == MALE ? "Masculine" : "Feminine"]</a><BR>"
			dat += "<b>Limb Modification:</b><BR>"
			dat += "<a href='?_src_=prefs;preference=modify_limbs;task=input'>Modify Limbs</a><BR>"
			for(var/modification in modified_limbs)
				if(modified_limbs[modification][1] == LOADOUT_LIMB_PROSTHETIC)
					dat += "<b>[modification]: [modified_limbs[modification][2]]</b><BR>"
				else
					dat += "<b>[modification]: [modified_limbs[modification][1]]</b><BR>"
			dat += "<BR>"
			dat += "<b>Species:</b><a style='display:block;width:100px' href='?_src_=prefs;preference=species;task=input'>[pref_species.name]</a><BR>"
			dat += "<b>Runechat Color:</b><a style='display:block;width:100px' href='?_src_=prefs;preference=chat_color;task=input;background-color: #[features["chat_color"]]'>#[features["chat_color"]]</span></a><BR>"
			dat += "<b>Random Body:</b><a style='display:block;width:100px' href='?_src_=prefs;preference=all;task=random'>Randomize!</A><BR>"
			dat += "<b>Always Random Body:</b><a href='?_src_=prefs;preference=all'>[be_random_body ? "Yes" : "No"]</A><BR>"
			if(!nested)
				dat += "<br><b>Cycle background:</b><a style='display:block;width:100px' href='?_src_=prefs;preference=cycle_bg;task=input'>[bgstate]</a><BR>"
			var/use_skintones = pref_species.use_skintones
			if(use_skintones)
				dat += APPEARANCE_CATEGORY_COLUMN

				dat += "<h3>Skin Tone</h3>"

				dat += "<a style='display:block;width:100px' href='?_src_=prefs;preference=s_tone;task=input'>[use_custom_skin_tone ? "custom: <span style='border:1px solid #161616; background-color: [skin_tone];'>&nbsp;&nbsp;&nbsp;</span>" : skin_tone]</a><BR>"

			if (CONFIG_GET(number/body_size_min) != CONFIG_GET(number/body_size_max))
				dat += "<b>Sprite Size:</b> <a href='?_src_=prefs;preference=body_size;task=input'>[features["body_size"]*100]%</a><br>"

			if(!(NOEYES in pref_species.species_traits))
				dat += "<h3>Eye Type</h3>"
				dat += "</b><a style='display:block;width:100px' href='?_src_=prefs;preference=eye_type;task=input'>[eye_type]</a><BR>"
				if((EYECOLOR in pref_species.species_traits))
					if(!use_skintones)
						dat += APPEARANCE_CATEGORY_COLUMN
					if(left_eye_color != right_eye_color)
						split_eye_colors = TRUE
					dat += "<h3>Heterochromia</h3>"
					dat += "</b><a style='display:block;width:100px' href='?_src_=prefs;preference=toggle_split_eyes;task=input'>[split_eye_colors ? "Enabled" : "Disabled"]</a>"
					if(!split_eye_colors)
						dat += "<h3>Eye Color</h3>"
						dat += "<span style='border: 1px solid #161616; background-color: #[left_eye_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=eyes;task=input'>Change</a>"
						dat += "</td>"
					else
						dat += "<h3>Left Eye Color</h3>"
						dat += "<span style='border: 1px solid #161616; background-color: #[left_eye_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=eye_left;task=input'>Change</a>"
						dat += "<h3>Right Eye Color</h3>"
						dat += "<span style='border: 1px solid #161616; background-color: #[right_eye_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=eye_right;task=input'>Change</a><BR>"
						dat += "</td>"
				else if(use_skintones)
					dat += "</td>"

			if(HAIR in pref_species.species_traits)

				dat += APPEARANCE_CATEGORY_COLUMN

				dat += "<h3>Hair Style</h3>"

				dat += "<a style='display:block;width:100px' href='?_src_=prefs;preference=hair_style;task=input'>[hair_style]</a>"
				dat += "<a href='?_src_=prefs;preference=previous_hair_style;task=input'>&lt;</a> <a href='?_src_=prefs;preference=next_hair_style;task=input'>&gt;</a><BR>"
				dat += "<span style='border:1px solid #161616; background-color: #[hair_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=hair;task=input'>Change</a><BR>"

				// Coyote ADD: Hair gradients
				dat += "<h3>Hair Gradient</h3>"
				dat += "<a style='display:block;width:100px' href='?_src_=prefs;preference=grad_style;task=input'>[features_override["grad_style"]]</a>"
				dat += "<span style='border:1px solid #161616; background-color: #[features_override["grad_color"]];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=grad_color;task=input'>Change</a><BR>"
				// Coyote ADD: End

				dat += "<h3>Facial Hair Style</h3>"

				dat += "<a style='display:block;width:100px' href='?_src_=prefs;preference=facial_hair_style;task=input'>[facial_hair_style]</a>"
				dat += "<a href='?_src_=prefs;preference=previous_facehair_style;task=input'>&lt;</a> <a href='?_src_=prefs;preference=next_facehair_style;task=input'>&gt;</a><BR>"
				dat += "<span style='border: 1px solid #161616; background-color: #[facial_hair_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=facial;task=input'>Change</a><BR>"

				dat += "</td>"


			if(length(pref_species.allowed_limb_ids))
				if(!chosen_limb_id || !(chosen_limb_id in pref_species.allowed_limb_ids))
					chosen_limb_id = pref_species.limbs_id || pref_species.id
				dat += "<h3>Body sprite</h3>"
				dat += "<a style='display:block;width:100px' href='?_src_=prefs;preference=bodysprite;task=input'>[chosen_limb_id]</a>"

			dat += "</tr></table>"

			dat += "</td>"
			dat += "<table><tr><td width='340px' height='300px' valign='top'>"
			dat += "<h2>Clothing & Equipment</h2>"
			dat += "<b>Underwear:</b><a style='display:block;width:100px' href ='?_src_=prefs;preference=underwear;task=input'>[underwear]</a>"
			if(GLOB.underwear_list[underwear]?.has_color)
				dat += "<b>Underwear Color:</b> <span style='border:1px solid #161616; background-color: #[undie_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=undie_color;task=input'>Change</a><BR>"
			dat += "<b>Undershirt:</b><a style='display:block;width:100px' href ='?_src_=prefs;preference=undershirt;task=input'>[undershirt]</a>"
			if(GLOB.undershirt_list[undershirt]?.has_color)
				dat += "<b>Undershirt Color:</b> <span style='border:1px solid #161616; background-color: #[shirt_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=shirt_color;task=input'>Change</a><BR>"
			dat += "<b>Socks:</b><a style='display:block;width:100px' href ='?_src_=prefs;preference=socks;task=input'>[socks]</a>"
			if(GLOB.socks_list[socks]?.has_color)
				dat += "<b>Socks Color:</b> <span style='border:1px solid #161616; background-color: #[socks_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=socks_color;task=input'>Change</a><BR>"
			dat += "<b>Backpack:</b><a style='display:block;width:100px' href ='?_src_=prefs;preference=bag;task=input'>[backbag]</a>"
			dat += "<b>Jumpsuit:</b><BR><a href ='?_src_=prefs;preference=suit;task=input'>[jumpsuit_style]</a><BR>"
			if((HAS_FLESH in pref_species.species_traits) || (HAS_BONE in pref_species.species_traits))
				dat += "<BR><b>Temporal Scarring:</b><BR><a href='?_src_=prefs;preference=persistent_scars'>[(persistent_scars) ? "Enabled" : "Disabled"]</A>"
				dat += "<a href='?_src_=prefs;preference=clear_scars'>Clear scar slots</A>"
/*Uplink choice disabled since not implemented, pointless button
			dat += "<b>Uplink Location:</b><a style='display:block;width:100px' href ='?_src_=prefs;preference=uplink_loc;task=input'>[uplink_spawn_loc]</a>"
			dat += "</td>"
*/
			dat +="<td width='220px' height='300px' valign='top'>"
			dat += "</tr></table>"


		if(GAME_PREFERENCES_TAB) // Game Preferences
			dat += "<table><tr><td width='340px' height='300px' valign='top'>"
			dat += "<h2>General Settings</h2>"
			dat += "<b>UI Style:</b> <a href='?_src_=prefs;task=input;preference=ui'>[UI_style]</a><br>"
			dat += "<b>tgui Monitors:</b> <a href='?_src_=prefs;preference=tgui_lock'>[(tgui_lock) ? "Primary" : "All"]</a><br>"
			dat += "<b>tgui Style:</b> <a href='?_src_=prefs;preference=tgui_fancy'>[(tgui_fancy) ? "Fancy" : "No Frills"]</a><br>"
			dat += "<b>Show Runechat Chat Bubbles:</b> <a href='?_src_=prefs;preference=chat_on_map'>[chat_on_map ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Runechat message char limit:</b> <a href='?_src_=prefs;preference=max_chat_length;task=input'>[max_chat_length]</a><br>"
			dat += "<b>See Runechat for non-mobs:</b> <a href='?_src_=prefs;preference=see_chat_non_mob'>[see_chat_non_mob ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>See Runechat emotes:</b> <a href='?_src_=prefs;preference=see_rc_emotes'>[see_rc_emotes ? "Enabled" : "Disabled"]</a><br>"
			dat += "<br>"
			dat += "<b>Action Buttons:</b> <a href='?_src_=prefs;preference=action_buttons'>[(buttons_locked) ? "Locked In Place" : "Unlocked"]</a><br>"
			dat += "<br>"
			dat += "<b>PDA Color:</b> <span style='border:1px solid #161616; background-color: [pda_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=pda_color;task=input'>Change</a><BR>"
			dat += "<br>"
			dat += "<b>Ghost Ears:</b> <a href='?_src_=prefs;preference=ghost_ears'>[(chat_toggles & CHAT_GHOSTEARS) ?  "All Speech":"Nearest Creatures"]</a><br>"
			dat += "<b>Ghost Radio:</b> <a href='?_src_=prefs;preference=ghost_radio'>[(chat_toggles & CHAT_GHOSTRADIO) ? "All Messages":"No Messages"]</a><br>"
			dat += "<b>Ghost Sight:</b> <a href='?_src_=prefs;preference=ghost_sight'>[(chat_toggles & CHAT_GHOSTSIGHT) ? "All Emotes":"Nearest Creatures" ]</a><br>"
			dat += "<b>Ghost Whispers:</b> <a href='?_src_=prefs;preference=ghost_whispers'>[(chat_toggles & CHAT_GHOSTWHISPER) ? "All Speech":"Nearest Creatures"]</a><br>"
			dat += "<b>Ghost PDA:</b> <a href='?_src_=prefs;preference=ghost_pda'>[(chat_toggles & CHAT_GHOSTPDA) ? "All Messages" : "Nearest Creatures"]</a><br>"
			dat += "<br>"
			dat += "<b>Play Admin MIDIs:</b> <a href='?_src_=prefs;preference=hear_midis'>[(toggles & SOUND_MIDI) ? "Enabled":"Disabled"]</a><br>"
			dat += "<b>Play Lobby Music:</b> <a href='?_src_=prefs;preference=lobby_music'>[(toggles & SOUND_LOBBY) ? "Enabled":"Disabled"]</a><br>"
			dat += "<b>Stream radio music:</b> <a href='?_src_=prefs;preference=music_streaming'>[(toggles & MUSIC_RADIO) ? "Enabled":"Disabled"]</a><br>"
			dat += "<b>See Pull Requests:</b> <a href='?_src_=prefs;preference=pull_requests'>[(chat_toggles & CHAT_PULLR) ? "Enabled":"Disabled"]</a><br>"
			dat += "<br>"
			if(user.client)
				if(unlock_content)
					dat += "<b>BYOND Membership Publicity:</b> <a href='?_src_=prefs;preference=publicity'>[(toggles & MEMBER_PUBLIC) ? "Public" : "Hidden"]</a><br>"
				if(unlock_content || check_rights_for(user.client, R_ADMIN))
					dat += "<b>OOC Color:</b> <span style='border: 1px solid #161616; background-color: [ooccolor ? ooccolor : GLOB.normal_ooc_colour];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=ooccolor;task=input'>Change</a><br>"
					dat += "<b>Antag OOC Color:</b> <span style='border: 1px solid #161616; background-color: [aooccolor ? aooccolor : GLOB.normal_aooc_colour];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=aooccolor;task=input'>Change</a><br>"

			dat += "</td>"
			if(user.client.holder)
				dat +="<td width='300px' height='300px' valign='top'>"
				dat += "<h2>Admin Settings</h2>"
				dat += "<b>Adminhelp Sounds:</b> <a href='?_src_=prefs;preference=hear_adminhelps'>[(toggles & SOUND_ADMINHELP)?"Enabled":"Disabled"]</a><br>"
				dat += "<b>Announce Login:</b> <a href='?_src_=prefs;preference=announce_login'>[(toggles & ANNOUNCE_LOGIN)?"Enabled":"Disabled"]</a><br>"
				dat += "<br>"
				dat += "<b>Combo HUD Lighting:</b> <a href = '?_src_=prefs;preference=combohud_lighting'>[(toggles & COMBOHUD_LIGHTING)?"Full-bright":"No Change"]</a><br>"
				dat += "<b>Split Admin Tabs:</b> <a href = '?_src_=prefs;preference=toggle_split_admin_tabs'>[(toggles & SPLIT_ADMIN_TABS)?"Enabled":"Disabled"]</a><br>"
				dat += "</td>"

			dat +="<td width='300px' height='300px' valign='top'>"
			dat += "<h2>Preferences</h2>" //Because fuck me if preferences can't be fucking modularized and expected to update in a reasonable timeframe.
			dat += "<b>End of round deathmatch:</b> <a href='?_src_=prefs;preference=end_of_round_deathmatch'>[end_of_round_deathmatch ? "Enabled" : "Disabled"]</a><br>"
			dat += "<h2>Citadel Preferences</h2>" //Because fuck me if preferences can't be fucking modularized and expected to update in a reasonable timeframe.
			dat += "<b>Widescreen:</b> <a href='?_src_=prefs;preference=widescreenpref'>[widescreenpref ? "Enabled ([CONFIG_GET(string/default_view)])" : "Disabled (15x15)"]</a><br>"
			dat += "<b>Auto stand:</b> <a href='?_src_=prefs;preference=autostand'>[autostand ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Auto OOC:</b> <a href='?_src_=prefs;preference=auto_ooc'>[auto_ooc ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Force Slot Storage HUD:</b> <a href='?_src_=prefs;preference=no_tetris_storage'>[no_tetris_storage ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Gun Cursor:</b> <a href='?_src_=prefs;preference=guncursor'>[(cb_toggles & AIM_CURSOR_ON) ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Screen Shake:</b> <a href='?_src_=prefs;preference=screenshake'>[(screenshake==100) ? "Full" : ((screenshake==0) ? "None" : "[screenshake]")]</a><br>"
			if (user && user.client && !user.client.prefs.screenshake==0)
				dat += "<b>Damage Screen Shake:</b> <a href='?_src_=prefs;preference=damagescreenshake'>[(damagescreenshake==1) ? "On" : ((damagescreenshake==0) ? "Off" : "Only when down")]</a><br>"
			var/p_chaos
			if (!preferred_chaos)
				p_chaos = "No preference"
			else
				p_chaos = preferred_chaos
			dat += "<b>Preferred Chaos Amount:</b> <a href='?_src_=prefs;preference=preferred_chaos;task=input'>[p_chaos]</a><br>"
			dat += "<br>"
			dat += "</td>"
			dat += "</tr></table>"
			if(unlock_content)
				dat += "<b>Ghost Form:</b> <a href='?_src_=prefs;task=input;preference=ghostform'>[ghost_form]</a><br>"
				dat += "<B>Ghost Orbit: </B> <a href='?_src_=prefs;task=input;preference=ghostorbit'>[ghost_orbit]</a><br>"
			var/button_name = "If you see this something went wrong."
			switch(ghost_accs)
				if(GHOST_ACCS_FULL)
					button_name = GHOST_ACCS_FULL_NAME
				if(GHOST_ACCS_DIR)
					button_name = GHOST_ACCS_DIR_NAME
				if(GHOST_ACCS_NONE)
					button_name = GHOST_ACCS_NONE_NAME

			dat += "<b>Ghost Accessories:</b> <a href='?_src_=prefs;task=input;preference=ghostaccs'>[button_name]</a><br>"
			switch(ghost_others)
				if(GHOST_OTHERS_THEIR_SETTING)
					button_name = GHOST_OTHERS_THEIR_SETTING_NAME
				if(GHOST_OTHERS_DEFAULT_SPRITE)
					button_name = GHOST_OTHERS_DEFAULT_SPRITE_NAME
				if(GHOST_OTHERS_SIMPLE)
					button_name = GHOST_OTHERS_SIMPLE_NAME

			dat += "<b>Ghosts of Others:</b> <a href='?_src_=prefs;task=input;preference=ghostothers'>[button_name]</a><br>"
			dat += "<br>"

			dat += "<b>FPS:</b> <a href='?_src_=prefs;preference=clientfps;task=input'>[clientfps]</a><br>"

			dat += "<b>Income Updates:</b> <a href='?_src_=prefs;preference=income_pings'>[(chat_toggles & CHAT_BANKCARD) ? "Allowed" : "Muted"]</a><br>"
			dat += "<br>"

			dat += "<b>Parallax (Fancy Space):</b> <a href='?_src_=prefs;preference=parallaxdown' oncontextmenu='window.location.href=\"?_src_=prefs;preference=parallaxup\";return false;'>"
			switch (parallax)
				if (PARALLAX_LOW)
					dat += "Low"
				if (PARALLAX_MED)
					dat += "Medium"
				if (PARALLAX_INSANE)
					dat += "Insane"
				if (PARALLAX_DISABLE)
					dat += "Disabled"
				else
					dat += "High"
			dat += "</a><br>"
			dat += "<b>Ambient Occlusion:</b> <a href='?_src_=prefs;preference=ambientocclusion'>[ambientocclusion ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Fit Viewport:</b> <a href='?_src_=prefs;preference=auto_fit_viewport'>[auto_fit_viewport ? "Auto" : "Manual"]</a><br>"
			dat += "<b>HUD Button Flashes:</b> <a href='?_src_=prefs;preference=hud_toggle_flash'>[hud_toggle_flash ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>HUD Button Flash Color:</b> <span style='border: 1px solid #161616; background-color: [hud_toggle_color];'>&nbsp;&nbsp;&nbsp;</span> <a href='?_src_=prefs;preference=hud_toggle_color;task=input'>Change</a><br>"

			if (CONFIG_GET(flag/maprotation) && CONFIG_GET(flag/tgstyle_maprotation))
				var/p_map = preferred_map
				if (!p_map)
					p_map = "Default"
					if (config.defaultmap)
						p_map += " ([config.defaultmap.map_name])"
				else
					if (p_map in config.maplist)
						var/datum/map_config/VM = config.maplist[p_map]
						if (!VM)
							p_map += " (No longer exists)"
						else
							p_map = VM.map_name
					else
						p_map += " (No longer exists)"
				if(CONFIG_GET(flag/allow_map_voting))
					dat += "<b>Preferred Map:</b> <a href='?_src_=prefs;preference=preferred_map;task=input'>[p_map]</a><br>"

			dat += "</td><td width='300px' height='300px' valign='top'>"

			/*dat += "<h2>Special Role Settings</h2>"

			if(jobban_isbanned(user, ROLE_SYNDICATE))
				dat += "<font color=red><b>You are banned from antagonist roles.</b></font>"
				src.be_special = list()


			for (var/i in GLOB.special_roles)
				if(jobban_isbanned(user, i))
					dat += "<b>Be [capitalize(i)]:</b> <a href='?_src_=prefs;jobbancheck=[i]'>BANNED</a><br>"
				else
					var/days_remaining = null
					if(ispath(GLOB.special_roles[i]) && CONFIG_GET(flag/use_age_restriction_for_jobs)) //If it's a game mode antag, check if the player meets the minimum age
						var/mode_path = GLOB.special_roles[i]
						var/datum/game_mode/temp_mode = new mode_path
						days_remaining = temp_mode.get_remaining_days(user.client)

					if(days_remaining)
						dat += "<b>Be [capitalize(i)]:</b> <font color=red> \[IN [days_remaining] DAYS]</font><br>"
					else
						dat += "<b>Be [capitalize(i)]:</b> <a href='?_src_=prefs;preference=be_special;be_special_type=[i]'>[(i in be_special) ? "Enabled" : "Disabled"]</a><br>"
			dat += "<b>Midround Antagonist:</b> <a href='?_src_=prefs;preference=allow_midround_antag'>[(toggles & MIDROUND_ANTAG) ? "Enabled" : "Disabled"]</a><br>"

			dat += "<br>"
			*/
		if(LOADOUT_TAB)
			//calculate your gear points from the chosen item
			count_gear_points()

			dat += "<table align='center' width='100%'>"
			dat += "<tr><td colspan=4><center><b><font color='[gear_points == 0 ? "#E62100" : "#CCDDFF"]'>[gear_points]</font> loadout points remaining.</b> \[<a href='?_src_=prefs;preference=gear;clear_loadout=1'>Clear Loadout</a>\]</center></td></tr>"
			dat += "<tr><td colspan=4><center>You can only choose one item per category, unless it's an item that spawns in your backpack or hands.</center></td></tr>"
			dat += "<tr><td colspan=4><center><b>"

			if(!length(GLOB.loadout_items))
				dat += "<center>ERROR: No loadout categories - something is horribly wrong!"
			else
				if(!GLOB.loadout_categories[gear_category])
					gear_category = GLOB.loadout_categories[1]
				var/firstcat = TRUE
				for(var/category in GLOB.loadout_categories)
					if(firstcat)
						firstcat = FALSE
					else
						dat += " |"
					if(category == gear_category)
						dat += " <span class='linkOn'>[category]</span> "
					else
						dat += " <a href='?_src_=prefs;preference=gear;select_category=[html_encode(category)]'>[category]</a> "

				dat += "</b></center></td></tr>"
				dat += "<tr><td colspan=4><hr></td></tr>"

				dat += "<tr><td colspan=4><center><b>"

				if(!length(GLOB.loadout_categories[gear_category]))
					dat += "No subcategories detected. Something is horribly wrong!"
				else
					var/list/subcategories = GLOB.loadout_categories[gear_category]
					if(!subcategories.Find(gear_subcategory))
						gear_subcategory = subcategories[1]

					var/firstsubcat = TRUE
					for(var/subcategory in subcategories)
						if(firstsubcat)
							firstsubcat = FALSE
						else
							dat += " |"
						if(gear_subcategory == subcategory)
							dat += " <span class='linkOn'>[subcategory]</span> "
						else
							dat += " <a href='?_src_=prefs;preference=gear;select_subcategory=[html_encode(subcategory)]'>[subcategory]</a> "
					dat += "</b></center></td></tr>"

					dat += "<tr width=10% style='vertical-align:top;'><td width=15%><b>Name</b></td>"
					dat += "<td style='vertical-align:top'><b>Cost</b></td>"
					dat += "<td width=10%><font size=2><b>Restrictions</b></font></td>"
					dat += "<td width=80%><font size=2><b>Description</b></font></td></tr>"
					for(var/name in GLOB.loadout_items[gear_category][gear_subcategory])
						var/datum/gear/gear = GLOB.loadout_items[gear_category][gear_subcategory][name]
						var/donoritem = gear.donoritem
						if(donoritem && !gear.donator_ckey_check(user.ckey))
							continue
						var/class_link = ""
						var/list/loadout_item = has_loadout_gear(loadout_slot, "[gear.type]")
						var/extra_loadout_data = ""
						if(loadout_item)
							class_link = "style='white-space:normal;' class='linkOn' href='?_src_=prefs;preference=gear;toggle_gear_path=[html_encode(name)];toggle_gear=0'"
							if(gear.loadout_flags & LOADOUT_CAN_NAME)
								extra_loadout_data += "<BR><a href='?_src_=prefs;preference=gear;loadout_rename=1;loadout_gear_name=[html_encode(gear.name)];'>Name</a> [loadout_item[LOADOUT_CUSTOM_NAME] ? loadout_item[LOADOUT_CUSTOM_NAME] : "N/A"]"
							if(gear.loadout_flags & LOADOUT_CAN_DESCRIPTION)
								extra_loadout_data += "<BR><a href='?_src_=prefs;preference=gear;loadout_redescribe=1;loadout_gear_name=[html_encode(gear.name)];'>Description</a>"
						else if((gear_points - gear.cost) < 0)
							class_link = "style='white-space:normal;' class='linkOff'"
						else if(donoritem)
							class_link = "style='white-space:normal;background:#ebc42e;' href='?_src_=prefs;preference=gear;toggle_gear_path=[html_encode(name)];toggle_gear=1'"
						else
							class_link = "style='white-space:normal;' href='?_src_=prefs;preference=gear;toggle_gear_path=[html_encode(name)];toggle_gear=1'"
						dat += "<tr style='vertical-align:top;'><td width=15%><a [class_link]>[name]</a>[extra_loadout_data]</td>"
						dat += "<td width = 5% style='vertical-align:top'>[gear.cost]</td><td>"
						if(islist(gear.restricted_roles))
							if(gear.restricted_roles.len)
								if(gear.restricted_desc)
									dat += "<font size=2>"
									dat += gear.restricted_desc
									dat += "</font>"
								else
									dat += "<font size=2>"
									dat += gear.restricted_roles.Join(";")
									dat += "</font>"
						// the below line essentially means "if the loadout item is picked by the user and has a custom description, give it the custom description, otherwise give it the default description"
						//This would normally be part if an if else but because we dont have unlockable loadout items it's not
						dat += "</td><td><font size=2><i>[loadout_item ? (loadout_item[LOADOUT_CUSTOM_DESCRIPTION] ? loadout_item[LOADOUT_CUSTOM_DESCRIPTION] : gear.description) : gear.description]</i></font></td></tr>"

					dat += "</table>"

		if(KEYBINDINGS_TAB) // Custom keybindings
			dat += "<b>Keybindings:</b> <a href='?_src_=prefs;preference=hotkeys'>[(hotkeys) ? "Hotkeys" : "Input"]</a><br>"
			dat += "Keybindings mode controls how the game behaves with tab and map/input focus.<br>If it is on <b>Hotkeys</b>, the game will always attempt to force you to map focus, meaning keypresses are sent \
			directly to the map instead of the input. You will still be able to use the command bar, but you need to tab to do it every time you click on the game map.<br>\
			If it is on <b>Input</b>, the game will not force focus away from the input bar, and you can switch focus using TAB between these two modes: If the input bar is pink, that means that you are in non-hotkey mode, sending all keypresses of the normal \
			alphanumeric characters, punctuation, spacebar, backspace, enter, etc, typing keys into the input bar. If the input bar is white, you are in hotkey mode, meaning all keypresses go into the game's keybind handling system unless you \
			manually click on the input bar to shift focus there.<br>\
			Input mode is the closest thing to the old input system.<br>\
			<b>IMPORTANT:</b> While in input mode's non hotkey setting (tab toggled), Ctrl + KEY will send KEY to the keybind system as the key itself, not as Ctrl + KEY. This means Ctrl + T/W/A/S/D/all your familiar stuff still works, but you \
			won't be able to access any regular Ctrl binds.<br>"
			dat += "<br><b>Modifier-Independent binding</b> - This is a singular bind that works regardless of if Ctrl/Shift/Alt are held down. For example, if combat mode is bound to C in modifier-independent binds, it'll trigger regardless of if you are \
			holding down shift for sprint. <b>Each keybind can only have one independent binding, and each key can only have one keybind independently bound to it.</b>"
			// Create an inverted list of keybindings -> key
			var/list/user_binds = list()
			var/list/user_modless_binds = list()
			for (var/key in key_bindings)
				for(var/kb_name in key_bindings[key])
					user_binds[kb_name] += list(key)
			for (var/key in modless_key_bindings)
				user_modless_binds[modless_key_bindings[key]] = key

			var/list/kb_categories = list()
			// Group keybinds by category
			for (var/name in GLOB.keybindings_by_name)
				var/datum/keybinding/kb = GLOB.keybindings_by_name[name]
				kb_categories[kb.category] += list(kb)



			for (var/category in kb_categories)
				dat += "<h3>[category]</h3>"
				for (var/i in kb_categories[category])
					var/datum/keybinding/kb = i
					var/current_independent_binding = user_modless_binds[kb.name] || "Unbound"
					if(!length(user_binds[kb.name]))
						dat += "<span class='bindname'>[kb.full_name]</span><span class='bindings'><a href ='?_src_=prefs;preference=keybindings_capture;keybinding=[kb.name];old_key=["Unbound"]'>Unbound</a>"
						var/list/default_keys = hotkeys ? kb.hotkey_keys : kb.classic_keys
						if(LAZYLEN(default_keys))
							dat += "| Default: [default_keys.Join(", ")]"
						dat += "</span>"
						if(!kb.special && !kb.clientside)
							dat += "<span class='independent'>Independent Binding: <a href='?_src_=prefs;preference=keybindings_capture;keybinding=[kb.name];old_key=[current_independent_binding];independent=1'>[current_independent_binding]</a></span>"
						dat += "<br>"
					else
						var/bound_key = user_binds[kb.name][1]
						dat += "<span class='bindname'l>[kb.full_name]</span><span class='bindings'><a href ='?_src_=prefs;preference=keybindings_capture;keybinding=[kb.name];old_key=[bound_key]'>[bound_key]</a>"
						for(var/bound_key_index in 2 to length(user_binds[kb.name]))
							bound_key = user_binds[kb.name][bound_key_index]
							dat += " | <a href ='?_src_=prefs;preference=keybindings_capture;keybinding=[kb.name];old_key=[bound_key]'>[bound_key]</a>"
						if(length(user_binds[kb.name]) < MAX_KEYS_PER_KEYBIND)
							dat += "| <a href ='?_src_=prefs;preference=keybindings_capture;keybinding=[kb.name]'>Add Secondary</a>"
						var/list/default_keys = hotkeys ? kb.classic_keys : kb.hotkey_keys
						if(LAZYLEN(default_keys))
							dat += "| Default: [default_keys.Join(", ")]"
						dat += "</span>"
						if(!kb.special && !kb.clientside)
							dat += "<span class='independent'>Independent Binding: <a href='?_src_=prefs;preference=keybindings_capture;keybinding=[kb.name];old_key=[current_independent_binding];independent=1'>[current_independent_binding]</a></span>"
						dat += "<br>"

			dat += "<br><br>"
			dat += "<a href ='?_src_=prefs;preference=keybindings_reset'>\[Reset to default\]</a>"


	if(f13_setup(user, "main", dat.Join()))
		return

	dat += "<hr><center>"

	if(!IsGuestKey(user.key))
		dat += "<a href='?_src_=prefs;preference=load'>Undo</a> "
		dat += "<a href='?_src_=prefs;preference=save'>Save Setup</a> "

	dat += "<a href='?_src_=prefs;preference=reset_all'>Reset Setup</a>"
	dat += "</center>"

	winshow(user, "preferences_window", TRUE)
	user << browse(get_terminal_page(dat.Join(), "&#9654; CHARACTER DOSSIER &#9664;"), "window=preferences_browser;size=640x770;can_close=1;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;")
	onclose(user, "preferences_window", src)

#undef APPEARANCE_CATEGORY_COLUMN
#undef MAX_MUTANT_ROWS

// Returns a complete Fallout terminal HTML page with CRT scanlines, vignette and film grain effects.
// All preference sub-panels use this so the aesthetic is consistent and defined in one place.
/datum/preferences/proc/get_terminal_page(content, title, keep_scroll = FALSE, scroll_pos = 0)
	var/scroll_script = ""
	if(keep_scroll) //links carry the current scroll offset; the reloaded page scrolls back to it
		scroll_script = "<script>document.addEventListener('click',function(e){var a=e.target;while(a&&a.tagName!='A'){a=a.parentNode;}if(a&&a.href&&a.href.indexOf('_src_=prefs')>-1){var y=window.pageYOffset||document.documentElement.scrollTop||document.body.scrollTop||0;a.href=a.href+';scroll='+y;}},true);window.addEventListener('load',function(){window.scrollTo(0,[round(scroll_pos)]);});</script>"
	return {"<!DOCTYPE html>
<html><head><meta charset='UTF-8'><style>
* { box-sizing: border-box; }
::-webkit-scrollbar { width: 8px; height: 8px; background: #030a03; }
::-webkit-scrollbar-track { background: #030a03; border-left: 1px solid rgba(76,255,76,0.08); }
::-webkit-scrollbar-thumb { background: rgba(76,255,76,0.38); border-radius: 0; border: 1px solid rgba(76,255,76,0.15); }
::-webkit-scrollbar-thumb:hover { background: rgba(76,255,76,0.65); }
::-webkit-scrollbar-thumb:active { background: #4cff4c; }
::-webkit-scrollbar-corner { background: #030a03; }
body { background: #062113; color: #4aed92; font-family: 'Courier New',Courier,monospace; font-size: 13px; line-height: 1.6; padding: 8px 12px 12px; animation: flicker 10s infinite; }
a, a:link, a:visited, a:active, .linkOn, .linkOff { color: #4aed92; text-decoration: none; background: #062113; border: none; padding: 1px 5px; cursor: default; }
a:hover { color: #062113; background: #4aed92; }
a:hover b, a:hover strong, a:hover * { color: #041a0e; }
button { color: #4aed92; background: #062113; border: none; font-family: 'Courier New',Courier,monospace; cursor: default; }
.linkOn, a.linkOn:link, a.linkOn:visited, a.linkOn:active, a.linkOn:hover { color: #062113; background: #4aed92; font-weight: bold; }
.linkOff, a.linkOff:link, a.linkOff:visited, a.linkOff:active, a.linkOff:hover { color: #2a7a52; background: #062113; }
.dark { color: #4aed92; }
.white, a.white, a.white:link, a.white:visited, a.white:active { color: #4aed92; background: #062113; border: 1px solid #1a5e38; padding: 1px 4px; }
a.white:hover { color: #062113; background: #4aed92; }
h1,h2,h3,h4,h5,h6 { color: #4aed92; font-family: 'Courier New',Courier,monospace; border-bottom: 1px solid #1a5e38; padding: 4px 0; margin: 6px 0 4px; }
b, strong { color: #6af5aa; }
hr { border: none; border-top: 1px solid #1a5e38; margin: 4px 0; }
table { border-collapse: collapse; }
td, th { color: #4aed92; font-family: 'Courier New',Courier,monospace; vertical-align: top; padding: 1px 4px; }
input, select, textarea { background: #041a0e; color: #4aed92; border: 1px solid #1a5e38; font-family: 'Courier New',Courier,monospace; }
.notice { color: #e8a020; padding: 4px 0; }
span.bindname { display: inline-block; position: absolute; width: 20%; left: 5px; padding: 5px; }
span.bindings { display: inline-block; position: relative; left: 20%; width: auto; right: 20%; padding: 5px; }
span.independent { display: inline-block; position: absolute; width: 20%; right: 5px; padding: 5px; }
.crt-title { text-align: center; font-size: 14px; letter-spacing: 2px; color: #4aed92; border-bottom: 1px solid #1a5e38; padding: 6px 0 8px; margin-bottom: 8px; }
.perk-row { padding: 5px 6px; margin: 2px 0; border-bottom: 1px solid #123a24; }
.perk-row:last-of-type { border-bottom: none; }
.perk-card { border: 1px solid #1a5e38; background: #0a2d1a; margin: 6px 0; padding: 6px; }
.perk-pips { color: #4aed92; font-size: 20px; letter-spacing: 2px; }
.perk-name { font-weight: bold; font-size: 17px; }
.perk-desc { display: block; color: #8fd4ab; font-size: 15px; margin-top: 2px; }
.perk-small { font-size: 14px; }
.perk-lock { font-size: 14px; color: #ff6a6a; }
.perk-selected { border: 2px solid #4aed92; background: #0d3a22; padding: 4px 8px 8px; margin: 8px 0 14px; }
.perk-section { margin: 10px 0 4px; font-size: 16px; letter-spacing: 1px; border-bottom: 1px solid #1a5e38; padding-bottom: 4px; }
.content { position: relative; z-index: 100; }
.crt-scanlines { position: fixed; top: 0; left: 0; width: 100%; height: 100%; pointer-events: none; z-index: 50; background: repeating-linear-gradient(0deg, rgba(0,0,0,0) 0px, rgba(0,0,0,0) 2px, rgba(0,0,0,0.12) 2px, rgba(0,0,0,0.12) 4px); }
.crt-vignette { position: fixed; top: 0; left: 0; width: 100%; height: 100%; pointer-events: none; z-index: 51; background: radial-gradient(ellipse at center, transparent 50%, rgba(2,10,6,0.7) 100%); }
.crt-grain { position: fixed; top: -50%; left: -50%; width: 200%; height: 200%; opacity: 0.03; pointer-events: none; z-index: 52; animation: grain 0.35s steps(1) infinite; background-image: url("data:image/svg+xml,%3Csvg viewBox='0 0 256 256' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.9' numOctaves='4' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E"); }
@keyframes grain { 0%{transform:translate(0,0)} 10%{transform:translate(-3%,-4%)} 20%{transform:translate(-7%,2%)} 30%{transform:translate(5%,-1%)} 40%{transform:translate(-4%,6%)} 50%{transform:translate(-6%,-7%)} 60%{transform:translate(3%,4%)} 70%{transform:translate(7%,-3%)} 80%{transform:translate(-5%,5%)} 90%{transform:translate(4%,-6%)} 100%{transform:translate(0,0)} }
@keyframes flicker { 0%,94%,96%,98%,100%{opacity:1} 95%{opacity:0.97} 97%{opacity:0.95} 99%{opacity:0.98} }
</style>[scroll_script]</head><body>
<div class='crt-scanlines'></div>
<div class='crt-vignette'></div>
<div class='crt-grain'></div>
<div class='content'>
<div class='crt-title'>[title]</div>
[content]
</div>
</body>
</html>"}

/datum/preferences/proc/CaptureKeybinding(mob/user, datum/keybinding/kb, old_key, independent = FALSE, special = FALSE)
	var/list/told = f13_ask(user, "key", "Press the key for [kb.full_name].[kb.description ? " [kb.description]" : ""]", "KEY BINDING")
	if(told)
		if(!told[1])
			return
		var/list/link = list("preference" = "keybindings_set", "keybinding" = kb.name, "old_key" = old_key)
		if(independent)
			link["independent"] = "1"
		if(special)
			link["special"] = "1"
		if(islist(told[1]))
			link += told[1]
		else
			link["clear_key"] = "1"
		process_link(user, link)
		return
	var/HTML = {"
	<div id='focus' style="outline: 0;" tabindex=0>Keybinding: [kb.full_name]<br>[kb.description]<br><br><b>Press any key to change<br>Press ESC to clear</b></div>
	<script>
	var deedDone = false;
	document.onkeyup = function(e) {
		if(deedDone){ return; }
		var alt = e.altKey ? 1 : 0;
		var ctrl = e.ctrlKey ? 1 : 0;
		var shift = e.shiftKey ? 1 : 0;
		var numpad = (95 < e.keyCode && e.keyCode < 112) ? 1 : 0;
		var escPressed = e.keyCode == 27 ? 1 : 0;
		var url = 'byond://?_src_=prefs;preference=keybindings_set;keybinding=[kb.name];old_key=[old_key];[independent?"independent=1;":""][special?"special=1;":""]clear_key='+escPressed+';key='+e.key+';alt='+alt+';ctrl='+ctrl+';shift='+shift+';numpad='+numpad+';key_code='+e.keyCode;
		window.location=url;
		deedDone = true;
	}
	document.getElementById('focus').focus();
	</script>
	"}
	winshow(user, "capturekeypress", TRUE)
	user << browse(get_terminal_page(HTML, "&#9654; KEYBINDING &#9664;"), "window=capturekeypress;size=350x300;can_close=1;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;")
	onclose(user, "capturekeypress", src)

/// Works out how many loadout points are left
/datum/preferences/proc/count_gear_points()
	gear_points = CONFIG_GET(number/initial_gear_points)
	for(var/list/loadout_item in loadout_data["SAVE_[loadout_slot]"])
		var/datum/gear/loadout_gear = text2path(loadout_item[LOADOUT_ITEM])
		if(loadout_gear)
			gear_points -= initial(loadout_gear.cost)

/// Why this character can't have a job, or null if it can
/datum/preferences/proc/job_lock(mob/user, datum/job/job)
	var/stats = job.special_stat_check(src)
	if(stats)
		return "needs [stats]"
	var/playtime = job.required_playtime_remaining(user.client)
	if(playtime)
		return "[get_exp_format(playtime)] more"
	if(!job.player_old_enough(user.client))
		return "in [job.available_in_days(user.client)] days"
	if(!pref_species.qualifies_for_rank(job.title, features))
		return (pref_species.id == "human") ? "no mutants" : "humans only"

/datum/preferences/proc/SetChoices(mob/user)
	if(!SSjob)
		return

	if(f13_setup(user, "jobs"))
		return

	// Group jobs by faction, preserving display sort order within each group
	var/list/faction_jobs = list()
	for(var/datum/job/job in sortList(SSjob.occupations, GLOBAL_PROC_REF(cmp_job_display_asc)))
		if(job.total_positions == 0)
			continue
		if(isnull(job.faction) || job.faction == "None")
			continue
		if(!faction_jobs[job.faction])
			faction_jobs[job.faction] = list()
		faction_jobs[job.faction] += job

	var/HTML = "<style>"
	HTML += ".occ-header{text-align:center;margin:0 0 10px 0;}"
	HTML += ".occ-header p{color:#2a7a52;font-size:12px;margin:2px 0;}"
	HTML += ".occ-header a{color:#6af5aa;font-weight:bold;letter-spacing:1px;}"
	HTML += ".occ-grid{display:flex;flex-wrap:wrap;gap:10px;padding:4px 6px 10px 6px;}"
	HTML += ".faction-block{flex:1 1 200px;min-width:185px;max-width:270px;border:1px solid #1a5e38;background:#041a0e;}"
	HTML += ".faction-hdr{background:#0a3e20;color:#6af5aa;font-weight:bold;letter-spacing:1px;font-size:11px;padding:4px 8px;border-bottom:1px solid #1a5e38;text-align:center;}"
	HTML += ".job-row{display:flex;justify-content:space-between;align-items:center;padding:2px 6px;border-bottom:1px solid #081e10;}"
	HTML += ".job-row:last-child{border-bottom:none;}"
	HTML += ".jname{color:#4aed92;font-size:12px;flex:1;padding-right:4px;}"
	HTML += ".jname b{color:#6af5aa;}"
	HTML += ".jname.jbad{color:#5a1a10;}"
	HTML += ".jname.jwarn{color:#6a4a00;}"
	HTML += ".jbadge{display:inline-block;font-size:10px;font-weight:bold;padding:1px 5px;min-width:46px;text-align:center;letter-spacing:1px;text-decoration:none;border:1px solid #1a5e38;cursor:pointer;}"
	HTML += ".bn{background:#1e0604;color:#c8160a;border-color:#4a1008;}"
	HTML += ".bl{background:#1e1200;color:#e8a020;border-color:#4a3000;}"
	HTML += ".bm{background:#061a0e;color:#4aed92;border-color:#1a5e38;}"
	HTML += ".bh{background:#06101e;color:#4a9eed;border-color:#1a3a6e;}"
	HTML += ".bbad{background:#160606;color:#5a1a10;border-color:#2a0808;cursor:default;}"
	HTML += ".occ-footer{text-align:center;padding:8px 4px;border-top:1px solid #1a5e38;font-size:12px;color:#2a7a52;margin-top:4px;}"
	HTML += ".occ-footer a{color:#4aed92;margin:0 8px;}"
	HTML += "</style>"
	HTML += "<script type='text/javascript'>function sjpr(lvl,rank){window.location.href='?_src_=prefs;preference=job;task=setJobLevel;level='+lvl+';text='+encodeURIComponent(rank);return false;}</script>"

	if(SSjob.occupations.len <= 0)
		HTML += "<p style='color:#c8160a;text-align:center;'>The job controller is not ready yet — please try again shortly.</p>"
	else
		HTML += "<div class='occ-header'>"
		HTML += "<p>Left-click to raise &bull; Right-click to lower</p>"
		HTML += "<p><a href='?_src_=prefs;preference=job;task=close'>&#9658; DONE &#9664;</a></p>"
		HTML += "</div>"
		HTML += "<div class='occ-grid'>"

		for(var/faction_name in faction_jobs)
			var/list/jobs = faction_jobs[faction_name]
			HTML += "<div class='faction-block'>"
			HTML += "<div class='faction-hdr'>&#9658; [faction_name] &#9664;</div>"

			for(var/datum/job/job in jobs)
				var/rank = job.title
				HTML += "<div class='job-row'>"

				if(jobban_isbanned(user, rank))
					HTML += "<span class='jname jbad'>[rank]</span>"
					HTML += "<a class='jbadge bbad' href='?_src_=prefs;bancheck=[rank]'>BANNED</a>"
					HTML += "</div>"
					continue

				var/lock = job_lock(user, job)
				if(lock)
					HTML += "<span class='jname jbad'>[rank]</span>"
					HTML += "<span class='jbadge bbad'>[lock]</span>"
					HTML += "</div>"
					continue

				// Overflow-locked warning: overflow role also low AND this isn't the overflow role
				if((job_preferences["[SSjob.overflow_role]"] == JP_LOW) && (rank != SSjob.overflow_role) && !jobban_isbanned(user, SSjob.overflow_role))
					if((rank in GLOB.command_positions) || (rank == "AI"))
						HTML += "<span class='jname jwarn'><b>[rank]</b></span>"
					else
						HTML += "<span class='jname jwarn'>[rank]</span>"
					HTML += "<span class='jbadge bl'>&mdash;</span>"
					HTML += "</div>"
					continue

				// Overflow role toggle (Yes/No)
				if(rank == SSjob.overflow_role)
					HTML += "<span class='jname'>[rank]</span>"
					if(job_preferences["[SSjob.overflow_role]"] == JP_LOW)
						HTML += "<a class='jbadge bh' href='?_src_=prefs;preference=job;task=setJobLevel;level=3;text=[rank]' oncontextmenu='javascript:return sjpr(3,\"[rank]\");'>YES</a>"
					else
						HTML += "<a class='jbadge bn' href='?_src_=prefs;preference=job;task=setJobLevel;level=2;text=[rank]' oncontextmenu='javascript:return sjpr(2,\"[rank]\");'>NO</a>"
					HTML += "</div>"
					continue

				// Standard job preference badge
				var/prefLevelLabel = "NEVER"
				var/badgeClass = "bn"
				var/prefUpperLevel = 3
				var/prefLowerLevel = 1

				switch(job_preferences["[job.title]"])
					if(JP_HIGH)
						prefLevelLabel = "HIGH"
						badgeClass = "bh"
						prefUpperLevel = 4
						prefLowerLevel = 2
					if(JP_MEDIUM)
						prefLevelLabel = "MED"
						badgeClass = "bm"
						prefUpperLevel = 1
						prefLowerLevel = 3
					if(JP_LOW)
						prefLevelLabel = "LOW"
						badgeClass = "bl"
						prefUpperLevel = 2
						prefLowerLevel = 4
					else
						prefLevelLabel = "NEVER"
						badgeClass = "bn"
						prefUpperLevel = 3
						prefLowerLevel = 1

				if((rank in GLOB.command_positions) || (rank == "AI"))
					HTML += "<span class='jname'><b>[rank]</b></span>"
				else
					HTML += "<span class='jname'>[rank]</span>"

				HTML += "<a class='jbadge [badgeClass]' href='?_src_=prefs;preference=job;task=setJobLevel;level=[prefUpperLevel];text=[rank]' oncontextmenu='javascript:return sjpr([prefLowerLevel],\"[rank]\");'>[prefLevelLabel]</a>"
				HTML += "</div>"

			HTML += "</div>" // end .faction-block

		HTML += "</div>" // end .occ-grid

		var/message = "Be a [SSjob.overflow_role] if unavailable"
		if(joblessrole == RETURNTOLOBBY)
			message = "Return to lobby if unavailable"
		HTML += "<div class='occ-footer'>"
		HTML += "<a href='?_src_=prefs;preference=job;task=random'>[message]</a>"
		HTML += "<a href='?_src_=prefs;preference=job;task=reset'>Reset Preferences</a>"
		HTML += "</div>"

	user << browse(get_terminal_page(HTML, "&#9654; OCCUPATION PREFERENCES &#9664;"), "window=mob_occupation;size=960x720;can_close=0;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;")

/datum/preferences/proc/SetJobPreferenceLevel(datum/job/job, level)
	if (!job)
		return FALSE

	if (level == JP_HIGH) // to high
		//Set all other high to medium
		for(var/j in job_preferences)
			if(job_preferences["[j]"] == JP_HIGH)
				job_preferences["[j]"] = JP_MEDIUM
				//technically break here

	job_preferences["[job.title]"] = level
	return TRUE

/datum/preferences/proc/UpdateJobPreference(mob/user, role, desiredLvl)
	if(!SSjob || SSjob.occupations.len <= 0)
		return
	var/datum/job/job = SSjob.GetJob(role)

	if(!job)
		user << browse(null, "window=mob_occupation")
		ShowChoices(user)
		return

	if (!isnum(desiredLvl))
		to_chat(user, span_danger("UpdateJobPreference - desired level was not a number. Please notify coders!"))
		ShowChoices(user)
		return

	var/jpval = null
	switch(desiredLvl)
		if(3)
			jpval = JP_LOW
		if(2)
			jpval = JP_MEDIUM
		if(1)
			jpval = JP_HIGH

	if(role == SSjob.overflow_role)
		if(job_preferences["[job.title]"] == JP_LOW)
			jpval = null
		else
			jpval = JP_LOW

	SetJobPreferenceLevel(job, jpval)
	SetChoices(user)

	return 1


/datum/preferences/proc/ResetJobs()
	job_preferences = list()

/datum/preferences/proc/RenderQuirkRow(datum/quirk/T, is_trait_row = FALSE)
	var/quirk_name = initial(T.name)
	var/value = initial(T.value)
	var/has_quirk = (quirk_name in all_quirks)
	var/quirk_cost = value * -1
	var/lock_reason = "Entry restricted - Overseer clearance required."
	var/quirk_conflict = FALSE
	if(initial(T.mood_quirk) && CONFIG_GET(flag/disable_human_mood))
		lock_reason = "Mood is disabled."
		quirk_conflict = TRUE
	if(!MeetsQuirkSpecial(T))
		lock_reason = "Requires [QuirkSpecialReqText(T)]."
		quirk_conflict = TRUE
	if(!has_quirk && !SSquirks.prereqs_met(all_quirks, quirk_name))
		lock_reason = "Requires [SSquirks.prereq_text(quirk_name)]."
		quirk_conflict = TRUE
		all_quirks -= quirk_name
		has_quirk = FALSE
	else if(has_quirk)
		quirk_cost *= -1 //invert it back, since we'd be regaining this amount
	var/font_color = "#AAAAFF"
	if(value != 0)
		font_color = value > 0 ? "#AAFFAA" : "#FFAAAA"
	var/action_label = is_trait_row ? "TRAIT" : "PERK"
	var/cost_text = is_trait_row ? "" : " ([quirk_cost > 0 ? "+" : ""][quirk_cost] TP)"
	. = "<div class='perk-row'>"
	if(quirk_conflict)
		. += "<span class='perk-name' style='color:[font_color]'>[quirk_name]</span> <font color='red'><b>LOCKED: [lock_reason]</b></font><br>"
	else
		. += "<a href='?_src_=prefs;preference=trait;task=update;trait=[quirk_name]'>\[[has_quirk ? "DROP" : "ADOPT"] [action_label][cost_text]\]</a> <span class='perk-name' style='color:[font_color]'>[quirk_name]</span>"
		if(has_quirk && quirk_name == "Family Heirloom")
			var/chosen_name = "random, based on your job"
			if(heirloom_choice >= 1 && heirloom_choice <= length(GLOB.family_heirloom_choices))
				chosen_name = initial(GLOB.family_heirloom_choices[heirloom_choice]:name)
			. += " &nbsp; <a href='?_src_=prefs;preference=trait;task=choose_heirloom'>\[CHOOSE HEIRLOOM\]</a> (currently: [chosen_name])"
		. += "<br>"
	. += "<span class='perk-desc'>[initial(T.desc)]</span>"
	. += "</div>"

/datum/preferences/proc/ChooseHeirloom(mob/user)
	if(f13_setup(user, "heirloom"))
		return

	var/list/dat = list()
	dat += "<div class='crt-title'>CHOOSE YOUR FAMILY HEIRLOOM</div>"
	dat += "<center><a href='?_src_=prefs;preference=trait;task=set_heirloom;heirloom_idx=0'>\[Leave unset - random, based on your job\]</a></center><br>"
	for(var/i in 1 to length(GLOB.family_heirloom_choices))
		var/obj/item/option = GLOB.family_heirloom_choices[i]
		var/is_current = (heirloom_choice == i)
		dat += "<a href='?_src_=prefs;preference=trait;task=set_heirloom;heirloom_idx=[i]'>\[[is_current ? "SELECTED" : "CHOOSE"]\]</a> [initial(option:name)]<br>"
	dat += "<br><center><a href='?_src_=prefs;preference=trait;task=menu'>\[BACK\]</a></center>"

	user << browse(null, "window=preferences")
	user << browse(get_terminal_page(dat.Join(), "&#9654; FAMILY HEIRLOOM &#9664;"), "window=mob_occupation;size=900x600;can_close=0;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;")
	return

GLOBAL_LIST_INIT(perk_stat_tabs, list("special_s" = "STR", "special_p" = "PER", "special_e" = "END", "special_c" = "CHA", "special_i" = "INT", "special_a" = "AGI", "special_l" = "LCK", "other" = "OTHER"))
/// Sub-tabs of the OTHER perk tab: a perk's faction_lock -> label. Add a row here when a new faction gets its own perks
GLOBAL_LIST_INIT(perk_faction_tabs, list(FACTION_LEGION = "LEGION", FACTION_LOCK_NCR_RANGERS = "NCR", FACTION_RANGER = "RANGERS", FACTION_BROTHERHOOD = "BROTHERHOOD", FACTION_FOLLOWERS = "FOLLOWERS"))

/datum/preferences/proc/PerkChainFor(datum/quirk/root)
	. = list(root)
	var/datum/quirk/cur = root
	for(var/i in 1 to 8)
		var/datum/quirk/next
		for(var/V in SSquirks.quirks)
			var/datum/quirk/C = SSquirks.quirks[V]
			if(initial(C.requires_quirk) == initial(cur.name) && !initial(C.is_trait))
				next = C
				break
		if(!next)
			break
		. += next
		cur = next

/datum/preferences/proc/RenderPerkCard(list/chain)
	var/datum/quirk/root = chain[1]
	var/owned = 0
	for(var/i in 1 to chain.len)
		var/datum/quirk/T = chain[i]
		if(initial(T.name) in all_quirks)
			owned = i
	var/datum/quirk/shown = owned ? chain[owned] : root
	var/datum/quirk/next = (owned < chain.len) ? chain[owned + 1] : null
	. = "<div class='perk-card'><table width='100%'><tr><td width='110' valign='top' class='perk-pips'>"
	for(var/i in 1 to chain.len)
		. += (i <= owned) ? "&#9608;" : "&#9617;"
	. += "<br><span class='perk-small'>RANK [owned]/[chain.len]</span></td><td valign='top'>"
	. += "<span class='perk-name'>[initial(shown.name)]</span><br><span class='perk-desc'>[initial(shown.desc)]</span>"
	if(owned && initial(shown.name) == "Family Heirloom")
		. += "<br><a href='?_src_=prefs;preference=trait;task=choose_heirloom'>\[CHOOSE HEIRLOOM\]</a>"
	. += "</td><td width='210' valign='top' align='right'>"
	if(owned)
		. += "<a href='?_src_=prefs;preference=trait;task=update;trait=[initial(shown.name)]'>\[DROP\]</a>"
		if(owned > 1)
			. += " <a href='?_src_=prefs;preference=trait;task=rankdown;trait=[initial(shown.name)]'>\[RANK DOWN\]</a>"
		. += "<br>"
	if(next)
		var/stat_ok = MeetsQuirkSpecial(next)
		var/faction_ok = owned || MeetsQuirkFaction(next)
		var/prereq_ok = owned || SSquirks.prereqs_met(all_quirks, initial(next.name))
		var/label = owned ? "RANK UP" : "ADOPT"
		if(chain.len == 1)
			label = "ADOPT"
		if(!stat_ok || !prereq_ok || !faction_ok)
			var/list/needs = list()
			if(!stat_ok)
				needs += QuirkSpecialReqText(next)
			if(!prereq_ok)
				needs += SSquirks.prereq_text(initial(next.name))
			if(!faction_ok)
				needs += "a [SSquirks.faction_lock_text(initial(next.faction_lock))] job selected in your occupation preferences"
			. += "<font color='#ff6a6a'><b>LOCKED</b></font> [label]: [initial(next.name)]<br><span class='perk-lock'>Requires [english_list(needs)]</span>"
		else
			. += "<a href='?_src_=prefs;preference=trait;task=update;trait=[initial(next.name)]'>\[[label]\]</a> ([initial(next.value) * -1] TP)<br><span class='perk-small'>[initial(next.name)]</span>"
	else if(owned)
		. += "<span class='perk-small'>MAX RANK</span>"
	. += "</td></tr></table></div>"

/datum/preferences/proc/PerkChainOwned(list/chain)
	for(var/datum/quirk/T as anything in chain)
		if(initial(T.name) in all_quirks)
			return TRUE
	return FALSE

//Everything the player has taken so far, grouped, shown above the browsing tabs
/datum/preferences/proc/RenderSelectedSection()
	var/list/perks = list()
	var/list/liabs = list()
	var/list/traits = list()
	var/list/cosmetic = list()
	for(var/V in SSquirks.quirks)
		var/datum/quirk/T = SSquirks.quirks[V]
		if(!(initial(T.name) in all_quirks))
			continue
		if(initial(T.is_trait))
			traits += RenderQuirkRow(T, is_trait_row = TRUE)
		else if(initial(T.value) < 0)
			liabs += RenderQuirkRow(T)
		else if(initial(T.value) == 0)
			cosmetic += RenderQuirkRow(T)
	for(var/V in SSquirks.quirks)
		var/datum/quirk/T = SSquirks.quirks[V]
		if(initial(T.is_trait) || initial(T.value) <= 0 || initial(T.requires_quirk))
			continue
		var/list/chain = PerkChainFor(T)
		if(PerkChainOwned(chain))
			perks += RenderPerkCard(chain)
	. = "<div class='perk-selected'><div class='perk-section'>YOUR SELECTIONS</div>"
	if(!(perks.len + liabs.len + traits.len + cosmetic.len))
		. += "<center>Nothing selected yet. Adopt something below and it will appear here.</center>"
	if(perks.len)
		. += "<div class='perk-section'>PERKS ([GetPositiveQuirkCount()] / [GetMaxQuirks()])</div>[perks.Join()]"
	if(liabs.len)
		. += "<div class='perk-section'>LIABILITIES</div>[liabs.Join()]"
	if(traits.len)
		. += "<div class='perk-section'>WASTELAND TRAITS ([GetTraitCount()] / [GetMaxTraits()])</div>[traits.Join()]"
	if(cosmetic.len)
		. += "<div class='perk-section'>COSMETIC</div>[cosmetic.Join()]"
	. += "</div>"

/datum/preferences/proc/RenderPerkScreen()
	var/list/by_stat = list()
	var/list/by_faction = list()
	for(var/k in GLOB.perk_stat_tabs)
		by_stat[k] = list()
	for(var/V in SSquirks.quirks)
		var/datum/quirk/T = SSquirks.quirks[V]
		if(initial(T.is_trait) || initial(T.value) <= 0 || initial(T.requires_quirk))
			continue
		if(initial(T.mood_quirk) && CONFIG_GET(flag/disable_human_mood))
			continue
		if(!MeetsQuirkSpecies(T))
			continue
		var/list/chain = PerkChainFor(T)
		if(PerkChainOwned(chain)) //already taken: shown in the selections area instead
			continue
		var/faction = initial(T.faction_lock)
		if(faction)
			var/faction_label = GLOB.perk_faction_tabs[faction] || faction
			if(!by_faction[faction_label])
				by_faction[faction_label] = list()
			var/list/FL = by_faction[faction_label]
			FL += list(chain)
			continue
		var/key = initial(T.required_special_stat)
		if(!(key in by_stat))
			key = "other"
		var/list/L = by_stat[key]
		L += list(chain)
	. = "<center>"
	for(var/k in GLOB.perk_stat_tabs)
		var/list/L = by_stat[k]
		var/count = L.len
		if(k == "other")
			for(var/f in by_faction)
				count += length(by_faction[f])
		. += " <a href='?_src_=prefs;perk_stat=[k]' [perk_stat_tab == k ? "class='linkOn'" : ""]>[GLOB.perk_stat_tabs[k]][k == "other" ? "" : " [vars[k]]"] ([count])</a> "
	. += "</center><br>"
	var/list/shown = by_stat[perk_stat_tab]
	if(!shown)
		return
	if(perk_stat_tab == "other" && length(by_faction))
		var/list/labels = list("GENERAL")
		for(var/f in by_faction)
			labels += f
		. += "<center>"
		for(var/label in labels)
			var/list/F = label == "GENERAL" ? shown : by_faction[label]
			. += " <a href='?_src_=prefs;perk_faction=[label]' [perk_faction_tab == label ? "class='linkOn'" : ""]>[label] ([F.len])</a> "
		. += "</center><br>"
		if(perk_faction_tab != "GENERAL" && (perk_faction_tab in by_faction))
			. += "<div class='perk-section'>[perk_faction_tab] ROLE PERKS - only for characters whose selected jobs belong to the faction</div>"
			shown = by_faction[perk_faction_tab]
	if(!shown.len)
		. += "<center>No perks in this category.</center>"
	for(var/list/chain in shown)
		. += RenderPerkCard(chain)

/datum/preferences/proc/SetQuirks(mob/user)
	if(!SSquirks)
		to_chat(user, span_danger("The perk/trait subsystem is still initializing! Try again in a minute."))
		return

	var/nested = !!f13_owner(user) // the terminal's window has its own way back
	var/list/dat = list()
	if(!SSquirks.quirks.len)
		dat += "ERROR: PERSONNEL DATABASE OFFLINE. Please hold while the archive re-indexes..."
		if(!nested)
			dat += "<center><a href='?_src_=prefs;preference=trait;task=close'>\[RETURN\]</a></center><br>"

	else
		if(!nested)
			dat += "<div class='crt-title'>VAULT-TEC PERSONALITY ASSESSMENT: TRAITS &amp; PERKS</div>"
		dat += "<div align='center'>Wasteland Traits are etched in young and free of charge, always cutting both ways.<br>\
		Perks are earned: spend Perk Points on beneficial Perks by taking on liabilities elsewhere. Once your file is stamped at roundstart, it's final.</div>"
		if(!nested)
			dat += "<center><a href='?_src_=prefs;preference=trait;task=close'>\[CONFIRM &amp; RETURN\]</a> &nbsp; <a href='?_src_=prefs;preference=trait;task=reset'>\[CLEAR ALL ENTRIES\]</a></center>"
			dat += "<hr>"
		dat += "<center><b>Perk Points available: [GetQuirkBalance()]</b> &nbsp;|&nbsp; Perks: [GetPositiveQuirkCount()] / [GetMaxQuirks()] &nbsp;|&nbsp; Traits: [GetTraitCount()] / [GetMaxTraits()]</center>"
		dat += RenderSelectedSection()
		dat += "<center><b>BROWSE AVAILABLE</b><br>"
		dat += " <a href='?_src_=prefs;quirk_category=[QUIRK_POSITIVE]' [quirk_category == QUIRK_POSITIVE ? "class='linkOn'" : ""]>BENEFICIAL</a> "
		dat += " <a href='?_src_=prefs;quirk_category=[QUIRK_NEGATIVE]' [quirk_category == QUIRK_NEGATIVE ? "class='linkOn'" : ""]>LIABILITY</a> "
		dat += " <a href='?_src_=prefs;quirk_category=[QUIRK_TRAIT]' [quirk_category == QUIRK_TRAIT ? "class='linkOn'" : ""]>TRAITS &amp; COSMETIC</a> "
		dat += "</center><br>"
		if(quirk_category == QUIRK_TRAIT)
			dat += "<div class='perk-section'>WASTELAND TRAITS - free, every one bundles a boon with a burden &nbsp; ([GetTraitCount()] / [GetMaxTraits()] recorded)</div>"
			for(var/V in SSquirks.quirks)
				var/datum/quirk/T = SSquirks.quirks[V]
				if(!initial(T.is_trait) || (initial(T.name) in all_quirks) || !MeetsQuirkSpecies(T))
					continue
				dat += RenderQuirkRow(T, is_trait_row = TRUE)
			dat += "<div class='perk-section'>COSMETIC - free flavor picks, no Perk Point cost, no slot limit</div>"
			for(var/V in SSquirks.quirks)
				var/datum/quirk/T = SSquirks.quirks[V]
				if(initial(T.is_trait) || initial(T.value) != 0 || (initial(T.name) in all_quirks) || !MeetsQuirkSpecies(T))
					continue
				dat += RenderQuirkRow(T)
		else if(quirk_category == QUIRK_POSITIVE)
			dat += RenderPerkScreen()
		else
			for(var/V in SSquirks.quirks)
				var/datum/quirk/T = SSquirks.quirks[V]
				if(initial(T.is_trait) || initial(T.value) >= 0 || (initial(T.name) in all_quirks) || !MeetsQuirkSpecies(T))
					continue
				dat += RenderQuirkRow(T)
		if(!nested)
			dat += "<br><center><a href='?_src_=prefs;preference=trait;task=reset'>Reset All</a></center>"

	if(nested && f13_setup(user, "perks", dat.Join()))
		return
	user << browse(null, "window=preferences")
	user << browse(get_terminal_page("<div style='font-size:15px'>[dat.Join()]</div>", "&#9654; TRAITS &amp; PERKS &#9664;", TRUE, perk_scroll), "window=mob_occupation;size=900x700;can_close=0;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;")
	return



/// What each part of S.P.E.C.I.A.L. does, by the last letter of its var in preferences
/proc/special_stats()
	var/static/list/stats = list(
		"s" = list("Strength", "Raw muscle. Hit harder in a fight, haul more in your bags and pockets, wear heavy armor without being slowed, swing power attacks with less effort, and win a grapple. Some of the heaviest weapons need it just to fire."),
		"p" = list("Perception", "A sharp eye and a steady aim. Shots fly straighter, guns jam less, and your swings still land when your vision is bad. Together with Intelligence it makes you a better medic."),
		"e" = list("Endurance", "How much punishment you can take. More health, more stamina and quicker recovery, and a tougher body against rads, poison, bad water and chem crashes. You get taken down by grapples and shaken by hits less easily, and you take healing better."),
		"c" = list("Charisma", "How people take to you. It shapes what they think when they look you over, how many people you can lead in a party or drag along, and how much your leadership inspires them. A high score rallies the people around you. A very low score makes you downright menacing, and hits a bit harder."),
		"i" = list("Intelligence", "Book smarts. You need it to craft at all, and better recipes and some high-tech weapons need more of it. You repair guns better. With Perception it is your Medicine skill, so stimpaks, poultices and bandages do more good in your hands and are less likely to go wrong. 7 or more (Intelligence or Luck) earns an extra perk and quirk slot, and 8 or more an extra point to spend."),
		"a" = list("Agility", "Quick feet and quick hands. You sprint faster and farther, reload and clear jams sooner, and swing and wind up power attacks faster. Heavy armor drags your sprint down."),
		"l" = list("Luck", "The wasteland's pity. More caps in the trash, more critical hits, fewer jams, and a lucky medic is less likely to botch a rushed patch-up. Perks like Second Wind lean on it too. At 3 or below, fumbles and dropped guns become a real risk."),
	)
	return stats

/datum/preferences/proc/SetSpecial(mob/user)
	if(f13_setup(user, "special"))
		return

	var/list/dat = list()

	var/total = special_s + special_p + special_e + special_c + special_i + special_a + special_l

	dat += "<center><b>Allocate points</b></center>"
	dat += "<center>Note: SPECIAL is functional here. These points have an effect on gameplay. Perks and quirks build on them.</center><br>"
	dat += "<center>[total] out of [SPECIAL_MAX_POINT_SUM_CAP] possible</center><br>"
	var/list/stats = special_stats()
	for(var/stat in stats)
		dat += "<b>[stats[stat][1]]:</b> <a href='?_src_=prefs;preference=special_[stat];task=input'>[vars["special_[stat]"]]</a><BR>"
		dat += "<font size='3'><i>[stats[stat][2]]</i></font><br>"
	if (total > SPECIAL_MAX_POINT_SUM_CAP)
		dat += "<center>Maximum exceeded, please change until your total is at or below [SPECIAL_MAX_POINT_SUM_CAP]<center>"
	else
		dat += "<center><a href='?_src_=prefs;preference=special;task=close'>Done</a></center>"

	user << browse(null, "window=preferences")
	user << browse(get_terminal_page(dat.Join(), "&#9654; S.P.E.C.I.A.L &#9664;"), "window=mob_occupation;size=550x800;can_close=0;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;")
	return

/datum/preferences/proc/GetMaxTraits()
	return MAX_TRAITS + ((special_i >= SPECIAL_BONUS_THRESHOLD || special_l >= SPECIAL_BONUS_THRESHOLD) ? 1 : 0)

/datum/preferences/proc/GetMaxQuirks()
	return MAX_QUIRKS + (special_i >= SPECIAL_BONUS_THRESHOLD ? 1 : 0) + (special_l >= SPECIAL_BONUS_THRESHOLD ? 1 : 0)

/datum/preferences/proc/GetBonusQuirkPoints()
	return (special_i >= SPECIAL_POINT_BONUS_THRESHOLD || special_l >= SPECIAL_POINT_BONUS_THRESHOLD) ? 1 : 0

//Returns TRUE if our species may take the given quirk typepath (see code/datums/traits/species_perks.dm)
/datum/preferences/proc/MeetsQuirkSpecies(datum/quirk/T)
	return quirk_allowed_for_species(T, pref_species.id)

//Returns TRUE if one of the jobs we have selected belongs to the quirk's faction lock (always TRUE for unlocked quirks)
/datum/preferences/proc/MeetsQuirkFaction(datum/quirk/T)
	return SSquirks.prefs_in_factions(src, initial(T.faction_lock))

//Returns TRUE if our SPECIAL meets the lock of the given quirk typepath
/datum/preferences/proc/MeetsQuirkSpecial(datum/quirk/T)
	var/stat_name = initial(T.required_special_stat)
	if(stat_name && vars[stat_name] < initial(T.required_special_value))
		return FALSE
	var/stat_name_2 = initial(T.required_special_stat_2)
	if(stat_name_2 && vars[stat_name_2] < initial(T.required_special_value_2))
		return FALSE
	return TRUE

//Display text for a quirk's SPECIAL lock(s), e.g. "Strength 5+ and Intelligence 5+"
/datum/preferences/proc/QuirkSpecialReqText(datum/quirk/T)
	. = "[initial(T.required_special_name)] [initial(T.required_special_value)]+"
	if(initial(T.required_special_stat_2))
		. += " and [initial(T.required_special_name_2)] [initial(T.required_special_value_2)]+"

//Drops every quirk whose SPECIAL lock is unmet (e.g. after SPECIAL was lowered), then any picks beyond the SPECIAL-scaled caps
/datum/preferences/proc/EnforceQuirkLimits()
	//perks that don't fit our species are dropped outright, whatever rank they are
	for(var/V in all_quirks.Copy())
		var/datum/quirk/T = SSquirks.quirks[V]
		if(T && !MeetsQuirkSpecies(T))
			all_quirks -= V
	for(var/V in all_quirks.Copy())
		var/datum/quirk/T = SSquirks.quirks[V]
		if(!T || MeetsQuirkSpecial(T))
			continue
		//a ranked perk whose SPECIAL lock fails steps down to the highest rank still allowed
		var/cur = V
		while(T && !MeetsQuirkSpecial(T))
			cur = initial(T.requires_quirk)
			T = cur ? SSquirks.quirks[cur] : null
		all_quirks -= V
		if(T && !(cur in all_quirks))
			all_quirks += cur
	//a ranked perk is a scale: only the highest owned rank of a family may be kept
	for(var/V in all_quirks.Copy())
		var/datum/quirk/T = SSquirks.quirks[V]
		var/lower = T ? initial(T.requires_quirk) : null
		var/guard = 0
		while(lower && guard++ < 10)
			all_quirks -= lower
			var/datum/quirk/L = SSquirks.quirks[lower]
			lower = L ? initial(L.requires_quirk) : null
	//a conflicting pair (stale savefile, species swap, a blacklist that grew) keeps whichever was picked first
	var/list/kept = list()
	for(var/V in all_quirks.Copy())
		if(SSquirks.find_conflict(kept, V))
			all_quirks -= V
		else
			kept += V
	//a perk whose prerequisite is gone goes with it, which may in turn orphan others
	var/changed = TRUE
	while(changed)
		changed = FALSE
		for(var/V in all_quirks.Copy())
			if(!SSquirks.prereqs_met(all_quirks, V))
				all_quirks -= V
				changed = TRUE
	while(GetTraitCount() > GetMaxTraits())
		for(var/i in length(all_quirks) to 1 step -1)
			if(SSquirks.quirk_is_trait_by_name(all_quirks[i]))
				all_quirks.Cut(i, i + 1)
				break
	while(GetPositiveQuirkCount() > GetMaxQuirks())
		for(var/i in length(all_quirks) to 1 step -1)
			if(SSquirks.quirk_points[all_quirks[i]] > 0)
				all_quirks.Cut(i, i + 1)
				break
	//dropping a liability refunds nothing, so a species swap can leave the point budget overspent
	while(GetQuirkBalance() < 0)
		var/dropped = FALSE
		for(var/i in length(all_quirks) to 1 step -1)
			if(SSquirks.quirk_points[all_quirks[i]] > 0 && !SSquirks.quirk_is_trait_by_name(all_quirks[i]))
				all_quirks.Cut(i, i + 1)
				dropped = TRUE
				break
		if(!dropped)
			break

/datum/preferences/proc/GetQuirkBalance()
	var/bal = CONFIG_GET(number/quirk_points) + GetBonusQuirkPoints() //server-configurable base Trait Point budget (SPECIAL can add one)
	if("Gifted" in all_quirks)
		bal -= 1 //Gifted's burden: one fewer Perk Point
	for(var/V in all_quirks)
		if(SSquirks.quirk_is_trait_by_name(V)) //free Fallout-style paired Traits never touch the point economy
			continue
		var/datum/quirk/T = SSquirks.quirks[V]
		bal -= initial(T.value)
	for(var/modification in modified_limbs)
		if(modified_limbs[modification][1] == LOADOUT_LIMB_PROSTHETIC)
			return bal + 1 //max 1 point regardless of how many prosthetics
	return bal

/datum/preferences/proc/GetPositiveQuirkCount()
	. = 0
	for(var/q in all_quirks)
		if(SSquirks.quirk_points[q] > 0)
			.++

/datum/preferences/proc/GetTraitCount()
	. = 0
	for(var/q in all_quirks)
		if(SSquirks.quirk_is_trait_by_name(q))
			.++

/datum/preferences/Topic(href, href_list, hsrc)			//yeah, gotta do this I guess..
	. = ..()
	if(href_list["close"])
		var/client/C = usr.client
		if(C)
			C.clear_character_previews()

/datum/preferences/proc/process_link(mob/user, list/href_list)
	if(href_list["preference"] == "trait" || href_list["quirk_category"] || href_list["perk_stat"] || href_list["perk_faction"])
		perk_scroll = clamp(text2num(href_list["scroll"]) || 0, 0, 100000)
	if(href_list["jobbancheck"])
		var/datum/db_query/query_get_jobban = SSdbcore.NewQuery(
			"SELECT reason, bantime, duration, expiration_time, IFNULL((SELECT byond_key FROM [format_table_name("player")] WHERE [format_table_name("player")].ckey = [format_table_name("ban")].a_ckey), a_ckey) FROM [format_table_name("ban")] WHERE ckey = :ckey AND (bantype = 'JOB_PERMABAN'  OR (bantype = 'JOB_TEMPBAN' AND expiration_time > Now())) AND isnull(unbanned) AND job = :job",
			list("ckey" = user.ckey, "job" = href_list["jobbancheck"])
		)
		if(!query_get_jobban.warn_execute())
			qdel(query_get_jobban)
			return
		if(query_get_jobban.NextRow())
			var/reason = unsanitizeSQL(query_get_jobban.item[1])
			var/bantime = query_get_jobban.item[2]
			var/duration = query_get_jobban.item[3]
			var/expiration_time = query_get_jobban.item[4]
			var/admin_key = query_get_jobban.item[5]
			var/text
			text = "<span class='redtext'>You, or another user of this computer, ([user.key]) is banned from playing [href_list["jobbancheck"]]. The ban reason is:<br>[reason]<br>This ban was applied by [admin_key] on [bantime]"
			if(text2num(duration) > 0)
				text += ". The ban is for [duration] minutes and expires on [expiration_time] (server time)"
			text += ".</span>"
			to_chat(user, text)
		qdel(query_get_jobban)
		return

	if(href_list["preference"] == "job")
		switch(href_list["task"])
			if("close")
				user << browse(null, "window=mob_occupation")
				ShowChoices(user)
			if("reset")
				ResetJobs()
				SetChoices(user)
			if("random")
				switch(joblessrole)
					if(RETURNTOLOBBY)
						if(jobban_isbanned(user, SSjob.overflow_role))
							joblessrole = BERANDOMJOB
						else
							joblessrole = BEOVERFLOW
					if(BEOVERFLOW)
						joblessrole = BERANDOMJOB
					if(BERANDOMJOB)
						joblessrole = RETURNTOLOBBY
				SetChoices(user)
			if("setJobLevel")
				UpdateJobPreference(user, href_list["text"], text2num(href_list["level"]))
			else
				SetChoices(user)
		return 1

	else if(href_list["preference"] == "trait")
		switch(href_list["task"])
			if("close")
				user << browse(null, "window=mob_occupation")
				ShowChoices(user)
			if("update")
				var/quirk = href_list["trait"]
				if(!SSquirks.quirks[quirk])
					return
				var/datum/quirk/rank_path = SSquirks.quirks[quirk]
				var/replaced_rank = (quirk in all_quirks) ? null : initial(rank_path.requires_quirk) //a rank-up swaps out the lower rank, so it can't conflict with it
				if(!(quirk in all_quirks))
					var/clash = SSquirks.find_conflict(all_quirks, quirk, replaced_rank)
					if(clash)
						to_chat(user, span_danger("[quirk] is incompatible with [clash]."))
						return
					if(!SSquirks.prereqs_met(all_quirks, quirk))
						to_chat(user, span_warning("[quirk] needs [SSquirks.prereq_text(quirk)] first."))
						return
				var/datum/quirk/lock_path = SSquirks.quirks[quirk]
				if(!(quirk in all_quirks) && !MeetsQuirkSpecies(lock_path))
					to_chat(user, span_warning("[quirk] isn't available to a [pref_species.name]."))
					return
				if(!(quirk in all_quirks) && !MeetsQuirkFaction(lock_path))
					to_chat(user, span_warning("[quirk] is reserved for [SSquirks.faction_lock_text(initial(lock_path.faction_lock))] roles - select one of their jobs first."))
					return
				if(!(quirk in all_quirks) && !MeetsQuirkSpecial(lock_path))
					to_chat(user, span_warning("You don't meet the S.P.E.C.I.A.L. requirement for [quirk]: [QuirkSpecialReqText(lock_path)]."))
					return
				if(SSquirks.quirk_is_trait_by_name(quirk)) //free Wasteland Trait: no point cost, just a separate headcount cap
					if(quirk in all_quirks)
						all_quirks -= quirk
					else
						if(GetTraitCount() >= GetMaxTraits())
							to_chat(user, span_warning("You can't have more than [GetMaxTraits()] Wasteland Traits!"))
							return
						if(quirk == "Gifted" && GetQuirkBalance() < 1)
							to_chat(user, span_warning("Gifted costs one Perk Point - drop a Perk first!"))
							return
						all_quirks += quirk
					SetQuirks(user)
					return TRUE
				var/datum/quirk/want_path = SSquirks.quirks[quirk]
				var/requires = initial(want_path.requires_quirk)
				if(requires && !(quirk in all_quirks)) //adopting a higher rank of a ranked Wasteland Perk: auto-replace the prerequisite rank
					if(!(requires in all_quirks))
						to_chat(user, span_warning("You need to learn [requires] before you can learn [quirk]!"))
						return
					var/old_value = SSquirks.quirk_points[requires]
					var/new_value = SSquirks.quirk_points[quirk]
					var/delta = new_value - old_value
					var/rank_balance = GetQuirkBalance()
					if(delta > 0 && rank_balance - delta < 0)
						to_chat(user, span_warning("You don't have enough Perk Points to advance to [quirk]!"))
						return
					all_quirks -= requires
					all_quirks += quirk
					SetQuirks(user)
					return TRUE
				var/value = SSquirks.quirk_points[quirk]
				var/balance = GetQuirkBalance()
				if(!(quirk in all_quirks))
					for(var/Q in all_quirks) //a lower rank can't be taken alongside a higher rank of its own family
						var/datum/quirk/held = SSquirks.quirks[Q]
						var/anc = held ? initial(held.requires_quirk) : null
						var/guard = 0
						while(anc && guard++ < 10)
							if(anc == quirk)
								to_chat(user, span_warning("You already hold [Q], which supersedes [quirk]."))
								return
							var/datum/quirk/A = SSquirks.quirks[anc]
							anc = A ? initial(A.requires_quirk) : null
				if(quirk in all_quirks)
					for(var/Q in all_quirks)
						var/datum/quirk/owned_path = SSquirks.quirks[Q]
						if(owned_path && initial(owned_path.requires_quirk) == quirk)
							to_chat(user, span_warning("You must drop [Q] before you can drop [quirk]!"))
							return
					var/orphan = SSquirks.prereq_dependent(all_quirks, quirk)
					if(orphan)
						to_chat(user, span_warning("You must drop [orphan] before you can drop [quirk]!"))
						return
					if(balance + value < 0)
						to_chat(user, span_warning("Refunding this would cause you to go below your balance!"))
						return
					all_quirks -= quirk
				else
					if(value > 0 && (GetPositiveQuirkCount() >= GetMaxQuirks()))
						to_chat(user, span_warning("You can't have more than [GetMaxQuirks()] beneficial Perks!"))
						return
					if(balance - value < 0)
						to_chat(user, span_warning("You don't have enough Perk Points to gain this Perk!"))
						return
					all_quirks += quirk
				SetQuirks(user)
			if("rankdown")
				var/owned_name = href_list["trait"]
				var/datum/quirk/cur_path = SSquirks.quirks[owned_name]
				if(cur_path && (owned_name in all_quirks))
					var/lower_name = initial(cur_path.requires_quirk)
					var/datum/quirk/lower_path = lower_name ? SSquirks.quirks[lower_name] : null
					if(lower_path && MeetsQuirkSpecial(lower_path))
						var/orphan = SSquirks.prereq_dependent(all_quirks, owned_name, lower_name)
						if(orphan)
							to_chat(user, span_warning("You must drop [orphan] before you can lower [owned_name]!"))
							SetQuirks(user)
							return
						all_quirks -= owned_name
						all_quirks += lower_name
				SetQuirks(user)
			if("reset")
				all_quirks = list()
				SetQuirks(user)
			if("choose_heirloom")
				if(!("Family Heirloom" in all_quirks))
					SetQuirks(user)
					return
				ChooseHeirloom(user)
			if("set_heirloom")
				if(!("Family Heirloom" in all_quirks))
					SetQuirks(user)
					return
				var/idx = text2num(href_list["heirloom_idx"])
				if(!idx || idx < 1 || idx > length(GLOB.family_heirloom_choices)) //0/invalid input clears it back to "random, based on your job"
					heirloom_choice = null
				else
					heirloom_choice = idx
				SetQuirks(user)
			else
				SetQuirks(user)
		return TRUE

	else if(href_list["quirk_category"])
		var/temp_quirk_category = href_list["quirk_category"]
		if(temp_quirk_category == QUIRK_POSITIVE || temp_quirk_category == QUIRK_NEUTRAL || temp_quirk_category == QUIRK_NEGATIVE || temp_quirk_category == QUIRK_TRAIT)
			quirk_category = temp_quirk_category
			SetQuirks(user)

	else if(href_list["perk_stat"])
		if(href_list["perk_stat"] in GLOB.perk_stat_tabs)
			perk_stat_tab = href_list["perk_stat"]
			quirk_category = QUIRK_POSITIVE
			SetQuirks(user)

	else if(href_list["perk_faction"])
		perk_faction_tab = href_list["perk_faction"]
		perk_stat_tab = "other"
		quirk_category = QUIRK_POSITIVE
		SetQuirks(user)

	else if(href_list["preference"] == "special")
		switch(href_list["task"])
			if("close")
				EnforceQuirkLimits() //lowering SPECIAL can invalidate locked picks and shrink the SPECIAL-scaled caps
				user << browse(null, "window=mob_occupation")
				ShowChoices(user)
			if("update")
			if("reset")
			else
				SetSpecial(user)
		return TRUE

	switch(href_list["task"])
		if("random")
			switch(href_list["preference"])
				if("name")
					real_name = pref_species.random_name(gender,1)
					if(isnewplayer(parent.mob)) // Update the player panel with the new name.
						var/mob/dead/new_player/player_mob = parent.mob
						player_mob.new_player_panel()
				if("romanname")
					real_name = pref_species.random_name_legion(gender,1)
					if(isnewplayer(parent.mob)) // Update the player panel with the new name.
						var/mob/dead/new_player/player_mob = parent.mob
						player_mob.new_player_panel()				
				if("age")
					age = rand(AGE_MIN, AGE_MAX)
				if("hair")
					hair_color = random_short_color()
				if("hair_style")
					hair_style = random_hair_style(gender)
				if("facial")
					facial_hair_color = random_short_color()
				if("facial_hair_style")
					facial_hair_style = random_facial_hair_style(gender)
				if("underwear")
					underwear = random_underwear(gender)
					undie_color = random_short_color()
				if("undershirt")
					undershirt = random_undershirt(gender)
					shirt_color = random_short_color()
				if("socks")
					socks = random_socks()
					socks_color = random_short_color()
				if(BODY_ZONE_PRECISE_EYES)
					var/random_eye_color = random_eye_color()
					left_eye_color = random_eye_color
					right_eye_color = random_eye_color
				if("s_tone")
					skin_tone = random_skin_tone()
					use_custom_skin_tone = null
				if("bag")
					backbag = pick(GLOB.backbaglist)
				if("suit")
					jumpsuit_style = pick(GLOB.jumpsuitlist)
				if("all")
					random_character()

		if("input")

			if(href_list["preference"] in GLOB.preferences_custom_names)
				ask_for_custom_name(user,href_list["preference"])
			switch(href_list["preference"])
				if("special_s")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Strength")
					if(new_point)
						special_s = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("special_p")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Perception")
					if(new_point)
						special_p = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("special_e")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Endurance")
					if(new_point)
						special_e = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("special_c")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Charisma")
					if(new_point)
						special_c = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("special_i")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Intelligence")
					if(new_point)
						special_i = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("special_a")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Agility")
					if(new_point)
						special_a = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("special_l")
					var/new_point = f13_ask_number(user, "Choose Amount(1-10)", "Luck")
					if(new_point)
						special_l = clamp(round(new_point), SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
					SetSpecial(user)
					return 1
				if("ghostform")
					if(unlock_content)
						var/new_form = f13_ask_list(user, "Thanks for supporting BYOND - Choose your ghostly form:", "Thanks for supporting BYOND", GLOB.ghost_forms)
						if(new_form)
							ghost_form = new_form
							if(isobserver(user))
								var/mob/dead/observer/dude = user
								dude.Login()
				if("ghostorbit")
					if(unlock_content)
						var/new_orbit = f13_ask_list(user, "Thanks for supporting BYOND - Choose your ghostly orbit:", "Thanks for supporting BYOND", GLOB.ghost_orbits)
						if(new_orbit)
							ghost_orbit = new_orbit

				if("ghostaccs")
					var/new_ghost_accs = tgalert(user, "Do you want your ghost to show full accessories where possible, hide accessories but still use the directional sprites where possible, or also ignore the directions and stick to the default sprites?", "Ghost accessories", GHOST_ACCS_FULL_NAME, GHOST_ACCS_DIR_NAME, GHOST_ACCS_NONE_NAME)
					switch(new_ghost_accs)
						if(GHOST_ACCS_FULL_NAME)
							ghost_accs = GHOST_ACCS_FULL
						if(GHOST_ACCS_DIR_NAME)
							ghost_accs = GHOST_ACCS_DIR
						if(GHOST_ACCS_NONE_NAME)
							ghost_accs = GHOST_ACCS_NONE

				if("ghostothers")
					var/new_ghost_others = tgalert(user, "Do you want the ghosts of others to show up as their own setting, as their default sprites or always as the default white ghost?", "Other ghosts", GHOST_OTHERS_THEIR_SETTING_NAME, GHOST_OTHERS_DEFAULT_SPRITE_NAME, GHOST_OTHERS_SIMPLE_NAME)
					switch(new_ghost_others)
						if(GHOST_OTHERS_THEIR_SETTING_NAME)
							ghost_others = GHOST_OTHERS_THEIR_SETTING
						if(GHOST_OTHERS_DEFAULT_SPRITE_NAME)
							ghost_others = GHOST_OTHERS_DEFAULT_SPRITE
						if(GHOST_OTHERS_SIMPLE_NAME)
							ghost_others = GHOST_OTHERS_SIMPLE

				if("name")
					var/new_name = f13_ask_text(user, "Choose your character's name:", "Character Preference")
					if(new_name)
						new_name = reject_bad_name(new_name)
						if(new_name)
							real_name = new_name
							if(isnewplayer(parent.mob)) // Update the player panel with the new name.
								var/mob/dead/new_player/player_mob = parent.mob
								player_mob.new_player_panel()
						else
							to_chat(user, "<font color='red'>Invalid name. Your name should be at least 2 and at most [MAX_NAME_LEN] characters long. It may only contain the characters A-Z, a-z, -, ' and .</font>")

				if("age")
					var/new_age = f13_ask_number(user, "Choose your character's age:\n([AGE_MIN]-[AGE_MAX])", "Character Preference")
					if(new_age)
						age = max(min( round(text2num(new_age)), AGE_MAX),AGE_MIN)
/*
				if("security_records")
					var/rec = stripped_multiline_input(usr, "Set your security record note section. This should be IC!", "Security Records", html_decode(security_records), MAX_FLAVOR_LEN, TRUE)
					if(!isnull(rec))
						security_records = rec

				if("medical_records")
					var/rec = stripped_multiline_input(usr, "Set your medical record note section. This should be IC!", "Security Records", html_decode(medical_records), MAX_FLAVOR_LEN, TRUE)
					if(!isnull(rec))
						medical_records = rec
*/
				if("flavor_text")
					var/msg = stripped_multiline_input(usr, "Set the flavor text in your 'examine' verb. This can also be used for OOC notes and preferences!", "Flavor Text", html_decode(features["flavor_text"]), MAX_FLAVOR_LEN, TRUE)
					if(!isnull(msg))
						features["flavor_text"] = msg

				if("silicon_flavor_text")
					var/msg = stripped_multiline_input(usr, "Set the silicon flavor text in your 'examine' verb. This can also be used for OOC notes and preferences!", "Silicon Flavor Text", html_decode(features["silicon_flavor_text"]), MAX_FLAVOR_LEN, TRUE)
					if(!isnull(msg))
						features["silicon_flavor_text"] = msg

				if("ooc_notes")
					var/msg = stripped_multiline_input(usr, "Set always-visible OOC notes related to content preferences. THIS IS NOT FOR CHARACTER DESCRIPTIONS!", "OOC notes", html_decode(features["ooc_notes"]), MAX_FLAVOR_LEN, TRUE)
					if(!isnull(msg))
						features["ooc_notes"] = msg

				if("hide_ckey")
					hide_ckey = !hide_ckey
					if(user)
						user.mind?.hide_ckey = hide_ckey

				if("hair")
					var/new_hair = f13_ask_color(user, "Choose your character's hair colour:", "Character Preference", "#"+hair_color)
					if(new_hair)
						hair_color = sanitize_hexcolor(new_hair, 6)

				if("hair_style")
					var/new_hair_style
					new_hair_style = f13_ask_list(user, "Choose your character's hair style:", "Character Preference", GLOB.hair_styles_list)
					if(new_hair_style)
						hair_style = new_hair_style

				if("next_hair_style")
					hair_style = next_list_item(hair_style, GLOB.hair_styles_list)

				if("previous_hair_style")
					hair_style = previous_list_item(hair_style, GLOB.hair_styles_list)

				if("facial")
					var/new_facial = f13_ask_color(user, "Choose your character's facial-hair colour:", "Character Preference", "#"+facial_hair_color)
					if(new_facial)
						facial_hair_color = sanitize_hexcolor(new_facial, 6)

				if("facial_hair_style")
					var/new_facial_hair_style
					new_facial_hair_style = f13_ask_list(user, "Choose your character's facial-hair style:", "Character Preference", GLOB.facial_hair_styles_list)
					if(new_facial_hair_style)
						facial_hair_style = new_facial_hair_style

				if("next_facehair_style")
					facial_hair_style = next_list_item(facial_hair_style, GLOB.facial_hair_styles_list)

				if("previous_facehair_style")
					facial_hair_style = previous_list_item(facial_hair_style, GLOB.facial_hair_styles_list)

				if("cycle_bg")
					bgstate = next_list_item(bgstate, bgstate_options)

				if("modify_limbs")
					var/limb_type = f13_ask_list(user, "Choose the limb to modify:", "Character Preference", LOADOUT_ALLOWED_LIMB_TARGETS)
					if(limb_type)
						var/modification_type = f13_ask_list(user, "Choose the modification to the limb:", "Character Preference", LOADOUT_LIMBS)
						if(modification_type)
							if(modification_type == LOADOUT_LIMB_PROSTHETIC)
								var/prosthetic_type = f13_ask_list(user, "Choose the type of prosthetic", "Character Preference", (list("prosthetic") + GLOB.prosthetic_limb_types))
								if(prosthetic_type)
									var/number_of_prosthetics = 0
									for(var/modified_limb in modified_limbs)
										if(modified_limbs[modified_limb][1] == LOADOUT_LIMB_PROSTHETIC && modified_limb != limb_type)
											number_of_prosthetics += 1
									if(number_of_prosthetics > MAXIMUM_LOADOUT_PROSTHETICS)
										to_chat(user, span_danger("You can only have up to two prosthetic limbs!"))
									else
										//save the actual prosthetic data
										modified_limbs[limb_type] = list(modification_type, prosthetic_type)
							else
								if(modification_type == LOADOUT_LIMB_NORMAL)
									modified_limbs -= limb_type
								else
									modified_limbs[limb_type] = list(modification_type)

				if("underwear")
					var/new_underwear = f13_ask_list(user, "Choose your character's underwear:", "Character Preference", GLOB.underwear_list)
					if(new_underwear)
						underwear = new_underwear

				if("undie_color")
					var/n_undie_color = f13_ask_color(user, "Choose your underwear's color.", "Character Preference", "#[undie_color]")
					if(n_undie_color)
						undie_color = sanitize_hexcolor(n_undie_color, 6)

				if("undershirt")
					var/new_undershirt = f13_ask_list(user, "Choose your character's undershirt:", "Character Preference", GLOB.undershirt_list)
					if(new_undershirt)
						undershirt = new_undershirt

				if("shirt_color")
					var/n_shirt_color = f13_ask_color(user, "Choose your undershirt's color.", "Character Preference", "#[shirt_color]")
					if(n_shirt_color)
						shirt_color = sanitize_hexcolor(n_shirt_color, 6)

				if("socks")
					var/new_socks = f13_ask_list(user, "Choose your character's socks:", "Character Preference", GLOB.socks_list)
					if(new_socks)
						socks = new_socks

				if("socks_color")
					var/n_socks_color = f13_ask_color(user, "Choose your socks' color.", "Character Preference", "#[socks_color]")
					if(n_socks_color)
						socks_color = sanitize_hexcolor(n_socks_color, 6)

				if("eyes")
					var/new_eyes = f13_ask_color(user, "Choose your character's eye colour:", "Character Preference", "#"+left_eye_color)
					if(new_eyes)
						left_eye_color = sanitize_hexcolor(new_eyes, 6)
						right_eye_color = sanitize_hexcolor(new_eyes, 6)

				if("eye_left")
					var/new_eyes = f13_ask_color(user, "Choose your character's left eye colour:", "Character Preference", "#"+left_eye_color)
					if(new_eyes)
						left_eye_color = sanitize_hexcolor(new_eyes, 6)

				if("eye_right")
					var/new_eyes = f13_ask_color(user, "Choose your character's right eye colour:", "Character Preference", "#"+right_eye_color)
					if(new_eyes)
						right_eye_color = sanitize_hexcolor(new_eyes, 6)

				if("eye_type")
					var/new_eye_type = f13_ask_list(user, "Choose your character's eye type.", "Character Preference", GLOB.eye_types)
					if(new_eye_type)
						eye_type = new_eye_type

				if("toggle_split_eyes")
					split_eye_colors = !split_eye_colors
					right_eye_color = left_eye_color

				if("species")
					var/result = f13_ask_list(user, "Select a species", "Species Selection", GLOB.roundstart_race_names)
					if(result)
						var/newtype = GLOB.species_list[GLOB.roundstart_race_names[result]]
						pref_species = new newtype()
						EnforceQuirkLimits() //perks that don't suit the new species are dropped
						//let's ensure that no weird shit happens on species swapping.
						custom_species = null
						if(!parent.can_have_part("mam_body_markings"))
							features["mam_body_markings"] = list()
						if(parent.can_have_part("mam_body_markings"))
							if(features["mam_body_markings"] == "None")
								features["mam_body_markings"] = list()
						if(parent.can_have_part("tail_lizard"))
							features["tail_lizard"] = "Smooth"
						if(pref_species.id == "felinid")
							features["mam_tail"] = "Cat"
							features["mam_ears"] = "Cat"

						//Now that we changed our species, we must verify that the mutant colour is still allowed.
						var/temp_hsv = RGBtoHSV(features["mcolor"])
						if(features["mcolor"] == "#000000" || (!(MUTCOLORS_PARTSONLY in pref_species.species_traits) && ReadHSV(temp_hsv)[3] < ReadHSV("#202020")[3]))
							features["mcolor"] = pref_species.default_color
						if(features["mcolor2"] == "#000000" || (!(MUTCOLORS_PARTSONLY in pref_species.species_traits) && ReadHSV(temp_hsv)[3] < ReadHSV("#202020")[3]))
							features["mcolor2"] = pref_species.default_color
						if(features["mcolor3"] == "#000000" || (!(MUTCOLORS_PARTSONLY in pref_species.species_traits) && ReadHSV(temp_hsv)[3] < ReadHSV("#202020")[3]))
							features["mcolor3"] = pref_species.default_color

						//switch to the type of eyes the species uses
						eye_type = pref_species.eye_type

				if("chat_color")
					var/new_runecolor = f13_ask_color(user, "Choose your character's runechat color:", "Character Preference", "#"+features["chat_color"])
					if(new_runecolor)
						features["chat_color"] = sanitize_hexcolor(new_runecolor, 6)

				if("s_tone")
					var/list/choices = GLOB.skin_tones - GLOB.nonstandard_skin_tones
					if(CONFIG_GET(flag/allow_custom_skintones))
						choices += "custom"
					var/new_s_tone = f13_ask_list(user, "Choose your character's skin tone:", "Character Preference", choices)
					if(new_s_tone)
						if(new_s_tone == "custom")
							var/default = use_custom_skin_tone ? skin_tone : null
							var/custom_tone = f13_ask_color(user, "Choose your custom skin tone:", "Character Preference", default)
							if(custom_tone)
								var/temp_hsv = RGBtoHSV(custom_tone)
								if(ReadHSV(temp_hsv)[3] < ReadHSV("#333333")[3]) // rgb(50,50,50)
									to_chat(user,span_danger("Invalid color. Your color is not bright enough."))
								else
									use_custom_skin_tone = TRUE
									skin_tone = custom_tone
						else
							use_custom_skin_tone = FALSE
							skin_tone = new_s_tone

				//advanced color mode toggle
				if("color_scheme")
					if(features["color_scheme"] == ADVANCED_CHARACTER_COLORING)
						features["color_scheme"] = OLD_CHARACTER_COLORING
					else
						features["color_scheme"] = ADVANCED_CHARACTER_COLORING

				if("ooccolor")
					var/new_ooccolor = f13_ask_color(user, "Choose your OOC colour:", "Game Preference", ooccolor)
					if(new_ooccolor)
						ooccolor = new_ooccolor

				if("aooccolor")
					var/new_aooccolor = f13_ask_color(user, "Choose your Antag OOC colour:", "Game Preference", ooccolor)
					if(new_aooccolor)
						aooccolor = new_aooccolor

				if("bag")
					var/new_backbag = f13_ask_list(user, "Choose your character's style of bag:", "Character Preference", GLOB.backbaglist)
					if(new_backbag)
						backbag = new_backbag

				if("suit")
					if(jumpsuit_style == PREF_SUIT)
						jumpsuit_style = PREF_SKIRT
					else
						jumpsuit_style = PREF_SUIT

/*
				if("uplink_loc")
					var/new_loc = f13_ask_list(user, "Choose your character's traitor uplink spawn location:", "Character Preference", GLOB.uplink_spawn_loc_list)
					if(new_loc)
						uplink_spawn_loc = new_loc

				if("ai_core_icon")
					var/ai_core_icon = f13_ask_list(user, "Choose your preferred AI core display screen:", "AI Core Display Screen Selection", GLOB.ai_core_display_screens)
					if(ai_core_icon)
						preferred_ai_core_display = ai_core_icon
*/
				if("sec_dept")
					var/department = f13_ask_list(user, "Choose your preferred security department:", "Security Departments", GLOB.security_depts_prefs)
					if(department)
						prefered_security_department = department

				if ("preferred_map")
					var/maplist = list()
					var/default = "Default"
					if (config.defaultmap)
						default += " ([config.defaultmap.map_name])"
					for (var/M in config.maplist)
						var/datum/map_config/VM = config.maplist[M]
						var/friendlyname = "[VM.map_name] "
						if (VM.voteweight <= 0)
							friendlyname += " (disabled)"
						maplist[friendlyname] = VM.map_name
					maplist[default] = null
					var/pickedmap = f13_ask_list(user, "Choose your preferred map. This will be used to help weight random map selection.", "Character Preference", maplist)
					if (pickedmap)
						preferred_map = maplist[pickedmap]

				if ("preferred_chaos")
					var/pickedchaos = f13_ask_list(user, "Choose your preferred level of chaos. This will help with dynamic threat level ratings.", "Character Preference", list(CHAOS_NONE,CHAOS_LOW,CHAOS_MED,CHAOS_HIGH,CHAOS_MAX))
					preferred_chaos = pickedchaos
				if ("clientfps")
					var/desiredfps = f13_ask_number(user, "Choose your desired fps. (0 = synced with server tick rate (currently:[world.fps]))", "Character Preference", clientfps)
					if (!isnull(desiredfps))
						clientfps = desiredfps
						parent.fps = desiredfps
				if("ui")
					var/pickedui = f13_ask_list(user, "Choose your UI style.", "Character Preference", GLOB.available_ui_styles, UI_style)
					if(pickedui)
						UI_style = pickedui
						if (parent && parent.mob && parent.mob.hud_used)
							parent.mob.hud_used.update_ui_style(ui_style2icon(UI_style))
				if("pda_style")
					var/pickedPDAStyle = f13_ask_list(user, "Choose your PDA style.", "Character Preference", GLOB.pda_styles, pda_style)
					if(pickedPDAStyle)
						pda_style = pickedPDAStyle
				if("pda_color")
					var/pickedPDAColor = f13_ask_color(user, "Choose your PDA Interface color.", "Character Preference", pda_color)
					if(pickedPDAColor)
						pda_color = pickedPDAColor
				if("pda_skin")
					var/pickedPDASkin = f13_ask_list(user, "Choose your PDA reskin.", "Character Preference", GLOB.pda_reskins, pda_skin)
					if(pickedPDASkin)
						pda_skin = pickedPDASkin
				if ("max_chat_length")
					var/desiredlength = f13_ask_number(user, "Choose the max character length of shown Runechat messages. Valid range is 1 to [CHAT_MESSAGE_MAX_LENGTH] (default: [initial(max_chat_length)]))", "Character Preference", max_chat_length)
					if (!isnull(desiredlength))
						max_chat_length = clamp(desiredlength, 1, CHAT_MESSAGE_MAX_LENGTH)

				if("hud_toggle_color")
					var/new_toggle_color = f13_ask_color(user, "Choose your HUD toggle flash color:", "Game Preference", hud_toggle_color)
					if(new_toggle_color)
						hud_toggle_color = new_toggle_color

				if("gender")
					var/chosengender = f13_ask_list(user, "Select your character's gender.", "Gender Selection", list(MALE,FEMALE,"nonbinary","object"), gender)
					if(!chosengender)
						return
					switch(chosengender)
						if("nonbinary")
							chosengender = PLURAL
							features["body_model"] = pick(MALE, FEMALE)
						if("object")
							chosengender = NEUTER
							features["body_model"] = MALE
						else
							features["body_model"] = chosengender
					gender = chosengender

				if("body_size")
					var/min = CONFIG_GET(number/body_size_min)
					var/max = CONFIG_GET(number/body_size_max)
					var/danger = CONFIG_GET(number/threshold_body_size_slowdown)
					var/new_body_size = f13_ask_number(user, "Choose your desired sprite size: ([min*100]%-[max*100]%)\nWarning: This may make your character look distorted[danger > min ? "! Additionally, a proportional movement speed penalty will be applied to characters smaller than [danger*100]%." : "!"]", "Character Preference", features["body_size"]*100)
					if (new_body_size)
						new_body_size = clamp(new_body_size * 0.01, min, max)
						var/dorfy
						if((new_body_size + 0.01) < danger) // Adding 0.01 as a dumb fix to prevent the warning message from appearing when exactly at threshold... Not sure why that happens in the first place.
							dorfy = tgalert(user, "You have chosen a size below the slowdown threshold of [danger*100]%. For balancing purposes, the further you go below this percentage, the slower your character will be. Do you wish to keep this size?", "Speed Penalty Alert", "Yes", "Move it to the threshold", "No")
							if(dorfy == "Move it to the threshold")
								new_body_size = danger
							if(!dorfy) //Aborts if this var is somehow empty
								return
						if(dorfy != "No")
							features["body_size"] = new_body_size


				if("bodysprite")
					var/selected_body_sprite = f13_ask_list(user, "Choose your desired body sprite", "Character Preference", pref_species.allowed_limb_ids)
					if(selected_body_sprite)
						chosen_limb_id = selected_body_sprite //this gets sanitized before loading

		else
			switch(href_list["preference"])
				//CITADEL PREFERENCES EDIT - I can't figure out how to modularize these, so they have to go here. :c -Pooj
				if("widescreenpref")
					widescreenpref = !widescreenpref
					user.client.change_view(CONFIG_GET(string/default_view))
				if("end_of_round_deathmatch")
					end_of_round_deathmatch = !end_of_round_deathmatch
				if("set_matchmaking_pref")
					var/datum/matchmaking_pref/matchmake_type = text2path(href_list["matchmake_type"])
					if(matchmake_type in SSmatchmaking?.all_match_types)
						var/max_matches = initial(matchmake_type.max_matches)
						if(max_matches == 1)
							if(matchmaking_prefs[matchmake_type])
								matchmaking_prefs -= matchmake_type
							else
								matchmaking_prefs[matchmake_type] = TRUE
						else if(max_matches)
							var/current_value = clamp((matchmaking_prefs[matchmake_type] || 0), 0, max_matches)
							var/desired_matches = f13_ask_number(user, "Set the amount", "[initial(matchmake_type.pref_text)]", current_value)
							if (!isnull(desired_matches))
								if(desired_matches == 0)
									matchmaking_prefs -= matchmake_type
								else
									matchmaking_prefs[matchmake_type] = clamp(desired_matches, 1, max_matches)
				if("autostand")
					autostand = !autostand
				if("auto_ooc")
					auto_ooc = !auto_ooc
				if("no_tetris_storage")
					no_tetris_storage = !no_tetris_storage
				if("guncursor")
					cb_toggles ^= AIM_CURSOR_ON
				if ("screenshake")
					var/desiredshake = f13_ask_number(user, "Set the amount of screenshake you want. \n(0 = disabled, 100 = full, 200 = maximum.)", "Character Preference", screenshake)
					if (!isnull(desiredshake))
						screenshake = desiredshake
				if("damagescreenshake")
					switch(damagescreenshake)
						if(0)
							damagescreenshake = 1
						if(1)
							damagescreenshake = 2
						if(2)
							damagescreenshake = 0
						else
							damagescreenshake = 1
				//END CITADEL EDIT
				if("publicity")
					if(unlock_content)
						toggles ^= MEMBER_PUBLIC

				if("body_model")
					features["body_model"] = features["body_model"] == MALE ? FEMALE : MALE

				if("hotkeys")
					hotkeys = !hotkeys
					user.client.ensure_keys_set(src)

				if("keybindings_capture")
					var/datum/keybinding/kb = GLOB.keybindings_by_name[href_list["keybinding"]]
					CaptureKeybinding(user, kb, href_list["old_key"], text2num(href_list["independent"]), kb.special || kb.clientside)
					return

				if("keybindings_set")
					var/kb_name = href_list["keybinding"]
					if(!kb_name)
						user << browse(null, "window=capturekeypress")
						ShowChoices(user)
						return

					var/independent = href_list["independent"]

					var/clear_key = text2num(href_list["clear_key"])
					var/old_key = href_list["old_key"]
					if(clear_key)
						if(independent)
							modless_key_bindings -= old_key
						else
							if(key_bindings[old_key])
								key_bindings[old_key] -= kb_name
								LAZYADD(key_bindings["Unbound"], kb_name)
								if(!length(key_bindings[old_key]))
									key_bindings -= old_key
						user << browse(null, "window=capturekeypress")
						if(href_list["special"])		// special keys need a full reset
							user.client.ensure_keys_set(src)
						save_preferences()
						ShowChoices(user)
						return

					var/new_key = uppertext(href_list["key"])
					var/AltMod = text2num(href_list["alt"]) ? "Alt" : ""
					var/CtrlMod = text2num(href_list["ctrl"]) ? "Ctrl" : ""
					var/ShiftMod = text2num(href_list["shift"]) ? "Shift" : ""
					var/numpad = text2num(href_list["numpad"]) ? "Numpad" : ""
					// var/key_code = text2num(href_list["key_code"])

					if(GLOB._kbMap[new_key])
						new_key = GLOB._kbMap[new_key]

					var/full_key
					switch(new_key)
						if("Alt")
							full_key = "[new_key][CtrlMod][ShiftMod]"
						if("Ctrl")
							full_key = "[AltMod][new_key][ShiftMod]"
						if("Shift")
							full_key = "[AltMod][CtrlMod][new_key]"
						else
							full_key = "[AltMod][CtrlMod][ShiftMod][numpad][new_key]"
					if(independent)
						modless_key_bindings -= old_key
						modless_key_bindings[full_key] = kb_name
					else
						if(key_bindings[old_key])
							key_bindings[old_key] -= kb_name
							if(!length(key_bindings[old_key]))
								key_bindings -= old_key
						key_bindings[full_key] += list(kb_name)
						key_bindings[full_key] = sortList(key_bindings[full_key])
					if(href_list["special"])		// special keys need a full reset
						user.client.ensure_keys_set(src)
					user << browse(null, "window=capturekeypress")
					save_preferences()

				if("keybindings_reset")
					var/choice = tgalert(user, "Would you prefer 'hotkey' or 'classic' defaults?", "Setup keybindings", "Hotkey", "Classic", "Cancel")
					if(!choice || choice == "Cancel")
						ShowChoices(user)
						return
					hotkeys = (choice == "Hotkey")
					key_bindings = (hotkeys) ? deepCopyList(GLOB.hotkey_keybinding_list_by_key) : deepCopyList(GLOB.classic_keybinding_list_by_key)
					modless_key_bindings = list()
					user.client.ensure_keys_set(src)

				if("chat_on_map")
					chat_on_map = !chat_on_map
				if("see_chat_non_mob")
					see_chat_non_mob = !see_chat_non_mob
				if("see_rc_emotes")
					see_rc_emotes = !see_rc_emotes

				if("action_buttons")
					buttons_locked = !buttons_locked
				if("tgui_fancy")
					tgui_fancy = !tgui_fancy
				if("tgui_lock")
					tgui_lock = !tgui_lock
				if("winflash")
					windowflashing = !windowflashing
				if("hear_adminhelps")
					toggles ^= SOUND_ADMINHELP
				if("announce_login")
					toggles ^= ANNOUNCE_LOGIN
				if("combohud_lighting")
					toggles ^= COMBOHUD_LIGHTING
				if("toggle_split_admin_tabs")
					toggles ^= SPLIT_ADMIN_TABS

				if("be_special")
					var/be_special_type = href_list["be_special_type"]
					if(be_special_type in be_special)
						be_special -= be_special_type
					else
						be_special += be_special_type

				if("name")
					be_random_name = !be_random_name
					if(isnewplayer(parent.mob)) // Update the player panel with the new name.
						var/mob/dead/new_player/player_mob = parent.mob
						player_mob.new_player_panel()

				if("auto_identify_faction_radio")
					auto_identify_faction_radio = !auto_identify_faction_radio

				if("all")
					be_random_body = !be_random_body

				if("hear_midis")
					toggles ^= SOUND_MIDI

				if("persistent_scars")
					persistent_scars = !persistent_scars

				if("clear_scars")
					to_chat(user, span_notice("All scar slots cleared. Please save character to confirm."))
					scars_list["1"] = ""
					scars_list["2"] = ""
					scars_list["3"] = ""
					scars_list["4"] = ""
					scars_list["5"] = ""

				if("lobby_music")
					toggles ^= SOUND_LOBBY
					if((toggles & SOUND_LOBBY) && user.client && isnewplayer(user))
						user.client.playtitlemusic()
					else
						user.stop_sound_channel(CHANNEL_LOBBYMUSIC)

				if("ghost_ears")
					chat_toggles ^= CHAT_GHOSTEARS

				if("music_streaming")
					toggles ^= MUSIC_RADIO

				if("ghost_sight")
					chat_toggles ^= CHAT_GHOSTSIGHT

				if("ghost_whispers")
					chat_toggles ^= CHAT_GHOSTWHISPER

				if("ghost_radio")
					chat_toggles ^= CHAT_GHOSTRADIO

				if("ghost_pda")
					chat_toggles ^= CHAT_GHOSTPDA

				if("income_pings")
					chat_toggles ^= CHAT_BANKCARD

				if("pull_requests")
					chat_toggles ^= CHAT_PULLR

				if("allow_midround_antag")
					toggles ^= MIDROUND_ANTAG

				if("parallaxup")
					parallax = WRAP(parallax + 1, PARALLAX_INSANE, PARALLAX_DISABLE + 1)
					if (parent && parent.mob && parent.mob.hud_used)
						parent.mob.hud_used.update_parallax_pref(parent.mob)

				if("parallaxdown")
					parallax = WRAP(parallax - 1, PARALLAX_INSANE, PARALLAX_DISABLE + 1)
					if (parent && parent.mob && parent.mob.hud_used)
						parent.mob.hud_used.update_parallax_pref(parent.mob)

				if("ambientocclusion")
					ambientocclusion = !ambientocclusion
					if(parent && parent.screen && parent.screen.len)
						var/obj/screen/plane_master/game_world/G = parent.mob.hud_used.plane_masters["[GAME_PLANE]"]
						var/obj/screen/plane_master/objitem/OI = parent.mob.hud_used.plane_masters["[OBJITEM_PLANE]"]
						var/obj/screen/plane_master/mob/M = parent.mob.hud_used.plane_masters["[MOB_PLANE]"]
						var/obj/screen/plane_master/above_wall/A = parent.mob.hud_used.plane_masters["[ABOVE_WALL_PLANE]"]
						var/obj/screen/plane_master/wall/W = parent.mob.hud_used.plane_masters["[WALL_PLANE]"]
						G.backdrop(parent.mob)
						OI.backdrop(parent.mob)
						M.backdrop(parent.mob)
						A.backdrop(parent.mob)
						W.backdrop(parent.mob)

				if("auto_fit_viewport")
					auto_fit_viewport = !auto_fit_viewport
					if(auto_fit_viewport && parent)
						parent.fit_viewport()

				if("hud_toggle_flash")
					hud_toggle_flash = !hud_toggle_flash

				if("save")
					save_preferences()
					save_character()

				if("load")
					load_preferences()
					load_character()

				if("changeslot")
					if(!load_character(text2num(href_list["num"])))
						random_character()
						real_name = random_unique_name(gender)
						save_character()
					if(isnewplayer(parent.mob)) // Update the player panel with the new name.
						var/mob/dead/new_player/player_mob = parent.mob
						player_mob.new_player_panel()

				if("tab")
					if(href_list["tab"])
						current_tab = text2num(href_list["tab"])

	chat_toggles |= CHAT_LOOC // the LOOC stays on during sex
	if(href_list["preference"] == "gear")
		if(href_list["clear_loadout"])
			loadout_data["SAVE_[loadout_slot]"] = list()

			save_preferences()
		if(href_list["select_category"])
			gear_category = html_decode(href_list["select_category"])
			gear_subcategory = GLOB.loadout_categories[gear_category][1]
		if(href_list["select_subcategory"])
			gear_subcategory = html_decode(href_list["select_subcategory"])
		if(href_list["toggle_gear_path"])
			var/name = html_decode(href_list["toggle_gear_path"])
			var/datum/gear/G = GLOB.loadout_items[gear_category][gear_subcategory][name]
			if(!G)
				return
			var/toggle = text2num(href_list["toggle_gear"])
			if(!toggle && has_loadout_gear(loadout_slot, "[G.type]"))//toggling off and the item effectively is in chosen gear)
				remove_gear_from_loadout(loadout_slot, "[G.type]")
			else if(toggle && !(has_loadout_gear(loadout_slot, "[G.type]")))
				/*
				if(!is_loadout_slot_available(G.category))
					to_chat(user, span_danger("You cannot take this loadout, as you've already chosen too many of the same category!"))
					return
				*/
				if(G.donoritem && !G.donator_ckey_check(user.ckey))
					to_chat(user, span_danger("This is an item intended for donator use only. You are not authorized to use this item."))
					return
				if(gear_points >= initial(G.cost))
					var/list/new_loadout_data = list(LOADOUT_ITEM = "[G.type]")
					if(loadout_data["SAVE_[loadout_slot]"])
						loadout_data["SAVE_[loadout_slot]"] += list(new_loadout_data) //double packed because it does the union of the CONTENTS of the lists
					else
						loadout_data["SAVE_[loadout_slot]"] = list(new_loadout_data) //double packed because you somehow had no save slot in your loadout?

		if(href_list["loadout_color"] || href_list["loadout_rename"] || href_list["loadout_redescribe"])
		//if the gear doesn't exist, or they don't have it, ignore the request
			var/name = html_decode(href_list["loadout_gear_name"])
			var/datum/gear/G = GLOB.loadout_items[gear_category][gear_subcategory][name]
			if(!G)
				return
			var/user_gear = has_loadout_gear(loadout_slot, "[G.type]")
			if(!user_gear)
				return

			//possible requests: rename, redescribe (recolor/recolor polychrom not ported)
			//always make sure the gear allows said request before proceeding

			//both renaming and redescribing strip the input to stop html injection

			//renaming is only allowed if it has the flag for it
			if(href_list["loadout_rename"] && (G.loadout_flags & LOADOUT_CAN_NAME))
				var/new_name = stripped_input(user, "Enter new name for item. Maximum [MAX_NAME_LEN] characters.", "Loadout Item Naming", null, MAX_NAME_LEN)
				if(new_name)
					user_gear[LOADOUT_CUSTOM_NAME] = new_name

			//redescribing is only allowed if it has the flag for it
			if(href_list["loadout_redescribe"] && (G.loadout_flags & LOADOUT_CAN_DESCRIPTION)) //redescribe isnt a real word but i can't think of the right term to use
				var/new_description = stripped_input(user, "Enter new description for item. Maximum 500 characters.", "Loadout Item Redescribing", null, 500)
				if(new_description)
					user_gear[LOADOUT_CUSTOM_DESCRIPTION] = new_description

	ShowChoices(user)
	return 1

/datum/preferences/proc/copy_to(mob/living/carbon/human/character, icon_updates = 1, roundstart_checks = TRUE, initial_spawn = FALSE)
	if(be_random_name)
		real_name = pref_species.random_name(gender)

	if(be_random_body)
		random_character(gender)

	if(roundstart_checks)
		if(CONFIG_GET(flag/humans_need_surnames) && (pref_species.id == "human"))
			var/firstspace = findtext(real_name, " ")
			var/name_length = length(real_name)
			if(!firstspace)	//we need a surname
				real_name += " [pick(GLOB.last_names)]"
			else if(firstspace == name_length)
				real_name += "[pick(GLOB.last_names)]"

	character.real_name = real_name
	character.name = character.real_name
	character.custom_species = custom_species

	character.gender = gender
	character.age = age
	//S.P.E.C.I.A.L.
	fix_special_values()
	character.special_s = special_s
	character.special_p = special_p
	character.special_e = special_e
	character.special_c = special_c
	character.special_i = special_i
	character.special_a = special_a
	character.special_l = special_l

	character.initialize_special_stats()

	character.left_eye_color = left_eye_color
	character.right_eye_color = right_eye_color
	var/obj/item/organ/eyes/organ_eyes = character.getorgan(/obj/item/organ/eyes)
	if(organ_eyes)
		if(!initial(organ_eyes.left_eye_color))
			organ_eyes.left_eye_color = left_eye_color
			organ_eyes.right_eye_color = right_eye_color
		organ_eyes.old_left_eye_color = left_eye_color
		organ_eyes.old_right_eye_color = right_eye_color
	character.hair_color = hair_color
	character.facial_hair_color = facial_hair_color
	character.skin_tone = skin_tone
	character.dna.skin_tone_override = use_custom_skin_tone ? skin_tone : null
	character.hair_style = hair_style
	character.facial_hair_style = facial_hair_style
	character.underwear = underwear

	character.saved_underwear = underwear
	character.undershirt = undershirt
	character.saved_undershirt = undershirt
	character.socks = socks
	character.saved_socks = socks
	character.undie_color = undie_color
	character.shirt_color = shirt_color
	character.socks_color = socks_color

	var/datum/species/chosen_species
	if(!roundstart_checks || (pref_species.id in GLOB.roundstart_races))
		chosen_species = pref_species.type
	else
		chosen_species = /datum/species/human
		pref_species = new /datum/species/human
		save_character()

	var/old_size = character.dna.features["body_size"]

	character.dna.features = features.Copy()
	character.set_species(chosen_species, icon_update = FALSE, pref_load = TRUE)
	character.dna.species.eye_type = eye_type
	character.tastes = list(character.dna.features["taste"] = 1)
	if(chosen_limb_id && (chosen_limb_id in character.dna.species.allowed_limb_ids))
		character.dna.species.mutant_bodyparts["limbs_id"] = chosen_limb_id
	character.dna.real_name = character.real_name
	character.dna.custom_species = character.custom_species

	if(((parent && parent.can_have_part("legs")) || pref_species.mutant_bodyparts["legs"])  && (character.dna.features["legs"] == "Digitigrade" || character.dna.features["legs"] == "Avian"))
		pref_species.species_traits |= DIGITIGRADE
	else
		pref_species.species_traits -= DIGITIGRADE

	if(DIGITIGRADE in pref_species.species_traits)
		character.Digitigrade_Leg_Swap(FALSE)
	else
		character.Digitigrade_Leg_Swap(TRUE)

	character.dna.update_body_size(old_size)

	//speech stuff
	if(custom_tongue != "default")
		var/new_tongue = GLOB.roundstart_tongues[custom_tongue]
		if(new_tongue)
			character.dna.species.mutanttongue = new_tongue //this means we get our tongue when we clone
			var/obj/item/organ/tongue/T = character.getorganslot(ORGAN_SLOT_TONGUE)
			if(T)
				qdel(T)
			var/obj/item/organ/tongue/new_custom_tongue = new new_tongue
			new_custom_tongue.Insert(character)
	if(custom_speech_verb != "default")
		character.dna.species.say_mod = custom_speech_verb

	//limb stuff, only done when initially spawning in
	if(initial_spawn)
		//delete any existing prosthetic limbs to make sure no remnant prosthetics are left over - But DO NOT delete those that are species-related
		for(var/obj/item/bodypart/part in character.bodyparts)
			if(part.status == BODYPART_ROBOTIC && !part.render_like_organic)
				qdel(part)
		character.regenerate_limbs() //regenerate limbs so now you only have normal limbs
		for(var/modified_limb in modified_limbs)
			var/modification = modified_limbs[modified_limb][1]
			var/obj/item/bodypart/old_part = character.get_bodypart(modified_limb)
			if(modification == LOADOUT_LIMB_PROSTHETIC)
				var/obj/item/bodypart/new_limb
				switch(modified_limb)
					if(BODY_ZONE_L_ARM)
						new_limb = new/obj/item/bodypart/l_arm/robot/surplus(character)
					if(BODY_ZONE_R_ARM)
						new_limb = new/obj/item/bodypart/r_arm/robot/surplus(character)
					if(BODY_ZONE_L_LEG)
						new_limb = new/obj/item/bodypart/l_leg/robot/surplus(character)
					if(BODY_ZONE_R_LEG)
						new_limb = new/obj/item/bodypart/r_leg/robot/surplus(character)
				var/prosthetic_type = modified_limbs[modified_limb][2]
				if(prosthetic_type != "prosthetic") //lets just leave the old sprites as they are
					new_limb.icon = wrap_file("icons/mob/augmentation/cosmetic_prosthetic/[prosthetic_type].dmi")
				new_limb.replace_limb(character)
			qdel(old_part)

	SEND_SIGNAL(character, COMSIG_HUMAN_PREFS_COPIED_TO, src, icon_updates, roundstart_checks)

	//let's be sure the character updates
	if(icon_updates)
		character.update_body()
		character.update_hair()

/datum/preferences/proc/post_copy_to(mob/living/carbon/human/character)
	//if no legs, and not a paraplegic or a slime, give them a free wheelchair
	if(modified_limbs[BODY_ZONE_L_LEG] == LOADOUT_LIMB_AMPUTATED && modified_limbs[BODY_ZONE_R_LEG] == LOADOUT_LIMB_AMPUTATED && !character.has_quirk(/datum/quirk/paraplegic) && !isjellyperson(character))
		if(character.buckled)
			character.buckled.unbuckle_mob(character)
		var/turf/T = get_turf(character)
		var/obj/structure/chair/spawn_chair = locate() in T
		var/obj/vehicle/ridden/wheelchair/wheels = new(T)
		if(spawn_chair) // Makes spawning on the arrivals shuttle more consistent looking
			wheels.setDir(spawn_chair.dir)
		wheels.buckle_mob(character)

/datum/preferences/proc/get_default_name(name_id)
	switch(name_id)
		if("human")
			return random_unique_name()
//		if("ai")
//			return pick(GLOB.ai_names)
		if("cyborg")
			return DEFAULT_CYBORG_NAME
	return random_unique_name()

/datum/preferences/proc/ask_for_custom_name(mob/user,name_id)
	var/namedata = GLOB.preferences_custom_names[name_id]
	if(!namedata)
		return

	var/raw_name = f13_ask_text(user, "Choose your character's [namedata["qdesc"]]:", "Character Preference")
	if(!raw_name)
		if(namedata["allow_null"])
			custom_names[name_id] = get_default_name(name_id)
		else
			return
	else
		var/sanitized_name = reject_bad_name(raw_name,namedata["allow_numbers"])
		if(!sanitized_name)
			to_chat(user, "<font color='red'>Invalid name. Your name should be at least 2 and at most [MAX_NAME_LEN] characters long. It may only contain the characters A-Z, a-z,[namedata["allow_numbers"] ? ",0-9," : ""] -, ' and .</font>")
			return
		else
			custom_names[name_id] = sanitized_name

/datum/preferences/proc/get_filtered_holoform(filter_type)
	if(!custom_holoform_icon)
		return
	LAZYINITLIST(cached_holoform_icons)
	if(!cached_holoform_icons[filter_type])
		cached_holoform_icons[filter_type] = process_holoform_icon_filter(custom_holoform_icon, filter_type)
	return cached_holoform_icons[filter_type]

//Resets the client's keybindings. Asks them for which
/datum/preferences/proc/force_reset_keybindings()
	var/choice = tgalert(parent.mob, "Your basic keybindings need to be reset, emotes will remain as before. Would you prefer 'hotkey' or 'classic' mode?", "Reset keybindings", "Hotkey", "Classic")
	hotkeys = (choice != "Classic")
	force_reset_keybindings_direct(hotkeys)

/// Does the actual reset
/datum/preferences/proc/force_reset_keybindings_direct(hotkeys = TRUE)
	var/list/oldkeys = key_bindings
	key_bindings = (hotkeys) ? deepCopyList(GLOB.hotkey_keybinding_list_by_key) : deepCopyList(GLOB.classic_keybinding_list_by_key)

	for(var/key in oldkeys)
		if(!key_bindings[key])
			key_bindings[key] = oldkeys[key]
	parent?.ensure_keys_set(src)

/datum/preferences/proc/is_loadout_slot_available(slot)
	var/list/L
	LAZYINITLIST(L)
	for(var/i in loadout_data["SAVE_[loadout_slot]"])
		var/datum/gear/G = i[LOADOUT_ITEM]
		var/occupied_slots = L[initial(G.category)] ? L[initial(G.category)] + 1 : 1
		LAZYSET(L, initial(G.category), occupied_slots)
	switch(slot)
		if(SLOT_IN_BACKPACK)
			if(L[LOADOUT_CATEGORY_BACKPACK] < BACKPACK_SLOT_AMT)
				return TRUE
		if(SLOT_HANDS)
			if(L[LOADOUT_CATEGORY_HANDS] < HANDS_SLOT_AMT)
				return TRUE
		else
			if(L[slot] < DEFAULT_SLOT_AMT)
				return TRUE

/datum/preferences/proc/has_loadout_gear(save_slot, gear_type)
	var/list/gear_list = loadout_data["SAVE_[save_slot]"]
	for(var/loadout_gear in gear_list)
		if(loadout_gear[LOADOUT_ITEM] == gear_type)
			return loadout_gear
	return FALSE

/datum/preferences/proc/remove_gear_from_loadout(save_slot, gear_type)
	var/find_gear = has_loadout_gear(save_slot, gear_type)
	if(find_gear)
		loadout_data["SAVE_[save_slot]"] -= list(find_gear)

/datum/preferences/proc/reset_quirks(why)
	all_quirks = list()
	if(istype(parent))
		switch(why)
			if("balance")
				to_chat(parent, span_userdanger("Your Perk Point balance was invalid! Your Traits and Perks have been reset, and you'll need to set them up again."))
			if("max")
				to_chat(parent, span_userdanger("Your character had too many beneficial Perks, likely due to a bug! Your Traits and Perks have been reset, and you'll need to set them up again."))
			else
				to_chat(parent, span_userdanger("Something went wrong! Your Traits and Perks have been reset, and you'll need to set them up again."))

/datum/preferences/proc/clamp_special_values() // S.P.E.C.I.A.L.
	special_s = clamp(special_s, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	special_p = clamp(special_p, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	special_e = clamp(special_e, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	special_c = clamp(special_c, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	special_i = clamp(special_i, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	special_a = clamp(special_a, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	special_l = clamp(special_l, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)

/datum/preferences/proc/reset_special_values() // S.P.E.C.I.A.L.
	special_s = SPECIAL_DEFAULT_ATTR_VALUE
	special_p = SPECIAL_DEFAULT_ATTR_VALUE
	special_e = SPECIAL_DEFAULT_ATTR_VALUE
	special_c = SPECIAL_DEFAULT_ATTR_VALUE
	special_i = SPECIAL_DEFAULT_ATTR_VALUE
	special_a = SPECIAL_DEFAULT_ATTR_VALUE
	special_l = SPECIAL_DEFAULT_ATTR_VALUE

/datum/preferences/proc/fix_special_values() // S.P.E.C.I.A.L.
	clamp_special_values()
	var/sum = special_s + special_p + special_e + special_c + special_i + special_a + special_l
	if(sum > SPECIAL_MAX_POINT_SUM_CAP)
		reset_special_values()


#undef DEFAULT_SLOT_AMT
#undef HANDS_SLOT_AMT
#undef BACKPACK_SLOT_AMT
