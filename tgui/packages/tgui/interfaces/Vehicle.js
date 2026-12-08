import { Fragment } from 'inferno';
import { useBackend, useLocalState } from '../backend';
import {
  Box,
  Button,
  Collapsible,
  Flex,
  Icon,
  LabeledList,
  NoticeBox,
  ProgressBar,
  RoundGauge,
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

const TOOL_ICONS = {
  Welder: 'fire',
  Wrench: 'wrench',
  Screwdriver: 'screwdriver',
  Wirecutters: 'cut',
  Crowbar: 'tools',
  Multitool: 'microchip',
  Oil: 'oil-can',
  Coolant: 'tint',
  'Field kit': 'toolbox',
  Hands: 'hand-paper',
};

const AREA_ICONS = {
  'Engine bay': 'cogs',
  'Animals': 'horse',
  'Wheels': 'circle-notch',
  'Cabin': 'chair',
  'Weapons': 'crosshairs',
  'Fittings': 'toolbox',
  'Electrics': 'bolt',
  'Body': 'car-side',
};

const AREA_ORDER = [
  'Engine bay',
  'Animals',
  'Electrics',
  'Wheels',
  'Body',
  'Cabin',
  'Weapons',
  'Fittings',
];

const WEAR_BAND_COLORS = {
  'fresh': 'good',
  'run in': 'good',
  'tired': 'average',
  'worn out': 'bad',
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

const LEVEL_RANGES_PERCENT = {
  bad: [-Infinity, 25],
  average: [25, 60],
  good: [60, Infinity],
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
    hints.push('Broken. The Service tab says how to mend it, or unbolt it'
      + ' and fit a spare.');
  } else if (part.integrity < part.maxIntegrity) {
    hints.push('Damaged. The Service tab lists the job.');
  }
  if (part.tyre && !part.broken) {
    if (part.flat) {
      hints.push('Flat: fit a new tyre with a crowbar, or tape it to limp'
        + ' home.');
    } else if (part.leaking) {
      hints.push('Leaking: tape it before it goes flat.');
    } else if (part.taped) {
      hints.push('Taped: it will not last. Plug it with the wheel off, or'
        + ' fit a new tyre.');
    }
  }
  if (part.worn && part.wearBand === 'worn out') {
    hints.push('Worn out.');
  }
  return hints.length ? hints.join(' ') : 'In good order.';
};

const urgencyColor = urgency => {
  if (urgency >= 1) {
    return 'bad';
  }
  return urgency >= 0.5 ? 'average' : 'label';
};

const byArea = (list, getArea) => {
  const groups = {};
  for (const entry of list) {
    const area = getArea(entry) || 'Body';
    (groups[area] = groups[area] || []).push(entry);
  }
  return Object.keys(groups)
    .sort((a, b) => {
      const ia = AREA_ORDER.indexOf(a);
      const ib = AREA_ORDER.indexOf(b);
      return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib);
    })
    .map(area => ({ area, entries: groups[area] }));
};

// The tab a console opens on depends on why you are looking at it
const defaultTab = (role, hasWeapons) => {
  switch (role) {
    case 'driver':
      return 'drive';
    case 'gunner':
      return hasWeapons ? 'weapons' : 'cabin';
    case 'passenger':
      return 'cabin';
    default:
      return 'service';
  }
};

export const Vehicle = (props, context) => {
  const { data } = useBackend(context);
  const {
    name,
    role,
    isOccupant,
    driveBlocker,
    weapons = [],
    turrets = [],
    jobs = [],
    parts = [],
  } = data;
  const hasWeapons = weapons.length > 0 || turrets.length > 0;
  const [chosenTab, setTab] = useLocalState(context, 'vehicleTab', null);
  let tab = chosenTab || defaultTab(role, hasWeapons);
  if (tab === 'weapons' && !hasWeapons) {
    tab = 'drive';
  }
  const work = jobs.filter(job => job.kind !== 'diagnose');
  const worstJob = work.reduce((top, job) => Math.max(top, job.urgency), 0);
  const broken = parts.filter(part => part.broken).length;
  return (
    <Window
      theme="fallout"
      width={680}
      height={700}
      title={name}>
      <Window.Content scrollable>
        <Stack vertical>
          <Stack.Item>
            <Cluster />
          </Stack.Item>
          <Stack.Item>
            <Tabs>
              <Tabs.Tab
                icon="tachometer-alt"
                selected={tab === 'drive'}
                onClick={() => setTab('drive')}>
                Drive
              </Tabs.Tab>
              <Tabs.Tab
                icon="chair"
                selected={tab === 'cabin'}
                onClick={() => setTab('cabin')}>
                Cabin
              </Tabs.Tab>
              {hasWeapons && (
                <Tabs.Tab
                  icon="crosshairs"
                  selected={tab === 'weapons'}
                  onClick={() => setTab('weapons')}>
                  Weapons
                </Tabs.Tab>
              )}
              <Tabs.Tab
                icon="th"
                selected={tab === 'chassis'}
                onClick={() => setTab('chassis')}>
                Chassis
                {broken > 0 && (
                  <Icon ml={1} name="exclamation-triangle" color="bad" />
                )}
              </Tabs.Tab>
              <Tabs.Tab
                icon="tools"
                selected={tab === 'service'}
                onClick={() => setTab('service')}>
                Service
                {work.length > 0 && (
                  <Box
                    as="span"
                    ml={1}
                    px={0.6}
                    bold
                    color={urgencyColor(worstJob) === 'label'
                      ? 'average' : urgencyColor(worstJob)}
                    style={{
                      'border': '1px solid currentColor',
                      'border-radius': '0.8em',
                    }}>
                    {work.length}
                  </Box>
                )}
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          {!!driveBlocker && !!isOccupant && (
            <Stack.Item>
              <NoticeBox warning>{driveBlocker}</NoticeBox>
            </Stack.Item>
          )}
          <Stack.Item>
            {tab === 'drive' && <DriveTab />}
            {tab === 'cabin' && <CabinTab />}
            {tab === 'weapons' && <WeaponsTab />}
            {tab === 'chassis' && <ChassisTab />}
            {tab === 'service' && <ServiceTab />}
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

// Instrument cluster

const LAMPS = [
  {
    key: 'engine',
    icon: 'cog',
    color: 'average',
    label: 'Check engine',
    hint: 'Something is wrong with the engine. A multitool scan reads the'
      + ' fault code.',
  },
  {
    key: 'temp',
    icon: 'thermometer-full',
    color: 'bad',
    label: 'Engine hot',
    hint: 'Ease off and let it cool, then check the coolant.',
  },
  {
    key: 'oil',
    icon: 'oil-can',
    color: 'bad',
    label: 'Oil pressure',
    hint: 'The oil is low. Stop before it runs dry and seizes.',
  },
  {
    key: 'service',
    icon: 'wrench',
    color: 'average',
    label: 'Service due',
    hint: 'The oil is old and wears the engine faster. Drain it and fill it'
      + ' with fresh oil.',
  },
  {
    key: 'battery',
    icon: 'car-battery',
    color: 'bad',
    label: 'Battery',
    hint: 'The battery is nearly flat.',
    when: data => data.usesElectrics,
  },
  {
    key: 'park',
    icon: 'parking',
    color: 'bad',
    label: 'Park',
    hint: 'The gearbox is in park.',
    when: data => data.hasTransmission,
  },
  {
    key: 'brakeHot',
    icon: 'exclamation-circle',
    color: 'bad',
    label: 'Brakes hot',
    hint: 'The brakes are fading. Give them a rest.',
  },
  {
    key: 'tyre',
    icon: 'dot-circle',
    color: 'average',
    label: 'Tyre pressure',
    hint: 'A tyre is flat or losing air.',
  },
  {
    key: 'fuel',
    icon: 'gas-pump',
    color: 'average',
    label: 'Low fuel',
    hint: 'Less than 15% left in the tanks.',
    when: data => data.fuelCapacity > 0,
  },
  {
    key: 'door',
    icon: 'door-open',
    color: 'average',
    label: 'Door open',
    hint: 'A door is open.',
    when: data => data.hasDoors,
  },
  {
    key: 'belt',
    icon: 'user-shield',
    color: 'bad',
    label: 'Seatbelt',
    hint: 'Somebody aboard is not belted in.',
  },
  {
    key: 'bonnet',
    icon: 'car',
    color: 'average',
    label: 'Bonnet up',
    hint: 'Shut it before driving off.',
    when: data => data.hasBonnet,
  },
  {
    key: 'fire',
    icon: 'fire',
    color: 'bad',
    label: 'Fire',
    hint: 'The vehicle is burning!',
  },
];

const Lamp = props => {
  const { lamp, lit } = props;
  return (
    <Tooltip content={lit ? `${lamp.label}: ${lamp.hint}` : lamp.label}>
      <Box
        inline
        mx={0.3}
        my={0.2}
        width="2em"
        height="1.8em"
        textAlign="center"
        color={lit ? lamp.color : 'label'}
        style={{
          'line-height': '1.8em',
          'border-radius': '0.3em',
          'opacity': lit ? 1 : 0.25,
          'border': lit ? '1px solid currentColor' : '1px solid transparent',
          'background-color': lit ? 'rgba(0, 0, 0, 0.5)' : 'transparent',
        }}>
        <Icon name={lamp.icon} />
      </Box>
    </Tooltip>
  );
};

const Dial = props => {
  const { label, children } = props;
  return (
    <Flex.Item basis={0} grow={1} textAlign="center">
      {children}
      <Box color="label" fontSize="0.85em" mt={-0.5}>
        {label}
      </Box>
    </Flex.Item>
  );
};

const MiniGauge = props => {
  const { label, icon, value, ranges, children } = props;
  return (
    <Flex align="center" mb={0.4}>
      <Flex.Item width="1.6em" color="label" textAlign="center">
        <Icon name={icon} />
      </Flex.Item>
      <Flex.Item width="4.2em" color="label" fontSize="0.85em">
        {label}
      </Flex.Item>
      <Flex.Item grow={1}>
        <ProgressBar value={value} minValue={0} maxValue={1} ranges={ranges}>
          {children}
        </ProgressBar>
      </Flex.Item>
    </Flex>
  );
};

// Always in view, laid out like the dashboard behind a steering wheel
const Cluster = (props, context) => {
  const { data } = useBackend(context);
  const {
    engineOn,
    speedMph = 0,
    topMph = 0,
    hasTransmission,
    gearLabel,
    gearName,
    rpm = 0,
    redline = 1,
    fuelAmount = 0,
    fuelCapacity = 0,
    engineHeat = 0,
    usesElectrics,
    batteryCharge = 0,
    batteryCapacity = 0,
    heading = 0,
    lights = {},
  } = data;
  const speedMax = Math.max(10, Math.ceil((topMph || 1) / 10) * 10);
  const fuelShare = fuelCapacity > 0 ? fuelAmount / fuelCapacity : 0;
  const batteryShare = batteryCapacity > 0
    ? batteryCharge / batteryCapacity : 0;
  const lamps = LAMPS.filter(lamp => !lamp.when || lamp.when(data));
  return (
    <Section>
      <Flex align="center">
        <Dial label="mph">
          <RoundGauge
            size={2.2}
            value={speedMph}
            minValue={0}
            maxValue={speedMax}
            format={value => Math.round(value)} />
        </Dial>
        <Flex.Item basis={0} grow={1} textAlign="center">
          <Box
            bold
            fontSize="2.6em"
            color={engineOn ? 'average' : 'label'}
            style={{ 'line-height': '1.1em' }}>
            {hasTransmission ? gearLabel : (engineOn ? 'ON' : 'OFF')}
          </Box>
          <Box color="label" fontSize="0.85em">
            {hasTransmission ? gearName : 'Engine'}
          </Box>
          <Box mt={0.5} color={engineOn ? 'good' : 'bad'}>
            <Icon name="power-off" mr={0.5} />
            {engineOn ? 'Running' : 'Off'}
          </Box>
          <Box color="label" mt={0.3}>
            <Icon name="compass" mr={0.5} />
            {compassName(heading)}
            {' '}{String(Math.round(heading)).padStart(3, '0')}°
          </Box>
        </Flex.Item>
        <Dial label="rpm">
          <RoundGauge
            size={2.2}
            value={engineOn ? rpm : 0}
            minValue={0}
            maxValue={redline}
            ranges={{
              good: [0, redline * 0.7],
              average: [redline * 0.7, redline * 0.9],
              bad: [redline * 0.9, redline],
            }}
            format={value => Math.round(value)} />
        </Dial>
        <Flex.Item basis={0} grow={1.3} pl={1}>
          {fuelCapacity > 0 && (
            <MiniGauge
              label="Fuel"
              icon="gas-pump"
              value={fuelShare}
              ranges={{
                bad: [-Infinity, 0.15],
                average: [0.15, 0.35],
                good: [0.35, Infinity],
              }}>
              {Math.round(fuelShare * 100)}%
            </MiniGauge>
          )}
          <MiniGauge
            label="Temp"
            icon="thermometer-half"
            value={engineHeat / 100}
            ranges={{
              good: [-Infinity, 0.6],
              average: [0.6, 0.85],
              bad: [0.85, Infinity],
            }}>
            {engineHeat < 15 ? 'Cold' : (engineHeat < 60 ? 'Normal'
              : (engineHeat < 85 ? 'Hot' : 'Boiling'))}
          </MiniGauge>
          {!!usesElectrics && (
            <MiniGauge
              label="Battery"
              icon="car-battery"
              value={batteryShare}
              ranges={{
                bad: [-Infinity, 0.2],
                average: [0.2, 0.5],
                good: [0.5, Infinity],
              }}>
              {batteryCapacity > 0 ? `${Math.round(batteryShare * 100)}%`
                : 'None'}
            </MiniGauge>
          )}
        </Flex.Item>
      </Flex>
      <Box
        mt={0.5}
        pt={0.3}
        textAlign="center"
        style={{ 'border-top': '1px solid rgba(255, 255, 255, 0.1)' }}>
        {lamps.map(lamp => (
          <Lamp key={lamp.key} lamp={lamp} lit={!!lights[lamp.key]} />
        ))}
      </Box>
    </Section>
  );
};

// Drive tab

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
  const spoke = style => (
    <Box
      as="span"
      style={{
        'position': 'absolute',
        'background-color': 'rgba(255, 255, 255, 0.5)',
        ...style,
      }} />
  );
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
        {spoke({
          'top': '-0.4em',
          'left': 'calc(50% - 0.2em)',
          'width': '0.4em',
          'height': '0.8em',
          'background-color': '#d03030',
        })}
        {spoke({
          'top': 'calc(50% - 0.1em)',
          'left': '0',
          'width': '100%',
          'height': '0.2em',
        })}
        {spoke({
          'top': '50%',
          'left': 'calc(50% - 0.1em)',
          'width': '0.2em',
          'height': '50%',
        })}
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

const DriveTab = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    isDriver,
    isOccupant,
    engineOn,
    canStopFromOutside,
    hasHeadlights,
    headlightsOn,
    usesElectrics,
    electricDraw,
    canHitch,
    towing,
    towedBy,
    hasTransmission,
  } = data;
  return (
    <Stack vertical>
      {!isOccupant && (
        <Stack.Item>
          <NoticeBox info>
            You are reading the gauges through the window. Get in the
            driver&apos;s seat to drive.
          </NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item>
        <Section title="Controls">
          <Button
            icon="power-off"
            selected={!!engineOn}
            disabled={engineOn ? !(isDriver || canStopFromOutside) : !isDriver}
            content={engineOn ? 'Switch off' : 'Start engine'}
            onClick={() => act('engine')} />
          {!!hasHeadlights && (
            <Button
              icon="lightbulb"
              selected={!!headlightsOn}
              disabled={!isDriver}
              content={`Headlights ${headlightsOn ? 'on' : 'off'}`}
              onClick={() => act('headlights')} />
          )}
          {!!canHitch && (
            <Button
              icon="link"
              selected={!!towing}
              disabled={!isDriver}
              content={towing ? `Unhitch ${towing}` : 'Hitch nearby'}
              onClick={() => act('hitch')} />
          )}
          {!!usesElectrics && !!headlightsOn && (
            <Box color="label" mt={0.5}>
              The lights draw {electricDraw} charge a second.
            </Box>
          )}
          {!!towedBy && (
            <Box color="average" mt={0.5}>
              Hitched behind {towedBy}.
            </Box>
          )}
        </Section>
      </Stack.Item>
      {!!hasTransmission && (
        <Stack.Item>
          <Drivetrain />
        </Stack.Item>
      )}
      <Stack.Item>
        <RunningGear />
      </Stack.Item>
    </Stack>
  );
};

const Drivetrain = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    isDriver,
    engineOn,
    gear,
    manual,
    manualGear,
    gearName,
    gearCount,
    pedal = 0,
    braking,
    steerAngle,
    steerLock,
    steerMax,
    cruise,
    cruiseResume,
    canCruise,
    driveline,
    traction,
    wheelspin = 0,
    canFourWheel,
    fourWheel,
    canDiffLock,
    diffLock,
    rpm,
    idleRpm,
  } = data;
  const gears = [];
  for (let number = 1; number <= (gearCount || 0); number++) {
    gears.push(number);
  }
  return (
    <Section title="Drivetrain">
      <LabeledList>
        <LabeledList.Item label="Gearbox">
          {GEAR_BUTTONS.map(entry => (
            <Button
              key={entry.gear}
              bold
              content={entry.label}
              selected={gear === entry.gear}
              disabled={!isDriver}
              onClick={() => act('gear', { gear: entry.gear })} />
          ))}
          <Button
            ml={1}
            icon="cogs"
            selected={!!manual}
            disabled={!isDriver}
            content={manual ? 'Manual' : 'Automatic'}
            onClick={() => act('manual')} />
        </LabeledList.Item>
        {!!manual && (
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
        <LabeledList.Item label="Pedal">
          <ProgressBar
            value={pedal}
            minValue={0}
            maxValue={1}
            color={braking ? 'bad' : 'good'}>
            {braking ? 'Braking' : `${Math.round(pedal * 100)}%`}
            {!braking && !!engineOn && rpm <= idleRpm && ' (idling)'}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Wheel">
          <SteeringGauge angle={steerAngle} lock={steerLock} max={steerMax} />
        </LabeledList.Item>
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
          {wheelspin > 10 && (
            <Box as="span" color="average" ml={1}>
              Wheelspin {wheelspin}%
            </Box>
          )}
          {!!canFourWheel && (
            <Button
              ml={1}
              icon="truck-monster"
              content={fourWheel ? '4H' : '2H'}
              selected={!!fourWheel}
              disabled={!isDriver}
              tooltip="Lock the front axle in for loose ground. Shifts below 45 mph."
              onClick={() => act('four_wheel')} />
          )}
          {!!canDiffLock && (
            <Button
              ml={1}
              icon="lock"
              content={diffLock ? 'Diffs locked' : 'Lock diffs'}
              selected={!!diffLock}
              disabled={!isDriver}
              tooltip="Every driven wheel turns together: pulls through mud, fights tight turns on good ground. Locks below 10 mph."
              onClick={() => act('diff_lock')} />
          )}
          <Button
            ml={1}
            icon="tachometer-alt"
            content="Rev"
            disabled={!isDriver || !engineOn}
            onClick={() => act('rev')} />
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const RunningGear = (props, context) => {
  const { data } = useBackend(context);
  const {
    topMph,
    mass,
    occupantMass,
    loadStrain,
    power,
    wheelCapacity,
    wheels,
    wheelCount,
    wheelWear,
    tyresFlat,
    brakeHeat,
    suspensionWear,
    fuels = [],
    fuelAmount,
    fuelCapacity,
    weather = [],
    terrain,
    terrainDrag,
  } = data;
  const capacity = Math.max(wheelCapacity, 1);
  return (
    <Section title="Running gear">
      <LabeledList>
        <LabeledList.Item label="Top speed">
          {topMph} mph from {power} power
        </LabeledList.Item>
        {fuelCapacity > 0 && (
          <LabeledList.Item label="Fuel">
            {fuelAmount} / {fuelCapacity}
            {fuels.length > 0 && (
              <Box as="span" color="label" ml={1}>
                ({fuels.map(fuel => `${fuel.amount} ${fuel.name}`).join(', ')})
              </Box>
            )}
          </LabeledList.Item>
        )}
        <LabeledList.Item label="Load">
          <ProgressBar
            value={mass}
            minValue={0}
            maxValue={Math.max(wheelCapacity, mass, 1)}
            ranges={{
              good: [-Infinity, 0.8 * capacity],
              average: [0.8 * capacity, wheelCapacity],
              bad: [wheelCapacity, Infinity],
            }}>
            {mass} / {wheelCapacity} kg ({occupantMass} kg aboard)
          </ProgressBar>
          {loadStrain > 1 && (
            <Box color={mass > wheelCapacity ? 'bad' : 'average'}>
              {mass > wheelCapacity ? 'Overloaded' : 'Heavy load'}: parts
              wear x{loadStrain} faster.
            </Box>
          )}
        </LabeledList.Item>
        <LabeledList.Item label="Wheels">
          <Box color={wheels < wheelCount ? 'average' : 'good'}>
            {wheels} of {wheelCount} working
            {tyresFlat > 0 && (
              <Box as="span" color="bad" ml={1}>
                ({tyresFlat} flat or losing air)
              </Box>
            )}
          </Box>
        </LabeledList.Item>
        <LabeledList.Item label="Tyre tread">
          <ProgressBar
            value={wheelWear}
            minValue={0}
            maxValue={100}
            ranges={WEAR_RANGES_PERCENT}>
            {wheelWear}% worn
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Brakes">
          <ProgressBar
            value={brakeHeat}
            minValue={0}
            maxValue={100}
            ranges={WEAR_RANGES_PERCENT}>
            {brakeHeat < 30 ? 'Cool' : (brakeHeat < 60 ? 'Warm' : 'Fading')}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Suspension">
          <ProgressBar
            value={suspensionWear}
            minValue={0}
            maxValue={100}
            ranges={WEAR_RANGES_PERCENT}>
            {suspensionWear}% worn
          </ProgressBar>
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
      </LabeledList>
    </Section>
  );
};

// Cabin tab

const SEAT_ICONS = {
  driver: 'user-cog',
  gunner: 'crosshairs',
  passenger: 'chair',
};

const CabinTab = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    isOccupant,
    hasDoors,
    doorsOpen,
    doorsLocked,
    windows = [],
  } = data;
  return (
    <Stack vertical>
      <Stack.Item>
        <Seats />
      </Stack.Item>
      {(!!hasDoors || windows.length > 0) && (
        <Stack.Item>
          <Section title="Doors and windows">
            <LabeledList>
              {!!hasDoors && (
                <LabeledList.Item label="Doors">
                  <Button
                    icon={doorsOpen ? 'door-open' : 'door-closed'}
                    disabled={!!doorsLocked}
                    content={doorsOpen ? 'Close' : 'Open'}
                    onClick={() => act('doors')} />
                  <Button
                    icon={doorsLocked ? 'lock' : 'lock-open'}
                    selected={!!doorsLocked}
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
                      selected={!!window.open}
                      disabled={!isOccupant || !!window.broken}
                      color={window.broken ? 'bad' : null}
                      content={window.broken
                        ? `${index + 1}: smashed`
                        : `${index + 1}: ${window.open ? 'down' : 'up'}`}
                      onClick={() => act('windows', { ref: window.ref })} />
                  ))}
                  <Button
                    icon="exchange-alt"
                    disabled={!isOccupant}
                    content="All"
                    onClick={() => act('windows')} />
                </LabeledList.Item>
              )}
            </LabeledList>
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};

const Seats = (props, context) => {
  const { act, data } = useBackend(context);
  const { seatList = [], inSeat, occupants = [] } = data;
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
          {!!seat.occupant && (
            <Flex.Item mr={1}>
              <Icon
                name={seat.belted ? 'user-shield' : 'exclamation-triangle'}
                color={seat.belted ? 'good' : 'average'} />
            </Flex.Item>
          )}
          {!!inSeat && !!seat.you && (
            <Flex.Item>
              <Button
                icon={seat.belted ? 'unlink' : 'link'}
                selected={!!seat.belted}
                onClick={() => act('seatbelt')}>
                {seat.belted ? 'Unbuckle' : 'Buckle up'}
              </Button>
            </Flex.Item>
          )}
          {!!inSeat && !seat.you && (
            <Flex.Item>
              <Button
                icon="exchange-alt"
                disabled={!!seat.blocker}
                tooltip={seat.blocker || `Move to the ${seat.name}`}
                onClick={() => act('seat', { ref: seat.ref })}>
                Take seat
              </Button>
            </Flex.Item>
          )}
        </Flex>
      ))}
    </Section>
  );
};

// Weapons tab

const WeaponsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    isDriver,
    isOccupant,
    weapons = [],
    turrets = [],
    hasSpecialAmmo,
  } = data;
  return (
    <Stack vertical>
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
            {weapons.map(weapon => (
              <Box key={weapon.ref} mb={1}>
                <Flex align="center">
                  <Flex.Item grow={1} bold>
                    <Icon name="crosshairs" mr={1} />
                    {weapon.name}
                    {!!weapon.picked && (
                      <Box as="span" color="good" ml={1}>
                        (picked)
                      </Box>
                    )}
                  </Flex.Item>
                  <Flex.Item color="label">
                    {weapon.broken ? (
                      <Box color="bad">Wrecked</Box>
                    ) : (
                      <Fragment>
                        {weapon.auto
                          ? 'Auto-aimed'
                          : `Aims ${weapon.aim.toLowerCase()}`}
                        {weapon.arc < 360 && ` (${weapon.arc}° arc)`}
                        {!!weapon.driverFired && ', driver fires'}
                      </Fragment>
                    )}
                  </Flex.Item>
                </Flex>
                {!weapon.broken && (
                  <Flex align="center" mt={0.3}>
                    <Flex.Item width="40%" pl={3}>
                      {weapon.usesFuel
                        ? 'Burns vehicle fuel'
                        : `${weapon.ammo}/${weapon.maxAmmo} rounds`}
                      {weapon.specialAmmo > 0 && (
                        <Box
                          as="span"
                          color={weapon.specialSelected ? 'good' : 'label'}
                          ml={1}>
                          {weapon.specialAmmo} {weapon.specialKind}
                          {!!weapon.specialSelected && ' (loaded)'}
                        </Box>
                      )}
                    </Flex.Item>
                    <Flex.Item grow={1}>
                      <ProgressBar
                        value={weapon.heat}
                        minValue={0}
                        maxValue={100}
                        color={weapon.jammed
                          ? 'bad' : (weapon.heat > 60 ? 'average' : 'good')}>
                        {weapon.jammed
                          ? 'JAMMED: clear it from an open seat or Service'
                          : `Barrel ${weapon.heat}%`}
                      </ProgressBar>
                    </Flex.Item>
                  </Flex>
                )}
              </Box>
            ))}
          </Section>
        </Stack.Item>
      )}
      {turrets.length > 0 && (
        <Stack.Item>
          <Section title="Turrets">
            {turrets.map(turret => (
              <Flex key={turret.ref} align="center" mb={0.5}>
                <Flex.Item grow={1}>
                  <Icon name="robot" mr={1} />
                  {turret.name}
                  <Box as="span" color="label" ml={1}>
                    {turret.broken ? 'wrecked' : (turret.crewed
                      ? (turret.crew ? `manned by ${turret.crew}` : 'unmanned')
                      : `${turret.ammo}/${turret.maxAmmo} rounds`)}
                  </Box>
                </Flex.Item>
                <Flex.Item>
                  <Button
                    icon="crosshairs"
                    color={turret.armed ? 'bad' : 'default'}
                    selected={!!turret.armed}
                    disabled={!isDriver || !!turret.broken}
                    content={turret.armed ? 'Armed' : 'Safe'}
                    onClick={() => act('turret', { ref: turret.ref })} />
                  <Button
                    icon={turret.mode === 'defend' ? 'shield-alt' : 'paw'}
                    disabled={!isDriver}
                    content={turret.mode === 'defend' ? 'Defend' : 'Creatures'}
                    tooltip={turret.mode === 'defend'
                      ? 'Shooting hostile creatures and anybody who attacks'
                        + ' the vehicle'
                      : 'Shooting hostile creatures only'}
                    onClick={() => act('turret_mode', { ref: turret.ref })} />
                  {!!turret.crew && (
                    <Button
                      icon="sign-out-alt"
                      content="Dismount"
                      onClick={() => act('dismount', { ref: turret.ref })} />
                  )}
                </Flex.Item>
              </Flex>
            ))}
            <Box color="label" mt={1}>
              Armed turrets shoot hostile creatures on their own, and on
              Defend, anybody who has just attacked the vehicle. They hold
              fire while a bystander is in the way. Computer turrets spend
              battery charge with every shot; crewed mounts are worked by a
              friendly creature dragged onto the vehicle.
            </Box>
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};

// Chassis tab

const ChassisTab = (props, context) => {
  const { data } = useBackend(context);
  const {
    parts = [],
    armorSides = [],
    blastResist = 0,
    heatResist = 0,
    hullIntegrity,
    hullMax,
    onFire,
  } = data;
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
  const list = parts
    .filter(part => part.slot !== 'frame')
    .sort((a, b) => partRatio(a) - partRatio(b));
  return (
    <Stack vertical>
      {!!onFire && (
        <Stack.Item>
          <NoticeBox danger>The vehicle is on fire!</NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item>
        <Section title="Hull">
          <ProgressBar
            value={hullIntegrity}
            minValue={0}
            maxValue={hullMax}
            ranges={scaleRanges(hullMax)}>
            {Math.round(hullIntegrity)} / {hullMax}
          </ProgressBar>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Flex>
          <Flex.Item grow={1} basis={0} mr={1}>
            <Section title="Layout (front at the top)" fill>
              <Box textAlign="center">
                {rows.map((cells, rowIndex) => (
                  <Flex key={rowIndex} justify="center">
                    {cells.map((cell, cellIndex) => (
                      <Flex.Item key={cellIndex} m={0.3}>
                        <ChassisCell parts={cell} />
                      </Flex.Item>
                    ))}
                  </Flex>
                ))}
              </Box>
            </Section>
          </Flex.Item>
          <Flex.Item grow={1} basis={0}>
            <Section title="Armor by side" fill>
              <LabeledList>
                {armorSides.map(side => (
                  <LabeledList.Item key={side.label} label={side.label}>
                    <Box color={side.plated ? 'good' : 'bad'}>
                      {side.plated}/{side.cells} plated, {side.cover}% cover
                    </Box>
                    <Box color="label" fontSize="0.9em">
                      {side.melee} melee, {side.bullet} bullet,
                      {' '}{side.energy} energy
                      {side.spikes > 0 && `, ${side.spikes} spikes`}
                    </Box>
                  </LabeledList.Item>
                ))}
                <LabeledList.Item label="Blast">
                  {blastResist}% turned aside
                </LabeledList.Item>
                <LabeledList.Item label="Heat">
                  {heatResist}% turned aside
                </LabeledList.Item>
              </LabeledList>
            </Section>
          </Flex.Item>
        </Flex>
      </Stack.Item>
      <Stack.Item>
        <Section title="Parts, worst first">
          {list.map(part => (
            <PartRow key={part.ref} part={part} />
          ))}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

const ChassisCell = props => {
  const { parts } = props;
  if (!parts.length) {
    return <Box width="104px" height="72px" />;
  }
  const worst = parts.reduce((a, b) => (partRatio(a) <= partRatio(b) ? a : b));
  return (
    <Box
      width="104px"
      minHeight="72px"
      p={0.4}
      style={{
        'border': '2px solid rgba(255, 255, 255, 0.25)',
        'border-radius': '4px',
        'background-color': 'rgba(0, 0, 0, 0.35)',
      }}>
      {parts.map(part => (
        <Tooltip
          key={part.ref}
          content={`${part.name}: ${part.integrity}/${part.maxIntegrity}`}>
          <Box
            inline
            m={0.2}
            px={0.5}
            py={0.2}
            color={partColor(part)}
            style={{
              'border': '1px solid currentColor',
              'border-radius': '3px',
            }}>
            <Icon name={SLOT_ICONS[part.slot] || 'cog'} />
          </Box>
        </Tooltip>
      ))}
      <Box fontSize="10px" color={partColor(worst)} mt={0.3}>
        {worst.broken ? `${worst.name} broken` : `${Math.round(
          partRatio(worst) * 100)}%`}
      </Box>
    </Box>
  );
};

const PartRow = props => {
  const { part } = props;
  return (
    <Box mb={1}>
      <Flex align="center">
        <Flex.Item grow={1}>
          <Icon name={SLOT_ICONS[part.slot] || 'cog'} mr={1} />
          <b>{part.name}</b>
          <Box as="span" color="label" ml={1}>
            {part.area}
          </Box>
        </Flex.Item>
        <Flex.Item width="50%">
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
          <Flex.Item width="50%">
            {part.wear === null ? (
              <Box color={WEAR_BAND_COLORS[part.wearBand] || 'label'}>
                Sounds {part.wearBand}.
                <Box as="span" color="label" ml={1}>
                  A scan puts a figure on it.
                </Box>
              </Box>
            ) : (
              <ProgressBar
                value={part.wear}
                minValue={0}
                maxValue={100}
                ranges={WEAR_RANGES_PERCENT}>
                {part.wear}% worn
              </ProgressBar>
            )}
          </Flex.Item>
        </Flex>
      )}
      {!!part.meterLabel && (
        <Flex align="center">
          <Flex.Item grow={1} color="label" pl={3}>
            {part.meterLabel}
          </Flex.Item>
          <Flex.Item width="50%">
            <ProgressBar
              value={part.meter}
              minValue={0}
              maxValue={Math.max(part.meterMax, 1)}>
              {part.meter} / {part.meterMax}
            </ProgressBar>
          </Flex.Item>
        </Flex>
      )}
      <Box color="label" pl={3} fontSize="11px">
        {partHint(part)}
      </Box>
    </Box>
  );
};

// Service tab

const ServiceTab = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    hasBonnet,
    bonnetOpen,
    canWork,
    isOccupant,
    engineOn,
    diagnostics,
    diagnosticsLeft,
    jobs = [],
    weather = [],
    weatherWear = 0,
  } = data;
  const work = jobs
    .filter(job => job.kind !== 'diagnose')
    .sort((a, b) => b.urgency - a.urgency);
  const scan = jobs.find(job => job.kind === 'diagnose');
  return (
    <Stack vertical>
      {!canWork && (
        <Stack.Item>
          <NoticeBox info>
            {isOccupant
              ? 'You can read the work orders from in here, but you have to'
                + ' get out and stand next to it to do them.'
              : 'Stand next to the vehicle to work on it.'}
          </NoticeBox>
        </Stack.Item>
      )}
      <Stack.Item>
        <Section
          title="Bay"
          buttons={!!hasBonnet && (
            <Button
              icon={bonnetOpen ? 'arrow-down' : 'arrow-up'}
              selected={!!bonnetOpen}
              disabled={!canWork}
              content={bonnetOpen ? 'Shut bonnet' : 'Pop bonnet'}
              onClick={() => act('bonnet')} />
          )}>
          <Flex align="center">
            <Flex.Item grow={1}>
              <Box color={engineOn ? 'average' : 'good'}>
                <Icon name="power-off" mr={1} />
                {engineOn
                  ? 'Engine running. Most work needs it switched off.'
                  : 'Engine off.'}
              </Box>
              {!!hasBonnet && (
                <Box color={bonnetOpen ? 'good' : 'label'} mt={0.3}>
                  <Icon name="car" mr={1} />
                  {bonnetOpen
                    ? 'Bonnet up: the engine bay is open to work on.'
                    : 'Bonnet shut: pop it to check the oil or work in the'
                      + ' engine bay.'}
                </Box>
              )}
              <Box color={diagnostics ? 'good' : 'label'} mt={0.3}>
                <Icon name="microchip" mr={1} />
                {diagnostics
                  ? `Scanner plugged in: exact readings for`
                    + ` ${diagnosticsLeft}s.`
                  : 'No scan: readings are by eye and ear.'}
              </Box>
            </Flex.Item>
            {!!scan && (
              <Flex.Item>
                <JobButton job={scan} label={diagnostics ? 'Rescan' : 'Scan'} />
              </Flex.Item>
            )}
          </Flex>
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Fluids />
      </Stack.Item>
      {!!diagnostics && (
        <Stack.Item>
          <Faults />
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
        <Section title={`Work orders (${work.length})`}>
          {work.length === 0 && (
            <Box color="good">
              <Icon name="check" mr={1} />
              Nothing needs doing that can be seen from here.
              {!diagnostics && ' A scan may turn up more.'}
            </Box>
          )}
          {byArea(work, job => job.area).map(group => (
            <Box key={group.area} mb={1}>
              <Box
                bold
                color="label"
                mb={0.5}
                style={{
                  'border-bottom': '1px solid rgba(255, 255, 255, 0.1)',
                }}>
                <Icon name={AREA_ICONS[group.area] || 'cog'} mr={1} />
                {group.area}
              </Box>
              {group.entries.map(job => (
                <JobRow key={job.id} job={job} />
              ))}
            </Box>
          ))}
        </Section>
      </Stack.Item>
      <Stack.Item>
        <Unbolting />
      </Stack.Item>
    </Stack>
  );
};

const toolIcon = tool => TOOL_ICONS[tool || 'Hands'] || 'hand-paper';

const JobButton = (props, context) => {
  const { act } = useBackend(context);
  const { job, label = 'Do it' } = props;
  return (
    <Button
      icon={toolIcon(job.tool)}
      disabled={!!job.blocker}
      tooltip={job.blocker || `${job.seconds}s with ${(job.tool || 'your'
        + ' hands').toLowerCase()}`}
      tooltipPosition="left"
      content={label}
      onClick={() => act('job', { id: job.id })} />
  );
};

const JobRow = props => {
  const { job } = props;
  const color = urgencyColor(job.urgency);
  return (
    <Flex
      align="center"
      mb={0.6}
      pl={1}
      style={{
        'border-left': '3px solid',
        'border-color': color === 'bad' ? '#d03030'
          : (color === 'average' ? '#e8b020' : 'rgba(255, 255, 255, 0.2)'),
      }}>
      <Flex.Item grow={1}>
        <Box bold color={color === 'label' ? null : color}>
          {job.title}
        </Box>
        <Box color="label" fontSize="0.9em">
          {job.detail}
        </Box>
        {!!job.hint && (
          <Box color="average" fontSize="0.85em" italic>
            <Icon name="search-location" mr={0.5} />
            {job.hint}
          </Box>
        )}
        <Box mt={0.2} fontSize="0.9em">
          <Box as="span" mr={1}>
            <Icon name={toolIcon(job.tool)} mr={0.5} />
            {job.tool || 'Hands'}
          </Box>
          {job.materials.map(material => (
            <Box
              key={material.name}
              as="span"
              mr={1}
              color={material.have >= material.need ? 'good' : 'bad'}>
              <Icon name="cubes" mr={0.5} />
              {material.need} {material.name} ({material.have})
            </Box>
          ))}
          <Box as="span" color="label">
            <Icon name="clock" mr={0.5} />
            {job.seconds}s
          </Box>
        </Box>
      </Flex.Item>
      <Flex.Item ml={1}>
        <JobButton job={job} />
      </Flex.Item>
    </Flex>
  );
};

const FluidLine = props => {
  const { label, icon, exact, text, warn, children } = props;
  return (
    <Flex align="center" mb={0.3}>
      <Flex.Item width="1.6em" color="label" textAlign="center">
        <Icon name={icon} />
      </Flex.Item>
      <Flex.Item width="6em" color="label">
        {label}
      </Flex.Item>
      <Flex.Item grow={1}>
        {exact !== null && exact !== undefined ? (
          <ProgressBar
            value={exact}
            minValue={0}
            maxValue={100}
            ranges={LEVEL_RANGES_PERCENT}>
            {exact}%{children}
          </ProgressBar>
        ) : (
          <Box color={warn ? 'bad' : 'good'}>
            {text}{children}
          </Box>
        )}
      </Flex.Item>
    </Flex>
  );
};

const DIPSTICK_WARN = ['low', 'very low', 'dry'];

const Fluids = (props, context) => {
  const { data } = useBackend(context);
  const { fluids = [], fluidsVisible, hasBonnet } = data;
  if (!fluids.length) {
    return null;
  }
  return (
    <Section title="Fluids">
      {!fluidsVisible && (
        <Box color="label">
          <Icon name="eye-slash" mr={1} />
          {hasBonnet
            ? 'Pop the bonnet to read the dipstick and the radiator, or plug'
              + ' in a multitool for exact levels.'
            : 'Plug in a multitool to read the levels.'}
        </Box>
      )}
      {!!fluidsVisible && fluids.map((engine, index) => (
        <Box key={index} mb={fluids.length > 1 ? 1 : 0}>
          {fluids.length > 1 && <Box bold mb={0.3}>{engine.name}</Box>}
          {!!engine.seized && (
            <Box color="bad" mb={0.3}>
              <Icon name="exclamation-triangle" mr={1} />
              Seized solid. It needs a rebuild.
            </Box>
          )}
          <FluidLine
            label="Oil"
            icon="oil-can"
            exact={engine.oil}
            text={engine.oilText}
            warn={DIPSTICK_WARN.includes(engine.oilText)}>
            {!!engine.oilDirty && ', black and thin'}
          </FluidLine>
          {engine.oilQuality !== null && engine.oilQuality !== undefined && (
            <FluidLine
              label="Oil life"
              icon="history"
              exact={engine.oilQuality} />
          )}
          <FluidLine
            label="Coolant"
            icon="tint"
            exact={engine.coolant}
            text={engine.coolantText}
            warn={DIPSTICK_WARN.includes(engine.coolantText)} />
        </Box>
      ))}
    </Section>
  );
};

const Faults = (props, context) => {
  const { data } = useBackend(context);
  const { faults = [] } = data;
  return (
    <Section title="Fault codes">
      {faults.length === 0 && (
        <Box color="good">
          <Icon name="check" mr={1} />
          No codes stored.
        </Box>
      )}
      {faults.map(fault => (
        <Flex key={fault.code} mb={0.3}>
          <Flex.Item width="4.5em" bold color="average">
            {fault.code}
          </Flex.Item>
          <Flex.Item grow={1}>
            {fault.text}
          </Flex.Item>
        </Flex>
      ))}
    </Section>
  );
};

const Unbolting = (props, context) => {
  const { act, data } = useBackend(context);
  const { removable = [], isOccupant } = data;
  if (isOccupant || !removable.length) {
    return null;
  }
  return (
    <Section>
      <Collapsible title="Unbolt a part (wrench)">
        <Box color="label" mb={1}>
          Parts come off with a wrench in hand. Spares bolt on by using them
          on the vehicle.
        </Box>
        {byArea(removable, part => part.area).map(group => (
          <Box key={group.area} mb={1}>
            <Box bold color="label" mb={0.3}>
              <Icon name={AREA_ICONS[group.area] || 'cog'} mr={1} />
              {group.area}
            </Box>
            {group.entries.map(part => (
              <Flex key={part.ref} align="center" mb={0.3} pl={1}>
                <Flex.Item grow={1}>
                  {part.name}
                </Flex.Item>
                <Flex.Item>
                  <Button
                    icon="wrench"
                    disabled={!!part.blocker}
                    tooltip={part.blocker || `Unbolt the ${part.name}`}
                    tooltipPosition="left"
                    content="Remove"
                    onClick={() => act('unbolt', { ref: part.ref })} />
                </Flex.Item>
              </Flex>
            ))}
          </Box>
        ))}
      </Collapsible>
    </Section>
  );
};
