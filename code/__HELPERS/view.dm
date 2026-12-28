/// Takes a view and converts it into a vector
/proc/getviewsize(view = world.view) as /vector
	SHOULD_BE_PURE(TRUE)

	if(isnum(view))
		//resetting back to 0- this is the same as just checking !view but we want to be clear the point of the check.
		if(view == 0)
			return vector(0, 0)
		var/totalviewrange = (view < 0 ? -1 : 1) + 2 * view
		return vector(totalviewrange, totalviewrange)
	else
		var/list/viewrangelist = splittext(view, "x")
		return vector(text2num(viewrangelist[1]), text2num(viewrangelist[2]))

// Cached for speed as its used in mirages and such
/proc/maxviewdist(view = LARGEST_VIEWPORT_SIZE)
	var/static/list/per_view = list()
	if (!per_view[view])
		var/vector/view_size = getviewsize(view)
		per_view[view] = max(view_size.x, view_size.y)
	return per_view[view]

/// Takes a view and returns a vector of its pixel width and height
/proc/view_to_pixels(view) as /vector
	if(!view)
		return vector(0, 0)
	return getviewsize(view) * ICON_SIZE_ALL

/**
* Frustrated with bugs in can_see(), this instead uses viewers for a much more effective approach.
* ### Things to note:
* - Src/source must be a mob. `viewers()` returns mobs.
* - Adjacent objects are always considered visible.
*/

/// The default tile-distance between two atoms for one to consider the other as visible.
#define DEFAULT_SIGHT_DISTANCE 7

/// Basic check to see if the src object can see the target object.
#define CAN_I_SEE(target) ((src in viewers(DEFAULT_SIGHT_DISTANCE, target)) || in_range(target, src))


/// Checks the visibility between two other objects.
#define CAN_THEY_SEE(target, source) ((source in viewers(DEFAULT_SIGHT_DISTANCE, target)) || in_range(target, source))


/// Further checks distance between source and target.
#define CAN_SEE_RANGED(target, source, dist) ((source in viewers(dist, target)) || in_range(target, source))
