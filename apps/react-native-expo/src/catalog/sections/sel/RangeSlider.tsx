import React, { useState } from 'react';
import { LayoutChangeEvent, StyleSheet, View } from 'react-native';
import { GestureDetector, usePanGesture } from 'react-native-gesture-handler';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
} from 'react-native-reanimated';
import { scheduleOnRN } from 'react-native-worklets';
import { useColors } from '../../../settings/Settings';

// A slider with two thumbs, which React Native does not have: two pan gestures of
// react-native-gesture-handler move shared values of Reanimated, so the thumbs follow the finger
// on the UI thread. Only the rounded values cross to JavaScript, for the readout.
// Catalog row SEL-05; the shop's price filter can use it too.

const thumbSize = 28;

export type Range = { low: number; high: number };

export function RangeSlider({
  testID,
  min,
  max,
  step,
  initial,
  onChange,
  accessibilityLabel,
}: {
  testID: string;
  min: number;
  max: number;
  step: number;
  initial: Range;
  onChange: (range: Range) => void;
  accessibilityLabel: string;
}) {
  const colors = useColors();
  const width = useSharedValue(0);
  const low = useSharedValue(initial.low);
  const high = useSharedValue(initial.high);
  const lowAtStart = useSharedValue(initial.low);
  const highAtStart = useSharedValue(initial.high);
  const [shown, setShown] = useState(initial);

  const report = (range: Range) => {
    setShown(range);
    onChange(range);
  };

  /** The value under a drag: the value at its start, moved, snapped to a step and kept in bounds. */
  const dragged = (start: number, dx: number, lower: number, upper: number) => {
    'worklet';
    const span = max - min;
    const raw = width.value > 0 ? start + (dx / width.value) * span : start;
    const snapped = min + Math.round((raw - min) / step) * step;
    return Math.min(upper, Math.max(lower, snapped));
  };

  const lowPan = usePanGesture({
    hitSlop: 12,
    onBegin: () => {
      'worklet';
      lowAtStart.value = low.value;
    },
    onUpdate: event => {
      'worklet';
      const next = dragged(
        lowAtStart.value,
        event.translationX,
        min,
        high.value - step,
      );
      if (next !== low.value) {
        low.value = next;
        scheduleOnRN(report, { low: next, high: high.value });
      }
    },
  });

  const highPan = usePanGesture({
    hitSlop: 12,
    onBegin: () => {
      'worklet';
      highAtStart.value = high.value;
    },
    onUpdate: event => {
      'worklet';
      const next = dragged(
        highAtStart.value,
        event.translationX,
        low.value + step,
        max,
      );
      if (next !== high.value) {
        high.value = next;
        scheduleOnRN(report, { low: low.value, high: next });
      }
    },
  });

  const position = (value: number) => {
    'worklet';
    return ((value - min) / (max - min)) * width.value;
  };

  const lowStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: position(low.value) - thumbSize / 2 }],
  }));
  const highStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: position(high.value) - thumbSize / 2 }],
  }));
  const activeStyle = useAnimatedStyle(() => ({
    left: position(low.value),
    width: position(high.value) - position(low.value),
  }));

  const onLayout = (event: LayoutChangeEvent) => {
    width.value = event.nativeEvent.layout.width;
  };

  return (
    <View testID={testID} style={styles.frame}>
      <View
        style={styles.track}
        onLayout={onLayout}
        accessibilityLabel={`${accessibilityLabel}: ${shown.low} to ${shown.high}`}
      >
        <View
          style={[styles.rail, { backgroundColor: colors.outlineVariant }]}
        />
        <Animated.View
          style={[
            styles.rail,
            styles.active,
            { backgroundColor: colors.primary },
            activeStyle,
          ]}
        />
        <GestureDetector gesture={lowPan}>
          <Animated.View
            testID={`${testID}-low`}
            accessibilityRole="adjustable"
            accessibilityLabel={`${accessibilityLabel}, lowest`}
            accessibilityValue={{ min, max, now: shown.low }}
            style={[
              styles.thumb,
              {
                backgroundColor: colors.primary,
                borderColor: colors.background,
              },
              lowStyle,
            ]}
          />
        </GestureDetector>
        <GestureDetector gesture={highPan}>
          <Animated.View
            testID={`${testID}-high`}
            accessibilityRole="adjustable"
            accessibilityLabel={`${accessibilityLabel}, highest`}
            accessibilityValue={{ min, max, now: shown.high }}
            style={[
              styles.thumb,
              {
                backgroundColor: colors.primary,
                borderColor: colors.background,
              },
              highStyle,
            ]}
          />
        </GestureDetector>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  frame: {
    alignSelf: 'stretch',
    paddingHorizontal: thumbSize / 2,
    // The thumbs are placed by physical offsets, so the slider keeps its direction in a
    // right-to-left layout, as a price range does.
    direction: 'ltr',
  },
  track: {
    height: 44,
    justifyContent: 'center',
  },
  rail: {
    position: 'absolute',
    left: 0,
    right: 0,
    height: 4,
    borderRadius: 2,
  },
  active: {
    right: undefined,
  },
  thumb: {
    position: 'absolute',
    left: 0,
    width: thumbSize,
    height: thumbSize,
    borderRadius: thumbSize / 2,
    borderWidth: 3,
    boxShadow: '0px 1px 3px rgba(0, 0, 0, 0.3)',
  },
});
