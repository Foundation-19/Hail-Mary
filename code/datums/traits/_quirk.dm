//every quirk in this folder should be coded around being applied on spawn
//these are NOT "mob quirks" like GOTTAGOFAST, but exist as a medium to apply them and other different effects
/datum/quirk
	var/name = "Test Quirk"
	var/desc = "This is a test quirk."
	var/value = 0
	var/human_only = TRUE
	var/gain_text
	var/locked = FALSE
	var/lose_text
	var/medical_record_text //This text will appear on medical records for the trait. Not yet implemented
	var/antag_removal_text // Text will be given to the quirk holder if they get an antag that has it blacklisted.
	var/mood_quirk = FALSE //if true, this quirk affects mood and is unavailable if moodlets are disabled
	var/mob_trait //if applicable, apply and remove this mob trait
	var/is_trait = FALSE //TRUE for Fallout-style paired Traits: a free pick bundling one buff and one drawback together, shown in its own UI tab and exempt from the quirk point economy entirely (see MAX_TRAITS)
	var/abstract_type //set to the base's own path on abstract bases (e.g. /datum/quirk/modular) so SetupQuirks skips them; subtypes inherit the value but never equal it
	var/requires_quirk //name string of a lower-rank quirk this one replaces/upgrades from (see ranked Wasteland Perks in fallout_perks.dm)
	var/prereq_names //"|"-separated quirk names where owning ANY one (or a higher rank of it) unlocks this quirk. Unlike requires_quirk nothing is replaced; a string so initial() reads it reliably
	var/required_special_stat //S.P.E.C.I.A.L. var name string (e.g. "special_p") this quirk is gated behind, if any - too strong to be pickable without a matching stat investment
	var/required_special_name //display name of required_special_stat (e.g. "Perception"), shown in the chargen lock message
	var/required_special_value = 0 //minimum value required_special_stat must be at to unlock this quirk in chargen
	var/required_special_stat_2 //optional second S.P.E.C.I.A.L. gate, same format as required_special_stat
	var/required_special_name_2
	var/required_special_value_2 = 0
	var/faction_lock //"|"-separated job factions (FACTION_* values) whose jobs alone may use this perk; null means any job. Listed under the Other tab by faction (see GLOB.perk_faction_tabs). A string so initial() reads it reliably
	var/species_whitelist //species id (e.g. "ghoul") that alone may take this quirk; null means any species. A string so initial() reads it reliably
	var/list/species_mults //species id -> multiplier for this quirk's numeric benefit (see species_mult()); unlisted species get 1
	var/mob/living/quirk_holder

/datum/quirk/New(mob/living/quirk_mob, spawn_effects)
	if(!quirk_mob || (human_only && !ishuman(quirk_mob)) || quirk_mob.has_quirk(type))
		qdel(src)
		return
	quirk_holder = quirk_mob
	SSquirks.quirk_objects += src
	if(gain_text)
		to_chat(quirk_holder, gain_text)
	quirk_holder.roundstart_quirks += src
	if(mob_trait)
		ADD_TRAIT(quirk_holder, mob_trait, ROUNDSTART_TRAIT)
	START_PROCESSING(SSquirks, src)
	add()
	if(spawn_effects)
		on_spawn()
		addtimer(CALLBACK(src, PROC_REF(post_add)), 30)

/datum/quirk/Destroy()
	STOP_PROCESSING(SSquirks, src)
	remove()
	if(quirk_holder)
		to_chat(quirk_holder, lose_text)
		quirk_holder.roundstart_quirks -= src
		if(mob_trait)
			REMOVE_TRAIT(quirk_holder, mob_trait, ROUNDSTART_TRAIT)
		quirk_holder = null
	SSquirks.quirk_objects -= src
	return ..()

///Multiplier for this quirk's numeric benefit based on what its holder is, e.g. a super mutant's frame gets more out of Life Giver
/datum/quirk/proc/species_mult()
	var/mob/living/carbon/human/H = quirk_holder
	if(!species_mults || !istype(H) || !H.dna?.species)
		return 1
	var/mult = species_mults[H.dna.species.id]
	return isnull(mult) ? 1 : mult

/datum/quirk/proc/transfer_mob(mob/living/to_mob)
	quirk_holder.roundstart_quirks -= src
	to_mob.roundstart_quirks += src
	if(mob_trait)
		REMOVE_TRAIT(quirk_holder, mob_trait, ROUNDSTART_TRAIT)
		ADD_TRAIT(to_mob, mob_trait, ROUNDSTART_TRAIT)
	quirk_holder = to_mob
	on_transfer()

/datum/quirk/proc/add() //special "on add" effects
/datum/quirk/proc/on_spawn() //these should only trigger when the character is being created for the first time, i.e. roundstart/latejoin
/datum/quirk/proc/remove() //special "on remove" effects
/datum/quirk/proc/on_process() //process() has some special checks, so this is the actual process
/datum/quirk/proc/post_add() //for text, disclaimers etc. given after you spawn in with the trait
/datum/quirk/proc/on_transfer() //code called when the trait is transferred to a new mob

/datum/quirk/proc/clone_data() //return additional data that should be remembered by cloning
/datum/quirk/proc/on_clone(data) //create the quirk from clone data

/datum/quirk/process()
	if(QDELETED(quirk_holder))
		quirk_holder = null
		qdel(src)
		return
	if(quirk_holder.stat == DEAD)
		return
	on_process()

/mob/living/proc/get_trait_string(medical) //helper string. gets a string of all the traits the mob has
	var/list/dat = list()
	if(!medical)
		for(var/V in roundstart_quirks)
			var/datum/quirk/T = V
			dat += T.name
		if(!dat.len)
			return "None"
		return dat.Join(", ")
	else
		for(var/V in roundstart_quirks)
			var/datum/quirk/T = V
			dat += T.medical_record_text
		if(!dat.len)
			return "None"
		return dat.Join("<br>")

/mob/living/proc/cleanse_trait_datums() //removes all trait datums
	for(var/V in roundstart_quirks)
		var/datum/quirk/T = V
		qdel(T)

/mob/living/proc/transfer_trait_datums(mob/living/to_mob)
	for(var/V in roundstart_quirks)
		var/datum/quirk/T = V
		T.transfer_mob(to_mob)

/*

Commented version of Nearsighted to help you add your own traits
Use this as a guideline

/datum/quirk/nearsighted
	name = "Nearsighted"
	///The trait's name

	desc = "You are nearsighted without prescription glasses, but spawn with a pair."
	///Short description, shows next to name in the trait panel

	value = -1
	///If this is above 0, it's a positive trait; if it's not, it's a negative one; if it's 0, it's a neutral

	mob_trait = TRAIT_NEARSIGHT
	///This define is in __DEFINES/traits.dm and is the actual "trait" that the game tracks
	///You'll need to use "HAS_TRAIT_FROM(src, X, sources)" checks around the code to check this; for instance, the Ageusia trait is checked in taste code
	///If you need help finding where to put it, the declaration finder on GitHub is the best way to locate it

	gain_text = span_danger("Things far away from you start looking blurry.")
	lose_text = span_notice("You start seeing faraway things normally again.")
	medical_record_text = "Subject has permanent nearsightedness."
	///These three are self-explanatory

/datum/quirk/nearsighted/on_spawn()
	var/mob/living/carbon/human/H = quirk_holder
	var/obj/item/clothing/glasses/regular/glasses = new(get_turf(H))
	H.put_in_hands(glasses)
	H.equip_to_slot(glasses, SLOT_GLASSES)
	H.regenerate_icons()

//This whole proc is called automatically
//It spawns a set of prescription glasses on the user, then attempts to put it into their hands, then attempts to make them equip it.
//This means that if they fail to equip it, they glasses spawn in their hands, and if they fail to be put into the hands, they spawn on the ground
//Hooray for fallbacks!
//If you don't need any special effects like spawning glasses, then you don't need an add()

*/
