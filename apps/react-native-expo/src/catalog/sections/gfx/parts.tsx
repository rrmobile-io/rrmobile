import React from 'react';
import { Pressable, StyleSheet, Switch, Text, View } from 'react-native';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// Small parts shared by the rows of sections GFX, ANI, GES and PLC.

/** One small sample with its name under it, for rows that show many variants side by side. */
export function Tile({
  label,
  testID,
  width = 84,
  height = 64,
  children,
}: {
  label: string;
  testID?: string;
  width?: number;
  height?: number;
  children: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <View style={[styles.tile, { width }]}>
      <View
        testID={testID}
        collapsable={false}
        style={[styles.tileContent, { width, height }]}
      >
        {children}
      </View>
      <Text
        style={[
          type.labelSmall,
          styles.tileLabel,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {label}
      </Text>
    </View>
  );
}

/** A switch with its label, for samples that move without end and start off. */
export function RunSwitch({
  label,
  value,
  onValueChange,
  testID,
}: {
  label: string;
  value: boolean;
  onValueChange: (value: boolean) => void;
  testID: string;
}) {
  const colors = useColors();
  return (
    <View style={styles.switchRow}>
      <Switch
        testID={testID}
        value={value}
        onValueChange={onValueChange}
        accessibilityLabel={label}
      />
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
        {label}
      </Text>
    </View>
  );
}

/** An outlined button made of a Pressable, the kind most rows use to do one thing. */
export function DemoButton({
  title,
  onPress,
  testID,
  disabled,
}: {
  title: string;
  onPress: () => void;
  testID: string;
  disabled?: boolean;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [
        styles.button,
        {
          borderColor: colors.outline,
          backgroundColor: pressed
            ? colors.surfaceContainerHigh
            : 'transparent',
          opacity: disabled ? 0.4 : 1,
        },
      ]}
    >
      <Text style={[type.labelLarge, { color: colors.onSurface }]}>
        {title}
      </Text>
    </Pressable>
  );
}

/** A framed notice that stands where a view cannot be shown, such as a map with no key. */
export function Notice({
  title,
  text,
  testID,
}: {
  title: string;
  text: string;
  testID: string;
}) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      collapsable={false}
      style={[
        styles.notice,
        {
          backgroundColor: colors.surfaceContainerLow,
          borderColor: colors.outlineVariant,
        },
      ]}
    >
      <Text style={[type.titleSmall, { color: colors.onSurface }]}>
        {title}
      </Text>
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        {text}
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  tile: {
    alignItems: 'center',
    gap: 6,
    paddingVertical: 4,
  },
  tileContent: {
    alignItems: 'center',
    justifyContent: 'center',
  },
  tileLabel: {
    textAlign: 'center',
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginVertical: 4,
  },
  button: {
    borderWidth: 1,
    borderRadius: radius.extraLarge,
    paddingHorizontal: 16,
    paddingVertical: 8,
    marginVertical: 4,
  },
  notice: {
    alignSelf: 'stretch',
    borderWidth: 1,
    borderRadius: radius.small,
    padding: 16,
    gap: 4,
  },
});
