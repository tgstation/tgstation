/// Gun component that lets you store ammo directly on the gun itself (like a shell holder)
/datum/component/gun_ammo_holder
	/// Represents our ammo holder, since we can hold rounds on the gun itself
	VAR_PRIVATE/obj/effect/abstract/gun_ammo_holder/holder
	/// The max number of bullets that contribute to overlay visuals - if set to 0, no overlays will be shown
	VAR_PRIVATE/overlay_limit = 0
	/// Whether the ammo holder should display a base overlay even when empty
	VAR_PRIVATE/base_overlay = FALSE

/**
 * Init args:
 * * slots - The number of ammo slots to create on the gun
 * * can_hold - A list of ammo types that can be stored in the ammo holder
 * * overlay_limit - The maximum number of bullets to show in the overlay - if set to 0, no overlays will be shown
 * * pre_fill_type - Optional, if supplied the ammo holder will be filled with this type of ammo
 */
/datum/component/gun_ammo_holder/Initialize(slots = 5, list/can_hold, overlay_limit = 0, base_overlay = FALSE, pre_fill_type)
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	var/atom/parent_atom = parent
	holder = new(parent_atom)
	parent_atom.create_storage(
		max_slots = slots,
		canhold = can_hold,
		rustle_sound = /datum/sound_effect/cig_pack_insert,
		remove_rustle_sound = /datum/sound_effect/cig_pack_pickup,
	)
	parent_atom.atom_storage.attack_hand_interact = FALSE
	parent_atom.atom_storage.set_real_location(holder)

	src.overlay_limit = overlay_limit
	src.base_overlay = base_overlay
	RegisterSignals(holder, list(COMSIG_ATOM_ENTERED, COMSIG_ATOM_EXITED), PROC_REF(update_parent))
	RegisterSignal(parent, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(add_ammo_overlay))
	RegisterSignal(parent, COMSIG_OBJ_DECONSTRUCT, PROC_REF(parent_deconstructed))

	if(pre_fill_type)
		for(var/i in 1 to slots)
			new pre_fill_type(holder)
		parent_atom.update_appearance()

/datum/component/gun_ammo_holder/Destroy()
	QDEL_NULL(holder)
	if(!QDELING(parent))
		astype(parent, /atom).update_appearance()
	return ..()

/datum/component/gun_ammo_holder/proc/update_parent(...)
	SIGNAL_HANDLER

	astype(parent, /atom).update_appearance()

/datum/component/gun_ammo_holder/proc/add_ammo_overlay(datum/source, list/overlays)
	SIGNAL_HANDLER

	if(base_overlay)
		overlays += "[astype(parent, /atom).base_icon_state]_ammobase"

	var/num_bullets = min(overlay_limit, length(holder?.contents))
	if(num_bullets >= 1)
		overlays += "[astype(parent, /atom).base_icon_state]_ammo[num_bullets]"

/datum/component/gun_ammo_holder/proc/parent_deconstructed(...)
	SIGNAL_HANDLER

	var/atom/droploc = astype(parent, /atom).drop_location()
	for(var/obj/item/thing in holder)
		thing.forceMove(droploc)

// Abstract place to serve as ammo storage in a place that isn't the gun itself
/obj/effect/abstract/gun_ammo_holder
	name = "ammo holder"
	density = FALSE
	invisibility = INVISIBILITY_ABSTRACT
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/abstract/gun_ammo_holder/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	return loc.IsContainedAtomAccessible(contained, user)
