// Where each verb goes on the terminal. They stay ordinary verbs: this only gives them a page, a section and a name that says what
// they do. One that isn't in here is still shown, by its own name in the section its category belongs to.
#ifdef F13_HUD_V13

/// page -> section -> verb -> "label|hint|words to find it by".
/// * A section ending in + is open until the player folds it.
/// * A label starting with ! asks first. Only for what can't be taken back and doesn't ask by itself.
/// * "Group>Label" puts verbs with the same group next to each other on one line.
/// * A hint of key:x is the key the player has for the keybinding called x.
/proc/f13_action_list()
	return list(
		"ACTIONS" = list(
			"BODY+" = list(
				/mob/living/proc/lay_down = "Body>Rest|key:toggle_resting|lie lay stand get up",
				/mob/living/proc/mob_sleep = "Body>Sleep||nap",
				/mob/living/verb/resist = "Body>Resist|key:resist|escape break free unbuckle fire",
				/mob/living/carbon/human/verb/toggle_sneak_mode = "Body>Sneak|key:toggle_sneak|stealth hide",
				/mob/verb/pointed = "Gesture>Point at||something",
				/mob/living/proc/surrender = "Gesture>!Surrender||hands up give up yield",
				/mob/verb/pray = "Gesture>Pray||god",
				/mob/living/verb/lookup = "Look>Up||z level above",
				/mob/living/verb/lookdown = "Look>Down||z level below",
				/mob/verb/up = "Climb>Up||move z level",
				/mob/verb/down = "Climb>Down||move z level",
				/mob/living/verb/layershift_up = "Stand>In front||shift layer upwards",
				/mob/living/verb/layershift_reset = "Stand>Normal||reset layer",
				/mob/living/verb/layershift_down = "Stand>Behind||shift layer downwards",
				/mob/verb/mode = "Use held item|key:activate_inhand|activate module",
				/mob/living/verb/give = "Give held item||hand offer",
				/mob/living/verb/stop_pulling1 = "Stop pulling|key:stop_pulling|drop drag",
				/mob/verb/cancel_camera = "Stop watching camera||reset view",
				/mob/living/verb/succumb = "!Succumb||die give up",
				/mob/proc/select_loadout = "Choose your loadout||kit equipment job",
				/mob/living/carbon/monkey/verb/removeinternal = "Take off internals||mask oxygen",
				/mob/living/carbon/proc/immortality = "Resurrect yourself",
				/mob/living/carbon/human/proc/CQC_help = "Moves>CQC||martial art",
				/mob/living/carbon/human/proc/berserker_blows_help = "Moves>Berserker||martial art",
				/mob/living/carbon/human/proc/plasma_fist_help = "Moves>Plasma fist||martial art",
				/mob/living/carbon/human/proc/raging_boar_help = "Moves>Raging boar||martial art",
				/mob/living/carbon/human/proc/rising_bass_help = "Moves>Rising bass||martial art",
				/mob/living/carbon/human/proc/sleeping_carp_help = "Moves>Sleeping carp||martial art",
				/mob/living/carbon/human/proc/wrestling_help = "Moves>Wrestling||martial art"),
			"GUARDIAN+" = list(
				/mob/living/simple_animal/hostile/guardian/verb/music_interact = "Music||play song"),
			"GHOST+" = list(
				/mob/dead/observer/verb/follow = "Find someone or somewhere||orbit follow jump teleport area mob watch observe",
				/mob/dead/observer/verb/toggle_ghostsee = "See>Ghosts||vision other",
				/mob/dead/observer/verb/toggle_data_huds = "See>HUDs||diag medical security",
				/mob/dead/observer/verb/toggle_health_scan = "See>Health on click||scan",
				/mob/dead/observer/verb/toggle_darkness = "Dark||darkness night vision light",
				/mob/dead/observer/verb/change_view_range = "Tiles||view range zoom",
				/mob/dead/observer/proc/open_spawners_menu = "Play>Ghost roles||spawners menu respawn",
				/mob/dead/observer/verb/possess = "Play>A creature||possess",
				/mob/dead/observer/verb/mafia_game_signup = "Play>Mafia||minigame",
				/mob/dead/observer/verb/register_pai_candidate = "Play>pAI||setup",
				/mob/dead/observer/verb/show_notificationprefs = "Play>Alerts||notification ghost role",
				/mob/dead/observer/verb/boo = "Do>Boo!||flicker lights scare",
				/mob/dead/observer/proc/view_gas = "Do>Test the air||gases atmos",
				/mob/dead/observer/verb/read_news = "Do>Read the news||newscaster",
				/mob/dead/observer/verb/reenter_corpse = "Re-enter your body||corpse",
				/mob/dead/observer/verb/restore_ghost_appearance = "You>Look like yourself||restore ghost character",
				/mob/dead/observer/verb/stay_dead = "You>Stay dead||dnr do not resuscitate"),
			"HELP AND PLAYERS+" = list(
				/client/verb/adminhelp = "Ask>Admins|key:admin_help|ahelp help report ticket",
				/client/verb/mentorhelp = "Ask>Mentors||mhelp help question how",
				/client/verb/who = "Players>Who is on||online admins mentors staff adminwho mentorwho",
				/client/verb/select_ignore = "Players>Ignore||mute block",
				/client/proc/self_playtime = "You>Playtime||hours",
				/client/proc/self_notes = "You>Admin remarks||notes",
				/client/verb/aooc = "Antagonist OOC",
				/client/verb/admin_notice = "Notice from the admins",
				/client/verb/bunker_auto_authorize = "Authorize for the panic bunker"),
			"ROUND+" = list(
				/mob/verb/vote = "Vote",
				/mob/dead/new_player/proc/open_interview = "Open your interview",
				/client/proc/eord_respawn = "Join the end of round fight||eord deathmatch respawn",
				/client/proc/ClearCredits = "Hide the credits",
				/client/proc/show_previous_roundend_report = "Your last round||report",
				/mob/verb/abandon_mob = "Respawn||lobby new character",
				/mob/living/verb/ghost = "Leave>Ghost||body observe die",
				/mob/camera/verb/ghost = "Leave>Ghost||body observe",
				/mob/dead/proc/server_hop = "Leave>Other server||hop"),
			"MENTOR" = list(
				/client/proc/cmd_mentor_pm_panel = "Mentor>Message a player||pm",
				/client/proc/show_mentor_memo = "Mentor>Memos||read",
				/client/proc/mentor_unfollow = "Mentor>Stop following",
				/client/proc/cmd_mentor_dementor = "Duty>Off||dementor",
				/client/proc/cmd_mentor_rementor = "Duty>On||rementor")),

		"DATA" = list(
			"READ AND LINKS+" = list(
				/client/verb/show_station_minimap = "World map||minimap",
				/mob/verb/open_language_menu = "Languages",
				/mob/dead/observer/verb/game_info = "Game info",
				/client/verb/motd = "Message of the day||motd welcome",
				/client/verb/changelog = "Changelog||updates new",
				/client/verb/openwiki = "Online>Wiki||guide",
				/client/verb/discord = "Online>Discord and rules",
				/client/verb/github = "Online>GitHub||source code",
				/client/verb/reportissue = "Report a bug||issue",
				/client/verb/showrevinfo = "Server version||revision")),

		"CHAR" = list(
			"LOOK+" = list(
				/mob/proc/manage_flavor_tests = "Describe yourself||flavor text description ooc notes",
				/mob/living/carbon/human/verb/SetProfilePic = "Profile picture",
				/mob/living/carbon/verb/change_runechat_color = "Colour of your speech||runechat",
				/mob/living/simple_animal/pet/catslug/proc/catslug_color = "Pick your color||catslug",
				/mob/living/silicon/verb/set_custom_holoform = "Holoform>Set||custom",
				/mob/living/silicon/verb/clear_custom_holoform = "Holoform>Clear||custom"),
			"IDENTITY+" = list(
				/datum/verbs/menu/Settings/verb/setup_character = "Character setup||preferences slots",
				/mob/living/verb/verify_identity = "Verify who you are"),
			"GROUPS+" = list(
				/mob/proc/leave_faction = "Your faction||leave invite recruit",
				/mob/proc/begin_head_voting = "Vote for a leader||faction head election",
				/mob/living/proc/creategang = "Start a gang||create",
				/mob/living/proc/leavegang = "Your gang||leave invite remove leader welcome color colour",
				/mob/living/proc/create_tribe = "Start a tribe||create",
				/mob/living/proc/leave_tribe = "Your tribe||leave invite remove leader welcome color colour")),

		"PARTY" = list(
			"ACTIONS+" = list(
				/mob/living/verb/create_party = "Start a party||create",
				/mob/living/verb/invite_to_party = "Invite someone||recruit",
				/mob/living/verb/commanding_presence = "Commanding Presence||rally speed charisma everyone near",
				/mob/living/verb/intimidating_presence = "Intimidating Presence||scare slow charisma everyone near")),

		"SET" = list(
			"LOOK+" = list(
				/client/verb/toggle_fullscreenwindow = "Fullscreen|key:fullscreen",
				/datum/verbs/menu/Settings/toggle_cloud_shadows/verb/toggle_cloud_shadows = "Cloud shadows||weather",
				/datum/verbs/menu/Settings/toggle_gun_cursor/verb/toggle_gun_cursor = "Gun cursor||aim crosshair",
				/client/verb/toggle_tips = "Names when hovering||examine tooltips",
				/client/verb/change_tip_delay = "Delay before those names||tooltip"),
			"SOUND+" = list(
				/datum/verbs/menu/Settings/Sound/verb/stop_client_sounds = "Stop what is playing||silence music sounds",
				/datum/verbs/menu/Settings/Sound/toggletitlemusic/verb/toggletitlemusic = "Lobby music||title",
				/datum/verbs/menu/Settings/Sound/togglemidis/verb/togglemidis = "Music from admins||midis",
				/datum/verbs/menu/Settings/Sound/toggleradiomusic/verb/toggleradiomusic = "Radio music",
				/datum/verbs/menu/Settings/Sound/toggle_instruments/verb/toggle_instruments = "Instruments||piano guitar",
				/datum/verbs/menu/Settings/Sound/Toggle_Soundscape/verb/Toggle_Soundscape = "Ambience",
				/datum/verbs/menu/Settings/Sound/toggle_ship_ambience/verb/toggle_ship_ambience = "Wasteland ambience||wind",
				/datum/verbs/menu/Settings/Sound/toggle_announcement_sound/verb/toggle_announcement_sound = "Announcements"),
			"CHAT+" = list(
				/datum/verbs/menu/Settings/listen_ooc/verb/listen_ooc = "Show OOC",
				/datum/verbs/menu/Settings/listen_bank_card/verb/listen_bank_card = "Income messages||bank pay",
				/client/verb/colorooc = "OOC color>Set||own",
				/client/verb/resetcolorooc = "OOC color>Reset||own"),
			"GAME" = list(
				/client/verb/toggle_intent_style = "Pick intents directly||selection style",
				/client/verb/togglerightclickstuff = "Right-click menu||context",
				/mob/living/carbon/human/verb/toggle_hotkey_verbs = "Hotkey buttons",
				/datum/verbs/menu/Settings/Ghost/togglemidroundantag/verb/togglemidroundantag = "Can become an antagonist mid-round"),
			"GHOST" = list(
				/client/verb/pick_ghost_customization = "How ghosts look||customization others own",
				/client/verb/toggle_ghost_hud_pref = "Ghost buttons on screen||hud",
				/client/verb/toggle_inquisition = "Examine by clicking||inquisitiveness",
				/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_ears/verb/toggle_ghost_ears = "Hear all speech||ghostears",
				/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_sight/verb/toggle_ghost_sight = "See all emotes||ghostsight",
				/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_whispers/verb/toggle_ghost_whispers = "Hear all whispers||ghostwhispers",
				/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_radio/verb/toggle_ghost_radio = "Hear all radio||ghostradio",
				/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_pda/verb/toggle_ghost_pda = "See all PDA messages||ghostpda",
				/datum/verbs/menu/Settings/Ghost/chatterbox/Events/toggle_deathrattle/verb/toggle_deathrattle = "Hear about deaths||deathrattle",
				/datum/verbs/menu/Settings/Ghost/chatterbox/Events/toggle_arrivalrattle/verb/toggle_arrivalrattle = "Hear about arrivals||arrivalrattle"),
			"STAFF" = list(
				/client/proc/toggleadminhelpsound = "Sound for adminhelps||ahelp",
				/datum/verbs/menu/Settings/Sound/toggleprayersounds/verb/toggleprayersounds = "Sound for prayers",
				/client/proc/toggleprayers = "Show prayers",
				/client/proc/deadchat = "Show deadchat",
				/client/proc/toggle_hear_radio = "Show radio chatter||hear",
				/client/proc/RemoteLOOC = "Show LOOC from anywhere||remote",
				/client/proc/toggleannouncelogin = "Announce your login"),
			"SYSTEM" = list(
				/client/verb/fit_viewport = "Fit the map to the window||viewport",
				/client/verb/fix_map_display = "Fix>Map||display black",
				/client/verb/fix_macros = "Fix>Keys||keybindings macros",
				/client/verb/fix_tgui_panel = "Fix>Chat||tgui",
				/client/verb/fix_statpanel = "Fix>Terminal||statpanel")),

		"ADMIN" = list(
			"YOU+" = list(
				/client/proc/admin_ghost = "Aghost|key:admin_ghost|admin ghost",
				/client/proc/invisimin = "Invisible|key:invisimin|invisimin",
				/client/proc/stealth = "Stealth mode|key:stealth_mode|fakekey",
				/client/proc/toggle_AI_interact = "Use machines like an AI||interact",
				/client/proc/toggle_combo_hud = "See antagonists||combo hud",
				/client/proc/togglebuildmodeself = "Build mode|key:toggle_buildmode_self",
				/proc/togglebuildmode = "Build mode for someone",
				/client/proc/toggle_view_range = "View range||zoom",
				/client/proc/deadmin = "Go off duty|key:deadmin|deadmin",
				/client/proc/readmin = "Go back on duty|key:readmin|readmin"),
			"PLAYERS+" = list(
				/datum/verbs/menu/Admin/verb/playerpanel = "All players|key:player_panel_new|player panel",
				/datum/admins/proc/show_player_panel = "One player||show player panel",
				/client/proc/cmd_admin_pm_panel = "Message a player||admin pm",
				/client/proc/check_antagonists = "Antagonists||check round status",
				/datum/admins/proc/show_traitor_panel = "Edit someone's antagonist role||traitor panel",
				/client/proc/cmd_admin_mod_antag_rep = "Antagonist reputation",
				/client/proc/cmd_admin_check_contents = "Check what someone carries||contents",
				/client/proc/cmd_admin_check_player_exp = "Playtime||hours exp",
				/client/proc/adminCheckMoney = "Player money>Check||metamoney",
				/client/proc/adminChangeMoney = "Player money>Change||add remove metamoney",
				/client/proc/DB_ban_panel = "Bans>Ban||banning panel",
				/client/proc/stickybanpanel = "Bans>Sticky||panel",
				/client/proc/unban_panel = "Bans>Unban||panel",
				/datum/admins/proc/unprison = "Release from prison||unprison",
				/client/proc/Getmob = "Bring>Mob||get teleport",
				/client/proc/Getkey = "Bring>Player||get key teleport",
				/client/proc/sendmob = "Send someone somewhere||teleport",
				/client/proc/respawn_character = "Respawn a character",
				/client/proc/cmd_admin_rejuvenate = "Heal completely||rejuvenate revive",
				/client/proc/cmd_admin_godmode = "God mode on someone||invincible",
				/client/proc/cmd_admin_dress = "Set an outfit||select equipment dress",
				/client/proc/manipulate_organs = "Organs||manipulate implants",
				/client/proc/give_spell = "Spell>Give",
				/client/proc/remove_spell = "Spell>Remove",
				/client/proc/give_disease = "Give a disease||virus",
				/client/proc/cmd_assume_direct_control = "Control>Take||assume direct possess",
				/client/proc/cmd_give_direct_control = "Control>Give||direct possess",
				/datum/admins/proc/open_borgopanel = "Robot panel||borg",
				/client/proc/cmd_admin_robotize = "Turn into>Robot||make transform",
				/client/proc/cmd_admin_animalize = "Turn into>Animal||make simple transform",
				/client/proc/cmd_admin_alienize = "Turn into>Alien||make transform",
				/client/proc/cmd_admin_slimeize = "Turn into>Slime||make transform",
				/client/proc/cmd_admin_blobize = "Turn into>Blob||make transform",
				/client/proc/makepAI = "Turn into>pAI||make",
				/client/proc/smite = "Smite||punish",
				/client/proc/cmd_admin_gib = "Gib>Someone||kill explode",
				/client/proc/cmd_admin_gib_self = "Gib>Yourself||gibself",
				/client/proc/cmd_admin_man_up = "Man up>Someone",
				/client/proc/cmd_admin_man_up_global = "Man up>!Everyone||global"),
			"GO TO+" = list(
				/client/proc/jumptoarea = "Jump to>Area||teleport",
				/client/proc/jumptomob = "Jump to>Mob||teleport",
				/client/proc/jumptokey = "Jump to>Player||key teleport",
				/client/proc/jumptocoord = "Jump to>Coordinates||teleport",
				/client/proc/jump_to_ruin = "Jump to>Ruin||teleport"),
			"ROUND" = list(
				/client/proc/game_panel = "Game panel||mode",
				/client/proc/secrets = "Secrets",
				/client/proc/cmd_admin_list_open_jobs = "Job slots||manage open",
				/client/proc/modify_goals = "Station goals||modify",
				/datum/admins/proc/toggle_faction_join = "Let people join a faction||toggle",
				/datum/admins/proc/toggle_sleep_area = "Put an area to sleep||toggle sleeping aoe",
				/datum/admins/proc/startnow = "Start the round now",
				/datum/admins/proc/delay = "Delay the start or end||pre-game",
				/datum/admins/proc/end_round = "!End the round"),
			"EVENTS" = list(
				/client/proc/open_event_panel = "Event coordinator||panel",
				/client/proc/forceEvent = "Start an event>Choose||trigger",
				/client/proc/pump_random_event = "Start an event>!Random||pump",
				/client/proc/one_click_antag = "Create an antagonist||one click",
				/client/proc/force_bounty_event = "Start a bounty event||force",
				/client/proc/run_weather = "Weather||run storm",
				/client/proc/set_daynight_phase = "Time of day>Set||night phase",
				/client/proc/resume_daynight_autocycle = "Time of day>Resume||night auto cycle",
				/client/proc/admin_away = "Load an away mission||virtual reality",
				/client/proc/centcom_podlauncher = "Supply pods||config launch supplypod",
				/client/proc/admin_call_shuttle = "Train>Call||shuttle",
				/client/proc/admin_cancel_shuttle = "Train>Cancel||shuttle recall",
				/datum/admins/proc/open_shuttlepanel = "Train>Manage||shuttle manipulator",
				/client/proc/admin_change_sec_level = "Security level||alert",
				/client/proc/toggle_nuke = "Nuclear bomb||nuke timer",
				/client/proc/check_ai_laws = "AI laws>Check",
				/client/proc/cmd_admin_add_freeform_ai_law = "AI laws>Add||custom",
				/client/proc/triple_ai = "!Three AIs||triumvirate"),
			"FUN" = list(
				/client/proc/play_sound = "Play a sound>To all||global midi music",
				/client/proc/play_local_sound = "Play a sound>Nearby||local",
				/client/proc/cinematic = "Cinematic||nuke explosion cutscene",
				/client/proc/play_web_sound = "Play a sound>From a link||internet youtube",
				/client/proc/manual_play_web_sound = "Play a sound>Direct link||manual internet",
				/client/proc/set_round_end_sound = "Sound at the end of the round",
				/client/proc/stop_sounds = "!Stop sounds for everyone||all playing",
				/client/proc/drop_bomb = "Explode>Bomb||drop",
				/client/proc/drop_dynex_bomb = "Explode>By power||dynex bomb",
				/client/proc/cmd_admin_explosion = "Explode>By range||explosion",
				/client/proc/cmd_admin_emp = "Explode>EMP||pulse",
				/client/proc/mass_zombie_infection = "Zombies>Infect all||mass infection",
				/client/proc/mass_zombie_cure = "Zombies>Cure all||mass",
				/client/proc/everyone_random = "!Randomize everyone||appearance",
				/client/proc/polymorph_all = "Polymorph everyone||wabbajack",
				/client/proc/startSinglo = "Start the singularity||engine",
				/client/proc/roll_dices = "Roll dice"),
			"MESSAGES" = list(
				/datum/admins/proc/announce = "Announce to everyone",
				/client/proc/cmd_admin_make_priority_announcement = "Priority announcement||command",
				/client/proc/cmd_admin_create_centcom_report = "Command report||centcom",
				/client/proc/cmd_change_command_name = "Name of command||centcom change",
				/client/proc/cmd_admin_world_narrate = "Narrate>To all||global",
				/client/proc/cmd_admin_local_narrate = "Narrate>Nearby||local",
				/client/proc/cmd_admin_direct_narrate = "Narrate>To one||direct",
				/client/proc/cmd_admin_subtle_message = "Voice in someone's head||subtle message",
				/client/proc/cmd_admin_headset_message = "Message on someone's headset",
				/client/proc/object_say = "Speak as an object||osay",
				/datum/admins/proc/access_news_network = "News network||newscaster",
				/datum/admins/proc/set_admin_notice = "Notice in the lobby||admin set",
				/client/proc/create_poll = "Create a poll",
				/client/proc/show_tip = "Send a tip",
				/client/proc/mentor_memo = "Mentor memos",
				/client/proc/set_ooc = "OOC color>Set||player",
				/client/proc/reset_ooc = "OOC color>Reset||player",
				/client/proc/set_aooc = "Antagonist OOC color>Set",
				/client/proc/reset_aooc = "Antagonist OOC color>Reset"),
			"SWITCHES" = list(
				/datum/admins/proc/toggleooc = "OOC>Global||toggle",
				/datum/admins/proc/toggleooclocal = "OOC>Local||toggle looc",
				/datum/admins/proc/toggleoocdead = "OOC>Dead||toggle",
				/datum/admins/proc/toggleaooc = "OOC>Antagonists||toggle aooc",
				/datum/admins/proc/toggleenter = "Joining||entering toggle",
				/datum/admins/proc/toggleaban = "Respawning||toggle abandon",
				/datum/admins/proc/toggleguests = "Guests||toggle",
				/client/proc/panicbunker = "Panic bunker||toggle new players",
				/client/proc/toggle_interviews = "Interviews in the bunker||toggle pb",
				/datum/admins/proc/toggledynamicvote = "Dynamic vote||toggle",
				/client/proc/toggle_random_events = "Random events||toggle",
				/datum/admins/proc/toggleAI = "AI job||toggle",
				/datum/admins/proc/toggleMulticam = "AI multicam||toggle",
				/client/proc/cmd_admin_toggle_fov = "Field of vision||enable disable",
				/client/proc/toggle_hub = "Listed on the hub||toggle visibility",
				/client/proc/toggle_medal_disable = "Medals||toggle achievements",
				/client/proc/BCCM_toggle = "VPN check||bccm toggle",
				/datum/admins/proc/toggletintedweldhelmets = "Tinted welding helmets||toggle",
				/client/proc/toggle_experimental_clickdrag_thing = "New click-drag||toggle changes",
				/client/proc/disable_communication = "!All talking off||disable communication verbs say"),
			"SERVER" = list(
				/client/proc/edit_admin_permissions = "Permissions||panel ranks",
				/client/proc/cmd_admin_grantfullaccess = "Give someone full access||id",
				/client/proc/getserverlogs = "Logs>Server||get",
				/client/proc/getcurrentlogs = "Logs>This round||get current",
				/client/proc/investigate_show = "Logs>Investigate",
				/client/proc/getvpt = "Check clients||byond version",
				/client/proc/reload_admins = "Reload>Admins",
				/client/proc/reload_mentors = "Reload>Mentors",
				/client/proc/reload_configuration = "Reload>Config||configuration",
				/client/proc/adminchangemap = "Map>Change||next",
				/client/proc/forcerandomrotate = "Map>Random||trigger rotation",
				/client/proc/reestablish_db_connection = "Reconnect the database||reestablish db",
				/client/proc/set_server_fps = "Server FPS||tick rate",
				/client/proc/BCCM_ASNPanel = "VPN check lists>Blocked||bccm asn",
				/client/proc/BCCM_WhitelistPanel = "VPN check lists>Allowed||bccm wl whitelist",
				/datum/admins/proc/restart = "Reboot the server||world restart"),
			"BORDER CONTROL" = list(
				/datum/admins/proc/BC_ToggleState = "Mode||toggle",
				/datum/admins/proc/BC_WhitelistKeyVerb = "Keys>Allow||whitelist",
				/datum/admins/proc/BC_RemoveKeyVerb = "Keys>Remove"),
			"SPAWN" = list(
				/datum/admins/proc/spawn_atom = "Anything||spawn atom item object",
				/datum/admins/proc/podspawn_atom = "By supply pod||podspawn",
				/datum/admins/proc/spawn_cargo = "Cargo crate||spawn",
				/datum/admins/proc/spawn_objasmob = "Object as a creature||spawn mob",
				/client/proc/outfit_manager = "Outfit manager",
				/client/proc/place_ruin = "Ruin||spawn",
				/client/proc/map_template_load = "Map template>Place||load",
				/client/proc/map_template_upload = "Map template>Upload",
				/client/proc/map_template_loadtest = "Map template>Test||thing",
				/datum/admins/proc/create_or_modify_area = "Create or change an area||modify",
				/client/proc/cmd_admin_delete = "Delete something||remove",
				/client/proc/cmd_debug_del_all = "Delete all of a type||del-all remove",
				/client/proc/populate_world = "!Fill the world with people||populate"),
			"DEBUG" = list(
				/client/proc/debug_variables = "View variables||vv",
				/client/proc/cmd_mass_modify_object_variables = "Mass edit variables||vv",
				/client/proc/mark_datum_mapview = "Mark an object||datum",
				/client/proc/SDQL2_query = "SDQL2 query||sql",
				/client/proc/callproc = "Call a proc>Any||advanced proccall",
				/client/proc/callproc_datum = "Call a proc>On an object||atom proccall",
				/client/proc/view_runtimes = "Runtimes||errors view",
				/client/proc/Debug2 = "Debug messages||debug-game",
				/client/proc/debug_controller = "Controllers>Look at||debug subsystem",
				/client/proc/restart_controller = "Controllers>!Restart||subsystem master failsafe",
				/client/proc/cmd_display_del_log = "Lists>Deleted||display del log",
				/client/proc/cmd_display_init_log = "Lists>Startup||display initialize log",
				/client/proc/cmd_display_overlay_log = "Lists>Overlays||display log",
				/client/proc/cmd_debug_mob_lists = "Lists>Mobs||debug",
				/client/proc/debug_huds = "HUDs||debug",
				/client/proc/Cell = "Air>Here||status location gas",
				/client/proc/air_status = "Air>Everywhere||display status gas",
				/datum/admins/proc/fixcorruption = "Air>Fix||infinite nan",
				/client/proc/check_bomb_impacts = "Bomb maths>Impact||check",
				/client/proc/get_dynex_range = "Bomb maths>Range||dynex",
				/client/proc/get_dynex_power = "Bomb maths>Power||dynex",
				/client/proc/set_dynex_scale = "Bomb maths>Scale||dynex",
				/client/proc/f13_toggle_magic_power = "Power everywhere for free||f13 magic toggle",
				/client/proc/f13_area_power_panel = "Power by area||f13 panel",
				/client/proc/f13_trace_dump = "Power trace||f13 dump",
				/client/proc/cmd_debug_make_powernets = "Rebuild powernets||make",
				/client/proc/ai_doctrine_panel = "Creature tactics||ai doctrine",
				/client/proc/toggle_radpuddle_disco_vomit_nightmare = "Radiation numbers>Live||radturf screaming toggle",
				/client/proc/show_radpuddle_scores = "Radiation numbers>Once||radpuddle show",
				/client/proc/radio_report = "Radio report",
				/proc/machine_upgrade = "Machine part ratings||tweak component",
				/proc/givetestverbs = "Give possessing verbs||test",
				/proc/possess = "Possess an object>Start||obj",
				/proc/release = "Possess an object>Stop||release obj",
				/client/proc/clear_dynamic_transit = "!Clear reserved turfs||dynamic reservations",
				/client/proc/debugNatureMapGenerator = "Test the nature generator||map",
				/client/proc/generate_wikichem_list = "Chemicals for the wiki||generate",
				/client/proc/debugstatpanel = "Stat panel||debug"),
			"MAPPING" = list(
				/client/proc/count_objects_on_z_level = "Count objects>Level||z",
				/client/proc/count_objects_all = "Count objects>All",
				/client/proc/cmd_admin_areatest = "Test areas>Map",
				/client/proc/cmd_admin_areatest_station = "Test areas>Station||z",
				/client/proc/cmd_admin_areatest_all = "Test areas>All",
				/client/proc/camera_view = "Show range>Cameras||display",
				/client/proc/intercom_view = "Show range>Intercoms||display",
				/client/proc/sec_camera_report = "Camera report",
				/client/proc/cmd_show_at_list = "Active turfs>List||roundstart at",
				/client/proc/cmd_show_at_markers = "Active turfs>Mark||roundstart at",
				/client/proc/atmosscan = "Check>Plumbing||pipes atmos",
				/client/proc/powerdebug = "Check>Power||cables",
				/client/proc/cmd_admin_test_atmos_controllers = "Check>Air monitors||atmos consoles",
				/client/proc/debug_z_levels = "Z-levels||debug",
				/client/proc/create_mapping_job_icons = "Job landmark icons||generate"),
			"PROFILING" = list(
				/client/proc/start_line_profiling = "Lines>Start||profiling",
				/client/proc/stop_line_profiling = "Lines>Stop||profiling",
				/client/proc/show_line_profiling = "Lines>Show||profiling"))
	)

/// Verbs the terminal leaves out, as it does what they did or has no use for them. They can still be typed as commands.
/proc/f13_dropped_actions()
	return list(
		/mob/living/proc/open_party_menu, // the PARTY tab
		// the map does these, or the chat bar
		/mob/verb/examinate,
		/mob/living/verb/pulled,
		/mob/verb/say_verb,
		/mob/verb/whisper_verb,
		/mob/verb/me_verb,
		/mob/verb/say_typing_indicator,
		/mob/verb/me_typing_indicator,
		/client/verb/looc,
		/client/verb/ooc,
		/client/proc/cmd_admin_say,
		/client/proc/cmd_mentor_say,
		/client/proc/cmd_staff_say,
		/client/proc/dsay,
		// on the tabs themselves
		/mob/verb/memory,
		/mob/verb/add_memory,
		/mob/verb/check_skills,
		/mob/verb/SetStatusMsg,
		/mob/living/verb/stop_looking, // looking again stops it
		// does the same as another
		/mob/proc/Cell,
		// in the same window as another
		/client/verb/adminwho,
		/client/verb/mentorwho,
		/client/verb/pick_ghost_others,
		/mob/dead/observer/proc/dead_tele,
		/mob/dead/observer/verb/jumptomob,
		/mob/dead/observer/verb/observe,
		/mob/proc/convert_to_status,
		/mob/living/proc/invitegang,
		/mob/living/proc/removemember,
		/mob/living/proc/assumeleader,
		/mob/living/proc/transferleader,
		/mob/living/proc/setwelcome,
		/mob/living/proc/setcolor,
		/mob/living/proc/invite_tribe,
		/mob/living/proc/remove_tribe,
		/mob/living/proc/assume_tribe_leader,
		/mob/living/proc/transfer_tribe_leader,
		/mob/living/proc/set_tribe_welcome,
		/mob/living/proc/set_tribe_color,
		/client/proc/jumptoturf, // going to coordinates does the same
		/client/proc/hide_most_verbs,
		/client/proc/hide_verbs,
		/client/proc/show_verbs,
		/client/proc/enable_debug_verbs,
		/client/proc/disable_debug_verbs,
		/client/proc/toggle_split_admin_tabs,
		/client/proc/test_movable_UI,
		/client/proc/test_snap_UI,
		/client/verb/ping, // the terminal shows it
		/datum/verbs/menu/Settings/listen_looc/verb/listen_looc) // doesn't let it be turned off

/datum/f13_action
	/// The verb, or the one it is a version of
	var/path
	/// The verb's own name, which is what runs it and what older players search for
	var/name
	var/desc
	var/page
	var/section
	/// Actions with the same one share a line
	var/group
	var/label
	var/hint
	/// Everything it can be found by, in lower case
	var/words
	/// The question to ask first, if any
	var/ask
	/// Where it comes in its section
	var/order = 0

/datum/f13_action/New(procpath/P, page, section, entry, order)
	path = P
	name = P.name
	desc = P.desc
	src.page = page
	src.section = section
	src.order = order
	var/list/parts = splittext(entry, "|")
	label = parts[1]
	hint = (length(parts) > 1 && length(parts[2])) ? parts[2] : null
	var/split = findtext(label, ">")
	if(split)
		group = copytext(label, 1, split)
		label = copytext(label, split + 1)
	if(label[1] == "!")
		label = copytext(label, 2)
		ask = "[(page == "ACTIONS") ? label : full_name()]?"
	words = lowertext("[full_name()] [name] [length(parts) > 2 ? parts[3] : ""]")

/// What it is called where its group can't be seen
/datum/f13_action/proc/full_name()
	return group ? "[group]: [label]" : label

/// Sections by page in the order they are shown, as the title and whether it starts out open
/proc/f13_action_sections(page)
	var/static/list/by_page
	if(!by_page)
		by_page = list()
		var/list/all = f13_action_list()
		for(var/name in all)
			var/list/sections = list()
			for(var/section in all[name])
				var/open = section[length(section)] == "+"
				sections[open ? copytext(section, 1, length(section)) : section] = open
			by_page[name] = sections
	return by_page[page] || list()

/// Every verb the list above places
/proc/f13_registered_actions()
	var/static/list/registered
	if(!registered)
		registered = list()
		var/list/all = f13_action_list()
		var/order = 0
		for(var/page in all)
			for(var/section in all[page])
				var/list/entries = all[page][section]
				var/title = (section[length(section)] == "+") ? copytext(section, 1, length(section)) : section
				for(var/path in entries)
					registered[path] = new /datum/f13_action(path, page, title, entries[path], ++order)
	return registered

/// The action for a verb, or null for one that isn't shown
/proc/f13_action_for(procpath/P)
	var/static/list/found = list() // path -> action, or FALSE
	if(!P)
		return
	var/known = found[P]
	if(!isnull(known))
		return known || null
	var/list/registered = f13_registered_actions()
	var/datum/f13_action/action = registered[P]
	if(!action)
		if(P in f13_dropped_actions())
			action = FALSE
		else if(P.hidden || !istext(P.category) || !length(P.name))
			action = FALSE
		else
			for(var/path in registered) // a type's own version of one that is there
				var/procpath/other = path
				if(other.name == P.name && (other.category == P.category || copytext("[path]", findlasttext("[path]", "/")) == copytext("[P]", findlasttext("[P]", "/"))))
					action = registered[path]
					break
	if(isnull(action))
		var/static/list/places = list(
			"IC" = list("ACTIONS", "BODY"), "Object" = list("ACTIONS", "BODY"), "OOC" = list("ACTIONS", "HELP AND PLAYERS"),
			"Faction" = list("CHAR", "GROUPS"), "Gang" = list("CHAR", "GROUPS"), "Tribe" = list("CHAR", "GROUPS"),
			"Party" = list("PARTY", "ACTIONS"), "Ghost" = list("ACTIONS", "GHOST"), "Mentor" = list("ACTIONS", "MENTOR"),
			"Preferences" = list("SET", "GAME"), "Preferences.Admin" = list("SET", "STAFF"),
			"Admin" = list("ADMIN", "PLAYERS"), "Admin.Game" = list("ADMIN", "ROUND"), "Admin.Events" = list("ADMIN", "EVENTS"),
			"Admin.Fun" = list("ADMIN", "FUN"), "Fun" = list("ADMIN", "FUN"), "Event" = list("ADMIN", "EVENTS"), "Special Verbs" = list("ADMIN", "MESSAGES"),
			"Server" = list("ADMIN", "SERVER"), "Debug" = list("ADMIN", "DEBUG"), "Mapping" = list("ADMIN", "MAPPING"), "Profile" = list("ADMIN", "PROFILING"))
		var/list/place = places[P.category]
		if(!place)
			place = list((findtext(P.category, "Admin") == 1) ? "ADMIN" : "ACTIONS", uppertext(P.category))
		action = new /datum/f13_action(P, place[1], place[2], replacetext(replacetext(P.name, "|", "/"), ">", "-"), INFINITY)
	found[P] = action
	return action || null

// ---------------------------------------------------------------- switches

/// Switches kept in the player's preferences: verb -> the variable, its bit (or null if it isn't a bitfield), and whether the bit means off
/proc/f13_preference_switches()
	var/static/list/switches = list(
		/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_ears/verb/toggle_ghost_ears = list("chat_toggles", CHAT_GHOSTEARS),
		/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_sight/verb/toggle_ghost_sight = list("chat_toggles", CHAT_GHOSTSIGHT),
		/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_whispers/verb/toggle_ghost_whispers = list("chat_toggles", CHAT_GHOSTWHISPER),
		/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_radio/verb/toggle_ghost_radio = list("chat_toggles", CHAT_GHOSTRADIO),
		/datum/verbs/menu/Settings/Ghost/chatterbox/toggle_ghost_pda/verb/toggle_ghost_pda = list("chat_toggles", CHAT_GHOSTPDA),
		/datum/verbs/menu/Settings/Ghost/chatterbox/Events/toggle_deathrattle/verb/toggle_deathrattle = list("toggles", DISABLE_DEATHRATTLE, TRUE),
		/datum/verbs/menu/Settings/Ghost/chatterbox/Events/toggle_arrivalrattle/verb/toggle_arrivalrattle = list("toggles", DISABLE_ARRIVALRATTLE, TRUE),
		/datum/verbs/menu/Settings/Ghost/togglemidroundantag/verb/togglemidroundantag = list("toggles", MIDROUND_ANTAG),
		/datum/verbs/menu/Settings/Sound/toggletitlemusic/verb/toggletitlemusic = list("toggles", SOUND_LOBBY),
		/datum/verbs/menu/Settings/Sound/togglemidis/verb/togglemidis = list("toggles", SOUND_MIDI),
		/datum/verbs/menu/Settings/Sound/toggle_instruments/verb/toggle_instruments = list("toggles", SOUND_INSTRUMENTS),
		/datum/verbs/menu/Settings/Sound/Toggle_Soundscape/verb/Toggle_Soundscape = list("toggles", SOUND_AMBIENCE),
		/datum/verbs/menu/Settings/Sound/toggle_ship_ambience/verb/toggle_ship_ambience = list("toggles", SOUND_SHIP_AMBIENCE),
		/datum/verbs/menu/Settings/Sound/toggle_announcement_sound/verb/toggle_announcement_sound = list("toggles", SOUND_ANNOUNCEMENTS),
		/datum/verbs/menu/Settings/Sound/toggleprayersounds/verb/toggleprayersounds = list("toggles", SOUND_PRAYERS),
		/datum/verbs/menu/Settings/Sound/toggleradiomusic/verb/toggleradiomusic = list("toggles", MUSIC_RADIO),
		/datum/verbs/menu/Settings/toggle_cloud_shadows/verb/toggle_cloud_shadows = list("toggles", DISABLE_CLOUD_SHADOWS, TRUE),
		/datum/verbs/menu/Settings/listen_ooc/verb/listen_ooc = list("chat_toggles", CHAT_OOC),
		/datum/verbs/menu/Settings/listen_bank_card/verb/listen_bank_card = list("chat_toggles", CHAT_BANKCARD),
		/datum/verbs/menu/Settings/toggle_gun_cursor/verb/toggle_gun_cursor = list("cb_toggles", AIM_CURSOR_ON),
		/client/verb/toggle_intent_style = list("toggles", INTENT_STYLE),
		/client/verb/toggle_ghost_hud_pref = list("ghost_hud", null),
		/client/verb/toggle_inquisition = list("inquisitive_ghost", null),
		/client/verb/toggle_tips = list("enable_tips", null),
		/client/proc/toggleadminhelpsound = list("toggles", SOUND_ADMINHELP),
		/client/proc/toggleannouncelogin = list("toggles", ANNOUNCE_LOGIN),
		/client/proc/toggle_hear_radio = list("chat_toggles", CHAT_RADIO),
		/client/proc/deadchat = list("chat_toggles", CHAT_DEAD),
		/client/proc/toggleprayers = list("chat_toggles", CHAT_PRAYER),
		/client/proc/RemoteLOOC = list("chat_toggles", CHAT_REMOTE_LOOC, TRUE))
	return switches

/// Whether a preference switch is on, in these preferences or in untouched ones
/proc/f13_preference_state(datum/preferences/prefs, list/entry, untouched = FALSE)
	var/value = untouched ? initial(prefs.vars[entry[1]]) : prefs.vars[entry[1]]
	if(entry[2])
		value &= entry[2]
	return (length(entry) > 2 && entry[3]) ? !value : !!value

/// Sets a preference switch without running its verb, which would announce every one of them
/proc/f13_set_preference(datum/preferences/prefs, list/entry, on)
	var/name = entry[1]
	if(!entry[2])
		prefs.vars[name] = on
		return
	if(length(entry) > 2 && entry[3])
		on = !on
	if(on)
		prefs.vars[name] |= entry[2]
	else
		prefs.vars[name] &= ~entry[2]

/// Whether the thing a verb switches is on. Null if it isn't a switch.
/proc/f13_switch_state(path, client/C)
	var/list/preference = f13_preference_switches()[path]
	if(preference)
		return C.prefs ? f13_preference_state(C.prefs, preference) : null
	var/mob/dead/observer/ghost = C.mob
	switch(path)
		if(/mob/living/proc/lay_down)
			var/mob/living/L = C.mob
			return istype(L) ? !!L.resting : null
		if(/mob/living/carbon/human/verb/toggle_sneak_mode)
			var/mob/living/carbon/human/H = C.mob
			return istype(H) ? !!H.sneaking : null
		if(/client/verb/toggle_fullscreenwindow)
			return !!C.is_fullscreen
		if(/client/verb/togglerightclickstuff)
			return !!C.show_popup_menus
		if(/mob/dead/observer/verb/toggle_ghostsee)
			return istype(ghost) ? !!ghost.ghostvision : null
		if(/mob/dead/observer/verb/toggle_data_huds)
			return istype(ghost) ? !!ghost.data_huds_on : null
		if(/mob/dead/observer/verb/toggle_health_scan)
			return istype(ghost) ? !!ghost.health_scan : null
	if(!C.holder)
		return null
	switch(path)
		if(/client/proc/stealth)
			return !!C.holder.fakekey
		if(/client/proc/invisimin)
			return C.mob?.invisibility == INVISIBILITY_OBSERVER
		if(/client/proc/toggle_AI_interact)
			return !!C.AI_Interact
		if(/client/proc/toggle_combo_hud)
			return !!C.has_antag_hud()
		if(/datum/admins/proc/toggleooc)
			return !!GLOB.ooc_allowed
		if(/datum/admins/proc/toggleooclocal)
			return !!GLOB.looc_allowed
		if(/datum/admins/proc/toggleoocdead)
			return !!GLOB.dooc_allowed
		if(/datum/admins/proc/toggleaooc)
			return !!GLOB.aooc_allowed
		if(/datum/admins/proc/toggleenter)
			return !!GLOB.enter_allowed
		if(/datum/admins/proc/toggleaban)
			return !CONFIG_GET(flag/norespawn)
		if(/datum/admins/proc/toggleguests)
			return !CONFIG_GET(flag/guest_ban)
		if(/client/proc/panicbunker)
			return !!CONFIG_GET(flag/panic_bunker)
		if(/client/proc/toggle_interviews)
			return !!CONFIG_GET(flag/panic_bunker_interview)
		if(/datum/admins/proc/toggledynamicvote)
			return !!CONFIG_GET(flag/dynamic_voting)
		if(/client/proc/toggle_random_events)
			return !!CONFIG_GET(flag/allow_random_events)
		if(/datum/admins/proc/toggleAI)
			return !!CONFIG_GET(flag/allow_ai)
		if(/datum/admins/proc/toggleMulticam)
			return !!CONFIG_GET(flag/allow_ai_multicam)
		if(/client/proc/cmd_admin_toggle_fov)
			return !!CONFIG_GET(flag/use_field_of_vision)
		if(/client/proc/toggle_hub)
			return !!GLOB.hub_visibility
		if(/client/proc/toggle_medal_disable)
			return !!SSmedals.hub_enabled
		if(/client/proc/BCCM_toggle)
			return !!SSbccm.is_active
		if(/datum/admins/proc/toggletintedweldhelmets)
			return !!GLOB.tinted_weldhelh
		if(/client/proc/toggle_experimental_clickdrag_thing)
			return !!GLOB.use_experimental_clickdrag_thing
		if(/client/proc/toggle_radpuddle_disco_vomit_nightmare)
			return !!GLOB.rad_puddle_debug
		if(/client/proc/disable_communication)
			return !!GLOB.say_disabled
		if(/client/proc/Debug2)
			return !!GLOB.Debug2
		if(/client/proc/f13_toggle_magic_power)
			return !!GLOB.f13_magic_power
	return null

/// Whether a button that is one of several ways to be is the way they are now
/proc/f13_picked_state(path, client/C)
	var/mob/living/M = C.mob
	if(!istype(M))
		return FALSE
	var/turf/seen = C.eye
	var/shift = round(M.layer - (M.lying ? LYING_MOB_LAYER : initial(M.layer)), 0.005)
	switch(path)
		if(/mob/living/verb/lookup)
			return isturf(seen) && seen.z > M.z
		if(/mob/living/verb/lookdown)
			return isturf(seen) && seen.z < M.z
		if(/mob/living/verb/layershift_up)
			return shift > 0
		if(/mob/living/verb/layershift_reset)
			return !shift
		if(/mob/living/verb/layershift_down)
			return shift < 0
	return FALSE

// ---------------------------------------------------------------- what matters right now

/// Verbs that only do something some of the time. They are shown at the top then, and only found by searching otherwise.
/// Returns null for the ones that always make sense.
/proc/f13_action_useful(path, client/C)
	var/mob/M = C.mob
	switch(path)
		if(/mob/living/verb/stop_pulling1)
			return !!M.pulling
		if(/mob/verb/mode, /mob/living/verb/give)
			return !!M.get_active_held_item()
		if(/mob/verb/cancel_camera)
			return C.eye && C.eye != M && C.eye != M.loc && !isturf(C.eye)
		if(/mob/living/verb/succumb)
			var/mob/living/L = M
			return istype(L) && L.InCritical()
		if(/mob/verb/abandon_mob)
			return M.stat == DEAD
		if(/mob/verb/vote)
			return !!SSvote.mode
		if(/mob/dead/observer/verb/reenter_corpse)
			return !!M.mind?.current
		if(/client/proc/deadmin, /client/proc/readmin)
			return FALSE // the switch at the top of the ADMIN tab
		if(/mob/proc/select_loadout, /mob/dead/new_player/proc/open_interview, /client/proc/eord_respawn, /client/proc/ClearCredits, /mob/living/carbon/proc/immortality)
			return TRUE // they are only given while they work
	if(f13_on_player_page()[path] && (/datum/admins/proc/show_player_panel in C.verbs))
		return FALSE
	return null

/// The key a player has for a keybinding, as text
/proc/f13_key_for(client/C, binding)
	for(var/key in C?.prefs?.key_bindings)
		if(key != "Unbound" && (binding in C.prefs.key_bindings[key]))
			var/static/list/modifiers = list("Alt", "Ctrl", "Shift")
			. = ""
			for(var/modifier in modifiers)
				if(findtext(key, modifier) == 1 && length(key) > length(modifier))
					. += "[lowertext(modifier)] + "
					key = copytext(key, length(modifier) + 1)
			return "[.][key]"
	return null

// ---------------------------------------------------------------- saved

/// Takes what the player starred and folded as json, and keeps only what makes sense
/proc/f13_clean_terminal_settings(json)
	if(!istext(json) || length(json) > 3000 || copytext(json, 1, 2) != "{")
		return null
	var/list/given = safe_json_decode(json)
	if(!islist(given))
		return null
	var/list/stars = list()
	var/list/registered = f13_registered_actions()
	if(islist(given["stars"]))
		for(var/entry in given["stars"])
			if(length(stars) < F13_MAX_STARS && istext(entry) && registered[text2path(entry)])
				stars |= entry
	var/list/folds = list()
	if(islist(given["folds"]))
		for(var/id in given["folds"])
			if(length(folds) < 60 && istext(id) && length(id) <= 40)
				folds[id] = !!given["folds"][id]
	return json_encode(list("stars" = stars, "folds" = folds))

/datum/preferences/proc/set_f13_terminal_settings(json)
	f13_terminal_settings = f13_clean_terminal_settings(json)
	addtimer(CALLBACK(src, PROC_REF(save_preferences)), 10 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

#endif
