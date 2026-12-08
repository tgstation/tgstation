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
	TEST_ASSERT(ai.name in GLOB.ai_agent_names, "Agent name must come from the agent-specific pool")
	TEST_ASSERT_EQUAL(ai.real_name, ai.name, "Agent identity must use the selected in-game name")
	TEST_ASSERT_EQUAL(ai.eyeobj.name, "[ai.name] (AI Eye)", "The AI eye must use the selected name")
	var/datum/job/ai/ai_job = allocate(/datum/job/ai)
	var/datum/job/ai/original_job = SSjob.get_job_type(/datum/job/ai)
	SSjob.type_occupations[/datum/job/ai] = ai_job
	ai.mind_initialize()
	TEST_ASSERT_EQUAL(ai.mind.name, ai.name, "The agent mind must use the selected name")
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

/datum/unit_test/ai_agent_examine

/datum/unit_test/ai_agent_examine/Run()
	var/datum/config_entry/flag/enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	var/old_enabled = enabled.config_entry_value
	enabled.config_entry_value = TRUE
	var/mob/living/silicon/ai/agent_controlled/test_power/agent = allocate(/mob/living/silicon/ai/agent_controlled/test_power, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	enabled.config_entry_value = old_enabled
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/ordinary = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, user, /datum/ai_laws/default/asimov)
	var/ownership_text = "This AI is controlled by an external AI agent."
	var/disconnected_text = "Core.exe has stopped responding!"

	TEST_ASSERT_NULL(agent.client, "Agent examination must not require a client")
	TEST_ASSERT_NULL(ordinary.client, "Ordinary AI fixture should be disconnected")
	var/agent_text = jointext(agent.examine(user), "\n")
	var/ordinary_text = jointext(ordinary.examine(user), "\n")
	TEST_ASSERT(findtext(agent_text, ownership_text), "Agent examination should describe ownership")
	TEST_ASSERT(!findtext(agent_text, disconnected_text), "Clientless ownership must not imply disconnection")
	TEST_ASSERT(findtext(ordinary_text, disconnected_text), "Ordinary disconnected AI should retain its warning")
	TEST_ASSERT(!findtext(ordinary_text, ownership_text), "A missing client alone must not imply agent ownership")
	TEST_ASSERT(findtext(agent_text, "floor <b>bolts</b> are tightened"), "Agent floor bolts should still be described")
	TEST_ASSERT(findtext(agent_text, "access panel is closed and locked"), "Agent access panel should still be described")

	agent.is_agent_controlled = FALSE
	agent_text = jointext(agent.examine(user), "\n")
	TEST_ASSERT(findtext(agent_text, disconnected_text), "The ownership marker, not the subtype, controls the warning")
	agent.is_agent_controlled = TRUE
	agent.is_anchored = FALSE
	agent_text = jointext(agent.examine(user), "\n")
	TEST_ASSERT(findtext(agent_text, "floor <b>bolts</b> are loose"), "Loose floor bolts should still be described")
	TEST_ASSERT(!findtext(agent_text, "access panel"), "Unanchored cores should not describe the access panel")
	agent.is_anchored = TRUE
	agent.opened = TRUE
	agent_text = jointext(agent.examine(user), "\n")
	TEST_ASSERT(findtext(agent_text, "neural network connection could be <b>cut</b>"), "Open access panels should still be described")
	agent.opened = FALSE

	agent.set_test_shunted(TRUE)
	agent_text = jointext(agent.examine(user), "\n")
	TEST_ASSERT(!findtext(agent_text, ownership_text) && !findtext(agent_text, disconnected_text), "Shunting should suppress both control messages")
	var/mob/living/silicon/robot/shell = allocate(/mob/living/silicon/robot)
	agent.set_test_deployed_shell(shell)
	agent_text = jointext(agent.examine(user), "\n")
	agent.set_test_deployed_shell(null)
	TEST_ASSERT(findtext(agent_text, "The wireless networking light is blinking."), "A deployed shell should retain its message")
	TEST_ASSERT(!findtext(agent_text, ownership_text) && !findtext(agent_text, disconnected_text), "A deployed shell should take precedence over control messages")
	agent.set_test_shunted(FALSE)
	agent.stat = DEAD
	agent_text = jointext(agent.examine(user), "\n")
	TEST_ASSERT(findtext(agent_text, "non functional"), "Dead AI should retain its nonfunctional description")
	TEST_ASSERT(!findtext(agent_text, ownership_text) && !findtext(agent_text, disconnected_text), "Dead AI should not show control messages")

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

/datum/unit_test/ai_agent_subsystem_registration
	test_flags = UNIT_TEST_MAP_TEST

/datum/unit_test/ai_agent_subsystem_registration/Run()
	var/list/valid_subsystems = valid_subtypesof(/datum/controller/subsystem)
	for(var/fixture_type in typesof(/datum/controller/subsystem/ai_agent/test_reset))
		TEST_ASSERT(!(fixture_type in valid_subsystems), "AI agent test controllers must not be automatically constructed: [fixture_type]")
	var/agent_controllers = 0
	for(var/datum/controller/subsystem/controller as anything in Master.subsystems)
		if(!istype(controller, /datum/controller/subsystem/ai_agent))
			continue
		if(istype(controller, /datum/controller/subsystem/ai_agent/test_reset))
			TEST_ASSERT(controller.ss_flags & SS_NO_INIT, "Master-managed AI agent fixtures must not initialize")
			TEST_ASSERT(controller.ss_flags & SS_NO_FIRE, "Master-managed AI agent fixtures must not fire")
			continue
		agent_controllers++
		TEST_ASSERT_EQUAL(controller, SSai_agent, "The active AI agent subsystem must be the live singleton")
	TEST_ASSERT_EQUAL(agent_controllers, 1, "Exactly one AI agent subsystem should be managed")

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

/datum/unit_test/ai_agent_name_pool

/datum/unit_test/ai_agent_name_pool/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/datum/job/ai/ai_job = allocate(/datum/job/ai)
	var/datum/config_entry/flag/enabled = config.entries_by_type[/datum/config_entry/flag/ai_agent_enabled]
	var/datum/config_entry/flag/allow_ai = config.entries_by_type[/datum/config_entry/flag/allow_ai]
	var/old_enabled = enabled.config_entry_value
	var/old_allow = allow_ai.config_entry_value
	var/list/original_names = GLOB.ai_agent_names
	enabled.config_entry_value = TRUE
	allow_ai.config_entry_value = TRUE
	GLOB.ai_agent_names = list()
	var/empty_filled = controller.fill_job(ai_job, run_loc_floor_bottom_left)
	GLOB.ai_agent_names = list(" ")
	var/invalid_filled = controller.fill_job(ai_job, run_loc_floor_bottom_left)
	GLOB.ai_agent_names = original_names
	enabled.config_entry_value = old_enabled
	allow_ai.config_entry_value = old_allow

	TEST_ASSERT(length(original_names), "The agent name pool must not be empty")
	for(var/agent_name in original_names)
		TEST_ASSERT_EQUAL(reject_bad_name(agent_name, allow_numbers = TRUE, strict = TRUE, cap_after_symbols = FALSE, cap_at_start = FALSE), agent_name, "Agent names must be valid AI character names")
	TEST_ASSERT(!empty_filled && !invalid_filled, "An empty or invalid pool must not fill the AI job")
	TEST_ASSERT_EQUAL(controller.failures, 2, "Invalid name pools must report a failure")
	TEST_ASSERT_NULL(controller.agent_ai, "Invalid name pools must not spawn an AI")

/datum/http_request/ai_agent/test_reset
	var/complete = FALSE

/datum/http_request/ai_agent/test_reset/is_complete()
	return complete

/datum/controller/subsystem/ai_agent/test_reset
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset
	ss_flags = SS_NO_INIT | SS_NO_FIRE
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
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/test_tick
	var/list/test_payload
	var/request_count = 0
	var/refuse_start = FALSE

/datum/controller/subsystem/ai_agent/test_reset/test_tick/build_tick_payload()
	return test_payload?.Copy()

/datum/controller/subsystem/ai_agent/test_reset/test_tick/start_request(kind, body, tick_id)
	if(in_flight_request)
		return
	if(refuse_start)
		report_failure("Simulated request startup failure.")
		schedule_retry()
		return
	var/datum/http_request/ai_agent/test_reset/request = new
	request.body = body
	in_flight_request = request
	in_flight_kind = kind
	in_flight_tick_id = tick_id
	in_flight_ai = kind == "tick" ? agent_ai : null
	in_flight_control_generation = in_flight_ai?.control_generation
	in_flight_actions_enabled = actions_enabled
	in_flight_action_generation = action_generation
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

/datum/ai_agent_test_station_name_guard
	var/old_station_name

/datum/ai_agent_test_station_name_guard/New()
	. = ..()
	old_station_name = GLOB.station_name

/datum/ai_agent_test_station_name_guard/Destroy()
	GLOB.station_name = old_station_name
	return ..()

/datum/ai_agent_test_personality_guard
	var/datum/config_entry/flag/entry
	var/old_value

/datum/ai_agent_test_personality_guard/New()
	. = ..()
	entry = config.entries_by_type[/datum/config_entry/flag/ai_agent_personality_presets]
	old_value = entry.config_entry_value
	entry.config_entry_value = TRUE

/datum/ai_agent_test_personality_guard/Destroy()
	entry.config_entry_value = old_value
	entry = null
	return ..()

/datum/unit_test/ai_agent_personality_validation/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	TEST_ASSERT(controller.load_personality_presets(), "The shipped presets must be valid: [controller.personality_preset_error]")
	var/list/presets = controller.personality_presets
	TEST_ASSERT_EQUAL(length(presets), 8, "The default pool must contain the eight service profiles")
	TEST_ASSERT_EQUAL(presets[1]["id"], "calm-advisor", "Default profile order must be preserved")
	TEST_ASSERT_EQUAL(presets[8]["id"], "wry-companion", "Default profile order must be preserved")
	TEST_ASSERT_NULL(controller.parse_personality_presets(""), "Empty file must be rejected")
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list())), "Empty list must be rejected")
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list("x" = 1))), "An object is not a preset array")
	TEST_ASSERT_NULL(controller.parse_personality_presets(copytext(json_encode(list(list("a" = 1))), 1, -1)), "Malformed JSON must be rejected")
	var/list/first_preset = presets[1]
	var/list/preset = first_preset.Copy()
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset, preset))), "Duplicate IDs must be rejected")
	preset["id"] = "abcdefghijklmnopqrstuvwxyz1234567"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Oversize IDs must be rejected")
	preset["id"] = "bad\nid"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Control characters must be rejected")
	preset["id"] = "custom\n"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Trailing newlines must be rejected")
	preset["id"] = "customz"
	TEST_ASSERT_NOTNULL(controller.parse_personality_presets(json_encode(list(preset))), "IDs ending in z must be accepted")
	preset["id"] = "<markup>"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Markup must be rejected")
	preset["id"] = "custom"
	var/list/case_variant = preset.Copy()
	case_variant["id"] = "CUSTOM"
	TEST_ASSERT_NOTNULL(controller.parse_personality_presets(json_encode(list(preset, case_variant))), "Distinct ID case must be allowed")
	preset["tone"] = "CALM"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Trait values are case-sensitive")
	preset["tone"] = "calm"
	preset -= "quirk"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Missing fields must be rejected")
	preset["quirk"] = "plain-spoken"
	preset["laws"] = "override"
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(list(preset))), "Additional authority fields must be rejected")
	preset -= "laws"
	var/list/too_many = list()
	for(var/i in 1 to 17)
		var/list/copy = preset.Copy()
		copy["id"] = "preset-[i]"
		too_many += list(copy)
	TEST_ASSERT_NULL(controller.parse_personality_presets(json_encode(too_many)), "Oversize lists must be rejected")
	TEST_ASSERT_NOTNULL(controller.parse_personality_presets(json_encode(list(preset))), "Valid custom presets must be accepted")
	allocate(/datum/ai_agent_test_personality_guard)
	controller.personality_presets = null
	TEST_ASSERT(!controller.valid_personality_presets(), "Invalid presets must prevent agent spawning")
	TEST_ASSERT_EQUAL(controller.failures, 1, "Invalid presets must be reported to admins")

/datum/unit_test/ai_agent_personality_transport/Run()
	allocate(/datum/ai_agent_test_config_guard)
	allocate(/datum/ai_agent_test_personality_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	TEST_ASSERT(controller.load_personality_presets(), "Default presets must load: [controller.personality_preset_error]")
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "personality-round"
	controller.test_payload = list("laws" = list(list("kind" = "inherent", "number" = 1, "text" = "Test law")), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	controller.begin_tick()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	var/list/sent = json_decode(request.body)
	TEST_ASSERT_EQUAL(json_encode(sent["personality_presets"]), json_encode(controller.personality_presets), "First tick must send the ordered preset list")
	TEST_ASSERT_EQUAL(sent["laws"][1]["text"], "Test law", "Presets must not change serialized laws")
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":1,\"actions\":\[]}", "headers" = list()))
	request.complete = TRUE
	controller.fire()
	controller.next_request_time = 0
	controller.begin_tick()
	request = controller.in_flight_request
	sent = json_decode(request.body)
	TEST_ASSERT(!("personality_presets" in sent), "Later successful ticks must omit the list")
	request._raw_response = json_encode(list("status_code" = 503, "body" = "", "headers" = list()))
	request.complete = TRUE
	controller.fire()
	controller.next_request_time = 0
	controller.begin_tick()
	request = controller.in_flight_request
	sent = json_decode(request.body)
	TEST_ASSERT_NOTNULL(sent["personality_presets"], "A failed tick must cause the list to be resent")
	QDEL_NULL(controller.in_flight_request)
	var/datum/config_entry/flag/feature = config.entries_by_type[/datum/config_entry/flag/ai_agent_personality_presets]
	feature.config_entry_value = FALSE
	controller.personality_presets_pending = TRUE
	controller.begin_tick()
	request = controller.in_flight_request
	sent = json_decode(request.body)
	TEST_ASSERT(!("personality_presets" in sent), "Older services must receive no preset field when disabled")
	QDEL_NULL(controller.in_flight_request)

/datum/unit_test/ai_agent_tick_transport

/datum/unit_test/ai_agent_tick_transport/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_pending = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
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
	TEST_ASSERT_EQUAL(controller.next_request_time, world.time + CONFIG_GET(number/ai_agent_tick_interval_ds), "Successful ticks must schedule the interval after completion")
	controller.fire()
	TEST_ASSERT_NULL(controller.in_flight_request, "A shorter interval must not bypass the post-completion wait")
	TEST_ASSERT_EQUAL(controller.request_count, 2, "Waiting for the next tick must not start another request")
	controller.next_request_time = 0
	controller.fire()
	TEST_ASSERT_EQUAL(controller.in_flight_tick_id, 2, "Tick IDs must increase within the round")
	QDEL_NULL(controller.in_flight_request)

/datum/http_request/ai_agent/test_transport
	var/fail_start = FALSE
	var/started = FALSE

/datum/http_request/ai_agent/test_transport/begin_async()
	if(fail_start)
		CRASH("Simulated async transport startup failure")
	started = TRUE

/datum/controller/subsystem/ai_agent/test_reset/request_setup
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/request_setup
	var/test_token = "unit-test-token-not-a-credential"
	var/fail_start = FALSE

/datum/controller/subsystem/ai_agent/test_reset/request_setup/get_request_token()
	return test_token

/datum/controller/subsystem/ai_agent/test_reset/request_setup/create_request()
	var/datum/http_request/ai_agent/test_transport/request = new
	request.fail_start = fail_start
	return request

/datum/ai_agent_test_transport_config
	var/datum/config_entry/string/url
	var/old_url
	var/datum/config_entry/number/timeout
	var/old_timeout

/datum/ai_agent_test_transport_config/New()
	. = ..()
	url = config.entries_by_type[/datum/config_entry/string/ai_agent_url]
	timeout = config.entries_by_type[/datum/config_entry/number/ai_agent_timeout_seconds]
	old_url = url.config_entry_value
	old_timeout = timeout.config_entry_value
	url.config_entry_value = "http://agent.invalid:8000/"
	timeout.config_entry_value = 12.5

/datum/ai_agent_test_transport_config/Destroy()
	url.config_entry_value = old_url
	timeout.config_entry_value = old_timeout
	return ..()

/datum/unit_test/ai_agent_request_setup

/datum/unit_test/ai_agent_request_setup/Run()
	var/datum/ai_agent_test_transport_config/settings = allocate(/datum/ai_agent_test_transport_config)
	var/datum/controller/subsystem/ai_agent/test_reset/request_setup/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/request_setup)
	controller.test_token = ""
	controller.begin_reset()
	TEST_ASSERT_NULL(controller.in_flight_request, "Missing credentials must not create an HTTP request")
	TEST_ASSERT_EQUAL(controller.failures, 1, "Missing credentials must be reported")
	controller.test_token = "unit-test-token-not-a-credential"
	settings.url.config_entry_value = ""
	controller.begin_reset()
	TEST_ASSERT_NULL(controller.in_flight_request, "Missing URL must not create an HTTP request")
	TEST_ASSERT_EQUAL(controller.failures, 2, "Missing URL must be reported")
	settings.url.config_entry_value = "http://agent.invalid:8000/"
	controller.fail_start = TRUE
	controller.begin_reset()
	TEST_ASSERT_NULL(controller.in_flight_request, "Synchronous startup failure must release the unstarted request")
	TEST_ASSERT_EQUAL(controller.failures, 3, "Startup failure must be reported")
	controller.fail_start = FALSE
	controller.begin_reset()
	var/datum/http_request/ai_agent/test_transport/request = controller.in_flight_request
	TEST_ASSERT_NOTNULL(request, "Configured reset should prepare an asynchronous request")
	TEST_ASSERT(request.started, "Requests must use begin_async")
	TEST_ASSERT_EQUAL(request.url, "http://agent.invalid:8000/reset", "URL joining must avoid double slashes")
	TEST_ASSERT_EQUAL(request.timeout_seconds, 12.5, "HTTP timeout must be passed in seconds without rounding")
	var/list/headers = json_decode(request.headers)
	TEST_ASSERT_EQUAL(headers["Authorization"], "Bearer unit-test-token-not-a-credential", "Requests must send bearer auth")
	TEST_ASSERT_EQUAL(headers["Content-Type"], "application/json", "Requests must declare JSON")
	TEST_ASSERT(!request.can_vv_get("headers"), "Variable viewing must not expose bearer headers")
	controller.begin_reset()
	TEST_ASSERT_EQUAL(controller.in_flight_request, request, "Request setup must never replace an existing lock")
	QDEL_NULL(controller.in_flight_request)

/datum/controller/subsystem/ai_agent/test_reset/test_tick/handoff
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/test_tick/handoff
	var/handoffs = 0

/datum/controller/subsystem/ai_agent/test_reset/test_tick/handoff/handle_tick_actions(list/actions)
	handoffs++

/datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch
	var/action_calls = 0
	var/toggle_during_action = FALSE

/datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch/handle_agent_say_radio(list/action, action_index)
	action_calls++
	if(toggle_during_action)
		toggle_agent_actions()
		toggle_agent_actions()
	return agent_action_result("say_radio", action_index, TRUE)

/datum/unit_test/ai_agent_action_kill_switch

/datum/unit_test/ai_agent_action_kill_switch/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/admin_verb/toggle_ai_agent_actions/admin_verb = new
	TEST_ASSERT_EQUAL(admin_verb.permissions, R_ADMIN, "The kill switch must require admin rights")
	qdel(admin_verb)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "kill-switch-round"
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	var/list/action = list("type" = "say_radio", "channel" = "Common", "message" = "Test")
	var/list/actions = list(action, action)
	controller.toggle_during_action = TRUE
	var/list/results = controller.handle_tick_actions(actions)
	TEST_ASSERT_EQUAL(controller.action_calls, 1, "Toggling during a handler must prevent the rest of the batch from executing")
	TEST_ASSERT(results[1]["ok"], "An action already completed before the switch retains its result")
	TEST_ASSERT_EQUAL(results[2]["reason"], "disabled", "An invalidated batch must reject remaining actions even after re-enabling")
	controller.toggle_during_action = FALSE
	controller.action_cooldowns = list()
	for(var/scenario in list("disabled_on_receipt", "reenabled_before_receipt", "started_disabled"))
		controller.next_request_time = 0
		if(scenario == "started_disabled")
			controller.toggle_agent_actions()
		ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "source" = "Crew", "text" = "Perception"))
		controller.begin_tick()
		var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
		var/list/payload = json_decode(request.body)
		TEST_ASSERT_EQUAL(payload["events"][1]["text"], "Perception", "Perception must continue while actions are disabled")
		controller.begin_tick()
		TEST_ASSERT_EQUAL(controller.in_flight_request, request, "The kill switch must preserve the single in-flight lock")
		if(scenario != "started_disabled")
			controller.toggle_agent_actions()
		if(scenario != "disabled_on_receipt")
			controller.toggle_agent_actions()
		request.complete = TRUE
		request._raw_response = json_encode(list("status_code" = 200, "body" = json_encode(list(
			"version" = 1, "tick_id" = controller.in_flight_tick_id, "actions" = actions,
		)), "headers" = list()))
		var/response_tick = controller.in_flight_tick_id
		controller.fire()
		TEST_ASSERT_EQUAL(controller.action_calls, 1, "Disabled or invalidated in-flight responses must never execute")
		TEST_ASSERT_EQUAL(length(controller.pending_action_results), 2, "Each rejected action must have a result")
		TEST_ASSERT_EQUAL(controller.pending_action_results[1]["reason"], "disabled", "Rejected actions must report the existing disabled reason")
		TEST_ASSERT_EQUAL(controller.pending_action_results[1]["response_tick_id"], response_tick, "Rejections must identify the original response")
		if(!controller.actions_enabled)
			controller.toggle_agent_actions()
		controller.next_request_time = 0
		controller.begin_tick()
		request = controller.in_flight_request
		payload = json_decode(request.body)
		TEST_ASSERT_EQUAL(payload["action_results"][1]["reason"], "disabled", "The next tick must report rejected actions")
		TEST_ASSERT_EQUAL(controller.action_calls, 1, "Re-enabling must not replay rejected actions")
		QDEL_NULL(controller.in_flight_request)
	controller.action_cooldowns = list()
	controller.next_request_time = 0
	controller.begin_tick()
	var/datum/http_request/ai_agent/test_reset/resumed_request = controller.in_flight_request
	resumed_request.complete = TRUE
	resumed_request._raw_response = json_encode(list("status_code" = 200, "body" = json_encode(list(
		"version" = 1, "tick_id" = controller.in_flight_tick_id, "actions" = list(action),
	)), "headers" = list()))
	controller.fire()
	TEST_ASSERT_EQUAL(controller.action_calls, 2, "New actions must resume after re-enabling")
	TEST_ASSERT(controller.pending_action_results[1]["ok"], "Resumed actions must retain their normal results")
	controller.toggle_agent_actions()
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch/recovered = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/kill_switch)
	recovered.copy_recovery_state(controller)
	TEST_ASSERT(!recovered.actions_enabled, "Subsystem recovery must preserve the kill switch")
	TEST_ASSERT_EQUAL(recovered.action_generation, controller.action_generation, "Recovery must preserve batch invalidation")

/datum/unit_test/ai_agent_tick_handoff

/datum/unit_test/ai_agent_tick_handoff/Run()
	var/datum/ai_agent_test_config_guard/guard = allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/mob/living/silicon/ai/agent_controlled/replacement = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/handoff/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/handoff)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "handoff-round"
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	for(var/gate in list("disabled", "dead", "unregistered", "replaced", "reset", "carded", "transient_login", "eligible"))
		controller.next_request_time = 0
		controller.fire()
		var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
		TEST_ASSERT_NOTNULL(request, "The fixture must start a tick before changing eligibility")
		var/list/payload = json_decode(request.body)
		TEST_ASSERT_EQUAL(payload["round_id"], "handoff-round", "Ticks must use the current round session")
		switch(gate)
			if("disabled")
				guard.enabled.config_entry_value = FALSE
			if("dead")
				ai.stat = DEAD
			if("unregistered")
				ai.is_agent_controlled = FALSE
			if("replaced")
				controller.agent_ai = replacement
			if("reset")
				controller.reset_complete = FALSE
			if("carded")
				ai.forceMove(card)
			if("transient_login")
				ai.control_generation++
		request.complete = TRUE
		request._raw_response = json_encode(list("status_code" = 200, "body" = \
			"{\"version\":1,\"tick_id\":[controller.in_flight_tick_id],\"actions\":\[]}", "headers" = list()))
		controller.fire()
		TEST_ASSERT_EQUAL(controller.handoffs, gate == "eligible" ? 1 : 0, "Ineligible responses must acknowledge receipt without handing off actions")
		TEST_ASSERT_EQUAL(controller.last_tick_response_id, payload["tick_id"], "Empty actions establish transport receipt only")
		guard.enabled.config_entry_value = TRUE
		ai.stat = 0
		ai.is_agent_controlled = TRUE
		controller.agent_ai = ai
		controller.reset_complete = TRUE
		ai.forceMove(run_loc_floor_bottom_left)

/datum/unit_test/ai_agent_round_session_and_backoff

/datum/unit_test/ai_agent_round_session_and_backoff/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.last_tick_response_id = 12
	controller.last_tick_response_at = world.time
	controller.on_round_start()
	var/first_round = controller.round_id
	TEST_ASSERT(istext(first_round) && length(first_round), "Round start must assign a service session without a database")
	var/static/regex/round_id_format = regex(@"^ai-agent-[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")
	TEST_ASSERT(round_id_format.Find(first_round), "Round IDs must contain a valid random UUID")
	TEST_ASSERT_NULL(controller.last_tick_response_id, "New rounds must clear prior response evidence")
	controller.on_round_start()
	TEST_ASSERT(controller.round_id != first_round, "Repeated round lifecycle must not reuse a session")
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/other_controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	other_controller.agent_ai = ai
	other_controller.on_round_start()
	TEST_ASSERT(other_controller.round_id != first_round, "Independent game processes must not reuse time-based session IDs")
	for(var/attempt in 1 to 12)
		var/expected_delay = min((2 ** (attempt - 1)) SECONDS, 5 MINUTES)
		controller.schedule_retry()
		TEST_ASSERT_EQUAL(controller.next_request_time, world.time + expected_delay, "Backoff must double and cap at five minutes")
		TEST_ASSERT(controller.retry_delay <= 5 MINUTES, "Stored retry delay must remain bounded")
	var/datum/http_response/response = allocate(/datum/http_response)
	response.status_code = 200
	response.body = "{\"ok\":true}"
	controller.finish_reset(response)
	TEST_ASSERT(controller.reset_complete && !controller.reset_pending, "Successful reset must release readiness gate")
	TEST_ASSERT_EQUAL(controller.retry_delay, 1 SECONDS, "Successful reset must restore the initial retry delay")
	TEST_ASSERT_NULL(controller.last_tick_response_at, "Reset acknowledgement must not imply generation or tick success")

/datum/unit_test/ai_agent_tick_responses

/datum/unit_test/ai_agent_tick_responses/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	var/list/bodies = list(
		"not JSON",
		"null",
		"\[]",
		"{\"version\":1,\"tick_id\":1}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\[],\"unexpected\":true}",
		"{\"version\":1,\"tick_id\":999,\"actions\":\[]}",
		"{\"version\":2,\"tick_id\":1,\"actions\":\[]}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\"invalid\"}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\[1]}",
		"{\"version\":1,\"tick_id\":1,\"actions\":\[{},{},1,{}]}",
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
	TEST_ASSERT_EQUAL(controller.failures, length(bodies) + 1, "Action failures should be reported as per-action results, not transport failures")
	controller.next_request_time = 0
	controller.next_tick_id = 1
	controller.fire()
	request = controller.in_flight_request
	request.complete = TRUE
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":1,\"actions\":\[{\"type\":\"first\"},{\"type\":\"second\"},{\"type\":\"third\"},1]}", "headers" = list()))
	controller.fire()
	TEST_ASSERT_EQUAL(controller.failures, length(bodies) + 1, "Excess actions must not cause a transport failure")
	TEST_ASSERT_EQUAL(controller.last_tick_response_id, 1, "Oversized responses must acknowledge the tick")
	TEST_ASSERT_EQUAL(length(controller.pending_action_results), 3, "Only the first three actions should be dispatched")
	TEST_ASSERT_EQUAL(controller.pending_action_results[3]["type"], "third", "Actions must be dispatched in order")

/datum/unit_test/ai_agent_action_dispatch
	var/agent_said_message
	var/agent_said_channel

/datum/unit_test/ai_agent_action_dispatch/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	RegisterSignal(ai, COMSIG_MOB_SAY, PROC_REF(capture_agent_speech))
	TEST_ASSERT(istype(ai.radio, /obj/item/radio/headset/silicon/ai/agent_controlled), "Agent-controlled AIs must use the agent-specific radio")
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	var/list/actions = list(
		list("type" = "not_allowlisted"),
		list("type" = "say_radio", "channel" = "Common", "message" = "Hello", "extra" = "rejected"),
		list("type" = "say_radio", "channel" = "Syndicate", "message" = "Hello"),
		list("type" = "say_radio", "channel" = "Common", "message" = "A fourth action is dropped"),
	)
	var/list/results = controller.handle_tick_actions(actions)
	TEST_ASSERT_EQUAL(length(results), 3, "The dispatcher must enforce its per-tick action cap")
	TEST_ASSERT_EQUAL(results[1]["reason"], "unknown_type", "Unknown action types must be dropped")
	TEST_ASSERT_EQUAL(results[2]["reason"], "invalid_args", "Action arguments must match the allowlisted schema")
	TEST_ASSERT_EQUAL(results[3]["reason"], "invalid_channel", "Radio actions must reject channels not supported by the AI headset")
	for(var/message in list("*now", "Check engine*now", "Check engine*"))
		var/list/rejected = controller.handle_tick_actions(list(
			list("type" = "say_radio", "channel" = "Common", "message" = message),
		))
		TEST_ASSERT_EQUAL(rejected[1]["reason"], "invalid_args", "Radio actions must reject custom-say delimiters anywhere")
	var/list/empty_radio = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "Common", "message" = " "),
	))
	TEST_ASSERT_EQUAL(empty_radio[1]["reason"], "invalid_args", "Invalid radio messages must use a v1 reason")
	var/list/empty_announcement = controller.handle_tick_actions(list(
		list("type" = "ai_announcement", "message" = " "),
	))
	TEST_ASSERT_EQUAL(empty_announcement[1]["reason"], "invalid_args", "Invalid announcements must use a v1 reason")
	ai.radio_enabled = FALSE
	var/list/unavailable_radio = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "Common", "message" = "Hello"),
	))
	ai.radio_enabled = TRUE
	TEST_ASSERT_EQUAL(unavailable_radio[1]["reason"], "failed", "Unavailable radios must use a v1 reason")
	var/obj/item/jammer/jammer = allocate(/obj/item/jammer, run_loc_floor_bottom_left)
	GLOB.active_jammers |= jammer
	var/list/jammed_radio = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "Common", "message" = "Hello"),
	))
	GLOB.active_jammers -= jammer
	TEST_ASSERT_EQUAL(jammed_radio[1]["reason"], "network_unavailable", "A jammed radio cannot dispatch through its network")
	TEST_ASSERT(!controller.action_on_cooldown("say_radio", null), "A jammed transmission must not start a cooldown")
	var/regex/old_filter = config.ic_filter_regex
	var/list/old_reasons = config.ic_filter_reasons
	config.ic_filter_reasons = list("agentblocked" = "test")
	config.ic_filter_regex = config.compile_filter_regex(config.ic_filter_reasons)
	var/list/filtered_radio = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "Common", "message" = "agentblocked"),
	))
	var/list/filtered_announcement = controller.handle_tick_actions(list(
		list("type" = "ai_announcement", "message" = "agentblocked"),
	))
	config.ic_filter_regex = old_filter
	config.ic_filter_reasons = old_reasons
	TEST_ASSERT_EQUAL(filtered_radio[1]["reason"], "invalid_args", "Filtered radio text must use a coarse reason")
	TEST_ASSERT_EQUAL(filtered_announcement[1]["reason"], "invalid_args", "Filtered announcements must use a coarse reason")
	var/list/old_telecomms = GLOB.telecomm_machines
	GLOB.telecomm_machines = list()
	var/list/offline_radio = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "Common", "message" = "Offline"),
	))
	var/offline_cooldown = controller.action_on_cooldown("say_radio", null)
	var/obj/machinery/telecomms/allinone/mainframe = allocate(/obj/machinery/telecomms/allinone, run_loc_floor_bottom_left)
	mainframe.on = TRUE
	var/list/radio_result = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = RADIO_CHANNEL_COMMAND, "message" = "<b>Hello</b>"),
	))
	var/sent_message = agent_said_message
	var/sent_channel = agent_said_channel
	controller.action_cooldowns = list()
	var/list/conversational_law_response = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = RADIO_CHANNEL_COMMAND, "message" = "My laws say I may eat sandwiches."),
	))
	var/conversational_message = agent_said_message
	controller.action_cooldowns = list()
	var/list/radio_cooldowns = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "Common", "message" = "First"),
		list("type" = "say_radio", "channel" = "Command", "message" = "Second"),
	))
	GLOB.telecomm_machines = old_telecomms
	TEST_ASSERT_EQUAL(offline_radio[1]["reason"], "network_unavailable", "Offline telecomms must reject radio actions")
	TEST_ASSERT(!offline_cooldown, "An offline transmission must not start a cooldown")
	TEST_ASSERT(radio_result[1]["ok"], "A valid, supported radio action should be sent")
	TEST_ASSERT_EQUAL(sent_message, "Hello", "Radio actions must strip untrusted BYOND markup")
	TEST_ASSERT_EQUAL(sent_channel, RADIO_CHANNEL_COMMAND, "Radio actions must use the requested supported channel")
	TEST_ASSERT(conversational_law_response[1]["ok"], "Law-related conversational responses must remain available")
	TEST_ASSERT_EQUAL(conversational_law_response[1]["type"], "say_radio", "Conversational law responses must not be forced into the state_laws action")
	TEST_ASSERT_EQUAL(conversational_message, "My laws say I may eat sandwiches.", "Conversational law text must not be rewritten or checked against the actual laws")
	TEST_ASSERT_EQUAL(radio_cooldowns[2]["reason"], "cooldown", "Targetless actions should share a per-type cooldown")
	controller.action_cooldowns = list()

	var/list/target_result = controller.resolve_action_target(REF(ai), /mob/living/silicon/ai/agent_controlled, FALSE)
	TEST_ASSERT_EQUAL(target_result["target"], ai, "Shared target validation should resolve a live target of the requested type")
	TEST_ASSERT_EQUAL(controller.resolve_action_target("not-a-ref", /mob/living, FALSE)["reason"], "invalid_ref", "Malformed refs must be rejected")
	ai.stat = DEAD
	TEST_ASSERT_EQUAL(controller.resolve_action_target(REF(ai), /mob/living, FALSE)["reason"], "dead", "Dead agent AIs must not resolve action targets")
	ai.stat = 0

	var/cooldown_target = REF(ai)
	TEST_ASSERT(!controller.action_on_cooldown("toggle_door_bolt", cooldown_target), "A new action should not be on cooldown")
	controller.start_action_cooldown("toggle_door_bolt", cooldown_target, 1 SECONDS)
	TEST_ASSERT(controller.action_on_cooldown("toggle_door_bolt", cooldown_target), "Repeated actions on the same target should be cooled down")
	controller.action_cooldowns["expired:first"] = world.time
	controller.action_cooldowns["expired:second"] = world.time - 1
	TEST_ASSERT(!controller.action_on_cooldown("toggle_door_bolt", "another-target"), "A different target should start its own cooldown")
	TEST_ASSERT_NULL(controller.action_cooldowns["expired:first"], "Cooldowns expiring now must be removed")
	TEST_ASSERT_NULL(controller.action_cooldowns["expired:second"], "Expired cooldowns must be removed")
	TEST_ASSERT(controller.action_on_cooldown("toggle_door_bolt", cooldown_target), "Pruning must preserve active cooldowns")
	TEST_ASSERT(!controller.action_on_cooldown("expired", "first"), "An expired cooldown should be reusable")
	controller.start_action_cooldown("expired", "first", 1 SECONDS)
	TEST_ASSERT(controller.action_on_cooldown("expired", "first"), "A reused cooldown should become active again")
	var/list/pda_result = controller.handle_tick_actions(list(
		list("type" = "pda_message", "target_ref" = "invalid-ref", "message" = "Hello"),
	))
	TEST_ASSERT_EQUAL(pda_result[1]["reason"], "invalid_ref", "PDA messages must reject refs outside the messenger network")
#ifdef AI_VOX
	var/old_announcement_cooldown = GLOB.ai_agent_announcement_cooldown_until
	GLOB.ai_agent_announcement_cooldown_until = 0
	var/list/invalid_announcement = controller.handle_agent_announcement(list("message" = "definitely_not_a_vox_word"), 0)
	var/first_vox_word
	for(var/vox_word in GLOB.vox_sounds)
		first_vox_word = vox_word
		break
	var/list/announcement_result = controller.handle_agent_announcement(list("message" = first_vox_word), 0)
	var/list/announcement_cooldown = controller.handle_agent_announcement(list("message" = first_vox_word), 0)
	GLOB.ai_agent_announcement_cooldown_until = old_announcement_cooldown
	TEST_ASSERT_EQUAL(invalid_announcement["reason"], "invalid_args", "Announcements must reject words not supported by VOX")
	TEST_ASSERT(announcement_result["ok"], "A valid VOX announcement should be sent")
	TEST_ASSERT_EQUAL(announcement_cooldown["reason"], "cooldown", "Agent announcements must share a global cooldown")
#endif
	controller.in_flight_ai = ai
	controller.in_flight_tick_id = 1
	var/datum/http_response/response = allocate(/datum/http_response)
	response.status_code = 200
	response.body = "{\"version\":1,\"tick_id\":1,\"actions\":\[{\"type\":\"unrecognized\"}]}"
	controller.finish_tick(response)
	TEST_ASSERT_EQUAL(controller.pending_action_results[1]["reason"], "unknown_type", "Dispatch failures must be queued for the next tick")
	TEST_ASSERT_EQUAL(controller.pending_action_results[1]["response_tick_id"], 1, "Action results must correlate to the response that produced them")
	controller.next_request_time = 0
	controller.begin_tick()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	var/list/tick_payload = json_decode(request.body)
	TEST_ASSERT_EQUAL(length(tick_payload["action_results"]), 1, "Action results must be sent to the agent on the next tick")
	TEST_ASSERT_EQUAL(tick_payload["action_results"][1]["action_index"], 0, "Action result indices must be zero-based")
	TEST_ASSERT_EQUAL(tick_payload["action_results"][1]["response_tick_id"], 1, "Action-result correlation must be serialized")
	TEST_ASSERT(findtext(request.body, "\"ok\":false"), "Action result booleans must use JSON booleans")
	TEST_ASSERT_EQUAL(length(controller.pending_action_results), 0, "Reported results must be cleared after the request starts")
	QDEL_NULL(controller.in_flight_request)

/datum/unit_test/ai_agent_action_dispatch/proc/capture_agent_speech(mob/living/source, list/say_args)
	SIGNAL_HANDLER
	agent_said_message = say_args[1]
	var/list/message_mods = say_args[11]
	agent_said_channel = message_mods[MODE_HEADSET] ? RADIO_CHANNEL_COMMON : message_mods[RADIO_EXTENSION]

/datum/unit_test/ai_agent_state_laws
	var/list/spoken = list()

/mob/living/silicon/ai/proc/unit_test_get_law_ui()
	return law_ui

/datum/unit_test/ai_agent_state_laws/proc/capture_laws(mob/living/source, list/say_args)
	SIGNAL_HANDLER
	spoken += say_args[SPEECH_MESSAGE]

/datum/unit_test/ai_agent_state_laws/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/ai_laws/default/asimov/asimov = allocate(/datum/ai_laws/default/asimov)
	var/obj/machinery/ai_law_rack/base/core/rack = allocate(/obj/machinery/ai_law_rack/base/core, run_loc_floor_bottom_left)
	rack.combined_lawset.inherent = asimov.inherent.Copy()
	var/agent_supplied_law = "Keep the station clean."
	rack.combined_lawset.add_supplied_law(agent_supplied_law)
	rack.combined_lawset.add_hacked_law("Unselected test law.")
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, null, rack)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	ai.power_requirement = NONE
	RegisterSignal(ai, COMSIG_MOB_SAY, PROC_REF(capture_laws))
	var/list/action = list("type" = "state_laws")

	var/list/results = controller.handle_tick_actions(list(list("type" = "state_laws", "message" = "invented law")))
	TEST_ASSERT_EQUAL(results[1]["reason"], "invalid_args", "State laws must reject all model-supplied arguments")
	controller.actions_enabled = FALSE
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "disabled", "The kill switch must block state laws")
	controller.actions_enabled = TRUE
	ai.control_disabled = TRUE
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "failed", "Disabled AI control must block state laws")
	ai.control_disabled = FALSE
	ADD_TRAIT(ai, TRAIT_KNOCKEDOUT, TRAIT_SOURCE_UNIT_TESTS)
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "failed", "An unconscious AI must not state laws")
	REMOVE_TRAIT(ai, TRAIT_KNOCKEDOUT, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(ai, TRAIT_MUTE, TRAIT_SOURCE_UNIT_TESTS)
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "failed", "A muted AI must not state laws")
	REMOVE_TRAIT(ai, TRAIT_MUTE, TRAIT_SOURCE_UNIT_TESTS)
	ai.stat = DEAD
	TEST_ASSERT_EQUAL(controller.handle_agent_state_laws(action, 0)["reason"], "dead", "A dead AI must not state laws")
	ai.stat = STABLE
	ai.is_agent_controlled = FALSE
	TEST_ASSERT_NULL(controller.handle_tick_actions(list(action)), "Human-controlled AIs must not receive agent actions")
	ai.is_agent_controlled = TRUE
	ai.aiRestorePowerRoutine = TRUE
	TEST_ASSERT_NULL(controller.handle_tick_actions(list(action)), "An unpowered AI must not receive agent actions")
	ai.aiRestorePowerRoutine = FALSE
	ai.radiomod = ";"
	ai.radio_enabled = FALSE
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "failed", "An unavailable configured radio must block state laws")
	ai.radio_enabled = TRUE
	ai.radio.wires.cut(WIRE_TX)
	results = controller.handle_tick_actions(list(action))
	ai.radio.wires.cut(WIRE_TX)
	TEST_ASSERT_EQUAL(results[1]["reason"], "failed", "A cut transmit wire must block state laws")
	ai.radiomod = ":?"
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "invalid_channel", "An unsupported configured channel must be rejected")
	ai.radiomod = ";"
	var/obj/item/jammer/jammer = allocate(/obj/item/jammer, run_loc_floor_bottom_left)
	GLOB.active_jammers |= jammer
	results = controller.handle_tick_actions(list(action))
	GLOB.active_jammers -= jammer
	TEST_ASSERT_EQUAL(results[1]["reason"], "network_unavailable", "A jammed configured radio must block state laws")
	TEST_ASSERT_EQUAL(length(spoken), 0, "Rejected actions must not start a law statement")

	ai.radiomod = ""
	ai.radio_enabled = FALSE
	var/datum/state_laws_ui/agent_law_ui = ai.unit_test_get_law_ui()
	var/list/selected_laws = agent_law_ui.ui_data(ai)["stated_laws"]
	TEST_ASSERT_EQUAL(ai.get_law_rack(), rack, "The clientless AI must get its laws from a rack")
	TEST_ASSERT(agent_supplied_law in ai.laws.supplied, "The supplied law must be present in the actual lawset")
	TEST_ASSERT_EQUAL(length(selected_laws), length(asimov.inherent), "Only inherent laws should be selected by default")
	for(var/law in asimov.inherent)
		TEST_ASSERT(law in selected_laws, "The default selection must contain inherent text, not ion flags")
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT(results[1]["ok"], "A clientless eligible AI should start stating laws")
	ai.radio_enabled = TRUE
	TEST_ASSERT_EQUAL(results[1]["type"], "state_laws", "The result must identify the action")
	TEST_ASSERT_EQUAL(results[1]["action_index"], 0, "The result index must be zero-based")
	TEST_ASSERT_EQUAL(spoken[1], "Current Active Laws:", "The game-owned path must announce the laws")
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "cooldown", "Repeated state laws actions must cool down")
	sleep(1.1 SECONDS)
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(results[1]["reason"], "cooldown", "The UI lock must reject dispatch after the action cooldown expires")
	sleep((length(asimov.inherent) + 0.4) SECONDS)
	TEST_ASSERT_EQUAL(length(spoken), 1 + length(asimov.inherent), "Only the default-selected inherent laws should be stated")
	for(var/index in 1 to length(asimov.inherent))
		TEST_ASSERT(findtext(spoken[index + 1], asimov.inherent[index]), "The rack's current inherent laws must be stated in order")
	var/unlock_deadline = world.time + 10 SECONDS
	while(ai.agent_law_statement_locked() && world.time < unlock_deadline)
		sleep(0.5 SECONDS)
	results = controller.handle_tick_actions(list(action))
	TEST_ASSERT(results[1]["ok"], "State laws must be available again after the UI lock expires")
	TEST_ASSERT_EQUAL(length(spoken), 2 + length(asimov.inherent), "A new dispatch must start a new law statement")
	sleep((length(asimov.inherent) + 1.5) SECONDS)
	UnregisterSignal(ai, COMSIG_MOB_SAY)

	var/mob/living/carbon/human/consistent/player = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/silicon/ai/human_ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, player, /datum/ai_laws/default/corporate)
	human_ai.power_requirement = NONE
	var/human_first_law = human_ai.laws.inherent[1]
	var/human_supplied_law = "Inventory the station's spare parts."
	human_ai.laws.add_supplied_law(human_supplied_law)
	var/datum/state_laws_ui/human_law_ui = human_ai.unit_test_get_law_ui()
	var/datum/tgui/human_ui = allocate(/datum/tgui, human_ai, human_law_ui, "StateLawUi")
	for(var/index in 2 to length(human_ai.laws.inherent))
		human_law_ui.ui_act("toggle_stated", list("law" = human_ai.laws.inherent[index]), human_ui, null)
	human_law_ui.ui_act("toggle_stated", list("law" = human_supplied_law), human_ui, null)
	var/list/human_selected_laws = human_law_ui.ui_data(human_ai)["stated_laws"]
	TEST_ASSERT_EQUAL(length(human_selected_laws), 2, "Human AI selections must respect both checked and unchecked laws")
	TEST_ASSERT(human_first_law in human_selected_laws, "The first inherent law should remain selected")
	TEST_ASSERT(human_supplied_law in human_selected_laws, "The supplied law should be selectable")
	RegisterSignal(human_ai, COMSIG_MOB_SAY, PROC_REF(capture_laws))
	human_ai.radiomod = ""
	spoken = list()
	human_ai.statelaws()
	TEST_ASSERT_EQUAL(spoken[1], "Current Active Laws:", "The normal human AI state laws path must remain available")
	sleep(3.5 SECONDS)
	TEST_ASSERT_EQUAL(length(spoken), 3, "The human AI must state only its selected inherent and supplied laws")
	TEST_ASSERT(findtext(spoken[2], human_first_law), "The human AI must state its current law")
	TEST_ASSERT(findtext(spoken[3], sanitize(human_supplied_law)), "The human AI must state the selected supplied law")
	UnregisterSignal(human_ai, COMSIG_MOB_SAY)

/datum/unit_test/ai_agent_state_laws_tick
	var/list/spoken = list()

/datum/unit_test/ai_agent_state_laws_tick/proc/capture_laws(mob/living/source, list/say_args)
	SIGNAL_HANDLER
	spoken += say_args[SPEECH_MESSAGE]

/datum/unit_test/ai_agent_state_laws_tick/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	ai.power_requirement = NONE
	ai.radiomod = ""
	ai.clear_agent_events()
	RegisterSignal(ai, COMSIG_MOB_SAY, PROC_REF(capture_laws))

	ai.enqueue_agent_event(list("type" = "radio", "time" = world.time / 10, "source" = "Crew", "channel" = "Common", "text" = "AI, state your laws."))
	controller.begin_tick()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	var/list/payload = json_decode(request.body)
	TEST_ASSERT_EQUAL(payload["events"][1]["text"], "AI, state your laws.", "A fresh request must be passed to the agent")
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":1,\"actions\":\[{\"type\":\"unknown\"},{\"type\":\"state_laws\"}]}", "headers" = list()))
	request.complete = TRUE
	controller.fire()
	TEST_ASSERT_EQUAL(controller.pending_action_results[2]["type"], "state_laws", "The successful result must identify the action")
	TEST_ASSERT(controller.pending_action_results[2]["ok"], "The explicit State Laws action must dispatch")
	TEST_ASSERT_EQUAL(controller.pending_action_results[2]["action_index"], 1, "The result must identify the zero-based action index")
	TEST_ASSERT_EQUAL(controller.pending_action_results[2]["response_tick_id"], 1, "The result must identify the response tick")
	TEST_ASSERT_EQUAL(spoken[1], "Current Active Laws:", "The explicit action must start the law statement")

	var/unlock_deadline = world.time + 10 SECONDS
	while(ai.agent_law_statement_locked() && world.time < unlock_deadline)
		sleep(0.5 SECONDS)
	TEST_ASSERT(!ai.agent_law_statement_locked(), "The first law statement must unlock before testing empty responses")
	controller.next_request_time = 0
	controller.begin_tick()
	request = controller.in_flight_request
	payload = json_decode(request.body)
	TEST_ASSERT_EQUAL(length(payload["events"]), 0, "A quiet tick must not invent a State Laws request")
	TEST_ASSERT_EQUAL(payload["action_results"][2]["response_tick_id"], 1, "The successful result must be sent on the next tick")
	TEST_ASSERT_EQUAL(payload["action_results"][2]["action_index"], 1, "The serialized result must preserve the action index")
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":2,\"actions\":\[]}", "headers" = list()))
	request.complete = TRUE
	controller.fire()

	ai.enqueue_agent_event(list("type" = "radio", "time" = world.time / 10, "source" = "The Automated Announcement System", "channel" = "Supply", "text" = "Weather front imminent, find shelter immediately."))
	controller.next_request_time = 0
	controller.begin_tick()
	request = controller.in_flight_request
	payload = json_decode(request.body)
	TEST_ASSERT_EQUAL(length(payload["events"]), 1, "The unrelated announcement must remain a single radio event")
	TEST_ASSERT_EQUAL(payload["events"][1]["text"], "Weather front imminent, find shelter immediately.", "Announcement text must not be rewritten into a law request")
	TEST_ASSERT_EQUAL(length(payload["action_results"]), 0, "Acknowledged results must not be replayed")
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":3,\"actions\":\[]}", "headers" = list()))
	request.complete = TRUE
	controller.fire()
	sleep((length(ai.laws.inherent) + 1.5) SECONDS)
	TEST_ASSERT_EQUAL(length(spoken), 1 + length(ai.laws.inherent), "Empty responses to quiet and unrelated ticks must not restate laws")
	TEST_ASSERT_EQUAL(length(controller.pending_action_results), 0, "Empty responses must not create implicit action results")
	UnregisterSignal(ai, COMSIG_MOB_SAY)

/datum/unit_test/ai_agent_door_control

/datum/unit_test/ai_agent_door_control/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/turf/core_turf = run_loc_floor_bottom_left
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, core_turf, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "door-control"

	var/obj/machinery/camera/camera = allocate(/obj/machinery/camera, core_turf)
	camera.c_tag = "Door Control Test"
	var/datum/camerachunk/chunk = SScameras.generate_chunk(core_turf.x, core_turf.y, core_turf.z)
	chunk.update()
	var/obj/machinery/door/airlock/instant/first_door = allocate(/obj/machinery/door/airlock/instant, core_turf)
	var/obj/machinery/door/airlock/instant/second_door = allocate(/obj/machinery/door/airlock/instant, core_turf)
	first_door.interaction_flags_machine |= INTERACT_MACHINE_OFFLINE
	second_door.interaction_flags_machine |= INTERACT_MACHINE_OFFLINE
	TEST_ASSERT(ai.can_see(first_door), "The test AI must have camera coverage of the target doors")

	var/list/cooldown_results = controller.handle_tick_actions(list(
		list("type" = "toggle_door_bolt", "door_ref" = REF(first_door)),
		list("type" = "toggle_door_bolt", "door_ref" = REF(second_door)),
		list("type" = "set_door_electrified", "door_ref" = REF(first_door), "state" = TRUE),
	))
	TEST_ASSERT(cooldown_results[1]["ok"], "A valid bolt action must change the door")
	TEST_ASSERT_EQUAL(cooldown_results[2]["reason"], "cooldown", "Door actions must share a global cooldown")
	TEST_ASSERT_EQUAL(cooldown_results[3]["reason"], "cooldown", "A door must share its cooldown across action types")
	TEST_ASSERT(first_door.locked && !second_door.locked, "Rejected cooldown actions must not change door state")

	controller.action_cooldowns = list()
	first_door.locked = FALSE
	var/list/open_result = controller.handle_tick_actions(list(
		list("type" = "toggle_door_open", "door_ref" = REF(first_door)),
	))
	TEST_ASSERT(open_result[1]["ok"] && !first_door.density, "The AI open action must use the airlock's normal AI click path")

	controller.action_cooldowns = list()
	var/list/electrify_result = controller.handle_tick_actions(list(
		list("type" = "set_door_electrified", "door_ref" = REF(first_door), "state" = TRUE),
	))
	TEST_ASSERT(electrify_result[1]["ok"] && first_door.isElectrified(), "The AI must be able to electrify an airlock")

	controller.action_cooldowns = list()
	var/list/restore_result = controller.handle_tick_actions(list(
		list("type" = "set_door_electrified", "door_ref" = REF(first_door), "state" = FALSE),
	))
	TEST_ASSERT(restore_result[1]["ok"] && !first_door.isElectrified(), "The AI must be able to restore an electrified airlock")

	controller.action_cooldowns = list()
	first_door.wires.cut(WIRE_SHOCK)
	TEST_ASSERT(first_door.wires.is_cut(WIRE_SHOCK) && first_door.isElectrified(), "Cutting the shock wire must electrify the airlock")
	var/list/already_electrified_result = controller.handle_tick_actions(list(
		list("type" = "set_door_electrified", "door_ref" = REF(first_door), "state" = TRUE),
	))
	TEST_ASSERT(already_electrified_result[1]["ok"], "Requesting the current electrified state must succeed")
	controller.action_cooldowns = list()
	var/list/cut_wire_result = controller.handle_tick_actions(list(
		list("type" = "set_door_electrified", "door_ref" = REF(first_door), "state" = FALSE),
	))
	TEST_ASSERT_EQUAL(cut_wire_result[1]["reason"], "failed", "A cut shock wire must prevent AI restoration")
	TEST_ASSERT(first_door.isElectrified(), "A failed restoration must leave the airlock electrified")
	TEST_ASSERT(!controller.action_on_cooldown("door_control", REF(first_door)), "A failed restoration must not start a door cooldown")
	first_door.wires.cut(WIRE_SHOCK)
	TEST_ASSERT(!first_door.wires.is_cut(WIRE_SHOCK) && !first_door.isElectrified(), "Mending the shock wire must restore the airlock")

	controller.action_cooldowns = list()
	first_door.aiControlDisabled = AI_WIRE_DISABLED
	var/list/disabled_control_result = controller.handle_tick_actions(list(
		list("type" = "toggle_door_bolt", "door_ref" = REF(first_door)),
	))
	TEST_ASSERT_EQUAL(disabled_control_result[1]["reason"], "failed", "A disabled AI control wire must prevent door actions")

	controller.action_cooldowns = list()
	first_door.aiControlDisabled = AI_WIRE_NORMAL
	first_door.obj_flags |= EMAGGED
	var/list/emag_result = controller.handle_tick_actions(list(
		list("type" = "toggle_door_bolt", "door_ref" = REF(first_door)),
	))
	TEST_ASSERT_EQUAL(emag_result[1]["reason"], "failed", "An emagged airlock must reject AI control actions")
	TEST_ASSERT(first_door.locked == FALSE, "An emagged airlock must not have its bolts changed")
	var/list/invalid_target = controller.handle_tick_actions(list(
		list("type" = "toggle_door_open", "door_ref" = REF(camera)),
	))
	TEST_ASSERT_EQUAL(invalid_target[1]["reason"], "invalid_ref", "Door actions must reject non-airlock targets")

/datum/unit_test/ai_agent_communication_reason_serialization

/datum/unit_test/ai_agent_communication_reason_serialization/Run()
	allocate(/datum/ai_agent_test_config_guard)
	allocate(/datum/ai_agent_test_examine_guard, FALSE)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "reason-serialization"
	controller.test_payload = list(
		"laws" = list(),
		"status" = list("name" = "Test AI", "health" = 100, "max_health" = 100, "power" = "normal", "carded" = FALSE, "shunted" = FALSE),
		"camera" = list("area" = "Test", "x" = 1, "y" = 1, "z" = 1),
		"snapshot" = list("entities" = list(), "truncated" = FALSE),
	)
	var/list/results = controller.handle_tick_actions(list(
		list("type" = "say_radio", "channel" = "not-a-channel", "message" = "Hello"),
		list("type" = "say_radio", "channel" = "Common", "message" = " "),
		list("type" = "pda_message", "target_ref" = "invalid-ref", "message" = "Hello"),
	))
	TEST_ASSERT_EQUAL(results[1]["reason"], "invalid_channel", "An unsupported radio channel must have a distinct internal reason")
	TEST_ASSERT_EQUAL(results[2]["reason"], "invalid_args", "Malformed text must retain the coarse reason")
	TEST_ASSERT_EQUAL(results[3]["reason"], "invalid_ref", "Invalid PDA refs must retain their existing reason")
	results[3] = list(
		"action_index" = 2,
		"type" = "pda_message",
		"ok" = FALSE,
		"reason" = "network_unavailable",
		"response_tick_id" = 41,
	)
	results[2]["examine_text"] = "queued examine text"
	controller.pending_action_results = results
	controller.begin_tick()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	var/list/payload = json_decode(request.body)
	TEST_ASSERT_EQUAL(payload["action_results"][1]["reason"], "invalid_channel", "The channel reason must be serialized")
	TEST_ASSERT_EQUAL(payload["action_results"][2]["reason"], "invalid_args", "The coarse argument reason must be preserved")
	TEST_ASSERT_EQUAL(payload["action_results"][3]["reason"], "network_unavailable", "The network reason must be serialized")
	TEST_ASSERT_EQUAL(payload["action_results"][3]["response_tick_id"], 41, "Response correlation must be serialized")
	TEST_ASSERT(!("examine_text" in payload["action_results"][2]), "Disabled examine text must be omitted from queued results")
	TEST_ASSERT_EQUAL(results[2]["examine_text"], "queued examine text", "Serialization must not mutate queued examine results")
	TEST_ASSERT(findtext(request.body, "\"ok\":false"), "Serialized action results must use JSON booleans")
	controller.restore_tick_events()
	TEST_ASSERT_EQUAL(controller.pending_action_results[2]["examine_text"], "queued examine text", "Restoration must retain queued examine text")
	QDEL_NULL(controller.in_flight_request)
	controller.begin_tick()
	request = controller.in_flight_request
	var/list/retry = json_decode(request.body)
	TEST_ASSERT_EQUAL(retry["action_results"][1]["reason"], "invalid_channel", "Retries must preserve channel failures")
	TEST_ASSERT_EQUAL(retry["action_results"][2]["reason"], "invalid_args", "Retries must preserve existing reasons")
	TEST_ASSERT_EQUAL(retry["action_results"][3]["reason"], "network_unavailable", "Retries must preserve network failures")
	TEST_ASSERT_EQUAL(retry["action_results"][3]["response_tick_id"], 41, "Retries must preserve response correlation")
	TEST_ASSERT(!("examine_text" in retry["action_results"][2]), "Disabled examine text must be omitted from restored results")
	TEST_ASSERT_EQUAL(results[1]["reason"], "invalid_channel", "Serialization must not mutate queued results")
	var/list/success = json_decode(controller.encode_action_results(list(
		controller.agent_action_result("say_radio", 0, TRUE),
	)))
	TEST_ASSERT(success[1]["ok"] && isnull(success[1]["reason"]), "Successful actions must not gain a failure reason")
	QDEL_NULL(controller.in_flight_request)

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
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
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
	controller.test_payload = list("oversized" = repeat_string(65536, "x"), "status" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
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
	original.round_id = "recovery-test-round"
	original.last_tick_response_at = world.time
	original.last_tick_response_id = 7
	original.can_fire = FALSE
	original.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	original.fire()
	var/datum/http_request/ai_agent/test_reset/request = original.in_flight_request
	recovered.copy_recovery_state(original)
	original.in_flight_request = null
	TEST_ASSERT_EQUAL(recovered.in_flight_request, request, "Recovery must preserve the in-flight lock")
	TEST_ASSERT_EQUAL(recovered.in_flight_tick_id, 1, "Recovery must preserve response correlation")
	TEST_ASSERT_EQUAL(recovered.next_tick_id, 2, "Recovery must preserve tick scheduling state")
	TEST_ASSERT_EQUAL(recovered.round_id, "recovery-test-round", "Recovery must preserve the service session identity")
	TEST_ASSERT_EQUAL(recovered.last_tick_response_id, 7, "Recovery must preserve historical response evidence")
	TEST_ASSERT(!recovered.can_fire, "Recovery must preserve an administratively paused subsystem")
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
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/law_status
	var/list/test_camera
	var/list/test_snapshot
	var/request_count = 0
	var/last_body

/datum/controller/subsystem/ai_agent/test_reset/law_status/build_tick_camera()
	return test_camera

/datum/controller/subsystem/ai_agent/test_reset/law_status/build_tick_snapshot()
	return test_snapshot

/datum/controller/subsystem/ai_agent/test_reset/law_status/start_request(kind, body, tick_id)
	request_count++
	last_body = body

/datum/unit_test/ai_agent_complete_tick_payload

/datum/unit_test/ai_agent_complete_tick_payload/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/law_status/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/law_status)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "complete-payload-round"
	controller.test_camera = list("area" = "Test chamber", "x" = ai.x, "y" = ai.y, "z" = ai.z)
	controller.test_snapshot = list("entities" = list(), "truncated" = FALSE)
	ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "source" = "Crew", "text" = "Hello AI"))
	controller.begin_tick()
	TEST_ASSERT_EQUAL(controller.request_count, 1, "The integrated serializers must produce a sendable tick")
	var/list/payload = json_decode(controller.last_body)
	TEST_ASSERT_EQUAL(payload["round_id"], "complete-payload-round", "The integrated tick must identify its session")
	TEST_ASSERT_EQUAL(payload["laws"][1]["text"], ai.laws.inherent[1], "Tick laws must come from the actual current lawset")
	TEST_ASSERT_EQUAL(payload["status"]["name"], ai.name, "Tick status must describe the registered AI")
	TEST_ASSERT_EQUAL(payload["camera"]["area"], "Test chamber", "Tick camera metadata must survive encoding")
	TEST_ASSERT_EQUAL(payload["events"][1]["text"], "Hello AI", "Tick events must use the existing bounded FIFO")
	TEST_ASSERT_NOTNULL(payload["snapshot"], "Tick snapshot must be present")
	TEST_ASSERT_EQUAL(payload["dropped_events"], 0, "Complete ticks must carry event loss accounting")

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/camera_snapshot
	var/list/test_eye_visible_turfs
	var/turf/hidden_camera_turf

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/get_eye_visible_turfs()
	return test_eye_visible_turfs

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/is_camera_visible_turf(turf/target)
	return target && target != hidden_camera_turf

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/snapshot_alarm_state(atom/target)
	if(istype(target, /obj/machinery/power/apc))
		return list("power")
	return ..()

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_test
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_test
	var/list/sent_pda_data
	var/deliver_pda = TRUE
	var/send_count = 0
	var/handoff_mode
	var/mob/living/silicon/ai/agent_controlled/replacement

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_test/send_agent_pda_signal(datum/signal/subspace/messaging/tablet_message/signal)
	sent_pda_data = signal.data.Copy()
	send_count++
	if(handoff_mode)
		sleep(1)
		switch(handoff_mode)
			if("unregistered")
				agent_ai.is_agent_controlled = FALSE
			if("replaced")
				agent_ai = replacement
			if("round")
				round_generation++
			if("transient_login")
				agent_ai.control_generation++
	return deliver_pda

/datum/unit_test/ai_agent_pda_communication

/datum/unit_test/ai_agent_pda_communication/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/turf/camera_turf = run_loc_floor_bottom_left
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, camera_turf, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_test/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_test)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_eye_visible_turfs = list(camera_turf)
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, camera_turf)
	crew.mind = allocate(/datum/mind)
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda, crew)
	pda.saved_identification = "Test Crew"
	pda.saved_job = "Assistant"
	var/datum/computer_file/program/messenger/messenger = locate() in pda.stored_files
	add_messenger(messenger)
	var/list/snapshot = controller.build_tick_snapshot()
	var/list/entities = snapshot["entities"]
	var/crew_ref
	for(var/list/entity as anything in entities)
		if(entity["ref"] == REF(crew))
			crew_ref = entity["ref"]
	TEST_ASSERT_EQUAL(crew_ref, REF(crew), "The PDA target must be an exposed crew reference")
	TEST_ASSERT_EQUAL(controller.resolve_agent_messenger(crew_ref), messenger, "Visible crew refs must resolve to their registered carried messenger")
	TEST_ASSERT_EQUAL(controller.resolve_agent_messenger(REF(messenger)), messenger, "Registered messenger refs must remain supported")

	var/message = "Hello <img[ascii2text(10)]src=x> & crew"
	var/list/action = list("type" = "pda_message", "target_ref" = crew_ref, "message" = message)
	var/list/results = controller.handle_tick_actions(list(action))
	TEST_ASSERT(results[1]["ok"], "A visible crew member's messenger should accept PDA messages")
	TEST_ASSERT_EQUAL(controller.sent_pda_data["message"], html_encode(trim(ai.sanitize_agent_text(message, 500))), \
		"PDA signal text must be HTML encoded after sanitization")
	TEST_ASSERT(!findtext(controller.sent_pda_data["message"], "<"), "PDA signal text must not contain active HTML")
	TEST_ASSERT_EQUAL(controller.sent_pda_data["targets"][1], messenger, "The signal must target the resolved messenger")
	TEST_ASSERT_EQUAL(controller.handle_tick_actions(list(action))[1]["reason"], "cooldown", "Successful PDA sends must start the cooldown")
	controller.action_cooldowns = list()
	ai.set_incapacitated(10 SECONDS, TRUE)
	TEST_ASSERT(ai.incapacitated, "The test AI must be incapacitated")
	var/send_count_before_incapacitated = controller.send_count
	var/list/incapacitated_result = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(incapacitated_result[1]["reason"], "failed", "Incapacitated AIs must not send PDA messages")
	TEST_ASSERT_EQUAL(controller.send_count, send_count_before_incapacitated, "Incapacitated AIs must not dispatch PDA signals")
	ai.set_incapacitated(0, TRUE)
	var/list/empty_message = controller.handle_tick_actions(list(
		list("type" = "pda_message", "target_ref" = crew_ref, "message" = " "),
	))
	TEST_ASSERT_EQUAL(empty_message[1]["reason"], "invalid_args", "Invalid PDA messages must use a v1 reason")
	var/regex/old_filter = config.ic_outside_pda_filter_regex
	var/list/old_reasons = config.ic_filter_reasons
	config.ic_filter_reasons = list("agentblocked" = "test")
	config.ic_outside_pda_filter_regex = config.compile_filter_regex(config.ic_filter_reasons)
	var/list/filtered_pda = controller.handle_tick_actions(list(
		list("type" = "pda_message", "target_ref" = crew_ref, "message" = "agentblocked"),
	))
	config.ic_outside_pda_filter_regex = old_filter
	config.ic_filter_reasons = old_reasons
	TEST_ASSERT_EQUAL(filtered_pda[1]["reason"], "invalid_args", "Filtered PDA text must use a coarse reason")
	controller.deliver_pda = FALSE
	var/list/network_failure = controller.handle_tick_actions(list(action))
	TEST_ASSERT_EQUAL(network_failure[1]["reason"], "network_unavailable", "PDA network failures must use the agreed reason")
	var/list/serialized_results = json_decode(controller.encode_action_results(network_failure))
	TEST_ASSERT_EQUAL(serialized_results[1]["reason"], "network_unavailable", "PDA network failures must be serialized")
	TEST_ASSERT(!controller.action_on_cooldown("pda_message", null), "Failed PDA sends must not start a cooldown")
	controller.hidden_camera_turf = camera_turf
	TEST_ASSERT_NULL(controller.resolve_agent_messenger(crew_ref), "Crew outside camera coverage must not resolve")
	controller.hidden_camera_turf = null
	controller.test_eye_visible_turfs = list()
	TEST_ASSERT_NULL(controller.resolve_agent_messenger(crew_ref), "Crew outside the eye view must not resolve")
	controller.test_eye_visible_turfs = list(camera_turf)
	messenger.invisible = TRUE
	TEST_ASSERT_NULL(controller.resolve_agent_messenger(crew_ref), "Hidden messengers must not resolve")
	messenger.invisible = FALSE
	var/obj/item/modular_computer/pda/second_pda = allocate(/obj/item/modular_computer/pda, crew)
	second_pda.saved_identification = "Other Crew"
	second_pda.saved_job = "Assistant"
	var/datum/computer_file/program/messenger/second_messenger = locate() in second_pda.stored_files
	add_messenger(second_messenger)
	TEST_ASSERT_NULL(controller.resolve_agent_messenger(crew_ref), "Ambiguous carried messengers must not be misrouted")
	remove_messenger(second_messenger)
	var/mob/living/silicon/ai/agent_controlled/replacement = allocate(/mob/living/silicon/ai/agent_controlled, camera_turf, null, /datum/ai_laws/default/asimov)
	controller.replacement = replacement
	controller.deliver_pda = TRUE
	for(var/mode in list("unregistered", "replaced", "round", "transient_login"))
		controller.agent_ai = ai
		controller.action_cooldowns = list()
		controller.pending_action_results = list(list("type" = "prior"))
		controller.in_flight_ai = ai
		controller.in_flight_control_generation = ai.control_generation
		controller.in_flight_generation = controller.round_generation
		controller.in_flight_tick_id = 1
		controller.handoff_mode = mode
		controller.send_count = 0
		var/datum/http_response/response = allocate(/datum/http_response)
		response.status_code = 200
		response.body = json_encode(list("version" = 1, "tick_id" = 1, "actions" = list(action, action)))
		controller.finish_tick(response)
		TEST_ASSERT_EQUAL(controller.send_count, 1, "A handoff during a yielding send must stop the remaining batch")
		TEST_ASSERT_EQUAL(controller.pending_action_results[1]["type"], "prior", "A stale batch must not publish results")
		TEST_ASSERT(!length(controller.action_cooldowns), "A stale batch must not start a cooldown")
		ai.is_agent_controlled = TRUE
	controller.handoff_mode = null
	controller.agent_ai = ai
	remove_messenger(messenger)
	TEST_ASSERT_NULL(controller.resolve_agent_messenger(crew_ref), "Unregistered messengers must not resolve")

/mob/living/silicon/ai/agent_controlled/test_power
	var/test_lacks_power = FALSE

/mob/living/silicon/ai/agent_controlled/test_power/lacks_power()
	return test_lacks_power

/mob/living/silicon/ai/agent_controlled/test_power/proc/set_test_shunted(value)
	shunted = value

/mob/living/silicon/ai/agent_controlled/test_power/proc/set_test_deployed_shell(mob/living/silicon/robot/shell)
	deployed_shell = shell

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
	var/initial_name = ai.name
	var/list/normal = controller.serialize_status(ai)
	ai.create_modularInterface()
	ai.fully_replace_character_name(null, "Renamed Agent")
	var/list/renamed = controller.serialize_status(ai)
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
	TEST_ASSERT_EQUAL(normal["name"], initial_name, "Status must include the selected in-game AI name")
	TEST_ASSERT_EQUAL(renamed["name"], "Renamed Agent", "Status must follow an explicit in-game rename")
	TEST_ASSERT_EQUAL(normal["health"], 55, "Status must include current health")
	TEST_ASSERT_EQUAL(normal["max_health"], ai.maxHealth, "Status must include maximum health")
	TEST_ASSERT_EQUAL(normal["power"], "normal", "External power must take precedence over battery charge")
	TEST_ASSERT_EQUAL(backup["power"], "backup_battery", "Unpowered AI with charge is on backup")
	TEST_ASSERT_EQUAL(no_power["power"], "none", "Unpowered AI with no charge has no power")
	TEST_ASSERT(!normal["carded"] && carded["carded"], "Card status must reflect the AI's current location")
	TEST_ASSERT(!normal["shunted"], "Unshunted AI must report unshunted")
	TEST_ASSERT(shunted["shunted"], "Shunted AI must report shunted")
	TEST_ASSERT_NULL(controller.serialize_status(null), "Missing AI status must fail closed")

/datum/unit_test/ai_agent_station_name_serialization

/datum/unit_test/ai_agent_station_name_serialization/Run()
	allocate(/datum/ai_agent_test_config_guard)
	allocate(/datum/ai_agent_test_station_name_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/law_status/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/law_status)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_camera = list("area" = "Test chamber", "x" = ai.x, "y" = ai.y, "z" = ai.z)
	controller.test_snapshot = list("entities" = list(), "truncated" = FALSE)

	GLOB.station_name = null
	var/list/payload = controller.build_tick_payload()
	TEST_ASSERT_NULL(payload["station_name"], "Unavailable station names must remain absent")
	TEST_ASSERT_NULL(GLOB.station_name, "Station identity serialization must not trigger lazy initialization")
	payload["version"] = 1
	payload["tick_id"] = 1
	var/list/wire_payload = json_decode(controller.encode_tick_payload(payload))
	TEST_ASSERT_NULL(wire_payload["station_name"], "Unavailable station names must remain absent on the wire")

	GLOB.station_name = "<b[ascii2text(10)]>North & South</b>[ascii2text(1)] Station"
	payload = controller.build_tick_payload()
	TEST_ASSERT_EQUAL(payload["station_name"], "North & South Station", \
		"Station names must have BYOND markup and control characters removed")
	payload["version"] = 1
	payload["tick_id"] = 2
	wire_payload = json_decode(controller.encode_tick_payload(payload))
	TEST_ASSERT_EQUAL(wire_payload["station_name"], "North & South Station", \
		"Station name must use the agreed optional top-level field")
	TEST_ASSERT_EQUAL(wire_payload["status"]["name"], ai.name, \
		"Station identity must not replace the current AI status name")

	GLOB.station_name = "Renamed Station"
	payload = controller.build_tick_payload()
	TEST_ASSERT_EQUAL(payload["station_name"], "Renamed Station", \
		"Ticks must reflect the current station name after a rename")

	GLOB.station_name = repeat_string(85, ascii2text(233))
	controller.begin_tick()
	TEST_ASSERT_EQUAL(controller.request_count, 1, "The bounded station name must allow the normal tick transport")
	TEST_ASSERT(length(controller.last_body) <= 65536, "Station identity must respect the request byte limit")
	wire_payload = json_decode(controller.last_body)
	TEST_ASSERT_EQUAL(length_char(wire_payload["station_name"]), 80, \
		"Station names must be bounded to 80 Unicode characters")
	TEST_ASSERT_EQUAL(wire_payload["station_name"], repeat_string(80, ascii2text(233)), \
		"Station name bounds must preserve complete Unicode characters")

/datum/unit_test/ai_agent_law_status_payload_gate

/datum/unit_test/ai_agent_law_status_payload_gate/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/controller/subsystem/ai_agent/test_reset/law_status/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/law_status)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_snapshot = list("entities" = list(), "truncated" = FALSE)
	controller.begin_tick()
	TEST_ASSERT_EQUAL(controller.request_count, 0, "Missing camera perception must prevent real ticks")
	controller.test_camera = list("area" = "Test", "x" = 1, "y" = 2, "z" = 3)
	var/list/payload = controller.build_tick_payload()
	TEST_ASSERT_NOTNULL(payload, "Complete perception must produce a tick payload")
	var/list/laws = payload["laws"]
	var/list/first_law = laws[1]
	var/list/status = payload["status"]
	var/list/camera = payload["camera"]
	TEST_ASSERT_EQUAL(camera["area"], "Test", "Payload must contain current camera area")
	TEST_ASSERT_EQUAL(camera["x"], 1, "Payload must contain current camera coordinates")
	TEST_ASSERT_EQUAL(first_law["text"], ai.laws.inherent[1], "Payload must contain the current actual law")
	TEST_ASSERT_EQUAL(status["health"], ai.health, "Payload must contain current status")
	status["name"] = "Example \"carded\":1"
	payload["version"] = 1
	payload["tick_id"] = 1
	status["carded"] = TRUE
	status["shunted"] = FALSE
	var/list/snapshot = payload["snapshot"]
	snapshot["truncated"] = TRUE
	var/wire_body = controller.encode_tick_payload(payload)
	TEST_ASSERT(!findtext(wire_body, "\"destinations_truncated\":"), "An absent camera truncation flag must remain absent")
	camera["destinations_truncated"] = FALSE
	wire_body = controller.encode_tick_payload(payload)
	TEST_ASSERT(findtext(wire_body, "\"carded\":true"), "Card status must use a JSON boolean")
	TEST_ASSERT(findtext(wire_body, "\"shunted\":false"), "Shunt status must use a JSON boolean")
	TEST_ASSERT(findtext(wire_body, "\"truncated\":true"), "Snapshot truncation must use a JSON boolean")
	TEST_ASSERT(findtext(wire_body, "\"destinations_truncated\":false"), "Camera truncation must use a JSON boolean when false")
	var/list/decoded = json_decode(wire_body)
	var/list/decoded_status = decoded["status"]
	var/list/decoded_snapshot = decoded["snapshot"]
	var/list/decoded_camera = decoded["camera"]
	TEST_ASSERT(decoded_status["carded"] && !decoded_status["shunted"], "Encoded status must remain parseable")
	TEST_ASSERT(decoded_snapshot["truncated"], "Snapshot truncation must remain parseable")
	TEST_ASSERT_EQUAL(decoded_camera["area"], camera["area"], "Encoding must preserve camera fields")
	TEST_ASSERT(!decoded_camera["destinations_truncated"], "Camera truncation must remain parseable when false")
	TEST_ASSERT_EQUAL(decoded_status["name"], status["name"], "Encoding must preserve strings containing JSON-like text")
	camera["destinations_truncated"] = TRUE
	wire_body = controller.encode_tick_payload(payload)
	TEST_ASSERT(findtext(wire_body, "\"destinations_truncated\":true"), "Camera truncation must use a JSON boolean when true")
	decoded = json_decode(wire_body)
	decoded_camera = decoded["camera"]
	TEST_ASSERT(decoded_camera["destinations_truncated"], "Camera truncation must remain parseable when true")
	TEST_ASSERT(camera["destinations_truncated"], "Encoding must not mutate the camera payload")

	var/list/original_snapshot = controller.test_snapshot
	controller.test_snapshot = null
	controller.begin_tick()
	controller.test_snapshot = original_snapshot
	var/datum/ai_laws/original_laws = ai.laws
	ai.laws = null
	controller.begin_tick()
	ai.laws = original_laws
	var/original_max_health = ai.maxHealth
	ai.maxHealth = null
	controller.begin_tick()
	ai.maxHealth = original_max_health
	ai.laws.add_inherent_law(repeat_string(501, "x"))
	controller.begin_tick()
	TEST_ASSERT_EQUAL(controller.request_count, 0, "Incomplete perception must never start a tick request")
	TEST_ASSERT_EQUAL(controller.failures, 5, "Every unavailable perception serializer must be reported")
	TEST_ASSERT(controller.next_request_time > world.time, "Rejected perception must back off")

/datum/unit_test/ai_agent_camera_snapshot

/datum/unit_test/ai_agent_camera_snapshot/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/turf/camera_turf = run_loc_floor_bottom_left
	var/turf/unseen_turf = get_step(camera_turf, EAST)
	var/turf/later_turf = get_step(unseen_turf, EAST)
	var/mob/living/silicon/ai/agent_controlled/test_power/ai = allocate(/mob/living/silicon/ai/agent_controlled/test_power, camera_turf, null, /datum/ai_laws/default/asimov)
	ai.eyeobj.see_invisible = INVISIBILITY_MAXIMUM
	var/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot)
	controller.agent_ai = ai
	controller.test_eye_visible_turfs = list(camera_turf, unseen_turf, later_turf)
	controller.hidden_camera_turf = unseen_turf

	var/list/camera = controller.build_tick_camera()
	TEST_ASSERT_NOTNULL(camera, "A camera-visible AI eye should produce camera metadata")
	TEST_ASSERT_EQUAL(camera["x"], camera_turf.x, "Camera metadata must use the eye's turf")
	TEST_ASSERT_EQUAL(camera["y"], camera_turf.y, "Camera metadata must use the eye's turf")
	TEST_ASSERT(istext(camera["area"]), "Camera metadata must contain the sanitized area name")

	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, camera_turf)
	crew.forceMove(later_turf)
	crew.real_name = "<b>Crew & One</b>"
	crew.name = crew.real_name
	crew.mind = allocate(/datum/mind)
	var/mob/living/carbon/human/consistent/unseen_crew = allocate(/mob/living/carbon/human/consistent, unseen_turf)
	unseen_crew.forceMove(unseen_turf)
	unseen_crew.mind = allocate(/datum/mind)
	var/obj/machinery/airalarm/air_alarm = allocate(/obj/machinery/airalarm, camera_turf)
	air_alarm.forceMove(camera_turf)
	air_alarm.invisibility = 0
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, camera_turf)
	airlock.forceMove(camera_turf)
	airlock.invisibility = 0
	airlock.locked = TRUE
	airlock.secondsElectrified = MACHINE_ELECTRIFIED_PERMANENT
	var/obj/machinery/power/apc/apc = allocate(/obj/machinery/power/apc, unseen_turf)
	apc.setDir(WEST)
	apc.invisibility = 0

	// APC initialization refreshes area power and makes air alarms recheck the atmosphere.
	air_alarm.machine_stat = 0
	air_alarm.panel_open = FALSE
	air_alarm.danger_level = AIR_ALARM_ALERT_HAZARD
	var/list/snapshot = controller.build_tick_snapshot()
	TEST_ASSERT_NOTNULL(snapshot, "A camera-visible eye should produce an entity snapshot")
	var/list/entities = snapshot["entities"]
	TEST_ASSERT_EQUAL(length(entities), 4, \
		"Only visible alarm, crew, and airlock entities should be serialized: [json_encode(entities)]")
	var/list/alarm_entity = entities[1]
	var/list/apc_entity = entities[2]
	var/list/door_entity = entities[3]
	var/list/crew_entity = entities[4]
	TEST_ASSERT_EQUAL(alarm_entity["kind"], "alarm", "Visible active alarms should be prioritized")
	TEST_ASSERT_EQUAL(alarm_entity["ref"], REF(air_alarm), "The active air alarm must be included")
	TEST_ASSERT("atmos" in alarm_entity["state"], "Air alarm state must include its active atmos warning")
	TEST_ASSERT_EQUAL(apc_entity["kind"], "alarm", "Offset APC alarms should use their rendered turf")
	TEST_ASSERT_EQUAL(apc_entity["x"], camera_turf.x, "Offset APC location should use its rendered turf")
	TEST_ASSERT_EQUAL(crew_entity["kind"], "crew", "Visible crew should be included")
	TEST_ASSERT(!findtext(crew_entity["name"], "<"), "Crew names must have markup stripped")
	TEST_ASSERT_EQUAL(door_entity["kind"], "airlock", "Visible airlocks should be included")
	TEST_ASSERT(entities[3]["kind"] == "airlock" && entities[4]["kind"] == "crew", \
		"Airlocks on earlier turfs must be selected before crew on later turfs")
	TEST_ASSERT(door_entity["ref"] == REF(airlock), "Snapshot refs must identify the actual airlock")
	var/list/door_state = door_entity["state"]
	TEST_ASSERT(("closed" in door_state) && ("bolted" in door_state) && ("electrified" in door_state), \
		"Airlock state must include its visible controls")
	TEST_ASSERT(!snapshot["truncated"], "A snapshot under the entity cap must not be truncated")

	var/list/payload = controller.build_tick_payload()
	payload["version"] = 1
	payload["tick_id"] = 1
	var/wire_body = controller.encode_tick_payload(payload)
	var/list/decoded = json_decode(wire_body)
	var/list/decoded_camera = decoded["camera"]
	var/list/decoded_snapshot = decoded["snapshot"]
	TEST_ASSERT_EQUAL(decoded_camera["x"], camera_turf.x, "Encoded ticks must preserve current camera coordinates")
	TEST_ASSERT_EQUAL(length(decoded_snapshot["entities"]), 4, "Encoded ticks must preserve snapshot entities")
	TEST_ASSERT(!decoded_snapshot["truncated"], "Encoded snapshots must preserve a false truncation flag")

	controller.test_eye_visible_turfs = list(camera_turf)
	controller.hidden_camera_turf = camera_turf
	TEST_ASSERT_NULL(controller.build_tick_camera(), "Ticks must fail closed when the current eye turf is not camera-visible")
	TEST_ASSERT_NULL(controller.build_tick_snapshot(), "No snapshot may include entities without camera coverage")
	controller.hidden_camera_turf = null
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	ai.forceMove(card)
	TEST_ASSERT_NULL(controller.build_tick_camera(), "Carded AIs must not expose stale camera locations")
	TEST_ASSERT_NULL(controller.build_tick_snapshot(), "Carded AIs must not expose stale camera entities")
	ai.forceMove(camera_turf)
	ai.set_test_shunted(TRUE)
	TEST_ASSERT_NULL(controller.build_tick_camera(), "Shunted AIs must not expose stale camera locations")
	TEST_ASSERT_NULL(controller.build_tick_snapshot(), "Shunted AIs must not expose stale camera entities")
	ai.set_test_shunted(FALSE)
	controller.reset_complete = TRUE
	TEST_ASSERT(controller.can_send_tick(), "An available camera should permit ticks after reset")
	for(var/restoration_state in list(POWER_RESTORATION_START, POWER_RESTORATION_SEARCH_APC, POWER_RESTORATION_APC_FOUND))
		ai.setAiRestorePowerRoutine(restoration_state)
		TEST_ASSERT(!controller.can_send_tick(), "Power restoration must prevent camera ticks")
		TEST_ASSERT_NULL(controller.build_tick_camera(), "Power restoration must not expose camera locations")
		TEST_ASSERT_NULL(controller.build_tick_snapshot(), "Power restoration must not expose camera entities")
	ai.setAiRestorePowerRoutine(POWER_RESTORATION_OFF)
	TEST_ASSERT(controller.can_send_tick(), "Restored power should permit camera ticks again")
	TEST_ASSERT_NOTNULL(controller.build_tick_camera(), "Restored power should permit camera metadata again")
	TEST_ASSERT_NOTNULL(controller.build_tick_snapshot(), "Restored power should permit camera snapshots again")

/datum/unit_test/ai_agent_snapshot_alarm_display

/datum/unit_test/ai_agent_snapshot_alarm_display/Run()
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	var/obj/machinery/airalarm/air_alarm = allocate(/obj/machinery/airalarm, run_loc_floor_bottom_left)
	var/obj/machinery/firealarm/fire_alarm = allocate(/obj/machinery/firealarm, run_loc_floor_bottom_left)
	air_alarm.machine_stat = 0
	air_alarm.panel_open = FALSE
	air_alarm.shorted = FALSE
	air_alarm.danger_level = AIR_ALARM_ALERT_HAZARD
	air_alarm.area_danger = FALSE
	TEST_ASSERT("atmos" in controller.snapshot_alarm_state(air_alarm), "A displayed air hazard must be reported")
	for(var/unavailable_state in list(NOPOWER, BROKEN))
		air_alarm.machine_stat = unavailable_state
		TEST_ASSERT(!length(controller.snapshot_alarm_state(air_alarm)), "Unpowered or broken air alarms must not report stale hazards")
	air_alarm.machine_stat = 0
	air_alarm.shorted = TRUE
	TEST_ASSERT(!length(controller.snapshot_alarm_state(air_alarm)), "Shorted air alarms must not report stale hazards")
	air_alarm.shorted = FALSE
	air_alarm.panel_open = TRUE
	TEST_ASSERT(!length(controller.snapshot_alarm_state(air_alarm)), "Open air alarm panels must hide hazard warnings")
	air_alarm.panel_open = FALSE
	air_alarm.danger_level = AIR_ALARM_ALERT_WARNING
	TEST_ASSERT("atmos" in controller.snapshot_alarm_state(air_alarm), "A displayed air warning must be reported")
	air_alarm.danger_level = AIR_ALARM_ALERT_NONE
	air_alarm.area_danger = TRUE
	TEST_ASSERT("atmos" in controller.snapshot_alarm_state(air_alarm), "A displayed area warning must be reported")
	air_alarm.area_danger = FALSE
	TEST_ASSERT(!length(controller.snapshot_alarm_state(air_alarm)), "Safe air alarms must not report warnings")

	var/area/fire_area = fire_alarm.my_area
	var/original_fire = fire_area.fire
	fire_area.fire = TRUE
	fire_alarm.machine_stat = 0
	fire_alarm.panel_open = FALSE
	var/list/active_fire = controller.snapshot_alarm_state(fire_alarm)
	fire_alarm.machine_stat = NOPOWER
	var/list/unpowered_fire = controller.snapshot_alarm_state(fire_alarm)
	fire_alarm.machine_stat = 0
	fire_alarm.panel_open = TRUE
	var/list/open_panel_fire = controller.snapshot_alarm_state(fire_alarm)
	fire_alarm.panel_open = FALSE
	fire_alarm.obj_flags |= EMAGGED
	var/list/emagged_fire = controller.snapshot_alarm_state(fire_alarm)
	fire_alarm.obj_flags &= ~EMAGGED
	var/list/restored_fire = controller.snapshot_alarm_state(fire_alarm)
	fire_area.fire = original_fire
	TEST_ASSERT("fire" in active_fire, "A displayed fire warning must be reported")
	TEST_ASSERT(!length(unpowered_fire), "Unpowered fire alarms must not report warnings")
	TEST_ASSERT(!length(open_panel_fire), "Open fire alarm panels must hide warnings")
	TEST_ASSERT(!length(emagged_fire), "Emagged fire alarm displays must override area fire warnings")
	TEST_ASSERT("fire" in restored_fire, "An available fire alarm must report warnings again")

/datum/unit_test/ai_agent_snapshot_entity_limit

/datum/unit_test/ai_agent_snapshot_entity_limit/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot)
	controller.agent_ai = ai
	var/list/snapshot = list("entities" = list(), "truncated" = FALSE)
	var/list/visible_turfs = list(run_loc_floor_bottom_left)
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, run_loc_floor_bottom_left)
	for(var/index in 1 to 61)
		var/added = controller.append_snapshot_entity(snapshot, airlock, "airlock", list("closed"), ai.eyeobj, visible_turfs)
		if(index <= 60)
			TEST_ASSERT(added, "Entities within the protocol cap must be kept")
		else
			TEST_ASSERT(!added, "The first entity over the cap must stop snapshot generation")
	TEST_ASSERT_EQUAL(length(snapshot["entities"]), 60, "Snapshot size must match the protocol entity limit")
	TEST_ASSERT(snapshot["truncated"], "Snapshots that omit entities must report truncation")

/// Register with the real subsystem without replacing its singleton or leaving config changed.
/datum/ai_agent_test_registration
	var/mob/living/silicon/ai/agent_controlled/previous_agent
	var/datum/config_entry/number/max_events
	var/previous_max_events

/datum/ai_agent_test_registration/New(mob/living/silicon/ai/agent_controlled/ai)
	. = ..()
	previous_agent = SSai_agent.agent_ai
	SSai_agent.agent_ai = ai
	max_events = config.entries_by_type[/datum/config_entry/number/ai_agent_max_events]
	previous_max_events = max_events.config_entry_value

/datum/ai_agent_test_registration/Destroy()
	SSai_agent.agent_ai = previous_agent
	max_events.config_entry_value = previous_max_events
	previous_agent = null
	max_events = null
	return ..()

/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival
	var/list/test_participant_keys = list()

/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival/arrival_participant_key(mob/living/carbon/human/participant)
	return test_participant_keys[REF(participant)]

/obj/docking_port/mobile/arrivals/ai_agent_test
	var/obj/docking_port/stationary/test_dock

/obj/docking_port/mobile/arrivals/ai_agent_test/register()
	return

/obj/docking_port/mobile/arrivals/ai_agent_test/unregister()
	return

/obj/docking_port/mobile/arrivals/ai_agent_test/LateInitialize()
	return

/obj/docking_port/mobile/arrivals/ai_agent_test/get_docked()
	return test_dock

/obj/docking_port/stationary/ai_agent_test/register()
	return

/obj/docking_port/stationary/ai_agent_test/unregister()
	return

/datum/ai_agent_test_arrival_shuttle
	var/obj/docking_port/mobile/arrivals/previous
	var/obj/docking_port/mobile/arrivals/ai_agent_test/shuttle
	var/obj/docking_port/stationary/ai_agent_test/destination

/datum/ai_agent_test_arrival_shuttle/New(turf/location)
	. = ..()
	previous = SSshuttle.arrivals
	shuttle = new(location)
	destination = new(location)
	shuttle.destination = destination
	SSshuttle.arrivals = shuttle

/datum/ai_agent_test_arrival_shuttle/Destroy()
	SSshuttle.arrivals = previous
	qdel(shuttle, force = TRUE)
	qdel(destination, force = TRUE)
	shuttle = null
	destination = null
	previous = null
	return ..()

/// Clears a test mind's allocated job so the mind cannot keep it from being garbage collected.
/datum/ai_agent_test_role_guard
	var/datum/mind/mind

/datum/ai_agent_test_role_guard/New(datum/mind/mind)
	. = ..()
	src.mind = mind

/datum/ai_agent_test_role_guard/Destroy()
	mind.assigned_role = null
	mind = null
	return ..()

/datum/unit_test/ai_agent_latejoin_signals

/datum/unit_test/ai_agent_latejoin_signals/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/datum/ai_agent_test_arrival_shuttle/fixture = allocate(/datum/ai_agent_test_arrival_shuttle, run_loc_floor_bottom_left)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival)
	controller.agent_ai = ai
	controller.round_id = "arrival-signal-test"
	ai.clear_agent_events()
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	crew.mind = allocate(/datum/mind)
	crew.mind.late_joiner = TRUE
	var/datum/job/assistant/job = allocate(/datum/job/assistant)
	crew.mind.assigned_role = job
	allocate(/datum/ai_agent_test_role_guard, crew.mind)
	controller.test_participant_keys[REF(crew)] = "arrival-signal-test-one"
	fixture.shuttle.mode = SHUTTLE_CALL

	controller.on_latejoin_spawn(SSdcs, job, crew)
	controller.on_latejoin_spawn(SSdcs, job, crew)
	TEST_ASSERT_EQUAL(length(controller.pending_arrivals), 1, "Duplicate spawn signals must not create pending arrivals")
	SEND_SIGNAL(crew, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "An in-transit arrival must wait for the shuttle")
	SEND_SIGNAL(fixture.shuttle, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "Movement without reaching the destination must not report an arrival")
	fixture.shuttle.test_dock = fixture.destination
	SEND_SIGNAL(fixture.shuttle, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "The destination movement must release the completed arrival")
	TEST_ASSERT_EQUAL(ai.pending_events[1]["arrival_kind"], "late_join", "A late join must retain its event kind")
	TEST_ASSERT_EQUAL(length(controller.pending_arrivals), 0, "Completed arrivals must release signal listeners")

	controller.test_participant_keys[REF(crew)] = "arrival-signal-test-two"
	fixture.shuttle.test_dock = null
	controller.on_latejoin_spawn(SSdcs, job, crew)
	fixture.shuttle.test_dock = fixture.destination
	SEND_SIGNAL(fixture.shuttle, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Movement before setup must wait for the character")
	SEND_SIGNAL(crew, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "Setup must release an arrival after its shuttle has moved")

	controller.test_participant_keys[REF(crew)] = "arrival-signal-test-three"
	controller.on_latejoin_spawn(SSdcs, job, crew)
	SEND_SIGNAL(crew, COMSIG_MOB_LOGOUT)
	TEST_ASSERT_EQUAL(length(controller.pending_arrivals), 0, "Disconnects must discard pending arrivals")
	SEND_SIGNAL(crew, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "A disconnected participant must not be reported")

	fixture.shuttle.mode = SHUTTLE_IDLE
	controller.test_participant_keys[REF(crew)] = "arrival-signal-test-four"
	controller.on_latejoin_spawn(SSdcs, job, crew)
	SEND_SIGNAL(crew, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 3, "An already docked shuttle must not delay arrival capture")
	controller.on_latejoin_spawn(SSdcs, job, crew)
	TEST_ASSERT_EQUAL(length(controller.pending_arrivals), 0, "Previously captured participants must not be reported twice")
	crew.mind.late_joiner = FALSE
	controller.test_participant_keys[REF(crew)] = "arrival-signal-test-five"
	controller.on_latejoin_spawn(SSdcs, job, crew)
	TEST_ASSERT_EQUAL(length(controller.pending_arrivals), 0, "Non-latejoin spawns must not create pending arrivals")
	crew.mind.late_joiner = TRUE
	controller.on_latejoin_spawn(SSdcs, job, crew)
	controller.test_participant_keys[REF(crew)] = "different-participant"
	SEND_SIGNAL(crew, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 3, "A different participant must not inherit a pending arrival")

	controller.test_participant_keys[REF(crew)] = "arrival-signal-test-six"
	fixture.shuttle.mode = SHUTTLE_CALL
	fixture.shuttle.test_dock = null
	controller.on_latejoin_spawn(SSdcs, job, crew)
	SEND_SIGNAL(crew, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival/recovered = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival)
	recovered.copy_recovery_state(controller)
	recovered.test_participant_keys[REF(crew)] = "arrival-signal-test-six"
	TEST_ASSERT_EQUAL(length(controller.pending_arrivals), 0, "Recovery must transfer pending arrivals from the old subsystem")
	fixture.shuttle.test_dock = fixture.destination
	SEND_SIGNAL(fixture.shuttle, COMSIG_ATOM_AFTER_SHUTTLE_MOVE, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 4, "Pending arrivals must survive subsystem recovery")
	TEST_ASSERT_EQUAL(length(recovered.pending_arrivals), 0, "Recovered arrivals must clean up after delivery")

/datum/unit_test/ai_agent_human_arrivals

/datum/unit_test/ai_agent_human_arrivals/Run()
	var/datum/ai_agent_test_config_guard/guard = allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/ai_agent_test_registration/registration = allocate(/datum/ai_agent_test_registration, ai)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival)
	controller.agent_ai = ai
	controller.round_id = "arrival-test-round"
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	crew.mind = allocate(/datum/mind)
	var/datum/job/assistant/job = allocate(/datum/job/assistant)
	crew.mind.assigned_role = job
	allocate(/datum/ai_agent_test_role_guard, crew.mind)
	crew.real_name = "<b>Arrival Tester</b>"
	controller.test_participant_keys[REF(crew)] = "participant-one"

	TEST_ASSERT(controller.capture_human_arrival(crew, "round_start"), "An authorized first admission must be queued")
	var/list/first = ai.pending_events[1]
	TEST_ASSERT_EQUAL(first["type"], "human_arrival", "Arrival events must use the contract variant")
	TEST_ASSERT_EQUAL(first["arrival_id"], "arrival_1", "Arrival IDs must be round-local and monotonic")
	TEST_ASSERT_EQUAL(first["arrival_kind"], "round_start", "The initial roster must be labeled round_start")
	TEST_ASSERT_EQUAL(first["arrival_name"], "Arrival Tester", "Arrival labels must be sanitized")
	TEST_ASSERT_EQUAL(first["arrival_job"], job.title, "Public job labels must be retained")
	TEST_ASSERT_NULL(first["source"], "Arrival events must not include generic or persistent identities")
	TEST_ASSERT_NULL(first["ref"], "Arrival events must not expose references")
	TEST_ASSERT_NULL(first["text"], "Arrival events must not include generic text")
	TEST_ASSERT(!findtext(json_encode(first), "participant-one"), "Account keys must never be serialized")
	TEST_ASSERT(!controller.capture_human_arrival(crew, "late_join"), "A duplicate admission must not be queued")

	controller.test_participant_keys[REF(crew)] = "participant-two"
	ADD_TRAIT(crew, TRAIT_UNKNOWN_APPEARANCE, TRAIT_GENERIC)
	TEST_ASSERT(!controller.capture_human_arrival(crew, "late_join"), "Concealed arrivals must not be disclosed")
	REMOVE_TRAIT(crew, TRAIT_UNKNOWN_APPEARANCE, TRAIT_GENERIC)
	job.job_flags &= ~JOB_ANNOUNCE_ARRIVAL
	TEST_ASSERT(!controller.capture_human_arrival(crew, "late_join"), "Non-public jobs must not generate arrivals")
	job.job_flags |= JOB_ANNOUNCE_ARRIVAL
	job.job_flags &= ~JOB_CREW_MANIFEST
	TEST_ASSERT(!controller.capture_human_arrival(crew, "round_start"), "Round-start identities must be on the public manifest")
	job.job_flags |= JOB_CREW_MANIFEST
	crew.invisibility = INVISIBILITY_OBSERVER
	TEST_ASSERT(!controller.capture_human_arrival(crew, "late_join"), "Invisible participants must not generate arrivals")
	crew.invisibility = INVISIBILITY_NONE
	controller.test_participant_keys[REF(crew)] = null
	TEST_ASSERT(!controller.capture_human_arrival(crew, "late_join"), "Participants without an active client must not be reported")
	controller.test_participant_keys[REF(crew)] = "participant-two"
	guard.enabled.config_entry_value = FALSE
	TEST_ASSERT(!controller.has_active_agent(), "Disabled integrations must not capture arrivals")
	TEST_ASSERT(!controller.capture_human_arrival(crew, "late_join"), "Disabled integrations must not capture arrivals")
	guard.enabled.config_entry_value = TRUE
	crew.obscured_slots |= HIDEFACE
	TEST_ASSERT(controller.capture_human_arrival(crew, "late_join"), "A distinct public late joiner must be queued")
	TEST_ASSERT_EQUAL(ai.pending_events[2]["arrival_id"], "arrival_2", "Only accepted arrivals consume IDs")
	TEST_ASSERT_EQUAL(ai.pending_events[2]["arrival_kind"], "late_join", "Late joins must retain their kind")
	TEST_ASSERT_NULL(ai.pending_events[2]["arrival_name"], "Concealed display names must be omitted")
	TEST_ASSERT_NULL(ai.pending_events[2]["arrival_job"], "Concealed job labels must be omitted")
	crew.obscured_slots &= ~HIDEFACE

	controller.begin_tick()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	var/list/sent = json_decode(request.body)
	TEST_ASSERT_EQUAL(sent["round_id"], "arrival-test-round", "Arrival ticks must include the round ID")
	TEST_ASSERT_EQUAL(sent["events"][1]["arrival_id"], "arrival_1", "Tick serialization must preserve the first event")
	TEST_ASSERT_EQUAL(sent["events"][2]["arrival_id"], "arrival_2", "Tick serialization must preserve event order")
	request.complete = TRUE
	request._raw_response = "network timeout"
	controller.fire()
	controller.next_request_time = 0
	controller.begin_tick()
	request = controller.in_flight_request
	var/list/retry = json_decode(request.body)
	TEST_ASSERT_EQUAL(json_encode(retry["events"]), json_encode(sent["events"]), "Failed ticks must replay identical arrival payloads")
	QDEL_NULL(controller.in_flight_request)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival/recovered = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick/arrival)
	recovered.copy_recovery_state(controller)
	TEST_ASSERT_EQUAL(recovered.next_arrival_id, 3, "Subsystem recovery must retain the next arrival ID")
	TEST_ASSERT("participant-one" in recovered.arrival_participants, "Subsystem recovery must retain admission deduplication")

	registration.max_events.config_entry_value = 1
	ai.enqueue_agent_event(first)
	ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "text" = "newer"))
	TEST_ASSERT_EQUAL(ai.dropped_events, 1, "Arrival events must count toward the bounded FIFO")
	TEST_ASSERT_EQUAL(ai.pending_events[1]["text"], "newer", "FIFO overflow must discard the oldest arrival")
	controller.on_round_start()
	TEST_ASSERT_EQUAL(controller.next_arrival_id, 1, "A new round must reset arrival IDs")
	TEST_ASSERT_EQUAL(length(controller.arrival_participants), 0, "A new round must clear admission deduplication")

/datum/ai_agent_test_announcement_guard
	var/list/previous_systems
	var/previous_state

/datum/ai_agent_test_announcement_guard/New()
	. = ..()
	previous_systems = GLOB.announcement_systems
	GLOB.announcement_systems = list()
	previous_state = SSticker.current_state
	SSticker.current_state = GAME_STATE_PLAYING

/datum/ai_agent_test_announcement_guard/Destroy()
	GLOB.announcement_systems = previous_systems
	SSticker.current_state = previous_state
	return ..()

/datum/unit_test/ai_agent_arrival_announcement
	var/announcement_count = 0

/datum/unit_test/ai_agent_arrival_announcement/Run()
	var/datum/ai_agent_test_config_guard/guard = allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	allocate(/datum/ai_agent_test_announcement_guard)
	var/obj/machinery/announcement_system/announcer = allocate(/obj/machinery/announcement_system, run_loc_floor_bottom_left)
	announcer.is_operational = TRUE
	RegisterSignal(announcer.radio, COMSIG_RADIO_NEW_MESSAGE, PROC_REF(block_test_announcement))
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	crew.mind = allocate(/datum/mind)
	crew.mind.assigned_role = allocate(/datum/job/assistant)
	allocate(/datum/ai_agent_test_role_guard, crew.mind)

	announce_arrival(crew, JOB_ASSISTANT, announce_to_ghosts = FALSE)
	TEST_ASSERT_EQUAL(announcement_count, 1, "An active agent must not suppress the automatic arrival broadcast")
	guard.enabled.config_entry_value = FALSE
	announce_arrival(crew, JOB_ASSISTANT, announce_to_ghosts = FALSE)
	TEST_ASSERT_EQUAL(announcement_count, 2, "A disabled integration must not affect the automatic announcement")
	guard.enabled.config_entry_value = TRUE
	ai.stat = DEAD
	announce_arrival(crew, JOB_ASSISTANT, announce_to_ghosts = FALSE)
	TEST_ASSERT_EQUAL(announcement_count, 3, "A dead agent must not suppress the automatic announcement")
	ai.stat = 0

/datum/unit_test/ai_agent_arrival_announcement/proc/block_test_announcement(datum/source)
	SIGNAL_HANDLER
	announcement_count++
	return COMPONENT_CANNOT_USE_RADIO

/datum/unit_test/ai_agent_speech_events

/datum/unit_test/ai_agent_speech_events/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human/consistent)
	speaker.job = JOB_CAPTAIN
	speaker.real_name = "Event Tester"
	var/atom/movable/virtualspeaker/radio_speaker = allocate(/atom/movable/virtualspeaker, null, speaker, ai.radio)
	radio_speaker.job = JOB_CAPTAIN
	ai.Hear(radio_speaker, /datum/language/common, "<b>Hello</b>\nAI", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "The clientless AI must capture delivered radio through normal hearing")
	var/list/event = ai.pending_events[1]
	TEST_ASSERT_EQUAL(event["type"], "radio", "Radio events must keep their type")
	TEST_ASSERT_EQUAL(event["channel"], "Common", "Radio frequencies must map to channel names")
	TEST_ASSERT_EQUAL(event["job"], JOB_CAPTAIN, "Radio events must use the visible radio identity")
	TEST_ASSERT_EQUAL(event["text"], "HelloAI", "Event text must strip markup and controls")
	TEST_ASSERT_EQUAL(event["time"], world.time / 10, "Event time must be in seconds")
	TEST_ASSERT_NULL(event["event_id"], "Uncorrelated observations must not receive a guessed event ID")
	var/atom/movable/virtualspeaker/duplicate = allocate(/atom/movable/virtualspeaker, null, speaker, ai.radio)
	ai.Hear(duplicate, /datum/language/common, "<b>Hello</b>\nAI", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Duplicate radio deliveries from the same source must be suppressed")
	ai.relay_speech(speaker, /datum/language/common, "Local speech", null, list())
	ai.relay_speech(speaker, /datum/language/common, "Local speech", null, list())
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "Camera/holopad relays must be captured once")
	event = ai.pending_events[2]
	TEST_ASSERT_EQUAL(event["type"], "speech", "Local relays must not be mistaken for radio")
	TEST_ASSERT_NULL(event["channel"], "Local speech must not invent a channel")
	var/atom/movable/virtualspeaker/self_speaker = allocate(/atom/movable/virtualspeaker, null, ai, ai.radio)
	ai.Hear(self_speaker, /datum/language/common, "Own radio", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "The AI must not react to its own radio speech")
	var/obj/machinery/holopad/pad = allocate(/obj/machinery/holopad, run_loc_floor_bottom_left)
	var/obj/effect/overlay/holo_pad_hologram/hologram = allocate(/obj/effect/overlay/holo_pad_hologram, run_loc_floor_bottom_left)
	ai.current = pad
	pad.masters = list()
	pad.masters[ai] = hologram
	pad.holorays = list()
	ai.relay_speech(hologram, /datum/language/common, "Own holopad speech", null, list())
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "The AI must not capture speech from its own active holopad projection")

	ADD_TRAIT(speaker, TRAIT_UNKNOWN_VOICE, TRAIT_GENERIC)
	ai.Hear(
		radio_speaker,
		/datum/language/common,
		"Concealed voice",
		FREQ_COMMON,
		null,
		null,
		list(),
		list("ai_agent_event_id" = "e100"),
		INFINITY,
	)
	REMOVE_TRAIT(speaker, TRAIT_UNKNOWN_VOICE, TRAIT_GENERIC)
	event = ai.pending_events[3]
	TEST_ASSERT_EQUAL(event["source"], "Unknown", "A virtualspeaker must not reveal a concealed original voice")
	TEST_ASSERT_NULL(event["job"], "Concealed voices must not reveal jobs")
	TEST_ASSERT_NULL(event["ref"], "Concealed voices must not reveal their source ref")
	TEST_ASSERT_EQUAL(event["event_id"], "e100", "Correlation IDs must not reveal concealed speaker identity")
	var/obj/item/radio/anonymous_radio = allocate(/obj/item/radio)
	anonymous_radio.anonymize = TRUE
	var/atom/movable/virtualspeaker/anonymous = allocate(/atom/movable/virtualspeaker, null, speaker, anonymous_radio)
	ai.Hear(anonymous, /datum/language/common, "Anonymous radio", FREQ_COMMON, null, null, list(), list(), INFINITY)
	event = ai.pending_events[4]
	TEST_ASSERT_EQUAL(event["source"], "Unknown", "Anonymized radios must retain their anonymity")
	TEST_ASSERT_NULL(event["job"], "Anonymized radios must not reveal the underlying job")
	ai.Hear(radio_speaker, /datum/language/common, repeat_string(500, "&"), FREQ_COMMON, null, null, list(), list(), INFINITY)
	event = ai.pending_events[5]
	TEST_ASSERT_EQUAL(length_char(event["text"]), 500, "Sanitization must not expand text beyond the protocol limit")
	ai.Hear(radio_speaker, null, "Untranslated secret", FREQ_COMMON, null, null, list(), list(), INFINITY)
	event = ai.pending_events[6]
	TEST_ASSERT_EQUAL(event["text"], "makes a strange sound.", "Radio capture must use translated rather than raw language")
	ai.relay_speech(speaker, null, "Relayed untranslated secret", null, list())
	event = ai.pending_events[7]
	TEST_ASSERT_EQUAL(event["text"], "makes a strange sound.", "Relayed capture must also use the translated language")
	ai.Hear(radio_speaker, /datum/language/common, "Custom channel", FREQ_COMMON, "Custom Common", null, list(), list(), INFINITY)
	event = ai.pending_events[8]
	TEST_ASSERT_EQUAL(event["channel"], "Custom Common", "Explicit channel labels must take precedence over standard names")

	var/mob/living/basic/parrot/poly/poly = allocate(/mob/living/basic/parrot/poly, run_loc_floor_bottom_left)
	var/atom/movable/virtualspeaker/poly_radio_speaker = allocate(/atom/movable/virtualspeaker, null, poly, poly.ears)
	ai.Hear(poly_radio_speaker, /datum/language/common, "Poly wanna cracker!", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 8, "Radio speech from the actual Poly mob must not enter agent perception")
	ai.relay_speech(poly, /datum/language/common, "Poly wanna cracker!", null, list())
	TEST_ASSERT_EQUAL(length(ai.pending_events), 8, "Local relays from the actual Poly mob must not enter agent perception")
	ADD_TRAIT(poly, TRAIT_UNKNOWN_VOICE, TRAIT_GENERIC)
	ai.Hear(poly_radio_speaker, /datum/language/common, "Concealed Poly", FREQ_COMMON, null, null, list(), list(), INFINITY)
	REMOVE_TRAIT(poly, TRAIT_UNKNOWN_VOICE, TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 8, "Concealed Poly radio speech must still be filtered by source identity")

	var/mob/living/carbon/human/consistent/poly_named_crew = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	poly_named_crew.name = "Poly"
	poly_named_crew.real_name = "Poly"
	ai.relay_speech(poly_named_crew, /datum/language/common, "I found a cracker.", null, list())
	TEST_ASSERT_EQUAL(length(ai.pending_events), 9, "Ordinary crew must not be filtered by a matching display name")
	ai.relay_speech(speaker, /datum/language/common, "Poly wants a cracker.", null, list())
	TEST_ASSERT_EQUAL(length(ai.pending_events), 10, "Ordinary crew speech mentioning Poly must remain in agent perception")

	var/list/first_seen = ai.speech_seen[1]
	first_seen["time"] = world.time - 10 SECONDS
	ai.Hear(duplicate, /datum/language/common, "<b>Hello</b>\nAI", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 10, "The same radio message must remain suppressed within the dedupe window")
	first_seen["time"] = world.time - (15 SECONDS + 1)
	ai.Hear(duplicate, /datum/language/common, "<b>Hello</b>\nAI", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 11, "The same message must be eligible again after the dedupe window")
	var/mob/living/carbon/human/consistent/second_speaker = allocate(/mob/living/carbon/human/consistent)
	var/atom/movable/virtualspeaker/second_radio_speaker = allocate(/atom/movable/virtualspeaker, null, second_speaker, ai.radio)
	ai.Hear(second_radio_speaker, /datum/language/common, "<b>Hello</b>\nAI", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 12, "Identical radio text from a different speaker must remain eligible")
	ai.Hear(radio_speaker, /datum/language/common, "<b>Hello</b>\nAI", FREQ_COMMAND, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 13, "Identical speech on a different radio channel must remain eligible")
	var/mob/living/carbon/human/consistent/local_radio_speaker = allocate(/mob/living/carbon/human/consistent)
	var/atom/movable/virtualspeaker/local_radio_virtual = allocate(/atom/movable/virtualspeaker, null, local_radio_speaker, ai.radio)
	ai.Hear(local_radio_speaker, /datum/language/common, "Same local-radio text", null, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 14, "Local speech must be captured before a separate radio-path observation")
	ai.Hear(local_radio_virtual, /datum/language/common, "Same local-radio text", FREQ_COMMON, null, null, list(), list(), INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 15, "Local and radio observations are not correlated by the current heuristic")
	var/list/first_utterance_mods = list("ai_agent_event_id" = "e101")
	ai.Hear(radio_speaker, /datum/language/common, "Same text", FREQ_COMMON, null, null, list(), first_utterance_mods, INFINITY)
	event = ai.pending_events[16]
	TEST_ASSERT_EQUAL(event["event_id"], "e101", "Speech events must preserve known utterance IDs")
	var/atom/movable/virtualspeaker/repeated_utterance = allocate(/atom/movable/virtualspeaker, null, speaker, ai.radio)
	ai.Hear(repeated_utterance, /datum/language/common, "Same text", FREQ_COMMON, null, null, list(), first_utterance_mods, INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 16, "Repeated delivery of the same identified utterance must be deduplicated")
	for(var/list/identified_seen as anything in ai.speech_seen)
		identified_seen["time"] = world.time - (15 SECONDS + 1)
	ai.Hear(repeated_utterance, /datum/language/common, "Same text", FREQ_COMMON, null, null, list(), first_utterance_mods, INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 17, "Expired utterance IDs must be eligible after the bounded dedupe window")
	var/list/second_utterance_mods = list("ai_agent_event_id" = "e102")
	ai.Hear(radio_speaker, /datum/language/common, "Same text", FREQ_COMMAND, null, null, list(), second_utterance_mods, INFINITY)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 18, "Independent identical utterances with distinct IDs must be preserved")
	TEST_ASSERT_EQUAL(ai.pending_events[18]["event_id"], "e102", "Independent utterance IDs must reach the event")
	TEST_ASSERT_EQUAL(ai.pending_events[18]["channel"], "Command", "Independent radio channels must retain their own event")

/obj/item/radio/ai_agent_event_id_test
	var/captured_event_id
	var/list/captured_mods

/obj/item/radio/ai_agent_event_id_test/talk_into(atom/movable/talking_movable, message, channel, list/spans, datum/language/language, list/message_mods)
	captured_event_id = message_mods?["ai_agent_event_id"]
	captured_mods = message_mods?.Copy()
	return TRUE

/datum/ai_agent_test_controller_speech_guard
	var/datum/config_entry/flag/hear_controller
	var/old_value

/datum/ai_agent_test_controller_speech_guard/New()
	. = ..()
	hear_controller = config.entries_by_type[/datum/config_entry/flag/ai_agent_hear_controller_speech]
	old_value = hear_controller.config_entry_value
	hear_controller.config_entry_value = FALSE

/datum/ai_agent_test_controller_speech_guard/Destroy()
	hear_controller.config_entry_value = old_value
	return ..()

/obj/ai_agent_controller_speech_test
	var/list/captured_mods

/obj/ai_agent_controller_speech_test/send_speech(message, range, obj/source, bubble_type, list/spans, datum/language/message_language, list/message_mods, forced, tts_message, list/tts_filter)
	captured_mods = message_mods.Copy()

/obj/effect/overlay/holo_pad_hologram/ai_agent_controller_speech_test
	var/list/captured_mods

/obj/effect/overlay/holo_pad_hologram/ai_agent_controller_speech_test/send_speech(message, range, obj/source, bubble_type, list/spans, datum/language/message_language, list/message_mods, forced, tts_message, list/tts_filter)
	captured_mods = message_mods.Copy()

/datum/holocall/ai_agent_controller_speech_test/New()
	dialed_holopads = list()

/datum/unit_test/ai_agent_controller_speech
	var/list/heard_mods
	var/heard_count = 0

/datum/unit_test/ai_agent_controller_speech/proc/on_test_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	heard_count++
	var/list/message_mods = hearing_args[HEARING_MESSAGE_MODE]
	heard_mods = message_mods.Copy()

/datum/unit_test/ai_agent_controller_speech/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/ai_agent_test_controller_speech_guard/guard = allocate(/datum/ai_agent_test_controller_speech_guard)
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/listener = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	listener.mock_client = new /datum/client_interface()
	RegisterSignal(listener, COMSIG_MOVABLE_HEAR, PROC_REF(on_test_hear))
	var/list/reused_mods = list()
	speaker.say("Controller speech", language = /datum/language/common, forced = "AI Controller", message_mods = reused_mods)
	TEST_ASSERT_EQUAL(heard_count, 1, "Controller speech must still reach a normal human listener")
	TEST_ASSERT(heard_mods["ai_agent_controller_speech"], "Living speech must carry its controller origin")
	var/list/controller_mods = heard_mods.Copy()
	speaker.say("Other forced speech", language = /datum/language/common, forced = "hulk", message_mods = reused_mods)
	TEST_ASSERT_EQUAL(heard_count, 2, "Other forced speech must still reach normal listeners")
	TEST_ASSERT_NULL(heard_mods["ai_agent_controller_speech"], "A reused modifier list must not retain controller origin")
	var/list/other_forced_mods = heard_mods.Copy()
	speaker.say("FORCED by AI Controller", language = /datum/language/common, message_mods = reused_mods)
	TEST_ASSERT_EQUAL(heard_count, 3, "Ordinary speech must still reach normal listeners")
	TEST_ASSERT_NULL(heard_mods["ai_agent_controller_speech"], "Ordinary speech must not be marked as controller speech")
	var/list/ordinary_mods = heard_mods.Copy()
	speaker.say("Lowercase controller", language = /datum/language/common, forced = "ai controller", message_mods = reused_mods)
	TEST_ASSERT(heard_mods["ai_agent_controller_speech"], "Existing controller case variants must be recognized")
	controller_mods["ai_agent_event_id"] = "test-controller-radio"
	var/list/relay_mods = controller_mods.Copy()
	relay_mods["ai_agent_event_id"] = "test-controller-relay"

	var/obj/ai_agent_controller_speech_test/object_speaker = allocate(/obj/ai_agent_controller_speech_test, run_loc_floor_bottom_left)
	object_speaker.say("Object speech", forced = "AI Controller", message_mods = reused_mods)
	TEST_ASSERT(object_speaker.captured_mods["ai_agent_controller_speech"], "Movable speech must carry its controller origin")
	object_speaker.say("Object normal speech", message_mods = controller_mods)
	TEST_ASSERT_NULL(object_speaker.captured_mods["ai_agent_controller_speech"], "Movable speech must clear stale origin metadata")

	var/obj/item/mod/control/mod = allocate(/obj/item/mod/control, run_loc_floor_bottom_left)
	mod.wearer = speaker
	mod.mod_link.visual = object_speaker
	mod.Hear(speaker, /datum/language/common, "MODlink speech", null, null, null, list(), controller_mods, 0)
	TEST_ASSERT(object_speaker.captured_mods["ai_agent_controller_speech"], "MODlink forwarding must preserve controller origin")
	TEST_ASSERT_EQUAL(object_speaker.captured_mods["ai_agent_event_id"], controller_mods["ai_agent_event_id"], "MODlink forwarding must preserve the utterance ID")
	TEST_ASSERT_NULL(object_speaker.captured_mods["ai_agent_speech_relay"], "Relay bookkeeping must not escape into forwarded metadata")
	mod.mod_link.visual = null
	mod.wearer = null

	var/obj/item/clothing/neck/link_scryer/scryer = allocate(/obj/item/clothing/neck/link_scryer, speaker)
	scryer.mod_link.visual = object_speaker
	object_speaker.captured_mods = null
	scryer.Hear(speaker, /datum/language/common, "Scryer speech", null, null, null, list(), controller_mods, 0)
	TEST_ASSERT(object_speaker.captured_mods["ai_agent_controller_speech"], "Scryer forwarding must preserve controller origin")
	TEST_ASSERT_EQUAL(object_speaker.captured_mods["ai_agent_event_id"], controller_mods["ai_agent_event_id"], "Scryer forwarding must preserve the utterance ID")
	scryer.mod_link.visual = null

	var/obj/machinery/holopad/pad = allocate(/obj/machinery/holopad, run_loc_floor_bottom_left)
	var/datum/holocall/ai_agent_controller_speech_test/holo_call = allocate(/datum/holocall/ai_agent_controller_speech_test)
	var/obj/effect/overlay/holo_pad_hologram/ai_agent_controller_speech_test/hologram = allocate(/obj/effect/overlay/holo_pad_hologram/ai_agent_controller_speech_test, run_loc_floor_bottom_left)
	holo_call.user = speaker
	holo_call.hologram = hologram
	pad.outgoing_call = holo_call
	pad.Hear(speaker, /datum/language/common, "Holocall speech", null, null, null, list(), controller_mods, 0)
	TEST_ASSERT(hologram.captured_mods["ai_agent_controller_speech"], "Holocall forwarding must preserve controller origin")
	TEST_ASSERT_EQUAL(hologram.captured_mods["ai_agent_event_id"], controller_mods["ai_agent_event_id"], "Holocall forwarding must preserve the utterance ID")
	var/list/holocall_mods = hologram.captured_mods.Copy()
	holocall_mods["ai_agent_event_id"] = "test-controller-holocall"
	hologram.say_relay("Ordinary relay", language = /datum/language/common, message_mods = ordinary_mods)
	TEST_ASSERT_NULL(hologram.captured_mods["ai_agent_controller_speech"], "Ordinary forwarded speech must remain unmarked")
	pad.outgoing_call = null
	holo_call.hologram = null

	var/obj/item/radio/ai_agent_event_id_test/microphone = allocate(/obj/item/radio/ai_agent_event_id_test, run_loc_floor_bottom_left)
	microphone.set_broadcasting(TRUE)
	microphone.Hear(speaker, /datum/language/common, "Controller speech", null, null, null, list(), controller_mods, 0)
	TEST_ASSERT(microphone.captured_mods["ai_agent_controller_speech"], "Radio microphone forwarding must preserve controller origin")

	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/atom/movable/virtualspeaker/radio_speaker = allocate(/atom/movable/virtualspeaker, null, speaker, ai.radio)
	ai.Hear(radio_speaker, /datum/language/common, "Controller radio", FREQ_COMMON, null, null, list(), microphone.captured_mods, INFINITY)
	ai.relay_speech(speaker, /datum/language/common, "Controller relay", null, list(), relay_mods)
	ai.relay_speech(hologram, /datum/language/common, "Holocall speech", null, list(), holocall_mods)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "Controller radio, local relay and holocall speech must be excluded")
	ai.relay_speech(speaker, /datum/language/common, "FORCED by AI Controller", null, list(), ordinary_mods)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Ordinary speech must remain eligible even if its text resembles a log annotation")
	ai.relay_speech(speaker, /datum/language/common, "Other forced relay", null, list(), other_forced_mods)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "Other forced speech must remain eligible")
	guard.hear_controller.config_entry_value = TRUE
	ai.Hear(radio_speaker, /datum/language/common, "Allowed controller radio", FREQ_COMMON, null, null, list(), microphone.captured_mods, INFINITY)
	ai.relay_speech(speaker, /datum/language/common, "Allowed controller relay", null, list(), relay_mods)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 4, "The opt-out must restore controller speech on both paths")
	var/mob/living/basic/parrot/poly/poly = allocate(/mob/living/basic/parrot/poly, run_loc_floor_bottom_left)
	var/list/poly_mods = controller_mods.Copy()
	poly_mods["ai_agent_event_id"] = "test-controller-poly"
	ai.relay_speech(poly, /datum/language/common, "Poly speech", null, list(), poly_mods)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 4, "Allowing controller speech must not disable the Poly filter")

/datum/unit_test/ai_agent_event_id_propagation

/datum/unit_test/ai_agent_event_id_propagation/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	controller.round_id = "speech-event-test"
	controller.round_generation = 1
	controller.next_speech_event_id = 1
	var/list/first_mods = list()
	var/first_id = controller.ensure_agent_speech_event_id(first_mods, force_new = TRUE)
	TEST_ASSERT_EQUAL(first_id, "e1", "Event IDs must be opaque, bounded round-local counters")
	TEST_ASSERT_EQUAL(controller.ensure_agent_speech_event_id(first_mods), first_id, "A fanout must reuse its origin ID")
	var/list/second_mods = list()
	var/second_id = controller.ensure_agent_speech_event_id(second_mods, force_new = TRUE)
	TEST_ASSERT(second_id != first_id, "Independent utterances must receive distinct IDs")
	var/datum/controller/subsystem/ai_agent/test_reset/recovered = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	recovered.copy_recovery_state(controller)
	var/list/recovered_mods = list()
	var/recovered_id = recovered.ensure_agent_speech_event_id(recovered_mods, force_new = TRUE)
	TEST_ASSERT_EQUAL(recovered_id, "e3", "Subsystem recovery must preserve the speech event sequence")
	recovered.round_id = "next-speech-event-round"
	recovered.next_speech_event_id = 1
	var/list/new_round_mods = list()
	var/new_round_id = recovered.ensure_agent_speech_event_id(new_round_mods, force_new = TRUE)
	TEST_ASSERT_EQUAL(new_round_id, first_id, "A new round can safely restart its local event ID namespace")

	var/obj/item/radio/ai_agent_event_id_test/microphone = allocate(/obj/item/radio/ai_agent_event_id_test, run_loc_floor_bottom_left)
	microphone.set_broadcasting(TRUE)
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	microphone.Hear(speaker, /datum/language/common, "Radio test", null, null, null, list(), first_mods, 0)
	TEST_ASSERT_EQUAL(microphone.captured_event_id, first_id, "Radio microphone filtering must preserve the utterance ID")

	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	ai.relay_speech(speaker, /datum/language/common, "Local test", null, list(), first_mods)
	TEST_ASSERT_EQUAL(ai.pending_events[1]["event_id"], first_id, "Local relay capture must retain the origin ID")

/datum/unit_test/ai_agent_vocal_signal_copy

/datum/unit_test/ai_agent_vocal_signal_copy/Run()
	var/obj/item/radio/radio = allocate(/obj/item/radio)
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent)
	var/atom/movable/virtualspeaker/virtual_speaker = allocate(/atom/movable/virtualspeaker, null, speaker, radio)
	var/list/mods = list("ai_agent_event_id" = "e1")
	var/datum/signal/subspace/vocal/original = new(radio, FREQ_COMMON, virtual_speaker, /datum/language/common, "fixture", list(), mods)
	original.data["ai_agent_event_id"] = "e1"
	var/datum/signal/subspace/vocal/copied = original.copy()
	TEST_ASSERT_EQUAL(copied.data["ai_agent_event_id"], "e1", "Vocal signal copies must retain top-level data fields")
	TEST_ASSERT_EQUAL(copied.data["mods"]["ai_agent_event_id"], "e1", "Vocal signal copies must retain message modifier fields")
	TEST_ASSERT_EQUAL(copied.data["message"], "fixture", "Signal metadata must not change the message payload")

/datum/unit_test/ai_agent_speech_gates

/datum/unit_test/ai_agent_speech_gates/Run()
	var/datum/ai_agent_test_config_guard/guard = allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human/consistent)
	guard.enabled.config_entry_value = FALSE
	ai.relay_speech(speaker, /datum/language/common, "Disabled", null, list())
	guard.enabled.config_entry_value = TRUE
	SSai_agent.agent_ai = null
	ai.relay_speech(speaker, /datum/language/common, "Unregistered", null, list())
	SSai_agent.agent_ai = ai
	ai.stat = DEAD
	ai.relay_speech(speaker, /datum/language/common, "Dead", null, list())
	ai.stat = 0
	ADD_TRAIT(ai, TRAIT_DEAF, TRAIT_GENERIC)
	ai.Hear(speaker, /datum/language/common, "Deaf", null, null, null, list(), list(), INFINITY)
	REMOVE_TRAIT(ai, TRAIT_DEAF, TRAIT_GENERIC)
	ai.Hear(speaker, /datum/language/common, "Emote", null, null, null, list(), list(MODE_CUSTOM_SAY_ERASE_INPUT = TRUE), INFINITY)
	ai.relay_speech(speaker, /datum/language/common, "Relayed emote", null, list(), list(MODE_CUSTOM_SAY_ERASE_INPUT = TRUE))
	ai.become_blind(TRAIT_GENERIC)
	ADD_TRAIT(speaker, TRAIT_SIGN_LANG, TRAIT_GENERIC)
	ai.relay_speech(speaker, /datum/language/common, "Unseen signing", null, list())
	REMOVE_TRAIT(speaker, TRAIT_SIGN_LANG, TRAIT_GENERIC)
	ai.cure_blind(TRAIT_GENERIC)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "Disabled, unregistered, dead, deaf and emote paths must not leak speech")
	ai.Hear(speaker, /datum/language/common, "Whisper", null, null, null, list(), list(), -100)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "Normal hearing distance filters must still reject inaudible speech")

/datum/unit_test/ai_agent_law_events

/datum/unit_test/ai_agent_law_events/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/datum/controller/subsystem/ai_agent/test_reset/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset)
	controller.agent_ai = ai
	ai.observe_agent_laws()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "Initial laws must not generate a false change event")
	ai.laws.add_supplied_law("Event test law.")
	ai.announce_law_change(FALSE)
	ai.laws.remove_supplied_law("Event test law.")
	ai.announce_law_change(FALSE)
	ai.announce_law_change(FALSE)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "Rapid additions/removals must be ordered without duplicate announcements")
	ai.laws.inherent = reverse_range(ai.laws.inherent)
	controller.fire()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 3, "Polling must detect direct reordering without an announcement")
	ai.laws.zeroth = "Direct admin change."
	controller.fire()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 4, "Polling must detect direct zeroth-law edits")
	ai.replace_law_set(/datum/ai_laws/default/asimov)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 5, "Lawset replacement must generate a change event")
	var/obj/machinery/ai_law_rack/base/core/rack = allocate(/obj/machinery/ai_law_rack/base/core)
	rack.combined_lawset.inherent = list("Rack test law." = FALSE)
	rack.apply_lawset(ai, announce = FALSE)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 6, "Unannounced rack application must be observed through the rack signal")
	ai.observe_agent_laws()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 6, "Repeated observation of unchanged laws must be a no-op")
	for(var/list/event as anything in ai.pending_events)
		TEST_ASSERT_EQUAL(event["type"], "law_change", "Law changes must not be serialized as crew speech")
		TEST_ASSERT(!findtext(event["text"], "Rack test law."), "Events must not replace authoritative laws with law text")
	var/list/current_laws = controller.serialize_laws(ai.laws)
	TEST_ASSERT_EQUAL(current_laws[1]["text"], "Rack test law.", "Full current laws must remain independently serializable")

/datum/unit_test/ai_agent_event_delivery

/datum/unit_test/ai_agent_event_delivery/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	var/datum/ai_agent_test_registration/registration = allocate(/datum/ai_agent_test_registration, ai)
	registration.max_events.config_entry_value = 2
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	for(var/text in list("A", "B", "C"))
		ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "text" = text, "event_id" = "e[text]"))
	controller.fire()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	var/list/sent = json_decode(request.body)
	TEST_ASSERT_EQUAL(sent["events"][1]["text"], "B", "Overflow must discard the oldest event")
	TEST_ASSERT_EQUAL(sent["events"][1]["event_id"], "eB", "Event IDs must remain attached to FIFO observations")
	TEST_ASSERT_EQUAL(sent["dropped_events"], 1, "Overflow must be reported to the agent")
	TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "The in-flight batch must be separate from new arrivals")
	for(var/text in list("D", "E", "F"))
		ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "text" = text, "event_id" = "e[text]"))
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/recovered = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	recovered.copy_recovery_state(controller)
	recovered.test_payload = controller.test_payload
	controller.in_flight_request = null
	controller = recovered
	TEST_ASSERT_EQUAL(length(controller.in_flight_events), 2, "Subsystem recovery must retain the in-flight event batch")
	request.complete = TRUE
	request._raw_response = json_encode(list("status_code" = 503, "body" = "unavailable", "headers" = list()))
	controller.fire()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 2, "Restored failures must respect the queue cap")
	TEST_ASSERT_EQUAL(ai.pending_events[1]["text"], "E", "Failed older events must not displace newer arrivals under the cap")
	TEST_ASSERT_EQUAL(ai.dropped_events, 4, "Drop accounting must include sent, new-arrival and retry overflow")
	controller.next_request_time = 0
	controller.fire()
	request = controller.in_flight_request
	sent = json_decode(request.body)
	TEST_ASSERT_EQUAL(sent["dropped_events"], 4, "Retries must carry unacknowledged drop counts")
	TEST_ASSERT_EQUAL(sent["events"][1]["event_id"], "eE", "Queued events must retain their original event IDs")
	ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "text" = "G"))
	var/obj/item/aicard/card = allocate(/obj/item/aicard)
	ai.forceMove(card)
	request.complete = TRUE
	request._raw_response = json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":2,\"actions\":\[]}", "headers" = list()))
	controller.fire()
	ai.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Acknowledgement must preserve events received during the request")
	TEST_ASSERT_EQUAL(ai.pending_events[1]["text"], "G", "A successful response must retire only its own batch")
	TEST_ASSERT_EQUAL(ai.dropped_events, 0, "Acknowledged drop counts must not be reported again")
	controller.next_request_time = 0
	controller.fire()
	request = controller.in_flight_request
	controller.on_round_start()
	ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "text" = "New round"))
	request.complete = TRUE
	request._raw_response = "network timeout"
	controller.next_request_time = world.time + 10
	controller.fire()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Stale responses must not restore a previous round's events")
	TEST_ASSERT_EQUAL(ai.pending_events[1]["text"], "New round", "New-round events must survive an old response")

/datum/unit_test/ai_agent_event_failed_delivery

/datum/unit_test/ai_agent_event_failed_delivery/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "text" = "Keep until acknowledged", "event_id" = "retry1"))
	ai.dropped_events = 2
	controller.refuse_start = TRUE
	controller.fire()
	TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Request startup failure must leave events pending")
	TEST_ASSERT_EQUAL(ai.dropped_events, 2, "Request startup failure must retain drop accounting")
	controller.refuse_start = FALSE
	var/list/responses = list(
		"network timeout",
		json_encode(list("status_code" = 200, "body" = "not JSON", "headers" = list())),
		json_encode(list("status_code" = 200, "body" = "{\"version\":1,\"tick_id\":999,\"actions\":\[]}", "headers" = list())),
	)
	for(var/response in responses)
		controller.next_request_time = 0
		controller.fire()
		var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
		TEST_ASSERT_EQUAL(length(ai.pending_events), 0, "Retry must move its batch out of the pending queue")
		var/list/request_payload = json_decode(request.body)
		TEST_ASSERT_EQUAL(request_payload["events"][1]["event_id"], "retry1", "Retried events must retain their original ID")
		request.complete = TRUE
		request._raw_response = response
		controller.fire()
		TEST_ASSERT_EQUAL(length(ai.pending_events), 1, "Timeout, malformed and uncorrelated responses must restore events")
		TEST_ASSERT_EQUAL(ai.pending_events[1]["event_id"], "retry1", "Restoration must retain the event ID")
		TEST_ASSERT_EQUAL(ai.dropped_events, 2, "Failed delivery must not lose or duplicate drop accounting")
		TEST_ASSERT(controller.next_request_time > world.time, "Failed event delivery must respect backoff")

/datum/unit_test/ai_agent_event_body_budget

/datum/unit_test/ai_agent_event_body_budget/Run()
	allocate(/datum/ai_agent_test_config_guard)
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, run_loc_floor_bottom_left, null, /datum/ai_laws/default/asimov)
	allocate(/datum/ai_agent_test_registration, ai)
	var/datum/controller/subsystem/ai_agent/test_reset/test_tick/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/test_tick)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.test_payload = list("padding" = repeat_string(60000, "x"), "laws" = list(), "status" = list(), "camera" = list(), "snapshot" = list("entities" = list(), "truncated" = FALSE))
	for(var/index in 1 to 30)
		ai.enqueue_agent_event(list("type" = "speech", "time" = world.time / 10, "source" = "[index]", "text" = repeat_string(500, "\"")))
	controller.fire()
	var/datum/http_request/ai_agent/test_reset/request = controller.in_flight_request
	TEST_ASSERT_NOTNULL(request, "An event-heavy tick must shrink instead of blocking all ticks")
	TEST_ASSERT(length(request.body) <= 65536, "Encoded JSON must fit the actual protocol byte budget")
	var/list/sent = json_decode(request.body)
	var/list/events = sent["events"]
	TEST_ASSERT(length(events) > 0 && length(events) < 30, "Only events that fit should be retained")
	TEST_ASSERT_EQUAL(sent["dropped_events"], 30 - length(events), "Byte-budget drops must be reported exactly")
	TEST_ASSERT_EQUAL(events[length(events)]["source"], "30", "Byte-budget trimming must preserve the newest events")
	QDEL_NULL(controller.in_flight_request)
