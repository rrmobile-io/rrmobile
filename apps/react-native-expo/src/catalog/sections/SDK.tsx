import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  CustomEvents,
  ExportSession,
  LiveEventLog,
  MarkerOnOneView,
  NestedMarkers,
  SessionControl,
  StressTestRow,
} from './sdk/Controls';
import {
  BlockAndIgnore,
  Identifiers,
  MarkersWhereTreeChanges,
} from './sdk/MarkerRows';
import { StressTestDemo } from './sdk/Stress';

// The SDK section of the catalog: the controls of the SDK under test, the same rows as
// apps/android and apps/ios, then the markers and identifiers React Native adds.

function SDKSection() {
  return (
    <SectionPage testID="SDK">
      <SessionControl />
      <MarkerOnOneView />
      <NestedMarkers />
      <CustomEvents />
      <LiveEventLog />
      <ExportSession />
      <StressTestRow />
      <BlockAndIgnore />
      <Identifiers />
      <MarkersWhereTreeChanges />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: SDKSection,
  rows: 10,
  demos: {
    'SDK-07-stress': { title: 'Stress test', screen: StressTestDemo },
  },
};
