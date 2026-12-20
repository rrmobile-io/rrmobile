import React from 'react';
import {
  Pressable,
  StyleSheet,
  Switch,
  Text,
  TextProps,
  View,
} from 'react-native';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// Small parts the rows of the Text section share.

/** The paragraph the other apps' TXT rows show, word for word. */
export const longText =
  'The court sneaker returns in full-grain leather with a stitched cupsole, ' +
  'a padded collar and waxed cotton laces. Made in small batches, numbered by hand.';

/** Body text in the theme's color, so a sample reads in light and dark. */
export function Body({ style, ...props }: TextProps) {
  const colors = useColors();
  return (
    <Text
      {...props}
      style={[type.bodyMedium, { color: colors.onSurface }, style]}
    />
  );
}

/** A switch with its label, for the samples that move without end. It starts off. */
export function RunSwitch({
  testID,
  label = 'Running',
  value,
  onValueChange,
}: {
  testID: string;
  label?: string;
  value: boolean;
  onValueChange: (value: boolean) => void;
}) {
  return (
    <View style={styles.switchRow}>
      <Switch
        testID={testID}
        accessibilityLabel={label}
        value={value}
        onValueChange={onValueChange}
      />
      <Body>{label}</Body>
    </View>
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

const styles = StyleSheet.create({
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  button: {
    borderWidth: 1,
    borderRadius: radius.small,
    paddingHorizontal: 14,
    paddingVertical: 8,
  },
});
