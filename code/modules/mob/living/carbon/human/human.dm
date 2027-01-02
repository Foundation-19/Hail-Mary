GLOBAL_VAR_INIT(crotch_call_cooldown, 0)
#define CROTCH_COOLDOWN 2 SECONDS

/mob/living/carbon/human
	name = "Unknown"
	real_name = "Unknown"
	icon = 'icons/mob/human.dmi'
	icon_state = "caucasian_m"
	appearance_flags = KEEP_TOGETHER|TILE_BOUND|PIXEL_SCALE|LONG_GLIDE
	maxHealth = 150 // was the generic /mob/living default of 100 - too fragile against the RPM ranges guns now use, see special_e for the Endurance swing on top of this baseline
	var/saved_underwear = "" //saves their underwear so it can be toggled later
	var/saved_undershirt = ""
	var/saved_socks = ""
	var/hidden_underwear = FALSE
	var/hidden_undershirt = FALSE
	var/hidden_socks = FALSE
	var/movement_fatigue = 0
	var/last_armor_warning_time = 0
	COOLDOWN_DECLARE(movement_fatigue_recovery)
	
	// Sneaking mode system
	var/sneaking = FALSE // Is the player in sneak mode?
	var/mutable_appearance/sneak_indicator = null // Ninja icon overlay above head
	var/list/visible_vision_cones = list() // List of vision cone overlays we're showing
	var/vision_cone_timer = null // Timer for periodic cone updates
	var/previous_move_intent = null // Saves movement speed before sneak mode

/mob/living/carbon/human/Initialize()
	add_verb(src, /mob/living/proc/mob_sleep)
	add_verb(src, /mob/living/proc/lay_down)
	//initialize limbs first
	create_bodyparts()

	//initialize dna. for spawned humans; overwritten by other code
	create_dna(src)
	randomize_human(src)
	dna.initialize_dna()

	if(dna.species)
		set_species(dna.species.type)

	//initialise organs
	create_internal_organs() //most of it is done in set_species now, this is only for parent call
	physiology = new()

	AddComponent(/datum/component/personal_crafting)
	AddComponent(/datum/component/footstep, FOOTSTEP_MOB_HUMAN, 0.3, 5)
	
	// Initialize sprint stats BEFORE calling parent
	// This gets overridden by initialize_special_agility() when SPECIAL stats are set
	initialize_sprint_stats()
	
	. = ..()

	if(CONFIG_GET(flag/disable_stambuffer))
		enable_intentional_sprint_mode()

	RegisterSignal(src, COMSIG_COMPONENT_CLEAN_ACT, TYPE_PROC_REF(/atom,clean_blood))
	GLOB.human_list += src

	update_body(TRUE)

/mob/living/carbon/human/ComponentInitialize()
	. = ..()
	if(!CONFIG_GET(flag/disable_human_mood))
		AddComponent(/datum/component/mood)
	AddComponent(/datum/component/combat_mode)
	AddComponent(/datum/component/unarmed_power_attack)
	AddElement(/datum/element/flavor_text/carbon, _name = "Flavor Text", _save_key = "flavor_text")
	AddElement(/datum/element/flavor_text, "", "Set Pose/Leave OOC Message", "This should be used only for things pertaining to the current round!")

/mob/living/carbon/human/Destroy()
	GLOB.human_list -= src

	for(var/atom/movable/A in contents)
		qdel(A)

	wear_suit = null
	w_uniform = null
	belt = null
	wear_id = null
	r_store = null
	l_store = null
	s_store = null
	back = null
	head = null
	wear_mask = null
	wear_neck = null
	glasses = null
	ears = null
	gloves = null
	shoes = null

	QDEL_NULL(physiology)

	return ..()


/mob/living/carbon/human/prepare_data_huds()
	//Update med hud images...
	..()
	//...sec hud images...
	sec_hud_set_ID()
	sec_hud_set_implants()
	sec_hud_set_security_status()
	//...and display them.
	add_to_all_human_data_huds()

/mob/living/carbon/human/get_status_tab_items()
	. = ..()
	. += "Intent: [a_intent]"
	. += "Move Mode: [m_intent]"
	var/obj/item/held_item = get_active_held_item()
	if(held_item && LAZYLEN(held_item.power_attacks) && (held_item.item_flags & ITEM_CAN_POWER_ATTACK))
		var/datum/power_attack/active = held_item.get_active_power_attack()
		if(active)
			. += "Power Attack: [active.name] (Alt-click to change)"
	if(internal)
		if(!internal.air_contents)
			qdel(internal)
		else
			. += ""
			. += "Internal Atmosphere Info: [internal.name]"
			. += "Tank Pressure: [internal.air_contents.return_pressure()]"
			. += "Distribution Pressure: [internal.distribute_pressure]"
	if(mind)
		var/datum/antagonist/changeling/changeling = mind.has_antag_datum(/datum/antagonist/changeling)
		if(changeling)
			. += ""
			. += "Chemical Storage: [changeling.chem_charges]/[changeling.chem_storage]"
			. += "Absorbed DNA: [changeling.absorbedcount]"
	//NINJACODE
	if(istype(wear_suit, /obj/item/clothing/suit/space/space_ninja)) //Only display if actually a ninja.
		var/obj/item/clothing/suit/space/space_ninja/SN = wear_suit
		. += "SpiderOS Status: [SN.s_initialized ? "Initialized" : "Disabled"]"
		. += "Current Time: [STATION_TIME_TIMESTAMP("hh:mm:ss", world.time)]"
		if(SN.s_initialized)
			//Suit gear
			. += "Energy Charge: [round(SN.cell.charge/100)]%"
			. += "Smoke Bombs: \Roman [SN.s_bombs]"
			//Ninja status
			. += "Fingerprints: [md5(dna.uni_identity)]"
			. += "Unique Identity: [dna.unique_enzymes]"
			. += "Overall Status: [stat > 1 ? "dead" : "[health]% healthy"]"
			. += "Nutrition Status: [nutrition]"
			. += "Oxygen Loss: [getOxyLoss()]"
			. += "Toxin Levels: [getToxLoss()]"
			. += "Burn Severity: [getFireLoss()]"
			. += "Brute Trauma: [getBruteLoss()]"
			. += "Radiation Levels: [radiation] rad"
			. += "Body Temperature: [bodytemperature-T0C] degrees C ([bodytemperature*1.8-459.67] degrees F)"

			//Diseases
			if(length(diseases))
				. += "Viruses:"
				for(var/thing in diseases)
					var/datum/disease/D = thing
					. += "* [D.name], Type: [D.spread_text], Stage: [D.stage]/[D.max_stages], Possible Cure: [D.cure_text]"


/mob/living/carbon/human/show_inv(mob/user)
	user.set_machine(src)
	var/has_breathable_mask = istype(wear_mask, /obj/item/clothing/mask)
	var/list/obscured = check_obscured_slots()
	var/list/dat = list()

	dat += "<table>"
	for(var/i in 1 to held_items.len)
		var/obj/item/I = get_item_for_held_index(i)
		dat += "<tr><td><B>[get_held_index_name(i)]:</B></td><td><A href='?src=[REF(src)];item=[SLOT_HANDS];hand_index=[i]'>[(I && !(I.item_flags & ABSTRACT)) ? I : "<font color=grey>Empty</font>"]</a></td></tr>"
	dat += "<tr><td>&nbsp;</td></tr>"

	dat += "<tr><td><B>Back:</B></td><td><A href='?src=[REF(src)];item=[SLOT_BACK]'>[(back && !(back.item_flags & ABSTRACT)) ? back : "<font color=grey>Empty</font>"]</A>"
	if(has_breathable_mask && istype(back, /obj/item/tank))
		dat += "&nbsp;<A href='?src=[REF(src)];internal=[SLOT_BACK]'>[internal ? "Disable Internals" : "Set Internals"]</A>"

	dat += "</td></tr><tr><td>&nbsp;</td></tr>"

	dat += "<tr><td><B>Head:</B></td><td><A href='?src=[REF(src)];item=[SLOT_HEAD]'>[(head && !(head.item_flags & ABSTRACT)) ? head : "<font color=grey>Empty</font>"]</A></td></tr>"

	if(SLOT_WEAR_MASK in obscured)
		dat += "<tr><td><font color=grey><B>Mask:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Mask:</B></td><td><A href='?src=[REF(src)];item=[SLOT_WEAR_MASK]'>[(wear_mask && !(wear_mask.item_flags & ABSTRACT)) ? wear_mask : "<font color=grey>Empty</font>"]</A></td></tr>"

	if(SLOT_NECK in obscured)
		dat += "<tr><td><font color=grey><B>Neck:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Neck:</B></td><td><A href='?src=[REF(src)];item=[SLOT_NECK]'>[(wear_neck && !(wear_neck.item_flags & ABSTRACT)) ? wear_neck : "<font color=grey>Empty</font>"]</A></td></tr>"

	if(SLOT_GLASSES in obscured)
		dat += "<tr><td><font color=grey><B>Eyes:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Eyes:</B></td><td><A href='?src=[REF(src)];item=[SLOT_GLASSES]'>[(glasses && !(glasses.item_flags & ABSTRACT))	? glasses : "<font color=grey>Empty</font>"]</A></td></tr>"

	if(SLOT_EARS in obscured)
		dat += "<tr><td><font color=grey><B>Ears:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Ears:</B></td><td><A href='?src=[REF(src)];item=[SLOT_EARS]'>[(ears && !(ears.item_flags & ABSTRACT))		? ears		: "<font color=grey>Empty</font>"]</A></td></tr>"

	dat += "<tr><td>&nbsp;</td></tr>"

	dat += "<tr><td><B>Suit/Armor:</B></td><td><A href='?src=[REF(src)];item=[SLOT_WEAR_SUIT]'>[(wear_suit && !(wear_suit.item_flags & ABSTRACT)) ? wear_suit : "<font color=grey>Empty</font>"]</A>"
	if(wear_suit)
		if(istype(wear_suit, /obj/item/clothing/suit/space/hardsuit))
			var/hardsuit_head = head && istype(head, /obj/item/clothing/head/helmet/space/hardsuit)
			dat += "&nbsp;<A href='?src=[REF(src)];toggle_helmet=[SLOT_WEAR_SUIT]'>[hardsuit_head ? "Retract Helmet" : "Extend Helmet"]</A>"
		dat += "</td></tr>"
		dat += "<tr><td>&nbsp;&#8627;<B>Suit Storage:</B></td><td><A href='?src=[REF(src)];item=[SLOT_S_STORE]'>[(s_store && !(s_store.item_flags & ABSTRACT)) ? s_store : "<font color=grey>Empty</font>"]</A>"
		if(has_breathable_mask && istype(s_store, /obj/item/tank))
			dat += "&nbsp;<A href='?src=[REF(src)];internal=[SLOT_S_STORE]'>[internal ? "Disable Internals" : "Set Internals"]</A>"
		dat += "</td></tr>"
	else
		dat += "<tr><td><font color=grey>&nbsp;&#8627;<B>Suit Storage:</B></font></td></tr>"

	if(SLOT_SHOES in obscured)
		dat += "<tr><td><font color=grey><B>Shoes:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Shoes:</B></td><td><A href='?src=[REF(src)];item=[SLOT_SHOES]'>[(shoes && !(shoes.item_flags & ABSTRACT))		? shoes		: "<font color=grey>Empty</font>"]</A>"
		if(shoes && shoes.can_be_tied && shoes.tied != SHOES_KNOTTED)
			dat += "&nbsp;<A href='?src=[REF(src)];shoes=[SLOT_SHOES]'>[shoes.tied ? "Untie shoes" : "Knot shoes"]</A>"

		dat += "</td></tr>"

	if(SLOT_GLOVES in obscured)
		dat += "<tr><td><font color=grey><B>Gloves:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Gloves:</B></td><td><A href='?src=[REF(src)];item=[SLOT_GLOVES]'>[(gloves && !(gloves.item_flags & ABSTRACT))		? gloves	: "<font color=grey>Empty</font>"]</A></td></tr>"

	if(SLOT_W_UNIFORM in obscured)
		dat += "<tr><td><font color=grey><B>Uniform:</B></font></td><td><font color=grey>Obscured</font></td></tr>"
	else
		dat += "<tr><td><B>Uniform:</B></td><td><A href='?src=[REF(src)];item=[SLOT_W_UNIFORM]'>[(w_uniform && !(w_uniform.item_flags & ABSTRACT)) ? w_uniform : "<font color=grey>Empty</font>"]</A></td></tr>"

	if((w_uniform == null && !(dna && dna.species.nojumpsuit)) || (SLOT_W_UNIFORM in obscured))
		dat += "<tr><td><font color=grey>&nbsp;&#8627;<B>Pockets:</B></font></td></tr>"
		dat += "<tr><td><font color=grey>&nbsp;&#8627;<B>ID:</B></font></td></tr>"
		dat += "<tr><td><font color=grey>&nbsp;&#8627;<B>Belt:</B></font></td></tr>"
	else
		dat += "<tr><td>&nbsp;&#8627;<B>Belt:</B></td><td><A href='?src=[REF(src)];item=[SLOT_BELT]'>[(belt && !(belt.item_flags & ABSTRACT)) ? belt : "<font color=grey>Empty</font>"]</A>"
		if(has_breathable_mask && istype(belt, /obj/item/tank))
			dat += "&nbsp;<A href='?src=[REF(src)];internal=[SLOT_BELT]'>[internal ? "Disable Internals" : "Set Internals"]</A>"
		dat += "</td></tr>"
		dat += "<tr><td>&nbsp;&#8627;<B>Pockets:</B></td><td><A href='?src=[REF(src)];pockets=left'>[(l_store && !(l_store.item_flags & ABSTRACT)) ? "Left (Full)" : "<font color=grey>Left (Empty)</font>"]</A>"
		dat += "&nbsp;<A href='?src=[REF(src)];pockets=right'>[(r_store && !(r_store.item_flags & ABSTRACT)) ? "Right (Full)" : "<font color=grey>Right (Empty)</font>"]</A></td></tr>"
		dat += "<tr><td>&nbsp;&#8627;<B>ID:</B></td><td><A href='?src=[REF(src)];item=[SLOT_WEAR_ID]'>[(wear_id && !(wear_id.item_flags & ABSTRACT)) ? wear_id : "<font color=grey>Empty</font>"]</A></td></tr>"

	if(handcuffed)
		dat += "<tr><td><B>Handcuffed:</B> <A href='?src=[REF(src)];item=[SLOT_HANDCUFFED]'>Remove</A></td></tr>"
	if(legcuffed)
		dat += "<tr><td><A href='?src=[REF(src)];item=[SLOT_LEGCUFFED]'>Legcuffed</A></td></tr>"

	dat += {"</table>
	<A href='?src=[REF(user)];mach_close=mob[REF(src)]'>Close</A>
	"}

	var/datum/browser/popup = new(user, "mob[REF(src)]", "[src]", 440, 510)
	popup.set_content(dat.Join())
	popup.open()

// called when something steps onto a human
// this could be made more general, but for now just handle mulebot
/mob/living/carbon/human/on_entered(atom/movable/AM)
	..()
	var/mob/living/simple_animal/bot/mulebot/MB = AM
	if(istype(MB))
		INVOKE_ASYNC(MB, TYPE_PROC_REF(/mob/living/simple_animal/bot/mulebot, RunOver), src)

	spreadFire(AM)

/mob/living/carbon/human/proc/despawn()
	var/datum/job/job_to_free = SSjob.GetJob(job)
	job_to_free?.current_positions--
	GLOB.data_core.remove_record_by_name(real_name)
	var/dat = "[key_name(src)] has despawned as [src], job [job], in [AREACOORD(src)]. Contents despawned along:"
	for(var/i in contents)
		var/atom/movable/content = i
		dat += " [content.type]"
	log_game(dat)
	ghostize()
	qdel(src)

// Calculate movement sound level for rear detection by hostile mobs
// Returns a multiplier based on movement speed and armor weight
/mob/living/carbon/human/proc/get_movement_sound_level()
	// Base sound level: 1.0 for walking, 2.0 for running
	var/base_movement = 1.0
	if(m_intent == MOVE_INTENT_RUN)
		base_movement = 2.0
	
	// Calculate armor weight modifier from slowdown values
	var/armor_slowdown = 0
	if(wear_suit)
		armor_slowdown += wear_suit.slowdown
	if(shoes)
		armor_slowdown += shoes.slowdown
	if(head)
		armor_slowdown += head.slowdown
	
	// Light armor (low slowdown) makes you quieter, heavy armor makes you louder
	// 0 slowdown = 0.5x (very quiet), 0.25 slowdown = 1.0x (normal), 0.5+ slowdown = increasingly loud
	var/armor_multiplier = 0.5 + (armor_slowdown * 2)
	
	var/sound_level = base_movement * armor_multiplier

	if(m_intent == MOVE_INTENT_RUN)
		if(HAS_TRAIT(src, TRAIT_SILENT_RUN_RANK3))
			sound_level *= 0.4
		else if(HAS_TRAIT(src, TRAIT_SILENT_RUN_RANK2))
			sound_level *= 0.55
		else if(HAS_TRAIT(src, TRAIT_SILENT_RUN_RANK1))
			sound_level *= 0.75
	// Sneaking no longer reduces sound by default - it only shows vision cones.
	// The Sneak perk is a purchasable exception to that rule, not a baseline mechanic.
	if(sneaking)
		sound_level *= 1 - (0.15 * get_perk_rank("shadow"))
		if(HAS_TRAIT(src, TRAIT_SNEAK_RANK2))
			sound_level *= 0.25
		else if(HAS_TRAIT(src, TRAIT_SNEAK_RANK1))
			sound_level *= 0.5

	return sound_level

// Toggle sneak mode when K is pressed
/mob/living/carbon/human/verb/toggle_sneak_mode()
	set name = "Toggle Sneak"
	set category = "IC"
	set hidden = TRUE // Only accessible via keybind
	
	if(stat != CONSCIOUS)
		return
	
	sneaking = !sneaking
	
	// Update assassination button availability
	for(var/datum/action/cooldown/assassinate/A in actions)
		A.UpdateButtonIcon()
	
	if(sneaking)
		// Add movement slowdown (2x slower)
		add_movespeed_modifier(/datum/movespeed_modifier/sneak_mode)
		// Entered sneak mode
		to_chat(src, span_notice("You enter sneak mode. Enemy vision cones are now visible."))
		
		// Create ninja icon as overlay above head
		if(!sneak_indicator)
			var/obj/effect/overlay/sneak_icon/indicator_obj = new()
			sneak_indicator = mutable_appearance(indicator_obj.icon, indicator_obj.icon_state, indicator_obj.layer)
			sneak_indicator.alpha = 102 // 60% transparent
			sneak_indicator.pixel_y = 20 // Above head
			sneak_indicator.transform = matrix().Scale(0.7, 0.7) // 30% smaller
			sneak_indicator.appearance_flags = RESET_COLOR | TILE_BOUND | PIXEL_SCALE
			add_overlay(sneak_indicator)
		
		// Start showing vision cones
		update_vision_cones()
		
		// Start periodic refresh timer (every 1 second) to catch mob deaths and lighting changes
		vision_cone_timer = addtimer(CALLBACK(src, PROC_REF(update_vision_cones)), 10, TIMER_STOPPABLE | TIMER_LOOP)
		
		// Save current movement intent and auto-switch to walk if running
		previous_move_intent = m_intent
		if(m_intent == MOVE_INTENT_RUN)
			toggle_move_intent()
			to_chat(src, span_warning("You automatically switch to walking."))
	else
		// Remove movement slowdown
		remove_movespeed_modifier(/datum/movespeed_modifier/sneak_mode)
		// Exited sneak mode
		to_chat(src, span_notice("You exit sneak mode."))
		
		// Restore previous movement intent if it was different
		if(previous_move_intent && previous_move_intent != m_intent)
			toggle_move_intent()
			to_chat(src, span_notice("Movement speed restored to [previous_move_intent]."))
		previous_move_intent = null
		
		// Stop periodic refresh timer
		if(vision_cone_timer)
			deltimer(vision_cone_timer)
			vision_cone_timer = null
		
		// Remove ninja icon overlay
		if(sneak_indicator)
			cut_overlay(sneak_indicator)
			sneak_indicator = null
		
		// Clear all vision cones
		clear_vision_cones()

// Force exit sneak mode (used when exhausted or other forced exit)
/mob/living/carbon/human/proc/force_exit_sneak_mode()
	if(!sneaking)
		return
	
	sneaking = FALSE
	
	// Update assassination button
	for(var/datum/action/cooldown/assassinate/A in actions)
		A.UpdateButtonIcon()
	
	// Remove movement slowdown
	remove_movespeed_modifier(/datum/movespeed_modifier/sneak_mode)
	
	// Stop periodic refresh timer
	if(vision_cone_timer)
		deltimer(vision_cone_timer)
		vision_cone_timer = null
	
	// Remove ninja icon overlay
	if(sneak_indicator)
		cut_overlay(sneak_indicator)
		sneak_indicator = null
	
	// Clear all vision cones
	clear_vision_cones()
	
	// Don't restore previous move intent when forced out
	previous_move_intent = null

// Clean up when player dies/disconnects
/mob/living/carbon/human/death()
	. = ..( )
	if(sneaking)
		force_exit_sneak_mode()

// Update visible vision cones for nearby hostile mobs
// TWO-LAYER SYSTEM:
// Layer 1: ACTIVATION - Based on mob's base vision_range (ignores YOUR penalties)
// Layer 2: DISPLAY - Shows ACTUAL detection range (includes YOUR darkness/direction penalties)
/mob/living/carbon/human/proc/update_vision_cones()
	if(!sneaking || !client)
		return
	
	// Clear old cones
	clear_vision_cones()

	// Awareness (+1/+2/+3) and Scout (+3/+5/+7) let you see cones from further away
	var/static/list/scout_bonus = list(0, 3, 5, 7)
	var/cone_bonus = get_perk_rank("awareness") + scout_bonus[get_perk_rank("scout") + 1]
	
	// ACTIVATION RANGE: Find all hostile mobs within their BASE vision range
	// This ignores YOUR darkness penalties - it's based on THEIR potential awareness
	for(var/mob/living/simple_animal/hostile/H in view(15 + cone_bonus, src)) // Extended view to catch edge cases
		if(H.stat == DEAD || H.ckey)
			continue
		
		// Check if they're hostile to us
		if(H.faction_check_mob(src))
			continue // Friendly, don't show cone
		
		// Hide cones if mob is actively targeting the player
		if(H.target == src)
			continue // Aggroed onto us, hide cone
		
		var/actual_distance = get_dist(src, H)
		
		// ACTIVATION TRIGGER: Use mob's BASE vision_range (9 tiles typically)
		// This is their "awareness bubble" - you can see their cone when you're in it
		// EVEN IF they can't see you yet due to darkness
		var/activation_range = H.vision_range + cone_bonus // Base range plus perk bonus, no penalties
		
		// Also activate if we're within sound detection range
		// Use the LARGER center range (3x multiplier) for activation
		var/max_sound_range = 0
		if(last_move_time && (world.time - last_move_time) <= 20)
			var/sound_cone = H.get_sound_cone(src)
			if(sound_cone)
				var/sound_level = get_movement_sound_level()
				max_sound_range = round(sound_level * 3) // Use center multiplier (largest)
		
		// Show cone if within activation range OR sound range
		if(actual_distance <= activation_range || (max_sound_range > 0 && actual_distance <= max_sound_range))
			show_vision_cone_for_mob(H)

// Show vision cone with ACTUAL detection range (affected by darkness/direction/sound)
// DISPLAY LAYER: Shows how far they can ACTUALLY detect you
// PIE CHART SECTORS - Creates 6 clean non-overlapping 60° sectors
/mob/living/carbon/human/proc/show_vision_cone_for_mob(mob/living/simple_animal/hostile/H)
	if(!H || !sneaking)
		return
	
	if(H.stat == DEAD)
		return
	
	var/mob_dir = H.dir
	if(!mob_dir || mob_dir == 0)
		return
	
	// Use the correct vision range function based on low-light vision
	var/effective_range = 0
	if(H.has_low_light_vision)
		effective_range = H.get_effective_vision_range_lowlight(src)
	else
		effective_range = H.get_effective_vision_range(src)
	
	var/actual_distance = get_dist(src, H)
	var/your_cone = H.get_vision_cone(src)
	var/currently_detected = (actual_distance <= effective_range && effective_range > 0)
	
	// Calculate BOTH sound ranges (center and peripheral have different multipliers)
	var/sound_level = 0.0
	var/sound_center_range = 0
	var/sound_peripheral_range = 0
	
	if(last_move_time && (world.time - last_move_time) <= 20)
		// Get movement sound level
		sound_level = get_movement_sound_level()
		
		// Always calculate ranges when moving (shows potential detection from any angle)
		// The color/alpha logic will indicate whether detection is actually relevant
		sound_center_range = round(sound_level * 3) // Rear center: sound travels clearly
		sound_peripheral_range = round(sound_level * 2.5) // Rear peripheral: slightly muffled
	
	// ============================================
	// CENTERED SECTOR LAYOUT (6 slices, 60° each)
	// ============================================
	// Sectors are CENTERED on cardinal directions:
	// 
	// FRONT CENTER (RED): -30° to +30° from facing
	// RIGHT PERIPHERAL (YELLOW): 30° to 90°
	// RIGHT REAR (CYAN): 90° to 150°
	// REAR CENTER (GRAY): 150° to 210° (±30° from opposite)
	// LEFT REAR (CYAN): 210° to 270°
	// LEFT PERIPHERAL (YELLOW): 270° to 330°
	// ============================================
	
	// Calculate ranges for each sector
	var/front_range = H.vision_range
	var/front_alpha = 100 // Medium opacity for vision detection
	
	if(your_cone == CONE_FRONT)
		front_range = effective_range
		if(currently_detected)
			front_alpha = 180 // Brighten significantly when detected
		else
			front_alpha = 100
	else
		var/turf/front_check = get_step(H, mob_dir)
		if(front_check)
			var/light_amount = front_check.get_lumcount()
			if(light_amount >= 0.5)
				front_range = H.vision_range
			else if(light_amount >= 0.2)
				front_range = max(round(H.vision_range * 0.6), 3)
			else
				front_range = max(round(H.vision_range * 0.4), 3)
		
		// Apply stealth boy penalty consistently with darkness
		if(alpha < 100) // Cloaked - reduce range to 20%
			front_range = max(round(front_range * 0.2), 1)
		
		front_alpha = 100
	
	var/peripheral_range = max(round(front_range * 0.6), 2)
	var/peripheral_alpha = 70 // Lower opacity than front cone
	if(your_cone == CONE_PERIPHERAL)
		peripheral_range = effective_range
		if(currently_detected)
			peripheral_alpha = 150 // Brighten when detected
		else
			peripheral_alpha = 70
	else
		peripheral_alpha = 70
	
	var/rear_peripheral_range = 3
	var/rear_peripheral_alpha = 60 // Light opacity for sound detection
	
	// Show sound detection ranges when moving (always show potential range for visibility)
	// Use alpha to indicate whether ACTUALLY detected
	// Use PERIPHERAL multiplier (2.5x) for cyan zones
	if(sound_peripheral_range > 0)
		rear_peripheral_range = sound_peripheral_range
		var/sound_cone = H.get_sound_cone(src)
		if(actual_distance <= sound_peripheral_range && sound_cone == SOUND_REAR_PERIPHERAL)
			rear_peripheral_alpha = 130 // Brighten when detected in sound zone
		else if(actual_distance <= sound_peripheral_range && sound_cone)
			rear_peripheral_alpha = 100 // Within range but wrong zone
		else
			rear_peripheral_alpha = 60 // Light opacity base
	
	var/rear_range = 3
	var/rear_color = "#808080" // Gray for sound zones
	var/rear_alpha = 60 // Light opacity for sound detection
	
	// Show sound detection ranges when moving (always show potential range for visibility)
	// Use alpha to indicate whether ACTUALLY detected
	// Use CENTER multiplier (3x) for gray zone - sound travels clearly from behind
	if(sound_center_range > 0)
		rear_range = sound_center_range
		
		// Keep gray color for sound zones (no color change needed)
		rear_color = "#808080"
		
		// Alpha: Brightness indicates detection state
		var/sound_cone = H.get_sound_cone(src)
		if(actual_distance <= sound_center_range && sound_cone == SOUND_REAR_CENTER)
			rear_alpha = 130 // Brighten when detected in sound zone
		else if(actual_distance <= sound_center_range && sound_cone)
			rear_alpha = 100 // Within range but wrong zone
		else
			rear_alpha = 60 // Light opacity base
	
	// Create 6 sectors, each 60° wide, CENTERED on cardinal/diagonal directions
	// Each sector covers exactly 60° with NO overlap
	// Vision zones use "red" sprite, sound zones use "blurry" sprite
	
	// FRONT CENTER (RED): -30° to +30° from facing (wraps around 0°)
	create_sector(H, mob_dir, -30, 30, front_range, "#FF0000", front_alpha, "red")
	
	// RIGHT PERIPHERAL (YELLOW): 30° to 90° from facing
	create_sector(H, mob_dir, 30, 90, peripheral_range, "#FFCC00", peripheral_alpha, "red")
	
	// RIGHT REAR (GRAY): 90° to 150° from facing - sound detection
	create_sector(H, mob_dir, 90, 150, rear_peripheral_range, "#808080", rear_peripheral_alpha, "blurry")
	
	// REAR CENTER (GRAY): 150° to 210° from facing (±30° from opposite) - sound detection
	create_sector(H, mob_dir, 150, 210, rear_range, rear_color, rear_alpha, "blurry")
	
	// LEFT REAR (GRAY): 210° to 270° from facing - sound detection
	create_sector(H, mob_dir, 210, 270, rear_peripheral_range, "#808080", rear_peripheral_alpha, "blurry")
	
	// LEFT PERIPHERAL (YELLOW): 270° to 330° from facing
	create_sector(H, mob_dir, 270, 330, peripheral_range, "#FFCC00", peripheral_alpha, "red")

// Create a sector between two angles (in degrees, clockwise from facing direction)
// Angles can be negative (e.g., -30 to 30 for front-centered cone that wraps around 0°)
/mob/living/carbon/human/proc/create_sector(mob/living/simple_animal/hostile/H, base_dir, start_angle, end_angle, sector_range, sector_color, sector_alpha, icon_state_name = "white")
	if(sector_range <= 0)
		return
	
	var/obj/effect/overlay/vision_cone/cone = new /obj/effect/overlay/vision_cone(get_turf(H))
	cone.viewer = src
	cone.setup_sector(H, base_dir, start_angle, end_angle, sector_range, icon_state_name)
	cone.alpha = sector_alpha
	
	if(cone.generate_cone_image())
		for(var/image/img in cone.cone_images)
			img.color = sector_color
			img.alpha = sector_alpha
	
	visible_vision_cones += cone

// Clear all vision cone overlays
/mob/living/carbon/human/proc/clear_vision_cones()
	for(var/obj/effect/overlay/vision_cone/cone in visible_vision_cones)
		// Tiles are deleted when the cone is deleted
		qdel(cone)
	visible_vision_cones.Cut()

/mob/living/carbon/human/Topic(href, href_list)
	if(usr.canUseTopic(src, BE_CLOSE, NO_DEXTERY))
		if(href_list["embedded_object"])
			var/obj/item/bodypart/L = locate(href_list["embedded_limb"]) in bodyparts
			if(!L)
				return
			var/obj/item/I = locate(href_list["embedded_object"]) in L.embedded_objects
			if(!I || I.loc != src) //no item, no limb, or item is not in limb or in the person anymore
				return
			SEND_SIGNAL(src, COMSIG_CARBON_EMBED_RIP, I, L)
			return
		if(href_list["toggle_helmet"])
			if(!istype(head, /obj/item/clothing/head/helmet/space/hardsuit))
				return
			var/obj/item/clothing/head/helmet/space/hardsuit/hardsuit_head = head
			visible_message("<span class='danger'>[usr] tries to [hardsuit_head ? "retract" : "extend"] [src]'s helmet.</span>", \
								"<span class='userdanger'>[usr] tries to [hardsuit_head ? "retract" : "extend"] [src]'s helmet.</span>", \
								target = usr, target_message = "<span class='danger'>You try to [hardsuit_head ? "retract" : "extend"] [src]'s helmet.</span>")
			if(!do_mob(usr, src, hardsuit_head ? head.strip_delay : POCKET_STRIP_DELAY))
				return
			if(!istype(wear_suit, /obj/item/clothing/suit/space/hardsuit) || (hardsuit_head ? (!head || head != hardsuit_head) : head))
				return
			var/obj/item/clothing/suit/space/hardsuit/hardsuit = wear_suit //This should be an hardsuit given all our checks
			if(hardsuit.ToggleHelmet(FALSE))
				visible_message("<span class='danger'>[usr] [hardsuit_head ? "retract" : "extend"] [src]'s helmet</span>", \
										"<span class='userdanger'>[usr] [hardsuit_head ? "retract" : "extend"] [src]'s helmet</span>", \
										target = usr, target_message = "<span class='danger'>You [hardsuit_head ? "retract" : "extend"] [src]'s helmet.</span>")
			return
		if(href_list["item"])
			var/slot = text2num(href_list["item"])
			if(slot in check_obscured_slots())
				to_chat(usr, "<span class='warning'>You can't reach that! Something is covering it.</span>")
				return
		if(href_list["pockets"])
			var/strip_mod = 1
			var/strip_silence = FALSE
			var/obj/item/clothing/gloves/g = gloves
			if (istype(g))
				strip_mod = g.strip_mod
				strip_silence = g.strip_silence
			var/pocket_side = href_list["pockets"]
			var/pocket_id = (pocket_side == "right" ? SLOT_R_STORE : SLOT_L_STORE)
			var/obj/item/pocket_item = (pocket_id == SLOT_R_STORE ? r_store : l_store)
			var/obj/item/place_item = usr.get_active_held_item() // Item to place in the pocket, if it's empty

			var/delay_denominator = 1
			if(pocket_item && !(pocket_item.item_flags & ABSTRACT))
				if(HAS_TRAIT(pocket_item, TRAIT_NODROP))
					to_chat(usr, "<span class='warning'>You try to empty [src]'s [pocket_side] pocket, it seems to be stuck!</span>")
				to_chat(usr, "<span class='notice'>You try to empty [src]'s [pocket_side] pocket.</span>")
			else if(place_item && place_item.mob_can_equip(src, usr, pocket_id, 1) && !(place_item.item_flags & ABSTRACT))
				to_chat(usr, "<span class='notice'>You try to place [place_item] into [src]'s [pocket_side] pocket.</span>")
				delay_denominator = 4
			else
				return

			if(do_mob(usr, src, max(round(POCKET_STRIP_DELAY/(delay_denominator*strip_mod)),1), ignorehelditem = TRUE)) //placing an item into the pocket is 4 times faster (and the strip_mod too)
				if(pocket_item)
					if(pocket_item == (pocket_id == SLOT_R_STORE ? r_store : l_store)) //item still in the pocket we search
						dropItemToGround(pocket_item)
						if(!usr.can_hold_items() || !usr.put_in_hands(pocket_item))
							pocket_item.forceMove(drop_location())
						log_combat(usr, src, "pickpocketed of item: [pocket_item]")
				else
					if(place_item)
						if(place_item.mob_can_equip(src, usr, pocket_id, FALSE, TRUE))
							usr.temporarilyRemoveItemFromInventory(place_item, TRUE)
							equip_to_slot(place_item, pocket_id, TRUE)
							log_combat(usr, src, "placed item [place_item] onto")
						//do nothing otherwise

				// Update strip window
				if(usr.machine == src && in_range(src, usr))
					show_inv(usr)
			else
				// Display a warning if the user mocks up
				if(!strip_silence)
					to_chat(src, "<span class='warning'>You feel your [pocket_side] pocket being fumbled with!</span>")
				log_combat(usr, src, "failed to [pocket_item ? "pickpocket item [pocket_item] from" : "place item [place_item] onto "]")

	if(usr.canUseTopic(src, BE_CLOSE, NO_DEXTERY, null, FALSE))
		// separate from first canusetopic
		var/mob/living/user = usr
		if(istype(user) && href_list["shoes"] && (user.mobility_flags & MOBILITY_USE)) // we need to be on the ground, so we'll be a bit looser
			shoes.handle_tying(usr)

	..()	//CITADEL CHANGE - removes a tab from behind this ..() so that flavortext can actually be examined

	// Gremling is just gonna do gremlin things and add this here > w> Cant be assed trying to fit this in somewhere else for now.
	if(href_list["enlargeImage"] && profilePicture)
		var/rsc_name = show_profile_picture(usr.client, profilePicture, "[REF(src)]", profilePictureRevision)
		var/dat = "<img src='[rsc_name]'>"
		var/datum/browser/popup = new(usr, "enlargeImage", "Full Sized Picture!")
		popup.set_content(dat)
		popup.open()

	if(href_list["show_tattoos"])
		if(get_dist(usr, src) > TATTOO_VISIBILITY_RANGE)
			to_chat(usr, span_alert("You're too far away to make out [src]'s killer meatpics!"))
		var/list/tattoo_words = list()
		for(var/X in bodyparts) // just check if *any* tats are visible
			var/obj/item/bodypart/BP = X
			if(!LAZYLEN(BP.tattoos))
				continue
			tattoo_words += BP.get_tattoo_flavor(usr)
		if(!LAZYLEN(tattoo_words))
			to_chat(usr, span_alert("You can't seem to make anything out on [src]!"))
			return
		to_chat(usr, span_notice("[jointext(tattoo_words, "<br>")]"))		

///////HUDs///////
	if(href_list["hud"])
		if(ishuman(usr))
			var/mob/living/carbon/human/H = usr
			var/perpname = get_face_name(get_id_name(""))
			if(istype(H.glasses, /obj/item/clothing/glasses/hud) || istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud))
				var/datum/data/record/R = find_record("name", perpname, GLOB.data_core.general)
				if(href_list["photo_front"] || href_list["photo_side"])
					if(R)
						if(!H.canUseHUD())
							return
						else if(!istype(H.glasses, /obj/item/clothing/glasses/hud) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/medical))
							return
						var/obj/item/photo/P = null
						if(href_list["photo_front"])
							P = R.fields["photo_front"]
						else if(href_list["photo_side"])
							P = R.fields["photo_side"]
						if(P)
							P.show(H)

				if(href_list["hud"] == "m")
					if(istype(H.glasses, /obj/item/clothing/glasses/hud/health) || istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/medical))
						if(href_list["p_stat"])
							var/health_status = input(usr, "Specify a new physical status for this person.", "Medical HUD", R.fields["p_stat"]) in list("Active", "Physically Unfit", "*Unconscious*", "*Deceased*", "Cancel")
							if(R)
								if(!H.canUseHUD())
									return
								else if(!istype(H.glasses, /obj/item/clothing/glasses/hud/health) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/medical))
									return
								if(health_status && health_status != "Cancel")
									R.fields["p_stat"] = health_status
							return
						if(href_list["m_stat"])
							var/health_status = input(usr, "Specify a new mental status for this person.", "Medical HUD", R.fields["m_stat"]) in list("Stable", "*Watch*", "*Unstable*", "*Insane*", "Cancel")
							if(R)
								if(!H.canUseHUD())
									return
								else if(!istype(H.glasses, /obj/item/clothing/glasses/hud/health) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/medical))
									return
								if(health_status && health_status != "Cancel")
									R.fields["m_stat"] = health_status
							return
						if(href_list["evaluation"])
							if(!getBruteLoss() && !getFireLoss() && !getOxyLoss() && getToxLoss() < 20)
								to_chat(usr, "<span class='notice'>No external injuries detected.</span><br>")
								return
							var/span = "notice"
							var/status = ""
							if(getBruteLoss())
								to_chat(usr, "<b>Physical trauma analysis:</b>")
								for(var/X in bodyparts)
									var/obj/item/bodypart/BP = X
									var/brutedamage = BP.brute_dam
									if(brutedamage > 0)
										status = "received minor physical injuries."
										span = "notice"
									if(brutedamage > 20)
										status = "been seriously damaged."
										span = "danger"
									if(brutedamage > 40)
										status = "sustained major trauma!"
										span = "userdanger"
									if(brutedamage)
										to_chat(usr, "<span class='[span]'>[BP] appears to have [status]</span>")
							if(getFireLoss())
								to_chat(usr, "<b>Analysis of skin burns:</b>")
								for(var/X in bodyparts)
									var/obj/item/bodypart/BP = X
									var/burndamage = BP.burn_dam
									if(burndamage > 0)
										status = "signs of minor burns."
										span = "notice"
									if(burndamage > 20)
										status = "serious burns."
										span = "danger"
									if(burndamage > 40)
										status = "major burns!"
										span = "userdanger"
									if(burndamage)
										to_chat(usr, "<span class='[span]'>[BP] appears to have [status]</span>")
							if(getOxyLoss())
								to_chat(usr, "<span class='danger'>Patient has signs of suffocation, emergency treatment may be required!</span>")
							if(getToxLoss() > 20)
								to_chat(usr, "<span class='danger'>Gathered data is inconsistent with the analysis, possible cause: poisoning.</span>")

				if(href_list["hud"] == "s")
					if(istype(H.glasses, /obj/item/clothing/glasses/hud/security) || istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
						if(usr.stat || usr == src) //|| !usr.canmove || usr.restrained()) Fluff: Sechuds have eye-tracking technology and sets 'arrest' to people that the wearer looks and blinks at.
							return													  //Non-fluff: This allows sec to set people to arrest as they get disarmed or beaten
						// Checks the user has security clearence before allowing them to change arrest status via hud, comment out to enable all access
						var/allowed_access = null
						var/obj/item/clothing/glasses/G = H.glasses
						if (!(G.obj_flags & EMAGGED))
							if(H.wear_id)
								var/list/access = H.wear_id.GetAccess()
								if(ACCESS_SEC_DOORS in access)
									allowed_access = H.get_authentification_name()
						else
							allowed_access = "@%&ERROR_%$*"


						if(!allowed_access)
							to_chat(H, "<span class='warning'>ERROR: Invalid Access</span>")
							return

						if(perpname)
							R = find_record("name", perpname, GLOB.data_core.security)
							if(R)
								if(href_list["status"])
									var/setcriminal = input(usr, "Specify a new criminal status for this person.", "Security HUD", R.fields["criminal"]) in list("None", "*Arrest*", "Incarcerated", "Paroled", "Discharged", "Cancel")
									if(setcriminal != "Cancel")
										if(R)
											if(H.canUseHUD())
												if(istype(H.glasses, /obj/item/clothing/glasses/hud/security) || istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
													investigate_log("[key_name(src)] has been set from [R.fields["criminal"]] to [setcriminal] by [key_name(usr)].", INVESTIGATE_RECORDS)
													R.fields["criminal"] = setcriminal
													sec_hud_set_security_status()
									return

								if(href_list["view"])
									if(R)
										if(!H.canUseHUD())
											return
										else if(!istype(H.glasses, /obj/item/clothing/glasses/hud/security) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
											return
										to_chat(usr, "<b>Name:</b> [R.fields["name"]]	<b>Criminal Status:</b> [R.fields["criminal"]]")
										to_chat(usr, "<b>Minor Crimes:</b>")
										for(var/datum/data/crime/c in R.fields["mi_crim"])
											to_chat(usr, "<b>Crime:</b> [c.crimeName]")
											to_chat(usr, "<b>Details:</b> [c.crimeDetails]")
											to_chat(usr, "Added by [c.author] at [c.time]")
											to_chat(usr, "----------")
										to_chat(usr, "<b>Major Crimes:</b>")
										for(var/datum/data/crime/c in R.fields["ma_crim"])
											to_chat(usr, "<b>Crime:</b> [c.crimeName]")
											to_chat(usr, "<b>Details:</b> [c.crimeDetails]")
											to_chat(usr, "Added by [c.author] at [c.time]")
											to_chat(usr, "----------")
										to_chat(usr, "<b>Notes:</b> [R.fields["notes"]]")
									return

								if(href_list["add_crime"])
									switch(alert("What crime would you like to add?","Security HUD","Minor Crime","Major Crime","Cancel"))
										if("Minor Crime")
											if(R)
												var/t1 = stripped_input("Please input minor crime names:", "Security HUD", "", null)
												var/t2 = stripped_multiline_input("Please input minor crime details:", "Security HUD", "", null)
												if(R)
													if (!t1 || !t2 || !allowed_access)
														return
													else if(!H.canUseHUD())
														return
													else if(!istype(H.glasses, /obj/item/clothing/glasses/hud/security) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
														return
													var/crime = GLOB.data_core.createCrimeEntry(t1, t2, allowed_access, STATION_TIME_TIMESTAMP("hh:mm:ss", world.time))
													GLOB.data_core.addMinorCrime(R.fields["id"], crime)
													investigate_log("New Minor Crime: <strong>[t1]</strong>: [t2] | Added to [R.fields["name"]] by [key_name(usr)]", INVESTIGATE_RECORDS)
													to_chat(usr, "<span class='notice'>Successfully added a minor crime.</span>")
													return
										if("Major Crime")
											if(R)
												var/t1 = stripped_input("Please input major crime names:", "Security HUD", "", null)
												var/t2 = stripped_multiline_input("Please input major crime details:", "Security HUD", "", null)
												if(R)
													if (!t1 || !t2 || !allowed_access)
														return
													else if (!H.canUseHUD())
														return
													else if (!istype(H.glasses, /obj/item/clothing/glasses/hud/security) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
														return
													var/crime = GLOB.data_core.createCrimeEntry(t1, t2, allowed_access, STATION_TIME_TIMESTAMP("hh:mm:ss", world.time))
													GLOB.data_core.addMajorCrime(R.fields["id"], crime)
													investigate_log("New Major Crime: <strong>[t1]</strong>: [t2] | Added to [R.fields["name"]] by [key_name(usr)]", INVESTIGATE_RECORDS)
													to_chat(usr, "<span class='notice'>Successfully added a major crime.</span>")
									return

								if(href_list["view_comment"])
									if(R)
										if(!H.canUseHUD())
											return
										else if(!istype(H.glasses, /obj/item/clothing/glasses/hud/security) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
											return
										to_chat(usr, "<b>Comments/Log:</b>")
										var/counter = 1
										while(R.fields[text("com_[]", counter)])
											to_chat(usr, R.fields[text("com_[]", counter)])
											to_chat(usr, "----------")
											counter++
										return

								if(href_list["add_comment"])
									if(R)
										var/t1 = stripped_multiline_input("Add Comment:", "Secure. records", null, null)
										if(R)
											if (!t1 || !allowed_access)
												return
											else if(!H.canUseHUD())
												return
											else if(!istype(H.glasses, /obj/item/clothing/glasses/hud/security) && !istype(H.getorganslot(ORGAN_SLOT_HUD), /obj/item/organ/cyberimp/eyes/hud/security))
												return
											var/counter = 1
											while(R.fields[text("com_[]", counter)])
												counter++
											R.fields["com_[counter]"] = "Made by [allowed_access] on [STATION_TIME_TIMESTAMP("hh:mm:ss", world.time)] [time2text(world.realtime, "MMM DD")], [GLOB.year_integer]<BR>[t1]"
											to_chat(usr, "<span class='notice'>Successfully added comment.</span>")
											return
							to_chat(usr, "<span class='warning'>Unable to locate a data core entry for this person.</span>")
	switch(href_list["action"])
		if("shirt")
			var/new_shirt = input(usr, "Select a new shirt!", "Changing") as null|anything in GLOB.undershirt_list
			if(new_shirt)
				undershirt = new_shirt
				show_message(span_notice("You put on a new [new_shirt]!"))
				update_body(TRUE)
			else
				show_message(span_notice("Nevermind!"))
		if("shirt_color")
			var/n_color = input(usr, "Recolor your shirt!", "Character Preference", "#[shirt_color]") as color|null
			if(n_color)
				shirt_color = sanitize_hexcolor(n_color, 6, FALSE, shirt_color)
				show_message(span_notice("You recolor your top!"))
				update_body(TRUE)
			else
				show_message(span_notice("Nevermind!"))


/mob/living/carbon/human/proc/canUseHUD()
	return CHECK_MOBILITY(src, MOBILITY_UI)

/mob/living/carbon/human/can_inject(mob/user, error_msg, target_zone, penetrate_thick = FALSE, bypass_immunity = FALSE)
	. = 1 // Default to returning true.
	if(user && !target_zone)
		target_zone = user.zone_selected
	if(HAS_TRAIT(src, TRAIT_PIERCEIMMUNE) && !bypass_immunity)
		. = 0
	// If targeting the head, see if the head item is thin enough.
	// If targeting anything else, see if the wear suit is thin enough.
	if (!penetrate_thick)
		if(above_neck(target_zone))
			if(head && istype(head, /obj/item/clothing))
				var/obj/item/clothing/CH = head
				if (CH.clothing_flags & THICKMATERIAL)
					. = 0
		else
			if(wear_suit && istype(wear_suit, /obj/item/clothing))
				var/obj/item/clothing/CS = wear_suit
				if (CS.clothing_flags & THICKMATERIAL)
					. = 0
	if(!. && error_msg && user)
		// Might need re-wording.
		to_chat(user, "<span class='alert'>There is no exposed flesh or thin material [above_neck(target_zone) ? "on [p_their()] head" : "on [p_their()] body"].</span>")

/mob/living/carbon/human/check_obscured_slots()
	. = ..()
	if(wear_suit)
		if(wear_suit.flags_inv & HIDEGLOVES)
			LAZYOR(., SLOT_GLOVES)
		if(wear_suit.flags_inv & HIDEJUMPSUIT)
			LAZYOR(., SLOT_W_UNIFORM)
		if(wear_suit.flags_inv & HIDESHOES)
			LAZYOR(., SLOT_SHOES)

/mob/living/carbon/human/assess_threat(judgement_criteria, lasercolor = "", datum/callback/weaponcheck=null)
	if(judgement_criteria & JUDGE_EMAGGED)
		return 10 //Everyone is a criminal!

	var/threatcount = 0

	//Lasertag bullshit
	if(lasercolor)
		if(lasercolor == "b")//Lasertag turrets target the opposing team, how great is that? -Sieve
			if(istype(wear_suit, /obj/item/clothing/suit/redtag))
				threatcount += 4
			if(is_holding_item_of_type(/obj/item/gun/energy/laser/redtag))
				threatcount += 4
			if(istype(belt, /obj/item/gun/energy/laser/redtag))
				threatcount += 2

		if(lasercolor == "r")
			if(istype(wear_suit, /obj/item/clothing/suit/bluetag))
				threatcount += 4
			if(is_holding_item_of_type(/obj/item/gun/energy/laser/bluetag))
				threatcount += 4
			if(istype(belt, /obj/item/gun/energy/laser/bluetag))
				threatcount += 2

		return threatcount

	//Check for ID
	var/obj/item/card/id/idcard = get_idcard(FALSE)
	if( (judgement_criteria & JUDGE_IDCHECK) && !idcard && name=="Unknown")
		threatcount += 4

	//Check for weapons
	if( (judgement_criteria & JUDGE_WEAPONCHECK) && weaponcheck)
		if(!idcard || !(ACCESS_WEAPONS in idcard.access))
			for(var/obj/item/I in held_items) //if they're holding a gun
				if(weaponcheck.Invoke(I))
					threatcount += 4
			if(weaponcheck.Invoke(belt) || weaponcheck.Invoke(back)) //if a weapon is present in the belt or back slot
				threatcount += 2 //not enough to trigger look_for_perp() on it's own unless they also have criminal status.

	//Check for arrest warrant
	if(judgement_criteria & JUDGE_RECORDCHECK)
		var/perpname = get_face_name(get_id_name())
		var/datum/data/record/R = find_record("name", perpname, GLOB.data_core.security)
		if(R && R.fields["criminal"])
			switch(R.fields["criminal"])
				if("*Arrest*")
					threatcount += 5
				if("Incarcerated")
					threatcount += 2
				if("Paroled")
					threatcount += 2

	//Check for dresscode violations
	if(istype(head, /obj/item/clothing/head/wizard) || istype(head, /obj/item/clothing/head/helmet/space/hardsuit/wizard) || istype(head, /obj/item/clothing/head/helmet/space/hardsuit/shielded/wizard) || istype(head, /obj/item/clothing/head/helmet/space/hardsuit/syndi) || istype(head, /obj/item/clothing/head/helmet/space/hardsuit/shielded/syndi))
		threatcount += 4 //fuk u antags <3			//no you

	//mindshield implants imply trustworthyness
	if(HAS_TRAIT(src, TRAIT_MINDSHIELD))
		threatcount -= 1

	//Agent cards lower threatlevel.
	if(istype(idcard, /obj/item/card/id/syndicate))
		threatcount -= 2

	return threatcount


//Used for new human mobs created by cloning/goleming/podding
/mob/living/carbon/human/proc/set_cloned_appearance()
	if(dna.features["body_model"] == MALE)
		facial_hair_style = "Full Beard"
	else
		facial_hair_style = "Shaved"
	hair_style = pick("Bedhead", "Bedhead 2", "Bedhead 3")
	underwear = "Nude"
	undershirt = "Nude"
	socks = "Nude"
	update_body(TRUE)
	update_hair()

/mob/living/carbon/human/singularity_pull(S, current_size)
	..()
	if(current_size >= STAGE_THREE)
		for(var/obj/item/hand in held_items)
			if(prob(current_size * 5) && hand.w_class >= ((11-current_size)/2)  && dropItemToGround(hand))
				step_towards(hand, src)
				to_chat(src, "<span class='warning'>\The [S] pulls \the [hand] from your grip!</span>")
	rad_act(current_size * 3)
	if(mob_negates_gravity())
		return

/mob/living/carbon/human/proc/do_cpr(mob/living/carbon/C)
	CHECK_DNA_AND_SPECIES(C)

	if(C.stat == DEAD || (HAS_TRAIT(C, TRAIT_FAKEDEATH)))
		to_chat(src, "<span class='warning'>[C.name] is dead!</span>")
		return
	if(is_mouth_covered())
		to_chat(src, "<span class='warning'>Remove your mask first!</span>")
		return 0
	if(C.is_mouth_covered())
		to_chat(src, "<span class='warning'>Remove [p_their()] mask first!</span>")
		return 0

	if(C.cpr_time < world.time + 30)
		visible_message("<span class='notice'>[src] is trying to perform CPR on [C.name]!</span>", \
						"<span class='notice'>You try to perform CPR on [C.name]... Hold still!</span>")
		if(!do_mob(src, C))
			to_chat(src, "<span class='warning'>You fail to perform CPR on [C]!</span>")
			return 0

		var/they_breathe = !HAS_TRAIT(C, TRAIT_NOBREATH)
		var/they_lung = C.getorganslot(ORGAN_SLOT_LUNGS)

		if(C.health > C.crit_threshold)
			return

		src.visible_message("[src] performs CPR on [C.name]!", "<span class='notice'>You perform CPR on [C.name].</span>")
		SEND_SIGNAL(src, COMSIG_ADD_MOOD_EVENT, "perform_cpr", /datum/mood_event/perform_cpr)
		C.cpr_time = world.time
		log_combat(src, C, "CPRed")
		if(they_breathe && they_lung)
			var/suff = min(C.getOxyLoss(), 7)
			C.adjustOxyLoss(-suff)
			C.updatehealth()
			to_chat(C, "<span class='unconscious'>You feel a breath of fresh air enter your lungs... It feels good...</span>")
		else if(they_breathe && !they_lung)
			to_chat(C, "<span class='unconscious'>You feel a breath of fresh air... but you don't feel any better...</span>")
		else
			to_chat(C, "<span class='unconscious'>You feel a breath of fresh air... which is a sensation you don't recognise...</span>")

/mob/living/carbon/human/is_literate()
	if(HAS_TRAIT(src, TRAIT_ILLITERATE))
		return FALSE
	return TRUE

/mob/living/carbon/human/cuff_resist(obj/item/I)
	if(dna && dna.check_mutation(HULK))
		say(pick(";RAAAAAAAARGH!", ";HNNNNNNNNNGGGGGGH!", ";GWAAAAAAAARRRHHH!", "NNNNNNNNGGGGGGGGHH!", ";AAAAAAARRRGH!" ), forced = "hulk")
		if(..(I, cuff_break = FAST_CUFFBREAK))
			dropItemToGround(I)
	else
		if(..())
			dropItemToGround(I)

/mob/living/carbon/human/clean_blood()
	var/mob/living/carbon/human/H = src
	if(H.gloves)
		if(H.gloves.clean_blood())
			H.update_inv_gloves()
	else
		..() // Clear the Blood_DNA list
		if(H.bloody_hands)
			H.bloody_hands = 0
			H.update_inv_gloves()
	update_icons()	//apply the now updated overlays to the mob

/mob/living/carbon/human/wash_cream()
	if(creamed) //clean both to prevent a rare bug
		cut_overlay(mutable_appearance('icons/effects/creampie.dmi', "creampie_snout"))
		cut_overlay(mutable_appearance('icons/effects/creampie.dmi', "creampie_human"))
		creamed = FALSE

//Turns a mob black, flashes a skeleton overlay
//Just like a cartoon!
/mob/living/carbon/human/proc/electrocution_animation(anim_duration)
	//Handle mutant parts if possible
	if(dna && dna.species)
		add_atom_colour("#000000", TEMPORARY_COLOUR_PRIORITY)
		var/static/mutable_appearance/electrocution_skeleton_anim
		if(!electrocution_skeleton_anim)
			electrocution_skeleton_anim = mutable_appearance(icon, "electrocuted_base")
			electrocution_skeleton_anim.appearance_flags |= RESET_COLOR|KEEP_APART
		add_overlay(electrocution_skeleton_anim)
		addtimer(CALLBACK(src, PROC_REF(end_electrocution_animation), electrocution_skeleton_anim), anim_duration)

	else //or just do a generic animation
		flick_overlay_view(image(icon,src,"electrocuted_generic",ABOVE_MOB_LAYER), src, anim_duration)

/mob/living/carbon/human/proc/end_electrocution_animation(mutable_appearance/MA)
	remove_atom_colour(TEMPORARY_COLOUR_PRIORITY, "#000000")
	cut_overlay(MA)

/mob/living/carbon/human/canUseTopic(atom/movable/M, be_close=FALSE, no_dextery=FALSE, no_tk=FALSE, check_resting = TRUE)
	if(incapacitated() || (check_resting && !CHECK_MOBILITY(src, MOBILITY_STAND)))
		to_chat(src, "<span class='warning'>You can't do that right now!</span>")
		return FALSE
	if(!Adjacent(M) && (M.loc != src))
		if((be_close == 0) || (!no_tk && (dna && dna.check_mutation(TK) && tkMaxRangeCheck(src, M))))
			return TRUE
		to_chat(src, "<span class='warning'>You are too far away!</span>")
		return FALSE
	return TRUE

/mob/living/carbon/human/resist_restraints()
	if(wear_suit && wear_suit.breakouttime)
		MarkResistTime()
		cuff_resist(wear_suit)
	else
		..()

/mob/living/carbon/human/replace_records_name(oldname,newname) // Only humans have records right now, move this up if changed.
	for(var/list/L in list(GLOB.data_core.general,GLOB.data_core.medical,GLOB.data_core.security,GLOB.data_core.locked))
		var/datum/data/record/R = find_record("name", oldname, L)
		if(R)
			R.fields["name"] = newname

/mob/living/carbon/human/get_total_tint()
	. = ..()
	if(glasses)
		. += glasses.tint

/mob/living/carbon/human/update_health_hud()
	if(!client || !hud_used)
		return
	if(dna.species.update_health_hud())
		return
	else
		if(hud_used.healths)
			var/health_amount = min(health, maxHealth - clamp(getStaminaLoss()-50, 0, 80))//CIT CHANGE - makes staminaloss have less of an impact on the health hud
			if(..(health_amount)) //not dead
				switch(hal_screwyhud)
					if(SCREWYHUD_CRIT)
						hud_used.healths.icon_state = "health6"
					if(SCREWYHUD_DEAD)
						hud_used.healths.icon_state = "health7"
					if(SCREWYHUD_HEALTHY)
						hud_used.healths.icon_state = "health0"
		if(hud_used.healthdoll)
			hud_used.healthdoll.cut_overlays()
			if(stat != DEAD)
				hud_used.healthdoll.icon_state = "healthdoll_OVERLAY"
				for(var/X in bodyparts)
					var/obj/item/bodypart/BP = X
					var/damage = BP.burn_dam + BP.brute_dam
					var/comparison = (BP.max_damage/5)
					var/icon_num = 0
					if(damage)
						icon_num = 1
					if(damage > (comparison))
						icon_num = 2
					if(damage > (comparison*2))
						icon_num = 3
					if(damage > (comparison*3))
						icon_num = 4
					if(damage > (comparison*4))
						icon_num = 5
					if(hal_screwyhud == SCREWYHUD_HEALTHY)
						icon_num = 0
					if(icon_num)
						hud_used.healthdoll.add_overlay(mutable_appearance('icons/mob/screen_gen.dmi', "[BP.body_zone][icon_num]"))
				for(var/t in get_missing_limbs()) //Missing limbs
					hud_used.healthdoll.add_overlay(mutable_appearance('icons/mob/screen_gen.dmi', "[t]6"))
				for(var/t in get_disabled_limbs()) //Disabled limbs
					hud_used.healthdoll.add_overlay(mutable_appearance('icons/mob/screen_gen.dmi', "[t]7"))
			else
				hud_used.healthdoll.icon_state = "healthdoll_DEAD"

		hud_used.staminas?.update_icon_state()
		hud_used.staminabuffer?.update_icon_state()

/mob/living/carbon/human/fully_heal(admin_revive = FALSE)
	if(admin_revive)
		regenerate_limbs()
		regenerate_organs()
	remove_all_embedded_objects()
	set_heartattack(FALSE)
	drunkenness = 0
	for(var/datum/mutation/human/HM in dna.mutations)
		if(HM.quality != POSITIVE)
			dna.remove_mutation(HM.name)
	if(get_blood(FALSE) < (BLOOD_VOLUME_NORMAL*blood_ratio))
		blood_volume = (BLOOD_VOLUME_NORMAL*blood_ratio)
	..()

/mob/living/carbon/human/check_weakness(obj/item/weapon, mob/living/attacker)
	. = ..()
	if (dna && dna.species)
		. += dna.species.check_weakness(weapon, attacker)

/mob/living/carbon/human/is_literate()
	return TRUE

/mob/living/carbon/human/update_gravity(has_gravity,override = 0)
	if(dna && dna.species) //prevents a runtime while a human is being monkeyfied
		override = dna.species.override_float
	..()

/mob/living/carbon/human/vomit(lost_nutrition = 10, blood = 0, stun = 1, distance = 0, message = 1, toxic = 0)
	if(isrobotic(src))
		return TRUE
	if(blood && dna?.species && (NOBLOOD in dna.species.species_traits))
		if(message)
			visible_message("<span class='warning'>[src] dry heaves!</span>", \
							"<span class='userdanger'>You try to throw up, but there's nothing in your stomach!</span>")
		if(stun)
			DefaultCombatKnockdown(200)
		return 1
	..()

/mob/living/carbon/human/vv_get_dropdown()
	. = ..()
	VV_DROPDOWN_OPTION("", "---------")
	VV_DROPDOWN_OPTION(VV_HK_COPY_OUTFIT, "Copy Outfit")
	VV_DROPDOWN_OPTION(VV_HK_MOD_QUIRKS, "Add/Remove Quirks")
	VV_DROPDOWN_OPTION(VV_HK_MAKE_MONKEY, "Make Monkey")
	VV_DROPDOWN_OPTION(VV_HK_MAKE_CYBORG, "Make Cyborg")
	VV_DROPDOWN_OPTION(VV_HK_MAKE_SLIME, "Make Slime")
	VV_DROPDOWN_OPTION(VV_HK_MAKE_ALIEN, "Make Alien")
	VV_DROPDOWN_OPTION(VV_HK_SET_SPECIES, "Set Species")
	VV_DROPDOWN_OPTION(VV_HK_PURRBATION, "Toggle Purrbation")

/mob/living/carbon/human/vv_do_topic(list/href_list)
	. = ..()
	if(href_list[VV_HK_COPY_OUTFIT])
		if(!check_rights(R_SPAWN))
			return
		copy_outfit()
	if(href_list[VV_HK_MOD_QUIRKS])
		if(!check_rights(R_SPAWN))
			return

		var/list/options = list("Clear"="Clear")
		for(var/x in subtypesof(/datum/quirk))
			var/datum/quirk/T = x
			var/qname = initial(T.name)
			options[has_quirk(T) ? "[qname] (Remove)" : "[qname] (Add)"] = T

		var/result = f13_ask_list(usr, "Choose quirk to add/remove", "Quirk Mod", options)
		if(result)
			if(result == "Clear")
				for(var/datum/quirk/q in roundstart_quirks)
					remove_quirk(q.type)
			else
				var/T = options[result]
				if(has_quirk(T))
					remove_quirk(T)
				else
					add_quirk(T,TRUE)
	if(href_list[VV_HK_MAKE_MONKEY])
		if(!check_rights(R_SPAWN))
			return
		if(f13_alert(usr, "Confirm mob type change?", "Transform", "Transform", "Cancel") != "Transform")
			return
		usr.client.holder.Topic("vv_override", list("monkeyone"=href_list[VV_HK_TARGET]))
	if(href_list[VV_HK_MAKE_CYBORG])
		if(!check_rights(R_SPAWN))
			return
		if(f13_alert(usr, "Confirm mob type change?", "Transform", "Transform", "Cancel") != "Transform")
			return
		usr.client.holder.Topic("vv_override", list("makerobot"=href_list[VV_HK_TARGET]))
	if(href_list[VV_HK_MAKE_ALIEN])
		if(!check_rights(R_SPAWN))
			return
		if(f13_alert(usr, "Confirm mob type change?", "Transform", "Transform", "Cancel") != "Transform")
			return
		usr.client.holder.Topic("vv_override", list("makealien"=href_list[VV_HK_TARGET]))
	if(href_list[VV_HK_MAKE_SLIME])
		if(!check_rights(R_SPAWN))
			return
		if(f13_alert(usr, "Confirm mob type change?", "Transform", "Transform", "Cancel") != "Transform")
			return
		usr.client.holder.Topic("vv_override", list("makeslime"=href_list[VV_HK_TARGET]))
	if(href_list[VV_HK_SET_SPECIES])
		if(!check_rights(R_SPAWN))
			return
		var/result = f13_ask_list(usr, "Please choose a new species", "Species", GLOB.species_list)
		if(result)
			var/newtype = GLOB.species_list[result]
			admin_ticket_log("[key_name_admin(usr)] has modified the bodyparts of [src] to [result]")
			set_species(newtype)
	if(href_list[VV_HK_PURRBATION])
		if(!check_rights(R_SPAWN))
			return
		if(!ishumanbasic(src))
			to_chat(usr, "This can only be done to the basic human species at the moment.")
			return
		var/success = purrbation_toggle(src)
		if(success)
			to_chat(usr, "Put [src] on purrbation.")
			log_admin("[key_name(usr)] has put [key_name(src)] on purrbation.")
			var/msg = "<span class='notice'>[key_name_admin(usr)] has put [key_name(src)] on purrbation.</span>"
			message_admins(msg)
			admin_ticket_log(src, msg)

		else
			to_chat(usr, "Removed [src] from purrbation.")
			log_admin("[key_name(usr)] has removed [key_name(src)] from purrbation.")
			var/msg = "<span class='notice'>[key_name_admin(usr)] has removed [key_name(src)] from purrbation.</span>"
			message_admins(msg)
			admin_ticket_log(src, msg)

/mob/living/carbon/human/MouseDrop_T(mob/living/target, mob/living/user)
	if(pulling == target && grab_state >= GRAB_AGGRESSIVE && stat == CONSCIOUS)
		//If they dragged themselves and we're currently aggressively grabbing them try to piggyback
		if(user == target && can_piggyback(target))
			piggyback(target)
			return
		//If you dragged them to you and you're aggressively grabbing try to fireman carry them
		else if(user != target)
			if(user.a_intent == INTENT_GRAB)
				fireman_carry(target)
				return
	. = ..()

//src is the user that will be carrying, target is the mob to be carried
/mob/living/carbon/human/proc/can_piggyback(mob/living/carbon/target)
	return (istype(target) && target.stat == CONSCIOUS)

/mob/living/carbon/human/proc/can_be_firemanned(mob/living/carbon/target)
	return (ishuman(target) && !CHECK_MOBILITY(target, MOBILITY_STAND))

/mob/living/carbon/human/proc/fireman_carry(mob/living/carbon/target)
	var/carrydelay = 50 //if you have latex you are faster at grabbing
	var/skills_space = "" //cobby told me to do this
	if(HAS_TRAIT(src, TRAIT_QUICKER_CARRY))
		carrydelay = 30
		skills_space = "expertly"
	else if(HAS_TRAIT(src, TRAIT_QUICK_CARRY))
		carrydelay = 40
		skills_space = "quickly"
	else if(HAS_TRAIT(src, TRAIT_SLOW_CARRY))
		carrydelay = 70
		skills_space = "clumsily"
	if(can_be_firemanned(target) && !incapacitated(FALSE, TRUE))
		visible_message("<span class='notice'>[src] starts [skills_space] lifting [target] onto their back..</span>",
		//Joe Medic starts quickly/expertly lifting Grey Tider onto their back..
		"<span class='notice'>[carrydelay < 35 ? "Using your gloves' nanochips, you" : "You"] [skills_space] start to lift [target] onto your back[carrydelay == 40 ? ", while assisted by the nanochips in your gloves.." : "..."]</span>")
		//(Using your gloves' nanochips, you/You) ( /quickly/expertly) start to lift Grey Tider onto your back(, while assisted by the nanochips in your gloves../...)
		if(do_after(src, carrydelay, TRUE, target))
			//Second check to make sure they're still valid to be carried
			if(can_be_firemanned(target) && !incapacitated(FALSE, TRUE))
				target.set_resting(FALSE, TRUE)
				buckle_mob(target, TRUE, TRUE, 90, 1, 0, TRUE)
				return
		visible_message("<span class='warning'>[src] fails to fireman carry [target]!")
	else
		if (ishuman(target))
			to_chat(src, "<span class='notice'>You can't fireman carry [target] while they're standing!</span>")
		else
			to_chat(src, "<span class='notice'>You can't seem to fireman carry that kind of species.</span>")

/mob/living/carbon/human/proc/piggyback(mob/living/carbon/target)
	if(can_piggyback(target))
		visible_message("<span class='notice'>[target] starts to climb onto [src]...</span>")
		if(do_after(target, 15, target = src, required_mobility_flags = MOBILITY_STAND))
			if(can_piggyback(target))
				if(target.incapacitated(FALSE, TRUE) || incapacitated(FALSE, TRUE))
					target.visible_message("<span class='warning'>[target] can't hang onto [src]!</span>")
					return
				buckle_mob(target, TRUE, TRUE, FALSE, 1, 2, FALSE)
		else
			visible_message("<span class='warning'>[target] fails to climb onto [src]!</span>")
	else
		to_chat(target, "<span class='warning'>You can't piggyback ride [src] right now!</span>")

/mob/living/carbon/human/buckle_mob(mob/living/target, force = FALSE, check_loc = TRUE, lying_buckle = FALSE, hands_needed = 0, target_hands_needed = 0, fireman = FALSE)
	if(!force)//humans are only meant to be ridden through piggybacking and special cases
		return
	if(!is_type_in_typecache(target, can_ride_typecache))
		target.visible_message("<span class='warning'>[target] really can't seem to mount [src]...</span>")
		return
	buckle_lying = lying_buckle
	var/datum/component/riding/human/riding_datum = LoadComponent(/datum/component/riding/human)
	if(target_hands_needed)
		riding_datum.ride_check_rider_restrained = TRUE
	if(buckled_mobs && ((target in buckled_mobs) || (buckled_mobs.len >= max_buckled_mobs)) || buckled)
		return
	var/equipped_hands_self
	var/equipped_hands_target
	if(hands_needed)
		equipped_hands_self = riding_datum.equip_buckle_inhands(src, hands_needed, target)
	if(target_hands_needed)
		equipped_hands_target = riding_datum.equip_buckle_inhands(target, target_hands_needed)

	if(hands_needed || target_hands_needed)
		if(hands_needed && !equipped_hands_self)
			src.visible_message("<span class='warning'>[src] can't get a grip on [target] because their hands are full!</span>",
				"<span class='warning'>You can't get a grip on [target] because your hands are full!</span>")
			return
		else if(target_hands_needed && !equipped_hands_target)
			target.visible_message("<span class='warning'>[target] can't get a grip on [src] because their hands are full!</span>",
				"<span class='warning'>You can't get a grip on [src] because your hands are full!</span>")
			return

	stop_pulling()
	riding_datum.handle_vehicle_layer()
	riding_datum.fireman_carrying = fireman
	. = ..(target, force, check_loc)

/mob/living/carbon/human/proc/is_shove_knockdown_blocked() //If you want to add more things that block shove knockdown, extend this
	for(var/obj/item/clothing/C in get_equipped_items()) //doesn't include pockets
		if(C.blocks_shove_knockdown)
			return TRUE
	return FALSE

/mob/living/carbon/human/updatehealth()
	. = ..()
	dna?.species.spec_updatehealth(src)
	if(HAS_TRAIT(src, TRAIT_IGNORESLOWDOWN))	//if we want to ignore slowdown from damage and equipment
		remove_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown)
		remove_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown_flying)
		return
	var/stambufferinfluence = (bufferedstam*(100/stambuffer))*0.2 //CIT CHANGE - makes stamina buffer influence movedelay
	if(!HAS_TRAIT(src, TRAIT_IGNOREDAMAGESLOWDOWN))	//if we want to ignore slowdown from damage, but not from equipment
		var/health_deficiency = ((maxHealth + stambufferinfluence) - health + (getStaminaLoss()*0.75))//CIT CHANGE - reduces the impact of staminaloss and makes stamina buffer influence it
		if(health_deficiency >= 40)
			add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown, TRUE, (health_deficiency-39) / 75)
			add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown_flying, TRUE, (health_deficiency-39) / 25)
		else
			remove_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown)
			remove_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown_flying)
	else
		remove_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown)
		remove_movespeed_modifier(/datum/movespeed_modifier/damage_slowdown_flying)


/mob/living/carbon/human/do_after_coefficent()
	. = ..()
	. *= physiology.do_after_speed

/mob/living/carbon/human/is_bleeding()
	if(NOBLOOD in dna.species.species_traits || bleedsuppress)
		return FALSE
	return ..()

/mob/living/carbon/human/get_total_bleed_rate()
	if(NOBLOOD in dna.species.species_traits)
		return FALSE
	return ..()

///Adjust the thirst level of a mob
/mob/living/carbon/human/proc/adjust_thirst(change, max = THIRST_LEVEL_FULL)
	var/min = 0
	if(!client || (client && (client.inactivity / 600 > 5))) // AFK people don't drop thirst below critical point.
		if(thirst >= THIRST_LEVEL_THIRSTY) // No gaming
			min = THIRST_LEVEL_THIRSTY
	thirst = clamp(thirst + change, min, max)

///Force set the mob thirst level
/mob/living/carbon/human/proc/set_thirst(change)
	thirst = max(0, change)

///Robots and species that don't process food have no use for water
/mob/living/carbon/human/proc/needs_hydration()
	if(HAS_TRAIT(src, TRAIT_NO_PROCESS_FOOD))
		return FALSE
	if(mob_biotypes & MOB_ROBOTIC)
		return FALSE
	return TRUE

///Nutrition including food still being digested, so a full stomach doesn't read as hunger
/mob/living/proc/get_effective_nutrition()
	. = nutrition
	if(!reagents || nutrition >= NUTRITION_LEVEL_FULL)
		return
	for(var/datum/reagent/consumable/C in reagents.reagent_list)
		if(C.metabolization_rate > 0)
			. += C.nutriment_factor * C.volume / C.metabolization_rate
	. = min(., NUTRITION_LEVEL_FULL - 1) //pending food only ends hunger, it never counts as being fat

///Queue water into the stomach; it absorbs into thirst over time
/mob/living/carbon/human/proc/add_stomach_water(amount)
	if(!needs_hydration())
		return
	stomach_water = clamp(stomach_water + amount, 0, HYDRATION_STOMACH_MAX * (dna?.species ? dna.species.stomach_water_mod : 1) * (HAS_TRAIT(src, TRAIT_WATER_WISE) ? HYDRATION_WATER_WISE_STOMACH_MULT : 1))

///Moves water from the stomach into thirst
/mob/living/carbon/human/proc/absorb_stomach_water()
	if(stomach_water <= 0)
		return
	var/absorbed = min(stomach_water, HYDRATION_ABSORB_RATE)
	stomach_water -= absorbed
	adjust_thirst(absorbed)

///Total multiplier applied to the basal thirst drain
/mob/living/carbon/human/proc/get_hydration_loss_multiplier()
	var/mult = dna?.species ? dna.species.thirst_rate_mod : 1
	if(client && world.time - client.last_move <= HYDRATION_ACTIVE_WINDOW)
		mult *= (m_intent == MOVE_INTENT_RUN) ? HYDRATION_MULT_RUNNING : HYDRATION_MULT_WALKING
	if(bodytemperature > HYDRATION_HOT_BODYTEMP)
		// Heat sensitivity (Heat Intolerant, Survivalist, etc.) scales only the extra heat loss
		mult *= 1 + (HYDRATION_MULT_HOT - 1) * physiology.heat_mod
	if(HAS_TRAIT(src, TRAIT_POWER_ARMOR))
		mult *= HYDRATION_MULT_POWER_ARMOR
	if(get_total_bleed_rate() > 0)
		mult *= HYDRATION_MULT_BLEEDING
	if(radiation > HYDRATION_RADIATION_THRESHOLD)
		mult *= HYDRATION_MULT_IRRADIATED
	if(drunkenness > HYDRATION_DRUNK_THRESHOLD)
		mult *= HYDRATION_MULT_DRUNK
	return mult

///Applies the lasting effects of drinking contaminated water. Rads are immediate, illness is a delayed roll
/mob/living/carbon/human/proc/apply_water_contamination(volume, rad_per_unit, pathogen_chance)
	if(!needs_hydration())
		return
	// Rad-immune species ignore the dose, except ghouls, who feed on it
	if(rad_per_unit > 0 && (!HAS_TRAIT(src, TRAIT_RADIMMUNE) || isghoul(src)))
		radiation += rad_per_unit * volume * get_special_rad_resist_multiplier()
	// Virus-immune species and those that can't vomit (ghouls, super mutants, androids) don't get sick
	if(pathogen_chance > 0 && !HAS_TRAIT(src, TRAIT_VIRUSIMMUNE) && !HAS_TRAIT(src, TRAIT_NOHUNGER))
		var/resistance = waterborne_resistance
		if(HAS_TRAIT(src, TRAIT_IRON_STOMACH))
			resistance *= HYDRATION_IRON_STOMACH_MULT
		if(HAS_TRAIT(src, TRAIT_DELICATE_STOMACH))
			resistance *= HYDRATION_DELICATE_STOMACH_MULT
		resistance *= clamp(1 - (special_e - SPECIAL_DEFAULT_ATTR_VALUE) * HYDRATION_ENDURANCE_STEP, 0.6, 1.4)
		waterborne_load += volume * pathogen_chance * HYDRATION_LOAD_SCALE * resistance

///Decays the contamination load each tick and applies the symptoms it causes: queasiness first, then illness
/mob/living/carbon/human/proc/process_waterborne_load()
	if(waterborne_load <= 0)
		return
	var/decay = HYDRATION_LOAD_DECAY
	if(resting || IsSleeping())
		decay *= HYDRATION_REST_DECAY_MULT
	waterborne_load = max(waterborne_load - decay, 0)
	if(waterborne_load >= HYDRATION_LOAD_SICK && !waterborne_ill)
		waterborne_ill = TRUE
		to_chat(src, span_warning("Your gut lurches. All that dirty water is catching up with you."))
		addtimer(CALLBACK(src, .proc/waterborne_illness, HYDRATION_ILLNESS_EPISODES), rand(HYDRATION_ILLNESS_DELAY_MIN, HYDRATION_ILLNESS_DELAY_MAX))
	else if(waterborne_load >= HYDRATION_LOAD_QUEASY)
		if(!waterborne_queasy)
			waterborne_queasy = TRUE
			to_chat(src, span_warning("Your stomach feels uneasy. Maybe go easy on the dirty water."))
			SEND_SIGNAL(src, COMSIG_ADD_MOOD_EVENT, "waterborne_queasy", /datum/mood_event/queasy)
	else if(waterborne_queasy)
		waterborne_queasy = FALSE
		SEND_SIGNAL(src, COMSIG_CLEAR_MOOD_EVENT, "waterborne_queasy")

///Removes contamination load. With cure, also ends an active illness (pending vomiting episodes stop)
/mob/living/proc/treat_waterborne(amount, cure = FALSE)
	return

/mob/living/carbon/human/treat_waterborne(amount, cure = FALSE)
	if(waterborne_load > 0)
		waterborne_load = max(waterborne_load - amount, 0)
	if(cure && waterborne_ill)
		waterborne_ill = FALSE
		to_chat(src, span_notice("The cramping in your gut eases off. The medicine is working."))
	if(waterborne_load < HYDRATION_LOAD_QUEASY && waterborne_queasy)
		waterborne_queasy = FALSE
		SEND_SIGNAL(src, COMSIG_CLEAR_MOOD_EVENT, "waterborne_queasy")

///Vomiting episodes that drain hydration. Self-limiting, so it is always survivable
/mob/living/carbon/human/proc/waterborne_illness(episodes)
	if(QDELETED(src) || stat == DEAD || !waterborne_ill)
		waterborne_ill = FALSE
		return
	to_chat(src, span_warning("Your stomach cramps and churns. Too much dirty or spoiled drink has finally got to you."))
	vomit(10, FALSE, FALSE, 1, FALSE)
	stomach_water = 0
	adjust_thirst(-HYDRATION_ILLNESS_LOSS)
	adjustToxLoss(HYDRATION_ILLNESS_TOX)
	if(episodes > 1)
		addtimer(CALLBACK(src, .proc/waterborne_illness, episodes - 1), HYDRATION_ILLNESS_EPISODE_INTERVAL)
	else
		waterborne_ill = FALSE
		waterborne_load = min(waterborne_load, HYDRATION_LOAD_AFTER_ILLNESS)
		to_chat(src, span_notice("The cramping finally passes."))

/mob/living/carbon/human/species
	var/race = null

/mob/living/carbon/human/species/Initialize()
	. = ..()
	set_species(race)

/mob/living/carbon/human/species/abductor
	race = /datum/species/abductor

/mob/living/carbon/human/species/android
	race = /datum/species/android

/mob/living/carbon/human/species/angel
	race = /datum/species/angel

/mob/living/carbon/human/species/corporate
	race = /datum/species/corporate

/mob/living/carbon/human/species/dullahan
	race = /datum/species/dullahan

/mob/living/carbon/human/species/felinid
	race = /datum/species/human/felinid

/mob/living/carbon/human/species/fly
	race = /datum/species/fly

/mob/living/carbon/human/species/golem
	race = /datum/species/golem

/mob/living/carbon/human/species/golem/random
	race = /datum/species/golem/random

/mob/living/carbon/human/species/golem/adamantine
	race = /datum/species/golem/adamantine

/mob/living/carbon/human/species/golem/plasma
	race = /datum/species/golem/plasma

/mob/living/carbon/human/species/golem/diamond
	race = /datum/species/golem/diamond

/mob/living/carbon/human/species/golem/gold
	race = /datum/species/golem/gold

/mob/living/carbon/human/species/golem/silver
	race = /datum/species/golem/silver

/mob/living/carbon/human/species/golem/plasteel
	race = /datum/species/golem/plasteel

/mob/living/carbon/human/species/golem/titanium
	race = /datum/species/golem/titanium

/mob/living/carbon/human/species/golem/plastitanium
	race = /datum/species/golem/plastitanium

/mob/living/carbon/human/species/golem/alien_alloy
	race = /datum/species/golem/alloy

/mob/living/carbon/human/species/golem/wood
	race = /datum/species/golem/wood

/mob/living/carbon/human/species/golem/uranium
	race = /datum/species/golem/uranium

/mob/living/carbon/human/species/golem/sand
	race = /datum/species/golem/sand

/mob/living/carbon/human/species/golem/glass
	race = /datum/species/golem/glass

/mob/living/carbon/human/species/golem/bluespace
	race = /datum/species/golem/bluespace

/mob/living/carbon/human/species/golem/blood_cult
	race = /datum/species/golem/runic

/mob/living/carbon/human/species/golem/cloth
	race = /datum/species/golem/cloth

/mob/living/carbon/human/species/golem/plastic
	race = /datum/species/golem/plastic

/mob/living/carbon/human/species/golem/bronze
	race = /datum/species/golem/bronze

/mob/living/carbon/human/species/golem/cardboard
	race = /datum/species/golem/cardboard

/mob/living/carbon/human/species/golem/leather
	race = /datum/species/golem/leather

/mob/living/carbon/human/species/golem/bone
	race = /datum/species/golem/bone

/mob/living/carbon/human/species/golem/durathread
	race = /datum/species/golem/durathread

/mob/living/carbon/human/species/golem/clockwork
	race = /datum/species/golem/clockwork

/mob/living/carbon/human/species/golem/clockwork/no_scrap
	race = /datum/species/golem/clockwork/no_scrap

/mob/living/carbon/human/species/jelly
	race = /datum/species/jelly

/mob/living/carbon/human/species/jelly/slime
	race = /datum/species/jelly/slime

/mob/living/carbon/human/species/jelly/stargazer
	race = /datum/species/jelly/stargazer

/mob/living/carbon/human/species/jelly/luminescent
	race = /datum/species/jelly/luminescent

/mob/living/carbon/human/species/lizard
	race = /datum/species/lizard

/mob/living/carbon/human/species/ethereal
	race = /datum/species/ethereal

/mob/living/carbon/human/species/lizard/ashwalker
	race = /datum/species/lizard/ashwalker

/mob/living/carbon/human/species/insect
	race = /datum/species/insect

/mob/living/carbon/human/species/mush
	race = /datum/species/mush

/mob/living/carbon/human/species/plasma
	race = /datum/species/plasmaman

/mob/living/carbon/human/species/pod
	race = /datum/species/pod

/mob/living/carbon/human/species/shadow
	race = /datum/species/shadow

/mob/living/carbon/human/species/shadow/nightmare
	race = /datum/species/shadow/nightmare

/mob/living/carbon/human/species/skeleton
	race = /datum/species/skeleton

/mob/living/carbon/human/species/synth
	race = /datum/species/synth

/mob/living/carbon/human/species/synth/military
	race = /datum/species/synth/military

/mob/living/carbon/human/species/vampire
	race = /datum/species/vampire

/mob/living/carbon/human/species/zombie
	race = /datum/species/zombie

/mob/living/carbon/human/species/zombie/infectious
	race = /datum/species/zombie/infectious

/mob/living/carbon/human/species/zombie/krokodil_addict
	race = /datum/species/krokodil_addict

/mob/living/carbon/human/species/mammal
	race = /datum/species/mammal

/mob/living/carbon/human/species/insect
	race = /datum/species/insect

/mob/living/carbon/human/species/xeno
	race = /datum/species/xeno

/mob/living/carbon/human/species/ipc
	race = /datum/species/synthfurry/ipc

/mob/living/carbon/human/species/roundstartslime
	race = /datum/species/jelly/roundstartslime

/mob/living/carbon/human/species/ghoul
	race = /datum/species/ghoul

///mob/living/carbon/human/species/ghoul/glowing //might not actually be correct but it's okay because it's disabled :)
//	race = /datum/species/ghoul/glowing

/mob/living/carbon/human/species/smutant
	race = /datum/species/smutant

/mob/living/carbon/human/species/c27
	race = /datum/species/c27

/mob/living/carbon/human/dump_harddel_info()
	return "mob name: [real_name]"


// ==================== Merged from fallout (code\modules\fallout\code\modules\mob\living\carbon\human\human.dm) ====================
/mob/living/proc/resist_embedded()
	return

/mob/living/carbon/human/resist_embedded()
	if(handcuffed || (wear_suit && wear_suit.breakouttime))
		return
	if(CHECK_MOBILITY(src, MOBILITY_USE))
		for(var/obj/item/bodypart/L in bodyparts)
			if(istype(L) && L.embedded_objects.len)
				for(var/obj/item/I in L.embedded_objects)
					if(istype(I) && I.w_class >= WEIGHT_CLASS_NORMAL)	//minimum weight class to insta-ripout via resist
						remove_embedded_unsafe(L, I, src, 1)	//forcefully call the remove embedded unsafe proc but with extra pain multiplier. if you want to remove it less painfully, examine and remove it carefully.
						return TRUE //Hands are occupied

/mob/living/carbon/human/proc/remove_embedded_unsafe(obj/item/bodypart/L, obj/item/I, mob/user, painmul = 1)
	if(!I || !L || I.loc != src || !(I in L.embedded_objects))
		return
	L.embedded_objects -= I
	L.receive_damage(I.embedding["remove_pain_mult"]*I.w_class*painmul)//It hurts to rip it out, get surgery you dingus. And if you're ripping it out quickly via resist, it's gonna hurt even more
	I.forceMove(get_turf(src))
	I.unembedded()
	user.put_in_hands(I)
	user.emote("scream")
	user.visible_message("%SELF_NAME% rips [I] out of [user.p_their()] [L.name]!",span_notice("You remove [I] from your [L.name]."), visible_message_flags = ANONYMIZE_NAMES)
	if(!has_embedded_objects())
		clear_alert("embeddedobject")
		SEND_SIGNAL(user, COMSIG_CLEAR_MOOD_EVENT, "embedded")
