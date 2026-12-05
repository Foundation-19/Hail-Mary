// What the plating and guards on a vehicle cover: which side is armored, where the next plate goes, and which fragile
// parts have a shield standing in front of them. The plates and guards are parts (parts_structure.dm); the hits they
// take and turn aside are worked out in vehicle_hazards.dm.

/// The four sides of a vehicle as list(label, world direction an attack on that side comes from), front first
/obj/vehicle/sealed/modular/proc/get_side_attack_dirs()
	RETURN_TYPE(/list)
	return list(
		list("Front", dir),
		list("Left", turn(dir, 90)),
		list("Right", turn(dir, -90)),
		list("Rear", turn(dir, 180)),
	)

/// Whether a cell has any plating still fit to take a hit
/obj/vehicle/sealed/modular/proc/cell_has_plating(x, y)
	for(var/datum/vehicle_part/armor/plating in get_parts_at(x, y))
		if(plating.is_functional())
			return TRUE
	return FALSE

/// How each side stands: how many cells face out that way, how many of them have working plating, what the plating
/// there turns aside, the cover it gives and the spike damage it deals. Returns a list of
/// list(label, cells, plated, melee, bullet, energy, cover, spikes).
/obj/vehicle/sealed/modular/proc/get_armor_coverage()
	RETURN_TYPE(/list)
	. = list()
	for(var/list/side in get_side_attack_dirs())
		var/list/cells = get_exposed_cells(side[2])
		var/plated = 0
		for(var/cell in cells)
			var/datum/vehicle_part/anchor = cells[cell]
			if(cell_has_plating(anchor.x_offset, anchor.y_offset))
				plated++
		. += list(list(
			"label" = side[1],
			"cells" = length(cells),
			"plated" = plated,
			"melee" = round(get_plating_deflection(side[2], "melee"), 0.1),
			"bullet" = round(get_plating_deflection(side[2], "bullet"), 0.1),
			"energy" = round(get_plating_deflection(side[2], "energy"), 0.1),
			"cover" = round(get_side_cover(side[2]) * 100),
			"spikes" = round(get_spike_damage(side[2]), 0.1),
		))

/// A line for examining the vehicle: which sides carry plating, and how much of the side is covered
/obj/vehicle/sealed/modular/proc/describe_armor()
	. = list()
	var/list/sides = list()
	for(var/list/side in get_armor_coverage())
		if(!side["plated"])
			continue
		var/name = lowertext(side["label"])
		sides += side["plated"] < side["cells"] ? "[name] (partly)" : name
	if(length(sides))
		. += span_notice("It is armor plated on its [english_list(sides)].")

/// The sound guard standing over a part, if it has one
/obj/vehicle/sealed/modular/proc/get_guard_for(datum/vehicle_part/part)
	RETURN_TYPE(/datum/vehicle_part/guard)
	for(var/datum/vehicle_part/guard/shield in get_parts_at(part.x_offset, part.y_offset))
		if(shield.guards_slot == part.slot && shield.is_functional())
			return shield

/// Where the next plate should go: a free outer cell on the side with the least of it covered, the front first. Null when
/// every outer cell has a plate.
/obj/vehicle/sealed/modular/proc/find_armor_spot()
	var/list/best_spot
	var/best_share
	for(var/list/side in get_side_attack_dirs())
		var/list/cells = get_exposed_cells(side[2])
		if(!length(cells))
			continue
		var/plated = 0
		var/list/free_spot
		for(var/cell in cells)
			var/datum/vehicle_part/anchor = cells[cell]
			if(get_part_at(anchor.x_offset, anchor.y_offset, VPART_SLOT_ARMOR))
				plated++
			else if(!free_spot)
				free_spot = list(anchor.x_offset, anchor.y_offset, null)
		if(!free_spot)
			continue
		var/share = plated / length(cells)
		if(isnull(best_share) || share < best_share)
			best_share = share
			best_spot = free_spot
	return best_spot

/// Where a guard could go: over a part of the kind it covers that has no guard yet. Null when there is no such part.
/obj/vehicle/sealed/modular/proc/find_guard_spot(datum/vehicle_part/guard/shield)
	for(var/datum/vehicle_part/covered in parts)
		if(covered.slot == shield.guards_slot && !get_part_at(covered.x_offset, covered.y_offset, shield.slot))
			return list(covered.x_offset, covered.y_offset, null)

/// Share of the shots that would reach somebody inside from that side that the plating there stops: the share of the
/// side that has plating on it, times the most a fully plated side can stop
/obj/vehicle/sealed/modular/proc/get_side_cover(attack_dir)
	var/list/cells = get_exposed_cells(attack_dir)
	if(!length(cells))
		return 0
	var/plated = 0
	for(var/cell in cells)
		var/datum/vehicle_part/anchor = cells[cell]
		if(cell_has_plating(anchor.x_offset, anchor.y_offset))
			plated++
	return VEHICLE_PLATE_COVER * plated / length(cells)

/// Damage the spikes on that side deal to whatever claws at it, averaged over the cells a blow can land on
/obj/vehicle/sealed/modular/proc/get_spike_damage(attack_dir)
	var/list/cells = get_exposed_cells(attack_dir)
	if(!length(cells))
		return 0
	var/total = 0
	for(var/cell in cells)
		var/datum/vehicle_part/anchor = cells[cell]
		for(var/datum/vehicle_part/armor/plating in get_parts_at(anchor.x_offset, anchor.y_offset))
			total += plating.get_spike_damage()
	return total / length(cells)

/// Whatever claws at spiked plating is cut by it
/obj/vehicle/sealed/modular/attack_generic(mob/user, damage_amount = 0, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, armor_penetration = 0)
	var/spikes = get_spike_damage(get_dir(src, user))
	. = ..()
	if(!. || spikes <= 0 || QDELETED(user) || !isliving(user))
		return
	var/mob/living/attacker = user
	attacker.apply_damage(spikes, BRUTE)
	to_chat(attacker, span_userdanger("The spikes on [src] cut you!"))

/// The plate most in need of patching: the most damaged, counting dents as damage. Null when all are sound.
/obj/vehicle/sealed/modular/proc/get_patch_target()
	RETURN_TYPE(/datum/vehicle_part/armor)
	var/datum/vehicle_part/armor/worst
	for(var/datum/vehicle_part/armor/plating in parts)
		if(plating.integrity >= plating.max_integrity && !plating.dents)
			continue
		if(!worst || plating.get_integrity_ratio() < worst.get_integrity_ratio())
			worst = plating
	return worst

/// Beats a plate back into shape with the steel from a sheet. Plasteel does twice as much. Returns the plate, or null if
/// nothing needed patching or there was no sheet to use.
/obj/vehicle/sealed/modular/proc/patch_plating(obj/item/stack/sheet/sheet)
	RETURN_TYPE(/datum/vehicle_part/armor)
	var/datum/vehicle_part/armor/worst = get_patch_target()
	if(!worst || !sheet.use(1))
		return null
	worst.repair(VEHICLE_SHEET_REPAIR * (istype(sheet, /obj/item/stack/sheet/plasteel) ? 2 : 1))
	// Plating that is back to full strength is hammered flat too
	if(worst.integrity >= worst.max_integrity)
		worst.dents = 0
	return worst

/// Sheets of steel or plasteel put to the most damaged plate
/obj/vehicle/sealed/modular/proc/patch_plating_with(obj/item/stack/sheet/sheet, mob/user)
	var/datum/vehicle_part/armor/worst = get_patch_target()
	if(!worst)
		to_chat(user, span_notice("The plating on [src] doesn't need any patching."))
		return
	user.visible_message(span_notice("[user] starts patching the plating on [src]."), span_notice("You start patching the plating on [src]."))
	if(!do_after(user, 30, target = src) || QDELETED(sheet))
		return
	var/datum/vehicle_part/armor/patched = patch_plating(sheet)
	if(patched)
		to_chat(user, span_notice("You patch up the [patched.name] on [src]."))
