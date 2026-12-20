import React, { useRef, useState } from 'react';
import {
  FlatList,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { Image } from 'expo-image';
import Animated, {
  FadeIn,
  FadeOut,
  LinearTransition,
} from 'react-native-reanimated';
import PagerView from 'react-native-pager-view';
import { FlashList } from '@shopify/flash-list';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Box, DemoButton, NumberedRow, OpenDemo, products } from './kit';

// Rows SCR-01 to SCR-08. A vertical list that scrolls by itself opens a screen of its own: a
// FlatList inside the page's vertical ScrollView would lose its windowing, and React Native
// reports it as an error.

export function LongLists() {
  return (
    <Element
      id="SCR-01"
      title="LazyColumn"
      note="1,000 rows of four kinds. The FlatList keeps only the rows near the screen. Section headers stick by default on iOS only, so the SectionList turns them on."
    >
      <OpenDemo id="SCR-01-list" title="1,000 rows in a FlatList" />
      <OpenDemo
        id="SCR-01-sections"
        title="A SectionList with headers, footers and separators"
      />
    </Element>
  );
}

type Item = { id: number; name: string };

const firstItems: Item[] = [
  { id: 1, name: 'Linen shirt' },
  { id: 2, name: 'Wool coat' },
  { id: 3, name: 'Canvas tote' },
  { id: 4, name: 'Denim jacket' },
];

export function ItemChanges() {
  const colors = useColors();
  const [items, setItems] = useState(firstItems);
  const next = useRef(5);

  return (
    <Element
      id="SCR-02"
      title="Item changes"
      note="Reanimated's Animated.FlatList: rows fade in and out (entering, exiting), and the others slide to their places (itemLayoutAnimation with LinearTransition)."
    >
      <SampleRow>
        <DemoButton
          testID="SCR-02-add"
          title="Add"
          onPress={() => {
            const id = next.current++;
            setItems(current => [{ id, name: `New item ${id}` }, ...current]);
          }}
        />
        <DemoButton
          testID="SCR-02-remove"
          title="Remove the last"
          disabled={items.length === 0}
          onPress={() => setItems(current => current.slice(0, -1))}
        />
        <DemoButton
          testID="SCR-02-move"
          title="First to the end"
          disabled={items.length < 2}
          onPress={() =>
            setItems(([first, ...rest]) => (first ? [...rest, first] : rest))
          }
        />
        <DemoButton
          testID="SCR-02-shuffle"
          title="Shuffle"
          onPress={() =>
            setItems(current =>
              current
                .map(item => ({ item, key: Math.random() }))
                .sort((a, b) => a.key - b.key)
                .map(({ item }) => item),
            )
          }
        />
      </SampleRow>
      <Animated.FlatList
        testID="SCR-02-list"
        style={styles.stretch}
        data={items}
        keyExtractor={item => String(item.id)}
        scrollEnabled={false}
        itemLayoutAnimation={LinearTransition}
        renderItem={({ item }) => (
          <Animated.View
            testID={`SCR-02-item-${item.id}`}
            entering={FadeIn}
            exiting={FadeOut}
            style={[
              styles.itemRow,
              { backgroundColor: colors.surfaceContainer },
            ]}
          >
            <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
              {item.name}
            </Text>
          </Animated.View>
        )}
      />
      <Readout testID="SCR-02-count">{`${items.length} rows`}</Readout>
    </Element>
  );
}

export function RowsInsideAList() {
  const strips = [
    { title: 'Dresses', from: 1 },
    { title: 'Shirts and shoes', from: 10 },
    { title: 'Bags and more', from: 15 },
  ];
  return (
    <Element
      id="SCR-03"
      title="LazyRow inside a vertical list"
      note="A vertical FlatList whose cells each hold a horizontal FlatList. The page scrolls up and down; each strip scrolls sideways."
    >
      <FlatList
        testID="SCR-03-list"
        style={styles.stretch}
        data={strips}
        keyExtractor={strip => strip.title}
        scrollEnabled={false}
        renderItem={({ item, index }) => (
          <View style={styles.strip}>
            <Caption>{item.title}</Caption>
            <ProductStrip
              testID={`SCR-03-strip-${index + 1}`}
              from={item.from}
            />
          </View>
        )}
      />
    </Element>
  );
}

function ProductStrip({ testID, from }: { testID: string; from: number }) {
  const colors = useColors();
  const numbers = Array.from(
    { length: 8 },
    (_, i) => ((from + i - 1) % 24) + 1,
  );
  return (
    <FlatList
      testID={testID}
      horizontal
      showsHorizontalScrollIndicator={false}
      data={numbers}
      keyExtractor={number => String(number)}
      contentContainerStyle={styles.stripContent}
      renderItem={({ item }) => {
        const uri = productImage(item);
        return (
          <View testID={`${testID}-product-${item}`} style={styles.stripCell}>
            {uri ? (
              <Image
                source={{ uri }}
                style={[
                  styles.stripImage,
                  { backgroundColor: colors.surfaceContainerHigh },
                ]}
              />
            ) : null}
            <Text
              numberOfLines={1}
              style={[type.labelMedium, { color: colors.onSurface }]}
            >
              {products[item - 1].name}
            </Text>
          </View>
        );
      }}
    />
  );
}

function GridCell({ number }: { number: number }) {
  const colors = useColors();
  return (
    <View
      testID={`cell-${number}`}
      style={[styles.cell, { backgroundColor: colors.surfaceContainerHighest }]}
    >
      <Text style={[type.labelMedium, { color: colors.onSurface }]}>
        {number}
      </Text>
    </View>
  );
}

const sixCells = [1, 2, 3, 4, 5, 6];
const sixtyCells = Array.from({ length: 60 }, (_, i) => i + 1);
const fifteenColumns = Array.from({ length: 15 }, (_, i) => i);

export function Grids() {
  return (
    <Element id="SCR-04" title="LazyVerticalGrid, LazyHorizontalGrid">
      <Caption>
        FlatList with numColumns 2, and a gap from columnWrapperStyle
      </Caption>
      <FlatList
        testID="SCR-04-two"
        style={styles.stretch}
        data={sixCells}
        numColumns={2}
        scrollEnabled={false}
        keyExtractor={number => String(number)}
        columnWrapperStyle={styles.columns}
        contentContainerStyle={styles.gridRows}
        renderItem={({ item }) => <GridCell number={item} />}
      />
      <Caption>Three columns</Caption>
      <FlatList
        testID="SCR-04-three"
        style={styles.stretch}
        data={sixCells}
        numColumns={3}
        scrollEnabled={false}
        keyExtractor={number => String(number)}
        columnWrapperStyle={styles.columns}
        contentContainerStyle={styles.gridRows}
        renderItem={({ item }) => <GridCell number={item} />}
      />
      <Caption>
        A FlashList grid of 60 cells in three columns, which scrolls
      </Caption>
      <Box height={200}>
        <FlashList
          testID="SCR-04-flash"
          data={sixtyCells}
          numColumns={3}
          nestedScrollEnabled
          keyExtractor={number => String(number)}
          renderItem={({ item }) => (
            <View style={styles.flashCell}>
              <GridCell number={item} />
            </View>
          )}
        />
      </Box>
      <Caption>A horizontal grid of two rows</Caption>
      <FlatList
        testID="SCR-04-horizontal"
        style={styles.stretch}
        horizontal
        showsHorizontalScrollIndicator={false}
        data={fifteenColumns}
        keyExtractor={column => String(column)}
        contentContainerStyle={styles.columns}
        renderItem={({ item }) => (
          <View style={styles.gridColumn}>
            <GridCell number={item * 2 + 1} />
            <GridCell number={item * 2 + 2} />
          </View>
        )}
      />
    </Element>
  );
}

const cardHeights = [120, 190, 150, 230, 170];
const masonryCards = Array.from({ length: 30 }, (_, i) => ({
  number: i + 1,
  product: (i % 24) + 1,
  height: cardHeights[i % cardHeights.length],
}));

export function StaggeredGrid() {
  const colors = useColors();
  return (
    <Element
      id="SCR-05"
      title="LazyVerticalStaggeredGrid, LazyHorizontalStaggeredGrid"
      note="FlashList with masonry: 30 cards of different heights in two columns. Each card goes into the shorter column."
    >
      <Box height={380}>
        <FlashList
          testID="SCR-05-masonry"
          data={masonryCards}
          numColumns={2}
          masonry
          nestedScrollEnabled
          keyExtractor={card => String(card.number)}
          renderItem={({ item }) => {
            const uri = productImage(item.product);
            return (
              <View
                testID={`SCR-05-card-${item.number}`}
                style={[
                  styles.masonryCard,
                  {
                    height: item.height,
                    backgroundColor: colors.surfaceContainer,
                  },
                ]}
              >
                {uri ? (
                  <Image
                    source={{ uri }}
                    contentFit="cover"
                    recyclingKey={uri}
                    style={styles.masonryImage}
                  />
                ) : null}
                <Text
                  numberOfLines={1}
                  style={[
                    type.labelMedium,
                    styles.masonryLabel,
                    { color: colors.onSurface },
                  ]}
                >
                  {products[item.product - 1].name}
                </Text>
              </View>
            );
          }}
        />
      </Box>
    </Element>
  );
}

const sixtyRows = Array.from({ length: 60 }, (_, i) => i + 1);
const twentyChips = Array.from({ length: 20 }, (_, i) => i + 1);

export function PlainScrollViews() {
  const colors = useColors();
  return (
    <Element
      id="SCR-06"
      title="verticalScroll, horizontalScroll"
      note="A ScrollView is not lazy: all of its children exist at once."
    >
      <Caption>A column of 60 rows</Caption>
      <Box height={220}>
        <ScrollView testID="SCR-06-column" nestedScrollEnabled>
          {sixtyRows.map(number => (
            <NumberedRow key={number} number={number} text="Line" />
          ))}
        </ScrollView>
      </Box>
      <Caption>
        A horizontal ScrollView, with gap and padding in contentContainerStyle
      </Caption>
      <ScrollView
        testID="SCR-06-horizontal"
        horizontal
        style={styles.stretch}
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={styles.chipRow}
      >
        {twentyChips.map(number => (
          <View
            key={number}
            style={[
              styles.chip,
              { backgroundColor: colors.secondaryContainer },
            ]}
          >
            <Text
              style={[type.labelLarge, { color: colors.onSecondaryContainer }]}
            >
              {`Chip ${number}`}
            </Text>
          </View>
        ))}
      </ScrollView>
      <Caption>contentInset: 32 points above and below the content</Caption>
      {Platform.OS === 'ios' ? (
        <Box height={180}>
          <ScrollView
            testID="SCR-06-inset"
            contentInset={{ top: 32, bottom: 32 }}
            contentOffset={{ x: 0, y: -32 }}
            style={{ backgroundColor: colors.accentContainer }}
            contentContainerStyle={{ backgroundColor: colors.background }}
          >
            {sixtyRows.slice(0, 12).map(number => (
              <NumberedRow key={number} number={number} />
            ))}
          </ScrollView>
        </Box>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
    </Element>
  );
}

const fortyRows = Array.from({ length: 40 }, (_, i) => i + 1);

export function NestedScroll() {
  return (
    <Element
      id="SCR-07"
      title="Nested scroll"
      note="On Android an inner ScrollView scrolls only with nestedScrollEnabled; without it the page takes the drag. iOS nests scroll views by itself."
    >
      <OpenDemo
        id="SCR-07-header"
        title="A header that collapses over a list"
      />
      <Caption>A ScrollView inside the page, with nestedScrollEnabled</Caption>
      <Box height={180}>
        <ScrollView testID="SCR-07-nested" nestedScrollEnabled>
          {fortyRows.map(number => (
            <NumberedRow key={number} number={number} text="Inner row" />
          ))}
        </ScrollView>
      </Box>
      <Caption>The same, without nestedScrollEnabled</Caption>
      <Box height={180}>
        <ScrollView testID="SCR-07-not-nested" nestedScrollEnabled={false}>
          {fortyRows.map(number => (
            <NumberedRow key={number} number={number} text="Inner row" />
          ))}
        </ScrollView>
      </Box>
    </Element>
  );
}

const pageTitles = ['New in', 'Outerwear', 'Knitwear', 'Shoes'];

function PageCard({ title, index }: { title: string; index: number }) {
  const colors = useColors();
  const even = index % 2 === 0;
  const content = even ? colors.onAccentContainer : colors.onPrimary;
  return (
    <View
      style={[
        styles.pageCard,
        { backgroundColor: even ? colors.accentContainer : colors.primary },
      ]}
    >
      <Text style={[type.titleLarge, { color: content }]}>{title}</Text>
      <Text style={[type.labelMedium, { color: content }]}>
        {`Page ${index + 1}`}
      </Text>
    </View>
  );
}

export function Pagers() {
  const colors = useColors();
  const pager = useRef<PagerView>(null);
  const [page, setPage] = useState(0);
  const [verticalPage, setVerticalPage] = useState(0);
  const [pagingWidth, setPagingWidth] = useState(0);

  return (
    <Element
      id="SCR-08"
      title="HorizontalPager, VerticalPager"
      note="PagerView is a ViewPager2 on Android and a paging scroll view of the library's own on iOS."
    >
      <Caption>PagerView, with dots and buttons that call setPage</Caption>
      <Box height={170}>
        <PagerView
          testID="SCR-08-pager"
          ref={pager}
          style={styles.flex}
          initialPage={0}
          onPageSelected={event => setPage(event.nativeEvent.position)}
        >
          {pageTitles.map((title, index) => (
            <View key={title} style={styles.pagePadding}>
              <PageCard title={title} index={index} />
            </View>
          ))}
        </PagerView>
      </Box>
      <View testID="SCR-08-dots" style={styles.dots}>
        {pageTitles.map((title, index) => (
          <View
            key={title}
            style={[
              styles.dot,
              {
                backgroundColor:
                  index === page ? colors.primary : colors.outlineVariant,
              },
            ]}
          />
        ))}
      </View>
      <SampleRow>
        <DemoButton
          testID="SCR-08-previous"
          title="Previous"
          disabled={page === 0}
          onPress={() => pager.current?.setPage(page - 1)}
        />
        <DemoButton
          testID="SCR-08-next"
          title="Next"
          disabled={page === pageTitles.length - 1}
          onPress={() => pager.current?.setPage(page + 1)}
        />
        <DemoButton
          testID="SCR-08-last"
          title="The last, without animation"
          onPress={() =>
            pager.current?.setPageWithoutAnimation(pageTitles.length - 1)
          }
        />
      </SampleRow>
      <Readout testID="SCR-08-page">{`page ${page + 1} of ${
        pageTitles.length
      }`}</Readout>
      <Caption>A vertical PagerView</Caption>
      <Box height={170}>
        <PagerView
          testID="SCR-08-vertical"
          style={styles.flex}
          orientation="vertical"
          initialPage={0}
          onPageSelected={event => setVerticalPage(event.nativeEvent.position)}
        >
          {pageTitles.map((title, index) => (
            <View key={title} style={styles.pagePadding}>
              <PageCard title={title} index={index + 1} />
            </View>
          ))}
        </PagerView>
      </Box>
      <Readout testID="SCR-08-vertical-page">{`page ${verticalPage + 1} of ${
        pageTitles.length
      }`}</Readout>
      <Caption>A horizontal ScrollView with pagingEnabled</Caption>
      <Box height={120} style={styles.noOutline} testID="SCR-08-paging-box">
        <View
          style={styles.flex}
          onLayout={event => setPagingWidth(event.nativeEvent.layout.width)}
        >
          <ScrollView
            testID="SCR-08-paging"
            horizontal
            pagingEnabled
            showsHorizontalScrollIndicator={false}
          >
            {pageTitles.map((title, index) => (
              <View
                key={title}
                style={[styles.pagingPage, { width: pagingWidth }]}
              >
                <PageCard title={title} index={index} />
              </View>
            ))}
          </ScrollView>
        </View>
      </Box>
    </Element>
  );
}

const styles = StyleSheet.create({
  flex: {
    flex: 1,
  },
  stretch: {
    alignSelf: 'stretch',
  },
  itemRow: {
    paddingHorizontal: 16,
    paddingVertical: 12,
    marginBottom: 6,
    borderRadius: radius.small,
  },
  strip: {
    paddingBottom: 8,
  },
  stripContent: {
    gap: 12,
  },
  stripCell: {
    width: 120,
    gap: 6,
  },
  stripImage: {
    width: 120,
    height: 120,
    borderRadius: radius.small,
  },
  cell: {
    flex: 1,
    minHeight: 44,
    minWidth: 56,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.extraSmall,
  },
  columns: {
    gap: 8,
  },
  gridRows: {
    gap: 8,
  },
  gridColumn: {
    width: 64,
    gap: 8,
  },
  flashCell: {
    padding: 4,
  },
  masonryCard: {
    margin: 4,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  masonryImage: {
    flex: 1,
  },
  masonryLabel: {
    paddingHorizontal: 8,
    paddingVertical: 6,
  },
  chipRow: {
    gap: 8,
    paddingHorizontal: 4,
    paddingVertical: 4,
  },
  chip: {
    paddingHorizontal: 14,
    paddingVertical: 8,
    borderRadius: radius.large,
  },
  pageCard: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 4,
    borderRadius: radius.small,
  },
  pagePadding: {
    padding: 12,
  },
  dots: {
    flexDirection: 'row',
    gap: 6,
    alignSelf: 'center',
    marginTop: 4,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  noOutline: {
    borderWidth: 0,
  },
  pagingPage: {
    paddingHorizontal: 4,
  },
});
