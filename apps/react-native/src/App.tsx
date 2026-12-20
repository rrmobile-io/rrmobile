import React, { useEffect } from 'react';
import { StatusBar } from 'react-native';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { RootNavigator } from './navigation/RootNavigator';
import { Recording } from './sdk/Recording';
import { SettingsProvider, useSettings } from './settings/Settings';

export default function App() {
  useEffect(() => {
    Recording.startAtLaunch();
  }, []);

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <SafeAreaProvider>
        <SettingsProvider>
          <ThemedStatusBar />
          <RootNavigator />
        </SettingsProvider>
      </SafeAreaProvider>
    </GestureHandlerRootView>
  );
}

function ThemedStatusBar() {
  const { isDark } = useSettings();
  return <StatusBar barStyle={isDark ? 'light-content' : 'dark-content'} />;
}
