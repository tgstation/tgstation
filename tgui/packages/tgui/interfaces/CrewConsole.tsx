import { useState } from 'react';
import {
  Box,
  Button,
  Flex,
  Icon,
  Input,
  Section,
  Stack,
  Table,
  Tooltip,
} from 'tgui-core/components';

import type { BooleanLike } from 'tgui-core/react';
import { createSearch } from 'tgui-core/string';

import { useBackend } from '../backend';
import { COLORS } from '../constants';
import { Window } from '../layouts';
import {
  convertXCoordiate,
  convertYCoordiate,
  type MultizMapData,
  StationMap,
} from './common/StationMap';

const HEALTH_COLOR_BY_LEVEL = [
  '#17d568',
  '#c4cf2d',
  '#e67e22',
  '#ed5100',
  '#e74c3c',
  '#801308',
];

const STAT_LIVING = 0;
const STAT_DEAD = 4;

const jobIsHead = (jobId: number) => jobId % 10 === 0;

const SORT_OPTIONS = [
  {
    name: 'Job',
    sort: (a: CrewSensor, b: CrewSensor) => {
      return a.ijob - b.ijob;
    },
  },
  {
    name: 'Name',
    sort: (a: CrewSensor, b: CrewSensor) => {
      if (a.name > b.name) return 1;
      if (a.name < b.name) return -1;
      return 0;
    },
  },
  {
    name: 'Area',
    sort: (a: CrewSensor, b: CrewSensor) => {
      if (a.area === undefined) return 1;
      if (b.area === undefined) return -1;
      if (a.area > b.area) return 1;
      if (a.area < b.area) return -1;
      return 0;
    },
  },
  {
    name: 'Vitals',
    sort: (a: CrewSensor, b: CrewSensor) => {
      if (a.life_status > b.life_status) return -1;
      if (a.life_status < b.life_status) return 1;

      if (b.oxydam === undefined) return -1;
      if (a.oxydam === undefined) return 1;

      if (a.health < b.health) return -1;
      if (a.health > b.health) return 1;

      return 0;
    },
  },
];

const jobToColor = (jobId: number) => {
  if (jobId === 0) {
    return COLORS.department.captain;
  }
  if (jobId >= 10 && jobId < 20) {
    return COLORS.department.security;
  }
  if (jobId >= 20 && jobId < 30) {
    return COLORS.department.medbay;
  }
  if (jobId >= 30 && jobId < 40) {
    return COLORS.department.science;
  }
  if (jobId >= 40 && jobId < 50) {
    return COLORS.department.engineering;
  }
  if (jobId >= 50 && jobId < 60) {
    return COLORS.department.cargo;
  }
  if (jobId >= 60 && jobId < 200) {
    return COLORS.department.service;
  }
  if (jobId >= 200 && jobId < 230) {
    return COLORS.department.centcom;
  }
  return COLORS.department.other;
};

const statToIcon = (life_status: number) => {
  switch (life_status) {
    case STAT_LIVING:
      return 'heart';
    case STAT_DEAD:
      return 'skull';
  }
  return 'heartbeat';
};

const healthToAttribute = (
  oxy: number,
  tox: number,
  burn: number,
  brute: number,
  attributeList: string[],
) => {
  const healthSum = oxy + tox + burn + brute;
  const level = Math.min(Math.max(Math.ceil(healthSum / 25), 0), 5);
  return attributeList[level];
};

type HealthStatProps = {
  type: string;
  value: number;
};

const HealthStat = (props: HealthStatProps) => {
  const { type, value } = props;
  return (
    <Box inline width={2} color={COLORS.damageType[type]} textAlign="center">
      {value}
    </Box>
  );
};

type CrewSensor = {
  name: string;
  assignment: string | undefined;
  ijob: number;
  shown_job: string;
  life_status: number;
  oxydam: number;
  toxdam: number;
  burndam: number;
  brutedam: number;
  area: string | undefined;
  health: number;
  ref: string;
  z_pos?: number;
  x_pos?: number;
  y_pos?: number;
  sechud_icon?: string;
};

type CrewConsoleData = {
  sensors: CrewSensor[];
  link_allowed: BooleanLike;
  has_map?: BooleanLike;
  initial_sorting_index: number;
  initial_map_state: BooleanLike;
  initial_sort_asc: BooleanLike;
  map_data?: MultizMapData;
};

export const CrewConsole = () => {
  const { act, data } = useBackend<CrewConsoleData>();
  const { sensors = [], has_map = false, is_ai = false, map_data, initial_map_state } = data;

  const hasMapBool = Boolean(has_map);
  const initialMapState = Boolean(initial_map_state);
  const [hoveredRef, setHoveredRef] = useState<string | null>(null);
  const [trackedTarget, setTrackedTarget] = useState<CrewSensor | null>(null);
  const [showMap, setShowMap] = useState(hasMapBool && initialMapState);
  const mapVisible = hasMapBool && showMap;

  return (
    <Window title="Crew Monitor" width={mapVisible ? 1100 : 720} height={720}>
      <Window.Content>
        <Stack fill>
          <Stack.Item
            width={mapVisible ? '500px' : '100%'}
            grow={mapVisible ? 0 : 1}
          >
            <CrewTable
              hoveredRef={hoveredRef}
              setHoveredRef={setHoveredRef}
              onTrack={(sensor) => {
                if (is_ai) return;
                setTrackedTarget(sensor);
                if (hasMapBool && !showMap && trackedTarget) setShowMap(true);
              }}
              hasMap={hasMapBool}
              showMap={showMap}
              setShowMap={setShowMap}
              trackedTarget={trackedTarget}
            />
          </Stack.Item>

          {mapVisible && map_data ? (
            <Stack.Item grow={1} shrink={1} height="100%">
              <StationMap
                title="&nbsp;"
                allMapData={map_data}
                targetZ={trackedTarget?.z_pos}
                targetX={convertXCoordiate(
                  trackedTarget?.x_pos,
                  map_data[trackedTarget?.z_pos ?? 0],
                )}
                targetY={convertYCoordiate(
                  trackedTarget?.y_pos,
                  map_data[trackedTarget?.z_pos ?? 0],
                )}
              >
                {(zoom, activeZ) =>
                  sensors
                    .filter((sensor) => sensor.z_pos === activeZ)
                    .map((sensor) => {
                      const isHovered = hoveredRef === sensor.ref;
                      const iconScale = 1 / zoom;

                      const xPct = convertXCoordiate(
                        sensor?.x_pos,
                        map_data[activeZ],
                      );
                      const yPct = convertYCoordiate(
                        sensor?.y_pos,
                        map_data[activeZ],
                      );

                      return (
                        <div
                          key={sensor.ref}
                          onClick={(e) => {
                            e.stopPropagation();
                            act('select_person', { ref: sensor.ref });
                            if (!is_ai) {
                              setTrackedTarget(sensor);
                            }
                          }}
                          onMouseEnter={() => setHoveredRef(sensor.ref)}
                          onMouseLeave={() => setHoveredRef(null)}
                          style={{
                            position: 'absolute',
                            left: `${xPct}%`,
                            bottom: `${yPct}%`,
                            transform: `translate(-50%, 50%) scale(${iconScale})`,
                            transformOrigin: 'center center',
                            cursor: 'pointer',
                            zIndex: isHovered ? 20 : 2,
                          }}
                        >
                          {!!sensor.sechud_icon && (
                            <img
                              src={`data:image/png;base64,${sensor.sechud_icon}`}
                              style={{
                                display: 'block',
                                width: '16px',
                                height: '16px',
                                imageRendering: 'pixelated',
                                opacity: isHovered ? 1 : 0.85,
                                transform: isHovered
                                  ? 'scale(1.25)'
                                  : 'scale(1)',
                                transition: 'transform 0.1s ease-in-out',
                              }}
                            />
                          )}
                        </div>
                      );
                    })
                }
              </StationMap>
            </Stack.Item>
          ) : null}
        </Stack>
      </Window.Content>
    </Window>
  );
};

type CrewTableProps = {
  hoveredRef: string | null;
  setHoveredRef: (ref: string | null) => void;
  onTrack: (sensor: CrewSensor) => void;
  hasMap: boolean;
  showMap: boolean;
  setShowMap: (show: boolean) => void;
  trackedTarget: CrewSensor | null;
};

const CrewTable = (props: CrewTableProps) => {
  const { act, data } = useBackend<CrewConsoleData>();
  const { sensors = [], link_allowed, is_ai, initial_sorting_index, initial_sort_asc } = data;
  const {
    hoveredRef,
    setHoveredRef,
    onTrack,
    hasMap,
    showMap,
    setShowMap,
    trackedTarget,
  } = props;

  const initialSortAsc = Boolean(initial_sort_asc);

  const [sortAsc, setSortAsc] = useState(initialSortAsc);
  const [searchQuery, setSearchQuery] = useState('');
  const [indexOfSortingOption, setIndexOfSortingOption] = useState(initial_sorting_index);

  const setAndTrackSortAsc = (value) => {
    setSortAsc(value);
    act("set_asc", {value: value});
  };

  const setAndTrackShowMap = (show) => {
    setShowMap(show);
    act("set_show_map", { show: show })
  };

  const cycleSortBy = () => {
    const nextIndex = (indexOfSortingOption + 1) % SORT_OPTIONS.length;
    setIndexOfSortingOption(nextIndex);
    act('set_sorting_index', { index: nextIndex })
  };

  const nameSearch = createSearch(
    searchQuery,
    (crew: CrewSensor) => crew.name + ' ' + crew.assignment,
  );

  const sorted = sensors
    .filter(nameSearch)
    .sort((a, b) =>
      sortAsc
        ? SORT_OPTIONS[indexOfSortingOption].sort(a, b)
        : SORT_OPTIONS[indexOfSortingOption].sort(b, a),
    );

  const trackingEnabled = Boolean(
    link_allowed && (is_ai || (hasMap && showMap)),
  );

  return (
    <Section
      fill
      title="&nbsp;"
      scrollable
      buttons={
        <Stack width="100%" align="left">
          <Stack.Item>
            <Button onClick={cycleSortBy}>
              {SORT_OPTIONS[indexOfSortingOption].name}
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Button onClick={() => setAndTrackSortAsc(!sortAsc)}>
              <Icon name={sortAsc ? 'chevron-up' : 'chevron-down'} />
            </Button>
          </Stack.Item>
          <Stack.Item width="167px">
            <Input
              fluid
              placeholder="Search for name or job..."
              onChange={setSearchQuery}
              value={searchQuery}
            />
          </Stack.Item>
          {hasMap ? (
            <Stack.Item>
              <Button
                style={{ marginLeft: '4px' }}
                icon={showMap ? 'chevron-right' : 'chevron-left'}
                tooltip={showMap ? 'Hide Map' : 'Show Map'}
                selected={showMap}
                onClick={() => setAndTrackShowMap(!showMap)}
              />
            </Stack.Item>
          ) : null}
        </Stack>
      }
    >
      <Stack fill>
        <Stack.Item grow>
          <Table>
            <Table.Row>
              <Table.Cell bold>Name</Table.Cell>
              <Table.Cell bold collapsing />
              <Table.Cell bold collapsing textAlign="center">
                Vitals
              </Table.Cell>
              <Table.Cell bold textAlign="center">
                Position
              </Table.Cell>
              {trackingEnabled ? (
                <Table.Cell bold collapsing textAlign="center" />
              ) : null}
            </Table.Row>
            {sorted.map((sensor) => (
              <CrewTableEntry
                sensor_data={sensor}
                key={sensor.ref}
                isHovered={hoveredRef === sensor.ref}
                onMouseEnter={() => setHoveredRef(sensor.ref)}
                onMouseLeave={() => setHoveredRef(null)}
                onTrack={onTrack}
                isTracked={
                  !!(trackedTarget && trackedTarget.ref === sensor.ref)
                }
                hasMap={hasMap}
                mapVisible={showMap}
              />
            ))}
          </Table>
        </Stack.Item>
      </Stack>
    </Section>
  );
};

type CrewTableEntryProps = {
  sensor_data: CrewSensor;
  isHovered: boolean;
  onMouseEnter: () => void;
  onMouseLeave: () => void;
  onTrack: (sensor: CrewSensor | null) => void;
  hasMap: boolean;
  isTracked: boolean;
  mapVisible: boolean;
};

const CrewTableEntry = (props: CrewTableEntryProps) => {
  const { act, data } = useBackend<CrewConsoleData>();
  const { link_allowed, is_ai } = data;
  const {
    sensor_data,
    onMouseEnter,
    onMouseLeave,
    onTrack,
    hasMap,
    isTracked,
    mapVisible,
  } = props;
  const {
    name,
    assignment,
    ijob,
    life_status,
    oxydam,
    toxdam,
    burndam,
    brutedam,
    area,
    ref,
    x_pos,
    y_pos,
    sechud_icon,
    shown_job,
  } = sensor_data;

  const canTrack = x_pos !== undefined && y_pos !== undefined;
  const trackingEnabled = Boolean(
    link_allowed && (is_ai || (hasMap && mapVisible)),
  );

  return (
    <Table.Row
      className="candystripe"
      onMouseEnter={onMouseEnter}
      onMouseLeave={onMouseLeave}
    >
      <Table.Cell bold={jobIsHead(ijob)} color={jobToColor(ijob)}>
        <Flex align="center" gap={1}>
          {!!sechud_icon && (
            <Tooltip content={shown_job}>
              <img
                src={`data:image/png;base64,${sechud_icon}`}
                style={{
                  width: '16px',
                  height: '16px',
                  imageRendering: 'pixelated',
                  flexShrink: 0,
                  marginRight: '6px',
                }}
              />
            </Tooltip>
          )}
          <Box>
            {name}
            {assignment && assignment !== shown_job ? ` (${assignment})` : ''}
          </Box>
        </Flex>
      </Table.Cell>
      <Table.Cell collapsing textAlign="center">
        {oxydam !== undefined ? (
          <Icon
            name={statToIcon(life_status)}
            color={healthToAttribute(
              oxydam,
              toxdam,
              burndam,
              brutedam,
              HEALTH_COLOR_BY_LEVEL,
            )}
            size={1}
          />
        ) : life_status !== STAT_DEAD ? (
          <Icon name="heart" color="#17d568" size={1} />
        ) : (
          <Icon name="skull" color="#801308" size={1} />
        )}
      </Table.Cell>
      <Table.Cell collapsing textAlign="center">
        {oxydam !== undefined ? (
          <Box inline>
            <HealthStat type="oxy" value={oxydam} />
            {'/'}
            <HealthStat type="toxin" value={toxdam} />
            {'/'}
            <HealthStat type="burn" value={burndam} />
            {'/'}
            <HealthStat type="brute" value={brutedam} />
          </Box>
        ) : life_status !== STAT_DEAD ? (
          'Alive'
        ) : (
          'Dead'
        )}
      </Table.Cell>
      <Table.Cell>
        {area !== '~' && area !== undefined ? (
          area
        ) : (
          <Icon name="question" color="#ffffff" size={1} />
        )}
      </Table.Cell>
      {trackingEnabled ? (
        <Table.Cell collapsing>
          <Button
            disabled={!canTrack}
            color={isTracked ? 'green' : undefined}
            onClick={() => {
              if (!canTrack) return;
              if (isTracked) {
                act('deselect_person', { ref: ref });
                onTrack(null);
              } else {
                act('select_person', { ref: ref });
                onTrack(sensor_data);
              }
            }}
          >
            {is_ai ? 'Track' : 'Follow'}
          </Button>
        </Table.Cell>
      ) : null}
    </Table.Row>
  );
};
