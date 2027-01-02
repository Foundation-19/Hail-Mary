// Healing or hurting someone by as much as staff want, and of what they want, from the page of a player.
#ifdef F13_HUD_V13

/// The kinds of damage in the order they are healed in: what it is called
/proc/f13_damage_kinds()
	var/static/list/kinds = list("brute" = "BRUTE", "burn" = "BURN", "tox" = "TOXIN", "oxy" = "AIR", "clone" = "CLONE", "stamina" = "STAMINA")
	return kinds

/// How much damage of a kind they have, or how full they are of something in percent. Null for what they don't have.
/mob/living/proc/f13_measure(kind)
	switch(kind)
		if("brute")
			return getBruteLoss()
		if("burn")
			return getFireLoss()
		if("tox")
			return getToxLoss()
		if("oxy")
			return getOxyLoss()
		if("clone")
			return getCloneLoss()
	return null

/mob/living/carbon/f13_measure(kind)
	switch(kind)
		if("stamina")
			return getStaminaLoss()
		if("blood")
			if(NOBLOOD in dna?.species?.species_traits)
				return null
			return blood_volume / (BLOOD_VOLUME_NORMAL * blood_ratio) * 100
		if("rads")
			return radiation / 10
		if("food")
			return HAS_TRAIT(src, TRAIT_NO_PROCESS_FOOD) ? null : nutrition / NUTRITION_LEVEL_FULL * 100
	return ..()

/mob/living/carbon/human/f13_measure(kind)
	if(kind == "water")
		return needs_hydration() ? thirst / THIRST_LEVEL_FULL * 100 : null
	return ..()

/// Changes how much they have of one of those, whatever protects them from it otherwise
/mob/living/proc/f13_change(kind, change)
	var/multiplier = CONFIG_GET(number/damage_multiplier) || 1
	switch(kind)
		if("brute")
			adjustBruteLoss(change / multiplier, TRUE, TRUE)
		if("burn")
			adjustFireLoss(change / multiplier, TRUE, TRUE)
		if("tox")
			setToxLoss(getToxLoss() + change, TRUE, TRUE)
		if("oxy")
			adjustOxyLoss(change / multiplier, TRUE, TRUE)
		if("clone")
			setCloneLoss(getCloneLoss() + change, TRUE, TRUE)

/mob/living/carbon/f13_change(kind, change)
	switch(kind)
		if("brute", "burn", "stamina")
			var/list/each = list("brute" = 0, "burn" = 0, "stamina" = 0)
			each[kind] = abs(change)
			if(change > 0)
				take_overall_damage(each["brute"], each["burn"], each["stamina"])
			else
				heal_overall_damage(each["brute"], each["burn"], each["stamina"], FALSE, FALSE) // limbs of metal too
		if("blood")
			blood_volume += change * BLOOD_VOLUME_NORMAL * blood_ratio / 100
		if("rads")
			radiation += change * 10
		if("food")
			set_nutrition(nutrition + change * NUTRITION_LEVEL_FULL / 100)
		else
			return ..()

/mob/living/carbon/human/f13_change(kind, change)
	if(kind == "water")
		set_thirst(thirst + change * THIRST_LEVEL_FULL / 100)
		return
	return ..()

/// Heals them of one of those, or does the opposite. Returns how much that changed it, which is below 0 if it went down.
/// * kind - one of those, or "health" for as much of any damage
/mob/living/proc/f13_treat(kind, amount, harm = FALSE)
	. = 0
	if(amount <= 0)
		return
	if(kind == "health")
		for(var/each in f13_damage_kinds() - "stamina")
			if(!harm && amount > 0)
				var/healed = f13_treat(each, amount)
				amount += healed
				. += healed
		return
	var/now = f13_measure(kind)
	if(isnull(now))
		return
	var/is_damage = (kind in f13_damage_kinds())
	var/wants_it = (kind in list("blood", "food", "water"))
	var/wanted = (wants_it == harm) ? max(now - amount, 0) : max(now, min(now + amount, is_damage ? maxHealth * 2 : 100))
	if(wanted == now)
		return
	f13_change(kind, wanted - now)
	return f13_measure(kind) - now

/// The same for a limb, which grows back if they don't have it
/mob/living/carbon/proc/f13_treat_limb(zone, amount, harm = FALSE)
	var/obj/item/bodypart/part = get_bodypart(zone)
	if(!part)
		if(!harm)
			regenerate_limb(zone)
		return 0
	var/before = part.brute_dam + part.burn_dam
	if(harm)
		part.receive_damage(amount, wound_bonus = CANT_WOUND)
	else
		part.heal_damage(amount, max(amount - part.brute_dam, 0), 0, FALSE, FALSE)
	update_damage_overlays()
	return part.brute_dam + part.burn_dam - before

/// What else is wrong with them: an id for f13_fix(), and what it is called
/mob/living/proc/f13_troubles()
	. = list()
	if(on_fire)
		.["fire"] = "FIRE"
	var/ill = 0
	for(var/datum/disease/disease as anything in diseases)
		ill += (disease.severity != DISEASE_SEVERITY_POSITIVE)
	if(ill)
		.["disease"] = "DISEASE"
	if(length(reagents?.reagent_list))
		.["chemicals"] = "CHEMICALS"
	if(length(reagents?.addiction_list))
		.["addiction"] = "ADDICTION"
	if(stat != DEAD && (IsUnconscious() || IsSleeping() || IsStun() || IsKnockdown() || IsParalyzed()))
		.["down"] = "KNOCKED DOWN"

/mob/living/carbon/f13_troubles()
	. = ..()
	if(length(all_wounds))
		.["wounds"] = "WOUNDS"
	if(length(get_missing_limbs()))
		.["limbs"] = "MISSING LIMBS"
	if(has_embedded_objects(TRUE))
		.["embedded"] = "THINGS STUCK IN THEM"
	if(length(get_traumas()))
		.["trauma"] = "TRAUMA"
	if(HAS_TRAIT(src, TRAIT_HUSK))
		.["husk"] = "HUSK"
	if(handcuffed || legcuffed)
		.["cuffs"] = "CUFFS"

/mob/living/proc/f13_fix(id)
	switch(id)
		if("fire")
			ExtinguishMob()
			fire_stacks = 0
		if("disease")
			for(var/datum/disease/disease as anything in diseases.Copy())
				if(disease.severity != DISEASE_SEVERITY_POSITIVE)
					disease.cure(FALSE)
		if("chemicals")
			reagents?.clear_reagents()
		if("addiction")
			for(var/datum/reagent/wanted as anything in reagents?.addiction_list?.Copy())
				reagents.remove_addiction(wanted)
		if("down")
			SetSleeping(0)
			remove_CC()

/mob/living/carbon/f13_fix(id)
	switch(id)
		if("wounds")
			for(var/datum/wound/wound as anything in all_wounds?.Copy())
				wound.remove_wound()
		if("limbs")
			regenerate_limbs()
		if("embedded")
			remove_all_embedded_objects()
		if("trauma")
			cure_all_traumas(TRAUMA_RESILIENCE_MAGIC)
		if("husk")
			cure_husk()
		if("cuffs")
			uncuff()
		else
			return ..()

// ---------------------------------------------------------------- on the page of a player

/datum/f13_window/staff/player
	/// Whether a click hurts instead
	var/harm = FALSE
	/// By how much. 0 for all of it.
	var/amount = 25
	/// Whether another amount is being typed
	var/typing_amount = FALSE
	/// What was changed since the other admins were last told: what it is -> how much
	var/list/treated

/datum/f13_window/staff/player/proc/put_health(mob/living/L)
	if(!card("player/health", "HEALTH"))
		return
	var/ref = REF(L)
	var/list/asleep = by_link("ASLEEP", list("sleep" = ref))
	if(asleep)
		asleep["sw"] = !!L.IsAdminSleeping()
	var/list/god = by_verb("GOD MODE", /client/proc/cmd_admin_godmode, L)
	if(god)
		god["sw"] = !!(L.status_flags & GODMODE)
	row("", list(
		by_link("HEAL EVERYTHING", list("revive" = ref)),
		(L.stat == DEAD) ? f13_item("ONLY REVIVE", "revive") : null,
		asleep,
		god))

	var/list/heal = f13_item("HEAL", "harm", FALSE)
	heal["on"] = !harm
	var/list/hurt = f13_item("HARM", "harm", TRUE, F13_BADC)
	hurt["on"] = harm
	buttons("A click will", list(heal, hurt))
	var/static/list/amounts = list(5, 10, 25, 50, 100)
	var/list/chips = list()
	for(var/each in amounts)
		var/list/chip = f13_item("[each]", "amount", each)
		chip["on"] = (each == amount)
		chips += list(chip)
	if(!harm)
		var/list/all = f13_item("ALL", "amount", 0)
		all["on"] = !amount
		chips += list(all)
	var/own = amount && !(amount in amounts)
	var/list/other = f13_item(own ? "[amount]" : "...", "other_amount")
	other["on"] = own || typing_amount
	other["desc"] = "Another amount"
	chips += list(other)
	buttons("By", chips)
	if(typing_amount)
		var/list/item = f13_item("", "amount_is")
		item["input"] = "How much"
		item["number"] = TRUE
		item["focus"] = TRUE
		item["button"] = "SET"
		put(item)

	var/health = clamp(round(L.health / max(L.maxHealth, 1) * 100), 0, 100)
	var/list/whole = f13_item("Health", (!harm && L.health < L.maxHealth) ? "treat" : null, list("health"), right = "[round(L.health)] of [L.maxHealth]")
	whole["bar"] = health
	whole["tone"] = (health > 60) ? 0 : ((health > 25) ? 1 : 2)
	whole["desc"] = harm ? null : "Heal [amount || "all"] of any damage"
	put(whole)
	put_need(L, "blood", "Blood", BLOOD_VOLUME_SYMPTOMS_WARN / BLOOD_VOLUME_NORMAL * 100, BLOOD_VOLUME_SYMPTOMS_ANNOYING / BLOOD_VOLUME_NORMAL * 100)
	put_need(L, "food", "Food", NUTRITION_LEVEL_HUNGRY / NUTRITION_LEVEL_FULL * 100, NUTRITION_LEVEL_STARVING / NUTRITION_LEVEL_FULL * 100)
	put_need(L, "water", "Water", HYDRATION_THRESHOLD_THIRSTY * 100, HYDRATION_THRESHOLD_PARCHED * 100)
	put_need(L, "rads", "Radiation")

	chips = list()
	var/list/kinds = f13_damage_kinds()
	for(var/kind in kinds)
		var/damage = L.f13_measure(kind)
		if(isnull(damage))
			continue
		var/list/chip = f13_item("[kinds[kind]] [round(damage)]", (harm || damage) ? "treat" : null, list(kind), damage ? F13_BADC : F13_DIM)
		chip["desc"] = harm ? "Do [amount] more" : "Heal [amount || "all"] of it"
		chips += list(chip)
	buttons("Damage", chips)
	if(iscarbon(L))
		put_body(L)
	var/list/troubles = L.f13_troubles()
	chips = list()
	for(var/id in troubles)
		chips += list(f13_item(troubles[id], "fix", id))
	if(length(chips))
		buttons("Get rid of", chips)
	row("Or", list(
		ishuman(L) ? by_verb("SMITE", /client/proc/smite, L) : null,
		by_verb("GIVE A DISEASE", /client/proc/give_disease, L),
		by_verb("MAN UP", /client/proc/cmd_admin_man_up, L),
		by_verb("GIB", /client/proc/cmd_admin_gib, L)))

/// A line for something they are more or less full of. Below `low` and `lowest` percent it is a problem. Without those, it is one the more they have.
/datum/f13_window/staff/player/proc/put_need(mob/living/L, kind, name, low, lowest)
	var/level = L.f13_measure(kind)
	if(isnull(level))
		return
	var/list/item = f13_item(name, "treat", list(kind), right = "[round(level)]%")
	item["bar"] = clamp(round(level), 0, 100)
	var/gives = (isnull(low) == harm)
	if(isnull(low))
		item["right"] = "[round(L.radiation)] rads"
		item["tone"] = (L.radiation <= RAD_MOB_SAFE) ? 0 : ((L.radiation <= RAD_MOB_MUTATE) ? 1 : 2)
		item["desc"] = "[gives ? "Give them" : "Take away"] [amount ? "[amount * 10] rads" : "all of it"]"
	else
		item["tone"] = (level >= low) ? 0 : ((level >= lowest) ? 1 : 2)
		item["desc"] = amount ? "[gives ? "Give them" : "Take away"] [amount]%" : "Fill it up"
	put(item)

/// Their limbs, and the organs there is something wrong with
/datum/f13_window/staff/player/proc/put_body(mob/living/carbon/body)
	var/static/list/zones = list(BODY_ZONE_HEAD = "HEAD", BODY_ZONE_CHEST = "TORSO", BODY_ZONE_L_ARM = "L ARM", BODY_ZONE_R_ARM = "R ARM", BODY_ZONE_L_LEG = "L LEG", BODY_ZONE_R_LEG = "R LEG")
	var/list/missing = body.get_missing_limbs()
	var/list/chips = list()
	for(var/zone in zones)
		var/obj/item/bodypart/part = body.get_bodypart(zone)
		if(!part)
			if(zone in missing)
				var/list/gone = f13_item("[zones[zone]] GONE", harm ? null : "treat", list("limb", zone), F13_BADC)
				gone["desc"] = harm ? null : "Grow it back"
				chips += list(gone)
			continue
		var/damage = round(part.brute_dam + part.burn_dam)
		var/list/chip = f13_item(damage ? "[zones[zone]] [damage]" : zones[zone], (harm || damage) ? "treat" : null, list("limb", zone), damage ? F13_BADC : F13_DIM)
		if(part.disabled)
			chip["desc"] = "It can't be used"
		chips += list(chip)
	if(length(chips))
		buttons("Limbs", chips)
	chips = list()
	for(var/obj/item/organ/organ as anything in body.internal_organs)
		var/damage = round(organ.damage)
		if(!damage && !harm)
			continue
		chips += list(f13_item(damage ? "[uppertext(organ.name)] [damage]" : uppertext(organ.name), "treat", list("organ", REF(organ)), damage ? F13_BADC : F13_DIM))
	if(length(chips))
		buttons("Organs", chips)

/// Does what was clicked in the card above. Returns whether it knew what that was.
/datum/f13_window/staff/player/proc/act_health(action, arg, text)
	switch(action)
		if("harm")
			harm = arg
			if(harm && !amount)
				amount = initial(amount)
			return TRUE
		if("amount")
			amount = arg
			typing_amount = FALSE
			return TRUE
		if("other_amount")
			typing_amount = !typing_amount
			return TRUE
		if("amount_is")
			var/wanted = round(text2num(text) || 0)
			if(wanted > 0)
				amount = min(wanted, 1000)
				typing_amount = FALSE
			return TRUE
		if("treat", "fix", "revive")
			var/mob/living/L = get_subject()
			if(!istype(L) || !check_rights_for(terminal.owner, R_ADMIN))
				return TRUE
			if(action == "treat")
				treat(L, arg)
			else if(action == "fix")
				L.f13_fix(arg)
				changed(L, "fixed [arg]")
			else if(L.revive(FALSE, TRUE))
				changed(L, "revived")
			else if(L.stat == DEAD)
				to_chat(terminal.owner, span_warning("[L] is hurt too badly to live[L.getorganslot(ORGAN_SLOT_BRAIN) ? "" : ", or has no brain"]. Heal them first."))
			return TRUE
	return FALSE

/datum/f13_window/staff/player/proc/treat(mob/living/L, list/what)
	var/much = amount || INFINITY
	var/mob/living/carbon/body = iscarbon(L) ? L : null
	switch(what[1])
		if("limb")
			var/obj/item/bodypart/part = body?.get_bodypart(what[2])
			var/done = body?.f13_treat_limb(what[2], much, harm)
			if(part && done)
				changed(L, part.name, done)
			else if(!part && body?.get_bodypart(what[2]))
				changed(L, "grew back the [parse_zone(what[2])]")
		if("organ")
			var/obj/item/organ/organ = locate(what[2]) in body?.internal_organs
			if(!organ)
				return
			var/before = organ.damage
			organ.setOrganDamage(harm ? min(before + much, organ.maxHealth) : max(before - much, 0))
			if(organ.damage != before)
				changed(L, organ.name, organ.damage - before)
			L.updatehealth()
		else
			var/done = L.f13_treat(what[1], much, harm)
			if(!done)
				return
			if(what[1] == "rads")
				changed(L, "radiation", done * 10)
			else if(what[1] in list("blood", "food", "water"))
				changed(L, what[1], done, "%")
			else
				changed(L, "[what[1]] damage", done)

/// Writes down what was done, and tells the other admins once they are done clicking
/datum/f13_window/staff/player/proc/changed(mob/living/L, what, by, unit = "")
	log_admin("[key_name(terminal.owner)] changed the condition of [key_name(L)]: [what][by ? " [by > 0 ? "+" : ""][round(by, 0.1)][unit]" : ""]")
	LAZYINITLIST(treated)
	treated["[what]|[unit]"] += by || 0
	addtimer(CALLBACK(src, PROC_REF(report)), 4 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/f13_window/staff/player/proc/report()
	var/mob/M = subject?.resolve()
	if(!length(treated) || !M)
		treated = null
		return
	var/list/parts = list()
	for(var/entry in treated)
		var/list/about = splittext(entry, "|")
		var/by = round(treated[entry], 0.1)
		parts += "[about[1]][by ? " [by > 0 ? "+" : ""][by][about[2]]" : ""]"
	treated = null
	var/message = "[key_name_admin(terminal?.owner)] changed the condition of [key_name_admin(M)]: [parts.Join(", ")]"
	message_admins(message)
	admin_ticket_log(M, message)

/datum/f13_window/staff/player/Destroy()
	report()
	return ..()

#endif
