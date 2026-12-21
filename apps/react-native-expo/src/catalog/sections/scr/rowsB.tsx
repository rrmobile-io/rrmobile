import React, { useImperativeHandle, useRef, useState } from 'react';
import {
  Animated as CoreAnimated,
  Platform,
  ScrollView,
  ScrollViewInstance,
  ScrollViewProps,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import { Image } from 'expo-image';
import Animated, {
  Extrapolation,
  interpolate,
  SharedValue,
  useAnimatedScrollHandler,
  useAnimatedStyle,
  useSharedValue,
} from 'react-native-reanimated';
import ReanimatedSwipeable, {
  SwipeDirection,
} from 'react-native-gesture-handler/ReanimatedSwipeable';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { productImage } from '../../../data/demoImages';
import { useSettings } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import {
  Box,
  Choice,
  DemoButton,
  LabeledSwitch,
  NumberedRow,
  OpenDemo,
  products,
} from './kit';

// Rows SCR-09 to SCR-15, SCR-54 and the rows of React Native's own, SCR-R01 to SCR-R05.

const carouselProducts = Array.from({ length: 10 }, (_, i) => i + 1);
const carouselGap = 12;

export function Carousel() {
  const { width } = useWindowDimensions();
  // The row's content is as wide as the window, less the page's padding of 20 on each side.
  const content = width - 40;
  const itemWidth = Math.round(content * 0.7);
  const interval = itemWidth + carouselGap;
  const scrollX = useSharedValue(0);
  const onScroll = useAnimatedScrollHandler(event => {
    scrollX.value = event.contentOffset.x;
  });

  return (
    <Element
      id="SCR-09"
      title="Carousels"
      note="Each photo is 70% of the width and stops in the middle (snapToInterval with decelerationRate fast). The photos beside it shrink and fade with the scroll position, on the UI thread."
    >
      <Animated.FlatList
        testID="SCR-09-carousel"
        style={styles.stretch}
        horizontal
        data={carouselProducts}
        keyExtractor={number => String(number)}
        showsHorizontalScrollIndicator={false}
        snapToInterval={interval}
        decelerationRate="fast"
        onScroll={onScroll}
        scrollEventThrottle={16}
        contentContainerStyle={{
          paddingHorizontal: (content - itemWidth) / 2,
          gap: carouselGap,
        }}
        renderItem={({ item, index }) => (
          <CarouselItem
            number={item}
            index={index}
            width={itemWidth}
            interval={interval}
            scrollX={scrollX}
          />
        )}
      />
    </Element>
  );
}

function CarouselItem({
  number,
  index,
  width,
  interval,
  scrollX,
}: {
  number: number;
  index: number;
  width: number;
  interval: number;
  scrollX: SharedValue<number>;
}) {
  const { colors } = useSettings();
  const uri = productImage(number);
  const animated = useAnimatedStyle(() => {
    const range = [
      (index - 1) * interval,
      index * interval,
      (index + 1) * interval,
    ];
    return {
      opacity: interpolate(
        scrollX.value,
        range,
        [0.5, 1, 0.5],
        Extrapolation.CLAMP,
      ),
      transform: [
        {
          scale: interpolate(
            scrollX.value,
            range,
            [0.86, 1, 0.86],
            Extrapolation.CLAMP,
          ),
        },
      ],
    };
  });
  return (
    <Animated.View
      testID={`SCR-09-item-${number}`}
      style={[
        styles.carouselItem,
        { width, backgroundColor: colors.surfaceContainerHigh },
        animated,
      ]}
    >
      {uri ? <Image source={{ uri }} style={styles.flex} /> : null}
      <Text
        style={[
          type.labelLarge,
          styles.carouselLabel,
          { color: colors.onSurface },
        ]}
      >
        {products[number - 1].name}
      </Text>
    </Animated.View>
  );
}

export function PullToRefresh() {
  return (
    <Element
      id="SCR-10"
      title="PullToRefreshBox"
      note="RefreshControl is a SwipeRefreshLayout on Android and a UIRefreshControl on iOS."
    >
      <OpenDemo id="SCR-10-refresh" title="Pull to refresh" />
    </Element>
  );
}

const orders = ['Order RR-10482', 'Order RR-10377', 'Order RR-10251'];

export function SwipeToDismiss() {
  const { colors } = useSettings();
  const [rows, setRows] = useState(orders);
  const [last, setLast] = useState('none');

  const remove = (row: string) => {
    setRows(current => current.filter(r => r !== row));
    setLast(`Delete ${row}`);
  };

  return (
    <Element
      id="SCR-11"
      title="SwipeToDismissBox"
      note="ReanimatedSwipeable from Gesture Handler. Swipe a row to the right for Pin and Archive. Swipe it to the left past the red panel and let go to delete it."
    >
      <View style={styles.stretch}>
        {rows.map(row => (
          <ReanimatedSwipeable
            key={row}
            testID={`SCR-11-row-${row.slice(-5)}`}
            friction={1.5}
            leftThreshold={60}
            rightThreshold={140}
            overshootRight
            onSwipeableOpen={direction => {
              // LEFT is the direction of the swipe that shows the right-hand panel.
              if (direction === SwipeDirection.LEFT) {
                remove(row);
              }
            }}
            renderLeftActions={(_progress, _translation, methods) => (
              <View style={styles.actions}>
                <SwipeAction
                  testID={`SCR-11-pin-${row.slice(-5)}`}
                  label="Pin"
                  color="#E07B00"
                  onPress={() => {
                    setLast(`Pin ${row}`);
                    methods.close();
                  }}
                />
                <SwipeAction
                  testID={`SCR-11-archive-${row.slice(-5)}`}
                  label="Archive"
                  color="#4B4FC4"
                  onPress={() => {
                    setLast(`Archive ${row}`);
                    methods.close();
                  }}
                />
              </View>
            )}
            renderRightActions={() => (
              <View style={styles.deletePanel}>
                <Text style={[type.labelLarge, styles.white]}>Delete</Text>
              </View>
            )}
          >
            <View
              style={[
                styles.swipeRow,
                {
                  backgroundColor: colors.surfaceContainerLowest,
                  borderBottomColor: colors.outlineVariant,
                },
              ]}
            >
              <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
                {row}
              </Text>
            </View>
          </ReanimatedSwipeable>
        ))}
      </View>
      <Readout testID="SCR-11-last">{`last action: ${last}`}</Readout>
      <DemoButton
        testID="SCR-11-reset"
        title="Put the rows back"
        onPress={() => setRows(orders)}
      />
    </Element>
  );
}

function SwipeAction({
  testID,
  label,
  color,
  onPress,
}: {
  testID: string;
  label: string;
  color: string;
  onPress: () => void;
}) {
  return (
    <Text
      testID={testID}
      accessibilityRole="button"
      onPress={onPress}
      style={[type.labelLarge, styles.swipeAction, { backgroundColor: color }]}
    >
      {label}
    </Text>
  );
}

const thirtyRows = Array.from({ length: 30 }, (_, i) => i + 1);

export function ScrollIndicators() {
  const { colors, isDark } = useSettings();
  const flashed = useRef<ScrollViewInstance>(null);
  const column = (
    title: string,
    testID: string,
    props: ScrollViewProps,
    ref?: React.Ref<ScrollViewInstance>,
  ) => (
    <View style={styles.indicatorColumn}>
      <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
        {title}
      </Text>
      <Box height={130}>
        <ScrollView testID={testID} ref={ref} nestedScrollEnabled {...props}>
          {thirtyRows.map(number => (
            <NumberedRow key={number} number={number} />
          ))}
        </ScrollView>
      </Box>
    </View>
  );

  return (
    <Element
      id="SCR-12"
      title="Scrollbar"
      note="The system draws the indicator. Scroll each box to compare. indicatorStyle and scrollIndicatorInsets are iOS only; persistentScrollbar is Android only."
    >
      <View style={styles.indicatorColumns}>
        {column('Shown', 'SCR-12-shown', {
          showsVerticalScrollIndicator: true,
        })}
        {column('Hidden', 'SCR-12-hidden', {
          showsVerticalScrollIndicator: false,
        })}
        {column(
          Platform.OS === 'ios' ? 'Styled, with insets' : 'Persistent',
          'SCR-12-styled',
          Platform.OS === 'ios'
            ? {
                indicatorStyle: isDark ? 'white' : 'black',
                scrollIndicatorInsets: { top: 24, bottom: 24, right: 2 },
              }
            : { persistentScrollbar: true },
          flashed,
        )}
      </View>
      <DemoButton
        testID="SCR-12-flash"
        title="Flash the indicator of the third box"
        onPress={() => flashed.current?.flashScrollIndicators()}
      />
    </Element>
  );
}

const threeRows = [1, 2, 3];
const manyRows = Array.from({ length: 200 }, (_, i) => i + 1);
const rates = ['normal', 'fast'] as const;

export function OverscrollAndFling() {
  const [rate, setRate] = useState<(typeof rates)[number]>('normal');
  const [offset, setOffset] = useState(0);

  const threeRowBox = (testID: string, props: ScrollViewProps) => (
    <Box height={132}>
      <ScrollView testID={testID} nestedScrollEnabled {...props}>
        {threeRows.map(number => (
          <NumberedRow key={number} number={number} />
        ))}
      </ScrollView>
    </Box>
  );

  return (
    <Element
      id="SCR-13"
      title="Overscroll and fling"
      note="Bounces are iOS only; overScrollMode is Android only."
    >
      {Platform.OS === 'ios' ? (
        <>
          <Caption>
            Three rows that fit, with bounces off: a drag does not move them
          </Caption>
          {threeRowBox('SCR-13-no-bounce', { bounces: false })}
          <Caption>The same rows with alwaysBounceVertical</Caption>
          {threeRowBox('SCR-13-always-bounce', { alwaysBounceVertical: true })}
        </>
      ) : (
        <>
          <Caption>
            overScrollMode never: no glow or stretch at the ends
          </Caption>
          <Box height={132}>
            <ScrollView
              testID="SCR-13-overscroll-never"
              nestedScrollEnabled
              overScrollMode="never"
            >
              {thirtyRows.map(number => (
                <NumberedRow key={number} number={number} />
              ))}
            </ScrollView>
          </Box>
          <Caption>overScrollMode always, even for three rows that fit</Caption>
          {threeRowBox('SCR-13-overscroll-always', {
            overScrollMode: 'always',
          })}
        </>
      )}
      <Caption>
        200 rows to fling through, with the decelerationRate chosen here
      </Caption>
      <Choice
        testID="SCR-13-rate"
        options={rates}
        value={rate}
        onChange={setRate}
      />
      <Box height={220}>
        <ScrollView
          testID="SCR-13-fling"
          nestedScrollEnabled
          decelerationRate={rate}
          scrollEventThrottle={16}
          onScroll={event =>
            setOffset(Math.round(event.nativeEvent.contentOffset.y))
          }
        >
          {manyRows.map(number => (
            <NumberedRow key={number} number={number} />
          ))}
        </ScrollView>
      </Box>
      <Readout testID="SCR-13-offset">{`offset: ${offset} (scrollEventThrottle 16)`}</Readout>
    </Element>
  );
}

const hundredRows = Array.from({ length: 100 }, (_, i) => i + 1);

export function ProgrammaticScroll() {
  const scroll = useRef<ScrollViewInstance>(null);
  return (
    <Element
      id="SCR-14"
      title="Programmatic scroll"
      note="No touch moves these: the buttons do."
    >
      <Caption>ScrollView: scrollTo a point, and scrollToEnd</Caption>
      <SampleRow>
        <DemoButton
          testID="SCR-14-scroll-point"
          title="y = 1,200, animated"
          onPress={() => scroll.current?.scrollTo({ y: 1200, animated: true })}
        />
        <DemoButton
          testID="SCR-14-scroll-end"
          title="The end"
          onPress={() => scroll.current?.scrollToEnd({ animated: true })}
        />
        <DemoButton
          testID="SCR-14-scroll-top"
          title="The top, not animated"
          onPress={() => scroll.current?.scrollTo({ y: 0, animated: false })}
        />
      </SampleRow>
      <Box height={170}>
        <ScrollView testID="SCR-14-scroll" ref={scroll} nestedScrollEnabled>
          {hundredRows.map(number => (
            <NumberedRow key={number} number={number} />
          ))}
        </ScrollView>
      </Box>
      <OpenDemo
        id="SCR-14-list"
        title="FlatList: scrollToIndex, scrollToOffset, scrollToEnd"
      />
      <OpenDemo
        id="SCR-14-maintain"
        title="maintainVisibleContentPosition, rows added on top"
      />
    </Element>
  );
}

const gridRows = Array.from({ length: 30 }, (_, i) => i + 1);
const gridColumns = Array.from({ length: 12 }, (_, i) => i + 1);

function BigGrid() {
  const { colors } = useSettings();
  return (
    <View style={styles.bigGrid}>
      {gridRows.map(row => (
        <View key={row} style={styles.bigGridRow}>
          {gridColumns.map(column => (
            <View
              key={column}
              style={[
                styles.bigGridCell,
                {
                  backgroundColor:
                    (row + column) % 2 === 0
                      ? colors.surfaceContainerHighest
                      : colors.accentContainer,
                },
              ]}
            >
              <Text style={[type.labelSmall, { color: colors.onSurface }]}>
                {`${row} · ${column}`}
              </Text>
            </View>
          ))}
        </View>
      ))}
    </View>
  );
}

export function BothWays() {
  const [locked, setLocked] = useState(true);
  return (
    <Element
      id="SCR-15"
      title="Scrolling both ways"
      note="A grid of 30 rows and 12 columns. One ScrollView scrolls both ways on iOS only; elsewhere a horizontal ScrollView sits inside a vertical one."
    >
      <Caption>
        One ScrollView, its content wider and taller than its box
      </Caption>
      {Platform.OS === 'ios' ? (
        <>
          <LabeledSwitch
            testID="SCR-15-lock"
            label="directionalLockEnabled"
            value={locked}
            onValueChange={setLocked}
          />
          <Box height={230}>
            <ScrollView
              testID="SCR-15-both"
              directionalLockEnabled={locked}
              contentContainerStyle={styles.wideContent}
            >
              <BigGrid />
            </ScrollView>
          </Box>
        </>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
      <Caption>A horizontal ScrollView inside a vertical one</Caption>
      <Box height={230}>
        <ScrollView testID="SCR-15-nested" nestedScrollEnabled>
          <ScrollView testID="SCR-15-nested-horizontal" horizontal>
            <BigGrid />
          </ScrollView>
        </ScrollView>
      </Box>
    </Element>
  );
}

export function ScrollEffects() {
  return (
    <Element
      id="SCR-54"
      title="Effects tied to scrolling"
      note="useAnimatedScrollHandler from Reanimated: a header photo that stretches when the page is pulled down, and moves slower than the page when it scrolls up. Both run on the UI thread. Only iOS pulls past the top, so the stretch is iOS only."
    >
      <OpenDemo id="SCR-54-header" title="A stretching header over a page" />
    </Element>
  );
}

export function RecycledCells() {
  return (
    <Element
      id="SCR-R01"
      title="Cells that are recycled"
      note="FlashList with getItemType: 1,000 rows of three types in a few native cells. After a scroll a cell shows another row's data, and the row's testID moves with the data."
    >
      <OpenDemo id="SCR-R01-list" title="1,000 rows in a FlashList" />
    </Element>
  );
}

export function PlainVirtualizedList() {
  return (
    <Element
      id="SCR-R02"
      title="VirtualizedList"
      note="The list under FlatList, fed by getItem and getItemCount from data that is not an array."
    >
      <OpenDemo id="SCR-R02-list" title="10,000 rows from getItem" />
    </Element>
  );
}

export function RowsOutsideTheWindow() {
  return (
    <Element
      id="SCR-R03"
      title="Rows outside the window"
      note="A FlatList with windowSize 1 unmounts every row more than one screen away, and leaves blank space in their place while it catches up. removeClippedSubviews also takes the native views of rows off screen out of the tree."
    >
      <OpenDemo id="SCR-R03-window" title="A FlatList with windowSize 1" />
    </Element>
  );
}

export function InvertedList() {
  return (
    <Element
      id="SCR-R04"
      title="An inverted list"
      note="A chat with the newest message at the bottom. React Native turns the list over with a transform, and turns each cell back."
    >
      <OpenDemo id="SCR-R04-chat" title="A chat in an inverted FlatList" />
    </Element>
  );
}

type StickyHeaderProps = Parameters<
  NonNullable<ScrollViewProps['StickyHeaderComponent']>
>[0];

/**
 * A sticky header of the app's own, for StickyHeaderComponent. It sticks to the top from where it
 * was laid out, and is not pushed away by the next header, as React Native's own is.
 */
function OwnStickyHeader({
  children,
  onLayout,
  scrollAnimatedValue,
  ref,
}: StickyHeaderProps) {
  const [top, setTop] = useState(0);
  useImperativeHandle(ref, () => ({ setNextHeaderY: () => {} }), []);
  const translateY = scrollAnimatedValue.interpolate({
    inputRange: [top, top + 1],
    outputRange: [0, 1],
    extrapolateLeft: 'clamp',
  });
  return (
    <CoreAnimated.View
      collapsable={false}
      onLayout={event => {
        setTop(event.nativeEvent.layout.y);
        onLayout(event);
      }}
      style={[styles.ownSticky, { transform: [{ translateY }] }]}
    >
      {children}
    </CoreAnimated.View>
  );
}

export function StickyHeaders() {
  const { colors } = useSettings();
  const [inverted, setInverted] = useState(false);
  const [own, setOwn] = useState(false);

  const header = (title: string) => (
    <View
      key={title}
      style={[
        styles.stickyHeader,
        { backgroundColor: colors.primaryContainer },
      ]}
    >
      <Text style={[type.labelLarge, { color: colors.onPrimaryContainer }]}>
        {title}
      </Text>
    </View>
  );

  return (
    <Element
      id="SCR-R05"
      title="Sticky headers in a ScrollView"
      note="stickyHeaderIndices makes two children stick. invertStickyHeaders sticks them to the bottom; StickyHeaderComponent draws them with a component of the app's own, which the next header does not push away."
    >
      <LabeledSwitch
        testID="SCR-R05-invert"
        label="invertStickyHeaders"
        value={inverted}
        onValueChange={setInverted}
      />
      <LabeledSwitch
        testID="SCR-R05-own"
        label="StickyHeaderComponent of the app's own"
        value={own}
        onValueChange={setOwn}
      />
      <Box height={260}>
        <ScrollView
          // A new ScrollView for each choice: the sticky headers are set up when it mounts.
          key={`${inverted}-${own}`}
          testID="SCR-R05-scroll"
          nestedScrollEnabled
          stickyHeaderIndices={[0, 11]}
          invertStickyHeaders={inverted}
          StickyHeaderComponent={own ? OwnStickyHeader : undefined}
        >
          {[
            header('Coats'),
            ...Array.from({ length: 10 }, (_, i) => (
              <NumberedRow key={`coat-${i}`} number={i + 1} text="Coat" />
            )),
            header('Shoes'),
            ...Array.from({ length: 20 }, (_, i) => (
              <NumberedRow key={`shoe-${i}`} number={i + 11} text="Shoe" />
            )),
          ]}
        </ScrollView>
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
  white: {
    color: '#FFFFFF',
  },
  carouselItem: {
    height: 220,
    borderRadius: radius.medium,
    overflow: 'hidden',
  },
  carouselLabel: {
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  actions: {
    flexDirection: 'row',
  },
  swipeAction: {
    width: 88,
    color: '#FFFFFF',
    textAlign: 'center',
    textAlignVertical: 'center',
    paddingVertical: 18,
  },
  deletePanel: {
    width: 96,
    backgroundColor: '#C62828',
    alignItems: 'center',
    justifyContent: 'center',
  },
  swipeRow: {
    paddingHorizontal: 16,
    paddingVertical: 16,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  indicatorColumns: {
    flexDirection: 'row',
    gap: 8,
    alignSelf: 'stretch',
  },
  indicatorColumn: {
    flex: 1,
    gap: 4,
  },
  bigGrid: {
    padding: 8,
    gap: 4,
  },
  bigGridRow: {
    flexDirection: 'row',
    gap: 4,
  },
  bigGridCell: {
    width: 64,
    height: 40,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.extraSmall,
  },
  wideContent: {
    width: 12 * 68 + 16,
  },
  stickyHeader: {
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  ownSticky: {
    zIndex: 10,
    elevation: 4,
    shadowColor: '#000000',
    shadowOpacity: 0.2,
    shadowRadius: 4,
    shadowOffset: { width: 0, height: 2 },
  },
});
