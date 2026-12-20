import React from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';

// THM-R01, third way: Metro picks this file on Android and PlatformTree.ios.tsx on iOS.
// The Android tree is a column: an icon over two lines of text, in a card with a border.

export function PlatformTree() {
  const colors = useColors();
  return (
    <View
      testID="THM-R01-file"
      style={[styles.column, { borderColor: colors.outline }]}
    >
      <Ionicons name="logo-android" size={24} color={colors.onSurface} />
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
        From PlatformTree.android.tsx
      </Text>
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        a column
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  column: {
    alignItems: 'flex-start',
    gap: 4,
    padding: 10,
    borderWidth: 1,
    borderRadius: radius.small,
  },
});
