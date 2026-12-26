// Cult pylon. Heals nearby cultists and converts turfs to cult turfs.
/obj/structure/destructible/cult/pylon
	name = "pylon"
	desc = "A floating crystal that slowly heals those faithful to Nar'Sie."
	icon_state = "pylon"
	light_range = 1.5
	light_color = COLOR_SOFT_RED
	break_sound = 'sound/effects/glass/glassbr2.ogg'
	break_message = span_warning("The blood-red crystal falls to the floor and shatters!")
	/// Length of the cooldown in between tile corruptions. Doubled if no turfs are found.
	custom_materials = list(/datum/material/runedmetal = SHEET_MATERIAL_AMOUNT * 4)
	var/corruption_cooldown_duration = 5 SECONDS
	/// The cooldown for corruptions.
	COOLDOWN_DECLARE(corruption_cooldown)

/obj/structure/destructible/cult/pylon/Initialize(mapload)
	. = ..()

	AddComponent( \
		/datum/component/aura_healing, \
		range = 5, \
		brute_heal = 0.4, \
		burn_heal = 0.4, \
		blood_heal = 0.4, \
		simple_heal = 1.2, \
		wound_clotting = 0.1, \
		requires_visibility = FALSE, \
		limit_to_trait = TRAIT_HEALS_FROM_CULT_PYLONS, \
		healing_color = COLOR_CULT_RED, \
	)

	START_PROCESSING(SSfastprocess, src)

/obj/structure/destructible/cult/pylon/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/// Replaces convertree with a cult turf.
/obj/structure/destructible/cult/pylon/proc/convert_turf(turf/convertee)
	if(isplatingturf(convertee))
		convertee.place_on_top(/turf/open/floor/engine/cult, flags = CHANGETURF_INHERIT_AIR)
	else
		convertee.ChangeTurf(/turf/open/floor/engine/cult, flags = CHANGETURF_INHERIT_AIR)

/// Causes miscellaneous magical conversion effects on the affected turf.
/obj/structure/destructible/cult/pylon/proc/conversion_effects(turf/affected_turf)
	// "...ANCIENT ENEMY..."
	for(var/obj/structure/window/bronze/disgraceful_window in affected_turf)
		disgraceful_window.take_damage(rand(disgraceful_window.max_integrity * 0.2, disgraceful_window.max_integrity * 0.8))
		disgraceful_window.flash_lighting_fx(1.25, 1, COLOR_SOFT_RED, 4 DECISECONDS)
		return

	for(var/obj/structure/window/unconverted_window in affected_turf)
		convert_window(unconverted_window)

/obj/structure/destructible/cult/pylon/proc/convert_window(obj/structure/window/affected_window)
	// Typecache of windows convertable by pylons. Notably does not include cult, bronze,
	// paperframe, or any future window types of unknowable character. Technically
	// includes window spawners but yeah right like that'll ever happen... :P
	var/static/list/convertable_windows = typecacheof(list(
		/obj/structure/window/fulltile,
		/obj/structure/window/plasma,
		/obj/structure/window/reinforced,
		/obj/structure/window/unanchored,
	))

	// Regular non-reinforced, non-fulltile windows are also convertable.
	if(!is_type_in_typecache(affected_window, convertable_windows) && affected_window.type != /obj/structure/window)
		return

	// Non-seethrough/presumably spraypainted window are not affected to maintain cult stealth
	if(affected_window.opacity)
		return

	affected_window.flash_lighting_fx(1.25, 1, COLOR_SOFT_RED, 4 DECISECONDS)
	affected_window.narsie_act()

/obj/structure/destructible/cult/pylon/process()
	if(!anchored)
		return
	if(!COOLDOWN_FINISHED(src, corruption_cooldown))
		return

	var/list/validturfs = list()
	var/list/cultturfs = list()
	for(var/nearby_turf in circle_view_turfs(src, 5))
		if(istype(nearby_turf, /turf/open/floor/engine/cult))
			cultturfs |= nearby_turf
			continue
		var/static/list/blacklisted_pylon_turfs = typecacheof(list(
			/turf/closed,
			/turf/open/floor/engine/cult,
			/turf/open/misc/asteroid,
		))
		if(isgroundlessturf(nearby_turf) || is_type_in_typecache(nearby_turf, blacklisted_pylon_turfs))
			continue
		validturfs |= nearby_turf

	if(length(validturfs))
		var/turf/converted_turf = pick(validturfs)
		convert_turf(converted_turf)
		conversion_effects(converted_turf)

	else if (length(cultturfs))
		var/turf/open/floor/engine/cult/cult_turf = pick(cultturfs)
		conversion_effects(cult_turf)
		new /obj/effect/temp_visual/cult/turf/floor(cult_turf)

	else
		// Are we in space or something? No cult turfs or convertable turfs? Double the cooldown
		COOLDOWN_START(src, corruption_cooldown, corruption_cooldown_duration * 2)
		return

	COOLDOWN_START(src, corruption_cooldown, corruption_cooldown_duration)

/obj/structure/destructible/cult/pylon/conceal()
	. = ..()
	STOP_PROCESSING(SSfastprocess, src)

/obj/structure/destructible/cult/pylon/reveal()
	. = ..()
	START_PROCESSING(SSfastprocess, src)
