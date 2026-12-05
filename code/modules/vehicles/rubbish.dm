/obj/structure/statue_fal
	name = "Ranger statue"
	desc = "A big ranger statue."
	icon = 'icons/obj/structures/statue.dmi'
	icon_state = "statue1"
	bound_width = 64
	bound_height = 64
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE

/obj/structure/statue_fal/Initialize()
	. = ..()
	AddComponent(/datum/component/largetransparency, x_size = 1, y_size = 2)

//Fallout 13 rubish decoration

/obj/structure/car
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This car is damaged beyond repair."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish1"
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE
	bound_height = 64
	bound_width = 64
	var/uses_left = 2
	var/inuse = FALSE
	/// Whether anything was left in its tank and sump. Junk that never ran on anything has none.
	var/has_fluids = TRUE
	/// Whether it had a radiator for old coolant to be left in
	var/has_radiator = TRUE
	/// How many tyres it might still have on it
	var/max_tyres = 2
	/// Whether there is wiring left to strip out
	var/has_wiring = TRUE
	/// Whether what is left in it has been worked out. It is worked out the first time anybody goes looking, so wrecks nobody touches cost nothing.
	var/salvage_rolled = FALSE
	/// Reagent path to units still left in it
	var/list/fluid_stash
	var/tyres_left = 0

/// Works out what is still in the wreck, the first time anybody goes looking
/obj/structure/car/proc/roll_salvage()
	if(salvage_rolled)
		return
	salvage_rolled = TRUE
	if(has_fluids)
		fluid_stash = vehicle_roll_wreck_fluids(has_radiator)
	tyres_left = max_tyres ? rand(0, max_tyres) : 0

/obj/structure/car/examine(mob/user)
	. = ..()
	if(has_fluids)
		. += span_notice("Whatever is left in its tank and sump could be drained into a container.")
	if(max_tyres)
		. += span_notice("A <b>crowbar</b> might lever off any tyres it still has.")
	if(has_wiring)
		. += span_notice("<b>Wirecutters</b> could strip out what is left of its wiring.")
	if(uses_left > 0)
		. += span_notice("A <b>welder</b> would cut it up for salvage.")

/obj/structure/car/attackby(obj/item/I, mob/living/user, params)
	if(has_fluids && user.a_intent != INTENT_HARM && istype(I, /obj/item/reagent_containers) && I.is_refillable())
		roll_salvage()
		if(inuse)
			return STOP_ATTACK_PROC_CHAIN
		inuse = TRUE
		vehicle_drain_stash(fluid_stash, I, user, src)
		inuse = FALSE
		return STOP_ATTACK_PROC_CHAIN
	return ..()

/obj/structure/car/crowbar_act(mob/living/user, obj/item/I)
	if(!max_tyres)
		return FALSE
	. = TRUE
	roll_salvage()
	if(inuse)
		return
	if(tyres_left <= 0)
		to_chat(user, span_warning("There are no tyres left on [src] worth the effort."))
		return
	inuse = TRUE
	user.visible_message(span_notice("[user] starts levering a tyre off [src]."), span_notice("You start levering a tyre off [src]."))
	if(!I.use_tool(src, user, 6 SECONDS, volume = 50))
		inuse = FALSE
		return
	inuse = FALSE
	if(tyres_left <= 0)
		return
	tyres_left--
	var/turf/drop = get_turf(user)
	if(prob(35))
		new /obj/item/mecha_parts/part/car_tire(drop)
		to_chat(user, span_notice("The tyre comes off with tread still on it. Somebody's car will be glad of it."))
	else
		new /obj/item/scrap_tyre(drop)
		to_chat(user, span_notice("The tyre comes off cracked and bald. It might retread."))

/obj/structure/car/wirecutter_act(mob/living/user, obj/item/I)
	. = TRUE
	if(inuse)
		return
	if(!has_wiring)
		to_chat(user, span_warning("The wiring has already been stripped out of [src]."))
		return
	inuse = TRUE
	user.visible_message(span_notice("[user] starts stripping the wiring out of [src]."), span_notice("You start stripping the wiring out of [src]."))
	if(!I.use_tool(src, user, 5 SECONDS, volume = 50))
		inuse = FALSE
		return
	inuse = FALSE
	if(!has_wiring)
		return
	has_wiring = FALSE
	var/turf/drop = get_turf(user)
	new /obj/item/stack/cable_coil(drop, rand(5, 10))
	if(prob(40))
		new /obj/item/stack/crafting/electronicparts(drop, 1)
	to_chat(user, span_notice("You pull out a tangle of old wiring."))



/obj/structure/car/welder_act(mob/living/user, obj/item/I)
	. = TRUE

	if(inuse || uses_left <= 0) //this means that if mappers or admins want an nonharvestable version, set the uses_left to 0
		return
	inuse = TRUE //one at a time boys, this isn't some kind of weird party
	if(!I.tool_start_check(user, amount=0)) //this seems to be called everywhere, so for consistency's sake
		inuse = FALSE
		return //the tool fails this check, so stop
	user.visible_message("%SELF_NAME% starts disassembling [src].", visible_message_flags = ANONYMIZE_NAMES)
	if(!I.use_tool(src, user, 10 SECONDS, volume=100))
		user.visible_message("%SELF_NAME% stops disassembling [src].", visible_message_flags = ANONYMIZE_NAMES)
		inuse = FALSE
		return //you did something, like moving, so stop
	var/fake_dismantle = pick("plating", "rod", "rim", "part of the frame")
	user.visible_message("%SELF_NAME% slices through a [fake_dismantle].", visible_message_flags = ANONYMIZE_NAMES)

	var/turf/usr_turf = get_turf(user) //Bellow are the changes made by PR#256
	var/modifier = 0
	if(HAS_TRAIT(user,TRAIT_TECHNOPHREAK))
		modifier += rand(1,3)
	var/obj/item/l = user.get_inactive_held_item()
	if(istype(l,/obj/item/weldingtool))
		var/obj/item/weldingtool/WO = l
		if(WO.tool_start_check(user, amount=3))
			WO.use(3)
			modifier++
	for(var/i2 in 1 to (2+modifier))
		new /obj/item/salvage/low(usr_turf)
	for(var/i3 in 1 to (1+modifier)) //this is just less lines for the same thing
		if(prob(6))
			new /obj/item/salvage/high(usr_turf)
	uses_left--
	inuse = FALSE //putting this after the -- because the first check prevents cheesing
	if(uses_left <= 0) //I prefer to put any qdel stuff at the very end, with src being the very last thing
		visible_message("[src] falls apart, the final components having been removed.")
		qdel(src)


/obj/structure/car/rubbish1
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This car is damaged beyond repair."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish1"
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE

/obj/structure/car/rubbish1alt
	icon_state = "car_rubish12"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish2
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This car is damaged beyond repair."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish2"
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE

/obj/structure/car/rubbish2alt
	icon_state = "car_rubish22"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish3
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This car might be repairable."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish3"
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE

/obj/structure/car/rubbish3alt
	icon_state = "car_rubish32"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish4
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This car is damaged beyond repair."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish4"
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE

/obj/structure/car/rubbish5
	icon_state = "car_rubish5"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish6
	icon_state = "car_rubish6"
	bound_width = 32
	bound_height = 32
	layer = WALL_OBJ_LAYER

/obj/structure/car/rubbish7
	icon_state = "car_rubish7"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish8
	icon_state = "notsorubbish"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish9_1
	icon_state = "rubbish_lights"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish9_2
	icon_state = "rubbish_lights2"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish10
	icon = 'icons/obj/structures/car_light.dmi'
	icon_state = "rubbish10"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish11
	icon_state = "rubbish11"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/rubbish_lights
	icon = 'icons/obj/structures/car_light.dmi'
	icon_state = "rubbish_lights"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/derelict
	icon = 'icons/vehicles/medium_vehicles.dmi'
	icon_state = "derelict"
	bound_height = 32
	pixel_y = -4
	layer = LATTICE_LAYER

/obj/structure/car/derelict/alt
	icon_state = "derelict2"

/obj/structure/car/motoryclevert
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This motorcycle is damaged beyond repair."
	icon = 'icons/vehicles/medium_vehicles.dmi'
	icon_state = "bike_rust_med_no_wheels"
	bound_height = 32
	bound_width = 32
	layer = ABOVE_MOB_LAYER
	has_radiator = FALSE
	max_tyres = 0

/obj/structure/car/motoryclevert/light
	icon_state = "rust_light_no_wheels"

/obj/structure/car/motoryclevert/green
	icon_state = "bike_no_wheels"

/obj/structure/car/motoryclevert/med
	icon_state = "bike_rust_med_no_wheels"

/obj/structure/car/motoryclehor
	name = "pre-War rubbish"
	desc = "A rusty pre-War automobile carcass.<br>This motorcycle is damaged beyond repair."
	icon = 'icons/vehicles/medium_vehicles.dmi'
	icon_state = "rust_light_no_wheels"
	bound_height = 32
	layer = ABOVE_MOB_LAYER
	has_radiator = FALSE
	max_tyres = 0

/obj/structure/car/motoryclehor/light
	icon_state = "rust_light_no_wheels"

/obj/structure/car/motoryclehor/green
	icon_state = "bike_no_wheels"

/obj/structure/car/motoryclehor/med
	icon_state = "bike_rust_med_no_wheels"

/obj/structure/car/totaledbuggy
	name = "totaled buggy"
	desc = "A totaled buggy."
	icon = 'icons/vehicles/centeredsmaller.dmi'
	icon_state = "junk_red"
	layer = ABOVE_MOB_LAYER

/obj/structure/car/totaledbuggy/dune
	icon_state = "junk_dune"

/obj/structure/car/totaledbuggy/olive
	icon_state = "junk_olive"

/obj/structure/car/totaledbuggy/hot
	icon_state = "junk_hot"

/obj/structure/car/junk
	desc = "Old pre-war junk, salvageable for parts with a welder."
	bound_width = 32
	bound_height = 32
	has_fluids = FALSE
	has_radiator = FALSE
	max_tyres = 0

/obj/structure/car/junk/pod
	name = "Empty Protectron Pod"
	icon = 'icons/mob/nest_new.dmi'
	icon_state = "scanner_modified"

/obj/structure/car/junk/generator
	name = "generator"
	icon = 'icons/obj/machines/gravity_generator.dmi'
	icon_state = "fix2_6"

/obj/structure/car/junk/generator/alt
	icon_state = "fix2_4"

/obj/structure/car/junk/emitter
	name = "Prototype Emitter"
	icon = 'icons/obj/turrets.dmi'
	icon_state = "protoemitter"

/obj/structure/car/junk/focuser
	name = "Particle Focusing EM Lens"
	icon = 'icons/obj/machines/particle_accelerator.dmi'
	icon_state = "power_box"

/obj/structure/car/junk/smes
	name = "broken electrical equipment"
	icon = 'icons/obj/power.dmi'
	icon_state = "smes"

/obj/structure/car/junk/computer
	name = "strange device"
	icon = 'icons/obj/computer.dmi'
	icon_state = "lunar"

/obj/structure/car/junk/atm
	name = "strange device"
	icon = 'icons/obj/money_machine.dmi'
	icon_state = "bogdanoff"

/obj/structure/car/junk/airfilt
	name = "air filtration system"
	icon = 'icons/turf/walls/subway.dmi'
	icon_state = "subwaytopmiddlealt"
	density = FALSE
	layer = LATTICE_LAYER
	pixel_y = 29

/obj/structure/car/junk/panel
	name = "pipe panel"
	icon = 'icons/obj/structures/wallmounts.dmi'
	icon_state = "pipes_1"
	density = FALSE
	layer = LATTICE_LAYER
	pixel_y = 32

/obj/structure/car/junk/xray
	name = "film viewer"
	icon = 'icons/obj/wendover.dmi'
	icon_state = "xray"
	density = FALSE
	layer = LATTICE_LAYER
	pixel_y = 32


/obj/structure/debris/v1
	name = "pre-War building debris"
	desc = "A pre-War building debris."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "debris1"
	bound_width = 64
	bound_height = 64
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE


/obj/structure/debris/v2
	name = "pre-War building debris"
	desc = "A pre-War building debris."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "debris2"
	bound_width = 64
	bound_height = 64
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE


/obj/structure/debris/v3
	name = "pre-War building debris"
	desc = "A pre-War building debris."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "debris3"
	bound_width = 64
	bound_height = 64
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE


/obj/structure/debris/v4
	name = "pre-War building debris"
	desc = "A pre-War building debris."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "debris4"
	bound_width = 64
	bound_height = 64
	anchored = 1
	density = 1
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE

/obj/structure/debris/hvac
	name = "HVAC Machine"
	desc = "A machine that, once, worked as a heater and air conditioner from the roof ! Now ? Its just junk and debris, not even salvageable."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "smoke0"
	anchored = 1
	density = 1

/obj/structure/debris/hvac/rusted
	color = "#A47449"

/obj/structure/debris/hvac/rusted2
	color = "#9b6435"

/obj/structure/debris/hvac/rusted3
	color = "#b67237"
