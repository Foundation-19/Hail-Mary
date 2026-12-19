/mob/living/carbon/human/examine(mob/user)
//this is very slightly better than it was because you can use it more places. still can't do \his[src] though.
	var/t_He = p_they(TRUE)
	var/t_His = p_their(TRUE)
	var/t_his = p_their()
	var/t_him = p_them()
	var/t_has = p_have()
	var/t_is = p_are()
	var/obscure_name

	if(isliving(user))
		var/mob/living/L = user
		if(HAS_TRAIT(L, TRAIT_PROSOPAGNOSIA))
			obscure_name = TRUE

	//Strangers only ever see the job id on your badge (or "Wastelander" if you have none), regardless of
	//whether your actual face is visible - until the viewer has specifically remembered your face before.
	var/display_name
	if(obscure_name)
		display_name = "Unknown"
	else if(isliving(user) && user != src)
		var/mob/living/viewer = user
		var/remembered_name = viewer.knows_face(src)
		display_name = remembered_name ? remembered_name : "<a href='?src=[REF(viewer)];remember_face=[REF(src)]'>[get_identity_tag()]</a>"
	else
		display_name = name

	. = list("<span class='info'>*---------*\nThis is <EM>[display_name]</EM>!")

	if (profilePicture)
		var/rsc_name = show_profile_picture(user.client, profilePicture, "[REF(src)]", profilePictureRevision)
		if(rsc_name)
			. += "<a href='?src=[REF(src)];enlargeImage=1'><img src='[rsc_name]' width='125' height='auto' max-height='300'></a>"


	var/vampDesc = ReturnVampExamine(user) // Vamps recognize the names of other vamps.
	var/vassDesc = ReturnVassalExamine(user) // Vassals recognize each other's marks.
	if (vampDesc != "") // If we don't do it this way, we add a blank space to the string...something to do with this -->  . += ""
		. += vampDesc
	if (vassDesc != "")
		. += vassDesc

	var/list/obscured = check_obscured_slots()
	var/skipface = (wear_mask && (wear_mask.flags_inv & HIDEFACE)) || (head && (head.flags_inv & HIDEFACE))

	if(skipface || get_visible_name() == "Unknown")
		. += "You can't make out what species they are."
	else
		. += "[t_He] [t_is] a [dna.custom_species ? dna.custom_species : dna.species.name]!"

	//uniform
	if(w_uniform && !(SLOT_W_UNIFORM in obscured))
		//accessory
		var/accessory_msg
		if(istype(w_uniform, /obj/item/clothing/under))
			var/obj/item/clothing/under/U = w_uniform
			if(U.attached_accessory && !(U.attached_accessory.flags_inv & HIDEACCESSORY) && !(U.flags_inv & HIDEACCESSORY))
				accessory_msg += " with [icon2html(U.attached_accessory, user)] \a [U.attached_accessory]"

		. += "[t_He] [t_is] wearing [w_uniform.get_examine_string(user)][accessory_msg]."
	//head
	if(head)
		. += "[t_He] [t_is] wearing [head.get_examine_string(user)] on [t_his] head."
	//suit/armor
	if(wear_suit)
		. += "[t_He] [t_is] wearing [wear_suit.get_examine_string(user)]."
		//suit/armor storage
		if(s_store && !(SLOT_S_STORE in obscured))
			. += "[t_He] [t_is] carrying [s_store.get_examine_string(user)] on [t_his] [wear_suit.name]."
	//back
	if(back)
		. += "[t_He] [t_has] [back.get_examine_string(user)] on [t_his] back."

	//Hands
	for(var/obj/item/I in held_items)
		if(!(I.item_flags & ABSTRACT))
			. += "[t_He] [t_is] holding [I.get_examine_string(user)] in [t_his] [get_held_index_name(get_held_index_of_item(I))]."

	//gloves
	if(gloves && !(SLOT_GLOVES in obscured))
		. += "[t_He] [t_has] [gloves.get_examine_string(user)] on [t_his] hands."
	else if(length(blood_DNA))
		var/hand_number = get_num_arms(FALSE)
		if(hand_number)
			. += span_warning("[t_He] [t_has] [hand_number > 1 ? "" : "a"] blood-stained hand[hand_number > 1 ? "s" : ""]!")

	//handcuffed?
	if(handcuffed)
		if(istype(handcuffed, /obj/item/restraints/handcuffs/cable))
			. += span_warning("[t_He] [t_is] [icon2html(handcuffed, user)] restrained with cable!")
		else
			. += span_warning("[t_He] [t_is] [icon2html(handcuffed, user)] handcuffed!")

	//belt
	if(belt)
		. += "[t_He] [t_has] [belt.get_examine_string(user)] about [t_his] waist."

	//shoes
	if(shoes && !(SLOT_SHOES in obscured))
		. += "[t_He] [t_is] wearing [shoes.get_examine_string(user)] on [t_his] feet."

	//mask
	if(wear_mask && !(SLOT_WEAR_MASK in obscured))
		. += "[t_He] [t_has] [wear_mask.get_examine_string(user)] on [t_his] face."

	if(wear_neck && !(SLOT_NECK in obscured))
		. += "[t_He] [t_is] wearing [wear_neck.get_examine_string(user)]"

	//eyes
	if(!(SLOT_GLASSES in obscured))
		if(glasses)
			. += "[t_He] [t_has] [glasses.get_examine_string(user)] covering [t_his] eyes."
		else if((left_eye_color == BLOODCULT_EYE || right_eye_color == BLOODCULT_EYE) && iscultist(src) && HAS_TRAIT(src, TRAIT_CULT_EYES))
			. += "<span class='warning'><B>[t_His] eyes are glowing an unnatural red!</B></span>"
		else if(HAS_TRAIT(src, TRAIT_HIJACKER))
			var/obj/item/implant/hijack/H = user.getImplant(/obj/item/implant/hijack)
			if (H && !H.stealthmode && H.toggled)
				. += "<b><font color=orange>[t_His] eyes are flickering a bright yellow!</font></b>"
		else if(is_brainwashed(src)) //FO13 Change
			. += "<b><font color=red>[t_His] eyes have a far away and dazed look to them.</font></b>"

	//ears
	if(ears && !(SLOT_EARS in obscured))
		. += "[t_He] [t_has] [ears.get_examine_string(user)] on [t_his] ears."

	//ID
	if(wear_id)
		. += "[t_He] [t_is] wearing [wear_id.get_examine_string(user, indirect = TRUE)]."

	//Status effects
	var/effects_exam = status_effect_examines()
	if(!isnull(effects_exam))
		. += effects_exam


	//Jitters
	switch(jitteriness)
		if(300 to INFINITY)
			. += "<span class='warning'><B>[t_He] [t_is] convulsing violently!</B></span>"
		if(200 to 300)
			. += span_warning("[t_He] [t_is] extremely jittery.")
		if(100 to 200)
			. += span_warning("[t_He] [t_is] twitching ever so slightly.")

	var/appears_dead = 0
	if(stat == DEAD || (HAS_TRAIT(src, TRAIT_FAKEDEATH)))
		appears_dead = 1
		if(suiciding)
			. += span_warning("[t_He] appear[p_s()] to have committed suicide... there is no hope of recovery.")
		if(hellbound)
			. += span_warning("[t_His] soul seems to have been ripped out of [t_his] body.  Revival is impossible.")
		var/mob/dead/observer/ghost = get_ghost(TRUE, TRUE)
		if(key || !getorgan(/obj/item/organ/brain) || ghost?.can_reenter_corpse)
			. += span_deadsay("[t_He] [t_is] limp and unresponsive; there are no signs of life...")
		else
			. += span_deadsay("[t_He] [t_is] limp and unresponsive; there are no signs of life and [t_his] soul has departed...")

	if(get_bodypart(BODY_ZONE_HEAD) && !getorgan(/obj/item/organ/brain))
		. += span_deadsay("It appears that [t_his] brain is missing...")

	var/temp = getBruteLoss() //no need to calculate each of these twice

	var/list/msg = list()

	var/list/missing = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	var/list/disabled = list()
	for(var/X in bodyparts)
		var/obj/item/bodypart/BP = X
		if(BP.disabled)
			disabled += BP
		missing -= BP.body_zone
		for(var/obj/item/I in BP.embedded_objects)
			if(I.isEmbedHarmless())
				msg += "<B>[t_He] [t_has] \a [icon2html(I, user)] [I] stuck to [t_his] [BP.name]!</B>\n"
			else
				msg += "<B>[t_He] [t_has] \a [icon2html(I, user)] [I] embedded in [t_his] [BP.name]!</B>\n"
		for(var/i in BP.wounds)
			var/datum/wound/iter_wound = i
			msg += "[iter_wound.get_examine_description(user)]\n"
		switch(BP.bleed_dam)
			if(WOUND_BLEED_CLOSE_THRESHOLD to WOUND_BLEED_MODERATE_THRESHOLD)
				msg += "[t_His] [BP.name] looks a bit cut up!\n"
			if(WOUND_BLEED_MODERATE_THRESHOLD to WOUND_BLEED_SEVERE_THRESHOLD)
				msg += "<B>[t_His] [BP.name] looks torn up!</B>\n"
			if(WOUND_BLEED_SEVERE_THRESHOLD to WOUND_BLEED_CRITICAL_THRESHOLD)
				msg += "<B>[t_His] [BP.name] looks absolutely mangled!</B>\n"
			if(WOUND_BLEED_CRITICAL_THRESHOLD to INFINITY)
				msg += "<B>[t_His] [BP.name] looks like it'd been chewed on by a deathclaw!</B>\n"

		var/has_bleed_wounds = is_bleeding()
		if(istype(BP.current_gauze, /obj/item/stack/medical/gauze))
			msg += "[t_His] [BP.name] is coated with "
			var/bandaid_max_time = initial(BP.current_gauze.covering_lifespan)
			var/bandaid_time = BP.get_covering_timeleft(COVERING_BANDAGE, COVERING_TIME_TRUE)
			var/bandaid_full = bandaid_max_time * BANDAGE_GOODLIFE_DURATION
			var/bandaid_mid = bandaid_max_time * BANDAGE_MIDLIFE_DURATION
			var/bandaid_low = bandaid_max_time * BANDAGE_ENDLIFE_DURATION
			// how much life we have left in these bandages
			if(bandaid_time >= bandaid_full)
				msg += "fresh "
			if(bandaid_time >= bandaid_mid && bandaid_time < bandaid_full)
				msg += "slightly worn "
			if(bandaid_time >= bandaid_low && bandaid_time <= bandaid_mid)
				msg += "badly worn "
			if(bandaid_time < bandaid_low)
				msg += "nearly ruined "
			msg += "[BP.current_gauze.name]"
			if(has_bleed_wounds)
				msg += span_warning(" covering a bleeding wound!\n")
			else
				msg += "!\n"

		if(istype(BP.current_suture, /obj/item/stack/medical/suture))
			msg += "[t_His] [BP.name] is stitched up with "
			var/bandaid_max_time = initial(BP.current_suture.covering_lifespan)
			var/bandaid_time = BP.get_covering_timeleft(COVERING_SUTURE, COVERING_TIME_TRUE)
			var/bandaid_full = bandaid_max_time * SUTURE_GOODLIFE_DURATION
			var/bandaid_mid = bandaid_max_time * SUTURE_MIDLIFE_DURATION
			var/bandaid_low = bandaid_max_time * SUTURE_ENDLIFE_DURATION
			// how much life we have left in these bandages
			if(bandaid_time >= bandaid_full)
				msg += "sturdy "
			if(bandaid_time >= bandaid_mid && bandaid_time < bandaid_full)
				msg += "slightly frayed "
			if(bandaid_time >= bandaid_low && bandaid_time <= bandaid_mid)
				msg += "badly frayed "
			if(bandaid_time < bandaid_low)
				msg += "nearly popped "
			msg += "[BP.current_suture.name]"
			if(has_bleed_wounds)
				msg += span_warning(" covering a bleeding wound!\n")
			else
				msg += "!\n"

	for(var/X in disabled)
		var/obj/item/bodypart/BP = X
		var/damage_text
		if(BP.is_disabled() != BODYPART_DISABLED_WOUND) // skip if it's disabled by a wound (cuz we'll be able to see the bone sticking out!)
			if(!(BP.get_damage(include_stamina = FALSE) >= BP.max_damage)) //we don't care if it's stamcritted
				damage_text = "limp and lifeless"
			else
				damage_text = (BP.brute_dam >= BP.burn_dam) ? BP.heavy_brute_msg : BP.heavy_burn_msg
			msg += "<B>[capitalize(t_his)] [BP.name] is [damage_text]!</B>\n"
	//stores missing limbs
	var/l_limbs_missing = 0
	var/r_limbs_missing = 0
	for(var/t in missing)
		if(t==BODY_ZONE_HEAD)
			msg += "<span class='deadsay'><B>[t_His] [parse_zone(t)] is missing!</B></span>\n"
			continue
		if(t == BODY_ZONE_L_ARM || t == BODY_ZONE_L_LEG)
			l_limbs_missing++
		else if(t == BODY_ZONE_R_ARM || t == BODY_ZONE_R_LEG)
			r_limbs_missing++

		msg += "<B>[capitalize(t_his)] [parse_zone(t)] is missing!</B>\n"

	if(l_limbs_missing >= 2 && r_limbs_missing == 0)
		msg += "[t_He] look[p_s()] all right now.\n"
	else if(l_limbs_missing == 0 && r_limbs_missing >= 2)
		msg += "[t_He] really keeps to the left.\n"
	else if(l_limbs_missing >= 2 && r_limbs_missing >= 2)
		msg += "[t_He] [p_do()]n't seem all there.\n"

	if(!(user == src && src.hal_screwyhud == SCREWYHUD_HEALTHY)) //fake healthy
		if(temp)
			if(temp < 25)
				msg += "[t_He] [t_has] minor bruising.\n"
			else if(temp < 50)
				msg += "[t_He] [t_has] <b>moderate</b> bruising!\n"
			else if(temp < 180)
				msg += "<B>[t_He] [t_has] severe bruising!</B>\n"
			else
				msg += "<B>[t_He] [t_has] extreme bruising!</B>\n"

		temp = getFireLoss()
		if(temp)
			if(temp < 25)
				msg += "[t_He] [t_has] minor burns.\n"
			else if(temp < 50)
				msg += "[t_He] [t_has] <b>moderate</b> burns!\n"
			else if(temp < 180)
				msg += "<B>[t_He] [t_has] severe burns!</B>\n"
			else
				msg += "<B>[t_He] [t_has] extreme burns!</B>\n"

		temp = getCloneLoss()
		if(temp)
			if(temp < 25)
				msg += "[t_He] [t_has] minor cellular damage.\n"
			else if(temp < 50)
				msg += "[t_He] [t_has] <b>moderate</b> cellular damage!\n"
			else if(temp < 180)
				msg += "<b>[t_He] [t_has] severe cellular damage!</b>\n"
			else
				msg += "<b>[t_He] [t_has] extreme cellular damage!</b>\n"



	if(fire_stacks > 0)
		msg += "[t_He] [t_is] covered in something flammable.\n"
	if(fire_stacks < 0)
		msg += "[t_He] look[p_s()] a little soaked.\n"


	if(pulledby && pulledby.grab_state)
		msg += "[t_He] [t_is] restrained by [pulledby]'s grip.\n"

	if(nutrition < NUTRITION_LEVEL_STARVING - 50)
		msg += "[t_He] [t_is] severely malnourished.\n"
	else if(nutrition >= NUTRITION_LEVEL_FAT)
		if(user.nutrition < NUTRITION_LEVEL_STARVING - 50)
			msg += "[t_He] [t_is] plump and delicious looking - Like a fat little piggy. A tasty piggy.\n"
		else
			msg += "[t_He] [t_is] quite chubby.\n"
	switch(disgust)
		if(DISGUST_LEVEL_GROSS to DISGUST_LEVEL_VERYGROSS)
			msg += "[t_He] look[p_s()] a bit grossed out.\n"
		if(DISGUST_LEVEL_VERYGROSS to DISGUST_LEVEL_DISGUSTED)
			msg += "[t_He] look[p_s()] really grossed out.\n"
		if(DISGUST_LEVEL_DISGUSTED to INFINITY)
			msg += "[t_He] look[p_s()] extremely disgusted.\n"

	if(thirst < THIRST_LEVEL_THIRSTY - 50)
		msg += "[t_He] [t_is] severely dehydrated.\n"

	var/apparent_blood_volume = blood_volume
	if(dna?.species?.use_skintones && skin_tone == "albino")
		apparent_blood_volume -= 300 // enough to knock you down one tier
	switch(apparent_blood_volume)
		if(BLOOD_VOLUME_SYMPTOMS_ANNOYING to BLOOD_VOLUME_SYMPTOMS_WARN)
			msg += "[t_He] [t_has] pale skin.\n"
		if(BLOOD_VOLUME_SYMPTOMS_DEBILITATING to BLOOD_VOLUME_SYMPTOMS_ANNOYING)
			msg += "<b>[t_He] look[p_s()] like pale death.</b>\n"
		if(-INFINITY to BLOOD_VOLUME_SYMPTOMS_DEBILITATING)
			msg += "<span class='deadsay'><b>[t_He] resemble[p_s()] a crushed, empty juice pouch.</b></span>\n"

	if(bleedsuppress)
		msg += "[t_He] [t_is] embued with a power that defies bleeding.\n" // only statues and highlander sword can cause this so whatever
	else if(is_bleeding())
		var/list/obj/item/bodypart/bleeding_limbs = list()

		for(var/i in bodyparts)
			var/obj/item/bodypart/BP = i
			if(BP.get_bleed_rate(FALSE))
				bleeding_limbs += "[BP.name]"

		//var/num_bleeds = LAZYLEN(bleeding_limbs)
		var/list/bleed_text
		if(appears_dead)
			bleed_text = list("<span class='deadsay'><B>Blood is visible in [t_his] open ")
		else
			bleed_text = list("<B>[t_He] [t_is] bleeding from [t_his] ")
		bleed_text += english_list(bleeding_limbs)
		/* switch(num_bleeds)
			if(1 to 2)
				bleed_text += " [bleeding_limbs[1].name][num_bleeds == 2 ? " and [bleeding_limbs[2].name]" : ""]"
			if(3 to INFINITY)
				for(var/i in 1 to (num_bleeds - 1))
					var/obj/item/bodypart/BP = bleeding_limbs[i]
					bleed_text += " [BP.name],"
				bleed_text += " and [bleeding_limbs[num_bleeds].name]" */


		if(appears_dead)
			bleed_text += ", but it has pooled and is not flowing.</span></B>\n"
		else
			if(reagents.has_reagent(/datum/reagent/toxin/heparin))
				bleed_text += " incredibly quickly"

			bleed_text += "!</B>\n"
		msg += bleed_text.Join()

	if(reagents.has_reagent(/datum/reagent/teslium))
		msg += "[t_He] [t_is] emitting a gentle blue glow!\n"

	if(islist(stun_absorption))
		for(var/i in stun_absorption)
			if(stun_absorption[i]["end_time"] > world.time && stun_absorption[i]["examine_message"])
				msg += "[t_He] [t_is][stun_absorption[i]["examine_message"]]\n"

	if(drunkenness && !skipface && !appears_dead) //Drunkenness
		switch(drunkenness)
			if(11 to 21)
				msg += "[t_He] [t_is] slightly flushed.\n"
			if(21.01 to 41) //.01s are used in case drunkenness ends up to be a small decimal
				msg += "[t_He] [t_is] flushed.\n"
			if(41.01 to 51)
				msg += "[t_He] [t_is] quite flushed and [t_his] breath smells of alcohol.\n"
			if(51.01 to 61)
				msg += "[t_He] [t_is] very flushed and [t_his] movements jerky, with breath reeking of alcohol.\n"
			if(61.01 to 91)
				msg += "[t_He] look[p_s()] like a drunken mess.\n"
			if(91.01 to INFINITY)
				msg += "[t_He] [t_is] a shitfaced, slobbering wreck.\n"

	if(isliving(user))
		var/mob/living/L = user
		if(src != user && HAS_TRAIT(L, TRAIT_EMPATH) && !appears_dead)
			if (a_intent != INTENT_HELP)
				msg += "[t_He] seem[p_s()] to be on guard.\n"
			if (getOxyLoss() >= 10)
				msg += "[t_He] seem[p_s()] winded.\n"
			if (getToxLoss() >= 10)
				msg += "[t_He] seem[p_s()] sickly.\n"
			var/datum/component/mood/mood = GetComponent(/datum/component/mood)
			if(mood.sanity <= SANITY_DISTURBED)
				msg += "[t_He] seem[p_s()] distressed.\n"
				SEND_SIGNAL(user, COMSIG_ADD_MOOD_EVENT, "empath", /datum/mood_event/sad_empath, src)
			if(mood.shown_mood >= 6) //So roundstart people aren't all "happy" and that antags don't show their true happiness.
				msg += "[t_He] seem[p_s()] to have had something nice happen to them recently.\n"
				SEND_SIGNAL(user, COMSIG_ADD_MOOD_EVENT, "empathH", /datum/mood_event/happy_empath, src)
			if (HAS_TRAIT(src, TRAIT_BLIND))
				msg += "[t_He] appear[p_s()] to be staring off into space.\n"
			if (HAS_TRAIT(src, TRAIT_DEAF))
				msg += "[t_He] appear[p_s()] to not be responding to noises.\n"


	if(!appears_dead)
		if(stat == UNCONSCIOUS)
			msg += "[t_He] [t_is]n't responding to anything around [t_him] and seem[p_s()] to be asleep.\n"
		else
			if(HAS_TRAIT(src, TRAIT_DUMB))
				msg += "[t_He] [t_has] a stupid expression on [t_his] face.\n"
			if(InCritical())
				msg += "[t_He] [t_is] barely conscious.\n"
		if(getorgan(/obj/item/organ/brain) && !(living_flags & HIDE_OFFLINE_INDICATOR))
			if(!key)
				msg += span_deadsay("[t_He] [t_is] totally catatonic. The stresses of the Wasteland must have been too much for [t_him]. Any recovery is unlikely.")
			else if(!client)
				msg += "[t_He] [t_has] a blank, absent-minded stare and appears completely unresponsive to anything. [t_He] may snap out of it soon.\n"
			if(client && ((client.inactivity / 10) / 60 > 10)) //10 Minutes
				msg += "\[Inactive for [round((client.inactivity/10)/60)] minutes\]"
			if(disconnect_time)
				msg += "\[Disconnected/ghosted [round(((world.realtime - disconnect_time)/10)/60)] minutes ago\]"

		if(digitalcamo)
			msg += "[t_He] [t_is] moving [t_his] body in an unnatural and blatantly inhuman manner.\n"

	var/scar_severity = 0
	for(var/i in all_scars)
		var/datum/scar/S = i
		if(S.is_visible(user))
			scar_severity += S.severity

	switch(scar_severity)
		if(1 to 2)
			msg += span_smallnoticeital("[t_He] [t_has] visible scarring, you can look again to take a closer look...")
		if(3 to 4)
			msg += "<span class='notice'><i>[t_He] [t_has] several bad scars, you can look again to take a closer look...</i></span>\n"
		if(5 to 6)
			msg += "<span class='notice'><b><i>[t_He] [t_has] significantly disfiguring scarring, you can look again to take a closer look...</i></b></span>\n"
		if(7 to INFINITY)
			msg += "<span class='notice'><b><i>[t_He] [t_is] just absolutely fucked up, you can look again to take a closer look...</i></b></span>\n"

	/// my first labeled loop thingy~
	//tat_check: // cut down before its time.
	for(var/X in bodyparts) // just check if *any* tats are visible
		var/obj/item/bodypart/BP = X
		if(BP.are_any_tattoos_visible(user))
			msg += span_notice("[t_He] seem[p_s()] to have some ink done. <a href='?src=[REF(src)];show_tattoos=1'>\[Look closer?\]</a>")
			break

	if (length(msg))
		. += span_warning("[msg.Join("")]")

	var/trait_exam = common_trait_examine()
	if (!isnull(trait_exam))
		. += trait_exam

	var/traitstring = get_trait_string()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		var/obj/item/organ/cyberimp/eyes/hud/CIH = H.getorgan(/obj/item/organ/cyberimp/eyes/hud)
		if(istype(H.glasses, /obj/item/clothing/glasses/hud) || CIH)
			var/perpname = get_face_name(get_id_name(""))
			if(perpname)
				var/datum/data/record/R = find_record("name", perpname, GLOB.data_core.general)
				if(R)
					. += "<span class='deptradio'>Rank:</span> [R.fields["rank"]]\n<a href='?src=[REF(src)];hud=1;photo_front=1'>\[Front photo\]</a><a href='?src=[REF(src)];hud=1;photo_side=1'>\[Side photo\]</a>"
				if(istype(H.glasses, /obj/item/clothing/glasses/hud/health) || istype(CIH, /obj/item/organ/cyberimp/eyes/hud/medical))
					var/cyberimp_detect
					for(var/obj/item/organ/cyberimp/CI in internal_organs)
						if(CI.status == ORGAN_ROBOTIC && !CI.syndicate_implant)
							cyberimp_detect += "[name] is modified with a [CI.name]."
					if(cyberimp_detect)
						. += "Detected cybernetic modifications:"
						. += cyberimp_detect
					if(R)
						var/health_r = R.fields["p_stat"]
						. += "<a href='?src=[REF(src)];hud=m;p_stat=1'>\[[health_r]\]</a>"
						health_r = R.fields["m_stat"]
						. += "<a href='?src=[REF(src)];hud=m;m_stat=1'>\[[health_r]\]</a>"
					R = find_record("name", perpname, GLOB.data_core.medical)
					if(R)
						. += "<a href='?src=[REF(src)];hud=m;evaluation=1'>\[Medical evaluation\]</a>"
					if(traitstring)
						msg += "<span class='info'>Detected physiological traits:<br></span>"
						msg += "<span class='info'>[traitstring]</span><br>"



				if(istype(H.glasses, /obj/item/clothing/glasses/hud/security) || istype(CIH, /obj/item/organ/cyberimp/eyes/hud/security))
					if(!user.stat && user != src)
					//|| !user.canmove || user.restrained()) Fluff: Sechuds have eye-tracking technology and sets 'arrest' to people that the wearer looks and blinks at.
						var/criminal = "None"

						R = find_record("name", perpname, GLOB.data_core.security)
						if(R)
							criminal = R.fields["criminal"]

						. += jointext(list("<span class='deptradio'>Criminal status:</span> <a href='?src=[REF(src)];hud=s;status=1'>\[[criminal]\]</a>",
							"<span class='deptradio'>Security record:</span> <a href='?src=[REF(src)];hud=s;view=1'>\[View\]</a>",
							"<a href='?src=[REF(src)];hud=s;add_crime=1'>\[Add crime\]</a>",
							"<a href='?src=[REF(src)];hud=s;view_comment=1'>\[View comment log\]</a>",
							"<a href='?src=[REF(src)];hud=s;add_comment=1'>\[Add comment\]</a>"), "")
	else if(isobserver(user) && traitstring)
		. += "<span class='info'><b>Traits:</b> [traitstring]</span>"

	. += "\n[generate_special_examine_text()]\n"
	
	// Detailed ghoul self-examine - ONLY for the ghoul themselves
	if(user == src && dna && dna.species && istype(dna.species, /datum/species/ghoul))
		. += "<span class='info'>*--- Rot Readings ---*</span>"
		
		var/r = radiation
		var/f = ghoul_rad_factor(r)
		var/s = ghoul_starve_factor(r)
		var/m = ghoul_meltdown_factor(ghoul_feral_stacks)

		// === NECROTIC HEART (surge status) ===
		if(ghoul_regen_active)
			. += "<span class='nicegreen'>☣ NECROTIC HEART - HAMMERING</span>"
			. += "<span class='nicegreen'>Meat crawls back onto bone. Keep bleeding. ([ghoul_surges]/[ghoul_surges_max])</span>"
		else if(ghoul_surges >= ghoul_surges_max)
			var/current_damage = getBruteLoss() + getFireLoss() + getCloneLoss() + getToxLoss()
			if(current_damage >= GHOUL_DAMAGE_ACTIVATION_MIN)
				. += "<span class='nicegreen'>☣ NECROTIC HEART - CHOKING ON POWER</span>"
				. += "<span class='nicegreen'>One good tear and it vomits life back into you. ([ghoul_surges]/[ghoul_surges_max])</span>"
			else
				. += "<span class='notice'>☣ NECROTIC HEART - DISTENDED & WAITING</span>"
				. += "<span class='notice'>Full tank. No wounds. Useless. ([ghoul_surges]/[ghoul_surges_max])</span>"
		else if(ghoul_surges > 0)
			var/time_until = round((ghoul_surge_recharge_next - world.time) / 10)
			if(time_until > 0)
				. += "<span class='warning'>☣ NECROTIC HEART - FADING</span>"
				. += "<span class='warning'>Another rotten pulse clawing its way up... ([ghoul_surges]/[ghoul_surges_max] - [time_until]s)</span>"
			else
				. += "<span class='warning'>☣ NECROTIC HEART - WEAK</span>"
				. += "<span class='warning'>Half-dead throbs. ([ghoul_surges]/[ghoul_surges_max])</span>"
		else
			. += "<span class='danger'>☣ NECROTIC HEART - SILENT</span>"
			if(r < GHOUL_RAD_HEAL_START)
				. += "<span class='danger'>Cold meat. Starving. Feed it gamma or rot faster.</span>"
			else
				. += "<span class='danger'>No pulse left. Needs time to rebuild.</span>"

		// === FERAL STATE (behavior) ===
		if(ghoul_feral_stacks >= 80)
			. += "<span class='danger'>⚠ FERAL - YOU ARE GONE ([ghoul_feral_stacks]/100)</span>"
			. += "<span class='danger'>Only the gnashing thing remains. Tear. Eat. Forget your name.</span>"
		else if(ghoul_feral_stacks >= 60)
			. += "<span class='danger'>⚠ FERAL - RAVENOUS ([ghoul_feral_stacks]/100)</span>"
			. += "<span class='danger'>Their pulse is louder than yours. You want to rip it out and drink it.</span>"
		else if(ghoul_feral_stacks >= 40)
			. += "<span class='warning'>⚠ FERAL - GROWLING ([ghoul_feral_stacks]/100)</span>"
			. += "<span class='warning'>Thoughts curdle. You keep smelling blood that isn't there yet.</span>"
		else if(ghoul_feral_stacks >= 20)
			. += "<span class='notice'>⚠ FERAL - AWAKE ([ghoul_feral_stacks]/100)</span>"
			. += "<span class='notice'>Something old and hungry is breathing down your own neck.</span>"
		else if(ghoul_feral_stacks > 0)
			. += "FERAL - STIRRING ([ghoul_feral_stacks]/100)"
		else
			. += "<span class='nicegreen'>FERAL - DORMANT</span>"
			. += "<span class='nicegreen'>Still pretending to be a person. For now.</span>"

		// === RADAWAY CLEANSE (chemical intervention) ===
		var/on_cooldown = (world.time < ghoul_cleanse_next)
		
		// STATE 1: SPENDING ACTIVE (you have max charges and are using them)
		if(ghoul_cleanse_active && ghoul_cleanse_charges > 0)
			if(ghoul_feral_stacks >= 15)
				if(on_cooldown)
					var/time_left = round((ghoul_cleanse_next - world.time) / 10)
					. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - SPENDING ([ghoul_cleanse_charges]/[GHOUL_CLEANSE_MAX_CHARGES] charges left, next in [time_left]s)</font></span>"
				else
					. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - SPENDING ([ghoul_cleanse_charges]/[GHOUL_CLEANSE_MAX_CHARGES] charges ready to fire)</font></span>"
			else
				// Feral too low to spend remaining charges
				. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - WASTED ([ghoul_cleanse_charges]/[GHOUL_CLEANSE_MAX_CHARGES] charges can't fire - feral too low)</font></span>"
		
		// STATE 2: BUILDING (accumulating charges, not at max yet)
		else if(ghoul_cleanse_charges > 0 && ghoul_cleanse_charges < GHOUL_CLEANSE_MAX_CHARGES)
			var/rads_needed = GHOUL_RADS_PER_CLEANSE - ghoul_rad_removed_accumulator
			. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - BUILDING ([ghoul_cleanse_charges]/[GHOUL_CLEANSE_MAX_CHARGES] charges, [rads_needed] rads until next)</font></span>"
		
		// STATE 3: FULL AND READY (max charges, waiting for cooldown to spend first one)
		else if(ghoul_cleanse_charges >= GHOUL_CLEANSE_MAX_CHARGES && !ghoul_cleanse_active)
			if(ghoul_feral_stacks >= 15)
				if(on_cooldown)
					var/time_left = round((ghoul_cleanse_next - world.time) / 10)
					. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - PRIMED ([time_left]s until choke)</font></span>"
				else
					. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - ABOUT TO STRANGLE THE HEART</font></span>"
			else
				. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - FULL & DORMANT (feral too low to trigger)</font></span>"
		
		// STATE 4: COOLDOWN (no charges, recovering from last cleanse)
		else if(on_cooldown)
			var/cooldown_left = round((ghoul_cleanse_next - world.time) / 10)
			var/rads_needed = GHOUL_RADS_PER_CLEANSE - ghoul_rad_removed_accumulator
			. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - HEART REELING ([cooldown_left]s, [rads_needed] rads to first charge)</font></span>"
		
		// STATE 5: IDLE (can build charges, just need to drink radaway)
		else if(ghoul_rad_removed_accumulator > 0)
			var/rads_needed = GHOUL_RADS_PER_CLEANSE - ghoul_rad_removed_accumulator
			. += "<span class='info'><font color='#FFA500'>💊 RADAWAY PURGE - IDLE ([rads_needed] rads to first charge)</font></span>"
		// No message if completely inactive (0 accumulator, 0 charges, no cooldown)

		// === RADIATION FUEL (what powers the heart) ===
		// Priority: meltdown > starving > normal states
		if(m >= 0.7)
			. += "<span class='danger'>☢ FUEL - HEART IN OVERDRIVE</span>"
			. += "<span class='danger'>Beating itself to slurry. Keep this up and it explodes. ([round(r)] rads)</span>"
		else if(m >= 0.4)
			. += "<span class='danger'>☢ FUEL - OVERDRIVEN</span>"
			. += "<span class='danger'>Each pulse floods you with sickening warmth. ([round(r)] rads)</span>"
		else if(s >= 0.65)
			. += "<span class='danger'>☢ FUEL - STARVING</span>"
			. += "<span class='danger'>It's chewing on your ribs for scraps. Feed it. ([round(r)] rads)</span>"
		else if(s >= 0.35)
			. += "<span class='warning'>☢ FUEL - WASTING</span>"
			. += "<span class='warning'>The pulse weakens. Flesh cries for gamma. ([round(r)] rads)</span>"
		else if(f >= 0.75)
			. += "<span class='nicegreen'>☢ FUEL - GORGED</span>"
			. += "<span class='nicegreen'>Gamma like cheap whiskey. Keep pouring. ([round(r)] rads)</span>"
		else if(f >= 0.4)
			. += "<span class='notice'>☢ FUEL - SUSTAINING</span>"
			. += "<span class='notice'>The heart has enough to beat. ([round(r)] rads)</span>"
		else
			. += "☢ FUEL - LOW ([round(r)] rads)"

		. += "<span class='info'>*------------------------*</span>"


	SEND_SIGNAL(src, COMSIG_PARENT_EXAMINE, user, .)

	if(has_status_effect(STATUS_EFFECT_ADMINSLEEP))
		. += span_danger("<B>This player has been slept by staff.</B>\n")

	. += "*---------*</span>"

/mob/living/proc/status_effect_examines(pronoun_replacement) //You can include this in any mob's examine() to show the examine texts of status effects!
	var/list/dat = list()
	if(!pronoun_replacement)
		pronoun_replacement = p_they(TRUE)
	for(var/V in status_effects)
		var/datum/status_effect/E = V
		if(E.examine_text)
			var/new_text = replacetext(E.examine_text, "SUBJECTPRONOUN", pronoun_replacement)
			new_text = replacetext(new_text, "[pronoun_replacement] is", "[pronoun_replacement] [p_are()]") //To make sure something become "They are" or "She is", not "They are" and "She are"
			dat += "[new_text]\n" //dat.Join("\n") doesn't work here, for some reason
	if(dat.len)
		dat.Join()
		return
