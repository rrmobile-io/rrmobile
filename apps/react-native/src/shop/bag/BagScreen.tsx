import React, { useRef, useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import ReanimatedSwipeable, {
  SwipeableMethods,
  SwipeDirection,
} from 'react-native-gesture-handler/ReanimatedSwipeable';
import Animated, {
  css,
  FadeIn,
  FadeOut,
  LinearTransition,
} from 'react-native-reanimated';
import { RRUnmask } from '../../sdk/Markers';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  findPromoCode,
  freeDeliveryFrom,
  promoCodes,
} from '../data/shopAccount';
import { formatPrice, productPhotos } from '../data/shopData';
import {
  BagLine,
  lineProduct,
  lineTotal,
  totals as totalsOf,
  useShop,
  useShopStore,
} from '../data/shopState';
import {
  photoTag,
  QuantityStepper,
  ShopImage,
} from '../components/ProductViews';
import {
  EmptyState,
  PrimaryButton,
  ShopField,
  TextButton,
} from '../components/ShopComponents';
import { ShopSnackbar, useSnackbar } from '../components/Snackbar';
import { TotalsTable } from '../components/TotalsTable';
import { TabScreenProps, useShopFlow } from '../navigation';

/**
 * SHP-08: the bag.
 *
 * For a recorder: a list whose rows can be swiped both ways (catalog row GES-07), rows that
 * leave and come back with Undo, numbers that change, a progress bar, a field whose text is not
 * private (a promo code, inside RRUnmask), and a state with nothing in it.
 */
export function BagScreen({ navigation }: TabScreenProps<'Bag'>) {
  const colors = useColors();
  const shop = useShop();
  const store = useShopStore();
  const flow = useShopFlow();
  const snackbar = useSnackbar();
  const totals = totalsOf(shop);

  /** Takes a row out of the bag, into the wishlist when it is saved, and offers Undo. */
  const takeOut = (line: BagLine, saved: boolean) => {
    const removed = store.removeFromBag(line.id);
    if (!removed) {
      return;
    }
    const wasFavorite = store.isFavorite(line.productNumber);
    if (saved && !wasFavorite) {
      store.toggleFavorite(line.productNumber);
    }
    const name = lineProduct(line).name;
    snackbar.show({
      message: saved ? `Saved ${name} for later.` : `Removed ${name}.`,
      actionTitle: 'Undo',
      action: () => {
        store.restoreToBag(removed.index, removed.line);
        if (saved && !wasFavorite) {
          store.toggleFavorite(line.productNumber);
        }
      },
      seconds: 6,
    });
  };

  const snackbarView = (
    <ShopSnackbar notice={snackbar.notice} onClear={snackbar.clear} />
  );

  if (shop.bag.length === 0) {
    return (
      <Animated.View
        testID="SHP-08"
        entering={FadeIn.duration(250)}
        style={[styles.page, { backgroundColor: colors.background }]}
      >
        <EmptyState
          testID="SHP-08-empty"
          icon="bag-outline"
          title="Your bag is empty"
          text="Things you add to your bag show up here."
          action={
            <PrimaryButton
              testID="SHP-08-start-shopping"
              title="Start shopping"
              onPress={() => flow.showTab('HomeTab')}
              style={styles.startShopping}
            />
          }
        />
        {/* Undo stays on offer after the last row leaves. */}
        <View style={styles.snackbarBottom} pointerEvents="box-none">
          {snackbarView}
        </View>
      </Animated.View>
    );
  }

  return (
    <View
      testID="SHP-08"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <Animated.FlatList
        testID="SHP-08-list"
        data={shop.bag}
        keyExtractor={line => String(line.id)}
        itemLayoutAnimation={LinearTransition.duration(250)}
        keyboardDismissMode="interactive"
        keyboardShouldPersistTaps="handled"
        ListHeaderComponent={
          <Text
            style={[
              type.bodyMedium,
              styles.count,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {shop.bagCount === 1 ? '1 item' : `${shop.bagCount} items`}
          </Text>
        }
        renderItem={({ item }) => (
          <SwipeableBagRow
            line={item}
            onSave={() => takeOut(item, true)}
            onRemove={() => takeOut(item, false)}
            onOpen={() =>
              navigation.push('Details', {
                number: item.productNumber,
                from: `bag-${item.id}`,
              })
            }
          />
        )}
        ListFooterComponent={
          <View style={styles.footer}>
            <FreeDeliveryHint amount={totals.subtotal - totals.discount} />
            <PromoCodeField />
            <TotalsTable
              totals={totals}
              discountLabel={shop.promoCode?.code}
              tag="SHP-08-totals"
            />
          </View>
        }
      />
      {/* The bar above the tabs, with the snackbar right above it. The snackbar is a sibling of
          the bar, after it, so that 100% is the whole bar and the bar never draws over it. */}
      <View>
        <View
          style={[
            styles.bar,
            {
              backgroundColor: colors.surfaceContainerLow,
              borderTopColor: colors.outlineVariant,
            },
          ]}
        >
          <View style={styles.barTotal}>
            <Text
              style={[type.labelMedium, { color: colors.onSurfaceVariant }]}
            >
              Total
            </Text>
            <Text
              testID="SHP-08-bar-total"
              style={[
                type.titleLarge,
                styles.tabular,
                { color: colors.onSurface },
              ]}
            >
              {formatPrice(totals.total)}
            </Text>
          </View>
          <PrimaryButton
            testID="SHP-08-checkout"
            title="Check out"
            icon="lock-closed-outline"
            onPress={() => navigation.push('Checkout')}
            style={styles.checkout}
          />
        </View>
        <View style={styles.snackbarSlot} pointerEvents="box-none">
          {snackbarView}
        </View>
      </View>
    </View>
  );
}

/** A bag row in a swipeable: from the start edge to save it, from the end edge to remove it. */
function SwipeableBagRow({
  line,
  onSave,
  onRemove,
  onOpen,
}: {
  line: BagLine;
  onSave: () => void;
  onRemove: () => void;
  onOpen: () => void;
}) {
  const colors = useColors();
  const swipeable = useRef<SwipeableMethods>(null);
  return (
    <Animated.View exiting={FadeOut.duration(200)}>
      <ReanimatedSwipeable
        ref={swipeable}
        friction={1.5}
        leftThreshold={80}
        rightThreshold={80}
        overshootFriction={8}
        // Swiped far enough, the row acts at once, as a full swipe does on iOS.
        onSwipeableOpen={direction =>
          direction === SwipeDirection.RIGHT ? onSave() : onRemove()
        }
        renderLeftActions={() => (
          <SwipeAction
            title="Save for later"
            icon="heart"
            background={colors.accent}
            foreground={colors.onAccent}
            testID={`SHP-08-row-${line.id}-save`}
            onPress={onSave}
          />
        )}
        renderRightActions={() => (
          <SwipeAction
            title="Remove"
            icon="trash-outline"
            background={colors.error}
            foreground={colors.onError}
            testID={`SHP-08-row-${line.id}-swipe-remove`}
            onPress={onRemove}
          />
        )}
      >
        <BagRow line={line} onRemove={onRemove} onOpen={onOpen} />
      </ReanimatedSwipeable>
    </Animated.View>
  );
}

function SwipeAction({
  title,
  icon,
  background,
  foreground,
  testID,
  onPress,
}: {
  title: string;
  icon: 'heart' | 'trash-outline';
  background: string;
  foreground: string;
  testID: string;
  onPress: () => void;
}) {
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={title}
      onPress={onPress}
      style={[styles.swipeAction, { backgroundColor: background }]}
    >
      <Ionicons name={icon} size={22} color={foreground} />
      <Text style={[type.labelMedium, { color: foreground }]}>{title}</Text>
    </Pressable>
  );
}

/** One product in the bag: photo, what it is, its price, a remove button and the quantity. */
function BagRow({
  line,
  onRemove,
  onOpen,
}: {
  line: BagLine;
  onRemove: () => void;
  onOpen: () => void;
}) {
  const colors = useColors();
  const store = useShopStore();
  const product = lineProduct(line);
  const from = `bag-${line.id}`;
  return (
    <View
      testID={`SHP-08-row-${line.id}`}
      style={[styles.row, { backgroundColor: colors.background }]}
    >
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={product.name}
        onPress={onOpen}
        style={({ pressed }) => pressed && styles.pressed}
      >
        <ShopImage
          uri={productPhotos(product)[0]}
          padding={6}
          sharedTag={photoTag(product.number, from)}
          style={styles.photo}
        />
      </Pressable>
      <View style={styles.rowText}>
        <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
          {product.brand.toUpperCase()}
        </Text>
        <Text
          numberOfLines={1}
          style={[type.titleSmall, { color: colors.onSurface }]}
        >
          {product.name}
        </Text>
        <Text
          numberOfLines={1}
          style={[type.bodySmall, { color: colors.onSurfaceVariant }]}
        >
          {`${line.color} · ${line.size}`}
        </Text>
        <Text
          testID={`SHP-08-row-${line.id}-total`}
          style={[
            type.titleSmall,
            styles.tabular,
            styles.rowTotal,
            { color: colors.onSurface },
          ]}
        >
          {formatPrice(lineTotal(line))}
        </Text>
      </View>
      <View style={styles.rowEnd}>
        <Pressable
          testID={`SHP-08-row-${line.id}-remove`}
          accessibilityRole="button"
          accessibilityLabel={`Remove ${product.name}`}
          onPress={onRemove}
          style={styles.trash}
        >
          <Ionicons
            name="trash-outline"
            size={20}
            color={colors.onSurfaceVariant}
          />
        </Pressable>
        <QuantityStepper
          quantity={line.quantity}
          testID={`SHP-08-row-${line.id}-quantity`}
          onChange={quantity => store.setQuantity(line.id, quantity)}
        />
      </View>
    </View>
  );
}

/** How far the bag is from free delivery, in words and as a bar. */
function FreeDeliveryHint({ amount }: { amount: number }) {
  const colors = useColors();
  const missing = freeDeliveryFrom - amount;
  const share = Math.min(Math.max(amount / freeDeliveryFrom, 0), 1);
  const text =
    missing > 0
      ? `Add ${formatPrice(missing)} more for free delivery`
      : 'Your delivery is free';
  return (
    <View
      testID="SHP-08-free-delivery"
      accessible
      accessibilityLabel={text}
      accessibilityRole="progressbar"
      accessibilityValue={{ min: 0, max: 100, now: Math.round(share * 100) }}
      style={styles.delivery}
    >
      <View style={styles.deliveryLine}>
        <Ionicons name="cube-outline" size={18} color={colors.onSurface} />
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          {text}
        </Text>
      </View>
      <View style={[styles.track, { backgroundColor: colors.surfaceVariant }]}>
        <Animated.View
          style={[
            styles.trackFill,
            {
              backgroundColor: colors.primary,
              width: `${share * 100}%`,
            },
            transitions.width,
          ]}
        />
      </View>
    </View>
  );
}

/**
 * The promo code: a field and Apply, or the code in use with Remove. A promo code is not
 * private, so the field is inside RRUnmask and its text is recorded as typed.
 */
function PromoCodeField() {
  const colors = useColors();
  const shop = useShop();
  const store = useShopStore();
  const [text, setText] = useState('');
  const [error, setError] = useState<string>();

  const apply = () => {
    // The code is tidied when it is used, not while it is typed.
    const code = text.trim().toUpperCase();
    if (code === '') {
      setError('Enter a code first.');
      return;
    }
    const match = findPromoCode(code);
    if (!match) {
      setError(`“${code}” is not a valid code.`);
    } else if (match.discount(shop.subtotal) === 0) {
      setError(`${match.code} needs a bigger bag: ${match.label}.`);
    } else {
      store.setPromoCode(match);
      setError(undefined);
      setText('');
    }
  };

  if (shop.promoCode) {
    return (
      <View
        testID="SHP-08-promo-applied"
        style={[styles.applied, { backgroundColor: colors.accentContainer }]}
      >
        <Ionicons
          name="pricetag-outline"
          size={20}
          color={colors.onAccentContainer}
        />
        <View style={styles.appliedText}>
          <Text style={[type.titleSmall, { color: colors.onAccentContainer }]}>
            {shop.promoCode.code}
          </Text>
          <Text style={[type.bodySmall, { color: colors.onAccentContainer }]}>
            {shop.promoCode.label}
          </Text>
        </View>
        <TextButton
          testID="SHP-08-promo-remove"
          title="Remove"
          color={colors.onAccentContainer}
          onPress={() => store.setPromoCode(undefined)}
        />
      </View>
    );
  }

  return (
    <View style={styles.promo}>
      <RRUnmask>
        <ShopField
          testID="SHP-08-promo"
          label="Promo code"
          value={text}
          onChangeText={next => {
            setText(next);
            if (next !== '') {
              setError(undefined);
            }
          }}
          autoCapitalize="characters"
          autoCorrect={false}
          autoComplete="off"
          returnKeyType="done"
          onSubmitEditing={apply}
          trailing={
            <TextButton
              testID="SHP-08-promo-apply"
              title="Apply"
              onPress={apply}
            />
          }
        />
      </RRUnmask>
      <Text
        style={[
          type.bodySmall,
          styles.promoHint,
          { color: error ? colors.error : colors.onSurfaceVariant },
        ]}
      >
        {error ?? `Try ${promoCodes[0].code}.`}
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  startShopping: {
    paddingHorizontal: 24,
  },
  count: {
    paddingHorizontal: 16,
    paddingTop: 8,
    paddingBottom: 4,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: 12,
    paddingHorizontal: 16,
    paddingVertical: 10,
  },
  pressed: {
    opacity: 0.7,
  },
  photo: {
    width: 88,
    height: 88,
    borderRadius: radius.medium,
  },
  rowText: {
    flex: 1,
    gap: 2,
  },
  rowTotal: {
    marginTop: 4,
  },
  rowEnd: {
    alignItems: 'flex-end',
    gap: 4,
  },
  trash: {
    width: 40,
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  swipeAction: {
    width: 104,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 4,
  },
  footer: {
    paddingHorizontal: 16,
    paddingBottom: 24,
    gap: 8,
  },
  delivery: {
    gap: 8,
    paddingVertical: 12,
  },
  deliveryLine: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  track: {
    height: 4,
    borderRadius: 2,
    overflow: 'hidden',
  },
  trackFill: {
    height: 4,
  },
  promo: {
    gap: 4,
    paddingVertical: 8,
  },
  promoHint: {
    paddingHorizontal: 16,
  },
  applied: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingStart: 16,
    paddingEnd: 8,
    paddingVertical: 10,
    marginVertical: 8,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  appliedText: {
    flex: 1,
  },
  bar: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
    paddingVertical: 10,
    borderTopWidth: 1,
  },
  snackbarSlot: {
    position: 'absolute',
    left: 0,
    right: 0,
    bottom: '100%',
  },
  snackbarBottom: {
    position: 'absolute',
    left: 0,
    right: 0,
    bottom: 8,
  },
  barTotal: {
    flex: 1,
  },
  checkout: {
    paddingHorizontal: 24,
  },
});

// A bar that grows or shrinks smoothly, with a Reanimated CSS transition.
const transitions = css.create({
  width: {
    transitionProperty: 'width',
    transitionDuration: 300,
  },
});
