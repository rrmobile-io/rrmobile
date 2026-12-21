import React, { useEffect, useRef, useState } from 'react';
import { LogBox, Pressable, StyleSheet, Text } from 'react-native';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { KeyboardProvider } from 'react-native-keyboard-controller';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import {
  DarkTheme,
  DefaultTheme,
  Theme,
  ThemeProvider,
  Stack,
  useNavigationContainerRef,
  useRootNavigationState,
} from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { type CatalogDemo, sectionTitle } from '../catalog/sections';
import { catalogDemos, routedDemoIds } from '../catalog/sections/index';
import { routes } from '../navigation/routes';
import { screenName } from '../navigation/screenName';
import { DemoLaunch } from '../../modules/demo-native';
import { DemoMode } from '../sdk/DemoMode';
import { Recording } from '../sdk/Recording';
import { SettingsProvider, useSettings } from '../settings/Settings';
import { type } from '../theme/type';

// The root of the app: its providers, and the root stack. expo-router makes a route of every
// file in this folder; the stack below gives each its header.

// Warnings the app expects, hidden so their banner does not cover the bottom of the screen in a
// debug build:
// - @gorhom/bottom-sheet passes dependency arrays to Reanimated's hooks, which Reanimated 4
//   warns about many times a second. The warning is the library's, not the app's.
// - Catalog rows show deprecated components on purpose: InputAccessoryView (INP-52) and
//   ImageBackground.
// - The tabs of SRF-07 start at their anchor, Home, and Back leaves their screen (backBehavior
//   none) on purpose, which expo-router warns about.
LogBox.ignoreLogs([
  '[Reanimated] Dependencies should only be used on the web',
  'InputAccessoryView is deprecated',
  'ImageBackground is deprecated',
  'sets the anchor "SRF-07-home", but its `backBehavior` is "none"',
]);

// A link that opens a screen directly puts home under it, so Back leads home, as the bare app's
// initialRouteName does.
export const unstable_settings = { anchor: 'index' };

export default function RootLayout() {
  // Once, before the first recording starts: the website's demo, when it started the app.
  const [demo] = useState(() => DemoMode.begin(DemoLaunch.token()));

  useEffect(() => {
    Recording.startAtLaunch();
  }, []);

  return (
    <GestureHandlerRootView style={styles.root}>
      <SafeAreaProvider>
        <KeyboardProvider>
          <SettingsProvider>
            <RootStack openShop={demo} />
          </SettingsProvider>
        </KeyboardProvider>
      </SafeAreaProvider>
    </GestureHandlerRootView>
  );
}

/** Names the screen in front for the recording, each time the navigation changes. */
function useScreenNames() {
  const navigation = useNavigationContainerRef();
  useEffect(() => {
    const name = () =>
      Recording.setScreenName(screenName(navigation.getRootState()));
    if (navigation.isReady()) {
      name();
    }
    return navigation.addListener('state', name);
  }, [navigation]);
}

function SettingsButton() {
  const { colors } = useSettings();
  return (
    <Pressable
      testID="SETTINGS-open"
      accessibilityRole="button"
      accessibilityLabel="Settings"
      hitSlop={12}
      onPress={routes.settings}
    >
      <Text style={[type.titleLarge, { color: colors.onSurface }]}>⚙︎</Text>
    </Pressable>
  );
}

const renderSettingsButton = () => <SettingsButton />;

/** Opens the shop over home once the navigation is ready, for the website's demo (`DemoMode`). */
function useOpenShop(open: boolean) {
  const ready = useRootNavigationState()?.key !== undefined;
  const opened = useRef(false);
  useEffect(() => {
    if (!open || !ready || opened.current) return;
    opened.current = true;
    routes.shop();
  }, [open, ready]);
}

/** How the root stack shows a row's screen, from its entry in catalogDemos. */
function demoOptions(id: string, demo: CatalogDemo | undefined) {
  return {
    title: demo?.title ?? id,
    presentation: demo?.presentation ?? 'card',
    headerShown: demo?.headerShown ?? true,
    // On iOS 26, a header with no background set is Expo Router's Liquid Glass bar, with the
    // screen under it. A list scrolls clear of it by itself; a screen that does not scroll, such as
    // NAV-13's tabs, would be covered. A demo keeps the opaque header of the bare app; a demo that
    // wants another, such as NAV-01's bar or NAV-02's large title, sets its own.
    headerTransparent: false,
  };
}

/** A route's parameter, as a string. */
function paramOf(params: object | undefined, name: string): string {
  const value = (params as Record<string, unknown> | undefined)?.[name];
  return typeof value === 'string' ? value : '';
}

function RootStack({ openShop }: { openShop: boolean }) {
  const { colors, isDark } = useSettings();
  useScreenNames();
  useOpenShop(openShop);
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
    <ThemeProvider value={theme}>
      <StatusBar style={isDark ? 'light' : 'dark'} />
      <Stack
        screenOptions={{
          headerRight: renderSettingsButton,
          headerTintColor: colors.onSurface,
          headerShadowVisible: false,
        }}
      >
        <Stack.Screen name="index" options={{ title: 'rrmobile' }} />
        <Stack.Screen name="catalog/index" options={{ title: 'Catalog' }} />
        <Stack.Screen
          name="catalog/[code]"
          options={({ route }) => ({
            title: sectionTitle(paramOf(route.params, 'code')),
          })}
        />
        <Stack.Screen
          name="demo/[id]"
          // Before the screen mounts, so a demo can open as a modal or a cover.
          options={({ route }) => {
            const id = paramOf(route.params, 'id');
            return demoOptions(id, catalogDemos[id]);
          }}
        />
        {/* The demos with a navigator inside: each is a folder, demo/<ID>, of its own. */}
        {routedDemoIds.map(id => (
          <Stack.Screen
            key={id}
            name={`demo/${id}`}
            options={demoOptions(id, catalogDemos[id])}
          />
        ))}
        <Stack.Screen
          name="shop"
          // The shop draws its own headers, in its own layouts.
          options={{ title: 'Shop', headerShown: false }}
        />
        <Stack.Screen
          name="settings"
          options={{
            presentation: 'formSheet',
            title: 'Settings',
            headerRight: undefined,
            sheetAllowedDetents: [0.75, 1],
          }}
        />
      </Stack>
    </ThemeProvider>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
  },
});
