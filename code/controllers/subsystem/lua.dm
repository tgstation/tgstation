#ifndef DISABLE_DREAMLUAU
SUBSYSTEM_DEF(lua)
	name = "Lua Scripting"
	runlevels = RUNLEVEL_LOBBY | RUNLEVELS_DEFAULT
	wait = 0.1 SECONDS

	/// A list of all lua states
	var/list/datum/lua_state/states = list()

	/// A list of open editors, with each key in the list associated with a list of editors.
	/// Tracks which UIs are open for each state so that they can be updated whenever
	/// code is run in the state.
	var/list/editors

	var/list/sleeps = list()
	var/list/resumes = list()

	var/list/current_run = list()
	var/list/current_states_run = list()

	var/list/needs_gc_cycle = list()

/datum/controller/subsystem/lua/Initialize()
	DREAMLUAU_SET_EXECUTION_LIMIT_SECS(5)
	// Set wrappers to ensure that lua scripts are subject to the same safety restrictions as other admin tooling
	DREAMLUAU_SET_NEW_WRAPPER("/proc/wrap_lua_new")
	DREAMLUAU_SET_VAR_GET_WRAPPER("/proc/wrap_lua_get_var")
	DREAMLUAU_SET_VAR_SET_WRAPPER("/proc/wrap_lua_set_var")
	DREAMLUAU_SET_OBJECT_CALL_WRAPPER("/proc/wrap_lua_datum_proc_call")
	DREAMLUAU_SET_GLOBAL_CALL_WRAPPER("/proc/wrap_lua_global_proc_call")
	// Set the print and warn wrappers, as otherwise those functions raise an error
	DREAMLUAU_SET_PRINT_WRAPPER("/proc/wrap_lua_print")
	DREAMLUAU_SET_WARN_WRAPPER("/proc/wrap_lua_warn")
	// todo: better way of defining these later
	DREAMLUAU_DEFINE_CONSTANTS("dir", list(
		"NORTH" = NORTH,
		"SOUTH" = SOUTH,
		"EAST" = EAST,
		"WEST" = WEST,
		"NORTHEAST" = NORTHEAST,
		"NORTHWEST" = NORTHWEST,
		"SOUTHEAST" = SOUTHEAST,
		"SOUTHWEST" = SOUTHWEST,
		"UP" = UP,
		"DOWN" = DOWN,
	))
	DREAMLUAU_DEFINE_CONSTANTS("stat", list(
		"STABLE" = STABLE,
		"SOFT_CRIT" = SOFT_CRIT,
		"HARD_CRIT" = HARD_CRIT,
		"DEAD" = DEAD,
	))
	DREAMLUAU_DEFINE_CONSTANTS("damage", list(
		"BRUTE" = BRUTE,
		"BURN" = BURN,
		"TOX" = TOX,
		"OXY" = OXY,
		"STAMINA" = STAMINA,
		"BRAIN" = BRAIN,
	))
	DREAMLUAU_DEFINE_CONSTANTS("time", list(
		"DECISECONDS" = 1 DECISECONDS,
		"SECONDS" = 1 SECONDS,
		"MINUTES" = 1 MINUTES,
		"HOURS" = 1 HOURS,
	))
	return SS_INIT_SUCCESS

/datum/controller/subsystem/lua/proc/get_state_by_id(state_id) as /datum/lua_state
	for(var/datum/lua_state/state as anything in states)
		if(state.internal_id == state_id)
			return state

/datum/controller/subsystem/lua/proc/get_all_stats()
	var/result = DREAMLUAU_GET_ALL_STATS()
	if(isnull(result))
		CRASH("get_all_stats returned null")
	if(istext(result))
		CRASH(result)
	return result

/datum/controller/subsystem/lua/stat_entry(msg)
	var/list/all_stats = DREAMLUAU_GET_ALL_STATS()
	if(!islist(all_stats))
		msg = "S:[length(states)]"
		return ..()
	var/state_count = length(all_stats)
	if(!state_count)
		msg = "S:0"
		return ..()
	var/total_memory = 0
	var/total_sleeping = 0
	var/total_yielded = 0
	var/total_runs = 0
	var/total_errors = 0
	for(var/list/entry as anything in all_stats)
		total_memory += entry["memory_bytes"]
		total_sleeping += entry["sleeping_threads"]
		total_yielded += entry["yielded_threads"]
		total_runs += entry["run_count"]
		total_errors += entry["error_count"]
	var/mem_text = total_memory >= 1048576 \
		? "[round(total_memory / 1048576, 0.01)]MiB" \
		: "[round(total_memory / 1024, 0.1)]KiB"
	msg = "S:[state_count]|M:[mem_text]|T:[total_sleeping]s/[total_yielded]y|R:[total_runs]|E:[total_errors]"
	return ..()

/datum/controller/subsystem/lua/OnConfigLoad()
	// Read the paths from the config file
	var/list/lua_path = list()
	var/list/config_paths = CONFIG_GET(str_list/lua_path)
	for(var/path in config_paths)
		lua_path += path
	world.SetConfig("env", "LUAU_PATH", jointext(lua_path, ";"))

/datum/controller/subsystem/lua/proc/queue_resume(datum/lua_state/state, index, arguments)
	if(!initialized)
		return
	if(!istype(state))
		return
	if(!arguments)
		arguments = list()
	else if(!islist(arguments))
		arguments = list(arguments)
	else
		var/list/args_list = arguments
		arguments = args_list.Copy()
	resumes += list(list("state" = state, "index" = index, "arguments" = arguments))

/datum/controller/subsystem/lua/proc/kill_task(datum/lua_state/state, is_sleep, index)
	if(!istype(state))
		return
	if(is_sleep)
		var/state_index = 1

		// Get the nth sleep in the sleep list corresponding to the target state
		for(var/i in 1 to length(sleeps))
			var/datum/lua_state/sleeping_state = sleeps[i]
			if(sleeping_state == state)
				if(state_index == index)
					sleeps.Cut(i, i+1)
					break
				state_index++
	else
		// Remove the resumt from the resumt list
		for(var/i in 1 to length(resumes))
			var/resume = resumes[i]
			if(resume["state"] == state && resume["index"] == index)
				resumes.Cut(i, i+1)
				break
	state.kill_task(is_sleep, index)

/datum/controller/subsystem/lua/fire(resumed)
	// Each fire of SSlua awakens every sleeping task in the order they slept,
	// then resumes every yielded task in the order their resumes were queued
	if(!resumed)
		current_run = list("sleeps" = sleeps.Copy(), "resumes" = resumes.Copy())
		current_states_run = states.Copy()
		sleeps.Cut()
		resumes.Cut()

	var/list/current_sleeps = current_run["sleeps"]
	var/list/current_resumes = current_run["resumes"]
	var/list/affected_states = list()

	if(length(current_sleeps) || length(current_resumes) || length(current_states_run))
		DREAMLUAU_SET_TICK_DEADLINE_MILLIS(TICK_DELTA_TO_MS(max(Master.current_ticklimit - TICK_USAGE, 0)))
		if(!run_sleeps(current_sleeps, affected_states) && !run_resumes(current_resumes, affected_states))
			run_states()
		DREAMLUAU_CLEAR_TICK_DEADLINE()

	if(length(needs_gc_cycle))
		for(var/i in length(needs_gc_cycle) to 1 step -1)
			var/datum/lua_state/state = needs_gc_cycle[i]
			if(QDELETED(state) || state.step_garbage())
				needs_gc_cycle.Cut(i, i + 1)
			if(MC_TICK_CHECK)
				break

	// Update every lua editor TGUI open for each state that had a task awakened or resumed
	for(var/datum/lua_state/state in affected_states)
		INVOKE_ASYNC(state, TYPE_PROC_REF(/datum/lua_state, update_editors))

/datum/controller/subsystem/lua/proc/run_sleeps(list/current_sleeps, list/affected_states)
	while(length(current_sleeps))
		var/datum/lua_state/state = current_sleeps[1]
		current_sleeps.Cut(1, 2)
		if(QDELETED(state))
			continue
		affected_states |= state
		var/result = state.awaken()
		state.log_result(result, verbose = FALSE)

		if(MC_TICK_CHECK)
			return TRUE
	return FALSE

/datum/controller/subsystem/lua/proc/run_resumes(list/current_resumes, list/affected_states)
	while(length(current_resumes))
		var/list/resume_params = current_resumes[1]
		current_resumes.Cut(1, 2)
		var/datum/lua_state/state = resume_params["state"]
		if(QDELETED(state))
			continue
		var/index = resume_params["index"]
		if(!isnum(index))
			continue
		var/arguments = resume_params["arguments"]
		if(!islist(arguments))
			continue
		affected_states |= state
		var/result = state.resume(arglist(list(index) + arguments))
		state.log_result(result, verbose = FALSE)

		if(MC_TICK_CHECK)
			return TRUE
	return FALSE

/datum/controller/subsystem/lua/proc/run_states()
	while(length(current_states_run))
		var/datum/lua_state/state = current_states_run[length(current_states_run)]
		current_states_run.len--
		if(QDELETED(state))
			continue
		state.process(wait)
		if(MC_TICK_CHECK)
			return TRUE
	return FALSE

/datum/controller/subsystem/lua/proc/log_involved_runtime(exception/runtime, list/desclines, list/lua_stacks)
	var/list/json_data = list("status" = "runtime", "file" = runtime.file, "line" = runtime.line, "message" = runtime.name, "stack" = list())
	var/level = 1
	for(var/line in desclines)
		line = copytext(line, 3)
		if(starts_with_any(line, list(
				"/datum/lua_state (/datum/lua_state): load script",
				"/datum/lua_state (/datum/lua_state): call function",
				"/datum/lua_state (/datum/lua_state): awaken",
				"/datum/lua_state (/datum/lua_state): resume"
			)))
			json_data["stack"] += lua_stacks[level]
			level++
		json_data["stack"] += line
	for(var/datum/weakref/state_ref as anything in GLOB.lua_state_stack)
		var/datum/lua_state/state = state_ref.resolve()
		if(!state)
			continue
		state.log_result(json_data)
	return
#endif
