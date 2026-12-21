import { Platform, TextStyle } from 'react-native';

// The app's text styles, the same scale as apps/ios. React Native scales every size by the
// phone's font size setting itself, so the sizes here are the ones at the default setting.

export type TextStyleName =
  | 'displayLarge'
  | 'displayMedium'
  | 'displaySmall'
  | 'headlineLarge'
  | 'headlineMedium'
  | 'headlineSmall'
  | 'titleLarge'
  | 'titleMedium'
  | 'titleSmall'
  | 'bodyLarge'
  | 'bodyMedium'
  | 'bodySmall'
  | 'labelLarge'
  | 'labelMedium'
  | 'labelSmall';

const scale: Record<
  TextStyleName,
  [size: number, weight: TextStyle['fontWeight'], tracking: number]
> = {
  displayLarge: [54, '900', -1.5],
  displayMedium: [44, '900', -1],
  displaySmall: [36, '800', -0.5],
  headlineLarge: [32, '800', -0.5],
  headlineMedium: [28, '700', 0],
  headlineSmall: [24, '700', 0],
  titleLarge: [22, '700', 0],
  titleMedium: [17, '600', 0],
  titleSmall: [15, '600', 0],
  bodyLarge: [17, '400', 0],
  bodyMedium: [15, '400', 0],
  bodySmall: [13, '400', 0],
  labelLarge: [15, '600', 0.3],
  labelMedium: [13, '500', 0],
  labelSmall: [11, '500', 0],
};

export const type = Object.fromEntries(
  Object.entries(scale).map(([name, [fontSize, fontWeight, letterSpacing]]) => [
    name,
    {
      fontSize,
      fontWeight,
      letterSpacing,
      lineHeight: Math.round(fontSize * 1.3),
    },
  ]),
) as Record<TextStyleName, TextStyle>;

export const monospace: TextStyle = {
  fontFamily: Platform.select({ ios: 'Menlo', default: 'monospace' }),
};
