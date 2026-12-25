/datum/bt_node/ai_behavior/add_to_interact_cooldown
	var/target_key
	var/ignore_list = BB_TEMPORARY_IGNORE_TARGETS
	var/interact_cooldown = 1 MINUTES

/datum/bt_node/ai_behavior/add_to_interact_cooldown/perform(seconds_per_tick, datum/ai_controller/controller)
	. = ..()
	if(!controller.blackboard_key_exists(target_key))
		return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_FAILED
	add_to_blacklist(controller, controller.blackboard[target_key], interact_cooldown)
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED

/datum/bt_node/ai_behavior/add_to_interact_cooldown/proc/add_to_blacklist(datum/ai_controller/controller, atom/target, duration)
	if(QDELETED(target))
		return
	controller.set_blackboard_key_assoc_lazylist(ignore_list, target, TRUE)
	addtimer(CALLBACK(src, PROC_REF(remove_from_blacklist), target), duration)

/datum/bt_node/ai_behavior/add_to_interact_cooldown/proc/remove_from_blacklist(atom/target)
	if(QDELETED(target))
		return
	owning_controller?.remove_from_blackboard_lazylist_key(ignore_list, target)
