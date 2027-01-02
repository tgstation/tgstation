/datum/status_effect/ghoul
	id = "ghoul"
	status_type = STATUS_EFFECT_UNIQUE
	duration = STATUS_EFFECT_PERMANENT
	alert_type = null
	/// The new max health value set for the ghoul, if supplied
	var/new_max_health
	/// What, if any, stamina modifier we applied to the ghoul mob
	var/stamina_mod_applied
	/// An optional callback invoked when a ghoul is made (on_apply)
	var/datum/callback/on_made_callback
	/// An optional callback invoked when a goul is unghouled (on_removed)
	var/datum/callback/on_lost_callback
	/// Do we remove ghoulification on death
	var/remove_on_death = TRUE

/datum/status_effect/ghoul/Destroy()
	on_made_callback = null
	on_lost_callback = null
	return ..()

/datum/status_effect/ghoul/on_creation(
	mob/living/new_owner,
	new_max_health,
	datum/callback/on_made_callback,
	datum/callback/on_lost_callback,
)

	src.new_max_health = new_max_health
	src.on_made_callback = on_made_callback
	src.on_lost_callback = on_lost_callback
	return ..()

/datum/status_effect/ghoul/on_apply()
	if(!ishuman(owner))
		return FALSE

	RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(clear_ghoul_status))
	owner.revive(ADMIN_HEAL_ALL) // Have to do an admin heal here, otherwise they'll likely just die due to missing organs or limbs

	if(new_max_health)
		if(new_max_health < owner.maxHealth)
			stamina_mod_applied = (new_max_health / owner.maxHealth)
			MODIFY_PHYSIOLOGY(owner, STAMINA, stamina_mod_applied)
		owner.setMaxHealth(new_max_health)
		owner.health = new_max_health

	on_made_callback?.Invoke(owner)
	ADD_TRAIT(owner, TRAIT_FAKEDEATH, TRAIT_STATUS_EFFECT(id))
	owner.become_husk(TRAIT_STATUS_EFFECT(id))
	owner.apply_status_effect(/datum/status_effect/desensitized, TRAIT_STATUS_EFFECT(id), DESENSITIZED_THRESHOLD * 0.2)

	return TRUE

/datum/status_effect/ghoul/on_remove()
	. = ..()
	if(new_max_health)
		if(isnum(stamina_mod_applied))
			MODIFY_PHYSIOLOGY(owner, STAMINA, 1 / stamina_mod_applied)
		owner.setMaxHealth(initial(owner.maxHealth))

	on_lost_callback?.Invoke(owner)
	REMOVE_TRAIT(owner, TRAIT_FAKEDEATH, TRAIT_STATUS_EFFECT(id))
	owner.cure_husk(TRAIT_STATUS_EFFECT(id))
	owner.remove_status_effect(/datum/status_effect/desensitized, TRAIT_STATUS_EFFECT(id))

	UnregisterSignal(owner, COMSIG_LIVING_DEATH)

/datum/status_effect/ghoul/proc/clear_ghoul_status(...)
	SIGNAL_HANDLER
	if(remove_on_death)
		qdel(src)

/datum/status_effect/ghoul/remove_effect_on_heal(datum/source, heal_flags)
	. = ..()
	// aheal always removes this even when it should never
	owner.become_husk(TRAIT_STATUS_EFFECT(id))

/datum/status_effect/ghoul/heretic
	alert_type = /atom/movable/screen/alert/status_effect/ghoul
	/// Reference to the master of the ghoul's mind
	var/datum/mind/master_mind

/datum/status_effect/ghoul/heretic/Destroy()
	master_mind = null
	return ..()

/datum/status_effect/ghoul/heretic/on_creation(
	mob/living/new_owner,
	new_max_health,
	datum/callback/on_made_callback,
	datum/callback/on_lost_callback,
	datum/mind/master_mind,
)
	src.master_mind = master_mind
	. = ..()
	if(master_mind)
		linked_alert.desc += " You are an eldritch monster reanimated to serve its master, [master_mind]."
	if(isnum(new_max_health))
		if(new_max_health > initial(new_owner.maxHealth))
			linked_alert.desc += " You are stronger in this form."
		else
			linked_alert.desc += " You are more fragile in this form."

/datum/status_effect/ghoul/heretic/on_apply()
	. = ..()
	if(!.)
		return

	owner.add_faction(FACTION_HERETIC)
	ADD_TRAIT(owner, TRAIT_HERETIC_SUMMON, TRAIT_STATUS_EFFECT(id))

	if(owner.mind)
		var/datum/antagonist/heretic_monster/heretic_monster = owner.mind.add_antag_datum(/datum/antagonist/heretic_monster)
		heretic_monster.set_owner(master_mind)
		owner.mind.remove_antag_datum(/datum/antagonist/cult)

/datum/status_effect/ghoul/heretic/on_remove()
	. = ..()
	owner.remove_faction(FACTION_HERETIC)
	owner.mind?.remove_antag_datum(/datum/antagonist/heretic_monster)
	REMOVE_TRAIT(owner, TRAIT_HERETIC_SUMMON, TRAIT_STATUS_EFFECT(id))

/atom/movable/screen/alert/status_effect/ghoul
	name = "Flesh Servant"
	desc = "You are a Ghoul!"
	icon_state = "heretic_template"
	overlay_state = "mind_control"
