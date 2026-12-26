---
title: "001: Vector drawings"
description: Icons and other pictures that an app describes as paths are recorded as those paths and drawn in the replay, also when they sit among the letters of a text.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# 001: Vector drawings

The rules of [Vector drawings](/features/001-vector-drawings), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 001, rule 3".

## Purpose

A replay shows an empty box wherever the app showed an icon, and apps show many icons. Most icons are vector drawings: paths with colors, which are structure and not pixels. [Decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths) lets SDKs record them, so a replay draws icons as the device did. Icons inside a sentence are included: today the sentence replays with the hidden stand-in text the toolkit keeps for the icon, and without the icon.

## Behavior

1. An SDK MUST record a vector drawing that its toolkit draws in an image as that image's [`vector`](/format/wireframes#drawings): its paths, their colors and outlines, and the groups that move, turn, scale or cut them.
2. An SDK MUST NOT record pixels for any image, except a small one-color picture on iOS and a small one-color vector drawable in Android Views ([feature 005](/feature-specs/005-small-one-color-pictures)). A picture that is not a vector drawing, such as a PNG or WebP file or a bitmap the app draws, stays an image with no `vector` and no `src`.
3. An SDK MUST record the color an icon is tinted with as the drawing's `tint`, when the toolkit draws every path in that one color.
4. An SDK MUST leave out `vector` when the drawing's path data is longer in all than the option [`maxDrawingLength`](/api/options#images), 10,000 characters by default. The image is then an empty box, as before.
5. An SDK SHOULD round the numbers in path data to two decimal places.
6. A drawing that the toolkit mirrors in a right-to-left layout MUST be recorded mirrored.
7. An animated drawing is recorded as it is at each snapshot. Its changes are UI changes and follow `sampling.mutation` ([Options](/api/options#sampling)).
8. When a toolkit places other views among the letters of a text, the SDK MUST record each one as an [inline box](/format/wireframes#inline-content) of the text, with the views inside it as the box's children. The text the toolkit keeps for the box, which the screen does not show, MUST NOT be recorded.
9. A drawing inside a blocked view is not recorded, like everything else inside it ([Privacy](/api/privacy#block)). Masking changes only text and input values, so a drawing inside a masked view is recorded.

Each platform page says how its SDK finds drawings and inline boxes. Android: [Images and placeholders](/platforms/android#images-and-placeholders) and [Boxes of one view](/platforms/android#boxes-of-one-view).

## Format and API

- [Image](/format/wireframes#image) gains `vector`, described in [Drawings](/format/wireframes#drawings).
- [Text](/format/wireframes#text) gains `inline`, described in [Inline content](/format/wireframes#inline-content).
- The converter draws a drawing as an SVG and an inline box as a box among the letters: [Drawings](/format/rrweb-mapping#drawings) and [Text](/format/rrweb-mapping#text).
- The SDK API does not change. There is no option to turn this off.

## Errors and edge cases

- A drawing whose paths the SDK cannot read, for example because a toolkit changed its private fields, is recorded as an image with no `vector`. Recording goes on.
- A path filled or outlined with a gradient is recorded with the gradient's first color.
- A color filter that is not a plain tint is left out, and the drawing keeps its own colors.
- An inline box that the device did not show, for example in a part of the text cut short by an ellipsis, is left out together with its character.
- When a developer's own `maskTextFn` changes the length of a text, its `inline` is left out with its `lineBreaks` and `spans`, and the views in its boxes are not recorded.

## Out of scope

- Pixels of any kind, in any encoding.
- Gradients inside a drawing, beyond their first color.
- Sending each drawing only once per recording. A drawing is sent again in every snapshot that shows it.
- Android Views and their `VectorDrawable`. v1 records Views ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)), and their own feature spec covers them.
- Emoji. They are recorded as text, and the replay draws them with the browser's fonts.
- Text drawn in an icon font, in Compose. It is recorded as text. In Android Views, UIKit, SwiftUI and React Native a text written only in the letters of an icon font is a drawing of their outlines: [Android Views](/feature-specs/007-android-views), rule 44, and [UIKit](/feature-specs/009-uikit), rule 34.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given an icon made from a vector drawing and tinted red, the SDK emits an image whose `vector` has the drawing's size and paths and the `tint` `#ff0000`.
- [ ] Given a drawing with several colors and no tint, each path keeps its own `fill` or `stroke`, and the drawing has no `tint`.
- [ ] Given a drawing with groups that turn, scale, move or cut their paths, each group has the matching `transform` or `clip`.
- [ ] Given a drawing that is mirrored in a right-to-left layout, the recorded drawing is mirrored.
- [ ] Given an image from a bitmap, the SDK emits an image with no `vector`.
- [ ] Given a drawing whose path data is longer than 10,000 characters, the SDK emits an image with no `vector`. With `maxDrawingLength` set to more than its length, the image has its `vector`; with `0`, no image has one.
- [ ] Given an icon inside a blocked view, the SDK emits only the placeholder.
- [ ] Given a sentence with an icon among its letters, `text` holds one U+FFFC character in place of the icon, and `inline` holds a box of the icon's size at that offset with the icon inside it.
- [ ] Given an image with `vector`, the converter emits an SVG with the drawing's `viewBox`, one `<path>` for each path, and the tint's color on every path.
- [ ] Given a text with an inline box, the converter draws the box among the letters, at the box's size, with its children inside it.
- [ ] On Android, an app shrunk with R8 records the same drawings as the same app unshrunk.
