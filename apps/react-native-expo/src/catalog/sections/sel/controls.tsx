import React, { useState } from 'react';
import {
  Image,
  ImageRequireSource,
  Pressable,
  StyleSheet,
  Switch,
  Text,
  TextProps,
  View,
} from 'react-native';
import Slider, { MarkerProps } from '@react-native-community/slider';
import Svg, { Path, Rect } from 'react-native-svg';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';

// Rows SEL-01 to SEL-04 of the Selection controls section: a checkbox and radio buttons of the
// app's own, React Native's Switch and the community Slider.

/** Body text in the theme's color. */
function Body({ style, ...props }: TextProps) {
  const colors = useColors();
  return (
    <Text
      {...props}
      style={[type.bodyLarge, { color: colors.onSurface }, style]}
    />
  );
}

// MARK: - SEL-01

type CheckState = boolean | 'mixed';

/** The box of a checkbox, drawn with react-native-svg: empty, ticked or with a dash. */
function CheckboxBox({
  state,
  disabled,
}: {
  state: CheckState;
  disabled: boolean;
}) {
  const colors = useColors();
  const ink = disabled ? colors.outlineVariant : colors.primary;
  const filled = state !== false;
  return (
    <Svg width={22} height={22} viewBox="0 0 22 22">
      <Rect
        x={1}
        y={1}
        width={20}
        height={20}
        rx={4}
        fill={filled ? ink : 'none'}
        stroke={
          filled ? ink : disabled ? colors.outlineVariant : colors.outline
        }
        strokeWidth={2}
      />
      {state === true ? (
        <Path
          d="M6 11.5l3.5 3.5L16 8"
          stroke={colors.onPrimary}
          strokeWidth={2.2}
          fill="none"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
      ) : null}
      {state === 'mixed' ? (
        <Path
          d="M6.5 11h9"
          stroke={colors.onPrimary}
          strokeWidth={2.2}
          strokeLinecap="round"
        />
      ) : null}
    </Svg>
  );
}

function Checkbox({
  testID,
  state,
  onChange,
  label,
  accessibilityLabel,
  disabled = false,
  indent = false,
}: {
  testID?: string;
  state: CheckState;
  onChange?: () => void;
  /** Drawn beside the box. A checkbox with no label still has an accessibilityLabel. */
  label?: string;
  accessibilityLabel?: string;
  disabled?: boolean;
  indent?: boolean;
}) {
  return (
    <Pressable
      testID={testID}
      accessibilityRole="checkbox"
      accessibilityLabel={accessibilityLabel ?? label}
      accessibilityState={{ checked: state, disabled }}
      disabled={disabled}
      onPress={onChange}
      hitSlop={8}
      style={[styles.choice, indent && styles.indent]}
    >
      <CheckboxBox state={state} disabled={disabled} />
      {label ? (
        <Body style={disabled ? styles.dimmed : undefined}>{label}</Body>
      ) : null}
    </Pressable>
  );
}

export function Checkboxes() {
  const [first, setFirst] = useState(true);
  const [second, setSecond] = useState(false);
  const [email, setEmail] = useState(true);
  const [texts, setTexts] = useState(false);
  const parent: CheckState =
    email && texts ? true : !email && !texts ? false : 'mixed';
  return (
    <Element
      id="SEL-01"
      title="Checkbox, TriStateCheckbox"
      note="React Native has no checkbox. This one is a Pressable around an SVG box, with accessibilityRole checkbox and its state in accessibilityState."
    >
      <Caption>
        Checked and unchecked. A checkbox alone has no text, only a state
      </Caption>
      <View style={styles.inline}>
        <Checkbox
          testID="SEL-01-first"
          state={first}
          accessibilityLabel="First checkbox"
          onChange={() => setFirst(value => !value)}
        />
        <Checkbox
          testID="SEL-01-second"
          state={second}
          accessibilityLabel="Second checkbox"
          onChange={() => setSecond(value => !value)}
        />
      </View>
      <Caption>Disabled: checked, unchecked, mixed</Caption>
      <View style={styles.inline}>
        <Checkbox
          testID="SEL-01-disabled-checked"
          state
          accessibilityLabel="Disabled, checked"
          disabled
        />
        <Checkbox
          testID="SEL-01-disabled-unchecked"
          state={false}
          accessibilityLabel="Disabled, unchecked"
          disabled
        />
        <Checkbox
          testID="SEL-01-disabled-mixed"
          state="mixed"
          accessibilityLabel="Disabled, mixed"
          disabled
        />
      </View>
      <Caption>Mixed: a parent that follows two children</Caption>
      <Checkbox
        testID="SEL-01-parent"
        state={parent}
        label="All order updates"
        onChange={() => {
          const turnOn = parent !== true;
          setEmail(turnOn);
          setTexts(turnOn);
        }}
      />
      <Checkbox
        testID="SEL-01-email"
        state={email}
        label="By email"
        indent
        onChange={() => setEmail(value => !value)}
      />
      <Checkbox
        testID="SEL-01-texts"
        state={texts}
        label="By text message"
        indent
        onChange={() => setTexts(value => !value)}
      />
      <Readout testID="SEL-01-state">{`parent: ${String(parent)}`}</Readout>
    </Element>
  );
}

// MARK: - SEL-02

const deliveries = [
  'Standard delivery',
  'Express delivery',
  'Pick up in store',
];

function RadioButton({
  testID,
  label,
  selected,
  disabled = false,
  onPress,
}: {
  testID: string;
  label: string;
  selected: boolean;
  disabled?: boolean;
  onPress?: () => void;
}) {
  const colors = useColors();
  const ink = disabled
    ? colors.outlineVariant
    : selected
    ? colors.primary
    : colors.outline;
  return (
    <Pressable
      testID={testID}
      accessibilityRole="radio"
      accessibilityLabel={label}
      accessibilityState={{ checked: selected, selected, disabled }}
      disabled={disabled}
      onPress={onPress}
      style={styles.choice}
    >
      <View style={[styles.radioOuter, { borderColor: ink }]}>
        {selected ? (
          <View style={[styles.radioInner, { backgroundColor: ink }]} />
        ) : null}
      </View>
      <Body style={disabled ? styles.dimmed : undefined}>{label}</Body>
    </Pressable>
  );
}

export function RadioButtons() {
  const [selected, setSelected] = useState(0);
  return (
    <Element
      id="SEL-02"
      title="RadioButton"
      note="Radio buttons of the app's own: each has accessibilityRole radio, inside a View with accessibilityRole radiogroup."
    >
      <Caption>A group: one of three, and a disabled option</Caption>
      <View testID="SEL-02-group" accessibilityRole="radiogroup">
        {deliveries.map((option, index) => (
          <RadioButton
            key={option}
            testID={`SEL-02-option-${index}`}
            label={option}
            selected={selected === index}
            onPress={() => setSelected(index)}
          />
        ))}
        <RadioButton
          testID="SEL-02-option-disabled"
          label="Same-day courier (not in your area)"
          selected={false}
          disabled
        />
      </View>
      <Readout testID="SEL-02-selected">{`Selected: ${deliveries[selected]}`}</Readout>
      <Caption>Disabled: selected and unselected</Caption>
      <View style={styles.inline}>
        <RadioButton
          testID="SEL-02-disabled-selected"
          label="On"
          selected
          disabled
        />
        <RadioButton
          testID="SEL-02-disabled-unselected"
          label="Off"
          selected={false}
          disabled
        />
      </View>
    </Element>
  );
}

// MARK: - SEL-03

function LabeledSwitch({
  label,
  children,
}: {
  label: string;
  children: React.ReactNode;
}) {
  return (
    <View style={styles.switchRow}>
      {children}
      <Body>{label}</Body>
    </View>
  );
}

export function Switches() {
  const colors = useColors();
  const [on, setOn] = useState(true);
  const [off, setOff] = useState(false);
  const [tinted, setTinted] = useState(true);
  return (
    <Element
      id="SEL-03"
      title="Switch"
      note="iOS draws a UISwitch; Android a SwitchCompat. ios_backgroundColor is the track's color when the switch is off, on iOS."
    >
      <Caption>On and off</Caption>
      <LabeledSwitch label={`First: ${on ? 'on' : 'off'}`}>
        <Switch
          testID="SEL-03-first"
          accessibilityLabel="First switch"
          value={on}
          onValueChange={setOn}
        />
      </LabeledSwitch>
      <LabeledSwitch label={`Second: ${off ? 'on' : 'off'}`}>
        <Switch
          testID="SEL-03-second"
          accessibilityLabel="Second switch"
          value={off}
          onValueChange={setOff}
        />
      </LabeledSwitch>
      <Caption>Disabled: on and off</Caption>
      <LabeledSwitch label="Disabled, on">
        <Switch testID="SEL-03-disabled-on" value disabled />
      </LabeledSwitch>
      <LabeledSwitch label="Disabled, off">
        <Switch testID="SEL-03-disabled-off" value={false} disabled />
      </LabeledSwitch>
      <Caption>trackColor, thumbColor and ios_backgroundColor</Caption>
      <LabeledSwitch label={`Tinted: ${tinted ? 'on' : 'off'}`}>
        <Switch
          testID="SEL-03-tinted"
          accessibilityLabel="Tinted switch"
          value={tinted}
          onValueChange={setTinted}
          trackColor={{ false: colors.accentContainer, true: colors.accent }}
          thumbColor={tinted ? colors.onAccent : colors.accent}
          ios_backgroundColor={colors.accentContainer}
        />
      </LabeledSwitch>
    </Element>
  );
}

// MARK: - SEL-04

// The slider's typings take a URI source only, so the bundled picture is resolved to one first.
const thumbImage = Image.resolveAssetSource(
  require('./thumb.png') as ImageRequireSource,
);

/** A step marker of the community slider: a dot, filled up to the thumb. Its slider steps by 1. */
function StepDot({ stepMarked, currentValue, index, min }: MarkerProps) {
  const colors = useColors();
  return (
    <View
      style={[
        styles.stepDot,
        {
          backgroundColor:
            stepMarked || min + index <= currentValue
              ? colors.primary
              : colors.outlineVariant,
        },
      ]}
    />
  );
}

export function Sliders() {
  const colors = useColors();
  const [continuous, setContinuous] = useState(0.4);
  const [stepped, setStepped] = useState(40);
  const [tinted, setTinted] = useState(0.5);
  const [image, setImage] = useState(0.3);
  const [inverted, setInverted] = useState(0.7);
  const [size, setSize] = useState(40);
  const [sliding, setSliding] = useState(false);
  const themed = {
    minimumTrackTintColor: colors.primary,
    maximumTrackTintColor: colors.outlineVariant,
    thumbTintColor: colors.primary,
  };
  return (
    <Element
      id="SEL-04"
      title="Slider"
      note="iOS draws a UISlider; Android a SeekBar. Drag a thumb: the readout under it follows."
    >
      <Caption>Continuous</Caption>
      <Slider
        testID="SEL-04-continuous"
        style={styles.slider}
        value={continuous}
        onValueChange={setContinuous}
        onSlidingStart={() => setSliding(true)}
        onSlidingComplete={() => setSliding(false)}
        {...themed}
      />
      <Readout testID="SEL-04-continuous-value">{`${Math.round(
        continuous * 100,
      )}%${sliding ? ', sliding' : ''}`}</Readout>
      <Caption>Stepped, in tens</Caption>
      <Slider
        testID="SEL-04-stepped"
        style={styles.slider}
        minimumValue={0}
        maximumValue={100}
        step={10}
        value={stepped}
        onValueChange={setStepped}
        {...themed}
      />
      <Readout testID="SEL-04-stepped-value">{`value: ${stepped}`}</Readout>
      <Caption>
        minimumTrackTintColor, maximumTrackTintColor, thumbTintColor
      </Caption>
      <Slider
        testID="SEL-04-tinted"
        style={styles.slider}
        value={tinted}
        onValueChange={setTinted}
        minimumTrackTintColor={colors.accent}
        maximumTrackTintColor={colors.accentContainer}
        thumbTintColor={colors.accent}
      />
      <Caption>A thumb image</Caption>
      <Slider
        testID="SEL-04-thumb-image"
        style={styles.slider}
        value={image}
        onValueChange={setImage}
        thumbImage={thumbImage}
        minimumTrackTintColor={colors.accent}
        maximumTrackTintColor={colors.outlineVariant}
      />
      <Caption>inverted: the minimum is on the right</Caption>
      <Slider
        testID="SEL-04-inverted"
        style={styles.slider}
        value={inverted}
        onValueChange={setInverted}
        inverted
        {...themed}
      />
      <Readout testID="SEL-04-inverted-value">{`${Math.round(
        inverted * 100,
      )}%`}</Readout>
      <Caption>Disabled</Caption>
      <Slider
        testID="SEL-04-disabled"
        style={styles.slider}
        value={0.6}
        disabled
        {...themed}
      />
      <Caption>Step markers with their numbers: shoe sizes 36 to 44</Caption>
      <Slider
        testID="SEL-04-markers"
        style={styles.slider}
        minimumValue={36}
        maximumValue={44}
        step={1}
        value={size}
        onValueChange={setSize}
        StepMarker={StepDot}
        renderStepNumber
        {...themed}
      />
      <Readout testID="SEL-04-markers-value">{`size: ${size}`}</Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  choice: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 14,
    paddingVertical: 8,
  },
  indent: {
    marginStart: 32,
  },
  inline: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 20,
  },
  dimmed: {
    opacity: 0.45,
  },
  radioOuter: {
    width: 22,
    height: 22,
    borderRadius: 11,
    borderWidth: 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  radioInner: {
    width: 10,
    height: 10,
    borderRadius: 5,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingVertical: 4,
  },
  slider: {
    alignSelf: 'stretch',
    height: 40,
  },
  stepDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
  },
});
