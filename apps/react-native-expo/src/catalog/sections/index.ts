import type { BuiltSection, CatalogDemo, SectionCode } from '../sections';
import { section as TXT } from './TXT';
import { section as INP } from './INP';
import { section as BTN } from './BTN';
import { section as SEL } from './SEL';
import { section as SRF } from './SRF';
import { section as LAY } from './LAY';
import { section as SCR } from './SCR';
import { section as NAV } from './NAV';
import { section as OVL } from './OVL';
import { section as PRG } from './PRG';
import { section as GFX } from './GFX';
import { section as ANI } from './ANI';
import { section as GES } from './GES';
import { section as PLC } from './PLC';
import { section as THM } from './THM';
import { section as SDK } from './SDK';

// Every section's module. A section that is not built yet exports null and shows "Not built yet".
// Each section lives in a file of its own, so batches can be built side by side.
const all: Record<SectionCode, BuiltSection | null> = {
  TXT,
  INP,
  BTN,
  SEL,
  SRF,
  LAY,
  SCR,
  NAV,
  OVL,
  PRG,
  GFX,
  ANI,
  GES,
  PLC,
  THM,
  SDK,
};

/** The sections that are built, each with its screen. */
export const builtSections: Partial<Record<SectionCode, BuiltSection>> =
  Object.fromEntries(
    Object.entries(all).filter(([, section]) => section !== null),
  );

/**
 * The screens that single catalog rows open, by the ID of the part that opens them, such as
 * "SCR-01-list". A row gets a screen of its own when it shows something that belongs to a whole
 * screen: a header of the navigation bar, a list of 1,000 rows, a tab bar.
 */
export const catalogDemos: Record<string, CatalogDemo> = Object.assign(
  {},
  ...Object.values(all).map(section => section?.demos ?? {}),
);

/**
 * The IDs of the demos with no screen of their own here: each has a navigator inside, and Expo
 * Router's navigators are layouts, so each is a folder of routes, src/app/demo/<demo ID>. The
 * root stack declares each of them, with the title and presentation of its entry above.
 */
export const routedDemoIds: string[] = Object.keys(catalogDemos).filter(
  id => !catalogDemos[id].screen,
);
