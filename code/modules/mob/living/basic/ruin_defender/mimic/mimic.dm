#define CANT_INSERT_FULL -1
/// Mimics can't be made out of these objects
GLOBAL_LIST_INIT(animatable_blacklist, typecacheof(list(
	/obj/structure/table,
	/obj/structure/cable,
	/obj/structure/window,
	/obj/structure/blob,
)))

/mob/living/basic/mimic
	abstract_type = /mob/living/basic/mimic
	response_help_continuous = "touches"
	response_help_simple = "touch"
	response_disarm_continuous = "pushes"
	response_disarm_simple = "push"
	speed = 6
	maxHealth = 250
	health = 250
	gender = NEUTER
	mob_biotypes = MOB_MINERAL
	pass_flags = PASSFLAPS
	melee_damage_lower = 8
	melee_damage_upper = 12
	attack_sound = 'sound/items/weapons/punch1.ogg'
	speak_emote = list("creaks")

	unsuitable_cold_damage = 0
	unsuitable_heat_damage = 0
	unsuitable_atmos_damage = 0

	faction = list(FACTION_MIMIC)
	basic_mob_flags = DEL_ON_DEATH
	combat_mode = TRUE
	physiology = list(STAMINA = 0)
	/// can we stun people on hit
	var/knockdown_people = FALSE

/mob/living/basic/mimic/melee_attack(mob/living/carbon/target, list/modifiers, ignore_cooldown)
	. = ..()
	if(!. || !knockdown_people || !prob(15) || !istype(target))
		return
	target.Paralyze(4 SECONDS)
	target.visible_message(span_danger("\The [src] knocks down \the [target]!"), \
		span_userdanger("\The [src] knocks you down!"))


// ****************************
// CRATE MIMIC
// ****************************

// Aggro when you try to open them. Will also pickup loot when spawns and drop it when dies.
/mob/living/basic/mimic/crate
	name = "crate"
	desc = "A very hostile rectangular steel crate."
	icon = 'icons/obj/storage/crates.dmi'
	icon_state = "crate"
	base_icon_state = "crate"
	icon_living = "crate"
	attack_verb_continuous = "bites"
	attack_verb_simple = "bite"
	speak_emote = list("clatters")
	layer = BELOW_MOB_LAYER
	ai_controller = /datum/ai_controller/basic_controller/mimic_crate
	/// are we open
	var/opened = FALSE
	/// max mob size
	var/max_mob_size = MOB_SIZE_HUMAN
	/// can we be opened or closed, if false we can
	var/locked = FALSE
	/// action to lock us
	var/datum/action/innate/mimic_lock/lock
	///A cap for items in the mimic. Prevents the mimic from eating enough stuff to cause lag when opened.
	var/storage_capacity = 50
	///A cap for mobs. Mobs count towards the item cap. Same purpose as above.
	var/mob_storage_capacity = 10
	///Nullspaced crate that we are pretending to be
	var/atom/movable/crate = /obj/structure/closet/crate

// Pickup loot
/mob/living/basic/mimic/crate/Initialize(mapload)
	. = ..()
	lock = new
	lock.Grant(src)
	ADD_TRAIT(src, TRAIT_AI_PAUSED, INNATE_TRAIT)
	ai_controller?.force_ai_off() //start inert, let gullible people pull us into cargo or something and then go nuts when opened
	if(mapload) //eat shit
		for(var/obj/item/item in loc)
			item.forceMove(src)

	crate = new crate(null) // Nullspaced so we don't accidentally spew it out when opening
	icon = crate.icon
	icon_state = crate.icon_state
	base_icon_state = crate.base_icon_state
	icon_living = icon_state

/mob/living/basic/mimic/crate/Destroy()
	QDEL_NULL(crate)
	lock = null
	return ..()

/mob/living/basic/mimic/crate/attack_hand(mob/living/carbon/human/user, list/modifiers)
	if(user.combat_mode)
		return ..()
	if(trigger())
		to_chat(user, span_danger("As you try to open [src] it [length(contents) ? "stiffens up and " : ""]nearly clamps down on your fingers!"))
		return TRUE
	toggle_open(user)
	return TRUE

/mob/living/basic/mimic/crate/melee_attack(mob/living/carbon/target, list/modifiers, ignore_cooldown)
	. = ..()
	toggle_open() // show our cool lid at the dumbass humans

/mob/living/basic/mimic/crate/proc/trigger()
	if(isnull(ai_controller) || client)
		return FALSE
	if(ai_controller.ai_status != AI_STATUS_OFF)
		return FALSE
	visible_message(span_danger("[src] starts to move!"))
	REMOVE_TRAIT(src, TRAIT_AI_PAUSED, INNATE_TRAIT)
	ai_controller.clear_forced_off()
	if(length(contents))
		locked = TRUE //if this was a crate with loot then we dont want people to just leftclick it to open it then bait it somewhere and steal its loot
	return TRUE

/mob/living/basic/mimic/crate/on_damage_loss_changed(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0)
		trigger()
	return ..()

/mob/living/basic/mimic/crate/death()
	var/obj/structure/closet/crate/lootbox = new(get_turf(src))
	// Put loot in crate
	for(var/obj/loot in src)
		loot.forceMove(lootbox)
	return ..()

/mob/living/basic/mimic/crate/early_melee_attack(atom/target, list/modifiers, ignore_cooldown)
	if(target == src)
		toggle_open()
		return BASIC_MOB_END_ATTACK_CHAIN_COOLDOWN
	return ..()

/mob/living/basic/mimic/crate/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(istype(mover, /obj/structure/closet))
		return FALSE

/mob/living/basic/mimic/crate/examine(mob/user)
	if(ai_controller?.ai_status == AI_STATUS_OFF && !client)
		return crate.examine(user)
	return ..()

/**
* Used to open and close the mimic
*
* Will insert tile contents into the mimic when closing
* Will dump mimic contents into the time when opening
* Does nothing if the mimic locked itself
*/
/mob/living/basic/mimic/crate/proc/toggle_open(mob/user)
	if(locked)
		if(user)
			balloon_alert(user, "too stiff!")
		return
	if(!opened)
		ADD_TRAIT(src, TRAIT_UNDENSE, MIMIC_TRAIT)
		opened = TRUE
		icon_state = "[base_icon_state]open"
		playsound(src, 'sound/machines/crate/crate_open.ogg', 50, TRUE)
		for(var/atom/movable/movable as anything in src)
			movable.forceMove(loc)
	else
		REMOVE_TRAIT(src, TRAIT_UNDENSE, MIMIC_TRAIT)
		opened = FALSE
		icon_state = base_icon_state
		playsound(src, 'sound/machines/crate/crate_close.ogg', 50, TRUE)
		for(var/atom/movable/movable as anything in get_turf(src))
			if(movable != src && insert(movable) == CANT_INSERT_FULL)
				playsound(src, 'sound/items/trayhit/trayhit2.ogg', 50, TRUE)
				break

/**
* Called by toggle_open to put items inside the mimic when it's being closed
*
* Will return CANT_INSERT_FULL (-1) if the insertion fails due to the storage capacity of the mimic having been reached
* Will return FALSE if insertion fails
* Will return TRUE if insertion succeeds
* Arguments:
* * AM - item to be inserted
*/
/mob/living/basic/mimic/crate/proc/insert(atom/movable/movable)
	if(contents.len >= storage_capacity)
		return CANT_INSERT_FULL
	if(insertion_allowed(movable))
		movable.forceMove(src)
		return TRUE
	return FALSE

/mob/living/basic/mimic/crate/proc/insertion_allowed(atom/movable/movable)
	if(movable.anchored)
		return FALSE
	if(ismob(movable))
		if(!isliving(movable))  //Don't let ghosts and such get trapped in the beast.
			return FALSE
		var/mob/living/living = movable
		if(living.anchored || living.buckled || living.incorporeal_move || living.has_buckled_mobs())
			return FALSE
		if(living.mob_size > MOB_SIZE_TINY) // Tiny mobs are treated as items.
			if(living.density || living.mob_size > max_mob_size)
				return FALSE
			var/mobs_stored = 0
			for(var/mob/living/living_mob in contents)
				mobs_stored++
				if(mobs_stored >= mob_storage_capacity)
					return FALSE
		living.stop_pulling()

	else if(istype(movable, /obj/structure/closet))
		return FALSE
	else if(isobj(movable))
		if(movable.has_buckled_mobs())
			return FALSE
		else if(isitem(movable) && !HAS_TRAIT(movable, TRAIT_NODROP))
			return TRUE
	else
		return FALSE
	return TRUE

/mob/living/basic/mimic/crate/xenobio
	health = 210
	maxHealth = 210
	attack_verb_continuous = "bites"
	attack_verb_simple = "bite"
	speak_emote = list("clatters")
	gold_core_spawnable = HOSTILE_SPAWN

/datum/action/innate/mimic_lock
	name = "Lock/Unlock"
	desc = "Toggle preventing yourself from being opened or closed."
	button_icon = 'icons/hud/radial.dmi'
	button_icon_state = "radial_lock"
	background_icon_state = "bg_default"
	overlay_icon_state = "bg_default_border"

/datum/action/innate/mimic/lock/Activate()
	var/mob/living/basic/mimic/crate/mimic = owner
	mimic.locked = !mimic.locked
	if(!mimic.locked)
		to_chat(mimic, span_warning("You loosen up, allowing yourself to be opened and closed."))
	else
		to_chat(mimic, span_warning("You stiffen up, preventing anyone from opening or closing you."))

// ****************************
// COPYING (actually imitates target object) MIMIC
// ****************************

/mob/living/basic/mimic/copy
	health = 100
	maxHealth = 100
	mob_biotypes = MOB_SPECIAL
	ai_controller = /datum/ai_controller/basic_controller/mimic_copy
	/// our creator
	var/datum/weakref/creator_ref
	/// googly eyes overlay
	var/static/mutable_appearance/googly_eyes = mutable_appearance('icons/mob/simple/mob.dmi', "googly_eyes")
	/// do we overlay googly eyes over whatever we copy
	var/overlay_googly_eyes = TRUE
	/// do we take damage when we are not sentient and have no target
	var/idledamage = TRUE
	/// copied object weakref
	var/datum/weakref/copied_ref

/mob/living/basic/mimic/copy/Initialize(mapload, obj/copy, mob/living/creator, destroy_original = FALSE, no_googlies = FALSE)
	. = ..()
	ADD_TRAIT(src, TRAIT_PERMANENTLY_MORTAL, INNATE_TRAIT) // They won't remember their original contents upon ressurection and would just be floating eyes
	if (no_googlies)
		overlay_googly_eyes = FALSE
	CopyObject(copy, creator, destroy_original)

/mob/living/basic/mimic/copy/Destroy()
	creator_ref = null
	copied_ref = null
	return ..()

/mob/living/basic/mimic/copy/Life(seconds_per_tick = SSMOBS_DT)
	. = ..()
	if(!.) //dead or deleted
		return
	if(idledamage && !ckey && !ai_controller?.blackboard[BB_CURRENT_TARGET]) //Objects eventually revert to normal if no one is around to terrorize
		adjust_brute_loss(0.5 * seconds_per_tick)
	for(var/mob/living/victim in contents) //a fix for animated statues from the flesh to stone spell
		death()
		return

/mob/living/basic/mimic/copy/death()
	for(var/atom/movable/movable as anything in src)
		movable.forceMove(get_turf(src))
	return ..()

/mob/living/basic/mimic/copy/wabbajack(what_to_randomize, change_flags = WABBAJACK)
	visible_message(span_warning("[src] resists polymorphing into a new creature!"))

/mob/living/basic/mimic/copy/animate_atom_living(mob/living/owner)
	change_owner(owner)

/mob/living/basic/mimic/copy/Exited(atom/movable/gone, direction) // if our object gets deleted it calls Exited
	. = ..()
	var/atom/movable/copied = copied_ref?.resolve()
	if(!copied)
		copied_ref = null
		return
	if(QDELETED(src) || gone != copied)
		return
	death()

/mob/living/basic/mimic/copy/proc/change_owner(mob/owner)
	var/mob/creator_resolved = creator_ref?.resolve()
	if(!creator_resolved)
		creator_ref = null
	if(QDELETED(owner) || creator_resolved == owner)
		return
	if(istype(owner))
		unfriend(creator_resolved)
		befriend(owner)
	creator_ref = WEAKREF(owner)

/// Check whether this object can be copied. If destroy_original is true, this proc is ignored.
/mob/living/basic/mimic/copy/proc/check_object(obj/target)
	return ((isitem(target) || isstructure(target)) && !is_type_in_typecache(target, GLOB.animatable_blacklist))

/mob/living/basic/mimic/copy/proc/CopyObject(obj/original, mob/living/user, destroy_original = FALSE)
	if(QDELETED(original) || !destroy_original && !check_object(original))
		return FALSE
	if(!destroy_original)
		original.forceMove(src)
	copied_ref = WEAKREF(original)
	CopyObjectVisuals(original)
	if (overlay_googly_eyes)
		add_overlay(googly_eyes)
	if(isstructure(original) || ismachinery(original))
		health = (anchored * 50) + 50
		if(original.density && original.anchored)
			knockdown_people = TRUE
			melee_damage_lower *= 2
			melee_damage_upper *= 2
	else if(isitem(original))
		var/obj/item/I = original
		health = 15 * I.w_class
		melee_damage_lower = 2 + I.force
		melee_damage_upper = 2 + I.force
	maxHealth = health
	if(user)
		change_owner(user)
	if(destroy_original)
		qdel(original)
	return TRUE

/// Copies the object visually including name and desc
/mob/living/basic/mimic/copy/proc/CopyObjectVisuals(obj/original)
	name = original.name
	desc = original.desc
	icon = original.icon
	icon_state = original.icon_state
	icon_living = icon_state
	copy_overlays(original, cut_old = TRUE)

/mob/living/basic/mimic/copy/machine
	ai_controller = /datum/ai_controller/basic_controller/mimic_copy/machine
	faction = list(FACTION_MIMIC, FACTION_SILICON, FACTION_TURRET)

/mob/living/basic/mimic/copy/ranged
	icon = 'icons/turf/floors.dmi'
	icon_state = "invisible"
	ai_controller = /datum/ai_controller/basic_controller/mimic_copy/gun

/mob/living/basic/mimic/copy/ranged/Destroy()
	vis_contents.Cut()
	return ..()

/mob/living/basic/mimic/copy/ranged/RangedAttack(atom/atom_target, modifiers)
	INVOKE_ASYNC(src, PROC_REF(fire_gun), atom_target, modifiers)

/mob/living/basic/mimic/copy/ranged/proc/fire_gun(atom/target, modifiers) // i cant find any better way to do this
	var/obj/item/gun/gun = locate() in contents
	if(!gun.can_shoot())
		if(istype(gun, /obj/item/gun/ballistic))
			var/obj/item/gun/ballistic/ballistic = gun
			if(!ballistic.chambered || ballistic.bolt_locked)
				ballistic.rack() //we racked so both checked variables should be something else now
			// do we have nothing chambered/chambered is spent AND we have no mag or our mag is empty
			if(!ballistic.chambered?.loaded_projectile && magazine_useless(gun)) // ran out of ammo
				ai_controller?.set_blackboard_key(BB_GUNMIMIC_GUN_EMPTY, TRUE) //BANZAIIIIIIII
				ai_controller?.cancel_current_plan()
		else //if we cant fire we probably like ran out of energy or magic charges or whatever the hell idk
			ai_controller?.set_blackboard_key(BB_GUNMIMIC_GUN_EMPTY, TRUE)
			ai_controller?.cancel_current_plan() // Stop our firing behavior so we can plan melee
	else
		ai_controller?.set_blackboard_key(BB_GUNMIMIC_GUN_EMPTY, FALSE)
	gun.fire_gun(target, user = src, flag = FALSE, params = modifiers) //still make like a cool click click sound if trying to fire empty

/mob/living/basic/mimic/copy/ranged/proc/magazine_useless(obj/item/gun/ballistic/ballistic)
	if(isnull(ballistic.magazine) || !length(ballistic.magazine.stored_ammo))
		return TRUE
	// is there ATLEAST one unspent round (for the sake of revolvers or a magazine somehow having spent rounds in it)
	for(var/obj/item/ammo_casing/thing as anything in ballistic.magazine.stored_ammo)
		if(ispath(thing))
			return FALSE // unspent
		if(!isnull(thing.loaded_projectile))
			return FALSE //unspent
	return TRUE

/mob/living/basic/mimic/copy/ranged/CopyObject(obj/item/gun/original, mob/living/creator, destroy_original = 0)
	. = ..()
	if(!.)
		return
	obj_damage = 0
	melee_damage_upper = original.force
	melee_damage_lower = original.force - max(0, (original.force / 2))
	RegisterSignal(original, COMSIG_GUN_REPLENISHED_CHARGE, PROC_REF(on_regained_charge))

/mob/living/basic/mimic/copy/ranged/CopyObjectVisuals(obj/original)
	name = original.name
	desc = original.desc
	vis_contents += original

/mob/living/basic/mimic/copy/ranged/can_use_guns(obj/item/gun)
	return TRUE

/// If our gun ran out of ammo but then regenerated it then we should go back to shooting
/mob/living/basic/mimic/copy/ranged/proc/on_regained_charge()
	SIGNAL_HANDLER
	ai_controller?.set_blackboard_key(BB_GUNMIMIC_GUN_EMPTY, FALSE)

/// Specific handling for bringing a fish to life
/mob/living/basic/mimic/copy/fish
	var/fish_flops = FALSE

/mob/living/basic/mimic/copy/fish/CopyObject(obj/item/fish/original, mob/living/creator, destroy_original = 0)
	. = ..()
	if (!istype(original))
		return

	ADD_TRAIT(original, TRAIT_FISH_STASIS, REF(src))
	RegisterSignal(original, COMSIG_FISH_STATUS_CHANGED, PROC_REF(death))

	base_pixel_w = original.pixel_w
	pixel_w = original.pixel_w

	health = maxHealth * original.get_health_percentage()
	melee_attack_cooldown = original.attack_speed
	attack_sound = original.hitsound
	if (length(original.attack_verb_continuous))
		attack_verb_continuous = pick(original.attack_verb_continuous)
	if (length(original.attack_verb_simple))
		attack_verb_simple = pick(original.attack_verb_simple)

	for(var/fish_trait_type in original.fish_traits)
		var/datum/fish_trait/trait = GLOB.fish_traits[fish_trait_type]
		trait.apply_to_mob(src)

	if(original.fish_flags & FISH_DO_FLOP_ANIM)
		fish_flops = TRUE
		check_flopping()

/mob/living/basic/mimic/copy/fish/Exited(atom/movable/gone, direction) // if our object gets deleted it calls Exited
	var/atom/movable/copied = copied_ref?.resolve()
	if (copied == gone)
		REMOVE_TRAIT(copied, TRAIT_FISH_STASIS, REF(src))
	return ..()

/mob/living/basic/mimic/copy/fish/Life(seconds_per_tick)
	. = ..()
	var/obj/item/fish/source_fish = copied_ref?.resolve()
	if (!istype(source_fish))
		return

	check_environment(source_fish, seconds_per_tick)

/mob/living/basic/mimic/copy/fish/set_health(new_value)
	var/obj/item/fish/source_fish = copied_ref?.resolve()
	if (!source_fish)
		return ..()

	var/multiplier = (source_fish.max_integrity * source_fish.integrity_failure) / maxHealth
	var/delta = (health - new_value) * multiplier
	if (delta > 0)
		source_fish.damage_fish(delta)
	else if (delta < 0)
		source_fish.repair_damage(-delta)
	return ..()

/mob/living/basic/mimic/copy/fish/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	check_flopping()

/mob/living/basic/mimic/copy/fish/on_stasis_trait_gain(datum/source)
	. = ..()
	var/obj/item/fish/source_fish = copied_ref?.resolve()
	source_fish?.stop_flopping(src)

/mob/living/basic/mimic/copy/fish/on_stasis_trait_loss(datum/source)
	. = ..()
	check_flopping()

/// Make sure to check whether you should be flopping at this particular time and then do it
/mob/living/basic/mimic/copy/fish/proc/check_flopping()
	if(QDELETED(src) || !fish_flops)
		return
	var/obj/item/fish/source_fish = copied_ref?.resolve()
	if (!source_fish)
		return

	if (!loc || HAS_TRAIT(loc, TRAIT_STOP_FISH_FLOPPING))
		source_fish.stop_flopping(src)
	else
		source_fish.start_flopping(src)

/// Checks if we're in a valid fish living area
/mob/living/basic/mimic/copy/fish/proc/check_environment(obj/item/fish/fish, seconds_per_tick)
	if (!loc || HAS_TRAIT(src, TRAIT_STASIS))
		return

	var/health_change = 0

	// Ignore all other checks if we're on a valid tile, and slowly heal
	if (is_type_in_typecache(loc, SSfishing.fish_safe_turfs_by_type[fish.type]))
		clear_alert(ALERT_NOT_ENOUGH_WATER)
		clear_alert(ALERT_TEMPERATURE)
		clear_alert(ALERT_PRESSURE)

		health_change += adjust_brute_loss(-seconds_per_tick / 2, updating_health = FALSE)
		health_change += adjust_fire_loss(-seconds_per_tick / 2, updating_health = FALSE)
	else
		var/datum/gas_mixture/air = loc.return_air()

		if (check_breathable(fish, air))
			clear_alert(ALERT_NOT_ENOUGH_WATER)
		else
			throw_alert(ALERT_NOT_ENOUGH_WATER, /atom/movable/screen/alert/fish_drowning)
			health_change += adjust_brute_loss(seconds_per_tick, updating_health = FALSE, forced = TRUE)

		if (check_temperature(fish, air))
			clear_alert(ALERT_TEMPERATURE)
		else
			health_change += adjust_fire_loss(seconds_per_tick, updating_health = FALSE, forced = TRUE)

		if (check_pressure(fish, air))
			clear_alert(ALERT_PRESSURE)
		else
			health_change += adjust_brute_loss(seconds_per_tick, updating_health = FALSE, forced = TRUE)

	if (health_change != 0)
		updatehealth()

/// Can we breathe the air here?
/mob/living/basic/mimic/copy/fish/proc/check_breathable(obj/item/fish/fish, datum/gas_mixture/air)
	if (fish.required_fluid_type != AQUARIUM_FLUID_AIR && !HAS_TRAIT(fish, TRAIT_FISH_AMPHIBIOUS))
		return FALSE // Can't survive off valid turf
	if (!length(fish.safe_air_limits))
		return TRUE // Doesn't actually care
	if (!air)
		return FALSE // No air mix here
	return air.check_gases(fish.safe_air_limits)

/// Do we need to put a jacket on?
/mob/living/basic/mimic/copy/fish/proc/check_temperature(obj/item/fish/fish, datum/gas_mixture/air)
	var/invalid_temp = 0
	if (!air)
		if (!fish.required_temperature_min)
			return TRUE
		invalid_temp--
	else
		if (air.temperature < fish.required_temperature_min)
			invalid_temp--
		else if (air.temperature > fish.required_temperature_max)
			invalid_temp++

	if (invalid_temp == 0)
		return TRUE

	throw_alert(ALERT_TEMPERATURE, invalid_temp > 0 ? /atom/movable/screen/alert/hot : /atom/movable/screen/alert/cold)
	return FALSE

/// Am I going to implode?
/mob/living/basic/mimic/copy/fish/proc/check_pressure(obj/item/fish/fish, datum/gas_mixture/air)
	var/invalid_pressure = 0
	if (!air)
		if (!fish.min_pressure)
			return TRUE
		invalid_pressure--
	else
		var/pressure = air.return_pressure()
		if (pressure < fish.min_pressure)
			invalid_pressure--
		else if (pressure > fish.max_pressure)
			invalid_pressure++

	if (invalid_pressure == 0)
		return TRUE

	throw_alert(ALERT_PRESSURE, invalid_pressure > 0 ? /atom/movable/screen/alert/highpressure : /atom/movable/screen/alert/lowpressure)
	return FALSE

#undef CANT_INSERT_FULL
