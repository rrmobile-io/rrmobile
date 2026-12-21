import React, { createContext, useContext, useSyncExternalStore } from 'react';
import {
  ColorValue,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useNavigation } from 'expo-router';
import type { NativeStackNavigationProp } from 'expo-router';
import type { ParamListBase } from 'expo-router/react-navigation';
import { Ionicons } from '@expo/vector-icons';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { NumberedRow } from '../scr/kit';

type IoniconsIconName = React.ComponentProps<typeof Ionicons>['name'];

// Parts shared by the NAV demos: a value kept outside React that a header button and its screen
// both read, a button for the navigation bar, a way out of a cover, and the body of a screen.

/** The root stack's navigation, as a demo screen sees it. */
export type DemoNavigation = NativeStackNavigationProp<ParamListBase>;

export function useDemoNavigation(): DemoNavigation {
  return useNavigation<DemoNavigation>();
}

/**
 * A value kept outside React. A header is drawn by the navigator, outside the screen's own tree,
 * so a header button and the screen share what was tapped through one of these.
 */
export function createValue<T>(initial: T) {
  let value = initial;
  const listeners = new Set<() => void>();
  return {
    get: () => value,
    set(next: T) {
      value = next;
      listeners.forEach(listener => listener());
    },
    subscribe(listener: () => void) {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
  };
}

export type Value<T> = ReturnType<typeof createValue<T>>;

export function useValue<T>(value: Value<T>): T {
  return useSyncExternalStore(value.subscribe, value.get);
}

/** An icon button for a navigation bar or a bar of the app's own. */
export function BarButton({
  testID,
  icon,
  label,
  onPress,
  color,
}: {
  testID: string;
  icon: IoniconsIconName;
  label: string;
  onPress: () => void;
  color?: string;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      accessibilityLabel={label}
      hitSlop={8}
      onPress={onPress}
      style={({ pressed }) => [styles.barButton, pressed && styles.pressed]}
    >
      <Ionicons name={icon} size={22} color={color ?? colors.onSurface} />
    </Pressable>
  );
}

/** Closes the cover a demo is shown in. Each cover provides its ID and the root's goBack. */
const CoverContext = createContext<{ id: string; close: () => void } | null>(
  null,
);

/** Wraps the navigator inside a cover, so every screen in it can close the cover. */
export function Cover({
  id,
  children,
}: {
  id: string;
  children: React.ReactNode;
}) {
  const navigation = useDemoNavigation();
  return (
    <CoverContext.Provider value={{ id, close: () => navigation.goBack() }}>
      {children}
    </CoverContext.Provider>
  );
}

export function CloseCoverButton() {
  const colors = useColors();
  const cover = useContext(CoverContext);
  if (!cover) {
    return null;
  }
  return (
    <Pressable
      testID={`${cover.id}-close`}
      accessibilityRole="button"
      hitSlop={8}
      onPress={cover.close}
      style={styles.close}
    >
      <Text style={[type.labelLarge, { color: colors.onSurface }]}>Close</Text>
    </Pressable>
  );
}

/** For a header option: the cover's Close button. */
export const renderClose = () => <CloseCoverButton />;

/**
 * The level a screen of a demo's stack is at, from its params. 0 for the first screen: Expo
 * Router's layouts have no initialParams, so the first screen has no params. A number, also when
 * a link gave the params as text.
 */
export function levelOf(params: object | undefined): number {
  const level = (params as { level?: number | string } | undefined)?.level;
  return level === undefined ? 0 : Number(level);
}

/** An icon for a tab, for tabBarIcon or drawerIcon. */
export const tabIcon =
  (name: IoniconsIconName) =>
  ({ color, size }: { color: ColorValue; size: number }) =>
    <Ionicons name={name} color={color as string} size={size} />;

/** The body of a screen in a demo: a note, some parts, and rows to scroll. */
export function ScreenBody({
  testID,
  note,
  rows = 30,
  rowText = 'Row',
  children,
}: {
  testID: string;
  note?: string;
  rows?: number;
  rowText?: string;
  children?: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <ScrollView
      testID={testID}
      style={{ backgroundColor: colors.background }}
      contentInsetAdjustmentBehavior="automatic"
    >
      <View style={styles.top}>
        {note ? (
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            {note}
          </Text>
        ) : null}
        {children}
      </View>
      {Array.from({ length: rows }, (_, i) => (
        <NumberedRow key={i} number={i + 1} text={rowText} />
      ))}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  barButton: {
    paddingHorizontal: 6,
    paddingVertical: 4,
  },
  pressed: {
    opacity: 0.5,
  },
  close: {
    paddingHorizontal: 12,
  },
  top: {
    padding: 16,
    gap: 10,
    alignItems: 'flex-start',
  },
});
