import { useState } from 'react';
import {
  Box,
  Button,
  Input,
  Modal,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../../backend';
import type { LuaEditorData, LuaEditorModal } from './types';

type StateSelectModalProps = {
  setModal: (modal: LuaEditorModal) => void;
};

export const StateSelectModal = (props: StateSelectModalProps) => {
  const { act, data } = useBackend<LuaEditorData>();
  const { setModal } = props;

  const [input, setInput] = useState('');
  const [isolated, setIsolated] = useState(false);
  const { states } = data;

  return (
    <Modal position="absolute" width="35%" height="50%" top="25%" left="32.5%">
      <Section
        fill
        scrollable
        title="States"
        buttons={
          <Button
            color="red"
            icon="window-close"
            onClick={() => {
              setModal(undefined);
            }}
          >
            Cancel
          </Button>
        }
      >
        <Stack vertical>
          {states.map((state, i) => (
            <Stack.Item key={i}>
              <Stack align="center">
                <Stack.Item grow>
                  <Button
                    fluid
                    onClick={() => {
                      setModal(undefined);
                      act('switchState', { index: i + 1 });
                    }}
                  >
                    {state.name}
                    {!!state.isolated && (
                      <Box inline ml="0.5rem" color="label">
                        [isolated]
                      </Box>
                    )}
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button.Confirm
                    color="red"
                    icon="trash-alt"
                    confirmIcon="trash-alt"
                    confirmContent={null}
                    tooltip="Kill State"
                    onClick={() => act('killState', { index: i + 1 })}
                  />
                </Stack.Item>
              </Stack>
            </Stack.Item>
          ))}
          <Stack.Item mt="0.5rem">
            <Stack align="center">
              <Stack.Item grow>
                <Input
                  fluid
                  placeholder="New State"
                  value={input}
                  onChange={setInput}
                />
              </Stack.Item>
              <Stack.Item>
                <Button.Checkbox
                  checked={isolated}
                  tooltip="Create a sandboxed isolated state without dm/list/pointer/require access"
                  onClick={() => setIsolated((prev) => !prev)}
                >
                  Isolated
                </Button.Checkbox>
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="plus"
                  onClick={() => {
                    setModal(undefined);
                    act('newState', { name: input, isolated });
                  }}
                />
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Section>
    </Modal>
  );
};
