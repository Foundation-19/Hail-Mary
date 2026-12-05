/obj/machinery/light/sign/eastwood
	name = "eastwood sign"
	icon_state = "eastwood_on"
	base_state = "eastwood_on"
	icon = 'icons/obj/sign.dmi'
	density = 0
	desc = "So awful..."
	light_color = LIGHT_COLOR_RED
//Shopping Cart
/obj/structure/shopping_cart
	name = "shopping cart"
	icon_state = "cart"
	icon = 'icons/obj/cart.dmi'
	desc = "A rusty old shopping cart. It's wheels have melted and it's now very stuck on the ground."
// Signs
/obj/structure/sign/crosswalk
	name = "crosswalk"
	icon_state = "zebracrossing"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/yield
	name = "yield"
	icon_state = "yeld"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/stop
	name = "Stop"
	icon_state = "stop"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/do_not_enter
	name = "do not enter"
	icon_state = "donotenter"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/parking
	name = "parking"
	icon_state = "parking"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/cafesign
	name = "cafe sign"
	icon_state = "cafesign"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/gasolinesign
	name = "gasoline sign"
	icon_state = "gasolinesign"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/humansign
	name = "human sign"
	icon_state = "humansign"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/waysign
	name = "way sign"
	icon_state = "waysign"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/zebra
	name = "zebra"
	icon_state = "zebra"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/radiation
	name = "radiation"
	icon_state = "radiation"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/radiation_l
	name = "radiation"
	icon_state = "radiation_l"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/flag_texas
	name = "Texas Flag"
	icon_state = "flag_texas"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/radiation_l
	name = "radiation"
	icon_state = "radiation_l"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/sheriff
	name = "sheriff"
	icon_state = "sheriff"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/bank
	name = "bank"
	icon_state = "bank"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/gunshop
	name = "gun shop"
	icon_state = "gunshop"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/gas
	name = "gas"
	icon_state = "gas"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/flag_arkansas
	name = "Arkansas Flag"
	icon_state = "flag_arkansas"
	icon = 'icons/obj/signs_small.dmi'

/obj/structure/sign/brotherhoodcardboard
	name = "Brotherhood Of Steal?"
	desc = "A cardobard sign with the Brotherhood logo and name scribbled onto it."
	icon_state = "cardboardsteal"
	icon = 'icons/obj/sign.dmi'

//Gas Pumps

/**
 * A pre-war filling station pump. The electrics are long dead, but the hand crank still lifts fuel from the tank underground.
 * What is left down there is worked out the first time anybody cranks it, and seeps back slowly from the time that has passed, so a pump costs nothing while it stands.
 */
/obj/structure/gas_pump
	name = "Gas Pump"
	desc = "A pre-war filling station pump. The electrics are long dead, but the hand crank on the side still lifts fuel from the tank underground."
	icon = 'icons/obj/items__port.dmi'
	/// Units of fuel left within reach of the pump, or -1 before anybody has tried it
	var/reserve = -1
	var/reserve_max = 400
	/// Units that seep back within reach of the pump every minute
	var/seep_per_minute = 2
	var/last_seep = 0
	/// Units lifted each turn of the crank
	var/crank_amount = 10
	var/cranking = FALSE

/obj/structure/gas_pump/proc/update_reserve()
	if(reserve < 0)
		reserve = rand(round(reserve_max * 0.25), reserve_max)
		last_seep = world.time
		return
	reserve = min(reserve_max, reserve + (world.time - last_seep) / (1 MINUTES) * seep_per_minute)
	last_seep = world.time

/obj/structure/gas_pump/examine(mob/user)
	. = ..()
	. += span_notice("Crank it with a container in hand to fill it, or with an empty hand to fill a vehicle parked alongside.")
	if(reserve < 0)
		return
	update_reserve()
	if(reserve < crank_amount)
		. += span_warning("The last few turns of the crank brought up nothing but air. It wants time for more to seep through.")
	else if(reserve < reserve_max * 0.3)
		. += span_notice("The crank has been bringing up less with every turn.")
	else
		. += span_notice("The crank turns heavy, with plenty still down below.")

/obj/structure/gas_pump/attackby(obj/item/I, mob/living/user, params)
	if(user.a_intent != INTENT_HARM && istype(I, /obj/item/reagent_containers) && I.is_refillable())
		crank(user, I)
		return STOP_ATTACK_PROC_CHAIN
	return ..()

/obj/structure/gas_pump/attack_hand(mob/user, act_intent, attackchain_flags)
	. = ..()
	if(.)
		return
	var/obj/vehicle/sealed/modular/target = find_vehicle()
	if(!target)
		to_chat(user, span_notice("There is nothing parked alongside [src] to fill. Bring a vehicle up to it, or a container to fill."))
		return
	crank(user, null, target)
	return TRUE

/// The vehicle parked alongside, if any
/obj/structure/gas_pump/proc/find_vehicle()
	for(var/obj/vehicle/sealed/modular/vehicle in range(3, src))
		if(bounds_dist(src, vehicle) < world.icon_size)
			return vehicle
	return null

/// Cranks fuel up into a container or a vehicle's tank until it is full, the pump runs dry, or the worker stops
/obj/structure/gas_pump/proc/crank(mob/user, obj/item/reagent_containers/container, obj/vehicle/sealed/modular/vehicle)
	if(cranking)
		to_chat(user, span_warning("Somebody is already working the crank."))
		return FALSE
	update_reserve()
	if(reserve < 1)
		to_chat(user, span_warning("The crank brings up nothing but air. It wants time for more to seep through."))
		return FALSE
	cranking = TRUE
	user.visible_message(span_notice("[user] starts working the crank on [src]."), span_notice("You start working the crank on [src]."))
	var/total = 0
	var/stop_reason
	while(TRUE)
		if(!do_after(user, 2 SECONDS, target = src))
			break
		if(container && (QDELETED(container) || !user.is_holding(container)))
			break
		if(!container && (QDELETED(vehicle) || bounds_dist(src, vehicle) >= world.icon_size))
			stop_reason = "The vehicle has moved away from the pump."
			break
		update_reserve()
		if(reserve < 1)
			stop_reason = "The crank starts bringing up air. It is dry for now."
			break
		var/moved = lift(container, vehicle)
		if(moved <= 0)
			stop_reason = container ? "[container] is full." : "The tank of [vehicle] is full, or it has no tank to take fuel."
			break
		total += moved
		playsound(src, 'sound/effects/refill.ogg', 30, TRUE)
	cranking = FALSE
	if(stop_reason)
		to_chat(user, span_notice(stop_reason))
	if(total > 0)
		to_chat(user, span_notice("You cranked up [round(total)] units of fuel."))
		if(vehicle)
			SStgui.update_uis(vehicle)
	return total > 0

/// One turn of the crank, into a container or else a vehicle's tank. Returns how much fuel came up.
/obj/structure/gas_pump/proc/lift(obj/item/reagent_containers/container, obj/vehicle/sealed/modular/vehicle)
	update_reserve()
	var/amount = min(crank_amount, reserve)
	if(amount < 1)
		return 0
	var/moved = 0
	if(container)
		moved = min(amount, container.reagents.maximum_volume - container.reagents.total_volume)
		if(moved > 0)
			container.reagents.add_reagent(/datum/reagent/fuel, moved)
	else if(vehicle)
		moved = vehicle.add_fuel(/datum/reagent/fuel, amount)
	reserve -= max(moved, 0)
	return max(moved, 0)

/// The painted pumps have been looked after. Their seals still hold, so every turn of the crank lifts a full measure.
/obj/structure/gas_pump/oilpump1X
	name = "Gas Pump"
	icon_state = "oilpump1X"
	icon = 'icons/obj/items__port.dmi'

/obj/structure/gas_pump/oilpump2X
	name = "Gas Pump"
	icon_state = "oilpump2X"
	icon = 'icons/obj/items__port.dmi'

/obj/structure/gas_pump/oilpump3X
	name = "Gas Pump"
	icon_state = "oilpump3X"
	icon = 'icons/obj/items__port.dmi'

/obj/structure/gas_pump/oilpump4X
	name = "Gas Pump"
	icon_state = "oilpump4X"
	icon = 'icons/obj/items__port.dmi'

/// The rusted pumps leak past their worn seals, so every turn of the crank lifts half a measure
/obj/structure/gas_pump/oilpump1
	name = "Gas Pump"
	icon_state = "oilpump1"
	icon = 'icons/obj/items__port.dmi'
	crank_amount = 5

/obj/structure/gas_pump/oilpump2
	name = "Gas Pump"
	icon_state = "oilpump2"
	icon = 'icons/obj/items__port.dmi'
	crank_amount = 5

/obj/structure/gas_pump/oilpump3
	name = "Gas Pump"
	icon_state = "oilpump3"
	icon = 'icons/obj/items__port.dmi'
	crank_amount = 5

/obj/structure/gas_pump/oilpump4
	name = "Gas Pump"
	icon_state = "oilpump4"
	icon = 'icons/obj/items__port.dmi'
	crank_amount = 5

//Plushies
/obj/item/toy/plush/deer
	name = "deer plushie"
	desc = "An adorable stuffed toy that resembles a deer."
	icon = 'icons/obj/items__port.dmi'
	icon_state = "deer"
	attack_verb = list("headbutt", "booped", "bapped", "bumped")
	squeak_override = list('sound/items/deerplush.ogg' = 1)

/obj/structure/bed/small_nest
	name = "small nest"
	desc = "A small round nest that looks soft"
	buildstacktype = /obj/item/stack/sheet/mineral/wood
	icon_state = "nest_chair"
	max_integrity = 80

/obj/structure/bed/big_nest
	name = "big nest"
	desc = "A big round nest that looks soft"
	buildstacktype = /obj/item/stack/sheet/mineral/wood
	icon_state = "nest_chair_large"
	max_integrity = 80

//alien coins from virgo

/obj/item/coin/iron/strangecoin1
	name = "strange coin"
	desc = "A strange triangle shaped coin."
	icon = 'icons/obj/items__port.dmi'
	icon_state = "triangle-p"

/obj/item/coin/iron/strangecoin2
	name = "strange coin"
	desc = "A strange triangle shaped coin."
	icon = 'icons/obj/items__port.dmi'
	icon_state = "triangle-g"

/obj/item/coin/iron/strangecoin3
	name = "strange coin"
	desc = "A strange triangle shaped coin."
	icon = 'icons/obj/items__port.dmi'
	icon_state = "triangle-s"

/obj/item/coin/iron/strangecoin4
	name = "strange coin"
	desc = "A strange triangle shaped coin."
	icon = 'icons/obj/items__port.dmi'
	icon_state = "triangle"

//Playground

/obj/structure/playground/slide
	name = "Slide"
	desc = "A slide! Oh god, it's metal. Don't go down in the summer."
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "slide"

/obj/structure/playground/merrygoround
	name = "Merry go Round!"
	desc = "Speeeeen."
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "merry_go_round"

/obj/structure/playground/ride/brown
	name = "spring rider"
	desc = "Bo-ing!"
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "brown_ride"

/obj/structure/playground/ride/white
	name = "spring rider"
	desc = "Bo-ing!"
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "white_ride"

/obj/structure/playground/ride/white2
	name = "spring rider"
	desc = "Bo-ing!"
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "white2_ride"

/obj/structure/playground/ride/black
	name = "spring rider"
	desc = "Bo-ing!"
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "black_ride"

/obj/structure/playground/ride/red
	name = "spring rider"
	desc = "Bo-ing!"
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "red_ride"

/obj/structure/playground/hopscotch_number
	name = "hopscotch"
	desc = "Hop to it."
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "hopscotch_number"

/obj/structure/playground/hopscotch
	name = "hopscotch"
	desc = "Hop to it."
	icon = 'icons/obj/playground64x32.dmi'
	icon_state = "hopscotch"

/obj/structure/playground/tireswing
	name = "Tire swing"
	desc = "Swing Low."
	icon = 'icons/obj/playground100x100.dmi'
	icon_state = "tire_swing"

/obj/structure/playground/seesaw
	name = "See Saw"
	desc = "For all your ups and downs in life."
	icon = 'icons/obj/playground100x100.dmi'
	icon_state = "see_saw"

/obj/structure/playground/sandbox
	name = "Sandbox"
	desc = "Gritty."
	icon = 'icons/obj/playground100x100.dmi'
	icon_state = "sandbox"

/obj/structure/playground/swings
	name = "Swings"
	desc = "Swing high! Swing low! Jump off and break your toe!"
	icon = 'icons/obj/playground100x100.dmi'
	icon_state = "swings"

/obj/structure/playground/vollyball
	name = "Vollyball"
	desc = "What goes around comes around."
	icon = 'icons/obj/playground100x100.dmi'
	icon_state = "vollyball"

/obj/structure/playground/monkeybars
	name = "Monkey Bars"
	desc = "Funny..there's no monkeys!"
	icon = 'icons/obj/playground100x100.dmi'
	icon_state = "monkeybars"

//Things from Mojave Sun, credit for the spirits go to them.

//Rugs

/obj/structure/rug/carpet
	name = "run carpet"
	desc = "Roll around on it!"
	icon = 'icons/obj/run_carpets.dmi'
	icon_state = "carpet"

/obj/structure/rug/carpet2
	name = "run carpet"
	desc = "Roll around on it!"
	icon = 'icons/obj/run_carpets.dmi'
	icon_state = "carpet2"

/obj/structure/rug/carpet3
	name = "run carpet"
	desc = "Roll around on it!"
	icon = 'icons/obj/run_carpets.dmi'
	icon_state = "carpet3"

/obj/structure/rug/carpet4
	name = "run carpet"
	desc = "Roll around on it!"
	icon = 'icons/obj/run_carpets.dmi'
	icon_state = "carpet4"

//bigger rugs

/obj/structure/rug/big/rug_rubber
	name = "rubber rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_rubber"

/obj/structure/rug/big/rug_rubber
	name = "rubber rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_rubber"

/obj/structure/rug/big/rug_fancy
	name = "fancy rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_fancy"

/obj/structure/rug/big/rug_red
	name = "red rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_red"

/obj/structure/rug/big/rug_yellow
	name = "yellow rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_yellow"

/obj/structure/rug/big/rug_blue_shag
	name = "blue shag rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_blue_shag"

/obj/structure/rug/big/rug_blue
	name = "blue rug"
	desc = "Roll around on it!"
	icon = 'icons/obj/64x64_rugs.dmi'
	icon_state = "rug_blue"

/obj/structure/rug/mat
	name = "mat"
	desc = "Roll around on it!"
	icon = 'icons/obj/miscellaneous.dmi'
	icon_state = "mat_blank"

/obj/structure/rug/mat/welcome
	name = "welcome mat"
	desc = "Roll around on it!"
	icon = 'icons/obj/miscellaneous.dmi'
	icon_state = "mat_welcome"
