import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import { barDemos } from './nav/bars';
import { drawerDemos } from './nav/drawers';
import {
  AdaptiveTabs,
  AndroidDrawer,
  BottomBar,
  DismissibleDrawer,
  FlexibleTopAppBars,
  ForeignScreen,
  JsStack,
  KeptScreens,
  ModalDrawer,
  OverflowingItems,
  PermanentDrawer,
  ScreenNavigation,
  ScrollableTabRows,
  ScrollBehaviors,
  StatusBars,
  TabBars,
  TabRows,
  TopAppBars,
  Transitions,
} from './nav/rows';
import { stackDemos } from './nav/stacks';
import { tabDemos } from './nav/tabs';

// The NAV section of the catalog: bars, tabs, drawers and the ways to move between screens. A
// demo that holds a navigator of its own is a folder of routes, src/app/demo/<demo ID>, whose
// layout is that navigator; the screen name is catalog/NAV/<demo ID> followed by the route the
// navigator shows.

function NavigationSection() {
  return (
    <SectionPage testID="NAV">
      <TopAppBars />
      <FlexibleTopAppBars />
      <ScrollBehaviors />
      <OverflowingItems />
      <BottomBar />
      <TabBars />
      <ModalDrawer />
      <DismissibleDrawer />
      <PermanentDrawer />
      <TabRows />
      <ScrollableTabRows />
      <AdaptiveTabs />
      <ScreenNavigation />
      <Transitions />
      <ForeignScreen />
      <JsStack />
      <KeptScreens />
      <StatusBars />
      <AndroidDrawer />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: NavigationSection,
  rows: 19,
  demos: { ...barDemos, ...tabDemos, ...drawerDemos, ...stackDemos },
};
