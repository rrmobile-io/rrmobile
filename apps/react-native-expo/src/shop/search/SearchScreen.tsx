import React, { useCallback, useLayoutEffect, useRef, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { BottomSheetModal } from '@gorhom/bottom-sheet';
import { Ionicons } from '@expo/vector-icons';
import { useFocusEffect, useNavigation } from 'expo-router';
import { FlashList } from '@shopify/flash-list';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import type { SearchBarCommands } from 'react-native-screens';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import { popularSearches } from '../data/shopAccount';
import { products } from '../data/shopData';
import {
  activeCount,
  allSizes,
  colorGroups,
  matchesFilters,
  matchesQuery,
  noFilters,
  priceIsSet,
  priceLabel,
  SearchFilters,
  suggestionsFor,
} from '../data/searchFilters';
import { useShop, useShopStore } from '../data/shopState';
import { ProductCard } from '../components/ProductViews';
import {
  EmptyState,
  HeaderButtons,
  HeaderIconButton,
  SettingsHeaderButton,
  TonalButton,
} from '../components/ShopComponents';
import { useShopRoutes } from '../navigation';
import { FilterSheet } from './FilterSheet';

type SearchBarEvent = { nativeEvent: { text: string } };

type ActiveChip = { id: string; title: string; remove: () => void };

/**
 * SHP-06: search with filters.
 *
 * For a recorder: the search field in the native header (catalog row INP-13) with suggestions
 * that change as the user types, chips that come and go, a sheet with two heights, a slider
 * with two thumbs, and typed text that is not private.
 */
export function SearchScreen() {
  const navigation = useNavigation();
  const shopRoutes = useShopRoutes();
  const colors = useColors();
  const shop = useShop();
  const store = useShopStore();
  const insets = useSafeAreaInsets();
  const searchBar = useRef<SearchBarCommands>(null);
  const filterSheet = useRef<BottomSheetModal>(null);

  /** What is in the field, and what was searched for last. */
  const [text, setText] = useState('');
  const [query, setQuery] = useState('');
  const [searching, setSearching] = useState(false);
  const [filters, setFilters] = useState<SearchFilters>(noFilters);

  const results = products.filter(
    item => matchesQuery(item, query) && matchesFilters(filters, item),
  );

  const submit = useCallback(
    (words: string) => {
      const clean = words.trim();
      setQuery(clean);
      store.recordSearch(clean);
      setSearching(false);
      searchBar.current?.setText(clean);
      searchBar.current?.blur();
    },
    [store],
  );

  const clearQuery = () => {
    setQuery('');
    setText('');
    searchBar.current?.clearText();
  };

  // Takes what other screens left for this one: a photo search's result, or a request from
  // the home screen to open the search field.
  useFocusEffect(
    useCallback(() => {
      const snapshot = store.getSnapshot();
      if (snapshot.photoSearchQuery) {
        setQuery(snapshot.photoSearchQuery);
        searchBar.current?.setText(snapshot.photoSearchQuery);
        store.setPhotoSearchQuery(undefined);
      }
      if (snapshot.searchExpand) {
        store.setSearchExpand(false);
        // The header's search bar exists once the screen is laid out.
        const timer = setTimeout(() => searchBar.current?.focus(), 350);
        return () => clearTimeout(timer);
      }
      return undefined;
    }, [store]),
  );

  const count = activeCount(filters);

  const renderHeaderButtons = useCallback(
    () => (
      <HeaderButtons>
        <HeaderIconButton
          icon="camera-outline"
          label="Search by photo"
          testID="SHP-06-photo"
          onPress={() => shopRoutes.photoSearch()}
        />
        <HeaderIconButton
          icon="filter"
          label={count > 0 ? `Filters, ${count} on` : 'Filters'}
          badge={count}
          testID="SHP-06-filters"
          onPress={() => filterSheet.current?.present()}
        />
        <SettingsHeaderButton />
      </HeaderButtons>
    ),
    [shopRoutes, count],
  );

  useLayoutEffect(() => {
    navigation.setOptions({
      headerSearchBarOptions: {
        ref: searchBar,
        placeholder: 'Search the shop',
        autoCapitalize: 'none',
        hideWhenScrolling: false,
        obscureBackground: false,
        hideNavigationBar: false,
        tintColor: colors.primary,
        textColor: colors.onSurface,
        headerIconColor: colors.onSurface,
        hintTextColor: colors.onSurfaceVariant,
        onChangeText: (event: SearchBarEvent) =>
          setText(event.nativeEvent.text),
        onSearchButtonPress: (event: SearchBarEvent) =>
          submit(event.nativeEvent.text),
        onFocus: () => setSearching(true),
        onCancelButtonPress: () => setSearching(false),
        onClose: () => setSearching(false),
      },
      headerRight: renderHeaderButtons,
    });
  }, [navigation, colors, submit, renderHeaderButtons]);

  const found = results.length === 1 ? '1 result' : `${results.length} results`;
  const title = query
    ? `${found} for “${query}”`
    : count === 0
    ? 'Everything in the shop'
    : found;

  // One chip per thing that narrows the search; tapping a chip takes it away.
  const chips: ActiveChip[] = [];
  if (query) {
    chips.push({ id: 'query', title: `“${query}”`, remove: clearQuery });
  }
  if (priceIsSet(filters)) {
    chips.push({
      id: 'price',
      title: priceLabel(filters),
      remove: () =>
        setFilters(current => ({
          ...current,
          minPrice: noFilters.minPrice,
          maxPrice: noFilters.maxPrice,
        })),
    });
  }
  for (const size of allSizes.filter(item => filters.sizes.includes(item))) {
    chips.push({
      id: `size-${size}`,
      title: `Size ${size}`,
      remove: () =>
        setFilters(current => ({
          ...current,
          sizes: current.sizes.filter(item => item !== size),
        })),
    });
  }
  for (const group of colorGroups.filter(item =>
    filters.colors.includes(item.id),
  )) {
    chips.push({
      id: `color-${group.id}`,
      title: group.label,
      remove: () =>
        setFilters(current => ({
          ...current,
          colors: current.colors.filter(item => item !== group.id),
        })),
    });
  }
  if (filters.onSaleOnly) {
    chips.push({
      id: 'sale',
      title: 'On sale',
      remove: () => setFilters(current => ({ ...current, onSaleOnly: false })),
    });
  }
  if (filters.newOnly) {
    chips.push({
      id: 'new',
      title: 'New in',
      remove: () => setFilters(current => ({ ...current, newOnly: false })),
    });
  }

  const header = (
    <View style={styles.header}>
      <Text
        testID="SHP-06-result-count"
        style={[type.titleLarge, { color: colors.onSurface }]}
      >
        {title}
      </Text>
      {chips.length > 0 ? (
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={styles.chips}
        >
          {chips.map(chip => (
            <Pressable
              key={chip.id}
              testID={`SHP-06-chip-${chip.id}`}
              accessibilityRole="button"
              accessibilityLabel={`Remove ${chip.title}`}
              onPress={chip.remove}
              style={[
                styles.chip,
                { backgroundColor: colors.secondaryContainer },
              ]}
            >
              <Text
                style={[
                  type.labelLarge,
                  { color: colors.onSecondaryContainer },
                ]}
              >
                {chip.title}
              </Text>
              <Ionicons
                name="close"
                size={13}
                color={colors.onSecondaryContainer}
              />
            </Pressable>
          ))}
        </ScrollView>
      ) : null}
    </View>
  );

  return (
    <View
      testID="SHP-06-results"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <FlashList
        data={results}
        numColumns={2}
        keyExtractor={item => String(item.number)}
        keyboardDismissMode="on-drag"
        ListHeaderComponent={header}
        ListEmptyComponent={
          <EmptyState
            testID="SHP-06-empty"
            icon="search"
            title="Nothing matches"
            text="Try fewer words or fewer filters."
            action={
              <TonalButton
                title="Clear search and filters"
                onPress={() => {
                  setFilters(noFilters);
                  clearQuery();
                }}
              />
            }
          />
        }
        contentContainerStyle={{ paddingBottom: 24 + insets.bottom }}
        renderItem={({ item, index }) => (
          <ProductCard
            product={item}
            from="search"
            testPrefix="SHP-06"
            onPress={() => shopRoutes.details(item.number, 'search')}
            style={index % 2 === 0 ? styles.gridStart : styles.gridEnd}
          />
        )}
      />
      {searching ? (
        <Suggestions
          text={text}
          recent={shop.recentSearches}
          onSearch={submit}
          onForget={recent => store.forgetSearch(recent)}
          onFill={suggestion => {
            const filled = `${suggestion} `;
            setText(filled);
            searchBar.current?.setText(filled);
          }}
        />
      ) : null}
      <FilterSheet
        ref={filterSheet}
        filters={filters}
        query={query}
        onApply={setFilters}
      />
    </View>
  );
}

/**
 * Shown over the results while the search field is open: recent and popular searches before
 * anything is typed, then suggestions with the typed part in bold.
 */
function Suggestions({
  text,
  recent,
  onSearch,
  onForget,
  onFill,
}: {
  text: string;
  recent: string[];
  onSearch: (words: string) => void;
  onForget: (recent: string) => void;
  onFill: (suggestion: string) => void;
}) {
  const colors = useColors();
  const typed = text.trim();
  const found = suggestionsFor(text);

  const row = (
    key: string,
    icon: 'time-outline' | 'search',
    label: React.ReactNode,
    words: string,
    trailing?: React.ReactNode,
  ) => (
    <View key={key} style={styles.suggestionRow}>
      <Pressable
        testID={`SHP-06-suggestion-${words}`}
        accessibilityRole="button"
        accessibilityLabel={words}
        onPress={() => onSearch(words)}
        style={styles.suggestionLink}
      >
        <Ionicons name={icon} size={18} color={colors.onSurfaceVariant} />
        <Text
          numberOfLines={1}
          style={[
            type.bodyLarge,
            styles.suggestionText,
            { color: colors.onSurface },
          ]}
        >
          {label}
        </Text>
      </Pressable>
      {trailing}
    </View>
  );

  const sectionTitle = (title: string) => (
    <Text
      style={[
        type.labelLarge,
        styles.sectionTitle,
        { color: colors.onSurfaceVariant },
      ]}
    >
      {title}
    </Text>
  );

  return (
    <View
      testID="SHP-06-suggestions"
      style={[StyleSheet.absoluteFill, { backgroundColor: colors.background }]}
    >
      <ScrollView
        keyboardShouldPersistTaps="handled"
        contentContainerStyle={styles.suggestions}
      >
        {typed === '' ? (
          <>
            {recent.length > 0 ? sectionTitle('Recent searches') : null}
            {recent.map(item =>
              row(
                `recent-${item}`,
                'time-outline',
                item,
                item,
                <Pressable
                  testID={`SHP-06-forget-${item}`}
                  accessibilityRole="button"
                  accessibilityLabel={`Forget “${item}”`}
                  onPress={() => onForget(item)}
                  style={styles.suggestionButton}
                >
                  <Ionicons
                    name="close"
                    size={18}
                    color={colors.onSurfaceVariant}
                  />
                </Pressable>,
              ),
            )}
            {sectionTitle('Popular right now')}
            {popularSearches.map(item =>
              row(`popular-${item}`, 'search', item, item),
            )}
          </>
        ) : found.length === 0 ? (
          <Text
            style={[
              type.bodyMedium,
              styles.noSuggestions,
              { color: colors.onSurfaceVariant },
            ]}
          >
            No suggestions. Press search to look anyway.
          </Text>
        ) : (
          found.map(suggestion =>
            row(
              `found-${suggestion}`,
              'search',
              <BoldPart text={suggestion} part={typed} />,
              suggestion,
              <Pressable
                testID={`SHP-06-fill-${suggestion}`}
                accessibilityRole="button"
                accessibilityLabel={`Put “${suggestion}” in the search field`}
                onPress={() => onFill(suggestion)}
                style={styles.suggestionButton}
              >
                <Ionicons
                  name="arrow-up-outline"
                  size={18}
                  color={colors.onSurfaceVariant}
                  style={styles.fillArrow}
                />
              </Pressable>,
            ),
          )
        )}
      </ScrollView>
    </View>
  );
}

/** The suggestion with the typed part in bold: nested Text, joined into one native text view. */
function BoldPart({ text, part }: { text: string; part: string }) {
  const at = text.toLowerCase().indexOf(part.toLowerCase());
  if (at < 0 || part === '') {
    return <>{text}</>;
  }
  return (
    <>
      {text.slice(0, at)}
      <Text style={styles.bold}>{text.slice(at, at + part.length)}</Text>
      {text.slice(at + part.length)}
    </>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  header: {
    gap: 8,
    paddingHorizontal: 16,
    paddingTop: 8,
    paddingBottom: 4,
  },
  chips: {
    gap: 8,
  },
  chip: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    minHeight: 34,
    paddingHorizontal: 12,
    borderRadius: 17,
  },
  gridStart: {
    paddingStart: 16,
    paddingEnd: 6,
    paddingTop: 12,
  },
  gridEnd: {
    paddingStart: 6,
    paddingEnd: 16,
    paddingTop: 12,
  },
  suggestions: {
    paddingVertical: 8,
  },
  sectionTitle: {
    paddingHorizontal: 16,
    paddingTop: 16,
    paddingBottom: 4,
  },
  suggestionRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingStart: 16,
    paddingEnd: 4,
    minHeight: 48,
  },
  suggestionLink: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    minHeight: 48,
  },
  suggestionText: {
    flex: 1,
  },
  suggestionButton: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  fillArrow: {
    transform: [{ rotate: '-45deg' }],
  },
  noSuggestions: {
    padding: 16,
  },
  bold: {
    fontWeight: '700',
  },
});
