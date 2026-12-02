SUBSYSTEM_DEF(ai_agent)
	name = "AI Agent"
	wait = 1 SECONDS
	runlevels = RUNLEVEL_GAME

	var/mob/living/silicon/ai/agent_controlled/agent_ai
	var/datum/http_request/ai_agent/in_flight_request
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
	agent_ai = SSai_agent.agent_ai
	in_flight_request = SSai_agent.in_flight_request
	reset_pending = SSai_agent.reset_pending
	reset_complete = SSai_agent.reset_complete
	next_request_time = SSai_agent.next_request_time
	retry_delay = SSai_agent.retry_delay

/datum/controller/subsystem/ai_agent/Destroy()
	agent_ai = null
	in_flight_request = null
	return ..()

/datum/controller/subsystem/ai_agent/proc/on_round_start()
	SIGNAL_HANDLER
	if(!CONFIG_GET(flag/ai_agent_enabled))
		return
	can_fire = TRUE
	reset_pending = TRUE
	reset_complete = FALSE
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
		reset_complete = FALSE
		if(!response.errored && response.status_code == 200)
			try
				var/list/body = json_decode(response.body)
				reset_complete = islist(body) && body["ok"] == TRUE
			catch
				reset_complete = FALSE
		qdel(response)
		if(reset_complete)
			reset_pending = FALSE
			retry_delay = 1 SECONDS
		else
			report_failure("AI agent reset failed; retrying with backoff.")
			schedule_retry()
	if(!CONFIG_GET(flag/ai_agent_enabled) || !reset_pending || world.time < next_request_time)
		return
	begin_reset()

/datum/controller/subsystem/ai_agent/proc/begin_reset()
	if(IsAdminAdvancedProcCall() || in_flight_request)
		return
	var/token = world.GetConfig("env", CONFIG_GET(string/ai_agent_token_env))
	if(!length(token))
		report_failure("Missing AI agent credentials; reset not sent.")
		schedule_retry()
		return
	var/url = CONFIG_GET(string/ai_agent_url)
	if(!length(url))
		report_failure("Missing AI agent URL; reset not sent.")
		schedule_retry()
		return
	if(copytext(url, -1) == "/")
		url = copytext(url, 1, -1)
	in_flight_request = new
	in_flight_request.prepare(RUSTG_HTTP_METHOD_POST, "[url]/reset", json_encode(list("version" = 1)), list(
		"Authorization" = "Bearer [token]",
		"Content-Type" = "application/json",
	), timeout_seconds = CONFIG_GET(number/ai_agent_timeout_seconds))
	try
		in_flight_request.begin_async()
	catch
		QDEL_NULL(in_flight_request)
		report_failure("Could not start AI agent reset request; retrying with backoff.")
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
