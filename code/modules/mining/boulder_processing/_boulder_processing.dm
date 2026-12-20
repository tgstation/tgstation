/obj/machinery/bouldertech
	name = "bouldertech brand refining machine"
	desc = "You shouldn't be seeing this! And bouldertech isn't even a real company!"
	icon = 'icons/obj/machines/mining_machines.dmi'
	icon_state = "ore_redemption"
	base_icon_state = "ore_redemption"
	active_power_usage = BASE_MACHINE_ACTIVE_CONSUMPTION * 0.5
	anchored = TRUE
	density = TRUE

	/// What is the efficiency of minerals produced by the machine?
	var/refining_efficiency = 1
	/// How much durability of an boulder can we reduce
	var/boulders_processing_count = 2
	/// How many boulders can we hold maximum?
	var/boulders_held_max = 1
	/// What sound plays when a thing operates?
	var/usage_sound = 'sound/machines/mining/wooping_teleport.ogg'
	/// Silo link to its materials list.
	var/datum/remote_materials/silo_materials
	/// Mining points held by the machine for miners.
	var/points_held = 0
	///The action verb to display to players
	var/action = "processing"
	/// What reagent should be produced when a boost chemical is replaced by the booster_reagent?
	var/datum/reagent/waste_chemical = /datum/reagent/water

	/// Cooldown associated with the sound played for collecting mining points.
	COOLDOWN_DECLARE(sound_cooldown)
	/// Cooldown associated with taking in boulds.
	COOLDOWN_DECLARE(accept_cooldown)

/obj/machinery/bouldertech/Initialize(mapload)
	. = ..()

	silo_materials = new (
		src, \
		mapload, \
		mat_container_flags = MATCONTAINER_NO_INSERT \
	)

	register_context()

/obj/machinery/bouldertech/post_machine_initialize()
	. = ..()
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/machinery/bouldertech/Destroy()
	QDEL_NULL(silo_materials)
	return ..()

/obj/machinery/bouldertech/on_deconstruction(disassembled)
	if(length(contents))
		for(var/obj/item/boulder/boulder in contents)
			remove_boulder(boulder)

/obj/machinery/bouldertech/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	. = CONTEXTUAL_SCREENTIP_SET

	if(isnull(held_item))
		context[SCREENTIP_CONTEXT_RMB] = "Remove Boulder"
		return

	if(istype(held_item, /obj/item/boulder))
		context[SCREENTIP_CONTEXT_LMB] = "Insert boulder"
	else if(istype(held_item, /obj/item/card/id) && points_held > 0)
		context[SCREENTIP_CONTEXT_LMB] = "Claim mining points"
	else if(held_item.tool_behaviour == TOOL_SCREWDRIVER)
		context[SCREENTIP_CONTEXT_LMB] = "[panel_open ? "Close" : "Open"] panel"
	else if(held_item.tool_behaviour == TOOL_WRENCH)
		context[SCREENTIP_CONTEXT_LMB] = "[anchored ? "Unan" : "An"]chor"
	else if(panel_open && held_item.tool_behaviour == TOOL_CROWBAR)
		context[SCREENTIP_CONTEXT_LMB] = "Deconstruct"

/obj/machinery/bouldertech/examine(mob/user)
	. = ..()

	. += span_suppradio("The machine reads that it has [EXAMINE_HINT("[points_held] mining points")] stored. Swipe an ID to claim them.")

	var/boulder_count = 0
	for(var/obj/item/boulder/potential_boulder in contents)
		boulder_count += 1

	if(boulder_count >= 1)
		. += span_notice("[EXAMINE_HINT("Right Click")] to manually remove a stored boulder.<br />")

	. += span_info("Storage capacity = <b>[boulder_count]/[boulders_held_max] boulders</b>.")
	. += span_info("This machine can process up to [EXAMINE_HINT("[boulders_processing_count] boulders")] at a time.")

	if(anchored)
		. += span_notice("It's [EXAMINE_HINT("anchored")] in place.")
	else
		. += span_warning("It needs to be [EXAMINE_HINT("anchored")] to start operations.")

	. += span_notice("Its maintenance panel can be [EXAMINE_HINT("screwed")] [panel_open ? "closed" : "open"].")

	if(panel_open)
		. += span_notice("The whole machine can be [EXAMINE_HINT("pried")] apart.")

/obj/machinery/bouldertech/examine_more(mob/user)
	. = ..()

	var/list/datum/reagents/booster_list = get_booster_reagents()
	if(length(booster_list))
		. += span_notice("This machine's output is boosted by <b>chemical intake:</b><br>")
		for(var/datum/reagent/increment as anything in booster_list)
			. += span_info("&bull; [increment::name]: Provides [booster_list[increment] * 10]% Boost")
		. += span_notice("<br>Upon being boosted successfully, \the [src] will produce [EXAMINE_HINT("[waste_chemical.name]")].")

/obj/machinery/bouldertech/update_icon_state()
	. = ..()
	var/suffix = ""
	if(!anchored || panel_open || !is_operational || (machine_stat & (BROKEN | NOPOWER)))
		suffix = "-off"
	icon_state ="[base_icon_state][suffix]"

/obj/machinery/bouldertech/CanAllowThrough(atom/movable/mover, border_dir)
	if(!anchored || !(dir == border_dir || dir == REVERSE_DIR(border_dir)))
		return FALSE
	if(istype(mover, /obj/item/stack/sheet))
		return TRUE
	if(istype(mover, /obj/item/boulder))
		return can_process_boulder(mover)
	if(isliving(mover))
		return can_process_living_mob(mover)
	return ..()

/**
 * Can we process the boulder, checks only the boulders state & machines capacity
 * Arguments
 *
 * * obj/item/boulder/new_boulder - the boulder we are checking
 */
/obj/machinery/bouldertech/proc/can_process_boulder(obj/item/boulder/new_boulder)
	PRIVATE_PROC(TRUE)
	SHOULD_BE_PURE(TRUE)

	//machine not operational
	if(!anchored || panel_open || !is_operational || (machine_stat & (BROKEN | NOPOWER)))
		return FALSE

	//not a valid boulder
	if(!istype(new_boulder) || QDELETED(new_boulder))
		return FALSE

	//someone is still processing this
	if(new_boulder.processed_by)
		return FALSE

	//no space to hold boulders
	var/boulder_count = 0
	for(var/obj/item/boulder/potential_boulder in contents)
		boulder_count += 1
	if(boulder_count >= boulders_held_max)
		return FALSE

	//did we cooldown enough to accept a boulder
	return COOLDOWN_FINISHED(src, accept_cooldown)

/**
 * Accepts a boulder into the machine. Used when a boulder is first placed into the machine.
 * Arguments
 *
 * * obj/item/boulder/new_boulder - the boulder to accept
 */
/obj/machinery/bouldertech/proc/accept_boulder(obj/item/boulder/new_boulder)
	PRIVATE_PROC(TRUE)
	if(!can_process_boulder(new_boulder))
		return FALSE

	new_boulder.forceMove(src)

	COOLDOWN_START(src, accept_cooldown, 1.5 SECONDS)

	return TRUE

/**
 * Can we maim this golem
 * Arguments
 *
 * * [rockman][mob/living/carbon/human] - the golem we are trying to main
 */
/obj/machinery/bouldertech/proc/can_process_living_mob(mob/living/rockman)
	PRIVATE_PROC(TRUE)
	SHOULD_BE_PURE(TRUE)

	//not operatinal
	if(!anchored || panel_open || !is_operational || (machine_stat & (BROKEN | NOPOWER)))
		return FALSE

	//still in cooldown
	if(!COOLDOWN_FINISHED(src, accept_cooldown))
		return FALSE

	//not a mineral mob
	if(!istype(rockman) || QDELETED(rockman))
		return FALSE

	var/list/bodyparts = rockman.get_bodyparts()
	if(length(bodyparts)) //Has bodypart, check if any has the BIO_STONE state (we don't check MOB_MINERAL for carbon mobs cuz we don't want to gib plasmamen, just grind golem parts)
		for(var/obj/item/bodypart/part as anything in bodyparts)
			if(!(part.biological_state & BIO_STONE))
				return FALSE
	else if(!(rockman.mob_biotypes & MOB_MINERAL))
		return FALSE

	//Only return true if they are lying down or are incapacitated.
	if(rockman.mobility_flags & MOBILITY_LIEDOWN)
		if(rockman.body_position == LYING_DOWN)
			return TRUE
	else if(rockman.incapacitated)
		return TRUE

	return FALSE

/**
 * Accepts a golem to be processed, mainly for memes
 * Arguments
 *
 * * [rockman][mob/living/carbon/human] - the golem we are trying to main
 */
/obj/machinery/bouldertech/proc/accept_mob(mob/living/rockman)
	PRIVATE_PROC(TRUE)

	if(!can_process_living_mob(rockman))
		return

	if(!use_energy(active_power_usage * 1.5, force = FALSE))
		say("Not enough energy!")
		return

	maim_mob(rockman)
	playsound(src, usage_sound, 50, TRUE, SHORT_RANGE_SOUND_EXTRARANGE)

	COOLDOWN_START(src, accept_cooldown, 3 SECONDS)

/// What effects actually happens to a golem when it is "processed"
/obj/machinery/bouldertech/proc/maim_mob(mob/living/rockman)
	PROTECTED_PROC(TRUE)

	Shake(duration = 1 SECONDS)
	var/list/bodyparts = rockman.get_bodyparts()
	var/gibbing = TRUE
	if(length(bodyparts)) //Has bodypart, check if any has the BIO_STONE state and don't just gib them if you can.
		var/list/deleted_part_names
		gibbing = FALSE
		for(var/obj/item/bodypart/part as anything in bodyparts)
			if(!(part.biological_state & BIO_STONE))
				continue
			if(part.body_zone == BODY_ZONE_CHEST) //Ok, so, without a chest, we're pretty much going to be gibbed anyway.
				gibbing = TRUE
				break
			else
				deleted_part_names += part.name
				qdel(part) //This calls force_removal() with dismembered set to TRUE
		if(!gibbing && length(deleted_part_names))
			var/parts_text = english_list(deleted_part_names)
			rockman.investigate_log("had [rockman.p_their()] [parts_text] which all had BIO_STONE biological state) destroyed by a [src]", INVESTIGATE_CARGO)
			rockman.visible_message(span_warning("[rockman] is processed by [src]!"), span_userdanger("Your [parts_text] are shred into bits by [src]!"))

	if(gibbing)
		gib_mob(rockman)

///Called at the end of main_mob() if they were a bodyparts-less mob or their chest was made of stone...
/obj/machinery/bouldertech/proc/gib_mob(mob/living/rockman)
	rockman.visible_message(span_warning("[rockman] is processed by [src]!"), span_userdanger("You get processed into bits by [src]!"))
	rockman.investigate_log("was gibbed by [src] for having the MOB_MINERAL mob biotype", INVESTIGATE_DEATHS)
	rockman.gib(DROP_ALL_REMAINS)

/obj/machinery/bouldertech/proc/on_entered(datum/source, atom/movable/atom_movable)
	SIGNAL_HANDLER

	if(istype(atom_movable, /obj/item/boulder))
		INVOKE_ASYNC(src, PROC_REF(accept_boulder), atom_movable)
		return

	if(isliving(atom_movable))
		INVOKE_ASYNC(src, PROC_REF(accept_mob), atom_movable)
		return

/**
 * Looks for a boost to the machine's efficiency, and applies it if found.
 * Applied more on the chemistry integration but can be used for other things if desired.
 */
/obj/machinery/bouldertech/proc/check_for_boosts()
	PROTECTED_PROC(TRUE)

	refining_efficiency = initial(refining_efficiency) //Reset refining efficiency to 100%.

///Returns a map of reagent -> boost amount to increase this machines efficiency
/obj/machinery/bouldertech/proc/get_booster_reagents()
	RETURN_TYPE(/list/datum/reagents)

	return list()

/**
 * Checks if this machine can process this material
 * Arguments
 *
 * * datum/material/mat - the material to process
 */
/obj/machinery/bouldertech/proc/can_process_material(datum/material/mat)
	PROTECTED_PROC(TRUE)

	return FALSE

/obj/machinery/bouldertech/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(panel_open || user.combat_mode)
		return NONE

	if(istype(tool, /obj/item/boulder))
		var/obj/item/boulder/my_boulder = tool
		if(!accept_boulder(my_boulder))
			balloon_alert_to_viewers("cannot accept!")
			return ITEM_INTERACT_BLOCKING
		balloon_alert_to_viewers("accepted")
		return ITEM_INTERACT_SUCCESS

	if(istype(tool, /obj/item/card/id))
		if(points_held <= 0)
			balloon_alert_to_viewers("no points to claim!")
			if(!COOLDOWN_FINISHED(src, sound_cooldown))
				return ITEM_INTERACT_BLOCKING
			COOLDOWN_START(src, sound_cooldown, 1.5 SECONDS)
			playsound(src, 'sound/machines/buzz/buzz-sigh.ogg', 30, FALSE)
			return ITEM_INTERACT_BLOCKING

		var/obj/item/card/id/id_card = tool
		var/amount = tgui_input_number(user, "How many mining points do you wish to claim? ID Balance: [id_card.registered_account.mining_points], stored mining points: [points_held]", "Transfer Points", max_value = points_held, min_value = 0, round_value = 1)
		if(!amount)
			return ITEM_INTERACT_BLOCKING
		if(amount > points_held)
			amount = points_held
		id_card.registered_account.mining_points += amount
		points_held = round(points_held - amount)
		to_chat(user, span_notice("You claim [amount] mining points from \the [src] to [id_card]."))
		return ITEM_INTERACT_SUCCESS

	return NONE

/obj/machinery/bouldertech/wrench_act(mob/living/user, obj/item/tool)
	. = ITEM_INTERACT_BLOCKING
	if(default_unfasten_wrench(user, tool, time = 1.5 SECONDS) == SUCCESSFUL_UNFASTEN)
		if(anchored)
			begin_processing()
		else
			end_processing()
		update_appearance(UPDATE_ICON_STATE)
		return ITEM_INTERACT_SUCCESS

/obj/machinery/bouldertech/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, tool)

/obj/machinery/bouldertech/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(user, tool)

/obj/machinery/bouldertech/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN || panel_open)
		return
	if(!anchored)
		balloon_alert(user, "anchor it first!")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(panel_open)
		balloon_alert(user, "close panel!")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	var/obj/item/boulder/boulder = locate(/obj/item/boulder) in src
	if(!boulder)
		balloon_alert_to_viewers("no boulders to remove!")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(!remove_boulder(boulder))
		balloon_alert_to_viewers("no space to remove!")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/**
 * Accepts a boulder into the machinery, then converts it into minerals.
 * If the boulder can be fully processed by this machine, we take the materials, insert it into the silo, and destroy the boulder.
 * If the boulder has materials left, we make a copy of the boulder to hold the processable materials, take the processable parts, and eject the original boulder.
 * Arguments
 *
 * * obj/item/boulder/chosen_boulder - The boulder to being breaking down into minerals.
 */
/obj/machinery/bouldertech/proc/breakdown_boulder(obj/item/boulder/chosen_boulder)
	PRIVATE_PROC(TRUE)

	if(QDELETED(chosen_boulder))
		return
	if(chosen_boulder.loc != src)
		return
	if(!use_energy(active_power_usage, force = FALSE))
		say("Not enough energy!")
		return

	//if boulders are kept inside because there is no space to eject them, then they could be reprocessed, lets avoid that
	if(!chosen_boulder.processed_by)
		if(length(reagents.reagent_list))
			check_for_boosts() //Handles the mineral boosting, as well as creating waste. Must have reagents in the machine.

		//here we loop through the boulder's ores
		var/list/rejected_mats
		for(var/datum/material/possible_mat as anything in chosen_boulder.custom_materials)
			var/quantity = chosen_boulder.custom_materials[possible_mat] * refining_efficiency
			if(!can_process_material(possible_mat))
				LAZYSET(rejected_mats, possible_mat, quantity)
				continue
			points_held += round(quantity * possible_mat.points_per_boulder_unit) // put point total here into machine
			if(isnull(silo_materials.silo) || !silo_materials.mat_container.insert_amount_mat(quantity, possible_mat))
				new possible_mat.sheet_type(drop_location(), floor(quantity / SHEET_MATERIAL_AMOUNT))

		//puts back materials that couldn't be processed
		if(LAZYLEN(rejected_mats))
			chosen_boulder.set_custom_materials(rejected_mats, 1)

		//break the boulder down if we have processed all its materials
		if(!length(chosen_boulder.custom_materials))
			playsound(loc, usage_sound, 50, TRUE, SHORT_RANGE_SOUND_EXTRARANGE)
			if(istype(chosen_boulder, /obj/item/boulder/artifact))
				points_held = round((points_held + MINER_POINT_MULTIPLIER)) /// Artifacts give bonus points!
			chosen_boulder.break_apart()
			return //We've processed all the materials in the boulder, so we can just destroy it in break_apart.

		chosen_boulder.processed_by = src

	//eject the boulder since we are done with it
	remove_boulder(chosen_boulder)

/obj/machinery/bouldertech/process()
	if(!anchored || panel_open || !is_operational || (machine_stat & (BROKEN | NOPOWER)))
		return

	var/boulders_found = FALSE
	var/boulders_processed = boulders_processing_count
	for(var/obj/item/boulder/potential_boulder in contents)
		boulders_found = TRUE
		if(boulders_processed <= 0)
			break //Try again next time
		boulders_processed--

		if(potential_boulder.durability > 0)
			potential_boulder.durability -= 1
			if(potential_boulder.durability > 0)
				continue

		breakdown_boulder(potential_boulder)
		boulders_found = FALSE

	//when the boulder is removed it plays sound and displays a balloon alert. Don't overlap when that happens
	if(boulders_found)
		playsound(loc, usage_sound, 29, FALSE, SHORT_RANGE_SOUND_EXTRARANGE)
		balloon_alert_to_viewers(action)

/**
 * Ejects a boulder from the machine. Used when a boulder is finished processing, or when a boulder can't be processed.
 * Arguments
 *
 * * obj/item/boulder/specific_boulder - the boulder to remove
 */
/obj/machinery/bouldertech/proc/remove_boulder(obj/item/boulder/specific_boulder)
	PRIVATE_PROC(TRUE)

	if(QDELETED(specific_boulder))
		return TRUE
	if(locate(/obj/item/boulder) in loc) //There is an boulder in our loc. it has be removed so we don't clog up our loc with even more boulders
		return FALSE
	if(!length(specific_boulder.custom_materials))
		specific_boulder.break_apart()
		return TRUE

	//Reset durability to little random lower value cause we have crushed it so many times
	var/size = specific_boulder.boulder_size
	if(size == BOULDER_SIZE_SMALL)
		specific_boulder.durability = rand(2, BOULDER_SIZE_SMALL - 1)
	else
		specific_boulder.durability = rand(BOULDER_SIZE_SMALL, size - 1)
	specific_boulder.processed_by = src //so we don't take in the boulder again after we just ejected it
	specific_boulder.forceMove(drop_location())
	specific_boulder.processed_by = null //now since move is done we can safely clear the reference
	playsound(loc, 'sound/machines/ping.ogg', 50, FALSE)

	return TRUE
