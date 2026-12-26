import { useCallback, useEffect, useRef, useState } from 'react';
import { Button, Section, Stack } from 'tgui-core/components';

export type StationMapProps = {
  // Title to display: `false` to show to title, '&nbsp;' to hide it but keep space
  title?: React.ReactNode;
  // Data for the map, keyed by Z-level (as strings, i.e. "2", "3")
  allMapData?: Record<string, MapData>;
  // Target Z-level to focus on initially (as a number)
  targetZ?: number;
  // Target X-coordinate to focus on initially (as a percentage)
  targetX?: number;
  // Target Y-coordinate to focus on initially (as a percentage)
  targetY?: number;
  // Children to render INSIDE the map, can optionally be a function
  // that receives the current zoom level as an argument and returns React nodes to render.
  children?:
    | React.ReactNode
    | ((zoom: number, activeZ: number) => React.ReactNode);
  // Whether the map control buttons should be rendered within the stack
  // or within the section next to the title
  buttonsInStack?: boolean;
  // Content to render before the map
  preStackChildren?: React.ReactNode;
  // Content to render after the map
  postStackChildren?: React.ReactNode;
};

type MapData = {
  map_image?: string;
  min_x?: number;
  min_y?: number;
  map_w?: number;
  map_h?: number;
  grid_w?: number;
  grid_h?: number;
  area_grid?: string[][];
};

export type MultizMapData = Record<string, MapData>;

export const StationMap = (props: StationMapProps) => {
  const {
    title = 'Station Map',
    allMapData,
    targetZ,
    targetX,
    targetY,
    children,
    buttonsInStack,
    preStackChildren,
    postStackChildren,
  } = props;

  const [hoverArea, setHoverArea] = useState<string | null>(null);
  const [mousePos, setMousePos] = useState<{ x: number; y: number } | null>(
    null,
  );

  const possibleMaps = Object.keys(allMapData ?? {}).sort(
    (a, b) => Number(a) - Number(b),
  );
  const [zoom, setZoom] = useState(1);
  const [pan, setPan] = useState({ x: 0, y: 0 });
  const [isDragging, setIsDragging] = useState(false);
  const [dragStart, setDragStart] = useState({ x: 0, y: 0 });
  const [panStart, setPanStart] = useState({ x: 0, y: 0 });
  const [shownMap, setShownMap] = useState(
    possibleMaps[targetZ ?? possibleMaps.length - 1],
  );
  const viewportRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<HTMLDivElement>(null);

  const {
    map_image: mapImage,
    min_x: minX,
    min_y: minY,
    grid_w: gridW,
    grid_h: gridH,
    area_grid: areaGrid,
  } = allMapData?.[shownMap] ?? {};

  const focusOnCoordinates = useCallback(
    (xPct: number, yPct: number, zPct: number) => {
      setShownMap(zPct.toString());
      if (!viewportRef.current) return;

      const rect = viewportRef.current.getBoundingClientRect();
      const W = rect.width;
      const H = rect.height;

      const targetZoom = 2.5;
      setZoom(targetZoom);

      const panX = targetZoom * (0.5 - xPct / 100) * W;
      const panY = targetZoom * (yPct / 100 - 0.5) * H;

      setPan({ x: panX, y: panY });
    },
    [],
  );

  useEffect(() => {
    if (
      targetX !== undefined &&
      targetY !== undefined &&
      targetZ !== undefined
    ) {
      focusOnCoordinates(targetX, targetY, targetZ);
    }
  }, [targetX, targetY, targetZ, focusOnCoordinates]);

  const handleMouseDown = (e: React.MouseEvent<HTMLDivElement>) => {
    if (e.button !== 0) return;
    setIsDragging(true);
    setDragStart({ x: e.clientX, y: e.clientY });
    setPanStart({ ...pan });
  };

  const handleMouseMove = (e: React.MouseEvent<HTMLDivElement>) => {
    if (!viewportRef.current) return;

    const rect = viewportRef.current.getBoundingClientRect();
    const xInViewport = e.clientX - rect.left;
    const yInViewport = e.clientY - rect.top;

    setMousePos({ x: xInViewport + 12, y: yInViewport + 12 });

    if (isDragging) {
      const dx = e.clientX - dragStart.x;
      const dy = e.clientY - dragStart.y;
      setPan({
        x: panStart.x + dx,
        y: panStart.y + dy,
      });
    }

    if (areaGrid && gridW && gridH && mapRef.current) {
      const mapRect = mapRef.current.getBoundingClientRect();

      const px = e.clientX - mapRect.left;
      const py = e.clientY - mapRect.top;

      const xPct = px / mapRect.width;
      const yPct = 1 - py / mapRect.height;

      if (xPct >= 0 && xPct <= 1 && yPct >= 0 && yPct <= 1) {
        const gridX = Math.floor(xPct * gridW) + (minX ?? 1) - 1;
        const gridY = Math.floor(yPct * gridH) + (minY ?? 1) - 1;
        const areaName = areaGrid?.[gridX]?.[gridY];

        if (areaName) {
          setHoverArea(areaName);
          return;
        }
      }
    }

    setHoverArea(null);
  };

  const handleMouseUp = () => {
    setIsDragging(false);
  };

  const handleWheel = (e: React.WheelEvent<HTMLDivElement>) => {
    e.preventDefault();
    if (e.deltaY < 0) {
      setZoom((z) => Math.min(z + 0.3, 4));
    } else {
      setZoom((z) => Math.max(z - 0.3, 1));
    }
  };

  const handleResetZoom = () => {
    setZoom(1);
    setPan({ x: 0, y: 0 });
  };

  return (
    <Section
      fill
      title={title}
      buttons={
        !buttonsInStack && (
          <MapButtons
            allMapData={allMapData}
            possibleMaps={possibleMaps}
            shownMap={shownMap}
            setShownMap={setShownMap}
            setZoom={setZoom}
            handleResetZoom={handleResetZoom}
          />
        )
      }
    >
      <Stack align="center" justify="center" height="100%" vertical>
        {(preStackChildren || buttonsInStack) && (
          <Stack.Item width="100%">
            <Stack fill>
              {preStackChildren && (
                <Stack.Item grow>{preStackChildren}</Stack.Item>
              )}
              {buttonsInStack && (
                <Stack.Item>
                  <MapButtons
                    allMapData={allMapData}
                    possibleMaps={possibleMaps}
                    shownMap={shownMap}
                    setShownMap={setShownMap}
                    setZoom={setZoom}
                    handleResetZoom={handleResetZoom}
                  />
                </Stack.Item>
              )}
            </Stack>
          </Stack.Item>
        )}
        <Stack.Item grow width="100%">
          <div
            ref={viewportRef}
            onWheel={handleWheel}
            onMouseDown={handleMouseDown}
            onMouseMove={handleMouseMove}
            onMouseUp={handleMouseUp}
            onMouseLeave={() => {
              setIsDragging(false);
              setHoverArea(null);
              setMousePos(null);
            }}
            style={{
              position: 'relative',
              width: '100%',
              maxWidth: '100%',
              maxHeight: '100%',
              aspectRatio: '1 / 1',
              backgroundColor: '#050505',
              overflow: 'hidden',
              borderRadius: '4px',
              border: '1px solid #1f1f1f',
              cursor: isDragging ? 'grabbing' : 'grab',
            }}
          >
            <div
              ref={mapRef}
              style={{
                position: 'absolute',
                top: 0,
                bottom: 0,
                left: 0,
                right: 0,
                margin: 'auto',
                width: '100%',
                maxHeight: '100%',
                aspectRatio: gridW && gridH ? `${gridW} / ${gridH}` : '1 / 1',
                backgroundImage: mapImage ? `url(${mapImage})` : 'none',
                backgroundSize: '100% 100%',
                border: '10px solid #050505',
                backgroundRepeat: 'no-repeat',
                imageRendering: 'pixelated',
                transform: `translate(${pan.x}px, ${pan.y}px) scale(${zoom})`,
                transformOrigin: 'center center',
                transition: isDragging ? 'none' : 'transform 0.15s ease-out',
              }}
            >
              {typeof children === 'function'
                ? children(zoom, Number(shownMap))
                : children}
            </div>

            {!!hoverArea && !!mousePos && !isDragging && (
              <div
                style={{
                  position: 'absolute',
                  left: `${mousePos.x}px`,
                  top: `${mousePos.y}px`,
                  backgroundColor: 'rgba(0, 0, 0, 0.9)',
                  color: '#ffffff',
                  padding: '3px 8px',
                  borderRadius: '3px',
                  fontSize: '12px',
                  fontWeight: 'bold',
                  border: '1px solid rgba(255, 255, 255, 0.4)',
                  pointerEvents: 'none',
                  zIndex: 30,
                  boxShadow: '0 2px 8px rgba(0,0,0,0.8)',
                  whiteSpace: 'nowrap',
                }}
              >
                {hoverArea}
              </div>
            )}
          </div>
        </Stack.Item>
        {postStackChildren && <Stack.Item>{postStackChildren}</Stack.Item>}
      </Stack>
    </Section>
  );
};

type MapButtonsProps = {
  allMapData: Record<string, MapData> | undefined;
  possibleMaps: string[];
  shownMap: string;
  setShownMap: (map: string) => void;
  setZoom: (fn: (z: number) => number) => void;
  handleResetZoom: () => void;
};

const MapButtons = (props: MapButtonsProps) => {
  const {
    allMapData,
    possibleMaps,
    shownMap,
    setShownMap,
    setZoom,
    handleResetZoom,
  } = props;
  return (
    <Stack>
      {Object.keys(allMapData ?? {}).length > 1 && (
        <>
          <Stack.Item>
            <Button
              icon="plus"
              onClick={() =>
                setShownMap(possibleMaps[possibleMaps.indexOf(shownMap) + 1])
              }
              disabled={shownMap === possibleMaps[possibleMaps.length - 1]}
            />
          </Stack.Item>
          <Stack.Item>
            <Button
              icon="minus"
              onClick={() =>
                setShownMap(possibleMaps[possibleMaps.indexOf(shownMap) - 1])
              }
              disabled={shownMap === possibleMaps[0]}
            />
          </Stack.Item>
        </>
      )}
      <Stack.Item>
        <Button icon="search-plus" onClick={() => setZoom((z) => z + 0.4)} />
      </Stack.Item>
      <Stack.Item>
        <Button
          icon="search-minus"
          onClick={() => setZoom((z) => Math.max(z - 0.4, 1))}
        />
      </Stack.Item>
      <Stack.Item>
        <Button icon="undo" onClick={handleResetZoom}>
          Reset
        </Button>
      </Stack.Item>
    </Stack>
  );
};

export function convertXCoordiate(
  x: number | null | undefined,
  map_data: MapData | undefined,
) {
  const rawX = x ?? 0;
  const mapMinX = map_data?.min_x ?? 0;
  const mapMaxX = map_data?.grid_w ?? 1;

  return ((rawX - mapMinX) / mapMaxX) * 100;
}

export function convertYCoordiate(
  y: number | null | undefined,
  map_data: MapData | undefined,
) {
  const rawY = y ?? 0;
  const mapMinY = map_data?.min_y ?? 0;
  const mapMaxY = map_data?.grid_h ?? 1;

  return ((rawY - mapMinY) / mapMaxY) * 100;
}
