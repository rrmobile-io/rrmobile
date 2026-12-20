import React, { useEffect, useRef, useState } from 'react';
import {
  AccessibilityInfo,
  Animated as CoreAnimated,
  Easing as CoreEasing,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { GestureDetector, usePanGesture } from 'react-native-gesture-handler';
import Animated, {
  cancelAnimation,
  Easing,
  Keyframe,
  ReduceMotion,
  useAnimatedStyle,
  useReducedMotion,
  useSharedValue,
  withRepeat,
  withSequence,
  withSpring,
  withTiming,
} from 'react-native-reanimated';
import { scheduleOnRN } from 'react-native-worklets';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { DemoButton, RunSwitch, Tile } from '../gfx/parts';
import { sharedPhotos, sharedTag } from './sharedPhotos';

// Rows ANI-06, ANI-07, ANI-09, ANI-10, ANI-51 and ANI-R01: animations that run by themselves,
// follow a finger, move between screens, or that the app puts together itself.

// MARK: - ANI-06

export function RunningAnimations() {
  const colors = useColors();
  const [running, setRunning] = useState(false);
  const pulse = useRef(new CoreAnimated.Value(1)).current;
  const turn = useSharedValue(0);

  useEffect(() => {
    if (!running) {
      return;
    }
    const loop = CoreAnimated.loop(
      CoreAnimated.sequence([
        CoreAnimated.timing(pulse, {
          toValue: 1.5,
          duration: 600,
          useNativeDriver: true,
        }),
        CoreAnimated.timing(pulse, {
          toValue: 1,
          duration: 600,
          useNativeDriver: true,
        }),
      ]),
    );
    loop.start();
    turn.value = withRepeat(
      withTiming(360, { duration: 1500, easing: Easing.linear }),
      -1,
    );
    return () => {
      loop.stop();
      pulse.setValue(1);
      cancelAnimation(turn);
      turn.value = 0;
    };
  }, [running, pulse, turn]);

  const turning = useAnimatedStyle(() => ({
    transform: [{ rotate: `${turn.value}deg` }],
  }));

  return (
    <Element
      id="ANI-06"
      title="Animations that run by themselves"
      note="Nobody taps anything, and no state of the app changes while these run."
    >
      <RunSwitch
        label="Run"
        value={running}
        onValueChange={setRunning}
        testID="ANI-06-running"
      />
      <SampleRow>
        <Tile label="Animated.loop: a pulse" width={120}>
          <CoreAnimated.View
            testID="ANI-06-pulse"
            style={[
              styles.pulse,
              { backgroundColor: colors.accent, transform: [{ scale: pulse }] },
            ]}
          />
        </Tile>
        <Tile label="withRepeat: a turn" width={120}>
          <Animated.View testID="ANI-06-turn" style={turning}>
            <Ionicons name="sync" size={36} color={colors.onSurface} />
          </Animated.View>
        </Tile>
      </SampleRow>
    </Element>
  );
}

// MARK: - ANI-07

export function SharedTransitions() {
  const colors = useColors();
  const navigation = useNavigation();
  return (
    <Element
      id="ANI-07"
      title="SharedTransitionLayout"
      note="Tap a photo. Reanimated's sharedTransitionTag moves it from this list to the next screen of the native stack; the two photos are two views."
    >
      <SampleRow>
        {sharedPhotos.map(photo => (
          <Pressable
            key={photo.id}
            testID={`${photo.id}-open`}
            accessibilityRole="button"
            accessibilityLabel={photo.name}
            onPress={() => navigation.navigate('CatalogDemo', { id: photo.id })}
          >
            <Animated.Image
              testID={`${photo.id}-thumb`}
              source={{ uri: productImage(photo.product) }}
              sharedTransitionTag={sharedTag(photo.id)}
              style={[
                styles.thumb,
                { backgroundColor: colors.surfaceContainerHigh },
              ]}
            />
          </Pressable>
        ))}
      </SampleRow>
    </Element>
  );
}

// MARK: - ANI-09

export function DraggedCard() {
  const colors = useColors();
  const [releases, setReleases] = useState(0);
  const x = useSharedValue(0);
  const y = useSharedValue(0);
  const countRelease = () => setReleases(value => value + 1);

  const pan = usePanGesture({
    // Sideways first, so the page still scrolls when the finger moves up or down.
    activeOffsetX: [-10, 10],
    failOffsetY: [-12, 12],
    onUpdate: event => {
      x.value = event.translationX;
      y.value = event.translationY * 0.3;
    },
    onDeactivate: () => {
      x.value = withSpring(0, { damping: 12 });
      y.value = withSpring(0, { damping: 12 });
      scheduleOnRN(countRelease);
    },
  });

  const style = useAnimatedStyle(() => ({
    transform: [
      { translateX: x.value },
      { translateY: y.value },
      { rotate: `${x.value / 20}deg` },
    ],
  }));

  return (
    <Element
      id="ANI-09"
      title="Gesture-driven animation"
      note="Drag the card sideways and let go. It follows the finger on the UI thread, then a spring brings it back."
    >
      <View style={styles.dragArea}>
        <GestureDetector gesture={pan}>
          <Animated.View
            testID="ANI-09-card"
            style={[
              styles.dragCard,
              { backgroundColor: colors.inverseSurface },
              style,
            ]}
          >
            <Text style={[type.titleSmall, { color: colors.inverseOnSurface }]}>
              Drag me
            </Text>
          </Animated.View>
        </GestureDetector>
      </View>
      <Readout testID="ANI-09-releases">{`Let go: ${releases}`}</Readout>
    </Element>
  );
}

// MARK: - ANI-10

function MovingDot({
  label,
  moved,
  reduceMotion,
  testID,
}: {
  label: string;
  moved: boolean;
  reduceMotion: ReduceMotion;
  testID: string;
}) {
  const colors = useColors();
  const x = useSharedValue(0);
  useEffect(() => {
    x.value = withTiming(moved ? 200 : 0, { duration: 900, reduceMotion });
  }, [moved, reduceMotion, x]);
  const style = useAnimatedStyle(() => ({
    transform: [{ translateX: x.value }],
  }));
  return (
    <View style={styles.track}>
      <Text
        style={[
          monospace,
          styles.trackLabel,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {label}
      </Text>
      <Animated.View
        testID={testID}
        style={[styles.dot, { backgroundColor: colors.accent }, style]}
      />
    </View>
  );
}

export function ReducedMotion() {
  const [system, setSystem] = useState<boolean | null>(null);
  const reanimated = useReducedMotion();
  const [moved, setMoved] = useState(false);

  useEffect(() => {
    AccessibilityInfo.isReduceMotionEnabled().then(setSystem);
    const subscription = AccessibilityInfo.addEventListener(
      'reduceMotionChanged',
      setSystem,
    );
    return () => subscription.remove();
  }, []);

  return (
    <Element
      id="ANI-10"
      title="Animations turned off"
      note="Turn on Reduce Motion (iOS) or Remove animations (Android) in the system settings, and the first dot jumps."
    >
      <Readout testID="ANI-10-system">
        {`AccessibilityInfo.isReduceMotionEnabled: ${
          system === null ? 'asking' : system
        }`}
      </Readout>
      <Readout testID="ANI-10-reanimated">{`useReducedMotion: ${reanimated}`}</Readout>
      <Caption>withTiming with reduceMotion System, then Never</Caption>
      <MovingDot
        label="follows the setting"
        moved={moved}
        reduceMotion={ReduceMotion.System}
        testID="ANI-10-follows"
      />
      <MovingDot
        label="ignores it"
        moved={moved}
        reduceMotion={ReduceMotion.Never}
        testID="ANI-10-ignores"
      />
      <DemoButton
        title="Move"
        testID="ANI-10-move"
        onPress={() => setMoved(value => !value)}
      />
    </Element>
  );
}

// MARK: - ANI-51

// A curve of the row's own: it goes past its end and comes back.
const overshoot = Easing.bezier(0.68, -0.6, 0.32, 1.6);

// A layout animation of the row's own: the chip drops in, turns and settles.
const dropIn = new Keyframe({
  0: { opacity: 0, transform: [{ translateY: -40 }, { rotate: '-20deg' }] },
  60: {
    opacity: 1,
    transform: [{ translateY: 8 }, { rotate: '8deg' }],
    easing: Easing.out(Easing.quad),
  },
  100: { opacity: 1, transform: [{ translateY: 0 }, { rotate: '0deg' }] },
}).duration(700);

const fadeAway = new Keyframe({
  0: { opacity: 1, transform: [{ scale: 1 }] },
  100: { opacity: 0, transform: [{ scale: 0.4 }] },
}).duration(300);

const staggerCount = 5;

export function OwnAnimations() {
  const colors = useColors();
  const curve = useSharedValue(0);
  const sequence = useSharedValue(0);
  const rises = useRef(
    Array.from({ length: staggerCount }, () => new CoreAnimated.Value(0)),
  ).current;
  const [chip, setChip] = useState(true);

  const play = () => {
    curve.value = 0;
    curve.value = withTiming(200, { duration: 1000, easing: overshoot });
    sequence.value = withSequence(
      withTiming(1, { duration: 300 }),
      withTiming(2, { duration: 300 }),
      withTiming(3, { duration: 300 }),
      withTiming(0, { duration: 400 }),
    );
    rises.forEach(value => value.setValue(0));
    CoreAnimated.stagger(
      120,
      rises.map(value =>
        CoreAnimated.timing(value, {
          toValue: 1,
          duration: 400,
          easing: CoreEasing.out(CoreEasing.back(2)),
          useNativeDriver: true,
        }),
      ),
    ).start();
  };

  const curveStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: curve.value }],
  }));
  const sequenceStyle = useAnimatedStyle(() => {
    const step = sequence.value;
    return {
      transform: [
        { translateX: Math.min(step, 1) * 120 },
        { translateY: Math.max(0, Math.min(step - 1, 1)) * -24 },
        { rotate: `${Math.max(0, Math.min(step - 2, 1)) * 90}deg` },
      ],
    };
  });

  return (
    <Element
      id="ANI-51"
      title="Animations the app makes"
      note="Reanimated and Animated know how to move a number. The curve, the steps and the timing of each are the app's own."
    >
      <DemoButton title="Play" testID="ANI-51-play" onPress={play} />
      <Caption>
        Easing.bezier(0.68, -0.6, 0.32, 1.6): past the end and back
      </Caption>
      <View style={styles.track}>
        <Animated.View
          testID="ANI-51-curve"
          style={[styles.dot, { backgroundColor: colors.accent }, curveStyle]}
        />
      </View>
      <Caption>
        withSequence: across, up, then a quarter turn, then home
      </Caption>
      <View style={styles.sequenceStage}>
        <Animated.View
          testID="ANI-51-sequence"
          style={[styles.small, styles.blue, sequenceStyle]}
        />
      </View>
      <Caption>Animated.stagger: five boxes rise one after another</Caption>
      <View testID="ANI-51-stagger" style={styles.staggerRow}>
        {rises.map((value, index) => (
          <CoreAnimated.View
            key={index}
            style={[
              styles.small,
              {
                backgroundColor: colors.primary,
                transform: [
                  {
                    translateY: value.interpolate({
                      inputRange: [0, 1],
                      outputRange: [0, -20],
                    }),
                  },
                ],
              },
            ]}
          />
        ))}
      </View>
      <Caption>A Keyframe of the row's own, for entering and exiting</Caption>
      <View style={styles.chipStage}>
        {chip ? (
          <Animated.View
            testID="ANI-51-keyframe"
            entering={dropIn}
            exiting={fadeAway}
            style={[styles.chip, { backgroundColor: colors.accentContainer }]}
          >
            <Text
              style={[type.labelLarge, { color: colors.onAccentContainer }]}
            >
              New in
            </Text>
          </Animated.View>
        ) : null}
      </View>
      <DemoButton
        title={chip ? 'Take the chip away' : 'Bring the chip back'}
        testID="ANI-51-toggle"
        onPress={() => setChip(value => !value)}
      />
    </Element>
  );
}

// MARK: - ANI-R01

// Keeps the JavaScript thread busy, so the box that JavaScript moves stops while it is.
function blockJavaScript(milliseconds: number) {
  const end = Date.now() + milliseconds;
  while (Date.now() < end) {
    // Busy on purpose.
  }
}

export function NativeDriver() {
  const colors = useColors();
  const native = useRef(new CoreAnimated.Value(0)).current;
  const javascript = useRef(new CoreAnimated.Value(0)).current;
  const [runs, setRuns] = useState(0);

  const run = (busy: boolean) => {
    native.setValue(0);
    javascript.setValue(0);
    const config = { toValue: 200, duration: 1600, easing: CoreEasing.linear };
    CoreAnimated.timing(native, { ...config, useNativeDriver: true }).start();
    CoreAnimated.timing(javascript, {
      ...config,
      useNativeDriver: false,
    }).start();
    setRuns(value => value + 1);
    if (busy) {
      setTimeout(() => blockJavaScript(800), 300);
    }
  };

  return (
    <Element
      id="ANI-R01"
      title="Animated with and without the native driver"
      note="The same timing twice. With the native driver, the native side moves the box on its own. Without it, JavaScript sets the position on every frame, and the box stops whenever JavaScript is busy."
    >
      <View style={styles.track}>
        <Text
          style={[
            monospace,
            styles.trackLabel,
            { color: colors.onSurfaceVariant },
          ]}
        >
          useNativeDriver: true
        </Text>
        <CoreAnimated.View
          testID="ANI-R01-native"
          style={[
            styles.dot,
            {
              backgroundColor: colors.accent,
              transform: [{ translateX: native }],
            },
          ]}
        />
      </View>
      <View style={styles.track}>
        <Text
          style={[
            monospace,
            styles.trackLabel,
            { color: colors.onSurfaceVariant },
          ]}
        >
          useNativeDriver: false
        </Text>
        <CoreAnimated.View
          testID="ANI-R01-js"
          style={[
            styles.dot,
            styles.blue,
            { transform: [{ translateX: javascript }] },
          ]}
        />
      </View>
      <SampleRow>
        <DemoButton
          title="Run"
          testID="ANI-R01-run"
          onPress={() => run(false)}
        />
        <DemoButton
          title="Run with JavaScript busy"
          testID="ANI-R01-busy"
          onPress={() => run(true)}
        />
      </SampleRow>
      <Readout testID="ANI-R01-runs">{`Runs: ${runs}`}</Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  pulse: {
    width: 28,
    height: 28,
    borderRadius: 14,
  },
  thumb: {
    width: 88,
    height: 88,
    borderRadius: radius.medium,
  },
  dragArea: {
    width: 280,
    height: 120,
    alignItems: 'center',
    justifyContent: 'center',
  },
  dragCard: {
    width: 160,
    height: 88,
    borderRadius: radius.medium,
    alignItems: 'center',
    justifyContent: 'center',
  },
  track: {
    width: 240,
    height: 32,
    justifyContent: 'center',
  },
  trackLabel: {
    position: 'absolute',
    left: 0,
    top: 0,
    fontSize: 11,
  },
  dot: {
    width: 16,
    height: 16,
    borderRadius: 8,
    marginTop: 12,
  },
  blue: {
    backgroundColor: '#2F6FEB',
  },
  sequenceStage: {
    width: 240,
    height: 56,
    justifyContent: 'flex-end',
  },
  small: {
    width: 24,
    height: 24,
    borderRadius: radius.extraSmall,
  },
  staggerRow: {
    flexDirection: 'row',
    gap: 12,
    paddingTop: 24,
  },
  chipStage: {
    height: 48,
    justifyContent: 'center',
  },
  chip: {
    paddingHorizontal: 14,
    paddingVertical: 8,
    borderRadius: radius.extraLarge,
  },
});
