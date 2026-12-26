import { useState } from 'react';
import {
  Button,
  Input,
  LabeledList,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { LuaEditorData } from './types';

function formatBytes(bytes: number): string {
  if (bytes >= 1024 * 1024) {
    return `${(bytes / (1024 * 1024)).toFixed(2)} MiB`;
  }
  if (bytes >= 1024) {
    return `${(bytes / 1024).toFixed(1)} KiB`;
  }
  return `${bytes} B`;
}

export const StatsTab = () => {
  const { act, data } = useBackend<LuaEditorData>();
  const { stateStats, stateConfig } = data;

  const [execLimitInput, setExecLimitInput] = useState('');
  const [memLimitInput, setMemLimitInput] = useState('');

  if (!stateStats || !stateConfig) {
    return null;
  }

  const hasMemLimit = stateStats.memory_limit > 0;
  const memRatio = hasMemLimit
    ? Math.min(stateStats.memory_bytes / stateStats.memory_limit, 1)
    : 0;

  return (
    <Stack vertical>
      <Stack.Item>
        <Section
          title="Runtime Stats"
          buttons={
            <>
              <Button icon="sync" onClick={() => act('refreshStats')}>
                Refresh
              </Button>
              <Button icon="broom" onClick={() => act('collectGarbage')}>
                Collect GC
              </Button>
              <Button icon="undo" onClick={() => act('resetStats')}>
                Reset Stats
              </Button>
            </>
          }
        >
          <LabeledList>
            <LabeledList.Item label="State ID">
              {stateStats.state} ({stateStats.isolated ? 'Isolated' : 'Full'})
            </LabeledList.Item>
            <LabeledList.Item label="Memory">
              {hasMemLimit ? (
                <ProgressBar
                  value={memRatio}
                  ranges={{
                    good: [0, 0.7],
                    average: [0.7, 0.9],
                    bad: [0.9, 1],
                  }}
                >
                  {formatBytes(stateStats.memory_bytes)} /{' '}
                  {formatBytes(stateStats.memory_limit)}
                </ProgressBar>
              ) : (
                `${formatBytes(stateStats.memory_bytes)} (unlimited)`
              )}
            </LabeledList.Item>
            <LabeledList.Item label="Peak Memory">
              {formatBytes(stateStats.peak_memory_bytes)}
            </LabeledList.Item>
            <LabeledList.Item label="Execution Time">
              {stateStats.total_exec_ms.toFixed(2)} ms total /{' '}
              {stateStats.max_exec_ms.toFixed(2)} ms max
            </LabeledList.Item>
            <LabeledList.Item label="Steps">
              {stateStats.total_steps.toLocaleString()} total /{' '}
              {stateStats.max_steps.toLocaleString()} max
            </LabeledList.Item>
            <LabeledList.Item label="Runs">
              {stateStats.run_count} runs, {stateStats.sleep_count} sleeps,{' '}
              {stateStats.yield_count} yields, {stateStats.error_count} errors
            </LabeledList.Item>
            <LabeledList.Item label="Active Threads">
              {stateStats.sleeping_threads} sleeping,{' '}
              {stateStats.yielded_threads} yielded
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Section title="State Controls">
          <LabeledList>
            <LabeledList.Item label="Preemptive Yielding">
              <Button.Checkbox
                checked={!!stateConfig.preemptive}
                onClick={() => act('togglePreemptive')}
              >
                {stateConfig.preemptive ? 'Enabled' : 'Disabled'}
              </Button.Checkbox>
            </LabeledList.Item>
            <LabeledList.Item label="Optimization Level">
              {[0, 1, 2].map((level) => (
                <Button
                  key={level}
                  selected={stateConfig.optimizationLevel === level}
                  onClick={() => act('setOptimizationLevel', { level })}
                >
                  O{level}
                </Button>
              ))}
            </LabeledList.Item>
            <LabeledList.Item label="Execution Limit">
              <Stack align="center">
                <Stack.Item grow>
                  <Input
                    fluid
                    placeholder={
                      stateConfig.executionLimitMs !== null
                        ? `${stateConfig.executionLimitMs} ms`
                        : 'Global default (ms)'
                    }
                    value={execLimitInput}
                    onChange={setExecLimitInput}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    onClick={() => {
                      act('setExecutionLimit', { limit: execLimitInput });
                      setExecLimitInput('');
                    }}
                  >
                    Set
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    disabled={stateConfig.executionLimitMs === null}
                    onClick={() => {
                      act('setExecutionLimit', { limit: null });
                      setExecLimitInput('');
                    }}
                  >
                    Clear
                  </Button>
                </Stack.Item>
              </Stack>
            </LabeledList.Item>
            <LabeledList.Item label="Memory Limit (KiB)">
              <Stack align="center">
                <Stack.Item grow>
                  <Input
                    fluid
                    placeholder={
                      stateConfig.memoryLimit > 0
                        ? `${Math.round(stateConfig.memoryLimit / 1024)} KiB`
                        : 'Unlimited (KiB)'
                    }
                    value={memLimitInput}
                    onChange={setMemLimitInput}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    onClick={() => {
                      const kib = Number(memLimitInput);
                      if (!Number.isNaN(kib) && kib >= 0) {
                        act('setMemoryLimit', {
                          limit: Math.round(kib * 1024),
                        });
                        setMemLimitInput('');
                      }
                    }}
                  >
                    Set
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    disabled={stateConfig.memoryLimit === 0}
                    onClick={() => {
                      act('setMemoryLimit', { limit: 0 });
                      setMemLimitInput('');
                    }}
                  >
                    Clear
                  </Button>
                </Stack.Item>
              </Stack>
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </Stack.Item>
    </Stack>
  );
};
