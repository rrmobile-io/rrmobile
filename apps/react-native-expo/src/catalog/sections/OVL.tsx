import React from 'react';
import { BottomSheetModalProvider } from '@gorhom/bottom-sheet';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import { ovlDemos } from './ovl/demos';
import {
  Alerts,
  Dialogs,
  Menus,
  MenuState,
  ModalSheets,
  Popups,
  StandardSheet,
} from './ovl/rowsA';
import {
  ActionSheets,
  DatePickers,
  PresentationOptions,
  Snackbars,
  SystemOverlays,
  TimePickers,
  Wheels,
} from './ovl/rowsB';

// The OVL section of the catalog: everything drawn over the screen, and mostly outside its view
// tree. The provider lets OVL-06's BottomSheetModal draw over the whole section screen.

function OverlaysSection() {
  return (
    <BottomSheetModalProvider>
      <SectionPage testID="OVL">
        <Alerts />
        <Dialogs />
        <Popups />
        <Menus />
        <MenuState />
        <ModalSheets />
        <StandardSheet />
        <DatePickers />
        <TimePickers />
        <Wheels />
        <Snackbars />
        <SystemOverlays />
        <ActionSheets />
        <PresentationOptions />
      </SectionPage>
    </BottomSheetModalProvider>
  );
}

export const section: BuiltSection = {
  screen: OverlaysSection,
  rows: 14,
  demos: ovlDemos,
};
