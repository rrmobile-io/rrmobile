import type { ComponentType } from 'react';
import {
  processColor,
  type ColorValue,
  type ProcessedColorValue,
  type ViewProps,
} from 'react-native';
import { requireNativeModule, requireNativeView } from 'expo';
import React from 'react';

// The app's own native code for catalog rows PLC-01, PLC-09 and NAV-21: two views and a module
// written with the Expo Modules API, in Kotlin (android/) and Swift (ios/).

type NativeLabelProps = ViewProps & {
  text: string;
  textColor?: ProcessedColorValue | null;
  fontSize?: number;
};

type NativeCirclesProps = ViewProps & {
  colors: (ProcessedColorValue | null | undefined)[];
  onShift?: (event: { nativeEvent: { shift: number } }) => void;
};

const NativeLabel: ComponentType<NativeLabelProps> =
  requireNativeView('DemoNativeLabel');
const NativeCircles: ComponentType<NativeCirclesProps> =
  requireNativeView('DemoNativeCircles');

/** PLC-01: a TextView on Android and a UILabel on iOS, inside an Expo view. */
export function DemoNativeLabel({
  textColor,
  ...props
}: Omit<NativeLabelProps, 'textColor'> & { textColor?: ColorValue }) {
  return React.createElement(NativeLabel, {
    ...props,
    textColor: textColor === undefined ? undefined : processColor(textColor),
  });
}

/** PLC-01: an Expo view that draws five circles itself. A tap moves their colors along. */
export function DemoNativeCircles({
  colors,
  ...props
}: Omit<NativeCirclesProps, 'colors'> & { colors: readonly ColorValue[] }) {
  return React.createElement(NativeCircles, {
    ...props,
    colors: colors.map(color => processColor(color) as number | null),
  });
}

/** How a native screen was closed, and the taps it counted. */
export type ClosedScreen = { closedBy: string; taps: number };

type DemoNativeScreensModule = {
  /** NAV-21: a screen React Native does not own. */
  openSecondScreen(): Promise<ClosedScreen>;
  /** PLC-09: a native screen with a second React Native root inside it. */
  openEmbeddingScreen(): Promise<ClosedScreen>;
};

export const DemoNativeScreens =
  requireNativeModule<DemoNativeScreensModule>('DemoNativeScreens');
