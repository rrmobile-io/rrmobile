---
title: "011: Flutter screens"
description: The Flutter SDK reads a screen by having Flutter paint it into a recorder of its own, and turns what is painted into wireframes — boxes, texts, inputs, controls, pictures, icons, drawings and scrolling views — with no class of Material or Cupertino.
status: draft
platforms: [flutter]
---

# 011: Flutter screens

The rules of [Flutter screens](/features/011-flutter-screens), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 011, rule 3".

## Purpose

Flutter draws every screen itself, so no native SDK can record one: to Android and iOS a Flutter screen is one surface. [Decision 0033](/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it) says how the Flutter SDK reads it: it has Flutter paint the screen again, into a recorder that keeps what is painted as structure. These are the rules of that reading. The [Flutter page](/platforms/flutter) has the API and what a developer sees of it.

## Behavior

### Painting into a recorder

1. The SDK MUST read a screen by calling `paint` on the render object of the app's view, with a `PaintingContext` and a `Canvas` of its own. Both write down the calls they get and draw nothing.
2. The reading MUST NOT make a picture recorder, a picture, an image, a scene or a layer that reaches the engine, and MUST NOT add, remove or change a layer of the app's. Where a render object keeps the layer a call gives back, the context gives back the layer the render object passed in, so it keeps what it had. Where Flutter's types need a layer and none was passed in, the context makes one that is never put in a tree. Every `paint` is handed the offset Flutter itself hands it: zero for a repaint boundary and for what is inside an opacity, with the move on the canvas instead. A render object that writes its offset into a layer it keeps, as the target and the follower of a `LayerLink` and a shader mask do, then writes what is there already. A `RenderAnnotatedRegion`, which makes a new layer each time it paints, is not asked to paint: what is inside it is painted without it.
3. A reading MUST run only when Flutter is not building, laying out or painting: after a frame's own work is done, or when no frame is scheduled.
4. A render object that the reading reaches through `paintChild` is painted by calling its `paint` with the same context. Repaint boundaries are painted like any other: the reading does not use the layers Flutter kept for them.
5. When a render object's `paint` throws, that render object and what it had not painted yet are left out, the canvas goes back to the state it had before the call, and the reading goes on. Nothing is reported for it.
6. What is not painted is not recorded: a route under an opaque one, a child that is off stage, a tab that is not shown, the part of a list that is not built, a widget with an opacity of 0.
7. A box that is not laid out is left out, with what is inside it. A box with no width or no height shows nothing itself; what is inside it is recorded by the other rules, since Flutter paints it.

### From render objects to wireframes

8. A render object becomes a wireframe when it shows something or means something by rules 9 to 14. Its box is its size, at the place its parent painted it. A render object that is not a box, such as a sliver, has the bounds it paints in.
9. These render objects are read from their own properties, and what they draw on the canvas themselves is not recorded a second time:
   - `RenderParagraph` is a `text` ([Text](#text)), or an icon ([Icons](#icons));
   - `RenderEditable` is an `input` ([Inputs](#inputs));
   - `RenderImage` is an `image` ([Pictures](#pictures));
   - `RenderDecoratedBox` whose decoration is a `BoxDecoration` or a `ShapeDecoration` is a `view` with that decoration as its style ([Boxes](#boxes)). A decoration of any other class is recorded by rule 11;
   - `RenderPhysicalModel` and `RenderPhysicalShape` are a `view` with their color as `backgroundColor`, their shape as `borderRadius`, their elevation as `elevation`, and `clip` when they clip;
   - a render object that shows a native view is recorded by [feature spec 012](/feature-specs/012-flutter-on-android-and-ios).
10. What a render object asks the context for is recorded on its wireframe, whatever its class:
    - a clip to a rectangle, a rounded rectangle, an oval or a rounded superellipse is `clip`, with the `borderRadius` of the shape. An oval is recorded as the rounded rectangle closest to it. A clip to a path is recorded as the rounded rectangle closest to it too: the path's bounds, with the radius found by asking the path which points near each corner it holds. A clip that drawing code puts on its canvas cuts that render object's drawing, and not the wireframes of its children;
    - a transform that turns or resizes is `transform`, with the `rotation`, `scaleX`, `scaleY` and the origin that give the same result. A transform that only moves is in `x` and `y`. Turning in three dimensions and a slant are left out: the wireframe is recorded as it is laid out;
    - a transparency is `opacity`. A render object that keeps its transparency in a layer of its own, as `RenderOpacity` and `RenderAnimatedOpacity` do, is read from that layer;
    - a backdrop filter that blurs is `backdropBlur`, and an image filter that blurs is `blur`, each as twice the filter's sigma ([feature spec 006](/feature-specs/006-blur)). Any other filter, a shader mask and a color filter are left out, and what is inside is recorded without them.
11. What any other render object draws on the canvas is recorded as a [drawing made in code](/feature-specs/003-drawings-made-in-code): `RenderCustomPaint`, the render objects of Material and Cupertino that are private to them, such as the one that draws a slider or ink, and render objects of the app and of libraries ([Drawings](#drawings)). What it draws before its first child is behind its children and what it draws after its last child is over them; what it draws between two children is a drawing of its own between those two, so the order on the screen is kept: the thumb of a segmented control is over its dividers and under its labels.
12. A render object with an [identifier](/platforms/flutter#identifiers) or a [marker](/platforms/flutter#markers) is always a wireframe. So is one that is a [control](#controls), and one that scrolls ([Scrolling](#scrolling)).
13. A render object that shows nothing by rules 9 to 12 is left out, and the wireframes of what it paints take its place in the wireframe around it, in the same order. `RenderPadding`, `RenderFlex`, `RenderPositionedBox` and every other render object that only lays out, listens or tells accessibility are left out this way.
14. The root wireframe has one child for the app's view: a `view` of the view's size, which holds everything else.

### Order, position and IDs

15. The children of a wireframe are in the order they are painted, which is back to front.
16. `x` and `y` are where the render object is painted, measured from the wireframe around it, with every move that painting applied on the way. `width` and `height` are the size it is laid out at.
17. A wireframe keeps its `id` for as long as its render object lives. A render object that moves in the tree, as one with a `GlobalKey` can, keeps its ID.
18. A render object that becomes more than one wireframe, such as a box with a drawing behind its children and one over them, gives each an ID that stays the same while it keeps that part.
19. An ID is never used again in a recording, also after its render object is gone.

### Boxes

20. A `BoxDecoration` is recorded as: `color` as `backgroundColor`; a `LinearGradient` or a `RadialGradient` as `backgroundGradient`, and any other gradient by its first color. A linear gradient that repeats or mirrors beyond its two ends is recorded as one gradient over the whole box with its stops repeated, when that is 40 times or fewer; a border whose sides are alike as `borderWidth` and `borderColor`; `borderRadius` as `borderRadius`, and the shape `BoxShape.circle` as a radius of half the shorter side; the first box shadow as `shadow`, with `blur` as twice the sigma Flutter blurs it with, which is the unit of the [format](/format/wireframes#shadow).
21. A border whose sides differ is recorded as a drawing of the sides that have a width, over the box.
22. A `ShapeDecoration` is recorded the same way where its shape is a `RoundedRectangleBorder`, a `RoundedSuperellipseBorder`, a `ContinuousRectangleBorder`, a `StadiumBorder`, a `CircleBorder` or an `OvalBorder`, each as the rounded rectangle closest to it. Any other shape is recorded by rule 11.
23. A picture in a decoration is an `image` in the box, as its first child. Its address is read as [Pictures](#pictures) says.
24. A decoration in the position `foreground` is recorded as a `view` over the children: the last child of the render object's wireframe.

### Text

25. A `text` holds the plain text of the paragraph, the style of its first letter as its `style`, and a span for each run that looks different. The style properties are those of the [format](/format/wireframes#for-text-and-inputs) that a `TextStyle` has: color, a gradient of its foreground where Flutter gives one, size as it is drawn after text scaling, weight, slant, family, line height as size times `height`, letter spacing, decoration with its style, color and thickness, and the first shadow.
26. `textAlign` is the side the lines are on: `start` and `end` are recorded as `left` or `right` by the paragraph's direction.
27. `lineBreaks` holds where each line after the first begins, as the paragraph was laid out.
28. A text that Flutter cut short with an ellipsis is recorded as its whole text with `clip` set: Flutter does not say where it cut. A text that is cut at the edge of its box has `clip` set too.
29. A span that is a link, one with a gesture recognizer, has `link`.
30. A widget among the letters, a `WidgetSpan`, is an [inline box](/format/wireframes#inline-content) at its character, with the wireframes of the widget as its children, when the paragraph showed it.
31. A text that is selectable is a `text`. Its selection, its handles and its magnifier are not recorded.

### Icons

32. A paragraph whose letters are all in a private use area of Unicode is an icon ([decision 0035](/architecture/decisions/0035-icon-fonts-in-flutter)). It is an `image` the size of the paragraph, not a `text`.
33. The SDK reads the outline of each letter from the font file of the letter's family, which it finds in the app's font manifest and loads from the app's assets. It reads fonts with TrueType outlines (`glyf`) and with CFF outlines, and finds a letter's glyph through the font's character map. A font is read once in a process, when its first icon is recorded, and a letter's outline is kept.
34. The outline is recorded as the image's `vector`: one path per letter, in points, placed where the paragraph drew the letter, with the icon's color as `tint`. Rules 4 and 5 of [feature spec 001](/feature-specs/001-vector-drawings) hold.
35. Until a font is loaded, its icons are images with no `vector`. When it is loaded they are sent again in a UI change.
36. When the outline cannot be read, by a font that is not in the manifest, that is in another form or that is drawn with a font variation, the icon is recorded with its pixels, as [small one-color pictures](/feature-specs/005-small-one-color-pictures) are on iOS, when all of these hold:
    - its width and its height are each no more than `inlineIconSize` points, and `inlineIconSize` is not 0;
    - its letters have one color, and no shadow, gradient or decoration;
    - it is not inside a blocked widget, and not masked.

    The SDK then draws the letters of that one paragraph, in their font, size and color, into a picture of its own, with no more pixels on a side than `inlineIconSize` times the view's pixels per point, and records it as a PNG in a `data:` URL in the image's `src`. A URL longer than the option [`maxInlineIconLength`](/api/options#images), 10,000 characters by default, is left out. `transformImageUrlFn` is not called for it. The picture is made once for each look, a font, its letters, their size and their color, and kept; until it is made the image has no `src`, and then it is sent in a UI change. The SDK MUST NOT draw anything else into a picture: not a widget, not a layer, not the screen, and no other text. An icon that is recorded neither way is an image with no `src` and no `vector`.

37. Masking does not change an icon: it is a picture. Inside a blocked widget it is not recorded.

### Inputs

38. A `RenderEditable` is an `input`. Its `value` is the text of the field's controller, its `inputType` follows the [table of the Flutter page](/platforms/flutter#inputs), and it has `focused` while the field has the focus. Its style is the style of the typed text.
39. The cursor, the selection and the text Flutter draws for a password are not recorded.
40. What is around the typed text, such as a label, a hint, an outline and icons, is recorded by the other rules, beside the input.

### Controls

41. A render object is a control when what it tells accessibility says so, by the [table of the Flutter page](/platforms/flutter#controls). The SDK asks the render object itself, with `describeSemanticsConfiguration`, and does not need accessibility to be on.
42. The control's wireframe holds what the render object and everything inside it show, by the other rules ([feature spec 002](/feature-specs/002-controls-as-they-look)).
43. A render object inside a control that says the same again is not a second control.
44. `checked` is what the render object says. A slider's `value` and a progress indicator's `value` follow the [Flutter page](/platforms/flutter#controls).
45. What a progress indicator holds is read when it appears, once more one second later, and whenever its value or its size changes, and kept in between ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).

### Pictures

46. A `RenderImage` is an `image` with the `fit` of its `BoxFit`. A `RenderImage` that holds no picture yet is an image too.
47. Its `src` is the address of the `Image` widget's provider when that is a `NetworkImage`, or another provider that gives a string `url`, also inside a `ResizeImage`; the `url` of an `RRImageUrl` around it wins. `transformImageUrlFn` is called for it. Every other picture has no `src`.
48. The SDK MUST NOT read the pixels of a picture.

### Drawings

49. The canvas writes down rectangles, rounded rectangles, rounded superellipses, ovals, circles, arcs, lines, points and paths, with the paint's color, its style, its stroke width, cap, join and miter limit, and with the moves, turns, scales and clips around them, as [feature spec 003](/feature-specs/003-drawings-made-in-code) says.
50. Flutter does not give the segments of a path. The SDK follows each contour of a path and records points along it: a straight part as its two ends, and a curve as points no further than 0.25 points from it. A path of more than 2,000 such points is left out.
51. A drawing that is one rectangle, one rounded rectangle or one circle, filled or outlined in one color, is recorded as a `view` at the shape's place with `backgroundColor` or `borderWidth` and `borderColor`, and `borderRadius`, not as an image. When it is filled, lies behind the children and covers the render object's whole box, it is the background of the render object's own wireframe.
52. What is drawn before the render object paints its first child is behind its children, and what is drawn after its last is over them ([feature spec 003](/feature-specs/003-drawings-made-in-code), rule 5).
53. A paragraph, a picture, an image, vertices and an atlas drawn on the canvas are left out. A shape painted with a shader is recorded in the paint's color when the code set one, and left out when it did not. A shadow drawn on the canvas, and a shape drawn with a mask filter, which is how Flutter draws a blurred shadow, are left out. A shape drawn with a blend mode that only cuts into what is there, `clear`, `dst`, `dstIn` or `dstOut`, is left out.
54. A layer the drawing code opens with a transparency applies it to every color drawn in it.

### Scrolling

55. A viewport with one child that is laid out whole, as `SingleChildScrollView` builds, is a [scrolling wireframe](/format/wireframes#scrolling): `scrollX` and `scrollY` are how far the child is painted before the viewport's start, and `contentWidth` and `contentHeight` are the child's size.
56. A viewport of slivers is a `view` with `clip`. What it paints is recorded where it is painted.

### Privacy

57. The [privacy](/api/privacy) rules hold as on every platform: block, ignore, mask and unmask by marker, by selector, by keyword and by pattern, and the order in which they win. What an ignore marker holds of a text field and of a `RangeSlider` is on the [Flutter page](/platforms/flutter#markers).
58. A marker and an identifier belong to the first render object that the widget's element or an element inside it holds.
59. A blocked render object is a placeholder labelled `blocked`, and is not painted: its painting code is not run.
60. What is inside a `SensitiveContent` whose `sensitivity` is `sensitive` is masked, on every platform, as if `RRMask` were around it. `RRUnmask` inside it wins, as inside a mask. Nothing outside it is masked for it, though Flutter then marks its whole view on Android ([feature spec 012](/feature-specs/012-flutter-on-android-and-ios), rule 55).

### Pages that open and close

61. A `SnapshotWidget`, with which Material moves a page while a route opens or closes, draws a picture of its child in place of the child. The SDK MUST read the child as it is drawn without the picture, through the widget's own painter, and MUST NOT have the widget make its picture.

## Format and API

- The [wireframe format](/format/wireframes) gains nothing. `platform` is `flutter` in the [meta event](/format/events#meta), which gains Flutter's own field `os`.
- [Flutter](/platforms/flutter): the Dart API, the markers and what a developer sees.
- [Drawings made in code](/feature-specs/003-drawings-made-in-code) and [Controls as they look](/feature-specs/002-controls-as-they-look) hold for Flutter.

## Errors and edge cases

- Painting code that changes the app's state when it runs changes it once more for each reading. Flutter may call it any number of times itself.
- A render object of a library that looks at the type of its context or its canvas, and fails when it is not Flutter's own, is left out by rule 5.
- A widget that paints its child twice, or somewhere else than in its own `paint`, is recorded where it is painted first.
- A widget shown with a `Hero` flight, a route transition or any other animation is recorded as it is at each reading.
- A `CustomPaint` that draws only text has nothing recordable left, and is a placeholder labelled `drawing` ([feature spec 003](/feature-specs/003-drawings-made-in-code), rule 7). One that draws only pictures is an image with no `src`.
- A drawing that reaches outside its render object's box is an image as large as what was drawn, placed where it was drawn.
- A widget shown through a `SnapshotWidget`, as Material's page transition on Android shows a route while it moves, is a picture for that time and is not recorded until the transition ends.
- A keyword in an identifier masks the texts of the widget that has the identifier, and the texts inside it as far as each widget on the way has one child. Under a widget with several children, such as a `Column`, a text needs the identifier itself or a mask marker.
- An unmask marker shows a password only when the field is alone in it: everything else recorded inside the marker is a box or a drawing. A label, a hint or any other text, another input, a picture or a placeholder inside the marker keeps the password masked ([Markers](/platforms/flutter#markers), rule 6).
- A text drawn with a `foreground` paint that is not a gradient Flutter gives is recorded in the paint's color.
- A curve drawn in code replays as short lines. At the size of an icon or a control they cannot be told from the curve.
- A shape cut out of another with a blend mode, as Material draws the border of an outlined field around its label, is recorded without the cut.
- Two views in one app: only the first is read.

## Out of scope

- Native views, native screens and web views: [feature spec 012](/feature-specs/012-flutter-on-android-and-ios).
- Reading Flutter's layers, its semantics tree or its widget inspector. The reading uses none of them.
- Shaders, shader masks, color filters, blend modes and image filters other than a blur.
- The pixels of anything, except an icon by rule 36.
- Recording a list of slivers with scroll events.
- Reading only the parts of a screen that changed. Every reading paints the whole screen.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a screen with a `Text`, a `Container` with a color, a border and rounded corners, and an `Image.network`, the SDK emits a text, a view with that style and an image with the address, in the order they are painted.
- [ ] Given a `Column` in a `Padding` in a `Center` with one `Text`, the SDK emits one text and no view for the three.
- [ ] Given two routes, the upper one opaque, the SDK emits nothing of the lower one.
- [ ] Given a `Text` of three lines, the SDK emits `lineBreaks` with two offsets, where the device broke the lines.
- [ ] Given a `Text.rich` with a bold word and a link, the SDK emits one text with two spans, the second with `link`.
- [ ] Given a Material `Checkbox`, a Cupertino one and one the app drew with `CustomPaint` inside `Semantics(checked: true)`, the SDK emits three checkboxes with `checked`, each holding a drawing, and a tap on one emits an input event.
- [ ] Given a `Slider` at half its track, the SDK emits a slider with `value` 0.5.
- [ ] Given a `CircularProgressIndicator` with no value, the SDK emits a progress with `shape: circular` that holds a drawing, and emits no UI change while only its animation runs.
- [ ] Given a `TextField` with `obscureText`, the SDK emits an input with `inputType: password` whose value is masked.
- [ ] Given an `Icon` of Material Icons and one of Cupertino Icons, the SDK emits two images with `vector` and a `tint`, and no `src`.
- [ ] Given a `CustomPaint` that draws a line, a circle and a path with a curve, the SDK emits an image whose `vector` has three paths.
- [ ] Given a `ColoredBox`, the SDK emits a view with `backgroundColor`, not an image.
- [ ] Given a `SingleChildScrollView` scrolled by 120 logical pixels, the SDK emits a view with `scrollY: 120`, and a scroll event when it moves.
- [ ] Given a `ListView` of 1,000 rows, the SDK emits only the rows that are painted, and UI changes when it scrolls.
- [ ] Given a widget in `Opacity(opacity: 0.5)`, `Transform.rotate` and `ClipRRect`, the SDK emits views with `opacity`, `transform` and `clip`.
- [ ] Given `RRBlock` around a `CustomPaint`, the SDK emits a placeholder labelled `blocked` and does not run the painter.
- [ ] Given `Key('pay')` on a button, the SDK emits a wireframe with the identifier `pay`, and `blockSelector: ['pay']` blocks it.
- [ ] Given a render object whose `paint` throws, the SDK emits the rest of the screen and reports nothing.
- [ ] After any reading, the app's layer tree is what it was, and the next frame draws as it would have.
- [ ] Given an app that imports Material only from `package:flutter/material.dart`, and one that imports it only from `material_ui`, the SDK emits the same wireframes for the same screen.
- [ ] Given a route that opens with Material's page transition, each reading on the way holds the widgets of the two pages and no image in place of a page.
- [ ] Given a `SensitiveContent` around one text and another text beside it, the first is masked and the second is not.
- [ ] Given a text field with a hint and a counter, and a `RangeSlider`, inside `RRIgnore`, when their values change, no event names them or anything inside them, and a text beside them under the same marker still changes.
- [ ] Given a `Slider` and a `RangeSlider` with labels inside `RRIgnore`, when a thumb is dragged, no UI change and no input event is recorded, and a full snapshot on the way holds no bubble. With no marker, the bubble is recorded.
