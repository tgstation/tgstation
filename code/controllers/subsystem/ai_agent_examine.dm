/// Protocol cap on examine_text, in characters.
#define AI_AGENT_EXAMINE_TEXT_LIMIT 1000

/datum/controller/subsystem/ai_agent
	/// Refs of the entities in the latest built snapshot; examine only accepts these.
	var/list/snapshot_entity_refs = list()

/// Return sanitized examine text for a camera-visible entity from the latest snapshot.
/datum/controller/subsystem/ai_agent/proc/handle_agent_examine(list/action, action_index)
	if(!CONFIG_GET(flag/ai_agent_examine_enabled))
		return agent_action_result("examine", action_index, FALSE, "disabled")
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("examine", action_index, FALSE, "dead")
	if(ai.incapacitated || ai.control_disabled || !can_perceive_camera() || QDELETED(ai.eyeobj))
		return agent_action_result("examine", action_index, FALSE, "failed")

	var/target_ref = action["target_ref"]
	if(!istext(target_ref) || !snapshot_entity_refs[target_ref])
		return agent_action_result("examine", action_index, FALSE, "invalid_ref")
	var/atom/target = locate(target_ref)
	if(QDELETED(target) || isturf(target) || target == ai)
		return agent_action_result("examine", action_index, FALSE, "invalid_ref")
	if(!is_examine_target_visible(target, ai.eyeobj))
		return agent_action_result("examine", action_index, FALSE, "not_visible")

	var/list/lines = list(target.get_examine_name(ai))
	lines += target.examine(ai)
	var/text = ai.sanitize_agent_text(replacetext(jointext(lines, " "), "\n", " "), AI_AGENT_EXAMINE_TEXT_LIMIT)
	var/list/result = agent_action_result("examine", action_index, TRUE)
	result["examine_text"] = trim(text)
	return result

/// Visibility is decided from the AI eye and cameras, never from a client or the AI mob's own view.
/datum/controller/subsystem/ai_agent/proc/is_examine_target_visible(atom/target, mob/eye/camera/ai/eye)
	if(!isturf(target.loc))
		return FALSE
	if(target.invisibility > eye.see_invisible)
		return FALSE
	if(ishuman(target) && HAS_TRAIT(target, TRAIT_INVISIBLE_MAN))
		return FALSE
	var/turf/target_turf = get_snapshot_entity_turf(target)
	if(!target_turf || !is_camera_visible_turf(target_turf))
		return FALSE
	var/list/visible_turfs = get_eye_visible_turfs()
	return islist(visible_turfs) && (target_turf in visible_turfs)

#undef AI_AGENT_EXAMINE_TEXT_LIMIT
