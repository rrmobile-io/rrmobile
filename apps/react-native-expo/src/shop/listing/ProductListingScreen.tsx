import React, { useCallback, useEffect, useRef, useState } from 'react';
import {
  ActionSheetIOS,
  ActivityIndicator,
  Platform,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import {
  BottomSheetBackdrop,
  BottomSheetBackdropProps,
  BottomSheetModal,
  BottomSheetView,
} from '@gorhom/bottom-sheet';
import { Ionicons } from '@expo/vector-icons';
import SegmentedControl from '@react-native-segmented-control/segmented-control';
import { FlashList } from '@shopify/flash-list';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors, useSettings } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  category,
  onSale,
  Product,
  productPhotos,
  products,
} from '../data/shopData';
import {
  FavoriteToggle,
  photoTag,
  PriceText,
  RatingText,
  ShopChip,
  ShopImage,
  ProductCard,
} from '../components/ProductViews';
import { Divider, EmptyState, TonalButton } from '../components/ShopComponents';
import { useLocalSearchParams, useNavigation } from 'expo-router';
import { useShopRoutes } from '../navigation';

type Sort = 'recommended' | 'newest' | 'pricelow' | 'pricehigh' | 'rating';

const sorts: { id: Sort; label: string }[] = [
  { id: 'recommended', label: 'Recommended' },
  { id: 'newest', label: 'Newest' },
  { id: 'pricelow', label: 'Price: low to high' },
  { id: 'pricehigh', label: 'Price: high to low' },
  { id: 'rating', label: 'Top rated' },
];

const pageSize = 8;

/**
 * SHP-05: the products of one category, or all of them.
 *
 * For a recorder: a FlashList that is a grid or a list, a sort choice (ActionSheetIOS on iOS, a
 * bottom sheet on Android), chips that filter, pull to refresh (catalog row SCR-10), and more
 * products that load when the end is reached.
 */
export function ProductListingScreen() {
  const navigation = useNavigation();
  const shopRoutes = useShopRoutes();
  const colors = useColors();
  const { isDark } = useSettings();
  const insets = useSafeAreaInsets();
  const { categoryId } = useLocalSearchParams<{ categoryId?: string }>();
  const [onSaleOnly, setOnSaleOnly] = useState(false);
  const [newIn, setNewIn] = useState(false);
  const [under100, setUnder100] = useState(false);
  const [sort, setSort] = useState<Sort>('recommended');
  const [layout, setLayout] = useState<'grid' | 'list'>('grid');
  const [shown, setShown] = useState(pageSize);
  const [refreshing, setRefreshing] = useState(false);
  const [loadingMore, setLoadingMore] = useState(false);
  const sortSheet = useRef<BottomSheetModal>(null);
  const timers = useRef<ReturnType<typeof setTimeout>[]>([]);

  useEffect(() => {
    const pending = timers.current;
    return () => pending.forEach(clearTimeout);
  }, []);

  useEffect(() => {
    navigation.setOptions({
      title: category(categoryId)?.name ?? 'All products',
    });
  }, [navigation, categoryId]);

  const filtered = products.filter(
    item =>
      (categoryId === undefined || item.categoryId === categoryId) &&
      (!onSaleOnly || onSale(item)) &&
      (!newIn || item.isNew) &&
      (!under100 || item.price < 10000),
  );
  const matches =
    sort === 'newest'
      ? [
          ...filtered.filter(item => item.isNew),
          ...filtered.filter(item => !item.isNew),
        ]
      : sort === 'pricelow'
      ? [...filtered].sort((a, b) => a.price - b.price)
      : sort === 'pricehigh'
      ? [...filtered].sort((a, b) => b.price - a.price)
      : sort === 'rating'
      ? [...filtered].sort((a, b) => b.rating - a.rating)
      : filtered;
  const visible = matches.slice(0, shown);
  const hasMore = visible.length < matches.length;

  const later = (action: () => void, ms: number) => {
    timers.current.push(setTimeout(action, ms));
  };

  const resetFilters = () => {
    setOnSaleOnly(false);
    setNewIn(false);
    setUnder100(false);
    setShown(pageSize);
  };

  const chooseSort = (next: Sort) => {
    setSort(next);
    setShown(pageSize);
  };

  const resetAll = () => {
    resetFilters();
    chooseSort('recommended');
  };

  const openSort = () => {
    if (Platform.OS === 'ios') {
      const options = [
        ...sorts.map(item => item.label),
        'Reset filters and sort',
        'Cancel',
      ];
      ActionSheetIOS.showActionSheetWithOptions(
        {
          title: 'Sort by',
          options,
          cancelButtonIndex: options.length - 1,
          destructiveButtonIndex: options.length - 2,
          userInterfaceStyle: isDark ? 'dark' : 'light',
        },
        index => {
          if (index < sorts.length) {
            chooseSort(sorts[index].id);
          } else if (index === sorts.length) {
            resetAll();
          }
        },
      );
    } else {
      sortSheet.current?.present();
    }
  };

  // Reaching the end loads the next eight after a short wait.
  const loadMore = () => {
    if (!hasMore || loadingMore) {
      return;
    }
    setLoadingMore(true);
    later(() => {
      setShown(count => count + pageSize);
      setLoadingMore(false);
    }, 900);
  };

  // A fake reload: the filters and the order stay, the list starts again at eight.
  const refresh = () => {
    setRefreshing(true);
    later(() => {
      setShown(pageSize);
      setRefreshing(false);
    }, 1200);
  };

  const toggle = (set: React.Dispatch<React.SetStateAction<boolean>>) => () => {
    set(on => !on);
    setShown(pageSize);
  };

  const header = (
    <View>
      <ScrollView
        testID="SHP-05-filters"
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={styles.chips}
      >
        <ShopChip
          testID="SHP-05-filter-sale"
          title="On sale"
          showsCheck
          selected={onSaleOnly}
          onPress={toggle(setOnSaleOnly)}
        />
        <ShopChip
          testID="SHP-05-filter-new"
          title="New in"
          showsCheck
          selected={newIn}
          onPress={toggle(setNewIn)}
        />
        <ShopChip
          testID="SHP-05-filter-under100"
          title="Under $100"
          showsCheck
          selected={under100}
          onPress={toggle(setUnder100)}
        />
      </ScrollView>
      <View style={styles.toolbar}>
        <Text
          style={[
            type.labelLarge,
            styles.count,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {`${matches.length} items`}
        </Text>
        <Pressable
          testID="SHP-05-sort"
          accessibilityRole="button"
          accessibilityLabel={`Sort by, ${
            sorts.find(item => item.id === sort)?.label
          }`}
          onPress={openSort}
          style={({ pressed }) => [
            styles.sortButton,
            pressed && styles.pressed,
          ]}
        >
          <Ionicons name="swap-vertical" size={16} color={colors.primary} />
          <Text
            numberOfLines={1}
            style={[type.labelLarge, { color: colors.primary }]}
          >
            {sorts.find(item => item.id === sort)?.label}
          </Text>
        </Pressable>
        {/* The layout switch, a native segmented control (catalog row BTN-10). */}
        <SegmentedControl
          testID="SHP-05-layout"
          values={['Grid', 'List']}
          selectedIndex={layout === 'grid' ? 0 : 1}
          onChange={event =>
            setLayout(
              event.nativeEvent.selectedSegmentIndex === 0 ? 'grid' : 'list',
            )
          }
          appearance={isDark ? 'dark' : 'light'}
          style={styles.layout}
        />
      </View>
    </View>
  );

  const renderItem = useCallback(
    ({ item, index }: { item: Product; index: number }) =>
      layout === 'grid' ? (
        <ProductCard
          product={item}
          from="listing"
          testPrefix="SHP-05"
          onPress={() => shopRoutes.details(item.number, 'listing')}
          style={index % 2 === 0 ? styles.gridStart : styles.gridEnd}
        />
      ) : (
        <ProductRow
          product={item}
          onPress={() => shopRoutes.details(item.number, 'listing')}
        />
      ),
    [layout, shopRoutes],
  );

  return (
    <View
      testID="SHP-05"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <FlashList
        // A new list for each layout, as the number of columns cannot change in place.
        key={layout}
        testID={layout === 'grid' ? 'SHP-05-grid' : 'SHP-05-list'}
        data={visible}
        numColumns={layout === 'grid' ? 2 : 1}
        keyExtractor={item => String(item.number)}
        renderItem={renderItem}
        ListHeaderComponent={header}
        ListEmptyComponent={
          <EmptyState
            testID="SHP-05-empty"
            title="Nothing matches."
            text="Try fewer filters."
            action={
              <TonalButton title="Clear filters" onPress={resetFilters} />
            }
          />
        }
        ListFooterComponent={
          hasMore ? (
            <ActivityIndicator
              testID="SHP-05-loading-more"
              size="large"
              color={colors.onSurfaceVariant}
              style={styles.loadingMore}
            />
          ) : null
        }
        ItemSeparatorComponent={layout === 'list' ? ListSeparator : undefined}
        onEndReached={loadMore}
        onEndReachedThreshold={0.2}
        refreshControl={
          <RefreshControl
            refreshing={refreshing}
            onRefresh={refresh}
            tintColor={colors.onSurfaceVariant}
            colors={[colors.accent]}
            progressBackgroundColor={colors.surfaceContainerHigh}
          />
        }
        contentContainerStyle={{ paddingBottom: 16 + insets.bottom }}
      />
      {Platform.OS === 'android' ? (
        <SortSheet
          ref={sortSheet}
          current={sort}
          onChoose={chooseSort}
          onReset={resetAll}
        />
      ) : null}
    </View>
  );
}

function ListSeparator() {
  return <Divider style={styles.separator} />;
}

/** A product as one row of the list layout. */
function ProductRow({
  product,
  onPress,
}: {
  product: Product;
  onPress: () => void;
}) {
  const colors = useColors();
  return (
    <View style={styles.row}>
      <Pressable
        testID={`SHP-05-row-${product.number}`}
        accessibilityRole="button"
        accessibilityLabel={product.name}
        onPress={onPress}
        style={({ pressed }) => [styles.rowLink, pressed && styles.pressed]}
      >
        <ShopImage
          uri={productPhotos(product)[0]}
          padding={6}
          sharedTag={photoTag(product.number, 'listing')}
          style={styles.rowPhoto}
        />
        <View style={styles.rowText}>
          <Text
            style={[
              type.labelSmall,
              styles.brand,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {product.brand.toUpperCase()}
          </Text>
          <Text
            numberOfLines={2}
            style={[type.titleMedium, { color: colors.onSurface }]}
          >
            {product.name}
          </Text>
          <PriceText product={product} />
          <RatingText rating={product.rating} count={product.reviewCount} />
        </View>
      </Pressable>
      <FavoriteToggle
        productNumber={product.number}
        testID={`SHP-05-favorite-${product.number}`}
      />
    </View>
  );
}

function renderBackdrop(props: BottomSheetBackdropProps) {
  return (
    <BottomSheetBackdrop {...props} appearsOnIndex={0} disappearsOnIndex={-1} />
  );
}

/** Android's sort choice: a bottom sheet with one radio row per order, and a reset. */
function SortSheet({
  ref,
  current,
  onChoose,
  onReset,
}: {
  ref: React.Ref<BottomSheetModal>;
  current: Sort;
  onChoose: (sort: Sort) => void;
  onReset: () => void;
}) {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const close = () => {
    if (ref && typeof ref === 'object') {
      ref.current?.dismiss();
    }
  };
  return (
    <BottomSheetModal
      ref={ref}
      backdropComponent={renderBackdrop}
      backgroundStyle={{ backgroundColor: colors.surfaceContainerLow }}
      handleIndicatorStyle={{ backgroundColor: colors.outline }}
    >
      <BottomSheetView
        testID="SHP-05-sort-menu"
        style={[styles.sheet, { paddingBottom: 16 + insets.bottom }]}
      >
        <Text
          style={[
            type.titleLarge,
            styles.sheetTitle,
            { color: colors.onSurface },
          ]}
        >
          Sort by
        </Text>
        <View accessibilityRole="radiogroup">
          {sorts.map(item => {
            const selected = item.id === current;
            return (
              <Pressable
                key={item.id}
                testID={`SHP-05-sort-${item.id}`}
                accessibilityRole="radio"
                accessibilityState={{ checked: selected }}
                onPress={() => {
                  onChoose(item.id);
                  close();
                }}
                style={styles.sheetRow}
              >
                <Ionicons
                  name={selected ? 'radio-button-on' : 'radio-button-off'}
                  size={22}
                  color={selected ? colors.primary : colors.outline}
                />
                <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
                  {item.label}
                </Text>
              </Pressable>
            );
          })}
        </View>
        <Divider />
        <Pressable
          testID="SHP-05-sort-reset"
          accessibilityRole="button"
          onPress={() => {
            onReset();
            close();
          }}
          style={styles.sheetRow}
        >
          <Ionicons name="close" size={22} color={colors.onSurfaceVariant} />
          <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
            Reset filters and sort
          </Text>
        </Pressable>
      </BottomSheetView>
    </BottomSheetModal>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  chips: {
    gap: 8,
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  toolbar: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
    paddingHorizontal: 16,
    paddingVertical: 4,
  },
  count: {
    flex: 1,
  },
  sortButton: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    flexShrink: 1,
    paddingVertical: 12,
    paddingHorizontal: 4,
  },
  pressed: {
    opacity: 0.6,
  },
  layout: {
    width: 110,
  },
  gridStart: {
    paddingStart: 16,
    paddingEnd: 6,
    paddingTop: 4,
  },
  gridEnd: {
    paddingStart: 6,
    paddingEnd: 16,
    paddingTop: 4,
  },
  loadingMore: {
    paddingVertical: 24,
  },
  separator: {
    marginHorizontal: 16,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
    paddingVertical: 12,
  },
  rowLink: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
  },
  rowPhoto: {
    width: 96,
    height: 116,
    borderRadius: radius.small,
  },
  rowText: {
    flex: 1,
    gap: 4,
  },
  brand: {
    letterSpacing: 1,
  },
  sheet: {
    paddingHorizontal: 8,
  },
  sheetTitle: {
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  sheetRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    minHeight: 52,
    paddingHorizontal: 16,
  },
});
