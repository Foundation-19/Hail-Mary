//The rig: where the axles, the hitch and the wheels of a vehicle are. A vehicle is a single sprite, so these joints are what
//it turns on, what a trailer hangs from and where its smoke comes out, instead of everything happening at the middle of the tile.
//Every point is a list(x, y) in pixels from the middle of the sprite, in the frame of the body with its nose pointing up:
//x runs to the right and y toward the front.

/// How many cells wide and long the part grid is, as list(width, length)
/obj/vehicle/sealed/modular/proc/get_grid_size()
	var/width = 1
	var/length = 1
	for(var/datum/vehicle_part/frame in get_parts_by_slot(VPART_SLOT_FRAME))
		width = max(width, frame.x_offset + 1)
		length = max(length, frame.y_offset + 1)
	return list(width, length)

/// The middle of a part's cell on the grid. Lengthways the grid is stretched or squeezed to the length of the body, for
/// the vehicles whose sprite is shorter or longer than their grid.
/obj/vehicle/sealed/modular/proc/get_part_point(datum/vehicle_part/part)
	var/list/grid = get_grid_size()
	var/body = get_body_tiles() * VEHICLE_RIG_CELL
	return list((part.x_offset + 0.5) * VEHICLE_RIG_CELL - grid[1] * VEHICLE_RIG_CELL / 2, (part.y_offset + 0.5) * body / grid[2] - body / 2)

/// The middle of the wheels at the front of the vehicle, or of all the ones behind them, pushed out to where the axle
/// really is. A tandem pair of rear axles turns about the point between them. Null without wheels.
/obj/vehicle/sealed/modular/proc/get_axle_point(front)
	var/list/wheels = get_parts_by_slot(VPART_SLOT_WHEEL)
	var/front_row
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		if(isnull(front_row) || wheel.y_offset > front_row)
			front_row = wheel.y_offset
	if(isnull(front_row))
		return null
	// A single row of wheels is both axles
	var/single_row = TRUE
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		if(wheel.y_offset != front_row)
			single_row = FALSE
			break
	var/total_x = 0
	var/total_y = 0
	var/count = 0
	for(var/datum/vehicle_part/wheel/wheel in wheels)
		if(!single_row && (wheel.y_offset == front_row) != !!front)
			continue
		var/list/point = get_part_point(wheel)
		total_x += point[1]
		total_y += point[2]
		count++
	return list(total_x / count, total_y / count + (front ? VEHICLE_RIG_AXLE_INSET : -VEHICLE_RIG_AXLE_INSET))

/// All the joints of the vehicle, by name. Worked out from the part grid and kept until the parts change.
/obj/vehicle/sealed/modular/proc/get_rig()
	if(rig)
		return rig
	rig = list()
	var/half_length = get_body_tiles() * VEHICLE_RIG_CELL / 2
	rig[VRIG_REAR_AXLE] = get_axle_point(FALSE) || list(0, 0)
	rig[VRIG_FRONT_AXLE] = get_axle_point(TRUE) || list(0, 0)
	var/datum/vehicle_part/hitch/hitch = get_hitch()
	rig[VRIG_TOW_BAR] = list(hitch ? get_part_point(hitch)[1] : 0, -half_length)
	rig[VRIG_TOW_EYE] = list(0, half_length)
	for(var/joint in rig_overrides)
		rig[joint] = rig_overrides[joint]
	return rig

/// The joint's point on the rig, as list(x, y)
/obj/vehicle/sealed/modular/proc/get_rig_point(joint)
	var/list/joints = get_rig()
	return joints[joint]

/// The distance between the front axle and the rear one (or the middle of a tandem pair), in metres. A vehicle with a
/// single row of wheels has nothing to measure, so it is taken as about what a two-tile car has.
/obj/vehicle/sealed/modular/proc/get_wheelbase()
	var/list/front = get_rig_point(VRIG_FRONT_AXLE)
	var/list/rear = get_rig_point(VRIG_REAR_AXLE)
	var/pixels = front[2] - rear[2]
	if(pixels < VEHICLE_MIN_WHEELBASE)
		return VEHICLE_WHEELBASE
	return pixels / VEHICLE_RIG_CELL * VEHICLE_METERS_PER_TILE

/// The points where the rear tyres meet the road, or the rear axle if the vehicle has no wheels
/obj/vehicle/sealed/modular/proc/get_rear_wheel_points()
	. = list()
	var/list/axle = get_axle_point(FALSE)
	if(axle)
		for(var/datum/vehicle_part/wheel/wheel in get_parts_by_slot(VPART_SLOT_WHEEL))
			var/list/point = get_part_point(wheel)
			if(abs(point[2] - axle[2]) <= VEHICLE_RIG_CELL / 2)
				. += list(point)
	if(!length(.))
		. += list(get_rig_point(VRIG_REAR_AXLE))

/// Turns a point from the frame of a body with its nose up round to where it lies when the nose points at the angle
/obj/vehicle/sealed/modular/proc/rotate_rig_point(list/point, angle)
	var/sine = round(sin(angle), 0.0001)
	var/cosine = round(cos(angle), 0.0001)
	return list(point[1] * cosine + point[2] * sine, -point[1] * sine + point[2] * cosine)

/// The middle of the sprite in pixels from the middle of the tile. The sprites are bigger than a tile and hang off its corner.
/obj/vehicle/sealed/modular/proc/get_sprite_centre()
	if(sprite_centre)
		return sprite_centre
	var/width = VEHICLE_RIG_CELL
	var/height = VEHICLE_RIG_CELL
	var/icon/base = icon ? icon(icon) : null
	var/vector/base_size = base?.Size()
	if(base_size?.x)
		width = base_size.x
		height = base_size.y
	sprite_centre = list(base_pixel_x + (width - VEHICLE_RIG_CELL) / 2, base_pixel_y + (height - VEHICLE_RIG_CELL) / 2)
	return sprite_centre

/// Where a point of the rig is in the world right now, in pixels from the middle of the tile
/obj/vehicle/sealed/modular/proc/get_point_offset(list/point)
	var/angle = peek_nose_angle()
	var/list/centre = get_sprite_centre()
	var/list/shift = get_body_shift(angle)
	var/list/turned = rotate_rig_point(point, angle)
	var/facing = dir2angle(dir) || 0
	var/list/lean_offset = get_lean_offset(get_heading_error(angle, facing), facing)
	return list(centre[1] + shift[1] + turned[1] + lean_offset[1], centre[2] + shift[2] + turned[2] + lean_offset[2])

/// Puts an effect on the vehicle's tile, shifted to a point of the rig
/obj/vehicle/sealed/modular/proc/emit_at(effect_type, list/point)
	RETURN_TYPE(/obj/effect)
	if(!isturf(loc))
		return null
	var/list/offset = get_point_offset(point)
	var/obj/effect/effect = new effect_type(loc)
	effect.pixel_x += round(offset[1])
	effect.pixel_y += round(offset[2])
	return effect

/// Smoke off each of the rear tyres
/obj/vehicle/sealed/modular/proc/emit_tyre_smoke()
	for(var/list/point in get_rear_wheel_points())
		emit_at(/obj/effect/temp_visual/small_smoke, point)

/// A matrix that turns a sprite by the angle, clockwise, about a point in pixels from its middle. The point stays where it is.
/obj/vehicle/sealed/modular/proc/get_pivot_matrix(angle, pivot_x, pivot_y)
	var/sine = sin(angle)
	var/cosine = cos(angle)
	return matrix(cosine, sine, pivot_x - cosine * pivot_x - sine * pivot_y, -sine, cosine, pivot_y + sine * pivot_x - cosine * pivot_y)

/// The matrix that leans the sprite by the angle off the way it faces. A steering body swings about its rear axle and a
/// trailer about its tow eye, rather than both spinning on the spot.
/obj/vehicle/sealed/modular/proc/get_lean_matrix(lean)
	RETURN_TYPE(/matrix)
	if(!lean)
		return matrix()
	var/list/offset = get_lean_offset(lean, dir2angle(dir) || 0)
	return matrix(cos(lean), sin(lean), offset[1], -sin(lean), cos(lean), offset[2])

/**
 * How far, in pixels, the middle of the sprite is moved by leaning it by the angle off the way it faces. A trailer turns
 * about its tow eye, which stays on the hitch. A steering body turns about its rear axle while it leans a little, but at a
 * diagonal it is drawn leant 45 degrees off either of two ways it might face, and each would hold a different axle still,
 * so it would jump as the nose crossed the diagonal. The point held still slides round with the lean instead, staying
 * on the axle through ordinary steering and reaching the middle of the body only at the diagonal, so the body lies in the
 * same place there whichever way it is drawn facing.
 */
/obj/vehicle/sealed/modular/proc/get_lean_offset(lean, facing)
	RETURN_TYPE(/list)
	var/list/joint = lean && get_rig_point(towed_by ? VRIG_TOW_EYE : VRIG_REAR_AXLE)
	if(!joint)
		return list(0, 0)
	var/list/held = rotate_rig_point(joint, towed_by ? facing : facing + lean * (abs(lean) / 45) ** 3)
	var/list/turned = rotate_rig_point(joint, facing + lean)
	return list(held[1] - turned[1], held[2] - turned[2])

/// How long a trailer is in metres, from its tow eye back to its axle
/obj/vehicle/sealed/modular/proc/get_trailer_length()
	var/list/eye = get_rig_point(VRIG_TOW_EYE)
	var/list/axle = get_rig_point(VRIG_REAR_AXLE)
	return max(1, abs(eye[2] - axle[2]) / VEHICLE_RIG_CELL * VEHICLE_METERS_PER_TILE)

/// Swings the nose of a trailer round toward the nose of what hauls it, for a step of the given length in metres. A short
/// trailer swings in quickly and a long one lags behind, and it never folds in further than the jackknife limit.
/obj/vehicle/sealed/modular/proc/swing_to_follow(tower_nose, step_metres, trailer_nose = get_nose_angle())
	var/error = get_heading_error(tower_nose, trailer_nose)
	var/swing = 57.2958 * step_metres / get_trailer_length() * sin(error)
	if(abs(swing) > abs(error))
		swing = error
	var/folded = get_heading_error(trailer_nose + swing, tower_nose)
	folded = clamp(folded, -VEHICLE_TRAILER_MAX_ANGLE, VEHICLE_TRAILER_MAX_ANGLE)
	nose_angle = SIMPLIFY_DEGREES(tower_nose + folded)
	face_nose()

//The body: how many tiles long it is, which tiles it lies on and where its sprite sits along them. The home tile of the
//vehicle is the front of the body and the rest of it trails behind along the nose, so the sprite is slid back to fill them.

/// How many tiles long the body is
/obj/vehicle/sealed/modular/proc/get_body_tiles()
	if(isnull(body_length))
		var/list/grid = get_grid_size()
		body_length = max(1, round(body_tiles || grid[2]))
	return body_length

/// Where the nose points, leaving it alone if something has turned the vehicle since it was last worked out
/obj/vehicle/sealed/modular/proc/peek_nose_angle()
	if(isnull(nose_angle) || get_facing_for(nose_angle) != dir)
		return dir2angle(dir) || 0
	return nose_angle

/// How far the sprite is slid back from the middle of the home tile, in pixels, for a nose at the angle: half of the body
/// behind the front tile
/obj/vehicle/sealed/modular/proc/get_body_shift(angle)
	var/back = (get_body_tiles() - 1) * VEHICLE_RIG_CELL / 2
	if(back <= 0)
		return list(0, 0)
	return rotate_rig_point(list(0, -back), angle)

/// Slides the sprite onto the tiles the body lies on, over the time given in deciseconds
/obj/vehicle/sealed/modular/proc/apply_body_shift(time = 0, angle)
	if(isnull(angle))
		angle = peek_nose_angle()
	update_body_blockers()
	if(isnull(base_pixel_x) || get_body_tiles() <= 1)
		refresh_light_offset(time, angle)
		return
	var/list/shift = get_body_shift(angle)
	var/new_x = base_pixel_x + round(shift[1])
	var/new_y = base_pixel_y + round(shift[2])
	if(new_x != pixel_x || new_y != pixel_y)
		if(time > 0)
			animate(src, pixel_x = new_x, pixel_y = new_y, time = time, flags = ANIMATION_PARALLEL)
		else
			pixel_x = new_x
			pixel_y = new_y
	refresh_light_offset(time, angle)

/**
 * The headlights shine along the exact way the nose points, not just the nearest compass point. The light lands on the
 * turf along the nose, and the cone, which only has the eight directions drawn, is turned the rest of the way. The cone
 * hangs off the sprite, so it is also moved back to the vehicle's own tile as the sprite slides.
 */
/obj/vehicle/sealed/modular/proc/refresh_light_offset(time = 0, angle)
	var/datum/component/overlay_lighting/lighting = GetComponent(/datum/component/overlay_lighting)
	if(!lighting?.cone)
		return
	if(isnull(angle))
		angle = peek_nose_angle()
	var/old_dir = lighting.cone.dir
	var/residual = lighting.set_cast_angle(angle)
	var/matrix/aim = matrix()
	aim.Turn(residual)
	aim.Translate(-32 - pixel_x, -32 - pixel_y)
	if(time <= 0 || isnull(drawn_beam))
		lighting.cone.transform = aim
	else
		// A cone swapped onto its next drawn direction is first put back where it was pointing, so it turns on from there
		if(old_dir != lighting.cone.dir)
			var/shown = dir2angle(lighting.cone.dir) || 0
			var/matrix/was = matrix()
			was.Turn(get_heading_error(drawn_beam, shown))
			was.Translate(-32 - pixel_x, -32 - pixel_y)
			lighting.cone.transform = was
		animate(lighting.cone, transform = aim, time = time)
	drawn_beam = angle

/// Turns to the way the nose points. The sprite follows once lean_to_nose has it turning, rather than jumping.
/obj/vehicle/sealed/modular/proc/face_nose()
	steering_to_nose = TRUE
	setDir(get_facing_for(nose_angle))
	steering_to_nose = FALSE

/// A vehicle that is turned by anything other than its own steering, such as a bump, slides its sprite along with it
/obj/vehicle/sealed/modular/setDir(newdir)
	. = ..()
	if(!steering_to_nose)
		apply_body_shift(0)

/// The turfs the body lies on when its front is on a turf and its nose points at the angle, front first. The body lies along
/// whichever of the eight directions the nose is nearest to.
/obj/vehicle/sealed/modular/proc/get_body_turfs(turf/front, angle)
	. = list()
	if(!front)
		return
	. += front
	var/back_dir = turn(angle2dir(SIMPLIFY_DEGREES(round(angle, VEHICLE_ALIGN_STEP))), 180)
	var/back_x = (back_dir & EAST ? 1 : 0) - (back_dir & WEST ? 1 : 0)
	var/back_y = (back_dir & NORTH ? 1 : 0) - (back_dir & SOUTH ? 1 : 0)
	for(var/count in 1 to get_body_tiles() - 1)
		var/turf/tile = locate(front.x + back_x * count, front.y + back_y * count, front.z)
		if(!tile)
			break
		. += tile

/// The turf at the back end of the body
/obj/vehicle/sealed/modular/proc/get_rear_turf()
	RETURN_TYPE(/turf)
	var/list/covered = get_body_turfs(get_turf(src), get_nose_angle())
	return covered[length(covered)]

/// The vehicle has run into something with its hitbox. Whatever it is takes the bump, and the driver is told if it was the
/// back of the body that caught it, which they can't see.
/obj/vehicle/sealed/modular/proc/run_into(atom/obstacle, direction)
	var/list/body = get_hitbox(get_turf(src), get_nose_angle())
	var/half_tile = world.icon_size / 2
	var/travel = dir2angle(direction) || 0
	var/ahead = (obstacle.x * world.icon_size - half_tile - body[1]) * sin(travel) + (obstacle.y * world.icon_size - half_tile - body[2]) * cos(travel)
	if(ahead < 0)
		scrape_tail(TRUE)
	Bump(obstacle)

/// Tells the driver the back of the body has caught on something, or scraped along it, while the vehicle turned or backed up
/obj/vehicle/sealed/modular/proc/scrape_tail(caught = TRUE)
	if(world.time < next_tail_warning)
		return
	next_tail_warning = world.time + VEHICLE_TAIL_WARN_DELAY
	var/message = caught ? "The back of [src] catches on something." : "The back of [src] scrapes along something."
	tell_driver(span_warning(message))
