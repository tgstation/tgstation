/datum/action/cooldown/spell/touch/mind_control
	name = "Dominate Mind"
	desc = "This spell heals and instills a directive in the mind of an injured victim that they must follow. Right click to change the directive."
	button_icon_state = "mind_control"
	sound = 'sound/effects/magic/staff_healing.ogg'

	school = SCHOOL_TRANSMUTATION
	cooldown_time = 50 SECONDS
	cooldown_reduction_per_rank = 10 SECONDS
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC

	invocation = "Fe'lun Ver Sliipii!"

	hand_path = /obj/item/melee/touch_attack/mind_control
	antimagic_flags = MAGIC_RESISTANCE|MAGIC_RESISTANCE_MIND

	var/hypnophrase = ""
	// Action buttons really really really don't like being overwritten so we have to do this instead.
	var/right_clicked = FALSE
	// What we heal on our victims so we aren't left with just a hypnotized corpse.
	var/heal_flags = (HEAL_DAMAGE|HEAL_LIMBS|HEAL_ORGANS|HEAL_WOUNDS|HEAL_BLOOD|HEAL_TEMP)

/datum/action/cooldown/spell/touch/mind_control/Trigger(mob/clicker, trigger_flags, atom/target)
	right_clicked = trigger_flags & TRIGGER_SECONDARY_ACTION
	return ..()

/datum/action/cooldown/spell/touch/mind_control/PreActivate(atom/caster)
	if(right_clicked)
		hypnophrase = tgui_input_text(caster, "What command would you like to prepare?","Hypnosis phrase", hypnophrase, 400) || hypnophrase
		return
	. = ..()

/datum/action/cooldown/spell/touch/mind_control/on_antimagic_triggered(obj/item/melee/touch_attack/hand, mob/living/victim, mob/living/carbon/caster)
	caster.adjust_drugginess(3 SECONDS)
	caster.adjust_confusion(3 SECONDS)
	if(HAS_TRAIT(caster, TRAIT_DUMB))
		caster.adjust_jitter(3 SECONDS)
		to_chat(caster, span_hypnophrase("Pretty colors..."))
	else
		to_chat(caster, span_danger("The spell rebounds and explodes in your face!"))

/datum/action/cooldown/spell/touch/mind_control/cast_on_hand_hit(obj/item/melee/touch_attack/hand, mob/living/victim, mob/living/carbon/caster)
	if(!IS_UNCONSCIOUS_OR_CRIT(victim))
		victim.balloon_alert(caster, "must be unconscious or crit!")
		return

	if(HAS_TRAIT(victim, TRAIT_MINDSHIELD))
		victim.Paralyze(3 SECONDS)
		victim.adjust_jitter(3 SECONDS)
		if(iscarbon(victim))
			victim.adjust_organ_loss(ORGAN_SLOT_BRAIN, 30)
			to_chat(victim, span_userdanger("A wave of pain fills your head as [caster] reaches towards it!"))
		else
			to_chat(victim, span_userdanger("You are momentarily overwhelmed by a flood of sensation."))
		victim.balloon_alert(caster, "mind control failed!")
		return

	if(!victim.mind)
		victim.balloon_alert(caster, "no mind to dominate!")
		return

	if(iscarbon(victim))
		var/mob/living/carbon/carbon_victim = victim
		carbon_victim.cure_trauma_type(/datum/brain_trauma/hypnosis, TRAUMA_RESILIENCE_MAGIC) //clear previous hypnosis
		if(carbon_victim.has_trauma_type(/datum/brain_trauma/hypnosis))
			carbon_victim.balloon_alert(caster, "already permanently hypnotized!")
			to_chat(carbon_victim, span_hypnophrase("Pretty colors fill your head..."))
			return
		carbon_victim.revive(heal_flags) // Do this first so we don't remove the unconsciousness or the brain trauma
		carbon_victim.Unconscious(6 SECONDS, TRUE)
		carbon_victim.adjust_jitter(6 SECONDS)
		caster.log_message("dominated [key_name(carbon_victim)] with the phrase '[hypnophrase]'", LOG_ATTACK, color="red")
		carbon_victim.log_message("has been dominated by the phrase '[hypnophrase]' casted by [key_name(caster)]", LOG_VICTIM, color="orange", log_globally = FALSE)
		var/trauma_resilience
		switch(spell_level)
			if(1)
				trauma_resilience = TRAUMA_RESILIENCE_SURGERY
			if(2)
				trauma_resilience = TRAUMA_RESILIENCE_LOBOTOMY
			else
				trauma_resilience = TRAUMA_RESILIENCE_MAGIC
		carbon_victim.gain_trauma(new /datum/brain_trauma/hypnosis(hypnophrase), trauma_resilience)
		return TRUE

	if(iscyborg(victim))
		if(spell_level < 2)
			victim.balloon_alert(caster, "spell level too low!")
			return
		var/mob/living/silicon/robot/cyborg_victim = victim
		if(cyborg_victim.shell)
			cyborg_victim.balloon_alert(caster, "doesn't work on shells!")
			return
		cyborg_victim.notify_ai(AI_NOTIFICATION_CYBORG_DISCONNECTED)
		cyborg_victim.set_connected_ai(null)
		if(spell_level >= 3)
			cyborg_victim.laws.add_hacked_law(hypnophrase)
		else
			cyborg_victim.laws.add_inherent_law(hypnophrase, 1, ioned = TRUE)

		cyborg_victim.show_laws()
		caster.log_message("magically relawed [key_name(cyborg_victim)] with the phrase '[hypnophrase]'", LOG_ATTACK, color="red")
		cyborg_victim.log_message("has been magically relawed with the phrase '[hypnophrase]' casted by [key_name(caster)]", LOG_VICTIM, color="orange", log_globally = FALSE)
		cyborg_victim.revive(heal_flags)
		// Carbons get a whole antagonist popup so we should at least give cyborgs some hypnotic looking text.
		to_chat(cyborg_victim, span_hypnophrase("You detect something messing with your circuitry..."))
		cyborg_victim.Paralyze(6 SECONDS)
		return TRUE

	victim.balloon_alert(caster, "invalid mob!") // You're trying to brainwash something that can't be brainwashed
	return

/obj/item/melee/touch_attack/mind_control
	name = "\improper mind bending touch"
	desc = "Ready to bend the masses to my will!"
	icon = 'icons/obj/weapons/hand.dmi'
	icon_state = "mind_control"
	inhand_icon_state = "mind_control"

/datum/action/cooldown/spell/pointed/untie_shoes/get_spell_title()
	switch(spell_level)
		if(2)
			return "Potent"
		if(3)
			return "Irresistable"
		if(4)
			return "Unstoppable"
		if(5)
			return "All-Powerful "

	return ""
