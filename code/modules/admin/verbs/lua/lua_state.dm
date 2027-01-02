#ifndef DISABLE_DREAMLUAU
#define MAX_LOG_REPEAT_LOOKBACK 5

GLOBAL_DATUM(lua_usr, /mob)
GLOBAL_PROTECT(lua_usr)

GLOBAL_LIST_EMPTY_TYPED(lua_state_stack, /datum/weakref)
GLOBAL_PROTECT(lua_state_stack)

/datum/lua_state
	var/display_name

	/// The internal ID of the lua state stored in dreamluau's state list
	var/internal_id

	/// A log of every return, yield, and error for each chunk execution and function call
	var/list/log = list()

	/// A list of all the variables in the state's environment
	var/list/globals = list()

	/// Ckey of the last user who ran a script on this lua state.
	var/ckey_last_runner = ""

	/// Ckey of the user currently running code in this state, used to tag timers and suspended tasks.
	var/active_runner_ckey

	/// FIFO queue of runner ckeys matching dreamluau's sleeping thread queue.
	var/list/sleep_runner_ckeys = list()

	/// Assoc list mapping "[yield_index]" to the runner ckey for each yielded thread.
	var/list/yield_runner_ckeys = list()

	/// Whether the timer.lua script has been included into this lua context state.
	var/timer_enabled = FALSE

	/// Whether to supress logging BYOND runtimes for this state.
	var/supress_runtimes = FALSE

	/// Callbacks that need to be ran on next tick
	var/list/functions_to_execute = list()

	/// Whether this state was created in isolated sandbox mode
	var/isolated = FALSE

	/// Whether hitting the execution limit pauses the thread as "sleep" instead of erroring
	var/preemptive = FALSE

	/// Per-state execution limit override in milliseconds, or null to use the global limit
	var/execution_limit_ms

	/// Per-state memory limit in bytes (0 = unlimited)
	var/memory_limit = 0

	/// Luau compiler optimization level (0, 1, or 2)
	var/optimization_level = 1

	/// Last editor draft saved for this state during the round
	var/draft_code = ""

/datum/lua_state/vv_edit_var(var_name, var_value)
	if( \
		var_name == NAMEOF(src, internal_id) \
		|| var_name == NAMEOF(src, isolated) \
		|| var_name == NAMEOF(src, active_runner_ckey) \
		|| var_name == NAMEOF(src, sleep_runner_ckeys) \
		|| var_name == NAMEOF(src, yield_runner_ckeys) \
	)
		return FALSE
	return ..()

/datum/lua_state/New(_name, isolated = FALSE)
	if(SSlua.initialized != TRUE)
		qdel(src)
		return
	display_name = _name
	src.isolated = !!isolated
	internal_id = DREAMLUAU_NEW_STATE(src.isolated)
	if(isnull(internal_id))
		stack_trace("dreamluau is not loaded")
		qdel(src)
		return
	if(!isnum(internal_id))
		stack_trace(internal_id)
		qdel(src)
		return
	var/list/initial_stats = get_stats()
	memory_limit = initial_stats["memory_limit"]
	if(src.isolated)
		set_preemptive(TRUE)
	for(var/const_lib in list("dir", "stat", "damage", "time"))
		load_constants(const_lib)

/datum/lua_state/Destroy(force)
	if(SSlua.initialized)
		SSlua.states -= src
		SSlua.needs_gc_cycle -= src
		SSlua.current_states_run -= src
		SSlua.sleeps.RemoveAll(src)
		var/list/current_sleeps = SSlua.current_run["sleeps"]
		if(islist(current_sleeps))
			current_sleeps.RemoveAll(src)
		if(length(SSlua.resumes))
			for(var/i in length(SSlua.resumes) to 1 step -1)
				if(SSlua.resumes[i]["state"] == src)
					SSlua.resumes.Cut(i, i + 1)
		var/list/current_resumes = SSlua.current_run["resumes"]
		if(islist(current_resumes) && length(current_resumes))
			for(var/i in length(current_resumes) to 1 step -1)
				if(current_resumes[i]["state"] == src)
					current_resumes.Cut(i, i + 1)
		var/list/editor_list = LAZYACCESS(SSlua.editors, text_ref(src))
		if(editor_list)
			for(var/datum/lua_editor/editor as anything in editor_list)
				editor.current_state = null
				SStgui.update_uis(editor)
			LAZYREMOVE(SSlua.editors, text_ref(src))
	// internal_id can be 0 for the first state handle, so check isnum instead of truthiness
	if(isnum(internal_id))
		var/result = DREAMLUAU_KILL_STATE(internal_id)
		internal_id = null
		if(!isnull(result))
			stack_trace("Failed to kill lua state: [result]")
	sleep_runner_ckeys.Cut()
	yield_runner_ckeys.Cut()
	return ..()

/// Resolves a saved runner ckey to their live mob if they are still connected with R_DEBUG.
/datum/lua_state/proc/resolve_usr_from_ckey(ckey)
	if(!ckey)
		return null
	var/client/runner_client = GLOB.directory[ckey]
	if(!runner_client?.mob || !check_rights_for(runner_client, R_DEBUG))
		return null
	return runner_client.mob

/// Records a newly sleeping or yielded thread so its runner ckey can be restored on resume.
/datum/lua_state/proc/record_suspended_thread(result, runner_ckey)
	if(!islist(result))
		return
	if(result["status"] == "sleep")
		SSlua.sleeps += src
		sleep_runner_ckeys.len++
		sleep_runner_ckeys[sleep_runner_ckeys.len] = runner_ckey
	else if(result["status"] == "yield" && isnum(result["index"]))
		var/index_key = "[result["index"]]"
		if(runner_ckey)
			yield_runner_ckeys[index_key] = runner_ckey
		else
			yield_runner_ckeys -= index_key

/datum/lua_state/proc/log_result(result, verbose = TRUE)
	if(!islist(result))
		return
	var/status = result["status"]
	if(!verbose && status != "error" && status != "panic" && status != "runtime" && !(result["name"] == "input" && (status == "finished" || length(result["return_values"]))))
		return
	if(status == "runtime" && supress_runtimes)
		return
	var/append_to_log = TRUE
	var/index_of_log
	if(log.len)
		for(var/index in log.len to max(log.len - MAX_LOG_REPEAT_LOOKBACK, 1) step -1)
			var/list/entry = log[index]
			if(!compare_lua_logs(entry, result))
				continue
			if(!entry["repeats"])
				entry["repeats"] = 0
			index_of_log = index
			entry["repeats"]++
			if(isnum(result["steps"]))
				entry["steps"] = result["steps"]
				entry["elapsed_ms"] = result["elapsed_ms"]
			append_to_log = FALSE
			break
	if(append_to_log)
		if(islist(result["return_values"]))
			add_lua_return_value_variants(result["return_values"], result["variants"])
			result["return_values"] = weakrefify_list(result["return_values"])
		log += list(result)
		index_of_log = log.len
	INVOKE_ASYNC(src, TYPE_PROC_REF(/datum/lua_state, update_editors))
	return index_of_log

/datum/lua_state/proc/parse_error(message, name)
	if(copytext(message, 1, 7) == "PANIC:")
		return list("status" = "panic", "message" = copytext(message, 7), "name" = name)
	else
		return list("status" = "error", "message" = message, "name" = name)

/datum/lua_state/proc/load_script(script, chunk_name = "input")
	var/client/user_client = usr ? GET_CLIENT(usr) : null
	var/runner_ckey = user_client?.ckey
	var/tmp_usr = GLOB.lua_usr
	var/tmp_runner_ckey = active_runner_ckey
	GLOB.lua_usr = usr
	active_runner_ckey = runner_ckey
	DREAMLUAU_SET_USR_TO(usr)
	GLOB.lua_state_stack += WEAKREF(src)
	var/result
	try // syntax errors runtime, to be clear
		result = DREAMLUAU_LOAD(internal_id, script, chunk_name)
	catch(var/exception/error)
		result = parse_error(error.name, chunk_name)
	SSlua.needs_gc_cycle |= src
	pop(GLOB.lua_state_stack)
	active_runner_ckey = tmp_runner_ckey
	GLOB.lua_usr = tmp_usr

	// Internal errors unrelated to the code being executed are returned as text rather than lists
	if(isnull(result))
		result = list("status" = "error", "message" = "load returned null (it may have runtimed - check the runtime logs)", "name" = chunk_name)
	if(istext(result))
		result = parse_error(result, chunk_name)
	result["chunk"] = script
	record_suspended_thread(result, runner_ckey)

	log_lua("[key_name(usr)] executed the following lua code:\n<code>[script]</code>")

	return result

/datum/lua_state/process(seconds_per_tick)
	if(timer_enabled)
		var/result = call_function("__Timer_timer_process", seconds_per_tick)
		log_result(result, verbose = FALSE)
		var/list/pending_functions = functions_to_execute.Copy()
		functions_to_execute.Cut()
		for(var/function, runner_ckey in pending_functions)
			var/prev_usr = usr
			usr = resolve_usr_from_ckey(runner_ckey)
			result = call_function(list("__Timer_callbacks", function))
			usr = prev_usr
			log_result(result, verbose = FALSE)

/datum/lua_state/proc/call_function(function, ...)
	var/call_args = length(args) > 1 ? args.Copy(2) : list()
	if(islist(function))
		var/list/new_function_path = list()
		for(var/path_element in function)
			if(isweakref(path_element))
				var/datum/weakref/weak_ref = path_element
				var/resolved = weak_ref.hard_resolve()
				if(!resolved)
					return list("status" = "error", "message" = "Weakref in function path ([weak_ref] [text_ref(weak_ref)]) resolved to null.", "name" = jointext(function, "."))
				new_function_path += resolved
			else
				new_function_path += path_element
		function = new_function_path
	else
		function = list(function)

	var/client/user_client = usr ? GET_CLIENT(usr) : null
	var/runner_ckey = user_client?.ckey
	var/tmp_usr = GLOB.lua_usr
	var/tmp_runner_ckey = active_runner_ckey
	GLOB.lua_usr = usr
	active_runner_ckey = runner_ckey
	DREAMLUAU_SET_USR_TO(usr)
	GLOB.lua_state_stack += WEAKREF(src)
	var/result = DREAMLUAU_CALL_FUNCTION(internal_id, function, call_args)
	SSlua.needs_gc_cycle |= src
	pop(GLOB.lua_state_stack)
	active_runner_ckey = tmp_runner_ckey
	GLOB.lua_usr = tmp_usr

	if(isnull(result))
		result = list("status" = "error", "message" = "call_function returned null (it may have runtimed - check the runtime logs)", "name" = jointext(function, "."))
	if(istext(result))
		result = parse_error(result, jointext(function, "."))
	record_suspended_thread(result, runner_ckey)
	return result

/datum/lua_state/proc/call_function_return_first(function, ...)
	SHOULD_NOT_SLEEP(TRUE) // This function is meant to be used for signal handlers.
	var/list/result = call_function(arglist(args))
	INVOKE_ASYNC(src, PROC_REF(log_result), deep_copy_list(result), /*verbose = */FALSE)
	if(length(result))
		if(islist(result["return_values"]) && length(result["return_values"]))
			var/return_value = result["return_values"][1]
			var/variant = (islist(result["variants"]) && length(result["variants"])) && result["variants"][1]
			if(islist(return_value) && islist(variant))
				remove_non_dm_variants(return_value, variant)
			return return_value

/datum/lua_state/proc/awaken()
	var/runner_ckey = length(sleep_runner_ckeys) ? popleft(sleep_runner_ckeys) : null
	var/mob/active_usr = runner_ckey ? resolve_usr_from_ckey(runner_ckey) : usr
	if(!runner_ckey && active_usr)
		var/client/user_client = GET_CLIENT(active_usr)
		runner_ckey = user_client?.ckey

	var/tmp_usr = GLOB.lua_usr
	var/tmp_runner_ckey = active_runner_ckey
	GLOB.lua_usr = active_usr
	active_runner_ckey = runner_ckey
	DREAMLUAU_SET_USR_TO(active_usr)
	GLOB.lua_state_stack += WEAKREF(src)
	var/result = DREAMLUAU_AWAKEN(internal_id)
	SSlua.needs_gc_cycle |= src
	pop(GLOB.lua_state_stack)
	active_runner_ckey = tmp_runner_ckey
	GLOB.lua_usr = tmp_usr

	if(isnull(result))
		result = list("status" = "error", "message" = "awaken returned null (it may have runtimed - check the runtime logs)", "name" = "An attempted awaken")
	if(istext(result))
		result = parse_error(result, "An attempted awaken")
	record_suspended_thread(result, runner_ckey)
	return result

/// Prefer calling SSlua.queue_resume over directly calling this
/datum/lua_state/proc/resume(index, ...)
	var/call_args = length(args) > 1 ? args.Copy(2) : list()
	var/index_key = "[index]"
	var/runner_ckey = yield_runner_ckeys[index_key]
	yield_runner_ckeys -= index_key
	var/mob/active_usr = runner_ckey ? resolve_usr_from_ckey(runner_ckey) : usr
	if(!runner_ckey && active_usr)
		var/client/user_client = GET_CLIENT(active_usr)
		runner_ckey = user_client?.ckey

	var/tmp_usr = GLOB.lua_usr
	var/tmp_runner_ckey = active_runner_ckey
	GLOB.lua_usr = active_usr
	active_runner_ckey = runner_ckey
	DREAMLUAU_SET_USR_TO(active_usr)
	GLOB.lua_state_stack += WEAKREF(src)
	var/result = DREAMLUAU_RESUME(internal_id, index, call_args)
	SSlua.needs_gc_cycle |= src
	pop(GLOB.lua_state_stack)
	active_runner_ckey = tmp_runner_ckey
	GLOB.lua_usr = tmp_usr

	if(isnull(result))
		result = list("status" = "error", "param" = "resume returned null (it may have runtimed - check the runtime logs)", "name" = "An attempted resume")
	if(istext(result))
		result = parse_error(result, "An attempted resumt")
	record_suspended_thread(result, runner_ckey)
	return result

/datum/lua_state/proc/get_globals()
	var/result = DREAMLUAU_GET_GLOBALS(internal_id)
	if(isnull(result))
		CRASH("get_globals returned null")
	if(istext(result))
		CRASH(result)
	var/list/new_globals = result
	var/list/values = new_globals["values"]
	var/list/variants = new_globals["variants"]
	add_lua_editor_variants(values, variants)
	globals = list("values" = weakrefify_list(values), "variants" = variants)

/datum/lua_state/proc/get_tasks()
	var/result = DREAMLUAU_LIST_THREADS(internal_id)
	if(isnull(result))
		CRASH("list_threads returned null")
	if(istext(result))
		CRASH(result)
	return result

/datum/lua_state/proc/kill_task(is_sleep, index)
	var/result = is_sleep ? DREAMLUAU_KILL_SLEEPING_THREAD(internal_id, index) : DREAMLUAU_KILL_YIELDED_THREAD(internal_id, index)
	if(isnull(result))
		if(is_sleep)
			if(isnum(index) && index >= 0 && index < length(sleep_runner_ckeys))
				sleep_runner_ckeys.Cut(index + 1, index + 2)
		else
			yield_runner_ckeys -= "[index]"
	SSlua.needs_gc_cycle |= src
	return result

/datum/lua_state/proc/collect_garbage()
	var/result = DREAMLUAU_COLLECT_GARBAGE(internal_id)
	if(!isnull(result))
		CRASH(result)

/// Performs one incremental garbage collection step; returns TRUE if a cycle completed.
/datum/lua_state/proc/step_garbage()
	var/result = DREAMLUAU_STEP_GARBAGE(internal_id)
	if(isnull(result))
		CRASH("step_garbage returned null")
	if(istext(result))
		CRASH(result)
	return !!result

/// Sets a per-state execution limit override in milliseconds.
/datum/lua_state/proc/set_execution_limit_millis(limit)
	var/result = DREAMLUAU_SET_STATE_EXECUTION_LIMIT_MILLIS(internal_id, limit)
	if(!isnull(result))
		CRASH(result)
	execution_limit_ms = limit

/// Sets a per-state execution limit override in seconds.
/datum/lua_state/proc/set_execution_limit_secs(limit)
	var/result = DREAMLUAU_SET_STATE_EXECUTION_LIMIT_SECS(internal_id, limit)
	if(!isnull(result))
		CRASH(result)
	execution_limit_ms = limit * 1000

/// Clears any per-state execution limit override so the state falls back to the global limit.
/datum/lua_state/proc/clear_execution_limit()
	var/result = DREAMLUAU_CLEAR_STATE_EXECUTION_LIMIT(internal_id)
	if(!isnull(result))
		CRASH(result)
	execution_limit_ms = null

/// Enables or disables preemptive yielding when this state reaches its execution limit.
/datum/lua_state/proc/set_preemptive(enabled)
	var/flag = !!enabled
	var/result = DREAMLUAU_SET_STATE_PREEMPTIVE(internal_id, flag)
	if(!isnull(result))
		CRASH(result)
	preemptive = flag

/// Sets the maximum number of Luau interrupt checks per run (at least 1).
/datum/lua_state/proc/set_step_budget(steps)
	var/result = DREAMLUAU_SET_STATE_STEP_BUDGET(internal_id, steps)
	if(!isnull(result))
		CRASH(result)

/// Clears this state's step budget so it falls back to the global one.
/datum/lua_state/proc/clear_step_budget()
	var/result = DREAMLUAU_CLEAR_STATE_STEP_BUDGET(internal_id)
	if(!isnull(result))
		CRASH(result)

/// Makes sleep() and yielding to DM raise a Luau error instead. Can't be combined with preemptive yielding.
/datum/lua_state/proc/set_forbid_yield(forbid)
	var/result = DREAMLUAU_SET_STATE_FORBID_YIELD(internal_id, !!forbid)
	if(!isnull(result))
		CRASH(result)

/// Sets this state's memory limit in bytes (pass 0 to remove the limit).
/datum/lua_state/proc/set_memory_limit(limit_bytes)
	var/result = DREAMLUAU_SET_STATE_MEMORY_LIMIT(internal_id, limit_bytes)
	if(!isnull(result))
		CRASH(result)
	memory_limit = limit_bytes

/// Removes this state's memory limit.
/datum/lua_state/proc/clear_memory_limit()
	var/result = DREAMLUAU_CLEAR_STATE_MEMORY_LIMIT(internal_id)
	if(!isnull(result))
		CRASH(result)
	memory_limit = 0

/// Returns the memory currently used by this state in bytes.
/datum/lua_state/proc/get_memory_usage()
	var/result = DREAMLUAU_GET_STATE_MEMORY_USAGE(internal_id)
	if(isnull(result))
		CRASH("get_state_memory_usage returned null")
	if(istext(result))
		CRASH(result)
	return result

/// Sets this state's Luau compiler optimization level (0, 1, or 2) for subsequently loaded chunks.
/datum/lua_state/proc/set_optimization_level(level)
	var/result = DREAMLUAU_SET_STATE_OPTIMIZATION_LEVEL(internal_id, level)
	if(!isnull(result))
		CRASH(result)
	optimization_level = level

/// Keeps field reads on the named global tables live in chunks compiled after this (pass list() for the defaults).
/datum/lua_state/proc/set_mutable_globals(list/names)
	var/result = DREAMLUAU_SET_STATE_MUTABLE_GLOBALS(internal_id, names)
	if(!isnull(result))
		CRASH(result)

/// Compiles without running and returns the bytecode as a base64 string. Syntax errors runtime.
/datum/lua_state/proc/compile_script(script)
	return DREAMLUAU_COMPILE(internal_id, script)

/// Compiles without running. Returns list("status" = "ok", "bytecode" = ...) or list("status" = "error", "line" = ..., "message" = ...).
/datum/lua_state/proc/try_compile_script(script)
	var/result = DREAMLUAU_TRY_COMPILE(internal_id, script)
	if(istext(result))
		CRASH(result)
	return result

/// Mounts a named API template defined with DREAMLUAU_DEFINE_API onto this state's globals.
/datum/lua_state/proc/load_api(api_name)
	var/result = DREAMLUAU_LOAD_API(internal_id, api_name)
	if(!isnull(result))
		CRASH(result)

/// Attaches a named object API template defined with DREAMLUAU_DEFINE_OBJECT_API to this state.
/datum/lua_state/proc/load_object_api(api_name)
	var/result = DREAMLUAU_LOAD_OBJECT_API(internal_id, api_name)
	if(!isnull(result))
		CRASH(result)

/// Attaches a named constant library defined with DREAMLUAU_DEFINE_CONSTANTS to this state.
/datum/lua_state/proc/load_constants(constants_name)
	var/result = DREAMLUAU_LOAD_CONSTANTS(internal_id, constants_name)
	if(!isnull(result))
		CRASH(result)

/// Sets a global variable in this state directly from DM.
/datum/lua_state/proc/set_global(name, value)
	var/result = DREAMLUAU_SET_GLOBAL(internal_id, name, value)
	if(!isnull(result))
		CRASH(result)

/// Returns memory, execution time, and thread statistics for this state.
/datum/lua_state/proc/get_stats()
	var/result = DREAMLUAU_GET_STATE_STATS(internal_id)
	if(isnull(result))
		CRASH("get_state_stats returned null")
	if(istext(result))
		CRASH(result)
	return result

/// Resets cumulative execution counters and peak memory tracking for this state.
/datum/lua_state/proc/reset_stats()
	var/result = DREAMLUAU_RESET_STATE_STATS(internal_id)
	if(!isnull(result))
		CRASH(result)

/datum/lua_state/proc/update_editors()
	var/list/editor_list = LAZYACCESS(SSlua.editors, text_ref(src))
	if(editor_list)
		for(var/datum/lua_editor/editor as anything in editor_list)
			SStgui.update_uis(editor)

#undef MAX_LOG_REPEAT_LOOKBACK
#endif
