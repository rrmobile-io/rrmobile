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
} from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { CatalogDemoScreen, CatalogScreen, CatalogSectionScreen } from '../catalog/CatalogScreen';
import { sectionTitle } from '../catalog/sections';
import { catalogDemos } from '../catalog/sections/index';
import { HomeScreen } from '../home/HomeScreen';
import { Recording } from '../sdk/Recording';
import { useSettings } from '../settings/Settings';
import { SettingsScreen } from '../settings/SettingsScreen';
import { ShopScreen } from '../shop/ShopScreen';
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
      CatalogSection: 'catalog/:code',
      CatalogDemo: 'demo/:id',
      Shop: 'shop',
      Settings: 'settings',
    },
  },
};

/** The name of the screen in front, which the recording carries in each meta event. */
export function screenName(state: NavigationState | PartialState<NavigationState> | undefined): string {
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
      return `catalog/${id.slice(0, 3)}/${id}`;
    }
    case 'Shop':
      return route.state ? `shop/${screenName(route.state)}` : 'shop';
    case 'Settings':
      return 'settings';
    default:
      return route.name.toLowerCase();
  }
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

export function RootNavigator() {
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
      theme={theme}
      linking={linking}
      onReady={() => Recording.setScreenName('home')}
      onStateChange={state => Recording.setScreenName(screenName(state))}
    >
      <Stack.Navigator
        screenOptions={{
          headerRight: () => <SettingsButton />,
          headerTintColor: colors.onSurface,
          headerShadowVisible: false,
        }}
      >
        <Stack.Screen name="Home" component={HomeScreen} options={{ title: 'rrmobile' }} />
        <Stack.Screen name="Catalog" component={CatalogScreen} options={{ title: 'Catalog' }} />
        <Stack.Screen
          name="CatalogSection"
          component={CatalogSectionScreen}
          options={({ route }) => ({ title: sectionTitle(route.params.code) })}
        />
        <Stack.Screen
          name="CatalogDemo"
          component={CatalogDemoScreen}
          options={({ route }) => ({ title: catalogDemos[route.params.id]?.title ?? route.params.id })}
        />
        <Stack.Screen name="Shop" component={ShopScreen} options={{ title: 'Shop' }} />
        <Stack.Screen
          name="Settings"
          component={SettingsScreen}
          options={{ presentation: 'formSheet', title: 'Settings', headerRight: undefined, sheetAllowedDetents: [0.75, 1] }}
        />
      </Stack.Navigator>
    </NavigationContainer>
  );
}
