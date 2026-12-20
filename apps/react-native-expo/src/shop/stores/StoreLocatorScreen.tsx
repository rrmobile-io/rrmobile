import React, { useLayoutEffect, useMemo, useRef, useState } from 'react';
import {
  Linking,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import BottomSheet, { BottomSheetFlatList } from '@gorhom/bottom-sheet';
import { Ionicons } from '@expo/vector-icons';
import { AppleMaps, type Coordinates, GoogleMaps } from 'expo-maps';
import Animated, { FadeIn, FadeOut } from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  androidMapsKeyIsSet,
  AppleMapView,
  GoogleMapView,
  zoomForSpan,
} from '../../config/maps';
import { useColors } from '../../settings/Settings';
import { type } from '../../theme/type';
import { Store, stores } from '../data/shopAccount';
import { useShopStore } from '../data/shopState';
import { PrimaryButton } from '../components/ShopComponents';
import { ShopSnackbar, useSnackbar } from '../components/Snackbar';
import { useLocalSearchParams, useNavigation } from 'expo-router';

const peekHeight = 240;

// How close the map comes when a store is selected: about 0.02 degrees across.
const storeZoom = zoomForSpan(0.02);

// Google's map hides its points of interest with a style; Apple's map takes a list.
const noPointsOfInterest = JSON.stringify([
  { featureType: 'poi', stylers: [{ visibility: 'off' }] },
]);

/** A region with every store in view. */
function allStoresRegion() {
  const latitudes = stores.map(store => store.latitude);
  const longitudes = stores.map(store => store.longitude);
  const minLat = Math.min(...latitudes);
  const maxLat = Math.max(...latitudes);
  const minLng = Math.min(...longitudes);
  const maxLng = Math.max(...longitudes);
  return {
    latitude: (minLat + maxLat) / 2,
    longitude: (minLng + maxLng) / 2,
    latitudeDelta: (maxLat - minLat) * 1.6 + 0.02,
    longitudeDelta: (maxLng - minLng) * 1.4 + 0.02,
  };
}

/**
 * Where to aim the camera so a point sits in the middle of the part of the map the sheet leaves
 * clear. Google's map is told about the sheet with contentPadding and aims at the point itself;
 * Apple's map in expo-maps takes no padding, so on iOS the camera aims a little below the point.
 */
function aimAboveSheet(
  latitude: number,
  longitude: number,
  zoom: number,
  mapWidth: number,
): Coordinates {
  if (Platform.OS !== 'ios') {
    return { latitude, longitude };
  }
  // The span of longitude fills the map's width; a degree of latitude is longer on the screen
  // by 1 / cos(latitude).
  const degreesPerPoint = 360 / 2 ** zoom / mapWidth;
  const shift =
    (peekHeight / 2) * degreesPerPoint * Math.cos((latitude * Math.PI) / 180);
  return { latitude: latitude - shift, longitude };
}

/**
 * SHP-11: the stores, on a map with a sheet that stays over it.
 *
 * For a recorder: the map draws itself and gives no structure, so it must become a placeholder
 * (catalog row PLC-03), and a sheet is on the screen the whole time, with the map still usable
 * behind it. The map is expo-maps: SwiftUI's Map on iOS, Google's map in Jetpack Compose on
 * Android. With `choosing`, the checkout asks for a pick-up store.
 */
export function StoreLocatorScreen() {
  const navigation = useNavigation();
  const colors = useColors();
  const store = useShopStore();
  const insets = useSafeAreaInsets();
  const choosing =
    useLocalSearchParams<{ choosing?: string }>().choosing === 'true';
  const appleMap = useRef<AppleMaps.MapView>(null);
  const googleMap = useRef<GoogleMaps.MapView>(null);
  const [selectedId, setSelectedId] = useState<string>();
  const snackbar = useSnackbar();
  // The map fills the screen's width.
  const { width } = useWindowDimensions();
  // Only the first camera counts: the map takes it as where to start.
  const [initialCamera] = useState(() => {
    const region = allStoresRegion();
    const zoom = zoomForSpan(region.longitudeDelta);
    return {
      coordinates: aimAboveSheet(
        region.latitude,
        region.longitude,
        zoom,
        width,
      ),
      zoom,
    };
  });
  const snapPoints = useMemo(
    () => [peekHeight + insets.bottom, '92%'],
    [insets.bottom],
  );
  // Android draws Google's map, which needs a key; without one, a notice stands in for it.
  const showsMap = Platform.OS === 'ios' || androidMapsKeyIsSet;

  useLayoutEffect(() => {
    navigation.setOptions({ title: choosing ? 'Choose a store' : 'Stores' });
  }, [navigation, choosing]);

  const select = (selected: Store) => {
    setSelectedId(selected.id);
    const coordinates = aimAboveSheet(
      selected.latitude,
      selected.longitude,
      storeZoom,
      width,
    );
    if (Platform.OS === 'ios') {
      appleMap.current?.setCameraPosition({ coordinates, zoom: storeZoom });
    } else {
      // The promise fails when a newer move cuts the animation short, which is fine.
      googleMap.current
        ?.setCameraPosition({ coordinates, zoom: storeZoom, duration: 600 })
        .catch(() => undefined);
    }
  };

  // A tap on a store's pin selects it, as a tap on its row does. On iOS, Apple's map reports a
  // tap on a pin from iOS 18 on.
  const markerTapped = (marker: { id?: string }) => {
    const tapped = stores.find(item => item.id === marker.id);
    if (tapped) {
      select(tapped);
    }
  };

  /** Hands the store to a maps app for directions. This leaves the app. */
  const directions = async (target: Store) => {
    const { latitude, longitude, name } = target;
    const url =
      Platform.OS === 'ios'
        ? `https://maps.apple.com/?daddr=${latitude},${longitude}&q=${encodeURIComponent(
            name,
          )}`
        : `geo:${latitude},${longitude}?q=${latitude},${longitude}(${encodeURIComponent(
            name,
          )})`;
    try {
      await Linking.openURL(url);
    } catch {
      snackbar.show({ message: 'No maps app on this phone.', seconds: 3 });
    }
  };

  const choose = (chosen: Store) => {
    store.setPickUpStore(chosen.id);
    navigation.goBack();
  };

  return (
    <View
      testID="SHP-11"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      {showsMap && Platform.OS === 'ios' ? (
        <AppleMapView
          ref={appleMap}
          testID="SHP-11-map"
          style={StyleSheet.absoluteFill}
          cameraPosition={initialCamera}
          properties={{ pointsOfInterest: { including: [] } }}
          markers={stores.map(item => ({
            id: item.id,
            coordinates: {
              latitude: item.latitude,
              longitude: item.longitude,
            },
            title: item.name,
            tintColor: item.openNow ? colors.accent : colors.outline,
          }))}
          onMarkerClick={markerTapped}
        />
      ) : showsMap ? (
        // Google's markers in expo-maps take no color, so every pin is Google's red.
        <GoogleMapView
          ref={googleMap}
          testID="SHP-11-map"
          style={StyleSheet.absoluteFill}
          cameraPosition={initialCamera}
          // Keeps the middle of the map clear of the sheet.
          contentPadding={{ bottom: peekHeight }}
          properties={{ mapStyleOptions: { json: noPointsOfInterest } }}
          markers={stores.map(item => ({
            id: item.id,
            coordinates: {
              latitude: item.latitude,
              longitude: item.longitude,
            },
            title: item.name,
          }))}
          onMarkerClick={markerTapped}
        />
      ) : (
        <View
          testID="SHP-11-no-map-key"
          style={[
            styles.noMap,
            {
              backgroundColor: colors.surfaceContainerHigh,
              paddingBottom: peekHeight,
            },
          ]}
        >
          <Ionicons
            name="map-outline"
            size={48}
            color={colors.onSurfaceVariant}
          />
          <Text
            style={[
              type.titleMedium,
              styles.noMapTitle,
              { color: colors.onSurface },
            ]}
          >
            No map key
          </Text>
          <Text
            style={[
              type.bodyMedium,
              styles.noMapText,
              { color: colors.onSurfaceVariant },
            ]}
          >
            This build has no Google Maps key, so the map is not shown. Put
            GOOGLE_MAPS_API_KEY in .env.local and build again to see it.
          </Text>
        </View>
      )}

      <View
        style={[
          styles.snackbarSlot,
          { bottom: peekHeight + insets.bottom + 8 },
        ]}
        pointerEvents="box-none"
      >
        <ShopSnackbar notice={snackbar.notice} onClear={snackbar.clear} />
      </View>

      {/* A sheet of the screen's own that cannot be closed, with the map usable behind it. */}
      <BottomSheet
        index={0}
        snapPoints={snapPoints}
        enableDynamicSizing={false}
        enablePanDownToClose={false}
        backgroundStyle={{ backgroundColor: colors.background }}
        handleIndicatorStyle={{ backgroundColor: colors.outline }}
      >
        <View testID="SHP-11-sheet" style={styles.sheetHeader}>
          <Text style={[type.titleLarge, { color: colors.onSurface }]}>
            {`${stores.length} stores near you`}
          </Text>
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            {`${stores.filter(item => item.openNow).length} open now`}
          </Text>
        </View>
        <BottomSheetFlatList
          testID="SHP-11-list"
          data={stores}
          keyExtractor={(item: Store) => item.id}
          extraData={selectedId}
          contentContainerStyle={{ paddingBottom: 16 + insets.bottom }}
          renderItem={({ item }: { item: Store }) => (
            <View>
              <StoreRow
                store={item}
                selected={item.id === selectedId}
                onSelect={() => select(item)}
                onDirections={() => directions(item)}
              />
              {choosing && item.id === selectedId ? (
                <Animated.View
                  entering={FadeIn.duration(200)}
                  exiting={FadeOut.duration(150)}
                  style={styles.choose}
                >
                  <PrimaryButton
                    testID={`SHP-11-choose-${item.id}`}
                    title={
                      item.openNow
                        ? `Pick up at ${item.name}`
                        : 'Closed today, choose another store'
                    }
                    disabled={!item.openNow}
                    onPress={() => choose(item)}
                  />
                </Animated.View>
              ) : null}
            </View>
          )}
        />
      </BottomSheet>
    </View>
  );
}

/** A store in the sheet. A tap selects it, which moves the map. */
function StoreRow({
  store,
  selected,
  onSelect,
  onDirections,
}: {
  store: Store;
  selected: boolean;
  onSelect: () => void;
  onDirections: () => void;
}) {
  const colors = useColors();
  return (
    <View
      style={[
        styles.row,
        selected && { backgroundColor: colors.secondaryContainer },
      ]}
    >
      <Pressable
        testID={`SHP-11-store-${store.id}`}
        accessibilityRole="button"
        accessibilityState={{ selected }}
        onPress={onSelect}
        style={styles.rowLink}
      >
        <Ionicons
          name="storefront-outline"
          size={22}
          color={colors.onSurfaceVariant}
          style={styles.rowIcon}
        />
        <View style={styles.rowText}>
          <Text
            style={[
              type.labelSmall,
              { color: store.openNow ? colors.onSurface : colors.error },
            ]}
          >
            {store.openNow
              ? `Open now · ${store.hours}`
              : `Closed · ${store.hours}`}
          </Text>
          <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
            {store.name}
          </Text>
          <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
            {`${store.street} · ${store.distance}`}
          </Text>
        </View>
      </Pressable>
      <Pressable
        testID={`SHP-11-directions-${store.id}`}
        accessibilityRole="button"
        accessibilityLabel={`Directions to ${store.name}`}
        onPress={onDirections}
        style={[
          styles.directions,
          { backgroundColor: colors.secondaryContainer },
        ]}
      >
        <Ionicons
          name="navigate-outline"
          size={20}
          color={colors.onSecondaryContainer}
        />
      </Pressable>
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  noMap: {
    ...StyleSheet.absoluteFill,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 32,
  },
  noMapTitle: {
    marginTop: 12,
  },
  noMapText: {
    marginTop: 4,
    textAlign: 'center',
  },
  snackbarSlot: {
    position: 'absolute',
    left: 0,
    right: 0,
  },
  sheetHeader: {
    gap: 2,
    paddingHorizontal: 16,
    paddingTop: 12,
    paddingBottom: 8,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingHorizontal: 16,
    paddingVertical: 10,
  },
  rowLink: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  rowIcon: {
    width: 28,
    textAlign: 'center',
  },
  rowText: {
    flex: 1,
    gap: 2,
  },
  directions: {
    width: 44,
    height: 44,
    borderRadius: 22,
    alignItems: 'center',
    justifyContent: 'center',
  },
  choose: {
    paddingHorizontal: 16,
    paddingVertical: 4,
  },
});
