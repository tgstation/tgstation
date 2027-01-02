
/**
 * # Heretic Knowledge
 *
 * The datums that allow heretics to progress and learn new spells and rituals.
 *
 * Heretic Knowledge datums are not singletons - they are instantiated as they
 * are given to heretics, and deleted if the heretic antagonist is removed.
 *
 */
/datum/heretic_knowledge
	/// The abstract parent type of the knowledge, used in determine mutual exclusivity in some cases
	abstract_type = /datum/heretic_knowledge
	/// Name of the knowledge, shown to the heretic.
	var/name = "Basic knowledge"
	/// Description of the knowledge, shown to the heretic. Describes what it unlocks / does.
	var/desc = "Basic knowledge of forbidden arts."
	/// Text describing how you create the thing
	var/transmute_text = ""
	/// Big red notices about the knowledge
	var/notice = ""
	/// What's shown to the heretic when the knowledge is acquired
	var/gain_text
	/// Assoc list of [typepaths we need] to [amount needed].
	/// If set, this knowledge allows the heretic to do a ritual on a transmutation rune with the components set.
	/// If one of the items in the list is a list, it's treated as 'any of these items will work'
	var/list/required_atoms
	/// Paired with above. If set, the resulting spawned atoms upon ritual completion.
	var/list/result_atoms = list()
	/// If set, required_atoms checks for these *exact* types and doesn't allow them to be ingredients.
	var/list/banned_atom_types = list()
	/// Cost of knowledge in knowledge points
	var/cost = 0
	/// The priority of the knowledge. Higher priority knowledge appear higher in the ritual list.
	/// Number itself is completely arbitrary. Does not need to be set for non-ritual knowledge.
	var/priority = 0
	///If this is considered starting knowledge, TRUE if yes
	var/is_starting_knowledge = FALSE
	/// If the spell is final knowledge, disables blade breaking and removes the cap on how many blades we can make
	var/is_final_knowledge = FALSE
	/// In case we want to override the default UI icon getter and plug in our own icon instead.
	/// if research_tree_icon_path is not null, research_tree_icon_state must also be specified or things may break
	var/research_tree_icon_path
	var/research_tree_icon_state
	var/research_tree_icon_frame = 1
	var/research_tree_icon_dir = SOUTH
	///Determines what kind of monster ghosts will ignore from here on out. Defaults to POLL_IGNORE_HERETIC_MONSTER, but we define other types of monsters for more granularity.
	var/poll_ignore_define = POLL_IGNORE_HERETIC_MONSTER
	/// This is used for the drafting system. By default is 0 (Meaning it won't show up in the draft), also makes it show up in the shop according to this tier
	var/drafting_tier = 0
	/// decides if it's added to the shop, only, and not drafts
	var/is_shop_only = FALSE

/**
 * Called before the knowledge is researched,
 * use this for any checks that should happen before the knowledge is researched.
 * Returns TRUE if the knowledge can be researched, FALSE otherwise.
 */
/datum/heretic_knowledge/proc/pre_research(mob/user, datum/antagonist/heretic/our_heretic)
	// consider moving this check to a type instead
	if(is_final_knowledge && !our_heretic.unlimited_blades)
		var/choice = tgui_alert(user, "THIS WILL DISABLE BLADE BREAKING, Are you ready to research this? The blade cap will also be removed.", "Get Final Spell?", list("Yes", "No"))
		if(choice != "Yes")
			return FALSE
	return TRUE

/** Called when the knowledge is first researched.
 * This is only ever called once per heretic.
 *
 * Arguments
 * * user - The heretic who researched something
 * * our_heretic - The antag datum of who researched us. This should never be null.
 */
/datum/heretic_knowledge/proc/on_research(mob/user, datum/antagonist/heretic/our_heretic)
	SHOULD_CALL_PARENT(TRUE)

	if(gain_text)
		to_chat(user, span_warning("[gain_text]"))
	on_gain(user, our_heretic)
	if(is_final_knowledge)
		our_heretic.disable_blade_breaking()
	SEND_SIGNAL(our_heretic, COMSIG_HERETIC_RESEARCHED_KNOWLEDGE, src)

/**
 * Called when the knowledge is applied to a mob.
 * This can be called multiple times per heretic,
 * in the case of bodyswap shenanigans.
 *
 * Arguments
 * * user - the heretic which we're applying things to
 * * our_heretic - The antag datum of who gained us. This should never be null.
 */
/datum/heretic_knowledge/proc/on_gain(mob/user, datum/antagonist/heretic/our_heretic)
	return

/**
 * Called when the knowledge is removed from a mob,
 * either due to a heretic being de-heretic'd or bodyswap memery.
 *
 * Arguments
 * * user - the heretic which we're removing things from
 * * our_heretic - The antag datum of who is losing us. This should never be null.
 */
/datum/heretic_knowledge/proc/on_lose(mob/user, datum/antagonist/heretic/our_heretic)
	return

/**
 * Determines if a heretic can actually attempt to invoke the knowledge as a ritual.
 * By default, we can only invoke knowledge with rituals associated.
 *
 * Return TRUE to have the ritual show up in the rituals list, FALSE otherwise.
 */
/datum/heretic_knowledge/proc/can_be_invoked(datum/antagonist/heretic/invoker)
	return !!LAZYLEN(required_atoms)

/**
 * Special check for rituals.
 * Called before any of the required atoms are checked.
 *
 * If you are adding a more complex summoning,
 * or something that requires a special check
 * that parses through all the atoms,
 * you should override this.
 *
 * Arguments
 * * user - the mob doing the ritual
 * * atoms - a list of all atoms being checked in the ritual.
 * * selected_atoms - an empty list(!) instance passed in by the ritual. You can add atoms to it in this proc.
 * * loc - the turf the ritual's occuring on
 *
 * Returns: TRUE, if the ritual will continue, or FALSE, if the ritual is skipped / cancelled
 */
/datum/heretic_knowledge/proc/recipe_snowflake_check(mob/living/user, list/atoms, list/selected_atoms, turf/loc)
	return TRUE

/// Used in unit testing to prepare the components for the test
/datum/heretic_knowledge/proc/prepare_atom_for_ritual_test(atom/what)
	if(isitem(what))
		var/obj/item/item = what
		item.item_flags &= ~ABSTRACT

/**
 * Parses specific items into a more readble form.
 * Can be overriden by knoweldge subtypes.
 */
/datum/heretic_knowledge/proc/parse_required_item(atom/item_path, number_of_things)
	// If we need a human, there is a high likelihood we actually need a (dead) body
	if(ispath(item_path, /mob/living/carbon/human))
		return "[number_of_things] bod[number_of_things > 1 ? "ies" : "y"]"
	if(ispath(item_path, /mob/living))
		return "[number_of_things] carcass[number_of_things > 1 ? "es" : ""] of any kind"
	return "[number_of_things] [initial(item_path.name)]\s"

/**
 * Used in addition to parse_required_items in parsing requirements into a readable form.
 */
/datum/heretic_knowledge/proc/get_extra_requirements()
	return

/**
 * Called whenever the knowledge's associated ritual is completed successfully.
 *
 * Creates atoms from types in result_atoms.
 * Override this if you want something else to happen.
 * This CAN sleep, such as for summoning rituals which poll for ghosts.
 *
 * Arguments
 * * user - the mob who did the ritual
 * * selected_atoms - an list of atoms chosen as a part of this ritual.
 * * loc - the turf the ritual's occuring on
 *
 * Returns: TRUE, if the ritual should cleanup afterwards, or FALSE, to avoid calling cleanup after.
 */
/datum/heretic_knowledge/proc/on_finished_recipe(mob/living/user, list/selected_atoms, turf/loc)
	if(!length(result_atoms))
		return FALSE

	for(var/result in result_atoms)
		var/atom/result_item = new result(loc)
		if(isitem(result_item))
			ADD_TRAIT(result_item, TRAIT_CONTRABAND, INNATE_TRAIT)
	return TRUE

/**
 * Called after on_finished_recipe returns TRUE
 * and a ritual was successfully completed.
 *
 * Goes through and cleans up (deletes)
 * all atoms in the selected_atoms list.
 *
 * Remove atoms from the selected_atoms
 * (either in this proc or in on_finished_recipe)
 * to NOT have certain atoms deleted on cleanup.
 *
 * Arguments
 * * selected_atoms - a list of all atoms we intend on destroying.
 */
/datum/heretic_knowledge/proc/cleanup_atoms(list/selected_atoms)
	SHOULD_CALL_PARENT(TRUE)

	for(var/atom/sacrificed as anything in selected_atoms)
		if(isliving(sacrificed))
			continue

		selected_atoms -= sacrificed
		qdel(sacrificed)

/**
 * A knowledge subtype that grants the heretic a certain spell.
 */
/datum/heretic_knowledge/spell
	abstract_type = /datum/heretic_knowledge/spell
	/// Spell path we add to the heretic. Type-path.
	var/datum/action/cooldown/spell/action_to_add
	/// The spell we actually created.
	VAR_FINAL/datum/action/cooldown/spell/created_action_ref
	/// Used to display charges on the spell's action button, if applicable.
	VAR_FINAL/mutable_appearance/charge_maptext
	/// Charge count
	VAR_FINAL/charges = 1
	/// Max amount of charges before a heretic needs to recharge by doing the ritual again
	var/max_charges = 1
	/// Percent of max charges restored on a successful ritual
	var/recharge_amount = 1.0
	/// Percent of max charges restored on completing the path passive
	var/path_recharge_amount = 0.5
	/// What percent of the max charges the spell regains periodically while wearing a focus
	var/focus_recharge_amount = 0.0
	/// What percent of the max charges the spell loses periodically from consuming holy water
	var/holywater_drain_amount = 0.0
	/// When recharged via path passive, if TRUE, we bypass the max_charges cap.
	var/path_recharge_can_surpass_cap = FALSE

/datum/heretic_knowledge/spell/New()
	. = ..()
	charges = max_charges
	if(max_charges != INFINITY)
		desc += "<br>Has [max_charges] charge\s[transmute_text ? ", after which you must recharge the spell" : ""]."

/datum/heretic_knowledge/spell/Destroy()
	QDEL_NULL(created_action_ref)
	return ..()

/datum/heretic_knowledge/spell/on_gain(mob/user, datum/antagonist/heretic/our_heretic)
	// Added spells are tracked on the body, and not the mind,
	// because we handle heretic mind transfers
	// via the antag datum (on_gain and on_lose).
	created_action_ref ||= new action_to_add(src)
	created_action_ref.Grant(user)

	RegisterSignal(created_action_ref, COMSIG_ACTION_STATUS_UPDATE, PROC_REF(action_update))
	RegisterSignal(created_action_ref, COMSIG_QDELETING, PROC_REF(action_delete))
	RegisterSignal(created_action_ref, COMSIG_SPELL_CAN_CAST_CHECK, PROC_REF(spell_check))

	RegisterSignals(user, list(COMSIG_MOB_BEFORE_SPELL_CAST, COMSIG_MOB_SPELL_ACTIVATED), PROC_REF(check_charges))
	if(istype(created_action_ref, /datum/action/cooldown/spell/pointed/projectile))
		RegisterSignal(user, COMSIG_MOB_SPELL_PROJECTILE, PROC_REF(deduct_charge))
	else if(istype(created_action_ref, /datum/action/cooldown/spell/touch))
		RegisterSignal(user, COMSIG_SPELL_TOUCH_SPELL_ACTUALLY_CAST, PROC_REF(deduct_charge))
	else
		RegisterSignal(user, COMSIG_MOB_AFTER_SPELL_CAST, PROC_REF(deduct_charge))

	update_charge_counter()

/datum/heretic_knowledge/spell/on_lose(mob/user, datum/antagonist/heretic/our_heretic)
	if(created_action_ref?.owner == user)
		created_action_ref.Remove(user)

	UnregisterSignal(user, list(
		COMSIG_SPELL_CAN_CAST_CHECK,
		COMSIG_MOB_SPELL_ACTIVATED,
		COMSIG_MOB_AFTER_SPELL_CAST,
		COMSIG_MOB_BEFORE_SPELL_CAST,
		COMSIG_MOB_SPELL_PROJECTILE,
		COMSIG_SPELL_TOUCH_SPELL_ACTUALLY_CAST,
	))

/datum/heretic_knowledge/spell/can_be_invoked(datum/antagonist/heretic/invoker)
	if(!LAZYLEN(required_atoms))
		return FALSE
	if(created_action_ref?.owner != invoker.owner?.current)
		return FALSE
	if(charges >= max_charges)
		return FALSE
	return TRUE

/datum/heretic_knowledge/spell/on_finished_recipe(mob/living/user, list/selected_atoms, turf/loc)
	add_charges(ceil(max_charges * recharge_amount))
	return TRUE

/datum/heretic_knowledge/spell/proc/action_update(datum/action/source, atom/movable/screen/movable/action_button/button, ...)
	SIGNAL_HANDLER

	if(charge_maptext)
		button.cut_overlay(charge_maptext)

	if(charges >= 100)
		return
	if(source.owner)
		var/datum/antagonist/heretic/our_heretic = GET_HERETIC(source.owner)
		if(our_heretic?.ascended)
			return

	charge_maptext ||= new()
	charge_maptext.maptext_x = 4
	charge_maptext.maptext_y = 20
	charge_maptext.maptext = MAPTEXT("[charges]")
	button.add_overlay(charge_maptext)

/datum/heretic_knowledge/spell/proc/action_delete(datum/action/source)
	SIGNAL_HANDLER
	created_action_ref = null // shouldn't happen...

/datum/heretic_knowledge/spell/proc/spell_check(datum/action/the_spell, feedback)
	SIGNAL_HANDLER

	if(the_spell != created_action_ref || isnull(the_spell.owner))
		return NONE
	if(has_charges(the_spell.owner))
		return NONE
	var/datum/antagonist/heretic/our_heretic = GET_HERETIC(the_spell.owner)
	if(our_heretic?.ascended)
		return NONE

	if(feedback)
		to_chat(the_spell.owner, span_mansus("You don't have enough charges to cast this spell!"))
	return SPELL_CANCEL_CAST

/datum/heretic_knowledge/spell/proc/check_charges(mob/living/source, datum/action/cooldown/the_spell)
	SIGNAL_HANDLER

	if(the_spell != created_action_ref)
		return NONE
	if(has_charges(source))
		return NONE
	var/datum/antagonist/heretic/our_heretic = GET_HERETIC(source)
	if(our_heretic?.ascended)
		return NONE

	to_chat(source, span_mansus("You don't have enough charges to cast this spell! [transmute_text]"))
	return SPELL_CANCEL_CAST

/// Checks if we have enough charges to cast the spell
/datum/heretic_knowledge/spell/proc/has_charges(mob/living/user)
	return charges > 0

/datum/heretic_knowledge/spell/proc/deduct_charge(mob/living/source, datum/action/cooldown/the_spell)
	SIGNAL_HANDLER

	if(the_spell != created_action_ref)
		return
	if(!should_deduct_charge(source))
		return
	var/datum/antagonist/heretic/our_heretic = GET_HERETIC(source)
	if(our_heretic?.ascended)
		return

	remove_charges(1)

/// Checks if casting the spell should deduct a charge
/datum/heretic_knowledge/spell/proc/should_deduct_charge(mob/living/user)
	return TRUE

/// Add a number of charges, optionally bypassing the cap
/datum/heretic_knowledge/spell/proc/add_charges(num, uncapped = FALSE)
	if(num <= 0)
		return FALSE

	var/pre_charge_value = charges
	if(uncapped)
		charges += num
	else
		charges = min(charges + num, max_charges)
	update_charge_counter()
	return charges != pre_charge_value

/// Remove a number of charges (down to 0)
/datum/heretic_knowledge/spell/proc/remove_charges(num)
	if(num <= 0)
		return FALSE

	var/pre_charge_value = charges
	charges = max(charges - num, 0)
	update_charge_counter()
	if(charges <= 0 && created_action_ref.owner?.click_intercept == created_action_ref)
		created_action_ref.unset_click_ability(created_action_ref.owner, refund_cooldown = FALSE)
	return charges != pre_charge_value

/datum/heretic_knowledge/spell/proc/update_charge_counter()
	created_action_ref?.build_all_button_icons(UPDATE_BUTTON_STATUS)

/datum/heretic_knowledge/spell/vv_edit_var(var_name, var_value)
	. = ..()
	if(var_name == NAMEOF(src, charges) || var_name == NAMEOF(src, max_charges))
		update_charge_counter()

/**
 * A knowledge subtype for knowledge that can only
 * have a limited amount of its resulting atoms
 * created at once.
 */
/datum/heretic_knowledge/limited_amount
	abstract_type = /datum/heretic_knowledge/limited_amount
	/// The limit to how many items we can create at once.
	var/limit = 1
	/// A list of weakrefs to all items we've created.
	var/list/datum/weakref/created_items
	/// If TRUE items we create can be tracked with the living heart
	var/trackable_items = FALSE

/datum/heretic_knowledge/limited_amount/Destroy(force)
	LAZYCLEARLIST(created_items)
	return ..()

/datum/heretic_knowledge/limited_amount/recipe_snowflake_check(mob/living/user, list/atoms, list/selected_atoms, turf/loc)
	var/datum/antagonist/heretic/our_heretic = GET_HERETIC(user)
	if(our_heretic && our_heretic.unlimited_blades)
		if(length(result_atoms & typesof(/obj/item/melee/sickly_blade)))
			return TRUE

	for(var/datum/weakref/ref as anything in created_items)
		var/atom/real_thing = ref.resolve()
		if(QDELETED(real_thing))
			LAZYREMOVE(created_items, ref)

	if(LAZYLEN(created_items) >= limit)
		loc.balloon_alert(user, "ritual failed, at limit!")
		return FALSE

	return TRUE

/datum/heretic_knowledge/limited_amount/on_finished_recipe(mob/living/user, list/selected_atoms, turf/loc)
	var/datum/antagonist/heretic/our_heretic = GET_HERETIC(user)
	for(var/result in result_atoms)
		var/atom/created_thing = new result(loc)
		LAZYADD(created_items, WEAKREF(created_thing))
		if(trackable_items && our_heretic)
			LAZYADD(our_heretic.tracked_items, WEAKREF(created_thing))

	return TRUE

/**
 * A knowledge subtype for limited_amount knowledge
 * used for base knowledge (the ones that make blades)
 * Grants your path-relevant grasp upgrade, passive and grasp mark
 *
 * A heretic can only learn one /starting type knowledge,
 * and their ascension depends on whichever they chose.
 */
/datum/heretic_knowledge/limited_amount/starting
	abstract_type = /datum/heretic_knowledge/limited_amount/starting
	limit = 2
	cost = 1
	priority = MAX_KNOWLEDGE_PRIORITY - 5
	trackable_items = TRUE
	/// The status effect typepath we apply on people on mansus grasp.
	var/datum/status_effect/eldritch/mark_type
	/// The status effect of our passive
	var/datum/status_effect/heretic_passive/eldritch_passive = /datum/status_effect/heretic_passive

/datum/heretic_knowledge/limited_amount/starting/on_research(mob/user, datum/antagonist/heretic/our_heretic)
	. = ..()
	for(var/datum/heretic_knowledge_tree_column/column_path as anything in subtypesof(/datum/heretic_knowledge_tree_column))
		if(column_path::route != our_heretic.researched_knowledge[type][HKT_ROUTE])
			continue
		our_heretic.heretic_path = new column_path()
	if(!our_heretic.heretic_path)
		// If we don't have a path, we can't continue.
		to_chat(user, span_warning("Oh shit, something broke, no path found!"))
		stack_trace("failed to find valid path [our_heretic.heretic_shops[HERETIC_KNOWLEDGE_TREE][type][HKT_ROUTE]] from researching [src]")
		return
	SSblackbox.record_feedback("tally", "heretic_path_taken", 1, our_heretic.heretic_path.route)
	our_heretic.update_heretic_aura()
	our_heretic.generate_heretic_research_tree()
	determine_drafted_knowledge(
		our_heretic.heretic_path.route,
		our_heretic.heretic_shops[HERETIC_KNOWLEDGE_TREE],
		our_heretic.heretic_shops[HERETIC_KNOWLEDGE_SHOP],
		our_heretic.heretic_shops[HERETIC_KNOWLEDGE_DRAFT],
	)
	SEND_SIGNAL(src, COMSIG_HERETIC_SHOP_SETUP)
	for(var/datum/objective/pick_path/filler in our_heretic.objectives)
		filler.owner = null
		our_heretic.objectives -= filler
		qdel(filler)

/datum/heretic_knowledge/limited_amount/starting/on_gain(mob/user, datum/antagonist/heretic/our_heretic)
	RegisterSignals(user, list(COMSIG_HERETIC_MANSUS_GRASP_ATTACK, COMSIG_LIONHUNTER_ON_HIT), PROC_REF(on_mansus_grasp))
	RegisterSignal(user, COMSIG_HERETIC_BLADE_ATTACK, PROC_REF(on_eldritch_blade))
	if(isliving(user))
		var/mob/living/living_user = user
		living_user.apply_status_effect(eldritch_passive)

/datum/heretic_knowledge/limited_amount/starting/on_lose(mob/user, datum/antagonist/heretic/our_heretic)
	UnregisterSignal(user, list(COMSIG_HERETIC_MANSUS_GRASP_ATTACK, COMSIG_HERETIC_BLADE_ATTACK))
	if(isliving(user))
		var/mob/living/living_user = user
		living_user.remove_status_effect(eldritch_passive)

/**
 * Signal proc for [COMSIG_HERETIC_MANSUS_GRASP_ATTACK].
 *
 * Whenever we cast mansus grasp on someone, apply our mark.
 */
/datum/heretic_knowledge/limited_amount/starting/proc/on_mansus_grasp(mob/living/source, mob/living/target)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	create_mark(source, target)

/**
 * Signal proc for [COMSIG_HERETIC_BLADE_ATTACK].
 *
 * Whenever we attack someone with our blade, attempt to trigger any marks on them.
 */
/datum/heretic_knowledge/limited_amount/starting/proc/on_eldritch_blade(mob/living/source, mob/living/target, obj/item/melee/sickly_blade/blade)
	SIGNAL_HANDLER

	if(!isliving(target))
		return
	trigger_mark(source, target)

/**
 * Creates the mark status effect on our target.
 * This proc handles the instatiate and the application of the station effect,
 * and returns the /datum/status_effect instance that was made.
 *
 * Can be overriden to set or pass in additional vars of the status effect.
 */
/datum/heretic_knowledge/limited_amount/starting/proc/create_mark(mob/living/source, mob/living/target)
	if(target.stat == DEAD)
		return
	return target.apply_status_effect(mark_type)

/**
 * Handles triggering the mark on the target.
 *
 * If there is no mark, returns FALSE. Returns TRUE if a mark was triggered.
 */
/datum/heretic_knowledge/limited_amount/starting/proc/trigger_mark(mob/living/source, mob/living/target)
	var/datum/status_effect/eldritch/mark = target.has_status_effect(/datum/status_effect/eldritch)
	if(!istype(mark))
		return FALSE

	mark.on_effect()
	return TRUE

/**
 * A knowledge subtype for heretic knowledge that
 * upgrades their sickly blade, either on melee or range.
 *
 * A heretic can only learn one /blade_upgrade type knowledge.
 */
/datum/heretic_knowledge/blade_upgrade
	abstract_type = /datum/heretic_knowledge/blade_upgrade
	cost = 1

/datum/heretic_knowledge/blade_upgrade/on_gain(mob/user, datum/antagonist/heretic/our_heretic)
	RegisterSignal(user, COMSIG_HERETIC_BLADE_ATTACK, PROC_REF(on_eldritch_blade))
	RegisterSignal(user, COMSIG_HERETIC_RANGED_BLADE_ATTACK, PROC_REF(on_ranged_eldritch_blade))

/datum/heretic_knowledge/blade_upgrade/on_lose(mob/user, datum/antagonist/heretic/our_heretic)
	UnregisterSignal(user, list(COMSIG_HERETIC_BLADE_ATTACK, COMSIG_HERETIC_RANGED_BLADE_ATTACK))


/**
 * Signal proc for [COMSIG_HERETIC_BLADE_ATTACK].
 *
 * Apply any melee effects from hitting someone with our blade.
 */
/datum/heretic_knowledge/blade_upgrade/proc/on_eldritch_blade(mob/living/source, mob/living/target, obj/item/melee/sickly_blade/blade)
	SIGNAL_HANDLER

	do_melee_effects(source, target, blade)

/**
 * Signal proc for [COMSIG_HERETIC_RANGED_BLADE_ATTACK].
 *
 * Apply any ranged effects from hitting someone with our blade.
 */
/datum/heretic_knowledge/blade_upgrade/proc/on_ranged_eldritch_blade(mob/living/source, mob/living/target, obj/item/melee/sickly_blade/blade)
	SIGNAL_HANDLER

	do_ranged_effects(source, target, blade)

/**
 * Overridable proc that invokes special effects
 * whenever the heretic attacks someone in melee with their heretic blade.
 */
/datum/heretic_knowledge/blade_upgrade/proc/do_melee_effects(mob/living/source, mob/living/target, obj/item/melee/sickly_blade/blade)
	return

/**
 * Overridable proc that invokes special effects
 * whenever the heretic clicks on someone at range with their heretic blade.
 */
/datum/heretic_knowledge/blade_upgrade/proc/do_ranged_effects(mob/living/source, atom/target, obj/item/melee/sickly_blade/blade)
	return

/**
 * A knowledge subtype lets the heretic summon a monster with the ritual.
 */
/datum/heretic_knowledge/summon
	abstract_type = /datum/heretic_knowledge/summon
	/// Typepath of a mob to summon when we finish the recipe.
	var/mob/living/mob_to_summon

/datum/heretic_knowledge/summon/on_finished_recipe(mob/living/user, list/selected_atoms, turf/loc)
	return summon_ritual_mob(user, loc, mob_to_summon)

/**
 * Creates the ritual mob and grabs a ghost for it
 *
 * * user - the mob doing the summoning
 * * loc - where the summon is happening
 * * mob_to_summon - either a mob instance or a mob typepath
 */
/datum/heretic_knowledge/proc/summon_ritual_mob(mob/living/user, turf/loc, mob/living/mob_to_summon)
	var/mob/living/summoned
	if(isliving(mob_to_summon))
		summoned = mob_to_summon
	else
		summoned = new mob_to_summon(loc)
	summoned.ai_controller?.force_ai_off()
	// Fade in the summon while the ghost poll is ongoing.
	// Also don't let them mess with the summon while waiting
	summoned.alpha = 0
	ADD_TRAIT(summoned, TRAIT_NO_TRANSFORM, REF(src))
	summoned.move_resist = MOVE_FORCE_OVERPOWERING
	animate(summoned, 10 SECONDS, alpha = 155)

	message_admins("A [summoned.name] is being summoned by [ADMIN_LOOKUPFLW(user)] in [ADMIN_COORDJMP(summoned)].")
	var/mob/chosen_one = SSpolling.poll_ghosts_for_target(check_jobban = ROLE_HERETIC, poll_time = 10 SECONDS, checked_target = summoned, ignore_category = poll_ignore_define, alert_pic = summoned, role_name_text = summoned.name)
	if(isnull(chosen_one))
		loc.balloon_alert(user, "ritual failed, no ghosts!")
		animate(summoned, 0.5 SECONDS, alpha = 0)
		QDEL_IN(summoned, 0.6 SECONDS)
		return FALSE

	// Ok let's make them an interactable mob now, since we got a ghost
	summoned.alpha = 255
	REMOVE_TRAIT(summoned, TRAIT_NO_TRANSFORM, REF(src))
	summoned.move_resist = initial(summoned.move_resist)

	summoned.ghostize(FALSE)
	summoned.PossessByPlayer(chosen_one.key)
	summoned.ai_controller?.clear_forced_off() //the client keeps the AI off from here; if they disconnect the AI may take back over

	user.log_message("created a [summoned.name], controlled by [key_name(chosen_one)].", LOG_GAME)
	message_admins("[ADMIN_LOOKUPFLW(user)] created a [summoned.name], [ADMIN_LOOKUPFLW(summoned)].")

	SEND_SIGNAL(user, COMSIG_HERETIC_SUMMONED_MOB, summoned)

	var/datum/antagonist/heretic_monster/heretic_monster = summoned.mind.add_antag_datum(/datum/antagonist/heretic_monster)
	heretic_monster.set_owner(user.mind)

	var/datum/objective/heretic_summon/summon_objective = locate() in user.mind.get_all_objectives()
	summon_objective?.num_summoned++

	return TRUE

/// The amount of knowledge points the knowledge ritual gives on success.
#define KNOWLEDGE_RITUAL_POINTS 4

/**
 * A subtype of knowledge that generates random ritual components.
 */
/datum/heretic_knowledge/knowledge_ritual
	name = "Ritual of Knowledge"
	desc = "A randomly generated transmutation ritual that rewards knowledge points and can only be completed once."
	notice = "This can only be completed once."
	gain_text = "Everything can be a key to unlocking the secrets behind the Gates. I must be wary and wise."
	abstract_type = /datum/heretic_knowledge/knowledge_ritual
	cost = 1
	priority = MAX_KNOWLEDGE_PRIORITY - 10 // A pretty important midgame ritual.
	research_tree_icon_path = 'icons/obj/antags/eldritch.dmi'
	research_tree_icon_state = "book_open"
	/// Whether we've done the ritual. Only doable once.
	var/was_completed = FALSE

/datum/heretic_knowledge/knowledge_ritual/New()
	. = ..()
	var/static/list/potential_organs = list(
		/obj/item/organ/appendix,
		/obj/item/organ/tail,
		/obj/item/organ/eyes,
		/obj/item/organ/tongue,
		/obj/item/organ/ears,
		/obj/item/organ/heart,
		/obj/item/organ/liver,
		/obj/item/organ/stomach,
		/obj/item/organ/lungs,
	)

	var/static/list/potential_easy_items = list(
		/obj/item/shard,
		/obj/item/flashlight/flare/candle,
		/obj/item/book,
		/obj/item/pen,
		/obj/item/paper,
		/obj/item/toy/crayon,
		/obj/item/flashlight,
		/obj/item/clipboard,
	)

	var/static/list/potential_uncommoner_items = list(
		/obj/item/restraints/handcuffs/cable/zipties,
		/obj/item/melee/baton,
		/obj/item/circular_saw,
		/obj/item/scalpel,
		/obj/item/clothing/gloves/color/yellow,
		/obj/item/clothing/glasses/sunglasses,
	)

	required_atoms = list()
	// 1 Organ, 1 Easy, 1 Hard
	required_atoms[pick(potential_organs)] += 1
	required_atoms[pick(potential_easy_items)] += 1
	required_atoms[pick(potential_uncommoner_items)] += 1

/datum/heretic_knowledge/knowledge_ritual/on_research(mob/user, datum/antagonist/heretic/our_heretic)
	. = ..()

	var/list/requirements_string = list()

	to_chat(user, span_mansus("The [name] requires the following:"))
	for(var/obj/item/path as anything in required_atoms)
		var/amount_needed = required_atoms[path]
		to_chat(user, span_hypnophrase("[amount_needed] [initial(path.name)]\s..."))
		requirements_string += "[amount_needed == 1 ? "":"[amount_needed] "][initial(path.name)]\s"

	to_chat(user, span_mansus("Completing it will reward you [KNOWLEDGE_RITUAL_POINTS] knowledge points. You can check the knowledge in your Researched Knowledge to be reminded."))

	transmute_text = "Transmute [english_list(requirements_string)]."
	desc = "Rewards you with [KNOWLEDGE_RITUAL_POINTS] bonus knowledge points."

/datum/heretic_knowledge/knowledge_ritual/can_be_invoked(datum/antagonist/heretic/invoker)
	return !was_completed

/datum/heretic_knowledge/knowledge_ritual/recipe_snowflake_check(mob/living/user, list/atoms, list/selected_atoms, turf/loc)
	return !was_completed

/datum/heretic_knowledge/knowledge_ritual/on_finished_recipe(mob/living/user, list/selected_atoms, turf/loc)
	var/datum/antagonist/heretic/our_heretic = GET_HERETIC(user)
	our_heretic.adjust_knowledge_points(KNOWLEDGE_RITUAL_POINTS)
	was_completed = TRUE

	to_chat(user, span_boldnotice("[name] completed!"))
	to_chat(user, span_hypnophrase(span_big("[pick_list(HERETIC_INFLUENCE_FILE, "drain_message")]")))
	desc += " (Completed!)"
	log_heretic_knowledge("[key_name(user)] completed a [name] at [round_timestamp()].")
	user.add_mob_memory(/datum/memory/heretic_knowledge_ritual)
	SEND_SIGNAL(our_heretic, COMSIG_HERETIC_PASSIVE_UPGRADE_FINAL)
	return TRUE

#undef KNOWLEDGE_RITUAL_POINTS

/**
 * The special final tier of knowledges that unlocks ASCENSION.
 */
/datum/heretic_knowledge/ultimate
	abstract_type = /datum/heretic_knowledge/ultimate
	cost = 2
	priority = MAX_KNOWLEDGE_PRIORITY + 1 // Yes, the final ritual should be ABOVE the max priority.
	required_atoms = list(/mob/living/carbon/human = 3)
	/// The typepath of the achievement to grant upon successful ascension.
	var/datum/award/achievement/misc/ascension_achievement
	/// The text of the ascension announcement.
	/// %NAME% is replaced with the heretic's real name,
	/// and %SPOOKY% is replaced with output from [generate_heretic_text]
	var/announcement_text
	/// The sound that's played for the ascension announcement.
	var/announcement_sound

/datum/heretic_knowledge/ultimate/on_research(mob/user, datum/antagonist/heretic/our_heretic)
	. = ..()
	var/total_points = 0
	for(var/datum/heretic_knowledge/knowledge as anything in our_heretic.researched_knowledge)
		var/list/cost = our_heretic.researched_knowledge[knowledge][HKT_COST]
		total_points += cost

	log_heretic_knowledge("[key_name(user)] gained knowledge of their final ritual at [round_timestamp()]. \
		They have [length(our_heretic.researched_knowledge)] knowledge nodes researched, totalling [total_points] points \
		and have sacrificed [our_heretic.total_sacrifices] people ([our_heretic.high_value_sacrifices] of which were high value)")

/datum/heretic_knowledge/ultimate/can_be_invoked(datum/antagonist/heretic/invoker)
	if(invoker.ascended)
		return FALSE

	if(invoker.can_ascend() != HERETIC_CAN_ASCEND)
		return FALSE

	return TRUE

/datum/heretic_knowledge/ultimate/recipe_snowflake_check(mob/living/user, list/atoms, list/selected_atoms, turf/loc)
	var/datum/antagonist/heretic/heretic_datum = GET_HERETIC(user)
	if(!can_be_invoked(heretic_datum))
		return FALSE

	// Remove all non-dead humans from the atoms list.
	// (We only want to sacrifice dead folk.)
	for(var/mob/living/carbon/human/sacrifice in atoms)
		if(!is_valid_sacrifice(sacrifice))
			atoms -= sacrifice

	// All the non-dead humans are removed in this proc.
	// We handle checking if we have enough humans in the ritual itself.
	return TRUE

/**
 * Checks if the passed human is a valid sacrifice for our ritual.
 */
/datum/heretic_knowledge/ultimate/proc/is_valid_sacrifice(mob/living/carbon/human/sacrifice)
	return (sacrifice.stat == DEAD) && !HAS_TRAIT(sacrifice, TRAIT_LESSER_HUMANOID)

/datum/heretic_knowledge/ultimate/on_finished_recipe(mob/living/user, list/selected_atoms, turf/loc)

	var/datum/antagonist/heretic/heretic_datum = GET_HERETIC(user)
	heretic_datum.ascended = TRUE
	heretic_datum.hijack_speed = max(heretic_datum.hijack_speed, 1)
	// In case we skipped ritual of knowledge
	SEND_SIGNAL(heretic_datum, COMSIG_HERETIC_PASSIVE_UPGRADE_FINAL)

	// Show the cool red gradiant in our UI
	heretic_datum.update_static_data(user)

	MODIFY_PHYSIOLOGY(user, BRUTE, 0.5)
	MODIFY_PHYSIOLOGY(user, BURN, 0.5)

	SSblackbox.record_feedback("tally", "heretic_ascended", 1, heretic_datum.heretic_path.route)
	log_heretic_knowledge("[key_name(user)] completed their final ritual at [round_timestamp()].")
	notify_ghosts(
		"[user.real_name] has completed an ascension ritual!",
		source = user,
		header = "A Heretic is Ascending!",
	)

	if(EMERGENCY_IDLE_OR_RECALLED)
		SSshuttle.call_evac_shuttle("Critical reality rupture detected on long-range supranatural casuality scanners. Mass crew fatality and station destru&#99;@(^f&%r'chz5*_4 -BZZZT")

		// Station traits can provide different announcers and so make this duration vary.
		var/shuttle_announcement_duration = floor(rustg_sound_length("[SSstation.announcer.event_sounds[ANNOUNCER_SHUTTLERECALLED]]"))
		addtimer(CALLBACK(src, PROC_REF(announce_ascension), user), shuttle_announcement_duration - 1 SECONDS)
	else
		announce_ascension(user)
	SSshuttle.emergency_no_recall = TRUE

	if(!isnull(ascension_achievement))
		user.client?.give_award(ascension_achievement, user)
	heretic_datum.rust_strength = RUST_RESISTANCE_ORGANIC // Ascended heretics can rust whatever they want (below RUST_RESISTANCE_ABSOLUTE)
	user.apply_status_effect(/datum/status_effect/desensitized, type, DESENSITIZED_THRESHOLD * 0.4)
	return TRUE

/datum/heretic_knowledge/ultimate/cleanup_atoms(list/selected_atoms)
	for(var/mob/living/carbon/human/sacrifice in selected_atoms)
		selected_atoms -= sacrifice
		sacrifice.gib(DROP_ALL_REMAINS)

	return ..()

/datum/heretic_knowledge/ultimate/proc/announce_ascension(mob/living/user)
	priority_announce(
		text = replacetext(replacetext(announcement_text, "%NAME%", user.real_name), "%SPOOKY%", GLOBAL_PROC_REF(generate_heretic_text)),
		title = generate_heretic_text(),
		sound = announcement_sound,
		color_override = "pink",
	)
