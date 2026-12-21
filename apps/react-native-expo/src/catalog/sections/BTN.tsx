import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  CommonButtons,
  FloatingButtons,
  IconButtons,
  IconToggleButtons,
  LargerTouchArea,
  SegmentedButtons,
} from './btn/buttons';
import {
  GestureHandlerButtons,
  HighlightTouchable,
  NativeFeedback,
  OpacityTouchables,
  PressableStyles,
  SystemButtons,
  WithoutFeedback,
} from './btn/touchables';

// Catalog section BTN: buttons as React Native apps build them. Rows BTN-01 to BTN-11 mirror
// apps/android and apps/ios; BTN-51 and BTN-52 mirror the SwiftUI rows; BTN-R01 to BTN-R05
// exist in React Native only.

function ButtonsSection() {
  return (
    <SectionPage testID="BTN">
      <CommonButtons />
      <IconButtons />
      <IconToggleButtons />
      <FloatingButtons />
      <SegmentedButtons />
      <LargerTouchArea />
      <PressableStyles />
      <SystemButtons />
      <OpacityTouchables />
      <HighlightTouchable />
      <WithoutFeedback />
      <NativeFeedback />
      <GestureHandlerButtons />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: ButtonsSection,
  rows: 13,
};
