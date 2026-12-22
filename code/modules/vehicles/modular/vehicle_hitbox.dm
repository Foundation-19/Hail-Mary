// Collision by the shape of things rather than the tiles they stand on. The vehicle is a box the true length of its body and a
// lane wide, lying along its nose and turning with it: the sprite is drawn wider than its tile, as every big sprite is, but the
// ground it covers is the lane it drives in, so it fits through any gap a tile wide. Whatever it might run into is the part of
// its sprite drawn inside its own bounds: the foot of a tall street lamp is solid, the lamp hanging over the road behind it is
// not. A wall is its whole tile, and a person is a body's width whatever they are wearing. A step is only stopped by something
// the box would run more than a graze into, or further into than it already is, so it brushes past things it only kisses and
// a vehicle left wedged against something can always get back out.
//
// Boxes are list(centre x, centre y, half width, half length, sin, cos) in pixels across the map, with the length lying along
// the angle, clockwise from north.

/// The solid parts of each sprite inside its tile, by look, worked out the first time something of that look is in the way
GLOBAL_LIST_EMPTY(vehicle_footprints)
/// The size of the body of each vehicle sprite, worked out the first time one is wanted. FALSE for a sprite that doesn't give it.
GLOBAL_LIST_EMPTY(vehicle_hitbox_sizes)
/// The solid pixels of each sprite by "icon|state|dir", list(width, height, summed area table), so a sprite is only read pixel by pixel once
GLOBAL_LIST_EMPTY(vehicle_sprite_solids)
/// The icon states in each icon file, as a lookup, so checking for one doesn't list the whole file every time
GLOBAL_LIST_EMPTY(vehicle_icon_states)

/obj/vehicle/sealed/modular
	generic_canpass = FALSE
	/// The body's size in pixels, list(width, length), for a sprite that doesn't show it, like one with animals beside it. Measured from the sprite when null.
	var/list/hitbox_size
	/// Set while the vehicle makes a step its hitbox has already found clear, so what stands beside it on the tile it enters doesn't stop it
	var/hitbox_cleared = FALSE
	/// Set by get_hitbox_blocker when the step it found clear scrapes the trailing end of the body along scenery
	var/hitbox_scrape = FALSE

/obj/vehicle/sealed/modular/CanPassThrough(atom/blocker, movement_dir, blocker_opinion)
	. = ..()
	if(hitbox_cleared && ismovable(blocker) && blocker != towing && blocker != towed_by)
		return TRUE

/// How big the body is in pixels, list(width, length): as long as the sprite is from the side, and as wide as it is across
/// looking down on it nose up but no wider than the lane it drives in. A vehicle without a sprite to measure is a tile wide and
/// as long as its body.
/obj/vehicle/sealed/modular/proc/get_hitbox_size()
	RETURN_TYPE(/list)
	if(hitbox_size)
		return hitbox_size
	var/state = initial(icon_state)
	var/key = "[icon]|[state]"
	if(!(key in GLOB.vehicle_hitbox_sizes))
		GLOB.vehicle_hitbox_sizes[key] = measure_hitbox(state) || FALSE
	return GLOB.vehicle_hitbox_sizes[key] || list(world.icon_size, get_body_tiles() * world.icon_size)

/// Measures the body from the sprite of a state, or null if it has none to measure
/obj/vehicle/sealed/modular/proc/measure_hitbox(state)
	if(!isfile(icon) || !(state in icon_states(icon)))
		return null
	var/across = get_solid_span(icon(icon, state, NORTH, 1))
	var/side = get_solid_span(icon(icon, state, EAST, 1))
	if(!across || !side)
		return null
	return list(min(across, side, world.icon_size), max(across, side))

/// The vehicle's box with its front on a turf and its nose at the angle, lying just where the sprite is drawn: slid back along
/// the nose, then leant off the way it faces about the joint it hangs on, as lean_to_nose draws it
/obj/vehicle/sealed/modular/proc/get_hitbox(turf/front, angle)
	RETURN_TYPE(/list)
	var/list/size = get_hitbox_size()
	var/list/shift = get_body_shift(angle)
	var/half_tile = world.icon_size / 2
	var/centre_x = front.x * world.icon_size - half_tile + shift[1]
	var/centre_y = front.y * world.icon_size - half_tile + shift[2]
	var/facing = dir2angle(get_facing_for(angle)) || 0
	var/list/lean_offset = get_lean_offset(get_heading_error(angle, facing), facing)
	centre_x += lean_offset[1]
	centre_y += lean_offset[2]
	return list(centre_x, centre_y, size[1] / 2, size[2] / 2, sin(angle), cos(angle))

/// The boxes covering the solid parts of something the vehicle might run into
/obj/vehicle/sealed/modular/proc/get_obstacle_boxes(atom/thing)
	RETURN_TYPE(/list)
	var/tile_x = (thing.x - 1) * world.icon_size
	var/tile_y = (thing.y - 1) * world.icon_size
	var/half_tile = world.icon_size / 2
	if(isturf(thing))
		return list(list(tile_x + half_tile, tile_y + half_tile, half_tile, half_tile, 0, 1))
	if(istype(thing, /obj/vehicle/sealed/modular))
		var/obj/vehicle/sealed/modular/other = thing
		return list(other.get_hitbox(get_turf(other), other.peek_nose_angle()))
	var/atom/movable/mover = thing
	if(iscarbon(mover))
		var/half_body = VEHICLE_MOB_HITBOX / 2
		return list(list(tile_x + half_tile + mover.pixel_x, tile_y + half_tile + mover.pixel_y, half_body, half_body, 0, 1))
	. = list()
	for(var/list/rect as anything in get_vehicle_footprint(mover))
		. += list(list(tile_x + (rect[1] + rect[3]) / 2, tile_y + (rect[2] + rect[4]) / 2, (rect[3] - rect[1]) / 2, (rect[4] - rect[2]) / 2, 0, 1))

/**
 * What the vehicle would run into if its front moved onto a turf with the nose at the angle, or null. The box is tried where it
 * would end up and halfway there, so it can't jump a thin post. Brushing up to VEHICLE_HITBOX_GRAZE into something doesn't stop
 * it. Anything it already runs into further than that only counts if the move takes it further in, and scenery it is already
 * wedged against lets it carry on along it no deeper, so it can always drive back out.
 * The end of the body trailing behind swings out as it turns, and scrapes along scenery rather than stopping on it, up to
 * VEHICLE_TAIL_SCRAPE, which sets hitbox_scrape. Of everything in the way, the thing it would run into hardest is the one it hits.
 */
/obj/vehicle/sealed/modular/proc/get_hitbox_blocker(turf/new_front, angle)
	hitbox_scrape = FALSE
	var/turf/here = get_turf(src)
	if(!new_front || !here || new_front.z != here.z)
		return null
	var/current_angle = get_nose_angle()
	var/list/now = get_hitbox(here, current_angle)
	var/list/next = get_hitbox(new_front, angle)
	var/halfway_angle = current_angle + get_heading_error(angle, current_angle) / 2
	var/list/halfway = list((now[1] + next[1]) / 2, (now[2] + next[2]) / 2, now[3], now[4], sin(halfway_angle), cos(halfway_angle))
	// The way the body moves, for telling what it leads into from what it leaves behind
	var/travel_x = next[1] - now[1]
	var/travel_y = next[2] - now[2]
	var/travel = sqrt(travel_x * travel_x + travel_y * travel_y)
	if(travel >= 1)
		travel_x /= travel
		travel_y /= travel
	else
		travel_x = 0
		travel_y = 0
	var/reach_x = max(get_box_reach_x(now), get_box_reach_x(next))
	var/reach_y = max(get_box_reach_y(now), get_box_reach_y(next))
	// The tiles the boxes lie across, and further out the tiles other vehicles' bodies might reach in from
	var/low_x = round((min(now[1], next[1]) - reach_x) / world.icon_size) + 1
	var/high_x = round((max(now[1], next[1]) + reach_x) / world.icon_size) + 1
	var/low_y = round((min(now[2], next[2]) - reach_y) / world.icon_size) + 1
	var/high_y = round((max(now[2], next[2]) + reach_y) / world.icon_size) + 1
	var/turf/corner_low = locate(max(1, low_x - VEHICLE_HITBOX_REACH), max(1, low_y - VEHICLE_HITBOX_REACH), here.z)
	var/turf/corner_high = locate(min(world.maxx, high_x + VEHICLE_HITBOX_REACH), min(world.maxy, high_y + VEHICLE_HITBOX_REACH), here.z)
	var/list/seen = list()
	var/list/depths = list()
	var/wedged = 0
	for(var/turf/tile as anything in block(corner_low, corner_high))
		var/near = tile.x >= low_x && tile.x <= high_x && tile.y >= low_y && tile.y <= high_y
		if(near && (tile.density || !tile.CanPass(src, get_dir(tile, here))))
			var/list/tile_depths = measure_run_in(tile, now, halfway, next, travel_x, travel_y)
			wedged = max(wedged, tile_depths[1])
			if(tile_depths[2] > VEHICLE_HITBOX_GRAZE + VEHICLE_HITBOX_SLOP)
				depths[tile] = tile_depths + list(TRUE)
		for(var/atom/movable/thing as anything in tile)
			if(!thing.density || seen[thing] || thing == src || thing == towing || thing == towed_by || (thing in push_walkers))
				continue
			// Another vehicle's body is measured from the vehicle itself, and this one's own is no obstacle to it
			if(istype(thing, /obj/effect/vehicle_body))
				continue
			if(!near && !istype(thing, /obj/vehicle/sealed/modular))
				continue
			seen[thing] = TRUE
			if(thing.CanPass(src, (thing.flags_1 & ON_BORDER_1) ? thing.dir : get_dir(thing, here)))
				continue
			var/list/thing_depths = measure_run_in(thing, now, halfway, next, travel_x, travel_y)
			var/scenery = is_scenery(thing)
			if(scenery)
				wedged = max(wedged, thing_depths[1])
			if(thing_depths[2] > VEHICLE_HITBOX_GRAZE + VEHICLE_HITBOX_SLOP)
				depths[thing] = thing_depths + list(scenery)
	var/hardest = 0
	for(var/atom/thing as anything in depths)
		// list(depth now, depth on the move, whether it is met by the trailing end, whether it is scenery)
		var/list/thing_depths = depths[thing]
		var/allowed = max(thing_depths[1], VEHICLE_HITBOX_GRAZE)
		if(thing_depths[4])
			allowed = max(allowed, wedged)
		var/further = thing_depths[2] - allowed
		if(further <= VEHICLE_HITBOX_SLOP)
			continue
		if(thing_depths[4] && thing_depths[3] && thing_depths[2] <= VEHICLE_TAIL_SCRAPE)
			hitbox_scrape = TRUE
			continue
		if(further > hardest)
			hardest = further
			. = thing

/// How far the box runs into something, list(now, on the move, trailing): the deeper of halfway and where it ends up, and
/// whether the part of it run into hardest lies behind the middle of the body as it moves
/obj/vehicle/sealed/modular/proc/measure_run_in(atom/thing, list/now, list/halfway, list/next, travel_x, travel_y)
	var/depth_now = 0
	var/depth_moving = 0
	var/trailing = FALSE
	for(var/list/box as anything in get_obstacle_boxes(thing))
		depth_now = max(depth_now, get_box_depth(now, box))
		var/depth = max(get_box_depth(halfway, box), get_box_depth(next, box))
		if(depth > depth_moving)
			depth_moving = depth
			trailing = (box[1] - next[1]) * travel_x + (box[2] - next[2]) * travel_y < 0
	return list(depth_now, depth_moving, trailing)

/// Whether something is part of the scenery, fixed in place, which a vehicle already wedged against may slide along
/obj/vehicle/sealed/modular/proc/is_scenery(atom/movable/thing)
	return thing.anchored && !ismob(thing) && !istype(thing, /obj/vehicle)

/// How far a box reaches either side of its middle, across the map
/proc/get_box_reach_x(list/box)
	return box[3] * abs(box[6]) + box[4] * abs(box[5])

/// How far a box reaches above and below its middle
/proc/get_box_reach_y(list/box)
	return box[3] * abs(box[5]) + box[4] * abs(box[6])

/// How far two boxes run into each other, in pixels along the way they are least into each other. 0 if they don't touch.
/proc/get_box_depth(list/first, list/second)
	var/gap_x = second[1] - first[1]
	var/gap_y = second[2] - first[2]
	var/first_sin = first[5]
	var/first_cos = first[6]
	var/second_sin = second[5]
	var/second_cos = second[6]
	. = -1
	// Across and along each of the two boxes
	for(var/axis in 1 to 4)
		var/axis_x
		var/axis_y
		switch(axis)
			if(1)
				axis_x = first_cos
				axis_y = -first_sin
			if(2)
				axis_x = first_sin
				axis_y = first_cos
			if(3)
				axis_x = second_cos
				axis_y = -second_sin
			if(4)
				axis_x = second_sin
				axis_y = second_cos
		var/first_reach = first[3] * abs(first_cos * axis_x - first_sin * axis_y) + first[4] * abs(first_sin * axis_x + first_cos * axis_y)
		var/second_reach = second[3] * abs(second_cos * axis_x - second_sin * axis_y) + second[4] * abs(second_sin * axis_x + second_cos * axis_y)
		var/overlap = first_reach + second_reach - abs(gap_x * axis_x + gap_y * axis_y)
		if(overlap <= 0)
			return 0
		if(. < 0 || overlap < .)
			. = overlap

/// Whether a pixel of a sprite, as GetPixel gives it, is solid enough to run into
/proc/is_solid_pixel(colour)
	if(!colour)
		return FALSE
	if(length(colour) < 9)
		return TRUE
	return hex2num(copytext(colour, 8, 10)) >= VEHICLE_HITBOX_ALPHA

/// How many pixels across the solid part of a sprite is, from its leftmost solid pixel to its rightmost
/proc/get_solid_span(icon/sprite)
	var/vector/size = sprite.Size()
	var/width = size.x
	var/height = size.y
	var/left = 0
	for(var/column in 1 to width)
		if(is_solid_column(sprite, column, height))
			left = column
			break
	if(!left)
		return 0
	for(var/column in width to left step -1)
		if(is_solid_column(sprite, column, height))
			return column - left + 1
	return 0

/// Whether a column of a sprite has anything solid in it
/proc/is_solid_column(icon/sprite, column, height)
	for(var/row in 1 to height)
		if(is_solid_pixel(sprite.GetPixel(column, row)))
			return TRUE
	return FALSE

/**
 * The solid parts of a movable's sprite inside its own bounds, as list(left, bottom, right, top) rectangles in pixels from the
 * bottom left of its tile. Whatever the sprite doesn't show, such as something drawn only with overlays, a made up icon or a
 * sprite that is turned or stretched, is solid all over its bounds, so nothing solid is ever left out.
 */
/proc/get_vehicle_footprint(atom/movable/thing)
	RETURN_TYPE(/list)
	var/list/whole = list(list(thing.bound_x, thing.bound_y, thing.bound_x + thing.bound_width, thing.bound_y + thing.bound_height))
	var/icon_name = "[thing.icon]"
	if(!length(icon_name) || !isfile(thing.icon))
		return whole
	var/offset_x = thing.pixel_x
	var/offset_y = thing.pixel_y
	var/matrix/shape = thing.transform
	if(shape)
		if(shape.a != 1 || shape.b != 0 || shape.d != 0 || shape.e != 1)
			return whole
		offset_x += shape.c
		offset_y += shape.f
	offset_x = round(offset_x)
	offset_y = round(offset_y)
	var/key = "[icon_name]|[thing.icon_state]|[thing.dir]|[offset_x]|[offset_y]|[thing.bound_x]|[thing.bound_y]|[thing.bound_width]|[thing.bound_height]"
	// Indexed rather than checked with "in", which walks the whole list
	var/list/footprint = GLOB.vehicle_footprints[key]
	if(isnull(footprint))
		if(length(GLOB.vehicle_footprints) >= VEHICLE_FOOTPRINT_CACHE_MAX)
			GLOB.vehicle_footprints.Cut()
		footprint = trace_vehicle_footprint(thing.icon, thing.icon_state, thing.dir, offset_x, offset_y, thing.bound_x, thing.bound_y, thing.bound_width, thing.bound_height) || FALSE
		GLOB.vehicle_footprints[key] = footprint
	return footprint || whole

/// Traces the solid parts of a sprite inside the bounds, or null if it shows nothing there. A direction the state doesn't have is drawn as it would be.
/proc/trace_vehicle_footprint(icon_file, state, facing, offset_x, offset_y, left, bottom, width, height)
	if(!vehicle_icon_has_state(icon_file, state))
		return null
	var/list/facings = list(facing)
	if(facing & (facing - 1))
		facings |= facing & (EAST | WEST)
	facings |= SOUTH
	for(var/sprite_dir in facings)
		var/list/rects = trace_sprite_cells(get_vehicle_sprite_solids(icon_file, state, sprite_dir), offset_x, offset_y, left, bottom, width, height)
		if(length(rects))
			return rects
	return null

/// Whether an icon file has a state, listing the file's states only the first time it is asked about
/proc/vehicle_icon_has_state(icon_file, state)
	if(isnull(state))
		return FALSE
	var/file_key = "[icon_file]"
	var/list/states = GLOB.vehicle_icon_states[file_key]
	if(!states)
		states = list()
		for(var/each_state in icon_states(icon_file))
			states[each_state] = TRUE
		GLOB.vehicle_icon_states[file_key] = states
	return states[state] || FALSE

/**
 * The solid pixels of a sprite as list(width, height, table), read pixel by pixel only the first time it is wanted. The table
 * is a summed area table: entry y * (width + 1) + x + 1 counts the solid pixels left of x and below y, so how many are in any
 * rectangle of the sprite takes four lookups however big it is.
 */
/proc/get_vehicle_sprite_solids(icon_file, state, facing)
	RETURN_TYPE(/list)
	var/key = "[icon_file]|[state]|[facing]"
	var/list/solids = GLOB.vehicle_sprite_solids[key]
	if(solids)
		return solids
	if(length(GLOB.vehicle_sprite_solids) >= VEHICLE_SPRITE_CACHE_MAX)
		GLOB.vehicle_sprite_solids.Cut()
	solids = read_sprite_solids(icon(icon_file, state, facing, 1))
	GLOB.vehicle_sprite_solids[key] = solids
	return solids

/// Reads a sprite pixel by pixel into list(width, height, summed area table) of its solid pixels
/proc/read_sprite_solids(icon/sprite)
	RETURN_TYPE(/list)
	var/vector/size = sprite.Size()
	var/width = size.x
	var/height = size.y
	var/row = width + 1
	var/list/table = new /list(row * (height + 1))
	for(var/column in 1 to row)
		table[column] = 0
	for(var/pixel_y in 1 to height)
		var/base = pixel_y * row
		var/below = base - row
		table[base + 1] = 0
		var/solid_in_row = 0
		for(var/pixel_x in 1 to width)
			if(is_solid_pixel(sprite.GetPixel(pixel_x, pixel_y)))
				solid_in_row++
			table[base + pixel_x + 1] = table[below + pixel_x + 1] + solid_in_row
	return list(width, height, table)

/// Marks out the squares of the bounds that have anything solid drawn in them, joined into as few rectangles as it takes
/proc/trace_sprite_cells(list/solids, offset_x, offset_y, left, bottom, width, height)
	var/cell = VEHICLE_FOOTPRINT_CELL
	var/right = left + width
	var/top = bottom + height
	var/columns = CEILING(width / cell, 1)
	var/list/rects = list()
	var/list/open = list()
	for(var/cell_y = bottom; cell_y < top; cell_y += cell)
		var/cell_top = min(cell_y + cell, top)
		var/list/still_open = list()
		var/run_start
		// One past the last column, to close a run that reaches the edge
		for(var/column in 0 to columns)
			var/cell_x = left + column * cell
			var/solid = column < columns && is_solid_cell(solids, cell_x - offset_x, cell_y - offset_y, min(cell_x + cell, right) - offset_x, cell_top - offset_y)
			if(solid)
				if(isnull(run_start))
					run_start = cell_x
				continue
			if(isnull(run_start))
				continue
			// A run of solid squares carries on a rectangle from the row below if it is just as wide
			var/run_key = "[run_start]-[cell_x]"
			var/list/rect = open[run_key]
			if(rect)
				rect[4] = cell_top
			else
				rect = list(run_start, cell_y, min(cell_x, right), cell_top)
				rects += list(rect)
			still_open[run_key] = rect
			run_start = null
		open = still_open
	return rects

/// Whether a square of a sprite, from its bottom left to its top right corner in pixels from the sprite's own, has anything solid in it
/proc/is_solid_cell(list/solids, from_x, from_y, to_x, to_y)
	var/sprite_width = solids[1]
	from_x = max(from_x, 0)
	from_y = max(from_y, 0)
	to_x = min(to_x, sprite_width)
	to_y = min(to_y, solids[2])
	if(from_x >= to_x || from_y >= to_y)
		return FALSE
	var/list/table = solids[3]
	var/row = sprite_width + 1
	return table[to_y * row + to_x + 1] - table[from_y * row + to_x + 1] - table[to_y * row + from_x + 1] + table[from_y * row + from_x + 1] > 0

//The body's other tiles. The vehicle itself only stands on its front tile, so the rest of the body has a blocker on each
//tile it lies across, which stops people and things as the vehicle would and hands whatever meets it on to the vehicle.

/obj/vehicle/sealed/modular
	/// The blockers on the tiles the body lies across behind its front one
	var/list/body_blockers

/obj/vehicle/sealed/modular/Moved(atom/old_loc, movement_dir, forced = FALSE, list/old_locs)
	. = ..()
	update_body_blockers()

/// Puts a blocker on each tile the body lies across behind the front one, and takes them off the tiles it has left
/obj/vehicle/sealed/modular/proc/update_body_blockers()
	var/list/wanted = list()
	if(isturf(loc) && !QDELETED(src) && get_body_tiles() > 1)
		wanted = get_body_turfs(loc, peek_nose_angle())
		wanted.Cut(1, 2)
	var/count = length(wanted)
	while(length(body_blockers) > count)
		var/obj/effect/vehicle_body/spare = body_blockers[length(body_blockers)]
		body_blockers.len--
		qdel(spare)
	for(var/index in 1 to count)
		var/obj/effect/vehicle_body/blocker
		if(index <= length(body_blockers))
			blocker = body_blockers[index]
		else
			blocker = new(null, src)
			LAZYADD(body_blockers, blocker)
		if(blocker.loc != wanted[index])
			blocker.abstract_move(wanted[index])

/obj/vehicle/sealed/modular/proc/clear_body_blockers()
	var/list/old_blockers = body_blockers
	body_blockers = null
	for(var/obj/effect/vehicle_body/blocker as anything in old_blockers)
		blocker.vehicle = null
		qdel(blocker)

/// Whether this is a shot from the vehicle's own guns or from somebody inside it. These go out over the vehicle wherever
/// they leave it from, unless they have glanced off something and come back.
/obj/vehicle/sealed/modular/proc/is_own_shot(atom/movable/mover)
	if(!istype(mover, /obj/item/projectile))
		return FALSE
	var/obj/item/projectile/shot = mover
	if(shot.ricochets || !shot.firer)
		return FALSE
	return shot.firer == src || shot.firer.loc == src

/// A gun mounted further back fires its shots out over the front tile
/obj/vehicle/sealed/modular/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(is_own_shot(mover))
		return TRUE

/// Every tile the vehicle lies across, as the keys of a list
/obj/vehicle/sealed/modular/proc/get_body_tile_set()
	var/list/body = list()
	var/turf/front = get_turf(src)
	if(front)
		body[front] = TRUE
	for(var/obj/effect/vehicle_body/blocker as anything in body_blockers)
		if(blocker.loc)
			body[blocker.loc] = TRUE
	return body

/// The first tile clear of the vehicle on the line from the start toward the destination, for what is thrown out of it.
/// A thrown thing stops on anything solid it shares a tile with, so it can't be let through the body the way a shot is.
/obj/vehicle/sealed/modular/proc/get_launch_turf(turf/start, turf/destination)
	var/list/body = get_body_tile_set()
	for(var/turf/tile as anything in getline(start, destination))
		if(tile == start || body[tile])
			continue
		return tile.density ? start : tile
	return start

/// Stands in for a vehicle on a tile its body lies across, other than the one the vehicle itself is on
/obj/effect/vehicle_body
	name = "vehicle"
	density = TRUE
	anchored = TRUE
	move_resist = INFINITY
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	/// The vehicle this is part of
	var/obj/vehicle/sealed/modular/vehicle

/obj/effect/vehicle_body/Initialize(mapload, obj/vehicle/sealed/modular/owner)
	. = ..()
	vehicle = owner
	if(!vehicle)
		return INITIALIZE_HINT_QDEL
	name = vehicle.name

/obj/effect/vehicle_body/Destroy()
	if(vehicle)
		LAZYREMOVE(vehicle.body_blockers, src)
		vehicle = null
	return ..()

/// What the vehicle lets through, the body does too: its trailer, whatever tows it, the vehicle itself and its own shots
/obj/effect/vehicle_body/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(!vehicle || mover == vehicle || mover == vehicle.towing || mover == vehicle.towed_by || vehicle.is_own_shot(mover))
		return TRUE
	return vehicle.CanPass(mover, border_dir)

/obj/effect/vehicle_body/Bumped(atom/movable/AM)
	. = ..()
	vehicle?.Bumped(AM)

/obj/effect/vehicle_body/bullet_act(obj/item/projectile/P, def_zone)
	if(!vehicle)
		return ..()
	return vehicle.bullet_act(P, def_zone)

/obj/effect/vehicle_body/hitby(atom/movable/AM, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	if(!vehicle)
		return ..()
	return vehicle.hitby(AM, skipcatch, hitpush, blocked, throwingdatum)

/obj/effect/vehicle_body/ex_act(severity, target)
	return

/obj/effect/vehicle_body/singularity_act()
	return

/obj/effect/vehicle_body/singularity_pull(S, current_size)
	return
