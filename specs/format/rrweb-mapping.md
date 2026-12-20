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
| [Web page](/format/events#web-pages)                  | Becomes the page's own events, nested in the web view. See [Web views](#web-views)            |

## IDs

1. One wireframe can become more than one HTML node: a text wireframe becomes an element and the text node inside it. The page itself adds nodes that no wireframe stands for, such as `<html>` and `<body>`.
2. The converter gives every HTML node an rrweb ID and remembers which element stands for which wireframe.
3. Every `id` in an event is translated to the ID of that element.
4. The same wireframe MUST get the same rrweb ID every time, so a recording can be converted in pieces. The converter works the ID out from the wireframe's `id` alone.
5. A node that no wireframe stands for, such as a text node, is numbered by the converter. The numbering starts again at every full snapshot, so a piece of a recording can be converted by itself when it starts at a full snapshot.
6. The nodes of a recorded web page get IDs of their own. See [Web views](#web-views).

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

| Wireframe     | Element                                                                                         | Notes                                                                                                                                                                                                                                                                                                                                                                |
| ------------- | ----------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `root`        | `<body>`                                                                                        |                                                                                                                                                                                                                                                                                                                                                                      |
| `view`        | `<div>`                                                                                         | With `scrollX` or `scrollY`: `overflow: hidden`, and the scroll position set the way rrweb sets it for a scrolled element                                                                                                                                                                                                                                            |
| `text`        | `<div>` holding text nodes                                                                      | See [Text](#text). `masked` adds the class `rrm-masked`, which draws nothing                                                                                                                                                                                                                                                                                         |
| `input`       | `<input>`, `<textarea>` for `textarea`, `<select>` for `select`                                 | See [Inputs](#inputs). `inputType` becomes the `type` attribute. `password` stays `password`                                                                                                                                                                                                                                                                         |
| `checkbox`    | `<div>` holding `<input type="checkbox">`                                                       | See [Controls](#controls)                                                                                                                                                                                                                                                                                                                                            |
| `radio`       | `<div>` holding `<input type="radio">`                                                          | See [Controls](#controls)                                                                                                                                                                                                                                                                                                                                            |
| `switch`      | `<div>` holding `<input type="checkbox">`                                                       | Styled as a switch. See [Controls](#controls)                                                                                                                                                                                                                                                                                                                        |
| `slider`      | `<div>` holding `<input type="range">`                                                          | With `min` and `max`. See [Controls](#controls)                                                                                                                                                                                                                                                                                                                      |
| `progress`    | `<div>` holding `<progress>`                                                                    | No `value` attribute when the wireframe has none. See [Controls](#controls)                                                                                                                                                                                                                                                                                          |
| `image`       | `<img>` with `src`; a `<div>` holding an `<svg>` with `vector`; a `<div>` when there is neither | `fit` becomes `object-fit`. A `src` is drawn when it is an `http` or `https` address, or a PNG `data:` URL made of Base64 letters only ([feature 005](/features/005-small-one-color-pictures)). See [Drawings](#drawings). A `src` that does not load shows an empty image box, in a browser that draws the `::before` of an image that did not load, such as Chrome |
| `web`         | `<div>` holding an `<iframe>`                                                                   | See [Web views](#web-views)                                                                                                                                                                                                                                                                                                                                          |
| `placeholder` | `<div>`                                                                                         | Drawn the way rrweb draws a blocked element, with the `label` inside                                                                                                                                                                                                                                                                                                 |

## Controls

1. A control becomes a `<div>` with the wireframe's position, size and box style. The `<div>` holds the control element first, filling the box, and then the wireframe's children. A control whose children come and go in UI changes stays the same element.
2. A control with no children shows the control element, with the converter's own look. A `disabled` one looks disabled: the browser dims a disabled checkbox, radio button and slider of its own, and the converter draws a disabled switch at 38% opacity, as Material and iOS dim one. A control with children does not show it (`opacity: 0`): the children show what the device showed.
3. Input events go to the control element, so its state follows the recording. Touches go to the `<div>`.
4. A `progress` with `shape: circular`, no `value` and children turns steadily around the middle of its box, once every 1.5 seconds, as the device turns it ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).

## Inputs

1. An HTML input cannot hold children, and an input wireframe can. The wireframe becomes a `<div>` with the wireframe's position, size and box style. The `<div>` holds the control first, filling the box, and then the wireframe's children.
2. The control has the text style of the wireframe.
3. Input, focus and blur events go to the control. Touches go to the `<div>`.
4. An input of kind `number` is written as `type="text"`. A number input shows nothing for a value that is not a number, and a masked value is not one.
5. A `select` holds one option, the current value. When an input event changes the value, the converter writes the option again before the event.
6. A masked input, like a masked text, gets the class `rrm-masked`, and the style sheet draws nothing for it. The masked value shows that something was hidden, so an empty masked input looks like any empty input. A page that plays the recording can style the class to show what was masked.

## Text

1. A text with `lineBreaks` does not wrap by itself. The converter breaks it at each offset and nowhere else. A space directly before a break is left out, so a centered line stays centered.
2. A text with an empty `lineBreaks` therefore stays on one line, whatever the height of its box. The device showed it on one line, and the replay's font is rarely the device's. Where the replay's font is wider, the text runs past the end of its box; it does not drop its last word to a second line.
3. A text with no `lineBreaks` is a text whose lines the SDK did not read. In a box that is too low for a second line it stays on one line, for the same reason. A box is too low when its height is less than one and a half lines. A line is the `lineHeight`, or 1.2 times the `fontSize` when the style has no `lineHeight`.
4. A text with no `lineBreaks` and a taller box wraps inside its box.
5. Each span becomes a `<span>` around its part of the text, with the span's style. Where spans overlap, the converter splits them so the elements nest properly.
6. A span with `link` is drawn as a link and does not lead anywhere.
7. The converter does not fit a line to the width it had on the device. A line in a wider font is wider in the replay. A text the device ended with an ellipsis is shown as it was recorded, ellipsis included; the converter adds none. A text with `clip` is cut off at the top and bottom of its box, and a little past its left and right: a twentieth of the box's width, and at most half the font size. The device put its letters inside the box, and the replay's font can draw a line a little wider, which would otherwise lose its last letter.
8. An [inline box](/format/wireframes#inline-content) becomes a `<span>` in place of its character, with `display: inline-block`, the box's width and height, and `position: relative`. Its children are placed in it as in a view.
9. `verticalAlign` becomes `vertical-align`: `baseline`, `top` and `bottom` as they are, `textTop` as `text-top`, `textBottom` as `text-bottom`, and `center` and `textCenter` as `middle`.
10. When `inline` changes, the converter writes the text's content again.
11. A browser does not stretch a line that ends at a line break, so a justified text whose lines are known is written one line to a block. Every line but the last of a paragraph is stretched to the width of the box (`text-align-last: justify`), as the device stretched it. A paragraph ends at a newline in `text` and at the end of the text. An empty line keeps its height.

## Drawings

1. A [drawing](/format/wireframes#drawings) is an `<svg>` that fills the image's box, with `viewBox="0 0 width height"`. `fit` becomes `preserveAspectRatio`: `contain` is `xMidYMid meet`, `cover` is `xMidYMid slice` and `fill` is `none`.
2. A group is a `<g>`, with `transform="matrix(a b c d e f)"`. A group's `clip` is a `<clipPath>` that the `<g>` refers to. Its `id` is made from the wireframe's ID, so it is unique in the page.
3. A path is a `<path>` with `d`, and with `fill`, `fill-rule`, `stroke`, `stroke-width`, `stroke-linecap`, `stroke-linejoin` and `stroke-miterlimit` from the path's properties. A path with no `fill` gets `fill="none"`.
4. With `tint`, every `fill` and `stroke` that is set takes the tint's color, with its own transparency kept.
5. A `trim` becomes `pathLength="1"` and a `stroke-dasharray` and `stroke-dashoffset` that leave only the trimmed part of the outline.
6. The SVG elements are rrweb element nodes with `isSVG` set.
7. When `vector` changes, the converter replaces the `<svg>`.

## Web views

A recorded web page arrives in rrweb's own events ([Web pages](/format/events#web-pages)). The converter nests it in the web view the way rrweb's recorder nests a frame of another origin in the page around it.

1. A `web` wireframe becomes a `<div>` with the wireframe's position and size, holding an `<iframe>` that fills it. While no page of it is shown, the `<div>` looks like a placeholder labelled `web`, and the `<iframe>` is hidden.
2. A page's full snapshot becomes a UI change that puts the page's document in the `<iframe>` (rrweb's `isAttachIframe`). The `<iframe>` is shown, over white, as a web view draws before the page paints.
3. Every node ID in the page's events becomes an rrweb ID of its own, which no wireframe and no node of another page gets. The page's own numbering starts again at each of its full snapshots, and so does the converter's for that page. It also starts again each time the converter puts the page in an `<iframe>` again: rrweb's player keeps the IDs of a document that went away with its `<iframe>`, and does not build a document whose ID it already knows.
4. The page's meta, `Load`, `DomContentLoaded` and viewport resize events are left out. The web view's size is the wireframe's.
5. Every other event of the page keeps rrweb's data, with its IDs translated. Each one takes the `timestamp` of the plugin event that carried it.
6. `left` hides the `<iframe>` and shows the placeholder again.
7. A full snapshot of the app builds the `<iframe>` empty, and so does a UI change that builds a `web` wireframe again, such as when the views around it are rebuilt. Directly after it, the converter puts back the page of every `web` wireframe in it: the page's last full snapshot, then each of the page's events since then that changed what it shows, such as its UI changes, scrolling and input. They all take the `timestamp` of that full snapshot or UI change. A page that has left is not put back.
8. Events of a page whose `web` wireframe is not in the UI yet are kept, and applied when the wireframe arrives.
9. A piece of a recording that is converted by itself knows nothing of the pages before it. A page shows there from its own next full snapshot.

## Fonts

1. For a font family that the meta event's [`fonts`](/format/events#fonts) names a font for, the converter writes the font's name and then the family: `font-family: "Roboto", sans-serif`. This holds for the default family too, which a text has when its style has no `fontFamily`.
2. For a family that `fonts` does not name, the converter writes the family alone.
3. For a `fontFamily` that is a font's name, the converter writes that name, then what it writes for `sans-serif`.
4. The converter names fonts and does not supply them. The page that plays the recording supplies the font files, for example with `@font-face` rules. Where the browser has no font of that name, it draws the family's own font, and a line can be wider or narrower than it was on the device.

## Style

| Style property               | CSS                                                                                                                                                                                                                               |
| ---------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `backgroundColor`            | `background-color`                                                                                                                                                                                                                |
| `opacity`                    | `opacity`                                                                                                                                                                                                                         |
| `borderWidth`, `borderColor` | `border`, with `box-sizing: border-box`                                                                                                                                                                                           |
| `borderRadius`               | `border-radius`                                                                                                                                                                                                                   |
| `clip`                       | `overflow: hidden`. On a text, `clip-path: inset()`, which cuts a little past the sides. See [Text](#text)                                                                                                                        |
| `backgroundGradient`         | `background-image` with `linear-gradient` or `radial-gradient`                                                                                                                                                                    |
| `shadow`                     | `box-shadow`                                                                                                                                                                                                                      |
| `elevation`                  | A `box-shadow` the converter chooses for that height                                                                                                                                                                              |
| `transform`                  | `transform` and `transform-origin`                                                                                                                                                                                                |
| `backdropBlur`               | `backdrop-filter: blur()` and `-webkit-backdrop-filter: blur()`, with half the number in pixels: CSS takes the standard deviation                                                                                                 |
| `blur`                       | `filter: blur()`, with half the number in pixels                                                                                                                                                                                  |
| `color`                      | `color`                                                                                                                                                                                                                           |
| `fontSize`                   | `font-size` in pixels                                                                                                                                                                                                             |
| `fontWeight`                 | `font-weight`                                                                                                                                                                                                                     |
| `fontStyle`                  | `font-style`                                                                                                                                                                                                                      |
| `fontFamily`                 | `font-family`. See [Fonts](#fonts)                                                                                                                                                                                                |
| `textAlign`                  | `text-align`                                                                                                                                                                                                                      |
| `lineHeight`                 | `line-height` in pixels                                                                                                                                                                                                           |
| `letterSpacing`              | `letter-spacing` in pixels                                                                                                                                                                                                        |
| `textDecoration`             | `text-decoration`                                                                                                                                                                                                                 |
| `textShadow`                 | `text-shadow`                                                                                                                                                                                                                     |
| `colorGradient`              | The gradient as `background-image` over the text's box, clipped to the letters with `background-clip: text`, and its first color as `color`. In a text whose box has a background of its own, and in a span, only the first color |

## What the replay cannot match

- A blur is replayed with the browser's blur and one color over it. What a platform's material does besides, to saturation and to each luminance, is not replayed, and glass does not bend what is behind it.
- The player's fonts differ from the device's. Lines break where the device broke them, but a line can be a little wider or narrower than it was.
- The browser adds `letterSpacing` after every letter and none before the first. A platform that adds space at the edges of a line draws the line a little further right.
- A lazily created list scrolls in steps, because its scrolling arrives as new positions and not as scroll events.
- An image whose URL no longer works shows an empty image box, or, in a browser that does not draw the `::before` of such an image, the browser's own sign for a broken picture. A server that answers with a picture of its own, such as one that says the picture was not found, has that picture shown.
- A `trim` cuts only the outline of a path. A filled path is drawn whole.
- An inline box with `center` or `textCenter` sits in the middle the browser works out from the letters, which can be a point or two from where the device put it.
- A recorded web page is drawn by the player's browser, not by the device's web view. A page the user zoomed shows at the scale the page itself sets.
