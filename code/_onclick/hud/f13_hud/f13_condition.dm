// Data for the CONDITION / LIMBS / EFFECTS panels on the Status tab (drawn by statbrowser.html).
#ifdef F13_HUD_V13

// severity levels, matched by the CSS
#define F13_OK 0
#define F13_WARN 1
#define F13_BAD 2

/mob/living/carbon/human/proc/f13_condition()
	var/list/bars = list()

	var/health_fraction = health / max(1, maxHealth)
	bars += list(f13_bar("HP", health_fraction, "[round(health)]/[maxHealth]", health_fraction > 0.6 ? F13_OK : (health_fraction > 0.25 ? F13_WARN : F13_BAD)))
	bars += list(f13_bar("RAD", radiation / 1000, "[round(radiation)] rads", radiation <= RAD_MOB_SAFE ? F13_OK : (radiation <= RAD_MOB_MUTATE ? F13_WARN : F13_BAD)))

	var/food_level = nutrition >= NUTRITION_LEVEL_HUNGRY ? F13_OK : (nutrition >= NUTRITION_LEVEL_STARVING ? F13_WARN : F13_BAD)
	bars += list(f13_bar("FOOD", nutrition / NUTRITION_LEVEL_FULL, list("OK", "LOW", "STARVING")[food_level + 1], food_level))

	var/water_level = hydration_tier <= 2 ? F13_OK : (hydration_tier == 3 ? F13_WARN : F13_BAD)
	bars += list(f13_bar("WATER", (HYDRATION_TIER_CRITICAL + 1 - hydration_tier) / HYDRATION_TIER_CRITICAL, list("OK", "LOW", "PARCHED")[water_level + 1], water_level))

	// the fullest container you're wearing or holding
	var/load = 0
	for(var/obj/item/I in get_equipped_items(TRUE) + held_items)
		var/datum/component/storage/storage = I.GetComponent(/datum/component/storage)
		if(storage)
			load = max(load, storage.get_load_fraction(src))
	var/load_level = load <= 0.75 ? F13_OK : (load <= 1 ? F13_WARN : F13_BAD)
	bars += list(f13_bar("LOAD", load, list("OK", "HEAVY", "OVER")[load_level + 1], load_level))

	var/list/limbs = list()
	var/static/list/limb_names = list(BODY_ZONE_HEAD = "Head", BODY_ZONE_CHEST = "Torso", BODY_ZONE_L_ARM = "Left arm", BODY_ZONE_R_ARM = "Right arm", BODY_ZONE_L_LEG = "Left leg", BODY_ZONE_R_LEG = "Right leg")
	for(var/zone in limb_names)
		var/obj/item/bodypart/part = get_bodypart(zone)
		var/text = "OK"
		var/level = F13_OK
		if(!part)
			text = "MISSING"
			level = F13_BAD
		else if(part.is_disabled())
			text = "DISABLED"
			level = F13_BAD
		else if(part.brute_dam + part.burn_dam > 0)
			var/hurt_badly = (part.brute_dam + part.burn_dam) >= part.max_damage * 0.5
			text = part.burn_dam > part.brute_dam ? "BURNED" : "BRUISED"
			level = hurt_badly ? F13_BAD : F13_WARN
		limbs += list(list(limb_names[zone], text, level))

	var/list/effects = list()
	for(var/category in alerts)
		var/obj/screen/alert/alert = alerts[category]
		effects |= alert.name

	return list("bars" = bars, "limbs" = limbs, "effects" = effects)

/proc/f13_bar(label, fraction, text, level)
	return list(label, round(clamp(fraction, 0, 1) * 100), text, level)

#undef F13_OK
#undef F13_WARN
#undef F13_BAD

#endif
