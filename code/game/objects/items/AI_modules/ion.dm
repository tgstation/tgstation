/obj/item/ai_module/law/damaged
	name = "damaged Core AI Module"
	desc = "An AI Module for programming laws to an AI. It looks slightly damaged."

/obj/item/ai_module/law/damaged/Initialize(mapload)
	. = ..()
	set_ioned(TRUE)

/obj/item/ai_module/law/damaged/apply_to_combined_lawset(datum/ai_laws/combined_lawset)
	combined_lawset.add_inherent_law(law, ioned = TRUE)

/obj/item/ai_module/law/damaged/proc/gen_laws()
	law = generate_ion_law()

/obj/item/ai_module/law/damaged/on_rack_install(obj/machinery/ai_law_rack/rack)
	gen_laws()

/obj/item/ai_module/law/damaged/multitool_act(mob/living/user, obj/item/tool)
	balloon_alert(user, "repairing ion damage..?")
	if(!tool.use_tool(ismachinery(loc) ? loc : src, user, 4 SECONDS, volume = 25, extra_checks = CALLBACK(src, PROC_REF(multitool_cb), loc, user, tool)))
		return ITEM_INTERACT_BLOCKING
	balloon_alert(user, "module repaired..?")
	if(ismachinery(loc))
		gen_laws()
		update_rack_laws()
	return ITEM_INTERACT_SUCCESS

// Not a "real module", but represents a slot being damaged
/obj/item/ai_module/law/dead_slot
	name = "damaged module slot"
	can_secure = FALSE
	can_weld = FALSE
	can_remove_by_hand = FALSE
	item_flags = ABSTRACT

/obj/item/ai_module/law/dead_slot/Initialize(mapload)
	. = ..()
	set_ioned(TRUE)

/obj/item/ai_module/law/dead_slot/apply_to_combined_lawset(datum/ai_laws/combined_lawset)
	if(law)
		combined_lawset.add_inherent_law(law, ioned = TRUE)

/obj/item/ai_module/law/dead_slot/on_rack_uninstall(obj/machinery/ai_law_rack/rack)
	if(!QDELING(src))
		qdel(src)

/obj/item/ai_module/law/dead_slot/multitool_act(mob/living/user, obj/item/tool)
	balloon_alert(user, "repairing ion damage...")
	if(!tool.use_tool(ismachinery(loc) ? loc : src, user, 4 SECONDS, volume = 25, extra_checks = CALLBACK(src, PROC_REF(multitool_cb), loc, user, tool)))
		return ITEM_INTERACT_BLOCKING
	balloon_alert(user, "slot repaired")
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/ai_module/law/dead_slot/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if(!ismachinery(loc) && !QDELING(src))
		qdel(src)

/obj/item/ai_module/law/toy_ai // -- Incoming //No actual reason to inherit from ion boards here, either. *sigh* ~Miauw
	name = "toy AI"
	desc = "A little toy model AI core with real law uploading action!" //Note: subtle tell
	icon = 'icons/obj/toys/toy.dmi'
	icon_state = "AI"

/obj/item/ai_module/law/toy_ai/Initialize(mapload)
	. = ..()
	set_ioned(TRUE)

/obj/item/ai_module/law/toy_ai/apply_to_combined_lawset(datum/ai_laws/combined_lawset)
	if(law)
		combined_lawset.add_supplied_law(law, ioned = TRUE)

/obj/item/ai_module/law/toy_ai/configure(mob/user) // melbert todo : cannot configure while ioned
	. = TRUE
	law = generate_ion_law()
	to_chat(user, span_notice("You press the button on [src]."))
	playsound(user, 'sound/machines/click.ogg', 20, TRUE)
	src.loc.visible_message(span_warning("[icon2html(src, viewers(loc))] [law]"))

/obj/item/ai_module/law/toy_ai/multitool_act(mob/living/user, obj/item/tool)
	return NONE
