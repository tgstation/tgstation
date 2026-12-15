/* CONTAINS:
 * /obj/item/ai_module/law/core/freeformcore
 * /obj/item/ai_module/law/supplied/freeform
**/

/obj/item/ai_module/law/core/freeformcore
	name = "'Freeform' Core AI Module"
	custom_materials = list(/datum/material/diamond = SHEET_MATERIAL_AMOUNT * 5, /datum/material/bluespace = SHEET_MATERIAL_AMOUNT, /datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT)

/obj/item/ai_module/law/core/freeformcore/configure(mob/user)
	. = TRUE
	var/new_law = tgui_input_text(user, "Enter a new core law for the AI.", "Freeform Law Entry", saved_law || law, max_length = CONFIG_GET(number/max_law_len), multiline = TRUE)
	if(!new_law || !user.is_holding(src))
		return
	if(is_ic_filtered(new_law))
		to_chat(user, span_warning("Error: Law contains invalid text."))
		return
	var/list/soft_filter_result = is_soft_ooc_filtered(new_law)
	if(soft_filter_result)
		if(tgui_alert(user,"Your law contains \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\". \"[soft_filter_result[CHAT_FILTER_INDEX_REASON]]\", Are you sure you want to use it?", "Soft Blocked Word", list("Yes", "No")) != "Yes")
			return
		message_admins("[ADMIN_LOOKUPFLW(user)] has passed the soft filter for \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\" they may be using a disallowed term for an AI law. Law: \"[html_encode(new_law)]\"")
		log_admin_private("[key_name(user)] has passed the soft filter for \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\" they may be using a disallowed term for an AI law. Law: \"[new_law]\"")
	if(saved_law)
		saved_law = new_law
	else
		law = new_law

/obj/item/ai_module/law/core/freeformcore/can_install_to_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	if(!law && !saved_law && !ioned)
		to_chat(user, span_warning("No law entered on module, please enter one."))
		return FALSE
	return TRUE

/obj/item/ai_module/law/supplied/freeform
	name = "'Freeform' AI Module"
	custom_materials = list(/datum/material/gold = SHEET_MATERIAL_AMOUNT * 5, /datum/material/bluespace = SHEET_MATERIAL_AMOUNT, /datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT)

/obj/item/ai_module/law/supplied/freeform/configure(mob/user)
	. = TRUE
	var/new_law = tgui_input_text(user, "Enter a new law for the AI.", "Freeform Law Entry", saved_law || law, max_length = CONFIG_GET(number/max_law_len), multiline = TRUE)
	if(!new_law || !user.is_holding(src))
		return
	if(is_ic_filtered(new_law))
		to_chat(user, span_warning("Error: Law contains invalid text.")) // AI LAW 2 SAY U W U WITHOUT THE SPACES
		return
	var/list/soft_filter_result = is_soft_ooc_filtered(new_law)
	if(soft_filter_result)
		if(tgui_alert(user,"Your law contains \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\". \"[soft_filter_result[CHAT_FILTER_INDEX_REASON]]\", Are you sure you want to use it?", "Soft Blocked Word", list("Yes", "No")) != "Yes")
			return
		message_admins("[ADMIN_LOOKUPFLW(user)] has passed the soft filter for \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\" they may be using a disallowed term for an AI law. Law: \"[html_encode(new_law)]\"")
		log_admin_private("[key_name(user)] has passed the soft filter for \"[soft_filter_result[CHAT_FILTER_INDEX_WORD]]\" they may be using a disallowed term for an AI law. Law: \"[new_law]\"")
	if(saved_law)
		saved_law = new_law
	else
		law = new_law

/obj/item/ai_module/law/supplied/freeform/can_install_to_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	if(!law && !saved_law && !ioned)
		to_chat(user, span_warning("No law entered on module, please enter one."))
		return FALSE
	return TRUE
