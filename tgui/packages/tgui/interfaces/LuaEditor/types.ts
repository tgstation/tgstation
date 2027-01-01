import type { BooleanLike } from 'tgui-core/react';

export type LuaEditorModal = 'states' | 'viewChunk' | 'call' | undefined;

export type ListElement = { key: any; value: any };
export type ListPath = { index: number; type: 'key' | 'value' | 'entry' }[];

export type VariantList = ({
  key: Variant | null;
  value?: Variant | null;
} | null)[];
type ParameterizedVariant =
  | ['list', VariantList]
  | ['cycle', [number, 'key' | 'value'][]]
  | ['ref', string];

export type Variant =
  | 'error'
  | 'function'
  | 'thread'
  | 'userdata'
  | 'error_as_value'
  | ParameterizedVariant
  | null;

type LuaGlobals = {
  values: ListElement[];
  variants: VariantList;
};

type Task = { index: number; name: string };

type LuaTasks = {
  sleeps: Task[];
  yields: Task[];
};

export type CallInfo = {
  type: 'callFunction' | 'resumeTask';
  params: Partial<{ index: number; indices: number[] }>;
};

type HasName = { name: string };
type HasTiming = { elapsed_ms?: number; steps?: number };
type HasReturnValues = {
  return_values: ListElement[];
  variants: VariantList;
};
type HasMessage = { message: string };
type FinishedLog = HasName &
  HasTiming & {
    status: 'finished';
  } & HasReturnValues;
type SleepLog = HasName &
  HasTiming & {
    status: 'sleep';
  };
type YieldLog = HasName &
  HasTiming & {
    status: 'yield';
  } & HasReturnValues;
type PrintLog = {
  status: 'print';
} & HasMessage;
type WarnLog = {
  status: 'warn';
} & HasMessage;
type ErrorLog = HasName &
  HasTiming & {
    status: 'error';
  } & HasMessage;
type PanicLog = HasName & {
  status: 'panic';
} & HasMessage;
type RuntimeLog = {
  status: 'runtime';
  line: number;
  file: string;
  stack: string[];
} & HasMessage;

export type LogEntry = (
  | FinishedLog
  | SleepLog
  | YieldLog
  | PrintLog
  | WarnLog
  | ErrorLog
  | PanicLog
  | RuntimeLog
) & { chunk?: string; repeats: number };

export type LuaStateSummary = {
  name: string;
  isolated: BooleanLike;
};

export type LuaStateStats = {
  state: number;
  isolated: BooleanLike;
  memory_bytes: number;
  peak_memory_bytes: number;
  memory_limit: number;
  total_exec_ms: number;
  max_exec_ms: number;
  total_steps: number;
  max_steps: number;
  run_count: number;
  sleep_count: number;
  yield_count: number;
  error_count: number;
  sleeping_threads: number;
  yielded_threads: number;
};

export type LuaStateConfig = {
  name: string;
  isolated: BooleanLike;
  preemptive: BooleanLike;
  executionLimitMs: number | null;
  memoryLimit: number;
  optimizationLevel: number;
};

export type LuaEditorData = {
  forceModal: LuaEditorModal;
  forceViewChunk?: string;
  forceInput?: string;
  noStateYet: BooleanLike;
  stateId?: number;
  draftCode?: string;
  states: LuaStateSummary[];
  page: number;
  pageCount: number;
  lastError?: string;
  showGlobalTable: BooleanLike;
  supressRuntimes: BooleanLike;
  globals: LuaGlobals;
  tasks: LuaTasks;
  stateStats?: LuaStateStats;
  stateConfig?: LuaStateConfig;
  stateLog: LogEntry[];
  callArguments: ListElement[];
};
