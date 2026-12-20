import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import { scrDemos } from './scr/demos';
import {
  Grids,
  ItemChanges,
  LongLists,
  NestedScroll,
  Pagers,
  PlainScrollViews,
  RowsInsideAList,
  StaggeredGrid,
} from './scr/rowsA';
import {
  BothWays,
  Carousel,
  InvertedList,
  OverscrollAndFling,
  PlainVirtualizedList,
  ProgrammaticScroll,
  PullToRefresh,
  RecycledCells,
  RowsOutsideTheWindow,
  ScrollEffects,
  ScrollIndicators,
  StickyHeaders,
  SwipeToDismiss,
} from './scr/rowsB';

// The SCR section of the catalog: lists, grids, pagers and everything that scrolls. Its parts live
// in scr/; the rows that need a whole screen open one of scr/demos.tsx.

function ListsSection() {
  return (
    <SectionPage testID="SCR">
      <LongLists />
      <ItemChanges />
      <RowsInsideAList />
      <Grids />
      <StaggeredGrid />
      <PlainScrollViews />
      <NestedScroll />
      <Pagers />
      <Carousel />
      <PullToRefresh />
      <SwipeToDismiss />
      <ScrollIndicators />
      <OverscrollAndFling />
      <ProgrammaticScroll />
      <BothWays />
      <ScrollEffects />
      <RecycledCells />
      <PlainVirtualizedList />
      <RowsOutsideTheWindow />
      <InvertedList />
      <StickyHeaders />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: ListsSection,
  rows: 21,
  demos: scrDemos,
};
