import { capitalize } from 'es-toolkit';
import { type ReactNode, useState } from 'react';
import {
  Box,
  Button,
  DmIcon,
  Flex,
  Floating,
  Icon,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

enum SlotSecurity {
  NONE = 0,
  SCREWED = 1,
  WELDED = 2,
}

type SlotData = {
  name: string;
  security: SlotSecurity;
  ioned: BooleanLike;
  empty: BooleanLike;
  core: BooleanLike;
  can_secure: BooleanLike;
  can_weld: BooleanLike;
  can_remove_by_hand: BooleanLike;
  is_law: BooleanLike;
  law_text: string;
};

type Linkable = {
  name: string;
  ref: string;
};

type Data = {
  // All slots, including empty ones. Index 0 is the core slot if it exists.
  slots: SlotData[];
  // If the ui viewer is holding a module
  holding_module: BooleanLike;
  // If the ui viewer is holding a lawset
  holding_lawset: BooleanLike;
  // If the ui viewer is holding a screwdriver
  holding_screwdriver: BooleanLike;
  // If the ui viewer is holding a welder
  holding_welder: BooleanLike;
  // If the ui viewer is holding a multitool
  holding_multitool: BooleanLike;
  // If the rack has no power
  depowered: BooleanLike;
  // If we are a broadcaster: This represents our parent rack
  parent_rack?: Linkable;
  // If we are a base: This is all silicons we can link to
  linkable_silicons?: Linkable[];
  // If we are a broadcaster: This is all racks we can link to
  linkable_racks?: Linkable[];
  // If we are a base: This is all silicons currently linked to us
  linked_mobs?: string[];
  // Number of modules in all linked racks
  linked_rack_module_count?: number;
  // If refresh is on cooldown
  refresh_cooldown: number;
};

// Determines the color of a slot based on its state
function getSlotColor(slot: SlotData): string {
  if (slot.empty) return slot.core ? '#5AA6FF' : '#83BFB1';
  if (slot.ioned) return '#DD7973';
  return slot.core ? '#4183CD' : '#14BB69';
}

const LawSlotScrew = (props: {
  noscrew: BooleanLike;
  disabled: BooleanLike;
  tooltip?: ReactNode | string | undefined;
  handleScrew: () => void;
}) => {
  return (
    <Button
      tooltip={props.tooltip}
      className={props.noscrew ? 'LawRack__Screw Empty' : 'LawRack__Screw'}
      disabled={props.disabled}
      onClick={props.handleScrew}
    />
  );
};

// Used to construct the screwdriver tooltip
function ScrewdriverTooltip(slot: SlotData, data: Data) {
  if (data.holding_screwdriver) {
    if (slot.security === SlotSecurity.WELDED) {
      return (
        <Stack.Item color="red">
          <Icon name="exclamation" />
          &nbsp; You can't remove the screws without unwelding it first.
        </Stack.Item>
      );
    }
  } else {
    if (slot.security !== SlotSecurity.NONE) {
      return (
        <Stack.Item>
          <Icon name="info" />
          &nbsp; You need a screwdriver to unscrew this module.
        </Stack.Item>
      );
    }
  }
  return undefined;
}

// Used to construct the welder tooltip
function WelderTooltip(slot: SlotData, data: Data) {
  if (slot.empty) return undefined;
  if (data.holding_welder) {
    if (slot.security === SlotSecurity.NONE) {
      return (
        <Stack.Item>
          <Icon name="info" />
          &nbsp; Screw the module into place before welding it.
        </Stack.Item>
      );
    }
  } else {
    const holding_anything = data.holding_screwdriver || data.holding_multitool;
    if (slot.security === SlotSecurity.WELDED && !holding_anything) {
      return (
        <Stack.Item color="red">
          <Icon name="exclamation" />
          &nbsp; You can't remove this module without unwelding it first.
        </Stack.Item>
      );
    }
  }
  return undefined;
}

// Used to construct the law tooltip
function LawTooltip(slot: SlotData) {
  return (
    <>
      <Stack.Item align="center">
        <Box color="green">Programmed law:</Box>
      </Stack.Item>
      <Stack.Item>
        {slot.law_text ? (
          <Box color="label">{slot.law_text}</Box>
        ) : (
          <Box color="grey" italic>
            No text programmed
          </Box>
        )}
      </Stack.Item>
    </>
  );
}

// Used to construct the multitool tooltip
function MultitoolTooltip(slot: SlotData, data: Data) {
  if (!slot.ioned) return undefined;

  if (!data.holding_multitool) {
    return (
      <Stack.Item>
        <Icon name="info" />
        &nbsp; You need a multitool to repair this{' '}
        {slot.can_remove_by_hand ? 'module' : 'slot'}.
      </Stack.Item>
    );
  }
  if (slot.security === SlotSecurity.WELDED) {
    return (
      <Stack.Item color="red">
        <Icon name="exclamation" />
        &nbsp; You can't repair this module while it is welded.
      </Stack.Item>
    );
  }
  return undefined;
}

// Used to construct the core slot tooltip
function SlotTooltip(slot: SlotData, data: Data) {
  if (!slot.can_remove_by_hand && !slot.empty) {
    return (
      <Stack.Item>
        <Icon name="info" />
        &nbsp; You can't remove this module.
      </Stack.Item>
    );
  }

  const holding_anything =
    data.holding_screwdriver || data.holding_welder || data.holding_multitool;
  if (slot.security === SlotSecurity.SCREWED && !holding_anything) {
    return (
      <Stack.Item color="red">
        <Icon name="exclamation" />
        &nbsp; You can't remove this module without unscrewing it first.
      </Stack.Item>
    );
  }

  return undefined;
}

enum TooltipType {
  SCREW = 1 << 0,
  WELDER = 1 << 1,
  LAW = 1 << 2,
  MULTITOOL = 1 << 3,
  SLOT = 1 << 4,
}

// Used to construct a tooltip based on what information might be pertinent
// given all the context of the slot and the player's current tools
function BatchTooltip(slot: SlotData, type: TooltipType, data: Data) {
  const screwTooltip =
    type & TooltipType.SCREW ? ScrewdriverTooltip(slot, data) : undefined;
  const welderTooltip =
    type & TooltipType.WELDER ? WelderTooltip(slot, data) : undefined;
  const lawTooltip =
    type & TooltipType.LAW && slot.is_law ? LawTooltip(slot) : undefined;
  const multitoolTooltip =
    type & TooltipType.MULTITOOL ? MultitoolTooltip(slot, data) : undefined;
  const slotTooltip =
    type & TooltipType.SLOT ? SlotTooltip(slot, data) : undefined;

  if (
    !screwTooltip &&
    !welderTooltip &&
    !lawTooltip &&
    !multitoolTooltip &&
    !slotTooltip
  ) {
    return undefined;
  }
  return (
    <Stack vertical>
      {multitoolTooltip}
      {screwTooltip}
      {welderTooltip}
      {slotTooltip}
      {(!!screwTooltip ||
        !!welderTooltip ||
        !!multitoolTooltip ||
        !!slotTooltip) &&
        !!lawTooltip && <Stack.Divider />}
      {lawTooltip}
    </Stack>
  );
}

// Determines if screw buttons should be disabled
function DisableScrew(data: Data, slot: SlotData) {
  return (
    !data.holding_screwdriver &&
    !slot.can_secure &&
    slot.security !== SlotSecurity.SCREWED
  );
}

// Determines if the welding element should be shown or hidden
function ShowWelding(data: Data, slot: SlotData) {
  return (
    (slot.security === SlotSecurity.WELDED || !!data.holding_welder) &&
    !!slot.can_weld
  );
}

// Determines if welding element should be disabled
function DisableWelding(data: Data, slot: SlotData) {
  return (
    !data.holding_welder ||
    !slot.can_weld ||
    slot.security === SlotSecurity.NONE
  );
}

// Text shown on the welding element
function WeldingText(data: Data, slot: SlotData) {
  if (slot.security === SlotSecurity.WELDED) {
    return 'Welded';
  }
  if (slot.empty) {
    return slot.name || 'Empty';
  }
  return 'Weld Module';
}

// Determines if the multitool element should be shown or hidden
function ShowMultitool(data: Data, slot: SlotData) {
  return !!data.holding_multitool && slot.security !== SlotSecurity.WELDED;
}

// Determines if the multitool element should be disabled
function DisableMultitool(data: Data, slot: SlotData) {
  return !data.holding_multitool || !slot.ioned;
}

// Determines if the base slot element should be shown
function ShowSlot(data: Data, slot: SlotData) {
  // this one's simple, it just shows up if the other ones are not visible
  return !ShowMultitool(data, slot) && !ShowWelding(data, slot);
}

// Determines if the base slot element should be disabled
function DisableSlot(data: Data, slot: SlotData) {
  return (
    slot.security !== SlotSecurity.NONE ||
    (!data.holding_lawset &&
      (data.holding_module
        ? !slot.empty
        : slot.empty || !slot.can_remove_by_hand))
  );
}

const LawSlot = (props: { slot: SlotData; index: number }) => {
  const { act, data } = useBackend<Data>();

  const { slot, index } = props;

  const LawScrewSlotComponent = (
    <LawSlotScrew
      tooltip={BatchTooltip(slot, TooltipType.SCREW, data)}
      noscrew={!slot.can_secure || slot.security === SlotSecurity.NONE}
      disabled={DisableScrew(data, slot)}
      handleScrew={() => act('screw_module', { slot: index + 1 })}
    />
  );

  return (
    <Box
      height="33px"
      backgroundColor={getSlotColor(slot)}
      p={1}
      mb={-0.5}
      className="LawRack__Slot"
    >
      <Flex align="center">
        <Flex.Item mr={1}>{LawScrewSlotComponent}</Flex.Item>
        <Flex.Item width="85%">
          {ShowWelding(data, slot) && (
            <Button
              textAlign="center"
              verticalAlignContent="middle"
              fluid
              tooltip={BatchTooltip(
                slot,
                TooltipType.WELDER | TooltipType.MULTITOOL,
                data,
              )}
              className={
                slot.security === SlotSecurity.WELDED
                  ? 'LawRack__Welded'
                  : undefined
              }
              disabled={DisableWelding(data, slot)}
              onClick={() => act('weld_module', { slot: index + 1 })}
            >
              {WeldingText(data, slot)}
            </Button>
          )}
          {ShowMultitool(data, slot) && (
            <Button
              height="100%"
              textAlign="center"
              verticalAlignContent="middle"
              fluid
              disabled={DisableMultitool(data, slot)}
              tooltip={BatchTooltip(
                slot,
                TooltipType.MULTITOOL | TooltipType.LAW | TooltipType.SLOT,
                data,
              )}
              onClick={() => act('multitool_module', { slot: index + 1 })}
            >
              Repair Ion Damage
            </Button>
          )}
          {ShowSlot(data, slot) && (
            <Button
              height="100%"
              textAlign="center"
              verticalAlignContent="middle"
              fluid
              tooltip={BatchTooltip(
                slot,
                TooltipType.MULTITOOL | TooltipType.LAW | TooltipType.SLOT,
                data,
              )}
              disabled={DisableSlot(data, slot)}
              style={{ textTransform: 'capitalize' }}
              onClick={() =>
                act(
                  (data.holding_module || data.holding_lawset) && slot.empty
                    ? 'insert_module'
                    : 'remove_module',
                  { slot: index + 1 },
                )
              }
            >
              {slot.name || 'Empty'}
            </Button>
          )}
        </Flex.Item>
        <Flex.Item ml={1}>{LawScrewSlotComponent}</Flex.Item>
      </Flex>
    </Box>
  );
};

const LinkableFloating = (props: {
  show_floating: boolean;
  linkable: Linkable[];
  link_act: (ref: string, name: string) => void;
  hide_floating: () => void;
  button: React.ReactNode;
}) => {
  const { show_floating, linkable, link_act, button, hide_floating } = props;

  if (!show_floating) {
    return button;
  }

  return (
    <Floating
      stopChildPropagation
      placement="top-start"
      content={
        <Stack
          fill
          backgroundColor="black"
          p={1}
          style={{
            borderRadius: '4px',
            boxShadow: '0px 4px 8px 3px rgba(0, 0, 0, 0.7)',
            flexDirection: 'column',
          }}
        >
          {linkable.map((item) => (
            <Stack.Item key={item.ref}>
              <Button
                icon="link"
                style={{ textTransform: 'capitalize' }}
                onClick={() => {
                  link_act(item.ref, item.name);
                  if (linkable.length === 1) hide_floating();
                }}
              >
                <b>{item.name}</b>
              </Button>
            </Stack.Item>
          ))}
        </Stack>
      }
    >
      {button}
    </Floating>
  );
};

const UnlinkableFloating = (props: {
  show_floating: boolean;
  unlinkable: string[];
  unlink_act: (index: number, name: string) => void;
  hide_floating: () => void;
  button: React.ReactNode;
  can_unlink: BooleanLike;
  unlink_tooltip?: string;
}) => {
  const {
    button,
    can_unlink,
    hide_floating,
    show_floating,
    unlink_act,
    unlink_tooltip,
    unlinkable,
  } = props;

  if (!show_floating) {
    return button;
  }

  return (
    <Floating
      stopChildPropagation
      placement="top-start"
      content={
        <Stack
          fill
          backgroundColor="black"
          p={1}
          style={{
            borderRadius: '4px',
            boxShadow: '0px 4px 8px 3px rgba(0, 0, 0, 0.7)',
            flexDirection: 'column',
          }}
        >
          {unlinkable.map((name, list_index) => (
            <Stack.Item key={name + list_index}>
              <Button.Confirm
                icon="link"
                confirmContent="Confirm unlink"
                confirmIcon="link-slash"
                style={{ textTransform: 'capitalize' }}
                disabled={!can_unlink}
                tooltip={unlink_tooltip}
                onClick={() => {
                  unlink_act(list_index, name);
                  if (unlinkable.length === 1) hide_floating();
                }}
              >
                <b>{name}</b>
              </Button.Confirm>
            </Stack.Item>
          ))}
        </Stack>
      }
    >
      {button}
    </Floating>
  );
};

const AiFlavorDisplay = (props: { show_face: string }) => {
  return (
    <Box height="60px">
      <DmIcon
        icon="icons/obj/machines/status_display.dmi"
        icon_state="entertainment_frame"
        height="60px"
        width="60px"
        position="absolute"
        left="10px"
      />
      {!!props.show_face && (
        <DmIcon
          icon="icons/obj/machines/status_display.dmi"
          icon_state={props.show_face}
          height="60px"
          width="60px"
          position="absolute"
          left="10px"
        />
      )}
    </Box>
  );
};

const BroadcasterDisplay = () => {
  const { data, act } = useBackend<Data>();
  const { depowered, parent_rack, linkable_racks } = data;

  const [rackLink, setRackLink] = useState(true);
  return (
    <Stack>
      <Stack.Item width="50%">
        <Stack p={1} className="LawRack__Console" vertical>
          <Stack.Item>
            &gt; <b>Linked Rack:</b>
          </Stack.Item>
          <Stack.Item>
            {parent_rack ? capitalize(parent_rack.name) : 'N/A'}
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item width="50%" align="center">
        <Stack vertical fill>
          <Stack.Item>
            <Button
              fluid
              width="100%"
              disabled={depowered || !parent_rack}
              tooltip={
                depowered
                  ? 'No power!'
                  : parent_rack
                    ? undefined
                    : 'No linked rack!'
              }
              fontFamily="monospace"
              color={depowered || !parent_rack ? 'grey' : 'black'}
              onClick={() => act('unlink_rack')}
            >
              &gt; Unlink Rack
            </Button>
          </Stack.Item>
          <Stack.Item>
            <LinkableFloating
              show_floating={rackLink}
              linkable={linkable_racks || []}
              link_act={(ref, name) =>
                act('link_rack', {
                  rack_ref: ref,
                  rack_name: name,
                })
              }
              hide_floating={() => setRackLink(false)}
              button={
                <Button
                  width="100%"
                  disabled={
                    !linkable_racks?.length || depowered || !!parent_rack
                  }
                  tooltip={
                    depowered
                      ? 'No power!'
                      : linkable_racks?.length
                        ? parent_rack
                          ? 'Already linked!'
                          : undefined
                        : 'No linkable racks!'
                  }
                  fontFamily="monospace"
                  color={depowered || parent_rack ? 'grey' : 'black'}
                  onClick={() => setRackLink(!rackLink)}
                >
                  &gt; New Link
                </Button>
              }
            />
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
};

const BaseDisplay = () => {
  const { data, act } = useBackend<Data>();
  const { depowered, linkable_silicons, linked_mobs, parent_rack } = data;

  const [siliconLink, setSiliconLink] = useState(true);
  const [siliconUnlink, setSiliconUnlink] = useState(true);

  return (
    <Stack>
      <Stack.Item>
        <Stack p={1} className="LawRack__Console" vertical>
          <Stack.Item>
            &gt; <b>Linked Silicons:</b>
          </Stack.Item>
          <Stack.Item style={{ wordBreak: 'break-word' }}>
            {linked_mobs?.length ? linked_mobs.join(', ') : 'N/A'}
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item grow>
        <Stack vertical>
          <UnlinkableFloating
            show_floating={siliconUnlink}
            unlinkable={linked_mobs || []}
            can_unlink={!depowered}
            unlink_tooltip={depowered ? 'No power!' : undefined}
            unlink_act={(index, name) =>
              act('unlink_silicon', {
                silicon_index: index,
                silicon_name: name,
              })
            }
            hide_floating={() => setSiliconUnlink(false)}
            button={
              <Button
                width="100%"
                disabled={!linked_mobs?.length || depowered}
                tooltip={
                  depowered
                    ? 'No power!'
                    : linked_mobs?.length
                      ? undefined
                      : 'No linked silicons!'
                }
                color={depowered || !linked_mobs?.length ? 'grey' : 'black'}
                fontFamily="monospace"
                onClick={() => setSiliconUnlink(!siliconUnlink)}
              >
                &gt; Manage Connections
              </Button>
            }
          />
          <Stack.Item>
            <LinkableFloating
              show_floating={siliconLink}
              linkable={linkable_silicons || []}
              link_act={(ref, name) =>
                act('link_silicon', {
                  silicon_ref: ref,
                  silicon_name: name,
                })
              }
              hide_floating={() => setSiliconLink(false)}
              button={
                <Button
                  width="100%"
                  disabled={
                    !linkable_silicons?.length || depowered || !!parent_rack
                  }
                  tooltip={
                    depowered
                      ? 'No power!'
                      : linkable_silicons?.length
                        ? parent_rack
                          ? 'Linked to another rack!'
                          : undefined
                        : 'No linkable silicons!'
                  }
                  color={
                    depowered || !linkable_silicons?.length ? 'gray' : 'black'
                  }
                  fontFamily="monospace"
                  onClick={() => setSiliconLink(!siliconLink)}
                >
                  &gt; New Connection
                </Button>
              }
            />
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
};
export const LawRack = () => {
  const { data, act } = useBackend<Data>();
  const {
    depowered,
    linkable_racks,
    linked_mobs,
    parent_rack,
    slots,
    refresh_cooldown,
    linked_rack_module_count,
  } = data;

  const screen_display = () => {
    if (depowered) {
      return 'off';
    }
    if (parent_rack || linked_mobs?.length) {
      return Math.round(Math.random() * 100) === 1 ? 'ai_hal' : 'ai_sal';
    }
    return 'ai_bsod';
  };

  return (
    <Window title="Module Rack" width={400} height={slots.length * 40 + 200}>
      <Window.Content>
        <Section>
          <Stack vertical>
            {slots.map((slot, index) => (
              <Stack.Item key={index}>
                <LawSlot slot={slot} index={index} />
              </Stack.Item>
            ))}
            {linked_rack_module_count !== undefined && (
              <Stack.Item
                className="LawRack__Console"
                mt={1}
                p={0.5}
                textAlign="center"
              >
                <b>{linked_rack_module_count}</b> other module(s) are being
                loaded remotely.
              </Stack.Item>
            )}
          </Stack>
        </Section>
        <Section
          title="Controls"
          buttons={
            <Button
              icon="refresh"
              disabled={depowered || refresh_cooldown > 0}
              tooltipPosition="left"
              tooltip={
                depowered
                  ? 'No power!'
                  : refresh_cooldown > 0
                    ? `Cooldown: ${Math.round(refresh_cooldown / 10)}s`
                    : 'Refreshes module and link data.'
              }
              onClick={() => act('refresh')}
            />
          }
        >
          <Stack vertical>
            <Stack.Item>
              <Stack>
                {slots.length > 3 && (
                  <Stack.Item width="60px" mr={1} textAlign="center">
                    <AiFlavorDisplay show_face={screen_display()} />
                  </Stack.Item>
                )}
                {linkable_racks && (
                  <Stack.Item grow>
                    <BroadcasterDisplay />
                  </Stack.Item>
                )}
                {linked_mobs && (
                  <Stack.Item grow>
                    <BaseDisplay />
                  </Stack.Item>
                )}
              </Stack>
            </Stack.Item>
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
