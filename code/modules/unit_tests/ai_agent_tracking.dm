/datum/ai_agent_test_away_level_guard
	var/z_level
	var/had_trait

/datum/ai_agent_test_away_level_guard/New(z)
	. = ..()
	z_level = z
	var/datum/space_level/level = SSmapping.z_list[z_level]
	had_trait = level.traits[ZTRAIT_AWAY]
	level.traits -= ZTRAIT_AWAY

/datum/ai_agent_test_away_level_guard/Destroy()
	var/datum/space_level/level = SSmapping.z_list[z_level]
	if(had_trait)
		level.traits[ZTRAIT_AWAY] = had_trait
	return ..()

/// Tracking follow-up checks that the AI is the real subsystem's agent, so point it at the test AI.
/datum/ai_agent_test_agent_guard
	var/mob/living/silicon/ai/agent_controlled/previous
	var/previous_actions_enabled

/datum/ai_agent_test_agent_guard/New(mob/living/silicon/ai/agent_controlled/ai)
	. = ..()
	previous = SSai_agent.agent_ai
	previous_actions_enabled = SSai_agent.actions_enabled
	SSai_agent.agent_ai = ai
	SSai_agent.actions_enabled = TRUE

/datum/ai_agent_test_agent_guard/Destroy()
	SSai_agent.agent_ai = previous
	SSai_agent.actions_enabled = previous_actions_enabled
	return ..()

/datum/unit_test/ai_agent_track_mob

/datum/unit_test/ai_agent_track_mob/proc/track(datum/controller/subsystem/ai_agent/controller, mob_ref)
	controller.action_cooldowns = list()
	var/list/results = controller.handle_tick_actions(list(list("type" = "track_mob", "mob_ref" = mob_ref)))
	return results[1]

/datum/unit_test/ai_agent_track_mob/Run()
	var/datum/ai_agent_test_config_guard/config_guard = allocate(/datum/ai_agent_test_config_guard)
	var/turf/core_turf = run_loc_floor_bottom_left
	var/turf/near_turf = get_step(core_turf, EAST)
	var/turf/far_turf = get_step(near_turf, EAST)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, core_turf, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "track-mob"
	allocate(/datum/ai_agent_test_agent_guard, ai)
	var/datum/trackable/tracking = ai.ai_tracking_tool
	var/turf/origin = get_turf(ai.eyeobj)

	var/obj/machinery/camera/camera = allocate(/obj/machinery/camera, core_turf)
	camera.c_tag = "Tracking"
	// The AI eye already watches this chunk, so camera updates are delayed; refresh coverage now.
	for(var/turf/covered as anything in list(core_turf, near_turf, far_turf))
		var/datum/camerachunk/chunk = SScameras.generate_chunk(covered.x, covered.y, covered.z)
		chunk.update()
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, near_turf)
	var/mob/living/carbon/human/consistent/other_crew = allocate(/mob/living/carbon/human/consistent, near_turf)
	var/mob/living/silicon/ai/agent_controlled/other_ai = allocate( \
		/mob/living/silicon/ai/agent_controlled, near_turf, null, /datum/ai_laws/default/asimov)
	TEST_ASSERT(!crew.can_track(ai), "Away levels must stay untrackable under the real game rules")
	TEST_ASSERT_EQUAL(track(controller, REF(crew))["reason"], "not_visible", "The agent must not track mobs on away levels")
	// The unit test room is an away level; clear the trait so the real camera rules apply to it.
	allocate(/datum/ai_agent_test_away_level_guard, core_turf.z)
	TEST_ASSERT(crew.can_track(ai), "The test room must give the camera real coverage of the target")
	TEST_ASSERT(other_ai.can_track(ai), "The test AI target must otherwise satisfy silicon tracking rules")

	// Rejections start no tracking and leave the eye alone.
	var/obj/structure/closet/hidden_holder = allocate(/obj/structure/closet, core_turf)
	var/mob/living/carbon/human/consistent/hidden = allocate(/mob/living/carbon/human/consistent, near_turf)
	hidden.forceMove(hidden_holder)
	var/mob/living/carbon/human/consistent/cloaked = allocate(/mob/living/carbon/human/consistent, near_turf)
	cloaked.invisibility = INVISIBILITY_OBSERVER
	var/mob/living/carbon/human/consistent/deleted = allocate(/mob/living/carbon/human/consistent, near_turf)
	var/deleted_ref = REF(deleted)
	qdel(deleted)
	var/list/rejections = list(
		"not-a-ref" = "invalid_ref",
		"[REF(camera)]" = "invalid_ref",
		"[deleted_ref]" = "invalid_ref",
		"[REF(ai)]" = "failed",
		"[REF(hidden)]" = "failed",
		"[REF(cloaked)]" = "failed",
	)
	for(var/bad_ref in rejections)
		TEST_ASSERT_EQUAL(track(controller, bad_ref)["reason"], rejections[bad_ref], "Unauthorized or invalid track target [bad_ref] must be rejected")
		TEST_ASSERT_NULL(tracking.tracked_mob, "A rejected track must leave no tracking")
		TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A rejected track must not move the eye")

	// The built-in human-AI tracking path selects by name and may resolve another mob with the same name.
	TEST_ASSERT(track(controller, REF(other_ai))["ok"], "The built-in tracking path should accept an otherwise trackable AI target")
	TEST_ASSERT_EQUAL(tracking.tracked_mob.name, other_ai.name, "Built-in tracking should retain the selected target name")
	tracking.reset_tracking()

	// A trackable mob moves the real eye, and the eye follows while coverage holds.
	var/list/success = track(controller, REF(crew))
	TEST_ASSERT(success["ok"], "A camera-visible mob should be trackable")
	TEST_ASSERT_EQUAL(tracking.tracked_mob, crew, "The agent AI must track the requested mob")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), near_turf, "Tracking must move the eye to the target")
	crew.forceMove(far_turf)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), far_turf, "The eye must follow the tracked mob")
	var/list/cooled = controller.handle_tick_actions(list(list("type" = "track_mob", "mob_ref" = REF(crew))))
	TEST_ASSERT_EQUAL(cooled[1]["reason"], "cooldown", "Repeated tracking of one target must be cooled down")

	// Replacement drops the previous target.
	TEST_ASSERT(track(controller, REF(other_crew))["ok"], "A new target should replace the old one")
	TEST_ASSERT_EQUAL(tracking.tracked_mob, other_crew, "Replacement must switch the tracked mob")
	var/turf/before_move = get_turf(ai.eyeobj)
	crew.forceMove(near_turf)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), before_move, "A replaced target must no longer move the eye")

	// Loss of eligibility stops the eye following instead of bypassing the restriction.
	other_crew.invisibility = INVISIBILITY_OBSERVER
	other_crew.forceMove(far_turf)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), before_move, "An untrackable target must not drag the eye")
	TEST_ASSERT(tracking.rechecking, "Losing eligibility should only start the normal reacquire window")
	qdel(other_crew)
	TEST_ASSERT_NULL(tracking.tracked_mob, "Deleting the target must end tracking")

	// A keyless agent that can no longer act stops following.
	TEST_ASSERT(track(controller, REF(crew))["ok"], "The tracked mob should be trackable again")
	ai.control_disabled = TRUE
	crew.forceMove(far_turf)
	TEST_ASSERT_NULL(tracking.tracked_mob, "An AI without control must end tracking")
	ai.control_disabled = FALSE

	TEST_ASSERT(track(controller, REF(crew))["ok"], "Tracking should resume before the action kill switch is disabled")
	SSai_agent.actions_enabled = FALSE
	crew.forceMove(near_turf)
	TEST_ASSERT_NULL(tracking.tracked_mob, "Disabling actions must end active tracking")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), far_turf, "Disabling actions must prevent the eye following")
	SSai_agent.actions_enabled = TRUE

	TEST_ASSERT(track(controller, REF(crew))["ok"], "Tracking should resume before the integration is disabled")
	config_guard.enabled.config_entry_value = FALSE
	crew.forceMove(far_turf)
	TEST_ASSERT_NULL(tracking.tracked_mob, "Disabling the integration must end active tracking")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), near_turf, "Disabling the integration must prevent the eye following")
	config_guard.enabled.config_entry_value = TRUE

	TEST_ASSERT(track(controller, REF(crew))["ok"], "Tracking should resume before agent control is removed")
	ai.is_agent_controlled = FALSE
	crew.forceMove(near_turf)
	TEST_ASSERT_NULL(tracking.tracked_mob, "Removing agent control must end active tracking")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), far_turf, "Removing agent control must prevent the eye following")
	ai.is_agent_controlled = TRUE

	// Agent state gates.
	TEST_ASSERT(track(controller, REF(crew))["ok"], "Tracking should resume for a live AI")
	ai.ai_tracking_tool.reset_tracking()
	controller.actions_enabled = FALSE
	TEST_ASSERT_EQUAL(track(controller, REF(crew))["reason"], "disabled", "The admin kill switch must block tracking")
	controller.actions_enabled = TRUE
	ai.stat = DEAD
	TEST_ASSERT_EQUAL(controller.handle_agent_track_mob(list("mob_ref" = REF(crew)), 0)["reason"], "dead", "A dead AI must not track")
	ai.stat = 0
	TEST_ASSERT_NULL(tracking.tracked_mob, "Gated actions must leave no tracking")

/*
 * Runtime diagnosis for #134: run ai_agent_keyless_camera_reproduction with the normal DM unit tests
 * (or temporarily use TEST_FOCUS). Unlike ai_agent_jump_to_camera, this uses real camera chunks.
 * The assertions capture the eye, chunk visibility, catalog, snapshot and tracking across successive
 * payloads. A missing item in the encoded snapshot is the known appearance/inventory symptom (#138).
 * A failed jump despite a selectable ref points to navigation; a missing destination or truncation
 * points to the catalog (#136); a lost follow or rejected live ref points to tracking (#137).
 * Deleted refs and changed camera access are revalidated, not evidence of a keyless eye bug.
 * switchCamera and trackable/can_track are the same paths used by human AIs; do not bypass them.
 */
/datum/unit_test/ai_agent_keyless_camera_reproduction

/datum/unit_test/ai_agent_keyless_camera_reproduction/Run()
	var/datum/ai_agent_test_config_guard/config_guard = allocate(/datum/ai_agent_test_config_guard)
	var/turf/core_turf = run_loc_floor_bottom_left
	var/turf/camera_turf = get_step(core_turf, EAST)
	var/turf/follow_turf = get_step(camera_turf, EAST)
	var/mob/living/silicon/ai/agent_controlled/test_power/ai = allocate(/mob/living/silicon/ai/agent_controlled/test_power, core_turf, null, /datum/ai_laws/default/asimov)
	ai.network = "AI_AGENT_REPRO"
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "keyless-camera-repro"
	allocate(/datum/ai_agent_test_agent_guard, ai)
	allocate(/datum/ai_agent_test_away_level_guard, core_turf.z)

	var/obj/machinery/camera/core_camera = allocate(/obj/machinery/camera, core_turf)
	core_camera.c_tag = "Repro Core"
	core_camera.network = list(ai.network)
	var/obj/machinery/camera/destination = allocate(/obj/machinery/camera, camera_turf)
	destination.c_tag = "Repro Destination"
	destination.network = list(ai.network)
	for(var/turf/covered as anything in list(core_turf, camera_turf, follow_turf))
		var/datum/camerachunk/chunk = SScameras.generate_chunk(covered.x, covered.y, covered.z)
		TEST_ASSERT_NOTNULL(chunk, "The reproduction requires a real camera chunk at [covered]")
		chunk.update()
		TEST_ASSERT(SScameras.is_visible_by_cameras(covered), "The reproduction requires camera coverage at [covered]")

	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, camera_turf)
	crew.mind = allocate(/datum/mind)
	var/obj/item/clothing/glasses/glasses = allocate(/obj/item/clothing/glasses, crew)
	glasses.name = "repro visible glasses"
	TEST_ASSERT(crew.equip_to_slot_if_possible(glasses, ITEM_SLOT_EYES), "The crew fixture must wear glasses")
	var/obj/item/held = allocate(/obj/item, crew)
	held.name = "repro held item"
	TEST_ASSERT(crew.put_in_hands(held), "The crew fixture must hold an item")

	TEST_ASSERT_NULL(ai.client, "The reproduction must use a keyless AI")
	TEST_ASSERT_NULL(ai.key, "The reproduction must not have a key")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), core_turf, "Initial eye must be at the core")
	TEST_ASSERT_NULL(ai.ai_tracking_tool.tracked_mob, "Initial tracking must be inactive")
	TEST_ASSERT(controller.can_send_tick(), "The keyless AI must be eligible for a tick")
	var/list/initial_payload = controller.build_tick_payload()
	TEST_ASSERT_NOTNULL(initial_payload, "The initial real camera view must serialize")
	var/list/initial_camera = initial_payload["camera"]
	TEST_ASSERT_EQUAL(initial_camera["camera_ref"], REF(core_camera), "Initial camera ref must match the eye")
	var/list/destinations = initial_camera["destinations"]
	var/found_destination = FALSE
	for(var/list/entry as anything in destinations)
		if(entry["ref"] == REF(destination) && entry["kind"] == "camera")
			found_destination = TRUE
	TEST_ASSERT(found_destination, "The real catalog must contain the selectable destination: [json_encode(destinations)]")
	TEST_ASSERT(!initial_camera["destinations_truncated"], "The isolated catalog should not be truncated")

	var/list/jump_action = list("type" = "jump_to_camera", "target_ref" = REF(destination))
	var/list/results = controller.handle_tick_actions(list(jump_action))
	TEST_ASSERT(results[1]["ok"], "The catalog ref must move the keyless eye: [json_encode(results)]")
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), camera_turf, "The real eye must move to the destination")
	results = controller.handle_tick_actions(list(jump_action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "cooldown", "A repeated jump must respect its cooldown")

	var/list/payload = controller.build_tick_payload()
	TEST_ASSERT_NOTNULL(payload, "The post-jump view must serialize")
	var/list/camera = payload["camera"]
	TEST_ASSERT_EQUAL(camera["camera_ref"], REF(destination), "The next camera must identify the destination")
	var/list/snapshot = payload["snapshot"]
	var/list/crew_entity
	for(var/list/entity as anything in snapshot["entities"])
		if(entity["ref"] == REF(crew))
			crew_entity = entity
			break
	TEST_ASSERT_NOTNULL(crew_entity, "The next snapshot must expose the actual crew ref: [json_encode(snapshot)]")
	var/wire_body = controller.encode_tick_payload(payload)
	TEST_ASSERT(!findtext(wire_body, glasses.name) && !findtext(wire_body, held.name), \
		"Current snapshot omits visible worn and held items: [json_encode(crew_entity)]")

	TEST_ASSERT(crew.can_track(ai), "The crew ref must satisfy the real tracking restrictions")
	var/list/track_action = list("type" = "track_mob", "mob_ref" = crew_entity["ref"])
	results = controller.handle_tick_actions(list(track_action))
	TEST_ASSERT(results[1]["ok"], "The snapshot ref must start tracking: [json_encode(results)]")
	TEST_ASSERT_EQUAL(ai.ai_tracking_tool.tracked_mob, crew, "Tracking must retain the real target")
	crew.forceMove(follow_turf)
	TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), follow_turf, "The eye must follow a covered target")
	payload = controller.build_tick_payload()
	TEST_ASSERT_NOTNULL(payload, "The tracked view must serialize on a later tick")
	camera = payload["camera"]
	TEST_ASSERT_EQUAL(camera["x"], follow_turf.x, "The later tick must reflect the tracked eye")
	TEST_ASSERT_EQUAL(camera["y"], follow_turf.y, "The later tick must reflect the tracked eye")
	snapshot = payload["snapshot"]
	var/found_following_crew = FALSE
	for(var/list/entity as anything in snapshot["entities"])
		if(entity["ref"] == REF(crew) && entity["x"] == follow_turf.x && entity["y"] == follow_turf.y)
			found_following_crew = TRUE
	TEST_ASSERT(found_following_crew, "The later snapshot must include the moved target: [json_encode(snapshot)]")
	TEST_NOTICE(src, "Keyless camera reproduction: initial=[json_encode(initial_camera)]; \
		chunk=[core_turf.x],[core_turf.y],[core_turf.z]; tracked_camera=[json_encode(camera)]; \
		tracked_ref=[REF(ai.ai_tracking_tool.tracked_mob)]; crew=[json_encode(crew_entity)]")
	results = controller.handle_tick_actions(list(track_action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "cooldown", "Repeated tracking must respect its cooldown")

	config_guard.enabled.config_entry_value = FALSE
	TEST_ASSERT(!controller.can_send_tick(), "Disabling integration must stop ticks")
	crew.forceMove(camera_turf)
	TEST_ASSERT_NULL(ai.ai_tracking_tool.tracked_mob, "Disabling integration must stop following on movement")
	config_guard.enabled.config_entry_value = TRUE
	ai.is_agent_controlled = FALSE
	TEST_ASSERT(!controller.can_send_tick(), "Removing agent control must stop ticks")
	ai.is_agent_controlled = TRUE
	ai.stat = DEAD
	TEST_ASSERT(!controller.can_send_tick(), "A dead AI must not send ticks")
	ai.stat = 0
	ai.set_test_shunted(TRUE)
	TEST_ASSERT_NULL(controller.build_tick_camera(), "A shunted AI must not serialize a stale camera")
	TEST_ASSERT(!controller.can_send_tick(), "A shunted AI must not send ticks")
	ai.set_test_shunted(FALSE)
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	ai.forceMove(card)
	TEST_ASSERT_NULL(controller.build_tick_snapshot(), "A carded AI must not serialize a stale snapshot")
	TEST_ASSERT(!controller.can_send_tick(), "A carded AI must not send ticks")
	ai.forceMove(core_turf)
