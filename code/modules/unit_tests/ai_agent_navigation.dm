/// Camera visibility is built asynchronously by the camera chunks; the eye location is what this test needs.
/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation
	var/turf/hidden_camera_turf
	var/camera_visibility_checks = 0

/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation/is_camera_visible_turf(turf/target)
	camera_visibility_checks++
	return target && target != hidden_camera_turf

/datum/unit_test/ai_agent_camera_destination_deltas

/datum/unit_test/ai_agent_camera_destination_deltas/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/navigation)
	var/list/camera = list(
		"area" = "Test",
		"x" = 1,
		"y" = 2,
		"z" = 1,
		"destinations" = list(),
		"destinations_truncated" = FALSE,
	)
	var/list/first_destination = list(
		"ref" = "camera-a",
		"kind" = "camera",
		"name" = "A",
		"area" = "Test",
	)
	var/list/second_destination = list(
		"ref" = "camera-b",
		"kind" = "camera",
		"name" = "B",
		"area" = "Test",
	)
	var/list/initial_destinations = list(first_destination, second_destination)

	var/list/initial_camera = controller.prepare_tick_camera_destinations(camera, initial_destinations, FALSE)
	TEST_ASSERT("destinations" in initial_camera, "The first tick must send a full destination snapshot")
	TEST_ASSERT_EQUAL(length(initial_camera["destinations"]), 2, "The initial snapshot must contain every destination")

	controller.last_camera_destinations = initial_destinations
	controller.camera_destinations_initialized = TRUE
	var/list/unchanged_camera = controller.prepare_tick_camera_destinations(camera, initial_destinations, FALSE)
	TEST_ASSERT(!("destinations" in unchanged_camera), "Unchanged destinations should be omitted")
	TEST_ASSERT(!("destinations_delta" in unchanged_camera), "Unchanged destinations should not send an empty delta")
	var/list/reordered_camera = controller.prepare_tick_camera_destinations(camera, list(second_destination, first_destination), FALSE)
	TEST_ASSERT("destinations" in reordered_camera, "Reordered catalogs should send a full snapshot")

	var/list/updated_destination = list(
		"ref" = "camera-c",
		"kind" = "camera",
		"name" = "C",
		"area" = "Test",
	)
	var/list/fourth_destination = list(
		"ref" = "camera-d",
		"kind" = "camera",
		"name" = "D",
		"area" = "Test",
	)
	var/list/updated_destinations = list(first_destination, updated_destination, fourth_destination)
	var/list/updated_camera = controller.prepare_tick_camera_destinations(camera, updated_destinations, FALSE)
	var/list/delta = updated_camera["destinations_delta"]
	TEST_ASSERT_EQUAL(length(delta["upsert"]), 2, "New destinations should be upserted")
	TEST_ASSERT_EQUAL(delta["upsert"][1]["ref"], "camera-c", "Deltas should preserve current destination order")
	TEST_ASSERT_EQUAL(delta["upsert"][2]["ref"], "camera-d", "Deltas should preserve current destination order")
	TEST_ASSERT_EQUAL(length(delta["remove"]), 1, "Removed destinations should be removed")
	TEST_ASSERT_EQUAL(delta["remove"][1], "camera-b", "Deltas should identify removed refs")

	controller.last_camera_destinations = updated_destinations
	controller.last_camera_destinations_truncated = TRUE
	var/list/truncated_camera = controller.prepare_tick_camera_destinations(camera, updated_destinations, FALSE)
	TEST_ASSERT("destinations" in truncated_camera, "A full snapshot must restore a previously truncated catalog")
	TEST_ASSERT(!truncated_camera["destinations_truncated"], "A complete replacement snapshot must clear truncation")
	controller.last_camera_destinations_truncated = FALSE
	var/list/incomplete_camera = controller.prepare_tick_camera_destinations(camera, updated_destinations, TRUE)
	TEST_ASSERT("destinations" in incomplete_camera, "An incomplete catalog must establish its truncation state")
	controller.last_camera_destinations_truncated = TRUE
	incomplete_camera = controller.prepare_tick_camera_destinations(camera, updated_destinations, TRUE)
	TEST_ASSERT(!("destinations" in incomplete_camera), "An unchanged truncated catalog should be omitted")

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
	var/found_camera = FALSE
	for(var/list/destination as anything in initial_destinations)
		if(destination["ref"] == REF(beta) && destination["kind"] == "camera")
			found_camera = TRUE
	TEST_ASSERT(found_camera, "Catalog discovery should include eligible cameras")
	var/visibility_checks_before_catalog = controller.camera_visibility_checks
	controller.build_tick_camera_destinations()
	TEST_ASSERT(controller.camera_visibility_checks > visibility_checks_before_catalog, \
		"Catalog discovery should run immediate camera visibility checks")

	// Rejections leave the eye where it was.
	var/obj/machinery/camera/deleted = allocate(/obj/machinery/camera, core_turf)
	deleted.c_tag = "Deleted"
	var/deleted_ref = REF(deleted)
	qdel(deleted)
	var/list/non_atom_target = list()
	for(var/bad_ref in list("not-a-ref", REF(ai), REF(core_turf), deleted_ref))
		TEST_ASSERT_EQUAL(jump(controller, bad_ref)["reason"], "invalid_ref", "Refs that are not live cameras or areas must be rejected: [bad_ref]")
		TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A rejected jump must not move the eye")
	TEST_ASSERT_EQUAL(jump(controller, REF(non_atom_target))["reason"], "invalid_ref", \
		"Non-atom references must be rejected without a runtime")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A non-atom ref must not move the eye")
	alpha.network = list("not_the_ai_network")
	var/list/wrong_network = jump(controller, REF(alpha))
	TEST_ASSERT_EQUAL(wrong_network["reason"], "not_visible", "Cameras outside the AI's network must stay unreachable even if their ref is known")
	TEST_ASSERT_EQUAL(wrong_network["action_index"], 0, "Rejected jumps must retain their action index")
	TEST_ASSERT_EQUAL(wrong_network["type"], "jump_to_camera", "Rejected jumps must retain their action type")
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

	controller.hidden_camera_turf = alpha_turf
	TEST_ASSERT_EQUAL(jump(controller, REF(alpha))["reason"], "not_visible", "A camera without visible turf must be rejected")
	TEST_ASSERT_EQUAL(length(controller.build_tick_camera()["destinations"]), 2, "A camera without visible turf must not be advertised")
	TEST_ASSERT(jump(controller, REF(test_area))["ok"], "Area selection should fall back to a visible camera")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), beta_turf, "An invisible first camera must not prevent area fallback")
	ai.eyeobj.setLoc(origin)
	controller.hidden_camera_turf = null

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
	beta.c_tag = alpha.c_tag
	var/list/tied_catalog = controller.build_tick_camera_destinations()["destinations"]
	var/first_ref = tied_catalog[1]["ref"]
	var/alpha_index = SScameras.cameras.Find(alpha)
	var/beta_index = SScameras.cameras.Find(beta)
	SScameras.cameras.Swap(alpha_index, beta_index)
	var/list/reordered_catalog = controller.build_tick_camera_destinations()["destinations"]
	var/list/tied_result = jump(controller, REF(test_area))
	SScameras.cameras.Swap(alpha_index, beta_index)
	TEST_ASSERT_EQUAL(json_encode(reordered_catalog), json_encode(tied_catalog), "Equal tags must not depend on registry order")
	TEST_ASSERT(tied_result["ok"], "An area with equal-tag cameras should accept a jump")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), get_turf(locate(first_ref)), "Area resolution must use the same tie-breaker as the catalog")
	beta.c_tag = "Beta"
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
	ai.is_agent_controlled = FALSE
	TEST_ASSERT_EQUAL(controller.handle_agent_jump_to_camera(list("target_ref" = REF(beta)), 0)["reason"], "failed", "An AI without agent control must not jump")
	ai.is_agent_controlled = TRUE
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "Gated jumps must not move the eye")

	for(var/camera_index in 1 to 17)
		var/obj/machinery/camera/extra_camera = allocate(/obj/machinery/camera, core_turf)
		extra_camera.c_tag = "Zulu [camera_index]"
		extra_camera.network = list(ai.network)
	var/list/exact_camera = controller.build_tick_camera()
	TEST_ASSERT_EQUAL(length(exact_camera["destinations"]), 20, "An exact-fit catalog should use every slot")
	TEST_ASSERT(!exact_camera["destinations_truncated"], "An exact-fit catalog must not be marked truncated")
	SScameras.cameras += alpha
	var/list/duplicate_camera = controller.build_tick_camera()
	SScameras.cameras.Cut(length(SScameras.cameras), length(SScameras.cameras) + 1)
	TEST_ASSERT_EQUAL(json_encode(duplicate_camera["destinations"]), json_encode(exact_camera["destinations"]), "Duplicate camera entries must not change the catalog")
	TEST_ASSERT(!duplicate_camera["destinations_truncated"], "Duplicate camera entries must not count toward truncation")
	var/obj/machinery/camera/overflow_camera = allocate(/obj/machinery/camera, core_turf)
	overflow_camera.c_tag = "Zulu overflow"
	overflow_camera.network = list(ai.network)
	var/list/full_camera_catalog = controller.build_tick_camera()
	TEST_ASSERT_EQUAL(length(full_camera_catalog["destinations"]), 21, "Camera destinations must not have a fixed entry limit")
	TEST_ASSERT(!full_camera_catalog["destinations_truncated"], "A complete destination catalog must not be marked truncated")
