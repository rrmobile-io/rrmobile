import React, { useEffect, useLayoutEffect, useRef, useState } from 'react';
import {
  NativeScrollEvent,
  NativeSyntheticEvent,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { MenuView } from '@react-native-menu/menu';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import type { NativeStackNavigationOptions } from '@react-navigation/native-stack';
import type { CatalogDemo } from '../../sections';
import { OtherPlatformOnly, Readout } from '../../components/Element';
import { useColors, useSettings } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Choice, LabeledSwitch, NumberedRow } from '../scr/kit';
import {
  BarButton,
  createValue,
  ScreenBody,
  useDemoNavigation,
  useValue,
} from './parts';

// The demos of the rows about bars: NAV-01 to NAV-05, and the status bar of NAV-R03. Each sets
// the options of the root stack's header for its own screen, with setOptions.

// MARK: NAV-01

const nav01Last = createValue('none');

function Nav01Right() {
  return (
    <View style={styles.barButtons}>
      <BarButton
        testID="NAV-01-favorite"
        icon="heart-outline"
        label="Favorite"
        onPress={() => nav01Last.set('Favorite')}
      />
      <BarButton
        testID="NAV-01-share"
        icon="share-outline"
        label="Share"
        onPress={() => nav01Last.set('Share')}
      />
    </View>
  );
}

function Nav01Left() {
  const navigation = useDemoNavigation();
  const colors = useColors();
  return (
    <Pressable
      testID="NAV-01-cancel"
      accessibilityRole="button"
      hitSlop={8}
      onPress={() => navigation.goBack()}
    >
      <Text style={[type.labelLarge, { color: colors.accent }]}>Cancel</Text>
    </Pressable>
  );
}

const renderNav01Right = () => <Nav01Right />;
const renderNav01Left = () => <Nav01Left />;

const backgrounds = ['Plain', 'Filled', 'Transparent', 'Blur'] as const;
const tints = ['Theme', 'Accent'] as const;
const backTitles = ['Default', 'Custom', 'Minimal'] as const;

function TopAppBars() {
  const navigation = useDemoNavigation();
  const { colors } = useSettings();
  const last = useValue(nav01Last);
  // Each visit starts over, as the other rows do.
  useEffect(() => {
    nav01Last.set('none');
  }, []);
  const [background, setBackground] =
    useState<(typeof backgrounds)[number]>('Plain');
  const [tint, setTint] = useState<(typeof tints)[number]>('Theme');
  const [backTitle, setBackTitle] =
    useState<(typeof backTitles)[number]>('Default');
  const [shadow, setShadow] = useState(true);
  const [customLeft, setCustomLeft] = useState(false);

  useLayoutEffect(() => {
    const options: NativeStackNavigationOptions = {
      title: 'Top app bars',
      headerTintColor: tint === 'Accent' ? colors.accent : colors.onSurface,
      headerShadowVisible: shadow,
      headerTransparent: background === 'Transparent' || background === 'Blur',
      headerBlurEffect:
        background === 'Blur' ? 'systemChromeMaterial' : undefined,
      headerStyle:
        background === 'Filled'
          ? { backgroundColor: colors.accentContainer }
          : background === 'Plain'
          ? { backgroundColor: colors.background }
          : undefined,
      headerBackTitle: backTitle === 'Custom' ? 'Rows' : undefined,
      headerBackButtonDisplayMode:
        backTitle === 'Minimal' ? 'minimal' : 'default',
      headerLeft: customLeft ? renderNav01Left : undefined,
      headerRight: renderNav01Right,
    };
    navigation.setOptions(options);
  }, [navigation, colors, background, tint, backTitle, shadow, customLeft]);

  return (
    <ScreenBody
      testID="NAV-01-bar-screen"
      note="The native stack's header: a UINavigationBar on iOS, a toolbar on Android. The rows scroll under a transparent or blurred bar. The blur is iOS only."
    >
      <Readout testID="NAV-01-last">{`last bar button: ${last}`}</Readout>
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        Background (headerStyle, headerTransparent, headerBlurEffect)
      </Text>
      <Choice
        testID="NAV-01-background"
        options={backgrounds}
        value={background}
        onChange={setBackground}
      />
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        headerTintColor
      </Text>
      <Choice
        testID="NAV-01-tint"
        options={tints}
        value={tint}
        onChange={setTint}
      />
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        The back button: headerBackTitle and headerBackButtonDisplayMode (iOS)
      </Text>
      <Choice
        testID="NAV-01-back-title"
        options={backTitles}
        value={backTitle}
        onChange={setBackTitle}
      />
      <LabeledSwitch
        testID="NAV-01-shadow"
        label="headerShadowVisible"
        value={shadow}
        onValueChange={setShadow}
      />
      <LabeledSwitch
        testID="NAV-01-left"
        label="headerLeft: Cancel in place of the back button"
        value={customLeft}
        onValueChange={setCustomLeft}
      />
    </ScreenBody>
  );
}

// MARK: NAV-02

function TwoLineTitle() {
  const colors = useColors();
  return (
    <View testID="NAV-02-title" style={styles.twoLines}>
      <Text style={[type.titleMedium, { color: colors.onSurface }]}>
        Order RR-10482
      </Text>
      <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
        Arrives on Thursday
      </Text>
    </View>
  );
}

const renderTwoLineTitle = () => <TwoLineTitle />;
const aligns = ['left', 'center'] as const;

function TwoLineTitleDemo() {
  const navigation = useDemoNavigation();
  const [align, setAlign] = useState<(typeof aligns)[number]>('left');
  useLayoutEffect(() => {
    navigation.setOptions({
      headerTitle: renderTwoLineTitle,
      headerTitleAlign: align,
    });
  }, [navigation, align]);
  return (
    <ScreenBody
      testID="NAV-02-two-lines-screen"
      note="headerTitle is a component of the app's own: a title and a line under it. On Android headerTitleAlign puts it at the start or in the center; iOS always centers it."
    >
      <Choice
        testID="NAV-02-align"
        options={aligns}
        value={align}
        onChange={setAlign}
      />
    </ScreenBody>
  );
}

// On iOS 26 the system blurs the rows under the bar by itself, and a headerBlurEffect over that
// hides the large title. The large titles of NAV-02 and NAV-03 get the blur only before iOS 26.
const largeTitleBlur: NativeStackNavigationOptions['headerBlurEffect'] =
  Platform.OS === 'ios' && parseInt(String(Platform.Version), 10) < 26
    ? 'systemChromeMaterial'
    : undefined;

function LargeTitleDemo() {
  const navigation = useDemoNavigation();
  useLayoutEffect(() => {
    navigation.setOptions({
      title: 'Large title',
      headerLargeTitleEnabled: true,
      headerTransparent: Platform.OS === 'ios',
      headerBlurEffect: largeTitleBlur,
      headerLargeTitleShadowVisible: false,
    });
  }, [navigation]);
  return (
    <ScreenBody
      testID="NAV-02-large-screen"
      note="headerLargeTitleEnabled: a large title under the bar, which becomes the small one as the page scrolls. Android has no large title and shows the small one."
      rows={40}
    >
      {Platform.OS === 'ios' ? null : <OtherPlatformOnly platform="iOS" />}
    </ScreenBody>
  );
}

// MARK: NAV-03

function CollapsingTitleDemo() {
  const navigation = useDemoNavigation();
  useLayoutEffect(() => {
    navigation.setOptions({
      title: 'Orders',
      headerLargeTitleEnabled: true,
      headerTransparent: Platform.OS === 'ios',
      headerBlurEffect: largeTitleBlur,
    });
  }, [navigation]);
  return (
    <ScreenBody
      testID="NAV-03-collapse-screen"
      note="Scroll the rows: the large title collapses into the bar. The collapse is iOS only."
      rows={60}
      rowText="Order"
    />
  );
}

function HidingHeaderDemo() {
  const navigation = useDemoNavigation();
  const colors = useColors();
  const [shown, setShown] = useState(true);
  const lastY = useRef(0);

  useLayoutEffect(() => {
    navigation.setOptions({ title: 'A bar that hides', headerShown: shown });
  }, [navigation, shown]);

  // Down hides the bar and up shows it. A small move does nothing, so the bar does not flicker.
  const onScroll = (event: NativeSyntheticEvent<NativeScrollEvent>) => {
    const y = event.nativeEvent.contentOffset.y;
    const delta = y - lastY.current;
    if (Math.abs(delta) < 12) {
      return;
    }
    lastY.current = y;
    const next = delta < 0 || y <= 0;
    if (next !== shown) {
      setShown(next);
    }
  };

  return (
    <ScrollView
      testID="NAV-03-hide-screen"
      style={{ backgroundColor: colors.background }}
      onScroll={onScroll}
      scrollEventThrottle={32}
    >
      <View style={styles.padded}>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Scroll down and the header goes away (headerShown false). Scroll up
          and it comes back.
        </Text>
        <Readout testID="NAV-03-shown">{`header shown: ${shown}`}</Readout>
      </View>
      {Array.from({ length: 60 }, (_, i) => (
        <NumberedRow key={i} number={i + 1} />
      ))}
    </ScrollView>
  );
}

// MARK: NAV-04

const nav04Last = createValue('none');

function Nav04Right() {
  const colors = useColors();
  return (
    <View style={styles.barButtons}>
      <BarButton
        testID="NAV-04-share"
        icon="share-outline"
        label="Share"
        onPress={() => nav04Last.set('Share')}
      />
      <BarButton
        testID="NAV-04-favorite"
        icon="heart-outline"
        label="Favorite"
        onPress={() => nav04Last.set('Favorite')}
      />
      <BarButton
        testID="NAV-04-add"
        icon="add"
        label="Add"
        onPress={() => nav04Last.set('Add')}
      />
      <MenuView
        testID="NAV-04-more"
        title="More actions"
        onPressAction={({ nativeEvent }) => nav04Last.set(nativeEvent.event)}
        actions={[
          {
            id: 'Sort',
            title: 'Sort',
            image: Platform.select({
              ios: 'arrow.up.arrow.down',
              android: 'ic_menu_sort_by_size',
            }),
          },
          {
            id: 'Filter',
            title: 'Filter',
            image: Platform.select({
              ios: 'line.3.horizontal.decrease',
              android: 'ic_menu_search',
            }),
          },
          {
            id: 'Select',
            title: 'Select',
            image: Platform.select({
              ios: 'checkmark.circle',
              android: 'ic_menu_agenda',
            }),
          },
        ]}
      >
        <View style={styles.barButton}>
          <Ionicons
            name="ellipsis-horizontal-circle-outline"
            size={24}
            color={colors.onSurface}
          />
        </View>
      </MenuView>
    </View>
  );
}

const renderNav04Right = () => <Nav04Right />;

function OverflowDemo() {
  const navigation = useDemoNavigation();
  const last = useValue(nav04Last);
  useEffect(() => {
    nav04Last.set('none');
  }, []);
  useLayoutEffect(() => {
    navigation.setOptions({
      title: 'Items in a crowded bar',
      headerRight: renderNav04Right,
    });
  }, [navigation]);
  return (
    <ScreenBody
      testID="NAV-04-overflow-screen"
      note="Share, Favorite and Add are buttons in the bar. Sort, Filter and Select live in a native menu behind the last button: a UIMenu on iOS, a PopupMenu on Android. The title gives way first."
      rowText="Order"
    >
      <Readout testID="NAV-04-last">{`last action: ${last}`}</Readout>
    </ScreenBody>
  );
}

// MARK: NAV-05

function BottomBarDemo() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const [last, setLast] = useState('none');
  const barHeight = 64;
  return (
    <View
      testID="NAV-05-bottom-screen"
      style={[styles.flex, { backgroundColor: colors.background }]}
    >
      <ScrollView
        contentContainerStyle={{
          paddingBottom: barHeight + insets.bottom + 40,
        }}
      >
        <View style={styles.padded}>
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            A bar of the app's own: a View fixed to the bottom, which keeps its
            buttons above the home indicator with useSafeAreaInsets. A floating
            button sits over its corner.
          </Text>
          <Readout testID="NAV-05-last">{`last action: ${last}`}</Readout>
        </View>
        {Array.from({ length: 40 }, (_, i) => (
          <NumberedRow key={i} number={i + 1} text="Order" />
        ))}
      </ScrollView>
      <View
        testID="NAV-05-bar"
        style={[
          styles.bottomBar,
          {
            height: barHeight + insets.bottom,
            paddingBottom: insets.bottom,
            backgroundColor: colors.surfaceContainer,
            borderTopColor: colors.outlineVariant,
          },
        ]}
      >
        <BarButton
          testID="NAV-05-filter"
          icon="filter-outline"
          label="Filter"
          onPress={() => setLast('Filter')}
        />
        <BarButton
          testID="NAV-05-sort"
          icon="swap-vertical-outline"
          label="Sort"
          onPress={() => setLast('Sort')}
        />
        <BarButton
          testID="NAV-05-share"
          icon="share-outline"
          label="Share"
          onPress={() => setLast('Share')}
        />
      </View>
      <Pressable
        testID="NAV-05-new"
        accessibilityRole="button"
        accessibilityLabel="New order"
        onPress={() => setLast('New')}
        style={[
          styles.fab,
          {
            bottom: barHeight / 2 + insets.bottom,
            backgroundColor: colors.accent,
          },
        ]}
      >
        <Ionicons name="add" size={28} color={colors.onAccent} />
      </Pressable>
    </View>
  );
}

// MARK: NAV-R03

const barStyles = ['auto', 'light', 'dark'] as const;
const barAnimations = ['fade', 'slide', 'none'] as const;

function NativeStatusBarDemo() {
  const navigation = useDemoNavigation();
  const colors = useColors();
  const [style, setStyle] = useState<(typeof barStyles)[number]>('auto');
  const [hidden, setHidden] = useState(false);
  const [animation, setAnimation] =
    useState<(typeof barAnimations)[number]>('fade');
  useLayoutEffect(() => {
    navigation.setOptions({
      statusBarStyle: style,
      statusBarHidden: hidden,
      statusBarAnimation: animation,
    });
  }, [navigation, style, hidden, animation]);
  return (
    <ScreenBody
      testID="NAV-R03-screen-screen"
      note="The native stack sets the status bar for this screen only: statusBarStyle, statusBarHidden and statusBarAnimation. Going back gives the catalog's status bar back."
    >
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        statusBarStyle
      </Text>
      <Choice
        testID="NAV-R03-screen-style"
        options={barStyles}
        value={style}
        onChange={setStyle}
      />
      <LabeledSwitch
        testID="NAV-R03-screen-hidden"
        label="statusBarHidden"
        value={hidden}
        onValueChange={setHidden}
      />
      <Text style={[type.labelMedium, { color: colors.onSurfaceVariant }]}>
        statusBarAnimation
      </Text>
      <Choice
        testID="NAV-R03-screen-animation"
        options={barAnimations}
        value={animation}
        onChange={setAnimation}
      />
    </ScreenBody>
  );
}

export const barDemos: Record<string, CatalogDemo> = {
  'NAV-01-bar': { title: 'Top app bars', screen: TopAppBars },
  'NAV-02-two-lines': { title: 'Order', screen: TwoLineTitleDemo },
  'NAV-02-large': { title: 'Large title', screen: LargeTitleDemo },
  'NAV-03-collapse': { title: 'Orders', screen: CollapsingTitleDemo },
  'NAV-03-hide': { title: 'A bar that hides', screen: HidingHeaderDemo },
  'NAV-04-overflow': { title: 'Items', screen: OverflowDemo },
  'NAV-05-bottom': { title: 'The bottom bar', screen: BottomBarDemo },
  'NAV-R03-screen': {
    title: 'The status bar',
    screen: NativeStatusBarDemo,
  },
};

const styles = StyleSheet.create({
  flex: {
    flex: 1,
  },
  barButtons: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  barButton: {
    paddingHorizontal: 6,
    paddingVertical: 4,
  },
  twoLines: {
    alignItems: 'flex-start',
  },
  padded: {
    padding: 16,
    gap: 10,
  },
  bottomBar: {
    position: 'absolute',
    left: 0,
    right: 0,
    bottom: 0,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 24,
    paddingHorizontal: 20,
    borderTopWidth: StyleSheet.hairlineWidth,
  },
  fab: {
    position: 'absolute',
    right: 20,
    width: 56,
    height: 56,
    borderRadius: radius.medium,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 4,
    shadowColor: '#000000',
    shadowOpacity: 0.25,
    shadowRadius: 6,
    shadowOffset: { width: 0, height: 3 },
  },
});
