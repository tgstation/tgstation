///Returns an angle in degrees relative to the position of the mouse and that of the client eye.
/proc/mouse_angle_from_client(client/client, params)
	if(!client)
		return
	var/list/modifiers = params2list(params)
	if(!LAZYACCESS(modifiers, SCREEN_LOC))
		return
	var/list/screen_loc_params = splittext(LAZYACCESS(modifiers, SCREEN_LOC), ",")
	var/list/screen_loc_X = splittext(screen_loc_params[1],":")
	var/list/screen_loc_Y = splittext(screen_loc_params[2],":")
	var/x = (text2num(screen_loc_X[1]) - 1) * ICON_SIZE_X + text2num(screen_loc_X[2])
	var/y = (text2num(screen_loc_Y[1]) - 1) * ICON_SIZE_Y + text2num(screen_loc_Y[2])
	var/vector/screenview = view_to_pixels(client.view)
	var/ox = floor(screenview.x / 2) - client.pixel_x //"origin" x
	var/oy = floor(screenview.y / 2) - client.pixel_y //"origin" y
	var/angle = SIMPLIFY_DEGREES(ATAN2(y - oy, x - ox))
	return angle

//Wow, specific name!
/proc/mouse_absolute_datum_map_position_from_client(client/client)
	if(!isloc(client.mob.loc))
		return
	var/list/modifiers = params2list(client.mouseParams)
	var/atom/A = client.eye
	var/turf/T = get_turf(A)
	if(!LAZYACCESS(modifiers, SCREEN_LOC))
		return

	//Split screen-loc up into X+Pixel_X and Y+Pixel_Y
	var/list/screen_loc_params = splittext(LAZYACCESS(modifiers, SCREEN_LOC), ",")
	//Split X+Pixel_X up into list(X, Pixel_X)
	var/list/screen_loc_X = splittext(screen_loc_params[1],":")
	//Split Y+Pixel_Y up into list(Y, Pixel_Y)
	var/list/screen_loc_Y = splittext(screen_loc_params[2],":")
	//Get the resolution of the client's current screen size.
	var/vector/screenview = getviewsize(client.view)
	var/x = T.x + text2num(screen_loc_X[1]) - 1 - floor((screenview.x - 1) / 2)
	var/y = T.y + text2num(screen_loc_Y[1]) - 1 - floor((screenview.y - 1) / 2)
	return new /datum/position(x, y, T.z, text2num(screen_loc_X[2]), text2num(screen_loc_Y[2]))
