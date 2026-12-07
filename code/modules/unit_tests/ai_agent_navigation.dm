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
	ai.network = "AI_AGENT_CAMERA_TEST"
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "jump-to-camera"
	var/turf/origin = get_turf(ai.eyeobj)

	var/obj/machinery/camera/beta = allocate(/obj/machinery/camera, beta_turf)
	beta.c_tag = "Beta"
	beta.network = list(ai.network)
	var/obj/machinery/camera/alpha = allocate(/obj/machinery/camera, alpha_turf)
	alpha.c_tag = "Alpha"
	alpha.network = list(ai.network)
	var/area/test_area = get_area(core_turf)

	var/list/initial_camera = controller.build_tick_camera()
	var/list/initial_destinations = initial_camera["destinations"]
	TEST_ASSERT_EQUAL(length(initial_destinations), 3, "Usable cameras and their area should be discoverable")
	TEST_ASSERT_EQUAL(initial_destinations[1]["ref"], REF(alpha), "Camera destinations should use camera refs")
	TEST_ASSERT_EQUAL(initial_destinations[1]["kind"], "camera", "Camera destinations should identify camera refs")
	TEST_ASSERT_EQUAL(initial_destinations[2]["ref"], REF(test_area), "Areas should be selectable destination refs")
	TEST_ASSERT_EQUAL(initial_destinations[2]["kind"], "area", "Area destinations should identify area refs")
	TEST_ASSERT(!initial_camera["destinations_truncated"], "A small destination catalog must not be truncated")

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
	var/list/restricted_destinations = controller.build_tick_camera()["destinations"]
	TEST_ASSERT_EQUAL(length(restricted_destinations), 2, "Network-restricted cameras must not be advertised")
	TEST_ASSERT_EQUAL(restricted_destinations[1]["ref"], REF(beta), "The accessible camera should remain advertised")
	TEST_ASSERT_EQUAL(restricted_destinations[2]["ref"], REF(test_area), "Areas should remain when an accessible camera exists")
	alpha.network = list(ai.network)
	alpha.camera_enabled = FALSE
	TEST_ASSERT_EQUAL(jump(controller, REF(alpha))["reason"], "not_visible", "Disabled cameras must be rejected")
	var/list/disabled_destinations = controller.build_tick_camera()["destinations"]
	TEST_ASSERT_EQUAL(length(disabled_destinations), 2, "Disabled cameras must not be advertised")
	alpha.camera_enabled = TRUE
	alpha.set_machine_stat(alpha.machine_stat | EMPED)
	TEST_ASSERT_EQUAL(jump(controller, REF(alpha))["reason"], "not_visible", "EMPed cameras must be rejected")
	var/list/emped_destinations = controller.build_tick_camera()["destinations"]
	TEST_ASSERT_EQUAL(length(emped_destinations), 2, "EMPed cameras must not be advertised")
	alpha.set_machine_stat(alpha.machine_stat & ~EMPED)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "Unusable cameras must not move the eye")

	// A camera ref jumps the real eye, and perception follows it.
	var/list/camera_result = jump(controller, REF(beta))
	TEST_ASSERT(camera_result["ok"], "A selectable camera should accept a jump")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), beta_turf, "A camera jump must move the AI eye")
	var/list/camera_view = controller.build_tick_camera()
	TEST_ASSERT_EQUAL(camera_view["x"], beta_turf.x, "Perception must report the new eye location")
	TEST_ASSERT_EQUAL(camera_view["y"], beta_turf.y, "Perception must report the new eye location")
	TEST_ASSERT_EQUAL(camera_view["camera_ref"], REF(beta), "Perception should identify the unique camera at the current view")
	var/obj/machinery/door/airlock/visible_door = allocate(/obj/machinery/door/airlock, beta_turf)
	visible_door.invisibility = 0
	var/list/switched_snapshot = controller.build_tick_snapshot()
	TEST_ASSERT_NOTNULL(switched_snapshot, "Perception should include a snapshot after switching cameras")
	TEST_ASSERT_EQUAL(switched_snapshot["entities"][1]["ref"], REF(visible_door), \
		"The post-switch snapshot should describe entities at the new view")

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
	var/list/no_destinations = controller.build_tick_camera()
	TEST_ASSERT_EQUAL(length(no_destinations["destinations"]), 0, "Unavailable cameras must produce an empty destination list")
	TEST_ASSERT(!no_destinations["destinations_truncated"], "An empty destination list must not be marked truncated")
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
	ai.stat = 0
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "Gated jumps must not move the eye")

	for(var/camera_index in 1 to 20)
		var/obj/machinery/camera/extra_camera = allocate(/obj/machinery/camera, core_turf)
		extra_camera.c_tag = "Zulu [camera_index]"
		extra_camera.network = list(ai.network)
	var/list/truncated_camera = controller.build_tick_camera()
	TEST_ASSERT_EQUAL(length(truncated_camera["destinations"]), 20, "Camera destinations must respect the wire limit")
	TEST_ASSERT(truncated_camera["destinations_truncated"], "Omitted valid destinations must set the truncation flag")
