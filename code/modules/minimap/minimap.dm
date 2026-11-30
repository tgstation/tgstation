/// Assoc list of z-levels to `/datum/minimap` instances.
GLOBAL_ALIST_EMPTY(minimaps)

/// Represents a minimap for a single Z-level.
/datum/minimap
	/// The Z-level this minimap was made for.
	VAR_FINAL/z
	/// The icon of the base map itself.
	var/icon/base_map
	/// Mapping of x/y coords to area names.
	var/alist/map_position_to_name = alist()
	/// Minimum world X coordinate included in the cropped map icon.
	var/min_x = 1
	/// Minimum world Y coordinate included in the cropped map icon.
	var/min_y = 1

/datum/minimap/proc/load_z(z)
	. = FALSE
	if(!isnum(z) || z > length(SSmapping.z_list))
		CRASH("Tried to create minimap for invalid Z-level ([z])")

	base_map = icon('icons/ui_icons/minimap/minimap.dmi')
	src.z = z

	var/min_x = world.maxx
	var/min_y = world.maxy
	var/max_x = 1
	var/max_y = 1

	map_position_to_name.Cut()
	for(var/turf/location as anything in Z_TURFS(z))
		if(location.skip_minimap_rendering || isshuttleturf(location))
			continue
		var/area/arealoc = location.loc
		if(arealoc.skip_minimap_rendering)
			continue
		var/x = location.x
		var/y = location.y
		min_x = min(min_x, x)
		min_y = min(min_y, y)
		max_x = max(max_x, x)
		max_y = max(max_y, y)
		if(location.density)
			base_map.DrawBox(location.tacmap_color, x, y)
			continue
		var/atom/movable/alttarget = location.get_alt_minimap_draw_target()
		if(alttarget)
			base_map.DrawBox(alttarget.tacmap_color, x, y)
			continue
		if(arealoc.tacmap_color)
			base_map.DrawBox(BlendRGB(location.tacmap_color, arealoc.tacmap_color, 0.5), x, y)
			continue
		if(istype(location, /turf/open/floor/engine/hull))
			var/turf/turf_below = GET_TURF_BELOW(location)
			var/area/below_area = turf_below?.loc
			// we'll draw the below area's color but transparent
			if(below_area?.tacmap_color)
				var/list/below_color = rgb2num(below_area.tacmap_color)
				base_map.DrawBox(rgb(below_color[1], below_color[2], below_color[3], 64), x, y)
				continue
		base_map.DrawBox(location.tacmap_color, x, y)

	src.min_x = min_x
	src.min_y = min_y

	base_map.Crop(min_x, min_y, max_x, max_y)
	base_map.Scale(base_map.Width() * MINIMAP_PIXEL_MULTIPLIER, base_map.Height() * MINIMAP_PIXEL_MULTIPLIER)

	return TRUE

/// Returns an atom on the turf that we draw instead of the turf
/turf/proc/get_alt_minimap_draw_target()
	var/obj/alt_target
	for(var/obj/thing in src)
		if(!(thing.obj_flags & MINIMAP_ALT_DRAW_TARGET))
			continue
		if(isnull(alt_target) || alt_target.layer < thing.layer)
			alt_target = thing

	return alt_target

/// Gets the `/datum/minimap` for a Z-level - generating it if it hasn't been yet.
/proc/get_minimap_for_z(z) as /datum/minimap
	var/static/generating_minimap = FALSE
	UNTIL(!generating_minimap)

	if(GLOB.minimaps[z])
		return GLOB.minimaps[z]

	generating_minimap = TRUE
	var/datum/minimap/minimap = new
	if(minimap.load_z(z))
		GLOB.minimaps[z] = minimap
		. = minimap
	generating_minimap = FALSE

/**
 * A datum that holds ui-related minimap data
 *
 * You can use get_data(z) to get minimap data for a specific Z-level
 * or get_data(z_list) to get a list of minimap data for multiple Z-levels
 */
GLOBAL_DATUM_INIT(minimap_ui_data, /datum/minimap_data, new)

/datum/minimap_data
	/// Tracks the name of the area at a given coordinate on the minimap
	var/alist/area_grid_cache = alist()
	/// Caches minimap data for a given minimap
	var/alist/minimap_cache = alist()
	/// Z-levels currently generating minimap images
	var/alist/minimap_loading = alist()

/datum/minimap_data/proc/get_data(list/all_z)
	if(!islist(all_z))
		all_z = list(all_z)

	var/list/all_map_info = list()
	for(var/z in all_z)
		var/list/map_info = get_minimap(z)

		var/map_image = map_info ? map_info["map_image"] : null
		var/min_x = map_info ? map_info["min_x"] : 1
		var/min_y = map_info ? map_info["min_y"] : 1
		var/grid_w = map_info ? map_info["map_w"] : world.maxx
		var/grid_h = map_info ? map_info["map_h"] : world.maxy

		all_map_info["[z]"] = list(
			"map_image" = map_image,
			"min_x" = min_x,
			"min_y" = min_y,
			"grid_w" = grid_w,
			"grid_h" = grid_h,
			"area_grid" = get_area_grid(z, map_info),
		)

	return all_map_info

/// Returns cached minimap data if available or starts async generation
/datum/minimap_data/proc/get_minimap(z)
	if(minimap_cache[z])
		return minimap_cache[z]

	if(!minimap_loading[z])
		minimap_loading[z] = TRUE
		INVOKE_ASYNC(src, PROC_REF(generate_minimap), z)

	return null

/datum/minimap_data/proc/generate_minimap(z)
	PRIVATE_PROC(TRUE)
	var/datum/minimap/minimap = get_minimap_for_z(z)

	var/min_x = minimap ? minimap.min_x : 1
	var/min_y = minimap ? minimap.min_y : 1

	var/map_w = world.maxx
	var/map_h = world.maxy
	if(minimap?.base_map)
		map_w = max(1, minimap.base_map.Width() / MINIMAP_PIXEL_MULTIPLIER)
		map_h = max(1, minimap.base_map.Height() / MINIMAP_PIXEL_MULTIPLIER)

	var/map_image = null
	if(minimap?.base_map)
		map_image = "data:image/png;base64,[icon2base64(icon(minimap.base_map))]"

	minimap_cache[z] = list(
		"min_x" = min_x,
		"min_y" = min_y,
		"map_w" = map_w,
		"map_h" = map_h,
		"map_image" = map_image,
	)
	minimap_loading[z] = FALSE
	SEND_SIGNAL(src, COMSIG_MINIMAP_DATA_GENERATED, z)

/datum/minimap_data/proc/get_area_grid(z_level, list/map_info)
	PRIVATE_PROC(TRUE)
	if(area_grid_cache[z_level])
		return area_grid_cache[z_level]

	var/min_x = map_info ? map_info["min_x"] : 1
	var/min_y = map_info ? map_info["min_y"] : 1
	var/map_w = map_info ? map_info["map_w"] : world.maxx
	var/map_h = map_info ? map_info["map_h"] : world.maxy

	var/max_x = min_x + map_w - 1
	var/max_y = min_y + map_h - 1

	var/list/grid = list()
	for(var/x_coord in min_x to max_x)
		var/list/column = list()
		for(var/y_coord in min_y to max_y)
			var/turf/target_turf = locate(x_coord, y_coord, z_level)
			if(target_turf)
				var/area/target_area = target_turf.loc
				if(target_area && target_area.name && target_area.type != /area/space)
					column += target_area.name
				else
					column += ""
			else
				column += ""
		grid += list(column)

	area_grid_cache[z_level] = grid
	return grid
