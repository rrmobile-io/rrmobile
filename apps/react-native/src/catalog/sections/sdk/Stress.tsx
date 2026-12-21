import React, { useEffect, useRef, useState } from 'react';
import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';
import { FlashList, FlashListRef } from '@shopify/flash-list';
import Animated, {
  cancelAnimation,
  Easing,
  interpolateColor,
  useAnimatedStyle,
  useSharedValue,
  withRepeat,
  withTiming,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useRecording } from '../../../sdk/Recording';
import { RRBlock } from '../../../sdk/Markers';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { SwitchLine } from '../srf/parts';

// The screen SDK-07 opens: everything on it moves until the switch is turned off. It starts
// off, as every endless motion in the catalog does, so the screen is still until asked.

/** A value that runs from 0 to 1 again and again while `running` is true, and rests at 0. */
function useRepeating(running: boolean, duration: number, reverse: boolean) {
  const value = useSharedValue(0);
  useEffect(() => {
    if (running) {
      value.value = withRepeat(
        withTiming(1, { duration, easing: Easing.linear }),
        -1,
        reverse,
      );
    } else {
      cancelAnimation(value);
      value.value = 0;
    }
  }, [running, duration, reverse, value]);
  return value;
}

/** A tile that turns, grows and changes color, each tile at its own pace. */
function StressTile({ index, running }: { index: number; running: boolean }) {
  const colors = useColors();
  const turn = useRepeating(running, 1400 + index * 90, false);
  const grow = useRepeating(running, 700 + index * 40, true);
  const mix = useRepeating(running, 1000 + index * 60, true);
  const from = colors.accentContainer;
  const style = useAnimatedStyle(() => ({
    transform: [
      { rotate: `${turn.value * 360}deg` },
      { scale: 0.9 + 0.2 * grow.value },
    ],
    backgroundColor: interpolateColor(mix.value, [0, 1], [from, '#2F6BFF']),
  }));
  return (
    <View style={styles.tileCell}>
      <Animated.View style={[styles.tile, style]} />
    </View>
  );
}

/** A bar that runs from end to end, again and again. */
function StressBar({ running }: { running: boolean }) {
  const colors = useColors();
  const phase = useRepeating(running, 1400, false);
  const width = useSharedValue(0);
  const style = useAnimatedStyle(() => ({
    width: width.value * 0.3,
    transform: [
      { translateX: phase.value * width.value * 1.3 - width.value * 0.3 },
    ],
  }));
  return (
    <View
      testID="SDK-07-progress"
      onLayout={event => {
        width.value = event.nativeEvent.layout.width;
      }}
      style={[styles.bar, { backgroundColor: colors.surfaceContainerHighest }]}
    >
      {running ? (
        <Animated.View
          style={[styles.barRunner, { backgroundColor: colors.accent }, style]}
        />
      ) : null}
    </View>
  );
}

const rowCount = 200;
const rows = Array.from({ length: rowCount }, (_, index) => index);

function price(cents: number): string {
  return `$${(cents / 100).toFixed(2)}`;
}

/** A list that scrolls by itself, four rows a second, down to its end and back up. */
function StressList({ running }: { running: boolean }) {
  const colors = useColors();
  const list = useRef<FlashListRef<number>>(null);
  const position = useRef({ row: 0, step: 1 });
  useEffect(() => {
    if (!running) {
      return;
    }
    const timer = setInterval(() => {
      const current = position.current;
      if (
        current.row + current.step < 0 ||
        current.row + current.step >= rowCount
      ) {
        current.step = -current.step;
      }
      current.row += current.step;
      list.current?.scrollToIndex({ index: current.row, animated: true });
    }, 250);
    return () => clearInterval(timer);
  }, [running]);
  return (
    <View
      testID="SDK-07-list"
      style={[styles.list, { backgroundColor: colors.surfaceContainerLow }]}
    >
      <FlashList
        ref={list}
        data={rows}
        keyExtractor={row => String(row)}
        renderItem={({ item }) => (
          <View style={styles.row}>
            <View
              style={[
                styles.dot,
                item % 2 === 0
                  ? { backgroundColor: colors.accent }
                  : styles.blue,
              ]}
            />
            <Text
              style={[
                type.bodyMedium,
                styles.fill,
                { color: colors.onSurface },
              ]}
            >
              {`Row ${item + 1}`}
            </Text>
            <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
              {price(1200 + item * 35)}
            </Text>
          </View>
        )}
      />
    </View>
  );
}

export function StressTestDemo() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const recording = useRecording();
  const [running, setRunning] = useState(false);
  return (
    <View
      testID="SDK-07-stress"
      style={[
        styles.page,
        {
          backgroundColor: colors.background,
          paddingBottom: 12 + insets.bottom,
        },
      ]}
    >
      <SwitchLine
        testID="SDK-07-run"
        label="Move everything"
        value={running}
        onValueChange={setRunning}
      />
      <RRBlock
        testID="SDK-07-rates"
        style={[styles.rates, { borderColor: colors.outline }]}
      >
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          {`${recording.eventCount} events`}
        </Text>
      </RRBlock>
      <StressBar running={running} />
      <View testID="SDK-07-tiles" style={styles.tiles}>
        {Array.from({ length: 8 }, (_, index) => (
          <StressTile key={index} index={index} running={running} />
        ))}
      </View>
      <View style={styles.spinnerLine}>
        <ActivityIndicator
          testID="SDK-07-spinner"
          animating={running}
          hidesWhenStopped={false}
          color={colors.onSurface}
        />
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          A spinner
        </Text>
      </View>
      <StressList running={running} />
    </View>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  page: {
    flex: 1,
    gap: 12,
    paddingTop: 12,
    paddingHorizontal: 24,
  },
  rates: {
    padding: 12,
    borderWidth: 1,
    borderStyle: 'dashed',
  },
  bar: {
    height: 4,
    borderRadius: 2,
    overflow: 'hidden',
    // The bar runs the same way in both layout directions, like the time it stands for.
    direction: 'ltr',
  },
  barRunner: {
    height: '100%',
    borderRadius: 2,
  },
  tiles: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    rowGap: 8,
  },
  tileCell: {
    width: '25%',
    height: 64,
    alignItems: 'center',
    justifyContent: 'center',
  },
  tile: {
    width: 56,
    height: 56,
    borderRadius: 12,
  },
  spinnerLine: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  list: {
    flex: 1,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    height: 44,
    paddingHorizontal: 16,
  },
  blue: {
    backgroundColor: '#2F6BFF',
  },
  dot: {
    width: 10,
    height: 10,
    borderRadius: 5,
  },
});
