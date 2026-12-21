import React, { useEffect, useRef, useState } from 'react';
import {
  Animated as CoreAnimated,
  FlatList,
  RefreshControl,
  ScrollView,
  SectionList,
  StyleSheet,
  Text,
  View,
  VirtualizedList,
} from 'react-native';
import { Image } from 'expo-image';
import Animated, {
  interpolate,
  useAnimatedScrollHandler,
  useAnimatedStyle,
  useSharedValue,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { FlashList } from '@shopify/flash-list';
import type { CatalogDemo } from '../../sections';
import { Readout, SampleRow } from '../../components/Element';
import { demoImage, productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import {
  Counter,
  createCounter,
  DemoButton,
  DemoPage,
  LabeledSwitch,
  MixedRow,
  NumberedRow,
  products,
  useCount,
} from './kit';

// The screens that rows of section SCR open.

const thousand = Array.from({ length: 1000 }, (_, i) => i + 1);

/** A bar at the bottom of a demo, above the home indicator, for a readout or buttons. */
function BottomBar({ children }: { children: React.ReactNode }) {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  return (
    <View
      style={[
        styles.bottomBar,
        {
          paddingBottom: 10 + insets.bottom,
          backgroundColor: colors.surfaceContainer,
          borderTopColor: colors.outlineVariant,
        },
      ]}
    >
      {children}
    </View>
  );
}

/** A bar at the top of a demo, under its navigation bar, for switches and buttons. */
function TopBar({ children }: { children: React.ReactNode }) {
  const colors = useColors();
  return (
    <View
      style={[
        styles.topBar,
        {
          backgroundColor: colors.surfaceContainer,
          borderBottomColor: colors.outlineVariant,
        },
      ]}
    >
      {children}
    </View>
  );
}

// MARK: SCR-01

function ThousandRows() {
  return (
    <DemoPage testID="SCR-01-list-screen">
      <FlatList
        testID="SCR-01-list-list"
        data={thousand}
        keyExtractor={number => String(number)}
        renderItem={({ item }) => <MixedRow number={item} />}
        contentInsetAdjustmentBehavior="automatic"
      />
    </DemoPage>
  );
}

const sections = Array.from({ length: 20 }, (_, section) => ({
  title: `Rows ${section * 50 + 1} to ${section * 50 + 50}`,
  data: Array.from({ length: 50 }, (_item, row) => section * 50 + row + 1),
}));

function SectionedRows() {
  const colors = useColors();
  const [sticky, setSticky] = useState(true);
  return (
    <DemoPage testID="SCR-01-sections-screen">
      <TopBar>
        <LabeledSwitch
          testID="SCR-01-sticky"
          label="stickySectionHeadersEnabled"
          value={sticky}
          onValueChange={setSticky}
        />
      </TopBar>
      <SectionList
        testID="SCR-01-sections-list"
        sections={sections}
        keyExtractor={number => String(number)}
        stickySectionHeadersEnabled={sticky}
        renderItem={({ item }) => <MixedRow number={item} />}
        renderSectionHeader={({ section }) => (
          <View
            style={[
              styles.sectionHeader,
              { backgroundColor: colors.primaryContainer },
            ]}
          >
            <Text
              style={[type.labelLarge, { color: colors.onPrimaryContainer }]}
            >
              {section.title}
            </Text>
          </View>
        )}
        renderSectionFooter={({ section }) => (
          <Text
            style={[
              type.bodySmall,
              styles.sectionFooter,
              { color: colors.onSurfaceVariant },
            ]}
          >
            {`End of ${section.title.toLowerCase()}`}
          </Text>
        )}
        ItemSeparatorComponent={Separator}
      />
    </DemoPage>
  );
}

function Separator() {
  const colors = useColors();
  return (
    <View style={[styles.separator, { backgroundColor: colors.outline }]} />
  );
}

// MARK: SCR-07

const headerHeight = 160;
const collapsedHeight = 56;
const sixty = Array.from({ length: 60 }, (_, i) => i + 1);

function CollapsingHeader() {
  const colors = useColors();
  // Driven by the native driver: the header moves with the scroll without a trip to JavaScript.
  const scrollY = useRef(new CoreAnimated.Value(0)).current;
  const distance = headerHeight - collapsedHeight;
  const translateY = scrollY.interpolate({
    inputRange: [0, distance],
    outputRange: [0, -distance],
    extrapolate: 'clamp',
  });
  const bigTitle = scrollY.interpolate({
    inputRange: [0, distance * 0.6],
    outputRange: [1, 0],
    extrapolate: 'clamp',
  });
  return (
    <DemoPage testID="SCR-07-header-screen">
      <CoreAnimated.FlatList
        testID="SCR-07-header-list"
        data={sixty}
        keyExtractor={number => String(number)}
        renderItem={({ item }) => <NumberedRow number={item} text="Order" />}
        contentContainerStyle={styles.underHeader}
        scrollEventThrottle={16}
        onScroll={CoreAnimated.event(
          [{ nativeEvent: { contentOffset: { y: scrollY } } }],
          { useNativeDriver: true },
        )}
      />
      <CoreAnimated.View
        testID="SCR-07-header-bar"
        style={[
          styles.collapsingHeader,
          {
            backgroundColor: colors.accentContainer,
            transform: [{ translateY }],
          },
        ]}
      >
        <CoreAnimated.Text
          style={[
            type.headlineMedium,
            { color: colors.onAccentContainer, opacity: bigTitle },
          ]}
        >
          Your orders
        </CoreAnimated.Text>
        <Text style={[type.titleMedium, { color: colors.onAccentContainer }]}>
          60 orders this year
        </Text>
      </CoreAnimated.View>
    </DemoPage>
  );
}

// MARK: SCR-10

function RefreshDemo() {
  const colors = useColors();
  const [refreshing, setRefreshing] = useState(false);
  const [count, setCount] = useState(0);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(
    () => () => {
      if (timer.current) {
        clearTimeout(timer.current);
      }
    },
    [],
  );

  // A refresh takes two seconds, then ends by itself.
  const refresh = () => {
    setRefreshing(true);
    if (timer.current) {
      clearTimeout(timer.current);
    }
    timer.current = setTimeout(() => {
      setRefreshing(false);
      setCount(current => current + 1);
    }, 2000);
  };

  return (
    <DemoPage testID="SCR-10-refresh-screen">
      <TopBar>
        <SampleRow>
          <DemoButton
            testID="SCR-10-start"
            title="Refresh from code"
            disabled={refreshing}
            onPress={refresh}
          />
          <DemoButton
            testID="SCR-10-stop"
            title="Stop"
            disabled={!refreshing}
            onPress={() => {
              if (timer.current) {
                clearTimeout(timer.current);
              }
              setRefreshing(false);
            }}
          />
        </SampleRow>
        <Readout testID="SCR-10-state">{`refreshes: ${count} · ${
          refreshing ? 'refreshing' : 'idle'
        }`}</Readout>
      </TopBar>
      <ScrollView
        testID="SCR-10-scroll"
        refreshControl={
          <RefreshControl
            testID="SCR-10-control"
            refreshing={refreshing}
            onRefresh={refresh}
            // Android: the colors of the spinner and of its disc.
            colors={[colors.accent, colors.primary]}
            progressBackgroundColor={colors.surfaceContainerHigh}
            // iOS: the color of the spinner and a title under it.
            tintColor={colors.accent}
            title="Refreshing the orders"
            titleColor={colors.onSurfaceVariant}
          />
        }
      >
        {sixty.slice(0, 30).map(number => (
          <NumberedRow key={number} number={number} text="Order" />
        ))}
      </ScrollView>
    </DemoPage>
  );
}

// MARK: SCR-14

const rowHeight = 48;

function ScrollToDemo() {
  const list = useRef<FlatList<number>>(null);
  const [top, setTop] = useState(1);
  return (
    <DemoPage testID="SCR-14-list-screen">
      <TopBar>
        <SampleRow>
          <DemoButton
            testID="SCR-14-index"
            title="Row 500"
            onPress={() => list.current?.scrollToIndex({ index: 499 })}
          />
          <DemoButton
            testID="SCR-14-index-instant"
            title="Row 500, not animated"
            onPress={() =>
              list.current?.scrollToIndex({ index: 499, animated: false })
            }
          />
          <DemoButton
            testID="SCR-14-offset"
            title="Offset 1,200"
            onPress={() => list.current?.scrollToOffset({ offset: 1200 })}
          />
          <DemoButton
            testID="SCR-14-end"
            title="The end"
            onPress={() => list.current?.scrollToEnd()}
          />
          <DemoButton
            testID="SCR-14-top"
            title="The top"
            onPress={() => list.current?.scrollToOffset({ offset: 0 })}
          />
        </SampleRow>
        <Readout testID="SCR-14-top-row">{`top row: ${top}`}</Readout>
      </TopBar>
      <FlatList
        testID="SCR-14-list-list"
        ref={list}
        data={thousand}
        keyExtractor={number => String(number)}
        // Every row is as tall as the others, so the list knows where row 500 is before it
        // renders it, and scrollToIndex can jump there.
        getItemLayout={(_data, index) => ({
          length: rowHeight,
          offset: rowHeight * index,
          index,
        })}
        scrollEventThrottle={32}
        onScroll={event =>
          setTop(Math.floor(event.nativeEvent.contentOffset.y / rowHeight) + 1)
        }
        renderItem={({ item }) => <FixedRow number={item} />}
      />
    </DemoPage>
  );
}

function FixedRow({ number }: { number: number }) {
  const colors = useColors();
  return (
    <View
      testID={`row-${number}`}
      style={[styles.fixedRow, { borderBottomColor: colors.outlineVariant }]}
    >
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
        {`Row ${number}`}
      </Text>
    </View>
  );
}

function MaintainPositionDemo() {
  const [rows, setRows] = useState(() =>
    Array.from({ length: 40 }, (_, i) => i + 1),
  );
  const [maintain, setMaintain] = useState(true);
  return (
    <DemoPage testID="SCR-14-maintain-screen">
      <TopBar>
        <LabeledSwitch
          testID="SCR-14-maintain-on"
          label="maintainVisibleContentPosition"
          value={maintain}
          onValueChange={setMaintain}
        />
        <SampleRow>
          <DemoButton
            testID="SCR-14-maintain-add"
            title="Add 5 rows on top"
            onPress={() =>
              setRows(current => {
                const first = current[0];
                return [
                  ...Array.from({ length: 5 }, (_, i) => first - 5 + i),
                  ...current,
                ];
              })
            }
          />
        </SampleRow>
        <Readout testID="SCR-14-maintain-count">{`${rows.length} rows, the first is row ${rows[0]}`}</Readout>
      </TopBar>
      <FlatList
        testID="SCR-14-maintain-list"
        data={rows}
        keyExtractor={number => String(number)}
        maintainVisibleContentPosition={
          maintain ? { minIndexForVisible: 0 } : undefined
        }
        renderItem={({ item }) => <NumberedRow number={item} />}
      />
    </DemoPage>
  );
}

// MARK: SCR-54

const photoHeight = 280;
const paragraphs = Array.from({ length: 12 }, (_, i) => i + 1);

function StretchingHeader() {
  const colors = useColors();
  const scrollY = useSharedValue(0);
  const onScroll = useAnimatedScrollHandler(event => {
    scrollY.value = event.contentOffset.y;
  });
  const photo = useAnimatedStyle(() => {
    const y = scrollY.value;
    // Pulled down (iOS only): the photo stays at the top and grows to fill the gap.
    // Scrolled up: it moves at half the speed of the page.
    return {
      transform: [
        { translateY: y < 0 ? y : y * 0.5 },
        { scale: y < 0 ? 1 - y / photoHeight : 1 },
      ],
    };
  });
  const title = useAnimatedStyle(() => ({
    opacity: interpolate(
      scrollY.value,
      [0, photoHeight * 0.6],
      [1, 0],
      'clamp',
    ),
  }));
  const uri = demoImage('hero-01');
  return (
    <DemoPage testID="SCR-54-header-screen">
      <Animated.ScrollView
        testID="SCR-54-header-scroll"
        onScroll={onScroll}
        scrollEventThrottle={16}
      >
        <Animated.View
          testID="SCR-54-photo"
          style={[styles.parallaxPhoto, photo]}
        >
          {uri ? <Image source={{ uri }} style={styles.flex} /> : null}
          <Animated.Text
            style={[type.headlineMedium, styles.photoTitle, title]}
          >
            The new season
          </Animated.Text>
        </Animated.View>
        <View style={[styles.article, { backgroundColor: colors.background }]}>
          {paragraphs.map(number => (
            <Text
              key={number}
              style={[type.bodyLarge, { color: colors.onSurface }]}
            >
              {`Paragraph ${number}. Linen and wool for the months between seasons, cut loose and made to be worn every day.`}
            </Text>
          ))}
        </View>
      </Animated.ScrollView>
    </DemoPage>
  );
}

// MARK: SCR-R01

const recycledCells = createCounter();

type RecycledType = 'text' | 'photo' | 'price';

function recycledType(number: number): RecycledType {
  return number % 3 === 0 ? 'photo' : number % 3 === 1 ? 'text' : 'price';
}

function RecycledList() {
  const count = useCount(recycledCells);
  return (
    <DemoPage testID="SCR-R01-list-screen">
      <FlashList
        testID="SCR-R01-list-list"
        data={thousand}
        keyExtractor={number => String(number)}
        getItemType={recycledType}
        renderItem={({ item }) => <RecycledRow number={item} />}
      />
      <BottomBar>
        <Readout testID="SCR-R01-cells">{`cells made: ${count} for 1,000 rows`}</Readout>
      </BottomBar>
    </DemoPage>
  );
}

/** Counts itself once when it mounts: a cell that is recycled keeps its count. */
function useMountCount(counter: Counter) {
  useEffect(() => {
    counter.add(1);
    return () => counter.add(-1);
  }, [counter]);
}

function RecycledRow({ number }: { number: number }) {
  const colors = useColors();
  useMountCount(recycledCells);
  const kind = recycledType(number);
  const uri = productImage((number % 24) + 1);
  return (
    <View
      testID={`row-${number}`}
      style={[styles.recycledRow, { borderBottomColor: colors.outlineVariant }]}
    >
      {kind === 'photo' && uri ? (
        <Image
          source={{ uri }}
          recyclingKey={uri}
          style={[
            styles.thumb,
            { backgroundColor: colors.surfaceContainerHigh },
          ]}
        />
      ) : null}
      <View style={styles.flex}>
        <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
          {`Row ${number}`}
        </Text>
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          {kind === 'photo'
            ? products[number % 24].name
            : kind === 'text'
            ? 'A row of text only'
            : 'A row with a price'}
        </Text>
      </View>
      {kind === 'price' ? (
        <Text style={[type.titleMedium, { color: colors.onSurface }]}>
          {`$${(number % 90) + 10}.00`}
        </Text>
      ) : null}
    </View>
  );
}

// MARK: SCR-R02

/** Rows made on demand: the data is a count, not an array. */
const tenThousand = { count: 10000 };

type Generated = { number: number; label: string };

function GeneratedRows() {
  return (
    <DemoPage testID="SCR-R02-list-screen">
      <VirtualizedList
        testID="SCR-R02-list-list"
        data={tenThousand}
        getItemCount={(data: typeof tenThousand) => data.count}
        getItem={(_data: typeof tenThousand, index: number): Generated => ({
          number: index + 1,
          label: `Row ${index + 1} of 10,000, made by getItem`,
        })}
        keyExtractor={(item: Generated) => String(item.number)}
        renderItem={({ item }: { item: Generated }) => (
          <GeneratedRow item={item} />
        )}
      />
    </DemoPage>
  );
}

function GeneratedRow({ item }: { item: Generated }) {
  const colors = useColors();
  return (
    <View
      testID={`row-${item.number}`}
      style={[styles.fixedRow, { borderBottomColor: colors.outlineVariant }]}
    >
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
        {item.label}
      </Text>
    </View>
  );
}

// MARK: SCR-R03

const mountedRows = createCounter();

function WindowDemo() {
  const [clipped, setClipped] = useState(false);
  const count = useCount(mountedRows);
  return (
    <DemoPage testID="SCR-R03-window-screen">
      <TopBar>
        <LabeledSwitch
          testID="SCR-R03-clipped"
          label="removeClippedSubviews"
          value={clipped}
          onValueChange={setClipped}
        />
        <Readout testID="SCR-R03-mounted">{`rows mounted: ${count} of 1,000`}</Readout>
      </TopBar>
      <FlatList
        // A new list when the switch changes: the prop is read when the list mounts.
        key={String(clipped)}
        testID="SCR-R03-window-list"
        data={thousand}
        keyExtractor={number => String(number)}
        windowSize={1}
        initialNumToRender={8}
        maxToRenderPerBatch={4}
        removeClippedSubviews={clipped}
        renderItem={({ item }) => <WindowRow number={item} />}
      />
    </DemoPage>
  );
}

function WindowRow({ number }: { number: number }) {
  useMountCount(mountedRows);
  return <MixedRow number={number} />;
}

// MARK: SCR-R04

type Message = { id: number; text: string; mine: boolean };

const firstMessages: Message[] = [
  { id: 1, text: 'Hi! Is the Linen Button Midi back in stock?', mine: true },
  {
    id: 2,
    text: 'Hello! Yes, sizes S to L came in this morning.',
    mine: false,
  },
  { id: 3, text: 'Great. Can I pick it up at Mill Lane?', mine: true },
  { id: 4, text: 'Of course. It will be ready in two hours.', mine: false },
  { id: 5, text: 'Thank you!', mine: true },
];

const replies = [
  'Is there anything else I can help with?',
  'Your order RR-10482 is on its way.',
  'Happy to help.',
];

function ChatDemo() {
  const colors = useColors();
  // Newest first: the inverted list puts the first item at the bottom.
  const [messages, setMessages] = useState(() => [...firstMessages].reverse());
  const send = () =>
    setMessages(current => {
      const id = (current[0]?.id ?? 0) + 1;
      const message: Message =
        id % 2 === 0
          ? { id, text: replies[id % replies.length], mine: false }
          : { id, text: `Message ${id}, sent from the button`, mine: true };
      return [message, ...current];
    });
  return (
    <DemoPage testID="SCR-R04-chat-screen">
      <FlatList
        testID="SCR-R04-list"
        inverted
        data={messages}
        keyExtractor={message => String(message.id)}
        contentContainerStyle={styles.chat}
        renderItem={({ item }) => (
          <View
            testID={`SCR-R04-message-${item.id}`}
            style={[
              styles.bubble,
              item.mine
                ? [styles.mine, { backgroundColor: colors.primary }]
                : [
                    styles.theirs,
                    { backgroundColor: colors.surfaceContainerHigh },
                  ],
            ]}
          >
            <Text
              style={[
                type.bodyMedium,
                { color: item.mine ? colors.onPrimary : colors.onSurface },
              ]}
            >
              {item.text}
            </Text>
          </View>
        )}
      />
      <BottomBar>
        <DemoButton
          testID="SCR-R04-send"
          title="Send a message"
          filled
          onPress={send}
        />
      </BottomBar>
    </DemoPage>
  );
}

export const scrDemos: Record<string, CatalogDemo> = {
  'SCR-01-list': { title: '1,000 rows', screen: ThousandRows },
  'SCR-01-sections': { title: 'SectionList', screen: SectionedRows },
  'SCR-07-header': { title: 'Collapsing header', screen: CollapsingHeader },
  'SCR-10-refresh': { title: 'Pull to refresh', screen: RefreshDemo },
  'SCR-14-list': { title: 'Scroll from code', screen: ScrollToDemo },
  'SCR-14-maintain': { title: 'Rows on top', screen: MaintainPositionDemo },
  'SCR-54-header': { title: 'Stretching header', screen: StretchingHeader },
  'SCR-R01-list': { title: 'Recycled cells', screen: RecycledList },
  'SCR-R02-list': { title: 'VirtualizedList', screen: GeneratedRows },
  'SCR-R03-window': { title: 'windowSize 1', screen: WindowDemo },
  'SCR-R04-chat': { title: 'Chat', screen: ChatDemo },
};

const styles = StyleSheet.create({
  flex: {
    flex: 1,
  },
  topBar: {
    paddingHorizontal: 16,
    paddingVertical: 10,
    gap: 6,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  bottomBar: {
    paddingHorizontal: 16,
    paddingTop: 10,
    alignItems: 'center',
    borderTopWidth: StyleSheet.hairlineWidth,
  },
  sectionHeader: {
    paddingHorizontal: 20,
    paddingVertical: 8,
  },
  sectionFooter: {
    paddingHorizontal: 20,
    paddingVertical: 10,
  },
  separator: {
    height: StyleSheet.hairlineWidth,
    marginLeft: 20,
  },
  underHeader: {
    paddingTop: headerHeight,
  },
  collapsingHeader: {
    position: 'absolute',
    top: 0,
    left: 0,
    right: 0,
    height: headerHeight,
    paddingHorizontal: 20,
    paddingBottom: 14,
    justifyContent: 'flex-end',
    gap: 4,
  },
  fixedRow: {
    height: rowHeight,
    justifyContent: 'center',
    paddingHorizontal: 20,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  parallaxPhoto: {
    height: photoHeight,
    overflow: 'hidden',
  },
  photoTitle: {
    position: 'absolute',
    left: 20,
    bottom: 20,
    color: '#FFFFFF',
  },
  article: {
    padding: 20,
    gap: 16,
  },
  recycledRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    minHeight: 64,
    paddingHorizontal: 20,
    paddingVertical: 8,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  thumb: {
    width: 48,
    height: 48,
    borderRadius: radius.extraSmall,
  },
  chat: {
    padding: 16,
    gap: 8,
  },
  bubble: {
    maxWidth: '80%',
    paddingHorizontal: 14,
    paddingVertical: 10,
    borderRadius: radius.medium,
  },
  mine: {
    alignSelf: 'flex-end',
  },
  theirs: {
    alignSelf: 'flex-start',
  },
});
