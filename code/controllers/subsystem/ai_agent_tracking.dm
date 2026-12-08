/// Start the keyless agent's AI tracking a mob through the same trackable datum and can_track rules a human AI uses.
/// Following, recheck timeouts and teardown (deletion, reset, loss of coverage) are handled by /datum/trackable.
/datum/controller/subsystem/ai_agent/proc/handle_agent_track_mob(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("track_mob", action_index, FALSE, "dead")
	if(ai.incapacitated || ai.control_disabled || !can_perceive_camera() || QDELETED(ai.eyeobj) || !ai.ai_tracking_tool)
		return agent_action_result("track_mob", action_index, FALSE, "failed")

	var/mob_ref = action["mob_ref"]
	var/mob/living/target = istext(mob_ref) ? locate(mob_ref) : null
	if(!isliving(target) || QDELETED(target))
		return agent_action_result("track_mob", action_index, FALSE, "invalid_ref")
	if(isAI(target) || !target.can_track(ai))
		return agent_action_result("track_mob", action_index, FALSE, "not_visible")

	// Track the resolved mob directly: the name-based track_mob proc is ambiguous for duplicate names.
	ai.ai_tracking_tool.set_tracked_mob(target, ai)
	if(ai.ai_tracking_tool.tracked_mob != target)
		return agent_action_result("track_mob", action_index, FALSE, "failed")
	return agent_action_result("track_mob", action_index, TRUE)
