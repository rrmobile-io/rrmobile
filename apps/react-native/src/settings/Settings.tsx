import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';
import {
  Appearance,
  DevSettings,
  I18nManager,
  useColorScheme,
} from 'react-native';
import { dark, light, Palette } from '../theme/colors';

// The conditions that change how every screen renders (catalog rows THM-02 to THM-04).
// The theme is kept in memory only, so each new process starts from the phone's own.

export type ThemeMode = 'system' | 'light' | 'dark';

type Settings = {
  themeMode: ThemeMode;
  setThemeMode: (mode: ThemeMode) => void;
  /** True when the layout runs right to left. */
  rightToLeft: boolean;
  /**
   * Turns right to left on or off. React Native lays out in the new direction only from its
   * next start, so the app reloads in a debug build. A release build asks to be opened again.
   */
  setRightToLeft: (on: boolean) => void;
  /** True when the direction was changed and the app has not started again since. */
  directionPending: boolean;
  colors: Palette;
  isDark: boolean;
};

const SettingsContext = createContext<Settings | null>(null);

export function SettingsProvider({ children }: { children: React.ReactNode }) {
  const [themeMode, setMode] = useState<ThemeMode>('system');
  const [directionPending, setDirectionPending] = useState(false);
  const scheme = useColorScheme();

  // Appearance.setColorScheme sets the scheme of the whole app, native views included, as
  // the theme setting of apps/android and apps/ios does.
  const setThemeMode = useCallback((mode: ThemeMode) => {
    setMode(mode);
    Appearance.setColorScheme(mode === 'system' ? 'unspecified' : mode);
  }, []);

  useEffect(() => {
    I18nManager.allowRTL(true);
  }, []);

  const setRightToLeft = useCallback((on: boolean) => {
    if (on === I18nManager.isRTL) {
      I18nManager.forceRTL(on);
      setDirectionPending(false);
      return;
    }
    I18nManager.forceRTL(on);
    if (__DEV__) {
      DevSettings.reload('Layout direction changed');
    } else {
      setDirectionPending(true);
    }
  }, []);

  const value = useMemo<Settings>(() => {
    const isDark = scheme === 'dark';
    return {
      themeMode,
      setThemeMode,
      rightToLeft: I18nManager.isRTL,
      setRightToLeft,
      directionPending,
      colors: isDark ? dark : light,
      isDark,
    };
  }, [scheme, themeMode, setThemeMode, setRightToLeft, directionPending]);

  return (
    <SettingsContext.Provider value={value}>
      {children}
    </SettingsContext.Provider>
  );
}

export function useSettings(): Settings {
  const settings = useContext(SettingsContext);
  if (!settings) {
    throw new Error('useSettings is used outside SettingsProvider');
  }
  return settings;
}

/** The colors of the theme in use. */
export function useColors(): Palette {
  return useSettings().colors;
}
