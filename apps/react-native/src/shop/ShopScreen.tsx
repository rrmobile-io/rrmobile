import React from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { useColors } from '../settings/Settings';
import { type } from '../theme/type';

/** The shop's flow. It comes in a later batch; until then this screen says so. */
export function ShopScreen() {
  const colors = useColors();
  return (
    <View testID="SHOP" style={[styles.page, { backgroundColor: colors.background }]}>
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>The shop is not built yet</Text>
      <Text style={[type.bodyMedium, styles.text, { color: colors.onSurfaceVariant }]}>
        Its eleven screens, SHP-01 to SHP-11, come in a later batch.
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  text: {
    marginTop: 8,
    textAlign: 'center',
  },
});
