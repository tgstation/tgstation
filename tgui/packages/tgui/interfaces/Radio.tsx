import { map } from 'es-toolkit/compat';
import {
  Box,
  Button,
  DmIcon,
  Dropdown,
  Icon,
  LabeledList,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';
import { toFixed } from 'tgui-core/math';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { RADIO_CHANNELS } from '../constants';
import { Window } from '../layouts';

type LanguageData = {
  name: string;
  icon: string;
  icon_state: string;
};

type RadioData = {
  freqlock: BooleanLike;
  frequency: number;
  minFrequency: number;
  maxFrequency: number;
  listening: BooleanLike;
  broadcasting: BooleanLike;
  command: BooleanLike;
  useCommand: BooleanLike;
  subspace: BooleanLike;
  subspaceSwitchable: BooleanLike;
  channels: Record<string, BooleanLike>;
  speakLanguages: LanguageData[];
  hearLanguages: LanguageData[];
  currentSpeakLanguage: string;
  currentHearLanguage: string;
};

const LanguageSelection = (props: {
  enabled: BooleanLike;
  current: LanguageData | undefined;
  languages: LanguageData[];
  onSelected: (language: string) => void;
}) => {
  const { enabled, current, languages, onSelected } = props;
  return (
    <Dropdown
      disabled={!enabled}
      selected={current?.name}
      options={languages?.map((language) => language.name)}
      onSelected={onSelected}
      displayText={
        current ? (
          <>
            <DmIcon
              icon={current?.icon ?? ''}
              icon_state={current?.icon_state ?? ''}
              mr={1}
            />
            <Box inline={true}>{current.name}</Box>
          </>
        ) : (
          <>
            <Icon mr={1} name="ban" inline={true} />
            <Box inline={true}>Nothing</Box>
          </>
        )
      }
      maxItems={6}
      fluid={true}
      menuWidth={'10rem'}
    />
  );
};

export const Radio = (props) => {
  const { act, data } = useBackend<RadioData>();
  const {
    freqlock,
    frequency,
    minFrequency,
    maxFrequency,
    listening,
    broadcasting,
    command,
    useCommand,
    subspace,
    subspaceSwitchable,
    speakLanguages,
    hearLanguages,
    currentSpeakLanguage,
    currentHearLanguage,
  } = data;
  const tunedChannel = RADIO_CHANNELS.find(
    (channel) => channel.freq === frequency,
  );
  const channels = map(data.channels, (value, key) => ({
    name: key,
    status: !!value,
  }));
  // Calculate window height
  let height = 200;
  if (channels.length > 0) {
    height += channels.length * 25 + 8;
  }
  if (subspace) {
    height += 24;
  }
  if (command) {
    height += 24;
  }

  const speakLanguage = speakLanguages?.find(
    (data) => data.name === currentSpeakLanguage,
  );
  const hearLanguage = hearLanguages?.find(
    (data) => data.name === currentHearLanguage,
  );

  return (
    <Window width={330} height={height}>
      <Window.Content>
        <Section height={'100%'}>
          <LabeledList>
            <LabeledList.Item label="Frequency">
              {(freqlock && (
                <Box inline color="light-gray">
                  {`${toFixed(frequency / 10, 1)} kHz`}
                </Box>
              )) || (
                <NumberInput
                  animated
                  tickWhileDragging
                  unit="kHz"
                  step={0.2}
                  stepPixelSize={10}
                  minValue={minFrequency / 10}
                  maxValue={maxFrequency / 10}
                  value={frequency / 10}
                  format={(value) => toFixed(value, 1)}
                  onChange={(value) =>
                    act('frequency', {
                      adjust: value - frequency / 10,
                    })
                  }
                />
              )}
              {tunedChannel && (
                <Box inline color={tunedChannel.color} ml={2}>
                  [{tunedChannel.name}]
                </Box>
              )}
            </LabeledList.Item>
            <LabeledList.Item label="Audio">
              <Stack my={1} direction="column">
                <Stack.Item>
                  <Stack>
                    <Stack.Item>
                      <Button
                        textAlign="center"
                        icon={listening ? 'volume-up' : 'volume-mute'}
                        selected={listening}
                        onClick={() => act('listen')}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <LanguageSelection
                        enabled={listening && hearLanguages?.length > 1}
                        current={hearLanguage}
                        languages={hearLanguages}
                        onSelected={(val) =>
                          act('translator_hear', { language: val })
                        }
                      />
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  <Stack align="center">
                    <Stack.Item>
                      <Button
                        textAlign="center"
                        icon={broadcasting ? 'microphone' : 'microphone-slash'}
                        selected={broadcasting}
                        onClick={() => act('broadcast')}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <LanguageSelection
                        enabled={speakLanguages?.length > 1}
                        current={speakLanguage}
                        languages={speakLanguages}
                        onSelected={(val) =>
                          act('translator_speak', { language: val })
                        }
                      />
                    </Stack.Item>
                  </Stack>
                </Stack.Item>
                <Stack.Item>
                  {!!command && (
                    <Button
                      icon="bullhorn"
                      selected={useCommand}
                      content={`High volume ${useCommand ? 'ON' : 'OFF'}`}
                      onClick={() => act('command')}
                    />
                  )}
                </Stack.Item>
                <Stack.Item>
                  {!!subspaceSwitchable && (
                    <Button
                      icon="wifi"
                      selected={subspace}
                      content={`Subspace Tx ${subspace ? 'ON' : 'OFF'}`}
                      onClick={() => act('subspace')}
                    />
                  )}
                </Stack.Item>
              </Stack>
            </LabeledList.Item>
            {(!!subspace || channels.length > 0) && (
              <LabeledList.Item label="Channels">
                {channels.length === 0 && (
                  <Box inline color="bad">
                    No encryption keys installed.
                  </Box>
                )}
                <Stack vertical>
                  {channels.map((channel) => (
                    <Box key={channel.name}>
                      <Button
                        icon={channel.status ? 'check-square-o' : 'square-o'}
                        selected={channel.status}
                        content={channel.name}
                        onClick={() =>
                          act('channel', {
                            channel: channel.name,
                          })
                        }
                      />
                      {!subspace && !freqlock && (
                        <Button
                          icon="walkie-talkie"
                          ml={1}
                          disabled={
                            RADIO_CHANNELS.find((c) => c.name === channel.name)
                              ?.freq === frequency
                          }
                          onClick={() =>
                            act('tune_to_channel', {
                              channel: channel.name,
                            })
                          }
                        >
                          Tune
                        </Button>
                      )}
                    </Box>
                  ))}
                </Stack>
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
};
