import React, { useState } from 'react';
import {
  FlatList,
  LayoutAnimation,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Recording } from '../../sdk/Recording';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  formatPrice,
  product as productNumbered,
  products,
  Review,
  reviews,
  shopImage,
} from '../data/shopData';
import { maxQuantity, useShopStore } from '../data/shopState';
import {
  BagHeaderButton,
  FavoriteToggle,
  photoTag,
  PriceText,
  ProductCard,
  ProductTags,
  RatingText,
  RollingNumber,
  ShopAvatar,
} from '../components/ProductViews';
import {
  Divider,
  HeaderButtons,
  SettingsHeaderButton,
  TextButton,
} from '../components/ShopComponents';
import { ShopSnackbar, useSnackbar } from '../components/Snackbar';
import { TabScreenProps } from '../navigation';
import { ProductPhotoPager, ProductVideo } from './ProductMedia';

const care = [
  'Our model is 177 cm tall and wears size S',
  'Machine wash cold on a gentle cycle',
  'Do not tumble dry',
  'Iron on low heat, inside out',
  'Free returns within 30 days',
];

/**
 * SHP-07: one product.
 *
 * The busiest screen of the shop for a recorder: a photo pager with zoom, a video, a web view
 * on a sheet, pickers, quantity buttons, a part that opens and closes, a bar that stays at the
 * bottom, a snackbar with an action, and a photo that grows from the list into the screen.
 */
export function ProductDetailsScreen({
  navigation,
  route,
}: TabScreenProps<'Details'>) {
  const colors = useColors();
  const store = useShopStore();
  const insets = useSafeAreaInsets();
  const product = productNumbered(Number(route.params.number));
  const from = route.params.from ?? 'link';

  const [colorIndex, setColorIndex] = useState(0);
  // A product with one size has it chosen from the start.
  const [size, setSize] = useState<string | undefined>(
    product.sizes.length === 1 ? product.sizes[0] : undefined,
  );
  const [quantity, setQuantity] = useState(1);
  const [careShown, setCareShown] = useState(false);
  const snackbar = useSnackbar();

  // Six other products, those of the same category first.
  const others = products.filter(item => item.number !== product.number);
  const related = [
    ...others.filter(item => item.categoryId === product.categoryId),
    ...others.filter(item => item.categoryId !== product.categoryId),
  ].slice(0, 6);

  const addToBag = () => {
    if (!size) {
      snackbar.show({ message: 'Choose a size first.', seconds: 2.5 });
      return;
    }
    const added = quantity;
    const lineId = store.addToBag(
      product.number,
      product.colors[colorIndex].name,
      size,
      added,
    );
    Recording.addCustomEvent('add-to-bag', {
      productNumber: product.number,
      quantity: added,
    });
    snackbar.show({
      message: `Added ${added} × ${product.name} (${size}) to your bag.`,
      actionTitle: 'Undo',
      action: () => store.takeFromBag(lineId, added),
      seconds: 6,
    });
  };

  // A part that opens and closes, animated with LayoutAnimation (catalog row SRF-52).
  const toggleCare = () => {
    LayoutAnimation.configureNext(LayoutAnimation.Presets.easeInEaseOut);
    setCareShown(shown => !shown);
  };

  return (
    <View
      testID="SHP-07"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <ScrollView>
        <ProductPhotoPager
          product={product}
          sharedTag={photoTag(product.number, from)}
        />

        <View style={styles.body}>
          <View style={styles.tags}>
            <ProductTags product={product} />
          </View>
          <Text
            style={[
              type.labelMedium,
              styles.brand,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {product.brand.toUpperCase()}
          </Text>
          <Text style={[type.headlineMedium, { color: colors.onSurface }]}>
            {product.name}
          </Text>
          <View style={styles.priceRow}>
            <PriceText product={product} large />
            <RatingText rating={product.rating} count={product.reviewCount} />
          </View>

          <Divider style={styles.divider} />

          {/* One circle per colour; one of them is always chosen. */}
          <Text style={[type.titleMedium, { color: colors.onSurface }]}>
            {`Colour: ${product.colors[colorIndex].name}`}
          </Text>
          <View testID="SHP-07-colors" style={styles.colors}>
            {product.colors.map((color, index) => {
              const selected = index === colorIndex;
              return (
                <Pressable
                  key={color.name}
                  testID={`SHP-07-color-${index}`}
                  accessibilityRole="radio"
                  accessibilityLabel={color.name}
                  accessibilityState={{ checked: selected }}
                  onPress={() => setColorIndex(index)}
                  style={[
                    styles.colorRing,
                    selected && { borderColor: colors.primary },
                  ]}
                >
                  <View
                    style={[
                      styles.colorSwatch,
                      {
                        backgroundColor: color.hex,
                        borderColor: colors.outlineVariant,
                      },
                    ]}
                  />
                </Pressable>
              );
            })}
          </View>

          <View style={styles.sizeHeader}>
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              Size
            </Text>
            <TextButton
              testID="SHP-07-size-guide-open"
              title="Size guide"
              icon="resize-outline"
              onPress={() => navigation.navigate('SizeGuide')}
            />
          </View>
          <View testID="SHP-07-sizes" style={styles.sizes}>
            {product.sizes.map(option => {
              const selected = option === size;
              return (
                <Pressable
                  key={option}
                  testID={`SHP-07-size-${option}`}
                  accessibilityRole="radio"
                  accessibilityState={{ checked: selected }}
                  onPress={() => setSize(option)}
                  style={[
                    styles.sizeChip,
                    {
                      backgroundColor: selected
                        ? colors.primary
                        : colors.background,
                      borderColor: selected ? colors.primary : colors.outline,
                    },
                  ]}
                >
                  <Text
                    style={[
                      type.labelLarge,
                      { color: selected ? colors.onPrimary : colors.onSurface },
                    ]}
                  >
                    {option}
                  </Text>
                </Pressable>
              );
            })}
          </View>

          <View testID="SHP-07-quantity-stepper" style={styles.quantityRow}>
            <Text
              style={[
                type.titleMedium,
                styles.quantityLabel,
                { color: colors.onSurface },
              ]}
            >
              Quantity
            </Text>
            <RollingNumber
              value={quantity}
              testID="SHP-07-quantity"
              color={colors.onSurface}
              large
            />
            <View
              style={[
                styles.stepperBox,
                { backgroundColor: colors.surfaceContainerHigh },
              ]}
            >
              <StepButton
                icon="remove"
                label="One less"
                testID="SHP-07-quantity-minus"
                enabled={quantity > 1}
                onPress={() => setQuantity(quantity - 1)}
              />
              <View
                style={[
                  styles.stepperRule,
                  { backgroundColor: colors.outlineVariant },
                ]}
              />
              <StepButton
                icon="add"
                label="One more"
                testID="SHP-07-quantity-plus"
                enabled={quantity < maxQuantity}
                onPress={() => setQuantity(quantity + 1)}
              />
            </View>
          </View>

          <Divider style={styles.divider} />
          <Text
            style={[
              type.titleMedium,
              styles.blockTitle,
              { color: colors.onSurface },
            ]}
          >
            See it move
          </Text>
          <ProductVideo />

          <Divider style={styles.divider} />
          <Text style={[type.titleMedium, { color: colors.onSurface }]}>
            Description
          </Text>
          <Text
            testID="SHP-07-description"
            style={[
              type.bodyLarge,
              styles.description,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {product.description}
          </Text>
          <Pressable
            testID="SHP-07-description-toggle"
            accessibilityRole="button"
            accessibilityState={{ expanded: careShown }}
            onPress={toggleCare}
            style={styles.disclosure}
          >
            <Text
              style={[
                type.titleSmall,
                styles.disclosureTitle,
                { color: colors.onSurface },
              ]}
            >
              Details and care
            </Text>
            <Ionicons
              name="chevron-forward"
              size={16}
              color={colors.primary}
              style={careShown && styles.chevronOpen}
            />
          </Pressable>
          {careShown ? (
            <View style={styles.care}>
              {care.map(line => (
                <Text
                  key={line}
                  style={[type.bodyLarge, { color: colors.onSurfaceVariant }]}
                >
                  {`• ${line}`}
                </Text>
              ))}
            </View>
          ) : null}

          <Divider style={styles.divider} />
          <View style={styles.reviewsHeader}>
            <Text style={[type.titleMedium, { color: colors.onSurface }]}>
              Reviews
            </Text>
            <RatingText rating={product.rating} count={product.reviewCount} />
          </View>
          <View testID="SHP-07-reviews">
            {reviews.map((review, index) => (
              <View key={review.author}>
                {index > 0 ? <Divider /> : null}
                <ReviewRow review={review} />
              </View>
            ))}
          </View>
          <Divider style={styles.divider} />
        </View>

        <Text
          style={[
            type.titleMedium,
            styles.relatedTitle,
            { color: colors.onSurface },
          ]}
        >
          You may also like
        </Text>
        <FlatList
          testID="SHP-07-related"
          horizontal
          data={related}
          keyExtractor={item => String(item.number)}
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={styles.related}
          renderItem={({ item }) => (
            <ProductCard
              product={item}
              from="details-related"
              testPrefix="SHP-07-related"
              onPress={() =>
                navigation.push('Details', {
                  number: item.number,
                  from: 'details-related',
                })
              }
              style={styles.relatedCard}
            />
          )}
        />
      </ScrollView>

      {/* A bar of the screen's own, fixed at the bottom above the safe area (NAV-05). */}
      <View>
        <View
          testID="SHP-07-bottom-bar"
          style={[
            styles.bottomBar,
            {
              paddingBottom: 10 + insets.bottom,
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
              style={[
                type.titleLarge,
                styles.tabular,
                { color: colors.onSurface },
              ]}
            >
              {formatPrice(product.price * quantity)}
            </Text>
          </View>
          <Pressable
            testID="SHP-07-add"
            accessibilityRole="button"
            accessibilityLabel="Add to bag"
            onPress={addToBag}
            style={({ pressed }) => [
              styles.addButton,
              { backgroundColor: colors.primary },
              pressed && styles.pressed,
            ]}
          >
            <Ionicons name="bag-outline" size={18} color={colors.onPrimary} />
            <Text style={[type.labelLarge, { color: colors.onPrimary }]}>
              Add to bag
            </Text>
          </Pressable>
        </View>
        {/* The snackbar sits right above the bar, so the page does not move for it. It is a
          sibling of the bar, after it, so that 100% is the whole bar, its padding included, and
          the bar's button never draws over it. */}
        <View style={styles.snackbarSlot} pointerEvents="box-none">
          <ShopSnackbar notice={snackbar.notice} onClear={snackbar.clear} />
        </View>
      </View>
    </View>
  );
}

/** The details header's buttons: the wishlist heart, the bag and settings. */
export function DetailsHeaderButtons({
  productNumber,
}: {
  productNumber: number;
}) {
  return (
    <HeaderButtons>
      <FavoriteToggle
        productNumber={productNumber}
        testID="SHP-07-favorite"
        style={styles.headerHeart}
      />
      <BagHeaderButton testID="SHP-07-bag" />
      <SettingsHeaderButton />
    </HeaderButtons>
  );
}

function StepButton({
  icon,
  label,
  testID,
  enabled,
  onPress,
}: {
  icon: 'add' | 'remove';
  label: string;
  testID: string;
  enabled: boolean;
  onPress: () => void;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityState={{ disabled: !enabled }}
      disabled={!enabled}
      onPress={onPress}
      style={[styles.stepButton, !enabled && styles.stepDisabled]}
    >
      <Ionicons name={icon} size={18} color={colors.onSurface} />
    </Pressable>
  );
}

function ReviewRow({ review }: { review: Review }) {
  const colors = useColors();
  return (
    <View style={styles.review}>
      <View style={styles.reviewHeader}>
        <ShopAvatar uri={shopImage(review.avatarSlot)} size={36} />
        <View style={styles.reviewWho}>
          <Text style={[type.titleSmall, { color: colors.onSurface }]}>
            {review.author}
          </Text>
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            {review.date}
          </Text>
        </View>
        <View
          style={styles.stars}
          accessible
          accessibilityLabel={`${review.rating} of 5 stars`}
        >
          {[0, 1, 2, 3, 4].map(star => (
            <Ionicons
              key={star}
              name="star"
              size={12}
              color={
                star < review.rating ? colors.accent : colors.outlineVariant
              }
            />
          ))}
        </View>
      </View>
      <View style={styles.reviewBody}>
        <Text style={[type.titleSmall, { color: colors.onSurface }]}>
          {review.title}
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          {review.body}
        </Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  body: {
    paddingHorizontal: 20,
  },
  tags: {
    marginTop: 20,
  },
  brand: {
    letterSpacing: 1.5,
    marginTop: 8,
  },
  priceRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginTop: 8,
  },
  divider: {
    marginVertical: 24,
  },
  colors: {
    flexDirection: 'row',
    gap: 12,
    marginTop: 12,
  },
  colorRing: {
    width: 40,
    height: 40,
    borderRadius: 20,
    borderWidth: 2,
    borderColor: 'transparent',
    padding: 4,
  },
  colorSwatch: {
    flex: 1,
    borderRadius: 14,
    borderWidth: 1,
  },
  sizeHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginTop: 20,
  },
  sizes: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  sizeChip: {
    paddingHorizontal: 18,
    paddingVertical: 12,
    borderRadius: radius.small,
    borderWidth: 1,
  },
  quantityRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    marginTop: 20,
  },
  quantityLabel: {
    flex: 1,
  },
  stepperBox: {
    flexDirection: 'row',
    alignItems: 'center',
    borderRadius: radius.small,
  },
  stepperRule: {
    width: 1,
    height: 20,
  },
  stepButton: {
    width: 46,
    height: 34,
    alignItems: 'center',
    justifyContent: 'center',
  },
  stepDisabled: {
    opacity: 0.35,
  },
  blockTitle: {
    marginBottom: 12,
  },
  description: {
    marginTop: 8,
  },
  disclosure: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    paddingVertical: 12,
    marginTop: 4,
  },
  disclosureTitle: {
    flex: 1,
  },
  chevronOpen: {
    transform: [{ rotate: '90deg' }],
  },
  care: {
    gap: 4,
  },
  reviewsHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  review: {
    gap: 8,
    paddingVertical: 14,
  },
  reviewHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  reviewWho: {
    flex: 1,
  },
  stars: {
    flexDirection: 'row',
    gap: 1,
  },
  reviewBody: {
    gap: 2,
  },
  relatedTitle: {
    paddingHorizontal: 20,
    paddingBottom: 12,
  },
  related: {
    gap: 12,
    paddingHorizontal: 20,
    paddingBottom: 24,
  },
  relatedCard: {
    width: 150,
  },
  bottomBar: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 20,
    paddingTop: 10,
    borderTopWidth: StyleSheet.hairlineWidth * 2,
  },
  snackbarSlot: {
    position: 'absolute',
    left: 0,
    right: 0,
    bottom: '100%',
  },
  barTotal: {
    flex: 1,
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  addButton: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    height: 52,
    paddingHorizontal: 24,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  pressed: {
    opacity: 0.92,
    transform: [{ scale: 0.98 }],
  },
  headerHeart: {
    width: 36,
    height: 36,
  },
});
