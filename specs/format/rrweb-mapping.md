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

| Event                                                 | What the converter does                                                                                                                  |
| ----------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| [Meta](/format/events#meta)                           | Passes it on. `href` stays the screen name                                                                                               |
| [Full snapshot](/format/events#full-snapshot)         | Builds an HTML document from the root wireframe and writes it as rrweb's `node`                                                          |
| [UI change](/format/events#ui-change)                 | Rewrites `adds`, `removes`, `texts` and `attributes` for the HTML nodes each wireframe became                                            |
| [Touch interaction](/format/events#touch-interaction) | Translates `id`. Adds a `Click` after a tap. Drops `pointerId`. Writes the press and the release of a mouse as `MouseDown` and `MouseUp` |
| [Touch move](/format/events#touch-move)               | Translates each `id`. Keeps the first finger and drops the others                                                                        |
| [Mouse move](/format/events#mouse-move)               | Translates each `id`                                                                                                                     |
| [Scroll](/format/events#scroll)                       | Translates `id`                                                                                                                          |
| [Viewport resize](/format/events#viewport-resize)     | Passes it on                                                                                                                             |
| [Input](/format/events#input)                         | Translates `id` to the control. See [Inputs](#inputs)                                                                                    |
| [Custom](/format/events#custom)                       | Passes it on                                                                                                                             |
| [Annotation](/format/events#annotation)               | Passes it on                                                                                                                             |
| [Plugin](/format/events#plugin)                       | Passes it on. `rrmobile/keyboard@1` also draws or takes away a keyboard. See [The keyboard](#the-keyboard)                               |
| [Web page](/format/events#web-pages)                  | Becomes the page's own events, nested in the web view. See [Web views](#web-views)                                                       |

## IDs

1. One wireframe can become more than one HTML node: a text wireframe becomes an element and the text node inside it. The page itself adds nodes that no wireframe stands for, such as `<html>` and `<body>`.
2. The converter gives every HTML node an rrweb ID and remembers which element stands for which wireframe.
3. Every `id` in an event is translated to the ID of that element.
4. The same wireframe MUST get the same rrweb ID every time, so a recording can be converted in pieces. The converter works the ID out from the wireframe's `id` alone.
5. A node that no wireframe stands for, such as a text node, is numbered by the converter. The numbering starts again at every full snapshot, so a piece of a recording can be converted by itself when it starts at a full snapshot.
6. The nodes of a recorded web page get IDs of their own. See [Web views](#web-views).
7. The converter's own numbers MUST NOT meet the ID of any wireframe's element. A wireframe ID can be large: a toolkit that is a guest of a native SDK, such as Flutter or Compose Multiplatform, numbers its wireframes from 1,000,000,000 on. The converter numbers the nodes of web pages from 2^40 and the nodes of rule 5 from 2^41, and reads a wireframe ID below 2^40.

## Taps

1. rrweb's player shows a tap when it sees a `Click`. An SDK never emits one.
2. The converter adds a `Click` (interaction 2) directly after a `TouchEnd` when the same finger went down less than 500 milliseconds earlier and less than 10 points away.
3. The `Click` has the `id`, `x` and `y` of the `TouchEnd`.
4. rrweb shows one pointer. When several fingers are down, the converter keeps `pointerId` 0 and drops the rest.
5. rrweb's player draws a finger in place of the cursor from the first touch it sees. A mouse is therefore written with rrweb's mouse events: a touch start with `pointerType` 0 becomes a `MouseDown` (interaction 1), a touch end or a touch cancel with `pointerType` 0 a `MouseUp` (interaction 0). The way of a mouse is a [mouse move](/format/events#mouse-move) already. The `Click` of rule 2 is added as for a finger.

## The page

1. The root wireframe becomes a page whose body has the root's `width` and `height` in CSS pixels. One point is one CSS pixel.
2. Every wireframe becomes one element with `position: absolute`, placed by its `x`, `y`, `width` and `height` inside its parent's element.
3. Children are written in order, so a later child is drawn over an earlier one.
4. The page carries one style sheet from the converter, which sets the defaults in [Style](/format/wireframes#style) and the look of placeholders and controls.
5. CSS places a child inside its parent's border. A wireframe's `x` and `y` are measured from the parent's corner, so the converter moves every child back by the width of its parent's border.
6. rrweb reads the scroll position of an element only from a full snapshot. When a UI change adds a view that is already scrolled, the converter adds a scroll event for it directly after the change.
7. A browser lets an element scroll only as far as its children reach. A scrolling view with `contentWidth` or `contentHeight` gets the class `rrm-content-size` and two custom properties in its `style`, `--rrm-content-width` and `--rrm-content-height`, in pixels, 0 for a missing one. The style sheet gives the view an invisible `::before` of that size at its top left corner, at least 1 pixel each way, which touches pass through. The view then scrolls as far as the device's did, into the room after its last child.
8. Each size is written less the view's border width, so the content starts where a child at its start does. Both properties are always written, because a custom property is passed on to the views inside. When a UI change changes the size, the converter writes the view's `style` again. A view with neither size gets neither the class nor the properties.

## Wireframes

| Wireframe     | Element                                                                                         | Notes                                                                                                                                                                                                                                                                                                                                                                |
| ------------- | ----------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `root`        | `<body>`                                                                                        |                                                                                                                                                                                                                                                                                                                                                                      |
| `view`        | `<div>`                                                                                         | With `scrollX` or `scrollY`: `overflow: hidden`, and the scroll position set the way rrweb sets it for a scrolled element. With `contentWidth` or `contentHeight` as well, room to scroll to the end of the content. See [The page](#the-page)                                                                                                                       |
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
7. `textIndent` indents the first line of the control. A control has no paragraph elements, so a `textarea` indents only its first line, and `paragraphSpacing` is not drawn.

## Text

1. A text with `lineBreaks` does not wrap by itself. The converter breaks it at each offset and nowhere else. A space directly before a break is left out, so a centered line stays centered.
2. A text with an empty `lineBreaks` therefore stays on one line, whatever the height of its box. The device showed it on one line, and the replay's font is rarely the device's. Where the replay's font is wider, the text runs past the end of its box; it does not drop its last word to a second line.
3. A text with no `lineBreaks` is a text whose lines the SDK did not read. In a box that is too low for a second line it stays on one line, for the same reason. A box is too low when its height is less than one and a half lines. A line is the `lineHeight`, or 1.2 times the `fontSize` when the style has no `lineHeight`.
4. A text with no `lineBreaks` and a taller box wraps inside its box.
5. Each span becomes a `<span>` around its part of the text, with the span's style. Where spans overlap, the converter splits them so the elements nest properly.
6. A span with `link` is drawn as a link and does not lead anywhere.
7. The converter does not fit a line to the width it had on the device. A line in a wider font is wider in the replay. A text the device ended with an ellipsis is shown as it was recorded, ellipsis included; the converter adds none. A text with `clip` is cut off at the top and bottom of its box, and a little past its left and right: a twentieth of the box's width, and at most half the font size. The device put its letters inside the box, and the replay's font can draw a line a little wider, which would otherwise lose its last letter.
8. An [inline box](/format/wireframes#inline-content) becomes a `<span>` in place of its character, with `display: inline-block`, the box's width and height, and `position: relative`. Its children are placed in it as in a view. A browser makes a line taller for a box that does not fit in it. Some devices keep the line at its height and let the box reach out of it. The converter tells from the text's box: when the lines are known, the text has no `clip`, and the box is no higher than that many lines, plus a tenth of a line, the device kept its lines. The box of a text with `clip` does not tell: the device may have made a line taller and cut it off. A line is counted as in rule 3. Every inline box of such a text then takes no height in its line: it has a negative margin as large as its height, at its top, or at its bottom for `top` and `textTop`, or half at each for `center` and `textCenter`. The box stays where it was and the line stays as high as the others.
9. `verticalAlign` becomes `vertical-align`: `baseline`, `top` and `bottom` as they are, `textTop` as `text-top`, `textBottom` as `text-bottom`, and `center` and `textCenter` as `middle`.
10. When `inline` changes, the converter writes the text's content again.
11. A browser does not stretch a line that ends at a line break, so a justified text whose lines are known is written one line to a block. Every line but the last of a paragraph is stretched to the width of the box (`text-align-last: justify`), as the device stretched it. A paragraph ends at a newline in `text` and at the end of the text. An empty line keeps its height.
12. CSS draws the lines of an element under every span inside it, as the format says. `text-decoration-style`, `text-decoration-color` and `text-decoration-thickness` apply only to the lines of the element that sets them, so the lines of the whole text keep the text's, and the lines a span draws take the span's.
13. A span with `baselineShift` gets `vertical-align` in `em`, which in a span is a part of the letters' own size, and `line-height: 0`, so that the shifted letters do not make their line taller. In a text with `shiftGrowsLines` the span has no `line-height` of its own, and the browser makes the line taller as the device did. CSS raises it for a positive length and lowers it for a negative one, as the format does. A text with `baselineShift` in its own style is drawn as if one span covered all of it, since `vertical-align` moves only what is inline; a span of its own that sets a shift wins. An inline box is not moved.

### Paragraphs

1. A text whose style has `textIndent` or `paragraphSpacing`, other than 0, is drawn in paragraphs. A paragraph ends after each newline character in `text`.
2. Each paragraph becomes a `<div>` with the class `rrm-paragraph` inside the text's element. It holds the paragraph's text nodes, spans and inline boxes. A span across the end of a paragraph is cut there, and each part has the span's style.
3. The newline that ends a paragraph is left out, because the `<div>` ends the line. The line break is not doubled. A paragraph with no letters holds a `<br>`, which keeps its line. A newline at the very end of `text` starts no paragraph, as it starts no line in a text without paragraphs.
4. Lines inside a paragraph break as rules 1 to 4 of [Text](#text) say.
5. `textIndent` becomes `text-indent` on the text's element, and every paragraph takes it from there. It indents the first line of each paragraph. The style sheet sets `text-indent: 0` on inline boxes, so what they hold is not indented.
6. `paragraphSpacing` becomes `margin-bottom` on every paragraph but the last. Nothing follows the last paragraph in the text's box, so it gets none.
7. A text with neither is drawn without paragraph elements.

## Drawings

1. A [drawing](/format/wireframes#drawings) is an `<svg>` that fills the image's box, with `viewBox="0 0 width height"`. `fit` becomes `preserveAspectRatio`: `contain` is `xMidYMid meet`, `cover` is `xMidYMid slice` and `fill` is `none`.
2. A group is a `<g>`, with `transform="matrix(a b c d e f)"`. A group's `clip` is a `<clipPath>` that the `<g>` refers to. Its `id` is made from the wireframe's ID, so it is unique in the page. With `clipRule: evenodd`, the path inside the `<clipPath>` has `clip-rule="evenodd"`, so a clip can cut a hole. Any other value is left out.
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

## The keyboard

1. While the phone's keyboard is open, the page holds a stand-in for it ([The keyboard in the replay](/features/017-keyboard-in-the-replay)). It is the converter's own drawing: no SDK records the keyboard.
2. It is one `<div>` with the class `rrm-keyboard`, the last child of the body, at its bottom edge, as wide as the window and as high as the event says. A `z-index` keeps it over a wireframe that is added after it, and touches pass through it.
3. Its keys are a picture in its `background-image`, an SVG in a data URL drawn at the size of the keyboard. A replay loads nothing for it. The letters are those of the event's `language`, for English, Arabic, French and German. Without a `language`, and for any other, the letter keys are blank.
4. It always has the ID 7, below the IDs of the wireframes' elements.
5. The converter writes it in a UI change of its own, directly after the event that opens, closes or changes the keyboard, and in every full snapshot while the keyboard is open.
6. With the option `keyboard: false` the converter writes none of this.
7. A [guest](#a-guest-in-another-page) has no keyboard.

## Fonts

1. For a font family that the meta event's [`fonts`](/format/events#fonts) names a font for, the converter writes the font's name and then the family: `font-family: "Roboto", sans-serif`. This holds for the default family too, which a text has when its style has no `fontFamily`.
2. For a family that `fonts` does not name, the converter writes the family alone.
3. For a `fontFamily` that is a font's name, the converter writes that name, then what it writes for `sans-serif`.
4. The converter names fonts and does not supply them. The page that plays the recording supplies the font files, for example with `@font-face` rules. Where the browser has no font of that name, it draws the family's own font, and a line can be wider or narrower than it was on the device.

## Style

| Style property               | CSS                                                                                                                                                                                                                                     |
| ---------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `backgroundColor`            | `background-color`                                                                                                                                                                                                                      |
| `opacity`                    | `opacity`                                                                                                                                                                                                                               |
| `borderWidth`, `borderColor` | `border`, with `box-sizing: border-box`                                                                                                                                                                                                 |
| `borderRadius`               | `border-radius`                                                                                                                                                                                                                         |
| `clip`                       | `overflow: hidden`. On a text, `clip-path: inset()`, which cuts a little past the sides. See [Text](#text)                                                                                                                              |
| `backgroundGradient`         | `background-image` with `linear-gradient` or `radial-gradient`                                                                                                                                                                          |
| `shadow`                     | `box-shadow`                                                                                                                                                                                                                            |
| `elevation`                  | Two `box-shadow`s the converter chooses for that height `e`, after the two Android draws: one moved down by 0.75 `e` with a blur of 1.5 `e` in black at 19%, and a faint one all around, spread and blurred by 0.25 `e`, in black at 2% |
| `transform`                  | `transform` and `transform-origin`                                                                                                                                                                                                      |
| `backdropBlur`               | `backdrop-filter: blur()` and `-webkit-backdrop-filter: blur()`, with half the number in pixels: CSS takes the standard deviation                                                                                                       |
| `blur`                       | `filter: blur()`, with half the number in pixels                                                                                                                                                                                        |
| `color`                      | `color`                                                                                                                                                                                                                                 |
| `fontSize`                   | `font-size` in pixels                                                                                                                                                                                                                   |
| `fontWeight`                 | `font-weight`                                                                                                                                                                                                                           |
| `fontStyle`                  | `font-style`                                                                                                                                                                                                                            |
| `fontFamily`                 | `font-family`. See [Fonts](#fonts)                                                                                                                                                                                                      |
| `textAlign`                  | `text-align`                                                                                                                                                                                                                            |
| `lineHeight`                 | `line-height` in pixels                                                                                                                                                                                                                 |
| `letterSpacing`              | `letter-spacing` in pixels                                                                                                                                                                                                              |
| `textDecoration`             | `text-decoration`                                                                                                                                                                                                                       |
| `textDecorationStyle`        | `text-decoration-style`. `solid` is left out: CSS draws the lines solid when it is not told otherwise                                                                                                                                   |
| `textDecorationColor`        | `text-decoration-color`                                                                                                                                                                                                                 |
| `textDecorationThickness`    | `text-decoration-thickness` in pixels                                                                                                                                                                                                   |
| `textShadow`                 | `text-shadow`                                                                                                                                                                                                                           |
| `textStroke`                 | `-webkit-text-stroke` with the width in pixels and the color. A `color` whose alpha is 0 leaves the letters unfilled, so only the outline shows                                                                                         |
| `fontStretch`                | `font-stretch` as a percentage                                                                                                                                                                                                          |
| `fontVariant`                | `font-variant-caps`                                                                                                                                                                                                                     |
| `baselineShift`              | `vertical-align` in `em` on a span, and `line-height: 0` unless the text has `shiftGrowsLines`. See [Text](#text)                                                                                                                       |
| `textIndent`                 | `text-indent` in pixels, on the text's element or an input's control. See [Paragraphs](#paragraphs)                                                                                                                                     |
| `paragraphSpacing`           | `margin-bottom` in pixels, on every paragraph but the last. See [Paragraphs](#paragraphs)                                                                                                                                               |
| `colorGradient`              | The gradient as `background-image` over the text's box, clipped to the letters with `background-clip: text`, and its first color as `color`. In a text whose box has a background of its own, and in a span, only the first color       |

## A guest in another page

On the web, rrweb records a page, and the Kotlin Multiplatform SDK adds what a Compose canvas shows to that recording ([Kotlin Multiplatform](/platforms/kmp#web)). The converter runs in the browser for it, and answers in another way: with events that add to rrweb's recording of the page, and not with a page of its own.

1. The guest converter takes the same events in the same order. Its answer to a full snapshot is one UI change of rrweb's that adds a container element, a `div` with the class `rrm-guest`, under a parent and before a sibling that the caller names by their rrweb IDs, at a place and size the caller gives. The style sheet, the root wireframe's element as a `div`, and every element inside it follow as adds of their own, a parent before what is inside it.
2. Every node ID the converter makes is moved up by one amount, 2^42 unless the caller gives another, so that none meets an ID of rrweb's, which count up from 1.
3. Every rule of the style sheet holds only inside the container: each selector is written under `.rrm-guest`, the rule for `html` is left out, and the root's rule is for the root element inside the container. An at-rule is kept as it is.
4. A second full snapshot removes the container first, in the same UI change. After a full snapshot of rrweb's, which holds nothing the guest added, the caller says so, and the next full snapshot removes nothing.
5. A later event is converted as always, with its node IDs moved. A viewport resize is left out: the size of the page is rrweb's. A meta event is read and yields nothing.
6. When the element the container stands for moves or changes its size, the caller asks for an attribute change of the container's `style`.
7. `composePlugin()` is the record plugin that puts those events into rrweb's stream. It hands each to rrweb as a plugin event, and its `eventProcessor` returns the event it carries in its place, with rrweb's timestamp, so that no plugin event of the guest's reaches `emit`. It reads rrweb's events as they pass and changes none of them.
8. The plugin and the code that reads the canvas meet through one object on the page, kept under the symbol `Symbol.for('rrmobile.compose')`, so that they MAY come from two copies of the package. The object has a `version`, and a copy that finds another version does not join.
9. The plugin puts rrweb's class for a blocked element, and the class `rrm-compose-own`, on the elements Compose Multiplatform keeps beside its canvas: they hold the screen's texts and what a user types as HTML, which rrweb would record in clear. The guest's style sheet hides `rrm-compose-own` in a replay.

## What the replay cannot match

- A blur is replayed with the browser's blur and one color over it. What a platform's material does besides, to saturation and to each luminance, is not replayed, and glass does not bend what is behind it.
- The player's fonts differ from the device's. Lines break where the device broke them, but a line can be a little wider or narrower than it was.
- The browser adds `letterSpacing` after every letter and none before the first. A platform that adds space at the edges of a line draws the line a little further right.
- `fontStretch` draws narrower or wider letters only where the player's font has a narrower or wider face. Otherwise the letters keep their width.
- A lazily created list scrolls in steps, because its scrolling arrives as new positions and not as scroll events.
- An image whose URL no longer works shows an empty image box, or, in a browser that does not draw the `::before` of such an image, the browser's own sign for a broken picture. A server that answers with a picture of its own, such as one that says the picture was not found, has that picture shown.
- A `trim` cuts only the outline of a path. A filled path is drawn whole.
- An inline box with `center` or `textCenter` sits in the middle the browser works out from the letters, which can be a point or two from where the device put it.
- The shadow of an `elevation` is the one Android draws for a view in the middle of the screen. On the device it falls further down the lower the view is on the screen, so a view near the bottom shows less shadow above it than the replay draws, and a view near the top shows more.
- A player draws the replay at the size of its own frame, so most edges fall between two pixels and are drawn soft. Where one box covers another one exactly, such as a row over the actions behind it, a line of the covered box's color, one pixel wide and faint, can show at the edge.
- A recorded web page is drawn by the player's browser, not by the device's web view. A page the user zoomed shows at the scale the page itself sets.
