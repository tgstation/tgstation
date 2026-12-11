-- Type definitions for dreamluau's Luau environment.
-- Note: isolated states (DREAMLUAU_NEW_STATE(TRUE)) omit `dm`, `list`, `pointer`, and `package`.

--- Userdata wrapper around a BYOND value (datum, list, client, world, typepath, appearance, or pointer).
--- Supports var/proc indexing, list indexing, `#` length, generalized `for _, v in` iteration, `==`, and `tostring`.
export type ByondObject = typeof(setmetatable({} :: { [any]: any }, {} :: {
	__len: (self: any) -> number,
	__tostring: (self: any) -> string,
	__iter: (self: any) -> (() -> (number?, any), any, number),
}))

--- A BYOND `/list`, `/alist`, `vars`, or pseudo-list userdata.
export type ByondList = ByondObject

--- A BYOND pointer (`&var`) userdata.
export type ByondPointer = ByondObject

--- Yields the active thread and places it at the back of the state's sleep queue.
--- DM resumes queued threads in FIFO order via `DREAMLUAU_AWAKEN`.
declare function sleep(): ()

--- Compiles Luau source text into a callable function.
--- Raises an error on syntax error. Only accepts text source, never compiled bytecode.
declare function loadstring(code: string): (...any) -> ...any

--- Calls the DM print wrapper proc with `(state_id, list/arguments)`.
--- Raises an error if no print wrapper is set via `DREAMLUAU_SET_PRINT_WRAPPER`.
declare function print(...: any): ()

--- Calls the DM warn wrapper proc with `(state_id, list/arguments)`.
--- Raises an error if no warn wrapper is set via `DREAMLUAU_SET_WARN_WRAPPER`.
declare function warn(...: any): ()

--- Evaluates `value` using DM truthiness rules (`nil`, `false`, `0`, and `""` are false; `"0"`, tables, and live DM objects are true).
--- Wrapped DM objects delegate to BYOND's `ByondValue_IsTrue`. Available in both normal and isolated states.
declare function is_true(value: any): boolean

--- Numeric handle to this Luau state in dreamluau.
declare _state_id: number

--- Volatile fields describing the current execution context.
declare _exec: {
	--- The next open integer index in the state's yielded thread table when calling `coroutine.yield`.
	next_yield_index: number,
	--- The active execution time limit in milliseconds (per-state override or global), or `nil` if unset.
	limit: number?,
	--- Elapsed execution time in milliseconds for the current top-level call, including re-entrant DM calls.
	time: number,
	--- Remaining milliseconds before DM's shared tick deadline expires (`DREAMLUAU_SET_TICK_DEADLINE_MILLIS`), or `nil` if unset.
	tick_remaining: number?,
}

--- Helpers for interacting with DM globals, objects, and procs. Omitted in isolated states.
declare dm: {
	--- Static reference to the DM `world`.
	world: ByondObject,
	--- Static reference to DM global variables (`global.vars`).
	global_vars: ByondObject,
	--- Lookup table that returns wrapper functions for DM global procs by name.
	--- If the global call wrapper is set, calls it as `(procname, list/arguments)`.
	global_procs: { [string]: (...any) -> any },
	--- Reads `var` directly from `object`, bypassing procs that shadow a var of the same name.
	--- Uses the var-get wrapper if set.
	get_var: (object: ByondObject, var: string) -> any,
	--- Instantiates a new DM datum at `path` with the given arguments.
	--- Uses the new wrapper if set.
	new: (path: string, ...any) -> ByondObject,
	--- Returns `true` if `ref` is a userdata referencing a live BYOND object.
	is_valid_ref: (ref: any) -> boolean,
	--- Current DM `usr` pushed via `DREAMLUAU_SET_USR`, or `nil` if unset.
	usr: ByondObject?,
}

--- Wrappers for DM built-in list procs and Luau table conversion helpers. Omitted in isolated states.
declare list: {
	--- Appends one or more items to `list` (`list.Add(...)`).
	add: (list: ByondList, ...any) -> (),
	--- Returns a shallow copy of `list`, optionally sliced by 1-based `start` and `end_` indices (`list.Copy(start, end)`).
	copy: (list: ByondList, start: number?, end_: number?) -> ByondList,
	--- Removes elements from `list` in place between 1-based `start` and `end_` (`list.Cut(start, end)`).
	cut: (list: ByondList, start: number?, end_: number?) -> (),
	--- Returns the 1-based index of `item` in `list`, or `0` if not found (`list.Find(item, start, end)`).
	find: (list: ByondList, item: any, start: number?, end_: number?) -> number,
	--- Inserts items into `list` at 1-based `index` (`list.Insert(index, ...)`).
	insert: (list: ByondList, index: number, ...any) -> number,
	--- Joins elements of `list` into a string separated by `glue` (`list.Join(glue, start, end)`).
	join: (list: ByondList, glue: string, start: number?, end_: number?) -> string,
	--- Removes the first occurrence of each item from `list` (`list.Remove(...)`).
	remove: (list: ByondList, ...any) -> number,
	--- Removes all occurrences of each item from `list` (`list.RemoveAll(...)`).
	remove_all: (list: ByondList, ...any) -> number,
	--- Replaces the slice `[start, end_)` of `list` with the provided items (`list.Splice(start, end, ...)`).
	splice: (list: ByondList, start: number?, end_: number?, ...any) -> (),
	--- Swaps the elements at `index_1` and `index_2` in `list` (`list.Swap(index_1, index_2)`).
	swap: (list: ByondList, index_1: number, index_2: number) -> (),
	--- Copies a Luau table into a new DM `/list`.
	from_table: (tbl: { [any]: any }) -> ByondList,
	--- Copies a DM list into a Luau table. When `deep` is `true`, nested lists are converted recursively (preserving cycles).
	to_table: (list: ByondList, deep: boolean?) -> { [any]: any },
	--- Returns a new DM `/list` containing only entries in `list` whose key/element is of DM type `path`.
	filter: (list: ByondList, path: string) -> ByondList,
}

--- Helpers for dereferencing and mutating DM pointers (`&var`). Omitted in isolated states.
--- Note: pointer reads and writes bypass var wrapper procs.
declare pointer: {
	--- Reads the current value referenced by `ptr`. Raises an error if `ptr` is not a pointer.
	read: (ptr: ByondPointer) -> any,
	--- Writes `value` through `ptr`. Raises an error if `ptr` is not a pointer.
	write: (ptr: ByondPointer, value: any) -> (),
	--- Reads `value` if it is a pointer; otherwise returns `value` unchanged.
	unwrap: (value: any) -> any,
}

--- Lua 5.1-style module loader state backing `require`. Omitted in isolated states.
declare package: {
	--- Cache of already-loaded modules keyed by module name.
	loaded: { [string]: any },
	--- Ordered list of loader functions tried by `require(modname)`.
	loaders: { (modname: string) -> (((string, any) -> any) | string | nil, any?) },
	--- Semicolon-separated search path read from `LUAU_PATH` or `LUA_PATH` (defaults to `"?.luau;?.lua"`).
	path: string,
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
