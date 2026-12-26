---
title: Vector drawings
description: Icons and other pictures that an app describes as paths are recorded as those paths and drawn in the replay, also when they sit among the letters of a text.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# Vector drawings

Most icons are vector drawings: paths with colors. rrmobile records them as those paths, so a replay draws your icons as the device did, sharp at any size, without reading a single pixel. An icon that sits among the letters of a sentence is recorded too, in its place.

## How it works

1. **The SDK finds the drawing.** When the toolkit draws an image from a vector drawing, such as a Compose `ImageVector` or an SF Symbol that SwiftUI draws as a path, the SDK reads its paths.
2. **It records the paths with their look:** fill and outline colors, outline widths, and the groups that move, turn, scale or clip them. An icon tinted one color keeps that tint, and a drawing that is mirrored in a right-to-left layout is recorded mirrored.
3. **An icon inside a text becomes a box among the letters,** with the icon inside it. The hidden stand-in text that the toolkit keeps for the icon is left out.
4. **The replay draws each drawing as an SVG,** in the image's box.

An animated drawing is recorded as it is at each snapshot, and its changes follow `sampling.mutation`.

## Set it up

Nothing: it is on in every recording, and there is no option to turn it off.

## What a replay shows

- Icons and other vector pictures, in their colors and at their size.
- Icons inside a sentence, between the right letters.
- A picture that is not a vector drawing, such as a PNG or WebP file or a bitmap the app draws, as an empty image box. On iOS, a small picture in one color is the exception: [Small one-color pictures](/features/005-small-one-color-pictures).

## Privacy

- A drawing inside a blocked view is not recorded. The replay shows the placeholder.
- Masking changes only text and input values, so a drawing inside a masked view is still recorded.
- When your own `maskTextFn` changes the length of a text, the icons inside that text are left out.

## Limits

- A drawing whose path data is longer than the option [`maxDrawingLength`](/api/options#images), 10,000 characters by default, is left out, and the image is an empty box.
- A path filled or outlined with a gradient is drawn in the gradient's first color.
- A color filter other than a plain tint is left out, and the drawing keeps its own colors.
- A drawing the SDK cannot read, for example because a toolkit changed its private fields, is an empty image box. Recording goes on.
- An icon the device did not show, such as one in the part of a text cut off by an ellipsis, is left out.
- Emoji are recorded as text, and the replay draws them with the browser's fonts.
- An icon of an icon font, such as one of a vector icon library, is recorded as a drawing of its outline in Android Views, UIKit, SwiftUI and React Native, so it shows in a replay that does not have the font. In Compose it is still recorded as text.
- A drawing is sent again in every snapshot that shows it.
- On Android, this covers Compose. Android Views and their `VectorDrawable` are not part of it.
