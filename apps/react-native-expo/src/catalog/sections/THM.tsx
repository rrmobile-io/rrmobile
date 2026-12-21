import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  FontScale,
  LayoutDirection,
  LightAndDark,
  NativeTheme,
} from './thm/Theme';
import {
  DisplaySettings,
  Lifecycle,
  Locale,
  ScreenReader,
  WindowSize,
} from './thm/Conditions';
import {
  DevelopmentOverlays,
  PixelDensity,
  PlatformBranches,
} from './thm/PlatformRows';

// The THM section of the catalog: the theme and the conditions that change how everything
// renders. The rows for theme, text size and direction read and change the app's settings.

function ThemeSection() {
  return (
    <SectionPage testID="THM">
      <NativeTheme />
      <LightAndDark />
      <FontScale />
      <LayoutDirection />
      <WindowSize />
      <Lifecycle />
      <ScreenReader />
      <DisplaySettings />
      <Locale />
      <PlatformBranches />
      <PixelDensity />
      <DevelopmentOverlays />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: ThemeSection,
  rows: 12,
};
