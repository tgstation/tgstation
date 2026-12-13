/// An external runner coordinates this test through files in data/ai_agent_smoke.
/datum/unit_test/ai_agent_smoke
	test_flags = UNIT_TEST_MAP_TEST
	priority = TEST_PRE
	var/radio_replies = 0
	var/agent_speech = 0
	var/list/original_telecomms

/datum/unit_test/ai_agent_smoke/Destroy()
	if(original_telecomms)
		GLOB.telecomm_machines = original_telecomms
	if(world.GetConfig("env", "AI_AGENT_SMOKE") == "1")
		CONFIG_SET(flag/ai_agent_enabled, FALSE)
		SSai_agent.can_fire = FALSE
		QDEL_NULL(SSai_agent.in_flight_request)
		SSai_agent.in_flight_ai = null
		var/mob/living/silicon/ai/agent_controlled/ai = SSai_agent.agent_ai
		SSai_agent.agent_ai = null
		if(!QDELETED(ai))
			UnregisterSignal(ai, COMSIG_MOB_SAY)
			if(ai.mind)
				ai.mind.set_assigned_role(SSjob.get_job_type(/datum/job/unassigned))
				QDEL_NULL(ai.mind)
			qdel(ai)
	return ..()

/datum/unit_test/ai_agent_smoke/Run()
	if(world.GetConfig("env", "AI_AGENT_SMOKE") != "1")
		return

	var/mob/living/silicon/ai/agent_controlled/ai = SSai_agent.agent_ai
	TEST_ASSERT_NOTNULL(ai, "The smoke round must spawn an agent-controlled AI through the normal job path")
	TEST_ASSERT(SSai_agent.has_active_agent(), "The smoke AI must be alive and clientless")
	TEST_ASSERT_NOTNULL(ai.eyeobj, "The smoke AI must have an eye")
	RegisterSignal(ai, COMSIG_MOB_SAY, PROC_REF(on_agent_say))

	var/obj/machinery/camera/visible_camera
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(camera.can_use() && SScameras.is_visible_by_cameras(camera))
			visible_camera = camera
			break
	TEST_ASSERT_NOTNULL(visible_camera, "The smoke map needs a working, visible camera")
	ai.eyeobj.setLoc(get_turf(visible_camera))

	var/turf/core_turf = get_turf(ai)
	original_telecomms = GLOB.telecomm_machines
	var/obj/machinery/telecomms/allinone/mainframe = allocate(/obj/machinery/telecomms/allinone, core_turf)
	mainframe.on = TRUE
	GLOB.telecomm_machines = list(mainframe)
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, core_turf)
	ADD_TRAIT(crew, TRAIT_SPEAKS_CLEARLY, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/radio/headset/headset = allocate(/obj/item/radio/headset, crew)
	crew.equip_to_slot_or_del(headset, ITEM_SLOT_EARS)
	TEST_ASSERT_EQUAL(crew.ears, headset, "The smoke crew member must have a radio headset")
	RegisterSignal(headset, COMSIG_RADIO_RECEIVE_MESSAGE, PROC_REF(on_radio_receive))

	var/deadline = world.time + 60 SECONDS
	while(!SSai_agent.last_tick_response_id && world.time < deadline)
		sleep(1)
	TEST_ASSERT(SSai_agent.last_tick_response_id, "The real subsystem must complete a reset and an initial tick")

	crew.say("\[smoke] respond", language = /datum/language/common, ignore_spam = TRUE, message_mods = list(MODE_HEADSET = TRUE))
	deadline = world.time + 60 SECONDS
	while(radio_replies < 1 && world.time < deadline)
		sleep(1)
	TEST_ASSERT_EQUAL(radio_replies, 1, "The crew headset must receive the agent's radio response")
	TEST_ASSERT_EQUAL(agent_speech, 1, "The first response must be the agent's only speech")

	TEST_ASSERT(write_phase("unavailable"), "Could not request the unavailable phase")
	TEST_ASSERT(wait_for_ack("unavailable"), "The runner did not enable the unavailable phase")
	var/replies_before_failure = radio_replies
	deadline = world.time + 60 SECONDS
	while((SSai_agent.retry_delay <= 1 SECONDS || SSai_agent.in_flight_request) && world.time < deadline)
		sleep(1)
	TEST_ASSERT(SSai_agent.retry_delay > 1 SECONDS && !SSai_agent.in_flight_request, "Unavailable agent must release its request and schedule a retry")
	TEST_ASSERT_EQUAL(radio_replies, replies_before_failure, "Unavailable responses must not produce radio actions")
	TEST_ASSERT_EQUAL(agent_speech, 1, "Unavailable responses must not make the agent speak")

	var/last_response = SSai_agent.last_tick_response_id
	TEST_ASSERT(write_phase("forward"), "Could not request the forward phase")
	TEST_ASSERT(wait_for_ack("forward"), "The runner did not restore the agent")
	deadline = world.time + 60 SECONDS
	while(SSai_agent.last_tick_response_id <= last_response && world.time < deadline)
		sleep(1)
	TEST_ASSERT(SSai_agent.last_tick_response_id > last_response, "The subsystem must recover after the unavailable phase")

	TEST_ASSERT(write_phase("malformed"), "Could not request the malformed phase")
	TEST_ASSERT(wait_for_ack("malformed"), "The runner did not enable malformed responses")
	deadline = world.time + 60 SECONDS
	while((SSai_agent.retry_delay <= 1 SECONDS || SSai_agent.in_flight_request) && world.time < deadline)
		sleep(1)
	TEST_ASSERT(SSai_agent.retry_delay > 1 SECONDS && !SSai_agent.in_flight_request, "Malformed response must release its request and schedule a retry")
	TEST_ASSERT_EQUAL(radio_replies, replies_before_failure, "Malformed responses must not produce radio actions")
	TEST_ASSERT_EQUAL(agent_speech, 1, "Malformed responses must not make the agent speak")

	var/mob/living/carbon/human/consistent/recovery_crew = allocate(/mob/living/carbon/human/consistent, core_turf)
	ADD_TRAIT(recovery_crew, TRAIT_SPEAKS_CLEARLY, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/radio/headset/recovery_headset = allocate(/obj/item/radio/headset, recovery_crew)
	recovery_crew.equip_to_slot_or_del(recovery_headset, ITEM_SLOT_EARS)
	TEST_ASSERT_EQUAL(recovery_crew.ears, recovery_headset, "The recovery crew member must have a radio headset")
	recovery_crew.say("\[smoke] respond", language = /datum/language/common, ignore_spam = TRUE, message_mods = list(MODE_HEADSET = TRUE))
	var/previous_retry = SSai_agent.retry_delay
	deadline = world.time + 60 SECONDS
	while((SSai_agent.retry_delay <= previous_retry || SSai_agent.in_flight_request) && world.time < deadline)
		sleep(1)
	TEST_ASSERT(SSai_agent.retry_delay > previous_retry && !SSai_agent.in_flight_request, "The malformed phase must fail a tick containing the queued message")
	TEST_ASSERT(has_smoke_event(ai.pending_events), "The failed tick must restore the crew radio event")
	TEST_ASSERT_EQUAL(radio_replies, replies_before_failure, "Failed ticks must not execute a response")
	TEST_ASSERT_EQUAL(agent_speech, 1, "Failed ticks must not make the agent speak")

	TEST_ASSERT(write_phase("recovery"), "Could not request the recovery phase")
	TEST_ASSERT(wait_for_ack("recovery"), "The runner did not restore the agent for recovery")
	deadline = world.time + 60 SECONDS
	while(radio_replies < 2 && world.time < deadline)
		sleep(1)
	TEST_ASSERT_EQUAL(radio_replies, 2, "The restored event must produce a second received radio response")
	TEST_ASSERT_EQUAL(agent_speech, 2, "Recovery must produce exactly one further agent utterance")

	crew.say("\[smoke] manifest", language = /datum/language/common, ignore_spam = TRUE, message_mods = list(MODE_HEADSET = TRUE))
	deadline = world.time + 60 SECONDS
	while(!has_crew_manifest_result(SSai_agent.pending_action_results) && world.time < deadline)
		sleep(1)
	TEST_ASSERT(has_crew_manifest_result(SSai_agent.pending_action_results), "The manifest tool must return its UI data")
	var/list/manifest_result = find_crew_manifest_result(SSai_agent.pending_action_results)
	TEST_ASSERT_EQUAL(json_encode(manifest_result["crew_manifest"]), json_encode(SSai_agent.get_agent_crew_manifest()), "The tool result must preserve the Crew Manifest name/job associations")
	TEST_ASSERT(write_phase("results.round", SSai_agent.round_id), "Could not report the smoke round ID")
	TEST_ASSERT(write_phase("results"), "Could not request result verification")
	TEST_ASSERT(wait_for_ack("results"), "The runner did not observe the action results")
	deadline = world.time + 30 SECONDS
	while(SSai_agent.in_flight_request && world.time < deadline)
		sleep(1)
	TEST_ASSERT_NULL(SSai_agent.in_flight_request, "The final request must release its lock")
	CONFIG_SET(flag/ai_agent_enabled, FALSE)
	SSai_agent.can_fire = FALSE
	TEST_ASSERT(write_phase("complete"), "Could not report smoke completion")

/datum/unit_test/ai_agent_smoke/proc/on_radio_receive(datum/source, list/data)
	SIGNAL_HANDLER
	if(data["message"] == "\[smoke] acknowledged")
		radio_replies++

/datum/unit_test/ai_agent_smoke/proc/on_agent_say(datum/source, list/say_args)
	SIGNAL_HANDLER
	agent_speech++

/datum/unit_test/ai_agent_smoke/proc/write_phase(phase, content = "ready")
	return text2file(content, "data/ai_agent_smoke/[phase]")

/datum/unit_test/ai_agent_smoke/proc/wait_for_ack(phase)
	var/deadline = world.time + 30 SECONDS
	while(!fexists("data/ai_agent_smoke/[phase].ack") && world.time < deadline)
		sleep(1)
	return fexists("data/ai_agent_smoke/[phase].ack")

/datum/unit_test/ai_agent_smoke/proc/has_smoke_event(list/events)
	for(var/list/event as anything in events)
		if(event["type"] == "radio" && event["text"] == "\[smoke] respond")
			return TRUE
	return FALSE

/datum/unit_test/ai_agent_smoke/proc/has_crew_manifest_result(list/results)
	return !!find_crew_manifest_result(results)

/datum/unit_test/ai_agent_smoke/proc/find_crew_manifest_result(list/results)
	for(var/list/result as anything in results)
		if(result["type"] == "crew_manifest" && result["ok"] && islist(result["crew_manifest"]))
			return result
	return null
