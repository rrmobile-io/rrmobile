import React, { useRef, useState } from 'react';
import {
  GestureResponderEvent,
  NativeTouchEvent,
  PanResponder,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import {
  GestureDetector,
  useExclusiveGestures,
  usePanGesture,
  usePinchGesture,
  useRotationGesture,
  useSimultaneousGestures,
  useTapGesture,
} from 'react-native-gesture-handler';
import { Image } from 'expo-image';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withSpring,
  withTiming,
} from 'react-native-reanimated';
import Svg, { Path } from 'react-native-svg';
import { scheduleOnRN } from 'react-native-worklets';
import { Caption, Element, Readout } from '../../components/Element';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton } from '../gfx/parts';

// Rows GES-01 to GES-07: taps, presses, drags, pinches and fingers.

const padWidth = 280;

/** expo-image's view, made animatable so the photo of GES-06 can be moved, turned and scaled. */
const AnimatedImage = Animated.createAnimatedComponent(Image);

// MARK: - GES-01

export function Taps() {
  const colors = useColors();
  const [count, setCount] = useState(0);
  const [place, setPlace] = useState<{ x: number; y: number } | null>(null);
  return (
    <Element
      id="GES-01"
      title="Taps"
      note="A Pressable that counts taps, and the place of the last one, from nativeEvent.locationX and locationY."
    >
      <Pressable
        testID="GES-01-pad"
        accessibilityRole="button"
        accessibilityLabel="Tap area"
        onPress={event => {
          setCount(value => value + 1);
          setPlace({
            x: event.nativeEvent.locationX,
            y: event.nativeEvent.locationY,
          });
        }}
        style={({ pressed }) => [
          styles.pad,
          {
            backgroundColor: pressed
              ? colors.surfaceContainerHighest
              : colors.surfaceContainerHigh,
          },
        ]}
      >
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Tap anywhere here
        </Text>
        {place ? (
          <View
            pointerEvents="none"
            style={[
              styles.mark,
              {
                left: place.x - 8,
                top: place.y - 8,
                backgroundColor: colors.accent,
              },
            ]}
          />
        ) : null}
      </Pressable>
      <Readout testID="GES-01-count">{`Taps: ${count}`}</Readout>
      <Readout testID="GES-01-place">
        {place
          ? `Last tap at x ${Math.round(place.x)}, y ${Math.round(place.y)}`
          : 'No tap yet'}
      </Readout>
    </Element>
  );
}

// MARK: - GES-02

export function LongPressAndDoubleTap() {
  const colors = useColors();
  const [press, setPress] = useState('Not pressed');
  const [longPresses, setLongPresses] = useState(0);
  const [taps, setTaps] = useState({ single: 0, double: 0 });

  const double = useTapGesture({
    numberOfTaps: 2,
    runOnJS: true,
    onActivate: () =>
      setTaps(value => ({ ...value, double: value.double + 1 })),
  });
  const single = useTapGesture({
    runOnJS: true,
    onActivate: () =>
      setTaps(value => ({ ...value, single: value.single + 1 })),
  });
  // The double tap is tried first; a single tap counts only once the double tap has failed.
  const either = useExclusiveGestures(double, single);

  return (
    <Element
      id="GES-02"
      title="Long press, double tap"
      note="The long press tells the view while the finger is still down, so the view can show it before the press counts."
    >
      <Caption>Pressable with onLongPress and delayLongPress 600</Caption>
      <Pressable
        testID="GES-02-long"
        accessibilityRole="button"
        delayLongPress={600}
        onPressIn={() => setPress('Finger down')}
        onLongPress={() => {
          setPress('Long press');
          setLongPresses(value => value + 1);
        }}
        onPressOut={() =>
          setPress(value =>
            value === 'Long press' ? value : 'Let go too soon',
          )
        }
        style={({ pressed }) => [
          styles.button,
          {
            backgroundColor: pressed ? colors.accent : colors.inverseSurface,
          },
        ]}
      >
        <Text style={[type.labelLarge, { color: colors.inverseOnSurface }]}>
          Press and hold
        </Text>
      </Pressable>
      <Readout testID="GES-02-long-state">{`${press}. Long presses: ${longPresses}`}</Readout>
      <Caption>
        Two tap gestures, the double one first, in useExclusiveGestures (the
        hook form of Gesture.Exclusive)
      </Caption>
      <GestureDetector gesture={either}>
        <View
          testID="GES-02-taps"
          collapsable={false}
          style={[styles.pad, { backgroundColor: colors.surfaceContainerHigh }]}
        >
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            Tap once or twice
          </Text>
        </View>
      </GestureDetector>
      <Readout testID="GES-02-taps-count">
        {`Single: ${taps.single}, double: ${taps.double}`}
      </Readout>
    </Element>
  );
}

// MARK: - GES-03

type Point = { x: number; y: number };

function strokePath(points: Point[]): string {
  return points
    .map(
      (point, index) =>
        `${index === 0 ? 'M' : 'L'}${point.x.toFixed(1)} ${point.y.toFixed(1)}`,
    )
    .join('');
}

export function TouchInput() {
  const colors = useColors();
  const [strokes, setStrokes] = useState<Point[][]>([]);
  const [log, setLog] = useState<string[]>([]);

  const responder = useRef(
    PanResponder.create({
      onStartShouldSetPanResponder: () => true,
      onMoveShouldSetPanResponder: () => true,
      // The page would scroll otherwise, and the line would stop.
      onPanResponderTerminationRequest: () => false,
      onPanResponderGrant: event => {
        const { locationX, locationY } = event.nativeEvent;
        setStrokes(value => [...value, [{ x: locationX, y: locationY }]]);
      },
      onPanResponderMove: event => {
        const { locationX, locationY } = event.nativeEvent;
        setStrokes(value => {
          const last = value[value.length - 1] ?? [];
          return [
            ...value.slice(0, -1),
            [...last, { x: locationX, y: locationY }],
          ];
        });
      },
    }),
  ).current;

  const logTouch = (name: string) => (event: GestureResponderEvent) => {
    const { locationX, locationY } = event.nativeEvent;
    const line = `${name} ${Math.round(locationX)}, ${Math.round(locationY)}`;
    setLog(value => [line, ...value].slice(0, 3));
  };

  return (
    <Element
      id="GES-03"
      title="pointerInput"
      note="The lowest level of touch in React Native: a PanResponder, and the touch props every View has."
    >
      <Caption>PanResponder: draw with a finger</Caption>
      <View
        testID="GES-03-pad"
        style={[
          styles.paint,
          {
            backgroundColor: colors.surfaceContainerLow,
            borderColor: colors.outlineVariant,
          },
        ]}
        {...responder.panHandlers}
      >
        <Svg width={padWidth} height={160} pointerEvents="none">
          {strokes.map((stroke, index) => (
            <Path
              key={index}
              d={strokePath(stroke)}
              stroke={colors.onSurface}
              strokeWidth={4}
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
          ))}
        </Svg>
      </View>
      <DemoButton
        title="Clear"
        testID="GES-03-clear"
        onPress={() => setStrokes([])}
      />
      <Readout testID="GES-03-strokes">{`Lines: ${strokes.length}`}</Readout>
      <Caption>onTouchStart, onTouchMove and onTouchEnd on a View</Caption>
      <View
        testID="GES-03-touches"
        onTouchStart={logTouch('start')}
        onTouchMove={logTouch('move')}
        onTouchEnd={logTouch('end')}
        style={[styles.pad, { backgroundColor: colors.surfaceContainerHigh }]}
      >
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Touch and move here
        </Text>
      </View>
      <Readout testID="GES-03-log">
        {log.length > 0 ? log.join('\n') : 'No touch yet'}
      </Readout>
    </Element>
  );
}

// MARK: - GES-04

const box = 48;

export function Drags() {
  const colors = useColors();
  const oneX = useSharedValue(0);
  const oneStart = useSharedValue(0);
  const freeX = useSharedValue(0);
  const freeY = useSharedValue(0);
  const freeStartX = useSharedValue(0);
  const freeStartY = useSharedValue(0);

  const oneAxis = usePanGesture({
    activeOffsetX: [-8, 8],
    failOffsetY: [-12, 12],
    onBegin: () => {
      oneStart.value = oneX.value;
    },
    onUpdate: event => {
      // Only the width of the drag is used; the box cannot leave its track.
      oneX.value = Math.min(
        Math.max(oneStart.value + event.translationX, 0),
        padWidth - box,
      );
    },
  });
  const twoAxes = usePanGesture({
    onBegin: () => {
      freeStartX.value = freeX.value;
      freeStartY.value = freeY.value;
    },
    onUpdate: event => {
      freeX.value = Math.min(
        Math.max(freeStartX.value + event.translationX, 0),
        padWidth - box,
      );
      freeY.value = Math.min(
        Math.max(freeStartY.value + event.translationY, 0),
        140 - box,
      );
    },
  });

  const oneStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: oneX.value }],
  }));
  const freeStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: freeX.value }, { translateY: freeY.value }],
  }));

  return (
    <Element
      id="GES-04"
      title="draggable and draggable2D"
      note="The box follows the finger while the drag lasts, and stays where it is let go. It cannot leave its area."
    >
      <Caption>One axis: only the width of the drag is used</Caption>
      <View
        style={[styles.track, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <GestureDetector gesture={oneAxis}>
          <Animated.View
            testID="GES-04-one"
            style={[styles.box, { backgroundColor: colors.accent }, oneStyle]}
          />
        </GestureDetector>
      </View>
      <Caption>Two axes</Caption>
      <View
        style={[styles.area, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <GestureDetector gesture={twoAxes}>
          <Animated.View
            testID="GES-04-two"
            style={[styles.box, { backgroundColor: colors.primary }, freeStyle]}
          />
        </GestureDetector>
      </View>
    </Element>
  );
}

// MARK: - GES-05

const stops = [0, (padWidth - box) / 2, padWidth - box];

export function SnappingDrag() {
  const colors = useColors();
  const [stop, setStop] = useState(0);
  const x = useSharedValue(0);
  const start = useSharedValue(0);

  const pan = usePanGesture({
    activeOffsetX: [-8, 8],
    failOffsetY: [-12, 12],
    onBegin: () => {
      start.value = x.value;
    },
    onUpdate: event => {
      x.value = Math.min(
        Math.max(start.value + event.translationX, 0),
        padWidth - box,
      );
    },
    onDeactivate: event => {
      // The ring nearest to where the box would go, given how fast it was thrown.
      const target = x.value + event.velocityX * 0.1;
      let nearest = 0;
      stops.forEach((point, index) => {
        if (Math.abs(point - target) < Math.abs(stops[nearest] - target)) {
          nearest = index;
        }
      });
      x.value = withSpring(stops[nearest], { damping: 14 });
      scheduleOnRN(setStop, nearest);
    },
  });

  const style = useAnimatedStyle(() => ({
    transform: [{ translateX: x.value }],
  }));

  return (
    <Element
      id="GES-05"
      title="A drag that snaps"
      note="The box rests only on the three rings. When the finger lets go, a spring takes it to the ring nearest to where it was heading."
    >
      <View
        testID="GES-05-track"
        style={[styles.track, { backgroundColor: colors.surfaceContainerLow }]}
      >
        {stops.map(point => (
          <View
            key={point}
            style={[styles.ring, { left: point, borderColor: colors.outline }]}
          />
        ))}
        <GestureDetector gesture={pan}>
          <Animated.View
            testID="GES-05-box"
            style={[styles.box, { backgroundColor: colors.accent }, style]}
          />
        </GestureDetector>
      </View>
      <Readout testID="GES-05-stop">{`Resting on ring ${stop + 1}`}</Readout>
    </Element>
  );
}

// MARK: - GES-06

export function Transformable() {
  const colors = useColors();
  const scale = useSharedValue(1);
  const savedScale = useSharedValue(1);
  const rotation = useSharedValue(0);
  const savedRotation = useSharedValue(0);
  const x = useSharedValue(0);
  const y = useSharedValue(0);
  const savedX = useSharedValue(0);
  const savedY = useSharedValue(0);

  const pinch = usePinchGesture({
    onUpdate: event => {
      scale.value = Math.min(Math.max(savedScale.value * event.scale, 0.5), 3);
    },
    onDeactivate: () => {
      savedScale.value = scale.value;
    },
  });
  const turn = useRotationGesture({
    onUpdate: event => {
      rotation.value = savedRotation.value + event.rotation;
    },
    onDeactivate: () => {
      savedRotation.value = rotation.value;
    },
  });
  // Two fingers move the photo, so one finger still scrolls the page.
  const move = usePanGesture({
    minPointers: 2,
    onUpdate: event => {
      x.value = savedX.value + event.translationX;
      y.value = savedY.value + event.translationY;
    },
    onDeactivate: () => {
      savedX.value = x.value;
      savedY.value = y.value;
    },
  });
  const all = useSimultaneousGestures(pinch, turn, move);

  const style = useAnimatedStyle(() => ({
    transform: [
      { translateX: x.value },
      { translateY: y.value },
      { scale: scale.value },
      { rotate: `${rotation.value}rad` },
    ],
  }));

  const reset = () => {
    scale.value = withTiming(1);
    rotation.value = withTiming(0);
    x.value = withTiming(0);
    y.value = withTiming(0);
    savedScale.value = 1;
    savedRotation.value = 0;
    savedX.value = 0;
    savedY.value = 0;
  };

  return (
    <Element
      id="GES-06"
      title="transformable"
      note="Pinch, turn and move with two fingers, all at once: the three gestures run simultaneously. On a simulator, hold Option to get two fingers."
    >
      <View
        style={[
          styles.photoArea,
          { backgroundColor: colors.surfaceContainerLow },
        ]}
      >
        <GestureDetector gesture={all}>
          <AnimatedImage
            testID="GES-06-photo"
            source={{ uri: productImage(19) }}
            style={[
              styles.photo,
              { backgroundColor: colors.surfaceContainerHigh },
              style,
            ]}
          />
        </GestureDetector>
      </View>
      <DemoButton title="Reset" testID="GES-06-reset" onPress={reset} />
    </Element>
  );
}

// MARK: - GES-07

export function Fingers() {
  const colors = useColors();
  const [touches, setTouches] = useState<NativeTouchEvent[]>([]);
  const [most, setMost] = useState(0);

  const update = (event: GestureResponderEvent) => {
    const now = event.nativeEvent.touches;
    setTouches([...now]);
    setMost(value => Math.max(value, now.length));
  };

  return (
    <Element
      id="GES-07"
      title="Several fingers"
      note="Put three fingers or more on the area. Each touch in nativeEvent.touches gets a dot."
    >
      <View
        testID="GES-07-pad"
        onStartShouldSetResponder={() => true}
        onMoveShouldSetResponder={() => true}
        onResponderTerminationRequest={() => false}
        onTouchStart={update}
        onTouchMove={update}
        onTouchEnd={update}
        onTouchCancel={() => setTouches([])}
        style={[
          styles.fingers,
          { backgroundColor: colors.surfaceContainerLow },
        ]}
      >
        {touches.map(touch => (
          <View
            key={touch.identifier}
            pointerEvents="none"
            style={[
              styles.finger,
              {
                left: touch.locationX - 22,
                top: touch.locationY - 22,
                borderColor: colors.accent,
              },
            ]}
          />
        ))}
      </View>
      <Readout testID="GES-07-count">
        {`Fingers now: ${touches.length}. Most at once: ${most}`}
      </Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  pad: {
    width: padWidth,
    height: 96,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  mark: {
    position: 'absolute',
    width: 16,
    height: 16,
    borderRadius: 8,
  },
  button: {
    borderRadius: radius.extraLarge,
    paddingHorizontal: 20,
    paddingVertical: 12,
  },
  paint: {
    width: padWidth,
    height: 160,
    borderRadius: radius.small,
    borderWidth: 1,
    overflow: 'hidden',
  },
  track: {
    width: padWidth,
    height: box + 16,
    paddingVertical: 8,
    borderRadius: radius.small,
  },
  area: {
    width: padWidth,
    height: 140,
    borderRadius: radius.small,
  },
  box: {
    width: box,
    height: box,
    borderRadius: radius.small,
  },
  ring: {
    position: 'absolute',
    top: 8,
    width: box,
    height: box,
    borderRadius: box / 2,
    borderWidth: 2,
  },
  photoArea: {
    width: padWidth,
    height: 200,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  photo: {
    width: 140,
    height: 140,
    borderRadius: radius.medium,
  },
  fingers: {
    width: padWidth,
    height: 200,
    borderRadius: radius.small,
  },
  finger: {
    position: 'absolute',
    width: 44,
    height: 44,
    borderRadius: 22,
    borderWidth: 3,
  },
});
