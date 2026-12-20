import React, { useState } from 'react';
import {
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
  ViewStyle,
} from 'react-native';
import SegmentedControl from '@react-native-segmented-control/segmented-control';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors, useSettings } from '../../../settings/Settings';
import type { Palette } from '../../../theme/colors';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { iconPaths, Label, SvgIcon } from './ui';

// Rows BTN-01 to BTN-05, BTN-10 and BTN-11 of the Buttons section. React Native has no
// Material buttons: each style here is a Pressable with a View and a Text, in the shop's colors.

// MARK: - BTN-01

const kinds = ['filled', 'elevated', 'tonal', 'outlined', 'text'] as const;
type Kind = (typeof kinds)[number];

const kindTitles: Record<Kind, string> = {
  filled: 'Filled',
  elevated: 'Elevated',
  tonal: 'Tonal',
  outlined: 'Outlined',
  text: 'Text',
};

/** The colors of one style: its container, its content and its border, at rest and pressed. */
function kindColors(
  kind: Kind,
  colors: Palette,
  pressed: boolean,
  disabled: boolean,
): { container: string; content: string; border?: string } {
  if (disabled) {
    return {
      container:
        kind === 'outlined' || kind === 'text'
          ? 'transparent'
          : colors.surfaceContainerHighest,
      content: colors.outline,
      border: kind === 'outlined' ? colors.outlineVariant : undefined,
    };
  }
  switch (kind) {
    case 'filled':
      return {
        container: pressed ? colors.secondary : colors.primary,
        content: colors.onPrimary,
      };
    case 'elevated':
      return {
        container: pressed
          ? colors.surfaceContainerHigh
          : colors.surfaceContainerLow,
        content: colors.primary,
      };
    case 'tonal':
      return {
        container: pressed
          ? colors.surfaceContainerHighest
          : colors.secondaryContainer,
        content: colors.onSecondaryContainer,
      };
    case 'outlined':
      return {
        container: pressed ? colors.surfaceContainer : 'transparent',
        content: colors.primary,
        border: colors.outline,
      };
    case 'text':
      return {
        container: pressed ? colors.surfaceContainer : 'transparent',
        content: colors.primary,
      };
  }
}

function KindButton({
  kind,
  testID,
  onPress,
  disabled = false,
  withIcon = false,
  shownPressed = false,
}: {
  kind: Kind;
  testID: string;
  onPress: () => void;
  disabled?: boolean;
  withIcon?: boolean;
  /** Draws the pressed look without a finger, so a still recording shows it. */
  shownPressed?: boolean;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => {
        const look = kindColors(
          kind,
          colors,
          pressed || shownPressed,
          disabled,
        );
        return [
          styles.button,
          kind === 'text' && styles.textButton,
          kind === 'elevated' && !disabled && styles.elevated,
          look.border !== undefined && styles.outlined,
          { backgroundColor: look.container, borderColor: look.border },
        ];
      }}
    >
      {({ pressed }) => {
        const look = kindColors(
          kind,
          colors,
          pressed || shownPressed,
          disabled,
        );
        return (
          <>
            {withIcon ? (
              <Ionicons name="add" size={18} color={look.content} />
            ) : null}
            <Label style={{ color: look.content }}>{kindTitles[kind]}</Label>
          </>
        );
      }}
    </Pressable>
  );
}

export function CommonButtons() {
  const [taps, setTaps] = useState(0);
  const tap = () => setTaps(value => value + 1);
  return (
    <Element
      id="BTN-01"
      title="Button, ElevatedButton, FilledTonalButton, OutlinedButton, TextButton"
      note="The five styles, built from Pressable, View and Text. Hold one down to see it pressed; the row of pressed ones is drawn that way on purpose."
    >
      <Caption>Enabled</Caption>
      <SampleRow>
        {kinds.map(kind => (
          <KindButton
            key={kind}
            kind={kind}
            testID={`BTN-01-${kind}`}
            onPress={tap}
          />
        ))}
      </SampleRow>
      <Caption>Disabled</Caption>
      <SampleRow>
        {kinds.map(kind => (
          <KindButton
            key={kind}
            kind={kind}
            testID={`BTN-01-${kind}-disabled`}
            onPress={tap}
            disabled
          />
        ))}
      </SampleRow>
      <Caption>Pressed</Caption>
      <SampleRow>
        {kinds.map(kind => (
          <KindButton
            key={kind}
            kind={kind}
            testID={`BTN-01-${kind}-pressed`}
            onPress={tap}
            shownPressed
          />
        ))}
      </SampleRow>
      <Caption>With an icon</Caption>
      <SampleRow>
        {kinds.map(kind => (
          <KindButton
            key={kind}
            kind={kind}
            testID={`BTN-01-${kind}-icon`}
            onPress={tap}
            withIcon
          />
        ))}
      </SampleRow>
      <Readout testID="BTN-01-taps">{`Taps: ${taps}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-02

const iconKinds = ['standard', 'filled', 'tonal', 'outlined'] as const;
type IconKind = (typeof iconKinds)[number];

function iconLook(
  kind: IconKind,
  colors: Palette,
  pressed: boolean,
  disabled: boolean,
): { container: string; content: string; border?: string } {
  if (disabled) {
    return {
      container:
        kind === 'filled' || kind === 'tonal'
          ? colors.surfaceContainerHighest
          : 'transparent',
      content: colors.outline,
      border: kind === 'outlined' ? colors.outlineVariant : undefined,
    };
  }
  switch (kind) {
    case 'standard':
      return {
        container: pressed ? colors.surfaceContainer : 'transparent',
        content: colors.onSurfaceVariant,
      };
    case 'filled':
      return {
        container: pressed ? colors.secondary : colors.primary,
        content: colors.onPrimary,
      };
    case 'tonal':
      return {
        container: pressed
          ? colors.surfaceContainerHighest
          : colors.secondaryContainer,
        content: colors.onSecondaryContainer,
      };
    case 'outlined':
      return {
        container: pressed ? colors.surfaceContainer : 'transparent',
        content: colors.onSurfaceVariant,
        border: colors.outline,
      };
  }
}

function IconButton({
  kind,
  testID,
  label,
  path,
  onPress,
  disabled = false,
  selected,
}: {
  kind: IconKind;
  testID: string;
  label: string;
  path: string;
  onPress: () => void;
  disabled?: boolean;
  /** For a toggle: whether it is on. A toggle that is on is drawn in the accent color. */
  selected?: boolean;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole={selected === undefined ? 'button' : 'togglebutton'}
      accessibilityLabel={label}
      accessibilityState={
        selected === undefined ? { disabled } : { disabled, selected }
      }
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => {
        const look = iconLook(kind, colors, pressed, disabled);
        return [
          styles.iconButton,
          look.border !== undefined && styles.outlined,
          {
            backgroundColor:
              selected && kind !== 'standard' && kind !== 'outlined'
                ? colors.accentContainer
                : look.container,
            borderColor: look.border,
          },
        ];
      }}
    >
      {({ pressed }) => {
        const look = iconLook(kind, colors, pressed, disabled);
        const tint =
          selected && kind !== 'filled' && kind !== 'tonal'
            ? colors.accent
            : selected
            ? colors.onAccentContainer
            : look.content;
        return <SvgIcon path={path} color={tint} />;
      }}
    </Pressable>
  );
}

export function IconButtons() {
  const [taps, setTaps] = useState(0);
  return (
    <Element
      id="BTN-02"
      title="IconButton, FilledIconButton, FilledTonalIconButton, OutlinedIconButton"
      note="Buttons with an SVG icon and no text. Each has an accessibilityLabel instead."
    >
      {[false, true].map(disabled => (
        <React.Fragment key={String(disabled)}>
          <Caption>{disabled ? 'Disabled' : 'Enabled'}</Caption>
          <SampleRow>
            {iconKinds.map(kind => (
              <IconButton
                key={kind}
                kind={kind}
                testID={`BTN-02-${kind}${disabled ? '-disabled' : ''}`}
                label="Share"
                path={iconPaths.share}
                disabled={disabled}
                onPress={() => setTaps(value => value + 1)}
              />
            ))}
          </SampleRow>
        </React.Fragment>
      ))}
      <Readout testID="BTN-02-taps">{`Taps: ${taps}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-03

export function IconToggleButtons() {
  const [checked, setChecked] = useState([true, false, true, false]);
  return (
    <Element
      id="BTN-03"
      title="IconToggleButton, FilledIconToggleButton, FilledTonalIconToggleButton, OutlinedIconToggleButton"
      note="Tap a heart to save or unsave. Two start on. Each carries accessibilityState selected."
    >
      <SampleRow>
        {iconKinds.map((kind, index) => (
          <IconButton
            key={kind}
            kind={kind}
            testID={`BTN-03-${kind}`}
            label={checked[index] ? 'Saved' : 'Not saved'}
            path={checked[index] ? iconPaths.heart : iconPaths.heartOutline}
            selected={checked[index]}
            onPress={() =>
              setChecked(current =>
                current.map((value, at) => (at === index ? !value : value)),
              )
            }
          />
        ))}
      </SampleRow>
      <Readout testID="BTN-03-checked">
        {`Checked: ${checked.map(value => (value ? 'yes' : 'no')).join(', ')}`}
      </Readout>
    </Element>
  );
}

// MARK: - BTN-05

const fabSizes: { name: string; box: ViewStyle; icon: number }[] = [
  { name: 'small', box: { width: 40, height: 40, borderRadius: 12 }, icon: 20 },
  {
    name: 'default',
    box: { width: 56, height: 56, borderRadius: 16 },
    icon: 24,
  },
  {
    name: 'medium',
    box: { width: 80, height: 80, borderRadius: 20 },
    icon: 28,
  },
  { name: 'large', box: { width: 96, height: 96, borderRadius: 28 }, icon: 36 },
];

const orders = Array.from(
  { length: 12 },
  (_, index) => `Order RR-${10400 + index}`,
);

export function FloatingButtons() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  return (
    <Element
      id="BTN-05"
      title="FloatingActionButton: small, default, medium, large"
      note="The four sizes float over a list, with position absolute and a boxShadow. Scroll the list: the buttons stay where they are."
    >
      <View
        testID="BTN-05-box"
        style={[styles.fabBox, { backgroundColor: colors.surfaceContainer }]}
      >
        <ScrollView testID="BTN-05-list" nestedScrollEnabled>
          {orders.map(order => (
            <Text
              key={order}
              style={[
                type.bodyLarge,
                styles.order,
                { color: colors.onSurface },
              ]}
            >
              {order}
            </Text>
          ))}
        </ScrollView>
        <View style={styles.fabs} pointerEvents="box-none">
          {fabSizes.map(size => (
            <Pressable
              key={size.name}
              testID={`BTN-05-${size.name}`}
              accessibilityRole="button"
              accessibilityLabel={`Add, ${size.name}`}
              onPress={() => setTaps(value => value + 1)}
              style={({ pressed }) => [
                styles.fab,
                size.box,
                {
                  backgroundColor: pressed
                    ? colors.surfaceContainerHighest
                    : colors.primaryContainer,
                },
              ]}
            >
              <Ionicons
                name="add"
                size={size.icon}
                color={colors.onPrimaryContainer}
              />
            </Pressable>
          ))}
        </View>
      </View>
      <Readout testID="BTN-05-taps">{`Taps: ${taps}`}</Readout>
    </Element>
  );
}

// MARK: - BTN-10

const sizes = ['XS', 'S', 'M', 'L', 'XL'];
const boldWeight = '700';

export function SegmentedButtons() {
  const colors = useColors();
  const { isDark } = useSettings();
  const [size, setSize] = useState(2);
  const [layout, setLayout] = useState(0);
  const [appearance, setAppearance] = useState(0);
  return (
    <Element
      id="BTN-10"
      title="Picker with the segmented style"
      note="iOS draws a UISegmentedControl. On Android the library draws it with React Native views."
    >
      <Caption>Text segments</Caption>
      <SegmentedControl
        testID="BTN-10-text"
        style={styles.segmented}
        values={sizes}
        selectedIndex={size}
        onChange={event => setSize(event.nativeEvent.selectedSegmentIndex)}
        appearance={isDark ? 'dark' : 'light'}
      />
      <Readout testID="BTN-10-text-selected">{`Selected: ${sizes[size]}`}</Readout>
      <Caption>Disabled</Caption>
      <SegmentedControl
        testID="BTN-10-disabled"
        style={styles.segmented}
        values={['S', 'M']}
        selectedIndex={0}
        enabled={false}
        appearance={isDark ? 'dark' : 'light'}
      />
      <Caption>tintColor, with a font style for each state</Caption>
      <SegmentedControl
        testID="BTN-10-tinted"
        style={styles.segmented}
        values={['Grid', 'List', 'Gallery']}
        selectedIndex={layout}
        onValueChange={value =>
          setLayout(['Grid', 'List', 'Gallery'].indexOf(value))
        }
        tintColor={colors.accent}
        fontStyle={{ color: colors.onSurface }}
        activeFontStyle={{ color: colors.onAccent, fontWeight: boldWeight }}
        appearance={isDark ? 'dark' : 'light'}
      />
      <Readout testID="BTN-10-tinted-selected">{`Selected: ${
        ['Grid', 'List', 'Gallery'][layout]
      }`}</Readout>
      <Caption>appearance light and dark, whatever the theme</Caption>
      <SegmentedControl
        testID="BTN-10-light"
        style={styles.segmented}
        values={['Light', 'Fixed']}
        selectedIndex={appearance}
        onChange={event =>
          setAppearance(event.nativeEvent.selectedSegmentIndex)
        }
        appearance="light"
      />
      <SegmentedControl
        testID="BTN-10-dark"
        style={styles.segmented}
        values={['Dark', 'Fixed']}
        selectedIndex={appearance}
        onChange={event =>
          setAppearance(event.nativeEvent.selectedSegmentIndex)
        }
        appearance="dark"
      />
    </Element>
  );
}

// MARK: - BTN-11

export function LargerTouchArea() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  return (
    <Element
      id="BTN-11"
      title="A touch area larger than the drawing"
      note="The icon is 16 points wide. hitSlop makes its touch area 48 points: the dashed box. pressRetentionOffset keeps the press while the finger slides 24 points further out."
    >
      <View style={styles.touchRow}>
        <View style={styles.touchArea}>
          <Pressable
            testID="BTN-11-button"
            accessibilityRole="button"
            accessibilityLabel="Close"
            hitSlop={16}
            pressRetentionOffset={24}
            onPress={() => setTaps(value => value + 1)}
            style={styles.smallIcon}
          >
            <Ionicons name="close" size={16} color={colors.onSurface} />
          </Pressable>
          <View
            pointerEvents="none"
            style={[styles.dashed, { borderColor: colors.outline }]}
          />
        </View>
        <Readout testID="BTN-11-taps">{`Taps: ${taps}`}</Readout>
      </View>
    </Element>
  );
}

const styles = StyleSheet.create({
  button: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    minHeight: 40,
    paddingHorizontal: 20,
    borderRadius: radius.large,
  },
  textButton: {
    paddingHorizontal: 12,
  },
  elevated: {
    boxShadow: '0px 1px 3px rgba(0, 0, 0, 0.3)',
  },
  outlined: {
    borderWidth: 1,
  },
  iconButton: {
    width: 44,
    height: 44,
    borderRadius: 22,
    alignItems: 'center',
    justifyContent: 'center',
  },
  fabBox: {
    alignSelf: 'stretch',
    height: 300,
    borderRadius: radius.large,
    overflow: 'hidden',
  },
  order: {
    paddingHorizontal: 20,
    paddingVertical: 16,
  },
  fabs: {
    position: 'absolute',
    right: 12,
    bottom: 12,
    flexDirection: 'row',
    alignItems: 'flex-end',
    gap: 8,
  },
  fab: {
    alignItems: 'center',
    justifyContent: 'center',
    boxShadow: '0px 3px 6px rgba(0, 0, 0, 0.3)',
  },
  segmented: {
    alignSelf: 'stretch',
    height: 36,
  },
  touchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 24,
  },
  touchArea: {
    width: 48,
    height: 48,
    alignItems: 'center',
    justifyContent: 'center',
  },
  smallIcon: {
    width: 16,
    height: 16,
  },
  dashed: {
    ...StyleSheet.absoluteFill,
    borderWidth: 1,
    borderStyle: 'dashed',
  },
});
