import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  Cards,
  Dividers,
  GroupedRows,
  ListRows,
  ShapedBackgrounds,
} from './srf/Basics';
import { Badges, Icons } from './srf/Icons';
import { ScreenFrame } from './srf/Frame';
import {
  DimmedLayers,
  DisclosureGroups,
  EmptyStates,
  Materials,
} from './srf/Layers';

// The SRF section of the catalog: backgrounds, cards, rows, groups and the other things content
// sits in. The same IDs as apps/android and apps/ios.

function SurfacesSection() {
  return (
    <SectionPage testID="SRF">
      <ShapedBackgrounds />
      <Cards />
      <ListRows />
      <GroupedRows />
      <Dividers />
      <Badges />
      <Icons />
      <ScreenFrame />
      <DimmedLayers />
      <DisclosureGroups />
      <EmptyStates />
      <Materials />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: SurfacesSection,
  rows: 12,
  // Both screens have tabs, so they are folders of routes in src/app/demo/<demo ID>.
  demos: {
    'SRF-07-tabs': { title: 'Badges on tabs' },
    'SRF-10-frame': { title: 'Orders' },
  },
};
