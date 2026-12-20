import React, { useEffect } from 'react';
import { LogBox, StatusBar, StyleSheet } from 'react-native';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { KeyboardProvider } from 'react-native-keyboard-controller';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { RootNavigator } from './navigation/RootNavigator';
import { Recording } from './sdk/Recording';
import { SettingsProvider, useSettings } from './settings/Settings';

// Warnings the app expects, hidden so their banner does not cover the bottom of the screen in a
// debug build:
// - @gorhom/bottom-sheet passes dependency arrays to Reanimated's hooks, which Reanimated 4
//   warns about many times a second. The warning is the library's, not the app's.
// - Catalog rows show deprecated components on purpose: InputAccessoryView (INP-52) and
//   ImageBackground.
LogBox.ignoreLogs([
  '[Reanimated] Dependencies should only be used on the web',
  'InputAccessoryView is deprecated',
  'ImageBackground is deprecated',
]);

export default function App() {
  useEffect(() => {
    Recording.startAtLaunch();
  }, []);

  return (
    <GestureHandlerRootView style={styles.root}>
      <SafeAreaProvider>
        <KeyboardProvider>
          <SettingsProvider>
            <ThemedStatusBar />
            <RootNavigator />
          </SettingsProvider>
        </KeyboardProvider>
      </SafeAreaProvider>
    </GestureHandlerRootView>
  );
}

function ThemedStatusBar() {
  const { isDark } = useSettings();
  return <StatusBar barStyle={isDark ? 'light-content' : 'dark-content'} />;
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
  },
});
