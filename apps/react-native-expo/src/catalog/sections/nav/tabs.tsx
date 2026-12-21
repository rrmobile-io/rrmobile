import React, { useRef } from 'react';
import { StyleSheet, Text, useWindowDimensions, View } from 'react-native';
import {
  NativeStackNavigationProp,
  Stack,
  useIsFocused,
  useNavigation,
  useRoute,
} from 'expo-router';
import type { RouteProp } from 'expo-router/react-navigation';
import { BottomTabNavigationProp, Tabs } from 'expo-router/js-tabs';
import { TopTabs } from 'expo-router/js-top-tabs';
import type { CatalogDemo } from '../../sections';
import { Readout, SampleRow } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { createCounter, DemoButton, useCount } from '../scr/kit';
import { Cover, levelOf, renderClose, ScreenBody, tabIcon } from './parts';

// The demos of the rows with tabs: NAV-06, NAV-13, NAV-14, NAV-17 and NAV-R02. Expo Router's
// navigators are layouts, so each demo is a folder of routes in src/app/demo/<demo ID>: its
// _layout.tsx is one of the layouts below, and each of its other files is one of the screens.

// MARK: NAV-06

type ShopTabs = {
  NavShop: undefined;
  NavSaved: undefined;
  NavOrders: undefined;
  NavAccount: undefined;
};

function TabPage({ name, note }: { name: string; note: string }) {
  return (
    <ScreenBody
      testID={`NAV-06-page-${name.toLowerCase()}`}
      note={note}
      rows={40}
    >
      <Readout testID="NAV-06-selected">{`selected tab: ${name}`}</Readout>
    </ScreenBody>
  );
}

export function Nav06Shop() {
  return (
    <TabPage
      name="Shop"
      note="Saved and Orders have a badge (tabBarBadge). The active tab takes the accent color (tabBarActiveTintColor), and the bar has a color and a border of the app's own (tabBarStyle)."
    />
  );
}

export function Nav06Saved() {
  return <TabPage name="Saved" note="The badge of this tab is a number." />;
}

export function Nav06Orders() {
  return <TabPage name="Orders" note="The badge of this tab is a word." />;
}

export function Nav06Account() {
  const navigation =
    useNavigation<BottomTabNavigationProp<ShopTabs, 'NavAccount'>>();
  return (
    <ScreenBody
      testID="NAV-06-page-account"
      note="This tab hides the tab bar (tabBarStyle display none). The button brings it back."
    >
      <Readout testID="NAV-06-selected">selected tab: Account</Readout>
      <DemoButton
        testID="NAV-06-back-to-shop"
        title="Back to the Shop tab"
        onPress={() => navigation.navigate('NavShop')}
      />
    </ScreenBody>
  );
}

/** The layout of src/app/demo/NAV-06-tabs. */
export function Nav06Layout() {
  const colors = useColors();
  return (
    <Cover id="NAV-06-tabs">
      <Tabs
        // The same as React Navigation's default, firstRoute: the anchor is the first tab.
        backBehavior="initialRoute"
        screenOptions={{
          headerLeft: renderClose,
          tabBarActiveTintColor: colors.accent,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: {
            backgroundColor: colors.surfaceContainer,
            borderTopColor: colors.outline,
          },
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
        }}
      >
        <Tabs.Screen
          name="NavShop"
          options={{
            title: 'Shop',
            tabBarIcon: tabIcon('bag-outline'),
            tabBarButtonTestID: 'NAV-06-tab-shop',
          }}
        />
        <Tabs.Screen
          name="NavSaved"
          options={{
            title: 'Saved',
            tabBarIcon: tabIcon('heart-outline'),
            tabBarBadge: 3,
            tabBarButtonTestID: 'NAV-06-tab-saved',
          }}
        />
        <Tabs.Screen
          name="NavOrders"
          options={{
            title: 'Orders',
            tabBarIcon: tabIcon('cube-outline'),
            tabBarBadge: 'New',
            tabBarButtonTestID: 'NAV-06-tab-orders',
          }}
        />
        <Tabs.Screen
          name="NavAccount"
          options={{
            title: 'Account',
            tabBarIcon: tabIcon('person-outline'),
            tabBarStyle: styles.hidden,
            tabBarButtonTestID: 'NAV-06-tab-account',
          }}
        />
      </Tabs>
    </Cover>
  );
}

// MARK: NAV-13 and NAV-14

/** The tabs of NAV-13. Each is a route file of the same name in src/app/demo/NAV-13-tabs. */
const threeTabs = ['New in', 'Outerwear', 'Knitwear'];

/** The tabs of NAV-14, in src/app/demo/NAV-14-scrollable. */
const twelveTabs = [
  'New in',
  'Dresses',
  'Shirts',
  'Knitwear',
  'Outerwear',
  'Trousers',
  'Shoes',
  'Bags',
  'Sunglasses',
  'Jewellery',
  'Gift cards',
  'Sale',
];

const slug = (name: string) => name.toLowerCase().replace(/\W+/g, '-');

/** A page of the top tabs, named after its route: the tab it is in. */
function TopTabPage({ id }: { id: string }) {
  const { name } = useRoute();
  return (
    <ScreenBody testID={`${id}-page-${slug(name)}`} rows={20} rowText={name} />
  );
}

export function Nav13Page() {
  return <TopTabPage id="NAV-13" />;
}

export function Nav14Page() {
  return <TopTabPage id="NAV-14" />;
}

function TopTabsLayout({ scrollable }: { scrollable: boolean }) {
  const colors = useColors();
  const id = scrollable ? 'NAV-14' : 'NAV-13';
  const names = scrollable ? twelveTabs : threeTabs;
  return (
    <View testID={`${id}-screen`} style={styles.flex}>
      <TopTabs
        // The same as React Navigation's default, firstRoute: the anchor is the first tab.
        backBehavior="initialRoute"
        screenOptions={{
          tabBarScrollEnabled: scrollable,
          tabBarItemStyle: scrollable ? styles.autoWidth : undefined,
          tabBarActiveTintColor: colors.onSurface,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarIndicatorStyle: { backgroundColor: colors.accent },
          tabBarStyle: { backgroundColor: colors.background },
          tabBarLabelStyle: type.labelLarge,
        }}
      >
        {names.map(name => (
          <TopTabs.Screen
            key={name}
            name={name}
            options={{ tabBarButtonTestID: `${id}-tab-${slug(name)}` }}
          />
        ))}
      </TopTabs>
    </View>
  );
}

/** The layout of src/app/demo/NAV-13-tabs. */
export function Nav13Layout() {
  return <TopTabsLayout scrollable={false} />;
}

/** The layout of src/app/demo/NAV-14-scrollable. */
export function Nav14Layout() {
  return <TopTabsLayout scrollable />;
}

// MARK: NAV-17

function AdaptivePage({ name }: { name: string }) {
  const { width } = useWindowDimensions();
  return (
    <ScreenBody
      testID={`NAV-17-page-${name.toLowerCase()}`}
      note="On a window 600 points wide or more the tabs become a rail at the side (tabBarPosition left, tabBarVariant material). On a narrow one they are a tab bar at the bottom. Turn the phone to compare."
    >
      <Readout testID="NAV-17-window">{`window: ${Math.round(width)} wide, ${
        width >= 600 ? 'a rail at the side' : 'tabs at the bottom'
      }`}</Readout>
    </ScreenBody>
  );
}

export const Nav17Home = () => <AdaptivePage name="Home" />;
export const Nav17Browse = () => <AdaptivePage name="Browse" />;
export const Nav17Bag = () => <AdaptivePage name="Bag" />;
export const Nav17Profile = () => <AdaptivePage name="Profile" />;

/** The layout of src/app/demo/NAV-17-adaptive. */
export function Nav17Layout() {
  const colors = useColors();
  const { width } = useWindowDimensions();
  const wide = width >= 600;
  return (
    <Cover id="NAV-17-adaptive">
      <Tabs
        // The same as React Navigation's default, firstRoute: the anchor is the first tab.
        backBehavior="initialRoute"
        screenOptions={{
          headerLeft: renderClose,
          tabBarPosition: wide ? 'left' : 'bottom',
          tabBarVariant: wide ? 'material' : 'uikit',
          tabBarActiveTintColor: colors.accent,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: { backgroundColor: colors.surfaceContainer },
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
        }}
      >
        <Tabs.Screen
          name="NavHome"
          options={{ title: 'Home', tabBarIcon: tabIcon('home-outline') }}
        />
        <Tabs.Screen
          name="NavBrowse"
          options={{ title: 'Browse', tabBarIcon: tabIcon('grid-outline') }}
        />
        <Tabs.Screen
          name="NavBag"
          options={{
            title: 'Bag',
            tabBarIcon: tabIcon('bag-outline'),
            tabBarBadge: 2,
          }}
        />
        <Tabs.Screen
          name="NavProfile"
          options={{ title: 'Profile', tabBarIcon: tabIcon('person-outline') }}
        />
      </Tabs>
    </Cover>
  );
}

// MARK: NAV-R02

/** Each tap of a Tick button changes this, and every screen that is not frozen re-renders. */
const ticks = createCounter();

type KeptStack = {
  NavStackRoot: undefined;
  NavStackPushed: { level: number };
};

/** A screen that shows how often it rendered, and the tick it saw last. */
function RenderCounter({
  id,
  what,
  onPush,
}: {
  id: string;
  what: string;
  onPush?: () => void;
}) {
  const tick = useCount(ticks);
  const focused = useIsFocused();
  // Counted during render on purpose: the number is how many times React rendered this screen.
  const renders = useRef(0);
  renders.current += 1;
  return (
    <View testID={`NAV-R02-${id}`} style={styles.padded}>
      <ColoredNote text={what} />
      <Readout testID={`NAV-R02-${id}-renders`}>{`renders: ${
        renders.current
      } · tick seen: ${tick} · ${focused ? 'focused' : 'behind'}`}</Readout>
      <SampleRow>
        <DemoButton
          testID={`NAV-R02-${id}-tick`}
          title="Tick"
          onPress={() => ticks.add(1)}
        />
        {onPush ? (
          <DemoButton
            testID={`NAV-R02-${id}-push`}
            title="Push a screen"
            onPress={onPush}
          />
        ) : null}
      </SampleRow>
    </View>
  );
}

function ColoredNote({ text }: { text: string }) {
  const colors = useColors();
  return (
    <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
      {text}
    </Text>
  );
}

export function NavR02Frozen() {
  return (
    <RenderCounter
      id="frozen"
      what="freezeOnBlur: while another tab is shown this one does not render. Tick on another tab, then come back: it catches up once."
    />
  );
}

export function NavR02NotFrozen() {
  return (
    <RenderCounter
      id="not-frozen"
      what="No freezeOnBlur: this tab renders on every tick, even behind another tab. Its native views stay in the tree."
    />
  );
}

export function NavR02Eager() {
  return (
    <RenderCounter
      id="eager"
      what="lazy false: this tab mounted with the navigator, before it was first shown. The others mount the first time they are shown."
    />
  );
}

export function NavR02StackRoot() {
  const navigation =
    useNavigation<NativeStackNavigationProp<KeptStack, 'NavStackRoot'>>();
  return (
    <RenderCounter
      id="stack-0"
      onPush={() => navigation.push('NavStackPushed', { level: 1 })}
      what="A native stack inside a tab. Each pushed screen keeps the ones under it mounted, frozen (freezeOnBlur) while they are covered."
    />
  );
}

export function NavR02StackPushed() {
  const navigation =
    useNavigation<NativeStackNavigationProp<KeptStack, 'NavStackPushed'>>();
  const route = useRoute<RouteProp<KeptStack, 'NavStackPushed'>>();
  const level = levelOf(route.params);
  return (
    <RenderCounter
      id={`stack-${level}`}
      onPush={() => navigation.push('NavStackPushed', { level: level + 1 })}
      what={`Screen ${level} of the stack. The screens under it are frozen.`}
    />
  );
}

/** The layout of src/app/demo/NAV-R02-tabs/NavStack: the stack inside the tab Stack. */
export function NavR02StackLayout() {
  return (
    <Stack screenOptions={{ freezeOnBlur: true }}>
      <Stack.Screen name="NavStackRoot" options={{ title: 'The stack' }} />
      <Stack.Screen
        name="NavStackPushed"
        options={({ route }) => ({ title: `Screen ${levelOf(route.params)}` })}
      />
    </Stack>
  );
}

/** The layout of src/app/demo/NAV-R02-tabs. */
export function NavR02Layout() {
  const colors = useColors();
  return (
    <View testID="NAV-R02-tabs-screen" style={styles.flex}>
      <Tabs
        detachInactiveScreens
        // The same as React Navigation's default, firstRoute: the anchor is the first tab.
        backBehavior="initialRoute"
        screenOptions={{
          headerShown: false,
          tabBarActiveTintColor: colors.accent,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: { backgroundColor: colors.surfaceContainer },
        }}
      >
        <Tabs.Screen
          name="NavFrozen"
          options={{
            title: 'Frozen',
            freezeOnBlur: true,
            tabBarIcon: tabIcon('snow-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-frozen',
          }}
        />
        <Tabs.Screen
          name="NavNotFrozen"
          options={{
            title: 'Not frozen',
            freezeOnBlur: false,
            tabBarIcon: tabIcon('flame-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-not-frozen',
          }}
        />
        <Tabs.Screen
          name="NavEager"
          options={{
            title: 'Not lazy',
            lazy: false,
            tabBarIcon: tabIcon('flash-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-eager',
          }}
        />
        <Tabs.Screen
          name="NavStack"
          options={{
            title: 'Stack',
            tabBarIcon: tabIcon('layers-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-stack',
          }}
        />
      </Tabs>
    </View>
  );
}

// Each demo's screens are routes in src/app/demo/<demo ID>, so the demos have no screen here.
export const tabDemos: Record<string, CatalogDemo> = {
  'NAV-06-tabs': {
    title: 'Tabs',
    presentation: 'fullScreenModal',
    headerShown: false,
  },
  'NAV-13-tabs': { title: 'Three tabs' },
  'NAV-14-scrollable': { title: 'Twelve tabs' },
  'NAV-17-adaptive': {
    title: 'Adaptive tabs',
    presentation: 'fullScreenModal',
    headerShown: false,
  },
  'NAV-R02-tabs': { title: 'Screens kept off screen' },
};

const styles = StyleSheet.create({
  flex: {
    flex: 1,
  },
  hidden: {
    display: 'none',
  },
  autoWidth: {
    width: 'auto',
    paddingHorizontal: 16,
  },
  padded: {
    padding: 16,
    gap: 10,
    alignItems: 'flex-start',
  },
});
