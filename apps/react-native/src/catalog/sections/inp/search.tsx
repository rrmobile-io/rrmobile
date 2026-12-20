import React, { useCallback, useLayoutEffect, useRef, useState } from 'react';
import { FlatList, Pressable, StyleSheet, Text, View } from 'react-native';
import { useNavigation } from '@react-navigation/native';
import type { NativeStackNavigationProp } from '@react-navigation/native-stack';
import type { SearchBarCommands } from 'react-native-screens';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import type { RootStackParamList } from '../../../navigation/types';
import { useColors } from '../../../settings/Settings';
import type { Palette } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element } from '../../components/Element';
import { Fabric, matchingFabrics, slug } from './fabrics';
import { SmallButton } from './ui';

// Rows INP-12 and INP-13 of the Text input section, and the screens they open. A search field
// of the native stack belongs to the navigation bar, so each case is a screen of its own, which
// sets headerSearchBarOptions on itself.

type Navigation = NativeStackNavigationProp<RootStackParamList>;

function useOpenDemo() {
  const navigation = useNavigation<Navigation>();
  return (id: string) => navigation.navigate('CatalogDemo', { id });
}

/** The colors of the search bar, from the theme. */
function searchColors(colors: Palette) {
  return {
    textColor: colors.onSurface,
    hintTextColor: colors.onSurfaceVariant,
    headerIconColor: colors.onSurface,
    tintColor: colors.primary,
  };
}

// MARK: - INP-12

export function SearchFields() {
  const open = useOpenDemo();
  return (
    <Element
      id="INP-12"
      title="searchable"
      note="iOS puts a UISearchController in the navigation bar; Android a search view in the toolbar. Each case opens a screen of its own."
    >
      <SmallButton
        testID="INP-12-always"
        title="Always shown, with a placeholder"
        onPress={() => open('INP-12-always')}
      />
      <SmallButton
        testID="INP-12-scroll"
        title="Hidden while the list scrolls"
        onPress={() => open('INP-12-scroll')}
      />
    </Element>
  );
}

function FabricRow({ fabric, testID }: { fabric: Fabric; testID: string }) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      style={[styles.listRow, { borderBottomColor: colors.outlineVariant }]}
    >
      <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
        {fabric.name}
      </Text>
      <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
        {fabric.family}
      </Text>
    </View>
  );
}

function NoResults() {
  const colors = useColors();
  return (
    <Text
      style={[type.bodyLarge, styles.empty, { color: colors.onSurfaceVariant }]}
    >
      No fabric matches the search.
    </Text>
  );
}

/** A screen whose search field filters the fabrics. */
function SearchScreen({
  id,
  hideWhenScrolling,
  footer,
}: {
  id: string;
  hideWhenScrolling: boolean;
  footer?: string;
}) {
  const navigation = useNavigation<Navigation>();
  const colors = useColors();
  const [query, setQuery] = useState('');

  useLayoutEffect(() => {
    navigation.setOptions({
      headerSearchBarOptions: {
        placeholder: 'Search fabrics',
        hideWhenScrolling,
        cancelButtonText: 'Cancel',
        autoCapitalize: 'none',
        onChangeText: event => setQuery(event.nativeEvent.text),
        onCancelButtonPress: () => setQuery(''),
        onClose: () => setQuery(''),
        ...searchColors(colors),
      },
    });
  }, [navigation, colors, hideWhenScrolling]);

  return (
    <FlatList
      testID={id}
      style={{ backgroundColor: colors.background }}
      contentInsetAdjustmentBehavior="automatic"
      keyboardDismissMode="on-drag"
      data={matchingFabrics(query)}
      keyExtractor={fabric => fabric.name}
      renderItem={({ item }) => (
        <FabricRow fabric={item} testID={`${id}-${slug(item.name)}`} />
      )}
      ListEmptyComponent={NoResults}
      ListFooterComponent={
        footer ? (
          <Text
            style={[
              type.bodySmall,
              styles.footer,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {footer}
          </Text>
        ) : undefined
      }
    />
  );
}

export function SearchAlwaysShownDemo() {
  return <SearchScreen id="INP-12-always" hideWhenScrolling={false} />;
}

export function SearchHiddenWhileScrollingDemo() {
  return (
    <SearchScreen
      id="INP-12-scroll"
      hideWhenScrolling
      footer="On iOS, scroll the list up: the search field slides under the navigation bar."
    />
  );
}

// MARK: - INP-13

export function SearchWithSuggestions() {
  const open = useOpenDemo();
  return (
    <Element
      id="INP-13"
      title="Expanded search bars"
      note="While the field has the focus, suggestions and recent searches show under it, with the typed part in bold."
    >
      <Caption>A screen of its own</Caption>
      <SmallButton
        testID="INP-13-suggestions"
        title="Suggestions and recent searches"
        onPress={() => open('INP-13-suggestions')}
      />
    </Element>
  );
}

/** A name with the part that matches the query in bold, as nested spans. */
function Highlighted({ name, query }: { name: string; query: string }) {
  const colors = useColors();
  const start = name.toLowerCase().indexOf(query.trim().toLowerCase());
  const length = query.trim().length;
  if (start < 0 || length === 0) {
    return (
      <Text style={[type.bodyLarge, { color: colors.onSurface }]}>{name}</Text>
    );
  }
  return (
    <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
      {name.slice(0, start)}
      <Text style={styles.bold}>{name.slice(start, start + length)}</Text>
      {name.slice(start + length)}
    </Text>
  );
}

type SuggestionItem =
  | { kind: 'header'; key: string; title: string }
  | { kind: 'recent'; key: string; text: string }
  | { kind: 'suggestion'; key: string; text: string }
  | { kind: 'result'; key: string; fabric: Fabric };

const tries = ['Cotton', 'Wool', 'Twill'];

export function SearchSuggestionsDemo() {
  const navigation = useNavigation<Navigation>();
  const colors = useColors();
  const searchBar = useRef<SearchBarCommands>(null);
  const [query, setQuery] = useState('');
  const [focused, setFocused] = useState(false);
  const [recent, setRecent] = useState(['Linen', 'Merino']);

  const remember = useCallback((text: string) => {
    const trimmed = text.trim();
    if (trimmed !== '') {
      setRecent(current =>
        [trimmed, ...current.filter(item => item !== trimmed)].slice(0, 5),
      );
    }
  }, []);

  useLayoutEffect(() => {
    navigation.setOptions({
      headerSearchBarOptions: {
        ref: searchBar,
        placeholder: 'Search fabrics',
        hideWhenScrolling: false,
        autoCapitalize: 'none',
        onChangeText: event => setQuery(event.nativeEvent.text),
        onFocus: () => setFocused(true),
        onBlur: () => setFocused(false),
        onCancelButtonPress: () => setQuery(''),
        onClose: () => setQuery(''),
        onSearchButtonPress: event => remember(event.nativeEvent.text),
        ...searchColors(colors),
      },
    });
  }, [navigation, colors, remember]);

  // Taps a suggestion into the field: the text is set, the search remembered, the keyboard put away.
  const choose = (text: string) => {
    searchBar.current?.setText(text);
    setQuery(text);
    remember(text);
    searchBar.current?.blur();
  };

  let items: SuggestionItem[];
  if (focused && query.trim() === '') {
    items = [
      { kind: 'header', key: 'h-recent', title: 'Recent searches' },
      ...recent.map(text => ({
        kind: 'recent' as const,
        key: `r-${text}`,
        text,
      })),
      { kind: 'header', key: 'h-try', title: 'Try' },
      ...tries.map(text => ({
        kind: 'suggestion' as const,
        key: `s-${text}`,
        text,
      })),
    ];
  } else if (focused) {
    items = [
      { kind: 'header', key: 'h-suggestions', title: 'Suggestions' },
      ...matchingFabrics(query)
        .slice(0, 6)
        .map(fabric => ({
          kind: 'suggestion' as const,
          key: `s-${fabric.name}`,
          text: fabric.name,
        })),
    ];
  } else {
    items = matchingFabrics(query).map(fabric => ({
      kind: 'result' as const,
      key: `f-${fabric.name}`,
      fabric,
    }));
  }

  const renderItem = ({ item }: { item: SuggestionItem }) => {
    switch (item.kind) {
      case 'header':
        return (
          <Text
            style={[
              type.labelMedium,
              styles.header,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {item.title}
          </Text>
        );
      case 'recent':
      case 'suggestion':
        return (
          <Pressable
            testID={`INP-13-${item.kind}-${slug(item.text)}`}
            accessibilityRole="button"
            onPress={() => choose(item.text)}
            style={({ pressed }) => [
              styles.listRow,
              styles.suggestion,
              { borderBottomColor: colors.outlineVariant },
              pressed && { backgroundColor: colors.surfaceContainer },
            ]}
          >
            <Ionicons
              name={item.kind === 'recent' ? 'time-outline' : 'search'}
              size={18}
              color={colors.onSurfaceVariant}
            />
            <Highlighted name={item.text} query={query} />
          </Pressable>
        );
      case 'result':
        return (
          <FabricRow
            fabric={item.fabric}
            testID={`INP-13-result-${slug(item.fabric.name)}`}
          />
        );
    }
  };

  return (
    <FlatList
      testID="INP-13-list"
      style={{ backgroundColor: colors.background }}
      contentInsetAdjustmentBehavior="automatic"
      keyboardShouldPersistTaps="handled"
      data={items}
      keyExtractor={item => item.key}
      renderItem={renderItem}
      ListEmptyComponent={NoResults}
    />
  );
}

const styles = StyleSheet.create({
  listRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingHorizontal: 20,
    paddingVertical: 14,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  suggestion: {
    justifyContent: 'flex-start',
    gap: 12,
  },
  header: {
    paddingHorizontal: 20,
    paddingTop: 20,
    paddingBottom: 6,
  },
  empty: {
    padding: 20,
  },
  footer: {
    padding: 20,
  },
  bold: {
    fontWeight: '700',
  },
});
