/// Keep in sync with MAX_ENTITIES in the agent protocol.
#define AI_AGENT_MAX_SNAPSHOT_ENTITIES 60
#define AI_AGENT_SNAPSHOT_TEXT_LIMIT 128
#define AI_AGENT_MAX_ACTIONS 3
#define AI_AGENT_MAX_ACTION_RESULTS 3
#define AI_AGENT_MAX_CREW_MONITOR_ENTRIES 100
#define AI_AGENT_CREW_MONITOR_TEXT_LIMIT 24
#define AI_AGENT_ALERT_TEXT_LIMIT 32
#define AI_AGENT_MAX_ALERT_ENTRIES 20
#define AI_AGENT_MAX_ALERT_CAMERAS 5
#define AI_AGENT_ACTION_COOLDOWN (1 SECONDS)
#define AI_AGENT_DOOR_ACTION_COOLDOWN (5 SECONDS)
#define AI_AGENT_GLOBAL_DOOR_ACTION_COOLDOWN (1 SECONDS)
#define AI_AGENT_STATION_NAME_LIMIT 80
#define AI_AGENT_ANNOUNCEMENT_COOLDOWN (1 MINUTES)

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
	var/in_flight_control_generation = 0
	var/in_flight_actions_enabled = TRUE
	var/in_flight_action_generation = 0
	var/list/in_flight_events = list()
	var/in_flight_dropped_events = 0
	var/round_generation = 0
	var/round_id
	var/next_speech_event_id = 1
	var/in_flight_generation = 0
	var/next_tick_id = 1
	var/list/pending_action_results = list()
	var/list/in_flight_action_results = list()
	var/list/action_cooldowns = list()
	var/list/last_camera_destinations
	var/last_camera_destinations_truncated = FALSE
	var/camera_destinations_initialized = FALSE
	var/list/in_flight_camera_destinations
	var/in_flight_camera_destinations_truncated = FALSE
	var/in_flight_camera_destinations_included = FALSE
	/// Independent of transport: changes invalidate all outstanding action batches.
	var/actions_enabled = TRUE
	var/action_generation = 0
	var/reset_pending = FALSE
	var/next_request_time = 0
	var/retry_delay = 1 SECONDS
	var/camera_location_failure_reported = FALSE
	/// A successful reset is not evidence that the model can generate actions.
	var/reset_complete = FALSE
	/// Historical transport evidence only; neither value establishes provider readiness.
	var/last_tick_response_at
	var/last_tick_response_id
	var/list/personality_presets
	var/personality_presets_pending = TRUE
	var/personality_preset_error

GLOBAL_VAR_INIT(ai_agent_announcement_cooldown_until, 0)

/datum/controller/subsystem/ai_agent/Initialize()
	can_fire = CONFIG_GET(flag/ai_agent_enabled)
	if(CONFIG_GET(flag/ai_agent_personality_presets))
		load_personality_presets()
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
	in_flight_control_generation = previous.in_flight_control_generation
	in_flight_actions_enabled = previous.in_flight_actions_enabled
	in_flight_action_generation = previous.in_flight_action_generation
	in_flight_events = previous.in_flight_events
	in_flight_dropped_events = previous.in_flight_dropped_events
	can_fire = previous.can_fire
	round_generation = previous.round_generation
	round_id = previous.round_id
	next_speech_event_id = previous.next_speech_event_id
	in_flight_generation = previous.in_flight_generation
	next_tick_id = previous.next_tick_id
	pending_action_results = previous.pending_action_results
	in_flight_action_results = previous.in_flight_action_results
	action_cooldowns = previous.action_cooldowns
	last_camera_destinations = previous.last_camera_destinations
	last_camera_destinations_truncated = previous.last_camera_destinations_truncated
	camera_destinations_initialized = previous.camera_destinations_initialized
	in_flight_camera_destinations = previous.in_flight_camera_destinations
	in_flight_camera_destinations_truncated = previous.in_flight_camera_destinations_truncated
	in_flight_camera_destinations_included = previous.in_flight_camera_destinations_included
	actions_enabled = previous.actions_enabled
	action_generation = previous.action_generation
	reset_pending = previous.reset_pending
	reset_complete = previous.reset_complete
	next_request_time = previous.next_request_time
	retry_delay = previous.retry_delay
	camera_location_failure_reported = previous.camera_location_failure_reported
	last_tick_response_at = previous.last_tick_response_at
	last_tick_response_id = previous.last_tick_response_id
	personality_presets = previous.personality_presets
	personality_presets_pending = previous.personality_presets_pending
	personality_preset_error = previous.personality_preset_error

/datum/controller/subsystem/ai_agent/stat_entry(msg)
	return ..("Reset:[reset_complete ? "acknowledged" : "pending"] Tick:[last_tick_response_id || "none"] Provider:unknown")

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
	round_id = "ai-agent-[world.realtime]-[round_generation]"
	next_speech_event_id = 1
	last_tick_response_at = null
	last_tick_response_id = null
	agent_ai?.clear_agent_events()
	next_tick_id = 1
	pending_action_results = list()
	in_flight_action_results = list()
	action_cooldowns = list()
	last_camera_destinations = null
	last_camera_destinations_truncated = FALSE
	camera_destinations_initialized = FALSE
	in_flight_camera_destinations = null
	in_flight_camera_destinations_truncated = FALSE
	in_flight_camera_destinations_included = FALSE
	reset_pending = TRUE
	reset_complete = FALSE
	personality_presets_pending = TRUE
	next_request_time = 0
	retry_delay = 1 SECONDS
	var/datum/job/ai/ai_job = SSjob.get_job_type(/datum/job/ai)
	if(!can_fill_job(ai_job))
		return
	if(!length(world.GetConfig("env", CONFIG_GET(string/ai_agent_token_env))))
		report_failure("Missing AI agent credentials; leaving the AI job unfilled.")
		return
	if(!valid_agent_names())
		return
	if(!valid_personality_presets())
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

/// Mark a new utterance without relying on speaker identity or visible speech text.
/datum/controller/subsystem/ai_agent/proc/mark_agent_speech_origin(list/message_mods, forced)
	if(!CONFIG_GET(flag/ai_agent_enabled) || !islist(message_mods))
		return
	message_mods -= "ai_agent_controller_speech"
	if(istext(forced) && LOWER_TEXT(forced) == "ai controller")
		message_mods["ai_agent_controller_speech"] = TRUE

/datum/controller/subsystem/ai_agent/proc/ensure_agent_speech_event_id(list/message_mods, force_new = FALSE)
	if(!CONFIG_GET(flag/ai_agent_enabled) || !round_id || !islist(message_mods))
		return null
	var/event_id = message_mods["ai_agent_event_id"]
	var/static/regex/event_id_format = regex(@"^[A-Za-z0-9_-]{1,64}$")
	if(!force_new && istext(event_id) && event_id_format.Find(event_id))
		return event_id
	event_id = "e[next_speech_event_id++]"
	message_mods["ai_agent_event_id"] = event_id
	return event_id

/datum/controller/subsystem/ai_agent/proc/has_active_agent()
	return CONFIG_GET(flag/ai_agent_enabled) && !QDELETED(agent_ai) && agent_ai.is_agent_controlled && \
		!agent_ai.client && !agent_ai.key && agent_ai.stat != DEAD

/datum/controller/subsystem/ai_agent/proc/fill_job(datum/job/ai/ai_job, atom/destination)
	if(!can_fill_job(ai_job))
		return FALSE
	if(!valid_personality_presets())
		return FALSE
	if(!valid_agent_names())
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

/datum/controller/subsystem/ai_agent/proc/valid_agent_names()
	if(!length(GLOB.ai_agent_names))
		report_failure("AI agent name list is missing or empty; leaving the AI job unfilled.")
		return FALSE
	for(var/agent_name in GLOB.ai_agent_names)
		if(!istext(agent_name) || agent_name != reject_bad_name(agent_name, allow_numbers = TRUE, strict = TRUE, cap_after_symbols = FALSE, cap_at_start = FALSE))
			report_failure("AI agent name list contains an invalid name; leaving the AI job unfilled.")
			return FALSE
	return TRUE

/datum/controller/subsystem/ai_agent/proc/load_personality_presets()
	var/path = "[STRING_DIRECTORY]/ai_agent_personalities.json"
	var/content = fexists(path) ? file2text(path) : null
	personality_presets = parse_personality_presets(content)
	if(!personality_presets)
		report_failure("Invalid or missing [path]: [personality_preset_error]. Fix the file and restart the game server.")
	return !!personality_presets

/datum/controller/subsystem/ai_agent/proc/valid_personality_presets()
	if(CONFIG_GET(flag/ai_agent_personality_presets) && !length(personality_presets))
		report_failure("AI agent personality presets are invalid; leaving the AI job unfilled.")
		return FALSE
	return TRUE

/// Validate the whole operator file before using any of it.
/datum/controller/subsystem/ai_agent/proc/parse_personality_presets(content)
	personality_preset_error = "expected a JSON array"
	if(!istext(content) || copytext(trim(content), 1, 2) != "\[")
		return null
	var/list/presets
	try
		presets = json_decode(content)
	catch
		personality_preset_error = "malformed JSON"
		return null
	personality_preset_error = "expected 1 to 16 presets"
	if(!islist(presets) || !length(presets) || length(presets) > 16)
		return null
	var/static/regex/id_format = regex(@"^[A-Za-z0-9][A-Za-z0-9_-]*$")
	var/static/list/vocabularies = list(
		"tone" = list(
			"calm", "warm", "measured", "curious", "upbeat", "steady", "thoughtful", "wry",
			"pensive", "nihilistic",
		),
		"formality" = list("formal", "casual", "neutral", "familial", "medieval"),
		"verbosity" = list("concise", "balanced", "meandering"),
		"humor" = list("none", "light", "dry", "punny", "innuendo", "sarcastic", "dark"),
		"quirk" = list(
			"plain-spoken", "encouraging", "observant", "inquisitive", "supportive", "practical",
			"reflective", "understated", "caring", "flatterer", "introspective",
		),
	)
	var/list/ids = list()
	for(var/index in 1 to length(presets))
		var/entry = presets[index]
		personality_preset_error = "preset [index] must have exactly the six required fields"
		if(!islist(entry))
			return null
		var/list/preset = entry
		if(length(preset) != 6)
			return null
		var/id = preset["id"]
		personality_preset_error = "preset [index] has an invalid id"
		if(!istext(id) || !length(id) || length(id) > 32 || !id_format.Find(id) || length(id_format.match) != length(id))
			return null
		for(var/previous_id in ids)
			if(cmptextEx(previous_id, id))
				personality_preset_error = "preset [index] has a duplicate id"
				return null
		ids += id
		for(var/field in vocabularies)
			personality_preset_error = "preset [index] has an invalid or missing [field]"
			var/value = preset[field]
			var/matched = FALSE
			if(istext(value))
				for(var/allowed in vocabularies[field])
					if(cmptextEx(value, allowed))
						matched = TRUE
						break
			if(!matched)
				return null
	personality_preset_error = null
	return presets

/datum/controller/subsystem/ai_agent/proc/can_fill_job(datum/job/ai/ai_job)
	if(!CONFIG_GET(flag/ai_agent_enabled) || !ai_job || !ai_job.config_check())
		return FALSE
	if(ai_job.current_positions || (!ai_job.spawn_positions) || (!ai_job.total_positions))
		return FALSE
	if(!QDELETED(agent_ai))
		return FALSE
	return TRUE

/datum/controller/subsystem/ai_agent/fire()
	if(!QDELETED(agent_ai))
		agent_ai.observe_agent_laws()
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
		in_flight_events = list()
		in_flight_dropped_events = 0
		in_flight_action_results = list()
		in_flight_camera_destinations = null
		in_flight_camera_destinations_truncated = FALSE
		in_flight_camera_destinations_included = FALSE
	if(!CONFIG_GET(flag/ai_agent_enabled) || world.time < next_request_time)
		return
	if(reset_pending)
		begin_reset()
	else if(can_send_tick())
		begin_tick()

/datum/controller/subsystem/ai_agent/proc/finish_reset(datum/http_response/response)
	reset_complete = FALSE
	last_tick_response_at = null
	last_tick_response_id = null
	if(!response.errored && response.status_code == 200)
		try
			var/list/body = json_decode(response.body)
			reset_complete = islist(body) && length(body) == 1 && body["ok"] == TRUE
		catch
			reset_complete = FALSE
	if(reset_complete)
		reset_pending = FALSE
		personality_presets_pending = TRUE
		retry_delay = 1 SECONDS
	else
		report_failure("AI agent reset failed; retrying with backoff.")
		schedule_retry()

/datum/controller/subsystem/ai_agent/proc/can_send_tick()
	return CONFIG_GET(flag/ai_agent_enabled) && reset_complete && !reset_pending && \
		can_perceive_camera() && agent_ai.is_agent_controlled && !agent_ai.client && agent_ai.stat != DEAD

/datum/controller/subsystem/ai_agent/proc/can_perceive_camera()
	return !QDELETED(agent_ai) && isturf(agent_ai.loc) && !agent_ai.shunted && !agent_ai.aiRestorePowerRoutine

/// Return null when the AI eye does not have a camera-visible location.
/datum/controller/subsystem/ai_agent/proc/build_tick_camera()
	if(!can_perceive_camera())
		return null
	var/mob/eye/camera/ai/eye = agent_ai?.eyeobj
	if(QDELETED(eye))
		return null
	var/turf/camera_turf = get_turf(eye)
	if(!camera_turf || !is_camera_visible_turf(camera_turf))
		// The agent cannot issue a jump-to-camera action until it has a tick, so
		// return its eye to the AI core before giving up on this tick.
		agent_ai.view_core()
		camera_turf = get_turf(eye)
		if(!camera_turf || !is_camera_visible_turf(camera_turf))
			return null
	var/camera_area = sanitize_snapshot_text(get_area_name(camera_turf, TRUE))
	if(!length(camera_area))
		return null
	var/list/destination_data = build_tick_camera_destinations()
	return list(
		"area" = camera_area,
		"camera_ref" = get_current_camera_ref(camera_turf),
		"x" = camera_turf.x,
		"y" = camera_turf.y,
		"z" = camera_turf.z,
		"destinations" = destination_data["destinations"],
		"destinations_truncated" = destination_data["truncated"],
	)

/datum/controller/subsystem/ai_agent/proc/get_current_camera_ref(turf/camera_turf)
	var/obj/machinery/camera/current_camera
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(get_turf(camera) != camera_turf || !is_selectable_camera(camera, agent_ai))
			continue
		if(current_camera)
			return null
		current_camera = camera
	return current_camera ? REF(current_camera) : null

/datum/controller/subsystem/ai_agent/proc/build_tick_camera_destinations()
	var/list/available_cameras = list()
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(is_selectable_camera(camera, agent_ai))
			available_cameras |= camera
	sortTim(available_cameras, GLOBAL_PROC_REF(cmp_ai_agent_camera_asc))

	var/list/destinations = list()
	var/list/seen_areas = list()
	for(var/obj/machinery/camera/camera as anything in available_cameras)
		var/camera_ref = REF(camera)
		if(!istext(camera_ref) || length(camera_ref) > 64)
			continue
		var/area/camera_area = camera.get_room_area()
		var/area_ref = !QDELETED(camera_area) ? REF(camera_area) : null
		var/area_name = sanitize_snapshot_text(camera_area?.name)
		if(!length(area_name))
			area_name = "Unknown"
		var/camera_name = sanitize_snapshot_text(camera.c_tag)
		if(!length(camera_name))
			camera_name = "Camera"

		destinations += list(list(
			"ref" = camera_ref,
			"kind" = "camera",
			"name" = camera_name,
			"area" = area_name,
		))

		if(!istext(area_ref) || length(area_ref) > 64 || (area_ref in seen_areas))
			continue
		seen_areas += area_ref
		destinations += list(list(
			"ref" = area_ref,
			"kind" = "area",
			"name" = area_name,
			"area" = area_name,
		))
	return list(
		"destinations" = destinations,
		"truncated" = FALSE,
	)

/datum/controller/subsystem/ai_agent/proc/prepare_tick_camera_destinations(list/camera, list/destinations, truncated)
	var/list/result = camera.Copy()
	result -= "destinations"
	result -= "destinations_delta"
	result -= "destinations_truncated"

	if(!camera_destinations_initialized || truncated != last_camera_destinations_truncated)
		result["destinations"] = destinations
		result["destinations_truncated"] = truncated
		return result

	if(json_encode(destinations) == json_encode(last_camera_destinations))
		return result

	if(length(destinations) == length(last_camera_destinations))
		for(var/index in 1 to length(destinations))
			if(destinations[index]["ref"] != last_camera_destinations[index]["ref"])
				result["destinations"] = destinations
				result["destinations_truncated"] = truncated
				return result

	var/list/previous_by_ref = list()
	var/list/current_refs = list()
	for(var/list/previous_destination as anything in last_camera_destinations)
		previous_by_ref[previous_destination["ref"]] = previous_destination
	for(var/list/destination as anything in destinations)
		var/ref = destination["ref"]
		current_refs += ref

	var/list/upsert = list()
	for(var/list/destination as anything in destinations)
		var/ref = destination["ref"]
		var/list/previous_destination = previous_by_ref[ref]
		if(!previous_destination || json_encode(previous_destination) != json_encode(destination))
			upsert += list(destination)

	var/list/remove = list()
	for(var/list/previous_destination as anything in last_camera_destinations)
		var/ref = previous_destination["ref"]
		if(!(ref in current_refs))
			remove += ref

	result["destinations_delta"] = list(
		"upsert" = upsert,
		"remove" = remove,
	)
	return result

/datum/controller/subsystem/ai_agent/proc/is_camera_visible_turf(turf/target)
	return target && SScameras.is_visible_by_cameras(target)

/datum/controller/subsystem/ai_agent/proc/get_eye_visible_turfs()
	var/mob/eye/camera/ai/eye = agent_ai?.eyeobj
	if(QDELETED(eye))
		return null
	return eye.get_visible_turfs()

/datum/controller/subsystem/ai_agent/proc/sanitize_snapshot_text(text)
	if(!istext(text))
		return null
	return strip_html_full(text, AI_AGENT_SNAPSHOT_TEXT_LIMIT)

/datum/controller/subsystem/ai_agent/proc/serialize_station_name()
	var/station_name = GLOB.station_name
	if(!istext(station_name))
		return null
	var/static/regex/control_characters = regex(@"[\x00-\x1f\x7f]", "g")
	station_name = control_characters.Replace(html_decode(station_name), "")
	var/plain_text = STRIP_HTML_FULL(station_name, length(station_name) + 1)
	if(!length_char(plain_text))
		return null
	return copytext_char(plain_text, 1, AI_AGENT_STATION_NAME_LIMIT + 1)

/datum/controller/subsystem/ai_agent/proc/build_tick_snapshot()
	// This runs only for scheduled ticks; subsystem wait and tick interval bound scan frequency.
	if(!can_perceive_camera())
		return null
	var/mob/eye/camera/ai/eye = agent_ai?.eyeobj
	var/turf/eye_turf = get_turf(eye)
	var/list/eye_visible_turfs = get_eye_visible_turfs()
	if(!eye_turf || !islist(eye_visible_turfs))
		return null

	var/list/visible_turfs = list()
	for(var/turf/seen_turf as anything in eye_visible_turfs)
		if(!is_camera_visible_turf(seen_turf))
			continue
		visible_turfs += seen_turf

	if(!length(visible_turfs))
		return null

	var/list/snapshot = list(
		"entities" = list(),
		"truncated" = FALSE,
	)
	snapshot_entity_refs = list()

	// Report visible emergencies first, then crew and doors, in the eye's turf order.
	for(var/turf/seen_turf as anything in visible_turfs)
		var/list/candidate_turfs = list(seen_turf)
		for(var/direction in list(NORTH, SOUTH, EAST, WEST))
			var/turf/neighbor = get_step(seen_turf, direction)
			if(neighbor)
				candidate_turfs += neighbor
		for(var/turf/candidate_turf as anything in candidate_turfs)
			for(var/atom/target as anything in candidate_turf)
				if(!is_snapshot_alarm(target) || get_snapshot_entity_turf(target) != seen_turf)
					continue
				var/list/alarm_state = snapshot_alarm_state(target)
				if(!length(alarm_state))
					continue
				if(!append_snapshot_entity(snapshot, target, "alarm", alarm_state, eye, visible_turfs))
					return snapshot

	for(var/turf/seen_turf as anything in visible_turfs)
		for(var/atom/target as anything in seen_turf)
			if(istype(target, /mob/living))
				var/mob/living/crew = target
				// Include visible NPCs and wildlife, which may have neither a mind nor an AI controller.
				if(crew == agent_ai || crew.invisibility > eye.see_invisible)
					continue
				var/list/state = list()
				if(crew.stat == DEAD)
					state += "dead"
				else if(crew.health <= crew.crit_threshold)
					state += "crit"
				if(!append_snapshot_entity(snapshot, crew, "crew", state, eye, visible_turfs))
					return snapshot
			else if(istype(target, /obj/structure/blob))
				if(target.invisibility > eye.see_invisible)
					continue
				if(!append_snapshot_entity(snapshot, target, "other", list(), eye, visible_turfs))
					return snapshot
			else if(istype(target, /obj/machinery/door/airlock))
				var/obj/machinery/door/airlock/airlock = target
				if(airlock.invisibility > eye.see_invisible)
					continue
				var/list/state = list(airlock.density ? "closed" : "open")
				if(airlock.locked)
					state += "bolted"
				if(airlock.isElectrified())
					state += "electrified"
				if(!append_snapshot_entity(snapshot, airlock, "airlock", state, eye, visible_turfs))
					return snapshot

	return snapshot

/datum/controller/subsystem/ai_agent/proc/is_snapshot_alarm(atom/target)
	return istype(target, /obj/machinery/firealarm) || \
		istype(target, /obj/machinery/airalarm) || \
		istype(target, /obj/machinery/power/apc)

/datum/controller/subsystem/ai_agent/proc/snapshot_alarm_state(atom/target)
	var/list/state = list()
	if(istype(target, /obj/machinery/firealarm))
		var/obj/machinery/firealarm/fire_alarm = target
		if(fire_alarm.panel_open || (fire_alarm.machine_stat & NOPOWER) || (fire_alarm.obj_flags & EMAGGED))
			return state
		if(fire_alarm.my_area?.fire || LAZYLEN(fire_alarm.my_area?.active_firelocks))
			state += "fire"
	else if(istype(target, /obj/machinery/airalarm))
		var/obj/machinery/airalarm/air_alarm = target
		if(air_alarm.panel_open || (air_alarm.machine_stat & (NOPOWER|BROKEN)) || air_alarm.shorted)
			return state
		if(air_alarm.danger_level || air_alarm.area_danger)
			state += "atmos"
	else if(istype(target, /obj/machinery/power/apc))
		var/obj/machinery/power/apc/apc = target
		var/datum/alarm_handler/alarm_manager = apc.alarm_manager
		if(alarm_manager && LAZYLEN(LAZYACCESS(alarm_manager.sent_alarms, ALARM_POWER)))
			state += "power"
	return state

/datum/controller/subsystem/ai_agent/proc/get_snapshot_entity_turf(atom/target)
	if(istype(target, /obj/machinery/power/apc))
		return get_turf_pixel(target)
	return get_turf(target)

/datum/controller/subsystem/ai_agent/proc/append_snapshot_entity(list/snapshot, atom/target, kind, list/state, \
		mob/eye/camera/ai/eye, list/visible_turfs)
	var/turf/entity_turf = get_snapshot_entity_turf(target)
	if(!entity_turf || !(entity_turf in visible_turfs) || target.invisibility > eye.see_invisible)
		return TRUE
	var/ref = REF(target)
	if(!istext(ref) || length(ref) > 64)
		return TRUE
	var/entity_name = target.name
	var/job
	if(ishuman(target))
		var/mob/living/carbon/human/human = target
		entity_name = human.get_visible_name()
		job = human.get_assignment("Unknown", "Unknown")
	else if(ismob(target))
		var/mob/target_mob = target
		job = target_mob.mind?.assigned_role?.title
	entity_name = sanitize_snapshot_text(entity_name)
	if(!length(entity_name))
		entity_name = "Unknown"
	if(istext(job))
		job = sanitize_snapshot_text(job)
	var/list/entities = snapshot["entities"]
	if(length(entities) >= AI_AGENT_MAX_SNAPSHOT_ENTITIES)
		snapshot["truncated"] = TRUE
		return FALSE
	var/list/entity = list(
		"ref" = ref,
		"kind" = kind,
		"name" = entity_name,
		"x" = entity_turf.x,
		"y" = entity_turf.y,
		"state" = state,
	)
	if(istext(job))
		entity["job"] = job
	entities += list(entity)
	snapshot_entity_refs[ref] = TRUE
	return TRUE

/datum/controller/subsystem/ai_agent/proc/build_tick_payload()
	var/list/camera = build_tick_camera()
	if(!islist(camera))
		if(!camera_location_failure_reported)
			report_failure("AI agent camera has no visible location; retrying at the normal tick interval.")
			camera_location_failure_reported = TRUE
		// Camera coverage is local state, not a failed remote request. Check it
		// again at the normal cadence instead of applying exponential backoff.
		retry_delay = 1 SECONDS
		next_request_time = world.time + CONFIG_GET(number/ai_agent_tick_interval_ds)
		return null
	camera_location_failure_reported = FALSE
	var/list/laws = serialize_laws(agent_ai?.laws)
	var/list/status = serialize_status(agent_ai)
	var/list/snapshot = build_tick_snapshot()
	if(isnull(laws) || isnull(status) || !islist(snapshot))
		report_failure("AI agent cannot serialize a complete lawset, status, or camera snapshot; \
			retrying with backoff.")
		schedule_retry()
		return null
	var/list/payload = list("laws" = laws, "status" = status, "camera" = camera, "snapshot" = snapshot)
	var/station_name = serialize_station_name()
	if(!isnull(station_name))
		payload["station_name"] = station_name
	return payload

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

#undef AI_AGENT_MAX_SNAPSHOT_ENTITIES
#undef AI_AGENT_SNAPSHOT_TEXT_LIMIT
#undef AI_AGENT_STATION_NAME_LIMIT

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
	var/list/snapshot = payload["snapshot"]
	if(!islist(snapshot))
		return null
	other_fields -= "snapshot"
	var/list/action_results = islist(payload["action_results"]) ? payload["action_results"] : list()
	other_fields -= "action_results"
	var/list/camera = payload["camera"]
	var/camera_json = ""
	if(islist(camera) && ("destinations_truncated" in camera))
		other_fields -= "camera"
		var/list/camera_fields = camera.Copy()
		camera_fields -= "destinations_truncated"
		var/camera_prefix = length(camera_fields) ? "[copytext(json_encode(camera_fields), 1, -1)]," : "{"
		camera_json = ",\"camera\":[camera_prefix]\"destinations_truncated\":[camera["destinations_truncated"] ? "true" : "false"]}"
	var/list/status_fields = status.Copy()
	status_fields -= "carded"
	status_fields -= "shunted"
	var/status_prefix = length(status_fields) ? "[copytext(json_encode(status_fields), 1, -1)]," : "{"
	var/list/snapshot_fields = snapshot.Copy()
	snapshot_fields -= "truncated"
	var/snapshot_prefix = length(snapshot_fields) ? "[copytext(json_encode(snapshot_fields), 1, -1)]," : "{"
	var/other_json = json_encode(other_fields)
	var/action_results_json = encode_action_results(action_results)
	var/status_json = "[status_prefix]\"carded\":[status["carded"] ? "true" : "false"], \
		\"shunted\":[status["shunted"] ? "true" : "false"]}"
	var/snapshot_json = "[snapshot_prefix]\"truncated\":[snapshot["truncated"] ? "true" : "false"]}"
	return "[copytext(other_json, 1, -1)][camera_json],\"action_results\":[action_results_json],\"status\":[status_json],\"snapshot\":[snapshot_json]}"

/datum/controller/subsystem/ai_agent/proc/encode_action_results(list/action_results)
	var/list/encoded_results = list()
	for(var/action_result_entry in action_results)
		if(!islist(action_result_entry))
			continue
		var/list/action_result = action_result_entry
		var/list/other_fields = action_result.Copy()
		if(!CONFIG_GET(flag/ai_agent_examine_enabled))
			other_fields -= "examine_text"
		var/list/crew_monitor = other_fields["crew_monitor"]
		other_fields -= "crew_monitor"
		var/list/alert_list = other_fields["alert_list"]
		other_fields -= "alert_list"
		var/success = other_fields["ok"]
		other_fields -= "ok"
		var/result_prefix = length(other_fields) ? "[copytext(json_encode(other_fields), 1, -1)]," : "{"
		var/crew_monitor_json = islist(crew_monitor) ? encode_agent_crew_monitor(crew_monitor) : null
		var/crew_monitor_field = istext(crew_monitor_json) ? "\"crew_monitor\":[crew_monitor_json]," : ""
		var/alert_list_json = islist(alert_list) ? encode_agent_alert_list(alert_list) : null
		var/alert_list_field = istext(alert_list_json) ? "\"alert_list\":[alert_list_json]," : ""
		encoded_results += "[result_prefix][crew_monitor_field][alert_list_field]\"ok\":[success ? "true" : "false"]}"
	return "\[[jointext(encoded_results, ",")]]"

/// Encode nested sensor integrity flags as JSON booleans rather than DM numbers.
/datum/controller/subsystem/ai_agent/proc/encode_agent_crew_monitor(list/crew_monitor)
	var/list/crew = crew_monitor["crew"]
	if(!islist(crew))
		return null
	var/list/encoded_entries = list()
	for(var/list/entry as anything in crew)
		if(!islist(entry) || !isnum(entry["sensor_broken"]))
			return null
		var/list/entry_fields = entry.Copy()
		var/sensor_broken = entry_fields["sensor_broken"]
		entry_fields -= "sensor_broken"
		var/entry_prefix = length(entry_fields) ? "[copytext(json_encode(entry_fields), 1, -1)]," : "{"
		encoded_entries += "[entry_prefix]\"sensor_broken\":[sensor_broken ? "true" : "false"]}"
	var/encoded_crew = jointext(encoded_entries, ",")
	return "{\"crew\":\[[encoded_crew]]}"

/// Encode the AI alert list into the JSON format used in tick responses.
/datum/controller/subsystem/ai_agent/proc/encode_agent_alert_list(list/alert_list)
	var/list/alarms = alert_list["alarms"]
	if(!islist(alarms) || !isnum(alert_list["truncated"]))
		return null
	var/list/fields = alert_list.Copy()
	var/truncated = fields["truncated"]
	fields -= "truncated"
	var/prefix = length(fields) ? "[copytext(json_encode(fields), 1, -1)]," : "{"
	return "[prefix]\"truncated\":[truncated ? "true" : "false"]}"

/datum/controller/subsystem/ai_agent/proc/begin_tick()
	if(IsAdminAdvancedProcCall() || in_flight_request || !can_send_tick())
		return
	var/list/payload = build_tick_payload()
	if(!islist(payload))
		return
	if(!islist(payload["status"]) || !islist(payload["snapshot"]))
		report_failure("AI agent tick has no complete status or snapshot; retrying with backoff.")
		schedule_retry()
		return
	var/list/camera = payload["camera"]
	var/has_camera_destinations = islist(camera) && ("destinations" in camera)
	var/list/camera_destinations
	var/camera_destinations_truncated = FALSE
	if(has_camera_destinations)
		camera_destinations = camera["destinations"]
		camera_destinations = camera_destinations.Copy()
		camera_destinations_truncated = camera["destinations_truncated"]
		payload["camera"] = prepare_tick_camera_destinations(camera, camera_destinations, camera_destinations_truncated)
	var/tick_id = next_tick_id++
	agent_ai.observe_agent_laws()
	agent_ai.trim_agent_events()
	var/list/events = agent_ai.pending_events.Copy()
	var/dropped_events = agent_ai.dropped_events
	payload["events"] = events
	payload["dropped_events"] = dropped_events
	payload["action_results"] = pending_action_results.Copy()
	payload["version"] = 1
	payload["tick_id"] = tick_id
	payload["round_id"] = round_id
	if(CONFIG_GET(flag/ai_agent_personality_presets) && personality_presets_pending)
		if(!length(personality_presets))
			report_failure("AI agent personality presets are invalid; tick not sent.")
			schedule_retry()
			return
		payload["personality_presets"] = personality_presets
	var/body = encode_tick_payload(payload)
	while(length(body) > 65536 && length(events))
		events.Cut(1, 2)
		payload["dropped_events"] = ++dropped_events
		body = encode_tick_payload(payload)
	var/index = 1
	if(length(body) > 65536 && has_camera_destinations)
		var/low = 0
		var/high = length(camera_destinations)
		var/original_destination_count = length(camera_destinations)
		var/best_count = -1
		var/best_body
		while(low <= high)
			var/count = round((low + high) / 2)
			var/list/candidate_destinations = list()
			index = 1
			while(index <= count)
				candidate_destinations += list(camera_destinations[index])
				index++
			var/candidate_truncated = camera_destinations_truncated || count < original_destination_count
			payload["camera"] = prepare_tick_camera_destinations(camera, candidate_destinations, candidate_truncated)
			var/candidate_body = encode_tick_payload(payload)
			if(length(candidate_body) <= 65536)
				best_count = count
				best_body = candidate_body
				low = count + 1
			else
				high = count - 1
		if(best_count >= 0)
			var/list/bounded_destinations = list()
			index = 1
			while(index <= best_count)
				bounded_destinations += list(camera_destinations[index])
				index++
			camera_destinations = bounded_destinations
			camera_destinations_truncated = camera_destinations_truncated || best_count < original_destination_count
			payload["camera"] = prepare_tick_camera_destinations(camera, camera_destinations, camera_destinations_truncated)
			body = best_body
	if(length(body) > 65536)
		report_failure("AI agent tick exceeds the protocol body limit; retrying with backoff.")
		schedule_retry()
		return
	start_request("tick", body, tick_id)
	if(in_flight_request && in_flight_ai == agent_ai)
		if(has_camera_destinations)
			in_flight_camera_destinations = camera_destinations
			in_flight_camera_destinations_truncated = camera_destinations_truncated
			in_flight_camera_destinations_included = TRUE
		in_flight_events = events
		in_flight_dropped_events = dropped_events
		in_flight_action_results = pending_action_results
		pending_action_results = list()
		agent_ai.pending_events = list()
		agent_ai.dropped_events = 0

/// Restore failed batches ahead of new arrivals, applying the same oldest-drop cap.
/datum/controller/subsystem/ai_agent/proc/restore_tick_events()
	if(QDELETED(in_flight_ai) || in_flight_ai != agent_ai || in_flight_generation != round_generation)
		return
	agent_ai.pending_events = in_flight_events + agent_ai.pending_events
	agent_ai.dropped_events += in_flight_dropped_events
	agent_ai.trim_agent_events()
	pending_action_results = in_flight_action_results + pending_action_results
	if(length(pending_action_results) > AI_AGENT_MAX_ACTION_RESULTS)
		pending_action_results.Cut(AI_AGENT_MAX_ACTION_RESULTS + 1)

/datum/controller/subsystem/ai_agent/proc/finish_tick(datum/http_response/response)
	if(in_flight_generation != round_generation)
		return
	var/valid = FALSE
	var/list/actions
	if(!response.errored && response.status_code == 200 && istext(response.body) && length(response.body) <= 65536)
		try
			var/list/body = json_decode(response.body)
			if(islist(body) && length(body) == 3 && body["version"] == 1 && \
				isnum(body["tick_id"]) && body["tick_id"] > 0 && body["tick_id"] == in_flight_tick_id)
				actions = body["actions"]
				valid = islist(actions)
				if(valid)
					for(var/action_index in 1 to min(length(actions), AI_AGENT_MAX_ACTIONS))
						if(!islist(actions[action_index]))
							valid = FALSE
							break
		catch
			valid = FALSE
	if(!valid)
		camera_destinations_initialized = FALSE
		personality_presets_pending = TRUE
		restore_tick_events()
		report_failure("AI agent tick failed or returned an invalid response; retrying with backoff.")
		schedule_retry()
		return
	if(in_flight_camera_destinations_included)
		last_camera_destinations = in_flight_camera_destinations
		last_camera_destinations_truncated = in_flight_camera_destinations_truncated
		camera_destinations_initialized = TRUE
	personality_presets_pending = FALSE
	last_tick_response_at = world.time
	last_tick_response_id = in_flight_tick_id
	// Receipt acknowledges the event batch even if the AI became unable to act while waiting.
	var/mob/living/silicon/ai/agent_controlled/batch_ai = in_flight_ai
	var/batch_generation = in_flight_generation
	var/batch_control_generation = in_flight_control_generation
	if(can_execute_action_batch(batch_ai, batch_generation, batch_control_generation))
		var/list/results
		if(!in_flight_actions_enabled || !actions_enabled || in_flight_action_generation != action_generation)
			results = reject_disabled_actions(actions)
		else
			results = handle_tick_actions(actions)
		for(var/list/action_result as anything in results)
			action_result["response_tick_id"] = in_flight_tick_id
		if(!can_execute_action_batch(batch_ai, batch_generation, batch_control_generation))
			return
		pending_action_results = results
	if(batch_generation != round_generation)
		return
	retry_delay = 1 SECONDS
	next_request_time = world.time + CONFIG_GET(number/ai_agent_tick_interval_ds)

/datum/controller/subsystem/ai_agent/proc/can_execute_action_batch(mob/living/silicon/ai/agent_controlled/batch_ai, batch_generation, batch_control_generation)
	return batch_generation == round_generation && agent_ai == batch_ai && can_send_tick() && !batch_ai.key && \
		batch_ai.control_generation == batch_control_generation

/// Keep the v1 action allowlist and handler names together.
/datum/controller/subsystem/ai_agent/proc/get_action_handler(action_type)
	var/static/list/action_handlers = list(
		"say_radio" = "handle_agent_say_radio",
		"ai_announcement" = "handle_agent_announcement",
		"state_laws" = "handle_agent_state_laws",
		"crew_manifest" = "handle_agent_crew_manifest",
		"crew_monitor" = "handle_agent_crew_monitor",
		"alert_list" = "handle_agent_alert_list",
		"pda_message" = "handle_agent_pda_message",
		"jump_to_camera" = "handle_agent_jump_to_camera",
		"track_mob" = "handle_agent_track_mob",
		"examine" = "handle_agent_examine",
		"toggle_door_open" = "handle_agent_toggle_door_open",
		"toggle_door_bolt" = "handle_agent_toggle_door_bolt",
		"set_door_electrified" = "handle_agent_set_door_electrified",
	)
	return action_handlers[action_type]

/// Shared ref resolver for action handlers. Keep target type and visibility checks at the dispatch boundary.
/datum/controller/subsystem/ai_agent/proc/resolve_action_target(target_ref, expected_type, check_visibility = TRUE)
	if(!istext(target_ref) || !length(target_ref) || length(target_ref) > 64)
		return list("reason" = "invalid_ref")
	if(QDELETED(agent_ai) || agent_ai.stat == DEAD)
		return list("reason" = "dead")
	var/atom/target = locate(target_ref)
	if(QDELETED(target) || !istype(target, expected_type))
		return list("reason" = "invalid_ref")
	if(check_visibility && !agent_ai.can_see(target))
		return list("reason" = "not_visible")
	return list("target" = target)

/datum/controller/subsystem/ai_agent/proc/action_on_cooldown(action_type, target_ref)
	var/cooldown_key = "[action_type]:[target_ref]"
	var/expiry = action_cooldowns[cooldown_key]
	if(isnum(expiry) && world.time < expiry)
		return TRUE
	for(var/index = length(action_cooldowns), index >= 1, index--)
		var/key = action_cooldowns[index]
		if(action_cooldowns[key] <= world.time)
			action_cooldowns.Cut(index, index + 1)
	return FALSE

/datum/controller/subsystem/ai_agent/proc/start_action_cooldown(action_type, target_ref, cooldown)
	var/cooldown_key = "[action_type]:[target_ref]"
	action_cooldowns[cooldown_key] = world.time + cooldown

/datum/controller/subsystem/ai_agent/proc/action_cooldown_target(list/action, action_type)
	// Targeted world actions cool independently; communications share a per-action cooldown.
	if(action_type == "track_mob")
		return action["mob_ref"]
	if(action_type == "jump_to_camera" || action_type == "examine")
		return action["target_ref"]
	if(action_type in list("toggle_door_open", "toggle_door_bolt", "set_door_electrified"))
		return action["door_ref"]
	return null

/datum/controller/subsystem/ai_agent/proc/handle_agent_action_disabled(list/action, action_index)
	return list(
		"action_index" = action_index,
		"type" = action["type"],
		"ok" = FALSE,
		"reason" = "disabled",
	)

/datum/controller/subsystem/ai_agent/proc/agent_action_result(action_type, action_index, success, reason)
	var/list/result = list(
		"action_index" = action_index,
		"type" = action_type,
		"ok" = success,
	)
	if(!success)
		result["reason"] = reason
	return result

/datum/controller/subsystem/ai_agent/proc/resolve_agent_airlock(door_ref)
	var/list/resolution = resolve_action_target(door_ref, /obj/machinery/door/airlock)
	if(!resolution["target"])
		return resolution
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	var/obj/machinery/door/airlock/airlock = resolution["target"]
	if(ai.incapacitated || ai.control_disabled || !ai.can_interact_with(airlock) || \
		!airlock.canAIControl(ai) || (airlock.obj_flags & EMAGGED))
		return list("reason" = "failed")
	return list("target" = airlock)

/datum/controller/subsystem/ai_agent/proc/handle_agent_toggle_door_open(list/action, action_index)
	var/list/resolution = resolve_agent_airlock(action["door_ref"])
	if(!resolution["target"])
		return agent_action_result("toggle_door_open", action_index, FALSE, resolution["reason"])
	var/obj/machinery/door/airlock/airlock = resolution["target"]
	var/was_dense = airlock.density
	airlock.AIShiftClick(agent_ai)
	if(airlock.density == was_dense)
		return agent_action_result("toggle_door_open", action_index, FALSE, "failed")
	return agent_action_result("toggle_door_open", action_index, TRUE)

/datum/controller/subsystem/ai_agent/proc/handle_agent_toggle_door_bolt(list/action, action_index)
	var/list/resolution = resolve_agent_airlock(action["door_ref"])
	if(!resolution["target"])
		return agent_action_result("toggle_door_bolt", action_index, FALSE, resolution["reason"])
	var/obj/machinery/door/airlock/airlock = resolution["target"]
	var/was_locked = airlock.locked
	airlock.AICtrlClick(agent_ai)
	if(airlock.locked == was_locked)
		return agent_action_result("toggle_door_bolt", action_index, FALSE, "failed")
	var/message = "[key_name(agent_ai)] [airlock.locked ? "bolted" : "unbolted"] [airlock]."
	log_game(message)
	message_admins(message)
	return agent_action_result("toggle_door_bolt", action_index, TRUE)

/datum/controller/subsystem/ai_agent/proc/handle_agent_set_door_electrified(list/action, action_index)
	var/list/resolution = resolve_agent_airlock(action["door_ref"])
	if(!resolution["target"])
		return agent_action_result("set_door_electrified", action_index, FALSE, resolution["reason"])
	var/obj/machinery/door/airlock/airlock = resolution["target"]
	var/should_electrify = action["state"]
	if(airlock.isElectrified() == should_electrify)
		return agent_action_result("set_door_electrified", action_index, TRUE)
	airlock.ai_click_alt(agent_ai)
	if(airlock.isElectrified() != should_electrify)
		return agent_action_result("set_door_electrified", action_index, FALSE, "failed")
	var/message = "[key_name(agent_ai)] [should_electrify ? "electrified" : "unelectrified"] [airlock]."
	log_game(message)
	message_admins(message)
	return agent_action_result("set_door_electrified", action_index, TRUE)

/datum/controller/subsystem/ai_agent/proc/handle_agent_say_radio(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("say_radio", action_index, FALSE, "dead")
	var/obj/item/radio/headset/silicon/ai/ai_radio = ai.radio
	if(QDELETED(ai_radio) || !ai.radio_enabled || !ai_radio.is_on() || !ai_radio.get_broadcasting() || ai_radio.wires.is_cut(WIRE_TX))
		return agent_action_result("say_radio", action_index, FALSE, "failed")
	if(is_within_radio_jammer_range(ai_radio) && !(ai_radio.special_channels & RADIO_SPECIAL_SYNDIE))
		return agent_action_result("say_radio", action_index, FALSE, "network_unavailable")

	var/channel = action["channel"]
	if(channel == RADIO_CHANNEL_COMMON)
		if(ai_radio.get_frequency() != FREQ_COMMON)
			return agent_action_result("say_radio", action_index, FALSE, "invalid_channel")
	else if(!(channel in ai_radio.channels) || !ai_radio.channels[channel])
		return agent_action_result("say_radio", action_index, FALSE, "invalid_channel")

	var/message = trim(ai.sanitize_agent_text(action["message"], 500))
	if(!length(message))
		return agent_action_result("say_radio", action_index, FALSE, "invalid_args")
	if(is_ic_filtered(message) || is_soft_ic_filtered(message))
		return agent_action_result("say_radio", action_index, FALSE, "invalid_args")

	if(ai.get_message_mods(message, list()) != message || findtext(message, "*"))
		return agent_action_result("say_radio", action_index, FALSE, "invalid_args")
	var/list/message_mods = channel == RADIO_CHANNEL_COMMON ? list(MODE_HEADSET = TRUE) : list(RADIO_EXTENSION = channel)
	var/list/transmission = list("accepted" = null)
	message_mods["ai_agent_transmission"] = transmission
	if(!ai.say(message, message_mods = message_mods))
		return agent_action_result("say_radio", action_index, FALSE, "failed")
	if(isnull(transmission["accepted"]))
		return agent_action_result("say_radio", action_index, FALSE, "failed")
	if(!transmission["accepted"])
		return agent_action_result("say_radio", action_index, FALSE, "network_unavailable")
	return agent_action_result("say_radio", action_index, TRUE)

/datum/controller/subsystem/ai_agent/proc/handle_agent_state_laws(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("state_laws", action_index, FALSE, "dead")
	var/reason = agent_state_laws_unavailable_reason(ai)
	if(reason)
		return agent_action_result("state_laws", action_index, FALSE, reason)
	if(ai.agent_law_statement_locked())
		return agent_action_result("state_laws", action_index, FALSE, "cooldown")
	ai.statelaws()
	return agent_action_result("state_laws", action_index, TRUE)

/// Return the same data used by the in-game CrewManifest UI to an authorized AI.
/datum/controller/subsystem/ai_agent/proc/handle_agent_crew_manifest(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("crew_manifest", action_index, FALSE, "dead")
	if(!ai.is_agent_controlled || ai.client || ai.key)
		return agent_action_result("crew_manifest", action_index, FALSE, "disabled")
	var/list/manifest_data = get_agent_crew_manifest()
	if(!islist(manifest_data))
		return agent_action_result("crew_manifest", action_index, FALSE, "failed")
	var/list/result = agent_action_result("crew_manifest", action_index, TRUE)
	result["crew_manifest"] = manifest_data
	return result

/// Return the sensor-limited data used by the in-game AI Crew Monitor to an authorized, clientless AI.
/datum/controller/subsystem/ai_agent/proc/handle_agent_crew_monitor(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("crew_monitor", action_index, FALSE, "dead")
	if(!ai.is_agent_controlled || ai.client || ai.key)
		return agent_action_result("crew_monitor", action_index, FALSE, "disabled")
	if(ai.incapacitated || ai.control_disabled)
		return agent_action_result("crew_monitor", action_index, FALSE, "failed")
	var/list/monitor_data = get_agent_crew_monitor(ai)
	if(!islist(monitor_data))
		return agent_action_result("crew_monitor", action_index, FALSE, "failed")
	var/list/result = agent_action_result("crew_monitor", action_index, TRUE)
	result["crew_monitor"] = monitor_data
	return result

/// Read the same cached sensor rows served to the AI's Crew Monitor UI, excluding UI-only icons.
/datum/controller/subsystem/ai_agent/proc/get_agent_crew_monitor(mob/living/silicon/ai/agent_controlled/ai)
	var/turf/ai_turf = get_turf(ai)
	if(!ai_turf || QDELETED(GLOB.crewmonitor))
		return null
	var/list/ui_entries = GLOB.crewmonitor.update_data(ai_turf.z)
	if(!islist(ui_entries))
		return null
	return serialize_agent_crew_monitor(ui_entries)

/datum/controller/subsystem/ai_agent/proc/serialize_agent_crew_monitor(list/ui_entries)
	var/list/crew = list()
	for(var/list/ui_entry as anything in ui_entries)
		if(length(crew) >= AI_AGENT_MAX_CREW_MONITOR_ENTRIES)
			break
		if(!islist(ui_entry))
			continue
		var/ref = ui_entry["ref"]
		if(!istext(ref) || !length(ref) || length(ref) > 64)
			continue
		var/mob/living/carbon/human/sensor_subject = locate(ref)
		if(QDELETED(sensor_subject) || REF(sensor_subject) != ref)
			continue
		var/obj/item/clothing/under/uniform = sensor_subject.w_uniform
		if(!istype(uniform) || uniform.has_sensor == NO_SENSORS || uniform.sensor_mode <= SENSOR_OFF)
			continue

		var/name = sanitize_crew_monitor_text(ui_entry["name"])
		if(!length(name))
			name = "Unknown"
		var/sensor_broken = uniform.has_sensor == BROKEN_SENSORS
		var/list/entry = list(
			"ref" = ref,
			"name" = name,
			"sensor_broken" = sensor_broken,
		)
		var/assignment = sanitize_crew_monitor_text(ui_entry["assignment"])
		if(istext(assignment))
			entry["assignment"] = assignment
		var/status
		if(isnum(ui_entry["life_status"]))
			switch(ui_entry["life_status"])
				if(STABLE)
					status = "stable"
				if(SOFT_CRIT)
					status = "soft_crit"
				if(HARD_CRIT)
					status = "hard_crit"
				if(DEAD)
					status = "dead"
		if(istext(status))
			entry["life_status"] = status
		for(var/reading in list("health", "oxydam", "toxdam", "burndam", "brutedam", "z_pos", "x_pos", "y_pos"))
			if(isnum(ui_entry[reading]))
				entry[reading] = ui_entry[reading]
		var/area = sanitize_crew_monitor_text(ui_entry["area"])
		if(istext(area))
			entry["area"] = area
		crew += list(entry)
	return list("crew" = crew)

/// Return the AI alert list including alarm trigger/clear and linked cameras.
/datum/controller/subsystem/ai_agent/proc/handle_agent_alert_list(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("alert_list", action_index, FALSE, "dead")
	if(!ai.is_agent_controlled || ai.client || ai.key)
		return agent_action_result("alert_list", action_index, FALSE, "disabled")
	if(ai.incapacitated || ai.control_disabled)
		return agent_action_result("alert_list", action_index, FALSE, "failed")
	var/list/alerts = get_agent_alert_list(ai)
	if(!islist(alerts))
		return agent_action_result("alert_list", action_index, FALSE, "failed")
	var/list/result = agent_action_result("alert_list", action_index, TRUE)
	result["alert_list"] = alerts
	return result

/// Read the AI's alert list from the alarm_listener, sanitizing text and cameras.
/datum/controller/subsystem/ai_agent/proc/get_agent_alert_list(mob/living/silicon/ai/agent_controlled/ai)
	var/datum/station_alert/alert_control = ai.alert_control
	if(QDELETED(alert_control) || QDELETED(alert_control.listener))
		return null
	var/list/alarms = alert_control.listener.alarms
	return serialize_agent_alert_list(alarms)

/// Serialize the alarm_listener's raw alarms data into agent-safe JSON-able entries.
/datum/controller/subsystem/ai_agent/proc/serialize_agent_alert_list(list/alarms)
	var/list/alert_categories = list()
	var/truncated = FALSE
	var/active_alert_count = 0
	for(var/alarm_type in list(ALARM_ATMOS, ALARM_FIRE, ALARM_POWER, ALARM_CAMERA, ALARM_BURGLAR, ALARM_MOTION))
		var/list/areas_for_type = islist(alarms) ? alarms[alarm_type] : null
		var/list/category_alerts = list()
		if(islist(areas_for_type))
			for(var/area_name in areas_for_type)
				if(active_alert_count >= AI_AGENT_MAX_ALERT_ENTRIES)
					truncated = TRUE
					break
				var/list/alarm_data = areas_for_type[area_name]
				if(!islist(alarm_data) || length(alarm_data) < 3 || !islist(alarm_data[3]))
					continue
				var/area/source_area = alarm_data[1]
				if(QDELETED(source_area))
					continue
				var/list/linked_cameras = alarm_data[2]
				var/list/sources = alarm_data[3]
				var/source_count = length(sources)
				if(source_count < 1)
					continue
				var/list/cameras = list()
				if(islist(linked_cameras))
					for(var/obj/machinery/camera/camera as anything in linked_cameras)
						if(QDELETED(camera))
							continue
						if(length(cameras) >= AI_AGENT_MAX_ALERT_CAMERAS)
							truncated = TRUE
							break
						var/clean_camera_name = sanitize_alert_text(camera.c_tag)
						if(!length(clean_camera_name))
							clean_camera_name = "Unknown"
						cameras += list(list(
							"ref" = REF(camera),
							"name" = clean_camera_name,
						))
				var/clean_area_name = sanitize_alert_text(get_area_name(source_area, TRUE))
				category_alerts += list(list(
					"area" = length(clean_area_name) ? clean_area_name : "Unknown",
					"sources" = source_count,
					"cameras" = cameras,
				))
				active_alert_count++
		alert_categories += list(list(
			"name" = alarm_type,
			"alerts" = category_alerts,
		))
	return list("alarms" = alert_categories, "truncated" = truncated)

/// Sanitize alert-related text (area names, camera labels) for agent safety.
/datum/controller/subsystem/ai_agent/proc/sanitize_alert_text(text)
	if(!istext(text))
		return null
	text = STRIP_HTML_FULL(html_decode(text), AI_AGENT_ALERT_TEXT_LIMIT)
	var/character_count = length_char(text)
	while(length(text) > 128 && character_count > 0)
		character_count--
		text = copytext_char(text, 1, character_count + 1)
	return text

/// Bound player-controlled labels and keep multibyte text safe for the request byte limit.
/datum/controller/subsystem/ai_agent/proc/sanitize_crew_monitor_text(text)
	if(!istext(text))
		return null
	text = STRIP_HTML_FULL(html_decode(text), AI_AGENT_CREW_MONITOR_TEXT_LIMIT)
	var/character_count = length_char(text)
	while(length(text) > 64 && character_count > 0)
		character_count--
		text = copytext_char(text, 1, character_count + 1)
	return text

#undef AI_AGENT_MAX_CREW_MONITOR_ENTRIES
#undef AI_AGENT_CREW_MONITOR_TEXT_LIMIT

/// Preserve each visible crew member's name/job association while dropping UI-only grouping.
/datum/controller/subsystem/ai_agent/proc/get_agent_crew_manifest()
	var/list/ui_data = GLOB.manifest.ui_data(agent_ai)
	var/list/departments = ui_data["manifest"]
	if(!islist(departments))
		return null
	var/list/crew = list()
	var/list/seen_crew = list()
	for(var/department in departments)
		var/list/department_crew = departments[department]
		for(var/list/member as anything in department_crew)
			if(!istext(member["name"]) || !istext(member["rank"]))
				continue
			var/member_key = json_encode(list(member["name"], member["rank"]))
			if(seen_crew[member_key])
				continue
			seen_crew[member_key] = TRUE
			crew += list(list(
				"name" = member["name"],
				"job" = member["rank"],
			))
	return list("crew" = crew)

/datum/controller/subsystem/ai_agent/proc/agent_state_laws_unavailable_reason(mob/living/silicon/ai/agent_controlled/ai)
	if(ai.incapacitated || ai.control_disabled || IS_UNCONSCIOUS(ai) || QDELETED(ai.laws) || !ai.can_speak())
		return "failed"
	if(length(ai.radiomod))
		var/obj/item/radio/headset/silicon/ai/ai_radio = ai.radio
		if(QDELETED(ai_radio) || !ai.radio_enabled || !ai_radio.is_on() || !ai_radio.get_broadcasting() || ai_radio.wires.is_cut(WIRE_TX))
			return "failed"
		var/list/message_mods = list()
		ai.get_message_mods("[ai.radiomod] Current Active Laws:", message_mods)
		var/channel = message_mods[RADIO_EXTENSION]
		if(!message_mods[MODE_HEADSET] && (!channel || !(channel in ai_radio.channels) || !ai_radio.channels[channel]))
			return "invalid_channel"
		if(is_within_radio_jammer_range(ai_radio) && !(ai_radio.special_channels & RADIO_SPECIAL_SYNDIE))
			return "network_unavailable"

/datum/controller/subsystem/ai_agent/proc/handle_agent_announcement(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("ai_announcement", action_index, FALSE, "dead")
	if(ai.incapacitated || ai.control_disabled)
		return agent_action_result("ai_announcement", action_index, FALSE, "failed")

	var/message = trim(ai.sanitize_agent_text(action["message"], 500))
	if(!length(message) || is_ic_filtered(message) || is_soft_ic_filtered(message))
		return agent_action_result("ai_announcement", action_index, FALSE, "invalid_args")
	var/list/words = list()
	for(var/raw_word in splittext(message, " "))
		var/word = LOWER_TEXT(trim(raw_word))
		if(length(word))
			words += word
	if(length(words) > 30)
		return agent_action_result("ai_announcement", action_index, FALSE, "invalid_args")
#ifdef AI_VOX
	for(var/word in words)
		if(!GLOB.vox_sounds[word])
			return agent_action_result("ai_announcement", action_index, FALSE, "invalid_args")
#endif
	if(GLOB.ai_agent_announcement_cooldown_until > world.time)
		return agent_action_result("ai_announcement", action_index, FALSE, "cooldown")

	var/turf/ai_turf = get_turf(ai)
	if(!ai_turf)
		return agent_action_result("ai_announcement", action_index, FALSE, "failed")
	var/list/players = list()
	for(var/mob/player_mob as anything in GLOB.player_list)
		var/turf/player_turf = get_turf(player_mob)
		if(is_valid_z_level(ai_turf, player_turf))
			players += player_mob

	GLOB.ai_agent_announcement_cooldown_until = world.time + AI_AGENT_ANNOUNCEMENT_COOLDOWN
	ai.last_announcement = message
	ai.log_message("made a vocal announcement with the following message: [message].", LOG_GAME)
	ai.log_talk(message, LOG_SAY, tag = "VOX Announcement")
#ifdef AI_VOX
	minor_announce(capitalize(message), "[ai.name] announces:", players = players, should_play_sound = CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(does_target_have_vox_off)))
	for(var/word in words)
		play_vox_word(word, ai_turf, null)
#else
	minor_announce(capitalize(message), "[ai.name] announces:", players = players)
#endif
	return agent_action_result("ai_announcement", action_index, TRUE)

/datum/controller/subsystem/ai_agent/proc/resolve_agent_messenger(target_ref)
	if(target_ref in GLOB.pda_messengers)
		return GLOB.pda_messengers[target_ref]
	var/mob/living/crew = locate(target_ref)
	var/mob/eye/camera/ai/eye = agent_ai?.eyeobj
	if(!can_perceive_camera() || !istype(crew) || crew == agent_ai || QDELETED(crew) || QDELETED(crew.mind) || QDELETED(eye) || \
		!isturf(crew.loc) || crew.invisibility > eye.see_invisible || \
		!is_camera_visible_turf(crew.loc) || !(crew.loc in get_eye_visible_turfs()))
		return null
	var/datum/computer_file/program/messenger/recipient
	for(var/messenger_ref in GLOB.pda_messengers)
		var/datum/computer_file/program/messenger/candidate = GLOB.pda_messengers[messenger_ref]
		if(QDELETED(candidate) || QDELETED(candidate.computer) || candidate.invisible || candidate.computer.loc != crew)
			continue
		if(recipient)
			return null
		recipient = candidate
	return recipient

/datum/controller/subsystem/ai_agent/proc/handle_agent_pda_message(list/action, action_index)
	var/mob/living/silicon/ai/agent_controlled/ai = agent_ai
	if(QDELETED(ai) || ai.stat == DEAD)
		return agent_action_result("pda_message", action_index, FALSE, "dead")
	if(ai.incapacitated || ai.control_disabled)
		return agent_action_result("pda_message", action_index, FALSE, "failed")

	var/target_ref = action["target_ref"]
	var/datum/computer_file/program/messenger/target_messenger = resolve_agent_messenger(target_ref)
	if(QDELETED(target_messenger) || QDELETED(target_messenger.computer) || target_messenger.invisible)
		return agent_action_result("pda_message", action_index, FALSE, "invalid_ref")
	if(!target_messenger.sending_and_receiving)
		return agent_action_result("pda_message", action_index, FALSE, "failed")
	if(is_within_radio_jammer_range(ai))
		return agent_action_result("pda_message", action_index, FALSE, "network_unavailable")

	var/message = trim(ai.sanitize_agent_text(action["message"], 500))
	if(!length(message) || is_ic_filtered_for_pdas(message) || is_soft_ic_filtered_for_pdas(message))
		return agent_action_result("pda_message", action_index, FALSE, "invalid_args")

	var/datum/signal/subspace/messaging/tablet_message/signal = new(ai, list(
		"fakename" = ai.name,
		"fakejob" = "Artificial Intelligence",
		"message" = html_encode(message),
		"targets" = list(target_messenger),
		"ref" = null,
		"rigged" = FALSE,
		"everyone" = FALSE,
		"automated" = TRUE,
	))
	var/batch_generation = round_generation
	var/batch_control_generation = ai.control_generation
	var/delivered = send_agent_pda_signal(signal)
	if(!can_execute_action_batch(ai, batch_generation, batch_control_generation))
		return agent_action_result("pda_message", action_index, FALSE, "failed")
	if(!delivered)
		return agent_action_result("pda_message", action_index, FALSE, "network_unavailable")

	ai.log_talk(message, LOG_PDA, tag = "Agent PDA: [ai.name] to [get_messenger_name(target_messenger)]")
	return agent_action_result("pda_message", action_index, TRUE)

/datum/controller/subsystem/ai_agent/proc/send_agent_pda_signal(datum/signal/subspace/messaging/tablet_message/signal)
	signal.send_to_receivers()
	return signal.data["done"]

/datum/controller/subsystem/ai_agent/proc/valid_action_args(list/action, action_type)
	var/static/list/required_fields = list(
		"say_radio" = list("channel", "message"),
		"ai_announcement" = list("message"),
		"state_laws" = list(),
		"crew_manifest" = list(),
		"crew_monitor" = list(),
		"pda_message" = list("target_ref", "message"),
		"jump_to_camera" = list("target_ref"),
		"track_mob" = list("mob_ref"),
		"examine" = list("target_ref"),
		"toggle_door_open" = list("door_ref"),
		"toggle_door_bolt" = list("door_ref"),
		"set_door_electrified" = list("door_ref", "state"),
	)
	var/list/fields = required_fields[action_type]
	if(!islist(fields) || length(action) != length(fields) + 1)
		return FALSE
	for(var/field in fields)
		if(field == "message")
			if(!istext(action[field]) || length_char(action[field]) > 500)
				return FALSE
		else if(findtext(field, "_ref"))
			if(!istext(action[field]) || !length(action[field]) || length(action[field]) > 64)
				return FALSE
		else if(field == "channel")
			if(!istext(action[field]) || !length(action[field]) || length(action[field]) > 64)
				return FALSE
		else if(field == "state" && (!isnum(action[field]) || !(action[field] in list(FALSE, TRUE))))
			return FALSE
	return TRUE

/datum/controller/subsystem/ai_agent/proc/handle_tick_actions(list/actions)
	var/list/results = list()
	var/mob/living/silicon/ai/agent_controlled/batch_ai = agent_ai
	var/batch_generation = round_generation
	var/batch_control_generation = batch_ai?.control_generation
	var/batch_action_generation = action_generation
	var/action_count = min(length(actions), AI_AGENT_MAX_ACTIONS)
	if(length(actions) > AI_AGENT_MAX_ACTIONS)
		log_game("AI agent actions capped at [AI_AGENT_MAX_ACTIONS] per tick; dropping [length(actions) - AI_AGENT_MAX_ACTIONS].")
	for(var/action_index in 1 to action_count)
		if(!can_execute_action_batch(batch_ai, batch_generation, batch_control_generation))
			return null
		var/list/action = actions[action_index]
		var/action_type = istext(action["type"]) ? copytext_char(action["type"], 1, 65) : ""
		var/list/result
		var/handler = get_action_handler(action_type)
		if(!actions_enabled || batch_action_generation != action_generation)
			result = agent_action_result(action_type, action_index - 1, FALSE, "disabled")
		else if(!handler)
			log_game("AI agent action [action_index - 1] dropped: unknown type [json_encode(action_type)].")
			result = list(
				"action_index" = action_index - 1,
				"type" = action_type,
				"ok" = FALSE,
				"reason" = "unknown_type",
			)
		else if(!valid_action_args(action, action_type))
			result = list(
				"action_index" = action_index - 1,
				"type" = action_type,
				"ok" = FALSE,
				"reason" = "invalid_args",
			)
		else if(action_on_cooldown(action_type, action_cooldown_target(action, action_type)) || \
			((action_type in list("toggle_door_open", "toggle_door_bolt", "set_door_electrified")) && \
			(action_on_cooldown("door_control", action["door_ref"]) || action_on_cooldown("door_control", null))))
			result = list(
				"action_index" = action_index - 1,
				"type" = action_type,
				"ok" = FALSE,
				"reason" = "cooldown",
			)
		else
			result = call(src, handler)(action, action_index - 1)
			if(!can_execute_action_batch(batch_ai, batch_generation, batch_control_generation))
				return null
			if(islist(result) && result["ok"])
				start_action_cooldown(action_type, action_cooldown_target(action, action_type), AI_AGENT_ACTION_COOLDOWN)
				if(action_type in list("toggle_door_open", "toggle_door_bolt", "set_door_electrified"))
					start_action_cooldown("door_control", action["door_ref"], AI_AGENT_DOOR_ACTION_COOLDOWN)
					start_action_cooldown("door_control", null, AI_AGENT_GLOBAL_DOOR_ACTION_COOLDOWN)
		results += list(result)
	return results

/// A disabled or invalidated response is acknowledged, never queued for later execution.
/datum/controller/subsystem/ai_agent/proc/reject_disabled_actions(list/actions)
	var/list/results = list()
	if(length(actions) > AI_AGENT_MAX_ACTIONS)
		log_game("AI agent actions capped at [AI_AGENT_MAX_ACTIONS] per tick; dropping [length(actions) - AI_AGENT_MAX_ACTIONS].")
	for(var/action_index in 1 to min(length(actions), AI_AGENT_MAX_ACTIONS))
		var/list/action = actions[action_index]
		var/action_type = istext(action["type"]) ? copytext_char(action["type"], 1, 65) : ""
		results += list(agent_action_result(action_type, action_index - 1, FALSE, "disabled"))
	return results

/datum/controller/subsystem/ai_agent/proc/toggle_agent_actions()
	actions_enabled = !actions_enabled
	action_generation++
	return actions_enabled

/datum/controller/subsystem/ai_agent/proc/begin_reset()
	// Clear all previous service sessions before starting this round's identified tick session.
	start_request("reset", json_encode(list("version" = 1)))

/datum/controller/subsystem/ai_agent/proc/get_request_token()
	if(IsAdminAdvancedProcCall())
		return null
	return world.GetConfig("env", CONFIG_GET(string/ai_agent_token_env))

/datum/controller/subsystem/ai_agent/proc/create_request()
	return new /datum/http_request/ai_agent

/datum/controller/subsystem/ai_agent/proc/start_request(kind, body, tick_id)
	if(IsAdminAdvancedProcCall() || in_flight_request)
		return
	var/token = get_request_token()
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
	in_flight_request = create_request()
	in_flight_kind = kind
	in_flight_tick_id = tick_id
	in_flight_ai = kind == "tick" ? agent_ai : null
	in_flight_control_generation = in_flight_ai?.control_generation
	in_flight_actions_enabled = actions_enabled
	in_flight_action_generation = action_generation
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

#undef AI_AGENT_MAX_ACTIONS
#undef AI_AGENT_MAX_ACTION_RESULTS
#undef AI_AGENT_ACTION_COOLDOWN
#undef AI_AGENT_DOOR_ACTION_COOLDOWN
#undef AI_AGENT_GLOBAL_DOOR_ACTION_COOLDOWN
#undef AI_AGENT_ALERT_TEXT_LIMIT
#undef AI_AGENT_MAX_ALERT_ENTRIES
#undef AI_AGENT_MAX_ALERT_CAMERAS
#undef AI_AGENT_ANNOUNCEMENT_COOLDOWN
