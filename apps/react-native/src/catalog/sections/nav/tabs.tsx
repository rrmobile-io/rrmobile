import React, { useRef } from 'react';
import { StyleSheet, Text, useWindowDimensions, View } from 'react-native';
import { useIsFocused } from '@react-navigation/native';
import {
  BottomTabScreenProps,
  createBottomTabNavigator,
} from '@react-navigation/bottom-tabs';
import { createMaterialTopTabNavigator } from '@react-navigation/material-top-tabs';
import {
  createNativeStackNavigator,
  NativeStackScreenProps,
} from '@react-navigation/native-stack';
import type { CatalogDemo } from '../../sections';
import { Readout, SampleRow } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { createCounter, DemoButton, useCount } from '../scr/kit';
import { Cover, renderClose, ScreenBody, tabIcon } from './parts';

// The demos of the rows with tabs: NAV-06, NAV-13, NAV-14, NAV-17 and NAV-R02. Each holds a
// navigator of its own, nested in the root stack's screen.

// MARK: NAV-06

type ShopTabs = {
  NavShop: undefined;
  NavSaved: undefined;
  NavOrders: undefined;
  NavAccount: undefined;
};

const Nav06Tabs = createBottomTabNavigator<ShopTabs>();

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

function ShopTab() {
  return (
    <TabPage
      name="Shop"
      note="Saved and Orders have a badge (tabBarBadge). The active tab takes the accent color (tabBarActiveTintColor), and the bar has a color and a border of the app's own (tabBarStyle)."
    />
  );
}

function SavedTab() {
  return <TabPage name="Saved" note="The badge of this tab is a number." />;
}

function OrdersTab() {
  return <TabPage name="Orders" note="The badge of this tab is a word." />;
}

function AccountTab({
  navigation,
}: BottomTabScreenProps<ShopTabs, 'NavAccount'>) {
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

function TabBarDemo() {
  const colors = useColors();
  return (
    <Cover id="NAV-06-tabs">
      <Nav06Tabs.Navigator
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
        <Nav06Tabs.Screen
          name="NavShop"
          component={ShopTab}
          options={{
            title: 'Shop',
            tabBarIcon: tabIcon('bag-outline'),
            tabBarButtonTestID: 'NAV-06-tab-shop',
          }}
        />
        <Nav06Tabs.Screen
          name="NavSaved"
          component={SavedTab}
          options={{
            title: 'Saved',
            tabBarIcon: tabIcon('heart-outline'),
            tabBarBadge: 3,
            tabBarButtonTestID: 'NAV-06-tab-saved',
          }}
        />
        <Nav06Tabs.Screen
          name="NavOrders"
          component={OrdersTab}
          options={{
            title: 'Orders',
            tabBarIcon: tabIcon('cube-outline'),
            tabBarBadge: 'New',
            tabBarButtonTestID: 'NAV-06-tab-orders',
          }}
        />
        <Nav06Tabs.Screen
          name="NavAccount"
          component={AccountTab}
          options={{
            title: 'Account',
            tabBarIcon: tabIcon('person-outline'),
            tabBarStyle: styles.hidden,
            tabBarButtonTestID: 'NAV-06-tab-account',
          }}
        />
      </Nav06Tabs.Navigator>
    </Cover>
  );
}

// MARK: NAV-13 and NAV-14

const TopTabs = createMaterialTopTabNavigator();

function TopTabPage({ id, name }: { id: string; name: string }) {
  return (
    <ScreenBody
      testID={`${id}-page-${name.toLowerCase().replace(/\W+/g, '-')}`}
      rows={20}
      rowText={name}
    />
  );
}

function topTabScreen(id: string, name: string) {
  return function TopTabScreen() {
    return <TopTabPage id={id} name={name} />;
  };
}

const threeTabs = ['New in', 'Outerwear', 'Knitwear'];
const threeTabScreens = threeTabs.map(name => ({
  name,
  component: topTabScreen('NAV-13', name),
}));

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
const twelveTabScreens = twelveTabs.map(name => ({
  name,
  component: topTabScreen('NAV-14', name),
}));

function TopTabsDemo({ scrollable }: { scrollable: boolean }) {
  const colors = useColors();
  const id = scrollable ? 'NAV-14' : 'NAV-13';
  const screens = scrollable ? twelveTabScreens : threeTabScreens;
  return (
    <View testID={`${id}-screen`} style={styles.flex}>
      <TopTabs.Navigator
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
        {screens.map(screen => (
          <TopTabs.Screen
            key={screen.name}
            name={screen.name}
            component={screen.component}
            options={{
              tabBarButtonTestID: `${id}-tab-${screen.name
                .toLowerCase()
                .replace(/\W+/g, '-')}`,
            }}
          />
        ))}
      </TopTabs.Navigator>
    </View>
  );
}

function ThreeTopTabs() {
  return <TopTabsDemo scrollable={false} />;
}

function TwelveTopTabs() {
  return <TopTabsDemo scrollable />;
}

// MARK: NAV-17

type AdaptiveTabs = {
  NavHome: undefined;
  NavBrowse: undefined;
  NavBag: undefined;
  NavProfile: undefined;
};

const Nav17Tabs = createBottomTabNavigator<AdaptiveTabs>();

function adaptivePage(name: string) {
  return function AdaptivePage() {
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
  };
}

const adaptivePages = {
  NavHome: adaptivePage('Home'),
  NavBrowse: adaptivePage('Browse'),
  NavBag: adaptivePage('Bag'),
  NavProfile: adaptivePage('Profile'),
};

function AdaptiveTabsDemo() {
  const colors = useColors();
  const { width } = useWindowDimensions();
  const wide = width >= 600;
  return (
    <Cover id="NAV-17-adaptive">
      <Nav17Tabs.Navigator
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
        <Nav17Tabs.Screen
          name="NavHome"
          component={adaptivePages.NavHome}
          options={{ title: 'Home', tabBarIcon: tabIcon('home-outline') }}
        />
        <Nav17Tabs.Screen
          name="NavBrowse"
          component={adaptivePages.NavBrowse}
          options={{ title: 'Browse', tabBarIcon: tabIcon('grid-outline') }}
        />
        <Nav17Tabs.Screen
          name="NavBag"
          component={adaptivePages.NavBag}
          options={{
            title: 'Bag',
            tabBarIcon: tabIcon('bag-outline'),
            tabBarBadge: 2,
          }}
        />
        <Nav17Tabs.Screen
          name="NavProfile"
          component={adaptivePages.NavProfile}
          options={{ title: 'Profile', tabBarIcon: tabIcon('person-outline') }}
        />
      </Nav17Tabs.Navigator>
    </Cover>
  );
}

// MARK: NAV-R02

/** Each tap of a Tick button changes this, and every screen that is not frozen re-renders. */
const ticks = createCounter();

type KeptTabs = {
  NavFrozen: undefined;
  NavNotFrozen: undefined;
  NavEager: undefined;
  NavStack: undefined;
};

type KeptStack = {
  NavStackRoot: undefined;
  NavStackPushed: { level: number };
};

const KeptTabNavigator = createBottomTabNavigator<KeptTabs>();
const KeptStackNavigator = createNativeStackNavigator<KeptStack>();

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

function FrozenTab() {
  return (
    <RenderCounter
      id="frozen"
      what="freezeOnBlur: while another tab is shown this one does not render. Tick on another tab, then come back: it catches up once."
    />
  );
}

function NotFrozenTab() {
  return (
    <RenderCounter
      id="not-frozen"
      what="No freezeOnBlur: this tab renders on every tick, even behind another tab. Its native views stay in the tree."
    />
  );
}

function EagerTab() {
  return (
    <RenderCounter
      id="eager"
      what="lazy false: this tab mounted with the navigator, before it was first shown. The others mount the first time they are shown."
    />
  );
}

function StackRoot({
  navigation,
}: NativeStackScreenProps<KeptStack, 'NavStackRoot'>) {
  return (
    <RenderCounter
      id="stack-0"
      onPush={() => navigation.push('NavStackPushed', { level: 1 })}
      what="A native stack inside a tab. Each pushed screen keeps the ones under it mounted, frozen (freezeOnBlur) while they are covered."
    />
  );
}

function StackPushed({
  navigation,
  route,
}: NativeStackScreenProps<KeptStack, 'NavStackPushed'>) {
  const level = route.params.level;
  return (
    <RenderCounter
      id={`stack-${level}`}
      onPush={() => navigation.push('NavStackPushed', { level: level + 1 })}
      what={`Screen ${level} of the stack. The screens under it are frozen.`}
    />
  );
}

function StackTab() {
  return (
    <KeptStackNavigator.Navigator screenOptions={{ freezeOnBlur: true }}>
      <KeptStackNavigator.Screen
        name="NavStackRoot"
        component={StackRoot}
        options={{ title: 'The stack' }}
      />
      <KeptStackNavigator.Screen
        name="NavStackPushed"
        component={StackPushed}
        options={({ route }) => ({ title: `Screen ${route.params.level}` })}
      />
    </KeptStackNavigator.Navigator>
  );
}

function KeptScreensDemo() {
  const colors = useColors();
  return (
    <View testID="NAV-R02-tabs-screen" style={styles.flex}>
      <KeptTabNavigator.Navigator
        detachInactiveScreens
        screenOptions={{
          headerShown: false,
          tabBarActiveTintColor: colors.accent,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: { backgroundColor: colors.surfaceContainer },
        }}
      >
        <KeptTabNavigator.Screen
          name="NavFrozen"
          component={FrozenTab}
          options={{
            title: 'Frozen',
            freezeOnBlur: true,
            tabBarIcon: tabIcon('snow-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-frozen',
          }}
        />
        <KeptTabNavigator.Screen
          name="NavNotFrozen"
          component={NotFrozenTab}
          options={{
            title: 'Not frozen',
            freezeOnBlur: false,
            tabBarIcon: tabIcon('flame-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-not-frozen',
          }}
        />
        <KeptTabNavigator.Screen
          name="NavEager"
          component={EagerTab}
          options={{
            title: 'Not lazy',
            lazy: false,
            tabBarIcon: tabIcon('flash-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-eager',
          }}
        />
        <KeptTabNavigator.Screen
          name="NavStack"
          component={StackTab}
          options={{
            title: 'Stack',
            tabBarIcon: tabIcon('layers-outline'),
            tabBarButtonTestID: 'NAV-R02-tab-stack',
          }}
        />
      </KeptTabNavigator.Navigator>
    </View>
  );
}

export const tabDemos: Record<string, CatalogDemo> = {
  'NAV-06-tabs': {
    title: 'Tabs',
    screen: TabBarDemo,
    presentation: 'fullScreenModal',
    headerShown: false,
  },
  'NAV-13-tabs': { title: 'Three tabs', screen: ThreeTopTabs },
  'NAV-14-scrollable': { title: 'Twelve tabs', screen: TwelveTopTabs },
  'NAV-17-adaptive': {
    title: 'Adaptive tabs',
    screen: AdaptiveTabsDemo,
    presentation: 'fullScreenModal',
    headerShown: false,
  },
  'NAV-R02-tabs': { title: 'Screens kept off screen', screen: KeptScreensDemo },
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
