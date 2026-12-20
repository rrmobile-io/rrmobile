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

/** A built section: its screen and the number of its rows. */
export type BuiltSection = {
  screen: React.ComponentType;
  rows: number;
};

export function sectionTitle(code: string): string {
  return catalogSections.find(section => section.code === code)?.title ?? code;
}
