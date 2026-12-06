/// Camera visibility is built asynchronously by the camera chunks; the eye location is what this test needs.
/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation

/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation/is_camera_visible_turf(turf/target)
	return !!target

/datum/unit_test/ai_agent_jump_to_camera

/datum/unit_test/ai_agent_jump_to_camera/proc/jump(datum/controller/subsystem/ai_agent/controller, target_ref)
	controller.action_cooldowns = list()
	var/list/results = controller.handle_tick_actions(list(list("type" = "jump_to_camera", "target_ref" = target_ref)))
	return results[1]

/datum/unit_test/ai_agent_jump_to_camera/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/turf/core_turf = run_loc_floor_bottom_left
	var/turf/alpha_turf = get_step(core_turf, EAST)
	var/turf/beta_turf = get_step(alpha_turf, EAST)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, core_turf, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "jump-to-camera"
	var/turf/origin = get_turf(ai.eyeobj)

	var/obj/machinery/camera/beta = allocate(/obj/machinery/camera, beta_turf)
	beta.c_tag = "Beta"
	var/obj/machinery/camera/alpha = allocate(/obj/machinery/camera, alpha_turf)
	alpha.c_tag = "Alpha"
	var/area/test_area = get_area(core_turf)

	// Rejections leave the eye where it was.
	var/obj/machinery/camera/deleted = allocate(/obj/machinery/camera, core_turf)
	deleted.c_tag = "Deleted"
	var/deleted_ref = REF(deleted)
	qdel(deleted)
	for(var/bad_ref in list("not-a-ref", REF(ai), REF(core_turf), deleted_ref))
		TEST_ASSERT_EQUAL(jump(controller, bad_ref)["reason"], "invalid_ref", "Refs that are not live cameras or areas must be rejected: [bad_ref]")
		TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A rejected jump must not move the eye")
	alpha.network = list("not_the_ai_network")
	var/list/wrong_network = jump(controller, REF(alpha))
	TEST_ASSERT_EQUAL(wrong_network["reason"], "not_visible", "Cameras outside the AI's network must stay unreachable even if their ref is known")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A network-restricted jump must not move the eye")
	alpha.network = list(CAMERANET_NETWORK_SS13)
	alpha.camera_enabled = FALSE
	TEST_ASSERT_EQUAL(jump(controller, REF(alpha))["reason"], "not_visible", "Disabled cameras must be rejected")
	alpha.camera_enabled = TRUE
	alpha.set_machine_stat(alpha.machine_stat | EMPED)
	TEST_ASSERT_EQUAL(jump(controller, REF(alpha))["reason"], "not_visible", "EMPed cameras must be rejected")
	alpha.set_machine_stat(alpha.machine_stat & ~EMPED)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "Unusable cameras must not move the eye")

	// A camera ref jumps the real eye, and perception follows it.
	var/list/camera_result = jump(controller, REF(beta))
	TEST_ASSERT(camera_result["ok"], "A selectable camera should accept a jump")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), beta_turf, "A camera jump must move the AI eye")
	var/list/camera_view = controller.build_tick_camera()
	TEST_ASSERT_EQUAL(camera_view["x"], beta_turf.x, "Perception must report the new eye location")
	TEST_ASSERT_EQUAL(camera_view["y"], beta_turf.y, "Perception must report the new eye location")

	// The same target is on cooldown, and the dispatcher keeps cooldowns for successful jumps only.
	var/list/cooled = controller.handle_tick_actions(list(list("type" = "jump_to_camera", "target_ref" = REF(beta))))
	TEST_ASSERT_EQUAL(cooled[1]["reason"], "cooldown", "Repeated jumps to one target must be cooled down")

	// An area ref resolves deterministically to its first selectable camera by tag.
	ai.eyeobj.setLoc(origin)
	var/list/area_result = jump(controller, REF(test_area))
	TEST_ASSERT(area_result["ok"], "An area with selectable cameras should accept a jump")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), alpha_turf, "Area jumps must choose the lowest camera tag")
	ai.eyeobj.setLoc(origin)
	alpha.camera_enabled = FALSE
	beta.camera_enabled = FALSE
	TEST_ASSERT_EQUAL(jump(controller, REF(test_area))["reason"], "not_visible", "An area without usable cameras must be rejected")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A rejected area jump must not move the eye")
	alpha.camera_enabled = TRUE
	beta.camera_enabled = TRUE

	// Agent state gates.
	ai.control_disabled = TRUE
	TEST_ASSERT_EQUAL(jump(controller, REF(beta))["reason"], "failed", "An AI with disabled control must not jump")
	ai.control_disabled = FALSE
	controller.actions_enabled = FALSE
	TEST_ASSERT_EQUAL(jump(controller, REF(beta))["reason"], "disabled", "The admin kill switch must block jumps")
	controller.actions_enabled = TRUE
	ai.stat = DEAD
	TEST_ASSERT_EQUAL(controller.handle_agent_jump_to_camera(list("target_ref" = REF(beta)), 0)["reason"], "dead", "A dead AI must not jump")
	ai.stat = CONSCIOUS
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "Gated jumps must not move the eye")
