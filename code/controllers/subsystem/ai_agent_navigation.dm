/// Whether the agent's AI could pick this camera from its own camera list.
/datum/controller/subsystem/ai_agent/proc/is_selectable_camera(obj/machinery/camera/camera, mob/living/silicon/ai/ai)
	if(QDELETED(camera) || !camera.c_tag || !(camera in SScameras.cameras))
		return FALSE
	if(!length(camera.network & list(ai.network)) || !camera.can_use())
		return FALSE
	return !!get_turf(camera)

/// Deterministic area resolution: the first selectable camera by tag, matching the human camera list order.
/datum/controller/subsystem/ai_agent/proc/pick_area_camera(area/target_area, mob/living/silicon/ai/ai)
	var/list/candidates = list()
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(is_selectable_camera(camera, ai) && camera.get_room_area() == target_area)
			candidates += camera
	if(!length(candidates))
		return null
	sortTim(candidates, GLOBAL_PROC_REF(cmp_camera_ctag_asc))
	return candidates[1]

/// Move the keyless agent's eye through the same switchCamera path a human AI uses.
/// Discovery limitation: perception currently sends `camera_ref` as null and snapshot entities carry no camera or
/// area refs, so the model can only name a camera/area ref it was given elsewhere.
/datum/controller/subsystem/ai_agent/proc/handle_agent_jump_to_camera(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("jump_to_camera", action_index, FALSE, "dead")
	if(ai.incapacitated || ai.control_disabled || !can_perceive_camera() || QDELETED(ai.eyeobj))
		return agent_action_result("jump_to_camera", action_index, FALSE, "failed")

	var/target_ref = action["target_ref"]
	var/atom/target = istext(target_ref) ? locate(target_ref) : null
	var/obj/machinery/camera/destination
	if(istype(target, /obj/machinery/camera))
		destination = target
	else if(istype(target, /area) && !QDELETED(target))
		destination = pick_area_camera(target, ai)
		if(!destination)
			return agent_action_result("jump_to_camera", action_index, FALSE, "not_visible")
	else
		return agent_action_result("jump_to_camera", action_index, FALSE, "invalid_ref")
	if(QDELETED(destination))
		return agent_action_result("jump_to_camera", action_index, FALSE, "invalid_ref")
	if(!is_selectable_camera(destination, ai))
		return agent_action_result("jump_to_camera", action_index, FALSE, "not_visible")
	if(!ai.switchCamera(destination))
		return agent_action_result("jump_to_camera", action_index, FALSE, "failed")
	return agent_action_result("jump_to_camera", action_index, TRUE)
