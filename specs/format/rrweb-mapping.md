---
title: rrweb mapping
description: How the converter turns each wireframe-format event and each wireframe into rrweb events the rrweb player can replay.
status: draft
order: 4
---

# rrweb mapping

The converter reads wireframe-format events and writes rrweb events ([decision 0003](/architecture/decisions/0003-wireframe-format-and-converter)). Because the format already uses rrweb's envelope and numbers ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)), most events pass through. The converter rebuilds only the events that hold wireframes.

This page is a first draft. The converter is a TypeScript library, and its output plays in the unmodified rrweb player ([decision 0013](/architecture/decisions/0013-converter-typescript-library)).

## Events

| Event                                                 | What the converter does                                                                       |
| ----------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| [Meta](/format/events#meta)                           | Passes it on. `href` stays the screen name                                                    |
| [Full snapshot](/format/events#full-snapshot)         | Builds an HTML document from the root wireframe and writes it as rrweb's `node`               |
| [UI change](/format/events#ui-change)                 | Rewrites `adds`, `removes`, `texts` and `attributes` for the HTML nodes each wireframe became |
| [Touch interaction](/format/events#touch-interaction) | Translates `id`. Adds a `Click` after a tap. Drops `pointerId`                                |
| [Touch move](/format/events#touch-move)               | Translates each `id`. Keeps the first finger and drops the others                             |
| [Scroll](/format/events#scroll)                       | Translates `id`                                                                               |
| [Viewport resize](/format/events#viewport-resize)     | Passes it on                                                                                  |
| [Input](/format/events#input)                         | Translates `id` to the control. See [Inputs](#inputs)                                         |
| [Custom](/format/events#custom)                       | Passes it on                                                                                  |
| [Annotation](/format/events#annotation)               | Passes it on                                                                                  |
| [Plugin](/format/events#plugin)                       | Passes it on. A replay that knows `rrmobile/keyboard@1` can draw a keyboard-sized box         |

## IDs

1. One wireframe can become more than one HTML node: a text wireframe becomes an element and the text node inside it. The page itself adds nodes that no wireframe stands for, such as `<html>` and `<body>`.
2. The converter gives every HTML node an rrweb ID and remembers which element stands for which wireframe.
3. Every `id` in an event is translated to the ID of that element.
4. The same wireframe MUST get the same rrweb ID every time, so a recording can be converted in pieces. The converter works the ID out from the wireframe's `id` alone.
5. A node that no wireframe stands for, such as a text node, is numbered by the converter. The numbering starts again at every full snapshot, so a piece of a recording can be converted by itself when it starts at a full snapshot.

## Taps

1. rrweb's player shows a tap when it sees a `Click`. An SDK never emits one.
2. The converter adds a `Click` (interaction 2) directly after a `TouchEnd` when the same finger went down less than 500 milliseconds earlier and less than 10 points away.
3. The `Click` has the `id`, `x` and `y` of the `TouchEnd`.
4. rrweb shows one pointer. When several fingers are down, the converter keeps `pointerId` 0 and drops the rest.

## The page

1. The root wireframe becomes a page whose body has the root's `width` and `height` in CSS pixels. One point is one CSS pixel.
2. Every wireframe becomes one element with `position: absolute`, placed by its `x`, `y`, `width` and `height` inside its parent's element.
3. Children are written in order, so a later child is drawn over an earlier one.
4. The page carries one style sheet from the converter, which sets the defaults in [Style](/format/wireframes#style) and the look of placeholders and controls.
5. CSS places a child inside its parent's border. A wireframe's `x` and `y` are measured from the parent's corner, so the converter moves every child back by the width of its parent's border.
6. rrweb reads the scroll position of an element only from a full snapshot. When a UI change adds a view that is already scrolled, the converter adds a scroll event for it directly after the change.

## Wireframes

| Wireframe     | Element                                                         | Notes                                                                                                                     |
| ------------- | --------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| `root`        | `<body>`                                                        |                                                                                                                           |
| `view`        | `<div>`                                                         | With `scrollX` or `scrollY`: `overflow: hidden`, and the scroll position set the way rrweb sets it for a scrolled element |
| `text`        | `<div>` holding text nodes                                      | See [Text](#text). `masked` adds a class the style sheet can show                                                         |
| `input`       | `<input>`, `<textarea>` for `textarea`, `<select>` for `select` | See [Inputs](#inputs). `inputType` becomes the `type` attribute. `password` stays `password`                              |
| `checkbox`    | `<input type="checkbox">`                                       |                                                                                                                           |
| `radio`       | `<input type="radio">`                                          |                                                                                                                           |
| `switch`      | `<input type="checkbox">`                                       | Styled as a switch                                                                                                        |
| `slider`      | `<input type="range">`                                          | With `min` and `max`                                                                                                      |
| `progress`    | `<progress>`                                                    | No `value` attribute when the wireframe has none                                                                          |
| `image`       | `<img>` with `src`; a `<div>` when there is none                | `fit` becomes `object-fit`                                                                                                |
| `placeholder` | `<div>`                                                         | Drawn the way rrweb draws a blocked element, with the `label` inside                                                      |

## Inputs

1. An HTML input cannot hold children, and an input wireframe can. The wireframe becomes a `<div>` with the wireframe's position, size and box style. The `<div>` holds the control first, filling the box, and then the wireframe's children.
2. The control has the text style of the wireframe.
3. Input, focus and blur events go to the control. Touches go to the `<div>`.
4. An input of kind `number` is written as `type="text"`. A number input shows nothing for a value that is not a number, and a masked value is not one.
5. A `select` holds one option, the current value. When an input event changes the value, the converter writes the option again before the event.

## Text

1. A text with no `lineBreaks` wraps inside its box.
2. A text with `lineBreaks` does not wrap by itself. The converter breaks it at each offset and nowhere else. A space directly before a break is left out, so a centered line stays centered.
3. Each span becomes a `<span>` around its part of the text, with the span's style. Where spans overlap, the converter splits them so the elements nest properly.
4. A span with `link` is drawn as a link and does not lead anywhere.

## Style

| Style property               | CSS                                                            |
| ---------------------------- | -------------------------------------------------------------- |
| `backgroundColor`            | `background-color`                                             |
| `opacity`                    | `opacity`                                                      |
| `borderWidth`, `borderColor` | `border`, with `box-sizing: border-box`                        |
| `borderRadius`               | `border-radius`                                                |
| `clip`                       | `overflow: hidden`                                             |
| `backgroundGradient`         | `background-image` with `linear-gradient` or `radial-gradient` |
| `shadow`                     | `box-shadow`                                                   |
| `elevation`                  | A `box-shadow` the converter chooses for that height           |
| `transform`                  | `transform` and `transform-origin`                             |
| `color`                      | `color`                                                        |
| `fontSize`                   | `font-size` in pixels                                          |
| `fontWeight`                 | `font-weight`                                                  |
| `fontStyle`                  | `font-style`                                                   |
| `fontFamily`                 | `font-family`, followed by `sans-serif`                        |
| `textAlign`                  | `text-align`                                                   |
| `lineHeight`                 | `line-height` in pixels                                        |
| `textDecoration`             | `text-decoration`                                              |

## What the replay cannot match

- The player's fonts differ from the device's. Lines break where the device broke them, but a line can be a little wider or narrower than it was.
- A lazily created list scrolls in steps, because its scrolling arrives as new positions and not as scroll events.
- An image whose URL no longer works shows as broken.
