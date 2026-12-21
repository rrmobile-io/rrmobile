import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import { Checkboxes, RadioButtons, Sliders, Switches } from './sel/controls';
import { Pickers, RangeSliders } from './sel/rangeAndPicker';

// Catalog section SEL: the controls that choose a value. Rows SEL-01 to SEL-05 mirror
// apps/android and apps/ios; SEL-51 mirrors the SwiftUI row.

function SelectionSection() {
  return (
    <SectionPage testID="SEL">
      <Checkboxes />
      <RadioButtons />
      <Switches />
      <Sliders />
      <RangeSliders />
      <Pickers />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: SelectionSection,
  rows: 6,
};
