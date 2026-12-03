SUBSYSTEM_DEF(ai_agent)
	name = "AI Agent"
	wait = 1 SECONDS
	runlevels = RUNLEVEL_GAME

	var/mob/living/silicon/ai/agent_controlled/agent_ai
	var/datum/http_request/ai_agent/in_flight_request
	/// Reset is the default for lifecycle tests and requests created before tick support.
	var/in_flight_kind = "reset"
	var/in_flight_tick_id
	var/mob/living/silicon/ai/agent_controlled/in_flight_ai
	var/round_generation = 0
	var/in_flight_generation = 0
	var/next_tick_id = 1
	var/actions_unavailable_reported = FALSE
	var/reset_pending = FALSE
	var/next_request_time = 0
	var/retry_delay = 1 SECONDS
	/// A successful reset is not evidence that the model can generate actions.
	var/reset_complete = FALSE

/datum/controller/subsystem/ai_agent/Initialize()
	can_fire = CONFIG_GET(flag/ai_agent_enabled)
	RegisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING, PROC_REF(on_round_start))
	return SS_INIT_SUCCESS

/datum/controller/subsystem/ai_agent/Recover()
	copy_recovery_state(SSai_agent)

/datum/controller/subsystem/ai_agent/proc/copy_recovery_state(datum/controller/subsystem/ai_agent/previous)
	agent_ai = previous.agent_ai
	in_flight_request = previous.in_flight_request
	in_flight_kind = previous.in_flight_kind
	in_flight_tick_id = previous.in_flight_tick_id
	in_flight_ai = previous.in_flight_ai
	round_generation = previous.round_generation
	in_flight_generation = previous.in_flight_generation
	next_tick_id = previous.next_tick_id
	actions_unavailable_reported = previous.actions_unavailable_reported
	reset_pending = previous.reset_pending
	reset_complete = previous.reset_complete
	next_request_time = previous.next_request_time
	retry_delay = previous.retry_delay

/datum/controller/subsystem/ai_agent/Destroy()
	agent_ai = null
	in_flight_request = null
	in_flight_ai = null
	return ..()

/datum/controller/subsystem/ai_agent/proc/on_round_start()
	SIGNAL_HANDLER
	if(!CONFIG_GET(flag/ai_agent_enabled))
		return
	can_fire = TRUE
	round_generation++
	next_tick_id = 1
	actions_unavailable_reported = FALSE
	reset_pending = TRUE
	reset_complete = FALSE
	next_request_time = 0
	retry_delay = 1 SECONDS
	var/datum/job/ai/ai_job = SSjob.get_job_type(/datum/job/ai)
	if(!can_fill_job(ai_job))
		return
	if(!length(world.GetConfig("env", CONFIG_GET(string/ai_agent_token_env))))
		report_failure("Missing AI agent credentials; leaving the AI job unfilled.")
		return
	var/has_spawn_point = FALSE
	for(var/obj/structure/ai_core/latejoin_inactive/core as anything in GLOB.latejoin_ai_cores)
		if(core.is_available())
			has_spawn_point = TRUE
			break
	if(!has_spawn_point)
		for(var/obj/effect/landmark/start/ai/spawn_point in GLOB.landmarks_list)
			has_spawn_point = TRUE
			break
	if(!has_spawn_point)
		report_failure("No AI spawn point; leaving the AI job unfilled.")
		return
	var/atom/destination = ai_job.get_roundstart_spawn_point()
	fill_job(ai_job, destination)

/datum/controller/subsystem/ai_agent/proc/fill_job(datum/job/ai/ai_job, atom/destination)
	if(!can_fill_job(ai_job))
		return FALSE
	var/turf/spawn_turf = get_turf(destination)
	if(!spawn_turf)
		report_failure("AI spawn point has no turf; leaving the AI job unfilled.")
		return FALSE
	agent_ai = new(spawn_turf)
	if(QDELETED(agent_ai))
		report_failure("Could not create the agent-controlled AI.")
		return FALSE
	ai_job.current_positions++
	agent_ai.mind_initialize()
	agent_ai.mind.set_assigned_role(ai_job)
	ai_job.after_spawn(agent_ai, null)
	log_game("AI agent filled the unclaimed AI job at round start.")
	message_admins("AI agent filled the unclaimed AI job at round start.")
	return TRUE

/datum/controller/subsystem/ai_agent/proc/can_fill_job(datum/job/ai/ai_job)
	if(!CONFIG_GET(flag/ai_agent_enabled) || !ai_job || !ai_job.config_check())
		return FALSE
	if(ai_job.current_positions || (!ai_job.spawn_positions) || (!ai_job.total_positions))
		return FALSE
	if(!QDELETED(agent_ai))
		return FALSE
	return TRUE

/datum/controller/subsystem/ai_agent/fire()
	if(in_flight_request)
		if(!in_flight_request.is_complete())
			return
		var/datum/http_response/response = in_flight_request.into_response()
		QDEL_NULL(in_flight_request)
		if(in_flight_generation == round_generation)
			if(in_flight_kind == "reset")
				finish_reset(response)
			else if(in_flight_kind == "tick")
				finish_tick(response)
		qdel(response)
		in_flight_ai = null
		in_flight_tick_id = null
	if(!CONFIG_GET(flag/ai_agent_enabled) || world.time < next_request_time)
		return
	if(reset_pending)
		begin_reset()
	else if(can_send_tick())
		begin_tick()

/datum/controller/subsystem/ai_agent/proc/finish_reset(datum/http_response/response)
	reset_complete = FALSE
	if(!response.errored && response.status_code == 200)
		try
			var/list/body = json_decode(response.body)
			reset_complete = islist(body) && body["ok"] == TRUE
		catch
			reset_complete = FALSE
	if(reset_complete)
		reset_pending = FALSE
		retry_delay = 1 SECONDS
	else
		report_failure("AI agent reset failed; retrying with backoff.")
		schedule_retry()

/datum/controller/subsystem/ai_agent/proc/can_send_tick()
	return CONFIG_GET(flag/ai_agent_enabled) && reset_complete && !reset_pending && \
		!QDELETED(agent_ai) && agent_ai.is_agent_controlled && !agent_ai.client && agent_ai.stat != DEAD

/// Camera perception remains unavailable until #51.
/datum/controller/subsystem/ai_agent/proc/build_tick_camera()
	return null

/datum/controller/subsystem/ai_agent/proc/build_tick_payload()
	var/list/camera = build_tick_camera()
	if(!islist(camera))
		return null
	var/list/laws = serialize_laws(agent_ai?.laws)
	var/list/status = serialize_status(agent_ai)
	if(isnull(laws) || isnull(status))
		report_failure("AI agent cannot serialize the complete lawset or status; retrying with backoff.")
		schedule_retry()
		return null
	return list("laws" = laws, "status" = status, "camera" = camera)

/// Preserve law order and text; ion laws have no stable numeric identifier.
/datum/controller/subsystem/ai_agent/proc/serialize_laws(datum/ai_laws/lawset)
	if(QDELETED(lawset))
		return null
	var/list/result = list()
	if(lawset.zeroth)
		if(!append_serialized_law(result, "zeroth", 0, lawset.zeroth))
			return null
	for(var/law in lawset.hacked)
		if(!append_serialized_law(result, "hacked", null, law))
			return null
	var/number = 1
	for(var/law, is_ioned in lawset.inherent)
		if(!append_serialized_law(result, is_ioned ? "ion" : "inherent", is_ioned ? null : number, law))
			return null
		if(!is_ioned)
			number++
	for(var/law, is_ioned in lawset.supplied)
		if(!append_serialized_law(result, is_ioned ? "ion" : "supplied", is_ioned ? null : number, law))
			return null
		if(!is_ioned)
			number++
	return result

/datum/controller/subsystem/ai_agent/proc/append_serialized_law(list/result, kind, number, text)
	if(!istext(text) || length_char(text) > 500)
		return FALSE
	result += list(list("kind" = kind, "number" = number, "text" = text))
	return TRUE

/datum/controller/subsystem/ai_agent/proc/serialize_status(mob/living/silicon/ai/ai)
	if(QDELETED(ai) || !istext(ai.name) || !isnum(ai.health) || !isnum(ai.maxHealth))
		return null
	var/power = "normal"
	if(ai.lacks_power())
		power = ai.battery > 0 ? "backup_battery" : "none"
	return list(
		"name" = ai.name,
		"health" = ai.health,
		"max_health" = ai.maxHealth,
		"power" = power,
		"carded" = istype(ai.loc, /obj/item/aicard),
		"shunted" = ai.shunted,
	)

/// DM represents booleans as numbers; write these protocol fields as JSON booleans.
/datum/controller/subsystem/ai_agent/proc/encode_tick_payload(list/payload)
	var/list/status = payload["status"]
	var/list/other_fields = payload.Copy()
	other_fields -= "status"
	var/list/status_fields = status.Copy()
	status_fields -= "carded"
	status_fields -= "shunted"
	var/status_prefix = length(status_fields) ? "[copytext(json_encode(status_fields), 1, -1)]," : "{"
	var/other_json = json_encode(other_fields)
	return "[copytext(other_json, 1, -1)],\"status\":[status_prefix]\"carded\":[status["carded"] ? "true" : "false"],\"shunted\":[status["shunted"] ? "true" : "false"]}}"

/datum/controller/subsystem/ai_agent/proc/begin_tick()
	if(IsAdminAdvancedProcCall() || in_flight_request || !can_send_tick())
		return
	var/list/payload = build_tick_payload()
	if(!islist(payload))
		return
	if(!islist(payload["status"]))
		report_failure("AI agent tick has no valid status; retrying with backoff.")
		schedule_retry()
		return
	var/tick_id = next_tick_id++
	payload["version"] = 1
	payload["tick_id"] = tick_id
	var/body = encode_tick_payload(payload)
	if(length(body) > 65536)
		report_failure("AI agent tick exceeds the protocol body limit; retrying with backoff.")
		schedule_retry()
		return
	start_request("tick", body, tick_id)

/datum/controller/subsystem/ai_agent/proc/finish_tick(datum/http_response/response)
	if(!can_send_tick() || agent_ai != in_flight_ai)
		return
	var/valid = FALSE
	var/action_count = 0
	if(!response.errored && response.status_code == 200)
		try
			var/list/body = json_decode(response.body)
			if(islist(body) && body["version"] == 1 && body["tick_id"] == in_flight_tick_id)
				var/list/actions = body["actions"]
				valid = islist(actions) && length(actions) <= 3
				if(valid)
					action_count = length(actions)
					for(var/action in actions)
						if(!islist(action))
							valid = FALSE
							break
		catch
			valid = FALSE
	if(!valid)
		report_failure("AI agent tick failed or returned an invalid response; retrying with backoff.")
		schedule_retry()
		return
	// Action execution remains disabled until the dispatcher in #52 validates every action.
	if(action_count && !actions_unavailable_reported)
		actions_unavailable_reported = TRUE
		report_failure("AI agent actions ignored: the action dispatcher is not available.")
	retry_delay = 1 SECONDS
	next_request_time = world.time + CONFIG_GET(number/ai_agent_tick_interval_ds)

/datum/controller/subsystem/ai_agent/proc/begin_reset()
	start_request("reset", json_encode(list("version" = 1)))

/datum/controller/subsystem/ai_agent/proc/start_request(kind, body, tick_id)
	if(IsAdminAdvancedProcCall() || in_flight_request)
		return
	var/token = world.GetConfig("env", CONFIG_GET(string/ai_agent_token_env))
	if(!length(token))
		report_failure("Missing AI agent credentials; [kind] not sent.")
		schedule_retry()
		return
	var/url = CONFIG_GET(string/ai_agent_url)
	if(!length(url))
		report_failure("Missing AI agent URL; [kind] not sent.")
		schedule_retry()
		return
	if(copytext(url, -1) == "/")
		url = copytext(url, 1, -1)
	in_flight_request = new
	in_flight_kind = kind
	in_flight_tick_id = tick_id
	in_flight_ai = kind == "tick" ? agent_ai : null
	in_flight_generation = round_generation
	in_flight_request.prepare(RUSTG_HTTP_METHOD_POST, "[url]/[kind]", body, list(
		"Authorization" = "Bearer [token]",
		"Content-Type" = "application/json",
	), timeout_seconds = CONFIG_GET(number/ai_agent_timeout_seconds))
	try
		in_flight_request.begin_async()
	catch
		QDEL_NULL(in_flight_request)
		in_flight_ai = null
		in_flight_tick_id = null
		report_failure("Could not start AI agent [kind] request; retrying with backoff.")
		schedule_retry()

/datum/controller/subsystem/ai_agent/proc/schedule_retry()
	next_request_time = world.time + retry_delay
	retry_delay = min(retry_delay * 2, 5 MINUTES)

/datum/controller/subsystem/ai_agent/proc/report_failure(message)
	log_game(message)
	message_admins(message)

/// Hide request contents because the headers contain the bearer token.
/datum/http_request/ai_agent/can_vv_get(var_name)
	return FALSE

/datum/http_request/ai_agent/vv_edit_var(var_name, var_value)
	return FALSE
