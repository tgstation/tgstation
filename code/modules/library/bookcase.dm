#define BOOKCASE_UNANCHORED 0
#define BOOKCASE_ANCHORED 1
#define BOOKCASE_FINISHED 2

/obj/structure/bookcase
	name = "bookcase"
	icon = 'icons/obj/service/library.dmi'
	icon_state = "bookempty"
	desc = "A great place for storing knowledge."
	anchored = FALSE
	density = TRUE
	opacity = FALSE
	resistance_flags = FLAMMABLE
	max_integrity = 200
	armor_type = /datum/armor/structure_bookcase
	custom_materials = list(/datum/material/wood = SHEET_MATERIAL_AMOUNT * 4)
	var/state = BOOKCASE_UNANCHORED
	/// When enabled, books_to_load number of random books will be generated for this bookcase
	var/load_random_books = FALSE
	/// The category of books to pick from when populating random books.
	var/random_category = BOOK_CATEGORY_RANDOM
	/// Probability that a category will be changed to random regardless of what it was set to.
	var/category_prob = 25
	/// How many random books to generate.
	var/books_to_load = 0

/datum/armor/structure_bookcase
	fire = 50

/obj/structure/bookcase/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/leanable)
	obj_flags |= UNIQUE_RENAME | RENAME_NO_DESC
	if(!mapload || QDELETED(src))
		return
	// Only mapload from here on
	set_anchored(TRUE)
	state = BOOKCASE_FINISHED
	for(var/obj/item/I in loc)
		if(!isbook(I))
			continue
		I.forceMove(src)
	update_appearance()

	if(SSlibrary.initialized)
		INVOKE_ASYNC(src, PROC_REF(load_shelf))
	else
		SSlibrary.shelves_to_load += src

///proc for doing things after a bookcase is randomly populated
/obj/structure/bookcase/proc/after_random_load()
	return

///Loads the shelf, both by allowing it to generate random items, and by adding its contents to a list used by library machines
/obj/structure/bookcase/proc/load_shelf()
	//Loads a random selection of books in from the db, adds a copy of their info to a global list
	//To send to library consoles as a starting inventory
	if(load_random_books)
		var/randomizing_categories = prob(category_prob) || random_category == BOOK_CATEGORY_RANDOM
		// We only need to run this special logic if we're randomizing a non-adult bookshelf
		if(randomizing_categories && random_category != BOOK_CATEGORY_ADULT)
			// Category is manually randomized rather than using BOOK_CATEGORY_RANDOM
			// So we can exclude adult books in non-adult bookshelves
			// And also weight the prime category more heavily
			var/list/category_pool = list(
				BOOK_CATEGORY_FICTION,
				BOOK_CATEGORY_NONFICTION,
				BOOK_CATEGORY_REFERENCE,
				BOOK_CATEGORY_RELIGION,
			)
			if(random_category != BOOK_CATEGORY_RANDOM)
				category_pool += random_category
			var/sub_books_to_load = books_to_load
			while(sub_books_to_load > 0 && length(category_pool) > 0)
				var/cat_amount = min(rand(1, 2), sub_books_to_load)
				sub_books_to_load -= cat_amount
				create_random_books(amount = cat_amount, location = src, category = pick_n_take(category_pool))
		// Otherwise we can just let the proc handle everything, it will even do randomization for us
		else
			create_random_books(amount = books_to_load, location = src, category = randomizing_categories ? BOOK_CATEGORY_RANDOM : random_category)

		after_random_load()
		update_appearance() //Make sure you look proper

	var/area/our_area = get_area(src)
	var/area_type = our_area.type //Save me from the dark

	if(!SSlibrary.books_by_area[area_type])
		SSlibrary.books_by_area[area_type] = list()

	//Time to populate that list
	var/list/books_in_area = SSlibrary.books_by_area[area_type]
	for(var/obj/item/book/book in contents)
		var/datum/book_info/info = book.book_data
		books_in_area += info.return_copy()

/obj/structure/bookcase/examine(mob/user)
	. = ..()
	if(!anchored)
		. += span_notice("The <i>bolts</i> on the bottom are unsecured.")
	else
		. += span_notice("It's secured in place with <b>bolts</b>.")
	switch(state)
		if(BOOKCASE_UNANCHORED)
			. += span_notice("There's a <b>small crack</b> visible on the back panel.")
		if(BOOKCASE_ANCHORED)
			. += span_notice("There's space inside for a <i>wooden</i> shelf.")
		if(BOOKCASE_FINISHED)
			. += span_notice("There's a <b>small crack</b> visible on the shelf.")

/obj/structure/bookcase/set_anchored(anchorvalue)
	. = ..()
	if(isnull(.))
		return
	state = anchorvalue
	if(!anchorvalue) //in case we were vareditted or uprooted by a hostile mob, ensure we drop all our books instead of having them disappear till we're rebuild.
		var/atom/Tsec = drop_location()
		for(var/obj/I in contents)
			if(!isbook(I))
				continue
			I.forceMove(Tsec)
	update_appearance()

/obj/structure/bookcase/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(state == BOOKCASE_ANCHORED)
		if(!istype(tool, /obj/item/stack/sheet/mineral/wood))
			return NONE
		var/obj/item/stack/sheet/mineral/wood/planks = tool
		if(planks.get_amount() < 2)
			balloon_alert(user, "not enough wood")
			return ITEM_INTERACT_BLOCKING

		planks.use(2)
		balloon_alert(user, "shelf added")
		state = BOOKCASE_FINISHED
		update_appearance()
		return ITEM_INTERACT_SUCCESS

	if(state != BOOKCASE_FINISHED)
		return NONE

	if(isbook(tool))
		if(!user.transferItemToLoc(tool, src))
			return NONE

		update_appearance()
		return ITEM_INTERACT_SUCCESS

	if(atom_storage)
		var/found_anything = FALSE
		for(var/obj/item/T in tool.contents)
			if(istype(T, /obj/item/book) || istype(T, /obj/item/spellbook))
				atom_storage.attempt_remove(T, src)
				found_anything = TRUE

		if (!found_anything)
			return ITEM_INTERACT_BLOCKING

		balloon_alert(user, "emptied into [src]")
		update_appearance()
		return ITEM_INTERACT_SUCCESS

	return NONE

/obj/structure/bookcase/crowbar_act(mob/living/user, obj/item/tool)
	switch(state)
		if(BOOKCASE_UNANCHORED)
			if(!tool.use_tool(src, user, 2 SECONDS, volume = 50))
				return ITEM_INTERACT_BLOCKING

			user.balloon_alert(user, "pried apart")
			deconstruct(TRUE)
			return ITEM_INTERACT_SUCCESS

		if(BOOKCASE_FINISHED)
			if(length(contents))
				balloon_alert(user, "remove the books first")
				return ITEM_INTERACT_BLOCKING

			tool.play_tool_sound(src, 100)
			balloon_alert(user, "pried the shelf out")
			new /obj/item/stack/sheet/mineral/wood(drop_location(), 2)
			state = BOOKCASE_ANCHORED
			update_appearance()
			return ITEM_INTERACT_SUCCESS

	return NONE

/obj/structure/bookcase/wrench_act(mob/living/user, obj/item/tool)
	switch(state)
		if(BOOKCASE_UNANCHORED)
			if(!tool.use_tool(src, user, 2 SECONDS, volume = 50))
				return ITEM_INTERACT_BLOCKING

			balloon_alert(user, "wrenched in place")
			set_anchored(TRUE)
			return ITEM_INTERACT_SUCCESS

		if(BOOKCASE_ANCHORED)
			tool.play_tool_sound(src, 100)
			balloon_alert(user, "unwrenched the frame")
			set_anchored(FALSE)
			return ITEM_INTERACT_SUCCESS

	return NONE

/obj/structure/bookcase/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!istype(user))
		return
	if(!length(contents))
		return
	var/obj/item/book/choice = tgui_input_list(user, "Book to remove from the shelf", "Remove Book", sort_names(contents.Copy()))
	if(isnull(choice))
		return
	if(!(user.mobility_flags & MOBILITY_USE) || IS_UNCONSCIOUS_OR_CRIT(user) || HAS_TRAIT(user, TRAIT_HANDS_BLOCKED) || !in_range(loc, user))
		return
	if(ishuman(user))
		if(!user.get_active_held_item())
			user.put_in_hands(choice)
	else
		choice.forceMove(drop_location())
	update_appearance()

/obj/structure/bookcase/atom_deconstruct(disassembled = TRUE)
	var/atom/Tsec = drop_location()
	new /obj/item/stack/sheet/mineral/wood(Tsec, 4)
	for(var/obj/item/I in contents)
		if(!isbook(I)) //Wake me up inside
			continue
		I.forceMove(Tsec)

/obj/structure/bookcase/update_icon_state()
	if(state == BOOKCASE_UNANCHORED || state == BOOKCASE_ANCHORED)
		icon_state = "bookempty"
		return ..()
	var/amount = length(contents)
	icon_state = "book-[clamp(amount, 0, 5)]"
	return ..()

/obj/structure/bookcase/nameformat(input, user)
	return "bookcase[input? " ([input])" : null]"

/obj/structure/bookcase/manuals/engineering
	name = "engineering manuals bookcase"

/obj/structure/bookcase/manuals/engineering/Initialize(mapload)
	. = ..()
	new /obj/item/book/manual/wiki/engineering_construction(src)
	new /obj/item/book/manual/wiki/engineering_hacking(src)
	new /obj/item/book/manual/wiki/engineering_guide(src)
	new /obj/item/book/manual/wiki/robotics_cyborgs(src)
	update_appearance()

/obj/structure/bookcase/manuals/research_and_development
	name = "\improper R&D manuals bookcase"

/obj/structure/bookcase/manuals/research_and_development/Initialize(mapload)
	. = ..()
	new /obj/item/book/manual/wiki/research_and_development(src)
	update_appearance()

#undef BOOKCASE_UNANCHORED
#undef BOOKCASE_ANCHORED
#undef BOOKCASE_FINISHED
