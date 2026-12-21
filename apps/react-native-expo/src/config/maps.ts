import React from 'react';
import { AppleMaps, GoogleMaps } from 'expo-maps';

// Whether a Google Maps key is set for Android, as GOOGLE_MAPS_API_KEY in .env.local, which
// app.config.js hands to expo-maps as android.config.googleMaps.apiKey. Without one, Android's
// Google map stays blank, so the rows that show it put a "No map key" notice in its place. Set
// this to true after adding a key and building again. iOS shows Apple's map, which needs no key.
export const androidMapsKeyIsSet = false;

// expo-maps leaves testID out of its props, but its views hand it to the native view, as every
// view does. These are the same components, typed with a testID.
export const AppleMapView = AppleMaps.View as React.ForwardRefExoticComponent<
  Omit<AppleMaps.MapProps, 'ref'> & {
    testID?: string;
  } & React.RefAttributes<AppleMaps.MapView>
>;
export const GoogleMapView = GoogleMaps.View as React.ForwardRefExoticComponent<
  Omit<GoogleMaps.MapProps, 'ref'> & {
    testID?: string;
  } & React.RefAttributes<GoogleMaps.MapView>
>;

/**
 * The zoom that shows a span of longitude across the map. expo-maps takes a zoom, not a span;
 * on iOS it turns the zoom back into a span of 360 / 2^zoom degrees. Google's map counts its zoom
 * in tiles of 256 points, so on a phone it shows a little more around the same span.
 */
export function zoomForSpan(longitudeDelta: number) {
  return Math.log2(360 / longitudeDelta);
}
