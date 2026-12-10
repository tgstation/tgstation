/// Start the keyless agent's AI tracking a mob through the same trackable datum a human AI uses.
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

	// Use the same name-based target selection as the human AI UI. Clear the previous target first
	// so a failed request leaves the eye where it is instead of silently continuing an old track.
	ai.ai_tracking_tool.reset_tracking()
	ai.ai_tracking_tool.track_mob(ai, target)
	if(!ai.ai_tracking_tool.tracked_mob)
		return agent_action_result("track_mob", action_index, FALSE, "failed")
	return agent_action_result("track_mob", action_index, TRUE)
