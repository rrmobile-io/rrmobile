import React, { useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator,
  Animated,
  Easing,
  LayoutChangeEvent,
  Platform,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import Slider from '@react-native-community/slider';
import LinearGradient from 'react-native-linear-gradient';
import Svg, { Circle } from 'react-native-svg';
import type { BuiltSection } from '../sections';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  Caption,
  Element,
  Readout,
  SampleRow,
  SectionPage,
} from '../components/Element';
import { SwitchLine } from './srf/parts';

// The PRG section of the catalog: progress and loading. React Native has a spinner and no
// progress bar, so the bars here are the app's own, as most apps draw them. Everything that
// moves without end waits for its row's switch.

/** Runs an animated value from 0 to 1 again and again while `running` is true. */
function useLoop(running: boolean, duration: number) {
  const progress = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    if (!running) {
      progress.setValue(0);
      return;
    }
    const loop = Animated.loop(
      Animated.timing(progress, {
        toValue: 1,
        duration,
        easing: Easing.linear,
        useNativeDriver: true,
      }),
    );
    loop.start();
    return () => loop.stop();
  }, [running, duration, progress]);
  return progress;
}

// MARK: PRG-01

function LinearIndicators() {
  const colors = useColors();
  const [value, setValue] = useState(0.4);
  const [running, setRunning] = useState(false);
  const [trackWidth, setTrackWidth] = useState(0);
  const progress = useLoop(running, 1400);
  const runnerWidth = trackWidth * 0.3;
  const translateX = progress.interpolate({
    inputRange: [0, 1],
    outputRange: [-runnerWidth, trackWidth],
  });
  const track = [
    styles.track,
    { backgroundColor: colors.surfaceContainerHighest },
  ];
  return (
    <Element
      id="PRG-01"
      title="LinearProgressIndicator"
      note="React Native has no progress bar. This one is a View in a View, its width set from the value, with the role progressbar."
    >
      <Caption>With a value, set by the slider</Caption>
      <View
        testID="PRG-01-bar"
        accessibilityRole="progressbar"
        accessibilityValue={{ min: 0, max: 100, now: Math.round(value * 100) }}
        style={track}
      >
        <View
          style={[
            styles.fill,
            { width: `${value * 100}%`, backgroundColor: colors.primary },
          ]}
        />
      </View>
      <Slider
        testID="PRG-01-slider"
        style={styles.slider}
        value={value}
        onValueChange={setValue}
        minimumTrackTintColor={colors.primary}
      />
      <Readout testID="PRG-01-value">{`value: ${Math.round(
        value * 100,
      )}%`}</Readout>
      <Caption>Tinted with the accent, 8 points thick</Caption>
      <View testID="PRG-01-tinted" style={[track, styles.thick]}>
        <View
          style={[
            styles.fill,
            { width: `${value * 100}%`, backgroundColor: colors.accent },
          ]}
        />
      </View>
      <Caption>With no value: a part that runs from end to end</Caption>
      <SwitchLine
        testID="PRG-01-run"
        label="Run"
        value={running}
        onValueChange={setRunning}
      />
      <View
        testID="PRG-01-indeterminate"
        accessibilityRole="progressbar"
        onLayout={(event: LayoutChangeEvent) =>
          setTrackWidth(event.nativeEvent.layout.width)
        }
        style={[track, styles.clip]}
      >
        {running ? (
          <Animated.View
            style={[
              styles.runner,
              {
                width: runnerWidth,
                backgroundColor: colors.accent,
                transform: [{ translateX }],
              },
            ]}
          />
        ) : null}
      </View>
    </Element>
  );
}

// MARK: PRG-02

function Spinners() {
  const colors = useColors();
  const [running, setRunning] = useState(false);
  return (
    <Element
      id="PRG-02"
      title="CircularProgressIndicator"
      note="ActivityIndicator. A number for its size works on Android only; iOS draws it at its small size."
    >
      <SwitchLine
        testID="PRG-02-run"
        label="Spin"
        value={running}
        onValueChange={setRunning}
      />
      <Caption>size: small, large and 48</Caption>
      <SampleRow>
        <ActivityIndicator
          testID="PRG-02-small"
          size="small"
          animating={running}
          hidesWhenStopped={false}
        />
        <ActivityIndicator
          testID="PRG-02-large"
          size="large"
          animating={running}
          hidesWhenStopped={false}
        />
        <ActivityIndicator
          testID="PRG-02-number"
          size={48}
          animating={running}
          hidesWhenStopped={false}
        />
      </SampleRow>
      <Caption>color: the theme's ink and the accent</Caption>
      <SampleRow>
        <ActivityIndicator
          testID="PRG-02-ink"
          size="large"
          color={colors.onSurface}
          animating={running}
          hidesWhenStopped={false}
        />
        <ActivityIndicator
          testID="PRG-02-accent"
          size="large"
          color={colors.accent}
          animating={running}
          hidesWhenStopped={false}
        />
      </SampleRow>
      <Caption>When it stops: hidesWhenStopped false, then true</Caption>
      <SampleRow>
        <View style={styles.labeled}>
          <ActivityIndicator
            testID="PRG-02-stays"
            color={colors.onSurface}
            animating={running}
            hidesWhenStopped={false}
          />
          <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
            stays
          </Text>
        </View>
        <View style={styles.labeled}>
          <ActivityIndicator
            testID="PRG-02-hides"
            color={colors.onSurface}
            animating={running}
            hidesWhenStopped
          />
          <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
            hides
          </Text>
        </View>
      </SampleRow>
      <Readout testID="PRG-02-state">
        {`animating: ${running ? 'true' : 'false'} on ${Platform.OS}`}
      </Readout>
    </Element>
  );
}

// MARK: PRG-51

const ringSize = 120;
const ringStroke = 12;
const ringRadius = (ringSize - ringStroke) / 2;
const ringLength = 2 * Math.PI * ringRadius;

function Gauges() {
  const colors = useColors();
  const [value, setValue] = useState(0.65);
  return (
    <Element
      id="PRG-51"
      title="Gauge"
      note="A ring drawn with react-native-svg: a circle whose stroke is one dash as long as the value, set with strokeDasharray and strokeDashoffset."
    >
      <View testID="PRG-51-ring" style={styles.ring}>
        <Svg width={ringSize} height={ringSize}>
          <Circle
            cx={ringSize / 2}
            cy={ringSize / 2}
            r={ringRadius}
            stroke={colors.surfaceContainerHighest}
            strokeWidth={ringStroke}
            fill="none"
          />
          <Circle
            cx={ringSize / 2}
            cy={ringSize / 2}
            r={ringRadius}
            stroke={colors.accent}
            strokeWidth={ringStroke}
            strokeLinecap="round"
            strokeDasharray={`${ringLength} ${ringLength}`}
            strokeDashoffset={ringLength * (1 - value)}
            fill="none"
            // The dash starts at the top and runs clockwise.
            transform={`rotate(-90 ${ringSize / 2} ${ringSize / 2})`}
          />
        </Svg>
        <View style={styles.ringLabel}>
          <Text style={[type.titleLarge, { color: colors.onSurface }]}>
            {`${Math.round(value * 100)}%`}
          </Text>
        </View>
      </View>
      <Slider
        testID="PRG-51-slider"
        style={styles.slider}
        value={value}
        onValueChange={setValue}
        minimumTrackTintColor={colors.primary}
      />
      <Readout testID="PRG-51-value">
        {`strokeDashoffset: ${Math.round(
          ringLength * (1 - value),
        )} of ${Math.round(ringLength)}`}
      </Readout>
    </Element>
  );
}

// MARK: PRG-R01

function Shimmer() {
  const colors = useColors();
  const [running, setRunning] = useState(false);
  const [width, setWidth] = useState(0);
  const progress = useLoop(running, 1200);
  const translateX = progress.interpolate({
    inputRange: [0, 1],
    outputRange: [-width, width],
  });
  const block = { backgroundColor: colors.surfaceContainerHighest };
  return (
    <Element
      id="PRG-R01"
      title="A loading shimmer"
      note="Gray blocks in the place of content that is loading, with a light band that sweeps across them: a LinearGradient moved by Animated."
    >
      <SwitchLine
        testID="PRG-R01-run"
        label="Shimmer"
        value={running}
        onValueChange={setRunning}
      />
      <View
        testID="PRG-R01-blocks"
        onLayout={(event: LayoutChangeEvent) =>
          setWidth(event.nativeEvent.layout.width)
        }
        style={styles.shimmerHost}
      >
        <View style={styles.shimmerRow}>
          <View style={[styles.shimmerPhoto, block]} />
          <View style={styles.shimmerLines}>
            <View style={[styles.shimmerLine, styles.w80, block]} />
            <View style={[styles.shimmerLine, styles.w50, block]} />
            <View style={[styles.shimmerLine, styles.w30, block]} />
          </View>
        </View>
        <View style={[styles.shimmerLine, styles.w100, block]} />
        <View style={[styles.shimmerLine, styles.w80, block]} />
        {running ? (
          <Animated.View
            testID="PRG-R01-band"
            pointerEvents="none"
            style={[StyleSheet.absoluteFill, { transform: [{ translateX }] }]}
          >
            <LinearGradient
              start={{ x: 0, y: 0.5 }}
              end={{ x: 1, y: 0.5 }}
              colors={[
                'rgba(255, 255, 255, 0)',
                'rgba(255, 255, 255, 0.55)',
                'rgba(255, 255, 255, 0)',
              ]}
              style={StyleSheet.absoluteFill}
            />
          </Animated.View>
        ) : null}
      </View>
    </Element>
  );
}

function ProgressSection() {
  return (
    <SectionPage testID="PRG">
      <LinearIndicators />
      <Spinners />
      <Gauges />
      <Shimmer />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: ProgressSection,
  rows: 4,
};

const styles = StyleSheet.create({
  track: {
    alignSelf: 'stretch',
    height: 4,
    borderRadius: 2,
    overflow: 'hidden',
  },
  thick: {
    height: 8,
    borderRadius: 4,
  },
  clip: {
    overflow: 'hidden',
  },
  fill: {
    height: '100%',
    borderRadius: 2,
  },
  runner: {
    height: '100%',
    borderRadius: 2,
  },
  slider: {
    alignSelf: 'stretch',
  },
  labeled: {
    alignItems: 'center',
    gap: 4,
    minWidth: 48,
  },
  ring: {
    width: ringSize,
    height: ringSize,
  },
  ringLabel: {
    ...StyleSheet.absoluteFill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  shimmerHost: {
    alignSelf: 'stretch',
    gap: 10,
    padding: 12,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  shimmerRow: {
    flexDirection: 'row',
    gap: 12,
  },
  shimmerPhoto: {
    width: 64,
    height: 64,
    borderRadius: radius.small,
  },
  shimmerLines: {
    flex: 1,
    gap: 8,
    justifyContent: 'center',
  },
  shimmerLine: {
    height: 12,
    borderRadius: 6,
  },
  w30: {
    width: '30%',
  },
  w50: {
    width: '50%',
  },
  w80: {
    width: '80%',
  },
  w100: {
    width: '100%',
  },
});
