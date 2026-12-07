/datum/mood_event
	/// Description of the mood event
	var/description
	/// An integer value that affects overall sanity over time
	var/mood_change = 0
	/// How long this mood event should last
	var/timeout = 0
	/// Is this mood event hidden on examine
	var/hidden = FALSE
	/**
	 * A category to put multiple mood events. If one of the mood events in the category
	 * is active while another mood event (from the same category) is triggered it will remove
	 * the effects of the current mood event and replace it with the new one
	 */
	VAR_FINAL/category
	/// Flags that determine what kind of event this is
	/// For example, you might have a "EVENT_FEAR" flag that denotes this mood event relates to being afraid of something
	var/event_flags = NONE
	/// Icon state of the unique mood event icon, if applicable
	var/special_screen_obj
	/// if false, it will be an overlay instead
	var/special_screen_replace = TRUE
	/// Owner of this mood event
	var/mob/living/owner
	/// List of required jobs for this mood event
	var/list/required_job
	/// Color of the moodlet's screen text
	/// If null/unset is auto-picked based on mood intensity
	var/screentext_color
	/// Cooldown between allowing the same type of mood event from showing screentext
	var/screentext_cooldown = 20 SECONDS
	/// ID of this screen event for cooldown purposes
	/// If null/unset uses the typepath of the mood event as the ID
	var/screentext_id

/datum/mood_event/New(category)
	src.category = category
	src.screentext_id ||= type

/datum/mood_event/Destroy()
	if(owner)
		remove_effects()
		owner = null
	return ..()

/**
 * Called when this datum is created, checks if the passed mob can experience this mood event
 *
 * * home - the mood datum we are being added to
 * * who - the mob to check
 * * ... - any other arguments that are passed to the mood event
 *
 * Return TRUE if the mob can experience this mood event
 * Return FALSE if the mob should be unaffected
 */
/datum/mood_event/proc/can_effect_mob(datum/mood/home, mob/living/who, ...)
	SHOULD_CALL_PARENT(TRUE)
	if(LAZYLEN(required_job) && !is_type_in_list(who.mind?.assigned_role, required_job))
		return FALSE

	if((event_flags & MOOD_EVENT_WHIMSY))
		// Whimsical people get positive whimsical moodlets
		// Non-whimsical people get negative whimsical moodlets
		var/is_whimsical = HAS_PERSONALITY(who, /datum/personality/whimsical)
		if(mood_change >= 0 && !is_whimsical)
			return FALSE
		if(mood_change < 0 && is_whimsical)
			return FALSE

	if((event_flags & MOOD_EVENT_ART) && HAS_PERSONALITY(who, /datum/personality/unimaginative))
		return FALSE

	if((event_flags & MOOD_EVENT_PAIN) && HAS_TRAIT(who, TRAIT_ANALGESIA))
		return FALSE

	return TRUE

/**
 * Wrapper for the mood event being added to a mob
 *
 * * home - the mood datum we are being added to
 * * who - the mob to add the mood event to
 * * mood_args - any other arguments that are passed to the mood event
 */
/datum/mood_event/proc/on_add(datum/mood/home, mob/living/who, list/mood_args)
	SHOULD_NOT_OVERRIDE(TRUE)

	owner = who

	if((event_flags & MOOD_EVENT_ART) && HAS_PERSONALITY(who, /datum/personality/creative))
		mood_change *= 1.2

	if((event_flags & MOOD_EVENT_SPIRITUAL) && !HAS_TRAIT(who, TRAIT_SPIRITUAL))
		mood_change *= 0.2

	if(event_flags & MOOD_EVENT_FOOD)
		if(HAS_PERSONALITY(owner, /datum/personality/ascetic))
			mood_change *= 0.75
		if(HAS_PERSONALITY(owner, /datum/personality/gourmand))
			mood_change *= 1.25

	if(event_flags & MOOD_EVENT_FEAR)
		if(HAS_PERSONALITY(owner, /datum/personality/cowardly))
			mood_change *= 1.25
		if(HAS_PERSONALITY(owner, /datum/personality/brave))
			mood_change *= 0.75

	add_effects(arglist(mood_args))
	if(who.mind?.holy_role && GLOB.deity)
		var/static/regex/god_regex = regex(@"\bgods?\b", "ig")
		description = god_regex.Replace(description, "[GLOB.deity]$2")

	mood_change = floor(mood_change)

	timeout *= max((mood_change > 0) ? home.positive_moodlet_length_modifier : home.negative_moodlet_length_modifier, 0.1)
	if(timeout)
		addtimer(CALLBACK(home, TYPE_PROC_REF(/datum/mood, clear_mood_event), category), timeout, (TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT))

/**
 * Called when added to a mob
 *
 * * ... - Any arguments passed to add_mood_event after the typepath are passed here
 */
/datum/mood_event/proc/add_effects(...)
	return

/**
 * Called when the event is cleared from a mob
 */
/datum/mood_event/proc/remove_effects()
	return

/**
 * Called when we get added to a mood datum, but a mood of our type in our category already
 *
 * * home - the mood datum we are being added to
 * * ... - any other arguments that are passed to the mood event
 *
 * Return BLOCK_NEW_MOOD to stop the new mood event from being added
 * Return ALLOW_NEW_MOOD to allow the new mood event to be added - note this implicitly deletes [src]
 */
/datum/mood_event/proc/be_refreshed(datum/mood/home, ...)
	// Base behavior is refresh the timer
	if(timeout)
		addtimer(CALLBACK(home, TYPE_PROC_REF(/datum/mood, clear_mood_event), category), timeout, (TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT))
	return BLOCK_NEW_MOOD

/**
 * Called when we get added to a mood datum, but a mood of a different type is in our category
 *
 * * home - the mood datum we are being added to
 * * new_event - the new mood event that is being added
 * * ... - any other arguments that are passed to the mood event
 *
 * Return BLOCK_NEW_MOOD to stop the new mood event from being added
 * Return ALLOW_NEW_MOOD to allow the new mood event to be added - note this implicitly deletes [src]
 */
/datum/mood_event/proc/be_replaced(datum/mood/home, datum/mood_event/new_event, ...)
	return ALLOW_NEW_MOOD

/**
 * Return the color to use for the mood text based on the mood change
 */
/datum/mood_event/proc/get_text_color()
	if(!isnull(screentext_color))
		return screentext_color

	if(mood_change == 0)
		return COLOR_WHITE

	switch(mood_change)
		if(-INFINITY to MOOD_SAD2)
			return COLOR_DARK_RED
		if(MOOD_SAD2 to MOOD_SAD1)
			return COLOR_RED
		if(MOOD_SAD1 to MOOD_NEUTRAL)
			return COLOR_GRAY
		if(MOOD_NEUTRAL to MOOD_HAPPY1)
			return COLOR_WHITE
		if(MOOD_HAPPY1 to MOOD_HAPPY2)
			return COLOR_LIME
		if(MOOD_HAPPY2 to INFINITY)
			return COLOR_DARK_LIME

	return COLOR_WHITE

/// Subtype of mood event that iterates over all subtypes of itself to find a suitable one to apply
/datum/mood_event/conditional
	abstract_type = /datum/mood_event/conditional
	/// Priority of this condition over other conditions. Higher = more priority.
	/// If two priorities are the same, the first one found is used, which would be the one defined first in code.
	var/priority = 0

/datum/mood_event/conditional/can_effect_mob(datum/mood/home, mob/living/who, ...)
	return ..() && condition_fulfilled(arglist(args.Copy(2)))

/**
 * Is the condition for this mood event fulfilled for the given mob?
 *
 * * who - the mob to check
 * * ... - any other arguments that are passed to the mood event
 */
/datum/mood_event/conditional/proc/condition_fulfilled(mob/living/who, ...)
	return FALSE

/datum/mood_event/conditional/be_replaced(datum/mood/home, datum/mood_event/conditional/new_event, ...)
	return initial(new_event.priority) > initial(priority) ? ALLOW_NEW_MOOD : BLOCK_NEW_MOOD
