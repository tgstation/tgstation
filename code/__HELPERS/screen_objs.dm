/// Takes a screen loc string in the format
/// "+-left-offset:+-pixel,+-bottom-offset:+-pixel"
/// Where the :pixel is optional, and returns
/// A vector in the format (x_offset, y_offset)
/// We require context to get info out of screen locs that contain relative info, so NORTH, SOUTH, etc
/proc/screen_loc_to_offset(screen_loc, view) as /vector
	if(!screen_loc)
		return vector(64, 64)
	var/vector/view_size = view_to_pixels(view)
	var/vector/returned_vector = vector(0, 0)
	// Time to parse for directional relative offsets
	if(findtext(screen_loc, "EAST")) // If you're starting from the east, we start from the east too
		returned_vector.x += view_size.x
	if(findtext(screen_loc, "WEST")) // HHHHHHHHHHHHHHHHHHHHHH WEST is technically a 1 tile offset from the start. Shoot me please
		returned_vector.x += ICON_SIZE_X
	if(findtext(screen_loc, "NORTH"))
		returned_vector.y += view_size.y
	if(findtext(screen_loc, "SOUTH"))
		returned_vector.y += ICON_SIZE_Y

	var/list/x_and_y = splittext(screen_loc, ",")

	var/list/x_pack = splittext(x_and_y[1], ":")
	var/list/y_pack = splittext(x_and_y[2], ":")

	var/x_coord = x_pack[1]
	var/y_coord = y_pack[1]

	if (findtext(x_coord, "CENTER"))
		returned_vector.x += view_size.x / 2

	if (findtext(y_coord, "CENTER"))
		returned_vector.y += view_size.y / 2

	x_coord = text2num(cut_relative_direction(x_coord))
	y_coord = text2num(cut_relative_direction(y_coord))

	returned_vector.x += x_coord * ICON_SIZE_X
	returned_vector.y += y_coord * ICON_SIZE_Y

	if(length(x_pack) > 1)
		returned_vector.x += text2num(x_pack[2])
	if(length(y_pack) > 1)
		returned_vector.y += text2num(y_pack[2])
	return returned_vector

/**
 * Takes an offset in the form of a vector and converts it to a screen_loc string.
 *
 * Arguments:
 * * offset - The x and y offset vector to convert into a screen_loc
 * * view - An optional view range to clamp the returned screen_loc to, so it can't go out of scope
 */
/proc/offset_to_screen_loc(vector/offset, view)
	if(view)
		offset = clamp(offset, ICON_SIZE_VECTOR, view_to_pixels(view))

	var/pixel_x = offset.x % ICON_SIZE_X
	var/pixel_y = offset.y % ICON_SIZE_Y

	var/list/generated_loc = list()
	generated_loc += "[floor(offset.x / ICON_SIZE_X)]"
	if(pixel_x)
		generated_loc += ":[pixel_x]"
	generated_loc += ",[floor(offset.y / ICON_SIZE_Y)]"
	if(pixel_y)
		generated_loc += ":[pixel_y]"
	return jointext(generated_loc, "")

/**
 * Returns a valid location to place a screen object without overflowing the viewport
 *
 * * target: The target location as a purely number based screen_loc string "+-left-offset:+-pixel,+-bottom-offset:+-pixel"
 * * target_offset: The amount we want to offset the target location by. We explictly don't care about direction here, we will try all 4
 * * view: The view variable of the client we're doing this for. We use this to get the size of the screen
 *
 * Returns a screen loc representing the valid location
**/
/proc/get_valid_screen_location(target_loc, target_offset, view)
	var/vector/offsets = screen_loc_to_offset(target_loc)
	var/vector/view_size = view_to_pixels(view)

	// Bias to the right, down, left, and then finally up
	if(offsets.x + target_offset < view_size.x)
		return offset_to_screen_loc(vector(offsets.x + target_offset, offsets.y), view)
	if(offsets.y - target_offset > ICON_SIZE_Y)
		return offset_to_screen_loc(vector(offsets.x, offsets.y - target_offset), view)
	if(offsets.x - target_offset > ICON_SIZE_X)
		return offset_to_screen_loc(vector(offsets.x - target_offset, offsets.y), view)
	if(offsets.y + target_offset < view_size.y)
		return offset_to_screen_loc(vector(offsets.x, offsets.y + target_offset), view)
	CRASH("You passed in a screen location {[target_loc]} and offset {[target_offset]} that can't be fit in the viewport Width {[view_size.x]}, Height {[view_size.y]}. what did you do lad")

/// Takes a screen_loc string and cut out any directions like NORTH or SOUTH
/proc/cut_relative_direction(fragment)
	var/static/regex/regex = regex(@"([A-Z])\w+", "g")
	return regex.Replace(fragment, "")

/// Returns a screen_loc format for a tiling screen objects from start and end positions. Start should be bottom left corner, and end top right corner.
/proc/spanning_screen_loc(start_px, start_py, end_px, end_py)
	var/starting_tile_x = round(start_px / ICON_SIZE_X)
	start_px -= starting_tile_x * ICON_SIZE_X
	var/starting_tile_y = round(start_py/ ICON_SIZE_Y)
	start_py -= starting_tile_y * ICON_SIZE_Y
	var/ending_tile_x = round(end_px / ICON_SIZE_X)
	end_px -= ending_tile_x * ICON_SIZE_X
	var/ending_tile_y = round(end_py / ICON_SIZE_Y)
	end_py -= ending_tile_y * ICON_SIZE_Y
	return "[starting_tile_x]:[start_px],[starting_tile_y]:[start_py] to [ending_tile_x]:[end_px],[ending_tile_y]:[end_py]"
