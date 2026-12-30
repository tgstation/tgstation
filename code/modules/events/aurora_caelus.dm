/datum/round_event_control/aurora_caelus
	name = "Aurora Caelus"
	typepath = /datum/round_event/aurora_caelus
	max_occurrences = 1
	weight = 1
	earliest_start = 5 MINUTES
	category = EVENT_CATEGORY_FRIENDLY
	description = "A colourful display can be seen through select windows. And the kitchen."

/datum/round_event_control/aurora_caelus/can_spawn_event(players, allow_magic = FALSE)
	if(!SSmapping.empty_space)
		return FALSE
	return ..()

/datum/round_event/aurora_caelus
	announce_when = 1
	start_when = 21
	end_when = 80

/datum/round_event/aurora_caelus/announce(fake)
	priority_announce("[station_name()]: A harmless cloud of ions is approaching your station, and will exhaust their energy battering the hull. \
		Nanotrasen has approved a short break for all employees to relax and observe this very rare event. \
		During this time, starlight will be bright but gentle, shifting between quiet green and blue colors. \
		Any staff who would like to view these lights for themselves may proceed to the area nearest to them with viewing ports to open space. \
		We hope you enjoy the lights.",
	sound = 'sound/announcer/notice/notice2.ogg',
	sender_override = "Nanotrasen Meteorology Division")
	if (fake)
		return
	for(var/V in GLOB.player_list)
		var/mob/M = V
		var/pref_volume = M.client.prefs.read_preference(/datum/preference/numeric/volume/sound_midi)
		if(pref_volume > 0 && is_station_level(M.z))
			M.playsound_local(M, 'sound/ambience/aurora_caelus/aurora_caelus.ogg', 20 * (pref_volume/100), FALSE, pressure_affected = FALSE)
	fade_space(fade_in = TRUE)
	fade_kitchen(fade_in = TRUE)

/datum/round_event/aurora_caelus/start()
	if(!prob(1) && !check_holidays(APRIL_FOOLS))
		return

	var/list/human_blacklist = list()
	for(var/area/station/service/kitchen/affected_area in GLOB.areas)
		var/obj/machinery/oven/roast_ruiner = locate() in affected_area
		if(roast_ruiner)
			roast_ruiner.balloon_alert_to_viewers("oh egads!")
			var/turf/ruined_roast = get_turf(roast_ruiner)
			ruined_roast.atmos_spawn_air("[GAS_PLASMA]=100;[TURF_TEMPERATURE(1000)]")
			message_admins("Aurora Caelus event caused an oven to ignite at [ADMIN_VERBOSEJMP(ruined_roast)].")
			log_game("Aurora Caelus event caused an oven to ignite at [loc_name(ruined_roast)].")
			announce_to_ghosts(roast_ruiner)
			for(var/mob/living/carbon/human/seymour in viewers(7, roast_ruiner))
				if (seymour in human_blacklist)
					continue
				human_blacklist += seymour
				if(seymour.mind && istype(seymour.mind.assigned_role, /datum/job/cook))
					seymour.say("My roast is ruined!!!", forced = "ruined roast")
					seymour.emote("scream")

/datum/round_event/aurora_caelus/tick()
	// two notes here:
	// - one, this should technically iterate over living mobs (as mood is living level) but like, that's probably not very performant
	// - two, i have no idea of the potential impact of locate(area) in view. yolo
	for(var/mob/living/carbon/human/watcher as anything in GLOB.human_list)
		if(locate(/area/space) in view(watcher, 3))
			watcher.add_mood_event("aurora", /datum/mood_event/conditional/aurora_caelus)

	if(activeFor % 8 != 0)
		return
	var/aurora_color = hsl_gradient((activeFor - start_when) / (end_when - start_when), 0, "#A2FF80", 1, "#A2FFEE")
	set_starlight(aurora_color)

	for(var/area/station/service/kitchen/affected_area in GLOB.areas)
		for(var/turf/open/kitchen_floor in affected_area.get_turfs_from_all_zlevels())
			kitchen_floor.set_light(l_color = aurora_color)

/datum/round_event/aurora_caelus/end()
	fade_space()
	fade_kitchen()
	priority_announce("The aurora caelus event is now ending. Starlight conditions will slowly return to normal. \
		When this has concluded, please return to your workplace and continue work as normal. \
		Have a pleasant shift, [station_name()], and thank you for watching with us.",
	sound = 'sound/announcer/notice/notice2.ogg',
	sender_override = "Nanotrasen Meteorology Division")

/datum/round_event/aurora_caelus/proc/fade_space(fade_in = FALSE)
	set waitfor = FALSE
	// iterate all glass tiles
	var/start_color = hsl_gradient(1, 0, "#A2FF80", 1, "#A2FFEE")
	var/start_range = GLOB.starlight_range * 1.75
	var/start_power = GLOB.starlight_power * 0.6
	var/end_color = GLOB.base_starlight_color
	var/end_range = GLOB.starlight_range
	var/end_power = GLOB.starlight_power
	if(fade_in)
		end_color = hsl_gradient(0, 0, "#A2FF80", 1, "#A2FFEE")
		end_range = start_range
		end_power = start_power
		start_color = GLOB.base_starlight_color
		start_range = GLOB.starlight_range
		start_power = GLOB.starlight_power

	for(var/i in 1 to 5)
		var/walked_color = hsl_gradient(i/5, 0, start_color, 1, end_color)
		var/walked_range = FLOOR_LERP(start_range, end_range, i/5)
		var/walked_power = FLOOR_LERP(start_power, end_power, i/5)
		set_starlight(walked_color, walked_range, walked_power)
		sleep(8 SECONDS)
	set_starlight(end_color, end_range, end_power)

/datum/round_event/aurora_caelus/proc/fade_kitchen(fade_in = FALSE)
	set waitfor = FALSE
	var/start_color = hsl_gradient(1, 0, "#A2FF80", 1, "#A2FFEE")
	var/start_range = 1
	var/start_power = 0.75
	var/end_color = COLOR_BLACK
	var/end_range = 0.5
	var/end_power = 0
	if(fade_in)
		end_color = hsl_gradient(0, 0, "#A2FF80", 1, "#A2FFEE")
		end_range = start_range
		end_power = start_power
		start_color = COLOR_BLACK
		start_range = 0.5
		start_power = 0

	for(var/i in 1 to 5)
		var/walked_color = hsl_gradient(i/5, 0, start_color, 1, end_color)
		var/walked_range = FLOOR_LERP(start_range, end_range, i/5)
		var/walked_power = FLOOR_LERP(start_power, end_power, i/5)
		for(var/area/station/service/kitchen/affected_area in GLOB.areas)
			for(var/turf/open/kitchen_floor in affected_area.get_turfs_from_all_zlevels())
				kitchen_floor.set_light(walked_range, walked_power, walked_color)
		sleep(8 SECONDS)
	for(var/area/station/service/kitchen/affected_area in GLOB.areas)
		for(var/turf/open/kitchen_floor in affected_area.get_turfs_from_all_zlevels())
			kitchen_floor.set_light(end_range, end_power, end_color)

// Mood events for viewing the aurora

// Default
/datum/mood_event/conditional/aurora_caelus
	mood_change = 4
	timeout = 5 MINUTES
	description = "What a breathtaking view."

/datum/mood_event/conditional/aurora_caelus/condition_fulfilled(mob/living/who, ...)
	return TRUE

/datum/mood_event/conditional/aurora_caelus/add_effects(...)
	if(mood_change > 0 && istype(get_area(owner), /area/space))
		mood_change = ceil(mood_change * 1.5)
		if(prob(1) || istype(owner.get_item_by_slot(ITEM_SLOT_HEAD), /obj/item/clothing/head/costume/paper_hat/savior))
			description = "I'm having a moment."

// Foreigners, presumably missing home gazing out at the galaxy
/datum/mood_event/conditional/aurora_caelus/foreigner
	mood_change = 0
	description = "I miss home."
	priority = 5

/datum/mood_event/conditional/aurora_caelus/foreigner/condition_fulfilled(mob/living/who, ...)
	return who.has_quirk(/datum/quirk/foreigner)

// Spiritual or the chaplain
/datum/mood_event/conditional/aurora_caelus/religious
	description = "Truly, a divine spectacle."
	priority = 10

/datum/mood_event/conditional/aurora_caelus/religious/condition_fulfilled(mob/living/who, ...)
	return HAS_PERSONALITY(who, /datum/personality/spiritual) \
		|| !!who.mind?.holy_role

// Lazy people
/datum/mood_event/conditional/aurora_caelus/lazy
	description = "Work-approved break? Don't mind if I do."
	priority = 15

/datum/mood_event/conditional/aurora_caelus/lazy/condition_fulfilled(mob/living/who, ...)
	return HAS_PERSONALITY(who, /datum/personality/slacking/lazy)

// Work-focused people (against the whole "take a break" part)
/datum/mood_event/conditional/aurora_caelus/back_to_work
	mood_change = parent_type::mood_change * 0.5
	description = "Cool and all, but I should get back to work."
	priority = 20

/datum/mood_event/conditional/aurora_caelus/back_to_work/condition_fulfilled(mob/living/who, ...)
	return HAS_PERSONALITY(who, /datum/personality/slacking/diligent) \
		|| HAS_PERSONALITY(who, /datum/personality/industrious)

// Art lovers
/datum/mood_event/conditional/aurora_caelus/artsy
	mood_change = parent_type::mood_change * 1.25
	description = "It's like the largest painting ever created."
	priority = 30

/datum/mood_event/conditional/aurora_caelus/artsy/condition_fulfilled(mob/living/who, ...)
	return HAS_PERSONALITY(who, /datum/personality/creative) \
		|| who.has_quirk(/datum/quirk/item_quirk/photographer)

// Settlers (probably have never seen something like this)
/datum/mood_event/conditional/aurora_caelus/settler
	description = "So this is what the stars have been hiding..."
	priority = 50

/datum/mood_event/conditional/aurora_caelus/settler/condition_fulfilled(mob/living/who, ...)
	return who.has_quirk(/datum/quirk/settler)

// Spacers (probably have seen this often - but I think it's quaint if they still appreciate it, rather than brushing it off)
/datum/mood_event/conditional/aurora_caelus/spacer
	description = "I'll never get tired of this view."
	priority = 50

/datum/mood_event/conditional/aurora_caelus/spacer/condition_fulfilled(mob/living/who, ...)
	return who.has_quirk(/datum/quirk/spacer_born)

// Vague haters
/datum/mood_event/conditional/aurora_caelus/misanthrope
	mood_change = 0
	description = "The galaxy's so beautiful... it's a shame we had to ruin it."
	priority = 85

/datum/mood_event/conditional/aurora_caelus/misanthrope/condition_fulfilled(mob/living/who, ...)
	return HAS_PERSONALITY(who, /datum/personality/misanthropic)

// Random haters
/datum/mood_event/conditional/aurora_caelus/ambivalent
	mood_change = 0
	description = "Who cares about some dumb lights?"
	priority = 90

/datum/mood_event/conditional/aurora_caelus/ambivalent/condition_fulfilled(mob/living/who, ...)
	return HAS_PERSONALITY(who, /datum/personality/unimaginative) \
		|| HAS_PERSONALITY(who, /datum/personality/callous) \
		|| HAS_PERSONALITY(who, /datum/personality/apathetic) \
		|| who.has_quirk(/datum/quirk/evil)

// Spacephobes would see something weird happening and panic
/datum/mood_event/conditional/aurora_caelus/space_phobic
	mood_change = -4
	description = "Oh god what's happening?!"
	priority = 95
	event_flags = MOOD_EVENT_FEAR

/datum/mood_event/conditional/aurora_caelus/space_phobic/condition_fulfilled(mob/living/who, ...)
	for(var/datum/brain_trauma/mild/phobia/phobia in astype(who, /mob/living/carbon)?.get_traumas())
		if(phobia.phobia_type == /datum/brain_trauma/mild/phobia/space::phobia_type)
			return TRUE

	return FALSE

// Aww you can't even see the colors
/datum/mood_event/conditional/aurora_caelus/monochromatic
	mood_change = 1
	description = "I guess the starlight feels a bit warmer."
	priority = 100

/datum/mood_event/conditional/aurora_caelus/monochromatic/condition_fulfilled(mob/living/who, ...)
	return astype(who, /mob/living/carbon)?.has_trauma_type(/datum/brain_trauma/mild/color_blindness) \
		|| who.has_quirk(/datum/quirk/monochromatic) \
		|| who.is_blind()
