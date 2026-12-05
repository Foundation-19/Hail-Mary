/obj/structure/wreck
	anchored = 1
	density = 1
	layer = MOB_LAYER + 1
	/// What can be drained out of it: "vehicle" for what is left in an old tank and sump, "drums" for old drums, or null for nothing
	var/fluid_source
	/// Whether a wrecked vehicle had a radiator for old coolant to be left in
	var/has_radiator = TRUE
	/// How many drums are in the pile
	var/drum_count = 0
	/// Reagent path to units still left in it. Worked out the first time anybody goes looking, so wrecks nobody touches cost nothing.
	var/list/fluid_stash
	var/fluids_rolled = FALSE
	var/draining = FALSE

/obj/structure/wreck/proc/roll_fluids()
	if(fluids_rolled)
		return
	fluids_rolled = TRUE
	switch(fluid_source)
		if("vehicle")
			fluid_stash = vehicle_roll_wreck_fluids(has_radiator)
		if("drums")
			fluid_stash = vehicle_roll_drum_fluids(drum_count)

/obj/structure/wreck/examine(mob/user)
	. = ..()
	switch(fluid_source)
		if("vehicle")
			. += span_notice("Whatever is left in its tank and sump could be drained into a container.")
		if("drums")
			. += span_notice("Some of the drums might still hold something. A container would find out.")

/obj/structure/wreck/attackby(obj/item/I, mob/living/user, params)
	if(fluid_source && user.a_intent != INTENT_HARM && istype(I, /obj/item/reagent_containers) && I.is_refillable())
		roll_fluids()
		if(draining)
			return STOP_ATTACK_PROC_CHAIN
		draining = TRUE
		vehicle_drain_stash(fluid_stash, I, user, src)
		draining = FALSE
		return STOP_ATTACK_PROC_CHAIN
	return ..()

/obj/structure/wreck/car
	name = "wrecked car"
	desc = "An old pre-war car, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/medium_vehicles.dmi'
	icon_state = "derelict"
	bound_width = 64
	fluid_source = "vehicle"
	/// The rebuildable wreck this becomes once it has been cut open with a welder. Null for scenery that cannot be rebuilt.
	var/derelict_type

/obj/structure/wreck/car/attacked_by(obj/item/I, mob/living/user, params)
	if(derelict_type && I.tool_behaviour == TOOL_WELDER)
		I.play_tool_sound(src)
		user.visible_message(span_notice("[user] starts preparing [src] for a makeover..."), \
							span_notice("You start preparing [src] for a makeover..."))
		if(!I.use_tool(src, user, 50))
			return
		playsound(get_turf(src), 'sound/items/deconstruct.ogg', 50, 1)
		user.visible_message(span_notice("[user] dexterously opens up [src]'s space."), \
							span_notice("You dexterously open up [src]'s space."))
		open_up()
		return
	. = ..()

/// Swaps the scenery for a wreck that the vehicle recipes can rebuild
/obj/structure/wreck/car/proc/open_up()
	var/obj/structure/vehicle_wreck/derelict = new derelict_type(loc)
	derelict.dir = dir
	qdel(src)
	return derelict

/obj/structure/wreck/car/truck
	name = "wrecked truck"
	desc = "An old pre-war truck, rusted and destroyed with age and weathering. Its seems repairable."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish13"
	derelict_type = /obj/structure/vehicle_wreck/pickup

/obj/structure/wreck/car/jeep
	name = "wrecked jeep"
	desc = "An old pre-war truck, rusted and destroyed with age and weathering. Its seems repairable."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish14"
	derelict_type = /obj/structure/vehicle_wreck/jeep

/obj/structure/wreck/car/highwayman
	name = "wrecked highwayman"
	desc = "An old pre-war truck, rusted and destroyed with age and weathering. Its seems repairable."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish15"
	derelict_type = /obj/structure/vehicle_wreck/highwayman

/obj/structure/wreck/car/corvega
	name = "wrecked corvega"
	desc = "An old pre-war truck, rusted and destroyed with age and weathering. Its seems repairable."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish16"
	derelict_type = /obj/structure/vehicle_wreck/corvega

/obj/structure/wreck/car/buggy
	name = "wrecked buggy"
	desc = "An old pre-war truck, rusted and destroyed with age and weathering. Its seems repairable."
	icon = 'icons/obj/structures/rubish.dmi'
	icon_state = "car_rubish17"
	derelict_type = /obj/structure/vehicle_wreck/buggy

/obj/structure/wreck/car/bike
	name = "wrecked motorcycle"
	desc = "An old pre-war motorcycle, rusted and destroyed with age and weathering."
	icon_state = "rust_light_no_wheels"
	has_radiator = FALSE

/obj/structure/wreck/bus
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	bound_width = 192
	bound_height = 64
	icon = 'icons/obj/vehicles/bus1.dmi'

/obj/structure/wreck/bus/blue
	icon_state = "blue"
	fluid_source = "vehicle"

/obj/structure/wreck/bus/blue/alt
	icon = 'icons/obj/vehicles/bus2.dmi'
	bound_width = 192
	bound_height = 64

/obj/structure/wreck/bus/orange
	icon_state = "orange"
	fluid_source = "vehicle"

/obj/structure/wreck/bus/orange/alt
	icon = 'icons/obj/vehicles/bus2.dmi'
	bound_width = 192
	bound_height = 64

/obj/structure/wreck/bus/rusted
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybus.dmi'
	icon_state = "bus"
	bound_width = 192
	bound_height = 64

/obj/structure/wreck/bus/rusted/segmented
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus1"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented1
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus2"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented2
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus3"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented3
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus4"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented4
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus5"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented5
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus6"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented6
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus7"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented7
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus8"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented8
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus9"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented9
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus10"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented10
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus11"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented11
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus12"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented12
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus13"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented13
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus14"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented14
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus15"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented15
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus16"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented16
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus17"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented17
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus18"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented18
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus19"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented19
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus20"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/bus/rusted/segmented20
	name = "wrecked bus"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	icon = 'icons/obj/vehicles/rustybussegmented.dmi'
	icon_state = "bus21"
	density = 0
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/pulowski
	name = "wrecked pulowski truck"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	bound_width = 192
	bound_height = 64
	icon = 'icons/obj/vehicles/rustybus.dmi'
	icon_state = "pulowski"
	fluid_source = "vehicle"

/obj/structure/wreck/truck1
	name = "wrecked truck"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	bound_width = 192
	bound_height = 64
	icon = 'icons/obj/vehicles/rustybus.dmi'
	icon_state = "truck1"
	fluid_source = "vehicle"

/obj/structure/wreck/truck2
	name = "wrecked truck"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	bound_width = 192
	bound_height = 64
	icon = 'icons/obj/vehicles/rustybus.dmi'
	icon_state = "truck2"
	fluid_source = "vehicle"

/obj/structure/wreck/truck3
	name = "wrecked truck"
	desc = "An old pre-war vehicle, rusted and destroyed with age and weathering."
	bound_width = 192
	bound_height = 64
	icon = 'icons/obj/vehicles/rustybus.dmi'
	icon_state = "truck3"
	fluid_source = "vehicle"

/obj/structure/wreck/trash/five_tires
	name = "Tire Pile"
	desc = "A pile of tires."
	icon = 'icons/trash.dmi'
	icon_state = "five_t"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/five_tires/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour == TOOL_ANALYZER || I.tool_behaviour == TOOL_CROWBAR)
		I.play_tool_sound(src)
		user.visible_message("<span class='notice'>[user] is checking the [src] for ones of appropiate pressure...</span>", \
							"<span class='notice'>You start checking the [src] for ones of appropiate pressure...</span>")
		if(!I.use_tool(src, user, 50))
			return
		playsound(get_turf(src), 'sound/items/deconstruct.ogg', 50, 1)
		user.visible_message("<span class='notice'>[user] finished checking both [src].</span>", \
							"<span class='notice'>You finish checking both[src].</span>")
		new /obj/item/mecha_parts/part/car_tire(loc)
		new /obj/item/mecha_parts/part/car_tire(loc)
		new /obj/item/mecha_parts/part/car_tire(loc)
		new /obj/item/mecha_parts/part/car_tire(loc)
		new /obj/item/mecha_parts/part/car_tire(loc)
		qdel(src)
		return
	. = ..()

/obj/structure/wreck/trash/two_tire
	name = "Tires"
	desc = "A set of two tires, now where are the other two?"
	icon = 'icons/trash.dmi'
	icon_state = "two_t"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/two_tire/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour == TOOL_ANALYZER || I.tool_behaviour == TOOL_CROWBAR)
		I.play_tool_sound(src)
		user.visible_message("<span class='notice'>[user] is checking the [src] for ones of appropiate pressure...</span>", \
							"<span class='notice'>You start checking the [src] for ones of appropiate pressure...</span>")
		if(!I.use_tool(src, user, 50))
			return
		playsound(get_turf(src), 'sound/items/deconstruct.ogg', 50, 1)
		user.visible_message("<span class='notice'>[user] finished checking both [src].</span>", \
							"<span class='notice'>You finish checking both[src].</span>")
		new /obj/item/mecha_parts/part/car_tire(loc)
		new /obj/item/mecha_parts/part/car_tire(loc)
		qdel(src)
		return
	. = ..()

/obj/structure/wreck/trash/one_tire
	name = "Tire"
	desc = "A single tire."
	icon = 'icons/trash.dmi'
	icon_state = "one_t"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/one_tire/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour == TOOL_ANALYZER || I.tool_behaviour == TOOL_CROWBAR)
		I.play_tool_sound(src)
		user.visible_message("<span class='notice'>[user] is checking the [src] for pressure...</span>", \
							"<span class='notice'>You start checking the [src] for pressure...</span>")
		if(!I.use_tool(src, user, 50))
			return
		playsound(get_turf(src), 'sound/items/deconstruct.ogg', 50, 1)
		user.visible_message("<span class='notice'>[user] finished checking [src].</span>", \
							"<span class='notice'>You finish checking [src].</span>")
		new /obj/item/mecha_parts/part/car_tire(loc)
		qdel(src)
		return
	. = ..()

/obj/structure/wreck/trash/halftire
	name = "Buried Tire"
	desc = "Its not treasure, but it is partially buried."
	icon = 'icons/trash.dmi'
	icon_state = "half_t"
	bound_width = 32
	bound_height = 32
	density = 0
	layer = TURF_LAYER

/obj/structure/wreck/trash/four_barrels
	name = "Barrels"
	desc = "Some metal barrels."
	icon = 'icons/trash.dmi'
	icon_state = "four_b"
	fluid_source = "drums"
	drum_count = 4
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/three_barrels
	name = "Barrels"
	desc = "Some metal barrels."
	icon = 'icons/trash.dmi'
	icon_state = "three_b"
	fluid_source = "drums"
	drum_count = 3
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/two_barrels
	name = "Barrels"
	desc = "Some metal barrels."
	icon = 'icons/trash.dmi'
	icon_state = "two_b"
	fluid_source = "drums"
	drum_count = 2
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/one_barrel
	name = "Barrels"
	desc = "Some metal barrels."
	icon = 'icons/trash.dmi'
	icon_state = "one_b"
	fluid_source = "drums"
	drum_count = 1
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/engine
	name = "Engine"
	desc = "If only you picked the automechanics perk."
	icon = 'icons/trash.dmi'
	icon_state = "engine"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/engine/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour == TOOL_WRENCH)
		I.play_tool_sound(src)
		user.visible_message("<span class='notice'>[user] starts disassambling the [src] for easier transport...</span>", \
							"<span class='notice'>You start disassambling the [src] for easier transport...</span>")
		if(!I.use_tool(src, user, 50))
			return
		playsound(get_turf(src), 'sound/items/deconstruct.ogg', 50, 1)
		user.visible_message("<span class='notice'>[user] finishes dissasambling the [src].</span>", \
							"<span class='notice'>You finish dissasambling the [src].</span>")
		new /obj/item/mecha_parts/part/car_engine(loc)
		qdel(src)
		return
	. = ..()

/obj/structure/wreck/trash/autoshaft
	name = "Automobile Shaft"
	desc = "It probably was in a vehicle at one time."
	icon = 'icons/trash.dmi'
	icon_state = "auto_shaft"
	bound_width = 32
	bound_height = 32
	density = 0
	layer = TURF_LAYER

/obj/structure/wreck/trash/autoshaft/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour == TOOL_SCREWDRIVER)
		I.play_tool_sound(src)
		user.visible_message("<span class='notice'>[user] starts disassambling the [src] for easier transport...</span>", \
							"<span class='notice'>You start disassambling the [src] for easier transport...</span>")
		if(!I.use_tool(src, user, 50))
			return
		playsound(get_turf(src), 'sound/items/deconstruct.ogg', 50, 1)
		user.visible_message("<span class='notice'>[user] finishes dissasambling the [src].</span>", \
							"<span class='notice'>You finish dissasambling the [src].</span>")
		new /obj/item/mecha_parts/part/car_autoshaft(loc)
		qdel(src)
		return
	. = ..()

/obj/structure/wreck/trash/bus_door
	name = "Lonely Bus Door"
	desc = "A bus door, missing the rest of the bus."
	icon = 'icons/trash.dmi'
	icon_state = "bus_door"
	bound_width = 32
	bound_height = 32
	density = 0
	layer = TURF_LAYER

/obj/structure/wreck/trash/secway
	name = "Broken Secway"
	desc = "Looks like the axle was split in half."
	icon = 'icons/trash.dmi'
	icon_state = "secwaybroke"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/brokenvendor
	name = "Broken Vendor"
	desc = "Looks like it it fell down by force."
	icon = 'icons/trash.dmi'
	icon_state = "technical_pile3"
	bound_width = 32
	bound_height = 32

/obj/structure/wreck/trash/machinepile
	name = "Broken Machinery"
	desc = "Looks like broken machinery."
	icon = 'icons/trash.dmi'
	icon_state = "technical_pile1"
	bound_width = 32
	bound_height = 32
	var/inuse = FALSE

/obj/structure/wreck/trash/machinepile/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/weldingtool))
		var/obj/item/weldingtool/W = I
		if(inuse) //this means that if mappers or admins want an nonharvestable version, set the uses_left to 0
			return
		inuse = TRUE //one at a time boys, this isn't some kind of weird party
		if(!I.tool_start_check(user, amount=0)) //this seems to be called everywhere, so for consistency's sake
			inuse = FALSE
			return //the tool fails this check, so stop
		user.visible_message("%SELF_NAME% starts disassembling [src].", visible_message_flags = ANONYMIZE_NAMES)
		if(!I.use_tool(src, user, 0, volume=100)) //here is the dilemma, use_tool doesn't work like do_after, so moving away screws it(?)
			inuse = FALSE
			return //you can't use the tool, so stop
		for(var/i1 in 1 to 2) //so, I hate waiting
			if(!do_after(user, 1 SECONDS*W.toolspeed, target = src)) //this is my work around, because do_After does have a move away
				user.visible_message("%SELF_NAME% stops disassembling [src].", visible_message_flags = ANONYMIZE_NAMES)
				inuse = FALSE
				return //you did something, like moving, so stop
			var/fake_dismantle = pick("plating", "rod", "rim", "part of the frame")
			user.visible_message("%SELF_NAME% slices through a [fake_dismantle].", visible_message_flags = ANONYMIZE_NAMES)
			I.play_tool_sound(src, 100)
		var/turf/usr_turf = get_turf(user)
		var/modifier = 0
		if(HAS_TRAIT(user,TRAIT_TECHNOPHREAK))
			modifier = rand(1, 3)
		for(var/i2 in 1 to (3+modifier))
			if(prob(25))
				new /obj/item/salvage/low(usr_turf)
		for(var/i3 in 1 to (1+modifier)) //this is just less lines for the same thing
			if(prob(10))
				new /obj/item/salvage/high(usr_turf)
			if(prob(10))
				new /obj/item/salvage/tool(usr_turf)
		inuse = FALSE //putting this after the -- because the first check prevents cheesing
		visible_message("[src] falls apart, the final components having been removed.")
		qdel(src)


/obj/structure/wreck/trash/machinepiletwo
	name = "Broken Machinery"
	desc = "Looks like broken machinery."
	icon = 'icons/trash.dmi'
	icon_state = "technical_pile2"
	bound_width = 32
	bound_height = 32
	var/inuse = FALSE

/obj/structure/wreck/trash/machinepiletwo/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/weldingtool))
		if(inuse) //this means that if mappers or admins want an nonharvestable version, set the uses_left to 0
			return
		inuse = TRUE //one at a time boys, this isn't some kind of weird party
		if(!I.tool_start_check(user, amount=0)) //this seems to be called everywhere, so for consistency's sake
			inuse = FALSE
			return //the tool fails this check, so stop
		user.visible_message("%SELF_NAME% starts disassembling [src].", visible_message_flags = ANONYMIZE_NAMES)
		if(!I.use_tool(src, user, 0, volume=100)) //here is the dilemma, use_tool doesn't work like do_after, so moving away screws it(?)
			inuse = FALSE
			return //you can't use the tool, so stop
		for(var/i1 in 1 to 2) //so, I hate waiting
			if(!do_after(user, 1 SECONDS, target = src)) //this is my work around, because do_After does have a move away
				user.visible_message("%SELF_NAME% stops disassembling [src].", visible_message_flags = ANONYMIZE_NAMES)
				inuse = FALSE
				return //you did something, like moving, so stop
			var/fake_dismantle = pick("plating", "rod", "rim", "part of the frame")
			user.visible_message("%SELF_NAME% slices through a [fake_dismantle].", visible_message_flags = ANONYMIZE_NAMES)
			I.play_tool_sound(src, 100)
		var/turf/usr_turf = get_turf(user)
		var/modifier = 0
		if(HAS_TRAIT(user,TRAIT_TECHNOPHREAK))
			modifier = rand(1, 3)
		for(var/i2 in 1 to (3+modifier))
			if(prob(25))
				new /obj/item/salvage/low(usr_turf)
		for(var/i3 in 1 to (1+modifier)) //this is just less lines for the same thing
			if(prob(10))
				new /obj/item/salvage/high(usr_turf)
			if(prob(10))
				new /obj/item/salvage/tool(usr_turf)
		inuse = FALSE //putting this after the -- because the first check prevents cheesing
		visible_message("[src] falls apart, the final components having been removed.")
		qdel(src)
