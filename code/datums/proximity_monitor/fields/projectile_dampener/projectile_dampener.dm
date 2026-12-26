//Projectile dampening field that slows projectiles and lowers their damage for an energy cost deducted every 1/5 second.
/datum/proximity_monitor/advanced/bubble/projectile_dampener
	/// datum that holds the effects we apply on caught bullets
	var/datum/dampener_projectile_effects/bullet_effects

/datum/proximity_monitor/advanced/bubble/projectile_dampener/New(atom/_host, range, _ignore_if_not_on_turf = TRUE, atom/projector, edge_is_a_field = TRUE, datum/dampener_projectile_effects/effects_typepath = /datum/dampener_projectile_effects)
	bullet_effects = new effects_typepath()
	return ..()

/datum/proximity_monitor/advanced/bubble/projectile_dampener/get_effect_directions()
	return bullet_effects.get_field_effect_directions() || ..()

/datum/proximity_monitor/advanced/bubble/projectile_dampener/edit_effect(obj/effect/overlay/vis/field/visual_effect)
	bullet_effects.edit_effects(visual_effect)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/Destroy()
	bullet_effects = null
	return ..()

/datum/proximity_monitor/advanced/bubble/projectile_dampener/field_edge_crossed(atom/movable/movable, turf/location, turf/old_location)
	. = ..()
	if(bullet_effects.should_dampen(movable, src))
		determine_wobble(location)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/field_edge_uncrossed(atom/movable/movable, turf/old_location, turf/new_location)
	. = ..()
	if(bullet_effects.should_dampen(movable, src))
		determine_wobble(old_location)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/field_turf_crossed(atom/movable/movable, turf/old_location, turf/new_location)
	if(bullet_effects.should_dampen(movable, src))
		dampen_movable(movable)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/field_turf_uncrossed(atom/movable/movable, turf/old_location, turf/new_location)
	release_movable(movable)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/setup_field_turf(turf/target)
	for(var/atom/movable/possible_projectile as anything in target)
		field_turf_crossed(possible_projectile, null, target)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/cleanup_field_turf(turf/target)
	for(var/atom/movable/possible_projectile as anything in target)
		field_turf_uncrossed(possible_projectile, null, target)

///proc that applies the wobbly effect on point of bullet entry
/datum/proximity_monitor/advanced/bubble/projectile_dampener/proc/determine_wobble(turf/location)
	var/coord_x = location.x - host.x
	var/coord_y = location.y - host.y
	var/obj/effect/overlay/vis/field/my_field = edgeturf_effects["[coord_x],[coord_y]"]
	my_field?.set_wobbly(0.15 SECONDS)

/datum/proximity_monitor/advanced/bubble/projectile_dampener/proc/dampened_overlay_updated(atom/source, list/overlays)
	SIGNAL_HANDLER

	var/bullet_overlay = bullet_effects.get_bullet_overlay(source)
	if(!isnull(bullet_overlay))
		overlays += bullet_overlay

///a bullet has entered our field, apply the dampening effects to it
/datum/proximity_monitor/advanced/bubble/projectile_dampener/proc/dampen_movable(atom/movable/dampened)
	if(HAS_TRAIT_FROM(dampened, TRAIT_GOT_DAMPENED, REF(src)))
		return

	ADD_TRAIT(dampened, TRAIT_GOT_DAMPENED, REF(src))
	RegisterSignal(dampened, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(dampened_overlay_updated))
	SEND_SIGNAL(src, COMSIG_DAMPENER_CAPTURE, dampened)
	bullet_effects.dampen_movable(dampened, src)
	dampened.update_appearance()

///removing the effects after it has exited our field
/datum/proximity_monitor/advanced/bubble/projectile_dampener/proc/release_movable(atom/movable/dampened)
	if(!HAS_TRAIT_FROM(dampened, TRAIT_GOT_DAMPENED, REF(src)))
		return

	REMOVE_TRAIT(dampened, TRAIT_GOT_DAMPENED, REF(src))
	SEND_SIGNAL(src, COMSIG_DAMPENER_RELEASE, dampened)
	bullet_effects.release_movable(dampened, src)
	UnregisterSignal(dampened, COMSIG_ATOM_UPDATE_OVERLAYS)
	dampened.update_appearance()
