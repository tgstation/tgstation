///datum that holds the effects we have on bullet catching
/datum/dampener_projectile_effects
	///new projectiles speeds
	var/projectile_speed_multiplier = 1
	/// new projectiles damage
	var/projectile_damage_multiplier = 1
	/// new projectiles knockdown
	var/projectile_knockdown_multiplier = 1
	/// new projectiles stun
	var/projectile_stun_multiplier = 1
	/// new projectiles stamina damage
	var/projectile_stamina_multiplier = 1

/// If we apply to whatever movable
/datum/dampener_projectile_effects/proc/should_dampen(atom/movable/movable, datum/proximity_monitor/source)
	return isprojectile(movable)

/// Can be overridden to apply custom visual effects to the field
/datum/dampener_projectile_effects/proc/edit_effects(obj/effect/overlay/vis/field/visual_effect)
	return

/// Allows for custom fields for the proximity monitor to use (see [get_effect_directions()])
/datum/dampener_projectile_effects/proc/get_field_effect_directions()
	return

/// Return what overlay image should be used for bullets affected by this dampener
/// You can return null from this if you don't want an overlay to be applied
/datum/dampener_projectile_effects/proc/get_bullet_overlay(atom/movable/dampening)
	return image('icons/effects/fields.dmi', "projectile_dampen_effect")

/// What happens when we dampen a movable (usually a projectile)
/datum/dampener_projectile_effects/proc/dampen_movable(atom/movable/dampened, datum/proximity_monitor/source)
	if(!istype(dampened, /obj/projectile))
		return

	var/obj/projectile/bullet = dampened
	if(projectile_speed_multiplier != 0)
		bullet.speed *= projectile_speed_multiplier
	if(projectile_damage_multiplier != 0)
		bullet.damage *= projectile_damage_multiplier
	if(projectile_knockdown_multiplier != 0)
		bullet.knockdown *= projectile_knockdown_multiplier
	if(projectile_stamina_multiplier != 0)
		bullet.stamina *= projectile_stamina_multiplier
	if(projectile_stun_multiplier != 0)
		bullet.stun *= projectile_stun_multiplier

/// Reverses the effects applied by dampen_movable
/datum/dampener_projectile_effects/proc/release_movable(atom/movable/dampened, datum/proximity_monitor/source)
	if(!istype(dampened, /obj/projectile))
		return

	var/obj/projectile/bullet = dampened
	if(projectile_speed_multiplier != 0)
		bullet.speed /= projectile_speed_multiplier
	if(projectile_damage_multiplier != 0)
		bullet.damage /= projectile_damage_multiplier
	if(projectile_knockdown_multiplier != 0)
		bullet.knockdown /= projectile_knockdown_multiplier
	if(projectile_stamina_multiplier != 0)
		bullet.stamina /= projectile_stamina_multiplier
	if(projectile_stun_multiplier != 0)
		bullet.stun /= projectile_stun_multiplier

/datum/dampener_projectile_effects/peacekeeper
	projectile_speed_multiplier = 0.66
	projectile_damage_multiplier = 0.5
	projectile_knockdown_multiplier = 1
	projectile_stun_multiplier = 1
	projectile_stamina_multiplier = 1

/datum/dampener_projectile_effects/peacekeeper/get_bullet_overlay(atom/movable/dampening)
	return iscyborg(dampening) ? null : ..()

/datum/dampener_projectile_effects/peacekeeper/should_dampen(atom/movable/movable, datum/proximity_monitor/source)
	return ..() || iscyborg(movable)

/datum/dampener_projectile_effects/peacekeeper/dampen_movable(atom/movable/dampened, datum/proximity_monitor/source)
	. = ..()
	if(!iscyborg(dampened))
		return

	for(var/mob/living/mounted as anything in dampened.buckled_mobs)
		mounted.visible_message(
			span_warning("[mounted] is knocked off of [dampened] by the charge in [dampened.p_their()] chassis induced by the hyperkinetic dampener field!"),
			span_warning("You are knocked off of [dampened] by the charge in [dampened.p_their()] chassis induced by the hyperkinetic dampener field!"),
			visible_message_flags = ALWAYS_SHOW_SELF_MESSAGE,
		)
		mounted.Paralyze(1 SECONDS)
		dampened.unbuckle_mob(mounted)
		do_sparks(5, 0, dampened)

	ADD_TRAIT(dampened, TRAIT_CYBORG_CANNOT_BE_MOUNTED, REF(source))

/datum/dampener_projectile_effects/peacekeeper/release_movable(atom/movable/dampened, datum/proximity_monitor/source)
	. = ..()
	REMOVE_TRAIT(dampened, TRAIT_CYBORG_CANNOT_BE_MOUNTED, REF(source))

/datum/dampener_projectile_effects/modsuit
	projectile_speed_multiplier = 0.4
	projectile_damage_multiplier = 0.75
	projectile_knockdown_multiplier = 0.66
	projectile_stun_multiplier = 0.66
	projectile_stamina_multiplier = 0.66

/datum/dampener_projectile_effects/wizard

/datum/dampener_projectile_effects/wizard/get_field_effect_directions()
	return alist(
		SOUTH = image('icons/effects/fields.dmi', icon_state = "space_protection_south"),
		NORTH = image('icons/effects/fields.dmi', icon_state = "space_protection_north"),
		WEST =  image('icons/effects/fields.dmi', icon_state = "space_protection_west"),
		EAST = image('icons/effects/fields.dmi', icon_state = "space_protection_east"),
		NORTHWEST = image('icons/effects/fields.dmi', icon_state = "space_protection_northwest"),
		SOUTHWEST = image('icons/effects/fields.dmi', icon_state = "space_protection_southwest"),
		NORTHEAST = image('icons/effects/fields.dmi', icon_state = "space_protection_northeast"),
		SOUTHEAST = image('icons/effects/fields.dmi', icon_state = "space_protection_southeast"),
	)

/datum/dampener_projectile_effects/wizard/should_dampen(atom/movable/movable, datum/proximity_monitor/source)
	if(HAS_TRAIT(movable, TRAIT_TIME_STOP_IMMUNE))
		return FALSE
	if(ismob(movable))
		return FALSE
	if(isprojectile(movable))
		// magic projectiles must be exempt so the wizard themselves can use their own spells
		// and while we can have an exception here for the wizard's own projectiles (projectile.firer != source.host),
		// i would prefer if guns the wizard stole are affected by their own dampener, because rule of funny
		return !istype(movable, /obj/projectile/magic)
	if(!QDELETED(movable.throwing))
		return TRUE
	return FALSE

/datum/dampener_projectile_effects/wizard/get_bullet_overlay(atom/movable/dampening)
	return null

/datum/dampener_projectile_effects/wizard/edit_effects(obj/effect/overlay/vis/field/visual_effect)
	visual_effect.color = COLOR_MATRIX_BLACK_WHITE
	visual_effect.alpha *= 0.75

/datum/dampener_projectile_effects/wizard/dampen_movable(atom/movable/dampened, datum/proximity_monitor/source)
	. = ..()
	astype(dampened, /obj/projectile)?.paused = TRUE
	dampened.throwing?.paused = TRUE
	dampened.add_atom_colour(COLOR_MATRIX_INVERT, TEMPORARY_COLOUR_PRIORITY)

/datum/dampener_projectile_effects/wizard/release_movable(atom/movable/dampened, datum/proximity_monitor/source)
	. = ..()
	astype(dampened, /obj/projectile)?.paused = FALSE
	dampened.throwing?.paused = FALSE
	dampened.remove_atom_colour(TEMPORARY_COLOUR_PRIORITY)
