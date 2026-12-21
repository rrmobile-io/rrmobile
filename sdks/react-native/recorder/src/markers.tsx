// The four privacy markers (specs/platforms/react-native.md, "Markers"). Each is a native view of
// the SDK's own around its children, which React Native never flattens away. Without the native
// module, as in Expo Go, each is a plain View that is not flattened either.

import React from 'react';
import { View, type ViewProps } from 'react-native';
import { hasNativeRecorder } from './native/module';
import NativeMarkerView from './native/RRMobileMarkerViewNativeComponent';

export type MarkerProps = ViewProps & { children?: React.ReactNode };

function marker(className: string, displayName: string) {
  function Marker(props: MarkerProps) {
    if (!hasNativeRecorder()) return <View collapsable={false} {...props} />;
    return <NativeMarkerView {...props} marker={className} />;
  }
  Marker.displayName = displayName;
  return Marker;
}

/** Records a placeholder in place of everything inside. */
export const RRBlock = marker('rr-block', 'RRBlock');
/** Records the inputs inside without their values or changes. */
export const RRIgnore = marker('rr-ignore', 'RRIgnore');
/** Masks the text inside. */
export const RRMask = marker('rr-mask', 'RRMask');
/** Records the text and the inputs inside unmasked. */
export const RRUnmask = marker('rr-unmask', 'RRUnmask');
