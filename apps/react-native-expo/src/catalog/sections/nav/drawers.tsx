import React, { createContext, useContext, useRef, useState } from 'react';
import {
  DrawerLayoutAndroid,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useNavigation, useRoute } from 'expo-router';
import { Drawer, DrawerNavigationProp } from 'expo-router/drawer';
import type { CatalogDemo } from '../../sections';
import { OtherPlatformOnly, Readout } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { Choice, DemoButton } from '../scr/kit';
import {
  Cover,
  renderClose,
  ScreenBody,
  tabIcon,
  useDemoNavigation,
} from './parts';

// The demos of the drawers: Expo Router's drawer in its four types (NAV-10 to NAV-12), and
// Android's own DrawerLayoutAndroid (NAV-R04). Expo Router's drawer is a layout, so each of the
// four is a folder of routes in src/app/demo/<demo ID>: its _layout.tsx is made by drawerLayout
// below, and its three other files are DrawerPage.

type DrawerType = 'front' | 'slide' | 'back' | 'permanent';

type DrawerScreens = {
  NavInbox: undefined;
  NavOrders: undefined;
  NavSaved: undefined;
};

const notes: Record<DrawerType, string> = {
  front:
    "drawerType front: the drawer slides in over the screen, which dims under it. Open it with the button, the bar's menu button or a swipe from the edge.",
  slide: 'drawerType slide: the drawer pushes the screen aside as it comes in.',
  back: 'drawerType back: the drawer sits behind the screen, which moves aside to show it.',
  permanent:
    'drawerType permanent: the drawer is always shown, beside the screen. It is meant for a wide window; on a phone it takes a part of the width.',
};

/** The drawer a page is in: its demo's ID and its type. */
const DrawerDemoContext = createContext<{
  id: string;
  drawerType: DrawerType;
}>({ id: '', drawerType: 'front' });

/** The page names of the routes NavInbox, NavOrders and NavSaved. */
const pageNames: Record<keyof DrawerScreens, string> = {
  NavInbox: 'Inbox',
  NavOrders: 'Orders',
  NavSaved: 'Saved',
};

/** A page of a drawer demo: each of the routes NavInbox, NavOrders and NavSaved. */
export function DrawerPage() {
  const { id, drawerType } = useContext(DrawerDemoContext);
  const navigation = useNavigation<DrawerNavigationProp<DrawerScreens>>();
  const route = useRoute();
  const name = pageNames[route.name as keyof DrawerScreens] ?? route.name;
  return (
    <ScreenBody
      testID={`${id}-page-${name.toLowerCase()}`}
      note={notes[drawerType]}
      rows={20}
      rowText={name}
    >
      {drawerType === 'permanent' ? null : (
        <DemoButton
          testID={`${id}-open`}
          title="Open the drawer"
          onPress={() => navigation.openDrawer()}
        />
      )}
    </ScreenBody>
  );
}

/** The layout of the drawer demo with this ID, in src/app/demo/<id>. */
function drawerLayout(id: string, drawerType: DrawerType) {
  return function DrawerLayout() {
    const colors = useColors();
    return (
      <Cover id={id}>
        <DrawerDemoContext.Provider value={{ id, drawerType }}>
          <Drawer
            // The same as React Navigation's default, firstRoute: the anchor is the first page.
            backBehavior="initialRoute"
            screenOptions={{
              drawerType,
              headerRight: renderClose,
              headerStyle: { backgroundColor: colors.background },
              headerTintColor: colors.onSurface,
              overlayColor:
                drawerType === 'front' ? colors.scrim : 'transparent',
              drawerStyle: {
                backgroundColor: colors.surfaceContainerLow,
                width: drawerType === 'permanent' ? 180 : 280,
              },
              drawerActiveTintColor: colors.onSurface,
              drawerActiveBackgroundColor: colors.secondaryContainer,
              drawerInactiveTintColor: colors.onSurfaceVariant,
            }}
          >
            <Drawer.Screen
              name="NavInbox"
              options={{ title: 'Inbox', drawerIcon: tabIcon('mail-outline') }}
            />
            <Drawer.Screen
              name="NavOrders"
              options={{
                title: 'Orders',
                drawerIcon: tabIcon('cube-outline'),
              }}
            />
            <Drawer.Screen
              name="NavSaved"
              options={{
                title: 'Saved',
                drawerIcon: tabIcon('heart-outline'),
              }}
            />
          </Drawer>
        </DrawerDemoContext.Provider>
      </Cover>
    );
  };
}

export const Nav10Layout = drawerLayout('NAV-10-drawer', 'front');
export const Nav11SlideLayout = drawerLayout('NAV-11-slide', 'slide');
export const Nav11BackLayout = drawerLayout('NAV-11-back', 'back');
export const Nav12Layout = drawerLayout('NAV-12-permanent', 'permanent');

const cover = { presentation: 'fullScreenModal', headerShown: false } as const;

// MARK: NAV-R04

const positions = ['left', 'right'] as const;
const drawerItems = ['Inbox', 'Orders', 'Saved'];

function AndroidDrawerDemo() {
  const navigation = useDemoNavigation();
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const drawer = useRef<React.ComponentRef<typeof DrawerLayoutAndroid>>(null);
  const [position, setPosition] = useState<(typeof positions)[number]>('left');
  const [picked, setPicked] = useState('Inbox');

  if (Platform.OS !== 'android') {
    return (
      <View
        testID="NAV-R04-drawer-screen"
        style={[styles.center, { backgroundColor: colors.background }]}
      >
        <OtherPlatformOnly platform="Android" />
        <DemoButton
          testID="NAV-R04-drawer-close"
          title="Close"
          onPress={() => navigation.goBack()}
        />
      </View>
    );
  }

  const navigationView = () => (
    <View
      testID="NAV-R04-drawer-view"
      style={[
        styles.drawer,
        {
          paddingTop: insets.top + 16,
          backgroundColor: colors.surfaceContainerLow,
        },
      ]}
    >
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>Shop</Text>
      {drawerItems.map(item => (
        <Pressable
          key={item}
          testID={`NAV-R04-item-${item.toLowerCase()}`}
          accessibilityRole="button"
          onPress={() => {
            setPicked(item);
            drawer.current?.closeDrawer();
          }}
          style={styles.drawerItem}
        >
          <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
            {item}
          </Text>
        </Pressable>
      ))}
    </View>
  );

  return (
    <DrawerLayoutAndroid
      // A new drawer for each side: drawerPosition is read when it mounts.
      key={position}
      testID="NAV-R04-drawer-screen"
      ref={drawer}
      drawerWidth={280}
      drawerPosition={position}
      drawerBackgroundColor={colors.surfaceContainerLow}
      renderNavigationView={navigationView}
    >
      <View
        style={[
          styles.content,
          { paddingTop: insets.top + 16, backgroundColor: colors.background },
        ]}
      >
        <Text style={[type.headlineSmall, { color: colors.onSurface }]}>
          DrawerLayoutAndroid
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          The platform's own drawer, a DrawerLayout. Open it with the button or
          a swipe from the edge.
        </Text>
        <Choice
          testID="NAV-R04-position"
          options={positions}
          value={position}
          onChange={setPosition}
        />
        <DemoButton
          testID="NAV-R04-open"
          title="Open the drawer"
          onPress={() => drawer.current?.openDrawer()}
        />
        <Readout testID="NAV-R04-picked">{`picked: ${picked}`}</Readout>
        <DemoButton
          testID="NAV-R04-drawer-close"
          title="Close"
          onPress={() => navigation.goBack()}
        />
      </View>
    </DrawerLayoutAndroid>
  );
}

// The four drawers' screens are routes in src/app/demo/<demo ID>, so they have no screen here.
export const drawerDemos: Record<string, CatalogDemo> = {
  'NAV-10-drawer': { title: 'Drawer', ...cover },
  'NAV-11-slide': { title: 'Drawer that slides', ...cover },
  'NAV-11-back': { title: 'Drawer behind', ...cover },
  'NAV-12-permanent': { title: 'Permanent drawer', ...cover },
  'NAV-R04-drawer': {
    title: 'DrawerLayoutAndroid',
    screen: AndroidDrawerDemo,
    ...cover,
  },
};

const styles = StyleSheet.create({
  center: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 16,
    padding: 32,
  },
  drawer: {
    flex: 1,
    paddingHorizontal: 20,
    gap: 8,
  },
  drawerItem: {
    paddingVertical: 12,
  },
  content: {
    flex: 1,
    paddingHorizontal: 20,
    gap: 12,
    alignItems: 'flex-start',
  },
});
