import React from 'react';
import {
  Pressable,
  StyleProp,
  StyleSheet,
  Switch,
  Text,
  View,
  ViewStyle,
} from 'react-native';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// Small parts the sections SRF, LAY, PRG, THM and SDK share: a plain button, a labeled block
// for layout samples, a quiet band to put a sample on, and a line with a switch.

/** A plain button drawn from a Pressable: filled for the main action, outlined for the rest. */
export function DemoButton({
  testID,
  label,
  onPress,
  filled = false,
  disabled = false,
}: {
  testID?: string;
  label: string;
  onPress?: () => void;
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
        pressed && !filled && { backgroundColor: colors.surfaceContainerHigh },
        pressed && filled && styles.pressed,
        disabled && styles.disabled,
      ]}
    >
      <Text
        style={[
          type.labelLarge,
          { color: filled ? colors.onPrimary : colors.onSurface },
        ]}
      >
        {label}
      </Text>
    </Pressable>
  );
}

/** A colored box with a short label: the thing the layout samples move around. */
export function Block({
  label,
  tone = 'plain',
  style,
  testID,
}: {
  label: string;
  tone?: 'plain' | 'accent' | 'strong';
  style?: StyleProp<ViewStyle>;
  testID?: string;
}) {
  const colors = useColors();
  const fill = {
    plain: colors.surfaceContainerHighest,
    accent: colors.accentContainer,
    strong: colors.primary,
  }[tone];
  const ink = {
    plain: colors.onSurface,
    accent: colors.onAccentContainer,
    strong: colors.onPrimary,
  }[tone];
  return (
    <View
      testID={testID}
      style={[styles.block, { backgroundColor: fill }, style]}
    >
      <Text style={[type.labelMedium, { color: ink }]}>{label}</Text>
    </View>
  );
}

/** A quiet full-width band under a sample, so the space it leaves empty can be seen. */
export function Stage({
  children,
  style,
  testID,
}: {
  children?: React.ReactNode;
  style?: StyleProp<ViewStyle>;
  testID?: string;
}) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      style={[
        styles.stage,
        { backgroundColor: colors.surfaceContainerLow },
        style,
      ]}
    >
      {children}
    </View>
  );
}

/** A line of text with a switch at its end. */
export function SwitchLine({
  testID,
  label,
  value,
  onValueChange,
}: {
  testID?: string;
  label: string;
  value: boolean;
  onValueChange: (value: boolean) => void;
}) {
  const colors = useColors();
  return (
    <View style={styles.switchLine}>
      <Text
        style={[type.bodyLarge, styles.switchText, { color: colors.onSurface }]}
      >
        {label}
      </Text>
      <Switch testID={testID} value={value} onValueChange={onValueChange} />
    </View>
  );
}

/** Body text in the theme's colors. */
export function Body({
  children,
  quiet = false,
  testID,
}: {
  children: React.ReactNode;
  quiet?: boolean;
  testID?: string;
}) {
  const colors = useColors();
  return (
    <Text
      testID={testID}
      style={[
        type.bodyMedium,
        { color: quiet ? colors.onSurfaceVariant : colors.onSurface },
      ]}
    >
      {children}
    </Text>
  );
}

const styles = StyleSheet.create({
  button: {
    paddingHorizontal: 16,
    paddingVertical: 9,
    borderRadius: radius.extraLarge,
    borderWidth: 1,
  },
  pressed: {
    opacity: 0.8,
  },
  disabled: {
    opacity: 0.4,
  },
  block: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: radius.extraSmall,
  },
  stage: {
    alignSelf: 'stretch',
    padding: 8,
    borderRadius: radius.small,
  },
  switchLine: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  switchText: {
    flex: 1,
  },
});
