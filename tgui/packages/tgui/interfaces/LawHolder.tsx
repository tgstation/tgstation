import { Box, Button, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type LawModule = {
  name: string;
  empty: BooleanLike;
  law: string;
  is_law: BooleanLike;
};

type Data = {
  modules: LawModule[];
  holding_module: BooleanLike;
};

const LawTooltip = (slot: LawModule) => {
  return (
    <Stack vertical>
      <Stack.Item align="center">
        <Box color="green">Programmed law:</Box>
      </Stack.Item>
      <Stack.Item>
        {slot.law ? (
          <Box color="label">{slot.law}</Box>
        ) : (
          <Box color="grey" italic>
            No text programmed
          </Box>
        )}
      </Stack.Item>
    </Stack>
  );
};

export const LawHolder = () => {
  const { act, data } = useBackend<Data>();
  const { modules, holding_module } = data;

  return (
    <Window width={400} height={modules.length * 40}>
      <Window.Content>
        <Section fill>
          <Stack vertical fill>
            {modules.map((slot, index) => (
              <Stack.Item key={index} grow>
                <Stack fill>
                  <Stack.Item>{index + 1}.</Stack.Item>
                  <Stack.Item grow>
                    <Button
                      fluid
                      align="center"
                      disabled={slot.empty && !holding_module}
                      tooltip={
                        slot.is_law ? <LawTooltip {...slot} /> : undefined
                      }
                      onClick={() =>
                        act(
                          holding_module ? 'insert_module' : 'remove_module',
                          {
                            index: index + 1,
                          },
                        )
                      }
                    >
                      {slot.name}
                    </Button>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            ))}
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
