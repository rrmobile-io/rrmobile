import React, { useRef, useState } from 'react';
import {
  DrawerLayoutAndroid,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  createDrawerNavigator,
  DrawerScreenProps,
} from '@react-navigation/drawer';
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

// The demos of the drawers: React Navigation's drawer in its four types (NAV-10 to NAV-12), and
// Android's own DrawerLayoutAndroid (NAV-R04).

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

function drawerDemo(id: string, drawerType: DrawerType) {
  const Drawer = createDrawerNavigator<DrawerScreens>();

  function page(name: string) {
    return function DrawerPage({
      navigation,
    }: DrawerScreenProps<DrawerScreens>) {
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
    };
  }

  const pages = {
    NavInbox: page('Inbox'),
    NavOrders: page('Orders'),
    NavSaved: page('Saved'),
  };

  return function DrawerDemo() {
    const colors = useColors();
    return (
      <Cover id={id}>
        <Drawer.Navigator
          screenOptions={{
            drawerType,
            headerRight: renderClose,
            headerStyle: { backgroundColor: colors.background },
            headerTintColor: colors.onSurface,
            overlayColor: drawerType === 'front' ? colors.scrim : 'transparent',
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
            component={pages.NavInbox}
            options={{ title: 'Inbox', drawerIcon: tabIcon('mail-outline') }}
          />
          <Drawer.Screen
            name="NavOrders"
            component={pages.NavOrders}
            options={{ title: 'Orders', drawerIcon: tabIcon('cube-outline') }}
          />
          <Drawer.Screen
            name="NavSaved"
            component={pages.NavSaved}
            options={{ title: 'Saved', drawerIcon: tabIcon('heart-outline') }}
          />
        </Drawer.Navigator>
      </Cover>
    );
  };
}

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

export const drawerDemos: Record<string, CatalogDemo> = {
  'NAV-10-drawer': {
    title: 'Drawer',
    screen: drawerDemo('NAV-10-drawer', 'front'),
    ...cover,
  },
  'NAV-11-slide': {
    title: 'Drawer that slides',
    screen: drawerDemo('NAV-11-slide', 'slide'),
    ...cover,
  },
  'NAV-11-back': {
    title: 'Drawer behind',
    screen: drawerDemo('NAV-11-back', 'back'),
    ...cover,
  },
  'NAV-12-permanent': {
    title: 'Permanent drawer',
    screen: drawerDemo('NAV-12-permanent', 'permanent'),
    ...cover,
  },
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
