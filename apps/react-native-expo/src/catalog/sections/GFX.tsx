import React from 'react';
import type { BuiltSection } from '../sections';
import { SectionPage } from '../components/Element';
import { Canvases, ShaderEffects, Timelines } from './gfx/drawing';
import {
  AnimatedVectors,
  Backdrops,
  ClippedImages,
  NetworkImages,
  ResourceImages,
  RuntimeImages,
  SensitiveImage,
} from './gfx/images';
import {
  Backgrounds,
  Borders,
  Colors,
  DrawModifiers,
  Shapes,
  SvgRow,
  TransformsAndLayers,
} from './gfx/styles';

// The GFX section of the catalog: pictures, drawing, and the styles that change how a view is
// drawn. Left out: GFX-13 (React Native has no surface view of its own; Skia in GFX-07, the
// video in PLC-05 and the camera in PLC-06 draw into one).

function GraphicsScreen() {
  return (
    <SectionPage testID="GFX">
      <ResourceImages />
      <ClippedImages />
      <NetworkImages />
      <SensitiveImage />
      <RuntimeImages />
      <AnimatedVectors />
      <Canvases />
      <DrawModifiers />
      <TransformsAndLayers />
      <Backgrounds />
      <Borders />
      <Shapes />
      <Timelines />
      <ShaderEffects />
      <Colors />
      <SvgRow />
      <Backdrops />
    </SectionPage>
  );
}

export const section: BuiltSection = {
  screen: GraphicsScreen,
  rows: 17,
};
