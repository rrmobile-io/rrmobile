import React, { useState } from 'react';
import { Platform, type ColorValue } from 'react-native';
import { BottomSheetModalProvider } from '@gorhom/bottom-sheet';
import { getFocusedRouteNameFromRoute } from 'expo-router/react-navigation';
import type { NativeStackNavigationOptions } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { router, Stack, Tabs } from 'expo-router';
import { useColors } from '../settings/Settings';
import { BagHeaderButton } from './components/ProductViews';
import {
  HeaderButtons,
  HeaderIconButton,
  IconName,
  LeaveShopButton,
  SettingsHeaderButton,
  ShopWordmark,
} from './components/ShopComponents';
import { ShopProvider, ShopStore, useShop } from './data/shopState';
import { DetailsHeaderButtons } from './details/ProductDetailsScreen';
import { HomeHeaderButtons } from './home/ShopHomeScreen';
import { ShopTab } from './navigation';

// The layouts of the shop's routes in src/app/shop: the shop's own stack, the login screens,
// the four tabs and each tab's stack. The shop's state (bag, wishlist, signed in) lives in a
// store of its own, in memory, while the shop is open.

/** The shop: the login screens first; entering the shop replaces them with four tabs. */
export function ShopLayout() {
  const [store] = useState(() => new ShopStore());
  return (
    <ShopProvider store={store}>
      {/* The sheets of the listing and the search are drawn above the whole shop. */}
      <BottomSheetModalProvider>
        <Stack screenOptions={{ headerShown: false }}>
          <Stack.Screen name="(auth)" />
          <Stack.Screen name="(tabs)" options={{ animation: 'fade' }} />
        </Stack>
      </BottomSheetModalProvider>
    </ShopProvider>
  );
}

const renderSettings = () => <SettingsHeaderButton />;
const renderWordmark = () => <ShopWordmark />;

/** What every header of the shop shares: the theme's colours, and the settings button. */
function useHeaderOptions(): NativeStackNavigationOptions {
  const colors = useColors();
  return {
    headerTintColor: colors.onSurface,
    headerStyle: { backgroundColor: colors.background },
    headerShadowVisible: false,
    headerBackButtonDisplayMode: 'minimal',
    headerRight: renderSettings,
  };
}

const renderLoginBack = () => (
  <LeaveShopButton testID="SHP-01-back" label="Back to the home screen" />
);

export function AuthLayout() {
  const header = useHeaderOptions();
  return (
    <Stack screenOptions={header}>
      <Stack.Screen
        name="login"
        options={{ title: '', headerLeft: renderLoginBack }}
      />
      <Stack.Screen name="sign-up" options={{ title: '' }} />
      <Stack.Screen name="forgot-password" options={{ title: '' }} />
      {/* iOS only: the date of birth on a calendar, in a native form sheet. */}
      <Stack.Screen
        name="birth-date"
        options={{
          presentation: 'formSheet',
          headerShown: false,
          sheetAllowedDetents: [0.7, 1],
          sheetGrabberVisible: true,
        }}
      />
    </Stack>
  );
}

/** Screens that cover the tab bar, as they do in the iOS app. */
const withoutTabBar = [
  'details/[number]',
  'photo-search',
  'checkout',
  'stores',
  'size-guide',
];

type TabIcon = (props: { color: ColorValue; size: number }) => React.ReactNode;

/** A tab's icon, drawn in the colour the tab bar gives it. */
function tabIcon(name: IconName): TabIcon {
  return function Icon({ color, size }) {
    return <Ionicons name={name} size={size} color={color as string} />;
  };
}

const tabs: { name: ShopTab; title: string; renderIcon: TabIcon }[] = [
  { name: 'home', title: 'Home', renderIcon: tabIcon('home-outline') },
  { name: 'search', title: 'Search', renderIcon: tabIcon('search') },
  { name: 'bag', title: 'Bag', renderIcon: tabIcon('bag-outline') },
  { name: 'profile', title: 'Profile', renderIcon: tabIcon('person-outline') },
];

export function TabsLayout() {
  const colors = useColors();
  const shop = useShop();
  const tabBarStyle = {
    backgroundColor: colors.surfaceContainerLow,
    borderTopColor: colors.outlineVariant,
  };
  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        tabBarActiveTintColor: colors.onSurface,
        tabBarInactiveTintColor: colors.onSurfaceVariant,
        tabBarStyle,
      }}
    >
      {tabs.map(tab => (
        <Tabs.Screen
          key={tab.name}
          name={`(${tab.name})`}
          options={({ route }) => {
            const focused = getFocusedRouteNameFromRoute(route) ?? '';
            return {
              title: tab.title,
              tabBarButtonTestID: `SHP-tab-${tab.name}`,
              tabBarIcon: tab.renderIcon,
              tabBarBadge:
                tab.name === 'bag' && shop.bagCount > 0
                  ? shop.bagCount
                  : undefined,
              tabBarBadgeStyle: {
                backgroundColor: colors.accent,
                color: colors.onAccent,
              },
              tabBarStyle: withoutTabBar.includes(focused)
                ? { ...tabBarStyle, display: 'none' }
                : tabBarStyle,
            };
          }}
        />
      ))}
    </Tabs>
  );
}

const renderHomeLeft = () => (
  <LeaveShopButton testID="SHP-04-leave" label="Leave the shop" />
);
const renderHomeRight = () => <HomeHeaderButtons />;
const renderListingRight = () => (
  <HeaderButtons>
    <BagHeaderButton testID="SHP-05-bag" />
    <SettingsHeaderButton />
  </HeaderButtons>
);

const renderSizeGuideClose = () => (
  <HeaderIconButton
    icon="close"
    label="Close"
    testID="SHP-07-size-guide-close"
    onPress={() => router.back()}
  />
);

/** The details header: the heart and the bag of the product on the screen. */
function detailsOptions({
  route,
}: {
  route: { params?: object };
}): NativeStackNavigationOptions {
  const number = Number((route.params as { number?: string })?.number);
  return {
    title: '',
    headerRight: function DetailsHeaderRight() {
      return <DetailsHeaderButtons productNumber={number} />;
    },
  };
}

/**
 * A tab's stack. The layout of the group (home,search,bag,profile), so `segment` names the tab
 * it is for, such as "(search)". Each tab starts at its own first screen; a link to a screen
 * deeper in the tab puts that screen under it, so Back works as it does after tapping there.
 */
export function TabStackLayout({ segment }: { segment: string }) {
  const header = useHeaderOptions();
  // Expo Router's Stack takes its screens as direct children, with no fragments, so each tab's
  // own screens come as a list.
  const own: React.ReactNode[] = [];
  if (segment === '(home)') {
    own.push(
      <Stack.Screen
        key="home"
        name="home"
        options={{
          headerTitle: renderWordmark,
          headerTitleAlign: 'center',
          headerLeft: renderHomeLeft,
          headerRight: renderHomeRight,
        }}
      />,
      <Stack.Screen
        key="listing/index"
        name="listing/index"
        options={{ title: 'All products', headerRight: renderListingRight }}
      />,
      <Stack.Screen
        key="listing/[categoryId]"
        name="listing/[categoryId]"
        options={{ title: 'All products', headerRight: renderListingRight }}
      />,
    );
  }
  if (segment === '(search)') {
    own.push(
      <Stack.Screen key="search" name="search" options={{ title: 'Search' }} />,
      <Stack.Screen
        key="photo-search"
        name="photo-search"
        options={{
          headerShown: false,
          presentation: Platform.OS === 'ios' ? 'fullScreenModal' : 'card',
          animation: 'slide_from_bottom',
        }}
      />,
    );
  }
  if (segment === '(bag)') {
    own.push(
      <Stack.Screen key="bag" name="bag" options={{ title: 'Bag' }} />,
      <Stack.Screen
        key="checkout"
        name="checkout"
        // The back button and Android's back go a step back; a swipe would leave the checkout.
        options={{ title: 'Checkout', gestureEnabled: false }}
      />,
    );
  }
  if (segment === '(profile)') {
    own.push(
      <Stack.Screen
        key="profile"
        name="profile"
        options={{ title: 'Profile' }}
      />,
    );
  }
  if (segment === '(bag)' || segment === '(profile)') {
    own.push(
      <Stack.Screen key="stores" name="stores" options={{ title: 'Stores' }} />,
    );
  }
  return (
    <Stack screenOptions={header}>
      {own}
      <Stack.Screen name="details/[number]" options={detailsOptions} />
      <Stack.Screen
        name="size-guide"
        options={{
          presentation: 'modal',
          title: 'Size guide',
          headerRight: renderSizeGuideClose,
        }}
      />
    </Stack>
  );
}
