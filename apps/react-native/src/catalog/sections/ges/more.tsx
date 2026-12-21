import React, { useMemo, useState } from 'react';
import {
  Platform,
  Pressable,
  StyleSheet,
  Text,
  TextInput,
  View,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import {
  Gesture,
  GestureDetector,
  useCompetingGestures,
  useExclusiveGestures,
  useLongPressGesture,
  usePanGesture,
  usePinchGesture,
  useSimultaneousGestures,
  useTapGesture,
} from 'react-native-gesture-handler';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withTiming,
} from 'react-native-reanimated';
import { scheduleOnRN } from 'react-native-worklets';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton } from '../gfx/parts';

// Rows GES-08 to GES-11, GES-51 and GES-52: drag and drop, input that is not a finger, the
// system's own gestures, gestures put together, and where a touch lands.

// MARK: - GES-08

const tileWidth = 84;
const tileHeight = 40;
const stageWidth = 288;
const bagTop = 96;
const bagHeight = 96;
const items = ['Gown', 'Shirt', 'Glasses'];

/** Where a tile rests: on the shelf at the top, or in the bag below it. */
function home(index: number, inBag: boolean) {
  return {
    x: index * (tileWidth + 18),
    y: inBag ? bagTop + 40 : 8,
  };
}

function DragTile({
  name,
  index,
  inBag,
  onDrop,
}: {
  name: string;
  index: number;
  inBag: boolean;
  onDrop: (name: string, intoBag: boolean) => void;
}) {
  const colors = useColors();
  const x = useSharedValue(0);
  const y = useSharedValue(0);
  const lifted = useSharedValue(0);
  const start = home(index, inBag);

  const lift = useLongPressGesture({
    minDuration: 300,
    onActivate: () => {
      lifted.value = withTiming(1, { duration: 120 });
    },
    onFinalize: () => {
      lifted.value = withTiming(0, { duration: 120 });
    },
  });
  const drag = usePanGesture({
    // The drag starts only after the press has lifted the tile, so the page still scrolls.
    activateAfterLongPress: 300,
    onUpdate: event => {
      x.value = event.translationX;
      y.value = event.translationY;
    },
    onDeactivate: event => {
      const middle = start.y + event.translationY + tileHeight / 2;
      scheduleOnRN(onDrop, name, middle > bagTop);
      x.value = 0;
      y.value = 0;
    },
  });
  const press = useSimultaneousGestures(lift, drag);

  const placeStyle = useAnimatedStyle(() => ({
    opacity: 1 - lifted.value * 0.6,
  }));
  const copyStyle = useAnimatedStyle(() => ({
    opacity: lifted.value,
    transform: [
      { translateX: x.value },
      { translateY: y.value },
      { scale: 1 + lifted.value * 0.08 },
    ],
  }));

  const face = (
    <Text style={[type.labelLarge, { color: colors.onSurface }]}>{name}</Text>
  );
  return (
    <>
      <GestureDetector gesture={press}>
        <Animated.View
          testID={`GES-08-${name.toLowerCase()}`}
          style={[
            styles.tile,
            {
              left: start.x,
              top: start.y,
              backgroundColor: colors.surfaceContainerHighest,
            },
            placeStyle,
          ]}
        >
          {face}
        </Animated.View>
      </GestureDetector>
      {/* The lifted copy that follows the finger, drawn above everything else in the row. */}
      <Animated.View
        testID={`GES-08-${name.toLowerCase()}-lifted`}
        pointerEvents="none"
        style={[
          styles.tile,
          styles.lifted,
          {
            left: start.x,
            top: start.y,
            backgroundColor: colors.surfaceContainerLowest,
            borderColor: colors.accent,
          },
          copyStyle,
        ]}
      >
        {face}
      </Animated.View>
    </>
  );
}

export function DragAndDrop() {
  const colors = useColors();
  const [bag, setBag] = useState<string[]>([]);
  const drop = (name: string, intoBag: boolean) =>
    setBag(value => {
      const rest = value.filter(item => item !== name);
      return intoBag ? [...rest, name] : rest;
    });
  return (
    <Element
      id="GES-08"
      title="Drag and drop"
      note="Press and hold a tile until it lifts, then drag it into the bag, or back out. A long press and a pan run together; the lifted copy is a view of the app's own, drawn above the rest."
    >
      <View style={styles.stage}>
        <View
          testID="GES-08-shelf"
          style={[styles.shelf, { borderColor: colors.outlineVariant }]}
        />
        <View
          testID="GES-08-bag"
          style={[
            styles.bag,
            {
              backgroundColor: colors.surfaceContainerLow,
              borderColor: colors.outline,
            },
          ]}
        >
          <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
            Bag
          </Text>
        </View>
        {items.map((name, index) => (
          <DragTile
            key={`${name}-${bag.includes(name)}`}
            name={name}
            index={index}
            inBag={bag.includes(name)}
            onDrop={drop}
          />
        ))}
      </View>
      <Readout testID="GES-08-contents">
        {`In the bag: ${bag.length > 0 ? bag.join(', ') : 'nothing'}`}
      </Readout>
    </Element>
  );
}

// MARK: - GES-09

export function FocusKeysHover() {
  const colors = useColors();
  const [hover, setHover] = useState('Not over it');
  const [focus, setFocus] = useState('No focus');
  const [keys, setKeys] = useState<string[]>([]);
  return (
    <Element
      id="GES-09"
      title="Focus, keys and hover"
      note="Input that does not come from a finger. It needs a pointer, a hardware keyboard, or the keyboard of a simulator or emulator."
    >
      <Caption>Pressable with onHoverIn and onHoverOut</Caption>
      <Pressable
        testID="GES-09-hover"
        onHoverIn={() => setHover('Pointer over it')}
        onHoverOut={() => setHover('Pointer left')}
        style={[styles.zone, { backgroundColor: colors.surfaceContainerHigh }]}
      >
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Move a pointer over here
        </Text>
      </Pressable>
      <Readout testID="GES-09-hover-state">{hover}</Readout>
      <Caption>
        focusable: a View that a hardware keyboard moves the focus to with Tab
        or the arrow keys
      </Caption>
      {Platform.OS === 'android' ? (
        <SampleRow>
          {['First', 'Second'].map(name => (
            <View
              key={name}
              testID={`GES-09-focus-${name.toLowerCase()}`}
              focusable
              onFocus={() => setFocus(`${name} has the focus`)}
              onBlur={() => setFocus(`${name} lost the focus`)}
              style={[
                styles.focusBox,
                { backgroundColor: colors.surfaceContainerHigh },
              ]}
            >
              <Text style={[type.labelLarge, { color: colors.onSurface }]}>
                {name}
              </Text>
            </View>
          ))}
        </SampleRow>
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
      <Readout testID="GES-09-focus-state">{focus}</Readout>
      <Caption>TextInput with onKeyPress: every key is reported</Caption>
      <TextInput
        testID="GES-09-field"
        placeholder="Type here"
        placeholderTextColor={colors.onSurfaceVariant}
        onKeyPress={event =>
          setKeys(value => [event.nativeEvent.key, ...value].slice(0, 8))
        }
        style={[
          styles.field,
          { color: colors.onSurface, borderColor: colors.outline },
        ]}
      />
      <Readout testID="GES-09-keys">
        {keys.length > 0 ? `Keys: ${keys.join(' ')}` : 'No key yet'}
      </Readout>
    </Element>
  );
}

// MARK: - GES-10

export function Magnifier() {
  const colors = useColors();
  return (
    <Element
      id="GES-10"
      title="Magnifier"
      note="Press and hold in the text, then drag the cursor. The system draws the loupe, the handles and the menu; each system draws its own."
    >
      <Caption>A TextInput with several lines</Caption>
      <TextInput
        testID="GES-10-field"
        multiline
        defaultValue="Night Garden Gown: a floor-length gown in a midnight floral print. Hold and drag here to see the loupe."
        style={[
          styles.field,
          styles.multiline,
          { color: colors.onSurface, borderColor: colors.outline },
        ]}
      />
      <Caption>A Text with selectable</Caption>
      <Text
        testID="GES-10-text"
        selectable
        style={[type.bodyMedium, { color: colors.onSurface }]}
      >
        Order 1042 ships on Thursday. Press and hold to select this line.
      </Text>
    </Element>
  );
}

// MARK: - GES-11

export function SystemGestureAreas() {
  const navigation = useNavigation();
  return (
    <Element
      id="GES-11"
      title="System gesture areas"
      note="The edges of the screen belong to the system first: back from the leading edge, home from the bottom. The screen this row opens turns the swipe back on and off."
    >
      <DemoButton
        title="Open the screen"
        testID="GES-11-open"
        onPress={() =>
          navigation.navigate('CatalogDemo', { id: 'GES-11-edges' })
        }
      />
    </Element>
  );
}

// MARK: - GES-51

export function ComposedGestures() {
  const colors = useColors();
  const [together, setTogether] = useState({ pan: 0, pinch: 0 });
  const [exclusive, setExclusive] = useState('No tap yet');
  const [race, setRace] = useState('Nothing yet');
  const [nested, setNested] = useState('No tap yet');
  const [builder, setBuilder] = useState('No tap yet');

  // Simultaneous: a pan and a pinch on one view, and both count.
  const pan = usePanGesture({
    minPointers: 2,
    runOnJS: true,
    onActivate: () => setTogether(value => ({ ...value, pan: value.pan + 1 })),
  });
  const pinch = usePinchGesture({
    runOnJS: true,
    onActivate: () =>
      setTogether(value => ({ ...value, pinch: value.pinch + 1 })),
  });
  const both = useSimultaneousGestures(pan, pinch);

  // Exclusive: a tap that waits for a double tap to fail.
  const doubleTap = useTapGesture({
    numberOfTaps: 2,
    runOnJS: true,
    onActivate: () => setExclusive('Double tap'),
  });
  const singleTap = useTapGesture({
    runOnJS: true,
    onActivate: () => setExclusive('Single tap, after the double tap failed'),
  });
  const oneOrTwo = useExclusiveGestures(doubleTap, singleTap);

  // Race: a long press and a drag; the first to start wins and cancels the other.
  const hold = useLongPressGesture({
    minDuration: 500,
    runOnJS: true,
    onActivate: () => setRace('The long press won'),
  });
  const swipe = usePanGesture({
    activeOffsetX: [-10, 10],
    runOnJS: true,
    onActivate: () => setRace('The drag won'),
  });
  const first = useCompetingGestures(hold, swipe);

  // requireToFail, the hook form of requireExternalGestureToFail: the inner view's tap waits
  // for the outer view's double tap to fail.
  const outer = useTapGesture({
    numberOfTaps: 2,
    runOnJS: true,
    onActivate: () => setNested('Outer double tap'),
  });
  const inner = useTapGesture({
    requireToFail: outer,
    runOnJS: true,
    onActivate: () => setNested('Inner tap, after the outer double tap failed'),
  });

  // The same as the exclusive pair, with the builder API that Gesture Handler 3 deprecates.
  const builderGesture = useMemo(
    () =>
      Gesture.Exclusive(
        Gesture.Tap()
          .numberOfTaps(2)
          .runOnJS(true)
          .onEnd((_event, success) => {
            if (success) {
              setBuilder('Double tap');
            }
          }),
        Gesture.Tap()
          .runOnJS(true)
          .onEnd((_event, success) => {
            if (success) {
              setBuilder('Single tap');
            }
          }),
      ),
    [],
  );

  const zone = [styles.zone, { backgroundColor: colors.surfaceContainerHigh }];
  const label = [type.bodyMedium, { color: colors.onSurfaceVariant }];

  return (
    <Element
      id="GES-51"
      title="Gestures put together"
      note="Two gestures on one view, and a gesture on a view around another. The lines say which of them got the touch."
    >
      <Caption>
        useSimultaneousGestures: a two-finger pan and a pinch, and both count
      </Caption>
      <GestureDetector gesture={both}>
        <View testID="GES-51-simultaneous" collapsable={false} style={zone}>
          <Text style={label}>Pinch and move with two fingers</Text>
        </View>
      </GestureDetector>
      <Readout testID="GES-51-simultaneous-count">
        {`Pans: ${together.pan}, pinches: ${together.pinch}`}
      </Readout>
      <Caption>useExclusiveGestures: a double tap is tried first</Caption>
      <GestureDetector gesture={oneOrTwo}>
        <View testID="GES-51-exclusive" collapsable={false} style={zone}>
          <Text style={label}>Tap once or twice</Text>
        </View>
      </GestureDetector>
      <Readout testID="GES-51-exclusive-last">{exclusive}</Readout>
      <Caption>
        useCompetingGestures (Gesture.Race): a long press against a drag
      </Caption>
      <GestureDetector gesture={first}>
        <View testID="GES-51-race" collapsable={false} style={zone}>
          <Text style={label}>Hold, or drag sideways</Text>
        </View>
      </GestureDetector>
      <Readout testID="GES-51-race-last">{race}</Readout>
      <Caption>
        requireToFail: the inner tap waits for the outer double tap to fail
      </Caption>
      <GestureDetector gesture={outer}>
        <View
          testID="GES-51-outer"
          collapsable={false}
          style={[
            styles.outer,
            { backgroundColor: colors.surfaceContainerLow },
          ]}
        >
          <Text style={label}>Outer: double tap</Text>
          <GestureDetector gesture={inner}>
            <View
              testID="GES-51-inner"
              collapsable={false}
              style={[
                styles.inner,
                { backgroundColor: colors.accentContainer },
              ]}
            >
              <Text
                style={[type.labelLarge, { color: colors.onAccentContainer }]}
              >
                Inner: tap
              </Text>
            </View>
          </GestureDetector>
        </View>
      </GestureDetector>
      <Readout testID="GES-51-nested-last">{nested}</Readout>
      <Caption>
        Gesture.Exclusive with Gesture.Tap(), the builder API (deprecated)
      </Caption>
      <GestureDetector gesture={builderGesture}>
        <View testID="GES-51-builder" collapsable={false} style={zone}>
          <Text style={label}>Tap once or twice</Text>
        </View>
      </GestureDetector>
      <Readout testID="GES-51-builder-last">{builder}</Readout>
    </Element>
  );
}

// MARK: - GES-52

const modes = ['auto', 'none', 'box-none', 'box-only'] as const;
type Mode = (typeof modes)[number];

export function HitTesting() {
  const colors = useColors();
  const [mode, setMode] = useState<Mode>('auto');
  const [counts, setCounts] = useState({ button: 0, layer: 0, child: 0 });
  const count = (key: keyof typeof counts) =>
    setCounts(value => ({ ...value, [key]: value[key] + 1 }));

  return (
    <Element
      id="GES-52"
      title="Hit testing"
      note="A tinted layer lies over the right part of a button, and a small child sits in the layer. pointerEvents on the layer decides which of the three a tap reaches."
    >
      <SampleRow>
        {modes.map(value => (
          <Pressable
            key={value}
            testID={`GES-52-mode-${value}`}
            accessibilityRole="radio"
            accessibilityState={{ selected: mode === value }}
            onPress={() => setMode(value)}
            style={[
              styles.choice,
              { borderColor: colors.outline },
              mode === value && { backgroundColor: colors.primary },
            ]}
          >
            <Text
              style={[
                type.labelMedium,
                { color: mode === value ? colors.onPrimary : colors.onSurface },
              ]}
            >
              {value}
            </Text>
          </Pressable>
        ))}
      </SampleRow>
      <View style={styles.hitStage}>
        <Pressable
          testID="GES-52-button"
          accessibilityRole="button"
          onPress={() => count('button')}
          style={({ pressed }) => [
            styles.hitButton,
            {
              backgroundColor: pressed ? colors.accent : colors.inverseSurface,
            },
          ]}
        >
          <Text style={[type.labelLarge, { color: colors.inverseOnSurface }]}>
            Button
          </Text>
        </Pressable>
        <Pressable
          testID="GES-52-layer"
          pointerEvents={mode}
          onPress={() => count('layer')}
          style={styles.layer}
        >
          <Pressable
            testID="GES-52-child"
            onPress={() => count('child')}
            style={[styles.child, { backgroundColor: colors.accentContainer }]}
          >
            <Text
              style={[type.labelSmall, { color: colors.onAccentContainer }]}
            >
              Child
            </Text>
          </Pressable>
        </Pressable>
      </View>
      <Readout testID="GES-52-counts">
        {`Button: ${counts.button}, layer: ${counts.layer}, child: ${counts.child}`}
      </Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  stage: {
    width: stageWidth,
    height: bagTop + bagHeight,
  },
  shelf: {
    position: 'absolute',
    left: 0,
    top: 0,
    width: stageWidth,
    height: tileHeight + 16,
    borderBottomWidth: 2,
  },
  bag: {
    position: 'absolute',
    left: 0,
    top: bagTop,
    width: stageWidth,
    height: bagHeight,
    borderWidth: 2,
    borderStyle: 'dashed',
    borderRadius: radius.medium,
    padding: 8,
  },
  tile: {
    position: 'absolute',
    width: tileWidth,
    height: tileHeight,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  lifted: {
    zIndex: 10,
    elevation: 8,
    borderWidth: 2,
    boxShadow: '0 6px 16px rgba(0, 0, 0, 0.3)',
  },
  zone: {
    width: 280,
    height: 72,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  focusBox: {
    width: 120,
    height: 56,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  field: {
    width: 280,
    borderWidth: 1,
    borderRadius: radius.small,
    paddingHorizontal: 12,
    paddingVertical: 10,
    fontSize: 16,
  },
  multiline: {
    height: 96,
    textAlignVertical: 'top',
  },
  outer: {
    width: 280,
    height: 120,
    borderRadius: radius.small,
    padding: 12,
    gap: 8,
  },
  inner: {
    width: 140,
    height: 52,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  choice: {
    borderWidth: 1,
    borderRadius: radius.extraLarge,
    paddingHorizontal: 12,
    paddingVertical: 6,
  },
  hitStage: {
    width: 280,
    height: 72,
    marginTop: 8,
  },
  hitButton: {
    width: 280,
    height: 72,
    borderRadius: radius.small,
    alignItems: 'center',
    justifyContent: 'center',
  },
  layer: {
    position: 'absolute',
    right: 0,
    top: 0,
    width: 168,
    height: 72,
    borderRadius: radius.small,
    backgroundColor: 'rgba(255, 75, 31, 0.3)',
    alignItems: 'flex-end',
    justifyContent: 'center',
    paddingRight: 12,
  },
  child: {
    paddingHorizontal: 10,
    paddingVertical: 8,
    borderRadius: radius.extraSmall,
  },
});
