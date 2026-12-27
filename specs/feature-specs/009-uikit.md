---
title: "009: UIKit"
description: The iOS SDK records an app's own UIKit screens, alone or mixed with SwiftUI, with markers and identifiers for UIKit views, the layers an app adds, a placeholder for what a view draws in draw(_:), and the toolkit of each screen.
status: draft
platforms: [ios]
---

# 009: UIKit

The rules of [UIKit](/features/009-uikit), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 009, rule 3".

## Purpose

Many iOS apps are built with UIKit, and many mix UIKit and SwiftUI on one screen. The iOS SDK already walks the tree of UIKit views to reach SwiftUI, and records the UIKit views SwiftUI puts on the screen ([iOS](/platforms/ios#uikit-views)). An app's own UIKit screens need four things those rules leave open: markers and identifiers on a UIKit view, the layers an app adds to a view, what a view draws in `draw(_:)`, and the toolkit the meta event names. [Decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1) puts UIKit in v1 and leaves its markers and identifiers to this spec. The React Native SDK will record through the same rules.

## Behavior

### One tree

1. The SDK MUST record an app's own UIKit views by the rules for UIKit views of the [iOS](/platforms/ios#uikit-views) page, as it records the UIKit views that SwiftUI puts on the screen, and by the rules below. A hosting view on a UIKit screen is read as its display list, and a UIKit view inside SwiftUI is read in its place: a screen that mixes the two is one tree, and an `id` is unique across both.
2. A marker, a selector or an identifier on a UIKit view MUST hold for the SwiftUI views inside it, and a marker on a SwiftUI view for the UIKit views inside it, as it holds for any view inside ([Privacy](/api/privacy#which-control-wins)).
3. Children are recorded in the order they are drawn: the order of the sublayers of the view's layer, sorted by `zPosition` as Core Animation sorts them. A subview's layer is one of those sublayers, so a layer the app added can lie between two subviews.
4. A view from a storyboard or a XIB is recorded as the same view made in code. The SDK reads no storyboard.

### Markers

5. Each of the four [privacy controls](/api/privacy) has a marker for a UIKit view. Both ways below set the same value, the view's `rrClass`, a list of words:
   - in Swift: `view.rrBlock()`, `view.rrIgnore()`, `view.rrMask()` and `view.rrUnmask()` add the word `rr-block`, `rr-ignore`, `rr-mask` or `rr-unmask`, rrweb's class names. Each takes `false` to take the word off again: `view.rrMask(false)`.
   - in Interface Builder: the field `Rr Class` of the view's Attributes inspector, or the user-defined runtime attribute `rrClass`, holds the words, separated by spaces: `rr-mask`, or `rr-block rr-ignore`.
6. A word that is not one of the four, or not written in lowercase, is no marker and is ignored.
7. A UIKit marker is a value on the view. It puts no views of the SDK's own on the screen, as a SwiftUI marker does ([iOS](/platforms/ios#markers), rule 1). It is on the view itself, and holds for everything inside it.
8. Two words that conflict on one view, such as `rr-mask rr-unmask`, are two markers on the view itself. [Which control wins](/api/privacy#which-control-wins) decides between them.

### Identifiers

9. A UIKit view's identifier is its `accessibilityIdentifier` ([iOS](/platforms/ios#identifiers), rule 1), set in code or in the Identity inspector of Interface Builder.
10. `view.rrIdentifier(_:)` sets the view's accessibility identifier, as the SwiftUI modifier of the same name does, so one call serves an app's UI tests and its recordings.
11. `imageView.rrImageUrl(_:)` is the [image URL marker](/platforms/ios#image-urls) of a `UIImageView`. It takes a `URL?` or a `String?`, and `nil` takes it off. The URL goes to the picture the image view shows, unless that picture is small and in one color, as an icon an app shows while a picture loads or when it failed: such a picture is recorded with its pixels ([feature spec 005](/feature-specs/005-small-one-color-pictures)).

### The layers an app adds

12. A sublayer that is not the layer of a view is a layer the app added. The SDK MUST read such layers inside every view of the app's own that the iOS page records as a plain `view` (the last row of its table of UIKit views), and inside every layer read by these rules. A view of the app's own is a view of a class of the app's, the content view of a table cell, or a plain `UIView` that is not inside one of UIKit's controls, pickers or bars, unless a view of a class of the app's lies between. UIKit builds those from plain views of its own: a wheel keeps its fade in a gradient layer of one. The SDK MUST NOT read them inside a view the iOS page reads by a rule of its own, such as a text, an image, an input, a control, a blur or a web view: that rule reads what the view shows. Nor inside any other view of a class of Apple's: the layers there are UIKit's own, drawn as part of that view.
13. A layer is recorded by its class:

    | Layer                                                                                                                                  | Recorded as                                                                                                                                                                                                                                                                           |
    | -------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
    | `CALayer` with no `contents`, `CATransformLayer`, `CAScrollLayer`                                                                      | A `view` with what the layer says, as a plain view: background color, corner radius, border, opacity, clip, shadow, rotation and scale. Its sublayers are its children                                                                                                                |
    | `CAShapeLayer`                                                                                                                         | An `image` whose [`vector`](/format/wireframes#drawings) holds the layer's path, with its fill color and rule, stroke color, line width, cap, join and miter limit, and `trim` from `strokeStart` and `strokeEnd`. A dashed outline is recorded solid: the format has no dash pattern |
    | `CAGradientLayer` of the axial or radial type                                                                                          | A `view` with `backgroundGradient`, with the layer's colors and locations                                                                                                                                                                                                             |
    | `CAGradientLayer` of the conic type                                                                                                    | A `view` with `backgroundColor`, the gradient's first color ([Gradients](/format/wireframes#gradients), rule 3)                                                                                                                                                                       |
    | `CATextLayer`                                                                                                                          | A `text`, with the layer's string, font, size, color, alignment, wrapping and truncation. An attributed string gives spans, as in a `UILabel` ([iOS](/platforms/ios#text))                                                                                                            |
    | A layer whose `contents` is a `CGImage`                                                                                                | An `image` without its pixels, as the picture of a `UIImageView` that is not a template ([iOS](/platforms/ios#images)), fitted by `contentsGravity`, and left out where such a picture is                                                                                             |
    | `AVPlayerLayer`, `AVCaptureVideoPreviewLayer`                                                                                          | A placeholder labelled `video` or `camera`                                                                                                                                                                                                                                            |
    | `CAReplicatorLayer`, `CAEmitterLayer`, `CATiledLayer`, `CAMetalLayer`, `CAEAGLLayer`, and a layer that draws its own content (rule 18) | A placeholder labelled `drawing`                                                                                                                                                                                                                                                      |
    | A layer of a class of Apple's that is not public, such as a layer UIKit blurs with                                                     | Left out together with everything inside it                                                                                                                                                                                                                                           |

14. A layer of a class of the app's own is recorded as the public class it comes from, by the table. A view of the app's own whose layer is one of the table's classes, by `layerClass`, is recorded with what that layer draws behind its subviews: its path, its text, its picture or a placeholder, as the table says, or its gradient as the view's `backgroundGradient`. A view of Apple's whose layer is a shape, gradient, text, video or drawing layer is read the same way, without its contents: what UIKit put there is part of the view.
15. A layer's `mask` is a `clip` of the layer or view it masks: a `CAShapeLayer` whose path is a rectangle or a rounded rectangle gives `clip` with `borderRadius`, and any other mask gives `clip` at the box ([open question 8](/open-questions#format)). This holds for the mask of a view's layer and for `UIView.mask` too. One mask is read as what it shows: a `UILabel` or a `CATextLayer` with no background of its own, over a view or a layer that shows only a fill, one color or an axial or radial gradient, cuts the fill to its letters. The masked wireframe then holds that text, read by its own rules, with the fill as the text's `color` or `colorGradient` ([For text and inputs](/format/wireframes#for-text-and-inputs)) in place of the text's own colors. The gradient keeps its place on the screen: its positions are given in the text's box. The masked wireframe keeps its opacity, transform and blur, and loses its background, border, shadow and clip: they show only through the letters.
16. A layer that is hidden, fully transparent or without size is left out together with everything inside it.
17. A layer, like a view, is recorded at its model values. An animation on it is not recorded: a layer that moves is recorded where its animation ends, and one that turns without end is recorded still.

### Drawing in code

18. A view has drawing of its own when its class, or a class between it and the first class of Apple's, overrides `draw(_:)`. A layer has drawing of its own when its delegate draws in `draw(_:in:)` and is not a view, or when its class overrides `draw(in:)`. A class made while the app runs, as Kotlin makes the ones an app writes in it, is the app's when a method of its own is code of the app's. With none it is what its superclass is, as the class that key-value observing puts in front of a view's own.
19. Such a view is recorded with a placeholder labelled `drawing` in its bounds, in front of its background and behind its subviews. It keeps its own style, its added layers and its subviews. So is a view whose layer is a `CAMetalLayer`, a `CAEAGLLayer` or another layer the table records as a drawing. Such a layer, added to a view, is a placeholder labelled `drawing` in its bounds.
20. A view of a class the iOS page reads by a rule of its own, such as a `UILabel` or a `UIImageView`, is read by that rule even when the app's subclass of it draws in `draw(_:)` or `drawText(in:)`.
21. The SDK MUST NOT call `draw(_:)`, `draw(in:)` or `draw(_:in:)` itself, and MUST NOT read the pixels a view or a layer drew.

### The toolkit

22. The meta event's `toolkit` is `swiftui` when a view read for the snapshot it opens is a hosting view of the app's SwiftUI inside the view controller in front, and `uikit` otherwise. The view controller in front is found as for a screen's name ([iOS](/platforms/ios#screen-names), rule 5); with none in front, every view read counts. A screen that is leaving, such as a SwiftUI screen popped off a UIKit one while it slides away, does not count. Nor does a hosting view that UIKit uses for a control of its own, such as the stepper of iOS 26 ([iOS](/platforms/ios#how-a-screen-is-read), rule 4).
23. Each meta event names the toolkit of the snapshot it opens, so a new screen name, which brings a meta event and a full snapshot ([iOS](/platforms/ios#screen-names)), brings that screen's toolkit. A SwiftUI view that comes onto a UIKit screen without a new meta event changes the toolkit at the next one.

### Interface Builder

24. The SDK MUST declare `rrClass` as an inspectable property of `UIView`, so Interface Builder shows the field for every view and the runtime attribute finds it.
25. The API stays Swift only: `rrClass` is visible to Objective-C so that Interface Builder can set it, and no other API is.

### Text views

26. A `UITextView` that cannot be edited and shows text is a `view` that scrolls ([iOS](/platforms/ios#scrolling)), with the text view's own style. Its text is a `text` inside it, in the box its lines are laid out in: inside `textContainerInset`, and inside the `lineFragmentPadding` at each end of a line. In place of the text, an empty text view is a plain view, as before.
27. A text container with `exclusionPaths` lays some lines out shorter, beside the shapes. Its text is then one `text` for each run of lines that begin and end in the same places, in the order of the text, each with its own box and line breaks. The SDK lays the text out again in a text container of its own with the same size, exclusion paths, line padding and number of lines.
28. A text container that is one of several of one layout manager, as in text that runs on from one column into the next, shows only its own part of the text: the characters the layout manager put in it. A text view on TextKit 2 has one text container. The SDK MUST NOT ask such a view for its `layoutManager`, which moves it to TextKit 1.
29. The views the app put inside a text view are read as its children, over its text, as in any view that scrolls. The views UIKit puts there itself to draw the text, the selection and the like are left out.

### Controls that UIKit draws

30. The background of a `UISearchBar` is a picture that UIKit makes. It is not recorded, and no empty image stands in its place. A bar that the app gave a `barTintColor`, in a style with a background, is a view in that color there. A background picture of the app's own is read as any other picture.
31. The tokens of a `UISearchTextField` are recorded: the background and the picture of each as any other view, and its text as a `text`. That text is a part of what was typed, and is masked as the field's value is: by `maskAllInputs` and `maskInputOptions`, through `maskInputFn`, and by the markers and selectors around the field. While the field holds tokens it shows no placeholder, and none is recorded.
32. A `UIPasteControl` is drawn by the system outside the app, and holds nothing the SDK can read. The SDK MUST record what its `configuration` says, and MUST NOT read the clipboard: a view in its background color, with its corners, its picture and its title as UIKit shows them, and as opaque as the view that UIKit dims while there is nothing to paste. The [iOS page](/platforms/ios#controls), rule 16, gives the colors, the corners and the sizes.
33. From iOS 26 UIKit puts glass behind some of its views, such as a search field and the cancel button of a search bar, outside their subviews. The SDK records that glass on the view, as it records other glass ([iOS](/platforms/ios#blur), rule 8), with the corners of the glass.

### Icon fonts

34. An icon font draws pictures in place of letters, and the replay does not have the app's fonts. A text whose every character is one of Unicode's private use characters (U+E000 to U+F8FF, U+F0000 to U+FFFFD and U+100000 to U+10FFFD), which have no meaning of their own, MUST be recorded as an [image](/format/wireframes#image) with a [drawing](/format/wireframes#drawings) of the letters' outlines, in place of the `text`.
    - The SDK lays the letters out in the text's box with the system's own text layout, and takes each letter's outline from its font (`CTFontCreatePathForGlyph`). Each run of letters in one color is one path, filled with that color. A `UILabel` draws its lines in the middle of its height, and the outlines are placed there; any other text draws them from the top of its box.
    - The image has the text's box, grown to hold a letter that reaches outside it. A text that is cut off at its box (`clip`) keeps its box. Of the text's style only `opacity`, `transform` and `blur` are kept.
    - A masked text stays a `text` and is masked like any other ([Privacy](/api/privacy)): the drawing is made only where the text is not masked. `maskTextFn` is not called for a text that is recorded as a drawing.
    - A text with any other character, a text that was cut short, a letter its own font has no shape for (the system draws it in another font), and outlines longer than a drawing may be ([Wireframes](/format/wireframes#drawings), rule 7) stay a `text`.
    - This covers every text the SDK reads from a string: a `UILabel`, a text view, a SwiftUI `Text` and a paragraph of React Native ([React Native views](/feature-specs/010-react-native-views)). The placeholder bars of a SwiftUI text (`redacted`) are not letters of an icon font and are recorded as before.

## Format and API

- The [wireframe format](/format/wireframes) does not change. In the [meta event](/format/events#meta), `toolkit` on iOS is `swiftui` or `uikit`.
- [iOS](/platforms/ios): the rules above join the page as its rules for UIKit screens, in place of the sentences that say they are not written yet: in Scope, in Markers (rule 3), in UIKit views (rule 4), in the meta event's table and in To be decided. Rules 30 to 33 join it as Controls, rules 16 and 17, Inputs, rule 7, and Blur, rule 10.
- New public API of the recorder: `UIView.rrBlock(_:)`, `UIView.rrIgnore(_:)`, `UIView.rrMask(_:)`, `UIView.rrUnmask(_:)`, `UIView.rrClass`, `UIView.rrIdentifier(_:)` and `UIImageView.rrImageUrl(_:)`.
- [rrweb parity](/api/rrweb-parity): the rows of `blockClass`, `ignoreClass` and `maskTextClass` say that a UIKit view's `rrClass` takes rrweb's class names. The record options do not change.

## Errors and edge cases

- An app that sets the runtime attribute `rrClass` in a storyboard but does not link the SDK stops when the storyboard loads: UIKit finds no such key. That is the app's error; the SDK cannot catch it.
- A view that redraws in `draw(_:)` on every frame records nothing new: its placeholder does not change.
- A `CAShapeLayer` filled or outlined with a gradient, through a gradient layer it masks, is recorded as the gradient layer clipped by the shape at its box (rule 15).
- A `UILabel` subclass that draws more than its text in `drawText(in:)`, or moves its text in from its edges there, is recorded as its text in the label's box (rules 20 and 21). The SDK does not know what the label drew there, or where.
- A line that an exclusion path cuts in two is two pieces, each a `text` of its own (rule 27). The pieces of one line are not joined.
- A text view whose text flows around exclusion paths is laid out again on TextKit 1 (rule 27). Where TextKit 2 breaks a line elsewhere, the replay breaks it where TextKit 1 did.
- A text cut to the letters of a mask keeps the mask's font and lines, and the mask's place in the masked view (rule 15). A view filled with a picture, or one that holds other views, is still clipped at its box.
- A `CATextLayer` whose font is given by name is recorded with that name's family where it is one of the system's ([iOS](/platforms/ios#fonts)), and in the default font otherwise.
- A layer whose `contents` is not a `CGImage`, such as an `IOSurface` of a video frame, is a placeholder labelled `drawing`.
- A layer the app adds to a view of Apple's, such as a gradient inside a `UIStackView`, is not recorded (rule 12). The app can put it in a plain `UIView` instead.
- A layer added to a view the iOS page reads by a rule of its own, such as a gradient behind the text of a `UILabel`, is not recorded (rule 12).
- A view controller's view that UIKit moves while it presents or pushes another is recorded as it moves, as any view is.
- A cell that UIKit uses again for another row keeps its `id`: it is the same view.
- A search bar with no `barTintColor` has no background in the replay (rule 30): UIKit's own background is a picture whose color the SDK does not know.
- The title of a paste control is UIKit's own word for Paste in the language the app runs in (rule 32). A release or a language in which the system words the control otherwise is replayed with UIKit's word. Its picture is the symbol iOS 26.5 shows, `doc.on.clipboard`; a release that shows another is replayed with that one.
- A paste control that the app made larger than it needs keeps its title and its picture in its middle, at their own size.
- A button with prominent glass, which UIKit fills with the tint, and one with clear glass are recorded as glass (rule 33): UIKit does not say which glass a button has. The title of a prominent glass button can then be hard to read in the replay.

## Out of scope

- Recording what `draw(_:)` draws as paths, as Android does with drawing code ([feature spec 003](/feature-specs/003-drawings-made-in-code)). Core Graphics could draw into a context of the SDK's own that writes each call down; that is a later feature.
- The copies a `CAReplicatorLayer` draws and the particles of a `CAEmitterLayer`.
- Animations of layers, and the presentation layer.
- An Objective-C API.

## Acceptance checks

- [ ] A `UILabel` in an icon font that shows one private use character is an `image` with a `vector` of one path, filled with the label's color, in the middle of the label's height, and has no `text`.
- [ ] Two such letters in two colors are two paths, each in its own color.
- [ ] The same label with a mask marker is a masked `text`, with no `vector`.
- [ ] A label with an icon letter and a word, and a label whose font has no shape for its letter, stay a `text`.

Each check maps to a row of the example app's UIKit catalog and, later, a conformance scenario.

- [ ] Given a UIKit screen with no SwiftUI on it, the meta event has `toolkit: "uikit"`; given a SwiftUI screen pushed on it (NAV-21), the next meta event has `toolkit: "swiftui"`; and when that screen is popped, the meta event of the UIKit screen has `toolkit: "uikit"` again.
- [ ] Given `view.rrMask()` on a UIKit view (SDK-02), its texts and inputs are masked, and the same view marked `rr-mask` in a storyboard (SDK-U01) is masked the same way.
- [ ] Given `rrClass` = `rr-block rr-ignore` on a view, the view is a placeholder labelled `blocked`.
- [ ] Given `view.rrMask(false)` on a view marked `rr-mask` in a storyboard, the view is not masked.
- [ ] Given a SwiftUI view inside a UIKit view marked `rrBlock()` (PLC-09), the SwiftUI view is blocked.
- [ ] Given a `CAShapeLayer` ring whose `strokeEnd` is its value (PRG-51), the recording holds an image with a `vector` whose `trim` ends at that value.
- [ ] Given axial, radial and conic `CAGradientLayer`s (GFX-U01), the first two are views with `backgroundGradient` and the third a view with `backgroundColor`.
- [ ] Given a `CATextLayer` (TXT-U04), the recording holds a text with its string, size and color.
- [ ] Given a view that overrides `draw(_:)` and has a subview (GFX-07), the recording holds a placeholder labelled `drawing` behind the subview, and the view's background.
- [ ] Given such a view whose class was made while the app runs, as a `UIView` written in Kotlin is (PLC-01 of the Kotlin Multiplatform app), the recording holds the same, and the layers the app adds to it.
- [ ] Given a `UILabel` subclass that overrides `drawText(in:)` (TXT-54), the label is a text.
- [ ] Given a gradient view masked by a label (TXT-12), the recording holds a text with the label's letters and `colorGradient`, and no gradient box.
- [ ] Given a text view with `textContainerInset` of 16 points on every side (TXT-U02), its text lies 16 points in from its top and its leading edge, and is 32 points narrower than the view. Given the default `lineFragmentPadding` of 5 points, the text lies 5 points further in.
- [ ] Given a text view whose text flows around a box (TXT-U02), the recording holds the box and one text for the lines beside it and one for the lines below it.
- [ ] Given one text in two columns of one layout manager (TXT-U02), the first column's text and the second's run on from each other, and neither runs past its column.
- [ ] Given a `CAEmitterLayer` (GFX-U02), the recording holds a placeholder labelled `drawing` in its bounds.
- [ ] Given a layer masked by a circular `CAShapeLayer` (GFX-02), the recording holds a view with `clip`.
- [ ] Given `imageView.rrImageUrl(url)` on a network picture (GFX-03), the image has that URL as `src`, with the query string cut by `transformImageUrlFn`.
- [ ] Given a card loaded from a XIB (LAY-U01), it is recorded as the same card made in code.
- [ ] Given a search bar in the prominent style with the bookmark and cancel buttons (INP-U01), the recording holds no image without a `src`, the search field is glass with round ends, and on iOS 26 the cancel button is a circle of glass.
- [ ] Given a search field with two tokens (INP-U01), the recording holds both tokens with their texts masked as the field's value, and no placeholder.
- [ ] Given three paste controls (INP-U03), each is a view in its color and corners that holds the picture, the title "Paste" or both, as its display mode says, and is dimmed while the clipboard holds no text.
