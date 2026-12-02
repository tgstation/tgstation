/datum/unit_test/ai_agent_spawn

/datum/unit_test/ai_agent_spawn/Run()
	var/datum/config_entry/flag/enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	var/old_enabled = enabled.config_entry_value
	enabled.config_entry_value = TRUE
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	enabled.config_entry_value = old_enabled

	TEST_ASSERT(!QDELETED(ai), "An enabled agent AI should initialize without a player or dummy mob")
	TEST_ASSERT_NULL(ai.client, "Agent AI should not need a client")
	TEST_ASSERT_NOTNULL(ai.laws, "Agent AI should have normal AI laws")
	TEST_ASSERT_NOTNULL(ai.eyeobj, "Agent AI should have a camera eye")
	TEST_ASSERT_NULL(ai.mind, "Keyless initialization should not require a player mind")
	var/datum/job/ai/ai_job = allocate(/datum/job/ai)
	var/datum/job/ai/original_job = SSjob.get_job_type(/datum/job/ai)
	SSjob.type_occupations[/datum/job/ai] = ai_job
	ai.mind_initialize()
	if(original_job)
		SSjob.type_occupations[/datum/job/ai] = original_job
	else
		SSjob.type_occupations -= /datum/job/ai
	allocated += ai.mind
	var/datum/station_trait/cybernetic_revolution/cyber_trait = new
	var/datum/station_trait/skub/skub_trait = new
	ai_job.after_spawn(ai, null)
	var/eye_upgrade = ai.eyeobj.relay_speech
	qdel(cyber_trait)
	qdel(skub_trait)
	var/datum/job/assigned_role = ai.mind.assigned_role
	ai.mind.set_assigned_role(SSjob.get_job_type(/datum/job/unassigned))
	ai.Logout()
	ai.mind = null
	TEST_ASSERT(eye_upgrade, "Cybernetic Revolution should still upgrade a clientless AI eye")
	TEST_ASSERT_EQUAL(assigned_role, ai_job, "Agent should support normal job setup without a client")
	TEST_ASSERT(!QDELETED(ai), "Logout should not delete the agent AI")

/datum/unit_test/ai_agent_spawn_gates

/datum/unit_test/ai_agent_spawn_gates/Run()
	var/datum/config_entry/flag/enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	var/old_enabled = enabled.config_entry_value
	enabled.config_entry_value = FALSE
	var/mob/living/silicon/ai/disabled_agent = allocate(/mob/living/silicon/ai/agent_controlled)
	var/disabled_deleted = QDELETED(disabled_agent)
	enabled.config_entry_value = TRUE
	var/mob/living/silicon/ai/ordinary_ai = allocate(/mob/living/silicon/ai)
	var/ordinary_deleted = QDELETED(ordinary_ai)
	enabled.config_entry_value = old_enabled

	TEST_ASSERT(disabled_deleted, "Disabled integration must not permit keyless agent initialization")
	TEST_ASSERT(ordinary_deleted, "Ordinary AI initialization must still require a target mob")

/datum/unit_test/ai_agent_job_priority

/datum/unit_test/ai_agent_job_priority/Run()
	var/datum/controller/subsystem/ai_agent/real_controller = SSai_agent
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/datum/job/ai/ai_job = allocate(/datum/job/ai)
	var/datum/config_entry/flag/enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	var/datum/config_entry/flag/allow_ai = config.entries_by_type[/datum/config_entry/flag/allow_ai]
	var/old_enabled = enabled.config_entry_value
	var/old_allow = allow_ai.config_entry_value
	enabled.config_entry_value = TRUE
	allow_ai.config_entry_value = TRUE
	var/unclaimed = controller.can_fill_job(ai_job)
	ai_job.current_positions = 1
	var/human_claimed = controller.can_fill_job(ai_job)
	ai_job.current_positions = 0
	ai_job.spawn_positions = 0
	var/closed_slot = controller.can_fill_job(ai_job)
	ai_job.spawn_positions = 1
	allow_ai.config_entry_value = FALSE
	var/ai_disabled = controller.can_fill_job(ai_job)
	allow_ai.config_entry_value = TRUE
	enabled.config_entry_value = FALSE
	var/agent_disabled = controller.can_fill_job(ai_job)
	enabled.config_entry_value = old_enabled
	allow_ai.config_entry_value = old_allow

	TEST_ASSERT_EQUAL(SSai_agent, real_controller, "Test controller must not replace the live subsystem")
	TEST_ASSERT(unclaimed, "Agent may fill an unclaimed AI job")
	TEST_ASSERT(!human_claimed, "Agent must not spawn if a human claimed the AI job")
	TEST_ASSERT(!closed_slot && !ai_disabled && !agent_disabled, "Agent must respect job limits and config gates")

/datum/unit_test/ai_agent_job_accounting

/datum/unit_test/ai_agent_job_accounting/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/datum/job/ai/ai_job = allocate(/datum/job/ai)
	var/datum/job/ai/original_job = SSjob.get_job_type(/datum/job/ai)
	var/datum/config_entry/flag/enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	var/datum/config_entry/flag/allow_ai = config.entries_by_type[/datum/config_entry/flag/allow_ai]
	var/old_enabled = enabled.config_entry_value
	var/old_allow = allow_ai.config_entry_value
	enabled.config_entry_value = TRUE
	allow_ai.config_entry_value = TRUE
	SSjob.type_occupations[/datum/job/ai] = ai_job
	var/filled = controller.fill_job(ai_job, run_loc_floor_bottom_left)
	var/mob/living/silicon/ai/agent_controlled/ai = controller.agent_ai
	var/second_fill = controller.fill_job(ai_job, run_loc_floor_bottom_left)
	if(original_job)
		SSjob.type_occupations[/datum/job/ai] = original_job
	else
		SSjob.type_occupations -= /datum/job/ai
	enabled.config_entry_value = old_enabled
	allow_ai.config_entry_value = old_allow
	var/datum/job/assigned_role
	if(!QDELETED(ai))
		allocated += ai
		if(ai.mind)
			allocated += ai.mind
			assigned_role = ai.mind.assigned_role
			ai.mind.set_assigned_role(SSjob.get_job_type(/datum/job/unassigned))
			ai.mind = null
	controller.agent_ai = null

	TEST_ASSERT(filled, "An available job should spawn an agent-controlled AI")
	TEST_ASSERT_EQUAL(ai_job.current_positions, 1, "Agent should consume exactly one AI position for latejoin limits")
	TEST_ASSERT(!second_fill, "A second lifecycle call must not spawn another AI")
	TEST_ASSERT_EQUAL(assigned_role, ai_job, "Agent should have the normal AI job assigned")
	TEST_ASSERT_EQUAL(get_turf(ai), run_loc_floor_bottom_left, "Agent should spawn on the chosen turf")

/datum/http_request/ai_agent/test_reset
	var/complete = FALSE

/datum/http_request/ai_agent/test_reset/is_complete()
	return complete

/datum/controller/subsystem/ai_agent/test_reset
	var/failures = 0

/datum/controller/subsystem/ai_agent/test_reset/New()
	// Avoid replacing the live SSai_agent singleton.
	return

/datum/controller/subsystem/ai_agent/test_reset/report_failure(message)
	failures++

/datum/unit_test/ai_agent_reset_lock

/datum/unit_test/ai_agent_reset_lock/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/datum/http_request/ai_agent/test_reset/request = new
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"ok\":true}", "headers" = list()))
	controller.in_flight_request = request
	controller.reset_pending = TRUE
	controller.fire()
	TEST_ASSERT_EQUAL(controller.in_flight_request, request, "Pending reset must hold the single request lock")
	request.complete = TRUE
	controller.fire()
	TEST_ASSERT_NULL(controller.in_flight_request, "Completed reset must release the request lock")
	TEST_ASSERT(controller.reset_complete && !controller.reset_pending, "Successful reset must not be sent again")

/datum/unit_test/ai_agent_reset_failure

/datum/unit_test/ai_agent_reset_failure/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/list/responses = list(
		json_encode(list("status_code" = 503, "body" = "{\"ok\":true}", "headers" = list())),
		json_encode(list("status_code" = 200, "body" = "not JSON", "headers" = list())),
		json_encode(list("status_code" = 200, "body" = "{\"ok\":false}", "headers" = list())),
		"network failure",
	)
	for(var/raw_response in responses)
		var/datum/http_request/ai_agent/test_reset/request = new
		request.complete = TRUE
		request._raw_response = raw_response
		controller.in_flight_request = request
		controller.reset_pending = TRUE
		controller.fire()
		TEST_ASSERT_NULL(controller.in_flight_request, "Failed completed requests must release their lock")
		TEST_ASSERT(!controller.reset_complete && controller.reset_pending, "Failed reset must remain pending")
		TEST_ASSERT(controller.next_request_time > world.time, "Failed reset must back off before retrying")
	TEST_ASSERT_EQUAL(controller.failures, length(responses), "Every reset failure should be reported explicitly")
