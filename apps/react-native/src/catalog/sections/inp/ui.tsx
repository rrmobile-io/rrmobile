import React from 'react';
import {
  Pressable,
  StyleSheet,
  Text,
  TextInput,
  TextInputProps,
  TextProps,
  View,
} from 'react-native';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// Small parts the rows of the Text input section share.

export type FieldRef = React.ComponentRef<typeof TextInput>;

/**
 * A TextInput in the catalog's look: a thin frame, the theme's colors. Android's underline is
 * turned off here; INP-01 shows it on purpose. Every prop can be overridden.
 */
export function Field({
  style,
  ref,
  ...props
}: TextInputProps & { ref?: React.Ref<FieldRef> }) {
  const colors = useColors();
  return (
    <TextInput
      ref={ref}
      placeholderTextColor={colors.onSurfaceVariant}
      underlineColorAndroid="transparent"
      {...props}
      style={[
        styles.field,
        {
          color: colors.onSurface,
          borderColor: colors.outline,
          backgroundColor: colors.surfaceContainerLowest,
        },
        style,
      ]}
    />
  );
}

/** Body text in the theme's color. */
export function Body({ style, ...props }: TextProps) {
  const colors = useColors();
  return (
    <Text
      {...props}
      style={[type.bodyMedium, { color: colors.onSurface }, style]}
    />
  );
}

/** A small label above a field. */
export function FieldLabel({ children }: { children: React.ReactNode }) {
  const colors = useColors();
  return (
    <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
      {children}
    </Text>
  );
}

/** A small outlined button that runs one action of a sample. */
export function SmallButton({
  testID,
  title,
  onPress,
}: {
  testID: string;
  title: string;
  onPress: () => void;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [
        styles.button,
        { borderColor: colors.outline },
        pressed && { backgroundColor: colors.surfaceContainerHigh },
      ]}
    >
      <Text style={[type.labelLarge, { color: colors.onSurface }]}>
        {title}
      </Text>
    </Pressable>
  );
}

/** Buttons side by side. */
export function ButtonRow({ children }: { children: React.ReactNode }) {
  return <View style={styles.buttonRow}>{children}</View>;
}

/** Fields two by two, for the long lists of INP-06 and INP-09. */
export function FieldGrid({ children }: { children: React.ReactNode }) {
  return <View style={styles.grid}>{children}</View>;
}

export const fieldStyles = StyleSheet.create({
  half: {
    width: '48%',
    fontSize: 13,
  },
});

const styles = StyleSheet.create({
  field: {
    alignSelf: 'stretch',
    fontSize: 15,
    borderWidth: 1,
    borderRadius: radius.small,
    paddingHorizontal: 12,
    paddingVertical: 10,
  },
  button: {
    borderWidth: 1,
    borderRadius: radius.small,
    paddingHorizontal: 14,
    paddingVertical: 8,
  },
  buttonRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  grid: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    flexWrap: 'wrap',
    justifyContent: 'space-between',
    rowGap: 8,
  },
});
