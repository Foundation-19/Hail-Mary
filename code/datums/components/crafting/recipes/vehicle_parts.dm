/datum/crafting_recipe/jerrycan
	name = "Jerrycan"
	result = /obj/item/reagent_containers/jerrycan
	reqs = list(/obj/item/stack/sheet/plastic = 5)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/mountedseat
	name = "Mounted seat"
	result = /obj/item/vehicle_part/seat
	reqs = list(/obj/item/stack/sheet/plastic = 2,
				/obj/item/stack/sheet/cloth = 4)
	time = 20
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gunner_seat
	name = "Gunner's seat"
	result = /obj/item/vehicle_part/gunner_seat
	reqs = list(/obj/item/stack/sheet/metal = 2,
				/obj/item/stack/sheet/cloth = 4,
				/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WELDER)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/fuel_tank
	name = "Fuel Tank"
	result = /obj/item/reagent_containers/fuel_tank
	reqs = list(/obj/item/stack/sheet/plastic = 10,
				/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/adv_fuel_tank
	name = "Upgrade Fuel Tank"
	result = /obj/item/reagent_containers/fuel_tank/upgraded
	reqs = list(/obj/item/reagent_containers/fuel_tank = 1,
				/obj/item/stack/crafting/goodparts = 2,
				/obj/item/stack/sheet/mineral/titanium = 5)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/hyper_fuel_tank
	name = "Hyper Fuel Tank"
	result = /obj/item/reagent_containers/fuel_tank/hyper
	reqs = list(/obj/item/reagent_containers/fuel_tank/upgraded = 1,
				/obj/item/stack/crafting/goodparts = 10,
				/obj/item/stack/sheet/mineral/diamond = 5)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

//HMG

/datum/crafting_recipe/gun/HMGvehicle
	name = "Improvised HMG (for vehicles)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/lmg/hobo
	reqs = list(/obj/item/gun/ballistic/automatic/autopipe = 2,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/sheet/prewar = 5,
	/obj/item/stack/sheet/mineral/titanium = 5,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_WORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/HMGvehicle/normal
	name = "Normal HMG (for vehicles)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/lmg
	reqs = list(/obj/item/mecha_parts/mecha_equipment/weapon/ballistic/lmg/hobo = 1,
	/obj/item/stack/crafting/metalparts = 2,
	/obj/item/stack/sheet/prewar = 6,
	/obj/item/stack/sheet/mineral/titanium = 6,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/HMGvehicle/upgraded
	name = "Upgraded HMG (for vehicles)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/lmg/auto
	reqs = list(/obj/item/mecha_parts/mecha_equipment/weapon/ballistic/lmg = 1,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/sheet/prewar = 8,
	/obj/item/stack/sheet/mineral/titanium = 8,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/lmgammo
	name = "LMG Ammo for vehicles"
	result = /obj/item/mecha_ammo/lmg/craftable
	reqs = list(/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/sheet/prewar = 5,
	/obj/item/stack/ore/blackpowder = 1,
	/obj/item/stack/sheet/mineral/titanium = 1,
	)
	tools = list(TOOL_WORKBENCH)
	time = 5
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/*/datum/crafting_recipe/gun/minigunVehicle
	name = "Minigun"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/minigun
	reqs = list(/obj/item/stack/crafting/metalparts = 10,
	/obj/item/stack/crafting/goodparts = 5,
	/obj/item/stack/crafting/electronicparts = 5,
	/obj/item/stack/sheet/metal = 10,
	/obj/item/stack/sheet/mineral/titanium = 20,
	/obj/item/stack/rods = 6,
	/obj/item/advanced_crafting_components/assembly = 1,
	/obj/item/advanced_crafting_components/receiver = 1,
	/obj/item/advanced_crafting_components/alloys = 1)
	tools = list(TOOL_WORKBENCH)
	time = 180
	category = CAT_WEAPONRY
	subcategory = CAT_WEAPON*/

/*

/datum/crafting_recipe/gun/PheumonicLauncherVehicle
	name = "Mounted Pheumonic launcher"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/launcher/anykind
	reqs = list(/obj/item/stack/crafting/metalparts = 20,
	/obj/item/stack/crafting/goodparts = 10,
	/obj/item/stack/crafting/electronicparts = 5,
	/obj/item/stack/sheet/metal = 30,
	/obj/item/stack/sheet/mineral/titanium = 20,
	/obj/item/stack/rods = 8,
	/obj/item/advanced_crafting_components/assembly = 1,
	/obj/item/advanced_crafting_components/receiver = 1)
	tools = list(TOOL_WORKBENCH)
	time = 180
	category = CAT_WEAPONRY
	subcategory = CAT_WEAPON

*/

/*/datum/crafting_recipe/mech_ammo/brm8_missiles
	name = "Minigun Ammo Pack"
	result = /obj/item/mecha_ammo/minigun
	reqs = list(/obj/item/ammo_box/magazine/ammobelt/m1919 = 3,
	/obj/item/stack/sheet/metal = 10,
	/obj/item/stack/sheet/mineral/titanium = 20,
	/obj/item/stack/crafting/powder = 30)
	tools = list(TOOL_WORKBENCH)
	time = 180
	category = CAT_WEAPONRY
	subcategory = CAT_AMMO*/

//shotgun

/datum/crafting_recipe/gun/shotgunvehicle
	name = "Improvised Shotgun (for vehicles)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/scattershot/hobo
	reqs = list(/obj/item/gun/ballistic/revolver/hobo/single_shotgun = 2,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/sheet/prewar = 5,
	/obj/item/stack/sheet/mineral/titanium = 5,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_WORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/shotgunvehicle/normal
	name = "Shotgun (for vehicles)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/scattershot
	reqs = list(/obj/item/mecha_parts/mecha_equipment/weapon/ballistic/scattershot/hobo = 1,
	/obj/item/stack/crafting/metalparts = 2,
	/obj/item/stack/sheet/prewar = 6,
	/obj/item/stack/sheet/mineral/titanium = 6,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_WORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/HMGvehicle/upgraded
	name = "Upgraded Shotgun (for vehicles)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/ballistic/scattershot/auto
	reqs = list(/obj/item/mecha_parts/mecha_equipment/weapon/ballistic/scattershot = 1,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/sheet/prewar = 8,
	/obj/item/stack/sheet/mineral/titanium = 8,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/lmgammo
	name = "Shotgun Ammo for vehicles"
	result = /obj/item/mecha_ammo/scattershot
	reqs = list(/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/sheet/prewar = 5,
	/obj/item/stack/ore/blackpowder = 1,
	/obj/item/stack/sheet/mineral/titanium = 1,
	)
	tools = list(TOOL_WORKBENCH)
	time = 5
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

//laser weaponery

/datum/crafting_recipe/gun/laserlight
	name = "Laser Weapon, light (for vehicles) (AEP)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/energy/laser
	reqs = list(/obj/item/stack/sheet/metal = 15,
				/obj/item/advanced_crafting_components/lenses = 1,
				/obj/item/gun/energy/laser/pistol = 2,
				/obj/item/stack/crafting/electronicparts = 3,
				/obj/item/stack/rods = 2
				)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/laserlight/wattz
	name = "Laser Weapon, light (for vehicles) (Wattz1k)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/energy/laser
	reqs = list(/obj/item/stack/sheet/metal = 15,
				/obj/item/advanced_crafting_components/lenses = 1,
				/obj/item/gun/energy/laser/wattz = 3,
				/obj/item/stack/crafting/electronicparts = 3,
				/obj/item/stack/rods = 2
				)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/laserheavy
	name = "Laser Weapon, Heavy (for vehicles) (AER9)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/energy/laser
	reqs = list(/obj/item/stack/sheet/metal = 30,
				/obj/item/advanced_crafting_components/lenses = 1,
				/obj/item/gun/energy/laser/aer9 = 2,
				/obj/item/stack/crafting/electronicparts = 6,
				/obj/item/stack/rods = 4
				)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/gun/laserheavy/wattz
	name = "Laser Weapon, Heavy (for vehicles) (AER9)"
	result = /obj/item/mecha_parts/mecha_equipment/weapon/energy/laser
	reqs = list(/obj/item/stack/sheet/metal = 30,
				/obj/item/advanced_crafting_components/lenses = 1,
				/obj/item/gun/energy/laser/wattz2k = 1,
				/obj/item/stack/crafting/electronicparts = 6,
				/obj/item/stack/rods = 4
				)
	tools = list(TOOL_AWORKBENCH)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/repaireyebot
	name = "Repair eyebot"
	result = /obj/item/mecha_parts/mecha_equipment/repair_droid
	reqs = list(/obj/item/stack/crafting/electronicparts = 10,
				/obj/item/stack/crafting/metalparts = 8,
				/obj/item/weldingtool/basic = 5,
				/obj/item/advanced_crafting_components/alloys = 1,
				/obj/item/stack/crafting/goodparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehiculearmor
	name = "Armor booster module (Close Combat Weaponry)"
	result = /obj/item/mecha_parts/mecha_equipment/anticcw_armor_booster
	reqs = list(/obj/item/stack/crafting/electronicparts = 40,
				/obj/item/stack/crafting/metalparts = 10,
				/obj/item/advanced_crafting_components/alloys = 2,
				/obj/item/stack/crafting/goodparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehiculearmor/distance
	name = "Armor booster module (Ranged Weaponry)"
	result = /obj/item/mecha_parts/mecha_equipment/antiproj_armor_booster
	reqs = list(/obj/item/stack/crafting/electronicparts = 40,
				/obj/item/stack/crafting/metalparts = 10,
				/obj/item/advanced_crafting_components/alloys = 2,
				/obj/item/stack/crafting/goodparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 180
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/trunk
	name = "Modular Trunk"
	result = /obj/item/vehicle_part/trunk
	reqs = list(/obj/item/stack/sheet/metal = 5,
	/obj/item/stack/crafting/metalparts = 10,
	/obj/item/stack/sheet/plastic = 5,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_WORKBENCH)
	time = 90
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/door
	name = "Modular Door"
	result = /obj/item/vehicle_part/door
	reqs = list(/obj/item/stack/sheet/metal = 5,
	/obj/item/stack/crafting/metalparts = 4,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_WORKBENCH)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/window
	name = "Modular Window"
	result = /obj/item/vehicle_part/window
	reqs = list(/obj/item/stack/sheet/glass = 3,
	/obj/item/stack/rods = 2)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/hitch
	name = "Modular Tow Hitch"
	result = /obj/item/vehicle_part/hitch
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/crafting/metalparts = 4)
	tools = list(TOOL_WORKBENCH)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/plow
	name = "Modular Plow Blade"
	result = /obj/item/vehicle_part/plow
	reqs = list(/obj/item/stack/sheet/metal = 10,
	/obj/item/stack/crafting/metalparts = 4,
	/obj/item/stack/rods = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/floodlight
	name = "Modular Floodlight"
	result = /obj/item/vehicle_part/floodlight
	reqs = list(/obj/item/stack/sheet/glass = 2,
	/obj/item/stack/sheet/metal = 2,
	/obj/item/stack/cable_coil = 5)
	tools = list(TOOL_WORKBENCH)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/road_wheel
	name = "Modular Road Wheel"
	result = /obj/item/vehicle_part/road_wheel
	reqs = list(/obj/item/stack/sheet/plastic = 3,
	/obj/item/stack/sheet/metal = 1,
	/obj/item/stack/crafting/metalparts = 1)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/offroad_wheel
	name = "Modular Off-road Wheel"
	result = /obj/item/vehicle_part/offroad_wheel
	reqs = list(/obj/item/stack/sheet/plastic = 4,
	/obj/item/stack/sheet/metal = 2,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/bull_bar
	name = "Modular Bull Bar"
	result = /obj/item/vehicle_part/bull_bar
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/nitro
	name = "Modular Nitrous System"
	result = /obj/item/vehicle_part/nitro
	reqs = list(/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/rods = 2,
	/obj/item/stack/crafting/metalparts = 4,
	/obj/item/stack/cable_coil = 5)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/nitro_canister
	name = "Nitrous Canister"
	result = /obj/item/vehicle_nitro_canister
	reqs = list(/datum/reagent/fuel = 50,
	/obj/item/stack/sheet/metal = 1,
	/obj/item/stack/crafting/metalparts = 1)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/retread_tyre
	name = "Retreaded Tyre"
	result = /obj/item/mecha_parts/part/car_tire
	reqs = list(/obj/item/scrap_tyre = 1,
	/obj/item/stack/sheet/plastic = 3)
	tools = list(TOOL_WORKBENCH)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehicle_field_kit
	name = "Vehicle Field Repair Kit"
	result = /obj/item/vehicle_field_kit
	reqs = list(/obj/item/stack/crafting/metalparts = 2,
	/obj/item/stack/sheet/cloth = 2,
	/obj/item/stack/cable_coil = 5)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehicle_oil_reclaimer
	name = "Oil Reclaimer"
	result = /obj/structure/vehicle_oil_reclaimer
	reqs = list(/obj/item/stack/sheet/metal = 6,
	/obj/item/stack/crafting/metalparts = 3,
	/obj/item/stack/sheet/cloth = 4)
	tools = list(TOOL_WELDER, TOOL_WRENCH)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/roll_cage
	name = "Modular Roll Cage"
	result = /obj/item/vehicle_part/roll_cage
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/rods = 10,
	/obj/item/stack/crafting/metalparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/armor_plate
	name = "Modular Armor Plating"
	result = /obj/item/vehicle_part/armor_plate
	reqs = list(/obj/item/stack/crafting/armor_plate = 4,
	/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/heavy_armor_plate
	name = "Modular Heavy Armor Plating"
	result = /obj/item/vehicle_part/heavy_armor_plate
	reqs = list(/obj/item/vehicle_part/armor_plate = 1,
	/obj/item/stack/sheet/plasteel = 4,
	/obj/item/stack/crafting/armor_plate = 6,
	/obj/item/stack/crafting/goodparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 90
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/scrap_armor_plate
	name = "Modular Scrap Armor Plating"
	result = /obj/item/vehicle_part/scrap_armor_plate
	reqs = list(/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/ablative_armor_plate
	name = "Modular Ablative Armor Plating"
	result = /obj/item/vehicle_part/ablative_armor_plate
	reqs = list(/obj/item/vehicle_part/armor_plate = 1,
	/obj/item/stack/sheet/glass = 4,
	/obj/item/stack/sheet/plastic = 4,
	/obj/item/stack/crafting/goodparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/blast_armor_plate
	name = "Modular Blast Plating"
	result = /obj/item/vehicle_part/blast_armor_plate
	reqs = list(/obj/item/vehicle_part/heavy_armor_plate = 1,
	/obj/item/stack/sheet/plasteel = 6,
	/obj/item/stack/crafting/goodparts = 3)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/heat_armor_plate
	name = "Modular Heat-Shielded Plating"
	result = /obj/item/vehicle_part/heat_armor_plate
	reqs = list(/obj/item/vehicle_part/armor_plate = 1,
	/obj/item/stack/sheet/plasteel = 3,
	/obj/item/stack/sheet/glass = 2,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/spiked_armor_plate
	name = "Modular Spiked Plating"
	result = /obj/item/vehicle_part/spiked_armor_plate
	reqs = list(/obj/item/vehicle_part/armor_plate = 1,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/wheel_guard
	name = "Modular Tyre Guard"
	result = /obj/item/vehicle_part/wheel_guard
	reqs = list(/obj/item/stack/rods = 6,
	/obj/item/stack/sheet/metal = 2,
	/obj/item/stack/crafting/metalparts = 1)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/engine_guard
	name = "Modular Armored Hood"
	result = /obj/item/vehicle_part/engine_guard
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/crafting/armor_plate = 2,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/tank_guard
	name = "Modular Fuel Tank Guard"
	result = /obj/item/vehicle_part/tank_guard
	reqs = list(/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/crafting/armor_plate = 2,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/runflat_wheel
	name = "Modular Run-flat Wheel"
	result = /obj/item/vehicle_part/runflat_wheel
	reqs = list(/obj/item/stack/sheet/plastic = 4,
	/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/crafting/metalparts = 3)
	tools = list(TOOL_WORKBENCH)
	time = 70
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/armored_window
	name = "Modular Armored Window"
	result = /obj/item/vehicle_part/armored_window
	reqs = list(/obj/item/stack/sheet/glass = 4,
	/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

//Core parts

/datum/crafting_recipe/carpart/battery
	name = "Modular Battery"
	result = /obj/item/vehicle_part/battery
	reqs = list(/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/crafting/metalparts = 2,
	/obj/item/stack/cable_coil = 5)
	tools = list(TOOL_WORKBENCH)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/heavy_battery
	name = "Modular Heavy Battery"
	result = /obj/item/vehicle_part/heavy_battery
	reqs = list(/obj/item/vehicle_part/battery = 2,
	/obj/item/stack/crafting/goodparts = 2,
	/obj/item/stack/cable_coil = 5)
	tools = list(TOOL_WORKBENCH)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/electric_motor
	name = "Modular Electric Motor"
	result = /obj/item/vehicle_part/electric_motor
	reqs = list(/obj/item/stack/crafting/metalparts = 6,
	/obj/item/stack/crafting/goodparts = 4,
	/obj/item/stack/cable_coil = 10)
	tools = list(TOOL_WORKBENCH, TOOL_SCREWDRIVER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/turret
	name = "Modular Auto-Turret"
	result = /obj/item/vehicle_part/turret
	reqs = list(/obj/item/stack/sheet/metal = 8,
	/obj/item/stack/crafting/metalparts = 6,
	/obj/item/stack/crafting/goodparts = 4,
	/obj/item/stack/cable_coil = 10)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/tail_gun
	name = "Modular Tail Gun"
	result = /obj/item/vehicle_part/tail_gun
	reqs = list(/obj/item/stack/sheet/metal = 5,
	/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 6,
	/obj/item/stack/crafting/goodparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/machine_gun
	name = "Modular 5.56 Machine Gun Mount"
	result = /obj/item/vehicle_part/machine_gun
	reqs = list(/obj/item/stack/sheet/metal = 6,
	/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 8,
	/obj/item/stack/crafting/goodparts = 3)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/heavy_machine_gun
	name = "Modular .50 Heavy Machine Gun Mount"
	result = /obj/item/vehicle_part/heavy_machine_gun
	reqs = list(/obj/item/stack/sheet/metal = 10,
	/obj/item/stack/sheet/plasteel = 4,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 10,
	/obj/item/stack/crafting/goodparts = 6)
	tools = list(TOOL_AWORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 150
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/rotary_gun
	name = "Modular Rotary Gun"
	result = /obj/item/vehicle_part/rotary_gun
	reqs = list(/obj/item/stack/sheet/metal = 10,
	/obj/item/stack/rods = 8,
	/obj/item/stack/crafting/metalparts = 12,
	/obj/item/stack/crafting/goodparts = 6,
	/obj/item/stack/cable_coil = 10)
	tools = list(TOOL_AWORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 150
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/side_blades
	name = "Modular Side Blades"
	result = /obj/item/vehicle_part/side_blades
	reqs = list(/obj/item/stack/sheet/metal = 6,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 6)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/harpoon
	name = "Modular Harpoon Launcher"
	result = /obj/item/vehicle_part/harpoon
	reqs = list(/obj/item/stack/sheet/metal = 5,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/cable_coil = 10)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/flamethrower
	name = "Modular Flamethrower"
	result = /obj/item/vehicle_part/flamethrower
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/crafting/goodparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/rocket_pod
	name = "Modular Rocket Pod"
	result = /obj/item/vehicle_part/rocket_pod
	reqs = list(/obj/item/stack/sheet/metal = 6,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 6,
	/obj/item/stack/crafting/goodparts = 3)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/grenade_launcher
	name = "Modular Grenade Launcher"
	result = /obj/item/vehicle_part/grenade_launcher
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 5,
	/obj/item/stack/crafting/goodparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 80
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/ammo_rack
	name = "Modular Ammo Rack"
	result = /obj/item/vehicle_part/ammo_rack
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehicle_rocket
	name = "Vehicle Rocket"
	result = /obj/item/vehicle_rocket
	reqs = list(/obj/item/stack/sheet/metal = 2,
	/obj/item/stack/ore/blackpowder = 4,
	/obj/item/stack/crafting/metalparts = 3,
	/obj/item/stack/crafting/goodparts = 1)
	tools = list(TOOL_WORKBENCH)
	time = 50
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehicle_ammo_ap
	name = "Armor-Piercing Vehicle Ammo Belt"
	result = /obj/item/vehicle_ammo/armor_piercing
	reqs = list(/obj/item/stack/sheet/metal = 2,
	/obj/item/stack/crafting/metalparts = 3,
	/obj/item/stack/crafting/goodparts = 1)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/vehicle_ammo_incendiary
	name = "Incendiary Vehicle Ammo Belt"
	result = /obj/item/vehicle_ammo/incendiary
	reqs = list(/datum/reagent/fuel = 30,
	/obj/item/stack/sheet/metal = 1,
	/obj/item/stack/crafting/metalparts = 3)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

/datum/crafting_recipe/carpart/light_turret
	name = "Modular Light Auto-Turret"
	result = /obj/item/vehicle_part/light_turret
	reqs = list(/obj/item/stack/sheet/metal = 4,
	/obj/item/stack/crafting/metalparts = 4,
	/obj/item/stack/crafting/goodparts = 2,
	/obj/item/stack/cable_coil = 5)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 70
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEPARTS

//Core parts

/datum/crafting_recipe/engine
	name = "Repaired Engine"
	result = /obj/item/vehiclecorepart/engine
	reqs = list(/obj/structure/wreck/trash/engine,
				/obj/item/stack/crafting/metalparts = 10,
				/obj/item/stack/crafting/goodparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER, TOOL_SCREWDRIVER)
	time = 100
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLECOREPARTS

/datum/crafting_recipe/tires
	name = "Repaired tires"
	result = /obj/item/vehiclecorepart/tires
	reqs = list(/obj/structure/tires,
				/obj/item/stack/sheet/plastic = 4)
	tools = list(TOOL_WELDER)
	time = 20
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLECOREPARTS

//Road hazards

/datum/crafting_recipe/roadhazard/spikes
	name = "Spike Strip"
	result = /obj/item/road_hazard/spikes
	reqs = list(/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/rods = 6,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEHAZARDS

/datum/crafting_recipe/roadhazard/caltrops
	name = "Bag of Caltrops"
	result = /obj/item/road_hazard/caltrops
	reqs = list(/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEHAZARDS

/datum/crafting_recipe/roadhazard/oil
	name = "Oil Slick Canister"
	result = /obj/item/road_hazard/oil
	reqs = list(/datum/reagent/oil = 100,
	/obj/item/stack/sheet/metal = 1,
	/obj/item/stack/crafting/metalparts = 1)
	tools = list(TOOL_WORKBENCH)
	time = 40
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEHAZARDS

/datum/crafting_recipe/roadhazard/mine
	name = "Road Mine"
	result = /obj/item/road_hazard/mine
	reqs = list(/obj/item/stack/sheet/metal = 2,
	/obj/item/stack/ore/blackpowder = 4,
	/obj/item/stack/crafting/metalparts = 2)
	tools = list(TOOL_WORKBENCH, TOOL_SCREWDRIVER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEHAZARDS

/datum/crafting_recipe/roadhazard/rack
	name = "Hazard Rack"
	result = /obj/item/vehicle_part/hazard_rack
	reqs = list(/obj/item/stack/sheet/metal = 3,
	/obj/item/stack/rods = 4,
	/obj/item/stack/crafting/metalparts = 4)
	tools = list(TOOL_WORKBENCH, TOOL_WELDER)
	time = 60
	category = CAT_VEHICLES
	subcategory = CAT_VEHICLEHAZARDS
