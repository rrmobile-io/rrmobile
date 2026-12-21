import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  ComposedGestures,
  DragAndDrop,
  FocusKeysHover,
  HitTesting,
  Magnifier,
  SystemGestureAreas,
} from './ges/more';
import { SystemGesturesScreen } from './ges/SystemGestures';
import {
  Drags,
  Fingers,
  LongPressAndDoubleTap,
  SnappingDrag,
  Taps,
  TouchInput,
  Transformable,
} from './ges/touches';

// The GES section of the catalog: gestures and input. Nothing is left out.

function GesturesScreen() {
  return (
    <SectionPage testID="GES">
      <Taps />
      <LongPressAndDoubleTap />
      <TouchInput />
      <Drags />
      <SnappingDrag />
      <Transformable />
      <Fingers />
      <DragAndDrop />
      <FocusKeysHover />
      <Magnifier />
      <SystemGestureAreas />
      <ComposedGestures />
      <HitTesting />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: GesturesScreen,
  rows: 13,
  demos: {
    'GES-11-edges': {
      title: 'System gesture areas',
      screen: SystemGesturesScreen,
    },
  },
};
