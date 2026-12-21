// The shop's six stores, the same made-up stores as apps/ios and apps/android, for the map of
// catalog row PLC-04.

export type Store = {
  id: string;
  name: string;
  street: string;
  hours: string;
  latitude: number;
  longitude: number;
};

export const stores: Store[] = [
  {
    id: 'harbour',
    name: 'Shop Harbour Street',
    street: '14 Harbour Street',
    hours: '10:00 to 20:00',
    latitude: 37.7955,
    longitude: -122.3937,
  },
  {
    id: 'mill',
    name: 'Shop Mill Lane',
    street: '3 Mill Lane',
    hours: '10:00 to 19:00',
    latitude: 37.788,
    longitude: -122.4075,
  },
  {
    id: 'station',
    name: 'Shop Station Square',
    street: '1 Station Square',
    hours: '09:00 to 21:00',
    latitude: 37.7765,
    longitude: -122.3942,
  },
  {
    id: 'riverside',
    name: 'Shop Riverside',
    street: '88 Riverside Walk',
    hours: '11:00 to 18:00',
    latitude: 37.7694,
    longitude: -122.4862,
  },
  {
    id: 'oldtown',
    name: 'Shop Old Town',
    street: '6 Chapel Yard',
    hours: '10:00 to 18:00',
    latitude: 37.8002,
    longitude: -122.4378,
  },
  {
    id: 'northpark',
    name: 'Shop North Park',
    street: '210 Park Avenue North',
    hours: '10:00 to 20:00',
    latitude: 37.8044,
    longitude: -122.466,
  },
];

/** The region that shows every store, with a margin around them. */
export function storesRegion() {
  const latitudes = stores.map(store => store.latitude);
  const longitudes = stores.map(store => store.longitude);
  const [minLat, maxLat] = [Math.min(...latitudes), Math.max(...latitudes)];
  const [minLng, maxLng] = [Math.min(...longitudes), Math.max(...longitudes)];
  return {
    latitude: (minLat + maxLat) / 2,
    longitude: (minLng + maxLng) / 2,
    latitudeDelta: (maxLat - minLat) * 1.6 + 0.02,
    longitudeDelta: (maxLng - minLng) * 1.6 + 0.02,
  };
}
