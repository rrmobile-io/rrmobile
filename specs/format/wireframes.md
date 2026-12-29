---
title: Wireframes
description: Every wireframe type an rrmobile SDK records, with its properties, units, coordinates and style.
status: draft
order: 2
---

# Wireframes

A wireframe is the recorded description of one piece of UI: what kind it is, where it sits and how it looks. Wireframes form a tree. The tree appears whole in a [full snapshot](/format/events#full-snapshot) and in pieces in a [UI change](/format/events#ui-change).

```json
{
  "id": 14,
  "type": "view",
  "x": 16,
  "y": 96,
  "width": 379,
  "height": 56,
  "identifier": "pay_button",
  "style": { "backgroundColor": "#6750a4", "borderRadius": 28 },
  "children": [
    {
      "id": 15,
      "type": "text",
      "x": 150,
      "y": 18,
      "width": 79,
      "height": 20,
      "text": "Pay now",
      "style": { "color": "#ffffff", "fontSize": 14, "fontWeight": 500 }
    }
  ]
}
```

## Units

1. Every position and size is in points: the unit a platform uses to lay out UI independently of the screen's pixel density. That is dp on Android, pt on iOS and logical pixels in Flutter.
2. A font size is in points after the user's font scale has been applied. It is the size the text is drawn at.
3. A number MAY have a fraction. An SDK SHOULD round to one decimal place.
4. A color is a string: `#rrggbb`, or `#rrggbbaa` when it is partly transparent. Lower case.

## Coordinates

1. `x` and `y` are the top left corner of the wireframe, measured from the top left corner of its parent.
2. Coordinates always grow to the right and down, in every layout direction. An SDK records where a view was drawn, so a right-to-left layout needs no special handling.
3. `width` and `height` are the size the view was laid out at. A view that is rotated or scaled keeps that position and size and has a [`transform`](#rotation-and-scale).
4. Inside a [scrolling wireframe](#scrolling), `x` and `y` are measured from the top left corner of the content, not of the visible part. A lazily created list is the exception; see [Scrolling](#scrolling).

## Common properties

Every wireframe has these.

| Property          | Type   | Required | Meaning                                                                         |
| ----------------- | ------ | -------- | ------------------------------------------------------------------------------- |
| `id`              | number | yes      | Identifies the wireframe. A whole number of 1 or more                           |
| `type`            | string | yes      | One of the [types](#types) below                                                |
| `x`, `y`          | number | yes      | Position. Left out on the root, which is always at 0, 0                         |
| `width`, `height` | number | yes      | Size                                                                            |
| `identifier`      | string | no       | The view's [identifier](/api/privacy#selectors), when the developer gave it one |
| `style`           | object | no       | How it looks. See [Style](#style)                                               |
| `disabled`        | `true` | no       | The view does not react to the user. Left out when it does                      |

### IDs

1. An SDK gives every wireframe an `id` when it first records the view.
2. A view keeps its `id` for as long as it exists, across UI changes and full snapshots.
3. An `id` MUST NOT be given to a second view in the same recording.
4. IDs mean nothing outside their recording.

### Children and draw order

1. Only `root`, `view` and `input` wireframes and the [controls](#controls) have `children`. The property is left out when there are none. A text holds other wireframes only in its [inline boxes](#inline-content).
2. Children are listed from back to front. A later child is drawn over an earlier one.
3. A child MAY reach outside its parent. It is cut off only when the parent has `clip` set or scrolls.

### What is recorded

1. An SDK records the views that are laid out and drawn, including views inside a scrolling wireframe that are scrolled out of sight. A lazily created list has only the items it has created.
2. A view that takes no space, or that is fully transparent, SHOULD be left out together with everything inside it.
3. A view that draws nothing itself, clips nothing, does not scroll and has no identifier MAY be left out. Its children take its place in the view around it, in the same order. Positions are adjusted so nothing moves.

## Types

| Type                          | What it is                                   | Converts to                         |
| ----------------------------- | -------------------------------------------- | ----------------------------------- |
| [`root`](#root)               | The app's window area. The top of the tree   | The page                            |
| [`view`](#view)               | A container or a shape                       | `<div>`                             |
| [`text`](#text)               | A piece of text                              | `<div>` with text                   |
| [`input`](#input)             | A text input or a picker                     | `<input>`, `<textarea>`, `<select>` |
| [`checkbox`](#controls)       | A checkbox                                   | `<input type="checkbox">`           |
| [`radio`](#controls)          | A radio button                               | `<input type="radio">`              |
| [`switch`](#controls)         | An on/off switch                             | `<input type="checkbox">`           |
| [`slider`](#controls)         | A slider                                     | `<input type="range">`              |
| [`progress`](#controls)       | A progress indicator                         | `<progress>`                        |
| [`image`](#image)             | An image                                     | `<img>`                             |
| [`web`](#web)                 | A web view whose page is recorded            | `<iframe>`                          |
| [`placeholder`](#placeholder) | Content with no structure, or a blocked view | A labelled box                      |

The last column is a summary. [rrweb mapping](/format/rrweb-mapping) has the rules.

### root

The area the app can draw in. There is exactly one, at the top of every full snapshot.

1. Its `width` and `height` equal those of the meta event before it.
2. Its children are the app's windows, from back to front: first the main content, then every dialog, sheet, menu and popup that is open. Each is a `view`.
3. System UI that the app does not draw, such as the status bar and the keyboard, is not recorded.

### view

A rectangle that can have a background, a border, rounded corners and children. Layout containers, cards, buttons and dividers are all views.

#### Scrolling

A view that scrolls is recorded in one of two ways, depending on how the toolkit builds it.

**A view whose content is laid out whole**, such as a scrolling column, has two more properties.

| Property                        | Type   | Meaning                                                                                                      |
| ------------------------------- | ------ | ------------------------------------------------------------------------------------------------------------ |
| `scrollX`, `scrollY`            | number | How far the content has moved left and up from its start                                                     |
| `contentWidth`, `contentHeight` | number | How far the content reaches from its start, the empty room the platform keeps at its ends included. Optional |

1. A view is a scrolling wireframe when it has `scrollX` or `scrollY`. A missing one of the two is 0.
2. A scrolling wireframe always cuts its children off at its edges.
3. Its children are positioned in the content, as [Coordinates](#coordinates) says. Scrolling changes `scrollX` and `scrollY` and does not change the children.
4. After the snapshot, scrolling is reported with [scroll events](/format/events#scroll), not with UI changes.
5. `contentWidth` and `contentHeight` let the replay scroll as far as the device did, past the last child into the room the platform keeps after it, such as the space under a list for the home indicator. A missing one reaches as far as the children do. An SDK SHOULD record both when its platform says the size of the content. When the size changes, the wireframe is sent again in a [UI change](/format/events#ui-change).

**A list that creates its items only when they come into view**, such as a lazy column, a lazy grid or a pager, is recorded as an ordinary view.

6. It has no `scrollX` and no `scrollY`, and it has `clip` set.
7. Its items are positioned where they are drawn, measured from the top left corner of the list.
8. Scrolling is reported with [UI changes](/format/events#ui-change): items that move get a new `x` or `y`, items that come into view are added, and items that leave are removed. No scroll event is emitted for it.

> **This part is expected to change.** Recording a lazy list by new positions costs more data and replays in steps. It is the v1 rule because a lazy list does not tell an SDK how far its content has moved. Moving lazy lists to scroll events, like every other scrolling view, is planned work.

### text

| Property          | Type                 | Required | Meaning                                                                                                                      |
| ----------------- | -------------------- | -------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `text`            | string               | yes      | The text shown. The masked text when `masked` is set                                                                         |
| `masked`          | `true`               | no       | The text was masked. Left out when it was not                                                                                |
| `lineBreaks`      | list of numbers      | no       | Where each line after the first begins. Empty for a text on one line                                                         |
| `spans`           | list of spans        | no       | Parts of the text that look different from the rest                                                                          |
| `inline`          | list of inline boxes | no       | Boxes among the letters that hold other wireframes, such as an icon in a sentence                                            |
| `shiftGrowsLines` | `true`               | no       | A line that holds letters with `baselineShift` was made taller by the shift. Left out when the shift keeps the line's height |

1. `width` and `height` are the box the text was laid out in.
2. Text that the device cut short, for example with an ellipsis, SHOULD be recorded as it was shown: `text` holds the letters the screen showed, the ellipsis among them, and every offset is an offset into that text. A text that is cut at the edge of its box, with no ellipsis, keeps its letters and has [`clip`](#for-every-wireframe) set.
3. The wireframe's `style` is the style of the whole text. A span changes it for part of the text.

#### Offsets

`lineBreaks` and spans point into `text` with offsets. An offset counts UTF-16 code units from the start of `text`, beginning at 0. This is how Kotlin, Dart and JavaScript already index a string.

#### Line breaks

1. `lineBreaks` holds the offset of the first character of every line after the first, in order.
2. A text that the device showed on one line has an empty list. The list says that the SDK read the lines, so the replay keeps the text on one line whatever the height of its box.
3. A text with no `lineBreaks` is a text whose lines the SDK did not read. The replay [breaks its lines itself](/format/rrweb-mapping#text).
4. An SDK SHOULD record `lineBreaks` for every text whose lines it can read, so the replay breaks lines where the device did and nowhere else.
5. A line break that is already in `text` as a newline character is listed as well.

#### Spans

A span gives part of the text its own look.

| Property | Type   | Required | Meaning                                                                               |
| -------- | ------ | -------- | ------------------------------------------------------------------------------------- |
| `start`  | number | yes      | Offset of the first character of the span                                             |
| `end`    | number | yes      | Offset just after the last character of the span                                      |
| `style`  | object | no       | The [text style](#for-text-and-inputs) properties that differ, plus `backgroundColor` |
| `link`   | `true` | no       | This part of the text is a link. Its address is not recorded                          |

1. Spans are listed in order of `start`. Spans MAY overlap; where two set the same property, the later one in the list wins.
2. A span changes only how text looks. It never changes `text`.
3. A span can add lines to a text, and a slant, but cannot take them away: the replay draws the lines of the whole text under every span. So the style of the whole text has `textDecoration`, `fontStyle`, `letterSpacing`, `textShadow`, `textStroke` and `fontVariant` only when every part of the text has the same, and a part that has them otherwise gets a span.
4. A text whose letters are all raised or lowered by the same `baselineShift` has it in its own style. A part of a text raised or lowered otherwise, such as a superscript, is a span ([feature 008](/features/008-raised-and-lowered-letters)). A text whose toolkit makes a line taller for its raised or lowered letters, as UIKit and SwiftUI do, has `shiftGrowsLines`.

#### Inline content

Some toolkits place other views among the letters of a text, such as an icon in a sentence. The text leaves room for each one: an inline box.

| Property        | Type               | Required | Meaning                                                  |
| --------------- | ------------------ | -------- | -------------------------------------------------------- |
| `offset`        | number             | yes      | Offset of the box's character in `text`                  |
| `width`         | number             | yes      | Width of the box                                         |
| `height`        | number             | yes      | Height of the box                                        |
| `verticalAlign` | string             | no       | Where the box sits in its line. `baseline` when left out |
| `children`      | list of wireframes | no       | What the box holds, positioned in the box                |

1. Each box is one character of `text`, U+FFFC OBJECT REPLACEMENT CHARACTER, at the place of the box. A text that the toolkit keeps for the box and does not show is not recorded.
2. `inline` lists the boxes in the order of their characters.
3. `verticalAlign` is one of `baseline` (the bottom of the box on the baseline), `top`, `bottom` and `center` (of the line), and `textTop`, `textBottom` and `textCenter` (of the letters).
4. A box that the device did not show, for example in a part cut short by an ellipsis, is left out together with its character.
5. The wireframes in a box belong to the text. When any of them changes, the whole `inline` is sent again in a [UI change](/format/events#ui-change), as `spans` are. A wireframe in a box is never the `parentId` of an add or a remove.

#### Masked text

1. `lineBreaks`, `spans` and `inline` describe the masked text. The built-in mask leaves the U+FFFC character of each inline box in place.
2. If masking changed the length of the text, an SDK MUST leave out `lineBreaks`, `spans` and `inline`, because their offsets no longer fit. The built-in mask keeps the length, so this only happens with a developer's own `maskTextFn`.

### input

A view the user types into, or a picker that shows one chosen value.

| Property    | Type   | Required | Meaning                                                                                                                                                       |
| ----------- | ------ | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `inputType` | string | yes      | An [input kind](/api/options#input-kinds), or `password`                                                                                                      |
| `value`     | string | yes      | The current value. The masked value when `masked` is set. Empty when nothing is typed                                                                         |
| `masked`    | `true` | no       | The value was masked. Left out when it was not                                                                                                                |
| `keyboard`  | string | no       | Which keys the phone's keyboard has for this input, when they are not the usual ones of its kind: `numbers-and-signs`, `text`, `web-search`, `date` or `time` |
| `enterKey`  | string | no       | What the keyboard's return key does: `done`, `go`, `send`, `search`, `next`, `join`, `route` or `continue`. Left out for a plain one                          |

1. The label, hint and icons of an input are ordinary wireframes. They are the input's children, or they sit beside it, as the toolkit lays them out.
2. The cursor and a text selection are not recorded in v1.
3. After the snapshot, a change to `value` is reported with an [input event](/format/events#input).
4. `keyboard` and `enterKey` say how the app set the input up, and nothing about what was typed. They are left out for a `password`. Every SDK that records on a phone emits them: Flutter and Kotlin Multiplatform for the screens they read themselves, and the Android and iOS SDKs for all others.

### Controls

| Type       | Property     | Type    | Meaning                                                  |
| ---------- | ------------ | ------- | -------------------------------------------------------- |
| `checkbox` | `checked`    | boolean | Whether it is ticked                                     |
| `radio`    | `checked`    | boolean | Whether it is chosen                                     |
| `switch`   | `checked`    | boolean | Whether it is on                                         |
| `slider`   | `value`      | number  | The current value                                        |
| `slider`   | `min`, `max` | number  | The ends of the range                                    |
| `progress` | `value`      | number  | From 0 to 1. Left out when the indicator shows no amount |
| `progress` | `shape`      | string  | `linear` or `circular`                                   |

1. A control holds what it shows as its children: what the toolkit draws for it in code, and the app's own backgrounds, borders, pictures and texts ([decision 0017](/architecture/decisions/0017-drawings-made-in-code)). The replay draws its children. A control with no children is drawn by the replay itself. A progress indicator that moves on its own holds a still frame of what it draws ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).
2. A checkbox that is neither on nor off is recorded as not ticked in v1.
3. After the snapshot, a change to `checked` or to a slider's `value` is reported with an [input event](/format/events#input). A change to a progress `value` is a [UI change](/format/events#ui-change).
4. The state of a control is not masked. A developer who needs to hide one blocks it.

### image

| Property | Type                 | Required | Meaning                                                                              |
| -------- | -------------------- | -------- | ------------------------------------------------------------------------------------ |
| `src`    | string               | no       | The URL of a network image, or a PNG `data:` URL of a small one-color picture        |
| `fit`    | string               | no       | How the picture fills the box: `contain`, `cover` or `fill`. `contain` when left out |
| `vector` | [drawing](#drawings) | no       | The paths of a vector drawing or of a drawing made in code                           |

1. An image loaded from the network is recorded with its URL ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths)), after `transformImageUrlFn` has seen it ([Privacy](/api/privacy#image-urls)).
2. A vector drawing, such as most icons, is recorded with `vector` ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths)), and so is what a view draws in code, such as a divider or a chart ([decision 0017](/architecture/decisions/0017-drawings-made-in-code)). See [Drawings](#drawings).
3. On iOS, a small picture that the toolkit draws in one color, such as most icons, is recorded with its pixels: `src` is `data:image/png;base64,` followed by the PNG file in Base64 ([decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios), [feature 005](/features/005-small-one-color-pictures)). The Android SDK does the same for a small vector drawable in one color in an Android View ([decision 0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views)). No other SDK records one.
4. Any other image has neither `src` nor `vector`: a PNG or WebP file bundled in the app, or a picture made at run time. The replay shows an empty image box of the same size and shape.
5. An SDK MUST NOT put pixels in `src` or `vector` in any other case, in any encoding.
6. An image has `src` or `vector`, never both.

#### Drawings

A drawing is a picture described as paths: a vector drawing that the app describes, what a view draws in code, or the outlines of the letters of an icon font. Its paths are placed in the drawing's own space, which runs from `[0, 0]` at the top left to `[width, height]`.

| Property   | Type                     | Required | Meaning                                                     |
| ---------- | ------------------------ | -------- | ----------------------------------------------------------- |
| `width`    | number                   | yes      | Width of the drawing's own space                            |
| `height`   | number                   | yes      | Height of the drawing's own space                           |
| `tint`     | color                    | no       | One color for every path, in place of the paths' own colors |
| `children` | list of groups and paths | yes      | What the drawing holds, from back to front                  |

A group moves, turns, scales or cuts what it holds.

| Property    | Type                     | Required | Meaning                                                                                                      |
| ----------- | ------------------------ | -------- | ------------------------------------------------------------------------------------------------------------ |
| `type`      | `group`                  | yes      |                                                                                                              |
| `transform` | list of six numbers      | no       | `[a, b, c, d, e, f]`: a point `(x, y)` is drawn at `(a·x + c·y + e, b·x + d·y + f)`. Unchanged when left out |
| `clip`      | string                   | no       | Path data. What the group holds is cut off outside this path                                                 |
| `clipRule`  | `evenodd`                | no       | Which parts of `clip` count as inside. `nonzero` when left out                                               |
| `children`  | list of groups and paths | yes      | What the group holds, from back to front                                                                     |

| Property      | Type                        | Required | Meaning                                                                         |
| ------------- | --------------------------- | -------- | ------------------------------------------------------------------------------- |
| `type`        | `path`                      | yes      |                                                                                 |
| `d`           | string                      | yes      | Path data, written as in SVG                                                    |
| `fill`        | color                       | no       | Color inside the path. Not filled when left out                                 |
| `fillRule`    | `evenodd`                   | no       | Which parts count as inside. `nonzero` when left out                            |
| `stroke`      | color                       | no       | Color of the outline. No outline when left out                                  |
| `strokeWidth` | number                      | no       | Width of the outline, in the drawing's own units. `1` when left out             |
| `lineCap`     | `butt`, `round` or `square` | no       | How an open outline ends. `butt` when left out                                  |
| `lineJoin`    | `miter`, `round` or `bevel` | no       | How an outline turns a corner. `miter` when left out                            |
| `miterLimit`  | number                      | no       | When a sharp `miter` corner is cut. `4` when left out                           |
| `trim`        | list of three numbers       | no       | `[start, end, offset]`, fractions of the path's length: only that part is drawn |

1. The replay scales the drawing's own space to the image's box, as `fit` says.
2. A color includes the path's own transparency.
3. `tint` replaces the color of every fill and outline and keeps each one's transparency. An SDK sets it when the toolkit draws the drawing in one color, as it usually does for an icon.
4. A path filled or outlined with a gradient is recorded with the gradient's first color.
5. A path whose outline is 0 wide has no `stroke`.
6. A drawing that the toolkit mirrors in a right-to-left layout is recorded mirrored: its paths are in a group whose `transform` flips them.
7. An SDK leaves out `vector` when the path data of all of a drawing's paths and clips together is longer than the option [`maxDrawingLength`](/api/options#images), 10,000 characters by default. The format itself has no limit.
8. Numbers in path data SHOULD be rounded to two decimal places.
9. When a drawing changes, the whole `vector` is sent again in a [UI change](/format/events#ui-change).

### web

A web view whose page is recorded ([feature 004](/features/004-web-views)). The page is not in the wireframe: it arrives in [web page events](/format/events#web-pages) that carry the wireframe's `id`. A `web` wireframe has only the [common properties](#common-properties).

1. An SDK emits `web` only for a web view whose pages it records. Any other web view is a [placeholder](#placeholder) labelled `web`.
2. A `web` wireframe has no children.
3. A `web` wireframe stays a `web` wireframe while its page changes, and also while no page of it is recorded. The replay then shows a placeholder labelled `web` ([rrweb mapping](/format/rrweb-mapping#web-views)).

### placeholder

Stands in for content that is not recorded.

| Property | Type   | Required | Meaning                            |
| -------- | ------ | -------- | ---------------------------------- |
| `label`  | string | no       | A short word saying what was there |

1. Content with no structure to record becomes a placeholder: a map, a video, a camera preview, a web view whose page is not recorded, a drawing that cannot be recorded as paths.
2. A blocked view becomes a placeholder ([Privacy](/api/privacy#block)).
3. A placeholder has no children.
4. An SDK SHOULD use one of these labels: `blocked`, `map`, `video`, `camera`, `web`, `drawing`, `native`, `flutter`, `compose`. Any other short word is allowed.

## Style

Every style property is optional. A property that is left out has the value in the last column.

### For every wireframe

| Property             | Type                             | Meaning                                                                                                       | When left out |
| -------------------- | -------------------------------- | ------------------------------------------------------------------------------------------------------------- | ------------- |
| `backgroundColor`    | color                            | Fills the box                                                                                                 | Transparent   |
| `opacity`            | number from 0 to 1               | Applies to the wireframe and everything inside it                                                             | 1             |
| `borderWidth`        | number                           | Width of a line drawn inside the edge of the box                                                              | 0             |
| `borderColor`        | color                            | Color of that line                                                                                            | Black         |
| `borderRadius`       | number, or four numbers          | Corner radius. Four numbers are top left, top right, bottom right, bottom left                                | 0             |
| `clip`               | `true`                           | Children, and the letters of a text, are cut off at the edges of the box, rounded corners included            | Not cut off   |
| `backgroundGradient` | [gradient](#gradients)           | Fills the box with colors that change from one to the next                                                    | None          |
| `shadow`             | [shadow](#shadows)               | A shadow behind the box                                                                                       | None          |
| `elevation`          | number                           | How far the view is raised above what is behind it, when the platform knows that and not the shadow itself    | 0             |
| `transform`          | [transform](#rotation-and-scale) | Turns or resizes the wireframe and everything inside it                                                       | None          |
| `backdropBlur`       | number                           | What lies behind the box is drawn blurred inside the box, under the wireframe's background. See [Blur](#blur) | Not blurred   |
| `blur`               | number                           | The wireframe and everything inside it are drawn blurred. See [Blur](#blur)                                   | Not blurred   |

A shape that is not a rectangle with rounded corners is recorded by the rounded rectangle closest to it. A circle is a square box with a radius of half its width.

#### Gradients

| Property     | Type                 | Required     | Meaning                                                                |
| ------------ | -------------------- | ------------ | ---------------------------------------------------------------------- |
| `type`       | `linear` or `radial` | yes          | The kind of gradient                                                   |
| `stops`      | list of stops        | yes          | At least two. Each has an `offset` from 0 to 1 and a `color`, in order |
| `from`, `to` | two numbers each     | for `linear` | Where the gradient starts and ends: `[x, y]` as fractions of the box   |
| `center`     | two numbers          | for `radial` | The middle of the gradient: `[x, y]` as fractions of the box           |
| `radius`     | number               | for `radial` | How far the gradient reaches from its middle, in points                |

1. `[0, 0]` is the top left corner of the box and `[1, 1]` is the bottom right. A gradient that the platform spread over more than the box, such as the letters of a text laid out in a wider space, has positions below 0 or above 1.
2. A wireframe with both `backgroundColor` and `backgroundGradient` is filled with the color first and the gradient over it.
3. A gradient of any other kind, such as one that sweeps around a point, is recorded as `backgroundColor` with its first color, and in a text as `color`.
4. A part of a text filled with a gradient of its own is recorded as a span with `color`, the gradient's first color.

#### Shadows

| Property             | Type   | Required | Meaning                                             |
| -------------------- | ------ | -------- | --------------------------------------------------- |
| `color`              | color  | yes      | Color of the shadow                                 |
| `offsetX`, `offsetY` | number | no       | How far it is moved right and down. 0 when left out |
| `blur`               | number | yes      | How soft its edge is                                |

1. An SDK records `shadow` when the platform tells it the shadow that is drawn, and `elevation` when the platform tells it only how far the view is raised. It records one of the two, never both.
2. For `elevation`, the replay draws a shadow of its own. It will not match the device exactly.
3. A `shadow` follows the box and its `borderRadius`. A [`textShadow`](#for-text-and-inputs) follows the letters of a text.
4. `blur` is the blur radius as CSS defines it for `box-shadow` and `text-shadow`: twice the standard deviation of the blur. An SDK converts the number its platform uses.

#### Rotation and scale

| Property             | Type   | Required | Meaning                                                                   |
| -------------------- | ------ | -------- | ------------------------------------------------------------------------- |
| `rotation`           | number | no       | Degrees, clockwise. 0 when left out                                       |
| `scaleX`, `scaleY`   | number | no       | 1 is the original size. 1 when left out                                   |
| `originX`, `originY` | number | no       | The point that stays in place, as fractions of the box. 0.5 when left out |

1. A wireframe with a `transform` is recorded with the position and size it has before the transform. The replay applies the transform.
2. A move that a platform expresses as a transform is recorded in `x` and `y`, not here.
3. Turning in three dimensions is not recorded.

#### Blur

1. `backdropBlur` blurs what lies behind the wireframe's box, inside the box. The wireframe's background, its border and what it holds are drawn over that, and are not blurred. It follows the box and its `borderRadius`, as a background does.
2. `blur` blurs the wireframe and everything inside it.
3. Both numbers have the unit of a shadow's `blur`: twice the standard deviation of the blur, in points. An SDK converts the number its platform uses. 0 is no blur.
4. An SDK records a blur only from what the toolkit says about the view. It MUST NOT read the screen, or the pixels of a view, to find one ([feature 006](/features/006-blur)).
5. A material, as iOS calls a background that blurs what is behind it, also makes that lighter or darker. An SDK records this as the wireframe's `backgroundColor`, a color that is partly transparent and is drawn over the blurred backdrop.
6. A blur is how a view looks, and is no privacy control. A text inside a blurred view is recorded as a text, and is masked by the same rules as any other text ([Privacy](/api/privacy)).

### For text and inputs

| Property                  | Type                                                      | Meaning                                                                                                                                                                                | When left out    |
| ------------------------- | --------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| `color`                   | color                                                     | Color of the text                                                                                                                                                                      | Black            |
| `colorGradient`           | [gradient](#gradients)                                    | Fills the letters with colors that change from one to the next, in place of `color`                                                                                                    |
| `fontSize`                | number                                                    | Size the text is drawn at                                                                                                                                                              | 14               |
| `fontWeight`              | number from 100 to 900                                    | 400 is regular, 700 is bold                                                                                                                                                            | 400              |
| `fontStyle`               | `italic`                                                  | Slanted text                                                                                                                                                                           | Upright          |
| `fontFamily`              | string                                                    | A font family: `sans-serif`, `serif`, `monospace` or `cursive`. Or the name of a font. The meta event's [`fonts`](/format/events#fonts) says which font a family is on the device      | `sans-serif`     |
| `textAlign`               | `left`, `center`, `right` or `justify`                    | How lines sit in the box. An SDK records the side, not start or end                                                                                                                    | `left`           |
| `lineHeight`              | number                                                    | Distance from one line to the next                                                                                                                                                     | The font's own   |
| `letterSpacing`           | number                                                    | Space added between letters, in points. Below 0 brings them closer                                                                                                                     |
| `textDecoration`          | `underline`, `line-through` or both, separated by a space | Lines drawn on the text                                                                                                                                                                | None             |
| `textDecorationStyle`     | `solid`, `double`, `dotted`, `dashed` or `wavy`           | How the lines of `textDecoration` are drawn                                                                                                                                            | `solid`          |
| `textDecorationColor`     | color                                                     | Color of the lines of `textDecoration`                                                                                                                                                 | The text's color |
| `textDecorationThickness` | number                                                    | How thick the lines of `textDecoration` are, in points                                                                                                                                 | The font's own   |
| `textShadow`              | [shadow](#shadows)                                        | A shadow behind the letters                                                                                                                                                            |
| `textStroke`              | [stroke](#outlined-letters)                               | A line drawn along the edge of every letter                                                                                                                                            | None             |
| `fontStretch`             | number                                                    | How wide the letters are, as a percentage of their normal width. 75 is condensed, 125 expanded                                                                                         | 100              |
| `fontVariant`             | `small-caps` or `all-small-caps`                          | Small letters drawn as small capitals, and with `all-small-caps` capital letters too                                                                                                   | None             |
| `baselineShift`           | number                                                    | How far the letters are raised above the baseline of their line, as a part of their own font size: 0.5 is half of it. Below 0 lowers them. It does not move the box or the line breaks | 0                |
| `textIndent`              | number                                                    | How far the first line of each paragraph begins in from its side, in points. Less than 0 begins it further out                                                                         | 0                |
| `paragraphSpacing`        | number                                                    | Space after each paragraph, in points, 0 or more                                                                                                                                       | 0                |

1. A paragraph of a text ends at a newline character in `text`. `textIndent` and `paragraphSpacing` apply to every paragraph of the text, and are not recorded in a span. An input has one paragraph: its `textIndent` moves its first line, and it has no `paragraphSpacing`.
2. `textDecorationStyle`, `textDecorationColor` and `textDecorationThickness` apply to every line that `textDecoration` draws in the same style or span. A text whose underline and line through are drawn in different ways records them as its underline is drawn.
3. A letter that is outlined and not filled has a `color` whose alpha is 0.

#### Outlined letters

| Property | Type   | Required | Meaning                                                     |
| -------- | ------ | -------- | ----------------------------------------------------------- |
| `width`  | number | yes      | Width of the line, in points, centered on the letter's edge |
| `color`  | color  | yes      | Color of the line                                           |

### Not recorded in v1

- Gradients other than linear and radial ones.
- Turning in three dimensions.
- A blend mode and other drawing effects. A [blur](#blur) is recorded.

## Masking in wireframes

1. A masked `text` or `value` holds the masked string, and the wireframe has `masked` set to `true` ([Privacy](/api/privacy#mask-and-unmask)).
2. `masked` MUST be set whenever the string was changed by masking, so a replay can show that something was hidden.
3. Masking changes only `text` and `value`. Position, size and style are recorded as they are.
4. A recorded web page is masked in its own events, which have no place for `masked` ([feature 004](/features/004-web-views)).
