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
	TEST_ASSERT(!crew.can_track(ai), "Away levels must stay untrackable under the real game rules")
	TEST_ASSERT_EQUAL(track(controller, REF(crew))["reason"], "not_visible", "The agent must not track mobs on away levels")
	// The unit test room is an away level; clear the trait so the real camera rules apply to it.
	allocate(/datum/ai_agent_test_away_level_guard, core_turf.z)
	TEST_ASSERT(crew.can_track(ai), "The test room must give the camera real coverage of the target")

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
		"[REF(ai)]" = "not_visible",
		"[REF(hidden)]" = "not_visible",
		"[REF(cloaked)]" = "not_visible",
	)
	for(var/bad_ref in rejections)
		TEST_ASSERT_EQUAL(track(controller, bad_ref)["reason"], rejections[bad_ref], "Unauthorized or invalid track target [bad_ref] must be rejected")
		TEST_ASSERT_NULL(tracking.tracked_mob, "A rejected track must leave no tracking")
		TEST_ASSERT_EQUAL(get_turf(ai.eyeobj), origin, "A rejected track must not move the eye")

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
