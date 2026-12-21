import React from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import LottieView from 'lottie-react-native';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import { customer, Order } from '../data/shopAccount';
import { formatPrice } from '../data/shopData';
import { useShop } from '../data/shopState';
import { OutlinedButton, PrimaryButton } from '../components/ShopComponents';

/**
 * What the checkout shows once the order is placed: a Lottie animation that plays once
 * (catalog row PLC-07), the order number, and the way back to the shop. A recorder gets no
 * structure from a Lottie view: it must show a placeholder.
 */
export function OrderConfirmation({
  order,
  onContinueShopping,
  onViewOrders,
}: {
  order: Order;
  onContinueShopping: () => void;
  onViewOrders: () => void;
}) {
  const colors = useColors();
  const shop = useShop();
  return (
    <ScrollView
      testID="SHP-09-confirmation"
      contentContainerStyle={styles.content}
    >
      <View
        testID="SHP-09-animation"
        accessibilityElementsHidden
        importantForAccessibility="no-hide-descendants"
      >
        <LottieView
          source={require('../assets/order_confirmed.json')}
          autoPlay
          loop={false}
          // The animation's own colours are replaced by the theme's.
          colorFilters={[
            { keypath: 'circle', color: colors.primary },
            { keypath: 'ring', color: colors.primary },
            { keypath: 'check', color: colors.onPrimary },
          ]}
          style={styles.animation}
        />
      </View>
      <Text
        style={[type.headlineMedium, styles.title, { color: colors.onSurface }]}
      >
        {shop.signedIn ? `Thank you, ${customer.firstName}` : 'Thank you'}
      </Text>
      <Text
        testID="SHP-09-order-number"
        style={[type.bodyLarge, styles.line, { color: colors.onSurface }]}
      >
        {`Order ${order.number} is confirmed: ${
          order.itemCount
        } items, ${formatPrice(order.total)}.`}
      </Text>
      <Text
        style={[
          type.bodyMedium,
          styles.smallLine,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {shop.signedIn
          ? `A receipt is on its way to ${customer.email}.`
          : 'Keep the order number to track it.'}
      </Text>
      <PrimaryButton
        testID="SHP-09-continue-shopping"
        title="Continue shopping"
        onPress={onContinueShopping}
        style={styles.firstButton}
      />
      {shop.signedIn ? (
        <OutlinedButton
          testID="SHP-09-view-orders"
          title="See your orders"
          onPress={onViewOrders}
          style={styles.secondButton}
        />
      ) : null}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  content: {
    alignItems: 'center',
    padding: 32,
  },
  animation: {
    width: 180,
    height: 180,
  },
  title: {
    marginTop: 16,
    textAlign: 'center',
  },
  line: {
    marginTop: 8,
    textAlign: 'center',
  },
  smallLine: {
    marginTop: 4,
    textAlign: 'center',
  },
  firstButton: {
    alignSelf: 'stretch',
    marginTop: 32,
  },
  secondButton: {
    alignSelf: 'stretch',
    marginTop: 8,
  },
});
