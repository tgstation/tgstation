/datum/quirk/csl
	name = "Culturally Estranged"
	desc = "You never properly learned your native language - it's something you had to pick up along the way. \
		Some words will sound foreign, and you may drift to another language \
		when you are anxious or upset."
	icon = FA_ICON_LANDMARK_DOME
	quirk_flags = QUIRK_HIDE_FROM_SCAN
	value = -2
	gain_text = span_danger("You feel indifferent about your origins.")
	lose_text = span_notice("You feel a bit more patriotic.")
	medical_record_text = "Patient is CSL."
	/// What language typepath is our primary language?
	VAR_PRIVATE/native_language
	VAR_PRIVATE/cached_csl_strength

/datum/quirk/csl/add(client/client_source)
	cached_csl_strength = text2num(client_source?.prefs?.read_preference(/datum/preference/choiced/csl_strength)) || 90
	RegisterSignal(quirk_holder, COMSIG_SPECIES_GAIN, PROC_REF(remove_native))
	RegisterSignal(quirk_holder, COMSIG_MOB_SAY, PROC_REF(translate_parts))
	remove_native()

/datum/quirk/csl/remove()
	UnregisterSignal(quirk_holder, COMSIG_SPECIES_GAIN)
	UnregisterSignal(quirk_holder, COMSIG_MOB_SAY)
	restore_native()

/// Gets our native language from our list of spoken languages
/datum/quirk/csl/proc/get_native_language()
	var/list/language_pool = quirk_holder.get_language_holder()?.spoken_languages?.Copy()
	if(!length(language_pool))
		return // no languages to pick from at all?

	// If we have native languages set, prefer them
	var/list/prioritized_language_pool
	var/obj/item/organ/tongue/tongue = quirk_holder.get_organ_by_type(/obj/item/organ/tongue)
	if(length(tongue?.languages_native) > 0)
		prioritized_language_pool = language_pool & tongue.languages_native

	if(length(language_pool) < 1)
		return // guess we couldn't find one

	return length(prioritized_language_pool) > 0 ? prioritized_language_pool[1] : language_pool[1]

// Every time we change species we need to re-remove common from our list
/datum/quirk/csl/proc/remove_native(...)
	SIGNAL_HANDLER
	restore_native()
	native_language = get_native_language()
	quirk_holder.remove_language(native_language, UNDERSTOOD_LANGUAGE, LANGUAGE_SPECIES)
	quirk_holder.remove_language(native_language, UNDERSTOOD_LANGUAGE, LANGUAGE_ATOM)
	if(length(quirk_holder.get_understood_languages()) < 1)
		quirk_holder.grant_language(/datum/language/uncommon, SPOKEN_LANGUAGE|UNDERSTOOD_LANGUAGE, LANGUAGE_QUIRK)

	quirk_holder.grant_partial_language(native_language, cached_csl_strength, type)

/datum/quirk/csl/proc/restore_native()
	if(!native_language || QDELING(quirk_holder))
		return

	var/mob/living/carbon/carbon_quirk_holder = quirk_holder
	var/consider_species = istype(carbon_quirk_holder) && carbon_quirk_holder.dna.species
	var/datum/language_holder/prototype_holder
	if(consider_species)
		prototype_holder = GLOB.prototype_language_holders[carbon_quirk_holder.dna.species.species_language_holder]
	else
		prototype_holder = GLOB.prototype_language_holders[quirk_holder.initial_language_holder]

	if(LAZYACCESS(prototype_holder.spoken_languages, native_language))
		quirk_holder.grant_language(native_language, UNDERSTOOD_LANGUAGE, consider_species ? LANGUAGE_SPECIES : LANGUAGE_ATOM)

// At low sanity we translate everything to our native language
/datum/quirk/csl/proc/translate_parts(datum/source, list/say_args)
	SIGNAL_HANDLER

	if(say_args[SPEECH_FORCED] || isnull(native_language) || quirk_holder.mob_mood?.sanity > 75)
		return
	var/datum/language/another_language = pick(quirk_holder.get_language_holder().spoken_languages)

	// force speak language, add mutual bonuses so everyone else can understand
	say_args[SPEECH_LANGUAGE] = another_language
	say_args[SPEECH_MODS][LANGUAGE_MUTUAL_BONUS] ||= list()
	say_args[SPEECH_MODS][LANGUAGE_MUTUAL_BONUS][another_language] = max(round(8 * sqrt(quirk_holder.mob_mood?.sanity), 5), say_args[SPEECH_MODS][LANGUAGE_MUTUAL_BONUS][another_language])

/datum/quirk_constant_data/csl
	associated_typepath = /datum/quirk/csl
	customization_options = list(
		/datum/preference/choiced/csl_strength,
	)
