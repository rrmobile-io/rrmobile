import React from 'react';
import { StyleSheet, Text, View } from 'react-native';
import Animated, { FadeInUp, FadeOut } from 'react-native-reanimated';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import { formatPrice } from '../data/shopData';
import { Totals } from '../data/shopState';

/** Subtotal, discount, delivery and total, one under the other. `tag` starts the testIDs. */
export function TotalsTable({
  totals,
  discountLabel,
  tag,
}: {
  totals: Totals;
  discountLabel?: string;
  tag: string;
}) {
  const colors = useColors();
  const row = (label: string, value: string, color = colors.onSurface) => (
    <View style={styles.row}>
      <Text style={[type.bodyLarge, styles.label, { color }]}>{label}</Text>
      <Text style={[type.bodyLarge, styles.tabular, { color }]}>{value}</Text>
    </View>
  );
  return (
    <View testID={tag} style={styles.table}>
      {row('Subtotal', formatPrice(totals.subtotal))}
      {totals.discount > 0 ? (
        <Animated.View
          testID={`${tag}-discount`}
          entering={FadeInUp.duration(250)}
          exiting={FadeOut.duration(200)}
        >
          {row(
            discountLabel ? `Discount (${discountLabel})` : 'Discount',
            `−${formatPrice(totals.discount)}`,
            colors.accent,
          )}
        </Animated.View>
      ) : null}
      {row(
        'Delivery',
        totals.delivery === 0 ? 'Free' : formatPrice(totals.delivery),
      )}
      <View style={[styles.rule, { backgroundColor: colors.outlineVariant }]} />
      <View style={styles.row}>
        <Text
          style={[type.bodyLarge, styles.label, { color: colors.onSurface }]}
        >
          Total
        </Text>
        <Text
          testID={`${tag}-total`}
          style={[type.titleLarge, styles.tabular, { color: colors.onSurface }]}
        >
          {formatPrice(totals.total)}
        </Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  table: {
    gap: 8,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  label: {
    flex: 1,
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  rule: {
    height: 1,
  },
});
