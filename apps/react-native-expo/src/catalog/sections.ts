import type React from 'react';

// The catalog's sixteen sections, with the same codes and titles as apps/android and apps/ios.
// A section's screen is listed in sections/index.ts once it is built.

export type SectionCode =
  | 'TXT'
  | 'INP'
  | 'BTN'
  | 'SEL'
  | 'SRF'
  | 'LAY'
  | 'SCR'
  | 'NAV'
  | 'OVL'
  | 'PRG'
  | 'GFX'
  | 'ANI'
  | 'GES'
  | 'PLC'
  | 'THM'
  | 'SDK';

export type CatalogSection = {
  code: SectionCode;
  title: string;
};

export const catalogSections: CatalogSection[] = [
  { code: 'TXT', title: 'Text' },
  { code: 'INP', title: 'Text input' },
  { code: 'BTN', title: 'Buttons' },
  { code: 'SEL', title: 'Selection controls' },
  { code: 'SRF', title: 'Surfaces and containers' },
  { code: 'LAY', title: 'Layout' },
  { code: 'SCR', title: 'Lists and scrolling' },
  { code: 'NAV', title: 'Navigation and bars' },
  { code: 'OVL', title: 'Overlays' },
  { code: 'PRG', title: 'Progress and loading' },
  { code: 'GFX', title: 'Images and graphics' },
  { code: 'ANI', title: 'Animation' },
  { code: 'GES', title: 'Gestures and input' },
  { code: 'PLC', title: 'Content with no structure' },
  { code: 'THM', title: 'Theme and conditions' },
  { code: 'SDK', title: 'SDK controls' },
];

/** A screen that one catalog row opens, with the title of its navigation bar. */
export type CatalogDemo = {
  title: string;
  /**
   * The screen, shown by the route demo/[id]. None for a demo with a navigator inside: Expo
   * Router's navigators are layouts, so that demo is a folder of routes of its own,
   * src/app/demo/<demo ID>, and the root stack gives it the title and presentation set here.
   */
  screen?: React.ComponentType;
  /**
   * How the screen is shown: pushed ('card', the default), over the whole window
   * ('fullScreenModal'), as a sheet ('modal', 'formSheet'), over the screen below
   * ('transparentModal'), or inside the presenting screen ('containedModal' and
   * 'containedTransparentModal', which iOS draws as plain modals on other platforms).
   */
  presentation?:
    | 'card'
    | 'modal'
    | 'fullScreenModal'
    | 'formSheet'
    | 'transparentModal'
    | 'containedModal'
    | 'containedTransparentModal';
  /** False for a screen that draws its own bars, such as one with tabs or a drawer inside. */
  headerShown?: boolean;
};

/**
 * A built section: its screen, the number of its rows, and the screens its rows open, by the ID
 * of the part that opens them, such as "SCR-01-list".
 */
export type BuiltSection = {
  screen: React.ComponentType;
  rows: number;
  demos?: Record<string, CatalogDemo>;
};

export function sectionTitle(code: string): string {
  return catalogSections.find(section => section.code === code)?.title ?? code;
}
