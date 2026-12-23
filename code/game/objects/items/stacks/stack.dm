/* Stack type objects!
 * Contains:
 * Stacks
 * Recipe datum
 * Recipe list datum
 */

/*
 * Stacks
 */

/obj/item/stack
	icon = 'icons/obj/stack_objects.dmi'
	gender = PLURAL
	material_modifier = 0.05 //5%, so that a 50 sheet stack has the effect of 5k materials instead of 100k.
	max_integrity = 100
	item_flags = SKIP_FANTASY_ON_SPAWN
	abstract_type = /obj/item/stack
	/// A list to all recipies this stack item can create.
	var/list/datum/stack_recipe/recipes
	/// What's the name of just 1 of this stack. You have a stack of leather, but one piece of leather
	var/singular_name
	/// How much is in this stack?
	var/amount = 1
	/// How much is allowed in this stack?
	// Also see stack recipes initialisation. "max_res_amount" must be equal to this max_amount
	var/max_amount = 50
	/// If TRUE, this stack is a module used by a cyborg (doesn't run out like normal / etc)
	var/is_cyborg = FALSE
	/// Related to above. If present, the energy we draw from when using stack items, for cyborgs
	var/datum/robot_energy_storage/source
	/// Related to above. How much energy it costs from storage to use stack items
	var/cost = 1
	/// This path and its children should merge with this stack, defaults to src.type
	var/merge_type = null
	/// The weight class the stack has at amount > 2/3rds max_amount
	var/full_w_class = WEIGHT_CLASS_NORMAL
	/// Determines whether the item should update its sprites based on amount.
	var/novariants = TRUE
	/// List that tells you how much is in a single unit.
	var/list/mats_per_unit
	/// Datum material type that this stack is made of
	var/material_type
	// NOTE: When adding grind_results, the amounts should be for an INDIVIDUAL ITEM -
	// these amounts will be multiplied by the stack size in on_grind()
	/// Amount of matter given back to RCDs
	var/matter_amount = 0
	/// What typepath table we create from this stack
	var/obj/structure/table/table_type
	/// What typepath stairs do we create from this stack
	var/obj/structure/stairs/stairs_type
	/// If TRUE, we'll use a radial instead when displaying recipes
	var/use_radial = FALSE
	/// If use_radial is TRUE, this is the radius of the radial
	var/radial_radius = 52

	// The following are all for medical treatment
	// They're here instead of /stack/medical
	// because sticky tape can be used as a makeshift bandage or splint

	/// Can this stack be used for contruction of girders?
	var/usable_for_construction = FALSE
	/// Does this stack require a unique girder in order to make a wall?
	var/has_unique_girder = FALSE
	///What type of wall does this sheet spawn
	var/walltype

/obj/item/stack/Initialize(mapload, new_amount = amount, merge = TRUE, list/mat_override = null, mat_amt = 1)
	amount = new_amount
	if(amount <= 0)
		stack_trace("[sanitize(name)] generated with an invalid amount ([amount]) of sheets!")
		return INITIALIZE_HINT_QDEL
	if(isnan(amount))
		stack_trace("[sanitize(name)] generated with NaN sheets!")
		return INITIALIZE_HINT_QDEL
	while(amount > max_amount)
		amount -= max_amount
		new type(loc, max_amount, FALSE, mat_override, mat_amt)
	if(!merge_type)
		merge_type = type

	. = ..()

	if(merge)
		. = INITIALIZE_HINT_LATELOAD

	if(LAZYLEN(mat_override))
		mats_per_unit = mat_override
	if(LAZYLEN(mats_per_unit))
		mats_per_unit = SSmaterials.get_material_set_cache(mats_per_unit, mat_amt)
		initialize_materials(mats_per_unit, amount)

	recipes = get_main_recipes().Copy()
	if(material_type)
		var/datum/material/our_mat = SSmaterials.get_material(material_type) //First/main material
		if (our_mat.mat_flags & MATERIAL_BASIC_RECIPES)
			recipes |= SSmaterials.base_stack_recipes.Copy()
		if (our_mat.mat_flags & MATERIAL_CLASS_RIGID)
			recipes |= SSmaterials.rigid_stack_recipes.Copy()

	update_weight()
	update_appearance()

	if(is_path_in_list(merge_type, GLOB.golem_stack_food_directory))
		var/processing_bonus = 1
		if(ispath(merge_type, /obj/item/stack/sheet))
			processing_bonus = GOLEMFOOD_PREPARED_MEAL
		AddComponent(/datum/component/golem_food, golem_food_key = merge_type, food_multiplier = processing_bonus)

/obj/item/stack/LateInitialize()
	merge_with_loc()

/obj/item/stack/Destroy()
	mats_per_unit = null
	if(source)
		LAZYREMOVE(source.linked_modules, src)
		source = null
	return ..()

/obj/item/stack/update_name(updates)
	. = ..()
	maptext = (ismob(loc) || loc?.atom_storage) ? MAPTEXT("<font color='white'>[get_amount()]</font>") : ""

/obj/item/stack/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if((!throwing || throwing.target_turf == loc) && old_loc != loc && (flags_1 & INITIALIZED_1))
		merge_with_loc(merge_into_ourselves = !isnull(pulledby))
	if(ismob(loc) || ismob(old_loc) || loc?.atom_storage || old_loc?.atom_storage)
		update_appearance(UPDATE_NAME)

///Called to lazily update the materials of the item whenever the used or if more is added
/obj/item/stack/proc/update_custom_materials()
	if(length(mats_per_unit))
		set_custom_materials(mats_per_unit, amount)

/obj/item/stack/proc/find_other_stack(list/already_found, merge_into_ourselves = FALSE)
	if(QDELETED(src) || isnull(loc))
		return
	for(var/obj/item/stack/item_stack in loc)
		if(item_stack == src || QDELING(item_stack) || (item_stack.amount >= item_stack.max_amount))
			continue
		if(!(item_stack.flags_1 & INITIALIZED_1))
			continue
		var/stack_ref = REF(item_stack)
		if(already_found[stack_ref])
			continue
		if(merge_into_ourselves ? item_stack.can_merge(src) : can_merge(item_stack))
			already_found[stack_ref] = TRUE
			return item_stack

/// Tries to merge the stack with everything on the same tile.
/obj/item/stack/proc/merge_with_loc(merge_into_ourselves = FALSE)
	var/list/already_found = list() // change to alist whenever dreamchecker and such finally supports that
	var/obj/item/stack/other_stack = find_other_stack(already_found, merge_into_ourselves)
	var/sanity = max_amount // just in case
	while(other_stack && sanity > 0)
		sanity--
		if(!merge_into_ourselves)
			if(merge(other_stack))
				return FALSE
		else if (other_stack.merge(src) && !QDELETED(other_stack))
			return FALSE
		other_stack = find_other_stack(already_found, TRUE)
	return TRUE

/obj/item/stack/apply_material_effects(list/materials)
	. = ..()
	if(amount)
		mats_per_unit = SSmaterials.get_material_set_cache(materials, 1/amount)

/obj/item/stack/blend_requirements(atom/movable/grinder, mob/living/user)
	if(!is_cyborg)
		return TRUE
	if (user)
		to_chat(user, span_warning("[src] is too integrated into your chassis and can't be ground up!"))
	return FALSE

/obj/item/stack/grind_atom(datum/reagents/target_holder, mob/user)
	var/current_amount = get_amount()
	if(current_amount <= 0 || QDELETED(src)) //just to get rid of this 0 amount/deleted stack we return success
		return TRUE

	var/list/grind_reagents = grind_results()

	if(reagents)
		reagents.trans_to(target_holder, reagents.total_volume, transferred_by = user)
	var/available_volume = target_holder.maximum_volume - target_holder.total_volume

	//compute total volume of reagents that will be occupied by grind_results
	var/total_volume = 0
	for(var/reagent in grind_reagents)
		total_volume += grind_reagents[reagent]

	//compute number of pieces(or sheets) from available_volume
	var/available_amount = ceil(current_amount * min(1, available_volume / total_volume))
	if(available_amount <= 0)
		return FALSE

	//Now transfer the grind results scaled by available_amount
	for(var/reagent in grind_reagents)
		grind_reagents[reagent] *= available_amount
	target_holder.add_reagent_list(grind_reagents)

	/**
	 * use available_amount of sheets/pieces, return TRUE only if all sheets/pieces of this stack were used
	 * we don't delete this stack when it reaches 0 because we expect the all in one grinder, etc to delete
	 * this stack if grinding was successful
	 */
	use(available_amount, check = FALSE)
	return available_amount == current_amount

/obj/item/stack/proc/get_main_recipes()
	RETURN_TYPE(/list)
	SHOULD_CALL_PARENT(TRUE)

	return list() //empty list

/obj/item/stack/proc/update_weight()
	update_weight_class(get_weight_from_size(amount))

/obj/item/stack/proc/get_weight_from_size(stack_amount)
	if(stack_amount <= (max_amount * (1/3)))
		return clamp(full_w_class - 2, WEIGHT_CLASS_TINY, full_w_class)
	if(stack_amount <= (max_amount * (2/3)))
		return clamp(full_w_class - 1, WEIGHT_CLASS_TINY, full_w_class)
	return full_w_class

/obj/item/stack/update_icon_state()
	if(novariants)
		return ..()
	if(amount <= (max_amount * (1/3)))
		icon_state = post_init_icon_state || initial(icon_state)
		return ..()
	if (amount <= (max_amount * (2/3)))
		icon_state = "[post_init_icon_state || initial(icon_state)]_2"
		return ..()
	icon_state = "[post_init_icon_state || initial(icon_state)]_3"
	return ..()

/obj/item/stack/examine(mob/user)
	. = ..()
	if(is_cyborg)
		return
	if(singular_name)
		if(get_amount()>1)
			. += "There are [get_amount()] [singular_name]\s in the stack."
		else
			. += "There is [get_amount()] [singular_name] in the stack."
	else if(get_amount()>1)
		. += "There are [get_amount()] in the stack."
	else
		. += "There is [get_amount()] in the stack."
	. += span_notice("<b>Right-click</b> with an empty hand to take a custom amount.")

/obj/item/stack/proc/get_amount()
	if(is_cyborg)
		. = round(source?.energy / cost)
	else
		. = (amount)

/// Gets the table type we make, accounting for potential exceptions.
/obj/item/stack/proc/get_table_type()
	if(ispath(table_type, /obj/structure/table/greyscale) && isnull(material_type))
		return // This table type breaks without a material type.
	return table_type

/**
 * Builds all recipes in a given recipe list and returns an association list containing them
 *
 * Arguments:
 * * recipe_to_iterate - The list of recipes we are using to build recipes
 */
/obj/item/stack/proc/recursively_build_recipes(list/recipe_to_iterate)
	var/list/L = list()
	for(var/recipe in recipe_to_iterate)
		if(istype(recipe, /datum/stack_recipe_list))
			var/datum/stack_recipe_list/R = recipe
			L["[R.title]"] = recursively_build_recipes(R.recipes)
		if(istype(recipe, /datum/stack_recipe))
			var/datum/stack_recipe/R = recipe
			L["[R.title]"] = build_recipe(R)
	return L

/**
 * Returns a list of properties of a given recipe
 *
 * Arguments:
 * * R - The stack recipe we are using to get a list of properties
 */
/obj/item/stack/proc/build_recipe(datum/stack_recipe/R)
	var/list/data = list()
	var/obj/result = R.result_type

	data["ref"] = text_ref(R)
	data["req_amount"] = R.req_amount
	data["res_amount"] = R.res_amount
	data["max_res_amount"] = R.max_res_amount
	data["icon"] = result.icon
	data["icon_state"] = result.icon_state

	// DmIcon cannot paint images. So, if we have grayscale sprite, we need ready base64 image.
	if(R.result_image)
		data["image"] = R.result_image

	return data

/**
 * Checks if the recipe is valid to be used
 *
 * Arguments:
 * * R - The stack recipe we are checking if it is valid
 * * recipe_list - The list of recipes we are using to check the given recipe
 */
/obj/item/stack/proc/is_valid_recipe(datum/stack_recipe/R, list/recipe_list)
	for(var/S in recipe_list)
		if(S == R)
			return TRUE
		if(istype(S, /datum/stack_recipe_list))
			var/datum/stack_recipe_list/L = S
			if(is_valid_recipe(R, L.recipes))
				return TRUE
	return FALSE

/obj/item/stack/interact(mob/user)
	if(use_radial)
		show_construction_radial(user)
	else
		ui_interact(user)

/obj/item/stack/ui_state(mob/user)
	return GLOB.hands_state

/obj/item/stack/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "StackCrafting", name)
		ui.open()

/obj/item/stack/ui_data(mob/user)
	var/list/data = list()
	data["amount"] = get_amount()
	return data

/obj/item/stack/ui_static_data(mob/user)
	var/list/data = list()
	data["recipes"] = recursively_build_recipes(recipes)
	return data

/obj/item/stack/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("make")
			var/datum/stack_recipe/recipe = locate(params["ref"])
			var/multiplier = text2num(params["multiplier"])

			return make_item(usr, recipe, multiplier)

/// The key / title for a radial option that shows the entire list of buildables (uses the old menu)
#define FULL_LIST "view full list"

/// Shows a radial consisting of every radial recipe we have in our list.
/obj/item/stack/proc/show_construction_radial(mob/builder)
	var/list/options = list()
	var/list/titles_to_recipes = list()

	for(var/datum/stack_recipe/radial/recipe in recipes)
		var/datum/radial_menu_choice/option = new()
		option.image = image(
			icon = initial(recipe.result_type.icon),
			icon_state = initial(recipe.result_type.icon_state),
		)

		if(recipe.desc)
			option.info = recipe.desc

		options[recipe.title] = option
		titles_to_recipes[recipe.title] = recipe

	// After everything's been added to the radial, add an option
	// that lets the user see the whole list of buildables
	options[FULL_LIST] = image(
		icon = 'icons/hud/radial.dmi',
		icon_state = "radial_full_list",
	)

	var/selection = show_radial_menu(
		user = builder,
		anchor = builder,
		choices = options,
		custom_check = CALLBACK(src, PROC_REF(radial_check), builder),
		radius = radial_radius,
		tooltips = TRUE,
	)

	if(!selection)
		return
	// Run normal UI interact if we wanna see the full list
	if(selection == FULL_LIST)
		ui_interact(builder)
		return

	// Otherwise go straight to building
	var/datum/stack_recipe/picked_recipe = titles_to_recipes[selection]
	if(!istype(picked_recipe))
		return

	make_item(builder, picked_recipe, 1)

/// Used as a callback for radial building.
/obj/item/stack/proc/radial_check(mob/builder)
	if(QDELETED(builder) || QDELETED(src))
		return FALSE
	if(builder.incapacitated)
		return FALSE
	if(!builder.is_holding(src))
		return FALSE
	return TRUE

#undef FULL_LIST

/// Makes the item with the given recipe.
/obj/item/stack/proc/make_item(mob/builder, datum/stack_recipe/recipe, multiplier = 1)
	if(get_amount() < 1 && !is_cyborg) //sanity check as this shouldn't happen
		qdel(src)
		return
	if(!is_valid_recipe(recipe, recipes)) //href exploit protection
		return
	if(!multiplier || multiplier < 1 || !IS_FINITE(multiplier)) //href exploit protection
		stack_trace("Invalid multiplier value in stack creation [multiplier], [usr] is likely attempting an exploit")
		return
	if(!building_checks(builder, recipe, multiplier))
		return
	if(recipe.time)
		var/adjusted_time = 0
		builder.balloon_alert(builder, "building...")
		builder.visible_message(
			span_notice("[builder] starts building \a [recipe.title]."),
			span_notice("You start building \a [recipe.title]..."),
		)
		if(HAS_TRAIT(builder, recipe.trait_booster))
			adjusted_time = (recipe.time * recipe.trait_modifier)
		else
			adjusted_time = recipe.time
		if(!do_after(builder, adjusted_time, target = builder))
			builder.balloon_alert(builder, "interrupted!")
			return
		if(!building_checks(builder, recipe, multiplier))
			return

	var/atom/created
	if(recipe.max_res_amount > 1) // Is it a stack?
		created = new recipe.result_type(builder.drop_location(), recipe.res_amount * multiplier)
		builder.balloon_alert(builder, "built items")

	else if(ispath(recipe.result_type, /turf))
		var/turf/covered_turf = builder.drop_location()
		if(!isturf(covered_turf))
			return
		created = covered_turf.place_on_top(recipe.result_type, flags = CHANGETURF_INHERIT_AIR)
		builder.balloon_alert(builder, "placed [ispath(recipe.result_type, /turf/open) ? "floor" : "wall"]")

	else
		created = new recipe.result_type(builder.drop_location())
		builder.balloon_alert(builder, "built item")

	// split the material and use it for the craft
	var/obj/item/stack/used_stack = split_stack(recipe.req_amount * multiplier)
	if(ismovable(created))
		created.setDir(builder.dir)
	created.on_craft_completion(list(used_stack), null, builder)

	builder.investigate_log("crafted [recipe.title]", INVESTIGATE_CRAFTING)

	// Apply mat datums
	if(LAZYLEN(used_stack.mats_per_unit) && !(recipe.crafting_flags & CRAFT_NO_MATERIALS))
		var/list/result_mats = used_stack.mats_per_unit.Copy()
		for(var/mat in recipe.removed_mats)
			var/to_remove = recipe.removed_mats[mat]
			var/datum/material/ref_mat = locate(mat) in result_mats
			if(!ref_mat)
				continue
			if(result_mats[ref_mat] < to_remove)
				result_mats -= ref_mat
			else
				result_mats[ref_mat] -= to_remove

		if(isstack(created))
			var/obj/item/stack/crafted_stack = created
			if(crafted_stack.amount) // If our stack's been emptied, it means another stack's already eaten it, and that stack'll deal with materials
				if(recipe.res_amount > 0 && recipe.req_amount != recipe.res_amount)
					var/scale = recipe.req_amount / recipe.res_amount
					for(var/mat in result_mats)
						result_mats[mat] *= scale
				crafted_stack.mats_per_unit = SSmaterials.get_material_set_cache(result_mats)
				crafted_stack.update_custom_materials()
		else
			created.set_custom_materials(result_mats, recipe.req_amount * multiplier)

	qdel(used_stack) //you've outlived your purpose

	// We could be qdeleted - like if it's a stack and has already been merged
	if(QDELETED(created))
		return TRUE

	// Add fingerprints first, otherwise created might already be deleted because of stack merging
	created.add_fingerprint(builder)
	if(isitem(created))
		builder.put_in_hands(created)

	//BubbleWrap - so newly formed boxes are empty
	if(istype(created, /obj/item/storage))
		for (var/obj/item/thing in created)
			qdel(thing)
	//BubbleWrap END

	return TRUE

/obj/item/stack/vv_edit_var(vname, vval)
	if(vname == NAMEOF(src, amount))
		add(clamp(vval, 1-amount, max_amount - amount)) //there must always be one.
		return TRUE
	else if(vname == NAMEOF(src, max_amount))
		max_amount = max(vval, 1)
		add((max_amount < amount) ? (max_amount - amount) : 0) //update icon, weight, ect
		return TRUE
	return ..()

/// Checks if we can build here, validly.
/obj/item/stack/proc/building_checks(mob/builder, datum/stack_recipe/recipe, multiplier)
	if (get_amount() < recipe.req_amount * multiplier)
		builder.balloon_alert(builder, "not enough material!")
		return FALSE
	var/turf/dest_turf = get_turf(builder)

	if((recipe.crafting_flags & CRAFT_ONE_PER_TURF) && (locate(recipe.result_type) in dest_turf))
		builder.balloon_alert(builder, "already one here!")
		return FALSE

	if(recipe.crafting_flags & CRAFT_CHECK_DIRECTION)
		if(!valid_build_direction(dest_turf, builder.dir, is_fulltile = (recipe.crafting_flags & CRAFT_IS_FULLTILE)))
			builder.balloon_alert(builder, "won't fit here!")
			return FALSE

	if(recipe.crafting_flags & CRAFT_ON_SOLID_GROUND)
		if(isclosedturf(dest_turf))
			builder.balloon_alert(builder, "cannot be made on a wall!")
			return FALSE

		if(is_type_in_typecache(dest_turf, GLOB.turfs_without_ground))
			if(!locate(/obj/structure/thermoplastic) in dest_turf) // for tram construction
				builder.balloon_alert(builder, "must be made on solid ground!")
				return FALSE

	if(recipe.crafting_flags & CRAFT_CHECK_DENSITY)
		for(var/obj/object in dest_turf)
			if(object.density && !(object.obj_flags & IGNORE_DENSITY) || object.obj_flags & BLOCKS_CONSTRUCTION)
				builder.balloon_alert(builder, "something is in the way!")
				return FALSE

	if(recipe.placement_checks & STACK_CHECK_CARDINALS)
		var/turf/nearby_turf
		for(var/direction in GLOB.cardinals)
			nearby_turf = get_step(dest_turf, direction)
			if(locate(recipe.result_type) in nearby_turf)
				to_chat(builder, span_warning("\The [recipe.title] must not be built directly adjacent to another!"))
				builder.balloon_alert(builder, "can't be adjacent to another!")
				return FALSE

	if(recipe.placement_checks & STACK_CHECK_ADJACENT)
		if(locate(recipe.result_type) in range(1, dest_turf))
			builder.balloon_alert(builder, "can't be near another!")
			return FALSE

	if(recipe.placement_checks & STACK_CHECK_TRAM_FORBIDDEN)
		if(locate(/obj/structure/transport/linear/tram) in dest_turf || locate(/obj/structure/thermoplastic) in dest_turf)
			builder.balloon_alert(builder, "can't be on tram!")
			return FALSE

	if(recipe.placement_checks & STACK_CHECK_TRAM_EXCLUSIVE)
		if(!locate(/obj/structure/transport/linear/tram) in dest_turf)
			builder.balloon_alert(builder, "must be made on a tram!")
			return FALSE

	return TRUE

/obj/item/stack/use(used, transfer = FALSE, check = TRUE) // return 0 = borked; return 1 = had enough
	if(isnan(used) || !isnum(used))
		stack_trace("Using a NaN / invalid amount of [src] ([type])!")
		return FALSE
	if(check && is_zero_amount(delete_if_zero = TRUE))
		return FALSE
	if(is_cyborg)
		if(source.use_charge(used * cost))
			//this will include us
			for(var/obj/item/stack/modules as anything in source.linked_modules)
				modules.update_appearance(UPDATE_NAME)
			return TRUE
		return FALSE
	if (amount < used)
		return FALSE
	amount -= used
	if(!is_zero_amount(delete_if_zero = check))
		update_custom_materials()
		update_appearance()
		update_weight()
	return TRUE

/obj/item/stack/tool_use_check(mob/living/user, amount, heat_required)
	if(get_amount() < amount)
		// general balloon alert that says they don't have enough
		user.balloon_alert(user, "not enough material!")
		// then a more specific message about how much they need and what they need specifically
		if(singular_name)
			if(amount > 1)
				to_chat(user, span_warning("You need at least [amount] [singular_name]\s to do this!"))
			else
				to_chat(user, span_warning("You need at least [amount] [singular_name] to do this!"))
		else
			to_chat(user, span_warning("You need at least [amount] to do this!"))

		return FALSE

	return TRUE

/**
 * Returns TRUE if the item stack is the equivalent of a 0 amount item.
 *
 * Also deletes the item if delete_if_zero is TRUE and the stack does not have
 * is_cyborg set to true.
 */
/obj/item/stack/proc/is_zero_amount(delete_if_zero = TRUE)
	if(isnan(amount))
		stack_trace("[src] ([type]) amount is NaN!")
		return TRUE
	if(is_cyborg)
		return source.energy < cost
	if(amount < 1)
		if(delete_if_zero)
			qdel(src)
		return TRUE
	return FALSE

/** Adds some number of units to this stack.
 *
 * Arguments:
 * - _amount: The number of units to add to this stack.
 */
/obj/item/stack/proc/add(_amount)
	if(isnan(_amount) || !isnum(_amount))
		stack_trace("Adding a NaN / invalid amount to [src] ([type])]!")
		return

	if(is_cyborg)
		source.add_charge(_amount * cost)
	else
		amount += _amount
	update_custom_materials()
	update_appearance()
	update_weight()

/** Checks whether this stack can merge itself into another stack.
 *
 * Arguments:
 * - [check][/obj/item/stack]: The stack to check for mergeability.
 * - [inhand][boolean]: Whether or not the stack to check should act like it's in a mob's hand.
 */
/obj/item/stack/proc/can_merge(obj/item/stack/check, inhand = FALSE)
	// We don't only use istype here, since that will match subtypes, and stack things that shouldn't stack
	if(!istype(check, merge_type) || check.merge_type != merge_type)
		return FALSE
	if(mats_per_unit ~! check.mats_per_unit) // ~! in case of lists this operator checks only keys, but not values
		return FALSE
	if(is_cyborg) // No merging cyborg stacks into other stacks
		return FALSE
	if(ismob(loc) && !inhand && !HAS_TRAIT(loc, TRAIT_MOB_MERGE_STACKS)) // no merging with items that are on the mob
		return FALSE
	if(istype(loc, /obj/machinery)) // no merging items in machines that aren't both in componentparts
		var/obj/machinery/machine = loc
		if(!(src in machine.component_parts) || !(check in machine.component_parts))
			return FALSE
	if(SEND_SIGNAL(src, COMSIG_STACK_CAN_MERGE, check, inhand) & CANCEL_STACK_MERGE)
		return FALSE
	return TRUE

/**
 * Merges as much of src into target_stack as possible. If present, the limit arg overrides target_stack.max_amount for transfer.
 *
 * This calls use() without check = FALSE, preventing the item from qdeling itself if it reaches 0 stack size.
 *
 * As a result, this proc can leave behind a 0 amount stack.
 */
/obj/item/stack/proc/merge_without_del(obj/item/stack/target_stack, limit)
	// Cover edge cases where multiple stacks are being merged together and haven't been deleted properly.
	// Also cover edge case where a stack is being merged into itself, which is supposedly possible.
	if(QDELETED(target_stack))
		CRASH("Stack merge attempted on qdeleted target stack.")
	if(QDELETED(src))
		CRASH("Stack merge attempted on qdeleted source stack.")
	if(target_stack == src)
		CRASH("Stack attempted to merge into itself.")

	var/transfer = get_amount()
	if(target_stack.is_cyborg)
		transfer = min(transfer, round((target_stack.source.max_energy - target_stack.source.energy) / target_stack.cost))
	else
		transfer = min(transfer, (limit ? limit : target_stack.max_amount) - target_stack.amount)
		// Ensure that we're not bloating the target stack to the point where it falls out of storage
		if(target_stack.loc?.atom_storage)
			var/datum/storage/target_storage = target_stack.loc?.atom_storage
			var/cur_size = target_stack.w_class
			var/new_size = target_stack.get_weight_from_size(target_stack.amount + transfer)
			var/real_new_size = new_size
			var/real_cur_size = cur_size

			// Ensure that we don't end up with two mergeable stacks if our own size gets reduced enough from the merge and we share the space
			if (!is_cyborg && loc == target_stack.loc)
				real_cur_size += w_class
				if (amount > transfer)
					real_new_size += get_weight_from_size(amount - transfer)

			// If total size changed, check for overflows
			if(new_size > cur_size)
				var/size_limit = max(new_size - target_storage.max_specific_storage, target_storage.get_total_weight() + real_new_size - real_cur_size - target_storage.max_total_storage)
				// If we're over the stack limit the storage container can support, reduce the transferred amount
				// to the nearest size threshold, then by a third of the target stack per excess size
				if(size_limit > 0)
					var/to_threshold = FLOOR(target_stack.amount + transfer, floor(target_stack.max_amount / 3))
					transfer = clamp(to_threshold - floor(target_stack.max_amount / 3) * (size_limit - 1) - target_stack.amount, 0, transfer)

	if(!transfer)
		return

	if(pulledby && is_zero_amount(delete_if_zero = FALSE))
		// Annoyingly this makes dreamchecker throw a hissy fit. Might cause bugs, who knows really
		INVOKE_ASYNC(pulledby, TYPE_PROC_REF(/atom/movable, start_pulling), target_stack)

	target_stack.copy_evidences(src)
	use(transfer, transfer = TRUE, check = FALSE)
	target_stack.add(transfer)
	if(target_stack.mats_per_unit != mats_per_unit) // We get the average value of mats_per_unit between two stacks getting merged
		var/list/temp_mats_list = list() // mats_per_unit is passed by ref into this coil, and that same ref is used in other places. If we didn't make a new list here we'd end up contaminating those other places, which leads to batshit behavior
		for(var/mat_type in target_stack.mats_per_unit)
			temp_mats_list[mat_type] = (target_stack.mats_per_unit[mat_type] * (target_stack.amount - transfer) + mats_per_unit[mat_type] * transfer) / target_stack.amount
		target_stack.mats_per_unit = temp_mats_list
	return transfer

/**
 * Merges as much of src into target_stack as possible. If present, the limit arg overrides target_stack.max_amount for transfer.
 *
 * This proc deletes src if the remaining amount after the transfer is 0.
 */
/obj/item/stack/proc/merge(obj/item/stack/target_stack, limit)
	. = merge_without_del(target_stack, limit)
	is_zero_amount(delete_if_zero = TRUE)

/obj/item/stack/hitby(atom/movable/hitting, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	if(can_merge(hitting, inhand = TRUE))
		merge(hitting)
	. = ..()

//ATTACK HAND IGNORING PARENT RETURN VALUE
/obj/item/stack/attack_hand(mob/user, list/modifiers)
	if(user.get_inactive_held_item() == src)
		if(is_zero_amount(delete_if_zero = TRUE))
			return
		return split_n_take(user, 1)
	else
		. = ..()

/obj/item/stack/attack_hand_secondary(mob/user, modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return

	if(is_cyborg || !user.can_perform_action(src, NEED_DEXTERITY))
		return SECONDARY_ATTACK_CONTINUE_CHAIN
	if(is_zero_amount(delete_if_zero = TRUE))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	var/max = get_amount()
	var/stackmaterial = tgui_input_number(user, "How many sheets do you wish to take out of this stack?", "Stack Split", max_value = max)
	if(isnan(stackmaterial) || !isnum(stackmaterial) || stackmaterial <= 0 || QDELETED(user) || QDELETED(src) || !usr.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	split_n_take(user, stackmaterial)
	to_chat(user, span_notice("You take [stackmaterial] sheets out of the stack."))
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/** Splits the stack into two stacks, returns the new stack.
 *
 * Arguments:
 * - amount: The number of units to split from this stack.
 */
/obj/item/stack/proc/split_stack(amount)
	if(!use(amount, TRUE, FALSE))
		return null
	var/obj/item/stack/new_stack = new type(null, amount, FALSE, mats_per_unit)
	new_stack.copy_evidences(src)
	loc.atom_storage?.refresh_views()
	is_zero_amount(delete_if_zero = TRUE)
	return new_stack

/**
 * Splits amount items from stack, attempts to place new stack in user's hands.
 * Returns the new stack.
 * Arguments:
 * * [user][/mob] - Mob performing the split, non-nullable
 * * amount - Number of units to split from this stack
 */
/obj/item/stack/proc/split_n_take(mob/user, amount)
	if(!user)
		return null
	add_fingerprint(user)
	var/obj/item/stack/new_stack = split_stack(amount)
	if(isnull(new_stack))
		return null
	new_stack.add_fingerprint(user)
	user.put_in_hands(new_stack, merge_stacks = FALSE)
	return new_stack

/obj/item/stack/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!can_merge(tool, inhand = TRUE))
		return NONE
	var/obj/item/stack/overtaking_stack = tool
	if(!merge(overtaking_stack))
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("Your [overtaking_stack.name] stack now contains [overtaking_stack.get_amount()] [overtaking_stack.singular_name]\s."))
	return ITEM_INTERACT_SUCCESS

/obj/item/stack/proc/copy_evidences(obj/item/stack/from)
	add_blood_DNA(GET_ATOM_BLOOD_DNA(from))
	add_fingerprint_list(GET_ATOM_FINGERPRINTS(from))
	add_hiddenprint_list(GET_ATOM_HIDDENPRINTS(from))
	fingerprintslast = from.fingerprintslast
	//TODO bloody overlay
