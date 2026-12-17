/datum/action/cooldown/spell/jaunt/ethereal_jaunt
	name = "Ethereal Jaunt"
	desc = "This spell turns your form ethereal, temporarily making you invisible and able to pass through walls."
	button_icon_state = "jaunt"
	sound = 'sound/effects/magic/ethereal_enter.ogg'

	cooldown_time = 30 SECONDS
	cooldown_reduction_per_rank = 5 SECONDS

	jaunt_type = /obj/effect/dummy/phased_mob/spell_jaunt

	var/exit_jaunt_sound = 'sound/effects/magic/ethereal_exit.ogg'
	/// For how long are we jaunting?
	var/jaunt_duration = 5 SECONDS
	/// For how long we become immobilized after exiting the jaunt.
	var/jaunt_in_time = 0.5 SECONDS
	/// Visual for jaunting
	var/obj/effect/jaunt_in_type = /obj/effect/temp_visual/wizard
	/// Visual for exiting the jaunt
	var/obj/effect/jaunt_out_type = /obj/effect/temp_visual/wizard/out
	/// List of valid exit points
	var/list/exit_point_list

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/enter_jaunt(mob/living/jaunter, turf/loc_override)
	. = ..()
	if(!.)
		return

	var/turf/cast_turf = get_turf(.)
	new jaunt_out_type(cast_turf, jaunter.dir)
	jaunter.extinguish_mob()
	do_steam_effects(cast_turf)

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/cast(mob/living/cast_on)
	. = ..()
	do_jaunt(cast_on)

/**
 * Begin the jaunt, and the entire jaunt chain.
 * Puts cast_on in the phased mob holder here.
 * Sets up the signals and exit points and
 * starts the timer until the end.
 */
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/proc/do_jaunt(mob/living/cast_on)
	// Makes sure they don't die or get jostled or something during the jaunt entry
	// Honestly probably not necessary anymore, but better safe than sorry
	ADD_TRAIT(cast_on, TRAIT_NO_TRANSFORM, REF(src))
	var/obj/effect/dummy/phased_mob/holder = enter_jaunt(cast_on)
	REMOVE_TRAIT(cast_on, TRAIT_NO_TRANSFORM, REF(src))

	if(!holder)
		CRASH("[type] attempted do_jaunt but failed to create a jaunt holder via enter_jaunt.")

	LAZYINITLIST(exit_point_list)
	RegisterSignal(holder, COMSIG_MOVABLE_MOVED, PROC_REF(update_exit_point), target)
	addtimer(CALLBACK(src, PROC_REF(stop_jaunt), cast_on, holder, get_turf(holder)), jaunt_duration)

/**
 * The stopping of the jaunt.
 * Unregisters and signals and places
 * the jaunter on the turf they will exit at.
 *
 * Calls do_jaunt_in:
 * - immediately, if jaunt_in_time >= 2.5 seconds
 * - 2.5 seconds - jaunt_in_time seconds otherwise
 */
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/proc/stop_jaunt(mob/living/cast_on, obj/effect/dummy/phased_mob/spell_jaunt/holder, turf/start_point)
	if(QDELETED(cast_on) || QDELETED(holder) || QDELETED(src))
		return

	UnregisterSignal(holder, COMSIG_MOVABLE_MOVED)
	// The caster escaped our holder somehow?
	if(cast_on.loc != holder)
		qdel(holder)
		return

	// Pick an exit turf to deposit the jaunter
	var/turf/found_exit
	for(var/turf/possible_exit as anything in exit_point_list)
		if(possible_exit.is_blocked_turf_ignore_climbable())
			continue
		found_exit = possible_exit
		break

	// No valid exit was found
	if(!found_exit)
		// It's possible no exit was found, because we literally didn't even move
		if(get_turf(cast_on) != start_point)
			to_chat(cast_on, span_danger("Unable to find an unobstructed space, you find yourself ripped back to where you started."))
		// Either way, default to where we started
		found_exit = start_point

	exit_point_list = null
	holder.forceMove(found_exit)
	do_steam_effects(found_exit)
	holder.reappearing = TRUE
	if(exit_jaunt_sound)
		playsound(found_exit, exit_jaunt_sound, 50, TRUE)

	ADD_TRAIT(cast_on, TRAIT_IMMOBILIZED, REF(src))

	if(2.5 SECONDS - jaunt_in_time <= 0)
		do_jaunt_in(cast_on, holder, found_exit)
	else
		addtimer(CALLBACK(src, PROC_REF(do_jaunt_in), cast_on, holder, found_exit), 2.5 SECONDS - jaunt_in_time)

/**
 * The wind-up (wind-out?) of exiting the jaunt.
 * Optional, only called if jaunt_in_time is above 2.5 seconds.
 *
 * Calls end_jaunt.
 */
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/proc/do_jaunt_in(mob/living/cast_on, obj/effect/dummy/phased_mob/spell_jaunt/holder, turf/final_point)
	if(QDELETED(cast_on) || QDELETED(holder) || QDELETED(src))
		return

	new jaunt_in_type(final_point, holder.dir)
	cast_on.setDir(holder.dir)

	if(jaunt_in_time > 0)
		cast_on.Immobilize(jaunt_in_time, ignore_canstun = TRUE)
		addtimer(CALLBACK(src, PROC_REF(end_jaunt), cast_on, holder, final_point), jaunt_in_time)
	else
		end_jaunt(cast_on, holder, final_point)

/**
 * Finally, the actual veritable end of the jaunt chains.
 * Deletes the phase holder, ejecting the caster at final_point.
 *
 * If the final_point is dense for some reason,
 * tries to put the caster in an adjacent turf.
 */
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/proc/end_jaunt(mob/living/cast_on, obj/effect/dummy/phased_mob/spell_jaunt/holder, turf/final_point)
	if(QDELETED(cast_on) || QDELETED(holder) || QDELETED(src))
		return

	ADD_TRAIT(cast_on, TRAIT_NO_TRANSFORM, REF(src))
	exit_jaunt(cast_on)
	REMOVE_TRAIT(cast_on, TRAIT_NO_TRANSFORM, REF(src))

	REMOVE_TRAIT(cast_on, TRAIT_IMMOBILIZED, REF(src))

	if(final_point.density)
		var/list/aside_turfs = get_adjacent_open_turfs(final_point)
		if(length(aside_turfs))
			cast_on.forceMove(pick(aside_turfs))

/**
 * Updates the exit point of the jaunt
 *
 * Called when the jaunting mob holder moves, this updates the backup exit-jaunt
 * location, in case the jaunt ends with the mob still in a wall. Five
 * spots are kept in the list, in case the last few changed since we passed
 * by (doors closing, engineers building walls, etc)
 */
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/proc/update_exit_point(mob/living/source)
	SIGNAL_HANDLER

	var/turf/location = get_turf(source)
	if(location.is_blocked_turf_ignore_climbable())
		return
	exit_point_list.Insert(1, location)
	if(length(exit_point_list) >= 5)
		exit_point_list.Cut(5)

/// Does some steam effects from the jaunt at passed loc.
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/proc/do_steam_effects(turf/loc)
	var/datum/effect_system/basic/steam_spread/steam = new(loc, 10, FALSE)
	steam.start()


/datum/action/cooldown/spell/jaunt/ethereal_jaunt/shift
	name = "Phase Shift"
	desc = "This spell allows you to pass through walls."
	background_icon_state = "bg_demon"
	overlay_icon_state = "bg_demon_border"

	button_icon = 'icons/mob/actions/actions_cult.dmi'
	button_icon_state = "phaseshift"

	cooldown_time = 25 SECONDS
	spell_requirements = NONE

	jaunt_duration = 5 SECONDS
	jaunt_in_time = 0.6 SECONDS
	jaunt_type = /obj/effect/dummy/phased_mob/spell_jaunt/red
	jaunt_in_type = /obj/effect/temp_visual/dir_setting/wraith
	jaunt_out_type = /obj/effect/temp_visual/dir_setting/wraith/out

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/shift/do_steam_effects(mobloc)
	return

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/shift/angelic
	name = "Purified Phase Shift"
	jaunt_in_type = /obj/effect/temp_visual/dir_setting/wraith/angelic
	jaunt_out_type = /obj/effect/temp_visual/dir_setting/wraith/out/angelic

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/shift/mystic
	name = "Mystic Phase Shift"
	jaunt_in_type = /obj/effect/temp_visual/dir_setting/wraith/mystic
	jaunt_out_type = /obj/effect/temp_visual/dir_setting/wraith/out/mystic

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/shift/golem
	name = "Runic Phase Shift"
	cooldown_time = 80 SECONDS
	jaunt_type = /obj/effect/dummy/phased_mob/spell_jaunt/red
	jaunt_in_type = /obj/effect/temp_visual/dir_setting/cult/phase
	jaunt_out_type = /obj/effect/temp_visual/dir_setting/cult/phase/out


/// The dummy that holds people jaunting. Maybe one day we can replace it.
/obj/effect/dummy/phased_mob/spell_jaunt
	movespeed = 2 //quite slow.
	/// Whether we're currently reappearing - we can't move if so
	var/reappearing = FALSE

/obj/effect/dummy/phased_mob/spell_jaunt/phased_check(mob/living/user, direction)
	if(reappearing)
		return
	. = ..()
	if(!.)
		return
	var/atom/new_loc = .
	if (HAS_TRAIT(new_loc, TRAIT_TURF_BLESSED))
		to_chat(user, span_warning("Holy energies block your path!"))
		return null

	if(direction != UP && direction != DOWN)
		return
	var/turf/start_turf = get_turf(src)
	if(isnull(start_turf))
		return null
	var/turf/destination = .
	if(!(start_turf.zPassOut(direction) && destination.zPassIn(direction)))
		to_chat(jaunter || src, span_warning("You can't move there!"))
		return null

/// Red coloured variant
/obj/effect/dummy/phased_mob/spell_jaunt/red
	phased_mob_icon_state = "red_1"
