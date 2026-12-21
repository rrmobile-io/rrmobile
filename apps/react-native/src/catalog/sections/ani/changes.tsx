import React, { useEffect, useRef, useState } from 'react';
import {
  Animated as CoreAnimated,
  LayoutAnimation,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import Animated, {
  BounceIn,
  BounceOut,
  Easing,
  FadeIn,
  FadeOut,
  interpolateColor,
  LinearTransition,
  SlideInDown,
  SlideInLeft,
  SlideOutRight,
  SlideOutUp,
  useAnimatedStyle,
  useSharedValue,
  withSpring,
  withTiming,
  ZoomIn,
  ZoomOut,
} from 'react-native-reanimated';
import { Caption, Element, SampleRow } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { DemoButton, Tile } from '../gfx/parts';

// Rows ANI-01 to ANI-05: animations that run once, when the app changes something.

// MARK: - ANI-01

const transitions = [
  {
    name: 'fade',
    entering: FadeIn.duration(500),
    exiting: FadeOut.duration(400),
  },
  {
    name: 'slide',
    entering: SlideInLeft.duration(500),
    exiting: SlideOutRight.duration(400),
  },
  {
    name: 'zoom',
    entering: ZoomIn.duration(500),
    exiting: ZoomOut.duration(400),
  },
  {
    name: 'bounce',
    entering: BounceIn.duration(700),
    exiting: BounceOut.duration(500),
  },
];

export function Visibility() {
  const colors = useColors();
  const [shown, setShown] = useState(true);
  return (
    <Element
      id="ANI-01"
      title="AnimatedVisibility"
      note="Each box leaves the view tree and comes back. Reanimated's entering and exiting animations say how it arrives and how it goes."
    >
      <DemoButton
        title={shown ? 'Hide' : 'Show'}
        testID="ANI-01-toggle"
        onPress={() => setShown(value => !value)}
      />
      <SampleRow>
        {transitions.map(({ name, entering, exiting }) => (
          <Tile key={name} label={name}>
            {shown ? (
              <Animated.View
                testID={`ANI-01-${name}`}
                entering={entering}
                exiting={exiting}
                style={[styles.box, { backgroundColor: colors.accent }]}
              />
            ) : null}
          </Tile>
        ))}
      </SampleRow>
    </Element>
  );
}

// MARK: - ANI-02

export function ContentChange() {
  const colors = useColors();
  const [count, setCount] = useState(3);
  return (
    <Element
      id="ANI-02"
      title="AnimatedContent"
      note="A new key makes a new view. While the old number slides out, the new one slides in, and both are in the view tree."
    >
      <SampleRow>
        <DemoButton
          title="−"
          testID="ANI-02-minus"
          onPress={() => setCount(value => value - 1)}
        />
        <View
          style={[
            styles.counter,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        >
          <Animated.View
            key={count}
            entering={SlideInDown.duration(300)}
            exiting={SlideOutUp.duration(300)}
            style={styles.counterValue}
          >
            <Text
              testID="ANI-02-count"
              style={[type.headlineMedium, { color: colors.onSurface }]}
            >
              {count}
            </Text>
          </Animated.View>
        </View>
        <DemoButton
          title="+"
          testID="ANI-02-plus"
          onPress={() => setCount(value => value + 1)}
        />
      </SampleRow>
    </Element>
  );
}

// MARK: - ANI-03

export function Crossfade() {
  const colors = useColors();
  const [list, setList] = useState(false);
  const progress = useRef(new CoreAnimated.Value(0)).current;

  const swap = () => {
    CoreAnimated.timing(progress, {
      toValue: list ? 0 : 1,
      duration: 500,
      useNativeDriver: true,
    }).start();
    setList(value => !value);
  };

  const gridOpacity = progress.interpolate({
    inputRange: [0, 1],
    outputRange: [1, 0],
  });

  return (
    <Element
      id="ANI-03"
      title="Crossfade"
      note="Two layouts, one over the other. Animated.timing with the native driver changes their opacity, so while the fade runs both are on screen."
    >
      <View style={styles.crossfade}>
        <CoreAnimated.View
          testID="ANI-03-grid"
          pointerEvents={list ? 'none' : 'auto'}
          style={[styles.layer, styles.grid, { opacity: gridOpacity }]}
        >
          {[0, 1, 2, 3].map(index => (
            <View
              key={index}
              style={[styles.cell, { backgroundColor: colors.accentContainer }]}
            />
          ))}
        </CoreAnimated.View>
        <CoreAnimated.View
          testID="ANI-03-list"
          pointerEvents={list ? 'auto' : 'none'}
          style={[styles.layer, styles.list, { opacity: progress }]}
        >
          {['Gown', 'Shirt', 'Glasses'].map(name => (
            <View
              key={name}
              style={[
                styles.line,
                { backgroundColor: colors.surfaceContainerHigh },
              ]}
            >
              <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
                {name}
              </Text>
            </View>
          ))}
        </CoreAnimated.View>
      </View>
      <DemoButton
        title={list ? 'Show the grid' : 'Show the list'}
        testID="ANI-03-swap"
        onPress={swap}
      />
    </Element>
  );
}

// MARK: - ANI-04

type Curve = {
  name: string;
  animate: (to: number) => number;
};

const curves: Curve[] = [
  {
    name: 'linear',
    animate: to => withTiming(to, { duration: 800, easing: Easing.linear }),
  },
  {
    name: 'ease in out',
    animate: to =>
      withTiming(to, { duration: 800, easing: Easing.inOut(Easing.cubic) }),
  },
  { name: 'spring', animate: to => withSpring(to) },
  {
    name: 'bouncy spring',
    animate: to => withSpring(to, { damping: 4, stiffness: 120 }),
  },
];

function CurveDot({ curve, moved }: { curve: Curve; moved: boolean }) {
  const colors = useColors();
  const x = useSharedValue(0);
  useEffect(() => {
    x.value = curve.animate(moved ? 200 : 0);
  }, [moved, curve, x]);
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
        {curve.name}
      </Text>
      <Animated.View
        testID={`ANI-04-dot-${curve.name.replace(/ /g, '-')}`}
        style={[styles.dot, { backgroundColor: colors.accent }, style]}
      />
    </View>
  );
}

export function ValueChanges() {
  const colors = useColors();
  const [moved, setMoved] = useState(false);
  const [changed, setChanged] = useState(false);
  const progress = useSharedValue(0);
  const size = useSharedValue(56);
  const offset = useSharedValue(0);

  useEffect(() => {
    progress.value = withTiming(changed ? 1 : 0, { duration: 600 });
    size.value = withSpring(changed ? 88 : 56, { damping: 9 });
    offset.value = withTiming(changed ? 120 : 0, {
      duration: 600,
      easing: Easing.out(Easing.exp),
    });
  }, [changed, progress, size, offset]);

  const from = colors.accent;
  const to = '#2F6FEB';
  const boxStyle = useAnimatedStyle(() => ({
    width: size.value,
    height: size.value,
    borderRadius: 8 + progress.value * 36,
    backgroundColor: interpolateColor(progress.value, [0, 1], [from, to]),
    transform: [{ translateX: offset.value }],
  }));

  return (
    <Element
      id="ANI-04"
      title="animate*AsState, animateColorAsState"
      note="withTiming and withSpring move a value to its new target on the UI thread; interpolateColor turns a number into a color."
    >
      <Caption>
        One tap changes the size, the offset, the color and the corners together
      </Caption>
      <View style={styles.stage}>
        <Animated.View testID="ANI-04-box" style={boxStyle} />
      </View>
      <DemoButton
        title="Change"
        testID="ANI-04-change"
        onPress={() => setChanged(value => !value)}
      />
      <Caption>The same move, with a curve or a spring of its own</Caption>
      <View testID="ANI-04-dots" style={styles.tracks}>
        {curves.map(curve => (
          <CurveDot key={curve.name} curve={curve} moved={moved} />
        ))}
      </View>
      <DemoButton
        title="Move"
        testID="ANI-04-move"
        onPress={() => setMoved(value => !value)}
      />
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        A tap while a dot moves sends it back from where it is.
      </Text>
    </Element>
  );
}

// MARK: - ANI-05

function CardBody({ open }: { open: boolean }) {
  const colors = useColors();
  return (
    <>
      <Text style={[type.titleSmall, { color: colors.onSurface }]}>
        Order 1042
      </Text>
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        2 items, arriving Thursday
      </Text>
      {open ? (
        <View style={styles.details}>
          <Text style={[type.bodySmall, { color: colors.onSurface }]}>
            Check Bow Dress, size M
          </Text>
          <Text style={[type.bodySmall, { color: colors.onSurface }]}>
            Gradient Aviators
          </Text>
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            Standard delivery, free over $100
          </Text>
        </View>
      ) : null}
    </>
  );
}

export function SizeChange() {
  const colors = useColors();
  const [first, setFirst] = useState(false);
  const [second, setSecond] = useState(false);
  const card = {
    backgroundColor: colors.surfaceContainerLow,
    borderColor: colors.outlineVariant,
  };
  return (
    <Element
      id="ANI-05"
      title="A size that animates"
      note="The card grows, and what is under it moves down with it."
    >
      <Caption>
        LayoutAnimation.configureNext: the next layout of the whole screen
        animates
      </Caption>
      <View testID="ANI-05-layoutanimation" style={[styles.card, card]}>
        <CardBody open={first} />
      </View>
      <DemoButton
        title={first ? 'Close' : 'Open'}
        testID="ANI-05-toggle-layoutanimation"
        onPress={() => {
          LayoutAnimation.configureNext(LayoutAnimation.Presets.easeInEaseOut);
          setFirst(value => !value);
        }}
      />
      <Caption>
        Reanimated: layout with LinearTransition on the card only
      </Caption>
      <Animated.View
        testID="ANI-05-transition"
        layout={LinearTransition.duration(400)}
        style={[styles.card, card]}
      >
        <CardBody open={second} />
      </Animated.View>
      <Animated.View layout={LinearTransition.duration(400)}>
        <DemoButton
          title={second ? 'Close' : 'Open'}
          testID="ANI-05-toggle-transition"
          onPress={() => setSecond(value => !value)}
        />
      </Animated.View>
    </Element>
  );
}

const styles = StyleSheet.create({
  box: {
    width: 48,
    height: 48,
    borderRadius: radius.small,
  },
  counter: {
    width: 72,
    height: 56,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  counterValue: {
    ...StyleSheet.absoluteFill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  crossfade: {
    width: 240,
    height: 132,
  },
  layer: {
    ...StyleSheet.absoluteFill,
  },
  grid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  cell: {
    width: 112,
    height: 62,
    borderRadius: radius.small,
  },
  list: {
    gap: 8,
  },
  line: {
    height: 38,
    borderRadius: radius.small,
    justifyContent: 'center',
    paddingHorizontal: 12,
  },
  stage: {
    height: 96,
    width: 240,
    justifyContent: 'center',
  },
  tracks: {
    gap: 8,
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
  card: {
    width: 280,
    padding: 16,
    borderRadius: radius.medium,
    borderWidth: 1,
    gap: 4,
  },
  details: {
    marginTop: 8,
    gap: 4,
  },
});
