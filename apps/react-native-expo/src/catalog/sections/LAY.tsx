import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  ColumnsAndRows,
  FlexBoxes,
  FlowRows,
  Spacers,
  Stacking,
} from './lay/Flex';
import { CircleLayout, MeasuredBox } from './lay/Measured';
import { Directions, Positions, Sizes, Visibility } from './lay/Modifiers';
import {
  CoreSafeAreaDemo,
  EdgeToEdgeDemo,
  KeyboardAvoidingDemo,
  WindowInsets,
} from './lay/Insets';
import {
  DisplayContents,
  FlattenedAway,
  NativeInsideWrappers,
  NotCollapsable,
  PropsThatKeep,
  WithNativeID,
} from './lay/Flattening';

// The LAY section of the catalog: flexbox, sizes, positions, insets and direction, then what
// Fabric does to the native tree (LAY-R01 to LAY-R06). The same IDs as apps/android and apps/ios.

function LayoutSection() {
  return (
    <SectionPage testID="LAY">
      <Stacking />
      <MeasuredBox />
      <ColumnsAndRows />
      <FlowRows />
      <FlexBoxes />
      <Spacers />
      <CircleLayout />
      <Sizes />
      <Positions />
      <Visibility />
      <WindowInsets />
      <Directions />
      <FlattenedAway />
      <NotCollapsable />
      <WithNativeID />
      <PropsThatKeep />
      <DisplayContents />
      <NativeInsideWrappers />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: LayoutSection,
  rows: 18,
  demos: {
    'LAY-13-edge': {
      title: 'Edge to edge',
      screen: EdgeToEdgeDemo,
      presentation: 'fullScreenModal',
      headerShown: false,
    },
    'LAY-13-core': {
      title: "React Native's SafeAreaView",
      screen: CoreSafeAreaDemo,
      presentation: 'fullScreenModal',
      headerShown: false,
    },
    'LAY-13-keyboard': {
      title: 'KeyboardAvoidingView',
      screen: KeyboardAvoidingDemo,
    },
  },
};
