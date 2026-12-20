import React from 'react';
import { View, ViewProps } from 'react-native';

// The privacy markers the React Native SDK will add: <RRBlock>, <RRIgnore>, <RRMask> and
// <RRUnmask>, each a native view that carries its marker for everything inside it. The SDK is not
// built yet, so each one is a plain View that is never flattened away, with the marker's rrweb
// class name as its nativeID. When the SDK exists, these four come from it, and only this file
// changes.

type MarkerProps = ViewProps & { children?: React.ReactNode };

function marker(className: string) {
  return function Marker({ children, ...props }: MarkerProps) {
    return (
      <View nativeID={className} collapsable={false} {...props}>
        {children}
      </View>
    );
  };
}

/** Records a placeholder in place of everything inside. */
export const RRBlock = marker('rr-block');
/** Records the inputs inside without their values or changes. */
export const RRIgnore = marker('rr-ignore');
/** Masks the text inside. */
export const RRMask = marker('rr-mask');
/** Records the text and the inputs inside unmasked. */
export const RRUnmask = marker('rr-unmask');
