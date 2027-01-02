/datum/preference/choiced/language
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "language"
	savefile_identifier = PREFERENCE_CHARACTER
	should_generate_icons = TRUE
	should_update_preview = FALSE
	/// Languages always available regardless of roundstart species choices
	var/list/bonus_languages = list(
		/datum/language/spinwarder,
		/datum/language/uncommon,
	)

/datum/preference/choiced/language/create_default_value()
	return "Random"

/datum/preference/choiced/language/is_accessible(datum/preferences/preferences)
	if (!..())
		return FALSE

	return /datum/quirk/bilingual::name in preferences.all_quirks

/datum/preference/choiced/language/icon_for(value)
	var/datum/language/lang = GLOB.language_types_by_name[value]
	if(lang)
		var/datum/universal_icon/lang_icon = uni_icon(lang.icon, lang.icon_state)
		lang_icon.scale(32, 32)
		return lang_icon

	var/datum/universal_icon/unknown = uni_icon('icons/ui/chat/language.dmi', "unknown")
	unknown.scale(32, 32)
	return unknown

/datum/preference/choiced/language/init_possible_values()
	var/list/languages = list()
	for(var/datum/language/language_type as anything in get_selectable_languages())
		languages |= language_type::name

	return list("Random") + sortTim(languages, GLOBAL_PROC_REF(cmp_text_asc))

/datum/preference/choiced/language/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/datum/preference/choiced/language/proc/get_selectable_languages()
	var/list/uncommon_roundstart_languages = list()
	for(var/species_id in get_selectable_species())
		var/datum/species/species_type = GLOB.species_list[species_id]
		var/datum/language_holder/temp_holder = GLOB.prototype_language_holders[species_type::species_language_holder]
		uncommon_roundstart_languages |= assoc_to_keys(temp_holder.spoken_languages)

	uncommon_roundstart_languages |= bonus_languages
	uncommon_roundstart_languages -= /datum/language/common
	return uncommon_roundstart_languages

/datum/preference/toggle/language_speakable
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "language_speakable"
	savefile_identifier = PREFERENCE_CHARACTER
	default_value = TRUE
	can_randomize = FALSE
	should_update_preview = FALSE

/datum/preference/toggle/language_speakable/is_accessible(datum/preferences/preferences)
	if(!..())
		return FALSE

	return /datum/quirk/bilingual::name in preferences.all_quirks

/datum/preference/toggle/language_speakable/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/datum/preference/choiced/language_skill
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "language_skill"
	savefile_identifier = PREFERENCE_CHARACTER
	can_randomize = FALSE
	should_update_preview = FALSE

/datum/preference/choiced/language_skill/create_default_value()
	return "100%"

/datum/preference/choiced/language_skill/is_accessible(datum/preferences/preferences)
	if(!..())
		return FALSE
	if(preferences.read_preference(/datum/preference/toggle/language_speakable))
		return FALSE

	return /datum/quirk/bilingual::name in preferences.all_quirks

/datum/preference/choiced/language_skill/init_possible_values()
	return list("100%", "75%", "50%", "33%", "25%", "10%")

/datum/preference/choiced/language_skill/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/datum/preference/choiced/csl_strength
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "csl_strength"
	savefile_identifier = PREFERENCE_CHARACTER
	can_randomize = FALSE
	should_update_preview = FALSE

/datum/preference/choiced/csl_strength/create_default_value()
	return get_choices()[1]

/datum/preference/choiced/csl_strength/is_accessible(datum/preferences/preferences)
	return ..() && (/datum/quirk/csl::name in preferences.all_quirks)

/datum/preference/choiced/csl_strength/init_possible_values()
	return list("75%", "50%", "25%")

/datum/preference/choiced/csl_strength/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return
