import React, { useEffect, useMemo, useState } from 'react';
import { ImageRequireSource, Platform, StyleSheet } from 'react-native';
import Slider from '@react-native-community/slider';
import {
  Canvas,
  Circle,
  Fill,
  Group,
  ImageShader,
  LinearGradient,
  Line,
  matchFont,
  Path,
  RoundedRect,
  Shader,
  Skia,
  Text as SkiaText,
  useImage,
  vec,
} from '@shopify/react-native-skia';
import {
  useDerivedValue,
  useFrameCallback,
  useSharedValue,
} from 'react-native-reanimated';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { Notice, RunSwitch, Tile } from './parts';

// Rows GFX-07, GFX-51 and GFX-52: pictures drawn by Skia. Each Canvas is one native view; what
// it draws, text included, is not a view.

const canvasWidth = 312;

function useSkiaFont(size: number) {
  return useMemo(
    () =>
      matchFont({
        fontFamily: Platform.select({
          ios: 'Helvetica',
          default: 'sans-serif',
        }),
        fontSize: size,
        fontWeight: '600',
      }),
    [size],
  );
}

// MARK: - GFX-07

const sales = [12, 18, 9, 22, 27, 16, 31];
const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

export function Canvases() {
  const colors = useColors();
  const font = useSkiaFont(13);
  const dayFont = useSkiaFont(11);

  const grid = useMemo(() => {
    let d = '';
    for (let x = 0; x <= canvasWidth; x += 24) {
      d += `M${x} 0V110`;
    }
    return d;
  }, []);
  const zigzag =
    'M12 84' +
    [1, 2, 3, 4, 5, 6]
      .map(step => `L${12 + step * 18} ${step % 2 === 0 ? 84 : 52}`)
      .join('');
  // An arc from 180 to 350 degrees around (176, 62), radius 34.
  const end = (350 * Math.PI) / 180;
  const arc = `M142 62A34 34 0 1 1 ${176 + 34 * Math.cos(end)} ${
    62 + 34 * Math.sin(end)
  }`;
  const drop = 'M262 24C310 60 292 96 262 96C232 96 214 60 262 24Z';

  const chartHeight = 130;
  const floor = chartHeight - 20;
  const top = Math.max(...sales);
  const slot = canvasWidth / sales.length;
  const points = sales.map((value, index) => ({
    x: slot * (index + 0.5),
    y: floor - ((floor - 12) * value) / top,
  }));
  const line = points
    .map((point, index) => `${index === 0 ? 'M' : 'L'}${point.x} ${point.y}`)
    .join('');

  return (
    <Element
      id="GFX-07"
      title="Canvas"
      note="A Skia Canvas is one view. The lines, the bars and even the text inside it are drawn, and are not views."
    >
      <Caption>Lines, an arc, a filled path and a text</Caption>
      <Canvas
        testID="GFX-07-canvas"
        style={[styles.canvas, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Path
          path={grid}
          style="stroke"
          strokeWidth={0.5}
          color={colors.outlineVariant}
        />
        <Path
          path={zigzag}
          style="stroke"
          strokeWidth={3}
          strokeCap="round"
          strokeJoin="round"
          color={colors.onSurface}
        />
        <Path
          path={arc}
          style="stroke"
          strokeWidth={8}
          strokeCap="round"
          color={colors.accent}
        />
        <Path path={drop}>
          <LinearGradient
            start={vec(262, 24)}
            end={vec(262, 96)}
            colors={['#2F6FEB', '#7B3FE4']}
          />
        </Path>
        <SkiaText
          x={12}
          y={20}
          text="Drawn text"
          font={font}
          color={colors.onSurface}
        />
      </Canvas>
      <Caption>A small chart: sales of one week</Caption>
      <Canvas testID="GFX-07-chart" style={styles.chart}>
        {points.map((point, index) => (
          <RoundedRect
            key={days[index]}
            x={point.x - slot * 0.3}
            y={point.y}
            width={slot * 0.6}
            height={floor - point.y}
            r={4}
            color={colors.accentContainer}
          />
        ))}
        <Path
          path={line}
          style="stroke"
          strokeWidth={2}
          color={colors.accent}
        />
        {points.map((point, index) => (
          <Group key={days[index]}>
            <Circle cx={point.x} cy={point.y} r={3} color={colors.accent} />
            <SkiaText
              x={point.x - 10}
              y={chartHeight - 4}
              text={days[index]}
              font={dayFont}
              color={colors.onSurfaceVariant}
            />
          </Group>
        ))}
      </Canvas>
    </Element>
  );
}

// MARK: - GFX-51

const clockSize = 120;
const center = clockSize / 2;
const waveHeight = 80;

export function Timelines() {
  const colors = useColors();
  const [running, setRunning] = useState(false);
  const now = useSharedValue(Date.now());
  const phase = useSharedValue(0);

  // Runs on the UI thread before each frame while the switch is on. No React state changes.
  const frames = useFrameCallback(frame => {
    now.value = Date.now();
    phase.value = frame.timestamp / 1000;
  }, false);

  useEffect(() => {
    frames.setActive(running);
  }, [running, frames]);

  const hand = (turns: number, length: number) => {
    'worklet';
    const angle = turns * Math.PI * 2 - Math.PI / 2;
    return {
      x: center + Math.cos(angle) * length,
      y: center + Math.sin(angle) * length,
    };
  };
  const hourHand = useDerivedValue(() => {
    const date = new Date(now.value);
    return hand(((date.getHours() % 12) + date.getMinutes() / 60) / 12, 28);
  });
  const minuteHand = useDerivedValue(() => {
    const date = new Date(now.value);
    return hand((date.getMinutes() + date.getSeconds() / 60) / 60, 42);
  });
  const secondHand = useDerivedValue(() => {
    const date = new Date(now.value);
    return hand((date.getSeconds() + date.getMilliseconds() / 1000) / 60, 48);
  });
  const wave = useDerivedValue(() => {
    let d = '';
    for (let x = 0; x <= canvasWidth; x += 4) {
      const y =
        waveHeight / 2 +
        Math.sin(x / 24 + phase.value * 3) *
          18 *
          Math.sin(phase.value + x / 140);
      d += `${x === 0 ? 'M' : 'L'}${x} ${y.toFixed(1)}`;
    }
    return d;
  });

  return (
    <Element
      id="GFX-51"
      title="TimelineView"
      note="useFrameCallback runs before every frame on the UI thread and Skia draws again, with no state of the app changing."
    >
      <RunSwitch
        label="Run"
        value={running}
        onValueChange={setRunning}
        testID="GFX-51-running"
      />
      <SampleRow>
        <Tile
          label="A clock"
          width={clockSize}
          height={clockSize}
          testID="GFX-51-clock"
        >
          <Canvas style={styles.clock}>
            <Circle
              cx={center}
              cy={center}
              r={56}
              style="stroke"
              strokeWidth={2}
              color={colors.outline}
            />
            <Line
              p1={vec(center, center)}
              p2={hourHand}
              strokeWidth={5}
              strokeCap="round"
              color={colors.onSurface}
            />
            <Line
              p1={vec(center, center)}
              p2={minuteHand}
              strokeWidth={3}
              strokeCap="round"
              color={colors.onSurface}
            />
            <Line
              p1={vec(center, center)}
              p2={secondHand}
              strokeWidth={1.5}
              color={colors.accent}
            />
            <Circle cx={center} cy={center} r={4} color={colors.accent} />
          </Canvas>
        </Tile>
      </SampleRow>
      <Caption>A wave, drawn again on every frame</Caption>
      <Canvas
        testID="GFX-51-wave"
        style={[styles.wave, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Path
          path={wave}
          style="stroke"
          strokeWidth={3}
          strokeCap="round"
          color={colors.accent}
        />
      </Canvas>
      <Readout testID="GFX-51-state">
        {running ? 'drawing every frame' : 'still'}
      </Readout>
    </Element>
  );
}

// MARK: - GFX-52

const stripesSource = `
uniform float amount;
uniform float2 size;

half4 main(float2 xy) {
  float2 uv = xy / size;
  float stripes = step(0.5, fract((uv.x + uv.y) * 6.0));
  half3 warm = half3(1.0, 0.29, 0.12);
  half3 cool = half3(0.12, 0.42, 0.54);
  float t = mix(uv.x, stripes, amount);
  return half4(mix(warm, cool, half(t)), 1.0);
}`;

const bendSource = `
uniform shader image;
uniform float amount;
uniform float2 size;

half4 main(float2 xy) {
  float2 p = xy;
  p.x += sin(xy.y / size.y * 12.566) * 14.0 * amount;
  p.y += cos(xy.x / size.x * 6.283) * 6.0 * amount;
  return image.eval(p);
}`;

const stripesEffect = Skia.RuntimeEffect.Make(stripesSource);
const bendEffect = Skia.RuntimeEffect.Make(bendSource);

const pattern: ImageRequireSource = require('./assets/catalog_pattern.png');

const shaderWidth = 150;
const shaderHeight = 100;

export function ShaderEffects() {
  const colors = useColors();
  const [amount, setAmount] = useState(0.5);
  const picture = useImage(pattern);
  const uniforms = { amount, size: [shaderWidth, shaderHeight] };
  return (
    <Element
      id="GFX-52"
      title="Shader effects"
      note="Two SkSL shaders of the app's own, compiled by Skia.RuntimeEffect while the app runs. The slider moves the uniform both read."
    >
      <Slider
        testID="GFX-52-amount"
        style={styles.slider}
        minimumValue={0}
        maximumValue={1}
        value={amount}
        onValueChange={setAmount}
        minimumTrackTintColor={colors.primary}
        maximumTrackTintColor={colors.outlineVariant}
      />
      <Readout testID="GFX-52-value">{`amount: ${amount.toFixed(2)}`}</Readout>
      {stripesEffect && bendEffect ? (
        <SampleRow>
          <Tile
            label="One that colors"
            width={shaderWidth}
            height={shaderHeight}
            testID="GFX-52-color"
          >
            <Canvas style={styles.shader}>
              <Fill>
                <Shader source={stripesEffect} uniforms={uniforms} />
              </Fill>
            </Canvas>
          </Tile>
          <Tile
            label="One that bends a picture"
            width={shaderWidth}
            height={shaderHeight}
            testID="GFX-52-bend"
          >
            <Canvas style={styles.shader}>
              <Fill>
                <Shader source={bendEffect} uniforms={uniforms}>
                  <ImageShader
                    image={picture}
                    fit="cover"
                    rect={{
                      x: 0,
                      y: 0,
                      width: shaderWidth,
                      height: shaderHeight,
                    }}
                  />
                </Shader>
              </Fill>
            </Canvas>
          </Tile>
        </SampleRow>
      ) : (
        <Notice
          testID="GFX-52-missing"
          title="No shader"
          text="Skia could not compile one of the shaders on this device."
        />
      )}
    </Element>
  );
}

const styles = StyleSheet.create({
  canvas: {
    width: canvasWidth,
    height: 110,
    borderRadius: radius.small,
  },
  chart: {
    width: canvasWidth,
    height: 130,
  },
  clock: {
    width: clockSize,
    height: clockSize,
  },
  wave: {
    width: canvasWidth,
    height: waveHeight,
    borderRadius: radius.small,
  },
  slider: {
    width: 260,
  },
  shader: {
    width: shaderWidth,
    height: shaderHeight,
    borderRadius: radius.small,
  },
});
