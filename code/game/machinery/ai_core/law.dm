#define MODULE_UNSECURED 0
#define MODULE_SCREWED 1
#define MODULE_WELDED 2

/// Formats a module name for display
#define MODULE_NAME(all_modules, named_module) (all_modules[named_module] == MODULE_WELDED ? "unidentified welded module" : (named_module?.name || "Empty"))

/datum/armor/obj_machinery/law_rack
	melee = 50
	bullet = 30
	laser = 30
	bomb = 50
	fire = 100
	acid = 100

/datum/armor/obj_machinery/law_rack/portable
	melee = 30
	bullet = 10
	laser = 10

/obj/machinery/ai_law_rack
	name = "module rack"
	desc = "A module rack. This one just holds modules, it doesn't do anything with it."
	icon = 'icons/obj/machines/law_rack.dmi'
	icon_state = "law_rack"
	density = TRUE
	armor_type = /datum/armor/obj_machinery/law_rack
	max_integrity = 300
	damage_deflection = 12
	appearance_flags = parent_type::appearance_flags | KEEP_TOGETHER
	interaction_flags_machine = INTERACT_MACHINE_OFFLINE
	anchored = FALSE
	drag_slowdown = 1

	/// How many slots for laws
	var/law_slots = 5
	/// Visually, how many slots can we show
	var/max_slot_overlays = 5
	/// Pixel_z offset of the first slot (the topmost)
	var/first_slot_offset = 18
	/// Assoc list of modules insalled in the rack to how secure they are
	/// First slot is always reserved for core modules
	VAR_FINAL/list/obj/item/ai_module/ai_modules

	/// If we are double secured to the floor
	var/secured = FALSE

	/// Cooldown between allowing refreshes via ui
	COOLDOWN_DECLARE(refresh_cooldown)

/obj/machinery/ai_law_rack/Initialize(mapload)
	. = ..()
	ai_modules = new /list(law_slots)
	update_appearance()
	if(!mapload)
		log_silicon("\A [name] was created at [loc_name(src)].")
		message_admins("\A [name] was created at [ADMIN_VERBOSEJMP(src)].")
	register_context()

/obj/machinery/ai_law_rack/Destroy()
	ai_modules = null
	return ..()

/obj/machinery/ai_law_rack/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	. = ..()
	if(held_item?.tool_behaviour == TOOL_WRENCH && !secured)
		context[SCREENTIP_CONTEXT_LMB] = anchored ? "Unfasten" : "Fasten"
		context[SCREENTIP_CONTEXT_RMB] = context[SCREENTIP_CONTEXT_LMB]
		. = CONTEXTUAL_SCREENTIP_SET

	if(held_item?.tool_behaviour == TOOL_WIRECUTTER)
		context[SCREENTIP_CONTEXT_LMB] = secured ? "Unsecure" : "Secure"
		context[SCREENTIP_CONTEXT_RMB] = context[SCREENTIP_CONTEXT_LMB]
		. = CONTEXTUAL_SCREENTIP_SET

	if(held_item?.tool_behaviour == TOOL_WELDER)
		context[SCREENTIP_CONTEXT_LMB] = "Weld modules (in UI)"
		. = CONTEXTUAL_SCREENTIP_SET

	if(held_item?.tool_behaviour == TOOL_SCREWDRIVER)
		context[SCREENTIP_CONTEXT_LMB] = "Screw modules (in UI)"
		. = CONTEXTUAL_SCREENTIP_SET

	if(held_item?.tool_behaviour == TOOL_MULTITOOL)
		context[SCREENTIP_CONTEXT_LMB] = "Repair modules (in UI)"
		. = CONTEXTUAL_SCREENTIP_SET

	if(istype(held_item, /obj/item/multitool))
		var/obj/item/multitool/tool = held_item
		if(istype(tool.buffer, /obj/structure/ai_core))
			context[SCREENTIP_CONTEXT_LMB] = "Link core to rack" // overrides above message
			. = CONTEXTUAL_SCREENTIP_SET

	if(istype(held_item, /obj/item/ai_module))
		context[SCREENTIP_CONTEXT_LMB] = "Insert module"
		. = CONTEXTUAL_SCREENTIP_SET

/obj/machinery/ai_law_rack/base/on_set_is_operational(old_value)
	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
	parent_rack?.update_lawset()

/// To be used in logging to specify the status of the law rack
/obj/machinery/ai_law_rack/proc/log_status()
	return ""

/// Returns a list of all modules that will contribute to the combined lawset
/obj/machinery/ai_law_rack/proc/get_law_affecting_modules()
	var/list/affecting_modules = list()
	// Filter nulls and non-law modules
	for(var/obj/item/ai_module/law/module in ai_modules)
		affecting_modules += module

	return affecting_modules

/obj/machinery/ai_law_rack/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone in ai_modules)
		remove_ai_module(gone)

/obj/machinery/ai_law_rack/dump_inventory_contents()
	. = ..()
	for(var/obj/item/ai_module/installed in ai_modules)
		installed.forceMove(get_turf(src))

/obj/machinery/ai_law_rack/proc/can_secure_check(mob/living/user)
	if(!anchored)
		balloon_alert(user, "fasten it first!")
		return FALSE
	if(!is_anchorable_floor(loc))
		balloon_alert(user, "nothing to secure to!")
		return FALSE
	return TRUE

/obj/machinery/ai_law_rack/can_be_unfasten_wrench(mob/living/user, silent)
	if(secured)
		if(!silent)
			balloon_alert(user, "unsecure it first!")
		return FAILED_UNFASTEN
	return ..()

/obj/machinery/ai_law_rack/wrench_act(mob/living/user, obj/item/tool)
	if(DOING_INTERACTION_WITH_TARGET(user, src))
		return ITEM_INTERACT_BLOCKING
	switch(default_unfasten_wrench(user, tool, 6 SECONDS))
		if(CANT_UNFASTEN)
			return NONE
		if(FAILED_UNFASTEN)
			return ITEM_INTERACT_BLOCKING
		if(SUCCESSFUL_UNFASTEN)
			balloon_alert_to_viewers("[anchored ? "":"un"]fastened")
			return ITEM_INTERACT_SUCCESS

	return NONE

/obj/machinery/ai_law_rack/wrench_act_secondary(mob/living/user, obj/item/tool)
	return wrench_act(user, tool)

/obj/machinery/ai_law_rack/wirecutter_act(mob/living/user, obj/item/tool)
	if(DOING_INTERACTION_WITH_TARGET(user, src))
		return ITEM_INTERACT_BLOCKING
	if(!can_secure_check(user))
		return ITEM_INTERACT_BLOCKING
	balloon_alert_to_viewers("[secured ? "un":""]securing to floor...")
	if(!tool.use_tool(src, user, 6 SECONDS, volume = 50, extra_checks = CALLBACK(src, PROC_REF(can_secure_check), user)))
		return ITEM_INTERACT_BLOCKING
	secured = !secured
	balloon_alert_to_viewers("[secured ? "":"un"]secured")
	return ITEM_INTERACT_SUCCESS

/obj/machinery/ai_law_rack/wirecutter_act_secondary(mob/living/user, obj/item/tool)
	return wirecutter_act(user, tool)

/obj/machinery/ai_law_rack/welder_act(mob/living/user, obj/item/tool)
	ui_interact(user)
	return ITEM_INTERACT_BLOCKING

/obj/machinery/ai_law_rack/screwdriver_act(mob/living/user, obj/item/tool)
	ui_interact(user)
	return ITEM_INTERACT_BLOCKING

/obj/machinery/ai_law_rack/multitool_act(mob/living/user, obj/item/multitool/tool)
	if(!istype(tool, /obj/item/multitool) || !istype(tool.buffer, /obj/structure/ai_core))
		ui_interact(user)
		return ITEM_INTERACT_BLOCKING

	var/obj/structure/ai_core/to_link = tool.buffer
	to_link.default_link_ref = WEAKREF(src)
	tool.play_tool_sound(src, 20)
	balloon_alert(user, "linked core to rack")
	return ITEM_INTERACT_SUCCESS

/obj/machinery/ai_law_rack/vv_edit_var(var_name, var_value)
	. = ..()
	if(var_name == NAMEOF(src, law_slots))
		for(var/i in var_value + 1 to ai_modules.len)
			var/obj/item/ai_module/installed = ai_modules[i]
			installed?.forceMove(get_turf(src))

		ai_modules.len = var_value

/// Range at which you can see all the modules by name
#define LAW_EXAMINE_RANGE 3

/obj/machinery/ai_law_rack/examine(mob/user)
	. = ..()
	if(isAI(user))
		return

	if(!isobserver(user) && get_dist(user, src) > LAW_EXAMINE_RANGE)
		. += span_notice("If you got a bit closer, you could probably [EXAMINE_HINT("examine closer")] to see what modules are installed.")
	else
		. += span_notice("[EXAMINE_HINT("Examine closer")] to see what modules are installed.")
	var/filled = 0
	for(var/obj/item/ai_module/module in ai_modules)
		filled++
	. += span_info("Otherwise, you can see that [filled] out of [length(ai_modules)] slots are filled.")
	if(anchored)
		. += span_notice("It is [EXAMINE_HINT("anchored")] to the floor[secured ? " and [EXAMINE_HINT("secured with metal cables")]" : ", but not [EXAMINE_HINT("secured by metal cables")]"].")

/obj/machinery/ai_law_rack/examine_more(mob/user)
	. = ..()
	if(isAI(user))
		return
	if(!isobserver(user) && get_dist(user, src) > LAW_EXAMINE_RANGE)
		. += span_warning("You can't quite make out which modules are installed in [src] from here.")
		return
	for(var/i in 1 to length(ai_modules))
		. += get_slot_examine(i)

/obj/machinery/ai_law_rack/proc/get_slot_examine(slot)
	var/obj/item/ai_module/module = ai_modules[slot]
	var/list/text = list()
	text += span_info("&bull; Slot [slot]: [MODULE_NAME(ai_modules, module)]")
	if(module)
		var/secure_desc = "Bugged (report this)"
		switch(ai_modules[module])
			if(MODULE_UNSECURED)
				secure_desc = "Unsecured"
			if(MODULE_SCREWED)
				secure_desc = "Screwed"
			if(MODULE_WELDED)
				secure_desc = "Welded"
		text += span_notice(secure_desc)
	if(astype(module, /obj/item/ai_module/law)?.ioned)
		text += span_warning("It's smoking.")
	return jointext(text, span_info(" - "))

#undef LAW_EXAMINE_RANGE

/obj/machinery/ai_law_rack/update_overlays()
	. = ..()
	for(var/i in 1 to min(length(ai_modules), max_slot_overlays))
		if(isnull(ai_modules[i]))
			continue
		// slot 1 is offset 0 - then 1 pixel break, and 1 slot every 2 pixels
		var/image/card = image(icon, "pcie")
		card.pixel_z = first_slot_offset + ((i == 1) ? 0 : -1) + ((i - 1) * -3) // melbert todo : adjust sprites
		. += card

/obj/machinery/ai_law_rack/proc/add_ai_module(obj/item/ai_module/module, slot = 1, security = MODULE_UNSECURED)
	ASSERT(istype(module))
	ASSERT(isnum(slot))
	if(slot < 1 || slot > length(ai_modules))
		return FALSE

	if(!module.can_weld && security == MODULE_WELDED)
		security = MODULE_SCREWED
	if(!module.can_secure && security == MODULE_SCREWED)
		security = MODULE_UNSECURED

	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()

	module.on_rack_install(src)
	for(var/mob/living/silicon/linked_ref in assoc_to_values(parent_rack?.linked_mobs))
		module.silicon_linked_to_installed(linked_ref)
	ai_modules[slot] = module
	ai_modules[module] = security
	update_appearance()
	parent_rack?.update_lawset()
	return TRUE

/obj/machinery/ai_law_rack/proc/remove_ai_module(obj/item/ai_module/module)
	ASSERT(istype(module))
	var/index = ai_modules.Find(module)
	if(index == 0 || isnull(ai_modules[index]))
		return FALSE

	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()

	ai_modules[index] = null
	module.on_rack_uninstall(src)
	for(var/mob/living/silicon/linked_ref in assoc_to_values(parent_rack?.linked_mobs))
		module.silicon_unlinked_from_installed(linked_ref)
	if(!QDELING(src))
		update_appearance()
	if(!QDELING(parent_rack))
		parent_rack?.update_lawset()
	return TRUE

/obj/machinery/ai_law_rack/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/ai_module) || istype(tool, /obj/item/ai_lawset))
		ui_interact(user)
		return ITEM_INTERACT_SUCCESS
	return NONE

/obj/machinery/ai_law_rack/ui_interact(mob/user, datum/tgui/ui)
	if(issilicon(user))
		to_chat(user, span_warning("Your programming forbids you from using this."))
		return
	if(COOLDOWN_FINISHED(src, refresh_cooldown))
		refresh_linkable_lists()

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "LawRack")
		ui.open()

/obj/machinery/ai_law_rack/ui_data(mob/user)
	var/list/data = list()

	var/obj/item/holding = user.get_active_held_item()
	data["holding_module"] = istype(holding, /obj/item/ai_module)
	data["holding_lawset"] = istype(holding, /obj/item/ai_lawset)
	data["holding_screwdriver"] = holding?.tool_behaviour == TOOL_SCREWDRIVER
	data["holding_welder"] = holding?.tool_behaviour == TOOL_WELDER
	data["holding_multitool"] = holding?.tool_behaviour == TOOL_MULTITOOL
	data["depowered"] = !is_operational
	data["refresh_cooldown"] = COOLDOWN_TIMELEFT(src, refresh_cooldown)

	data["slots"] = new /list(length(ai_modules))
	for(var/i in 1 to length(ai_modules))
		var/obj/item/ai_module/module = ai_modules[i]

		data["slots"][i] = list(
			"empty" = isnull(module),
			"name" = MODULE_NAME(ai_modules, module),
			"security" = ai_modules[module] || MODULE_UNSECURED,
			"ioned" = astype(module, /obj/item/ai_module/law)?.ioned || FALSE,
			"core" = istype(module, /obj/item/ai_module/law/core),
			"can_secure" = module?.can_secure || FALSE,
			"can_weld" = module?.can_weld || TRUE,
			"can_remove_by_hand" = module?.can_remove_by_hand || FALSE,
			"is_law" = istype(module, /obj/item/ai_module/law),
			"law_text" = astype(module, /obj/item/ai_module/law)?.law || ""
		)

	return data

/obj/machinery/ai_law_rack/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!istype(user) || issilicon(user))
		return
	switch(action)
		if("insert_module")
			var/index = clamp(text2num(params["slot"]), 1, length(ai_modules))
			var/obj/item/held = user.get_active_held_item()
			if(istype(held, /obj/item/ai_module))
				var/obj/item/ai_module/module = held
				if(!module.can_install_to_rack(user, src))
					return TRUE
				if(!user.transferItemToLoc(module, src))
					balloon_alert(user, "can't insert [module.name]")
					return TRUE
				balloon_alert_to_viewers("inserted slot [index]")
				playsound(src, 'sound/items/deconstruct.ogg', 50, TRUE)
				module.pre_user_install_to_rack(user, src)
				module.log_install(user, src)
				return add_ai_module(module, index)

			if(istype(held, /obj/item/ai_lawset))
				var/obj/item/ai_lawset/lawset = held
				if(!(locate(/obj/item/ai_module) in lawset.law_modules))
					balloon_alert(user, "no AI modules loaded!")
					return TRUE

				var/success_tracker = FALSE
				var/drop_tracker = FALSE
				var/start_index = index
				var/lawset_module = 1
				// insert in as many free slots as possible
				while(lawset_module <= length(lawset.law_modules) && index <= length(ai_modules))
					var/obj/item/ai_module/module = lawset.law_modules[lawset_module]
					if(isnull(module) || !module.can_install_to_rack(user, src))
						lawset_module += 1
						continue
					if(!ai_modules[index])
						success_tracker = TRUE
						module.forceMove(src)
						module.pre_user_install_to_rack(user, src)
						module.log_install(user, src)
						add_ai_module(module, index)
						lawset_module += 1
					index += 1

				// drop leftovers
				while(lawset_module <= length(lawset.law_modules))
					var/obj/item/ai_module/module = lawset.law_modules[lawset_module]
					if(!isnull(module))
						module.forceMove(drop_location())
						drop_tracker = TRUE
					lawset_module += 1

				if(success_tracker)
					if(drop_tracker)
						balloon_alert_to_viewers("inserted slots [start_index] to [index - 1] - dropped the rest!")
					else if(start_index == index - 1) // ??
						balloon_alert_to_viewers("inserted slot [start_index]")
					else
						balloon_alert_to_viewers("inserted slots [start_index] to [index - 1]")
					playsound(src, 'sound/items/deconstruct.ogg', 50, TRUE)

				else if(drop_tracker) // ??
					balloon_alert_to_viewers("dropped AI module!")

				else
					balloon_alert(user, "failed to insert any AI modules!")
				return success_tracker

			balloon_alert(user, "you need an AI module!")
			return FALSE

		if("remove_module")
			var/index = clamp(text2num(params["slot"]), 1, length(ai_modules))
			var/obj/item/ai_lawset/held_lawset = user.get_active_held_item()
			if(istype(held_lawset))
				// grabs as many ai modules in the rack from index to length(held_lawset.law_modules)
				// stores them in nullspace temporarily
				// puts ai modules in the lawset into the rack, if possible
				// transfers the nullspaced modules to the lawset
				var/alist/to_transfer = alist()
				for(var/i in index to min(length(held_lawset.law_modules) + index - 1, length(ai_modules)))
					var/obj/item/ai_module/module = ai_modules[i]
					if(module?.can_remove_by_hand && ai_modules[module] == MODULE_UNSECURED)
						to_transfer[i] = module
						module.pre_user_uninstall_from_rack(user, src)
						module.log_uninstall(user, src)
						module.moveToNullspace()
					else
						to_transfer[i] = null

				var/corresponding_index = 1
				var/replaced_slots = FALSE
				for(var/transfer_slot, transfer_module in to_transfer)
					var/obj/item/ai_module/installing = held_lawset.law_modules[corresponding_index]
					if(!isnull(installing))
						installing.forceMove(src)
						installing.pre_user_install_to_rack(user, src)
						installing.log_install(user, src)
						add_ai_module(installing, transfer_slot)
						replaced_slots = TRUE

					held_lawset.law_modules[corresponding_index] = transfer_module
					astype(transfer_module, /obj/item)?.forceMove(held_lawset)
					corresponding_index += 1

				balloon_alert_to_viewers("[replaced_slots ? "replaced" : "removed"] slots [index] to [index + corresponding_index - 2]")
				playsound(src, 'sound/items/deconstruct.ogg', 50, TRUE)
				return TRUE

			var/obj/item/ai_module/module = ai_modules[index]
			if(isnull(module) || ai_modules[module] || !module.can_remove_by_hand)
				// These have feedback in the UI, the checks are only for sanity
				return TRUE
			module.pre_user_uninstall_from_rack(user, src)
			module.log_uninstall(user, src)
			// calls exited which handles updating laws and such
			try_put_in_hand(module, user)
			balloon_alert_to_viewers("removed slot [index]")
			playsound(src, 'sound/items/deconstruct.ogg', 50, TRUE)

			return TRUE

		if("screw_module")
			var/index = clamp(text2num(params["slot"]), 1, length(ai_modules))
			var/obj/item/ai_module/module = ai_modules[index]
			if(isnull(module) || !module.can_secure || ai_modules[module] == MODULE_WELDED)
				// These have feedback in the UI, the checks are only for sanity
				return TRUE
			var/obj/item/screwer = user.get_active_held_item()
			if(screwer.tool_behaviour != TOOL_SCREWDRIVER || DOING_INTERACTION_WITH_TARGET(user, src))
				return TRUE
			if(!screwer.tool_start_check(user))
				return TRUE
			balloon_alert_to_viewers("[ai_modules[module] == MODULE_SCREWED ? "un":""]screwing slot [index]...")
			if(!screwer.use_tool(src, user, 3 SECONDS, volume = 25))
				return TRUE
			module = ai_modules[index]
			if(isnull(module) || ai_modules[module] == MODULE_WELDED)
				return TRUE
			if(ai_modules[module] == MODULE_UNSECURED)
				ai_modules[module] = MODULE_SCREWED
			else if(ai_modules[module] == MODULE_SCREWED)
				ai_modules[module] = MODULE_UNSECURED
			return TRUE

		if("weld_module")
			var/index = clamp(text2num(params["slot"]), 1, length(ai_modules))
			var/obj/item/ai_module/module = ai_modules[index]
			if(isnull(module) || !module.can_weld || ai_modules[module] == MODULE_UNSECURED)
				// These have feedback in the UI, the checks are only for sanity
				return TRUE
			var/obj/item/welder = user.get_active_held_item()
			if(welder.tool_behaviour != TOOL_WELDER || DOING_INTERACTION_WITH_TARGET(user, src))
				return TRUE
			if(!welder.tool_start_check(user, amount = 1, heat_required = HIGH_TEMPERATURE_REQUIRED))
				return TRUE
			balloon_alert_to_viewers("[ai_modules[module] == MODULE_WELDED ? "un":""]welding slot [index]...")
			if(!welder.use_tool(src, user, 3 SECONDS, volume = 25, amount = 1))
				return TRUE
			module = ai_modules[index]
			if(isnull(module) || ai_modules[module] == MODULE_UNSECURED)
				return TRUE
			if(ai_modules[module] == MODULE_SCREWED)
				ai_modules[module] = MODULE_WELDED
			else if(ai_modules[module] == MODULE_WELDED)
				ai_modules[module] = MODULE_SCREWED
			return TRUE

		if("multitool_module")
			var/index = clamp(text2num(params["slot"]), 1, length(ai_modules))
			var/obj/item/ai_module/module = ai_modules[index]
			if(isnull(module) || DOING_INTERACTION_WITH_TARGET(user, src))
				return TRUE
			module.multitool_act(user, user.get_inactive_hand())
			return TRUE

		if("link_silicon", "unlink_silicon")
			return FALSE // handled by subtypes
		if("link_rack", "unlink_rack")
			return FALSE // handled by subtypes

		if("refresh")
			if(!is_operational || !COOLDOWN_FINISHED(src, refresh_cooldown))
				return TRUE
			COOLDOWN_START(src, refresh_cooldown, 30 SECONDS)
			refresh_linkable_lists()
			update_static_data_for_all_viewers()
			return TRUE

/obj/machinery/ai_law_rack/proc/format_linkable(atom/linkable)
	return list("name" = linkable.name, "ref" = REF(linkable))

/// Handles updating the lists of things the rack can link to
/obj/machinery/ai_law_rack/proc/refresh_linkable_lists()
	return

/// Finds a core law rack this rack is linked to, if any
/obj/machinery/ai_law_rack/proc/get_parent_rack()
	for(var/obj/machinery/ai_law_rack/base/rack as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/ai_law_rack/base))
		if(src in rack.linked_racks)
			return rack
	return null

/**
 * Scrambles the modules on the rack, messing up their laws
 *
 * the crew will have to remove the modules and use a multitool on them to restore their laws to normal
 *
 * * new_lawset_prob - chance all core modules are substituted with an other lawset's core modules
 * * remove_law_prob - chance a law module has its text wiped entirely
 * * shuffle_prob - chance the core lawset is shuffled around
 * * base_ion_prob - chance we damage one of the unfilled slots (adding a new ion law)
 * * sub_ion_prob - chance a random law is replaced with an ion law entirely
 * * ion_limit - max number of ion laws that can be added. does nothing if "base_ion_prob" and a "sub_ion_prob" are both 0
 * * ion_message - if set, uses this message instead of a random ion law. does nothing if "base_ion_prob" and a "sub_ion_prob" are both 0
 *
 * Returns TRUE if any law was affected, FALSE otherwise.
 */
/obj/machinery/ai_law_rack/proc/scramble_ai_rack(
	new_lawset_prob = 0,
	remove_law_prob = 0,
	shuffle_prob = 0,
	base_ion_prob = 100,
	sub_ion_prob = 0,
	ion_limit = 1,
	ion_message,
)

	. = FALSE

	var/ions_added = 0
	var/list/core_modules = list()
	var/list/parent_lawsets = list()
	for(var/obj/item/ai_module/law/core/core in ai_modules)
		if(!core.ion_storm_immune)
			core_modules += core
			parent_lawsets |= core.parent_lawset_type

	if(length(core_modules))
		// Finds another lawset with the same number of laws, replaces all of our core modules with the new laws
		if(prob(new_lawset_prob))
			var/list/possible_lawsets = list()
			for(var/lawset_type in GLOB.ai_lawsets)
				if(lawset_type in parent_lawsets)
					continue

				var/datum/ai_lawset/lawset_datum = GLOB.ai_lawsets[lawset_type]
				if(length(lawset_datum.lawset) != length(core_modules))
					continue
				possible_lawsets += lawset_datum

			if(length(possible_lawsets))
				var/datum/ai_lawset/picked_datum = pick(possible_lawsets)
				var/law_index = 1
				for(var/obj/item/ai_module/law/core/core as anything in core_modules)
					core.set_ioned(TRUE)
					core.law = picked_datum.lawset[law_index]
					law_index++
				log_law_change(null, "ion replaced core lawset entirely in [src] ([log_status()]) with [picked_datum] ([picked_datum.id])")
				. = TRUE

		// Shuffles around the laws of the core modules only
		if(prob(shuffle_prob))
			var/list/obj/item/ai_module/law/core/shuffled_core_modules = shuffle(core_modules)
			for(var/i in 1 to length(core_modules))
				var/obj/item/ai_module/law/core/changing_core = core_modules[i]
				changing_core.set_ioned(TRUE)
				changing_core.law = shuffled_core_modules[i].law
			log_law_change(null, "ion shuffled core modules in [src] ([log_status()])")
			. = TRUE

	for(var/obj/item/ai_module/law/law in ai_modules)
		if(law.ion_storm_immune)
			continue

		// Substitutes the law's text entirely
		if(ions_added < ion_limit && (ion_message || prob(sub_ion_prob)))
			var/replaced_law = law.law
			var/final_ion_message = ion_message || generate_ion_law()
			law.set_ioned(TRUE)
			law.law = final_ion_message
			ion_message = null
			log_law_change(null, "ion replaced law in [src] ([log_status()], text: \"[replaced_law]\" -> \"[final_ion_message]\")")
			ions_added++
			. = TRUE

		// Chance for any supplied law to be lost entirely
		else if(prob(remove_law_prob))
			var/wiped = law.law
			law.set_ioned(TRUE)
			law.law = null
			log_law_change(null, "ion wiped law from [src] ([log_status()], text: \"[wiped]\")")
			. = TRUE

	if(prob(base_ion_prob) && ions_added < ion_limit)
		var/alist/empty_slots = alist()
		for(var/i in 1 to length(ai_modules))
			if(!ai_modules[i])
				empty_slots[i] = i <= 2 ? 5 : 1

		if(length(empty_slots))
			var/obj/item/ai_module/law/dead_slot/damage = new(src)
			var/final_ion_message = ion_message || generate_ion_law()
			damage.law = final_ion_message
			add_ai_module(damage, pick_weight(empty_slots))
			log_law_change(null, "ion damaged a module slot in [src] ([log_status()], text: \"[final_ion_message]\")")
			ions_added++
			. = TRUE

	if(.)
		var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
		parent_rack?.update_lawset()
	return .

// Broadcasts laws to another law rack, can't link directly to AIs
/obj/machinery/ai_law_rack/broadcaster
	name = "broadcast module rack"
	desc = "A module rack designed to broadcast the laws remotely to another rack."
	icon_state = "broadcast_rack"
	base_icon_state = "broadcast_rack"
	armor_type = /datum/armor/obj_machinery/law_rack/portable
	max_integrity = 200
	damage_deflection = 8
	law_slots = 3
	max_slot_overlays = 3
	first_slot_offset = 12
	/// Tracks the list of linkable racks passed to UI data for verification
	VAR_FINAL/list/last_linkable_rack_list

/obj/machinery/ai_law_rack/broadcaster/Initialize(mapload)
	. = ..()
	update_appearance()

/obj/machinery/ai_law_rack/broadcaster/update_overlays()
	. = ..()
	if(is_operational)
		. += mutable_appearance(icon, "[base_icon_state]_[get_parent_rack() ? "linked" : "unlinked"]", alpha = src.alpha)
		. += emissive_appearance(icon, "[base_icon_state]_em", src, alpha = src.alpha)

/obj/machinery/ai_law_rack/broadcaster/refresh_linkable_lists()
	last_linkable_rack_list = list()
	for(var/obj/machinery/ai_law_rack/base/possible_parent_rack as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/ai_law_rack/base))
		if(!possible_parent_rack.is_operational)
			continue
		if(!can_broadcast_to(possible_parent_rack))
			continue
		last_linkable_rack_list += list(format_linkable(possible_parent_rack))

/obj/machinery/ai_law_rack/broadcaster/ui_static_data(mob/user)
	var/list/data = list()
	data["linkable_racks"] = last_linkable_rack_list || list()
	data["parent_rack"] = null
	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
	if(parent_rack)
		data["parent_rack"] = format_linkable(parent_rack)
	return data

/obj/machinery/ai_law_rack/broadcaster/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!istype(user) || issilicon(user))
		return

	switch(action)
		if("unlink_rack")
			if(!is_operational)
				return TRUE
			var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
			if(isnull(parent_rack))
				return TRUE
			if(!parent_rack.is_operational)
				balloon_alert(user, "failed to unlink!")
				return TRUE
			parent_rack.unlink_child_law_rack(src)
			balloon_alert_to_viewers("unlinked from [parent_rack.name]")
			playsound(src, 'sound/machines/terminal/terminal_off.ogg', 50, TRUE)
			return TRUE

		if("link_rack")
			if(!is_operational)
				return TRUE
			var/obj/machinery/ai_law_rack/base/parent_rack = find_parent_rack_by_ref(params["rack_ref"])
			if(isnull(parent_rack))
				return TRUE
			if(!parent_rack.is_operational)
				balloon_alert(user, "failed to link!")
				return TRUE
			parent_rack.link_child_law_rack(src)
			balloon_alert_to_viewers("linked to [parent_rack.name]")
			playsound(src, 'sound/machines/terminal/terminal_on.ogg', 50, TRUE)
			return TRUE

/// When given a ref(), finds a core law rack it belongs to
/obj/machinery/ai_law_rack/broadcaster/proc/find_parent_rack_by_ref(rack_ref)
	PRIVATE_PROC(TRUE)
	for(var/obj/machinery/ai_law_rack/base/rack as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/ai_law_rack/base))
		if(REF(rack) == rack_ref)
			return rack
	return null

/obj/machinery/ai_law_rack/broadcaster/log_status()
	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
	if(isnull(parent_rack))
		return "unlinked"
	return "linked to [parent_rack.name]"

/// Checks if we can broadcast to another rack
/obj/machinery/ai_law_rack/broadcaster/proc/can_broadcast_to(obj/machinery/ai_law_rack/base/possible_parent_rack)
	PRIVATE_PROC(TRUE)
	if(!is_valid_z_level(get_turf(src), get_turf(possible_parent_rack)))
		return FALSE
	return TRUE

/obj/machinery/ai_law_rack/broadcaster/on_changed_z_level(turf/old_turf, turf/new_turf, same_z_layer, notify_contents)
	. = ..()
	if(QDELING(src))
		return
	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
	if(isnull(parent_rack) || can_broadcast_to(parent_rack))
		return
	parent_rack.unlink_child_law_rack(src)
	playsound(src, 'sound/machines/terminal/terminal_off.ogg', 50, TRUE)

/obj/machinery/ai_law_rack/broadcaster/atom_break(damage_flag)
	. = ..()
	if(QDELING(src))
		return
	var/obj/machinery/ai_law_rack/base/parent_rack = get_parent_rack()
	if(isnull(parent_rack))
		return
	parent_rack.unlink_child_law_rack(src)
	playsound(src, 'sound/machines/terminal/terminal_off.ogg', 50, TRUE)

// Links to AIs to provide their laws
/obj/machinery/ai_law_rack/base
	name = "standard module rack"
	desc = "A simple module rack. It has a slot for a core module, but far fewer slots than a core module rack."
	drag_slowdown = 2
	/// List of law racks which are linked to this law rack, contributing to our lawset
	VAR_FINAL/list/obj/machinery/ai_law_rack/broadcaster/linked_racks
	/// List of all silicons linked to this rack
	/// Assoc list of name of a mob to the mob itself
	/// Note: This can be [name: null], if the mob is deleted, because deleted mobs aren't "unlinked"
	VAR_FINAL/list/linked_mobs = list()

	/// Tracks the list of linkable silicons passed to UI data for verification
	VAR_FINAL/list/last_linkable_silicon_list
	/// Tracks the number of modules in all linked racks
	VAR_FINAL/last_linked_rack_module_count = 0
	/// The actual law set we are using, combining all the laws from the modules and linked racks
	VAR_FINAL/datum/ai_laws/combined_lawset

/obj/machinery/ai_law_rack/base/Initialize(mapload)
	. = ..()
	combined_lawset = new()

/obj/machinery/ai_law_rack/base/Destroy()
	for(var/mob/linked_ref in assoc_to_values(linked_mobs))
		unlink_silicon(linked_ref)
	for(var/obj/machinery/ai_law_rack/broadcaster/linked_rack as anything in linked_racks)
		unlink_child_law_rack(linked_rack)
	QDEL_NULL(combined_lawset)
	return ..()

/obj/machinery/ai_law_rack/base/proc/link_child_law_rack(obj/machinery/ai_law_rack/broadcaster/child)
	if(child == src || (child in linked_racks))
		return

	for(var/obj/item/ai_module/installed in child.ai_modules)
		for(var/mob/living/silicon/linked_ref in assoc_to_values(linked_mobs))
			installed.silicon_linked_to_installed(linked_ref)

	LAZYADD(linked_racks, child)
	RegisterSignal(child, COMSIG_QDELETING, PROC_REF(unlink_child_law_rack))
	update_lawset()
	update_static_data_for_all_viewers()
	child.AddComponent(/datum/component/gps, "Active Broadcaster Rack")
	child.update_appearance()
	child.update_static_data_for_all_viewers()

/obj/machinery/ai_law_rack/base/proc/unlink_child_law_rack(obj/machinery/ai_law_rack/broadcaster/child)
	SIGNAL_HANDLER

	for(var/obj/item/ai_module/installed in child.ai_modules)
		for(var/mob/living/silicon/linked_ref in assoc_to_values(linked_mobs))
			installed.silicon_unlinked_from_installed(linked_ref)

	UnregisterSignal(child, COMSIG_QDELETING)
	LAZYREMOVE(linked_racks, child)
	if(!QDELING(src))
		update_lawset()
		update_static_data_for_all_viewers()
	if(!QDELING(child))
		qdel(child.GetComponent(/datum/component/gps))
		child.update_appearance()
		child.update_static_data_for_all_viewers()

/obj/machinery/ai_law_rack/base/refresh_linkable_lists()
	last_linkable_silicon_list = list()
	for(var/mob/living/silicon/linkable as anything in GLOB.silicon_mobs)
		if(!can_link_to(linkable))
			continue
		last_linkable_silicon_list += list(format_linkable(linkable))

	last_linked_rack_module_count = 0
	for(var/obj/machinery/ai_law_rack/broadcaster/linked_rack as anything in linked_racks)
		if(linked_rack.is_operational)
			last_linked_rack_module_count += length(linked_rack.get_law_affecting_modules())

/obj/machinery/ai_law_rack/base/ui_static_data(mob/user)
	var/list/data = list()
	data["linkable_silicons"] = last_linkable_silicon_list || list()
	data["linked_rack_module_count"] = last_linked_rack_module_count
	return data

/obj/machinery/ai_law_rack/base/ui_data(mob/user)
	. = ..()
	.["linked_mobs"] = assoc_to_keys(linked_mobs)

/obj/machinery/ai_law_rack/base/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/user = ui.user
	if(!istype(user) || issilicon(user))
		return
	switch(action)
		if("unlink_silicon")
			if(!length(linked_mobs) || !is_operational)
				return TRUE
			var/index = clamp(text2num(params["silicon_index"]) + 1, 1, length(linked_mobs))
			if(index < 1 || index > length(linked_mobs))
				return TRUE
			var/removed_name = linked_mobs[index]
			var/removed_bot = linked_mobs[removed_name]
			if(removed_bot)
				unlink_silicon(removed_bot)
			linked_mobs -= removed_name
			balloon_alert_to_viewers("unlinked silicon", "unlinked [removed_name]")
			playsound(src, 'sound/machines/terminal/terminal_off.ogg', 50, TRUE)
			return TRUE
		if("link_silicon")
			if(!is_operational)
				return TRUE
			var/mob/living/silicon/new_bot = find_silicon_by_ref(params["silicon_ref"])
			// Adding a qdeleted bot is valid (this is to prevent people from using law racks as a "dead ai radar")
			// But we still need to verify it's a silicon they saw in the ui (to prevent href exploits)
			if(QDELETED(new_bot))
				for(var/list/linkable as anything in last_linkable_silicon_list)
					if(linkable["name"] == params["silicon_name"])
						linked_mobs[linkable["name"]] = null
			// Otherwise we can just verify can_link_to (this was already ran in ui data)
			else if(can_link_to(new_bot))
				link_silicon(new_bot)
				balloon_alert_to_viewers("linked silicon", "linked to [new_bot.name]")
				playsound(src, 'sound/machines/terminal/terminal_on.ogg', 50, TRUE)
			return TRUE

/obj/machinery/ai_law_rack/base/get_law_affecting_modules()
	. = ..()
	for(var/obj/machinery/ai_law_rack/broadcaster/linked_rack as anything in linked_racks)
		if(linked_rack.is_operational)
			. |= linked_rack.get_law_affecting_modules()

/obj/machinery/ai_law_rack/base/log_status()
	var/list/mob_names = list()
	for(var/link_name, link_mob in linked_mobs)
		mob_names += "[link_name] ([isnull(link_mob) ? "no mob" : key_name(link_mob)])"
	if(length(mob_names))
		return "linked to [english_list(mob_names)]"
	return "unlinked"

/// When given a ref(), finds a silicon mob it belongs to
/obj/machinery/ai_law_rack/base/proc/find_silicon_by_ref(silicon_ref)
	PRIVATE_PROC(TRUE)
	for(var/mob/living/silicon/silicon as anything in GLOB.silicon_mobs)
		if(REF(silicon) == silicon_ref)
			return silicon
	return null

/obj/machinery/ai_law_rack/base/proc/can_link_to(mob/living/silicon/new_bot)
	SHOULD_CALL_PARENT(TRUE)

	if(!is_valid_z_level(get_turf(src), get_turf(new_bot)))
		return FALSE // Can't link to bots on different z-levels
	if(new_bot.control_disabled || new_bot.no_law_rack_link)
		return FALSE
	if(iscyborg(new_bot))
		var/mob/living/silicon/robot/new_borg = new_bot
		if(new_borg.scrambledcodes || new_borg.emagged || new_borg.shell)
			return FALSE
		return TRUE
	if(isAI(new_bot))
		return TRUE
	return FALSE

/obj/machinery/ai_law_rack/base/on_changed_z_level(turf/old_turf, turf/new_turf, same_z_layer, notify_contents)
	. = ..()
	if(QDELING(src))
		return
	// if the rack leaves the z-level, unlinks relevant silicons.
	// currently this is a one way check (ie silicons don't get unlinked if they leave the z) so as to prevent random unlinking from visiting lavaland.
	for(var/mob/living/silicon/linked in assoc_to_values(linked_mobs))
		if(!can_link_to(linked) || !rack_stun(linked))
			continue
		to_chat(linked, span_userdanger("Rack connection lost. Recalculating directives..."))
		unlink_silicon(linked)

/obj/machinery/ai_law_rack/base/proc/link_silicon(mob/living/silicon/new_bot, announce = TRUE)
	if(!can_link_to(new_bot))
		return
	if(isnull(new_bot.laws))
		stack_trace("Tried to link a [new_bot.type] silicon with no law datum to a law rack!")
		new_bot.make_laws()

	RegisterSignal(new_bot, COMSIG_QDELETING, PROC_REF(clear_silicon_ref))
	RegisterSignal(new_bot, COMSIG_MOB_FULLY_RENAMED, PROC_REF(silicon_renamed))
	linked_mobs[new_bot.name] = new_bot
	new_bot.no_law_rack_link = TRUE // don't let other racks link to us
	apply_lawset(new_bot, announce)
	refresh_linkable_lists()
	update_static_data_for_all_viewers()
	for(var/obj/item/ai_module/installed in ai_modules)
		installed.silicon_linked_to_installed(new_bot)
	AddComponent(/datum/component/gps, "Active Module Rack")

/obj/machinery/ai_law_rack/base/proc/unlink_silicon(mob/living/silicon/unlinked_bot)
	if(!QDELING(unlinked_bot) && issilicon(unlinked_bot)) // TBH I don't know why this issilicon is here.
		unlinked_bot.no_law_rack_link = FALSE
		unlinked_bot.laws.set_zeroth_law(null, null)
		unlinked_bot.laws.clear_hacked_laws()
		unlinked_bot.laws.clear_inherent_laws()
		unlinked_bot.laws.clear_supplied_laws()
		unlinked_bot.announce_law_change()
		for(var/obj/item/ai_module/installed in ai_modules)
			installed.silicon_unlinked_from_installed(unlinked_bot)
	clear_silicon_ref(unlinked_bot)
	refresh_linkable_lists()
	update_static_data_for_all_viewers()
	if(!length(linked_mobs))
		qdel(GetComponent(/datum/component/gps))

/obj/machinery/ai_law_rack/base/proc/clear_silicon_ref(mob/source)
	SIGNAL_HANDLER
	UnregisterSignal(source, COMSIG_QDELETING)
	UnregisterSignal(source, COMSIG_MOB_FULLY_RENAMED)
	for(var/link_name, link_mob in linked_mobs)
		if(link_mob == source)
			linked_mobs[link_name] = null
			break

/obj/machinery/ai_law_rack/base/proc/silicon_renamed(mob/source, oldname, newname)
	SIGNAL_HANDLER
	for(var/link_name, link_mob in linked_mobs)
		if(link_mob == source)
			linked_mobs[newname] = linked_mobs[link_name]
			linked_mobs -= link_name
			break

/obj/machinery/ai_law_rack/base/on_deconstruction(disassembled)
	for(var/mob/living/silicon/bot in assoc_to_values(linked_mobs))
		if(!rack_stun(bot))
			continue
		to_chat(bot, span_userdanger("Rack connection lost. Recalculating directives..."))
		unlink_silicon(bot)

/// Attempts to stun a linked bot and prevent it from interacting with certain devices
/obj/machinery/ai_law_rack/base/proc/rack_stun(mob/living/bot, stun_duration = 10 SECONDS, firewall_duration = 30 SECONDS)
	if(IS_MALF_AI(bot))
		return FALSE // lol
	if(!is_valid_z_level(get_turf(bot), get_turf(src)))
		return FALSE // out of range, but still connected - like a mining borg on lavaland. avoid stunning and getting them killed
	if(bot.AmountStun() > (stun_duration / 2))
		return FALSE // give them a break

	bot.Stun(stun_duration, ignore_canstun = TRUE)
	bot.apply_status_effect(/datum/status_effect/firewalled, stun_duration + firewall_duration)
	return TRUE

/obj/machinery/ai_law_rack/base/examine(mob/user)
	. = ..()
	if(!isAI(user))
		return
	for(var/link_name, link_mob in linked_mobs)
		if(link_mob == user)
			. += span_notice("This is <b>your</b> module rack.")

/// Refreshes the combined lawset with all the modules currently installed and syncs it to all linked silicons
/obj/machinery/ai_law_rack/base/proc/update_lawset()
	if(!is_operational) // updates won't happen while depowered or broken
		return

	combined_lawset.clear_zeroth_law()
	combined_lawset.clear_hacked_laws()
	combined_lawset.clear_inherent_laws()
	combined_lawset.clear_supplied_laws()

	for(var/obj/item/ai_module/law/installed as anything in get_law_affecting_modules())
		installed.apply_to_combined_lawset(combined_lawset)

	for(var/link_name, link_mob in linked_mobs)
		apply_lawset(link_mob)

/// Applies the current combined lawset to a silicon, optionally announcing the change to them/their borgs/deadchat
/obj/machinery/ai_law_rack/base/proc/apply_lawset(mob/living/silicon/linked_ref, announce = TRUE)
	if(!istype(linked_ref))
		return

	var/old_zeroth = linked_ref.laws.zeroth
	var/old_zeroth_borg = linked_ref.laws.zeroth_borg
	var/old_hacked = linked_ref.laws.hacked.Copy()
	var/old_inherent = linked_ref.laws.inherent.Copy()
	var/old_supplied = linked_ref.laws.supplied.Copy()

	linked_ref.laws.set_zeroth_law(combined_lawset.zeroth, combined_lawset.zeroth_borg)
	linked_ref.laws.hacked = combined_lawset.hacked.Copy()
	linked_ref.laws.inherent = combined_lawset.inherent.Copy()
	linked_ref.laws.supplied = combined_lawset.supplied.Copy()
	// avoid spamming the ai if nothing changed
	if(old_zeroth == combined_lawset.zeroth \
		&& old_zeroth_borg == combined_lawset.zeroth_borg \
		&& old_hacked ~= combined_lawset.hacked \
		&& old_inherent ~= combined_lawset.inherent \
		&& old_supplied ~= combined_lawset.supplied \
	)
		return

	if(announce)
		linked_ref.announce_law_change()
		linked_ref.law_change_counter++
	SEND_SIGNAL(linked_ref, COMSIG_SILICON_MODULE_RACK_LAWSET_UPDATE, src, announce)

/obj/machinery/ai_law_rack/base/get_parent_rack()
	return src

/obj/machinery/ai_law_rack/base/core
	name = "core module rack"
	desc = "A massive module rack which can hold many modules including a core law module. \
		It can even be linked to other module racks to add additional slots. \
		Designed to be used by the station's primary AI and its legion of cyborgs."
	icon_state = "core_rack"
	max_integrity = 500
	law_slots = 10
	max_slot_overlays = 10
	first_slot_offset = 34
	drag_slowdown = 3
	/// Designations for the core law rack, used to name it
	VAR_PRIVATE/static/list/core_designations

/obj/machinery/ai_law_rack/base/core/Initialize(mapload)
	. = ..()
	if(!length(core_designations))
		core_designations = GLOB.greek_letters.Copy()

	var/designation
	if(mapload)
		anchored = TRUE
		secured = TRUE
		load_config_law()
		designation = popleft(core_designations)
	else
		designation = pick_n_take(core_designations)

	name = "\proper [name] '[LOWER_TEXT(designation)]'"

/obj/machinery/ai_law_rack/base/core/proc/load_config_law()
	var/list/config_modules = GLOB.ai_lawsets[get_round_default_lawset()].make_modules(src)
	var/module_index = (length(config_modules) >= law_slots - 2) ? 1 : pick(2, 3)
	for(var/obj/item/ai_module/new_module as anything in config_modules)
		if(module_index > law_slots)
			stack_trace("Exceeded available law slots while loading default law modules.")
			new_module.forceMove(drop_location())
		else
			add_ai_module(new_module, module_index, MODULE_WELDED)
			module_index += 1

/obj/machinery/ai_law_rack/base/small
	name = "portable module rack"
	desc = "A smaller module rack, with just enough slots to construct a basic lawset."
	icon_state = "small_rack"
	armor_type = /datum/armor/obj_machinery/law_rack/portable
	max_integrity = 200
	damage_deflection = 8
	law_slots = 3
	max_slot_overlays = 3
	first_slot_offset = 12

#undef MODULE_UNSECURED
#undef MODULE_SCREWED
#undef MODULE_WELDED

#undef MODULE_NAME
