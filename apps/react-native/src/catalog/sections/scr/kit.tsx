import React, { useSyncExternalStore } from 'react';
import {
  Image,
  Pressable,
  StyleProp,
  StyleSheet,
  Switch,
  Text,
  View,
  ViewStyle,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// Small parts shared by the SCR, NAV and OVL sections: buttons, a switch with a label, chips,
// a box for a sample that scrolls by itself, and the shop's product names.

/** The 24 products of the shop, by number, with the names and brands of apps/ios. */
export const products: { name: string; brand: string }[] = [
  { name: 'Polka Bloom Dress', brand: 'Velloro' },
  { name: 'Palm Shadow Maxi Dress', brand: 'Velloro' },
  { name: 'Linen Button Midi', brand: 'Oakmere' },
  { name: 'Sage Tiered Mini', brand: 'Larkline' },
  { name: 'Check Bow Dress', brand: 'Larkline' },
  { name: 'Night Garden Gown', brand: 'Quillon' },
  { name: 'Scarlet Corset Gown', brand: 'Quillon' },
  { name: 'Noir Corset Gown', brand: 'Quillon' },
  { name: 'Pin Dot Prom Dress', brand: 'Velloro' },
  { name: 'Gingham Oxford Shirt', brand: 'Tesselmark' },
  { name: 'Buffalo Check Overshirt', brand: 'Brunnow' },
  { name: 'Hibiscus Camp Shirt', brand: 'Tesselmark' },
  { name: 'Moss Plaid Shirt', brand: 'Brunnow' },
  { name: 'Cherry Patent Pumps', brand: 'Oakmere' },
  { name: 'Cobalt Tote', brand: 'Larkline' },
  { name: 'Cloud Drawstring Backpack', brand: 'Brunnow' },
  { name: 'City Satchel', brand: 'Quillon' },
  { name: 'Browline Sunglasses', brand: 'Tesselmark' },
  { name: 'Gradient Aviators', brand: 'Tesselmark' },
  { name: 'Mint Pilot Sunglasses', brand: 'Larkline' },
  { name: 'Ice Shield Sunglasses', brand: 'Velloro' },
  { name: 'Emerald Drop Earrings', brand: 'Quillon' },
  { name: 'Checkerboard Hoop Earrings', brand: 'Velloro' },
  { name: 'Monstera Leaf Earrings', brand: 'Larkline' },
];

/** A button with an outline, as the other sections' bordered buttons. */
export function DemoButton({
  testID,
  title,
  onPress,
  filled = false,
  disabled = false,
}: {
  testID: string;
  title: string;
  onPress: () => void;
  filled?: boolean;
  disabled?: boolean;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [
        styles.button,
        filled
          ? { backgroundColor: colors.primary, borderColor: colors.primary }
          : { borderColor: colors.outline },
        pressed && styles.pressed,
        disabled && styles.disabled,
      ]}
    >
      <Text
        style={[
          type.labelLarge,
          { color: filled ? colors.onPrimary : colors.onSurface },
        ]}
      >
        {title}
      </Text>
    </Pressable>
  );
}

/** A button that opens one of the catalog's demo screens. Its testID is the demo's ID. */
export function OpenDemo({ id, title }: { id: string; title: string }) {
  const navigation = useNavigation();
  return (
    <DemoButton
      testID={id}
      title={`${title}  ›`}
      onPress={() => navigation.navigate('CatalogDemo', { id })}
    />
  );
}

/** A switch with its label beside it. */
export function LabeledSwitch({
  testID,
  label,
  value,
  onValueChange,
}: {
  testID: string;
  label: string;
  value: boolean;
  onValueChange: (value: boolean) => void;
}) {
  const colors = useColors();
  return (
    <View style={styles.switchRow}>
      <Switch
        testID={testID}
        value={value}
        onValueChange={onValueChange}
        trackColor={{ true: colors.primary }}
      />
      <Text style={[type.bodyMedium, styles.flex, { color: colors.onSurface }]}>
        {label}
      </Text>
    </View>
  );
}

/** One choice of a few, as chips. Each chip's testID is the group's, then the option's. */
export function Choice<T extends string>({
  testID,
  options,
  value,
  onChange,
}: {
  testID: string;
  options: readonly T[];
  value: T;
  onChange: (value: T) => void;
}) {
  const colors = useColors();
  return (
    <View testID={testID} style={styles.chips}>
      {options.map(option => {
        const selected = option === value;
        return (
          <Pressable
            key={option}
            testID={`${testID}-${option
              .toLowerCase()
              .replace(/\W+/g, '-')
              .replace(/^-|-$/g, '')}`}
            accessibilityRole="radio"
            accessibilityState={{ selected }}
            onPress={() => onChange(option)}
            style={[
              styles.chip,
              selected
                ? {
                    backgroundColor: colors.primary,
                    borderColor: colors.primary,
                  }
                : { borderColor: colors.outline },
            ]}
          >
            <Text
              style={[
                type.labelMedium,
                { color: selected ? colors.onPrimary : colors.onSurface },
              ]}
            >
              {option}
            </Text>
          </Pressable>
        );
      })}
    </View>
  );
}

/** A box of a fixed height with an outline, for a sample that scrolls by itself. */
export function Box({
  height,
  testID,
  style,
  children,
}: {
  height: number;
  testID?: string;
  style?: StyleProp<ViewStyle>;
  children: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      style={[
        styles.box,
        { height, borderColor: colors.outlineVariant },
        style,
      ]}
    >
      {children}
    </View>
  );
}

/** A row of a list: its number and a word. */
export function NumberedRow({
  number,
  text = 'Row',
}: {
  number: number;
  text?: string;
}) {
  const colors = useColors();
  return (
    <View
      testID={`row-${number}`}
      style={[styles.numberedRow, { borderBottomColor: colors.outlineVariant }]}
    >
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
        {`${text} ${number}`}
      </Text>
    </View>
  );
}

/**
 * One of 1,000 rows of four kinds, as in apps/ios: one line, two lines, a value or a photo. The
 * kind changes with the number, so a recycled cell is rarely given the same kind twice.
 */
export function MixedRow({ number }: { number: number }) {
  const colors = useColors();
  const kind = number % 4;
  const uri = productImage((Math.floor(number / 4) % 24) + 1);
  return (
    <View
      testID={`row-${number}`}
      style={[styles.mixedRow, { borderBottomColor: colors.outlineVariant }]}
    >
      {kind === 0 && uri ? (
        <Image
          source={{ uri }}
          style={[
            styles.thumb,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        />
      ) : null}
      <View style={styles.flex}>
        <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
          {kind === 1
            ? `Row ${number}: one line of text`
            : kind === 2
            ? `Row ${number}: two lines`
            : kind === 3
            ? `Row ${number}: a value`
            : `Row ${number}: a photo`}
        </Text>
        {kind === 2 ? (
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            The second line is smaller and quieter
          </Text>
        ) : null}
      </View>
      {kind === 3 ? (
        <Text style={[type.bodyLarge, { color: colors.onSurfaceVariant }]}>
          {`$${number * 3}.00`}
        </Text>
      ) : null}
    </View>
  );
}

/** A full screen with the theme's background, for a demo. */
export function DemoPage({
  testID,
  children,
  style,
}: {
  testID: string;
  children: React.ReactNode;
  style?: StyleProp<ViewStyle>;
}) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      style={[styles.flex, { backgroundColor: colors.background }, style]}
    >
      {children}
    </View>
  );
}

/**
 * A number kept outside React, for counts that change while a list renders, such as the cells
 * that exist. Reading it through useCount re-renders only the readout, not the list.
 */
export function createCounter() {
  let value = 0;
  const listeners = new Set<() => void>();
  const notify = () => listeners.forEach(listener => listener());
  return {
    add(amount: number) {
      value += amount;
      notify();
    },
    reset() {
      value = 0;
      notify();
    },
    subscribe(listener: () => void) {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    get: () => value,
  };
}

export type Counter = ReturnType<typeof createCounter>;

export function useCount(counter: Counter): number {
  return useSyncExternalStore(counter.subscribe, counter.get);
}

const styles = StyleSheet.create({
  button: {
    minHeight: 40,
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: radius.small,
    borderWidth: 1,
    justifyContent: 'center',
    alignItems: 'center',
  },
  pressed: {
    opacity: 0.6,
  },
  disabled: {
    opacity: 0.4,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    alignSelf: 'stretch',
    paddingVertical: 4,
  },
  flex: {
    flex: 1,
  },
  chips: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  chip: {
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderRadius: radius.large,
    borderWidth: 1,
  },
  box: {
    alignSelf: 'stretch',
    borderWidth: 1,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  numberedRow: {
    paddingHorizontal: 12,
    paddingVertical: 10,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  mixedRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    minHeight: 56,
    paddingHorizontal: 20,
    paddingVertical: 8,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  thumb: {
    width: 44,
    height: 44,
    borderRadius: radius.extraSmall,
  },
});
