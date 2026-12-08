/// Whether this camera is available to the AI, without checking its current visibility.
/datum/controller/subsystem/ai_agent/proc/is_camera_available_to_ai(obj/machinery/camera/camera, mob/living/silicon/ai/ai)
	if(QDELETED(ai) || QDELETED(camera) || !camera.c_tag || !(camera in SScameras.cameras))
		return FALSE
	if(!length(camera.network & list(ai.network)) || !camera.can_use())
		return FALSE
	return TRUE

/// Whether the agent's AI could pick this camera from its own camera list.
/datum/controller/subsystem/ai_agent/proc/is_selectable_camera(obj/machinery/camera/camera, mob/living/silicon/ai/ai)
	if(!is_camera_available_to_ai(camera, ai))
		return FALSE
	var/turf/camera_turf = get_turf(camera)
	return camera_turf && is_camera_visible_turf(camera_turf)

/// Visibility for catalog discovery must use existing chunk state, not generate or update chunks.
/datum/controller/subsystem/ai_agent/proc/is_catalog_selectable_camera(obj/machinery/camera/camera, mob/living/silicon/ai/ai)
	if(!is_camera_available_to_ai(camera, ai))
		return FALSE
	var/turf/camera_turf = get_turf(camera)
	return camera_turf && is_cached_camera_visible_turf(camera_turf)

/// Check only already-computed visibility; catalog discovery must not force camera chunk updates.
/datum/controller/subsystem/ai_agent/proc/is_cached_camera_visible_turf(turf/target)
	if(!target)
		return FALSE
	var/datum/camerachunk/chunk = SScameras.get_camera_chunk(target.x, target.y, target.z)
	return chunk && chunk.visibleTurfs[target]

/// Match the camera list's tag order, with a stable tie-breaker for duplicate tags.
/proc/cmp_ai_agent_camera_asc(obj/machinery/camera/first, obj/machinery/camera/second)
	return cmp_camera_ctag_asc(first, second) || cmp_text_asc(REF(first), REF(second))

/// Deterministic area resolution: the first selectable camera by tag, matching the human camera list order.
/datum/controller/subsystem/ai_agent/proc/pick_area_camera(area/target_area, mob/living/silicon/ai/ai)
	var/list/candidates = list()
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(is_selectable_camera(camera, ai) && camera.get_room_area() == target_area)
			candidates += camera
	if(!length(candidates))
		return null
	sortTim(candidates, GLOBAL_PROC_REF(cmp_ai_agent_camera_asc))
	return candidates[1]

/// Move the keyless agent's eye through the same switchCamera path a human AI uses.
/// Perception supplies current camera/area refs, but availability is revalidated here at dispatch.
/datum/controller/subsystem/ai_agent/proc/handle_agent_jump_to_camera(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("jump_to_camera", action_index, FALSE, "dead")
	if(!has_active_agent() || !actions_enabled || ai.incapacitated || ai.control_disabled || \
		!can_perceive_camera() || QDELETED(ai.eyeobj) || ai.eyeobj.ai != ai)
		return agent_action_result("jump_to_camera", action_index, FALSE, "failed")

	var/target_ref = action["target_ref"]
	var/atom/target = istext(target_ref) ? locate(target_ref) : null
	var/obj/machinery/camera/destination
	if(!istype(target, /atom) || QDELETED(target))
		return agent_action_result("jump_to_camera", action_index, FALSE, "invalid_ref")
	if(istype(target, /obj/machinery/camera))
		destination = target
	else if(istype(target, /area))
		destination = pick_area_camera(target, ai)
		if(!destination)
			return agent_action_result("jump_to_camera", action_index, FALSE, "not_visible")
	else
		return agent_action_result("jump_to_camera", action_index, FALSE, "invalid_ref")
	if(QDELETED(destination))
		return agent_action_result("jump_to_camera", action_index, FALSE, "invalid_ref")
	if(!is_selectable_camera(destination, ai))
		return agent_action_result("jump_to_camera", action_index, FALSE, "not_visible")
	var/turf/destination_turf = get_turf(destination)
	if(!ai.switchCamera(destination) || get_turf(ai.eyeobj) != destination_turf)
		return agent_action_result("jump_to_camera", action_index, FALSE, "failed")
	return agent_action_result("jump_to_camera", action_index, TRUE)
