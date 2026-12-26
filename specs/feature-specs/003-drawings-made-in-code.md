---
title: "003: Drawings made in code"
description: What a view draws with code, such as a divider, the box of a checkbox, the track of a slider or a chart, is recorded as paths and drawn in the replay.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# 003: Drawings made in code

The rules of [Drawings made in code](/features/003-drawings-made-in-code), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 003, rule 3".

## Purpose

Toolkits and apps draw many things in code: dividers, the box and tick of a checkbox, the track of a slider, charts. A replay shows none of them today. The toolkit's drawings are left out, and the app's are placeholders. [Decision 0017](/architecture/decisions/0017-drawings-made-in-code) lets SDKs record such a drawing as paths, the way [vector drawings](/feature-specs/001-vector-drawings) are recorded, so the replay draws it as the device did.

## Behavior

1. An SDK MUST record what a view draws with code as an image whose `vector` holds the drawing ([Drawings](/format/wireframes#drawings)). Rectangles, rounded rectangles, circles, ovals, arcs and lines are written as path data, and a path keeps its own.
2. A filled shape MUST be recorded with `fill`, and an outlined one with `stroke`, `strokeWidth`, `lineCap`, `lineJoin` and `miterLimit`, as the drawing code set them.
3. The moves, turns, scales and clips that the drawing code applies MUST be recorded as groups with `transform` and `clip`.
4. The drawing's own space is the view's box: `width` and `height` are the box's size in points, and its paths are in points.
5. A drawing that the view draws behind its children is its first child. A drawing that it draws over them is its last child. A view with no children that only draws is the image itself.
6. An SDK MUST NOT record a bitmap drawn in code, and MUST leave out text drawn in code. A shape in a fully transparent colour is left out.
7. A view with nothing else to show becomes a placeholder labelled `drawing` when its drawing has nothing recordable left, or when the drawing's path data is longer in all than the option [`maxDrawingLength`](/api/options#images), 10,000 characters by default. A view with other things to show is recorded without the drawing.
8. A drawing that changes is sent again whole in a [UI change](/format/events#ui-change), and follows `sampling.mutation` ([Options](/api/options#sampling)).
9. A drawing inside a blocked view is not recorded, like everything else inside it ([Privacy](/api/privacy#block)). Masking changes only text and input values, so a drawing inside a masked view is recorded.
10. Running the drawing code MUST NOT draw anything on the screen or change the app's state.

Each platform page says which drawing code its SDK runs and how. Android: [Images and placeholders](/platforms/android#images-and-placeholders).

## Format and API

- A drawing made in code is an [image](/format/wireframes#image) with [`vector`](/format/wireframes#drawings), the same as a vector drawing. The format gains nothing for it.
- The converter draws it as it draws a vector drawing ([Drawings](/format/rrweb-mapping#drawings)).
- The SDK API does not change. There is no option to turn this off.

## Errors and edge cases

- Drawing code that fails when the SDK runs it is skipped, and the view is recorded without its drawing. Recording goes on.
- A shape filled or outlined with a gradient is recorded with the gradient's first colour.
- A blend mode, a colour filter and a path effect, such as dashes, are left out. A dashed line is recorded whole.
- The transparency of a layer that the drawing code opens is applied to each colour drawn in it.
- An animated drawing is recorded as it is at each snapshot.

## Out of scope

- Bitmaps and text drawn in code.
- Gradients beyond their first colour, blend modes, colour filters, path effects and shadows drawn in code.
- Sending each drawing only once per recording.
- Android Views. v1 records them ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)), and their own feature spec covers them.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a canvas that fills a red rectangle and outlines a blue circle 2 points wide, the SDK emits an image whose `vector` has a path filled `#ff0000` and a path with `stroke` `#0000ff` and `strokeWidth` 2.
- [ ] Given a divider drawn as a line, the SDK emits an image in the divider's place whose drawing outlines that line.
- [ ] Given drawing code that moves, turns or clips what it draws, the drawing has a group with the matching `transform` or `clip`.
- [ ] Given a view with children that draws behind them, the drawing is the view's first child; given one that draws over them, it is the last child.
- [ ] Given drawing code that draws only a bitmap and a text, the SDK emits a placeholder labelled `drawing`.
- [ ] Given a drawing whose path data is longer than 10,000 characters, the SDK emits a placeholder labelled `drawing`.
- [ ] Given a drawing inside a blocked view, the SDK emits only the placeholder labelled `blocked`.
