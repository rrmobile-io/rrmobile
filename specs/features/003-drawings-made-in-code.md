---
title: Drawings made in code
description: What a view draws with code, such as a divider, the parts of a control or a chart, is recorded as paths and drawn in the replay.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# Drawings made in code

Toolkits and apps draw many things in code: dividers, the box and tick of a checkbox, the track of a slider, charts. rrmobile records such a drawing as paths, the way it records [vector drawings](/features/001-vector-drawings), so the replay draws it as the device did, without reading pixels.

## How it works

1. **The SDK runs the view's drawing code** and keeps the shapes it draws: rectangles, rounded rectangles, circles, ovals, arcs, lines and paths. Running it draws nothing on the screen and changes nothing in the app.
2. **Each shape keeps its look.** A filled shape keeps its color. An outlined one keeps its color, width, line caps and joins. Moves, turns, scales and clips are kept as groups.
3. **The drawing keeps its place.** It is in the view's box, in points. A drawing behind the view's children is drawn behind them in the replay, and one over them is drawn over them.
4. **The replay draws it as an SVG,** like a vector drawing.

A drawing that changes is sent again whole, and its changes follow `sampling.mutation`. An animated drawing is recorded as it is at each snapshot.

## Set it up

Nothing: it is on in every recording, and there is no option to turn it off.

## What a replay shows

- Dividers, the parts of controls, charts and other shapes drawn in code, in their colors.
- A view that only draws, and whose drawing has nothing that can be recorded, as a placeholder labelled `drawing`.

## Privacy

- A drawing inside a blocked view is not recorded. The replay shows the placeholder.
- Masking changes only text and input values, so a drawing inside a masked view is still recorded.

## Limits

- Bitmaps and text drawn in code are left out, and so is a shape in a fully transparent color.
- A drawing whose path data is longer than the option [`maxDrawingLength`](/api/options#images), 10,000 characters by default, is left out. A view with nothing else to show is then a placeholder labelled `drawing`.
- A shape filled or outlined with a gradient is drawn in the gradient's first color.
- Blend modes, color filters, shadows drawn in code and path effects, such as dashes, are left out. A dashed line is drawn whole.
- The transparency of a layer that the drawing code opens is applied to each color drawn in it.
- Drawing code that fails when the SDK runs it is skipped, and the view is recorded without its drawing. Recording goes on.
- A drawing is sent again in every snapshot that shows it.
- On Android, this covers Compose. Android Views are not part of it.
