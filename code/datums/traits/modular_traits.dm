//Declarative quirk base used by the Trait/Perk/Liability expansion. Every quirk below is built from the
//same small set of REAL, already-wired hooks - SPECIAL deltas (via the set_special_* setters),
//mob physiology multipliers/adders, plain mob traits, and a periodic on_process - so nothing in here
//is a placeholder: if it is listed, it does something. Effects that would need brand-new combat/loot/chem
//hooks (crit chance, loot quality, fire rate, addiction rules...) are intentionally NOT in this file.

/datum/quirk/modular
	abstract_type = /datum/quirk/modular
	var/list/special_mods //"s"/"p"/"e"/"c"/"i"/"a"/"l" -> flat delta applied while the quirk is held (clamped to SPECIAL limits)
	var/list/physio_mult ///datum/physiology var name -> multiplier
	var/list/physio_add ///datum/physiology var name -> flat addition
	var/list/trait_flags //mob traits granted while held
	var/health_bonus = 0 //flat maxHealth change, applied once on spawn like Life Giver
	var/list/applied_special = list() //actual (post-clamp) deltas applied, so removal reverses exactly
	var/list/active_dyn = list() //currently-applied conditional physiology additions (see set_dyn)
	var/list/active_cond_special = list() //actual (post-clamp) conditional SPECIAL deltas currently applied (see set_cond_special)
	var/active_cond_key //state the conditional SPECIAL deltas were applied for

/datum/quirk/modular/proc/shift_special(mob/living/L, stat, delta)
	var/old_value = L.vars["special_[stat]"]
	var/target = clamp(old_value + delta, SPECIAL_MIN_ATTR_VALUE, SPECIAL_MAX_ATTR_VALUE)
	switch(stat)
		if("s")
			L.set_special_s(target)
		if("p")
			L.set_special_p(target)
		if("e")
			L.set_special_e(target)
		if("c")
			L.set_special_c(target)
		if("i")
			L.set_special_i(target)
		if("a")
			L.set_special_a(target)
		if("l")
			L.set_special_l(target)
	return target - old_value

/datum/quirk/modular/add()
	var/mob/living/carbon/human/H = quirk_holder
	for(var/stat in special_mods)
		applied_special[stat] = shift_special(H, stat, special_mods[stat])
	for(var/v in physio_mult)
		H.physiology.vars[v] *= physio_mult[v]
	for(var/v in physio_add)
		H.physiology.vars[v] += physio_add[v]
	for(var/t in trait_flags)
		ADD_TRAIT(H, t, "[type]")

/datum/quirk/modular/on_spawn()
	if(!health_bonus)
		return
	var/mob/living/carbon/human/H = quirk_holder
	H.maxHealth += health_bonus
	H.health += health_bonus

/datum/quirk/modular/remove()
	var/mob/living/carbon/human/H = quirk_holder
	if(QDELETED(H))
		return
	set_dyn(null)
	set_cond_special(null, null)
	for(var/stat in applied_special)
		shift_special(H, stat, -applied_special[stat])
	applied_special = list()
	for(var/v in physio_mult)
		H.physiology.vars[v] /= physio_mult[v]
	for(var/v in physio_add)
		H.physiology.vars[v] -= physio_add[v]
	for(var/t in trait_flags)
		REMOVE_TRAIT(H, t, "[type]")
	if(health_bonus)
		H.maxHealth -= health_bonus
		H.health = min(H.health, H.maxHealth)

//Swaps the conditional (state-dependent) physiology additions; pass null to clear them
/datum/quirk/modular/proc/set_dyn(list/new_mods)
	var/mob/living/carbon/human/H = quirk_holder
	if(!istype(H) || !H.physiology)
		return
	for(var/v in active_dyn)
		H.physiology.vars[v] -= active_dyn[v]
	active_dyn = new_mods ? new_mods.Copy() : list()
	for(var/v in active_dyn)
		H.physiology.vars[v] += active_dyn[v]

/// Swaps the conditional SPECIAL deltas for a new state. Nothing happens while state_key is unchanged, so it is safe to call every tick.
/// Never put "e" in these: Endurance moves maxHealth, and health only ever clamps down, so a toggled END shift would bleed health for good.
/datum/quirk/modular/proc/set_cond_special(state_key, list/mods)
	var/mob/living/carbon/human/H = quirk_holder
	if(!istype(H) || state_key == active_cond_key)
		return
	for(var/stat in active_cond_special)
		shift_special(H, stat, -active_cond_special[stat])
	active_cond_special = list()
	active_cond_key = state_key
	for(var/stat in mods)
		active_cond_special[stat] = shift_special(H, stat, mods[stat])

/datum/quirk/modular/proc/nearby_people(range = 7)
	. = 0
	for(var/mob/living/carbon/human/O in oview(range, quirk_holder))
		if(O.stat != DEAD && O.client)
			.++

/// Living members of the holder's party, other than the holder, within range on the same level
/datum/quirk/modular/proc/party_mates_nearby(range = 7)
	. = list()
	var/mob/living/L = quirk_holder
	if(!L?.party)
		return
	for(var/mob/living/M as anything in L.party.members)
		if(M == L || QDELETED(M) || M.stat == DEAD || M.z != L.z || get_dist(L, M) > range)
			continue
		. += M

/// Living hostile mobs in sight of the holder that currently have the holder as their target
/datum/quirk/modular/proc/hostile_threats(range = 7)
	. = list()
	for(var/mob/living/simple_animal/hostile/M in view(range, quirk_holder))
		if(M.stat != DEAD && M.target == quirk_holder)
			. += M

/datum/quirk/modular/proc/health_fraction()
	var/mob/living/carbon/human/H = quirk_holder
	return H.maxHealth > 0 ? H.health / H.maxHealth : 1

/// Remaining stamina as a 0..1 fraction. getStaminaLoss() has no hard max var, but 100 is the conventional
/// stamcrit ceiling used throughout the codebase (see CHECK_STAMCRIT callers), so it doubles as "full stamina".
/datum/quirk/modular/proc/stamina_fraction()
	var/mob/living/carbon/human/H = quirk_holder
	return CLAMP(1 - (H.getStaminaLoss() / 100), 0, 1)

/* ------------------------------ Free Wasteland Traits ------------------------------ */

/datum/quirk/modular/trait_kamikaze
	name = "Kamikaze"
	desc = "You hit hard and think about the consequences later. Your melee and unarmed attacks hit harder, but you take more damage from everything."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_BIG_LEAGUES_MID)
	physio_mult = list("brute_mod" = 1.15, "burn_mod" = 1.15)
	gain_text = span_notice("You feel reckless and strong, and a little less careful with yourself.")
	lose_text = span_danger("You feel cautious again.")
	medical_record_text = "Patient shows a pronounced disregard for personal safety."

/datum/quirk/modular/trait_hot_blooded
	name = "Hot Blooded"
	desc = "Your blood runs hot. You shrug off the cold, but heat and fire hurt you much more."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_RESISTCOLD)
	physio_mult = list("heat_mod" = 1.4)
	gain_text = span_notice("You feel warm all the way through.")
	lose_text = span_danger("Your body temperature feels normal again.")
	medical_record_text = "Patient runs hot: cold-tolerant, heat-sensitive."

/datum/quirk/modular/trait_cold_blooded
	name = "Cold Blooded"
	desc = "You thrive in heat and barely notice it, but the cold bites you much harder."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_RESISTHEAT)
	physio_mult = list("cold_mod" = 1.4)
	gain_text = span_notice("The heat feels like an old friend.")
	lose_text = span_danger("Your body temperature feels normal again.")
	medical_record_text = "Patient runs cold: heat-tolerant, cold-sensitive."

/datum/quirk/modular/trait_fast_metabolism
	name = "Fast Metabolism"
	desc = "While well fed, your body slowly knits wounds closed. You also get hungry much faster."
	value = 0
	is_trait = TRUE
	physio_mult = list("hunger_mod" = 1.4)
	gain_text = span_notice("Your body feels like a furnace, burning through everything you eat.")
	lose_text = span_danger("Your metabolism slows to normal.")
	medical_record_text = "Patient has an unusually fast metabolism."

/datum/quirk/modular/trait_fast_metabolism/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	if(H.nutrition > NUTRITION_LEVEL_FED && (H.getBruteLoss() || H.getFireLoss()))
		H.adjustBruteLoss(-0.3)
		H.adjustFireLoss(-0.2)

/datum/quirk/modular/trait_loner
	name = "Loner"
	desc = "You're tougher when nobody is around, but crowds wear you down fast - stamina damage hits you harder with company nearby."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You feel most yourself when you're alone.")
	lose_text = span_danger("You feel like company is fine again.")
	medical_record_text = "Patient is markedly more resilient when isolated."

/datum/quirk/modular/trait_loner/on_process()
	if(nearby_people(7))
		set_dyn(list("stamina_mod" = 0.15))
	else
		set_dyn(list("damage_resistance" = 8))

/datum/quirk/modular/trait_pack_mentality
	name = "Pack Mentality"
	desc = "You fight and endure better with allies close by, but being alone leaves you shaky and vulnerable to fatigue."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You feel safest in a group.")
	lose_text = span_danger("You feel like you can handle being alone again.")
	medical_record_text = "Patient is markedly more resilient in a group."

/datum/quirk/modular/trait_pack_mentality/on_process()
	if(nearby_people(7))
		set_dyn(list("damage_resistance" = 8))
	else
		set_dyn(list("stamina_mod" = 0.15))

/datum/quirk/modular/trait_feral
	name = "Feral Tendencies"
	desc = "Pain makes you dangerous: you take far less damage while badly injured. But near death you lose control, and may stumble around blindly."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("Something wild stirs behind your eyes.")
	lose_text = span_danger("The wildness fades.")
	medical_record_text = "Patient shows a fight-or-flight response far outside the normal range."

/datum/quirk/modular/trait_feral/on_process()
	var/frac = health_fraction()
	if(frac < 0.4)
		set_dyn(list("damage_resistance" = 15))
	else
		set_dyn(null)
	if(frac < 0.25 && prob(8))
		to_chat(quirk_holder, span_userdanger("You lose yourself to the pain and lash out blindly!"))
		step(quirk_holder, pick(GLOB.alldirs))

/datum/quirk/modular/trait_volatile_temper
	name = "Volatile Temper"
	desc = "Your nerves run hot and cold with no warning. While you're hurt, you'll randomly swing between bursts of steely calm (tougher, harder to stun) and fits of shakes (more fragile, easier to stun) - you never know which one you'll get next."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("Your moods have always come and gone like weather.")
	lose_text = span_danger("Your temper settles down.")
	medical_record_text = "Patient shows erratic but otherwise harmless adrenaline swings when hurt."
	var/swing_active = FALSE
	var/next_swing = 0

/datum/quirk/modular/trait_volatile_temper/on_process()
	if(health_fraction() >= 0.9)
		if(swing_active)
			swing_active = FALSE
			set_dyn(null)
		return
	if(swing_active || world.time < next_swing)
		return
	swing_active = TRUE
	next_swing = world.time + rand(10 SECONDS, 18 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(end_swing)), 6 SECONDS)
	if(prob(50))
		to_chat(quirk_holder, span_notice("A wave of steely calm washes over you."))
		set_dyn(list("damage_resistance" = 10, "stun_mod" = -0.25))
	else
		to_chat(quirk_holder, span_warning("Your hands start shaking uncontrollably!"))
		set_dyn(list("damage_resistance" = -10, "stun_mod" = 0.35))

/datum/quirk/modular/trait_volatile_temper/proc/end_swing()
	swing_active = FALSE
	set_dyn(null)

/datum/quirk/modular/trait_volatile_temper/remove()
	swing_active = FALSE
	return ..()

// Designed for an actual berserk-and-crash loop: a temporary rage window
// with real teeth (melee damage + a flat damage threshold bump, like adrenaline blunting pain), paid for
// with the muscle damage and weakness of pushing your body that hard, on a cooldown so it can't be chained.
// Reuses TRAIT_LITTLE_LEAGUES (the existing +20% melee force tier) and /datum/armor/modifyRating() for the DT
// bump - NOT direct var edits, since /datum/armor instances are interned/shared by value (see datums/armor.dm),
// so mutating one in place would silently buff every other mob or item that happens to share that armor profile.
/datum/quirk/modular/trait_berserker
	name = "Berserker"
	desc = "Pain doesn't stop you, it ignites you. Whenever your health drops below 25% (and you're off cooldown), you go berserk for 8 seconds: +20% melee damage and +8 damage threshold. When the rage fades, your overworked muscles tear - a burst of brute damage, then a weaker, more fragile state for 20 seconds before a 90-second cooldown until you can go berserk again."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You can feel a rage simmering just under your skin, waiting for pain to light it.")
	lose_text = span_danger("That simmering rage goes quiet.")
	medical_record_text = "Patient displays a pronounced berserker response to pain, with a costly physiological crash afterward."
	var/berserk_active = FALSE
	var/weakened_active = FALSE
	var/next_berserk = 0
	var/datum/armor/base_armor

/datum/quirk/modular/trait_berserker/on_process()
	if(berserk_active || weakened_active || world.time < next_berserk)
		return
	if(health_fraction() >= 0.25)
		return
	start_berserk()

/datum/quirk/modular/trait_berserker/proc/start_berserk()
	var/mob/living/carbon/human/H = quirk_holder
	berserk_active = TRUE
	next_berserk = world.time + 90 SECONDS
	to_chat(H, span_userdanger("Pain turns to rage - you go berserk!"))
	ADD_TRAIT(H, TRAIT_LITTLE_LEAGUES, "[type]")
	base_armor = H.physiology.armor
	H.physiology.armor = base_armor.modifyRating(damage_threshold = 8)
	addtimer(CALLBACK(src, PROC_REF(end_berserk)), 8 SECONDS)

/datum/quirk/modular/trait_berserker/proc/end_berserk()
	berserk_active = FALSE
	var/mob/living/carbon/human/H = quirk_holder
	if(QDELETED(H))
		return
	REMOVE_TRAIT(H, TRAIT_LITTLE_LEAGUES, "[type]")
	if(base_armor)
		H.physiology.armor = base_armor
	base_armor = null
	to_chat(H, span_userdanger("The rage fades, and your overworked muscles tear!"))
	H.apply_damage(10, BRUTE)
	weakened_active = TRUE
	set_dyn(list("damage_resistance" = -10, "stamina_mod" = 0.2))
	addtimer(CALLBACK(src, PROC_REF(end_weakness)), 20 SECONDS)

/datum/quirk/modular/trait_berserker/proc/end_weakness()
	if(!weakened_active)
		return
	weakened_active = FALSE
	set_dyn(null)
	if(!QDELETED(quirk_holder))
		to_chat(quirk_holder, span_notice("You feel steady again."))

/datum/quirk/modular/trait_berserker/remove()
	var/mob/living/carbon/human/H = quirk_holder
	if(!QDELETED(H) && berserk_active)
		REMOVE_TRAIT(H, TRAIT_LITTLE_LEAGUES, "[type]")
		if(base_armor)
			H.physiology.armor = base_armor
	berserk_active = FALSE
	weakened_active = FALSE
	return ..()

/datum/quirk/modular/trait_night_terror
	name = "Night Terror"
	desc = "The dark doesn't scare you, light does. In near-darkness you move with real confidence: +10 damage resistance and 20% less stun duration. Out somewhere brightly lit, you're exposed and twitchy: -10 damage resistance and 25% more stun duration."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("Shadows start to feel like home.")
	lose_text = span_danger("The dark stops feeling like an advantage.")
	medical_record_text = "Patient shows markedly different confidence and reaction time depending on ambient lighting."

/datum/quirk/modular/trait_night_terror/on_process()
	var/turf/T = get_turf(quirk_holder)
	if(!T)
		return
	var/lums = T.get_lumcount()
	if(lums <= 0.3)
		set_dyn(list("damage_resistance" = 10, "stun_mod" = -0.2))
	else if(lums >= 0.6)
		set_dyn(list("damage_resistance" = -10, "stun_mod" = 0.25))
	else
		set_dyn(null) // dusk/indoor lighting is a dead zone so it doesn't flicker right at the thresholds

/datum/quirk/modular/trait_running_on_empty
	name = "Running on Empty"
	desc = "Exhaustion doesn't slow you down the way it should - but it costs you elsewhere. Below 30% stamina, stamina damage hits you 20% less, but you're sloppier and take 10% more physical damage with nothing left to brace with."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You've learned to push past the point where your body wants to quit.")
	lose_text = span_danger("Exhaustion starts hitting you like it should again.")
	medical_record_text = "Patient shows an unusual tolerance for exhaustion, offset by poor reflexes once truly spent."

/datum/quirk/modular/trait_running_on_empty/on_process()
	if(stamina_fraction() <= 0.3)
		set_dyn(list("stamina_mod" = -0.2, "damage_resistance" = -10))
	else
		set_dyn(null)

// MOMENTUM, flipped around: build composure the longer you go WITHOUT being hit, and lose it all instantly the
// moment something connects. (COMSIG_MOB_APPLY_DAMAGE only fires on the victim; for "on hit" / "on kill" perks
// see COMSIG_MOB_LANDED_HIT and COMSIG_MOB_KILLED_MOB further down.)
/datum/quirk/modular/trait_flow_state
	name = "Flow State"
	desc = "The longer a fight goes without you taking a hit, the more in control you feel: damage resistance climbs the longer you stay untouched, capping at +15 after 10 seconds. The instant something connects, it's gone - you're right back to square one."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You can feel yourself settling into a rhythm whenever nothing's touching you.")
	lose_text = span_danger("That sense of rhythm fades.")
	medical_record_text = "Patient shows a building composure effect the longer they go without taking damage, resetting sharply on injury."
	var/streak_start = 0

/datum/quirk/modular/trait_flow_state/add()
	. = ..()
	streak_start = world.time
	RegisterSignal(quirk_holder, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_damage_taken))

/datum/quirk/modular/trait_flow_state/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOB_APPLY_DAMAGE)
	return ..()

/datum/quirk/modular/trait_flow_state/proc/on_damage_taken(mob/living/source, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		streak_start = world.time

/datum/quirk/modular/trait_flow_state/on_process()
	var/elapsed = world.time - streak_start
	var/bonus = min(15, (elapsed / 10 SECONDS) * 15)
	if(bonus > 0)
		set_dyn(list("damage_resistance" = bonus))
	else
		set_dyn(null)

// AMMO DESPERATION, built on COMSIG_LIVING_GUN_PROCESS_FIRE - already fired on the shooter right after a shot
// resolves (gun.dm's process_fire()), so checking the gun's own get_ammo() there is the only reliable way to
// catch "that was the last round" without the same attacker-reference problem as Flow State above. Scoped to
// ballistic guns only, matching gun_malfunction.dm's existing split between ballistic and energy weapons.
/datum/quirk/modular/trait_empty_chamber
	name = "Empty Chamber"
	desc = "Running dry doesn't rattle you, it focuses you. The instant a ballistic gun's last round fires, you get a 4-second surge: +15 damage resistance and 30% less stun duration, so you can handle whatever's coming while you reload or draw steel. When it fades, the adrenaline dump leaves you shaky for 10 seconds: -10 damage resistance."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("Running dry has never been the problem - it's what comes after that counts.")
	lose_text = span_danger("An empty gun just feels like an empty gun again.")
	medical_record_text = "Patient shows a sharp adrenaline spike when a weapon runs dry, followed by a pronounced crash."
	var/surging = FALSE
	var/crashing = FALSE

/datum/quirk/modular/trait_empty_chamber/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_LIVING_GUN_PROCESS_FIRE, PROC_REF(on_gun_fired))

/datum/quirk/modular/trait_empty_chamber/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_LIVING_GUN_PROCESS_FIRE)
	surging = FALSE
	crashing = FALSE
	return ..()

/datum/quirk/modular/trait_empty_chamber/proc/on_gun_fired(mob/living/source)
	SIGNAL_HANDLER
	if(surging || crashing)
		return
	var/obj/item/gun/ballistic/G = source.get_active_held_item()
	if(!istype(G) || G.get_ammo())
		return
	start_surge()

/datum/quirk/modular/trait_empty_chamber/proc/start_surge()
	surging = TRUE
	to_chat(quirk_holder, span_userdanger("Dry! Every instinct you have sharpens."))
	set_dyn(list("damage_resistance" = 15, "stun_mod" = -0.3))
	addtimer(CALLBACK(src, PROC_REF(end_surge)), 4 SECONDS)

/datum/quirk/modular/trait_empty_chamber/proc/end_surge()
	surging = FALSE
	crashing = TRUE
	set_dyn(list("damage_resistance" = -10))
	if(!QDELETED(quirk_holder))
		to_chat(quirk_holder, span_warning("The rush drains out of you all at once."))
	addtimer(CALLBACK(src, PROC_REF(end_crash)), 10 SECONDS)

/datum/quirk/modular/trait_empty_chamber/proc/end_crash()
	crashing = FALSE
	set_dyn(null)

// CLOSE QUARTERS / OPENING CHARGE: rushdown traits. Hostile mob AI falls back, flanks and advances cover-to-cover,
// so the dangerous part of a rush is the approach. These pay out for closing the gap and cost you for lingering
// at range. "Threat" means a living hostile mob in sight whose current target is the holder (see hostile_threats()).
/datum/quirk/modular/trait_close_quarters
	name = "Close Quarters"
	desc = "You fight best in the thick of it. While a hostile mob targeting you is within 2 tiles you gain +10 damage resistance. But while every mob targeting you is 6 or more tiles away and in sight, you feel exposed and take -10 damage resistance."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("Distance makes your skin crawl. Up close, you know exactly what to do.")
	lose_text = span_danger("Distance stops bothering you.")
	medical_record_text = "Patient is visibly calmer in melee range and anxious under fire from a distance."

/datum/quirk/modular/trait_close_quarters/on_process()
	var/closest = 0
	for(var/mob/living/simple_animal/hostile/M in hostile_threats(7))
		var/dist = get_dist(quirk_holder, M)
		if(!closest || dist < closest)
			closest = dist
	if(!closest)
		set_dyn(null)
	else if(closest <= 2)
		set_dyn(list("damage_resistance" = 10))
	else if(closest >= 6)
		set_dyn(list("damage_resistance" = -10))
	else
		set_dyn(null)

/datum/quirk/modular/trait_opening_charge
	name = "Opening Charge"
	desc = "You hit the ground running. When a hostile mob first picks you as its target, you get a 5-second surge: +15 damage resistance and 30% less stun duration, so you can close the distance. The adrenaline then leaves you shaky for 8 seconds (-5 damage resistance), and it can't trigger again for 60 seconds."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("The moment something notices you, your legs are already moving.")
	lose_text = span_danger("You stop leaping into fights.")
	medical_record_text = "Patient shows a sharp adrenaline spike when threatened, followed by a short crash."
	var/surging = FALSE
	var/crashing = FALSE
	var/next_charge = 0

/datum/quirk/modular/trait_opening_charge/on_process()
	if(surging || crashing || world.time < next_charge)
		return
	if(!length(hostile_threats(7)))
		return
	surging = TRUE
	next_charge = world.time + 60 SECONDS
	to_chat(quirk_holder, span_userdanger("Something has noticed you - charge!"))
	set_dyn(list("damage_resistance" = 15, "stun_mod" = -0.3))
	addtimer(CALLBACK(src, PROC_REF(end_surge)), 5 SECONDS)

/datum/quirk/modular/trait_opening_charge/proc/end_surge()
	if(!surging)
		return
	surging = FALSE
	crashing = TRUE
	set_dyn(list("damage_resistance" = -5))
	if(!QDELETED(quirk_holder))
		to_chat(quirk_holder, span_warning("The rush fades and your hands start to shake."))
	addtimer(CALLBACK(src, PROC_REF(end_crash)), 8 SECONDS)

/datum/quirk/modular/trait_opening_charge/proc/end_crash()
	if(!crashing)
		return
	crashing = FALSE
	set_dyn(null)

/datum/quirk/modular/trait_opening_charge/remove()
	surging = FALSE
	crashing = FALSE
	return ..()

/datum/quirk/modular/trait_gifted
	name = "Gifted"
	desc = "You're naturally talented: +1 to every S.P.E.C.I.A.L. stat. But you start with one fewer Perk Point to spend."
	value = 0
	is_trait = TRUE
	special_mods = list("s" = 1, "p" = 1, "e" = 1, "c" = 1, "i" = 1, "a" = 1, "l" = 1)
	gain_text = span_notice("You feel naturally talented at everything you try.")
	lose_text = span_danger("You feel ordinary again.")
	medical_record_text = "Patient is a statistical outlier across the board."

/datum/quirk/modular/trait_bruiser
	name = "Bruiser"
	desc = "You're built like a brick: +1 Strength (hits harder, carries more) but -1 Perception and fine motor control."
	value = 0
	is_trait = TRUE
	special_mods = list("s" = 1, "p" = -1)
	gain_text = span_notice("You feel strong, though a little thick-fingered.")
	lose_text = span_danger("You feel average again.")
	medical_record_text = "Patient is powerfully built with reduced fine motor control."

/datum/quirk/modular/trait_good_natured
	name = "Good Natured"
	desc = "You're friendly and persuasive: +2 Charisma. You're no fighter though: -1 Strength."
	value = 0
	is_trait = TRUE
	special_mods = list("c" = 2, "s" = -1)
	gain_text = span_notice("You feel like everyone is a friend you haven't met yet.")
	lose_text = span_danger("You feel more guarded again.")
	medical_record_text = "Patient is unusually amiable and unusually unprepared for violence."

/datum/quirk/modular/trait_smooth_talker
	name = "Smooth Talker"
	desc = "You can talk your way into or out of anything: +1 Charisma. But when it fails, it fails: -1 Luck."
	value = 0
	is_trait = TRUE
	special_mods = list("c" = 1, "l" = -1)
	gain_text = span_notice("The right words come easily to you.")
	lose_text = span_danger("You lose your silver tongue.")
	medical_record_text = "Patient is a practiced talker."

/datum/quirk/modular/trait_cautious
	name = "Cautious"
	desc = "You look before you leap: +2 Perception. But you move and react deliberately: -1 Agility."
	value = 0
	is_trait = TRUE
	special_mods = list("p" = 2, "a" = -1)
	gain_text = span_notice("You start noticing every little detail around you.")
	lose_text = span_danger("You feel less watchful.")
	medical_record_text = "Patient is hypervigilant."

/datum/quirk/modular/trait_vault_educated
	name = "Vault Educated"
	desc = "A proper schooling: +2 Intelligence. But you've never had to survive a day in the Wasteland: -1 Endurance."
	value = 0
	is_trait = TRUE
	special_mods = list("i" = 2, "e" = -1)
	gain_text = span_notice("Years of schooling come flooding back.")
	lose_text = span_danger("Your education feels a bit more distant.")
	medical_record_text = "Patient is well-educated and sheltered."

/datum/quirk/modular/trait_tribal_roots
	name = "Tribal Roots"
	desc = "You were raised to survive: +1 Endurance and +1 Perception. But modern machinery baffles you: -2 Intelligence."
	value = 0
	is_trait = TRUE
	special_mods = list("e" = 1, "p" = 1, "i" = -2)
	gain_text = span_notice("The old ways come back to you.")
	lose_text = span_danger("You feel less in touch with the old ways.")
	medical_record_text = "Patient has a traditional upbringing."

/datum/quirk/modular/trait_four_eyes
	name = "Four Eyes"
	desc = "You see sharply through your glasses: +1 Perception while wearing any. Without them your vision is a blur."
	value = 0
	is_trait = TRUE
	gain_text = span_danger("Things far away from you start looking blurry.")
	lose_text = span_notice("You start seeing far-away things normally again.")
	medical_record_text = "Patient requires prescription glasses; sharp-eyed when corrected."
	var/glasses_bonus = FALSE

/datum/quirk/modular/trait_four_eyes/add()
	. = ..()
	quirk_holder.become_nearsighted(ROUNDSTART_TRAIT)

/datum/quirk/modular/trait_four_eyes/on_spawn()
	. = ..()
	var/mob/living/carbon/human/H = quirk_holder
	var/obj/item/clothing/glasses/regular/glasses = new(get_turf(H))
	if(!H.equip_to_slot_if_possible(glasses, SLOT_GLASSES))
		H.put_in_hands(glasses)

/datum/quirk/modular/trait_four_eyes/remove()
	var/mob/living/carbon/human/H = quirk_holder
	if(!QDELETED(H))
		if(glasses_bonus)
			H.set_special_p(H.special_p - 1)
			glasses_bonus = FALSE
		H.cure_nearsighted(ROUNDSTART_TRAIT)
	return ..()

/datum/quirk/modular/trait_four_eyes/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	var/wearing = !!istype(H.glasses, /obj/item/clothing/glasses)
	if(wearing && !glasses_bonus)
		glasses_bonus = TRUE
		H.set_special_p(H.special_p + 1)
	else if(!wearing && glasses_bonus)
		glasses_bonus = FALSE
		H.set_special_p(H.special_p - 1)

/datum/quirk/modular/trait_early_bird
	name = "Early Bird"
	desc = "You live by the sun. In bright light you are sharper and quicker: +1 Agility. Somewhere dark you lose your edge: -1 Perception. Dusk and dim indoor lighting do nothing either way."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("The brighter the day, the better you feel.")
	lose_text = span_danger("Daylight stops feeling like a head start.")
	medical_record_text = "Patient's alertness tracks ambient lighting."

/datum/quirk/modular/trait_early_bird/on_process()
	var/turf/T = get_turf(quirk_holder)
	if(!T)
		return
	var/lums = T.get_lumcount()
	if(lums >= 0.6)
		set_cond_special("bright", list("a" = 1))
	else if(lums <= 0.3)
		set_cond_special("dark", list("p" = -1))
	else
		set_cond_special("dusk", null)

/datum/quirk/modular/trait_claustrophobia
	name = "Claustrophobia"
	desc = "Walls close in on you. Outdoors you tire 20% less from stamina damage. Indoors you are on edge: -1 Perception and -1 Agility."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You breathe easier the moment you step outside.")
	lose_text = span_danger("Enclosed spaces stop bothering you.")
	medical_record_text = "Patient is visibly uneasy in enclosed spaces."

/datum/quirk/modular/trait_claustrophobia/on_process()
	var/area/A = get_area(quirk_holder)
	if(!A)
		return
	if(A.outdoors)
		set_cond_special("outdoors", null)
		set_dyn(list("stamina_mod" = -0.2))
	else
		set_cond_special("indoors", list("p" = -1, "a" = -1))
		set_dyn(null)

/datum/quirk/modular/trait_desert_born
	name = "Desert Born"
	desc = "You grew up under a merciless sun. Heat exposure builds up 15% slower, but the cold bites you 25% harder."
	value = 0
	is_trait = TRUE
	physio_mult = list("heat_mod" = 0.85, "cold_mod" = 1.25)
	gain_text = span_notice("The heat feels like home.")
	lose_text = span_danger("The sun feels like an enemy again.")
	medical_record_text = "Patient is acclimated to extreme heat and poorly suited to cold."

/datum/quirk/modular/trait_stoic
	name = "Stoic"
	desc = "You grit your teeth and take it: stuns and knockdowns last 15% shorter. The price is a slower reaction: -1 Agility."
	value = 0
	is_trait = TRUE
	special_mods = list("a" = -1)
	physio_mult = list("stun_mod" = 0.85)
	gain_text = span_notice("Nothing is going to rattle you.")
	lose_text = span_danger("You flinch like everyone else.")
	medical_record_text = "Patient shows a flat affect and a slow reaction time."

//Backgrounds: where you came from. One per character (see the background group in SSquirks), shared with Vault Educated and Tribal Roots.

/datum/quirk/modular/trait_caravan_brat
	name = "Caravan Brat"
	desc = "You grew up on the road between settlements, walking beside the brahmin: +1 Endurance. But hauling and fighting were left to the grown-ups: -1 Strength."
	value = 0
	is_trait = TRUE
	special_mods = list("e" = 1, "s" = -1)
	gain_text = span_notice("The road is the only home you ever needed.")
	lose_text = span_danger("You haven't walked a long road in a while.")
	medical_record_text = "Patient was raised travelling with a caravan."

/datum/quirk/modular/trait_ex_legion_slave
	name = "Ex-Legion Slave"
	desc = "You survived years under the lash: +1 Endurance and stuns last 10% shorter. A lifetime of obedience left you with little to say: -1 Charisma."
	value = 0
	is_trait = TRUE
	special_mods = list("e" = 1, "c" = -1)
	physio_mult = list("stun_mod" = 0.9)
	gain_text = span_notice("Nothing they did to you can hurt you now.")
	lose_text = span_danger("The memory of the lash fades.")
	medical_record_text = "Patient bears old scarring consistent with long-term servitude."

/datum/quirk/modular/trait_bunker_bred
	name = "Bunker Bred"
	desc = "You grew up behind sealed doors, drilled in upkeep and repair: +1 Intelligence and timed tasks such as crafting and repairs finish 5% quicker. The open sky still unnerves you: -1 Perception outdoors."
	value = 0
	is_trait = TRUE
	special_mods = list("i" = 1)
	physio_mult = list("do_after_speed" = 0.95)
	gain_text = span_notice("Every machine hums a lesson you learned by heart.")
	lose_text = span_danger("The old maintenance routines fade from memory.")
	medical_record_text = "Patient shows formal technical training and mild agoraphobia."

/datum/quirk/modular/trait_bunker_bred/on_process()
	var/area/A = get_area(quirk_holder)
	if(!A)
		return
	set_cond_special(A.outdoors ? "outdoors" : "indoors", A.outdoors ? list("p" = -1) : null)

/datum/quirk/modular/trait_clinic_raised
	name = "Clinic Raised"
	desc = "You grew up in a free clinic and library, learning from healers and teachers: +1 Intelligence and +1 Perception. Books are no substitute for a hard day's work: -1 Strength and -1 Agility."
	value = 0
	is_trait = TRUE
	special_mods = list("i" = 1, "p" = 1, "s" = -1, "a" = -1)
	gain_text = span_notice("Knowledge is the only thing that has ever saved anyone.")
	lose_text = span_danger("The lessons of your teachers fade.")
	medical_record_text = "Patient is well-read and physically unremarkable."

/datum/quirk/modular/trait_khan_past
	name = "Khan Past"
	desc = "You were raised among the Great Khans: +1 Strength and +1 Endurance. Raiding taught you little else: -1 Charisma and -1 Intelligence."
	value = 0
	is_trait = TRUE
	special_mods = list("s" = 1, "e" = 1, "c" = -1, "i" = -1)
	gain_text = span_notice("Violence is the only language you were ever taught.")
	lose_text = span_danger("The Khan's lessons feel far away.")
	medical_record_text = "Patient shows multiple old injuries consistent with gang violence."

/* ------------------------------ Ranked Perk families ------------------------------ */

/datum/quirk/modular/toughness_rank1
	name = "Toughness I"
	desc = "You've learned to take a hit. Flat 4% damage resistance."
	value = 2
	physio_add = list("damage_resistance" = 4)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("You feel tougher.")
	lose_text = span_danger("You feel less tough.")

/datum/quirk/modular/toughness_rank2
	name = "Toughness II"
	desc = "Hits just bounce off you. Flat 8% damage resistance. Requires Toughness I."
	value = 4
	requires_quirk = "Toughness I"
	physio_add = list("damage_resistance" = 8)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 7
	gain_text = span_notice("You feel much tougher.")
	lose_text = span_danger("You feel less tough.")

/datum/quirk/modular/toughness_rank3
	name = "Toughness III"
	desc = "You're a living wall. Flat 12% damage resistance. Requires Toughness II."
	value = 6
	requires_quirk = "Toughness II"
	physio_add = list("damage_resistance" = 12)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 8
	gain_text = span_notice("You feel nearly unbreakable.")
	lose_text = span_danger("You feel less tough.")

/datum/quirk/modular/actionboy_rank1
	name = "Action Boy/Girl I"
	desc = "You tire out slower. Stamina damage reduced by 8%."
	value = 2
	physio_mult = list("stamina_mod" = 0.92)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("You feel tireless.")
	lose_text = span_danger("You feel more easily tired.")

/datum/quirk/modular/actionboy_rank2
	name = "Action Boy/Girl II"
	desc = "You barely feel fatigue. Stamina damage reduced by 16%. Requires Action Boy/Girl I."
	value = 4
	requires_quirk = "Action Boy/Girl I"
	physio_mult = list("stamina_mod" = 0.84)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("You feel almost tireless.")
	lose_text = span_danger("You feel more easily tired.")

/datum/quirk/modular/actionboy_rank3
	name = "Action Boy/Girl III"
	desc = "Fatigue is a rumor. Stamina damage reduced by 24%. Requires Action Boy/Girl II."
	value = 6
	requires_quirk = "Action Boy/Girl II"
	physio_mult = list("stamina_mod" = 0.76)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 8
	gain_text = span_notice("You feel unstoppable.")
	lose_text = span_danger("You feel more easily tired.")

/datum/quirk/modular/survivalist_rank1
	name = "Survivalist I"
	desc = "You make food last and weather the elements. 10% less hunger, 10% less heat and cold damage."
	value = 2
	physio_mult = list("hunger_mod" = 0.9, "heat_mod" = 0.9, "cold_mod" = 0.9)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("You feel well-prepared for the Wasteland.")
	lose_text = span_danger("You feel less prepared for the Wasteland.")

/datum/quirk/modular/survivalist_rank2
	name = "Survivalist II"
	desc = "20% less hunger, 20% less heat and cold damage. Requires Survivalist I."
	value = 4
	requires_quirk = "Survivalist I"
	physio_mult = list("hunger_mod" = 0.8, "heat_mod" = 0.8, "cold_mod" = 0.8)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 7
	gain_text = span_notice("You feel very well-prepared for the Wasteland.")
	lose_text = span_danger("You feel less prepared for the Wasteland.")

/datum/quirk/modular/survivalist_rank3
	name = "Survivalist III"
	desc = "30% less hunger, 30% less heat and cold damage. Requires Survivalist II."
	value = 6
	requires_quirk = "Survivalist II"
	physio_mult = list("hunger_mod" = 0.7, "heat_mod" = 0.7, "cold_mod" = 0.7)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 8
	gain_text = span_notice("The Wasteland holds no surprises for you.")
	lose_text = span_danger("You feel less prepared for the Wasteland.")

/datum/quirk/modular/silentrun_rank1
	name = "Silent Running I"
	desc = "You've learned to run without pounding the ground. While running, hostile mobs hear you 25% less."
	value = 2
	trait_flags = list(TRAIT_SILENT_RUN_RANK1)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 4
	gain_text = span_notice("You run on the balls of your feet.")
	lose_text = span_danger("Your running gets noisy again.")

/datum/quirk/modular/silentrun_rank2
	name = "Silent Running II"
	desc = "While running, hostile mobs hear you 45% less. Requires Silent Running I."
	value = 4
	requires_quirk = "Silent Running I"
	trait_flags = list(TRAIT_SILENT_RUN_RANK2)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("You run almost silently.")
	lose_text = span_danger("Your running gets noisy again.")

/datum/quirk/modular/silentrun_rank3
	name = "Silent Running III"
	desc = "While running, hostile mobs hear you 60% less. Requires Silent Running II."
	value = 6
	requires_quirk = "Silent Running II"
	trait_flags = list(TRAIT_SILENT_RUN_RANK3)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 8
	gain_text = span_notice("You run like a ghost.")
	lose_text = span_danger("Your running gets noisy again.")

/datum/quirk/modular/fixit_rank1
	name = "Mr. Fixit I"
	desc = "You work with your hands. Timed actions (repairs, building, crafting) finish 10% faster."
	value = 2
	physio_mult = list("do_after_speed" = 0.9)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("Your hands know what to do.")
	lose_text = span_danger("Your hands feel less sure.")

/datum/quirk/modular/fixit_rank2
	name = "Mr. Fixit II"
	desc = "Timed actions finish 20% faster. Requires Mr. Fixit I."
	value = 4
	requires_quirk = "Mr. Fixit I"
	physio_mult = list("do_after_speed" = 0.8)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 7
	gain_text = span_notice("You fix things on instinct.")
	lose_text = span_danger("Your hands feel less sure.")

/datum/quirk/modular/fixit_rank3
	name = "Mr. Fixit III"
	desc = "Timed actions finish 30% faster. Requires Mr. Fixit II."
	value = 6
	requires_quirk = "Mr. Fixit II"
	physio_mult = list("do_after_speed" = 0.7)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 8
	gain_text = span_notice("Nothing stays broken around you.")
	lose_text = span_danger("Your hands feel less sure.")

/datum/quirk/modular/leadbelly_rank1
	name = "Lead Belly I"
	desc = "Your stomach has seen worse. Toxin damage (including from bad food and water) reduced by 10%."
	value = 2
	physio_mult = list("tox_mod" = 0.9)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 4
	gain_text = span_notice("Your stomach feels like lead.")
	lose_text = span_danger("Your stomach feels delicate again.")

/datum/quirk/modular/leadbelly_rank2
	name = "Lead Belly II"
	desc = "Toxin damage reduced by 20%. Requires Lead Belly I."
	value = 4
	requires_quirk = "Lead Belly I"
	physio_mult = list("tox_mod" = 0.8)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("You could eat rust and ask for seconds.")
	lose_text = span_danger("Your stomach feels delicate again.")

/datum/quirk/modular/leadbelly_rank3
	name = "Lead Belly III"
	desc = "Toxin damage reduced by 30%. Requires Lead Belly II."
	value = 6
	requires_quirk = "Lead Belly II"
	physio_mult = list("tox_mod" = 0.7)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 8
	gain_text = span_notice("Your gut is made of iron.")
	lose_text = span_danger("Your stomach feels delicate again.")

/* ------------------------------ Loot & Economy (Batch A) ------------------------------ */

/datum/quirk/modular/fortune_finder_rank1
	name = "Fortune Finder I"
	desc = "Fortune favours you. Scavenging and trash piles have a 15% chance to reroll toward rarer loot."
	value = 2
	trait_flags = list(TRAIT_FORTUNE_FINDER_RANK1)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 4
	gain_text = span_notice("You've got a feeling about the next pile of junk.")
	lose_text = span_danger("Your luck with scavenging runs dry.")

/datum/quirk/modular/fortune_finder_rank2
	name = "Fortune Finder II"
	desc = "30% chance to reroll toward rarer loot. Requires Fortune Finder I."
	value = 4
	requires_quirk = "Fortune Finder I"
	trait_flags = list(TRAIT_FORTUNE_FINDER_RANK2)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 6
	gain_text = span_notice("Good stuff just seems to find you.")
	lose_text = span_danger("Your luck with scavenging runs dry.")

/datum/quirk/modular/fortune_finder_rank3
	name = "Fortune Finder III"
	desc = "45% chance to reroll toward rarer loot. Requires Fortune Finder II."
	value = 6
	requires_quirk = "Fortune Finder II"
	trait_flags = list(TRAIT_FORTUNE_FINDER_RANK3)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 8
	gain_text = span_notice("You could find treasure in a landfill fire.")
	lose_text = span_danger("Your luck with scavenging runs dry.")

/datum/quirk/modular/scrounger_rank1
	name = "Scrounger I"
	desc = "Scavenging has a 10% chance, and trash piles a 15% chance, to turn up extra ammo or parts."
	value = 2
	trait_flags = list(TRAIT_SCROUNGER_RANK1)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 4
	gain_text = span_notice("You never leave a pile without checking the corners.")
	lose_text = span_danger("You stop checking the corners.")

/datum/quirk/modular/scrounger_rank2
	name = "Scrounger II"
	desc = "20% scavenging chance, 30% trash pile chance for extras. Requires Scrounger I."
	value = 4
	requires_quirk = "Scrounger I"
	trait_flags = list(TRAIT_SCROUNGER_RANK2)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 6
	gain_text = span_notice("Nothing goes to waste around you.")
	lose_text = span_danger("You stop checking the corners.")

/datum/quirk/modular/scrounger_rank3
	name = "Scrounger III"
	desc = "30% scavenging chance, 45% trash pile chance for extras. Requires Scrounger II."
	value = 6
	requires_quirk = "Scrounger II"
	trait_flags = list(TRAIT_SCROUNGER_RANK3)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 7
	gain_text = span_notice("You could strip a vault of its bolts.")
	lose_text = span_danger("You stop checking the corners.")

/datum/quirk/modular/trader_rank1
	name = "Trader I"
	desc = "You haggle well. Vending machine prices are 8% lower."
	value = 2
	trait_flags = list(TRAIT_TRADER_RANK1)
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 5
	gain_text = span_notice("You know exactly how much to push on a price.")
	lose_text = span_danger("Your haggling instincts fade.")

/datum/quirk/modular/trader_rank2
	name = "Trader II"
	desc = "Vending machine prices are 15% lower. Requires Trader I."
	value = 4
	requires_quirk = "Trader I"
	trait_flags = list(TRAIT_TRADER_RANK2)
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 7
	gain_text = span_notice("Merchants dread seeing you coming.")
	lose_text = span_danger("Your haggling instincts fade.")

/datum/quirk/modular/leader_rank1
	name = "Leader I"
	desc = "Your party aura is one tier stronger while you lead a party, which also unlocks stronger auras sooner."
	value = 3
	trait_flags = list(TRAIT_LEADER_RANK1)
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 6
	gain_text = span_notice("People instinctively look to you for direction.")
	lose_text = span_danger("Your commanding presence wanes.")

/datum/quirk/modular/leader_rank2
	name = "Leader II"
	desc = "Your party aura is two tiers stronger, and you can lead one more member. Requires Leader I."
	value = 5
	requires_quirk = "Leader I"
	trait_flags = list(TRAIT_LEADER_RANK2)
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 8
	gain_text = span_notice("Others follow you without being asked.")
	lose_text = span_danger("Your commanding presence wanes.")

/datum/quirk/modular/scavengers_eye
	name = "Scavenger's Eye"
	desc = "You spot the good stuff fast. Scavenging takes 20% less time."
	value = 2
	trait_flags = list(TRAIT_SCAVENGERS_EYE)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("Your eyes pick out salvage like it's glowing.")
	lose_text = span_danger("Salvage blends back into the clutter.")

/datum/quirk/modular/junk_rattler
	name = "Junk Rattler"
	desc = "35% chance of extra components when salvaging or disassembling items."
	value = 2
	trait_flags = list(TRAIT_JUNK_RATTLER)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 4
	gain_text = span_notice("You know where every spare part hides.")
	lose_text = span_danger("You forget where the spare parts hide.")

/datum/quirk/modular/ammo_smith
	name = "Ammo Smith"
	desc = "Reloading benches use 10% less material for your work."
	value = 2
	trait_flags = list(TRAIT_AMMO_SMITH)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("You can make every grain of powder count.")
	lose_text = span_danger("You waste powder again.")

/datum/quirk/modular/efficient_builder
	name = "Efficient Builder"
	desc = "You get more out of what you've got. Stack recipes built through the Build Menu use 15% less material."
	value = 2
	trait_flags = list(TRAIT_EFFICIENT_BUILDER)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("You can see exactly how little you need to get the job done.")
	lose_text = span_danger("You start overbuilding again.")

/* ------------------------------ Combat Modifiers (Batch B) ------------------------------ */

/datum/quirk/modular/sniper_rank1
	name = "Sniper I"
	desc = "Scoped or zoomed guns have 15% less spread."
	value = 3
	trait_flags = list(TRAIT_SNIPER_RANK1)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 6
	gain_text = span_notice("You steady your breathing and the crosshairs settle.")
	lose_text = span_danger("Your scoped shots feel less certain.")

/datum/quirk/modular/sniper_rank2
	name = "Sniper II"
	desc = "Scoped or zoomed guns have 30% less spread. Requires Sniper I."
	value = 5
	requires_quirk = "Sniper I"
	trait_flags = list(TRAIT_SNIPER_RANK2)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 8
	gain_text = span_notice("One shot, one kill.")
	lose_text = span_danger("Your scoped shots feel less certain.")

/datum/quirk/modular/commando_rank1
	name = "Commando I"
	desc = "Automatic and burst-fire guns have 12% less spread."
	value = 3
	trait_flags = list(TRAIT_COMMANDO_RANK1)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("Full-auto feels like second nature.")
	lose_text = span_danger("Your hip-fire control fades.")

/datum/quirk/modular/commando_rank2
	name = "Commando II"
	desc = "Automatic and burst-fire guns have 24% less spread. Requires Commando I."
	value = 5
	requires_quirk = "Commando I"
	trait_flags = list(TRAIT_COMMANDO_RANK2)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("You ride the recoil like a wave.")
	lose_text = span_danger("Your hip-fire control fades.")

/datum/quirk/modular/gunslinger_rank1
	name = "Gunslinger I"
	desc = "One-handed guns have 12% less spread and a 8% shorter delay between shots."
	value = 3
	trait_flags = list(TRAIT_GUNSLINGER_RANK1)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("Your sidearm feels like part of your hand.")
	lose_text = span_danger("Your sidearm feels clumsy again.")

/datum/quirk/modular/gunslinger_rank2
	name = "Gunslinger II"
	desc = "One-handed guns have 24% less spread and a 16% shorter delay between shots. Requires Gunslinger I."
	value = 5
	requires_quirk = "Gunslinger I"
	trait_flags = list(TRAIT_GUNSLINGER_RANK2)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("Fast on the draw, faster on the trigger.")
	lose_text = span_danger("Your sidearm feels clumsy again.")

/datum/quirk/modular/heavy_gunner_rank1
	name = "Heavy Gunner I"
	desc = "Bulky and heavy guns have 12% less spread."
	value = 3
	trait_flags = list(TRAIT_HEAVY_GUNNER_RANK1)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 6
	gain_text = span_notice("Heavy weapons feel lighter in your hands.")
	lose_text = span_danger("Heavy weapons feel unwieldy again.")

/datum/quirk/modular/heavy_gunner_rank2
	name = "Heavy Gunner II"
	desc = "Bulky and heavy guns have 24% less spread. Requires Heavy Gunner I."
	value = 5
	requires_quirk = "Heavy Gunner I"
	trait_flags = list(TRAIT_HEAVY_GUNNER_RANK2)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 8
	gain_text = span_notice("You could fire a minigun from the hip all day.")
	lose_text = span_danger("Heavy weapons feel unwieldy again.")

/datum/quirk/modular/blademaster_rank1
	name = "Blademaster I"
	desc = "Edged melee weapons deal 10% more damage."
	value = 2
	trait_flags = list(TRAIT_BLADEMASTER_RANK1)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("You know where a blade bites best.")
	lose_text = span_danger("Your blade technique dulls.")

/datum/quirk/modular/blademaster_rank2
	name = "Blademaster II"
	desc = "Edged melee weapons deal 20% more damage. Requires Blademaster I."
	value = 4
	requires_quirk = "Blademaster I"
	trait_flags = list(TRAIT_BLADEMASTER_RANK2)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("Your cuts flow without effort.")
	lose_text = span_danger("Your blade technique dulls.")

/datum/quirk/modular/blademaster_rank3
	name = "Blademaster III"
	desc = "Edged melee weapons deal 30% more damage. Requires Blademaster II."
	value = 6
	requires_quirk = "Blademaster II"
	trait_flags = list(TRAIT_BLADEMASTER_RANK3)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 8
	gain_text = span_notice("The blade is an extension of your will.")
	lose_text = span_danger("Your blade technique dulls.")

/datum/quirk/modular/brawler_rank1
	name = "Brawler I"
	desc = "Unarmed punches deal 10% more damage."
	value = 2
	trait_flags = list(TRAIT_BRAWLER_RANK1)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 5
	gain_text = span_notice("You've learned how to put your weight behind a punch.")
	lose_text = span_danger("Your punches lose their snap.")

/datum/quirk/modular/brawler_rank2
	name = "Brawler II"
	desc = "Unarmed punches deal 20% more damage. Requires Brawler I."
	value = 4
	requires_quirk = "Brawler I"
	trait_flags = list(TRAIT_BRAWLER_RANK2)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 7
	gain_text = span_notice("Your fists hit like hammers.")
	lose_text = span_danger("Your punches lose their snap.")

/datum/quirk/modular/brawler_rank3
	name = "Brawler III"
	desc = "Unarmed punches deal 30% more damage. Requires Brawler II."
	value = 6
	requires_quirk = "Brawler II"
	trait_flags = list(TRAIT_BRAWLER_RANK3)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 8
	gain_text = span_notice("You could crack a wall with a straight right.")
	lose_text = span_danger("Your punches lose their snap.")

/datum/quirk/modular/steady_aim
	name = "Steady Aim"
	desc = "Guns have 15% less spread while you're standing still."
	value = 2
	trait_flags = list(TRAIT_STEADY_AIM)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("You plant your feet and the barrel stops swaying.")
	lose_text = span_danger("Your aim wavers when you stop.")

/datum/quirk/modular/quick_draw
	name = "Quick Draw"
	desc = "Guns are ready to fire 40% faster after being drawn."
	value = 2
	trait_flags = list(TRAIT_QUICK_DRAW)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("Your hand finds your gun before you think about it.")
	lose_text = span_danger("Your draw slows down.")

/datum/quirk/modular/concentrated_fire
	name = "Concentrated Fire"
	desc = "Shots at the same target in quick succession deal up to 20% more damage (4% per consecutive shot)."
	value = 3
	trait_flags = list(TRAIT_CONCENTRATED_FIRE)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 6
	gain_text = span_notice("You focus on one target and the rounds find the same spot.")
	lose_text = span_danger("Your focus scatters.")

/datum/quirk/modular/follow_through
	name = "Follow Through"
	desc = "Gunshots fired within a second of moving deal 10% more damage."
	value = 2
	trait_flags = list(TRAIT_FOLLOW_THROUGH)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("You learn to fire with your momentum instead of against it.")
	lose_text = span_danger("Your shots stop carrying your momentum.")

/* ------------------------------ Gun, melee and explosive specialists ------------------------------ */

/datum/quirk/modular/rapid_reload
	name = "Rapid Reload"
	desc = "You swap magazines and clear jams 25% faster."
	value = 2
	trait_flags = list(TRAIT_RAPID_RELOAD)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("Your hands know the magazine well before your eyes do.")
	lose_text = span_danger("Your reloads slow back down.")

/datum/quirk/modular/run_n_gun
	name = "Run n' Gun"
	desc = "One-handed guns have 20% less spread while you are moving. Requires Gunslinger I."
	value = 3
	prereq_names = "Gunslinger I"
	trait_flags = list(TRAIT_RUN_N_GUN)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("You learn to shoot between footfalls.")
	lose_text = span_danger("You need to plant your feet to shoot again.")

/datum/quirk/modular/shotgun_surgeon
	name = "Shotgun Surgeon"
	desc = "Pellet weapons spread 25% tighter and each pellet deals 10% more damage."
	value = 2
	trait_flags = list(TRAIT_SHOTGUN_SURGEON)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("You know exactly where a shotgun pattern will land.")
	lose_text = span_danger("Your shotgun patterns widen again.")

/datum/quirk/modular/laser_commander
	name = "Laser Commander"
	desc = "Energy weapons drain 20% less charge per shot while you hold them. Requires Science! I."
	value = 3
	prereq_names = "Science! I"
	trait_flags = list(TRAIT_LASER_COMMANDER)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 6
	gain_text = span_notice("You get far more out of a fusion cell than the manual says is possible.")
	lose_text = span_danger("Your cells drain at the usual rate again.")

/datum/quirk/modular/opening_shot
	name = "Opening Shot"
	desc = "The first shot after three seconds without firing deals 25% more damage. Cannot be taken with Fast Shot."
	value = 3
	trait_flags = list(TRAIT_OPENING_SHOT)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 7
	gain_text = span_notice("You learn to make the first shot count.")
	lose_text = span_danger("Your first shot is no longer special.")

/datum/quirk/modular/piercing_strike
	name = "Piercing Strike"
	desc = "Your melee and unarmed hits ignore 15% of the target's armor. Requires Brawler II or Blademaster II."
	value = 3
	prereq_names = "Brawler II|Blademaster II"
	trait_flags = list(TRAIT_PIERCING_STRIKE)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("You find the gaps in the armor.")
	lose_text = span_danger("You stop finding the gaps in armor.")

/datum/quirk/modular/super_slam
	name = "Super Slam!"
	desc = "Hits with heavy blunt melee weapons have a 15% chance to knock the target down for 2 seconds. Requires Big Leagues."
	value = 3
	prereq_names = "Big Leagues"
	trait_flags = list(TRAIT_SUPER_SLAM)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 7
	gain_text = span_notice("You swing for the fences, and people fall over.")
	lose_text = span_danger("Your swings stop knocking people off their feet.")

/datum/quirk/modular/paralyzing_palm
	name = "Paralyzing Palm"
	desc = "Your unarmed strikes have a 10% chance to knock the target down for 2 seconds. Requires Brawler II."
	value = 3
	prereq_names = "Brawler II"
	trait_flags = list(TRAIT_PARALYZING_PALM)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("You learn where the nerves run.")
	lose_text = span_danger("You forget where the nerves run.")

/datum/quirk/modular/riposte
	name = "Riposte"
	desc = "When you dodge or block a melee attack, your next hit within a few seconds deals 50% more damage. Requires Dodger I."
	value = 3
	prereq_names = "Dodger I"
	trait_flags = list(TRAIT_RIPOSTE)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("Every miss against you is an opening.")
	lose_text = span_danger("You stop punishing your opponents' misses.")

/datum/quirk/modular/grenadier
	name = "Grenadier"
	desc = "Grenades you prime have a 40% shorter fuse. Requires Demolition Expert I."
	value = 2
	prereq_names = "Demolition Expert I"
	trait_flags = list(TRAIT_GRENADIER)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("You can feel a fuse's length in your hand.")
	lose_text = span_danger("Fuses stop feeling short in your hand.")

/datum/quirk/modular/hit_the_deck
	name = "Hit the Deck"
	desc = "You take 30% less damage from explosions while lying down."
	value = 2
	trait_flags = list(TRAIT_HIT_THE_DECK)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("When the whistle comes, your body hits the dirt before your mind catches up.")
	lose_text = span_danger("Your instinct to hit the dirt fades.")

/* ------------------------------ Power Attack specialists ------------------------------ */
//Power Attacks are charged heavy swings (hold the attack, release on a target). Each perk below supports one lane:
//Heavy Strike/Breaker (armor), Cleave (crowds), Guard Break (control), Execute (finishers), Lunge (mobility), or the whole system.

/datum/quirk/modular/snap_swing
	name = "Snap Swing"
	desc = "Your Power Attacks wind up 25% faster, stacking with Agility. A shorter windup means fewer chances to be hit while charging."
	value = 3
	trait_flags = list(TRAIT_SNAP_SWING)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("You stop winding up and start snapping through.")
	lose_text = span_danger("Your heavy swings take their usual time to build.")

/datum/quirk/modular/conserve_strength
	name = "Conserve Strength"
	desc = "Power Attacks cost 25% less stamina, and a Power Attack that hits nothing refunds all of its stamina instead of half."
	value = 2
	trait_flags = list(TRAIT_CONSERVE_STRENGTH)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("You learn to spend your strength only where it counts.")
	lose_text = span_danger("Heavy swings drain you as much as they used to.")

/datum/quirk/modular/momentum
	name = "Momentum"
	desc = "When a fully charged Power Attack connects, your next hit within 2 seconds deals 50% more damage. This is the same bonus Riposte gives and the two do not stack."
	value = 3
	trait_flags = list(TRAIT_MOMENTUM)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 7
	gain_text = span_notice("Your swing carries you straight into the next one.")
	lose_text = span_danger("Your swings stop carrying into one another.")

/datum/quirk/modular/sweeping_arc
	name = "Sweeping Arc"
	desc = "Cleave hits everyone next to your target for as much damage as the target takes, instead of 75%."
	value = 2
	trait_flags = list(TRAIT_SWEEPING_ARC)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 7
	gain_text = span_notice("You swing wide, and nobody in reach is safe.")
	lose_text = span_danger("Your wide swings lose their bite.")

/datum/quirk/modular/headsman
	name = "Headsman"
	desc = "Execute never hits weaker than a normal swing, even on healthy targets, and it also finishes anyone below 35% health as if they were downed."
	value = 2
	trait_flags = list(TRAIT_HEADSMAN)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 6
	gain_text = span_notice("You can see exactly when a fight is ready to be ended.")
	lose_text = span_danger("You lose your eye for the killing blow.")

/datum/quirk/modular/concussive_blow
	name = "Concussive Blow"
	desc = "A fully charged Guard Break also staggers your target for 2 seconds, slowing them and breaking their rhythm."
	value = 3
	trait_flags = list(TRAIT_CONCUSSIVE_BLOW)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 7
	gain_text = span_notice("Your heavy blows rattle more than the guard.")
	lose_text = span_danger("Your blows stop rattling your targets.")

/datum/quirk/modular/pounce
	name = "Pounce"
	desc = "Lunge carries you 1 tile further, and you are no longer staggered when a Lunge falls short of its target."
	value = 2
	trait_flags = list(TRAIT_POUNCE)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("You close distance like a coiled spring.")
	lose_text = span_danger("Your lunges lose their spring.")

/* ------------------------------ Defense & Detection (Batch C) ------------------------------ */

/datum/quirk/modular/dodger_rank1
	name = "Dodger I"
	desc = "6% chance to completely avoid a melee attack."
	value = 3
	trait_flags = list(TRAIT_DODGER_RANK1)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("You start moving before the blow lands.")
	lose_text = span_danger("Your reflexes dull.")

/datum/quirk/modular/dodger_rank2
	name = "Dodger II"
	desc = "12% chance to completely avoid a melee attack. Requires Dodger I."
	value = 5
	requires_quirk = "Dodger I"
	trait_flags = list(TRAIT_DODGER_RANK2)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 7
	gain_text = span_notice("Blows seem to slow down around you.")
	lose_text = span_danger("Your reflexes dull.")

/datum/quirk/modular/awareness_rank1
	name = "Awareness I"
	desc = "10% chance to spot a landmine in time to step around it, and sneak vision cones appear 1 tile further out."
	value = 2
	trait_flags = list(TRAIT_AWARENESS_RANK1)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("You notice small details others walk past.")
	lose_text = span_danger("You stop noticing the little things.")

/datum/quirk/modular/awareness_rank2
	name = "Awareness II"
	desc = "20% chance to spot a landmine, and cones appear 2 tiles further out. Requires Awareness I."
	value = 4
	requires_quirk = "Awareness I"
	trait_flags = list(TRAIT_AWARENESS_RANK2)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 7
	gain_text = span_notice("Nothing escapes your attention.")
	lose_text = span_danger("You stop noticing the little things.")

/datum/quirk/modular/awareness_rank3
	name = "Awareness III"
	desc = "30% chance to spot a landmine, and cones appear 3 tiles further out. Requires Awareness II."
	value = 6
	requires_quirk = "Awareness II"
	trait_flags = list(TRAIT_AWARENESS_RANK3)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 8
	gain_text = span_notice("You feel the whole room at once.")
	lose_text = span_danger("You stop noticing the little things.")

/datum/quirk/modular/scout_rank1
	name = "Scout I"
	desc = "Sneak vision cones of hostile creatures appear 3 tiles further out."
	value = 2
	trait_flags = list(TRAIT_SCOUT_RANK1)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("You read the land ahead of you.")
	lose_text = span_danger("Your long-range scouting skills fade.")

/datum/quirk/modular/scout_rank2
	name = "Scout II"
	desc = "Sneak vision cones appear 5 tiles further out. Requires Scout I."
	value = 4
	requires_quirk = "Scout I"
	trait_flags = list(TRAIT_SCOUT_RANK2)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 7
	gain_text = span_notice("You can feel trouble before you see it.")
	lose_text = span_danger("Your long-range scouting skills fade.")

/datum/quirk/modular/scout_rank3
	name = "Scout III"
	desc = "Sneak vision cones appear 7 tiles further out. Requires Scout II."
	value = 6
	requires_quirk = "Scout II"
	trait_flags = list(TRAIT_SCOUT_RANK3)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 8
	gain_text = span_notice("The wasteland holds no secrets from you.")
	lose_text = span_danger("Your long-range scouting skills fade.")

/datum/quirk/modular/shadow_rank1
	name = "Shadow I"
	desc = "Your movement noise is a further 15% lower while sneaking."
	value = 3
	trait_flags = list(TRAIT_SHADOW_RANK1)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("You move like a whisper.")
	lose_text = span_danger("Your footsteps get louder.")

/datum/quirk/modular/shadow_rank2
	name = "Shadow II"
	desc = "Your movement noise is a further 30% lower while sneaking. Requires Shadow I."
	value = 5
	requires_quirk = "Shadow I"
	trait_flags = list(TRAIT_SHADOW_RANK2)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 8
	gain_text = span_notice("You are the dark between the lights.")
	lose_text = span_danger("Your footsteps get louder.")

/datum/quirk/modular/eagle_eye
	name = "Eagle Eye"
	desc = "Looking down a scope shows you one tile further ahead."
	value = 2
	trait_flags = list(TRAIT_EAGLE_EYE)
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 6
	gain_text = span_notice("Distant things sharpen into focus.")
	lose_text = span_danger("Distant things blur again.")

/datum/quirk/modular/medic_rank1
	name = "Medic I"
	desc = "Medical items heal 10% more and apply 12% faster."
	value = 3
	trait_flags = list(TRAIT_MEDIC_RANK1)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 4
	gain_text = span_notice("You know your way around a wound.")
	lose_text = span_danger("Your medical know-how fades.")

/datum/quirk/modular/medic_rank2
	name = "Medic II"
	desc = "Medical items heal 20% more and apply 24% faster. Requires Medic I."
	value = 4
	requires_quirk = "Medic I"
	trait_flags = list(TRAIT_MEDIC_RANK2)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 6
	gain_text = span_notice("Your hands move with practiced certainty.")
	lose_text = span_danger("Your medical know-how fades.")

/datum/quirk/modular/medic_rank3
	name = "Medic III"
	desc = "Medical items heal 30% more and apply 36% faster. Requires Medic II."
	value = 5
	requires_quirk = "Medic II"
	trait_flags = list(TRAIT_MEDIC_RANK3)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 8
	gain_text = span_notice("You could patch up a corpse and make it complain.")
	lose_text = span_danger("Your medical know-how fades.")

/datum/quirk/modular/healer_rank1
	name = "Healer I"
	desc = "You perform surgery 12% faster."
	value = 3
	trait_flags = list(TRAIT_HEALER_RANK1)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("Surgical steps come easier to you.")
	lose_text = span_danger("Your surgical fluency fades.")

/datum/quirk/modular/healer_rank2
	name = "Healer II"
	desc = "You perform surgery 24% faster. Requires Healer I."
	value = 4
	requires_quirk = "Healer I"
	trait_flags = list(TRAIT_HEALER_RANK2)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 7
	gain_text = span_notice("You operate with calm precision.")
	lose_text = span_danger("Your surgical fluency fades.")

/datum/quirk/modular/mad_scientist_rank1
	name = "Mad Scientist I"
	desc = "Crafting takes 15% less time."
	value = 3
	trait_flags = list(TRAIT_MAD_SCIENTIST_RANK1)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 6
	gain_text = span_notice("Contraptions practically assemble themselves.")
	lose_text = span_danger("Your tinkering instincts fade.")

/datum/quirk/modular/mad_scientist_rank2
	name = "Mad Scientist II"
	desc = "Crafting takes 30% less time. Requires Mad Scientist I."
	value = 4
	requires_quirk = "Mad Scientist I"
	trait_flags = list(TRAIT_MAD_SCIENTIST_RANK2)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 8
	gain_text = span_notice("Genius and madness, in the right proportions.")
	lose_text = span_danger("Your tinkering instincts fade.")

/datum/quirk/modular/robotics_expert_rank1
	name = "Robotics Expert I"
	desc = "Salvaging machinery has a 20% chance of an extra drop, and welder and cable repairs mend 25% more."
	value = 3
	trait_flags = list(TRAIT_ROBOTICS_EXPERT_RANK1)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 6
	gain_text = span_notice("You can read a circuit board like a book.")
	lose_text = span_danger("Your robotics knowledge fades.")

/datum/quirk/modular/robotics_expert_rank2
	name = "Robotics Expert II"
	desc = "Salvaging machinery has a 40% chance of an extra drop, and welder and cable repairs mend 50% more. Requires Robotics Expert I."
	value = 4
	requires_quirk = "Robotics Expert I"
	trait_flags = list(TRAIT_ROBOTICS_EXPERT_RANK2)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 8
	gain_text = span_notice("Machines surrender their secrets to you.")
	lose_text = span_danger("Your robotics knowledge fades.")

/datum/quirk/modular/field_medic
	name = "Field Medic"
	desc = "Medical items apply 15% faster and heal 10% more."
	value = 3
	trait_flags = list(TRAIT_FIELD_MEDIC)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("You can patch a wound under fire.")
	lose_text = span_danger("Your field medicine fades.")

/datum/quirk/modular/weapon_maintenance
	name = "Weapon Maintenance"
	desc = "Jams and mechanical wear hurt your guns, chainsaws, saws and axes 40% less, and servicing any of them restores 30% more condition."
	value = 2
	trait_flags = list(TRAIT_WEAPON_MAINTENANCE)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("You treat your weapons with care.")
	lose_text = span_danger("You get sloppy with your weapons.")

/datum/quirk/modular/redline
	name = "Redline"
	desc = "The opposite of careful. While a fuel-powered melee tool in your hands is running low on fuel or badly worn, every landed hit adds a free bonus hit on top - but it also wears out and stalls out much faster while you push it like that."
	value = 2
	trait_flags = list(TRAIT_REDLINE)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("You've never met a machine you couldn't push past its limits.")
	lose_text = span_danger("You start babying machinery again.")

/datum/quirk/modular/steady_hands
	name = "Steady Hands"
	desc = "Your gun spread is 10% tighter."
	value = 2
	trait_flags = list(TRAIT_STEADY_HANDS)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("Your hands stop shaking.")
	lose_text = span_danger("Your hands begin to tremble.")

/datum/quirk/modular/more_criticals_rank1
	name = "More Criticals I"
	desc = "+3% critical hit chance with guns and melee."
	value = 3
	trait_flags = list(TRAIT_MORE_CRITICALS_RANK1)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 5
	gain_text = span_notice("You start spotting the soft spots.")
	lose_text = span_danger("You lose your eye for weak points.")

/datum/quirk/modular/more_criticals_rank2
	name = "More Criticals II"
	desc = "+6% critical hit chance with guns and melee. Requires More Criticals I."
	value = 4
	requires_quirk = "More Criticals I"
	trait_flags = list(TRAIT_MORE_CRITICALS_RANK2)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 7
	gain_text = span_notice("Openings in a fight seem to find you.")
	lose_text = span_danger("You lose your eye for weak points.")

/datum/quirk/modular/more_criticals_rank3
	name = "More Criticals III"
	desc = "+9% critical hit chance with guns and melee. Requires More Criticals II."
	value = 5
	requires_quirk = "More Criticals II"
	trait_flags = list(TRAIT_MORE_CRITICALS_RANK3)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 9
	gain_text = span_notice("Every shot and swing looks for the kill.")
	lose_text = span_danger("You lose your eye for weak points.")

/datum/quirk/modular/better_criticals
	name = "Better Criticals"
	desc = "Your critical hits deal x2 damage instead of x1.5."
	value = 4
	trait_flags = list(TRAIT_BETTER_CRITICALS)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 7
	gain_text = span_notice("When you land a good hit, you make it count.")
	lose_text = span_danger("Your good hits lose their sting.")

/datum/quirk/modular/lucky_pins
	name = "Lucky Pins"
	desc = "Bobby pins snap half as often and every lock gives you one extra attempt."
	value = 2
	trait_flags = list(TRAIT_LUCKY_PINS)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 6
	gain_text = span_notice("Locks just seem to give way for you.")
	lose_text = span_danger("Locks start to feel stubborn again.")

/datum/quirk/modular/jackpot
	name = "Jackpot"
	desc = "Slot machine wins pay 25% more, and a losing spin sometimes refunds its price."
	value = 1
	trait_flags = list(TRAIT_JACKPOT)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 7
	gain_text = span_notice("You feel the odds tilt in your favour.")
	lose_text = span_danger("Your winning streak dries up.")

/datum/quirk/modular/hot_streak
	name = "Hot Streak"
	desc = "A wrong terminal hack guess has a 25% chance to cost no attempt, and lucky breaks on hacks are 4% likelier."
	value = 3
	trait_flags = list(TRAIT_HOT_STREAK)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 8
	gain_text = span_notice("You can't seem to lose today.")
	lose_text = span_danger("Your hot streak goes cold.")

/datum/quirk/modular/lucky_break
	name = "Lucky Break"
	desc = "Your guns jam and cook off 40% less often."
	value = 3
	trait_flags = list(TRAIT_LUCKY_BREAK)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 6
	gain_text = span_notice("Your weapons never quite let you down.")
	lose_text = span_danger("Your weapons feel less reliable.")

/datum/quirk/modular/second_wind
	name = "Second Wind"
	desc = "When a blow would kill you, Luck gives you a chance to cling to life in critical condition instead, and nothing can finish you off for 5 seconds. The chance rises with your Luck, and it can only happen once every 10 minutes."
	value = 5
	trait_flags = list(TRAIT_SECOND_WIND)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 8
	gain_text = span_notice("Something has your back, even at the very end.")
	lose_text = span_danger("Your lucky streak with death runs out.")

/datum/quirk/modular/lucky_catch
	name = "Lucky Catch"
	desc = "Fish bite 15% more often, and a catch has a 20% chance to bring in a second fish."
	value = 2
	trait_flags = list(TRAIT_LUCKY_CATCH)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 5
	gain_text = span_notice("The fish seem eager to find your hook.")
	lose_text = span_danger("The fish get pickier again.")

/datum/quirk/modular/vein_finder
	name = "Vein Finder"
	desc = "Mining a rock has a 40% chance to turn up one extra ore."
	value = 2
	trait_flags = list(TRAIT_VEIN_FINDER)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 6
	gain_text = span_notice("You can feel where the good ore hides in the rock.")
	lose_text = span_danger("Rocks go back to keeping their secrets.")

/datum/quirk/modular/gamblers_eye
	name = "Gambler's Eye"
	desc = "When you roll dice, they land on the better of two rolls."
	value = 1
	trait_flags = list(TRAIT_GAMBLERS_EYE)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 6
	gain_text = span_notice("The dice just seem to know what you want.")
	lose_text = span_danger("The dice stop listening to you.")

/datum/quirk/modular/wild_card
	name = "Wild Card"
	desc = "A critical hit has a 30% chance to do something extra: knock the target off their feet or knock the item out of their hands."
	value = 3
	trait_flags = list(TRAIT_WILD_CARD)
	required_special_stat = "special_l"
	required_special_name = "Luck"
	required_special_value = 9
	gain_text = span_notice("You never know what you'll do next, and neither do they.")
	lose_text = span_danger("Your hits get predictable again.")

/datum/quirk/modular/water_wise
	name = "Water Wise"
	desc = "You get thirsty 25% more slowly, and your stomach holds 50% more water at once."
	value = 2
	trait_flags = list(TRAIT_WATER_WISE)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("You've learned to make every sip count.")
	lose_text = span_danger("You start to feel thirsty more often.")

/datum/quirk/modular/iron_stomach
	name = "Iron Stomach"
	desc = "Years of drinking whatever the Wasteland offers have toughened your gut: dirty water makes you sick 60% less often. It's still not good for you, and the rads are still rads."
	value = 2
	trait_flags = list(TRAIT_IRON_STOMACH)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("Your gut has seen worse than a muddy canteen.")
	lose_text = span_danger("Your stomach goes soft again.")
	medical_record_text = "Patient tolerates contaminated water unusually well."

/datum/quirk/modular/delicate_stomach
	name = "Delicate Stomach"
	desc = "Your gut never got used to the Wasteland: dirty water makes you sick 60% more often. Boil it, tablet it, or filter it."
	value = -1
	trait_flags = list(TRAIT_DELICATE_STOMACH)
	gain_text = span_danger("Your stomach turns at the thought of unclean water.")
	lose_text = span_notice("Your stomach settles.")
	medical_record_text = "Patient is highly prone to waterborne illness."

/datum/quirk/modular/hardy_metabolism
	name = "Hardy Metabolism"
	desc = "Your body wastes little when it mends: healing costs you half the water and food, thirst and hunger slow your recovery half as much, and the side effects of healers wear off twice as fast."
	value = 2
	trait_flags = list(TRAIT_HARDY_METABOLISM)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("Your body knows how to make a little go a long way.")
	lose_text = span_danger("Your body goes back to burning through everything it's given.")
	medical_record_text = "Patient's recovery is unusually economical."

/datum/quirk/modular/seasoned_user
	name = "Seasoned Chem-User"
	desc = "Your body is used to being patched up: repeated healing chems lose only half as much strength to tolerance."
	value = 2
	trait_flags = list(TRAIT_SEASONED_USER)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("Another dose, another day. Your body barely notices.")
	lose_text = span_danger("Your body starts to notice every dose again.")
	medical_record_text = "Patient shows high tolerance to repeated medication."

/datum/quirk/modular/cast_iron_constitution
	name = "Cast-Iron Constitution"
	desc = "Mixing chems rarely hurts you: stimulants on Med-X, and alcohol on painkillers, hit you 75% less often."
	value = 2
	trait_flags = list(TRAIT_CAST_IRON_CONSTITUTION)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 7
	gain_text = span_notice("Whatever you put in it, your body takes it in stride.")
	lose_text = span_danger("Your body starts to take your cocktails personally.")
	medical_record_text = "Patient tolerates drug interactions unusually well."

/datum/quirk/modular/frail_constitution
	name = "Frail Constitution"
	desc = "Your body doesn't respond well to medicine: healing chems work 15% worse, though you build tolerance to them half as fast."
	value = -1
	trait_flags = list(TRAIT_FRAIL_CONSTITUTION)
	gain_text = span_danger("You've never recovered quite as quickly as everyone else.")
	lose_text = span_notice("Your body starts to respond to medicine again.")
	medical_record_text = "Patient responds poorly to medication."

/datum/quirk/modular/needle_phobia
	name = "Needle Phobia"
	desc = "You can't relax with a needle in you: injected healers like stimpaks take a few seconds to take effect."
	value = -1
	trait_flags = list(TRAIT_NEEDLE_PHOBIA)
	gain_text = span_danger("Just the thought of a needle makes your skin crawl.")
	lose_text = span_notice("Needles don't bother you as much anymore.")
	medical_record_text = "Patient tenses badly when injected, delaying the effect of the drug."

/datum/quirk/modular/clean_living
	name = "Clean Living"
	desc = "You've never taken to chems: addiction builds up 40% more slowly."
	value = 2
	trait_flags = list(TRAIT_CLEAN_LIVING)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("Your body shrugs off the pull of a quick fix.")
	lose_text = span_danger("The cravings start to find a foothold again.")
	medical_record_text = "Patient shows unusual resistance to chemical dependence."

/datum/quirk/modular/careful_dosing
	name = "Careful Dosing"
	desc = "You know exactly how much is too much: you can take 25% more of any chem before it overdoses you."
	value = 2
	trait_flags = list(TRAIT_CAREFUL_DOSING)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 6
	gain_text = span_notice("You've got a feel for where the safe limit is.")
	lose_text = span_danger("You lose your feel for dosages.")
	medical_record_text = "Patient is careful and precise with dosages."

/datum/quirk/modular/detox_specialist
	name = "Detox Specialist"
	desc = "You know how to ease people off chems: Fixer and Jet Antidote leave you with far milder nausea and cramps."
	value = 1
	trait_flags = list(TRAIT_DETOX_SPECIALIST)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 5
	gain_text = span_notice("Detox treatments sit easier with you.")
	lose_text = span_danger("Detox treatments hit you hard again.")
	medical_record_text = "Patient tolerates detoxification treatment well."

/datum/quirk/modular/adrenaline_management
	name = "Adrenaline Management"
	desc = "Combat chems take less out of you: they build 40% less adrenal debt, and the crash slowdown lasts half as long."
	value = 2
	trait_flags = list(TRAIT_ADRENALINE_MANAGEMENT)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("You know how to ride the rush without burning out.")
	lose_text = span_danger("The comedowns start to hit you hard again.")
	medical_record_text = "Patient recovers unusually well from stimulant use."

/datum/quirk/modular/camper
	name = "Camper"
	desc = "Wood adds 50% more fuel to campfires, and you cook over them faster."
	value = 2
	trait_flags = list(TRAIT_CAMPER)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("A good fire is second nature to you.")
	lose_text = span_danger("Your campcraft fades.")

/datum/quirk/modular/quick_clean
	name = "Quick Clean"
	desc = "Soap cleans 40% faster."
	value = 1
	trait_flags = list(TRAIT_QUICK_CLEAN)
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 5
	gain_text = span_notice("You scrub with practiced efficiency.")
	lose_text = span_danger("Your scrubbing slows down.")

/* ------------------------------ Power Armor Training II ------------------------------ */
//Rank 1 is /datum/quirk/pa_wear (good.dm). Rank 2 needs both Strength and Intelligence 6.

/datum/quirk/modular/pa_wear_rank2
	name = "Power Armor Training II"
	desc = "You've mastered your suit's power systems. Power Armor fusion cells drain 15% slower. Requires Power Armor Training."
	value = 5
	requires_quirk = "Power Armor Training"
	trait_flags = list(TRAIT_PA_WEAR, TRAIT_PA_TRAINED_RANK2)
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 6
	required_special_stat_2 = "special_i"
	required_special_name_2 = "Intelligence"
	required_special_value_2 = 6
	gain_text = span_notice("You've got the suit's power systems down cold.")
	lose_text = span_danger("You forget the finer points of Power Armor operation.")

/* ------------------------------ Flat Positives (point-buy, all SPECIAL-locked) ------------------------------ */

/datum/quirk/modular/thick_skinned
	name = "Thick Skinned"
	desc = "Minor damage resistance (3%)."
	value = 2
	physio_add = list("damage_resistance" = 3)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 4
	gain_text = span_notice("Your skin feels a little tougher.")
	lose_text = span_danger("Your skin feels normal again.")

/* ------------------------------ More Wasteland Traits ------------------------------ */

/datum/quirk/modular/trait_hoarder
	name = "Hoarder"
	desc = "You never leave anything behind: +20% carry capacity and item slots in your bags, belts and pockets. But all that stuff weighs on you: -1 Agility."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_HOARDER)
	special_mods = list("a" = -1)
	gain_text = span_notice("You start eyeing everything as something you might need later.")
	lose_text = span_danger("You feel ready to let things go.")
	medical_record_text = "Patient compulsively collects and carries supplies."

/datum/quirk/modular/trait_hoarder/add()
	..()
	quirk_holder.queue_storage_overload_check()

/datum/quirk/modular/trait_hoarder/remove()
	..()
	quirk_holder?.queue_storage_overload_check()

/datum/quirk/modular/trait_finesse
	name = "Finesse"
	desc = "You aim for the weak points: +10% critical hit chance. But you lack the force to follow through: -2 melee damage and -10% projectile damage. Can't be taken with Built to Destroy."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_FINESSE)
	gain_text = span_notice("You start spotting the gaps in everything.")
	lose_text = span_danger("You stop seeing the gaps.")
	medical_record_text = "Patient demonstrates precise but light-handed combat habits."

/datum/quirk/modular/trait_built_to_destroy
	name = "Built to Destroy"
	desc = "You put everything you've got into every shot: +6% critical hit chance. But you're hard on your gear: your guns jam 40% more often. Can't be taken with Finesse."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_BUILT_TO_DESTROY)
	gain_text = span_notice("You feel like breaking something.")
	lose_text = span_danger("You feel gentler with your gear.")
	medical_record_text = "Patient is hard on equipment."

/datum/quirk/modular/trait_jinxed
	name = "Jinxed"
	desc = "Bad luck follows you around, and it doesn't care who it lands on. You and everyone within a few tiles of you fumble attacks and shots more often."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_JINXED)
	gain_text = span_danger("You get the distinct feeling something is about to go wrong.")
	lose_text = span_notice("The bad feeling lifts.")
	medical_record_text = "Patient is convinced they're cursed. Statistics are inconclusive."

/datum/quirk/modular/trait_bloody_mess
	name = "Bloody Mess"
	desc = "Violence around you is always gory: your critical hits spray blood and hit 15% harder than normal. People don't like being around that: -1 Charisma."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_BLOODY_MESS)
	special_mods = list("c" = -1)
	gain_text = span_notice("You've got a talent for making a scene.")
	lose_text = span_danger("Your violence feels tidier again.")
	medical_record_text = "Patient has an unsettling fixation on gore."

/datum/quirk/modular/trait_skilled
	name = "Skilled"
	desc = "You work quickly with your hands: everything that takes a moment to do, from crafting to salvaging, goes 15% faster. But you burn out quickly: stamina damage hits you 10% harder."
	value = 0
	is_trait = TRUE
	physio_mult = list("do_after_speed" = 0.85, "stamina_mod" = 1.1)
	gain_text = span_notice("Your hands know exactly what to do.")
	lose_text = span_danger("Your hands feel clumsier.")
	medical_record_text = "Patient has well-developed fine motor skills and a weak constitution."

/datum/quirk/modular/steady_breather
	name = "Steady Breather"
	desc = "Stamina damage reduced by 10%."
	value = 1
	physio_mult = list("stamina_mod" = 0.9)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 4
	gain_text = span_notice("Your breathing steadies.")
	lose_text = span_danger("Your breathing feels normal again.")

/datum/quirk/modular/cool_under_fire
	name = "Cool Under Fire"
	desc = "You shake off stuns and flinches 15% faster."
	value = 2
	physio_mult = list("stun_mod" = 0.85)
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("Nothing rattles you.")
	lose_text = span_danger("You feel rattled more easily.")

/datum/quirk/modular/adrenaline_rush
	name = "Adrenaline Rush"
	desc = "Below 35% health you gain 10% damage resistance and shrug off stamina damage."
	value = 2
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 5
	gain_text = span_notice("Your heart is ready to pound.")
	lose_text = span_danger("Your heart rate feels normal.")

/datum/quirk/modular/adrenaline_rush/on_process()
	if(health_fraction() < 0.35)
		set_dyn(list("damage_resistance" = 10, "stamina_mod" = -0.2))
	else
		set_dyn(null)

// FLEET FOOTED: damage is what triggers it (same victim-side signal as Flow State), so being hit is what
// gives a charging fighter the burst of speed to finish closing on a mob that is backing away.
/datum/quirk/modular/fleet_footed
	name = "Fleet Footed"
	desc = "Pain puts a spring in your step: for 3 seconds after you take a real wound (3+ brute or burn damage) you move noticeably faster, letting you run down mobs that keep falling back. It can trigger once every 6 seconds."
	value = 3
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 6
	gain_text = span_notice("Every hit just makes you want to move faster.")
	lose_text = span_danger("Getting hit slows you down again.")
	var/next_burst = 0

/datum/quirk/modular/fleet_footed/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_damage_taken))

/datum/quirk/modular/fleet_footed/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOB_APPLY_DAMAGE)
		quirk_holder.remove_movespeed_modifier(/datum/movespeed_modifier/fleet_footed)
	return ..()

/datum/quirk/modular/fleet_footed/proc/on_damage_taken(mob/living/source, damage, damagetype)
	SIGNAL_HANDLER
	// Only real wounds count, and a refractory period stops fire, bleeding or self-harm from holding the burst on permanently
	if(damage < 3 || (damagetype != BRUTE && damagetype != BURN) || world.time < next_burst)
		return
	next_burst = world.time + 6 SECONDS
	source.add_movespeed_modifier(/datum/movespeed_modifier/fleet_footed)
	addtimer(CALLBACK(src, PROC_REF(end_burst)), 3 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/quirk/modular/fleet_footed/proc/end_burst()
	quirk_holder?.remove_movespeed_modifier(/datum/movespeed_modifier/fleet_footed)

// The perks below are built on the attacker-side hooks from living/damage_procs.dm: COMSIG_MOB_LANDED_HIT (victim, damage, source)
// fires on whoever just damaged something with a melee item, bare hands or a projectile, and COMSIG_MOB_KILLED_MOB (victim)
// fires on the last mob that damaged a victim within KILL_CREDIT_WINDOW when it dies. New "on hit" / "on kill" perks should
// listen to those instead of adding new hooks to combat code.

/datum/quirk/modular/adrenal_kill
	name = "Adrenal Kill"
	desc = "Every kill feeds the rush: killing a hostile mob recovers stamina and heals 3% of your maximum health, at most once every 8 seconds. Only sturdy mobs (30+ health) count, so vermin don't feed it."
	value = 3
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("Every kill leaves you hungry for the next one.")
	lose_text = span_danger("Kills just feel like kills again.")
	/// Spawners and nests can feed kills endlessly, so the rush only triggers this often
	var/next_rush = 0

/datum/quirk/modular/adrenal_kill/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_MOB_KILLED_MOB, PROC_REF(on_kill))

/datum/quirk/modular/adrenal_kill/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOB_KILLED_MOB)
	return ..()

/datum/quirk/modular/adrenal_kill/proc/on_kill(mob/living/source, mob/living/victim)
	SIGNAL_HANDLER
	var/mob/living/simple_animal/hostile/M = victim
	if(!istype(M) || M.ckey || M.maxHealth < 30 || M.faction_check_mob(source) || world.time < next_rush)
		return
	next_rush = world.time + 8 SECONDS
	var/heal = source.maxHealth * 0.03
	source.adjustStaminaLoss(-10)
	source.adjustStaminaLossBuffered(-10)
	var/brute_heal = min(heal, source.getBruteLoss())
	source.adjustBruteLoss(-brute_heal)
	source.adjustFireLoss(-(heal - brute_heal))
	to_chat(source, span_notice("The kill sends a rush through you."))

/datum/quirk/modular/hunters_pursuit
	name = "Hunter's Pursuit"
	desc = "You can smell blood. After you hit a hostile mob that is below 40% health or trying to fall back, you move faster for 4 seconds so it can't get away."
	value = 2
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("Wounded prey is easy prey.")
	lose_text = span_danger("You lose the scent.")

/datum/quirk/modular/hunters_pursuit/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))

/datum/quirk/modular/hunters_pursuit/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOB_LANDED_HIT)
		quirk_holder.remove_movespeed_modifier(/datum/movespeed_modifier/hunters_pursuit)
	return ..()

/datum/quirk/modular/hunters_pursuit/proc/on_hit(mob/living/source, mob/living/victim, damage, atom/hit_source)
	SIGNAL_HANDLER
	var/mob/living/simple_animal/hostile/M = victim
	if(!istype(M) || M.stat == DEAD || M.faction_check_mob(source))
		return
	if(!M.ai_is_retreating() && (M.maxHealth <= 0 || M.health / M.maxHealth >= 0.4))
		return
	source.add_movespeed_modifier(/datum/movespeed_modifier/hunters_pursuit)
	addtimer(CALLBACK(src, PROC_REF(end_pursuit)), 4 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/quirk/modular/hunters_pursuit/proc/end_pursuit()
	quirk_holder?.remove_movespeed_modifier(/datum/movespeed_modifier/hunters_pursuit)

/datum/quirk/modular/shock_value
	name = "Shock Value"
	desc = "Your violence is hard to stomach. Every hit you land on a hostile mob drains an extra chunk of its morale, so mobs falter sooner. Melee mobs also flinch for a fraction of a second (once every 12 seconds per mob) and, for a few seconds, may fall back toward their pack the way ranged mobs do. It cannot rout a mob by itself (morale never drops below 30% from it) and it does nothing to one that is already falling back, so it will not make fleeing mobs harder to catch."
	value = 2
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 5
	gain_text = span_notice("Even the wasteland's worst flinch when you swing.")
	lose_text = span_danger("Nothing flinches when you swing anymore.")
	/// Shotgun pellets and rapid fire land many hits at once; shock only registers this often
	var/next_shock = 0

/datum/quirk/modular/shock_value/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))

/datum/quirk/modular/shock_value/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOB_LANDED_HIT)
	return ..()

/datum/quirk/modular/shock_value/proc/on_hit(mob/living/source, mob/living/victim, damage, atom/hit_source)
	SIGNAL_HANDLER
	if(world.time < next_shock)
		return
	var/mob/living/simple_animal/hostile/M = victim
	if(!istype(M) || M.stat == DEAD || M.faction_check_mob(source) || M.ai_is_retreating())
		return
	next_shock = world.time + 5
	M.adjust_ai_morale(-min(0.08, max(M.get_ai_morale() - SHOCK_VALUE_MORALE_FLOOR, 0)), "shock_value")
	if(!M.ranged)
		M.ai_get_shaken(SHOCK_VALUE_SHAKEN_TIME, SHOCK_VALUE_FLINCH)

/datum/quirk/modular/shoulder_check
	name = "Shoulder Check"
	desc = "Run into a hostile mob and you barrel it off its stride: for 1.5 seconds it cannot attack, melee or ranged, and any swings or shots it had lined up are dropped. It costs you some stamina, and you can only do it once every 10 seconds."
	value = 3
	required_special_stat = "special_s"
	required_special_name = "Strength"
	required_special_value = 6
	gain_text = span_notice("You've learned to lead with your shoulder.")
	lose_text = span_danger("You stop leading with your shoulder.")
	var/next_check = 0

/datum/quirk/modular/shoulder_check/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_MOVABLE_BUMP, PROC_REF(on_bump))

/datum/quirk/modular/shoulder_check/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOVABLE_BUMP)
	return ..()

/datum/quirk/modular/shoulder_check/proc/on_bump(mob/living/source, atom/bumped)
	SIGNAL_HANDLER
	if(world.time < next_check || source.m_intent != MOVE_INTENT_RUN || source.stat != CONSCIOUS || source.throwing)
		return
	var/mob/living/simple_animal/hostile/M = bumped
	if(!istype(M) || M.stat == DEAD || M.ckey || M.faction_check_mob(source))
		return
	next_check = world.time + 10 SECONDS
	source.adjustStaminaLossBuffered(8)
	M.ai_stagger(15)
	source.visible_message(span_danger("[source] slams [M] with a shoulder!"), span_danger("You slam [M] with your shoulder!"), vision_distance = COMBAT_MESSAGE_RANGE)

GLOBAL_LIST_INIT(entomologist_targets, typecacheof(list(
	/mob/living/simple_animal/hostile/giantant,
	/mob/living/simple_animal/hostile/fireant,
	/mob/living/simple_animal/hostile/giantantqueen,
	/mob/living/simple_animal/hostile/radscorpion,
	/mob/living/simple_animal/hostile/cazador,
	/mob/living/simple_animal/hostile/bloatfly,
	/mob/living/simple_animal/hostile/radroach,
	/mob/living/simple_animal/hostile/mantis,
)))

/datum/quirk/modular/entomologist
	name = "Entomologist I"
	desc = "You know where a bug's armor ends. Every hit you land on an insect (ants, radroaches, bloatflies, mantises, radscorpions, cazadores) does 25% extra damage."
	value = 2
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 5
	gain_text = span_notice("You start seeing the seams in every carapace.")
	lose_text = span_danger("Carapaces look solid again.")
	/// Extra damage as a fraction of each hit that lands on an insect
	var/damage_bonus = 0.25

/datum/quirk/modular/entomologist/add()
	. = ..()
	RegisterSignal(quirk_holder, COMSIG_MOB_LANDED_HIT, PROC_REF(on_hit))

/datum/quirk/modular/entomologist/remove()
	if(quirk_holder)
		UnregisterSignal(quirk_holder, COMSIG_MOB_LANDED_HIT)
	return ..()

/datum/quirk/modular/entomologist/proc/on_hit(mob/living/source, mob/living/victim, damage, atom/hit_source)
	SIGNAL_HANDLER
	if(!is_type_in_typecache(victim, GLOB.entomologist_targets) || victim.stat == DEAD || damage <= 0)
		return
	victim.adjustBruteLoss(damage * damage_bonus)

/datum/quirk/modular/entomologist/rank_two
	name = "Entomologist II"
	desc = "You have dissected more bugs than most people have seen. Every hit you land on an insect does 50% extra damage. Requires Entomologist I."
	value = 3
	requires_quirk = "Entomologist I"
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 6
	required_special_stat_2 = "special_i"
	required_special_name_2 = "Intelligence"
	required_special_value_2 = 5
	damage_bonus = 0.5
	gain_text = span_notice("You could take a roach apart blindfolded.")
	lose_text = span_danger("You forget the finer points of bug anatomy.")

/datum/quirk/modular/ferocious_loyalty
	name = "Ferocious Loyalty"
	desc = "You don't go down while your party is watching your back. While below 40% health with a party member within 7 tiles, you take 8% less damage (2% more for each extra party member nearby, up to 12%) and are stunned 20% shorter."
	value = 2
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 5
	gain_text = span_notice("You'd rather die than let your party down.")
	lose_text = span_danger("You look out for yourself again.")

/datum/quirk/modular/ferocious_loyalty/on_process()
	var/list/mates = party_mates_nearby()
	if(length(mates) && health_fraction() < 0.4)
		set_dyn(list("damage_resistance" = 6 + 2 * min(length(mates), 3), "stun_mod" = -0.2))
	else
		set_dyn(null)

/datum/quirk/modular/cult_of_personality
	name = "Cult of Personality"
	desc = "Your party can't help but rally around you. Other party members within 7 tiles recover a little stamina every second, on top of whatever aura you radiate. Requires Leader I or Ferocious Loyalty."
	value = 3
	prereq_names = "Leader I|Ferocious Loyalty"
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 8
	gain_text = span_notice("Heads turn when you walk in.")
	lose_text = span_danger("Nobody turns to look at you anymore.")

/datum/quirk/modular/cult_of_personality/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	if(H.stat != CONSCIOUS)
		return
	for(var/mob/living/M as anything in party_mates_nearby())
		M.adjustStaminaLoss(-1)
		M.adjustStaminaLossBuffered(-1)

/* ------------------------------ Faction role perks (listed under the Other tab by faction, see faction_lock) ------------------------------ */

/datum/quirk/modular/centurions_eye
	name = "Centurion's Eye"
	desc = "You hold a line together by sheer presence. Party members within 7 tiles of you are stunned 15% shorter. Legion jobs only; requires Leader I."
	value = 3
	faction_lock = FACTION_LEGION
	prereq_names = "Leader I"
	required_special_stat = "special_c"
	required_special_name = "Charisma"
	required_special_value = 6
	gain_text = span_notice("Your cohort watches you, and you do not waver.")
	lose_text = span_danger("Your cohort has to find its own courage.")

/datum/quirk/modular/centurions_eye/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	if(H.stat != CONSCIOUS)
		return
	for(var/mob/living/carbon/human/M in party_mates_nearby())
		M.apply_status_effect(/datum/status_effect/centurion_ward)

/datum/quirk/modular/ncr_trooper_training
	name = "NCR Trooper Training"
	desc = "You were drilled to shoot as part of a squad. While a party member is within 7 tiles of you, you gain +1 Perception. NCR and Ranger jobs only."
	value = 2
	faction_lock = FACTION_LOCK_NCR_RANGERS
	required_special_stat = "special_a"
	required_special_name = "Agility"
	required_special_value = 4
	gain_text = span_notice("Check your sectors. Cover your partner.")
	lose_text = span_danger("The drill sergeant's voice fades from your head.")

/datum/quirk/modular/ncr_trooper_training/on_process()
	var/squad = length(party_mates_nearby())
	set_cond_special(squad ? "squad" : "alone", squad ? list("p" = 1) : null)

/datum/quirk/modular/paladins_resolve
	name = "Paladin's Resolve"
	desc = "You were trained to fight inside the steel. While wearing powered power armor, you take 8% less damage. Brotherhood jobs only."
	value = 3
	faction_lock = FACTION_BROTHERHOOD
	required_special_stat = "special_e"
	required_special_name = "Endurance"
	required_special_value = 6
	gain_text = span_notice("The armor feels like a second skin.")
	lose_text = span_danger("The armor feels like a cage again.")

/datum/quirk/modular/paladins_resolve/on_process()
	set_dyn(HAS_TRAIT(quirk_holder, TRAIT_POWER_ARMOR) ? list("damage_resistance" = 8) : null)

/datum/quirk/modular/ranger_camo
	name = "Ranger Camo"
	desc = "You know how to vanish into the desert. After standing still for 3 seconds you become hard to see, until you move again. Ranger jobs only."
	value = 3
	faction_lock = FACTION_RANGER
	required_special_stat = "special_p"
	required_special_name = "Perception"
	required_special_value = 6
	gain_text = span_notice("You settle into the scenery.")
	lose_text = span_danger("You stop blending in.")
	var/camo_active = FALSE

#define RANGER_CAMO_ALPHA 140

/datum/quirk/modular/ranger_camo/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	var/still = H.client && (world.time - H.client.last_move) >= 30
	if(still && !camo_active && H.stat == CONSCIOUS && H.alpha == initial(H.alpha))
		camo_active = TRUE
		animate(H, alpha = RANGER_CAMO_ALPHA, time = 2 SECONDS)
	else if(camo_active && (!still || H.stat != CONSCIOUS))
		drop_camo()

/datum/quirk/modular/ranger_camo/proc/drop_camo()
	camo_active = FALSE
	var/mob/living/carbon/human/H = quirk_holder
	if(H && H.alpha == RANGER_CAMO_ALPHA)
		animate(H, alpha = initial(H.alpha), time = 1 SECONDS)

/datum/quirk/modular/ranger_camo/remove()
	if(camo_active)
		drop_camo()
	return ..()

#undef RANGER_CAMO_ALPHA

/datum/quirk/modular/field_surgeon
	name = "Field Surgeon"
	desc = "You have operated in worse places than this. Every step of a surgery you perform takes 20% less time. Followers jobs only."
	value = 3
	faction_lock = FACTION_FOLLOWERS
	trait_flags = list(TRAIT_FIELD_SURGEON)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 7
	gain_text = span_notice("Your hands know the way through a body.")
	lose_text = span_danger("Your surgical instincts dull.")
	medical_record_text = "Patient has extensive field surgery experience."

/datum/quirk/modular/doctrine_of_the_apocalypse
	name = "Doctrine of the Apocalypse"
	desc = "You treat the person, not just the wound. Dressings and sutures you apply to other people heal 10% more, and leave them in a better mood. Followers jobs only."
	value = 3
	faction_lock = FACTION_FOLLOWERS
	trait_flags = list(TRAIT_DOCTRINE)
	required_special_stat = "special_i"
	required_special_name = "Intelligence"
	required_special_value = 6
	required_special_stat_2 = "special_c"
	required_special_name_2 = "Charisma"
	required_special_value_2 = 4
	gain_text = span_notice("Everyone deserves care, and you can give it.")
	lose_text = span_danger("Your bedside manner fades.")
	medical_record_text = "Patient is trained in compassionate care."

/* ------------------------------ Combat, chem and luck traits ------------------------------ */

/datum/quirk/modular/trait_fast_shot
	name = "Fast Shot"
	desc = "You trade precision for speed. Guns fire 20% faster, but you can't aim at specific body parts, and shots at targets more than 7 tiles away have 25% more spread."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_FAST_SHOT)
	gain_text = span_notice("Your trigger finger is quick.")
	lose_text = span_danger("You slow down and start taking your time.")
	medical_record_text = "Patient is quick on the draw."

/datum/quirk/modular/trait_one_hander
	name = "One Hander"
	desc = "You're at your best with one hand on the grip. One-handed guns have 20% less spread and deal 15% more damage; two-handed guns have 20% more spread and deal 15% less."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_ONE_HANDER)
	gain_text = span_notice("A single hand is all you need.")
	lose_text = span_danger("You feel like you could use a second hand on that.")
	medical_record_text = "Patient favors one-handed weapons."

/datum/quirk/modular/trait_loose_cannon
	name = "Loose Cannon"
	desc = "You throw things like you mean it. Thrown items fly 25% faster and hit 15% harder, but you're a little less bright (-1 Intelligence) and your guns have 10% more spread."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_LOOSE_CANNON)
	special_mods = list("i" = -1)
	gain_text = span_notice("Why shoot it when you can throw it?")
	lose_text = span_danger("Throwing things just doesn't feel as good anymore.")
	medical_record_text = "Patient has an unusual affinity for throwing objects."

/datum/quirk/modular/trait_chem_reliant
	name = "Chem Reliant"
	desc = "Your body leans on chems and recovers from them quickly: withdrawal and addiction recovery take half as long, but addiction builds twice as fast."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_CHEM_RELIANT)
	gain_text = span_notice("Your body takes to chems like it was made for them.")
	lose_text = span_danger("Your body stops craving chems quite so much.")
	medical_record_text = "Patient forms chemical dependence quickly but recovers quickly."

/datum/quirk/modular/trait_chem_resistant
	name = "Chem Resistant"
	desc = "Your body fights chemical dependence: addiction builds half as fast, but drugs and medicines are only half as effective."
	value = 0
	is_trait = TRUE
	trait_flags = list(TRAIT_CHEM_RESISTANT)
	gain_text = span_notice("Your body shrugs off foreign chemicals.")
	lose_text = span_danger("Your body starts accepting chems again.")
	medical_record_text = "Patient shows a strong resistance to drugs and medicine."

GLOBAL_LIST_INIT(blood_oath_rivals, list(FACTION_LEGION = list(FACTION_NCR, FACTION_RANGER), FACTION_NCR = list(FACTION_LEGION), FACTION_RANGER = list(FACTION_LEGION)))

/// Faction names (strings) of the mob's job, as a flat list
/datum/quirk/modular/proc/job_factions(mob/living/M)
	. = list()
	var/datum/job/J = M.GetJob()
	if(!J || !J.faction)
		return
	. += J.faction

/datum/quirk/modular/trait_blood_oath
	name = "Blood Oath"
	desc = "You live and die by your people. +1 Charisma while a player of your own faction is within 7 tiles, -1 Charisma while one of a rival faction is (Legion against NCR and Rangers). Both nearby cancels out."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("You'd bleed for your own.")
	lose_text = span_danger("Your loyalties loosen.")
	medical_record_text = "Patient has strong tribal loyalties."

/datum/quirk/modular/trait_blood_oath/on_process()
	var/list/mine = job_factions(quirk_holder) - FACTION_WASTELAND
	if(!length(mine))
		set_cond_special("none", null)
		return
	var/list/rivals = list()
	for(var/f in mine)
		var/list/enemies = GLOB.blood_oath_rivals[f]
		if(enemies)
			rivals |= enemies
	var/ally = FALSE
	var/enemy = FALSE
	for(var/mob/living/carbon/human/O in oview(7, quirk_holder))
		if(O.stat == DEAD || !O.client)
			continue
		var/list/theirs = job_factions(O)
		if(length(theirs & mine))
			ally = TRUE
		if(length(theirs & rivals))
			enemy = TRUE
	if(ally && !enemy)
		set_cond_special("ally", list("c" = 1))
	else if(enemy && !ally)
		set_cond_special("enemy", list("c" = -1))
	else
		set_cond_special("none", null)

/datum/quirk/modular/trait_wild_wasteland
	name = "Wild Wasteland"
	desc = "The wasteland is stranger around you. Every so often something odd turns up at your feet, or the world plays a small, harmless prank on you."
	value = 0
	is_trait = TRUE
	gain_text = span_notice("The wasteland feels... playful.")
	lose_text = span_danger("The wasteland goes back to being merely hostile.")
	medical_record_text = "Patient reports frequent improbable occurrences."

/datum/quirk/modular/trait_wild_wasteland/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	if(H.stat != CONSCIOUS || rand(1, 900) != 1)
		return
	switch(rand(1, 4))
		if(1)
			new /obj/item/toy/plush/carpplushie(get_turf(H))
			to_chat(H, span_notice("Something soft thumps onto the ground beside you. A fish plushie. Of course."))
		if(2)
			new /obj/item/reagent_containers/food/snacks/candy(get_turf(H))
			to_chat(H, span_notice("A wrapped candy bounces off your head and lands at your feet. Nobody is nearby."))
		if(3)
			H.hallucination = max(H.hallucination, 20)
			to_chat(H, span_warning("For a moment the wasteland whispers your name in a voice you almost recognize."))
		if(4)
			H.adjustStaminaLoss(15)
			to_chat(H, span_warning("You trip over absolutely nothing. The wasteland giggles."))

/* ------------------------------ Utility perks ------------------------------ */

/datum/quirk/modular/pipboy_wearer
	name = "Pip-Boy Wearer"
	desc = "You keep a Pip-Boy strapped to your wrist: a flavor and utility item that goes with you everywhere. Requires the Vault Educated trait."
	value = 1
	prereq_names = "Vault Educated"
	gain_text = span_notice("The Pip-Boy hums on your wrist.")
	lose_text = span_danger("Your wrist feels strangely bare.")

/datum/quirk/modular/pipboy_wearer/on_spawn()
	..()
	var/mob/living/carbon/human/H = quirk_holder
	var/obj/item/pda/pipboy = new(get_turf(H))
	if(!H.equip_to_slot_if_possible(pipboy, SLOT_GLOVES))
		H.put_in_hands(pipboy)

/* ------------------------------ Liabilities (give Perk Points back) ------------------------------ */

/datum/quirk/modular/hemophilia
	name = "Hemophilia"
	desc = "You bleed 50% more and clot poorly."
	value = -2
	physio_mult = list("bleed_mod" = 1.5)
	gain_text = span_danger("Your blood feels thin.")
	lose_text = span_notice("Your blood feels normal.")
	medical_record_text = "Patient has impaired clotting."

/datum/quirk/modular/heat_intolerant
	name = "Heat Intolerant"
	desc = "Hot days hit you harder: heat exposure builds up 40% faster, bringing fatigue, a worse mood and eventually heatstroke when you stay out in the sun, and you sweat out water 40% faster in the heat. Shade, a hat and a cool indoor space help."
	value = -1
	physio_mult = list("heat_mod" = 1.4)
	gain_text = span_danger("You feel the heat more than most.")
	lose_text = span_notice("Heat feels normal again.")

/datum/quirk/modular/cold_intolerant
	name = "Cold Intolerant"
	desc = "Cold exposure builds up 40% faster: on cold nights and in cold snaps outdoors you shiver, slow down and eventually get frostbite unless you wear warm clothing or sit by a fire."
	value = -1
	physio_mult = list("cold_mod" = 1.4)
	gain_text = span_danger("You feel the cold more than most.")
	lose_text = span_notice("Cold feels normal again.")

/datum/quirk/modular/weak_lungs
	name = "Weak Lungs"
	desc = "You take 30% more suffocation damage."
	value = -2
	physio_mult = list("oxy_mod" = 1.3)
	gain_text = span_danger("Your lungs feel tight.")
	lose_text = span_notice("Your lungs feel normal again.")

/datum/quirk/modular/glass_jaw
	name = "Glass Jaw"
	desc = "Stuns and knockdowns last 25% longer."
	value = -2
	physio_mult = list("stun_mod" = 1.25)
	gain_text = span_danger("Your head feels fragile.")
	lose_text = span_notice("Your head feels normal again.")

/datum/quirk/modular/fragile
	name = "Fragile"
	desc = "You take 15% more brute damage."
	value = -2
	physio_mult = list("brute_mod" = 1.15)
	gain_text = span_danger("You feel delicate.")
	lose_text = span_notice("You feel sturdy again.")

/datum/quirk/modular/poor_immune_system
	name = "Poor Immune System"
	desc = "You take 20% more toxin damage."
	value = -1
	physio_mult = list("tox_mod" = 1.2)
	gain_text = span_danger("You feel run down.")
	lose_text = span_notice("You feel healthy again.")

/datum/quirk/modular/bad_back
	name = "Bad Back"
	desc = "-1 Strength."
	value = -1
	special_mods = list("s" = -1)
	gain_text = span_danger("Your back aches.")
	lose_text = span_notice("Your back feels fine again.")

/datum/quirk/modular/bad_knees
	name = "Bad Knees"
	desc = "-1 Agility."
	value = -1
	special_mods = list("a" = -1)
	gain_text = span_danger("Your knees ache.")
	lose_text = span_notice("Your knees feel fine again.")

/datum/quirk/modular/tremors
	name = "Tremors"
	desc = "-1 Perception, and your hands shake now and then."
	value = -1
	special_mods = list("p" = -1)
	gain_text = span_danger("Your hands start to shake.")
	lose_text = span_notice("Your hands steady.")

/datum/quirk/modular/tremors/on_process()
	if(prob(3))
		quirk_holder.Jitter(10)

/datum/quirk/modular/chronic_pain
	name = "Chronic Pain"
	desc = "Pain flares up now and then, sapping your stamina."
	value = -2
	gain_text = span_danger("A dull ache settles in.")
	lose_text = span_notice("The ache fades.")

/datum/quirk/modular/chronic_pain/on_process()
	if(prob(3))
		var/mob/living/carbon/human/H = quirk_holder
		to_chat(H, span_warning("Pain flares through your body."))
		H.adjustStaminaLoss(15)

/datum/quirk/modular/hesitant
	name = "Hesitant"
	desc = "You take 10% longer to do anything that takes time."
	value = -1
	physio_mult = list("do_after_speed" = 1.1)
	gain_text = span_danger("You second-guess yourself.")
	lose_text = span_notice("You feel decisive again.")

/datum/quirk/modular/socially_awkward
	name = "Socially Awkward"
	desc = "-1 Charisma."
	value = -1
	special_mods = list("c" = -1)
	gain_text = span_danger("You feel awkward around people.")
	lose_text = span_notice("You feel comfortable around people again.")

/datum/quirk/modular/easily_distracted
	name = "Easily Distracted"
	desc = "-1 Perception."
	value = -1
	special_mods = list("p" = -1)
	gain_text = span_danger("Your mind wanders.")
	lose_text = span_notice("You can focus again.")

/datum/quirk/modular/lousy_shot
	name = "Lousy Shot"
	desc = "-2 Perception, which badly hurts your aim."
	value = -2
	special_mods = list("p" = -2)
	gain_text = span_danger("Your aim feels off.")
	lose_text = span_notice("Your aim feels true again.")

/datum/quirk/modular/clumsy_hands
	name = "Clumsy Hands"
	desc = "-1 Agility."
	value = -1
	special_mods = list("a" = -1)
	gain_text = span_danger("Your fingers feel like sausages.")
	lose_text = span_notice("Your fingers feel nimble again.")

/datum/quirk/modular/technophobe
	name = "Technophobe"
	desc = "-1 Intelligence; machines just don't make sense to you."
	value = -1
	special_mods = list("i" = -1)
	gain_text = span_danger("Machines make you uneasy.")
	lose_text = span_notice("Machines feel less threatening.")

/datum/quirk/modular/wasteland_naive
	name = "Wasteland Naive"
	desc = "You have no idea how the Wasteland works: -1 Endurance and -1 Luck."
	value = -2
	special_mods = list("e" = -1, "l" = -1)
	gain_text = span_danger("The Wasteland feels bigger than you thought.")
	lose_text = span_notice("You feel more at home in the Wasteland.")

/datum/quirk/modular/weak_back
	name = "Weak Back"
	desc = "You can't haul much: -15% carry capacity and item slots on your bags, belts and pockets. Can't be taken with Strong Back or Hoarder."
	value = -1
	trait_flags = list(TRAIT_WEAK_BACK)
	gain_text = span_danger("Your pack suddenly feels heavier.")
	lose_text = span_notice("Your pack feels lighter.")
	medical_record_text = "Patient has a weak lower back and shouldn't carry heavy loads."

/datum/quirk/modular/weak_back/add()
	..()
	quirk_holder.queue_storage_overload_check()

/datum/quirk/modular/weak_back/remove()
	..()
	quirk_holder?.queue_storage_overload_check()

/datum/quirk/modular/pushover
	name = "Pushover"
	desc = "You pull your punches: -2 melee damage and -10% projectile damage. Can't be taken with Finesse."
	value = -2
	trait_flags = list(TRAIT_PUSHOVER)
	gain_text = span_danger("You hesitate to really hurt anyone.")
	lose_text = span_notice("You stop holding back.")
	medical_record_text = "Patient is reluctant to use force."

/datum/quirk/modular/haggler_curse
	name = "Haggler's Curse"
	desc = "Merchants can smell a mark: vending machines charge you 10% more. Can't be taken with Trader."
	value = -1
	trait_flags = list(TRAIT_HAGGLERS_CURSE)
	gain_text = span_danger("You get the feeling you're about to be ripped off.")
	lose_text = span_notice("You feel a little less gullible.")
	medical_record_text = "Patient is a notoriously bad negotiator."

/datum/quirk/modular/unlucky
	name = "Unlucky"
	desc = "Things just break around you: your guns jam 40% more often and your critical hit chance is 5% lower. Can't be taken with Lucky Break or Built to Destroy."
	value = -2
	trait_flags = list(TRAIT_UNLUCKY)
	gain_text = span_danger("You feel like the odds are stacked against you.")
	lose_text = span_notice("The odds feel fairer again.")
	medical_record_text = "Patient reports a long history of bad breaks."

/datum/quirk/modular/shaky_aim
	name = "Shaky Aim"
	desc = "You can't shoot straight on the move: your guns have 25% more spread while you're moving. Can't be taken with Steady Aim or Steady Hands."
	value = -1
	trait_flags = list(TRAIT_SHAKY_AIM)
	gain_text = span_danger("Your hands won't stay still.")
	lose_text = span_notice("Your hands steady.")
	medical_record_text = "Patient has a mild tremor when active."

/datum/quirk/modular/slow_healer
	name = "Slow Healer"
	desc = "Your body doesn't respond well to treatment: medical stacks heal you 20% less."
	value = -2
	trait_flags = list(TRAIT_SLOW_HEALER)
	gain_text = span_danger("Your wounds feel stubborn.")
	lose_text = span_notice("Your body feels ready to heal again.")
	medical_record_text = "Patient responds poorly to treatment."

/datum/quirk/modular/big_appetite
	name = "Big Appetite"
	desc = "You're always hungry: hunger builds 30% faster. Can't be taken with Fast Metabolism or Survivalist."
	value = -1
	physio_mult = list("hunger_mod" = 1.3)
	gain_text = span_danger("Your stomach is already growling.")
	lose_text = span_notice("Your appetite settles.")
	medical_record_text = "Patient has an unusually large appetite."

/datum/quirk/modular/dehydrated
	name = "Dehydrated"
	desc = "You're always parched: thirst builds 35% faster. Can't be taken with Water Wise."
	value = -1
	trait_flags = list(TRAIT_DEHYDRATED)
	gain_text = span_danger("Your mouth feels dry.")
	lose_text = span_notice("Your mouth feels normal again.")
	medical_record_text = "Patient is chronically dehydrated."

/datum/quirk/modular/slow_poke
	name = "Slow Poke"
	desc = "You just aren't fast: you move a little slower than everyone else. 	Can't be taken with Speed Walker, Fleet Footed or the Mobility traits."
	value = -2
	gain_text = span_danger("Your legs feel like lead.")
	lose_text = span_notice("Your legs feel light again.")
	medical_record_text = "Patient has a slow, shuffling gait."

/datum/quirk/modular/slow_poke/add()
	..()
	quirk_holder.add_movespeed_modifier(/datum/movespeed_modifier/slow_poke)

/datum/quirk/modular/slow_poke/remove()
	..()
	quirk_holder?.remove_movespeed_modifier(/datum/movespeed_modifier/slow_poke)

/datum/quirk/modular/squeamish
	name = "Squeamish"
	desc = "You can't stomach death: standing near a corpse can make you retch and lose your lunch."
	value = -1
	gain_text = span_danger("You feel queasy just thinking about it.")
	lose_text = span_notice("Your stomach feels stronger.")
	medical_record_text = "Patient is extremely squeamish."

/datum/quirk/modular/squeamish/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	if(H.stat != CONSCIOUS || !prob(5))
		return
	for(var/mob/living/carbon/human/corpse in view(3, H))
		if(corpse != H && corpse.stat == DEAD)
			to_chat(H, span_warning("The sight of [corpse] turns your stomach."))
			H.vomit(5, FALSE, FALSE, 1, TRUE)
			return

/datum/quirk/modular/radiation_prone
	name = "Radiation Prone"
	desc = "Your body soaks up the wasteland's radiation: you gain 25% more radiation from every source. Can't be taken with any Radiation perk."
	value = -2
	trait_flags = list(TRAIT_RAD_PRONE)
	gain_text = span_danger("You can feel every stray particle.")
	lose_text = span_notice("The background radiation bothers you less.")
	medical_record_text = "Patient shows abnormally high radiation uptake."

/datum/quirk/modular/dust_lung
	name = "Dust Lung"
	desc = "Years of wasteland dust have left your chest raw: while outdoors you cough every so often and lose a little stamina each time. Can't be taken with Weak Lungs or Steady Breather."
	value = -1
	gain_text = span_danger("Your chest feels full of grit.")
	lose_text = span_notice("Your chest clears up.")
	medical_record_text = "Patient has a chronic dry cough."

/datum/quirk/modular/dust_lung/on_process()
	var/mob/living/carbon/human/H = quirk_holder
	if(H.stat != CONSCIOUS || !prob(4))
		return
	var/area/A = get_area(H)
	if(!A?.outdoors)
		return
	H.emote("cough")
	H.adjustStaminaLoss(6)

/datum/quirk/modular/addictive_personality
	name = "Addictive Personality"
	desc = "You get hooked easily: addiction to drugs and chems builds 50% faster. Can't be taken with Chem Resistant, Iron Liver, Clean Living or Careful Dosing."
	value = -2
	trait_flags = list(TRAIT_ADDICTIVE_PERSONALITY)
	gain_text = span_danger("One more won't hurt, right?")
	lose_text = span_notice("The pull of a quick fix weakens.")
	medical_record_text = "Patient shows a strong tendency toward substance dependence."

/datum/quirk/modular/shell_shocked
	name = "Shell-Shocked"
	desc = "Explosions leave you reeling: any blast that reaches you also staggers you for several seconds. Can't be taken with Hit the Deck, Cool Under Fire or Steady Breather."
	value = -2
	trait_flags = list(TRAIT_SHELL_SHOCKED)
	gain_text = span_danger("Every loud bang makes your hands shake.")
	lose_text = span_notice("Loud noises stop haunting you.")
	medical_record_text = "Patient displays signs of combat stress and explosion-related trauma."
