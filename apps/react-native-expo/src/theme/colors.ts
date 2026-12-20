// The app's colors, the same palette as apps/android and apps/ios: ink for buttons and
// switches, so the accent stays rare. Each color has a light and a dark value.

export type Palette = {
  primary: string;
  onPrimary: string;
  primaryContainer: string;
  onPrimaryContainer: string;
  secondary: string;
  secondaryContainer: string;
  onSecondaryContainer: string;
  accent: string;
  onAccent: string;
  accentContainer: string;
  onAccentContainer: string;
  background: string;
  onSurface: string;
  surfaceVariant: string;
  onSurfaceVariant: string;
  inverseSurface: string;
  inverseOnSurface: string;
  accentOnInverse: string;
  error: string;
  onError: string;
  errorContainer: string;
  onErrorContainer: string;
  outline: string;
  outlineVariant: string;
  surfaceContainerLowest: string;
  surfaceContainerLow: string;
  surfaceContainer: string;
  surfaceContainerHigh: string;
  surfaceContainerHighest: string;
  scrim: string;
};

export const light: Palette = {
  primary: '#121212',
  onPrimary: '#FFFFFF',
  primaryContainer: '#E7E2DA',
  onPrimaryContainer: '#121212',
  secondary: '#5E5A55',
  secondaryContainer: '#ECE7DF',
  onSecondaryContainer: '#1E1C1A',
  accent: '#FF4B1F',
  onAccent: '#FFFFFF',
  accentContainer: '#FFE1D6',
  onAccentContainer: '#3A0F00',
  background: '#FAF7F2',
  onSurface: '#121212',
  surfaceVariant: '#ECE7DF',
  onSurfaceVariant: '#55504A',
  inverseSurface: '#2B2927',
  inverseOnSurface: '#F3EFE9',
  accentOnInverse: '#FF7A52',
  error: '#B3261E',
  onError: '#FFFFFF',
  errorContainer: '#F9DEDC',
  onErrorContainer: '#410E0B',
  outline: '#8A847C',
  outlineVariant: '#D6D0C7',
  surfaceContainerLowest: '#FFFFFF',
  surfaceContainerLow: '#F5F1EB',
  surfaceContainer: '#F0EBE4',
  surfaceContainerHigh: '#EAE5DD',
  surfaceContainerHighest: '#E4DED5',
  scrim: 'rgba(0, 0, 0, 0.32)',
};

export const dark: Palette = {
  primary: '#F3EEE7',
  onPrimary: '#1A1917',
  primaryContainer: '#34312D',
  onPrimaryContainer: '#F3EEE7',
  secondary: '#C9C3BA',
  secondaryContainer: '#3A3733',
  onSecondaryContainer: '#E9E3DA',
  accent: '#FF7A52',
  onAccent: '#3A0F00',
  accentContainer: '#7A2A10',
  onAccentContainer: '#FFE1D6',
  background: '#0F0E0D',
  onSurface: '#EDE8E1',
  surfaceVariant: '#3A3733',
  onSurfaceVariant: '#BEB8AF',
  inverseSurface: '#EDE8E1',
  inverseOnSurface: '#2B2927',
  accentOnInverse: '#FF4B1F',
  error: '#F2B8B5',
  onError: '#601410',
  errorContainer: '#8C1D18',
  onErrorContainer: '#F9DEDC',
  outline: '#8C867E',
  outlineVariant: '#44403B',
  surfaceContainerLowest: '#0A0908',
  surfaceContainerLow: '#171614',
  surfaceContainer: '#1C1A18',
  surfaceContainerHigh: '#262422',
  surfaceContainerHighest: '#312F2C',
  scrim: 'rgba(0, 0, 0, 0.5)',
};

export const radius = {
  extraSmall: 6,
  small: 10,
  medium: 16,
  large: 24,
  extraLarge: 32,
};
