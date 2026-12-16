// C3D (Borgs)

/obj/item/projectile/bullet/c3d
	damage = 20

// Mech LMG

/obj/item/projectile/bullet/lmg
	damage = 20
	icon_state = "mech_autocannon"
	light_range = 2
	light_power = 0.5
	light_color = "#FF7F01"

// Mech LMG Auto

/obj/item/projectile/bullet/lmg/auto
	damage = 20
	icon_state = "mech_autocannon"
	light_range = 3
	light_power = 0.3
	light_color = "#FF7F01"

// Mech LMG Hobo

/obj/item/projectile/bullet/lmg/hobo
	damage = 15
	icon_state = "mech_autocannon"
	light_range = 3
	light_power = 0.7
	light_color = "#FF7F01"

// Vehicle-mounted 5.56 machine gun: a full-power rifle round, one per trigger cycle

/obj/item/projectile/bullet/lmg/vehicle
	damage = 22
	armour_penetration = 0.2
	light_range = 1.5
	light_power = 0.3

// Vehicle-mounted .50 heavy machine gun: a little lighter than a rifle's hand-loaded slug, but it goes through nearly anything

/obj/item/projectile/bullet/vehicle_hmg
	name = ".50 round"
	damage = 40
	armour_penetration = 0.6
	icon_state = "mech_autocannon"
	light_range = 2
	light_power = 0.5
	light_color = "#FF7F01"
	pixels_per_second = TILES_TO_PIXELS(20)

/obj/item/projectile/bullet/vehicle_hmg/Initialize(mapload)
	. = ..()
	// High-speed projectile needs larger pixel increments to avoid "took too long" errors
	set_pixel_increment_amount(TILES_TO_PIXELS(2))

// Mech FNX-99

/obj/item/projectile/bullet/incendiary/fnx99
	damage = 34

// Turrets

/obj/item/projectile/bullet/manned_turret
	damage = 20

/obj/item/projectile/bullet/syndicate_turret
	damage = 20

// 1.95x129mm (SAW)

/obj/item/projectile/bullet/mm195x129
	name = "1.95x129mm bullet"
	damage = 40
	armour_penetration = 0.1
	wound_bonus = -50
	wound_falloff_tile = 0

/obj/item/projectile/bullet/mm195x129_ap
	name = "1.95x129mm armor-piercing bullet"
	damage = 40
	armour_penetration = 1

/obj/item/projectile/bullet/mm195x129_hp
	name = "1.95x129mm hollow-point bullet"
	damage = 50
	armour_penetration = -2
	sharpness = SHARP_EDGED
	wound_bonus = -40
	bare_wound_bonus = 30
	wound_falloff_tile = -8

/obj/item/projectile/bullet/incendiary/mm195x129
	name = "1.95x129mm incendiary bullet"
	damage = 20
	fire_stacks = 3
