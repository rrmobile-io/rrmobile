import React, { useState } from 'react';
import {
  Button,
  Platform,
  Pressable,
  StyleSheet,
  TouchableHighlight,
  TouchableNativeFeedback,
  TouchableOpacity,
  TouchableWithoutFeedback,
  View,
} from 'react-native';
import {
  BaseButton,
  BorderlessButton,
  RectButton,
  Touchable,
} from 'react-native-gesture-handler';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { Label } from './ui';

// Rows BTN-51, BTN-52 and BTN-R01 to BTN-R05 of the Buttons section: Pressable's own props,
// React Native's Button, the four touchables, and the buttons of react-native-gesture-handler.

/** Counts taps by name, for the rows that show several buttons with one readout. */
function useTapCounts() {
  const [counts, setCounts] = useState<Record<string, number>>({});
  const tap = (name: string) =>
    setCounts(current => ({ ...current, [name]: (current[name] ?? 0) + 1 }));
  const text = (names: string[]) =>
    names.map(name => `${name} ${counts[name] ?? 0}`).join(', ');
  return { tap, text };
}

// MARK: - BTN-51

export function PressableStyles() {
  const colors = useColors();
  const [released, setReleased] = useState(0);
  const [touched, setTouched] = useState(0);
  const [delayed, setDelayed] = useState(0);
  const ripples = useTapCounts();
  return (
    <Element
      id="BTN-51"
      title="ButtonStyle and PrimitiveButtonStyle"
      note="Pressable's style and children can be functions of the pressed state. android_ripple is Android only."
    >
      <Caption>style and children as functions of pressed</Caption>
      <Pressable
        testID="BTN-51-pressed"
        accessibilityRole="button"
        onPress={() => setReleased(value => value + 1)}
        style={({ pressed }) => [
          styles.capsule,
          {
            backgroundColor: pressed ? colors.accent : colors.primary,
            transform: [{ scale: pressed ? 0.94 : 1 }],
          },
        ]}
      >
        {({ pressed }) => (
          <Label
            style={{ color: pressed ? colors.onAccent : colors.onPrimary }}
          >
            {pressed ? 'Pressed' : 'Press and hold'}
          </Label>
        )}
      </Pressable>
      <Readout testID="BTN-51-released">{`ran on release: ${released} times`}</Readout>
      <Caption>
        An action that runs on onPressIn, when the finger touches
      </Caption>
      <Pressable
        testID="BTN-51-touch-down"
        accessibilityRole="button"
        onPressIn={() => setTouched(value => value + 1)}
        style={[styles.capsule, { backgroundColor: colors.secondaryContainer }]}
      >
        <Label style={{ color: colors.onSecondaryContainer }}>Touch</Label>
      </Pressable>
      <Readout testID="BTN-51-touched">{`ran on touch down: ${touched} times`}</Readout>
      <Caption>
        unstable_pressDelay 500: the pressed look waits half a second
      </Caption>
      <Pressable
        testID="BTN-51-press-delay"
        accessibilityRole="button"
        unstable_pressDelay={500}
        onPress={() => setDelayed(value => value + 1)}
        style={({ pressed }) => [
          styles.capsule,
          styles.outlined,
          {
            borderColor: colors.outline,
            backgroundColor: pressed ? colors.surfaceContainerHigh : undefined,
          },
        ]}
      >
        <Label>Delayed</Label>
      </Pressable>
      <Readout testID="BTN-51-delayed">{`taps: ${delayed}`}</Readout>
      <Caption>Android: android_ripple, bounded and borderless</Caption>
      <SampleRow>
        <Pressable
          testID="BTN-51-ripple-bounded"
          accessibilityRole="button"
          android_ripple={{ color: colors.outline, borderless: false }}
          onPress={() => ripples.tap('bounded')}
          style={[
            styles.rippleBox,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        >
          <Label>Bounded</Label>
        </Pressable>
        <Pressable
          testID="BTN-51-ripple-borderless"
          accessibilityRole="button"
          accessibilityLabel="Borderless ripple"
          android_ripple={{
            color: colors.outline,
            borderless: true,
            radius: 32,
          }}
          onPress={() => ripples.tap('borderless')}
          style={styles.rippleIcon}
        >
          <Ionicons name="heart-outline" size={24} color={colors.onSurface} />
        </Pressable>
        <Pressable
          testID="BTN-51-ripple-foreground"
          accessibilityRole="button"
          android_ripple={{ color: colors.accent, foreground: true }}
          onPress={() => ripples.tap('foreground')}
          style={[
            styles.rippleBox,
            { backgroundColor: colors.secondaryContainer },
          ]}
        >
          <Label>Foreground</Label>
        </Pressable>
      </SampleRow>
      <Readout testID="BTN-51-ripples">
        {`taps: ${ripples.text(['bounded', 'borderless', 'foreground'])}`}
      </Readout>
    </Element>
  );
}

// MARK: - BTN-52

export function SystemButtons() {
  const colors = useColors();
  const taps = useTapCounts();
  return (
    <Element
      id="BTN-52"
      title="System buttons"
      note="React Native's own Button is not a native button: React Native builds it from a touchable and a text. Android draws a filled box with capitals, iOS blue text."
    >
      <Caption>title only</Caption>
      <View testID="BTN-52-default-box">
        <Button
          testID="BTN-52-default"
          title="Add to bag"
          onPress={() => taps.tap('default')}
        />
      </View>
      <Caption>color</Caption>
      <View testID="BTN-52-color-box">
        <Button
          testID="BTN-52-color"
          title="Buy now"
          color={colors.accent}
          onPress={() => taps.tap('color')}
        />
      </View>
      <Caption>disabled</Caption>
      <View testID="BTN-52-disabled-box">
        <Button
          testID="BTN-52-disabled"
          title="Sold out"
          disabled
          onPress={() => taps.tap('disabled')}
        />
      </View>
      <Readout testID="BTN-52-taps">{`taps: ${taps.text([
        'default',
        'color',
        'disabled',
      ])}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-R01

export function OpacityTouchables() {
  const colors = useColors();
  const taps = useTapCounts();
  const box = [styles.touchBox, { backgroundColor: colors.primary }];
  return (
    <Element
      id="BTN-R01"
      title="TouchableOpacity"
      note="The button fades while it is pressed, by changing the opacity of its own native view."
    >
      <SampleRow>
        <TouchableOpacity
          testID="BTN-R01-strong"
          accessibilityRole="button"
          activeOpacity={0.2}
          onPress={() => taps.tap('0.2')}
          style={box}
        >
          <Label style={{ color: colors.onPrimary }}>activeOpacity 0.2</Label>
        </TouchableOpacity>
        <TouchableOpacity
          testID="BTN-R01-light"
          accessibilityRole="button"
          activeOpacity={0.8}
          onPress={() => taps.tap('0.8')}
          style={box}
        >
          <Label style={{ color: colors.onPrimary }}>activeOpacity 0.8</Label>
        </TouchableOpacity>
        <TouchableOpacity
          testID="BTN-R01-disabled"
          accessibilityRole="button"
          disabled
          onPress={() => taps.tap('disabled')}
          style={[box, styles.dimmed]}
        >
          <Label style={{ color: colors.onPrimary }}>Disabled</Label>
        </TouchableOpacity>
      </SampleRow>
      <Readout testID="BTN-R01-taps">{`taps: ${taps.text([
        '0.2',
        '0.8',
        'disabled',
      ])}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-R02

export function HighlightTouchable() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  return (
    <Element
      id="BTN-R02"
      title="TouchableHighlight"
      note="It takes one child. While it is pressed, the underlayColor shows through the child, which is dimmed."
    >
      <TouchableHighlight
        testID="BTN-R02-button"
        accessibilityRole="button"
        underlayColor={colors.accent}
        onPress={() => setTaps(value => value + 1)}
        style={styles.highlight}
      >
        <View
          style={[
            styles.touchBox,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        >
          <Label>Hold me down</Label>
        </View>
      </TouchableHighlight>
      <Readout testID="BTN-R02-taps">{`taps: ${taps}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-R03

export function WithoutFeedback() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  return (
    <Element
      id="BTN-R03"
      title="TouchableWithoutFeedback"
      note="It adds no view of its own: it hands its touch props and its testID to its child View."
    >
      <TouchableWithoutFeedback
        testID="BTN-R03-button"
        accessibilityRole="button"
        onPress={() => setTaps(value => value + 1)}
      >
        <View
          style={[
            styles.touchBox,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        >
          <Label>Tap me: nothing changes but the count</Label>
        </View>
      </TouchableWithoutFeedback>
      <Readout testID="BTN-R03-taps">{`taps: ${taps}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-R04

function NativeFeedbackSamples() {
  const colors = useColors();
  const taps = useTapCounts();
  const foreground = TouchableNativeFeedback.canUseNativeForeground();
  const samples = [
    {
      name: 'bounded',
      title: 'Ripple, bounded',
      background: TouchableNativeFeedback.Ripple(colors.accent, false),
    },
    {
      name: 'borderless',
      title: 'Ripple, borderless',
      background: TouchableNativeFeedback.Ripple(colors.accent, true),
    },
    {
      name: 'selectable',
      title: 'SelectableBackground',
      background: TouchableNativeFeedback.SelectableBackground(),
    },
    {
      name: 'selectable-borderless',
      title: 'SelectableBackgroundBorderless',
      background: TouchableNativeFeedback.SelectableBackgroundBorderless(),
    },
  ];
  return (
    <>
      {samples.map(sample => (
        <TouchableNativeFeedback
          key={sample.name}
          testID={`BTN-R04-${sample.name}`}
          accessibilityRole="button"
          background={sample.background}
          onPress={() => taps.tap(sample.name)}
        >
          <View
            style={[
              styles.touchBox,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <Label>{sample.title}</Label>
          </View>
        </TouchableNativeFeedback>
      ))}
      <Caption>
        {foreground
          ? 'useForeground: the ripple is drawn over the child'
          : 'useForeground: this Android version cannot draw a ripple over the child'}
      </Caption>
      <TouchableNativeFeedback
        testID="BTN-R04-foreground"
        accessibilityRole="button"
        useForeground={foreground}
        background={TouchableNativeFeedback.Ripple(colors.onPrimary, false)}
        onPress={() => taps.tap('foreground')}
      >
        <View style={[styles.touchBox, { backgroundColor: colors.primary }]}>
          <Label style={{ color: colors.onPrimary }}>useForeground</Label>
        </View>
      </TouchableNativeFeedback>
      <Readout testID="BTN-R04-taps">{`taps: ${taps.text([
        'bounded',
        'borderless',
        'selectable',
        'selectable-borderless',
        'foreground',
      ])}`}</Readout>
    </>
  );
}

export function NativeFeedback() {
  return (
    <Element
      id="BTN-R04"
      title="TouchableNativeFeedback"
      note="Android's own touch feedback, drawn as the background of the child View."
    >
      {Platform.OS === 'android' ? (
        <NativeFeedbackSamples />
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
    </Element>
  );
}

// MARK: - BTN-R05

export function GestureHandlerButtons() {
  const colors = useColors();
  const taps = useTapCounts();
  const [active, setActive] = useState(false);
  return (
    <Element
      id="BTN-R05"
      title="Gesture Handler buttons"
      note="Native buttons of react-native-gesture-handler. Version 3 marks RectButton, BorderlessButton and BaseButton deprecated in favor of Touchable, shown last. rippleColor is Android only; activeOpacity on these is iOS only."
    >
      <Caption>RectButton: rippleColor, underlayColor, activeOpacity</Caption>
      <RectButton
        testID="BTN-R05-rect"
        rippleColor={colors.accent}
        underlayColor={colors.accent}
        activeOpacity={0.3}
        onPress={() => taps.tap('rect')}
        style={[
          styles.touchBox,
          { backgroundColor: colors.surfaceContainerHigh },
        ]}
      >
        <Label>RectButton</Label>
      </RectButton>
      <Caption>BorderlessButton: rippleColor, activeOpacity</Caption>
      <BorderlessButton
        testID="BTN-R05-borderless"
        rippleColor={colors.accent}
        activeOpacity={0.3}
        onPress={() => taps.tap('borderless')}
        style={styles.rippleIcon}
      >
        <Ionicons name="bookmark-outline" size={24} color={colors.onSurface} />
      </BorderlessButton>
      <Caption>BaseButton: onActiveStateChange</Caption>
      <BaseButton
        testID="BTN-R05-base"
        onActiveStateChange={setActive}
        onPress={() => taps.tap('base')}
        style={[
          styles.touchBox,
          {
            backgroundColor: active
              ? colors.accentContainer
              : colors.surfaceContainerHigh,
          },
        ]}
      >
        <Label>{active ? 'BaseButton, active' : 'BaseButton'}</Label>
      </BaseButton>
      <Caption>
        Touchable: the replacement, with androidRipple and activeOpacity
      </Caption>
      <Touchable
        testID="BTN-R05-touchable"
        androidRipple={{ color: colors.accent }}
        activeOpacity={0.5}
        onPress={() => taps.tap('touchable')}
        style={[styles.touchBox, { backgroundColor: colors.primary }]}
      >
        <Label style={{ color: colors.onPrimary }}>Touchable</Label>
      </Touchable>
      <Readout testID="BTN-R05-taps">{`taps: ${taps.text([
        'rect',
        'borderless',
        'base',
        'touchable',
      ])}`}</Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  capsule: {
    alignSelf: 'flex-start',
    paddingHorizontal: 20,
    paddingVertical: 12,
    borderRadius: 999,
  },
  outlined: {
    borderWidth: 1,
  },
  rippleBox: {
    paddingHorizontal: 16,
    paddingVertical: 12,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  rippleIcon: {
    width: 48,
    height: 48,
    alignItems: 'center',
    justifyContent: 'center',
  },
  touchBox: {
    alignSelf: 'flex-start',
    paddingHorizontal: 16,
    paddingVertical: 12,
    borderRadius: radius.small,
  },
  dimmed: {
    opacity: 0.4,
  },
  highlight: {
    borderRadius: radius.small,
  },
});
