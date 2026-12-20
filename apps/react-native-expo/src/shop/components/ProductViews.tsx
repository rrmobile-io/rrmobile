import React from 'react';
import {
  Pressable,
  StyleProp,
  StyleSheet,
  Text,
  View,
  ViewStyle,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { Image } from 'expo-image';
import Animated, { FadeInDown, FadeOutUp } from 'react-native-reanimated';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import { maxQuantity, useShop, useShopStore } from '../data/shopState';
import { formatPrice, onSale, Product, productPhotos } from '../data/shopData';
import { useShopFlow } from '../navigation';
import { HeaderIconButton } from './ShopComponents';

/**
 * Whether a product photo grows from a list into the details screen, with Reanimated's shared
 * element transitions (catalog row ANI-07). They are on in Reanimated 4.8; turn this off if a
 * build shows them misbehaving.
 */
export const sharedPhotoTransition = true;

/** The tag that ties a product photo in a list to the details screen it opens. */
export function photoTag(number: number, from: string): string | undefined {
  return sharedPhotoTransition ? `product-${number}-photo-${from}` : undefined;
}

/** expo-image's view, which Reanimated can animate and move between screens. */
const AnimatedImage = Animated.createAnimatedComponent(Image);

/** How long a photo fades in when it comes from the network, in milliseconds. */
const photoFade = 200;

/**
 * A network image in expo-image (catalog row GFX-03). The product renders have transparent
 * backgrounds, so they are fitted whole and sit on a soft backdrop that also shows while the
 * image loads or when it fails. It fills the space it is given; the caller sets the size.
 * `recyclingKey` clears a recycled cell's old photo at once instead of showing it until the
 * new one loads.
 */
export function ShopImage({
  uri,
  padding = 12,
  sharedTag,
  style,
}: {
  uri: string;
  padding?: number;
  sharedTag?: string;
  style?: StyleProp<ViewStyle>;
}) {
  const colors = useColors();
  return (
    <View
      style={[
        styles.imageBox,
        { backgroundColor: colors.surfaceContainerHigh, padding },
        style,
      ]}
    >
      {sharedTag ? (
        <AnimatedImage
          source={{ uri }}
          contentFit="contain"
          transition={photoFade}
          recyclingKey={uri}
          style={styles.fill}
          sharedTransitionTag={sharedTag}
        />
      ) : (
        <Image
          source={{ uri }}
          contentFit="contain"
          transition={photoFade}
          recyclingKey={uri}
          style={styles.fill}
        />
      )}
    </View>
  );
}

/** A round network image in expo-image, with no padding, for avatars and category chips. */
export function ShopAvatar({ uri, size }: { uri: string; size: number }) {
  const colors = useColors();
  return (
    <Image
      source={{ uri }}
      contentFit="cover"
      transition={photoFade}
      recyclingKey={uri}
      accessibilityIgnoresInvertColors
      importantForAccessibility="no"
      style={{
        width: size,
        height: size,
        borderRadius: size / 2,
        backgroundColor: colors.surfaceContainerHighest,
      }}
    />
  );
}

/** The price, and the old price struck through when the product is on sale. */
export function PriceText({
  product,
  large = false,
}: {
  product: Product;
  large?: boolean;
}) {
  const colors = useColors();
  return (
    <View style={styles.price}>
      <Text
        numberOfLines={1}
        style={[
          large ? type.headlineSmall : type.titleSmall,
          { color: onSale(product) ? colors.accent : colors.onSurface },
        ]}
      >
        {formatPrice(product.price)}
      </Text>
      {product.oldPrice !== undefined ? (
        <Text
          numberOfLines={1}
          accessibilityLabel={`Was ${formatPrice(product.oldPrice)}`}
          style={[
            type.bodySmall,
            styles.struck,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {formatPrice(product.oldPrice)}
        </Text>
      ) : null}
    </View>
  );
}

/** A star and the average rating, such as "4.6 (128)". */
export function RatingText({
  rating,
  count,
}: {
  rating: number;
  count: number;
}) {
  const colors = useColors();
  return (
    <View
      style={styles.rating}
      accessible
      accessibilityLabel={`Rated ${rating.toFixed(1)} by ${count} people`}
    >
      <Ionicons name="star" size={11} color={colors.accent} />
      <Text
        numberOfLines={1}
        style={[type.labelMedium, { color: colors.onSurfaceVariant }]}
      >
        {`${rating.toFixed(1)} (${count})`}
      </Text>
    </View>
  );
}

/** The wishlist heart: a toggle drawn as a button (catalog row BTN-03). */
export function FavoriteToggle({
  productNumber,
  testID,
  style,
}: {
  productNumber: number;
  testID: string;
  style?: StyleProp<ViewStyle>;
}) {
  const colors = useColors();
  const shop = useShop();
  const store = useShopStore();
  const saved = shop.favorites.includes(productNumber);
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={saved ? 'Remove from wishlist' : 'Add to wishlist'}
      accessibilityState={{ selected: saved }}
      onPress={() => store.toggleFavorite(productNumber)}
      style={[styles.favorite, style]}
    >
      <Ionicons
        name={saved ? 'heart' : 'heart-outline'}
        size={20}
        color={saved ? colors.accent : colors.onSurface}
      />
    </Pressable>
  );
}

/** A small label in a box, such as "New" or "Sale". */
export function ProductTag({
  text,
  accent = false,
}: {
  text: string;
  accent?: boolean;
}) {
  const colors = useColors();
  return (
    <View
      style={[
        styles.tag,
        { backgroundColor: accent ? colors.accent : colors.primary },
      ]}
    >
      <Text
        style={[
          type.labelSmall,
          styles.tagText,
          { color: accent ? colors.onAccent : colors.onPrimary },
        ]}
      >
        {text.toUpperCase()}
      </Text>
    </View>
  );
}

/** The "New" and "Sale" tags of a product, side by side. */
export function ProductTags({ product }: { product: Product }) {
  return (
    <View style={styles.tags}>
      {product.isNew ? <ProductTag text="New" /> : null}
      {onSale(product) ? <ProductTag text="Sale" accent /> : null}
    </View>
  );
}

/**
 * A product in a grid or a row: photo, wishlist heart, brand, name, price and rating. Tapping
 * it opens the details screen. `from` names where the card is, so its photo can grow into
 * that screen.
 */
export function ProductCard({
  product,
  from,
  testPrefix,
  onPress,
  style,
}: {
  product: Product;
  from: string;
  testPrefix: string;
  onPress: () => void;
  style?: StyleProp<ViewStyle>;
}) {
  const colors = useColors();
  return (
    <View style={style}>
      <Pressable
        testID={`${testPrefix}-product-${product.number}`}
        accessibilityRole="button"
        accessibilityLabel={product.name}
        onPress={onPress}
        style={({ pressed }) => pressed && styles.pressed}
      >
        <View>
          <ShopImage
            uri={productPhotos(product)[0]}
            sharedTag={photoTag(product.number, from)}
            style={styles.cardPhoto}
          />
          <View style={styles.cardTags}>
            <ProductTags product={product} />
          </View>
        </View>
        <View style={styles.cardBrandRow}>
          <Text
            numberOfLines={1}
            style={[
              type.labelSmall,
              styles.brand,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {product.brand.toUpperCase()}
          </Text>
          <RatingText rating={product.rating} count={product.reviewCount} />
        </View>
        <Text
          numberOfLines={1}
          style={[
            type.bodyMedium,
            styles.cardName,
            { color: colors.onSurface },
          ]}
        >
          {product.name}
        </Text>
        <View style={styles.cardPrice}>
          <PriceText product={product} />
        </View>
      </Pressable>
      <FavoriteToggle
        productNumber={product.number}
        testID={`${testPrefix}-favorite-${product.number}`}
        style={styles.cardFavorite}
      />
    </View>
  );
}

/** The bag button of a header: shows the bag tab, with the number of things in the bag. */
export function BagHeaderButton({ testID }: { testID: string }) {
  const shop = useShop();
  const flow = useShopFlow();
  return (
    <HeaderIconButton
      icon="bag-outline"
      label={`Bag, ${shop.bagCount} items`}
      badge={shop.bagCount}
      testID={testID}
      onPress={() => flow.showTab('bag')}
    />
  );
}

/** A section title with a "See all" link beside it. */
export function SectionHeader({
  title,
  onSeeAll,
  testID,
}: {
  title: string;
  onSeeAll: () => void;
  testID: string;
}) {
  const colors = useColors();
  return (
    <View style={styles.sectionHeader}>
      <Text
        accessibilityRole="header"
        style={[type.titleLarge, { color: colors.onSurface }]}
      >
        {title}
      </Text>
      <Pressable
        testID={testID}
        accessibilityRole="button"
        accessibilityLabel={`See all ${title}`}
        onPress={onSeeAll}
        style={({ pressed }) => [styles.seeAll, pressed && styles.dimmed]}
      >
        <Text style={[type.labelLarge, { color: colors.primary }]}>
          See all
        </Text>
        <Ionicons name="arrow-forward" size={14} color={colors.primary} />
      </Pressable>
    </View>
  );
}

/** A chip that is on or off, such as a category or a filter. */
export function ShopChip({
  title,
  selected,
  showsCheck = false,
  onPress,
  leading,
  testID,
}: {
  title: string;
  selected: boolean;
  showsCheck?: boolean;
  onPress: () => void;
  leading?: React.ReactNode;
  testID: string;
}) {
  const colors = useColors();
  const content = selected ? colors.onPrimary : colors.onSurface;
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityState={{ selected }}
      onPress={onPress}
      style={[
        styles.chip,
        leading ? styles.chipWithLeading : null,
        {
          backgroundColor: selected ? colors.primary : colors.background,
          borderColor: selected ? colors.primary : colors.outline,
        },
      ]}
    >
      {showsCheck && selected ? (
        <Ionicons name="checkmark" size={14} color={content} />
      ) : null}
      {leading}
      <Text style={[type.labelLarge, { color: content }]}>{title}</Text>
    </Pressable>
  );
}

/**
 * A minus, a number and a plus. The number rolls as it changes (catalog row ANI-02).
 * `testID` starts the identifiers of its three parts.
 */
export function QuantityStepper({
  quantity,
  testID,
  max = maxQuantity,
  onChange,
}: {
  quantity: number;
  testID: string;
  max?: number;
  onChange: (quantity: number) => void;
}) {
  const colors = useColors();
  const step = (
    icon: 'remove' | 'add',
    label: string,
    enabled: boolean,
    next: number,
    id: string,
  ) => (
    <Pressable
      testID={id}
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityState={{ disabled: !enabled }}
      disabled={!enabled}
      onPress={() => onChange(next)}
      style={[styles.stepButton, !enabled && styles.stepDisabled]}
    >
      <Ionicons name={icon} size={18} color={colors.onSurface} />
    </Pressable>
  );
  return (
    <View testID={testID} style={styles.stepper}>
      {step(
        'remove',
        'One less',
        quantity > 1,
        quantity - 1,
        `${testID}-minus`,
      )}
      <RollingNumber
        value={quantity}
        testID={`${testID}-value`}
        color={colors.onSurface}
      />
      {step('add', 'One more', quantity < max, quantity + 1, `${testID}-plus`)}
    </View>
  );
}

/** A number whose old value slides out as the new one slides in (catalog row ANI-02). */
export function RollingNumber({
  value,
  testID,
  color,
  large = false,
}: {
  value: number;
  testID: string;
  color: string;
  large?: boolean;
}) {
  return (
    <View
      style={[styles.rolling, large && styles.rollingLarge]}
      accessible
      accessibilityLabel={String(value)}
    >
      <Animated.Text
        key={value}
        testID={testID}
        entering={FadeInDown.duration(160)}
        exiting={FadeOutUp.duration(160)}
        style={[
          large ? type.titleLarge : type.titleMedium,
          styles.rollingText,
          { color },
        ]}
      >
        {value}
      </Animated.Text>
    </View>
  );
}

const styles = StyleSheet.create({
  imageBox: {
    overflow: 'hidden',
  },
  fill: {
    flex: 1,
    width: '100%',
  },
  price: {
    flexDirection: 'row',
    alignItems: 'baseline',
    gap: 6,
  },
  struck: {
    textDecorationLine: 'line-through',
  },
  rating: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 3,
  },
  favorite: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  tag: {
    paddingHorizontal: 6,
    paddingVertical: 2,
    borderRadius: radius.extraSmall,
  },
  tagText: {
    letterSpacing: 1,
  },
  tags: {
    flexDirection: 'row',
    gap: 4,
  },
  pressed: {
    opacity: 0.85,
  },
  cardPhoto: {
    aspectRatio: 0.8,
    borderRadius: radius.medium,
    borderCurve: 'continuous',
  },
  cardTags: {
    position: 'absolute',
    top: 8,
    start: 8,
  },
  cardFavorite: {
    position: 'absolute',
    top: 0,
    end: 0,
  },
  cardBrandRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
    marginTop: 8,
  },
  brand: {
    flex: 1,
    letterSpacing: 1,
  },
  cardName: {
    marginTop: 2,
  },
  cardPrice: {
    marginTop: 2,
    marginBottom: 8,
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  seeAll: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
    paddingVertical: 12,
    paddingHorizontal: 4,
  },
  dimmed: {
    opacity: 0.5,
  },
  chip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    minHeight: 36,
    paddingHorizontal: 14,
    borderRadius: 18,
    borderWidth: 1,
  },
  chipWithLeading: {
    paddingStart: 8,
  },
  stepper: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  stepButton: {
    width: 40,
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
  },
  stepDisabled: {
    opacity: 0.35,
  },
  rolling: {
    minWidth: 28,
    height: 28,
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  rollingLarge: {
    height: 32,
  },
  rollingText: {
    position: 'absolute',
    fontVariant: ['tabular-nums'],
  },
});
