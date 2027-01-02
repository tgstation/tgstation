-- Type definitions for tgstation's lua/ helper modules (`SS13`, `timer`, `handler_group`).

-- Pinky promise you'll update this whenever you change the actual .lua files in this repo, please? ~Lucy

--- tgstation helper package (`local SS13 = require("SS13")`). Omitted in isolated states.
declare SS13: {
	--- Reference to the DM `SSlua` subsystem.
	SSlua: ByondObject,
	--- Sentinel value used by callbacks and `SS13.await` to target a global proc.
	global_proc: string,
	--- Reference to the `/datum/lua_state` handling this Luau state.
	state: ByondObject,
	--- Ckey of the last user who ran code in this state.
	get_runner_ckey: () -> string,
	--- Client of the last user who ran code in this state, if online.
	get_runner_client: () -> ByondObject?,
	--- Equivalent to DM `ispath(thing, path)`.
	ispath: (thing: any, path: any) -> boolean,
	--- Converts a typepath string into a DM path (or returns an existing path).
	type: (typepath: string | ByondObject) -> ByondObject?,
	--- Equivalent to DM `istype(thing, text2path(type))`.
	istype: (thing: any, type: string | ByondObject) -> boolean,
	--- Builds a DM typecache from a table of typepath strings.
	typecacheof: (string_types: { string | ByondObject }) -> ByondList,
	--- Returns whether `thing` is in `typecache`.
	is_type_in_typecache: (thing: any, typecache: ByondList) -> boolean,
	--- Equivalent to DM `typesof(type)` (or `subtypesof` when `subtypes_only` is true).
	typesof: (type: string | ByondObject, subtypes_only: boolean?) -> ByondList,
	--- Returns the turf containing `thing`, or `nil`.
	get_turf: (thing: ByondObject) -> ByondObject?,
	--- Returns the area containing `thing`, or `nil`.
	get_area: (thing: ByondObject) -> ByondObject?,
	--- Alias for `dm.new`.
	new: (path: string, ...any) -> ByondObject,
	--- Calls `qdel(datum)` if `datum` is valid and returns whether it was deleted.
	qdel: (datum: ByondObject?) -> boolean,
	--- Returns true if `datum` is a valid DM ref that has not been qdeleted.
	is_valid: (datum: any) -> boolean,
	--- Calls `sleep()` if current tick usage exceeds the tick limit.
	check_tick: (high_priority: boolean?) -> (),
	--- Calls a potentially sleeping DM proc via `/datum/promise` and sleeps until it returns `(value, runtime_message)`.
	await: (thing_to_call: ByondObject | string, proc_to_call: string, ...any) -> (any, string?),
	--- Registers a Luau function as a DM signal handler on `datum`.
	register_signal: (datum: ByondObject, signal: string, func: (...any) -> any) -> boolean?,
	--- Unregisters a signal handler (or all handlers for `signal` when `func` is `nil`).
	unregister_signal: (datum: ByondObject, signal: string, func: ((...any) -> any)?) -> (),
	--- Yields the current coroutine for `time` seconds.
	wait: (time: number) -> (),
	--- Runs `func` once after `time` seconds without yielding the caller.
	set_timeout: (time: number, func: () -> ()) -> string?,
	--- Runs `func` every `time` seconds for `amount` iterations (`-1` for infinite) and returns its timer id.
	start_loop: (time: number, amount: number, func: (number?) -> ()) -> string?,
	--- Cancels a running loop timer created with `start_loop`.
	end_loop: (id: string) -> (),
	--- Cancels all running loop timers in this state.
	stop_all_loops: () -> (),
}

--- Timer module (`local timer = require("timer")`). Omitted in isolated states.
declare Timer: {
	--- Yields the current coroutine for `time` seconds.
	wait: (time: number) -> (),
	--- Runs `func` once after `time` seconds without yielding the caller.
	set_timeout: (time: number, func: () -> ()) -> string?,
	--- Runs `func` every `time` seconds for `amount` iterations (`-1` for infinite) and returns its timer id.
	start_loop: (time: number, amount: number, func: (number?) -> ()) -> string?,
	--- Cancels a running loop timer created with `start_loop`.
	end_loop: (id: string) -> (),
	--- Cancels all running loop timers in this state.
	stop_all_loops: () -> (),
}

--- Signal handler group helper (`local HandlerGroup = require("handler_group")`). Omitted in isolated states.
declare HandlerGroup: {
	--- Creates a new empty `HandlerGroup`.
	new: () -> any,
	--- Registers a one-shot signal handler that clears itself after firing once.
	register_once: (datum: ByondObject, signal: string, func: (...any) -> any) -> any,
	--- Registers a signal on `datum` tracked by this group.
	register_signal: (self: any, datum: ByondObject, signal: string, func: (...any) -> any) -> (),
	--- Unregisters all signals tracked by this group.
	clear: (self: any) -> (),
	--- Registers a signal that invokes `func` (if given) and then clears this group.
	clear_on: (self: any, datum: ByondObject, signal: string, func: ((...any) -> any)?) -> (),
}

--- Compile-time direction constants registered by SSlua.
declare dir: {
	NORTH: number,
	SOUTH: number,
	EAST: number,
	WEST: number,
	NORTHEAST: number,
	NORTHWEST: number,
	SOUTHEAST: number,
	SOUTHWEST: number,
	UP: number,
	DOWN: number,
}

--- Compile-time mob health stat constants registered by SSlua.
declare stat: {
	STABLE: number,
	SOFT_CRIT: number,
	HARD_CRIT: number,
	DEAD: number,
}

--- Compile-time damage type constants registered by SSlua.
declare damage: {
	BRUTE: string,
	BURN: string,
	TOX: string,
	OXY: string,
	STAMINA: string,
	BRAIN: string,
}

--- Compile-time BYOND decisecond multipliers registered by SSlua.
declare time: {
	DECISECONDS: number,
	SECONDS: number,
	MINUTES: number,
	HOURS: number,
}
