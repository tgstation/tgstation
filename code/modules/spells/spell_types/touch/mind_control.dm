/datum/action/cooldown/spell/touch/mind_control
	name = "Dominate Mind"
	desc = "This spell instills a directive in the mind of your victim that they must follow. \
		."
	button_icon_state = "gib"
	sound = 'sound/effects/magic/staff_healing.ogg'

	school = SCHOOL_TRANSMUTATION
	cooldown_time = 1 MINUTES
	cooldown_reduction_per_rank = 10 SECONDS

	invocation = "."

	hand_path = /obj/item/melee/touch_attack/mind_control
	antimagic_flags = MAGIC_RESISTANCE|MAGIC_RESISTANCE_MIND

	var/hypnophrase = ""

/datum/action/cooldown/spell/touch/mind_control/on_antimagic_triggered(obj/item/melee/touch_attack/hand, mob/living/victim, mob/living/carbon/caster)
	caster.adjust_drugginess(3 SECONDS)
	caster.adjust_confusion(3 SECONDS)
	if(HAS_TRAIT(caster, TRAIT_DUMB))
		caster.adjust_jitter(3 SECONDS)
		to_chat(caster, span_hypnophrase("Pretty colors..."))
	else
		to_chat(caster, span_danger("The spell rebounds and explodes in your face!"))

/datum/action/cooldown/spell/touch/mind_control/cast_on_hand_hit(obj/item/melee/touch_attack/hand, mob/living/victim, mob/living/carbon/caster)
	if(HAS_TRAIT(victim, TRAIT_MINDSHIELD))
		victim.Paralyze(3 SECONDS)
		if(iscarbon(victim))
			victim.adjust_organ_loss(ORGAN_SLOT_BRAIN, 20)
			to_chat(victim, span_userdanger("A wave of pain fills your head as [caster] reaches towards it!"))
		else
			to_chat(victim, span_userdanger("You are momentarily overwhelmed by a flood of sensation."))
		victim.balloon_alert(caster, "mind control failed!")
		return

	if(iscarbon(victim))
		var/mob/living/carbon/carbon_victim = victim
		carbon_victim.cure_trauma_type(/datum/brain_trauma/hypnosis, TRAUMA_RESILIENCE_MAGIC) //clear previous hypnosis
		caster.log_message("dominated [key_name(carbon_victim)] with the phrase '[hypnophrase]'", LOG_ATTACK, color="red")
		carbon_victim.log_message("has been dominated by the phrase '[hypnophrase]' casted by [key_name(caster)]", LOG_VICTIM, color="orange", log_globally = FALSE)
		carbon_victim.gain_trauma(/datum/brain_trauma/hypnosis, TRAUMA_RESILIENCE_SURGERY, hypnophrase)
	return TRUE

	if(iscyborg(victim))
		if(spell_level < 2)
			victim.balloon_alert(caster, "spell too weak to dominate cyborgs!")
			return
		var/mob/living/silicon/robot/cyborg_victim = victim
		if(cyborg_victim.shell)

		else
			cyborg_victim.notify_ai(AI_NOTIFICATION_CYBORG_DISCONNECTED)

/obj/item/melee/touch_attack/mind_control
	name = "\improper mind bending touch"
	desc = "Ready to bend the masses to my will!"
	icon = 'icons/obj/weapons/hand.dmi'
	icon_state = "mind_control"
	inhand_icon_state = "mind_control"

/obj/item/melee/touch_attack/mind_control/suicide_act(mob/living/user)

	user.visible_message(span_suicide("[user] spreads [user.p_their()] arms apart, lightning arcing between them! It looks like [user.p_theyre()] going out with a bang!"))
	user.say("SHIA KAZING!!", forced = "smite suicide")
	do_sparks(4, FALSE, get_turf(user))
	explosion(user, heavy_impact_range = 2, explosion_cause = src) //Cheap explosion imitation because putting detonate() here causes runtimes
	user.gib(DROP_ALL_REMAINS)
	qdel(src)
	return MANUAL_SUICIDE
