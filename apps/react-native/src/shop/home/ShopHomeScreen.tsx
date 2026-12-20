import React, { useState } from 'react';
import {
  FlatList,
  Image,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import { FlashList } from '@shopify/flash-list';
import LinearGradient from 'react-native-linear-gradient';
import PagerView from 'react-native-pager-view';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import { customer } from '../data/shopAccount';
import {
  categories,
  category,
  featured,
  Product,
  products,
  shopImage,
} from '../data/shopData';
import { useShop, useShopStore } from '../data/shopState';
import {
  BagHeaderButton,
  ProductCard,
  SectionHeader,
  ShopAvatar,
  ShopChip,
  ShopImage,
} from '../components/ProductViews';
import {
  HeaderButtons,
  HeaderIconButton,
  SettingsHeaderButton,
} from '../components/ShopComponents';
import { TabScreenProps, useShopFlow } from '../navigation';

const newIn = products.filter(item => item.isNew);

/**
 * SHP-04: the shop's home.
 *
 * For a recorder: a carousel of pages (catalog row SCR-08), a row of chips that filters the
 * grid below, a list that scrolls sideways inside a page that scrolls down (SCR-03), a badge that
 * counts, and many network images. The page is one FlashList grid (SCR-04), with everything
 * above the grid in its header.
 */
export function ShopHomeScreen({ navigation }: TabScreenProps<'Home'>) {
  const colors = useColors();
  const shop = useShop();
  const insets = useSafeAreaInsets();
  /** The category whose chip is on; undefined for "All". */
  const [selected, setSelected] = useState<string>();

  const grid = featured.filter(
    item => selected === undefined || item.categoryId === selected,
  );
  const openDetails = (item: Product, from: string) =>
    navigation.push('Details', { number: item.number, from });

  const header = (
    <View>
      <Text
        style={[
          type.headlineMedium,
          styles.greeting,
          { color: colors.onSurface },
        ]}
      >
        {shop.signedIn ? `Hello, ${customer.firstName}.` : 'Hello, guest.'}
      </Text>

      <HeroCarousel
        onOpen={categoryId => navigation.push('Listing', { categoryId })}
      />

      <ScrollView
        testID="SHP-04-categories"
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={styles.chips}
      >
        <ShopChip
          testID="SHP-04-category-all"
          title="All"
          selected={selected === undefined}
          onPress={() => setSelected(undefined)}
        />
        {categories.map(item => (
          <ShopChip
            key={item.id}
            testID={`SHP-04-category-${item.id}`}
            title={item.name}
            selected={selected === item.id}
            // Tapping the chip that is on goes back to "All".
            onPress={() =>
              setSelected(current =>
                current === item.id ? undefined : item.id,
              )
            }
            leading={<ShopAvatar uri={shopImage(item.imageSlot)} size={22} />}
          />
        ))}
      </ScrollView>

      <View style={styles.padded}>
        <SectionHeader
          title="New in"
          testID="SHP-04-see-new"
          onSeeAll={() => navigation.push('Listing', {})}
        />
      </View>
      <FlatList
        testID="SHP-04-new-in"
        horizontal
        data={newIn}
        keyExtractor={item => String(item.number)}
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={styles.newIn}
        renderItem={({ item }) => (
          <ProductCard
            product={item}
            from="home-new"
            testPrefix="SHP-04-new"
            onPress={() => openDetails(item, 'home-new')}
            style={styles.newInCard}
          />
        )}
      />

      <PromoBanner
        onPress={() => navigation.push('Listing', { categoryId: 'shirts' })}
      />

      <View style={styles.padded}>
        <SectionHeader
          title={category(selected)?.name ?? 'For you'}
          testID="SHP-04-see-grid"
          onSeeAll={() => navigation.push('Listing', { categoryId: selected })}
        />
      </View>
    </View>
  );

  return (
    <View
      testID="SHP-04"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <FlashList
        testID="SHP-04-grid"
        data={grid}
        numColumns={2}
        keyExtractor={item => String(item.number)}
        ListHeaderComponent={header}
        contentContainerStyle={{ paddingBottom: 16 + insets.bottom }}
        renderItem={({ item, index }) => (
          <ProductCard
            product={item}
            from="home-grid"
            testPrefix="SHP-04-grid"
            onPress={() => openDetails(item, 'home-grid')}
            style={index % 2 === 0 ? styles.gridStart : styles.gridEnd}
          />
        )}
      />
    </View>
  );
}

/** The home header's buttons: search, bag and settings. */
export function HomeHeaderButtons() {
  const store = useShopStore();
  const flow = useShopFlow();
  return (
    <HeaderButtons>
      <HeaderIconButton
        icon="search"
        label="Search"
        testID="SHP-04-search"
        onPress={() => {
          store.setSearchExpand(true);
          flow.showTab('SearchTab');
        }}
      />
      <BagHeaderButton testID="SHP-04-bag" />
      <SettingsHeaderButton />
    </HeaderButtons>
  );
}

const heroes = [
  {
    slot: 'hero-01',
    kicker: 'New season',
    title: 'The evening edit',
    categoryId: 'dresses',
  },
  {
    slot: 'hero-02',
    kicker: 'Carry it all',
    title: 'Bags that work',
    categoryId: 'bags',
  },
  {
    slot: 'hero-03',
    kicker: 'Summer shade',
    title: 'Sunglasses',
    categoryId: 'sunglasses',
  },
];

/** Three wide cards, one page each, with dots below (catalog row SCR-08). */
function HeroCarousel({ onOpen }: { onOpen: (categoryId: string) => void }) {
  const colors = useColors();
  const { width } = useWindowDimensions();
  const [page, setPage] = useState(0);
  const cardWidth = Math.min(width - 32, 420);
  return (
    <View>
      <PagerView
        testID="SHP-04-hero"
        style={styles.hero}
        initialPage={0}
        pageMargin={8}
        onPageSelected={event => setPage(event.nativeEvent.position)}
      >
        {heroes.map((hero, index) => (
          <View key={hero.slot} collapsable={false} style={styles.heroPage}>
            <Pressable
              testID={`SHP-04-hero-${index}`}
              accessibilityRole="button"
              accessibilityLabel={`${hero.kicker}: ${hero.title}`}
              onPress={() => onOpen(hero.categoryId)}
              style={[
                styles.heroCard,
                {
                  width: cardWidth,
                  backgroundColor: colors.surfaceContainerHigh,
                },
              ]}
            >
              <Image
                source={{ uri: shopImage(hero.slot) }}
                resizeMode="contain"
                style={styles.heroImage}
              />
              <LinearGradient
                colors={['rgba(0, 0, 0, 0)', 'rgba(0, 0, 0, 0.55)']}
                locations={[0.5, 1]}
                style={StyleSheet.absoluteFill}
              />
              <View style={styles.heroText}>
                <Text
                  numberOfLines={1}
                  style={[type.labelMedium, styles.heroKicker]}
                >
                  {hero.kicker.toUpperCase()}
                </Text>
                <Text
                  numberOfLines={1}
                  style={[type.titleLarge, styles.heroTitle]}
                >
                  {hero.title}
                </Text>
              </View>
            </Pressable>
          </View>
        ))}
      </PagerView>
      <View style={styles.dots} importantForAccessibility="no-hide-descendants">
        {heroes.map((hero, index) => (
          <View
            key={hero.slot}
            style={[
              styles.dot,
              index === page ? styles.dotActive : undefined,
              {
                backgroundColor:
                  index === page ? colors.primary : colors.outlineVariant,
              },
            ]}
          />
        ))}
      </View>
    </View>
  );
}

/** The sale banner: the whole card opens the shirts. */
function PromoBanner({ onPress }: { onPress: () => void }) {
  const colors = useColors();
  return (
    <Pressable
      testID="SHP-04-banner"
      accessibilityRole="button"
      accessibilityLabel="Mid-season sale: up to 30% off shirts"
      onPress={onPress}
      style={({ pressed }) => [
        styles.banner,
        { backgroundColor: colors.primary },
        pressed && styles.pressed,
      ]}
    >
      <View style={styles.bannerText}>
        <Text style={[type.labelMedium, { color: colors.accent }]}>
          MID-SEASON SALE
        </Text>
        <Text style={[type.titleLarge, { color: colors.onPrimary }]}>
          Up to 30% off shirts
        </Text>
        <View style={[styles.bannerPill, { backgroundColor: colors.accent }]}>
          <Text style={[type.labelLarge, { color: colors.onAccent }]}>
            Shop the sale
          </Text>
        </View>
      </View>
      <ShopImage
        uri={shopImage('banner-01')}
        padding={8}
        style={styles.bannerImage}
      />
    </Pressable>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  greeting: {
    paddingTop: 8,
    paddingBottom: 12,
    paddingHorizontal: 16,
  },
  hero: {
    height: 240,
  },
  heroPage: {
    alignItems: 'center',
  },
  heroCard: {
    height: 240,
    borderRadius: radius.extraLarge,
    borderCurve: 'continuous',
    overflow: 'hidden',
  },
  heroImage: {
    position: 'absolute',
    top: 8,
    bottom: 56,
    left: 0,
    right: 0,
  },
  heroText: {
    position: 'absolute',
    start: 16,
    end: 16,
    bottom: 16,
    gap: 2,
  },
  heroKicker: {
    color: 'rgba(255, 255, 255, 0.85)',
  },
  heroTitle: {
    color: '#FFFFFF',
  },
  dots: {
    flexDirection: 'row',
    justifyContent: 'center',
    gap: 6,
    marginTop: 10,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  chips: {
    gap: 8,
    paddingHorizontal: 16,
    paddingVertical: 16,
  },
  padded: {
    paddingHorizontal: 16,
  },
  newIn: {
    gap: 12,
    paddingHorizontal: 16,
  },
  newInCard: {
    width: 150,
  },
  banner: {
    flexDirection: 'row',
    height: 150,
    marginHorizontal: 16,
    marginVertical: 16,
    borderRadius: radius.large,
    borderCurve: 'continuous',
    overflow: 'hidden',
  },
  pressed: {
    opacity: 0.92,
    transform: [{ scale: 0.98 }],
  },
  bannerText: {
    flex: 1,
    justifyContent: 'center',
    gap: 6,
    paddingStart: 20,
  },
  bannerPill: {
    alignSelf: 'flex-start',
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: 18,
    marginTop: 4,
  },
  bannerImage: {
    width: 130,
  },
  gridStart: {
    paddingStart: 16,
    paddingEnd: 6,
  },
  gridEnd: {
    paddingStart: 6,
    paddingEnd: 16,
  },
  dotActive: {
    width: 22,
  },
});
