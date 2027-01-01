///defined truthy result for `handle_unique_ai()`, which makes initialize return INITIALIZE_HINT_QDEL
#define SHOULD_QDEL_MODULE 1

/// Generic item that can be slotted into an AI law rack to give it functionality.
/obj/item/ai_module
	name = "\improper AI module"
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "std_mod"
	base_icon_state = "std_mod"
	inhand_icon_state = "electronic"
	lefthand_file = 'icons/mob/inhands/items/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items/devices_righthand.dmi'
	obj_flags = CONDUCTS_ELECTRICITY
	force = 5
	w_class = WEIGHT_CLASS_SMALL
	throwforce = 0
	throw_speed = 3
	throw_range = 7
	custom_materials = AI_MODULE_BASE_MATERIALS

	/// Whether it can be secured for tier one security
	var/can_secure = TRUE
	/// Whether it can be welded for tier two security
	var/can_weld = TRUE
	/// Whether it can just be yoinked out by hand
	var/can_remove_by_hand = TRUE

/// Called before being installed into a law rack. Return FALSE to block installation.
/obj/item/ai_module/proc/can_install_to_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	return TRUE

/// Called right before the module is added to the rack by a living mob, allowing special handling
/obj/item/ai_module/proc/pre_user_install_to_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	return

/// Called right before the module is removed from the rack by a living mob, allowing special handling
/obj/item/ai_module/proc/pre_user_uninstall_from_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	return

/// Logs the installation of this module to the law change log and silicon log.
/obj/item/ai_module/proc/log_install(mob/living/user, obj/machinery/ai_law_rack/rack)
	log_silicon("[key_name(user)] has installed [src] into [rack] ([rack.log_status()])")
	SSblackbox.record_feedback("tally", "module_installed", 1, format_text(name))

/// Logs the uninstallation of this module to the law change log and silicon log.
/obj/item/ai_module/proc/log_uninstall(mob/living/user, obj/machinery/ai_law_rack/rack)
	log_silicon("[key_name(user)] has removed [src] from [rack] ([rack.log_status()])")

/// Called after a module is installed into a law rack.
/obj/item/ai_module/proc/on_rack_install(obj/machinery/ai_law_rack/rack)
	return

/// Called when the law rack this is installed to has been linked to an AI.
/// Also called when installed to a rack that already has an AI linked to it.
/obj/item/ai_module/proc/silicon_linked_to_installed(mob/living/silicon/lawed)
	return

/// Called after a module is uninstalled from a law rack.
/obj/item/ai_module/proc/on_rack_uninstall(obj/machinery/ai_law_rack/rack)
	return

/// Called with the law rack this is installed to is unlinked from an AI.
/// Also called when uninstalled from a rack that has an AI linked to it.
/obj/item/ai_module/proc/silicon_unlinked_from_installed(mob/living/silicon/lawed)
	return

/// When slotted into an AI law rack, adds laws! The bread and butter of AI modules.
/obj/item/ai_module/law
	desc = "An AI Module for programming laws to an AI."
	custom_materials = AI_MODULE_SAFE_MATERIALS

	/// The actual law programmed into the module
	var/law
	/// The laws list last time save_laws() was called
	VAR_PRIVATE/saved_law
	/// If TRUE, this board has sustained damage and must be repaired
	VAR_FINAL/ioned = FALSE
	/// If TRUE, this module will never be ioned by an ion storm.
	/// It also cannot be repaired by a multitool.
	var/ion_storm_immune = FALSE

/obj/item/ai_module/law/Initialize(mapload)
	. = ..()
	if(mapload && HAS_TRAIT(SSstation, STATION_TRAIT_UNIQUE_AI) && is_station_level(z) && handle_unique_ai() == SHOULD_QDEL_MODULE)
		return INITIALIZE_HINT_QDEL

/// Logs the installation of this module to the law change log and silicon log.
/obj/item/ai_module/law/log_install(mob/living/user, obj/machinery/ai_law_rack/rack)
	. = ..()
	log_law_change(user, "added law to [rack] ([rack.log_status()], text: [law], ioned: [ioned])")

/// Logs the uninstallation of this module to the law change log and silicon log.
/obj/item/ai_module/law/log_uninstall(mob/living/user, obj/machinery/ai_law_rack/rack)
	. = ..()
	log_law_change(user, "removed law from [rack] ([rack.log_status()], text: [law], ioned: [ioned])")

/obj/item/ai_module/law/examine(mob/user)
	. = ..()
	if(ioned)
		. += "This module has been damaged and should be repaired with a [EXAMINE_HINT("multitool")]."

	var/examine_laws = display_laws()
	if(examine_laws)
		. += "<br>[examine_laws]"

/obj/item/ai_module/law/multitool_act(mob/living/user, obj/item/tool)
	if(!ioned)
		return NONE
	balloon_alert(user, "repairing ion damage...")
	if(!tool.use_tool(ismachinery(loc) ? loc : src, user, 4 SECONDS, volume = 25, extra_checks = CALLBACK(src, PROC_REF(multitool_cb), loc, user, tool)))
		return ITEM_INTERACT_BLOCKING
	balloon_alert(user, "module repaired")
	set_ioned(FALSE)
	set_law(saved_law)
	saved_law = null
	return ITEM_INTERACT_SUCCESS

/obj/item/ai_module/law/proc/set_law(new_law)
	if(law == new_law)
		return
	law = new_law
	update_rack_laws()

/// Update any racks we're installed in
/obj/item/ai_module/law/proc/update_rack_laws()
	var/obj/machinery/ai_law_rack/base/rack_parent = astype(loc, /obj/machinery/ai_law_rack)?.get_parent_rack()
	rack_parent?.update_lawset()

/obj/item/ai_module/law/proc/multitool_cb(atom/start_loc, mob/living/user, obj/item/tool)
	PRIVATE_PROC(TRUE)
	if(!ioned)
		return FALSE
	if(loc != start_loc)
		return FALSE
	return TRUE

/// Updates the "ioned" stat of the module
/obj/item/ai_module/law/proc/set_ioned(new_ioned)
	if(!ioned)
		saved_law = law
	var/old_ioned = ioned
	ioned = new_ioned
	if(old_ioned == ioned)
		return
	update_appearance()

	if(ioned)
		add_atom_colour(COLOR_RED_GRAY, TEMPORARY_COLOUR_PRIORITY)
	else
		remove_atom_colour(TEMPORARY_COLOUR_PRIORITY, COLOR_RED_GRAY)

/obj/item/ai_module/law/attack_self(mob/user)
	. = ..()
	if(.)
		return

	var/displayed = display_laws()
	if(displayed)
		to_chat(user, boxed_message(displayed))
		. = TRUE
	if(can_configure(user) && user.is_holding(src))
		. = configure(user)

/// Determines if the user can configure this module.
/obj/item/ai_module/law/proc/can_configure(mob/user)
	return !ioned

/// Allows users to configure aspects of the module, if applicable.
/obj/item/ai_module/law/proc/configure(mob/user)
	return FALSE

/// Returns a text display of the laws for the module.
/obj/item/ai_module/law/proc/display_laws()
	return "<b>Programmed Law:</b><br>[law]"

/// What should this module do at mapload on a unique AI round?
/// By default it will terminate itself, requiring the station research new modules instead of being supplied them
/obj/item/ai_module/law/proc/handle_unique_ai()
	return SHOULD_QDEL_MODULE

/obj/item/ai_module/law/proc/apply_to_combined_lawset(datum/ai_laws/combined_lawset)
	if(law)
		combined_lawset.add_inherent_law(law, ioned = ioned)

/obj/item/ai_module/law/core
	/// Tracks what lawset this module came from
	/// Used for "grouping" core laws together for ion storms
	var/parent_lawset_type

/obj/item/ai_module/law/core/pre_user_uninstall_from_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	var/obj/machinery/ai_law_rack/base/parent_rack = rack.get_parent_rack()
	if(isnull(parent_rack) || rack != parent_rack)
		return // if we are a child, no stun

	for(var/mob/living/bot in assoc_to_values(parent_rack.linked_mobs))
		// removing core laws temporarily stuns the silicon to let people swap cores without immediately getting blasted
		if(!parent_rack.rack_stun(bot))
			continue
		to_chat(bot, span_userdanger("Core module removed. Recalculating directives..."))

/obj/item/ai_module/law/core/human_config
	var/base_law
	var/subject = "human being"

/obj/item/ai_module/law/core/human_config/configure(mob/user)
	base_law ||= (saved_law || law)
	var/new_beat = tgui_input_text(user, "Enter a new subject that the law is concerned with.", "Law Subject", subject, max_length = MAX_NAME_LEN)
	if(!new_beat || !user.is_holding(src))
		return FALSE
	subject = new_beat
	law = replacetext(base_law, "human being", subject)
	return TRUE

/obj/item/ai_module/law/core/ion_immune
	custom_materials = AI_MODULE_DANGEROUS_MATERIALS
	ion_storm_immune = TRUE

/obj/effect/spawner/round_default_module
	name = "ai default lawset spawner"
	icon = 'icons/hud/screen_gen.dmi'
	icon_state = "x2"
	color = COLOR_VIBRANT_LIME

/obj/effect/spawner/round_default_module/Initialize(mapload)
	. = ..()
	new /obj/item/ai_lawset/core(loc, get_round_default_lawset())

/// Holds multiple ai modules, inserting them all at once
/obj/item/ai_lawset
	name = "\improper AI module holder"
	desc = "A portable rack designed to hold, load, and withdraw multiple AI modules at once."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "lawset_holder"
	base_icon_state = "lawset_holder"
	inhand_icon_state = "electronic"
	lefthand_file = 'icons/mob/inhands/items/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items/devices_righthand.dmi'
	custom_materials = list(
		/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT,
		/datum/material/iron = SHEET_MATERIAL_AMOUNT,
		/datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT,
	)
	obj_flags = CONDUCTS_ELECTRICITY
	force = 6
	w_class = WEIGHT_CLASS_NORMAL
	throw_range = 6
	var/module_cap = 5
	var/base_offset = 8
	var/list/law_modules

/obj/item/ai_lawset/Initialize(mapload)
	. = ..()
	if(mapload && HAS_TRAIT(SSstation, STATION_TRAIT_UNIQUE_AI) && is_station_level(z) && handle_unique_ai() == SHOULD_QDEL_MODULE)
		. = INITIALIZE_HINT_QDEL
	else if(!init_modules())
		. = INITIALIZE_HINT_QDEL

/// What should this lawset do at mapload on a unique AI round?
/// By default it will terminate itself unless it matches the newly assigned round default lawset.
/obj/item/ai_lawset/proc/handle_unique_ai()
	return SHOULD_QDEL_MODULE

/obj/item/ai_lawset/proc/init_modules()
	law_modules = new(module_cap)
	return TRUE

/obj/item/ai_lawset/core
	/// Typepath to what lawset we spawn with
	var/datum/ai_lawset/law_typepath

/obj/item/ai_lawset/core/Initialize(mapload, datum/ai_lawset/new_law_typepath)
	if(new_law_typepath)
		src.law_typepath = new_law_typepath
	return ..()

/obj/item/ai_lawset/core/handle_unique_ai()
	if(law_typepath != get_round_default_lawset())
		return SHOULD_QDEL_MODULE

/obj/item/ai_lawset/core/init_modules()
	if(!law_typepath)
		return FALSE

	var/datum/ai_lawset/core_laws = GLOB.ai_lawsets[law_typepath]

	name = "\improper '[core_laws.name]' Core AI Module Set"
	law_modules = GLOB.ai_lawsets[law_typepath].make_modules(src)
	law_modules.len = max(module_cap, law_modules.len)
	module_cap = law_modules.len
	update_appearance()
	return TRUE

/obj/item/ai_lawset/examine(mob/user)
	. = ..()
	. += span_info("It currently carries the following modules:")
	for(var/obj/item/ai_module/module as anything in law_modules)
		if(isnull(module))
			. += span_info("&bull; Empty slot")
		else
			var/module_text = astype(module, /obj/item/ai_module/law)?.law || ""
			. += span_info("&bull; [module.name][module_text ? " - [module_text]" : ""]")

/obj/item/ai_lawset/core/examine(mob/user)
	. = ..()
	if(law_typepath)
		. += span_notice("Built for the \"[law_typepath::name]\" lawset, which [law_typepath::design_desc].")

/obj/item/ai_lawset/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone in law_modules)
		set_module(law_modules.Find(gone), null)

/obj/item/ai_lawset/ui_status(mob/user, datum/ui_state/state)
	if(issilicon(user))
		stack_trace("Silicon using ai lawset item, somehow")
		return UI_CLOSE

	return ..()

/obj/item/ai_lawset/atom_deconstruct(disassembled)
	. = ..()
	for(var/obj/item/ai_module/module in law_modules)
		module.forceMove(drop_location())

/obj/item/ai_lawset/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/ai_module))
		ui_interact(user)
		return ITEM_INTERACT_SUCCESS

	return NONE

/obj/item/ai_lawset/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "LawHolder")
		ui.open()

/obj/item/ai_lawset/proc/set_module(index, obj/item/ai_module/module)
	if(index < 1 || index > length(law_modules))
		return FALSE
	if(law_modules[index] && !isnull(module))
		stack_trace("Attempting to set module in a slot that is already occupied.")
		return FALSE

	law_modules[index] = module
	if(!QDELING(src))
		update_appearance()
	return TRUE

/obj/item/ai_lawset/update_overlays()
	. = ..()
	for(var/i in 1 to min(length(law_modules), 5))
		if(isnull(law_modules[i]))
			continue

		var/image/card = image(icon, "[base_icon_state]_card")
		card.pixel_z = base_offset + ((i - 1) * -4)
		. += card

/obj/item/ai_lawset/ui_data(mob/user)
	var/list/data = list()
	data["modules"] = list()
	for(var/obj/item/ai_module/module as anything in law_modules)
		data["modules"] += list(list(
			"name" = format_text(module?.name) || "Empty",
			"empty" = isnull(module),
			"law" = astype(module, /obj/item/ai_module/law)?.law || "",
			"is_law" = istype(module, /obj/item/ai_module/law),
		))
	data["holding_module"] = user.is_holding_item_of_type(/obj/item/ai_module) || user.is_tk_focused_item_of_type(/obj/item/ai_module)
	return data

/obj/item/ai_lawset/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/user = ui.user
	switch(action)
		if("insert_module")
			var/obj/item/ai_module/inserting = user.is_holding_item_of_type(/obj/item/ai_module) || user.is_tk_focused_item_of_type(/obj/item/ai_module)
			if(!istype(inserting))
				return FALSE

			var/index = clamp(params["index"], 1, module_cap)
			var/obj/item/ai_module/in_the_way = law_modules[index]
			if(!isnull(in_the_way) && (!IsReachableBy(user) || !user.put_in_hands(in_the_way)))
				in_the_way.forceMove(drop_location())

			if(user.is_holding(inserting))
				if(!user.transferItemToLoc(inserting, src))
					return FALSE
			else
				inserting.forceMove(src)

			set_module(index, inserting)
			balloon_alert(user, "[isnull(in_the_way) ? "inserted" : "replaced"] slot [index]")
			playsound(src, 'sound/items/deconstruct.ogg', 33, TRUE, SHORT_RANGE_SOUND_EXTRARANGE)
			return TRUE

		if("remove_module")
			var/index = clamp(params["index"], 1, module_cap)
			var/obj/item/ai_module/removed = law_modules[index]
			if(!istype(removed))
				return FALSE

			if(!IsReachableBy(user) || !user.put_in_hands(removed))
				removed.forceMove(drop_location())
			balloon_alert(user, "removed slot [index]")
			playsound(src, 'sound/items/deconstruct.ogg', 33, TRUE, SHORT_RANGE_SOUND_EXTRARANGE)
			return TRUE

#undef SHOULD_QDEL_MODULE
