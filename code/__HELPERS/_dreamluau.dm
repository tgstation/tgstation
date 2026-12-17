#ifndef DISABLE_DREAMLUAU
/* This comment bypasses grep checks */ /var/__dreamluau

/* This comment also bypasses grep checks */ /var/__dreamluau_exists

#define DREAMLUAU_EXISTS (__dreamluau_exists ||= fexists(DREAMLUAU))

#define DREAMLUAU (world.system_type == MS_WINDOWS ? "dreamluau.dll" : (__dreamluau ||= __detect_auxtools("dreamluau")))

// OpenDream has no load_ext, so look the function up on every call there
#ifdef OPENDREAM
#define __DREAMLUAU_EXT(handle, symbol) call_ext(DREAMLUAU, symbol)
#else
#define __DREAMLUAU_EXT(handle, symbol) call_ext(handle ||= load_ext(DREAMLUAU, symbol))
#endif

#define DREAMLUAU_CALL(func) (!DREAMLUAU_EXISTS) ? null : call_ext(DREAMLUAU, "byond:" + #func)

/// Awaken the thread at the front of the state's sleeping thread queue.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn awaken(state: usize) -> ByondResult<ByondValue>`
#define DREAMLUAU_AWAKEN(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_awaken, "byond:awaken")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_awaken

/// Call a function reachable from the state's global table.
///
/// Arguments:
/// * state - handle to the state
/// * function - list of nested keys from `_G` to the target function
/// * arguments - (optional) list of arguments passed to the function
///
/// Rust: `fn call_function(state: usize, function: Vec<Value>, arguments: Option<Vec<Value>>) -> ByondResult<ByondValue>`
#define DREAMLUAU_CALL_FUNCTION(state, function, arguments...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_call_function, "byond:call_function")(state, function, arguments) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_call_function

/// Clear the global execution limit, allowing scripts to run arbitrarily long.
///
/// WARNING: infinite loops will block Dream Daemon indefinitely when no limit is set.
///
/// Rust: `fn clear_execution_limit()`
#define DREAMLUAU_CLEAR_EXECUTION_LIMIT(...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_execution_limit, "byond:clear_execution_limit")() : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_execution_limit

/// Disassociate ref-counted DM objects from cached userdata across all Luau states.
///
/// Call this before hard-deleting DM objects that may still be referenced from Luau.
///
/// Arguments:
/// * refs - list of DM objects to clear from userdata caches
///
/// Rust: `fn clear_ref_userdata(refs: Vec<UserdataCacheKey>) -> ByondResult<()>`
#define DREAMLUAU_CLEAR_REF_USERDATA(refs) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_ref_userdata, "byond:clear_ref_userdata")(refs) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_ref_userdata

/// Clear a state's execution limit override, falling back to the global limit.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn clear_state_execution_limit(state: usize) -> ByondResult<()>`
#define DREAMLUAU_CLEAR_STATE_EXECUTION_LIMIT(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_state_execution_limit, "byond:clear_state_execution_limit")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_state_execution_limit

/// Clear a state's memory limit, allowing unbounded allocation.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn clear_state_memory_limit(state: usize) -> ByondResult<()>`
#define DREAMLUAU_CLEAR_STATE_MEMORY_LIMIT(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_state_memory_limit, "byond:clear_state_memory_limit")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_state_memory_limit

/// Clear a state's step budget override, falling back to the global step budget.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn clear_state_step_budget(state: usize) -> ByondResult<()>`
#define DREAMLUAU_CLEAR_STATE_STEP_BUDGET(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_state_step_budget, "byond:clear_state_step_budget")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_state_step_budget

/// Clear the global step budget.
///
/// Rust: `fn clear_step_budget()`
#define DREAMLUAU_CLEAR_STEP_BUDGET(...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_step_budget, "byond:clear_step_budget")() : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_step_budget

/// Clear the shared game-tick deadline set by `DREAMLUAU_SET_TICK_DEADLINE_MILLIS`.
///
/// Rust: `fn clear_tick_deadline()`
#define DREAMLUAU_CLEAR_TICK_DEADLINE(...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_clear_tick_deadline, "byond:clear_tick_deadline")() : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_clear_tick_deadline

/// Run full garbage collection cycles on the state to release unreachable userdata references.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn collect_garbage(state: usize) -> ByondResult<()>`
#define DREAMLUAU_COLLECT_GARBAGE(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_collect_garbage, "byond:collect_garbage")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_collect_garbage

/// Compile Luau source to bytecode, returned as a base64 string, without running it.
///
/// Uses the state's compiler settings (optimization level, mutable globals, loaded constants), which end up
/// baked into the bytecode, so load the result into a state set up the same way.
///
/// Arguments:
/// * state - handle to the state
/// * code - Luau source code to compile
///
/// Rust: `fn compile(state: usize, code: String) -> ByondResult<String>`
#define DREAMLUAU_COMPILE(state, code) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_compile, "byond:compile")(state, code) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_compile

/// Define (or replace) a named reusable API template of functions and nested read-only tables.
/// Pass null as `spec` to remove an existing template.
///
/// Each leaf proc in `spec` must be a global proc path or name with signature
/// `(state_id, list/arguments)`. Top-level keys in `spec` are mounted directly onto `_G`
/// by `DREAMLUAU_LOAD_API`.
///
/// Arguments:
/// * name - template name
/// * spec - associative list mapping Lua names to global proc paths or nested lists, or null to remove
///
/// Rust: `fn define_api(name: String, spec: ByondValue) -> ByondResult<()>`
#define DREAMLUAU_DEFINE_API(name, spec) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_define_api, "byond:define_api")(name, spec) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_define_api

/// Define (or replace) a named library of compile-time constants (`name.MEMBER`).
/// Pass null as `constants` to remove an existing template.
///
/// Values must be null, numbers, or strings. When attached to a state via
/// `DREAMLUAU_LOAD_CONSTANTS`, static `name.MEMBER` accesses fold directly into bytecode
/// constants and a read-only `name` table is also mounted in `_G` for dynamic lookups.
///
/// Arguments:
/// * name - library table name (cannot be empty or contain `.`)
/// * constants - associative list mapping member names to null/number/string constants, or null to remove
///
/// Rust: `fn define_constants(name: String, constants: ByondValue) -> ByondResult<()>`
#define DREAMLUAU_DEFINE_CONSTANTS(name, constants) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_define_constants, "byond:define_constants")(name, constants) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_define_constants

/// Define (or replace) a named limited object proxy template for a DM typepath.
/// Pass null as `spec` to remove an existing template.
///
/// `spec` is an associative list supporting `"read_vars"` (list of readable var names)
/// and `"methods"` (assoc list of Lua method names to global procs with signature
/// `(state_id, target, list/arguments)`).
///
/// Arguments:
/// * name - object API template name
/// * typepath - DM typepath (or string) this proxy applies to
/// * spec - associative list describing `read_vars` and `methods`, or null to remove
///
/// Rust: `fn define_object_api(name: String, typepath: ByondValue, spec: ByondValue) -> ByondResult<()>`
#define DREAMLUAU_DEFINE_OBJECT_API(name, typepath, spec) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_define_object_api, "byond:define_object_api")(name, typepath, spec) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_define_object_api

/// Return memory, execution time, and thread statistics for every live state.
///
/// Rust: `fn get_all_stats() -> ByondResult<Vec<ByondValue>>`
#define DREAMLUAU_GET_ALL_STATS(...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_get_all_stats, "byond:get_all_stats")() : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_get_all_stats

/// Copy the state's global table into DM as `list("values" = ..., "variants" = ...)`.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn get_globals(state: usize) -> ByondResult<ByondValue>`
#define DREAMLUAU_GET_GLOBALS(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_get_globals, "byond:get_globals")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_get_globals

/// Return the memory currently used by a state, in bytes.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn get_state_memory_usage(state: usize) -> ByondResult<usize>`
#define DREAMLUAU_GET_STATE_MEMORY_USAGE(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_get_state_memory_usage, "byond:get_state_memory_usage")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_get_state_memory_usage

/// Return memory, execution time, and thread statistics for a state.
///
/// Returns an associative list with `"state"`, `"isolated"`, `"memory_bytes"`,
/// `"peak_memory_bytes"`, `"memory_limit"`, `"total_exec_ms"`, `"max_exec_ms"`,
/// `"total_steps"`, `"max_steps"`, `"run_count"`, `"sleep_count"`, `"yield_count"`, `"error_count"`,
/// `"sleeping_threads"`, and `"yielded_threads"`.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn get_state_stats(state: usize) -> ByondResult<ByondValue>`
#define DREAMLUAU_GET_STATE_STATS(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_get_state_stats, "byond:get_state_stats")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_get_state_stats

/// Retrieve the Luau callstack for the specified re-entry level (1 = innermost Luau caller),
/// or null if `index` is out of range.
///
/// Arguments:
/// * index - 1-based re-entry depth of the Luau execution frame to inspect
///
/// Rust: `fn get_traceback(index: usize) -> ByondResult<ByondValue>`
#define DREAMLUAU_GET_TRACEBACK(index) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_get_traceback, "byond:get_traceback")(index) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_get_traceback

/// Returns whether the state was created in isolated mode.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn is_isolated(state: usize) -> ByondResult<bool>`
#define DREAMLUAU_IS_ISOLATED(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_is_isolated, "byond:is_isolated")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_is_isolated

/// Remove a sleeping thread from the sleep queue without awakening it.
///
/// Arguments:
/// * state - handle to the state
/// * thread - index of the thread in the sleep queue
///
/// Rust: `fn kill_sleeping_thread(state: usize, thread: usize) -> ByondResult<()>`
#define DREAMLUAU_KILL_SLEEPING_THREAD(state, thread) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_kill_sleeping_thread, "byond:kill_sleeping_thread")(state, thread) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_kill_sleeping_thread

/// Destroy a state and free its handle for reuse.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn kill_state(state: usize) -> ByondResult<()>`
#define DREAMLUAU_KILL_STATE(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_kill_state, "byond:kill_state")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_kill_state

/// Remove a yielded thread from the yield table without resuming it.
///
/// Arguments:
/// * state - handle to the state
/// * thread - index of the thread in the yield table
///
/// Rust: `fn kill_yielded_thread(state: usize, thread: usize) -> ByondResult<()>`
#define DREAMLUAU_KILL_YIELDED_THREAD(state, thread) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_kill_yielded_thread, "byond:kill_yielded_thread")(state, thread) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_kill_yielded_thread

/// List all sleeping and yielded threads for the state as `list("yields" = ..., "sleeps" = ...)`.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn list_threads(state: usize) -> ByondResult<ThreadList>`
#define DREAMLUAU_LIST_THREADS(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_list_threads, "byond:list_threads")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_list_threads

/// Load and execute a Luau script in the state.
///
/// Compilation and loading count toward the time limit and `"elapsed_ms"`.
/// Field lookups during loading can run Luau callbacks, which also count toward the step budget.
/// A preemptive state can return `"sleep"` before the first line runs.
/// Syntax errors still raise a DM runtime error and do not count as runs.
///
/// Returns an associative list with `"status"` (`"finished"`, `"sleep"`, `"yield"`,
/// or `"error"`), `"name"`, `"elapsed_ms"`, `"steps"`, and status-specific fields (`"return_values"`,
/// `"variants"`, `"index"`, or `"message"`).
///
/// Arguments:
/// * state - handle to the state
/// * code - Luau source code to execute
/// * name - (optional) chunk name shown in debug info and tracebacks
///
/// Rust: `fn load(state: usize, code: String, name: Option<String>) -> ByondResult<ByondValue>`
#define DREAMLUAU_LOAD(state, code, name...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_load, "byond:load")(state, code, name) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_load

/// Mount a previously defined API template onto a state's globals.
///
/// Arguments:
/// * state - handle to the state
/// * name - name of the API template defined via `DREAMLUAU_DEFINE_API`
///
/// Rust: `fn load_api(state: usize, name: String) -> ByondResult<()>`
#define DREAMLUAU_LOAD_API(state, name) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_load_api, "byond:load_api")(state, name) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_load_api

/// Load and execute bytecode produced by `DREAMLUAU_COMPILE` or `DREAMLUAU_TRY_COMPILE`, skipping
/// the parse and compile.
///
/// Only pass strings returned by those two from the same dreamluau build. Luau does
/// not verify bytecode, so altered or hand-made input can crash Dream Daemon.
///
/// Loading and any callbacks it invokes share the script's time and step limits.
/// Returns the same associative list as `DREAMLUAU_LOAD`.
///
/// Arguments:
/// * state - handle to the state
/// * bytecode - base64 string returned by `DREAMLUAU_COMPILE`
/// * name - (optional) chunk name shown in debug info and tracebacks
///
/// Rust: `fn load_bytecode(state: usize, bytecode: String, name: Option<String>) -> ByondResult<ByondValue>`
#define DREAMLUAU_LOAD_BYTECODE(state, bytecode, name...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_load_bytecode, "byond:load_bytecode")(state, bytecode, name) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_load_bytecode

/// Attach a previously defined constant library to a state.
///
/// Mounts the read-only library table in `_G` and registers every `name.MEMBER` entry with
/// Luau's compiler so subsequently loaded chunks fold static accesses at compile time.
///
/// Arguments:
/// * state - handle to the state
/// * name - name of the constant library defined via `DREAMLUAU_DEFINE_CONSTANTS`
///
/// Rust: `fn load_constants(state: usize, name: String) -> ByondResult<()>`
#define DREAMLUAU_LOAD_CONSTANTS(state, name) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_load_constants, "byond:load_constants")(state, name) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_load_constants

/// Attach a previously defined object API template to a state.
///
/// In isolated states, matching datums are wrapped in restricted proxies instead of
/// becoming `nil`. If multiple templates match, the most specific typepath wins.
///
/// Arguments:
/// * state - handle to the state
/// * name - name of the object API template defined via `DREAMLUAU_DEFINE_OBJECT_API`
///
/// Rust: `fn load_object_api(state: usize, name: String) -> ByondResult<()>`
#define DREAMLUAU_LOAD_OBJECT_API(state, name) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_load_object_api, "byond:load_object_api")(state, name) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_load_object_api

/// Create a new Luau state and return its handle.
///
/// When `isolate` is truthy, the `dm`, `list`, `pointer`, `package`, and `require`
/// globals are omitted, plain DM lists passed from DM are deep-copied into Lua tables,
/// datums matching a loaded object API are wrapped as limited proxies (other refs become
/// `nil`), a default 4 MiB memory limit is set, and Lua-to-DM table conversion is capped
/// in nesting depth and entry count.
///
/// Arguments:
/// * isolate - (optional) if truthy, create a sandboxed state without direct DM or filesystem access
///
/// Rust: `fn new_state(isolate: Option<bool>) -> ByondResult<usize>`
#define DREAMLUAU_NEW_STATE(isolate...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_new_state, "byond:new_state")(isolate) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_new_state

/// Reset cumulative execution counters and peak memory tracking for a state.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn reset_state_stats(state: usize) -> ByondResult<()>`
#define DREAMLUAU_RESET_STATE_STATS(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_reset_state_stats, "byond:reset_state_stats")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_reset_state_stats

/// Resume a yielded thread in the state.
///
/// Arguments:
/// * state - handle to the state
/// * index - index of the thread in the state's yielded thread table
/// * arguments - (optional) list of arguments returned by `coroutine.yield`
///
/// Rust: `fn resume(state: usize, index: usize, arguments: Option<Vec<Value>>) -> ByondResult<ByondValue>`
#define DREAMLUAU_RESUME(state, index, arguments...) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_resume, "byond:resume")(state, index, arguments) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_resume

/// Set the global execution limit, in milliseconds.
///
/// Arguments:
/// * limit - execution limit in milliseconds
///
/// Rust: `fn set_execution_limit_millis(limit: u32)`
#define DREAMLUAU_SET_EXECUTION_LIMIT_MILLIS(limit) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_execution_limit_millis, "byond:set_execution_limit_millis")(limit) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_execution_limit_millis

/// Set the global execution limit, in seconds.
///
/// Arguments:
/// * limit - execution limit in seconds
///
/// Rust: `fn set_execution_limit_secs(limit: f32) -> Result<(), TryFromFloatSecsError>`
#define DREAMLUAU_SET_EXECUTION_LIMIT_SECS(limit) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_execution_limit_secs, "byond:set_execution_limit_secs")(limit) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_execution_limit_secs

/// Set a global value in a state.
///
/// In isolated states, plain DM lists are deep-copied into Lua tables and matching datums
/// are wrapped according to loaded object APIs.
///
/// Arguments:
/// * state - handle to the state
/// * name - global variable name
/// * value - value to assign
///
/// Rust: `fn set_global(state: usize, name: String, value: Value) -> ByondResult<()>`
#define DREAMLUAU_SET_GLOBAL(state, name, value) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_global, "byond:set_global")(state, name, value) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_global

/// Set the wrapper proc for calling global procs, or clear it with null.
///
/// The wrapper must have signature `(procname as text, list/arguments)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_global_call_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_GLOBAL_CALL_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_global_call_wrapper, "byond:set_global_call_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_global_call_wrapper

/// Set the wrapper proc for instantiating new datums with `dm.new`, or clear it with null.
///
/// The wrapper must have signature `(type as path, list/arguments)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_new_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_NEW_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_new_wrapper, "byond:set_new_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_new_wrapper

/// Set the wrapper proc for calling object procs, or clear it with null.
///
/// The wrapper must have signature `(target, procname as text, list/arguments)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_object_call_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_OBJECT_CALL_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_object_call_wrapper, "byond:set_object_call_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_object_call_wrapper

/// Set the wrapper proc for Luau's `print`, or clear it with null.
///
/// The wrapper must have signature `(state_id, list/arguments)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_print_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_PRINT_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_print_wrapper, "byond:set_print_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_print_wrapper

/// Set a per-state execution limit override, in milliseconds.
///
/// Arguments:
/// * state - handle to the state
/// * limit - execution limit in milliseconds
///
/// Rust: `fn set_state_execution_limit_millis(state: usize, limit: u32) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_EXECUTION_LIMIT_MILLIS(state, limit) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_execution_limit_millis, "byond:set_state_execution_limit_millis")(state, limit) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_execution_limit_millis

/// Set a per-state execution limit override, in seconds.
///
/// Arguments:
/// * state - handle to the state
/// * limit - execution limit in seconds
///
/// Rust: `fn set_state_execution_limit_secs(state: usize, limit: f32) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_EXECUTION_LIMIT_SECS(state, limit) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_execution_limit_secs, "byond:set_state_execution_limit_secs")(state, limit) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_execution_limit_secs

/// Forbid a state from ever parking a thread, for callers that need the result right away.
///
/// While set, `sleep()` and any `coroutine.yield` that would return control to DM raise a
/// Luau error instead. No new threads are parked. Previously parked threads stay in their
/// queues and follow this rule when resumed. `coroutine.isyieldable()` returns false on the
/// host thread. Script-created coroutines can still yield to the script. Scripts can catch
/// these errors with `pcall`, so a run may still finish normally.
///
/// Cannot be enabled while preemptive yielding is on (preemption parks threads), and cannot
/// be changed while the state is running.
///
/// Arguments:
/// * state - handle to the state
/// * forbid - if truthy, sleeping and yielding to DM raise errors
///
/// Rust: `fn set_state_forbid_yield(state: usize, forbid: bool) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_FORBID_YIELD(state, forbid) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_forbid_yield, "byond:set_state_forbid_yield")(state, forbid) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_forbid_yield

/// Set a state's memory limit in bytes. Pass 0 to remove the limit.
///
/// Arguments:
/// * state - handle to the state
/// * limit - maximum memory in bytes (0 for unlimited)
///
/// Rust: `fn set_state_memory_limit(state: usize, limit: usize) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_MEMORY_LIMIT(state, limit) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_memory_limit, "byond:set_state_memory_limit")(state, limit) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_memory_limit

/// Replace the host's mutable global names for future compilations in this state.
/// Pass `list()` to restore the built-in defaults.
/// Set this before `DREAMLUAU_COMPILE`, even when another state will load the bytecode.
/// This keeps field reads like `memory.x` live, but the table itself can still be cached.
///
/// Arguments:
/// * state - handle to the compiler state
/// * globals - list of global names, e.g. list("memory", "server_memory")
///
/// Rust: `fn set_state_mutable_globals(state: usize, globals: Vec<String>) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_MUTABLE_GLOBALS(state, globals) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_mutable_globals, "byond:set_state_mutable_globals")(state, globals) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_mutable_globals

/// Set a state's Luau compiler optimization level for subsequently loaded chunks (`0`, `1`, or `2`).
///
/// - `0`: no optimizations (fastest compile time, exact line/frame info)
/// - `1`: baseline optimizations without hurting debuggability (default)
/// - `2`: aggressive optimizations including function inlining and loop unrolling
///
/// Arguments:
/// * state - handle to the state
/// * level - optimization level (0, 1, or 2)
///
/// Rust: `fn set_state_optimization_level(state: usize, level: u8) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_OPTIMIZATION_LEVEL(state, level) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_optimization_level, "byond:set_state_optimization_level")(state, level) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_optimization_level

/// Enable or disable preemptive yielding when a state hits its execution limit.
///
/// When enabled, hitting the execution limit pauses the thread and queues it as a sleeping
/// thread (`"status" = "sleep"`) to be resumed with `DREAMLUAU_AWAKEN` on a later tick,
/// instead of terminating with an error. Script-created coroutines and non-yieldable callbacks
/// get a short grace period to return before raising an error.
/// If loading finishes over budget within that grace period, the thread sleeps before
/// the first line. Awakening it continues without loading the script again.
///
/// Errors when enabling it on a state that forbids yields (`DREAMLUAU_SET_STATE_FORBID_YIELD`).
///
/// Arguments:
/// * state - handle to the state
/// * enabled - if truthy, preemptively yield instead of erroring at the execution limit
///
/// Rust: `fn set_state_preemptive(state: usize, enabled: bool) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_PREEMPTIVE(state, enabled) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_preemptive, "byond:set_state_preemptive")(state, enabled) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_preemptive

/// Override the global step budget for this state. Each Luau interrupt check costs one step.
///
/// With preemptive yielding enabled, the host thread pauses as `"sleep"` at a yieldable
/// point once over budget. `DREAMLUAU_AWAKEN` gives it a fresh budget. Time limits still apply.
///
/// Arguments:
/// * state - handle to the state
/// * steps - maximum steps per run (at least 1)
///
/// Rust: `fn set_state_step_budget(state: usize, steps: u32) -> ByondResult<()>`
#define DREAMLUAU_SET_STATE_STEP_BUDGET(state, steps) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_state_step_budget, "byond:set_state_step_budget")(state, steps) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_state_step_budget

/// Set the global step budget per run. Per-state budgets override it.
///
/// One step is one Luau interrupt check. Optimizations can skip checks at calls and loops.
/// The first check past the budget raises an error or, with preemptive yielding enabled,
/// pauses the host thread as `"sleep"` at a yieldable point. Time limits still apply.
///
/// Arguments:
/// * steps - maximum steps per run (at least 1)
///
/// Rust: `fn set_step_budget(steps: u32) -> ByondResult<()>`
#define DREAMLUAU_SET_STEP_BUDGET(steps) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_step_budget, "byond:set_step_budget")(steps) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_step_budget

/// Set a shared wall-clock deadline for the current game tick, in milliseconds from now.
///
/// All Luau runs share this deadline alongside any per-state or global execution limit
/// (whichever expires first wins). Values `<= 0` expire immediately. On states with
/// preemptive yielding enabled, hitting the deadline pauses the thread as `"sleep"` so DM
/// can resume it on the next tick via `DREAMLUAU_AWAKEN`.
///
/// Arguments:
/// * limit - remaining tick budget in milliseconds
///
/// Rust: `fn set_tick_deadline_millis(limit: f32) -> ByondResult<()>`
#define DREAMLUAU_SET_TICK_DEADLINE_MILLIS(limit) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_tick_deadline_millis, "byond:set_tick_deadline_millis")(limit) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_tick_deadline_millis

/// Pass a mob/value to be exposed as `dm.usr` on the next Luau invocation.
///
/// Prefer the `DREAMLUAU_SET_USR` convenience macro when passing the current `usr`.
///
/// Arguments:
/// * new_usr - value to expose as `dm.usr`
///
/// Rust: `fn set_usr(new_usr: &ByondValue)`
#define DREAMLUAU_SET_USR_TO(new_usr) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_usr, "byond:set_usr")(new_usr) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_usr

/// Pass the current `usr` into Dreamluau so Luau scripts can read `dm.usr`.
#define DREAMLUAU_SET_USR DREAMLUAU_SET_USR_TO(usr)

/// Set the wrapper proc for reading object vars, or clear it with null.
///
/// The wrapper must have signature `(target, var)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_var_get_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_VAR_GET_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_var_get_wrapper, "byond:set_var_get_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_var_get_wrapper

/// Set the wrapper proc for writing object vars, or clear it with null.
///
/// The wrapper must have signature `(target, var, value)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_var_set_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_VAR_SET_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_var_set_wrapper, "byond:set_var_set_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_var_set_wrapper

/// Set the wrapper proc for Luau's `warn`, or clear it with null.
///
/// The wrapper must have signature `(state_id, list/arguments)`.
///
/// Arguments:
/// * wrapper - path or name of the wrapper proc, or null to clear
///
/// Rust: `fn set_warn_wrapper(wrapper: String) -> ByondResult<()>`
#define DREAMLUAU_SET_WARN_WRAPPER(wrapper) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_set_warn_wrapper, "byond:set_warn_wrapper")(wrapper) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_set_warn_wrapper

/// Perform one incremental garbage collection step on the state.
///
/// Returns `TRUE` if this step completed a collection cycle, or `FALSE` if work remains.
/// Useful for spreading cleanup across game ticks without taking a full collection pause.
///
/// Arguments:
/// * state - handle to the state
///
/// Rust: `fn step_garbage(state: usize) -> ByondResult<bool>`
#define DREAMLUAU_STEP_GARBAGE(state) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_step_garbage, "byond:step_garbage")(state) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_step_garbage

/// Like `DREAMLUAU_COMPILE`, but a compile error comes back as a list instead of a runtime error.
///
/// Returns `list("status" = "ok", "bytecode" = <base64 string>)` on success, or
/// `list("status" = "error", "line" = <number>, "message" = <text>)` on a compile error.
/// Luau only reports the first error and gives no column, so there is no `"column"` key.
///
/// Arguments:
/// * state - handle to the state
/// * code - Luau source code to compile
///
/// Rust: `fn try_compile(state: usize, code: String) -> ByondResult<ByondValue>`
#define DREAMLUAU_TRY_COMPILE(state, code) (DREAMLUAU_EXISTS ? __DREAMLUAU_EXT(__dreamluau_try_compile, "byond:try_compile")(state, code) : null)
/* This comment bypasses grep checks */ var/static/__dreamluau_try_compile

#endif
