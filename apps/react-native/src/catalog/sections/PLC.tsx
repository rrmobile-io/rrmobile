import React from 'react';
import type { BuiltSection } from '../sections';
import { Element, SectionPage } from '../components/Element';
import { CameraRow, ChartsRow, LottieRow, MapRow, VideoRow } from './plc/media';
import { BundledWebView, WebsiteRow, WebsiteScreen } from './plc/web';

// The PLC section of the catalog: content with no structure, which a recording shows as a
// placeholder. Left out: PLC-02 (a fragment or a view controller inside a React Native screen
// needs a native host component; PLC-01 covers native views inside React Native), PLC-51 (no
// library in the app opens a view another process draws; the share sheet is OVL-14), PLC-52 (no
// game or 3D library), PLC-53 (no drawing or PDF library; finger drawing is GES-03).

function UnstructuredScreen() {
  return (
    <SectionPage testID="PLC">
      <Element
        id="PLC-01"
        title="AndroidView"
        note="Waits for native code of the app's own: a Fabric component used from TypeScript through codegen, written twice, as a TextView and a View that overrides onDraw on Android, and as a UILabel and a UIView that overrides draw(_:) on iOS."
      />
      <BundledWebView />
      <MapRow />
      <VideoRow />
      <CameraRow />
      <LottieRow />
      <ChartsRow />
      <Element
        id="PLC-09"
        title="React Native inside a native screen"
        note="Waits for native code of the app's own: a native screen, written for each platform, with native views around a second React Native root."
      />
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
