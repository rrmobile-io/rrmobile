import React, { useState } from 'react';
import { Platform } from 'react-native';
import { BottomSheetModalProvider } from '@gorhom/bottom-sheet';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import {
  getFocusedRouteNameFromRoute,
  RouteProp,
  useNavigation,
} from '@react-navigation/native';
import {
  createNativeStackNavigator,
  NativeStackNavigationOptions,
} from '@react-navigation/native-stack';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../settings/Settings';
import { BagScreen } from './bag/BagScreen';
import { CheckoutScreen } from './checkout/CheckoutScreen';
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
import {
  DetailsHeaderButtons,
  ProductDetailsScreen,
} from './details/ProductDetailsScreen';
import { SizeGuideScreen } from './details/SizeGuideScreen';
import { ForgotPasswordScreen } from './forgot/ForgotPasswordScreen';
import { HomeHeaderButtons, ShopHomeScreen } from './home/ShopHomeScreen';
import { ProductListingScreen } from './listing/ProductListingScreen';
import { LoginScreen } from './login/LoginScreen';
import {
  AuthParamList,
  ShopRootParamList,
  ShopTab,
  TabsParamList,
  TabStackParamList,
} from './navigation';
import { ProfileScreen } from './profile/ProfileScreen';
import { PhotoSearchScreen } from './search/PhotoSearchScreen';
import { SearchScreen } from './search/SearchScreen';
import { BirthDateSheet } from './signup/BirthDateSheet';
import { SignUpScreen } from './signup/SignUpScreen';
import { StoreLocatorScreen } from './stores/StoreLocatorScreen';

const Root = createNativeStackNavigator<ShopRootParamList>();
const Auth = createNativeStackNavigator<AuthParamList>();
const Tabs = createBottomTabNavigator<TabsParamList>();
const TabStack = createNativeStackNavigator<TabStackParamList>();

/**
 * The shop: its own navigators inside the root stack's Shop screen. The login screens come
 * first; entering the shop replaces them with four tabs, each a native stack. The shop's
 * state (bag, wishlist, signed in) lives in a store of its own, in memory, while the shop is
 * open.
 */
export function ShopScreen() {
  const [store] = useState(() => new ShopStore());
  return (
    <ShopProvider store={store}>
      {/* The sheets of the listing and the search are drawn above the whole shop. */}
      <BottomSheetModalProvider>
        <Root.Navigator screenOptions={{ headerShown: false }}>
          <Root.Screen name="Auth" component={AuthFlow} />
          <Root.Screen
            name="Tabs"
            component={TabsFlow}
            options={{ animation: 'fade' }}
          />
        </Root.Navigator>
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

function AuthFlow() {
  const header = useHeaderOptions();
  return (
    <Auth.Navigator screenOptions={header}>
      <Auth.Screen
        name="Login"
        component={LoginScreen}
        options={{ title: '', headerLeft: renderLoginBack }}
      />
      <Auth.Screen
        name="SignUp"
        component={SignUpScreen}
        options={{ title: '' }}
      />
      <Auth.Screen
        name="ForgotPassword"
        component={ForgotPasswordScreen}
        options={{ title: '' }}
      />
      {/* iOS only: the date of birth on a calendar, in a native form sheet. */}
      <Auth.Screen
        name="BirthDate"
        component={BirthDateSheet}
        options={{
          presentation: 'formSheet',
          headerShown: false,
          sheetAllowedDetents: [0.7, 1],
          sheetGrabberVisible: true,
        }}
      />
    </Auth.Navigator>
  );
}

/** Screens that cover the tab bar, as they do in the iOS app. */
const withoutTabBar = [
  'Details',
  'PhotoSearch',
  'Checkout',
  'StoreLocator',
  'SizeGuide',
];

type TabIcon = (props: { color: string; size: number }) => React.ReactNode;

/** A tab's icon, drawn in the colour the tab bar gives it. */
function tabIcon(name: IconName): TabIcon {
  return function Icon({ color, size }) {
    return <Ionicons name={name} size={size} color={color} />;
  };
}

const tabs: {
  name: ShopTab;
  title: string;
  renderIcon: TabIcon;
  stack: React.ComponentType;
}[] = [
  {
    name: 'HomeTab',
    title: 'Home',
    renderIcon: tabIcon('home-outline'),
    stack: HomeStack,
  },
  {
    name: 'SearchTab',
    title: 'Search',
    renderIcon: tabIcon('search'),
    stack: SearchStack,
  },
  {
    name: 'BagTab',
    title: 'Bag',
    renderIcon: tabIcon('bag-outline'),
    stack: BagStack,
  },
  {
    name: 'ProfileTab',
    title: 'Profile',
    renderIcon: tabIcon('person-outline'),
    stack: ProfileStack,
  },
];

function TabsFlow() {
  const colors = useColors();
  const shop = useShop();
  const tabBarStyle = {
    backgroundColor: colors.surfaceContainerLow,
    borderTopColor: colors.outlineVariant,
  };
  return (
    <Tabs.Navigator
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
          name={tab.name}
          component={tab.stack}
          options={({
            route,
          }: {
            route: RouteProp<TabsParamList, ShopTab>;
          }) => {
            const focused = getFocusedRouteNameFromRoute(route) ?? '';
            return {
              title: tab.title,
              tabBarButtonTestID: `SHP-tab-${tab.title.toLowerCase()}`,
              tabBarIcon: tab.renderIcon,
              tabBarBadge:
                tab.name === 'BagTab' && shop.bagCount > 0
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
    </Tabs.Navigator>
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

function SizeGuideClose() {
  const navigation = useNavigation();
  return (
    <HeaderIconButton
      icon="close"
      label="Close"
      testID="SHP-07-size-guide-close"
      onPress={() => navigation.goBack()}
    />
  );
}
const renderSizeGuideClose = () => <SizeGuideClose />;

/** The details header: the heart and the bag of the product on the screen. */
function detailsOptions({
  route,
}: {
  route: RouteProp<TabStackParamList, 'Details'>;
}): NativeStackNavigationOptions {
  return {
    title: '',
    headerRight: function DetailsHeaderRight() {
      return <DetailsHeaderButtons productNumber={route.params.number} />;
    },
  };
}

/** A tab's stack: its own first screen, then the screens every tab can push. */
function TabStackScreens({
  root,
}: {
  root: 'Home' | 'Search' | 'Bag' | 'Profile';
}) {
  const header = useHeaderOptions();
  return (
    <TabStack.Navigator initialRouteName={root} screenOptions={header}>
      {root === 'Home' ? (
        <TabStack.Screen
          name="Home"
          component={ShopHomeScreen}
          options={{
            headerTitle: renderWordmark,
            headerTitleAlign: 'center',
            headerLeft: renderHomeLeft,
            headerRight: renderHomeRight,
          }}
        />
      ) : null}
      {root === 'Search' ? (
        <TabStack.Screen
          name="Search"
          component={SearchScreen}
          options={{ title: 'Search' }}
        />
      ) : null}
      {root === 'Bag' ? (
        <TabStack.Screen
          name="Bag"
          component={BagScreen}
          options={{ title: 'Bag' }}
        />
      ) : null}
      {root === 'Profile' ? (
        <TabStack.Screen
          name="Profile"
          component={ProfileScreen}
          options={{ title: 'Profile' }}
        />
      ) : null}
      <TabStack.Screen
        name="Listing"
        component={ProductListingScreen}
        options={{ title: 'All products', headerRight: renderListingRight }}
      />
      <TabStack.Screen
        name="Details"
        component={ProductDetailsScreen}
        options={detailsOptions}
      />
      <TabStack.Screen
        name="SizeGuide"
        component={SizeGuideScreen}
        options={{
          presentation: 'modal',
          title: 'Size guide',
          headerRight: renderSizeGuideClose,
        }}
      />
      <TabStack.Screen
        name="PhotoSearch"
        component={PhotoSearchScreen}
        options={{
          headerShown: false,
          presentation: Platform.OS === 'ios' ? 'fullScreenModal' : 'card',
          animation: 'slide_from_bottom',
        }}
      />
      <TabStack.Screen
        name="Checkout"
        component={CheckoutScreen}
        // The back button and Android's back go a step back; a swipe would leave the checkout.
        options={{ title: 'Checkout', gestureEnabled: false }}
      />
      <TabStack.Screen
        name="StoreLocator"
        component={StoreLocatorScreen}
        options={{ title: 'Stores' }}
      />
    </TabStack.Navigator>
  );
}

function HomeStack() {
  return <TabStackScreens root="Home" />;
}

function SearchStack() {
  return <TabStackScreens root="Search" />;
}

function BagStack() {
  return <TabStackScreens root="Bag" />;
}

function ProfileStack() {
  return <TabStackScreens root="Profile" />;
}
