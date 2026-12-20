import type React from 'react';
import type { BuiltSection, SectionCode } from '../sections';

// The sections that are built, each with its screen. A section that is not listed here shows
// "Not built yet". Each batch adds its sections here.
export const builtSections: Partial<Record<SectionCode, BuiltSection>> = {};

// The screens that single catalog rows open, by the ID of the part that opens them, such as
// "SCR-01-list". A row gets a screen of its own when it shows something that belongs to a whole
// screen: a header of the navigation bar, a list of 1,000 rows, a tab bar.
export const catalogDemos: Record<string, { title: string; screen: React.ComponentType }> = {};
