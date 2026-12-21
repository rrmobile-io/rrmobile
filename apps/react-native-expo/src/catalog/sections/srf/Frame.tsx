import React, { useLayoutEffect, useState, useSyncExternalStore } from 'react';
import {
  ColorValue,
  FlatList,
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import { useNavigation } from 'expo-router';
import { Tabs } from 'expo-router/js-tabs';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Element, Readout } from '../../components/Element';
import { DemoButton } from './parts';
import { routes } from '../../../navigation/routes';

// Row SRF-10 and its screen: the frame most screens are built from. The root stack's native
// header with buttons of the screen's own, a bottom tab bar, content kept inside the safe
// area, and a floating button over the content. Expo Router's tabs are a layout, so the screen
// is a folder of routes, src/app/demo/SRF-10-frame: ScreenFrameLayout is its _layout.tsx and
// each tab is one of its other files.

export function ScreenFrame() {
  return (
    <Element
      id="SRF-10"
      title="The standard screen frame"
      note="A screen of its own: the native header with two buttons, a tab bar from Expo Router's bottom tabs, a list inside the safe area and a floating button."
    >
      <DemoButton
        testID="SRF-10-open"
        label="Open the screen"
        filled
        onPress={() => routes.demo('SRF-10-frame')}
      />
    </Element>
  );
}

type Order = { id: string; detail: string; total: string; returned?: boolean };

// The same made-up orders as the iOS app's SRF-10 screen.
const orders: Order[] = [
  { id: 'RR-10482', detail: '2 Nov 2026 · 2 items', total: '$214.00' },
  { id: 'RR-10377', detail: '18 Sep 2026 · 1 item', total: '$89.00' },
  {
    id: 'RR-10251',
    detail: '3 Jul 2026 · 1 item',
    total: '$129.00',
    returned: true,
  },
  { id: 'RR-10198', detail: '21 May 2026 · 3 items', total: '$310.00' },
  { id: 'RR-10102', detail: '9 Mar 2026 · 1 item', total: '$59.00' },
  {
    id: 'RR-10077',
    detail: '30 Jan 2026 · 2 items',
    total: '$148.00',
    returned: true,
  },
  { id: 'RR-10031', detail: '12 Dec 2025 · 4 items', total: '$402.00' },
  { id: 'RR-09954', detail: '4 Oct 2025 · 1 item', total: '$75.00' },
  {
    id: 'RR-09871',
    detail: '17 Aug 2025 · 2 items',
    total: '$166.00',
    returned: true,
  },
  { id: 'RR-09790', detail: '2 Jun 2025 · 1 item', total: '$99.00' },
];

/** The tab SRF-10-orders. */
export function FrameOrdersTab() {
  const colors = useColors();
  const [added, setAdded] = useState(0);
  return (
    <SafeAreaView
      edges={['left', 'right']}
      style={[styles.fill, { backgroundColor: colors.background }]}
    >
      <FlatList
        testID="SRF-10-list"
        data={orders}
        keyExtractor={order => order.id}
        ListHeaderComponent={
          <Readout testID="SRF-10-added">{`added with the floating button: ${added}`}</Readout>
        }
        contentContainerStyle={styles.listContent}
        renderItem={({ item }) => (
          <View
            style={[
              styles.orderRow,
              { borderBottomColor: colors.outlineVariant },
            ]}
          >
            <View style={styles.fill}>
              <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
                {item.id}
              </Text>
              <Text
                style={[type.bodySmall, { color: colors.onSurfaceVariant }]}
              >
                {item.returned ? `${item.detail} · returned` : item.detail}
              </Text>
            </View>
            <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
              {item.total}
            </Text>
          </View>
        )}
      />
      <Pressable
        testID="SRF-10-fab"
        accessibilityRole="button"
        accessibilityLabel="Add an order"
        onPress={() => setAdded(count => count + 1)}
        style={({ pressed }) => [
          styles.fab,
          { backgroundColor: colors.accent },
          pressed && styles.pressed,
        ]}
      >
        <Ionicons name="add" size={28} color={colors.onAccent} />
      </Pressable>
    </SafeAreaView>
  );
}

function PlainTab({ label }: { label: string }) {
  const colors = useColors();
  return (
    <SafeAreaView
      edges={['left', 'right']}
      style={[styles.center, { backgroundColor: colors.background }]}
    >
      <Text style={[type.titleMedium, { color: colors.onSurface }]}>
        {label}
      </Text>
    </SafeAreaView>
  );
}

/** The tab SRF-10-saved. */
export const FrameSavedTab = () => <PlainTab label="Saved" />;
/** The tab SRF-10-profile. */
export const FrameProfileTab = () => <PlainTab label="Profile" />;

// The header is drawn by the root stack, outside the screen's own tree, so its buttons report
// the last one tapped through this small store.
let lastHeaderButton = 'none';
const headerListeners = new Set<() => void>();

function tapHeaderButton(name: string) {
  lastHeaderButton = name;
  headerListeners.forEach(listener => listener());
}

function subscribeHeader(listener: () => void) {
  headerListeners.add(listener);
  return () => {
    headerListeners.delete(listener);
  };
}

function HeaderButtons() {
  const onPress = tapHeaderButton;
  const colors = useColors();
  return (
    <View style={styles.headerButtons}>
      <Pressable
        testID="SRF-10-search"
        accessibilityRole="button"
        accessibilityLabel="Search"
        hitSlop={8}
        onPress={() => onPress('search')}
      >
        <Ionicons name="search" size={22} color={colors.onSurface} />
      </Pressable>
      <Pressable
        testID="SRF-10-more"
        accessibilityRole="button"
        accessibilityLabel="More"
        hitSlop={8}
        onPress={() => onPress('more')}
      >
        <Ionicons
          name="ellipsis-horizontal"
          size={22}
          color={colors.onSurface}
        />
      </Pressable>
    </View>
  );
}

const renderHeaderButtons = () => <HeaderButtons />;

function tabIcon(name: React.ComponentProps<typeof Ionicons>['name']) {
  return ({ color, size }: { color: ColorValue; size: number }) => (
    <Ionicons name={name} size={size} color={color as string} />
  );
}

/** The screen SRF-10 opens: the layout of src/app/demo/SRF-10-frame. */
export function ScreenFrameLayout() {
  const colors = useColors();
  const navigation = useNavigation();
  const lastButton = useSyncExternalStore(
    subscribeHeader,
    () => lastHeaderButton,
  );

  // The header belongs to the root stack; the screen puts its own buttons in it.
  useLayoutEffect(() => {
    navigation.setOptions({
      headerRight: renderHeaderButtons,
    });
  }, [navigation]);

  return (
    <View testID="SRF-10-frame" style={styles.fill}>
      <View
        style={[styles.status, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Readout testID="SRF-10-header-result">{`header button: ${lastButton}`}</Readout>
      </View>
      <Tabs
        // The same as React Navigation's default, firstRoute: the anchor is the first tab.
        backBehavior="initialRoute"
        screenOptions={{
          headerShown: false,
          tabBarActiveTintColor: colors.onSurface,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: { backgroundColor: colors.surfaceContainerLow },
          tabBarBadgeStyle: {
            backgroundColor: colors.accent,
            color: colors.onAccent,
          },
        }}
      >
        <Tabs.Screen
          name="SRF-10-orders"
          options={{
            title: 'Orders',
            tabBarIcon: tabIcon('receipt-outline'),
            tabBarButtonTestID: 'SRF-10-tab-orders',
          }}
        />
        <Tabs.Screen
          name="SRF-10-saved"
          options={{
            title: 'Saved',
            tabBarIcon: tabIcon('heart-outline'),
            tabBarBadge: 3,
            tabBarButtonTestID: 'SRF-10-tab-saved',
          }}
        />
        <Tabs.Screen
          name="SRF-10-profile"
          options={{
            title: 'Profile',
            tabBarIcon: tabIcon('person-outline'),
            tabBarButtonTestID: 'SRF-10-tab-profile',
          }}
        />
      </Tabs>
    </View>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  center: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  status: {
    paddingHorizontal: 16,
    paddingVertical: 4,
  },
  listContent: {
    paddingHorizontal: 16,
    paddingBottom: 96,
  },
  orderRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingVertical: 12,
    borderBottomWidth: StyleSheet.hairlineWidth,
  },
  fab: {
    position: 'absolute',
    end: 20,
    bottom: 20,
    width: 56,
    height: 56,
    borderRadius: radius.medium,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 6,
    boxShadow: '0 4px 10px rgba(0, 0, 0, 0.25)',
  },
  pressed: {
    opacity: 0.85,
  },
  headerButtons: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 20,
  },
});
