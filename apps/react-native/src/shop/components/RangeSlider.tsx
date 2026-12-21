import React, { useEffect, useState } from 'react';
import { LayoutChangeEvent, StyleSheet, View } from 'react-native';
import { GestureDetector, usePanGesture } from 'react-native-gesture-handler';
import Animated, {
  SharedValue,
  useAnimatedStyle,
  useSharedValue,
} from 'react-native-reanimated';
import { scheduleOnRN } from 'react-native-worklets';
import { useColors } from '../../settings/Settings';

const thumb = 28;

type Props = {
  low: number;
  high: number;
  min: number;
  max: number;
  step: number;
  onChange: (low: number, high: number) => void;
  /** Reads a value aloud, such as "$120". */
  valueLabel: (value: number) => string;
  testID: string;
};

/**
 * A slider with two thumbs, for a lowest and a highest price (catalog row SEL-05). React
 * Native has no such slider, so this one is made of views: each thumb is dragged with a pan
 * gesture from react-native-gesture-handler, and moved on the UI thread with Reanimated. The
 * values go back to React only when they change by a step.
 */
export function RangeSlider({
  low,
  high,
  min,
  max,
  step,
  onChange,
  valueLabel,
  testID,
}: Props) {
  const colors = useColors();
  const [width, setWidth] = useState(0);
  const track = useSharedValue(1);
  const lowValue = useSharedValue(low);
  const highValue = useSharedValue(high);

  // A reset from outside, such as the sheet's Reset button, moves the thumbs.
  useEffect(() => {
    lowValue.value = low;
    highValue.value = high;
  }, [low, high, lowValue, highValue]);

  const onLayout = (event: LayoutChangeEvent) => {
    const measured = event.nativeEvent.layout.width;
    setWidth(measured);
    track.value = Math.max(measured - thumb, 1);
  };

  const report = (nextLow: number, nextHigh: number) =>
    onChange(nextLow, nextHigh);

  const position = (value: number, length: number) => {
    'worklet';
    return ((value - min) / (max - min)) * length;
  };

  const lowGesture = useThumbGesture(lowValue, highValue, true, track, {
    min,
    max,
    step,
    report,
  });
  const highGesture = useThumbGesture(highValue, lowValue, false, track, {
    min,
    max,
    step,
    report,
  });

  const fillStyle = useAnimatedStyle(() => {
    const start = position(lowValue.value, track.value);
    const end = position(highValue.value, track.value);
    return { left: start + thumb / 2, width: Math.max(end - start, 0) };
  });
  const lowStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: position(lowValue.value, track.value) }],
  }));
  const highStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: position(highValue.value, track.value) }],
  }));

  const adjust = (which: 'low' | 'high', direction: 1 | -1) => {
    if (which === 'low') {
      onChange(Math.min(Math.max(low + direction * step, min), high), high);
    } else {
      onChange(low, Math.max(Math.min(high + direction * step, max), low));
    }
  };

  const thumbView = (
    which: 'low' | 'high',
    style: ReturnType<typeof useAnimatedStyle>,
  ) => (
    <Animated.View
      testID={`${testID}-${which}`}
      accessible
      accessibilityRole="adjustable"
      accessibilityLabel={which === 'low' ? 'Lowest' : 'Highest'}
      accessibilityValue={{ text: valueLabel(which === 'low' ? low : high) }}
      accessibilityActions={[{ name: 'increment' }, { name: 'decrement' }]}
      onAccessibilityAction={event =>
        adjust(which, event.nativeEvent.actionName === 'increment' ? 1 : -1)
      }
      style={[styles.thumbTouch, style]}
    >
      <View
        style={[
          styles.thumb,
          { backgroundColor: colors.background, borderColor: colors.primary },
        ]}
      />
    </Animated.View>
  );

  return (
    <View testID={testID} style={styles.slider} onLayout={onLayout}>
      <View style={[styles.rail, { backgroundColor: colors.outlineVariant }]} />
      {width > 0 ? (
        <>
          <Animated.View
            style={[
              styles.fill,
              { backgroundColor: colors.primary },
              fillStyle,
            ]}
          />
          <GestureDetector gesture={lowGesture}>
            {thumbView('low', lowStyle)}
          </GestureDetector>
          <GestureDetector gesture={highGesture}>
            {thumbView('high', highStyle)}
          </GestureDetector>
        </>
      ) : null}
    </View>
  );
}

/** The drag of one thumb. It cannot pass the other thumb, and snaps to the step. */
function useThumbGesture(
  value: SharedValue<number>,
  other: SharedValue<number>,
  isLow: boolean,
  track: SharedValue<number>,
  options: {
    min: number;
    max: number;
    step: number;
    report: (low: number, high: number) => void;
  },
) {
  const { min, max, step, report } = options;
  const start = useSharedValue(0);
  return usePanGesture({
    minDistance: 0,
    onBegin: () => {
      'worklet';
      start.value = ((value.value - min) / (max - min)) * track.value;
    },
    onUpdate: event => {
      'worklet';
      const x = Math.min(
        Math.max(start.value + event.translationX, 0),
        track.value,
      );
      const raw = min + (x / track.value) * (max - min);
      let next = Math.round(raw / step) * step;
      next = isLow ? Math.min(next, other.value) : Math.max(next, other.value);
      if (next !== value.value) {
        value.value = next;
        if (isLow) {
          scheduleOnRN(report, next, other.value);
        } else {
          scheduleOnRN(report, other.value, next);
        }
      }
    },
  });
}

const styles = StyleSheet.create({
  slider: {
    height: 44,
    justifyContent: 'center',
    // Laid out left to right in both directions, so a drag to the right always raises a value.
    direction: 'ltr',
  },
  rail: {
    position: 'absolute',
    left: thumb / 2,
    right: thumb / 2,
    height: 4,
    borderRadius: 2,
  },
  fill: {
    position: 'absolute',
    height: 4,
    borderRadius: 2,
  },
  thumbTouch: {
    position: 'absolute',
    left: 0,
    width: thumb,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  thumb: {
    width: thumb,
    height: thumb,
    borderRadius: thumb / 2,
    borderWidth: 2,
    boxShadow: '0 1px 2px rgba(0, 0, 0, 0.15)',
  },
});
