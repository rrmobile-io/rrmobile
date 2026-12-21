import React from 'react';
import { Pressable, Text } from 'react-native';
import {
  DarkTheme,
  DefaultTheme,
  LinkingOptions,
  NavigationContainer,
  NavigationState,
  PartialState,
  Theme,
  useNavigation,
  useNavigationContainerRef,
} from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import {
  CatalogDemoScreen,
  CatalogScreen,
  CatalogSectionScreen,
} from '../catalog/CatalogScreen';
import { sectionTitle } from '../catalog/sections';
import { catalogDemos } from '../catalog/sections/index';
import { HomeScreen } from '../home/HomeScreen';
import { Recording } from '../sdk/Recording';
import { useSettings } from '../settings/Settings';
import { SettingsScreen } from '../settings/SettingsScreen';
import { shopLinking } from '../shop/linking';
import { ShopScreen } from '../shop/ShopScreen';
import { shopScreenName } from '../shop/screenName';
import { type } from '../theme/type';
import type { RootStackParamList } from './types';

const Stack = createNativeStackNavigator<RootStackParamList>();

// Links that open a screen directly, so a check does not have to tap its way there:
//   adb shell am start -a android.intent.action.VIEW -d rrmobiledemo://catalog/TXT
//   xcrun simctl openurl booted rrmobiledemo://catalog/TXT
const linking: LinkingOptions<RootStackParamList> = {
  prefixes: ['rrmobiledemo://'],
  config: {
    initialRouteName: 'Home',
    screens: {
      Home: '',
      Catalog: 'catalog',
      CatalogSection: 'catalog/:code/:row?',
      CatalogDemo: 'demo/:id',
      Shop: shopLinking,
      Settings: 'settings',
    },
  },
};

/** The name of the screen in front, which the recording carries in each meta event. */
export function screenName(
  state: NavigationState | PartialState<NavigationState> | undefined,
): string {
  if (!state || state.index === undefined) {
    return 'home';
  }
  const route = state.routes[state.index];
  const params = route.params as Record<string, string> | undefined;
  switch (route.name) {
    case 'Home':
      return 'home';
    case 'Catalog':
      return 'catalog';
    case 'CatalogSection':
      return `catalog/${params?.code ?? ''}`;
    case 'CatalogDemo': {
      const id = params?.id ?? '';
      const inner = innerScreenName(route.state);
      return `catalog/${id.slice(0, 3)}/${id}${inner ? `/${inner}` : ''}`;
    }
    case 'Shop':
      return `shop/${shopScreenName(route.state)}`;
    case 'Settings':
      return 'settings';
    default:
      return route.name.toLowerCase();
  }
}

/**
 * The name of the route a demo's own navigator shows (its tabs, drawer or stack), as the iOS app
 * adds it: "shop" for the tab NavShop, "page/2" for NavPage at level 2. Empty for a demo without
 * a navigator inside.
 */
function innerScreenName(
  state: NavigationState | PartialState<NavigationState> | undefined,
): string {
  if (!state || state.routes.length === 0) {
    return '';
  }
  const route = state.routes[state.index ?? state.routes.length - 1];
  const deeper = innerScreenName(route.state);
  const name = route.name
    .replace(/^Nav/, '')
    .replace(/([a-z])([A-Z])/g, '$1-$2')
    .toLowerCase();
  const level = (route.params as { level?: number | string } | undefined)
    ?.level;
  const own = level === undefined ? name : `${name}/${level}`;
  return deeper ? `${own}/${deeper}` : own;
}

function SettingsButton() {
  const navigation = useNavigation();
  const { colors } = useSettings();
  return (
    <Pressable
      testID="SETTINGS-open"
      accessibilityRole="button"
      accessibilityLabel="Settings"
      hitSlop={12}
      onPress={() => navigation.navigate('Settings')}
    >
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>⚙︎</Text>
    </Pressable>
  );
}

const renderSettingsButton = () => <SettingsButton />;

/** `openShop` opens the shop over home at once, for the website's demo (`DemoMode`). */
export function RootNavigator({ openShop = false }: { openShop?: boolean }) {
  const navigation = useNavigationContainerRef<RootStackParamList>();
  const { colors, isDark } = useSettings();
  const base = isDark ? DarkTheme : DefaultTheme;
  const theme: Theme = {
    ...base,
    colors: {
      ...base.colors,
      primary: colors.primary,
      background: colors.background,
      card: colors.background,
      text: colors.onSurface,
      border: colors.outlineVariant,
      notification: colors.accent,
    },
  };

  return (
    <NavigationContainer
      ref={navigation}
      theme={theme}
      linking={linking}
      // A link can open the app on any screen, and no state change follows the first state.
      onReady={() => {
        Recording.setScreenName(screenName(navigation.getRootState()));
        if (openShop) navigation.navigate('Shop');
      }}
      onStateChange={state => Recording.setScreenName(screenName(state))}
    >
      <Stack.Navigator
        screenOptions={{
          headerRight: renderSettingsButton,
          headerTintColor: colors.onSurface,
          headerShadowVisible: false,
        }}
      >
        <Stack.Screen
          name="Home"
          component={HomeScreen}
          options={{ title: 'rrmobile' }}
        />
        <Stack.Screen
          name="Catalog"
          component={CatalogScreen}
          options={{ title: 'Catalog' }}
        />
        <Stack.Screen
          name="CatalogSection"
          component={CatalogSectionScreen}
          options={({ route }) => ({ title: sectionTitle(route.params.code) })}
        />
        <Stack.Screen
          name="CatalogDemo"
          component={CatalogDemoScreen}
          options={({ route }) => {
            const demo = catalogDemos[route.params.id];
            return {
              title: demo?.title ?? route.params.id,
              presentation: demo?.presentation ?? 'card',
              headerShown: demo?.headerShown ?? true,
            };
          }}
        />
        <Stack.Screen
          name="Shop"
          component={ShopScreen}
          // The shop draws its own headers, in its own navigators.
          options={{ title: 'Shop', headerShown: false }}
        />
        <Stack.Screen
          name="Settings"
          component={SettingsScreen}
          options={{
            presentation: 'formSheet',
            title: 'Settings',
            headerRight: undefined,
            sheetAllowedDetents: [0.75, 1],
          }}
        />
      </Stack.Navigator>
    </NavigationContainer>
  );
}
