/// Only HTTP completion and camera coverage are fixtures; PDA delivery uses the real network.
/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_roundtrip
	abstract_type = /datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_roundtrip

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_roundtrip/get_request_token()
	return "unit-test-token-not-a-credential"

/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_roundtrip/create_request()
	return new /datum/http_request/ai_agent/test_transport

/datum/unit_test/ai_agent_pda_roundtrip
	var/datum/controller/subsystem/ai_agent/original_controller
	var/list/original_telecomms
	var/received_messages = 0
	var/holder_notifications = 0

/datum/unit_test/ai_agent_pda_roundtrip/Destroy()
	if(original_controller)
		SSai_agent = original_controller
	. = ..()
	if(original_telecomms)
		GLOB.telecomm_machines = original_telecomms

/datum/unit_test/ai_agent_pda_roundtrip/Run()
	allocate(/datum/ai_agent_test_config_guard)
	allocate(/datum/ai_agent_test_transport_config)
	var/turf/visible_turf = run_loc_floor_bottom_left
	var/turf/remote_turf = run_loc_floor_top_right
	var/mob/living/silicon/ai/agent_controlled/ai = allocate(/mob/living/silicon/ai/agent_controlled, visible_turf, null, /datum/ai_laws/default/asimov)
	var/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_roundtrip/controller = allocate(/datum/controller/subsystem/ai_agent/test_reset/camera_snapshot/pda_roundtrip)
	controller.agent_ai = ai
	controller.reset_complete = TRUE
	controller.round_id = "pda-roundtrip"
	controller.test_eye_visible_turfs = list(visible_turf)
	original_controller = SSai_agent
	SSai_agent = controller

	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, remote_turf)
	crew.mind = allocate(/datum/mind)
	crew.real_name = "Kaiden Warren"
	crew.name = crew.real_name
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda, crew)
	pda.saved_identification = crew.name
	pda.saved_job = "Assistant"
	var/datum/computer_file/program/messenger/messenger = locate() in pda.stored_files
	add_messenger(messenger)
	RegisterSignal(pda, COMSIG_MODULAR_PDA_MESSAGE_RECEIVED, PROC_REF(on_pda_receive))
	RegisterSignal(pda, COMSIG_COMPUTER_RECEIVED_MESSAGE, PROC_REF(on_holder_notification))

	// Reproduce the radio-only observation without exposing the virtualspeaker's real source ref.
	var/atom/movable/virtualspeaker/speaker = allocate(/atom/movable/virtualspeaker, null, crew, ai.radio)
	var/request_text = "Send me a test PDA message, please."
	ai.Hear(speaker, /datum/language/common, request_text, FREQ_COMMON)
	controller.begin_tick()
	TEST_ASSERT_NOTNULL(controller.in_flight_request, "The radio request must produce a serialized tick")
	var/list/tick = json_decode(controller.in_flight_request.body)
	TEST_ASSERT_EQUAL(length(tick["events"]), 1, "The tick must contain the requesting radio utterance")
	var/list/event = tick["events"][1]
	TEST_ASSERT_EQUAL(event["source"], crew.name, "The radio event must retain the displayed speaker name")
	TEST_ASSERT_EQUAL(event["text"], request_text, "The radio request text must reach the tick")
	TEST_ASSERT_EQUAL(event["type"], "radio", "The request must be a radio observation")
	TEST_ASSERT_EQUAL(event["channel"], "Common", "The request must retain its channel")
	TEST_ASSERT_NULL(event["ref"], "Radio must not expose a source ref")
	TEST_ASSERT_NULL(event["source_ref"], "Radio must not expose an implicit identity link")
	TEST_ASSERT_EQUAL(length(tick["snapshot"]["entities"]), 0, "An off-camera speaker supplies no crew target")
	TEST_ASSERT_NULL(controller.resolve_agent_messenger(crew.name), "A radio name is not an authorized target ref")
	complete_tick(controller, list())
	TEST_ASSERT_EQUAL(received_messages, 0, "A response without a PDA action must not deliver a message")
	TEST_ASSERT_EQUAL(length(controller.pending_action_results), 0, "No action is not a dispatch or delivery failure")

	crew.forceMove(visible_turf)
	ai.Hear(speaker, /datum/language/common, request_text, FREQ_COMMON, message_mods = list("ai_agent_event_id" = "pda-visible"))
	controller.begin_tick()
	tick = json_decode(controller.in_flight_request.body)
	var/observed_ref
	for(var/list/entity as anything in tick["snapshot"]["entities"])
		if(entity["kind"] == "crew" && entity["name"] == crew.name)
			observed_ref = entity["ref"]
	TEST_ASSERT_EQUAL(observed_ref, REF(crew), "The visible request must supply an observed crew target")

	// Use receiver -> bus -> processor -> message server -> broadcaster, not a stubbed send or all-in-one.
	original_telecomms = GLOB.telecomm_machines.Copy()
	var/obj/machinery/telecomms/receiver/receiver = allocate(/obj/machinery/telecomms/receiver, visible_turf)
	var/obj/machinery/telecomms/bus/bus = allocate(/obj/machinery/telecomms/bus, visible_turf)
	var/obj/machinery/telecomms/processor/processor = allocate(/obj/machinery/telecomms/processor, visible_turf)
	var/obj/machinery/telecomms/message_server/server = allocate(/obj/machinery/telecomms/message_server, visible_turf)
	var/obj/machinery/telecomms/broadcaster/broadcaster = allocate(/obj/machinery/telecomms/broadcaster, visible_turf)
	server.calibrating = 0
	GLOB.telecomm_machines = list(receiver, bus, processor, server, broadcaster)
	for(var/obj/machinery/telecomms/machine as anything in GLOB.telecomm_machines)
		machine.on = TRUE
	receiver.add_new_link(bus)
	bus.add_new_link(processor)
	bus.add_new_link(server)
	server.add_new_link(broadcaster)
	var/logs_before_send = length(server.pda_msgs)
	var/message = "Test PDA message & confirmation"
	var/list/action = list("type" = "pda_message", "target_ref" = observed_ref, "message" = message)
	complete_tick(controller, list(action))
	TEST_ASSERT(controller.pending_action_results[1]["ok"], "The JSON response must dispatch a real PDA send")
	TEST_ASSERT_EQUAL(length(server.pda_msgs), logs_before_send + 1, "The message server must log the send")
	var/datum/data_tablet_msg/log_entry = server.pda_msgs[length(server.pda_msgs)]
	TEST_ASSERT_EQUAL(log_entry.message, html_encode(message), "The server must log the encoded message")
	TEST_ASSERT_EQUAL(received_messages, 1, "The target PDA must emit exactly one receipt signal")
	TEST_ASSERT_EQUAL(holder_notifications, 1, "The conscious literate holder must reach the notification path")
	var/datum/pda_chat/chat = messenger.find_chat_by_recipient(ai.name, TRUE)
	TEST_ASSERT_NOTNULL(chat, "The actual messenger must store an automated AI conversation")
	TEST_ASSERT_EQUAL(length(chat.messages), 1, "The recipient must store exactly one message")
	var/datum/pda_message/stored_message = chat.messages[1]
	TEST_ASSERT_EQUAL(stored_message.message, html_encode(message), "The stored message must match the dispatched text")
	TEST_ASSERT_EQUAL(chat.unread_messages, 1, "Delivery must not imply that the holder read the message")
	TEST_ASSERT(!chat.can_reply, "Automated AI messages must not invent a reply messenger")

	controller.begin_tick()
	tick = json_decode(controller.in_flight_request.body)
	TEST_ASSERT_EQUAL(tick["action_results"][1]["response_tick_id"], 2, "The next tick must correlate the send result")
	TEST_ASSERT(tick["action_results"][1]["ok"], "The agent must receive the successful dispatch result")
	complete_tick(controller, list())

	controller.action_cooldowns = list()
	for(var/negative_case in list("stale_crew", "hidden_crew", "hidden_pda", "receiving_disabled", "unregistered", "no_network"))
		action["message"] = "Must not deliver: [negative_case]"
		action["target_ref"] = observed_ref
		var/expected_reason = "invalid_ref"
		switch(negative_case)
			if("stale_crew")
				crew.forceMove(remote_turf)
			if("hidden_crew")
				crew.invisibility = INVISIBILITY_ABSTRACT
			if("hidden_pda")
				messenger.invisible = TRUE
				action["target_ref"] = REF(messenger)
			if("receiving_disabled")
				messenger.sending_and_receiving = FALSE
				expected_reason = "failed"
			if("unregistered")
				remove_messenger(messenger)
				action["target_ref"] = REF(messenger)
			if("no_network")
				receiver.on = FALSE
				expected_reason = "network_unavailable"
		var/list/results = controller.handle_tick_actions(list(action))
		TEST_ASSERT_EQUAL(results[1]["reason"], expected_reason, "Reject unsafe or unavailable target: [negative_case]")
		TEST_ASSERT_EQUAL(received_messages, 1, "Rejected actions must not deliver: [negative_case]")
		TEST_ASSERT_EQUAL(length(chat.messages), 1, "Rejected actions must not mutate recipient history")
		TEST_ASSERT(!controller.action_on_cooldown("pda_message", null), "Failed sends must not start a cooldown")
		crew.forceMove(visible_turf)
		crew.invisibility = initial(crew.invisibility)
		messenger.invisible = FALSE
		messenger.sending_and_receiving = TRUE
		add_messenger(messenger)
		receiver.on = TRUE

	ADD_TRAIT(crew, TRAIT_UNKNOWN_VOICE, TRAIT_SOURCE_UNIT_TESTS)
	ai.Hear(speaker, /datum/language/common, request_text, FREQ_COMMON, message_mods = list("ai_agent_event_id" = "pda-concealed"))
	controller.begin_tick()
	tick = json_decode(controller.in_flight_request.body)
	event = tick["events"][1]
	TEST_ASSERT_EQUAL(event["source"], "Unknown", "Concealed radio speech must not identify the PDA owner")
	TEST_ASSERT_NULL(event["job"], "Concealed speech must not leak the job")
	TEST_ASSERT_NULL(event["source_ref"], "Concealed speech must not acquire an identity ref")
	complete_tick(controller, list())

/// The representative service response is synthetic; model selection and HTTP are not under test here.
/datum/unit_test/ai_agent_pda_roundtrip/proc/complete_tick(datum/controller/subsystem/ai_agent/controller, list/actions)
	var/datum/http_response/response = allocate(/datum/http_response)
	response.status_code = 200
	response.body = json_encode(list("version" = 1, "tick_id" = controller.in_flight_tick_id, "actions" = actions))
	controller.finish_tick(response)
	QDEL_NULL(controller.in_flight_request)

/datum/unit_test/ai_agent_pda_roundtrip/proc/on_pda_receive(datum/source, datum/signal/subspace/messaging/tablet_message/signal)
	SIGNAL_HANDLER
	received_messages++

/datum/unit_test/ai_agent_pda_roundtrip/proc/on_holder_notification(datum/source)
	SIGNAL_HANDLER
	holder_notifications++
