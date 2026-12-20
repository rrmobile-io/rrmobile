import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import {
  LocalizedText,
  ManySpans,
  OddText,
  ScaledSizes,
  SelfUpdatingText,
  ViewInText,
} from './txt/moreText';
import {
  AutoSize,
  Decoration,
  FontsAndScripts,
  InheritedStyle,
  InlineContent,
  Links,
  Marquee,
  Overflow,
  Selectable,
  Spans,
  TypeScale,
} from './txt/styledText';

// Catalog section TXT: every way React Native shows text. Rows TXT-01 to TXT-12 mirror
// apps/android and apps/ios; TXT-51 to TXT-56 mirror the SwiftUI rows; TXT-R01 to TXT-R03
// exist in React Native only.

function TextSection() {
  return (
    <SectionPage testID="TXT">
      <TypeScale />
      <Overflow />
      <AutoSize />
      <Spans />
      <Links />
      <InlineContent />
      <Selectable />
      <Marquee />
      <FontsAndScripts />
      <InheritedStyle />
      <Decoration />
      <SelfUpdatingText />
      <ScaledSizes />
      <LocalizedText />
      <ManySpans />
      <ViewInText />
      <OddText />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: TextSection,
  rows: 17,
};
