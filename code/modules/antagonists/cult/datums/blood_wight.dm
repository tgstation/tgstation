/datum/status_effect/ghoul/cult
	alert_type = /atom/movable/screen/alert/status_effect/blood_wight
	remove_on_death = FALSE
	/// What team do we belong to
	var/datum/team/cult/cult_team

/datum/status_effect/ghoul/cult/on_creation(
	mob/living/new_owner,
	new_max_health,
	datum/callback/on_made_callback,
	datum/callback/on_lost_callback,
	datum/team/cult/cult_team,
)
	src.cult_team = cult_team
	return ..()

/datum/status_effect/ghoul/cult/Destroy()
	cult_team = null
	return ..()

/datum/status_effect/ghoul/cult/on_apply()
	. = ..()
	owner.add_traits(list(
		TRAIT_BADDNA,
		TRAIT_CHUNKYFINGERS,
		TRAIT_NOBLOOD,
		TRAIT_NOGUNS,
		TRAIT_UNKNOWN_VOICE,
	), TRAIT_STATUS_EFFECT(id))
	owner.set_blood_volume(0)
	if(isnull(owner.mind))
		RegisterSignal(owner, COMSIG_MOB_MIND_INITIALIZED, PROC_REF(mind_initialized))

	RegisterSignal(owner, COMSIG_LIVING_UNARMED_ATTACK, PROC_REF(unarmed_attack))
	RegisterSignal(owner, COMSIG_ATOM_ATTACK_BASIC_MOB, PROC_REF(is_unarmed_attacked))
	RegisterSignal(owner, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(owner, COMSIG_PRE_MINDSHIELD_IMPLANT, PROC_REF(on_mindshield))
	RegisterSignal(owner, COMSIG_MOB_ANTAGONIST_REMOVED, PROC_REF(on_antagonist_removed))

/datum/status_effect/ghoul/cult/on_remove()
	. = ..()
	UnregisterSignal(owner, list(
		COMSIG_MOB_MIND_INITIALIZED,
		COMSIG_LIVING_UNARMED_ATTACK,
		COMSIG_ATOM_ATTACK_BASIC_MOB,
		COMSIG_ATOM_EXAMINE,
		COMSIG_PRE_MINDSHIELD_IMPLANT,
		COMSIG_MOB_ANTAGONIST_REMOVED,
	))
	owner.remove_traits(list(
		TRAIT_BADDNA,
		TRAIT_CHUNKYFINGERS,
		TRAIT_NOBLOOD,
		TRAIT_NOGUNS,
		TRAIT_UNKNOWN_VOICE,
	), TRAIT_STATUS_EFFECT(id))
	owner.mind?.remove_antag_datum(/datum/antagonist/cult)
	owner.set_blood_volume(max(owner.get_blood_volume(), owner.default_blood_volume * 0.25))

/datum/status_effect/ghoul/cult/proc/mind_initialized(...)
	SIGNAL_HANDLER
	owner.mind.add_antag_datum(/datum/antagonist/cult, cult_team)

/datum/status_effect/ghoul/cult/proc/unarmed_attack(datum/source, atom/attack_target, ...)
	SIGNAL_HANDLER

	if(istype(attack_target, /obj/structure/constructshell))
		INVOKE_ASYNC(src, PROC_REF(transfer_to_construct_shell), attack_target)
		return COMPONENT_CANCEL_ATTACK_CHAIN

	if(astype(attack_target, /mob/living/basic/construct)?.theme == THEME_CULT)
		INVOKE_ASYNC(src, PROC_REF(transfer_to_construct), attack_target)
		return COMPONENT_CANCEL_ATTACK_CHAIN

	return NONE

/// Handles transferring a wight (src.owner) to an incomplete construct shell
/datum/status_effect/ghoul/cult/proc/transfer_to_construct_shell(obj/structure/constructshell/shell)
	ASSERT(istype(shell))
	var/result = tgui_alert(owner, "Transfer your consciousness into the construct shell?", "Transfer Consciousness", list("Yes", "No"), timeout = 10 SECONDS)
	if(result != "Yes" || !check_shell(shell))
		return

	var/construct_class = show_radial_menu(owner, shell, GLOB.construct_radial_images, custom_check = CALLBACK(src, PROC_REF(check_shell), shell), require_near = TRUE, tooltips = TRUE)
	if(!construct_class || !check_shell(shell))
		return

	owner.log_message("[key_name(owner)] transferred consciousness into a construct shell", LOG_ATTACK, color = COLOR_CULT_RED, log_globally=FALSE)
	make_new_construct_from_class(
		construct_class = construct_class,
		theme = THEME_CULT,
		target = owner,
		cultoverride = !!IS_CULTIST(owner),
		loc_override = shell.loc,
	)
	owner.set_oxy_loss(200)
	owner.death()
	owner.investigate_log("transferred consciousness into a construct shell", INVESTIGATE_DEATHS)
	qdel(shell)

/datum/status_effect/ghoul/cult/proc/check_shell(obj/structure/constructshell/shell)
	if(QDELETED(src) || QDELETED(shell) || !owner.can_perform_action(shell))
		return FALSE

	return TRUE

/// Handles transferring a wight (src.owner) to a construct
/datum/status_effect/ghoul/cult/proc/transfer_to_construct(mob/living/basic/construct/construct)
	ASSERT(istype(construct))
	if(!isnull(construct.mind))
		to_chat(construct, span_cult_italic("That construct is already occupied by another consciousness."))
		return

	var/result = tgui_alert(owner, "Transfer your consciousness into the construct?", "Transfer Consciousness", list("Yes", "No"), timeout = 10 SECONDS)
	if(result != "Yes" || !check_construct(construct))
		return

	construct.log_message("[key_name(construct)] transferred consciousness into a construct", LOG_ATTACK, color = COLOR_CULT_RED, log_globally=FALSE)
	construct.investigate_log("transferred consciousness into a construct", INVESTIGATE_DEATHS)
	owner.revive(HEAL_ALL)
	owner.emote("gasp")
	construct.mind.transfer_to(owner)
	construct.dust(just_ash = TRUE,give_moodlet = FALSE)
	owner.log_message("[key_name(owner)] received consciousness from construct", LOG_VICTIM, color = COLOR_CULT_RED, log_globally=FALSE)

/datum/status_effect/ghoul/cult/proc/check_construct(mob/living/basic/construct/construct)
	if(QDELETED(src) || QDELETED(construct) || !owner.can_perform_action(construct) || !isnull(construct.mind))
		return FALSE

	return TRUE

/datum/status_effect/ghoul/cult/proc/is_unarmed_attacked(datum/source, mob/user, ...)
	SIGNAL_HANDLER

	if(astype(user, /mob/living/basic/construct)?.theme != THEME_CULT)
		return NONE

	INVOKE_ASYNC(src, PROC_REF(transfer_from_construct), user)
	return COMSIG_BASIC_ATTACK_CANCEL_CHAIN

/// Handles transferring a construct into a wight (src)
/datum/status_effect/ghoul/cult/proc/transfer_from_construct(mob/living/basic/construct/construct)
	ASSERT(istype(construct))
	if(!isnull(owner.mind))
		to_chat(construct, span_cult_italic("That blood wight's body is already occupied by another consciousness."))
		return

	var/result = tgui_alert(construct, "Transfer your consciousness into the blood wight?", "Transfer Consciousness", list("Yes", "No"), timeout = 10 SECONDS)
	if(result != "Yes" || !check_body(construct))
		return

	construct.log_message("[key_name(construct)] transferred consciousness into a blood wight body", LOG_ATTACK, color = COLOR_CULT_RED, log_globally=FALSE)
	construct.investigate_log("transferred consciousness into a blood wight", INVESTIGATE_DEATHS)
	owner.revive(HEAL_ALL)
	owner.emote("gasp")
	construct.mind.transfer_to(owner)
	construct.dust(just_ash = TRUE,give_moodlet = FALSE)
	owner.log_message("[key_name(owner)] received consciousness from construct", LOG_VICTIM, color = COLOR_CULT_RED, log_globally=FALSE)

/datum/status_effect/ghoul/cult/proc/check_body(mob/living/coming_in)
	if(QDELETED(src) || QDELETED(coming_in) || !coming_in.can_perform_action(owner) || !isnull(owner.mind))
		return FALSE

	return TRUE

/datum/status_effect/ghoul/cult/proc/on_examine(datum/source, mob/examiner, list/examine_list)
	SIGNAL_HANDLER

	if(astype(examiner, /mob/living/basic/construct)?.theme != THEME_CULT)
		return

	examine_list += span_cult_italic("You could transfer your consciousness into [owner] by clicking on it.")

/datum/status_effect/ghoul/cult/proc/on_mindshield(...)
	SIGNAL_HANDLER

	return COMPONENT_MINDSHIELD_RESISTED

/datum/status_effect/ghoul/cult/proc/on_antagonist_removed(datum/source, datum/antagonist/antag)
	SIGNAL_HANDLER

	// kills you if you get converted.
	// of course you also have zero blood, so good luck with that!
	if(istype(antag, /datum/antagonist/cult))
		remove_on_death = TRUE
		owner.set_oxy_loss(200)
		owner.death()
		owner.investigate_log("killed by being deconverted as a blood wight", INVESTIGATE_DEATHS)

/atom/movable/screen/alert/status_effect/blood_wight
	name = "Blood Wight"
	desc = "You are a Blood Wight! Serve the cult, listen to your humanoid masters."
	overlay_state = "mind_control"
	icon_state = "cult_sense"
