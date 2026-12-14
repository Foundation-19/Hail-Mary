/obj/screen/plane_master
	screen_loc = "CENTER"
	icon_state = "blank"
	appearance_flags = PLANE_MASTER|NO_CLIENT_COLOR
	blend_mode = BLEND_OVERLAY
	var/show_alpha = 255
	var/hide_alpha = 0

/obj/screen/plane_master/proc/Show(override)
	alpha = override || show_alpha

/obj/screen/plane_master/proc/Hide(override)
	alpha = override || hide_alpha

//Why do plane masters need a backdrop sometimes? Read https://secure.byond.com/forum/?post=2141928
//Trust me, you need one. Period. If you don't think you do, you're doing something extremely wrong.
/obj/screen/plane_master/proc/backdrop(mob/mymob)

///Things rendered on "openspace"; holes in multi-z
/obj/screen/plane_master/openspace
	name = "open space plane master"
	plane = OPENSPACE_BACKDROP_PLANE
	appearance_flags = PLANE_MASTER
	blend_mode = BLEND_MULTIPLY
	alpha = 255

/obj/screen/plane_master/openspace/Initialize()
	. = ..()
	filters += filter(type="alpha", render_source=FIELD_OF_VISION_RENDER_TARGET, flags=MASK_INVERSE)

/obj/screen/plane_master/openspace/backdrop(mob/mymob)
	filters = list()
	filters += filter(type = "drop_shadow", color = "#04080FAA", size = -10)
	filters += filter(type = "drop_shadow", color = "#04080FAA", size = -15)
	filters += filter(type = "drop_shadow", color = "#04080FAA", size = -20)

/obj/screen/plane_master/proc/outline(_size, _color)
	filters += filter(type = "outline", size = _size, color = _color)

/obj/screen/plane_master/proc/shadow(_size, _offset = 0, _x = 0, _y = 0, _color = "#04080FAA")
	filters += filter(type = "drop_shadow", x = _x, y = _y, color = _color, size = _size, offset = _offset)

/obj/screen/plane_master/proc/clear_filters()
	filters = list()

///Contains just the floor
/obj/screen/plane_master/floor
	name = "floor plane master"
	plane = FLOOR_PLANE
	appearance_flags = PLANE_MASTER
	blend_mode = BLEND_OVERLAY

/obj/screen/plane_master/wall
	name = "wall plane master"
	plane = WALL_PLANE
	appearance_flags = PLANE_MASTER

/obj/screen/plane_master/wall/backdrop(mob/mymob)
	if(mymob?.client?.prefs?.ambientocclusion)
		add_filter("ambient_occlusion", 0, AMBIENT_OCCLUSION(4, "#04080FAA"))
	else
		remove_filter("ambient_occlusion")

/obj/screen/plane_master/above_wall
	name = "above wall plane master"
	plane = ABOVE_WALL_PLANE
	appearance_flags = PLANE_MASTER

/obj/screen/plane_master/above_wall/Initialize()
	. = ..()
	add_filter("vision_cone", 100, list(type="alpha", render_source=FIELD_OF_VISION_RENDER_TARGET, flags=MASK_INVERSE))

/obj/screen/plane_master/above_wall/backdrop(mob/mymob)
	if(mymob?.client?.prefs?.ambientocclusion)
		add_filter("ambient_occlusion", 0, AMBIENT_OCCLUSION(3, "#04080F64"))
	else
		remove_filter("ambient_occlusion")

///Contains most things in the game world
/obj/screen/plane_master/game_world
	name = "game world plane master"
	plane = GAME_PLANE
	appearance_flags = PLANE_MASTER //should use client color
	blend_mode = BLEND_OVERLAY

/obj/screen/plane_master/game_world/Initialize()
	. = ..()
	add_filter("vision_cone", 100, list(type="alpha", render_source=FIELD_OF_VISION_RENDER_TARGET, flags=MASK_INVERSE))

/obj/screen/plane_master/game_world/backdrop(mob/mymob)
	if(mymob?.client?.prefs?.ambientocclusion)
		add_filter("ambient_occlusion", 0, AMBIENT_OCCLUSION(4, "#04080FAA"))
	else
		remove_filter("ambient_occlusion")

/obj/screen/plane_master/objitem
	name = "obj item plane master"
	plane = OBJITEM_PLANE
	appearance_flags = PLANE_MASTER //should use client color
	blend_mode = BLEND_OVERLAY

/obj/screen/plane_master/mob
	name = "mob plane master"
	plane = MOB_PLANE
	appearance_flags = PLANE_MASTER //should use client color
	blend_mode = BLEND_OVERLAY

//Reserved to chat messages, so they are still displayed above the field of vision masking.
/obj/screen/plane_master/chat_messages
	name = "chat messages plane master"
	plane = CHAT_PLANE
	appearance_flags = PLANE_MASTER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

///Contains all shadow cone masks, whose image overrides are displayed only to their respective owners.
/obj/screen/plane_master/field_of_vision
	name = "field of vision mask plane master"
	plane = FIELD_OF_VISION_PLANE
	render_target = FIELD_OF_VISION_RENDER_TARGET
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/plane_master/field_of_vision/Initialize()
	. = ..()
	filters += filter(type="alpha", render_source=FIELD_OF_VISION_BLOCKER_RENDER_TARGET, flags=MASK_INVERSE)

///Used to display the owner and its adjacent surroundings through the FoV plane mask.
/obj/screen/plane_master/field_of_vision_blocker
	name = "field of vision blocker plane master"
	plane = FIELD_OF_VISION_BLOCKER_PLANE
	render_target = FIELD_OF_VISION_BLOCKER_RENDER_TARGET
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

///Stores the visible portion of the FoV shadow cone.
/obj/screen/plane_master/field_of_vision_visual
	name = "field of vision visual plane master"
	plane = FIELD_OF_VISION_VISUAL_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/plane_master/field_of_vision_visual/Initialize()
	. = ..()
	filters += filter(type="alpha", render_source=FIELD_OF_VISION_BLOCKER_RENDER_TARGET, flags=MASK_INVERSE)

///Contains all lighting objects
/obj/screen/plane_master/lighting
	name = "lighting plane master"
	plane = LIGHTING_PLANE
	blend_mode = BLEND_MULTIPLY
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/plane_master/lighting/backdrop(mob/mymob)
	mymob.overlay_fullscreen("lighting_backdrop_lit", /obj/screen/fullscreen/lighting_backdrop/lit)
	mymob.overlay_fullscreen("lighting_backdrop_unlit", /obj/screen/fullscreen/lighting_backdrop/unlit)

/obj/screen/plane_master/lighting/Initialize()
	. = ..()
	add_filter("emissives", 1, alpha_mask_filter(render_source = EMISSIVE_RENDER_TARGET, flags = MASK_INVERSE))
	add_filter("emissives_unblockable", 2, alpha_mask_filter(render_source = EMISSIVE_UNBLOCKABLE_RENDER_TARGET, flags = MASK_INVERSE))
	add_filter("object_lighting", 3, alpha_mask_filter(render_source = O_LIGHTING_VISUAL_RENDER_TARGET, flags = MASK_INVERSE))

/**
 * Things placed on this mask the lighting plane. Doesn't render directly.
 *
 * Gets masked by blocking plane. Use for things that you want blocked by
 * mobs, items, etc.
 */
/obj/screen/plane_master/emissive
	name = "emissive plane master"
	plane = EMISSIVE_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_target = EMISSIVE_RENDER_TARGET

/obj/screen/plane_master/emissive/Initialize()
	. = ..()
	filters += filter(type="alpha", render_source=EMISSIVE_BLOCKER_RENDER_TARGET, flags=MASK_INVERSE)
	filters += filter(type="alpha", render_source=FIELD_OF_VISION_RENDER_TARGET, flags=MASK_INVERSE)

/**
 * Things placed on this always mask the lighting plane. Doesn't render directly.
 *
 * Always masks the light plane, isn't blocked by anything (except Field of Vision). Use for on mob glows,
 * magic stuff, etc.
 */

/obj/screen/plane_master/emissive_unblockable
	name = "unblockable emissive plane master"
	plane = EMISSIVE_UNBLOCKABLE_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_target = EMISSIVE_UNBLOCKABLE_RENDER_TARGET

/obj/screen/plane_master/emissive_unblockable/Initialize()
	. = ..()
	filters += filter(type="alpha", render_source=FIELD_OF_VISION_RENDER_TARGET, flags=MASK_INVERSE)

/**
 * Things placed on this layer mask the emissive layer. Doesn't render directly
 *
 * You really shouldn't be directly using this, use atom helpers instead
 */
/obj/screen/plane_master/emissive_blocker
	name = "emissive blocker plane master"
	plane = EMISSIVE_BLOCKER_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_target = EMISSIVE_BLOCKER_RENDER_TARGET

///Contains space parallax

/obj/screen/plane_master/parallax
	name = "parallax plane master"
	plane = PLANE_SPACE_PARALLAX
	blend_mode = BLEND_MULTIPLY
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/plane_master/parallax_white
	name = "parallax whitifier plane master"
	plane = PLANE_SPACE

/obj/screen/plane_master/camera_static
	name = "camera static plane master"
	plane = CAMERA_STATIC_PLANE
	appearance_flags = PLANE_MASTER
	blend_mode = BLEND_OVERLAY

/obj/screen/plane_master/o_light_visual
	name = "overlight light visual plane master"
	plane = O_LIGHTING_VISUAL_PLANE
	render_target = O_LIGHTING_VISUAL_RENDER_TARGET
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blend_mode = BLEND_MULTIPLY

/// The open ground under the sky, put here by the sunlight every outdoor turf carries. Masks the cloud shadows. Doesn't render directly
/obj/screen/plane_master/sky_mask
	name = "sky mask plane master"
	plane = SKY_MASK_PLANE
	render_target = SKY_MASK_RENDER_TARGET
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/// The shade of weather patches, kept to the open ground so it can be seen falling outside a window without falling indoors
/obj/screen/plane_master/cloud_shadow
	name = "cloud shadow plane master"
	plane = CLOUD_SHADOW_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/screen/plane_master/cloud_shadow/Initialize(mapload)
	. = ..()
	filters += filter(type = "alpha", render_source = SKY_MASK_RENDER_TARGET)

/// The plane master showing this client its drifting cloud shadows. Only one shows them at a time, so a client that changes mobs never sees two sheets
/client/var/obj/screen/plane_master/ambient_clouds/cloud_layer

/**
 * The shadows of clouds that belong to no weather, drifting over the open ground with the wind.
 *
 * The sheet is an image only this client sees, riding on whatever the viewer's eye is in or on, with a tileable texture
 * laid side by side as overlays. It sits in the world rather than on the screen, since anything on the screen that
 * reaches past the edge of the view makes BYOND shrink the whole map to fit it. Overlays are drawn straight to the plane:
 * each layer filter would make the client keep a whole extra texture the size of the sheet, which ran it out of memory.
 *
 * The sheet drifts a whole tile of the texture at a time, so the loop jumps back without a seam, and is slid against
 * the viewer's footsteps so the shadows stay put on the ground. The plane's alpha is how thick the clouds are for this viewer.
 */
/obj/screen/plane_master/ambient_clouds
	name = "ambient cloud plane master"
	plane = AMBIENT_CLOUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = 0
	show_alpha = 0
	/// How many tiles of the texture are laid out from the middle each way
	var/tile_radius = 0
	/// Which way the tiles drift, in whole tiles of the texture across and up
	var/drift_x = 0
	var/drift_y = 0
	/// Where, in pixels, the sheet is slid to match the ground under the viewer, within half a tile of the texture
	var/offset_x = 0
	var/offset_y = 0
	/// What the viewer's eye rides in or on, which carries the sheet and whose moves slide it
	var/datum/weakref/anchor
	/// When the clouds will have faded out, after which the sheet is taken away so the client isn't drawing it under nothing
	var/faded_at = 0
	/// The sheet of cloud shadows
	var/image/sheet
	/// Who the sheet is shown to
	var/client/viewer

/obj/screen/plane_master/ambient_clouds/Initialize(mapload)
	. = ..()
	filters += filter(type = "alpha", render_source = SKY_MASK_RENDER_TARGET)

/obj/screen/plane_master/ambient_clouds/Destroy()
	release()
	return ..()

/// Stops showing the clouds to anyone and forgets the viewer, for when they look through another plane master
/obj/screen/plane_master/ambient_clouds/proc/release()
	stop_following()
	take_sheet()
	if(viewer?.cloud_layer == src)
		viewer.cloud_layer = null
	viewer = null

/obj/screen/plane_master/ambient_clouds/proc/stop_following()
	var/atom/movable/old = anchor?.resolve()
	if(old)
		UnregisterSignal(old, COMSIG_MOVABLE_MOVED)
	anchor = null

/// Takes the sheet away from the client
/obj/screen/plane_master/ambient_clouds/proc/take_sheet()
	tile_radius = 0
	if(!sheet)
		return
	viewer?.images -= sheet
	sheet.loc = null
	sheet = null

/// Fades the clouds out, and once they are gone takes the sheet away and stops following the viewer
/obj/screen/plane_master/ambient_clouds/proc/hide_clouds()
	if(alpha)
		animate(src, alpha = 0, time = WEATHER_CLOUD_FADE_TIME)
		faded_at = world.time + WEATHER_CLOUD_FADE_TIME
		return
	if(!tile_radius || world.time < faded_at)
		return
	take_sheet()
	stop_following()

/// Shows the sheet to this client, taking it from whichever plane master showed them clouds before
/obj/screen/plane_master/ambient_clouds/proc/show_to(client/C)
	if(viewer == C && C?.cloud_layer == src)
		return
	if(C?.cloud_layer && C.cloud_layer != src)
		C.cloud_layer.release()
	if(viewer && sheet)
		viewer.images -= sheet
	viewer = C
	if(!C)
		return
	C.cloud_layer = src
	if(sheet)
		C.images += sheet

/// Lays the texture out radius tiles from the middle each way, drifting with the wind
/obj/screen/plane_master/ambient_clouds/proc/lay_tiles(radius)
	tile_radius = radius
	if(!sheet)
		sheet = new
		sheet.plane = AMBIENT_CLOUD_PLANE
		sheet.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | KEEP_APART
		sheet.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		sheet.loc = anchor?.resolve()
		viewer?.images += sheet
	// Overlays are drawn from the corner of what carries them, so the texture is pulled back to centre it on the viewer
	var/centre = (WEATHER_CLOUD_TILE_SIZE - world.icon_size) / 2
	var/list/tiles = list()
	for(var/x in -radius to radius)
		for(var/y in -radius to radius)
			var/mutable_appearance/tile = mutable_appearance('icons/effects/cloud_shadow.dmi', "cloud_shadow")
			tile.pixel_x = get_tile_x(x) - centre
			tile.pixel_y = get_tile_y(y) - centre
			tiles += tile
	animate(sheet)
	sheet.overlays = tiles
	sheet.transform = null
	sheet.pixel_x = offset_x
	sheet.pixel_y = offset_y
	if(!drift_x && !drift_y)
		return
	// Moving a whole tile of the texture looks the same as not having moved, so the loop jumps back with no one the wiser. The tiles are set half a tile back against the wind to keep the sheet centred as it drifts
	var/drifted = matrix(1, 0, drift_x * WEATHER_CLOUD_TILE_SIZE, 0, 1, drift_y * WEATHER_CLOUD_TILE_SIZE)
	var/time = WEATHER_CLOUD_DRIFT_SECONDS * 10 * sqrt(drift_x ** 2 + drift_y ** 2)
	// The jump back has to be its own step: the client plays a loop of a single step once and then leaves it where it ended
	animate(sheet, transform = drifted, time = time, loop = -1)
	animate(transform = null, time = 0)

/// Where the tile this many along from the middle goes across, before the sheet is slid
/obj/screen/plane_master/ambient_clouds/proc/get_tile_x(tile)
	return (tile - drift_x / 2) * WEATHER_CLOUD_TILE_SIZE

/obj/screen/plane_master/ambient_clouds/proc/get_tile_y(tile)
	return (tile - drift_y / 2) * WEATHER_CLOUD_TILE_SIZE

/// How many tiles of the texture each way cover a view this many pixels across, however far the tiles have been slid and drifted
/proc/get_cloud_tile_radius(view_pixels)
	return clamp(CEILING((view_pixels / 2 + WEATHER_CLOUD_TILE_SIZE / 2) / WEATHER_CLOUD_TILE_SIZE, 1), WEATHER_CLOUD_MIN_RADIUS, WEATHER_CLOUD_MAX_RADIUS)

/// Where the texture goes for ground this many tiles along, so everyone sees the same shadow on the same patch of ground
/proc/get_cloud_offset(coord)
	return WEATHER_CLOUD_TILE_SIZE / 2 - ((coord * world.icon_size) % WEATHER_CLOUD_TILE_SIZE)

/// Lays enough of the texture to cover this client's view
/obj/screen/plane_master/ambient_clouds/proc/fit_view(client/C)
	var/list/size = getviewsize(C.view)
	var/radius = get_cloud_tile_radius(max(size[1], size[2]) * world.icon_size + 2 * max(abs(C.pixel_x), abs(C.pixel_y)))
	if(radius != tile_radius)
		lay_tiles(radius)

/// Turns the drift to one of the eight directions, in whole tiles of the texture, laying the tiles out afresh to drift that way
/obj/screen/plane_master/ambient_clouds/proc/set_drift(list/drift)
	if(drift[1] == drift_x && drift[2] == drift_y)
		return
	drift_x = drift[1]
	drift_y = drift[2]
	if(tile_radius)
		lay_tiles(tile_radius)

/// Starts following whatever the mob's eye rides in or on, carrying the sheet on it, and shows the sheet to the mob's client
/obj/screen/plane_master/ambient_clouds/proc/follow(mob/M)
	show_to(M.client)
	var/atom/movable/target = M.client?.eye || M
	while(ismovable(target) && ismovable(target.loc))
		target = target.loc
	var/atom/movable/old = anchor?.resolve()
	if(old == target)
		sync_position(target)
		return
	if(old)
		UnregisterSignal(old, COMSIG_MOVABLE_MOVED)
	anchor = WEAKREF(target)
	if(ismovable(target))
		RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_anchor_moved))
	if(sheet)
		sheet.loc = target
	sync_position(target, TRUE)

/obj/screen/plane_master/ambient_clouds/proc/on_anchor_moved(atom/movable/source)
	SIGNAL_HANDLER
	sync_position(source)

/// Slides the sheet against the anchor's position, wrapped to one tile of the texture, as fast as it glides, so the shadows stay on the same ground. A wrap looks the same as no move, so it is jumped to rather than slid
/obj/screen/plane_master/ambient_clouds/proc/sync_position(atom/target, force = FALSE)
	var/turf/T = get_turf(target)
	if(!T)
		return
	var/new_x = get_cloud_offset(T.x)
	var/new_y = get_cloud_offset(T.y)
	if(!force && new_x == offset_x && new_y == offset_y)
		return
	var/half = WEATHER_CLOUD_TILE_SIZE / 2
	var/jump = force || abs(new_x - offset_x) > half || abs(new_y - offset_y) > half
	var/glide = world.icon_size
	if(ismovable(target))
		var/atom/movable/mover = target
		glide = max(mover.glide_size, 1)
	offset_x = new_x
	offset_y = new_y
	if(!sheet)
		return
	animate(sheet, pixel_x = offset_x, pixel_y = offset_y, time = jump ? 0 : max(1, round(world.icon_size / glide)), flags = ANIMATION_PARALLEL)
