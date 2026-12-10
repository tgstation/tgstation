/obj/item/translator_module
	name = "translator module"
	desc = "Allows the commonly challenged to speak to their crewmates."
	icon = 'icons/map_icons/items/encryptionkey.dmi'
	icon_state = "/obj/item/encryptionkey"
	w_class = WEIGHT_CLASS_TINY
	initial_language_holder = /datum/language_holder/translator_module

	/// The language to translate what the user is saying
	var/final/datum/language/selected_outgoing
	/// The language to translate what the user is hearing
	var/final/datum/language/selected_incoming

	VAR_PROTECTED/final/obj/item/radio/owner = null

/obj/item/translator_module/Initialize(mapload)
	. = ..()
	var/datum/language_holder/holder = get_language_holder()
	selected_outgoing = holder.get_random_understood_language()
	selected_incoming = holder.get_random_spoken_language()

/obj/item/translator_module/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if(loc != owner)
		on_uninstalled()
		owner = null
	if(istype(loc, /obj/item/radio))
		owner = loc
		on_installed()

/obj/item/translator_module/proc/on_installed()
	SHOULD_CALL_PARENT(TRUE)
	RegisterSignal(owner, COMSIG_ITEM_EQUIPPED, PROC_REF(on_owner_equipped))
	RegisterSignal(owner, COMSIG_ITEM_DROPPED, PROC_REF(on_owner_dropped))
	RegisterSignal(owner, COMSIG_ATOM_EMP_ACT, PROC_REF(on_owner_emp))

/obj/item/translator_module/proc/on_uninstalled()
	SHOULD_CALL_PARENT(TRUE)
	UnregisterSignal(owner, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED, COMSIG_ATOM_EMP_ACT))

/obj/item/translator_module/proc/on_owner_equipped(datum/source, mob/user, slot, initial)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)
	if(!(slot & owner.slot_flags))
		return

	RegisterSignal(user, COMSIG_MOB_SAY, PROC_REF(on_mob_say))
	RegisterSignal(user, COMSIG_MOVABLE_PRE_HEAR, PROC_REF(on_mob_hear))
	if(initial)
		var/datum/language/user_language = user.get_selected_language()
		if(has_language(user_language, UNDERSTOOD_LANGUAGE))
			owner.set_broadcasting(FALSE)
			owner.set_listening(FALSE)
		else if(can_speak_language(user_language))
			selected_incoming = user_language

/obj/item/translator_module/proc/on_owner_dropped(datum/source, mob/living/user)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	UnregisterSignal(user, list(COMSIG_MOB_SAY, COMSIG_MOVABLE_PRE_HEAR))

/obj/item/translator_module/proc/on_owner_emp(datum/source, severity, protection)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	if(protection & EMP_PROTECT_SELF)
		return

	var/datum/language_holder/holder = get_language_holder()
	selected_outgoing = holder.get_random_understood_language()
	selected_incoming = holder.get_random_spoken_language()

/obj/item/translator_module/proc/on_mob_say(mob/living/source, list/say_args)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	if(!isnull(say_args[SPEECH_MODS][LANGUAGE_EXTENSION]))
		return
	if(!owner.is_on() || !owner.get_broadcasting())
		return
	// say_args[SPEECH_MODS][HEADSET_TRANSLATED] ||= say_args[SPEECH_LANGUAGE]
	if(can_speak_language(say_args[SPEECH_LANGUAGE]))
		say_args[SPEECH_LANGUAGE] = selected_outgoing

/obj/item/translator_module/proc/on_mob_hear(mob/living/source, list/hear_args)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	if(!owner.is_on() || !owner.get_listening())
		return

	if(hear_args[HEARING_LANGUAGE] == selected_outgoing)
		// hear_args[HEARING_MESSAGE_MODE][HEADSET_TRANSLATED] ||= hear_args[HEARING_LANGUAGE]
		hear_args[HEARING_LANGUAGE] = selected_incoming

/datum/language_holder/translator_module
	understood_languages = list(/datum/language/common = list(LANGUAGE_ATOM))
	spoken_languages = list(
		/datum/language/draconic = list(LANGUAGE_ATOM),
		/datum/language/moffic = list(LANGUAGE_ATOM),
		/datum/language/calcic = list(LANGUAGE_ATOM),
		/datum/language/nekomimetic = list(LANGUAGE_ATOM),
		/datum/language/voltaic = list(LANGUAGE_ATOM),
		/datum/language/slime = list(LANGUAGE_ATOM),
		/datum/language/carptongue = list(LANGUAGE_ATOM),
	)
