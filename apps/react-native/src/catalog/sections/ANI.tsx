import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  ContentChange,
  Crossfade,
  SizeChange,
  ValueChanges,
  Visibility,
} from './ani/changes';
import {
  DraggedCard,
  NativeDriver,
  OwnAnimations,
  ReducedMotion,
  RunningAnimations,
  SharedTransitions,
} from './ani/moving';
import { sharedPhotoDemos } from './ani/sharedPhotos';

// The ANI section of the catalog: animations. Left out: ANI-08 (React Native has nothing like
// deferred animations).

function AnimationScreen() {
  return (
    <SectionPage testID="ANI">
      <Visibility />
      <ContentChange />
      <Crossfade />
      <ValueChanges />
      <SizeChange />
      <RunningAnimations />
      <SharedTransitions />
      <DraggedCard />
      <ReducedMotion />
      <OwnAnimations />
      <NativeDriver />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: AnimationScreen,
  rows: 11,
  demos: sharedPhotoDemos,
};
