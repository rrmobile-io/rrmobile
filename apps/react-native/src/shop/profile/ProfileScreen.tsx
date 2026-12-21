import React, { useState } from 'react';
import {
  ActionSheetIOS,
  Alert,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Switch,
  Text,
  View,
} from 'react-native';
import { MenuView } from '@react-native-menu/menu';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useColors, useSettings } from '../../settings/Settings';
import { radius } from '../../theme/colors';
import { type } from '../../theme/type';
import {
  addressLines,
  customer,
  fullName,
  Order,
  pastOrders,
  stores,
} from '../data/shopAccount';
import { formatPrice, shopImage } from '../data/shopData';
import { useShop, useShopStore } from '../data/shopState';
import { ProductTag, ShopAvatar } from '../components/ProductViews';
import { Divider, IconName, PrimaryButton } from '../components/ShopComponents';
import { TabScreenProps, useShopFlow } from '../navigation';

/**
 * SHP-10: the profile.
 *
 * For a recorder: grouped rows full of personal details that must be masked, a picture of a
 * person, switches, a row that opens a native menu, and the system's confirmation (an action
 * sheet on iOS, an alert on Android).
 */
export function ProfileScreen({ navigation }: TabScreenProps<'Profile'>) {
  const colors = useColors();
  const settings = useSettings();
  const shop = useShop();
  const store = useShopStore();
  const flow = useShopFlow();
  const insets = useSafeAreaInsets();
  const [orderUpdates, setOrderUpdates] = useState(true);
  const [newArrivals, setNewArrivals] = useState(false);
  const [offersByEmail, setOffersByEmail] = useState(false);

  const orders: Order[] = shop.signedIn ? [...shop.orders, ...pastOrders] : [];

  const logOut = () => {
    store.setSignedIn(false);
    flow.leave();
  };

  // The system's confirmation (catalog row OVL-08).
  const confirmLogOut = () => {
    const title = 'Log out?';
    const message =
      'Your bag stays on this phone. You can log in again at any time.';
    if (Platform.OS === 'ios') {
      ActionSheetIOS.showActionSheetWithOptions(
        {
          title,
          message,
          options: ['Log out', 'Cancel'],
          destructiveButtonIndex: 0,
          cancelButtonIndex: 1,
          userInterfaceStyle: settings.isDark ? 'dark' : 'light',
        },
        index => {
          if (index === 0) {
            logOut();
          }
        },
      );
    } else {
      Alert.alert(title, message, [
        { text: 'Cancel', style: 'cancel' },
        { text: 'Log out', style: 'destructive', onPress: logOut },
      ]);
    }
  };

  const address = addressLines(customer.address).join('\n');

  return (
    <ScrollView
      testID="SHP-10-list"
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={[
        styles.content,
        { paddingBottom: 24 + insets.bottom },
      ]}
    >
      <Group>
        {shop.signedIn ? (
          <View testID="SHP-10-header" style={styles.header}>
            <View
              accessible
              accessibilityRole="image"
              accessibilityLabel="Profile picture"
            >
              <ShopAvatar uri={shopImage(customer.avatarSlot)} size={72} />
            </View>
            <View style={styles.headerText}>
              <Text style={[type.headlineSmall, { color: colors.onSurface }]}>
                {fullName(customer)}
              </Text>
              <Text
                style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}
              >
                {`Member since ${customer.memberSince}`}
              </Text>
            </View>
          </View>
        ) : (
          <View testID="SHP-10-guest" style={styles.header}>
            <View
              style={[
                styles.guestAvatar,
                { backgroundColor: colors.surfaceVariant },
              ]}
              importantForAccessibility="no-hide-descendants"
            >
              <Ionicons
                name="person-outline"
                size={30}
                color={colors.onSurfaceVariant}
              />
            </View>
            <View style={styles.headerText}>
              <Text style={[type.headlineSmall, { color: colors.onSurface }]}>
                Guest
              </Text>
              <Text
                style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}
              >
                Log in to see your orders and details.
              </Text>
            </View>
            <PrimaryButton
              testID="SHP-10-login"
              title="Log in"
              onPress={flow.leave}
              style={styles.loginButton}
            />
          </View>
        )}
      </Group>

      {shop.signedIn ? (
        <Group title="Personal details" testID="SHP-10-details">
          <Detail label="Full name" value={fullName(customer)} />
          <Detail label="Email" value={customer.email} />
          <Detail label="Phone" value={customer.address.phone} />
          <Detail label="Date of birth" value={customer.birthDate} />
          <Detail label="Address" value={address} />
          <Detail label="Password" value="Last changed 2 Sep 2026" last />
        </Group>
      ) : null}

      {orders.length > 0 ? (
        <Group title="Orders">
          {orders.map((order, index) => (
            <OrderRow
              key={order.number}
              order={order}
              last={index === orders.length - 1}
            />
          ))}
        </Group>
      ) : null}

      <Group>
        <Row
          testID="SHP-10-wishlist"
          icon="heart-outline"
          title="Wishlist"
          detail={
            shop.favorites.length === 1
              ? '1 saved item'
              : `${shop.favorites.length} saved items`
          }
          last
        />
      </Group>

      <Group
        title="Preferences"
        footer="The demo's text is English only. Arabic turns the layout right to left."
      >
        <SwitchRow
          testID="SHP-10-dark"
          icon="moon-outline"
          title="Dark theme"
          detail={
            settings.themeMode === 'system' ? 'Following the phone' : undefined
          }
          // On when the app is dark, whether the app or the phone chose it. A tap then fixes
          // the theme to dark or light.
          value={settings.isDark}
          onChange={on => settings.setThemeMode(on ? 'dark' : 'light')}
        />
        {/* A row that opens the system's menu (catalog row SEL-05). */}
        <MenuView
          testID="SHP-10-language"
          title="Language"
          actions={[
            {
              id: 'en',
              title: 'English',
              state: settings.rightToLeft ? 'off' : 'on',
            },
            {
              id: 'ar',
              title: 'العربية',
              state: settings.rightToLeft ? 'on' : 'off',
            },
          ]}
          onPressAction={({ nativeEvent }) =>
            settings.setRightToLeft(nativeEvent.event === 'ar')
          }
          themeVariant={settings.isDark ? 'dark' : 'light'}
          isAnchoredToRight
        >
          <View
            accessible
            accessibilityRole="button"
            accessibilityLabel={`Language, ${
              settings.rightToLeft ? 'العربية' : 'English'
            }`}
            style={styles.row}
          >
            <Ionicons name="globe-outline" size={22} color={colors.onSurface} />
            <Text
              style={[
                type.bodyLarge,
                styles.rowTitle,
                { color: colors.onSurface },
              ]}
            >
              Language
            </Text>
            <Text style={[type.bodyLarge, { color: colors.onSurfaceVariant }]}>
              {settings.rightToLeft ? 'العربية' : 'English'}
            </Text>
            <Ionicons
              name="chevron-expand"
              size={16}
              color={colors.onSurfaceVariant}
            />
          </View>
        </MenuView>
        <Divider style={styles.rowDivider} />
        <SwitchRow
          testID="SHP-10-notify-orders"
          icon="notifications-outline"
          title="Order updates"
          value={orderUpdates}
          onChange={setOrderUpdates}
        />
        <SwitchRow
          testID="SHP-10-notify-new"
          icon="notifications-outline"
          title="New arrivals"
          value={newArrivals}
          onChange={setNewArrivals}
        />
        <SwitchRow
          testID="SHP-10-notify-offers"
          icon="pricetag-outline"
          title="Offers by email"
          detail={customer.email}
          value={offersByEmail}
          onChange={setOffersByEmail}
          last
        />
      </Group>

      <Group>
        <Row
          testID="SHP-10-stores"
          icon="storefront-outline"
          title="Find a store"
          detail={`${stores.length} stores, opening hours, directions`}
          onPress={() => navigation.push('StoreLocator', { choosing: false })}
          last
        />
      </Group>

      {shop.signedIn ? (
        <Group>
          <Pressable
            testID="SHP-10-logout"
            accessibilityRole="button"
            onPress={confirmLogOut}
            style={({ pressed }) => [styles.logout, pressed && styles.pressed]}
          >
            <Ionicons name="log-out-outline" size={20} color={colors.error} />
            <Text style={[type.bodyLarge, { color: colors.error }]}>
              Log out
            </Text>
          </Pressable>
        </Group>
      ) : null}
    </ScrollView>
  );
}

/** A group of rows on a card, with a title above and a note below, as an inset grouped list. */
function Group({
  title,
  footer,
  testID,
  children,
}: {
  title?: string;
  footer?: string;
  testID?: string;
  children: React.ReactNode;
}) {
  const colors = useColors();
  return (
    <View testID={testID} style={styles.group}>
      {title ? (
        <Text
          accessibilityRole="header"
          style={[
            type.labelLarge,
            styles.groupTitle,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {title}
        </Text>
      ) : null}
      <View
        style={[styles.card, { backgroundColor: colors.surfaceContainerLow }]}
      >
        {children}
      </View>
      {footer ? (
        <Text
          style={[
            type.bodySmall,
            styles.groupFooter,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {footer}
        </Text>
      ) : null}
    </View>
  );
}

/** A personal detail: a small label over the value. Text only; nothing here can be edited. */
function Detail({
  label,
  value,
  last = false,
}: {
  label: string;
  value: string;
  last?: boolean;
}) {
  const colors = useColors();
  return (
    <>
      <View
        testID={`SHP-10-detail-${label.toLowerCase().replace(/ /g, '-')}`}
        accessible
        accessibilityLabel={`${label}, ${value}`}
        style={styles.detail}
      >
        <Text style={[type.labelSmall, { color: colors.onSurfaceVariant }]}>
          {label}
        </Text>
        <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
          {value}
        </Text>
      </View>
      {last ? null : <Divider style={styles.detailDivider} />}
    </>
  );
}

function OrderRow({ order, last }: { order: Order; last: boolean }) {
  const colors = useColors();
  const items = order.itemCount === 1 ? '1 item' : `${order.itemCount} items`;
  return (
    <>
      <View
        testID={`SHP-10-order-${order.number}`}
        accessible
        accessibilityLabel={`${order.number}, ${
          order.date
        }, ${items}, ${formatPrice(order.total)}, ${order.status}`}
        style={styles.row}
      >
        <Ionicons
          name="receipt-outline"
          size={22}
          color={colors.onSurfaceVariant}
        />
        <View style={styles.rowTitle}>
          <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
            {order.number}
          </Text>
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            {`${order.date} · ${items}`}
          </Text>
        </View>
        <View style={styles.orderEnd}>
          <Text
            style={[
              type.titleSmall,
              styles.tabular,
              { color: colors.onSurface },
            ]}
          >
            {formatPrice(order.total)}
          </Text>
          <ProductTag
            text={order.status}
            accent={order.status === 'Processing'}
          />
        </View>
      </View>
      {last ? null : <Divider style={styles.rowDivider} />}
    </>
  );
}

function Row({
  testID,
  icon,
  title,
  detail,
  onPress,
  last = false,
}: {
  testID: string;
  icon: IconName;
  title: string;
  detail?: string;
  onPress?: () => void;
  last?: boolean;
}) {
  const colors = useColors();
  return (
    <>
      <Pressable
        testID={testID}
        accessibilityRole={onPress ? 'button' : undefined}
        disabled={!onPress}
        onPress={onPress}
        style={({ pressed }) => [styles.row, pressed && styles.pressed]}
      >
        <Ionicons name={icon} size={22} color={colors.onSurface} />
        <View style={styles.rowTitle}>
          <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
            {title}
          </Text>
          {detail ? (
            <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
              {detail}
            </Text>
          ) : null}
        </View>
        {onPress ? (
          <Ionicons
            name="chevron-forward"
            size={18}
            color={colors.onSurfaceVariant}
          />
        ) : null}
      </Pressable>
      {last ? null : <Divider style={styles.rowDivider} />}
    </>
  );
}

function SwitchRow({
  testID,
  icon,
  title,
  detail,
  value,
  onChange,
  last = false,
}: {
  testID: string;
  icon: IconName;
  title: string;
  detail?: string;
  value: boolean;
  onChange: (value: boolean) => void;
  last?: boolean;
}) {
  const colors = useColors();
  return (
    <>
      <View style={styles.row}>
        <Ionicons name={icon} size={22} color={colors.onSurface} />
        <View style={styles.rowTitle}>
          <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
            {title}
          </Text>
          {detail ? (
            <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
              {detail}
            </Text>
          ) : null}
        </View>
        <Switch
          testID={testID}
          accessibilityLabel={title}
          value={value}
          onValueChange={onChange}
          // The app's primary is nearly white in the dark theme, so the switch uses the accent.
          trackColor={{ true: colors.accent, false: colors.surfaceVariant }}
        />
      </View>
      {last ? null : <Divider style={styles.rowDivider} />}
    </>
  );
}

const styles = StyleSheet.create({
  content: {
    padding: 16,
    gap: 20,
  },
  group: {
    gap: 6,
  },
  groupTitle: {
    paddingHorizontal: 16,
  },
  groupFooter: {
    paddingHorizontal: 16,
  },
  card: {
    borderRadius: radius.medium,
    borderCurve: 'continuous',
    overflow: 'hidden',
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    padding: 16,
  },
  headerText: {
    flex: 1,
    gap: 2,
  },
  guestAvatar: {
    width: 72,
    height: 72,
    borderRadius: 36,
    alignItems: 'center',
    justifyContent: 'center',
  },
  loginButton: {
    minHeight: 40,
    paddingHorizontal: 16,
  },
  detail: {
    gap: 2,
    paddingHorizontal: 16,
    paddingVertical: 10,
  },
  detailDivider: {
    marginStart: 16,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
    minHeight: 52,
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  rowTitle: {
    flex: 1,
    gap: 2,
  },
  rowDivider: {
    marginStart: 54,
  },
  orderEnd: {
    alignItems: 'flex-end',
    gap: 4,
  },
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  logout: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    minHeight: 52,
  },
  pressed: {
    opacity: 0.6,
  },
});
