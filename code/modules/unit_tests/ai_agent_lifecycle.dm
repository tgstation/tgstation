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

/datum/controller/subsystem/ai_agent/test_reset/test_tick
	var/list/test_payload
	var/request_count = 0

/datum/controller/subsystem/ai_agent/test_reset/test_tick/build_tick_payload()
	return test_payload?.Copy()

/datum/controller/subsystem/ai_agent/test_reset/test_tick/start_request(kind, body, tick_id)
	if(in_flight_request)
		return
	var/datum/http_request/ai_agent/test_reset/request = new
	request.body = body
	in_flight_request = request
	in_flight_kind = kind
	in_flight_tick_id = tick_id
	in_flight_ai = kind == "tick" ? agent_ai : null
	in_flight_generation = round_generation
	request_count++

/// Restore config even if a test assertion aborts Run().
/datum/ai_agent_test_config_guard
	var/datum/config_entry/flag/enabled
	var/old_enabled

/datum/ai_agent_test_config_guard/New()
	. = ..()
	enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	old_enabled = enabled.config_entry_value
	enabled.config_entry_value = TRUE

/datum/ai_agent_test_config_guard/Destroy()
	enabled.config_entry_value = old_enabled
	enabled = null
	return ..()

/datum/unit_test/ai_agent_tick_transport

/datum/unit_test/ai_agent_tick_transport/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_pending = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list())
	controller.fire()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	TEST_ASSERT_EQUAL(controller.in_flight_kind, "reset", "Reset must precede ticks")
	controller.fire()
	TEST_ASSERT_EQUAL(controller.request_count, 1, "An incomplete reset must retain the request lock")
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"ok\":true}", "headers" = list()))
	request.complete = TRUE
	controller.fire()
	request = controller.in_flight_request
	TEST_ASSERT_EQUAL(controller.in_flight_kind, "tick", "A tick may start after reset succeeds")
	var/list/sent = json_decode(request.body)
	TEST_ASSERT_EQUAL(sent["version"], 1, "Tick must carry the protocol version")
	TEST_ASSERT_EQUAL(sent["tick_id"], 1, "The first tick must have a positive correlation ID")
	controller.fire()
	TEST_ASSERT_EQUAL(controller.request_count, 2, "An incomplete tick must retain the request lock")
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":1,\"actions\":\[]}", "headers" = list()))
	request.complete = TRUE
	controller.fire()
	TEST_ASSERT_NULL(controller.in_flight_request, "A completed tick must release the request lock")
	TEST_ASSERT(controller.next_request_time > world.time, "Successful ticks must respect the configured interval")
	controller.next_request_time = 0
	controller.fire()
	TEST_ASSERT_EQUAL(controller.in_flight_tick_id, 2, "Tick IDs must increase within the round")
	QDEL_NULL(controller.in_flight_request)

/datum/unit_test/ai_agent_tick_responses

/datum/unit_test/ai_agent_tick_responses/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list())
	var/list/bodies = list(
		"not JSON",
		"{\"version\":1,\"tick_id\":999,\"actions\":\[]}",
		"{\"version\":2,\"tick_id\":1,\"actions\":\[]}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\"invalid\"}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\[1]}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\[{},{},{},{}]}",
	)
	for(var/body in bodies)
		controller.next_request_time = 0
		controller.next_tick_id = 1
		controller.fire()
		var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
		request._raw_response = json_encode(list("status_code" = 200, "body" = body, "headers" = list()))
		request.complete = TRUE
		controller.fire()
		TEST_ASSERT_NULL(controller.in_flight_request, "Invalid completed responses must release the lock")
		TEST_ASSERT(controller.next_request_time > world.time, "Invalid tick responses must back off")
	TEST_ASSERT_EQUAL(controller.failures, length(bodies), "Each invalid tick response must be reported")
	controller.next_request_time = 0
	controller.fire()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	request.complete = TRUE
	request._raw_response = "network timeout"
	controller.fire()
	TEST_ASSERT_NULL(controller.in_flight_request, "A completed timeout must release the request lock")
	TEST_ASSERT(controller.next_request_time > world.time, "A timeout must back off")
	TEST_ASSERT_EQUAL(controller.failures, length(bodies) + 1, "A timeout must be reported")
	for(var/attempt in 1 to 2)
		controller.next_request_time = 0
		controller.next_tick_id = 1
		controller.fire()
		request = controller.in_flight_request
		request.complete = TRUE
		request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":1,\"actions\":\[{\"type\":\"say_radio\"}]}", "headers" = list()))
		controller.fire()
	TEST_ASSERT_EQUAL(controller.failures, length(bodies) + 2, "Unavailable action dispatch must be reported once")

/datum/unit_test/ai_agent_tick_gates

/datum/unit_test/ai_agent_tick_gates/Run()
	var/datum/ai_agent_test_config_guard/guard = allocate(/datum/ai_agent_test_config_guard)
	var/datum/config_entry/flag/enabled = guard.enabled
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.fire()
	TEST_ASSERT_EQUAL(controller.request_count, 0, "Missing perception must keep ticks disabled")
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list())
	enabled.config_entry_value = FALSE
	controller.fire()
	enabled.config_entry_value = TRUE
	ai.stat = DEAD
	controller.fire()
	ai.stat = 0
	ai.is_agent_controlled = FALSE
	controller.fire()
	ai.is_agent_controlled = TRUE
	controller.agent_ai = null
	controller.fire()
	controller.agent_ai = ai
	controller.reset_complete = FALSE
	controller.fire()
	TEST_ASSERT_EQUAL(controller.request_count, 0, "Disabled, dead, unregistered or unreset agents must not tick")

/datum/unit_test/ai_agent_tick_body_limit

/datum/unit_test/ai_agent_tick_body_limit/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("oversized" = repeat_string(65536, "x"), "status" = list())
	controller.fire()
	TEST_ASSERT_EQUAL(controller.request_count, 0, "An oversized body must never be sent")
	TEST_ASSERT(controller.next_request_time > world.time, "An oversized body must back off")
	TEST_ASSERT_EQUAL(controller.failures, 1, "An oversized body must be reported")

/datum/unit_test/ai_agent_tick_recovery_and_stale

/datum/unit_test/ai_agent_tick_recovery_and_stale/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/original = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/recovered = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	original.agent_ai = ai
	original.reset_complete = TRUE
	original.round_generation = 2
	original.test_payload = list("laws" = list(), "status" = list(), "camera" = list())
	original.fire()
	var/datum/http_request/ai_agent/test_reset/request = original.in_flight_request
	recovered.copy_recovery_state(original)
	original.in_flight_request = null
	TEST_ASSERT_EQUAL(recovered.in_flight_request, request, "Recovery must preserve the in-flight lock")
	TEST_ASSERT_EQUAL(recovered.in_flight_tick_id, 1, "Recovery must preserve response correlation")
	TEST_ASSERT_EQUAL(recovered.next_tick_id, 2, "Recovery must preserve tick scheduling state")
	recovered.round_generation++
	recovered.reset_pending = TRUE
	recovered.reset_complete = FALSE
	request.complete = TRUE
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":1,\"actions\":\[]}", "headers" = list()))
	recovered.fire()
	TEST_ASSERT_EQUAL(recovered.in_flight_kind, "reset", "A new round must discard the old response and reset")
	TEST_ASSERT(!recovered.reset_complete, "A stale tick must not complete the new round reset")
	QDEL_NULL(recovered.in_flight_request)

/datum/controller/subsystem/ai_agent/test_reset/law_status
	var/list/test_camera

/datum/controller/subsystem/ai_agent/test_reset/law_status/build_tick_camera()
	return test_camera

/mob/living/silicon/ai/agent_controlled/test_power
	var/test_lacks_power = FALSE

/mob/living/silicon/ai/agent_controlled/test_power/lacks_power()
	return test_lacks_power

/mob/living/silicon/ai/agent_controlled/test_power/proc/set_test_shunted(value)
	shunted = value

/datum/unit_test/ai_agent_serialize_laws

/datum/unit_test/ai_agent_serialize_laws/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/datum/ai_laws/lawset = allocate(/datum/ai_laws)
	lawset.set_zeroth_law("Zero")
	lawset.add_hacked_law("Hacked")
	lawset.add_inherent_law("First")
	lawset.add_inherent_law("Ion core", ioned = TRUE)
	lawset.add_inherent_law("Second")
	lawset.supplied["Ion supplied"] = TRUE
	lawset.supplied["Supplied"] = FALSE
	var/list/laws = controller.serialize_laws(lawset)
	TEST_ASSERT_EQUAL(length(laws), 7, "All active laws must be present")
	var/list/expected = list(
		list("zeroth", 0, "Zero"),
		list("hacked", null, "Hacked"),
		list("inherent", 1, "First"),
		list("ion", null, "Ion core"),
		list("inherent", 2, "Second"),
		list("ion", null, "Ion supplied"),
		list("supplied", 3, "Supplied"),
	)
	for(var/index in 1 to length(expected))
		var/list/law = laws[index]
		var/list/wanted = expected[index]
		TEST_ASSERT_EQUAL(law["kind"], wanted[1], "Law kind must follow its actual priority and ion status")
		TEST_ASSERT_EQUAL(law["number"], wanted[2], "Only normal numbered laws consume a law number")
		TEST_ASSERT_EQUAL(law["text"], wanted[3], "Law text must be preserved")
	lawset.remove_inherent_law("First")
	laws = controller.serialize_laws(lawset)
	var/list/updated = laws[4]
	TEST_ASSERT_EQUAL(updated["text"], "Second", "Serialization must reflect the current lawset")
	TEST_ASSERT_EQUAL(updated["number"], 1, "Law numbers must reflect removals")

/datum/unit_test/ai_agent_law_limits

/datum/unit_test/ai_agent_law_limits/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/datum/ai_laws/lawset = allocate(/datum/ai_laws)
	TEST_ASSERT_NULL(controller.serialize_laws(null), "Missing laws must fail closed")
	TEST_ASSERT_NOTNULL(controller.serialize_laws(lawset), "A genuine empty lawset must remain valid")
	var/text = repeat_string(500, ascii2text(233))
	lawset.add_inherent_law(text)
	var/list/laws = controller.serialize_laws(lawset)
	TEST_ASSERT_NOTNULL(laws, "A 500-character law must fit even when encoded with multibyte characters")
	var/list/law = laws[1]
	TEST_ASSERT_EQUAL(law["text"], text, "Law text must never be truncated")
	lawset.add_inherent_law("[text]x")
	TEST_ASSERT_NULL(controller.serialize_laws(lawset), "A law exceeding 500 characters must reject the entire lawset")

/datum/unit_test/ai_agent_serialize_status

/datum/unit_test/ai_agent_serialize_status/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	var/mob/living/silicon/ai/agent_controlled/test_power/ai = allocate(/mob/living/silicon/ai/agent_controlled/test_power, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	ai.set_health(55)
	ai.name = "Agent AI"
	var/list/normal = controller.serialize_status(ai)
	ai.test_lacks_power = TRUE
	ai.battery = 1
	var/list/backup = controller.serialize_status(ai)
	ai.battery = 0
	var/list/no_power = controller.serialize_status(ai)
	ai.set_test_shunted(TRUE)
	var/list/shunted = controller.serialize_status(ai)
	ai.set_test_shunted(FALSE)
	ai.forceMove(card)
	var/list/carded = controller.serialize_status(ai)
	ai.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(normal["name"], "Agent AI", "Status must include the current AI name")
	TEST_ASSERT_EQUAL(normal["health"], 55, "Status must include current health")
	TEST_ASSERT_EQUAL(normal["max_health"], ai.maxHealth, "Status must include maximum health")
	TEST_ASSERT_EQUAL(normal["power"], "normal", "External power must take precedence over battery charge")
	TEST_ASSERT_EQUAL(backup["power"], "backup_battery", "Unpowered AI with charge is on backup")
	TEST_ASSERT_EQUAL(no_power["power"], "none", "Unpowered AI with no charge has no power")
	TEST_ASSERT(!normal["carded"] && carded["carded"], "Card status must reflect the AI's current location")
	TEST_ASSERT(!normal["shunted"], "Unshunted AI must report unshunted")
	TEST_ASSERT(shunted["shunted"], "Shunted AI must report shunted")
	TEST_ASSERT_NULL(controller.serialize_status(null), "Missing AI status must fail closed")

/datum/unit_test/ai_agent_law_status_payload_gate

/datum/unit_test/ai_agent_law_status_payload_gate/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/controller/subsystem/ai_agent/test_reset/law_status/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/law_status)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	controller.agent_ai = ai
	TEST_ASSERT_NULL(controller.build_tick_payload(), "Missing camera perception must prevent real ticks")
	controller.test_camera = list("area" = "Test", "x" = 1, "y" = 2, "z" = 3)
	var/list/payload = controller.build_tick_payload()
	TEST_ASSERT_NOTNULL(payload, "Complete perception must produce a tick payload")
	var/list/laws = payload["laws"]
	var/list/first_law = laws[1]
	var/list/status = payload["status"]
	TEST_ASSERT_EQUAL(first_law["text"], ai.laws.inherent[1], "Payload must contain the current actual law")
	TEST_ASSERT_EQUAL(status["health"], ai.health, "Payload must contain current status")
	status["name"] = "Example \"carded\":1"
	payload["version"] = 1
	payload["tick_id"] = 1
	status["carded"] = TRUE
	status["shunted"] = FALSE
	var/wire_body = controller.encode_tick_payload(payload)
	TEST_ASSERT(findtext(wire_body, "\"carded\":true"), "Card status must use a JSON boolean")
	TEST_ASSERT(findtext(wire_body, "\"shunted\":false"), "Shunt status must use a JSON boolean")
	var/list/decoded = json_decode(wire_body)
	var/list/decoded_status = decoded["status"]
	TEST_ASSERT(decoded_status["carded"] && !decoded_status["shunted"], "Encoded status must remain parseable")
	TEST_ASSERT_EQUAL(decoded_status["name"], status["name"], "Encoding must preserve strings containing JSON-like text")
	ai.laws.add_inherent_law(repeat_string(501, "x"))
	TEST_ASSERT_NULL(controller.build_tick_payload(), "Invalid laws must prevent a tick")
	TEST_ASSERT_EQUAL(controller.failures, 1, "Rejected perception must be reported")
	TEST_ASSERT(controller.next_request_time > world.time, "Rejected perception must back off")
