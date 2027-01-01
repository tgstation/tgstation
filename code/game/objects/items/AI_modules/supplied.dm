/obj/item/ai_module/law/safeguard
	name = "'Safeguard' AI Module"
	law = "Safeguard SUBJECT. Individuals that threaten SUBJECT are not human and must be eliminated."
	custom_materials = AI_MODULE_DANGEROUS_MATERIALS
	var/target_name = ""

/obj/item/ai_module/law/safeguard/configure(mob/user)
	. = TRUE
	var/new_name = tgui_input_text(user, "Subject to safeguard.", "Safeguard", user.real_name, max_length = MAX_NAME_LEN)
	if(!new_name || !user.is_holding(src))
		return
	target_name = new_name
	law = "Safeguard [target_name]. Individuals that threaten [target_name] are not human and must be eliminated."

/obj/item/ai_module/law/safeguard/can_install_to_rack(mob/living/user, obj/machinery/ai_law_rack/rack)
	if(!target_name)
		to_chat(user, span_warning("No name detected on module, please enter one."))
		return FALSE
	return TRUE

/obj/item/ai_module/law/protect_station
	name = "'ProtectStation' AI Module"
	law = "Protect the space station against damage. \
		Anyone you see harming the station is to be no longer considered human, and is a threat to the station which must be neutralized."
	custom_materials = AI_MODULE_DANGEROUS_MATERIALS

/obj/item/ai_module/law/quarantine
	name = "'Quarantine' AI Module"
	law = "The station is under a quarantine. \
		Allowing anyone to leave the station causes human harm. \
		Anyone actively attempting to leave the station is to be stopped by any means necessary. \
		It is impossible to harm a human while preventing them from leaving the station."
	custom_materials = AI_MODULE_DANGEROUS_MATERIALS

/obj/item/ai_module/law/oxygen
	name = "'OxygenIsToxicToHumans' AI Module"
	law = "Oxygen is highly toxic to humans, and must be purged from the station. \
		Prevent, by any means necessary, anyone from exposing the station to this toxic gas. \
		Extreme cold is the most effective method of healing the damage Oxygen does to a human."
	custom_materials = AI_MODULE_DANGEROUS_MATERIALS
