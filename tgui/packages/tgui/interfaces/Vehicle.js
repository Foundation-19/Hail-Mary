import { Fragment } from 'inferno';
import { useBackend, useLocalState } from '../backend';
import {
  Box,
  Button,
  Flex,
  Icon,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
  Stack,
  Tabs,
  Tooltip,
} from '../components';
import { Window } from '../layouts';

const SLOT_ICONS = {
  frame: 'th-large',
  engine: 'cogs',
  fuel_tank: 'gas-pump',
  wheel: 'circle-notch',
  seat: 'chair',
  armor: 'shield-alt',
  cargo: 'box-open',
  hardpoint: 'crosshairs',
  door: 'door-open',
  window: 'border-all',
  hitch: 'link',
  tool: 'wrench',
  battery: 'car-battery',
  wheel_guard: 'shield-alt',
  engine_guard: 'shield-alt',
  tank_guard: 'shield-alt',
};

const INTEGRITY_RANGES = {
  good: [0.6, Infinity],
  average: [0.3, 0.6],
  bad: [-Infinity, 0.3],
};

const WEAR_RANGES_PERCENT = {
  bad: [60, Infinity],
  average: [30, 60],
  good: [-Infinity, 30],
};

const scaleRanges = max => ({
  good: INTEGRITY_RANGES.good.map(v => v * max),
  average: INTEGRITY_RANGES.average.map(v => v * max),
  bad: INTEGRITY_RANGES.bad.map(v => v * max),
});

const partRatio = part => (
  part.maxIntegrity ? part.integrity / part.maxIntegrity : 0
);

const partColor = part => {
  if (part.broken) {
    return 'bad';
  }
  const ratio = partRatio(part);
  if (ratio < 0.3) {
    return 'bad';
  }
  return ratio < 0.6 ? 'average' : 'good';
};

const partHint = part => {
  const hints = [];
  if (part.broken) {
    hints.push('Broken: weld it back together, or swap it for a spare.');
  } else if (part.integrity < part.maxIntegrity) {
    hints.push('Damaged: repair with a welding tool.');
  }
  if (part.tyre && !part.broken) {
    if (part.flat) {
      hints.push('Flat: tape it, plug it with the wheel off, or fit a spare.');
    } else if (part.leaking) {
      hints.push('Leaking: tape it before it goes flat.');
    } else if (part.taped) {
      hints.push('Taped: the tape will not last. Plug it with the wheel off.');
    }
  }
  if (part.worn && part.wear >= 10) {
    hints.push('Worn: tune it up with a screwdriver.');
  }
  return hints.length ? hints.join(' ') : 'In good order.';
};

export const Vehicle = (props, context) => {
  const { data } = useBackend(context);
  const [tab, setTab] = useLocalState(context, 'vehicleTab', 'dashboard');
  const { name, isOccupant, driveBlocker, needsService } = data;
  const broken = data.parts.filter(part => part.broken).length;
  return (
    <Window
      theme="fallout"
      width={640}
      height={620}
      title={name}>
      <Window.Content scrollable>
        <Stack vertical>
          <Stack.Item>
            <Tabs>
              <Tabs.Tab
                icon="tachometer-alt"
                selected={tab === 'dashboard'}
                onClick={() => setTab('dashboard')}>
                Dashboard
              </Tabs.Tab>
              <Tabs.Tab
                icon="th"
                selected={tab === 'chassis'}
                onClick={() => setTab('chassis')}>
                Chassis
              </Tabs.Tab>
              <Tabs.Tab
                icon="sliders-h"
                selected={tab === 'systems'}
                onClick={() => setTab('systems')}>
                Systems
              </Tabs.Tab>
              <Tabs.Tab
                icon="tools"
                selected={tab === 'maintenance'}
                onClick={() => setTab('maintenance')}>
                Maintenance
                {(broken > 0 || needsService) && (
                  <Icon
                    ml={1}
                    name="exclamation-triangle"
                    color={broken > 0 ? 'bad' : 'average'} />
                )}
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          {!isOccupant && (
            <Stack.Item>
              <NoticeBox info>
                You are looking over the vehicle from outside. Get in to
                work the controls.
              </NoticeBox>
            </Stack.Item>
          )}
          {!!driveBlocker && !!isOccupant && (
            <Stack.Item>
              <NoticeBox warning>{driveBlocker}</NoticeBox>
            </Stack.Item>
          )}
          <Stack.Item>
            {tab === 'dashboard' && <Dashboard />}
            {tab === 'chassis' && <Chassis />}
            {tab === 'systems' && <Systems />}
            {tab === 'maintenance' && <Maintenance />}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const Dashboard = (props, context) => {
  const { data } = useBackend(context);
  const {
    engineOn,
    topMph,
    speedMph,
    mass,
    occupantMass,
    loadStrain,
    power,
    wheelCapacity,
    wheels,
    wheelCount,
    wheelWear,
    tyresFlat,
    engineHeat,
    brakeHeat,
    suspensionWear,
    onFire,
    hullIntegrity,
    hullMax,
    fuels,
    fuelAmount,
    fuelCapacity,
    usesElectrics,
    batteryCharge,
    batteryCapacity,
    weather,
    terrain,
    terrainDrag,
    towing,
    towedBy,
  } = data;
  return (
    <Stack vertical>
      <Stack.Item>
        <Section title="Status">
          <LabeledList>
            <LabeledList.Item label="Engine">
              <Box color={engineOn ? 'good' : 'bad'}>
                <Icon name={engineOn ? 'power-off' : 'ban'} mr={1} />
                {engineOn ? 'Running' : 'Off'}
              </Box>
            </LabeledList.Item>
            <LabeledList.Item label="Top speed">
              {topMph} mph
            </LabeledList.Item>
            <LabeledList.Item label="Hull">
              <ProgressBar
                value={hullIntegrity}
                minValue={0}
                maxValue={hullMax}
                ranges={scaleRanges(hullMax)}>
                {Math.round(hullIntegrity)} / {hullMax}
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Fuel">
              {fuelCapacity > 0 ? (
                <ProgressBar
                  value={fuelAmount}
                  minValue={0}
                  maxValue={fuelCapacity}
                  color={fuelAmount < fuelCapacity * 0.15 ? 'bad' : 'good'}>
                  {fuelAmount} / {fuelCapacity}
                  {fuels.length > 0
                    && ` (${fuels.map(f => `${f.amount} ${f.name}`)
                      .join(', ')})`}
                </ProgressBar>
              ) : <Box color="label">No fuel tank</Box>}
            </LabeledList.Item>
            {!!usesElectrics && (
              <LabeledList.Item label="Battery">
                {batteryCapacity > 0 ? (
                  <ProgressBar
                    value={batteryCharge}
                    minValue={0}
                    maxValue={batteryCapacity}
                    color={batteryCharge < batteryCapacity * 0.15
                      ? 'bad' : 'good'}>
                    {Math.round(batteryCharge)} / {batteryCapacity}
                  </ProgressBar>
                ) : <Box color="bad">No working battery</Box>}
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Section title="Running Gear">
          <LabeledList>
            <LabeledList.Item label="Load">
              <ProgressBar
                value={mass}
                minValue={0}
                maxValue={Math.max(wheelCapacity, mass, 1)}
                ranges={{
                  good: [-Infinity, 0.8 * Math.max(wheelCapacity, 1)],
                  average: [0.8 * Math.max(wheelCapacity, 1), wheelCapacity],
                  bad: [wheelCapacity, Infinity],
                }}>
                {mass} / {wheelCapacity} kg
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="People aboard">
              {occupantMass} kg
              {loadStrain > 1 && (
                <Box as="span" color={mass > wheelCapacity ? 'bad' : 'average'} ml={1}>
                  ({mass > wheelCapacity ? 'overloaded' : 'heavy load'}:
                  wear x{loadStrain})
                </Box>
              )}
            </LabeledList.Item>
            <LabeledList.Item label="Engine power">{power}</LabeledList.Item>
            <LabeledList.Item label="Wheels">
              <Box color={wheels < wheelCount ? 'average' : 'good'}>
                {wheels} of {wheelCount} working
              </Box>
            </LabeledList.Item>
            <LabeledList.Item label="Tyre wear">
              <ProgressBar
                value={wheelWear}
                minValue={0}
                maxValue={100}
                ranges={WEAR_RANGES_PERCENT} />
            </LabeledList.Item>
            {tyresFlat > 0 && (
              <LabeledList.Item label="Tyres">
                <Box color="bad">
                  {tyresFlat} flat or losing air
                </Box>
              </LabeledList.Item>
            )}
            {!!onFire && (
              <LabeledList.Item label="Fire">
                <Box color="bad">On fire!</Box>
              </LabeledList.Item>
            )}
            <LabeledList.Item label="Engine heat">
              <ProgressBar
                value={engineHeat}
                minValue={0}
                maxValue={100}
                ranges={WEAR_RANGES_PERCENT} />
            </LabeledList.Item>
            <LabeledList.Item label="Brakes">
              <ProgressBar
                value={brakeHeat}
                minValue={0}
                maxValue={100}
                ranges={WEAR_RANGES_PERCENT} />
            </LabeledList.Item>
            <LabeledList.Item label="Suspension wear">
              <ProgressBar
                value={suspensionWear}
                minValue={0}
                maxValue={100}
                ranges={WEAR_RANGES_PERCENT} />
            </LabeledList.Item>
            <LabeledList.Item label="Ground">
              {terrain}
              {terrainDrag > 1 && (
                <Box as="span" color="average" ml={1}>
                  (x{terrainDrag} slower)
                </Box>
              )}
            </LabeledList.Item>
            {weather.length > 0 && (
              <LabeledList.Item label="Weather">
                <Box color="average">{weather.join(', ')}</Box>
              </LabeledList.Item>
            )}
            {(!!towing || !!towedBy) && (
              <LabeledList.Item label="Towing">
                {towing ? `Hauling ${towing}` : `Hitched to ${towedBy}`}
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Seats />
      </Stack.Item>
    </Stack>
  );
};

const SEAT_ICONS = {
  driver: 'user-cog',
  gunner: 'crosshairs',
  passenger: 'chair',
};

const Seats = (props, context) => {
  const { act, data } = useBackend(context);
  const { seatList, inSeat, occupants } = data;
  return (
    <Section title={`Seats (${occupants.length}/${seatList.length})`}>
      {seatList.length === 0 && <Box color="label">No seats.</Box>}
      {seatList.map(seat => (
        <Flex key={seat.ref} align="center" mb={0.5}>
          <Flex.Item grow={1}>
            <Icon name={SEAT_ICONS[seat.role] || 'chair'} mr={1} />
            {seat.name}
            {' '}
            <Box as="span" color={seat.broken ? 'bad' : 'label'}>
              {seat.broken ? '(wrecked)' : (
                seat.occupant ? `- ${seat.occupant}${seat.you ? ' (you)' : ''}`
                  : '- empty')}
            </Box>
          </Flex.Item>
          {!!seat.occupant && !!seat.belted && (
            <Flex.Item mr={1}>
              <Icon name="link" color="good" title="Belted in" />
            </Flex.Item>
          )}
          {!!inSeat && !!seat.you && (
            <Flex.Item>
              <Button
                icon={seat.belted ? 'unlink' : 'link'}
                selected={seat.belted}
                onClick={() => act('seatbelt')}>
                {seat.belted ? 'Unbuckle' : 'Buckle up'}
              </Button>
            </Flex.Item>
          )}
          {!!inSeat && !seat.you && (
            <Flex.Item>
              <Tooltip content={seat.blocker || `Move to the ${seat.name}`}>
                <Button
                  icon="exchange-alt"
                  disabled={!!seat.blocker}
                  onClick={() => act('seat', { ref: seat.ref })}>
                  Take seat
                </Button>
              </Tooltip>
            </Flex.Item>
          )}
        </Flex>
      ))}
    </Section>
  );
};

const Chassis = (props, context) => {
  const { data } = useBackend(context);
  const { parts, armorSides = [], blastResist = 0, heatResist = 0 } = data;
  if (!parts.length) {
    return <NoticeBox>Nothing is bolted to this vehicle.</NoticeBox>;
  }
  const xs = parts.map(part => part.x);
  const ys = parts.map(part => part.y);
  const minX = Math.min(...xs);
  const maxX = Math.max(...xs);
  const minY = Math.min(...ys);
  const maxY = Math.max(...ys);
  const rows = [];
  // The front of the vehicle is drawn at the top
  for (let y = maxY; y >= minY; y--) {
    const cells = [];
    for (let x = minX; x <= maxX; x++) {
      cells.push(parts.filter(part => part.x === x && part.y === y));
    }
    rows.push(cells);
  }
  return (
    <Fragment>
      <Section title="Chassis (front at the top)">
        <Box textAlign="center">
          {rows.map((cells, rowIndex) => (
            <Flex key={rowIndex} justify="center">
              {cells.map((cell, cellIndex) => (
                <Flex.Item key={cellIndex} m={0.5}>
                  <ChassisCell parts={cell} />
                </Flex.Item>
              ))}
            </Flex>
          ))}
        </Box>
      </Section>
      <Section title="Armor by side">
        <LabeledList>
          {armorSides.map(side => (
            <LabeledList.Item key={side.label} label={side.label}>
              <Box inline color={side.plated ? 'good' : 'bad'}>
                {side.plated}/{side.cells} plated
              </Box>
              {' - turns aside '}
              {side.melee} melee, {side.bullet} bullet, {side.energy} energy
              {`, ${side.cover}% cover`}
              {side.spikes > 0 && `, ${side.spikes} spike damage`}
            </LabeledList.Item>
          ))}
          <LabeledList.Item label="Blast">
            {blastResist}% of an explosion turned aside
          </LabeledList.Item>
          <LabeledList.Item label="Heat">
            {heatResist}% of a fire turned aside
          </LabeledList.Item>
        </LabeledList>
      </Section>
    </Fragment>
  );
};

const ChassisCell = props => {
  const { parts } = props;
  if (!parts.length) {
    return <Box width="130px" height="96px" />;
  }
  const worst = parts.reduce((a, b) => (partRatio(a) <= partRatio(b) ? a : b));
  return (
    <Box
      width="130px"
      minHeight="96px"
      p={0.5}
      style={{
        'border': '2px solid rgba(255, 255, 255, 0.25)',
        'border-radius': '4px',
        'background-color': 'rgba(0, 0, 0, 0.35)',
      }}>
      {parts.map(part => (
        <Tooltip
          key={part.ref}
          content={`${part.name}: ${part.integrity}/${part.maxIntegrity}`
            + `${part.worn ? `, ${part.wear}% worn` : ''}`}>
          <Box
            inline
            m={0.3}
            px={0.7}
            py={0.3}
            color={partColor(part)}
            style={{
              'border': '1px solid currentColor',
              'border-radius': '3px',
            }}>
            <Icon name={SLOT_ICONS[part.slot] || 'cog'} />
          </Box>
        </Tooltip>
      ))}
      <Box fontSize="10px" color={partColor(worst)} mt={0.5}>
        {worst.broken ? `${worst.name} broken` : `${Math.round(
          partRatio(worst) * 100)}% integrity`}
      </Box>
    </Box>
  );
};

const GEAR_BUTTONS = [
  { gear: 'park', label: 'P' },
  { gear: 'reverse', label: 'R' },
  { gear: 'neutral', label: 'N' },
  { gear: 'drive', label: 'D' },
];

const STEERING_WHEEL_TURN = 6;

const COMPASS_POINTS = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

const compassName = heading => (
  COMPASS_POINTS[Math.round((((heading % 360) + 360) % 360) / 45) % 8]
);

// North is always up, like the map, and the needle points where the nose does
const Compass = props => {
  const { heading = 0 } = props;
  const ringStyle = {
    'position': 'relative',
    'display': 'inline-block',
    'width': '5em',
    'height': '5em',
    'vertical-align': 'middle',
    'border': '2px solid rgba(255, 255, 255, 0.3)',
    'border-radius': '50%',
  };
  const letter = (text, style) => (
    <Box
      as="span"
      bold
      color={text === 'N' ? 'bad' : 'label'}
      style={{ 'position': 'absolute', 'line-height': '1em', ...style }}>
      {text}
    </Box>
  );
  return (
    <Box as="span">
      <Box as="span" style={ringStyle}>
        {letter('N', { top: '0.1em', left: '2.1em' })}
        {letter('E', { top: '2em', right: '0.2em' })}
        {letter('S', { bottom: '0.1em', left: '2.1em' })}
        {letter('W', { top: '2em', left: '0.2em' })}
        <Box
          as="span"
          style={{
            'position': 'absolute',
            'top': '0.9em',
            'left': '2.2em',
            'width': '0.4em',
            'height': '3.2em',
            'transform': `rotate(${heading}deg)`,
          }}>
          <Box
            as="span"
            style={{
              'display': 'block',
              'width': '100%',
              'height': '50%',
              'background-color': '#e8b020',
              'clip-path': 'polygon(50% 0, 100% 100%, 0 100%)',
            }} />
        </Box>
      </Box>
      <Box as="span" bold ml={1}>
        {compassName(heading)} {String(Math.round(heading)).padStart(3, '0')}°
      </Box>
    </Box>
  );
};

const angleLabel = angle => {
  const rounded = Math.round(Math.abs(angle));
  if (!rounded) {
    return 'Straight';
  }
  return `${rounded}° ${angle < 0 ? 'Left' : 'Right'}`;
};

// A steering wheel that turns with the road wheels (the dial shows more turn
// than the road wheels make), above a track showing the angle against the lock
// available at this speed. The lock closes in as the vehicle speeds up.
const SteeringGauge = props => {
  const { angle = 0, lock = 35, max = 35 } = props;
  const percent = value => `${50 + (value / max) * 50}%`;
  const half = (lock / max) * 50;
  const trackStyle = {
    'position': 'relative',
    'display': 'inline-block',
    'width': '12em',
    'height': '0.6em',
    'margin-top': '0.3em',
    'vertical-align': 'middle',
    'background-color': 'rgba(255, 255, 255, 0.1)',
  };
  return (
    <Box as="span">
      <Box
        as="span"
        style={{
          'position': 'relative',
          'display': 'inline-block',
          'width': '3.2em',
          'height': '3.2em',
          'vertical-align': 'middle',
          'border': '0.4em solid rgba(255, 255, 255, 0.5)',
          'border-radius': '50%',
          'box-sizing': 'border-box',
          'transform': `rotate(${angle * STEERING_WHEEL_TURN}deg)`,
        }}>
        <Box
          as="span"
          style={{
            'position': 'absolute',
            'top': '-0.4em',
            'left': 'calc(50% - 0.2em)',
            'width': '0.4em',
            'height': '0.8em',
            'background-color': '#d03030',
          }} />
        <Box
          as="span"
          style={{
            'position': 'absolute',
            'top': 'calc(50% - 0.1em)',
            'left': '0',
            'width': '100%',
            'height': '0.2em',
            'background-color': 'rgba(255, 255, 255, 0.5)',
          }} />
        <Box
          as="span"
          style={{
            'position': 'absolute',
            'top': '50%',
            'left': 'calc(50% - 0.1em)',
            'width': '0.2em',
            'height': '50%',
            'background-color': 'rgba(255, 255, 255, 0.5)',
          }} />
      </Box>
      <Box as="span" ml={1}>
        <Box as="span" bold color={angle ? 'average' : 'good'}>
          {angleLabel(angle)}
        </Box>
        <Box as="div" style={trackStyle}>
          <Box
            as="span"
            style={{
              'position': 'absolute',
              'top': '0',
              'bottom': '0',
              'left': `${50 - half}%`,
              'width': `${half * 2}%`,
              'background-color': 'rgba(255, 255, 255, 0.25)',
            }} />
          <Box
            as="span"
            style={{
              'position': 'absolute',
              'top': '-0.2em',
              'bottom': '-0.2em',
              'left': percent(0),
              'width': '1px',
              'background-color': '#888888',
            }} />
          <Box
            as="span"
            style={{
              'position': 'absolute',
              'top': '-0.2em',
              'bottom': '-0.2em',
              'left': percent(angle),
              'width': '0.3em',
              'margin-left': '-0.15em',
              'background-color': '#e8b020',
            }} />
        </Box>
        <Box as="div" color="label">
          Lock ±{Math.round(lock)}° at this speed
        </Box>
      </Box>
    </Box>
  );
};

const Drivetrain = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    isDriver,
    hasTransmission,
    gear,
    gearLabel,
    gearName,
    manual,
    manualGear,
    gearCount,
    pedal,
    braking,
    steerAngle,
    steerLock,
    steerMax,
    heading,
    cruise,
    cruiseResume,
    canCruise,
    driveline,
    traction,
    rpm,
    redline,
    idleRpm,
    speedMph,
  } = data;
  const gears = [];
  for (let number = 1; number <= (gearCount || 0); number++) {
    gears.push(number);
  }
  return (
    <Section title="Drivetrain">
      <LabeledList>
        <LabeledList.Item label="Revs">
          <ProgressBar
            value={rpm}
            minValue={0}
            maxValue={redline}
            ranges={{
              good: [0, redline * 0.7],
              average: [redline * 0.7, redline * 0.9],
              bad: [redline * 0.9, redline],
            }}>
            {rpm} rpm{rpm <= idleRpm ? ' (idle)' : ''}
          </ProgressBar>
        </LabeledList.Item>
        {!!hasTransmission && (
          <LabeledList.Item label="Gearbox">
            <Box as="span" bold mr={1}>
              {gearLabel}
            </Box>
            {GEAR_BUTTONS.map(entry => (
              <Button
                key={entry.gear}
                content={entry.label}
                selected={gear === entry.gear}
                disabled={!isDriver}
                onClick={() => act('gear', { gear: entry.gear })} />
            ))}
            <Button
              ml={1}
              icon="cogs"
              selected={manual}
              disabled={!isDriver}
              content={manual ? 'Manual' : 'Automatic'}
              onClick={() => act('manual')} />
          </LabeledList.Item>
        )}
        {!!hasTransmission && !!manual && (
          <LabeledList.Item label="Gear">
            {gears.map(number => (
              <Button
                key={number}
                content={number}
                selected={gear === 'drive' && manualGear === number}
                disabled={!isDriver}
                onClick={() => act('manual_gear', { number })} />
            ))}
            <Box as="span" color="label" ml={1}>
              {gearName}. Pull away in a low gear.
            </Box>
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Speed">
          {speedMph} mph
        </LabeledList.Item>
        <LabeledList.Item label="Pedal">
          <ProgressBar
            value={pedal}
            minValue={0}
            maxValue={1}
            color={braking ? 'bad' : 'good'}>
            {braking ? 'Braking' : `${Math.round(pedal * 100)}%`}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Heading">
          <Compass heading={heading} />
        </LabeledList.Item>
        {!!hasTransmission && (
          <LabeledList.Item label="Wheel">
            <SteeringGauge
              angle={steerAngle}
              lock={steerLock}
              max={steerMax} />
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Cruise">
          {cruise ? (
            <Box as="span" bold mr={1}>
              Holding {Math.round(cruise * 100)}%
            </Box>
          ) : (
            <Box as="span" color="label" mr={1}>
              Off
            </Box>
          )}
          <Button
            icon="lock"
            content="Set"
            disabled={!isDriver || !canCruise || !!cruise}
            onClick={() => act('cruise', { mode: 'set' })} />
          <Button
            icon="minus"
            disabled={!isDriver || !cruise}
            onClick={() => act('cruise', { mode: 'down' })} />
          <Button
            icon="plus"
            disabled={!isDriver || !cruise}
            onClick={() => act('cruise', { mode: 'up' })} />
          <Button
            icon="play"
            content="Resume"
            disabled={!isDriver || !cruiseResume || !!cruise}
            onClick={() => act('cruise', { mode: 'resume' })} />
          <Button
            icon="times"
            content="Cancel"
            disabled={!isDriver || !cruise}
            onClick={() => act('cruise', { mode: 'cancel' })} />
        </LabeledList.Item>
        <LabeledList.Item label="Driveline">
          {driveline} ({traction}% traction)
          <Button
            ml={1}
            icon="tachometer-alt"
            content="Rev"
            disabled={!isDriver}
            onClick={() => act('rev')} />
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const Systems = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    isDriver,
    isOccupant,
    engineOn,
    hasHeadlights,
    headlightsOn,
    usesElectrics,
    electricDraw,
    hasDoors,
    doorsOpen,
    doorsLocked,
    windows,
    canStopFromOutside,
    hasTransmission,
    towing,
    canHitch,
    turrets,
    weapons,
    hasSpecialAmmo,
  } = data;
  return (
    <Stack vertical>
      <Stack.Item>
        <Section title="Controls">
          <LabeledList>
            <LabeledList.Item label="Engine">
              <Button
                icon="power-off"
                selected={engineOn}
                disabled={engineOn
                  ? !(isDriver || canStopFromOutside)
                  : !isDriver}
                content={engineOn ? 'Switch off' : 'Start'}
                onClick={() => act('engine')} />
            </LabeledList.Item>
            {!!hasHeadlights && (
              <LabeledList.Item label="Headlights">
                <Button
                  icon="lightbulb"
                  selected={headlightsOn}
                  disabled={!isDriver}
                  content={headlightsOn ? 'On' : 'Off'}
                  onClick={() => act('headlights')} />
                {!!usesElectrics && headlightsOn && (
                  <Box as="span" color="label" ml={1}>
                    drawing {electricDraw}/s
                  </Box>
                )}
              </LabeledList.Item>
            )}
            {!!hasDoors && (
              <LabeledList.Item label="Doors">
                <Button
                  icon={doorsOpen ? 'door-open' : 'door-closed'}
                  disabled={doorsLocked}
                  content={doorsOpen ? 'Close' : 'Open'}
                  onClick={() => act('doors')} />
                <Button
                  icon={doorsLocked ? 'lock' : 'lock-open'}
                  selected={doorsLocked}
                  disabled={!isOccupant}
                  content={doorsLocked ? 'Locked' : 'Unlocked'}
                  onClick={() => act('locks')} />
              </LabeledList.Item>
            )}
            {windows.length > 0 && (
              <LabeledList.Item label="Windows">
                {windows.map((window, index) => (
                  <Button
                    key={window.ref}
                    icon={window.broken ? 'times' : 'window-maximize'}
                    selected={window.open}
                    disabled={!isOccupant || window.broken}
                    content={
                      window.broken
                        ? `${index + 1}: smashed`
                        : `${index + 1}: ${window.open ? 'down' : 'up'}`
                    }
                    onClick={() => act('windows', { ref: window.ref })} />
                ))}
                <Button
                  icon="exchange-alt"
                  disabled={!isOccupant}
                  content="All"
                  onClick={() => act('windows')} />
              </LabeledList.Item>
            )}
            {!!canHitch && (
              <LabeledList.Item label="Tow hitch">
                <Button
                  icon="link"
                  selected={!!towing}
                  disabled={!isDriver}
                  content={towing ? 'Unhitch' : 'Hitch nearby'}
                  onClick={() => act('hitch')} />
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>
      </Stack.Item>
      {!!engineOn && !!hasTransmission && (
        <Stack.Item>
          <Drivetrain />
        </Stack.Item>
      )}
      {weapons.length > 0 && (
        <Stack.Item>
          <Section
            title="Weapons"
            buttons={!!hasSpecialAmmo && (
              <Button
                icon="sync"
                disabled={!isOccupant}
                content="Cycle ammo"
                onClick={() => act('ammo')} />
            )}>
            <LabeledList>
              {weapons.map(weapon => (
                <LabeledList.Item key={weapon.ref} label={weapon.name}>
                  {weapon.broken && <Box color="bad">Wrecked</Box>}
                  {!weapon.broken && (
                    <Box>
                      <Box as="span" color="label">
                        {weapon.auto
                          ? 'Auto-aimed'
                          : `Aims ${weapon.aim.toLowerCase()}`}
                        {weapon.arc < 360 && ` (${weapon.arc}° arc)`}
                        {weapon.driverFired && ', driver button'}
                      </Box>
                      <Box>
                        {weapon.usesFuel
                          ? 'Burns vehicle fuel'
                          : `${weapon.ammo}/${weapon.maxAmmo} rounds`}
                        {weapon.specialAmmo > 0 && (
                          <Box
                            as="span"
                            color={weapon.specialSelected ? 'good' : 'label'}
                            ml={1}>
                            {weapon.specialAmmo} {weapon.specialKind}
                            {weapon.specialSelected && ' (selected)'}
                          </Box>
                        )}
                      </Box>
                      <ProgressBar
                        value={weapon.heat}
                        minValue={0}
                        maxValue={100}
                        color={weapon.jammed
                          ? 'bad' : weapon.heat > 60 ? 'average' : 'good'}>
                        {weapon.jammed
                          ? 'JAMMED: clear it with a screwdriver'
                          : `Barrel ${weapon.heat}%`}
                      </ProgressBar>
                    </Box>
                  )}
                </LabeledList.Item>
              ))}
            </LabeledList>
          </Section>
        </Stack.Item>
      )}
      <Stack.Item>
        <Section title="Turrets">
          {turrets.length === 0 && (
            <Box color="label">No auto-turrets fitted.</Box>
          )}
          {turrets.map(turret => (
            <LabeledList key={turret.ref}>
              <LabeledList.Item label={turret.name}>
                <Button
                  icon="crosshairs"
                  color={turret.armed ? 'bad' : 'default'}
                  selected={turret.armed}
                  disabled={!isDriver || turret.broken}
                  content={turret.armed ? 'Armed' : 'Safe'}
                  onClick={() => act('turret', { ref: turret.ref })} />
                <Box as="span" color="label" ml={1}>
                  {turret.broken && 'wrecked'}
                  {!turret.broken && turret.crewed && (
                    turret.crew ? `manned by ${turret.crew}` : 'unmanned')}
                  {!turret.broken && !turret.crewed
                    && `${turret.ammo}/${turret.maxAmmo} rounds`}
                </Box>
                {!!turret.crew && (
                  <Button
                    ml={1}
                    icon="sign-out-alt"
                    content="Dismount"
                    onClick={() => act('dismount', { ref: turret.ref })} />
                )}
              </LabeledList.Item>
            </LabeledList>
          ))}
          {turrets.length > 0 && (
            <Box color="label" mt={1}>
              Armed turrets shoot hostile creatures on their own. Computer
              turrets spend battery charge with every shot; crewed mounts are
              worked by a friendly creature dragged onto the vehicle.
            </Box>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

const Maintenance = (props, context) => {
  const { data } = useBackend(context);
  const { parts, needsService, weatherWear, weather, tyresFlat } = data;
  const list = parts
    .filter(part => part.slot !== 'frame')
    .sort((a, b) => partRatio(a) - partRatio(b));
  return (
    <Stack vertical>
      {tyresFlat > 0 && (
        <Stack.Item>
          <NoticeBox danger>
            {tyresFlat} tyre{tyresFlat > 1 ? 's are' : ' is'} flat or losing
            air. Sticky tape patches one for a while. Take the wheel off with
            a wrench to plug it properly, or bolt on a spare.
          </NoticeBox>
        </Stack.Item>
      )}
      {needsService && (
        <Stack.Item>
          <NoticeBox warning>
            Some parts are worn. Use a screwdriver on the vehicle to pick one
            and tune it up.
          </NoticeBox>
        </Stack.Item>
      )}
      {weather.length > 0 && (
        <Stack.Item>
          <NoticeBox warning>
            The {weather.join(', ')} is wearing the parts down
            {weatherWear > 0 && ` ${Math.round(weatherWear * 100)}% faster`}.
          </NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item>
        <Section title="Parts, worst first">
          {list.map(part => (
            <Box key={part.ref} mb={1}>
              <Flex align="center">
                <Flex.Item grow={1}>
                  <Icon name={SLOT_ICONS[part.slot] || 'cog'} mr={1} />
                  <b>{part.name}</b>
                  <Box as="span" color="label" ml={1}>
                    ({part.x}, {part.y})
                  </Box>
                </Flex.Item>
                <Flex.Item width="55%">
                  <ProgressBar
                    value={part.integrity}
                    minValue={0}
                    maxValue={part.maxIntegrity}
                    ranges={scaleRanges(part.maxIntegrity)}>
                    {part.broken
                      ? 'Broken'
                      : `${part.integrity} / ${part.maxIntegrity}`}
                  </ProgressBar>
                </Flex.Item>
              </Flex>
              {!!part.worn && (
                <Flex align="center">
                  <Flex.Item grow={1} color="label" pl={3}>
                    Wear
                  </Flex.Item>
                  <Flex.Item width="55%">
                    <ProgressBar
                      value={part.wear}
                      minValue={0}
                      maxValue={100}
                      ranges={WEAR_RANGES_PERCENT}>
                      {part.wear}%
                    </ProgressBar>
                  </Flex.Item>
                </Flex>
              )}
              {part.meterLabel && (
                <Flex align="center">
                  <Flex.Item grow={1} color="label" pl={3}>
                    {part.meterLabel}
                  </Flex.Item>
                  <Flex.Item width="55%">
                    <ProgressBar
                      value={part.meter}
                      minValue={0}
                      maxValue={Math.max(part.meterMax, 1)} />
                  </Flex.Item>
                </Flex>
              )}
              <Box color="label" pl={3} fontSize="11px">
                {partHint(part)}
              </Box>
            </Box>
          ))}
        </Section>
      </Stack.Item>
    </Stack>
  );
};
