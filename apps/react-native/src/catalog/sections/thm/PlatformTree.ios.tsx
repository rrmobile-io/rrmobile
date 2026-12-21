import React from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// THM-R01, third way: Metro picks this file on iOS and PlatformTree.android.tsx on Android.
// The iOS tree is a row: an icon, a title and a value.

export function PlatformTree() {
  const colors = useColors();
  return (
    <View
      testID="THM-R01-file"
      style={[styles.row, { backgroundColor: colors.surfaceContainerLow }]}
    >
      <Ionicons name="logo-apple" size={20} color={colors.onSurface} />
      <Text style={[type.bodyMedium, styles.fill, { color: colors.onSurface }]}>
        From PlatformTree.ios.tsx
      </Text>
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        a row
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    padding: 10,
    borderRadius: radius.small,
  },
  fill: {
    flex: 1,
  },
});
