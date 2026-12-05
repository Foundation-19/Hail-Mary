// Caravan
/datum/crafting_recipe/carbase/truckcaravan
	name = "Carvan engineless Pickup"
	result = /obj/vehicle/sealed/modular/truck/caravan/unequipped
	reqs = list(/obj/structure/vehicle_wreck/truck = 1,
				/obj/item/stack/sheet/metal = 20,
				/obj/item/stack/cable_coil = 8)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLECOREPARTS


// Scavenged car rebuilds. A derelict is cut open with a welder (see /obj/structure/wreck/car) and then
// fitted with a drivetrain, a set of tyres, an engine and the odds and ends that make it roadworthy.
#define DERELICT_REBUILD_REQS(wreck_path) list( \
	wreck_path = 1, \
	/obj/item/mecha_parts/part/car_autoshaft = 1, \
	/obj/item/mecha_parts/part/car_tire = 4, \
	/obj/item/mecha_parts/part/car_engine = 1, \
	/obj/item/assembly/igniter = 1, \
	/obj/item/stock_parts/cell = 1, \
	/obj/item/light/bulb = 1, \
	/obj/item/stack/cable_coil = 10, \
	/obj/item/stack/sheet/leather = 5, \
	/obj/item/stack/sheet/glass = 6, \
	/obj/item/stack/sheet/metal = 5, \
	/obj/item/stack/rods = 5)

/datum/crafting_recipe/carbase/rebuild
	tools = list(TOOL_WELDER, TOOL_WRENCH, TOOL_SCREWDRIVER)
	time = 150
	category = CAT_VEHICLES
	subcategory = CAT_CARS

/datum/crafting_recipe/carbase/rebuild/pickup
	name = "Rebuild Pickup Truck"
	result = /obj/vehicle/sealed/modular/car/pickup
	reqs = DERELICT_REBUILD_REQS(/obj/structure/vehicle_wreck/pickup)

/datum/crafting_recipe/carbase/rebuild/jeep
	name = "Rebuild Jeep"
	result = /obj/vehicle/sealed/modular/car/jeep
	reqs = DERELICT_REBUILD_REQS(/obj/structure/vehicle_wreck/jeep)

/datum/crafting_recipe/carbase/rebuild/highwayman
	name = "Rebuild Highwayman"
	result = /obj/vehicle/sealed/modular/car/highwayman
	reqs = DERELICT_REBUILD_REQS(/obj/structure/vehicle_wreck/highwayman)

/datum/crafting_recipe/carbase/rebuild/corvega
	name = "Rebuild Corvega"
	result = /obj/vehicle/sealed/modular/car/corvega
	reqs = DERELICT_REBUILD_REQS(/obj/structure/vehicle_wreck/corvega)

/datum/crafting_recipe/carbase/rebuild/buggy
	name = "Rebuild Buggy"
	result = /obj/vehicle/sealed/modular/buggy
	reqs = DERELICT_REBUILD_REQS(/obj/structure/vehicle_wreck/buggy)

#undef DERELICT_REBUILD_REQS

//Vertibird combat conversion
/datum/crafting_recipe/carbase/vertibird/armed
	name = "Combat Vertibird"
	result = /obj/vehicle/sealed/modular/vertibird/combat
	reqs = list(/obj/vehicle/sealed/modular/vertibird = 1,
				/obj/item/stack/sheet/metal = 100,
				/obj/item/stack/crafting/electronicparts = 50,
				/obj/item/stack/sheet/prewar = 50)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_CARS
	always_available = FALSE

/// Every other kind of vertibird is a different aircraft, so only the exact type in reqs is taken
/datum/crafting_recipe/carbase/vertibird/armed/New()
	. = ..()
	blacklist |= typesof(/obj/vehicle/sealed/modular/vertibird) - reqs[1]
	// The aircraft is passed to the result instead of being scrapped, so its condition carries over
	parts = list()
	parts[reqs[1]] = 1

/datum/crafting_recipe/carbase/vertibird/armed/check_requirements(mob/user, list/collected_requirements)
	. = ..()
	if(!.)
		return
	for(var/obj/vehicle/sealed/modular/vehicle in collected_requirements[reqs[1]])
		if(blacklist.Find(vehicle.type))
			continue
		var/blocker = vehicle.get_consume_blocker()
		if(blocker)
			to_chat(user, span_warning(blocker))
			return FALSE

//Vertibird NCR combat conversion
/datum/crafting_recipe/carbase/vertibird/armed/ncr
	name = "NCR Combat Vertibird"
	result = /obj/vehicle/sealed/modular/vertibird/ncr/combat
	reqs = list(/obj/vehicle/sealed/modular/vertibird/ncr = 1,
				/obj/item/stack/sheet/metal = 100,
				/obj/item/stack/crafting/electronicparts = 50,
				/obj/item/stack/sheet/prewar = 50)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VERTIBIRD
	always_available = FALSE

//Vertibird BOS combat conversion
/datum/crafting_recipe/carbase/vertibird/armed/brotherhood
	name = "Brotherhood Combat Vertibird"
	result = /obj/vehicle/sealed/modular/vertibird/brotherhood/combat
	reqs = list(/obj/vehicle/sealed/modular/vertibird/brotherhood = 1,
				/obj/item/stack/sheet/metal = 100,
				/obj/item/stack/crafting/electronicparts = 50,
				/obj/item/stack/sheet/prewar = 50)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VERTIBIRD
	always_available = FALSE

//Vertibird Enclave combat conversion
/datum/crafting_recipe/carbase/vertibird/armed/enclave
	name = "Enclave Combat Vertibird"
	result = /obj/vehicle/sealed/modular/vertibird/enclave/combat
	reqs = list(/obj/vehicle/sealed/modular/vertibird/enclave = 1,
				/obj/item/stack/sheet/metal = 100,
				/obj/item/stack/crafting/electronicparts = 50,
				/obj/item/stack/sheet/prewar = 50)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VERTIBIRD
	always_available = FALSE

//Lebgion balloon combat conversion
/datum/crafting_recipe/carbase/vertibird/armed/balloon
	name = "Legion Balloon"
	result = /obj/vehicle/sealed/modular/vertibird/balloon/combat
	reqs = list(/obj/vehicle/sealed/modular/vertibird/balloon = 1,
				/obj/item/stack/sheet/metal = 50,
				/obj/item/stack/crafting/electronicparts = 25,
				/obj/item/reagent_containers/pill/bitterdrink = 1,
				/obj/item/stack/sheet/prewar = 25)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VERTIBIRD
	always_available = FALSE
