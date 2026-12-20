import React from 'react';
import { ColorValue, StyleSheet, Text, View } from 'react-native';
import { Image } from 'expo-image';
import { Tabs } from 'expo-router/js-tabs';
import { Ionicons } from '@expo/vector-icons';
import Svg, { Path } from 'react-native-svg';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, SampleRow } from '../../components/Element';
import { routes } from '../../../navigation/routes';
import { DemoButton } from './parts';

// Rows SRF-07 and SRF-08: badges, and icons from three sources. The badges on tabs are on a
// screen of SRF-07's own, src/app/demo/SRF-07-tabs: Expo Router's tabs are a layout, so
// BadgeTabsLayout is its _layout.tsx and each tab is one of its other files.

// A ring drawn by scripts in one color on a clear ground, at 24, 48 and 72 pixels.
const ring: number = require('./ring.png');

type IoniconName = React.ComponentProps<typeof Ionicons>['name'];

// MARK: SRF-07

/** An icon with a badge on its top end corner: a dot, or a count. */
function BadgedIcon({
  icon,
  count,
  testID,
  label,
}: {
  icon: IoniconName;
  count?: string;
  testID: string;
  label: string;
}) {
  const colors = useColors();
  return (
    <View accessible accessibilityLabel={label} style={styles.badged}>
      <Ionicons name={icon} size={28} color={colors.onSurface} />
      {count === undefined ? (
        <View
          testID={testID}
          style={[styles.dot, { backgroundColor: colors.accent }]}
        />
      ) : (
        <View
          testID={testID}
          style={[styles.count, { backgroundColor: colors.accent }]}
        >
          <Text style={[styles.countText, { color: colors.onAccent }]}>
            {count}
          </Text>
        </View>
      )}
    </View>
  );
}

function TabPage({ label }: { label: string }) {
  const colors = useColors();
  return (
    <View style={[styles.tabPage, { backgroundColor: colors.background }]}>
      <Text style={[type.titleMedium, { color: colors.onSurface }]}>
        {label}
      </Text>
    </View>
  );
}

/** The tab SRF-07-home. */
export const BadgeHomeTab = () => <TabPage label="Home" />;
/** The tab SRF-07-bag. */
export const BadgeBagTab = () => <TabPage label="Bag" />;
/** The tab SRF-07-profile. */
export const BadgeProfileTab = () => <TabPage label="Profile" />;

function tabIcon(name: IoniconName) {
  return ({ color, size }: { color: ColorValue; size: number }) => (
    <Ionicons name={name} size={size} color={color as string} />
  );
}

export function Badges() {
  const colors = useColors();
  return (
    <Element
      id="SRF-07"
      title="badge"
      note="React Native has no badge. Apps draw one with a View over an icon, and the tab bar draws the one on a tab. Expo Router's tab bars are routes, so the tab bar opens on a screen of its own."
    >
      <Caption>Drawn by the app: a dot, a number and 99+ over icons</Caption>
      <SampleRow style={styles.badgeRow}>
        <BadgedIcon
          icon="notifications-outline"
          testID="SRF-07-dot"
          label="Notifications, new"
        />
        <BadgedIcon
          icon="bag-outline"
          count="3"
          testID="SRF-07-number"
          label="Bag, 3 items"
        />
        <BadgedIcon
          icon="mail-outline"
          count="99+"
          testID="SRF-07-many"
          label="Messages, more than 99"
        />
      </SampleRow>
      <Caption>On their own</Caption>
      <SampleRow>
        <View
          testID="SRF-07-new"
          style={[
            styles.count,
            styles.alone,
            { backgroundColor: colors.accent },
          ]}
        >
          <Text style={[styles.countText, { color: colors.onAccent }]}>
            NEW
          </Text>
        </View>
        <View
          style={[
            styles.count,
            styles.alone,
            { backgroundColor: colors.primary },
          ]}
        >
          <Text style={[styles.countText, { color: colors.onPrimary }]}>
            12
          </Text>
        </View>
      </SampleRow>
      <Caption>On a tab: tabBarBadge, a number and a text</Caption>
      <DemoButton
        testID="SRF-07-tabs-open"
        label="Open the tab bar"
        onPress={() => routes.demo('SRF-07-tabs')}
      />
    </Element>
  );
}

/** The screen with the badges on tabs: the layout of src/app/demo/SRF-07-tabs. */
export function BadgeTabsLayout() {
  const colors = useColors();
  return (
    <View testID="SRF-07-tabs" collapsable={false} style={styles.tabsScreen}>
      <Tabs
        // Back leaves the screen, not the tab picked on it.
        backBehavior="none"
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
          name="SRF-07-home"
          options={{
            title: 'Home',
            tabBarIcon: tabIcon('home-outline'),
            tabBarButtonTestID: 'SRF-07-tab-home',
          }}
        />
        <Tabs.Screen
          name="SRF-07-bag"
          options={{
            title: 'Bag',
            tabBarIcon: tabIcon('bag-outline'),
            tabBarBadge: 2,
            tabBarButtonTestID: 'SRF-07-tab-bag',
          }}
        />
        <Tabs.Screen
          name="SRF-07-profile"
          options={{
            title: 'Profile',
            tabBarIcon: tabIcon('person-outline'),
            tabBarBadge: '!',
            tabBarButtonTestID: 'SRF-07-tab-profile',
          }}
        />
      </Tabs>
    </View>
  );
}

// MARK: SRF-08

/** A shopping bag in SVG, filled with the color it is given. */
function SvgBag({ size, color }: { size: number; color: string }) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24">
      <Path
        d="M5 8h14l-1.2 12.2a2 2 0 0 1-2 1.8H8.2a2 2 0 0 1-2-1.8L5 8z"
        fill={color}
      />
      <Path
        d="M9 8V6.5a3 3 0 0 1 6 0V8"
        stroke={color}
        strokeWidth={1.8}
        fill="none"
        strokeLinecap="round"
      />
    </Svg>
  );
}

export function Icons() {
  const colors = useColors();
  const sizes = [16, 24, 40, 64];
  return (
    <Element
      id="SRF-08"
      title="Icon"
      note="Three sources: an SVG drawn by react-native-svg, a glyph of an icon font, and a PNG. The small one-color PNG is the kind feature spec 005 records with its pixels on iOS and in Android Views; whether it reaches expo-image's view, SDWebImage on iOS and Glide on Android, is what this row checks."
    >
      <Caption>
        SVG, its fill set by a prop: the theme's ink, the accent, an error red
      </Caption>
      <SampleRow>
        <View testID="SRF-08-svg">
          <SvgBag size={32} color={colors.onSurface} />
        </View>
        <SvgBag size={32} color={colors.accent} />
        <SvgBag size={32} color={colors.error} />
      </SampleRow>
      <Caption>An icon font: Ionicons, colored by a prop</Caption>
      <SampleRow>
        <Ionicons
          testID="SRF-08-font"
          name="heart-outline"
          size={32}
          color={colors.onSurface}
        />
        <Ionicons name="heart" size={32} color={colors.accent} />
        <Ionicons name="star" size={32} color={colors.primary} />
      </SampleRow>
      <Caption>A one-color PNG, untinted, as it is drawn</Caption>
      <SampleRow>
        <Image
          testID="SRF-08-png"
          source={ring}
          style={styles.icon24}
          accessibilityLabel="A ring"
        />
        <View
          style={[styles.onInk, { backgroundColor: colors.surfaceVariant }]}
        >
          <Image source={ring} style={styles.icon24} />
        </View>
      </SampleRow>
      <Caption>
        The same PNG with tintColor: the theme's ink, the accent
      </Caption>
      <SampleRow>
        <Image
          testID="SRF-08-tinted"
          source={ring}
          tintColor={colors.onSurface}
          style={styles.icon24}
        />
        <Image
          testID="SRF-08-tinted-accent"
          source={ring}
          tintColor={colors.accent}
          style={styles.icon24}
        />
      </SampleRow>
      <Caption>Sizes: 16, 24, 40 and 64 points</Caption>
      <SampleRow>
        {sizes.map(size => (
          <SvgBag key={`svg-${size}`} size={size} color={colors.onSurface} />
        ))}
      </SampleRow>
      <SampleRow>
        {sizes.map(size => (
          <Image
            key={`png-${size}`}
            source={ring}
            tintColor={colors.onSurface}
            style={{ width: size, height: size }}
          />
        ))}
      </SampleRow>
    </Element>
  );
}

const styles = StyleSheet.create({
  badgeRow: {
    gap: 32,
    paddingTop: 8,
  },
  badged: {
    padding: 4,
  },
  dot: {
    position: 'absolute',
    top: 4,
    end: 4,
    width: 10,
    height: 10,
    borderRadius: 5,
  },
  count: {
    position: 'absolute',
    top: -2,
    start: 20,
    minWidth: 18,
    height: 18,
    paddingHorizontal: 5,
    borderRadius: 9,
    alignItems: 'center',
    justifyContent: 'center',
  },
  alone: {
    position: 'relative',
    top: 0,
    start: 0,
  },
  countText: {
    fontSize: 11,
    fontWeight: '700',
  },
  tabsScreen: {
    flex: 1,
  },
  tabPage: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  icon24: {
    width: 24,
    height: 24,
  },
  onInk: {
    padding: 8,
    borderRadius: radius.extraSmall,
  },
});
