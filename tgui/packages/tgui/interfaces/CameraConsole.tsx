import { sortBy } from 'es-toolkit';
import { filter } from 'es-toolkit/compat';
import { useState } from 'react';
import {
  Button,
  ByondUi,
  Input,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import { type BooleanLike, classes } from 'tgui-core/react';
import { createSearch } from 'tgui-core/string';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  convertXCoordiate,
  convertYCoordiate,
  type MultizMapData,
  StationMap,
} from './common/StationMap';

type ByondRef = string;

type Data = {
  activeCamera: Camera & { status: BooleanLike };
  cameras: Camera[];
  mobileCameras: Record<ByondRef, Camera>[] | null;
  can_spy: BooleanLike;
  mapRef: string;
  network: string[];
  mapData?: MultizMapData;
  default_z?: number;
};

type Camera = {
  name: string;
  ref: ByondRef;
  mobile: BooleanLike;
  position?: { x: number | null; y: number | null; z: number | null };
};

/**
 * Returns previous and next camera names relative to the currently
 * active camera.
 */
const prevNextCamera = (
  cameras: Camera[],
  activeCamera: Camera & { status: BooleanLike },
) => {
  if (!activeCamera || cameras.length < 2) {
    return [];
  }

  const index = cameras.findIndex((camera) => camera.ref === activeCamera.ref);

  switch (index) {
    case -1: // Current camera is not in the list
      return [cameras[cameras.length - 1].ref, cameras[0].ref];

    case 0: // First camera
      if (cameras.length === 2) return [cameras[1].ref, cameras[1].ref]; // Only two

      return [cameras[cameras.length - 1].ref, cameras[index + 1].ref];

    case cameras.length - 1: // Last camera
      if (cameras.length === 2) return [cameras[0].ref, cameras[0].ref];

      return [cameras[index - 1].ref, cameras[0].ref];

    default:
      // Middle camera
      return [cameras[index - 1].ref, cameras[index + 1].ref];
  }
};

/**
 * Camera selector.
 *
 * Filters cameras, applies search terms and sorts the alphabetically.
 */
const selectCameras = (cameras: Camera[], searchText = ''): Camera[] => {
  let queriedCameras = filter(cameras, (camera: Camera) => !!camera.name);
  if (searchText) {
    const testSearch = createSearch(
      searchText,
      (camera: Camera) => camera.name,
    );
    queriedCameras = filter(queriedCameras, testSearch);
  }
  queriedCameras = sortBy(queriedCameras, [(c) => c.name]);

  return queriedCameras;
};

export const CameraConsole = () => {
  const { data } = useBackend<Data>();
  const { mapData } = data;
  return (
    <Window width={mapData ? 1200 : 850} height={675}>
      <Window.Content>
        <CameraContent />
      </Window.Content>
    </Window>
  );
};

export const CameraContent = () => {
  const { act, data } = useBackend<Data>();
  const [searchText, setSearchText] = useState('');
  const { mapData, cameras, activeCamera, mobileCameras, default_z } = data;
  return (
    <Stack fill>
      <Stack.Item grow width={mapData ? '33%' : undefined}>
        {mapData ? (
          <StationMap
            title={false}
            allMapData={mapData}
            targetX={convertXCoordiate(
              activeCamera?.position?.x,
              mapData[activeCamera?.position?.z ?? 0],
            )}
            targetY={convertYCoordiate(
              activeCamera?.position?.y,
              mapData[activeCamera?.position?.z ?? 0],
            )}
            targetZ={activeCamera?.position?.z ?? default_z}
            buttonsInStack
            preStackChildren={
              <NoticeBox>Click any dot to view that camera.</NoticeBox>
            }
          >
            {(zoom, activeZ) =>
              cameras
                .filter((camera) => camera.position?.z === activeZ)
                .map((camera) => {
                  const isSelected = activeCamera?.ref === camera.ref;
                  const iconScale = 1 / zoom;

                  // mobile camera position updates contantly
                  // while camera position is static
                  const xPct = convertXCoordiate(
                    mobileCameras?.[camera.ref]?.position?.x ??
                      camera.position?.x,
                    mapData[activeZ],
                  );
                  const yPct = convertYCoordiate(
                    mobileCameras?.[camera.ref]?.position?.y ??
                      camera.position?.y,
                    mapData[activeZ],
                  );

                  return (
                    <Button
                      key={camera.ref}
                      onClick={(e) => {
                        e.stopPropagation();
                        act('switch_camera', {
                          camera: isSelected ? null : camera.ref,
                        });
                      }}
                      width="16px"
                      height="16px"
                      backgroundColor={
                        isSelected
                          ? camera.mobile
                            ? '#00ffff'
                            : '#00FF00'
                          : camera.mobile
                            ? 'blue'
                            : 'red'
                      }
                      style={{
                        position: 'absolute',
                        left: `${xPct}%`,
                        bottom: `${yPct}%`,
                        transform: `translate(-50%, 50%) scale(${iconScale})`,
                        transformOrigin: 'center center',
                        cursor: 'pointer',
                        zIndex: isSelected ? 20 : 2,
                        opacity: isSelected ? 1 : 0.85,
                        borderRadius: '50%',
                        border: `2px solid black`,
                      }}
                    />
                  );
                })
            }
          </StationMap>
        ) : (
          <CameraSelector
            searchText={searchText}
            setSearchText={setSearchText}
          />
        )}
      </Stack.Item>
      <Stack.Item grow={3}>
        <CameraControls searchText={searchText} />
      </Stack.Item>
    </Stack>
  );
};

const CameraSelector = (props) => {
  const { act, data } = useBackend<Data>();
  const { searchText, setSearchText } = props;
  const { activeCamera } = data;
  const cameras = selectCameras(data.cameras, searchText);

  return (
    <Stack fill vertical>
      <Stack.Item>
        <Input
          autoFocus
          fluid
          mt={1}
          placeholder="Search for a camera"
          onChange={setSearchText}
          value={searchText}
        />
      </Stack.Item>
      <Stack.Item grow>
        <Section fill scrollable>
          {cameras.map((camera) => (
            // We're not using the component here because performance
            // would be absolutely abysmal (50+ ms for each re-render).
            <div
              key={camera.ref}
              title={camera.name}
              className={classes([
                'Button',
                'Button--fluid',
                'Button--color--transparent',
                'Button--ellipsis',
                activeCamera?.ref === camera.ref
                  ? 'Button--selected'
                  : 'candystripe',
              ])}
              onClick={() =>
                act('switch_camera', {
                  camera: camera.ref,
                })
              }
            >
              {camera.name}
            </div>
          ))}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

const CameraControls = (props: { searchText: string }) => {
  const { act, data } = useBackend<Data>();
  const { activeCamera, can_spy, mapRef } = data;
  const { searchText } = props;

  const cameras = selectCameras(data.cameras, searchText);

  const [prevCamera, nextCamera] = prevNextCamera(cameras, activeCamera);

  return (
    <Section fill>
      <Stack fill vertical>
        <Stack.Item>
          <Stack fill>
            <Stack.Item grow>
              {activeCamera?.status ? (
                <NoticeBox info>{activeCamera.name}</NoticeBox>
              ) : (
                <NoticeBox danger>No input signal</NoticeBox>
              )}
            </Stack.Item>

            <Stack.Item>
              {!!can_spy && (
                <Button
                  icon="magnifying-glass"
                  tooltip="Track Person"
                  onClick={() => act('start_tracking')}
                />
              )}
            </Stack.Item>

            <Stack.Item>
              <Button
                icon="chevron-left"
                disabled={!prevCamera}
                onClick={() =>
                  act('switch_camera', {
                    camera: prevCamera,
                  })
                }
              />
            </Stack.Item>

            <Stack.Item>
              <Button
                icon="chevron-right"
                disabled={!nextCamera}
                onClick={() =>
                  act('switch_camera', {
                    camera: nextCamera,
                  })
                }
              />
            </Stack.Item>
          </Stack>
        </Stack.Item>
        <Stack.Item grow>
          <ByondUi
            height="100%"
            width="100%"
            params={{
              id: mapRef,
              type: 'map',
            }}
          />
        </Stack.Item>
      </Stack>
    </Section>
  );
};
