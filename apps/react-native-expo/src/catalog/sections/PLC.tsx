import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import { CameraRow, ChartsRow, LottieRow, MapRow, VideoRow } from './plc/media';
import { EmbeddingRow, NativeViewsRow } from './plc/native';
import { BundledWebView, WebsiteRow, WebsiteScreen } from './plc/web';

// The PLC section of the catalog: content with no structure, which a recording shows as a
// placeholder. Left out: PLC-02 (a fragment or a view controller inside a React Native screen
// needs a native host component; PLC-01 covers native views inside React Native), PLC-51 (no
// library in the app opens a view another process draws; the share sheet is OVL-14), PLC-52 (no
// game or 3D library), PLC-53 (no drawing or PDF library; finger drawing is GES-03).

function UnstructuredScreen() {
  return (
    <SectionPage testID="PLC">
      <NativeViewsRow />
      <BundledWebView />
      <MapRow />
      <VideoRow />
      <CameraRow />
      <LottieRow />
      <ChartsRow />
      <EmbeddingRow />
      <WebsiteRow />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: UnstructuredScreen,
  rows: 9,
  demos: {
    'PLC-10-site': {
      title: 'example.com',
      screen: WebsiteScreen,
    },
  },
};
