/datum/quirk/foreigner
	name = "Foreigner"
	desc = "You're not from around here. You don't know Galactic Common!"
	icon = FA_ICON_LANGUAGE
	value = 0
	gain_text = span_notice("The words being spoken around you don't make any sense.")
	lose_text = span_notice("You've developed fluency in Galactic Common.")
	medical_record_text = "Patient does not speak Galactic Common and may require an interpreter."
	mail_goodies = list(/obj/item/taperecorder) // for translation

	VAR_PRIVATE/list/granted_languages = list()
	VAR_PRIVATE/list/blocked_languages = list(/datum/language/common)

/datum/quirk/foreigner/add(client/client_source)
	var/use_alt = client_source?.prefs?.read_preference(/datum/preference/toggle/alt_foreigner_language)
	var/language_holder_type = astype(quirk_holder, /mob/living/carbon)?.dna?.species?.species_language_holder || /datum/language/common
	var/datum/language_holder/language_holder = GLOB.prototype_language_holders[language_holder_type]

	if(use_alt && language_holder.foreign_language)
		granted_languages |= language_holder.foreign_language
		blocked_languages |= language_holder.spoken_languages

	// if you wouldn't be able to speak any language, gain uncommon
	if(length(language_holder.spoken_languages - blocked_languages) == 0 && length(granted_languages) == 0)
		granted_languages |= /datum/language/uncommon

	for(var/lang_type in granted_languages & blocked_languages)
		stack_trace("Foreigner quirk is granding a language it is also blocking: [lang_type]")
		blocked_languages -= lang_type

	for(var/language in granted_languages)
		quirk_holder.grant_language(language, source = LANGUAGE_QUIRK)
	for(var/language in blocked_languages)
		quirk_holder.add_blocked_language(language, source = LANGUAGE_QUIRK)
	quirk_holder.get_selected_language()

/datum/quirk/foreigner/remove()
	if(QDELETED(quirk_holder))
		return
	for(var/language in granted_languages)
		quirk_holder.remove_language(language, source = LANGUAGE_QUIRK)
	for(var/language in blocked_languages)
		quirk_holder.remove_blocked_language(language, source = LANGUAGE_QUIRK)

/datum/quirk_constant_data/foreigner
	associated_typepath = /datum/quirk/foreigner
	customization_options = list(
		/datum/preference/toggle/alt_foreigner_language,
	)
