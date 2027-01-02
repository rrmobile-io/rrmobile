---
title: "010: React Native views"
description: The Android and iOS SDKs read the views React Native draws itself, by their class names and with no dependency on React Native — its text, its two identifiers, its clipping, its images and expo-image's, its border layer and the views it recycles.
status: draft
platforms: [android, ios, react-native]
---

# 010: React Native views

The rules of [React Native views](/features/010-react-native-views), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 010, rule 3".

## Purpose

React Native draws its screens with Android Views and UIKit views, which the native SDKs record ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)). A few of its views do not look like the views of the platform: its text draws itself, with no `TextView` or `UILabel`, and its identifiers are kept where the native rules do not look. Without these rules a React Native screen is recorded with every text as a placeholder. [Decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges) puts this reading in the native SDKs, so that the React Native SDK has no capture code ([React Native](/platforms/react-native), rule 1).

## Behavior

### Finding React Native's views

1. The SDKs MUST find React Native's views by their class names, and MUST NOT depend on React Native or link to it. A class that is not there, or that lacks a member these rules read, is read by the native rules, as any other view.
2. What these rules read through reflection or key-value coding MUST be read on the main thread, as the rest of the screen is, and a failure MUST be caught: the view is then read by the native rules.
3. The rules hold for React Native 0.87 and later, the New Architecture only. A view of the old architecture is read by the native rules.

### Text

4. On Android, a `com.facebook.react.views.text.ReactTextView` is a `TextView`, and is read as one ([Android](/platforms/android)).
5. On Android, a `com.facebook.react.views.text.PreparedLayoutTextView`, the text view of React Native 0.89, MUST be recorded as a text, as a `TextView` with the same layout would be: its text, its spans, its lines and its box. The text is the one its `getText()` returns, and the lines, the spans and the paint are those of the `android.text.Layout` it draws.
6. The SDK MUST find that layout by its type, not by a name: the view holds an object of the class `PreparedLayout`, which holds the `Layout`. A minified app may rename the members but keeps the class `PreparedLayout`.
7. The text is drawn at the view's padding, moved down by the `verticalOffset` of the prepared layout when it has one. The box of the text wireframe is that of the lines. A view whose `getOverflow()` returns `hidden` cuts its text off at its box: the text has `clip` when its lines reach past the room inside the padding, and when its letters reach above the view or below it: letters taller than their line, such as a large text on a small `lineHeight`, and letters that a view in the text taller than the line moves off it.
8. A `PreparedLayoutTextView` is not a drawing: its `onDraw` MUST NOT be read into a drawing, and it MUST NOT be recorded as a placeholder labelled `drawing`.
9. On iOS, an `RCTParagraphComponentView` MUST be recorded as a text. The text and its attributes are its `attributedText`, read by key-value coding, and they are laid out again, as the iOS SDK lays out a `UILabel`'s text, in the frame the content view draws its text in, its `drawingFrame`, which leaves out the paragraph's padding. Without a `drawingFrame`, the content view's bounds are used.
   - The number of lines, the place of the ellipsis and the shrinking of a paragraph are not readable by key-value coding. The React Native SDK reads `numberOfLines`, `ellipsizeMode`, `adjustsFontSizeToFit`, `minimumFontSize` and `minimumFontScale` from React Native each time it gives the paragraph its props, and gives them to the iOS SDK through a call that is not part of its public API.
   - The text is cut at that number of lines, with its ellipsis at the start, in the middle or at the end as `ellipsizeMode` says, and with none for `clip`.
   - A paragraph that shrinks to fit is recorded at the largest size at which its text fits its lines and its box, found by laying the text out again at smaller sizes. Only the fonts shrink, as React Native shrinks them, and never below the smallest size it was given, or 4 points.
   - Without what the React Native SDK reads, the SDK keeps the lines that fit the height React Native laid the text out in, cut at the end.
   - A paragraph clips what it draws, but its text is laid out again, in a font that may set it wider. The paragraph's view has `clip` only when its text is cut, when the letters are taller than their line, such as a large text on a small `lineHeight`, when it has rounded corners, or when it holds something that is not a text.
10. The content view of an `RCTParagraphComponentView`, an `RCTParagraphTextView`, is not a drawing: the SDK MUST NOT record it as a placeholder labelled `drawing`. Views inside the paragraph, such as an image inside a text, are read as its children.
11. A text recorded by rules 5 or 9 is masked, and matched by keywords and patterns, as any other text ([Privacy](/api/privacy)).

### Identifiers

12. A React Native view has two identifiers: its `testID` and its `nativeID`. A selector matches the view when it matches either one, and a keyword masks its text when the keyword is a word of either one ([React Native](/platforms/react-native#identifiers)). A `nativeID` made only of the digits 0 to 9 is not read: Reanimated gives every animated view that has no `nativeID` a number of its own, counted from 0 at launch, which the developer did not choose and which can differ from one launch to the next. A developer's own such `nativeID` is not read either.
13. On Android, the `testID` is the view's tag under the ID resource `react_test_id`, and the `nativeID` its tag under `view_tag_native_id`. The SDK finds both IDs by their names in the app's resources.
14. On Android, React Native also sets a view's plain tag to its `testID`. A plain tag that equals the view's `testID` is not read for the words of a [marker](/platforms/android): a `testID` that contains `rr-mask` is not a mask marker.
15. On iOS, the `testID` is the view's `accessibilityIdentifier`, which is already its identifier ([iOS](/platforms/ios#identifiers)), and the `nativeID` is the `nativeId` of an `RCTViewComponentView`, read by key-value coding.
16. The identifiers of rules 13 and 15 come after the SDK's own identifier marker where there is one ([Android](/platforms/android), [iOS](/platforms/ios#identifiers)): an identifier the app set with the SDK is matched too.

### Clipping

17. On Android, a `com.facebook.react.views.view.ReactViewGroup` whose `getOverflow()` returns `hidden` or `scroll` clips its children to its box, rounded by its border radius where it has one, though its `clipChildren` is `false`. A view with no background color draws no box, and its background says the radius as its outline (`Drawable.getOutline`), which the SDK reads when the corners are all the same.

### Images

18. On Android, a `com.facebook.react.views.image.ReactImageView` MUST be recorded as an image with the view's box, as an image the SDK cannot read is. The pictures it draws are not read into a drawing. When the `source` of the `imageSource` React Native chose for it is an http or https address, the image MUST be recorded with that URL, unless the image URL marker gives one. Its `fit` MUST follow the Fresco scale type its `resizeMode` gave it: `cover`, React Native's default, is `cover`, `stretch` and `repeat` are `fill`, and the others are left out, as `contain`.
19. On iOS, the image view inside an `RCTImageComponentView` is a `UIImageView` and is read as one. React Native keeps the image's source in C++ state the iOS SDK cannot read, so the React Native SDK reads it: each time React Native gives the view a new state, the SDK MUST give that `UIImageView` the iOS SDK's image URL marker with the source's address when it is an http or https address, and take the marker off otherwise and when React Native puts the view aside for reuse.

### Borders on iOS

20. On iOS, React Native draws some of a view's background, border and corners in layers of its own that the iOS SDK cannot read: a border that is not the same all around, a border with rounded corners on a view that does not clip, and any `outline` are pictures, and the background then moves to a layer shaped like the view. The React Native SDK reads the view's background color, its background gradient, the width and color of each side of its border, the radius of each corner, its outline and its box shadows from React Native, each time React Native draws these layers again, and gives them to the iOS SDK through a call that is not part of its public API. The iOS SDK then records the view with them, in place of what those layers hold, and never records one of those layers as an image:
    - The background color and the corners are the view's `backgroundColor` and `borderRadius`.
    - A `backgroundImage` of one linear or radial gradient that fills the box is the view's `backgroundGradient`. A background of several pictures, or one with a size, a place or a repeat of its own, is read from its layers as the native rules say.
    - A border that is the same on every side is the view's `borderWidth` and `borderColor`.
    - A border whose sides differ in width or color is an `image` with a `vector`, behind the view's children, as large as the view: each side is a path from the outer edge to the inner one, in its own color. With rounded corners, the sides are cut to the ring between the outer edge and the inner one.
    - An outline is a `view` with only a border, `outlineOffset` and the outline's width outside the view's box, with the corners rounded by as much more.
    - A `borderStyle` or `outlineStyle` of `dashed` or `dotted` is recorded as solid: the format has no dashed lines.
    - A border whose layer React Native leaves to UIKit, the same all around and with corners that clip or none, is read from the layer as the native rules say.

### Recycling

21. React Native gives each of its views a number, its tag: the view's `tag` on iOS and its `id` on Android. When React Native hands a view out again for another element, it gets another tag.
22. When the tag of a React Native view changes between two readings, the SDK MUST record it as a new view, with a new wireframe ID: the old one is removed and the new one added.

### Views with no size

23. On iOS, a React Native view with no width or no height that does not clip and holds views is recorded with its size of 0, and what it holds is read, though the native rules leave out a view with no size. React Native lays out such views, such as a row that `flex: 1` leaves no room, and draws what they hold outside them.

### Lines and effects in a text

24. React Native draws some of a text's lines itself, where the platform's own attributes are not used. The SDK MUST record them as the text's or the span's `textDecoration`, with `textDecorationStyle` and `textDecorationColor` where React Native has them:
    - On Android, from React Native 0.89, an underline and a strike-through are spans that draw their line themselves and change no paint: `ReactUnderlineSpan` and `ReactStrikethroughSpan`, both a `CanvasEffectSpan`. The SDK finds them by their class names and reads the line's color and its style (`solid`, `double`, `dotted`, `dashed`, `wavy`) by the types of their fields.
    - On iOS, a `dotted`, `dashed` or `wavy` line is the attribute `RCTCustomDecoration`: its lines, its style and its color. A `solid` or `double` one is UIKit's own attribute and is read as the native rules say.
    - A span with `onPress` is a `ClickableSpan` of React Native's on Android that draws nothing. It is not a link: the piece has no `link`.
    - A shadow or small capitals on a part of a text are recorded on its span, as the Android rules say ([feature spec 007](/feature-specs/007-android-views), rule 17).

### Box shadows

25. React Native draws each shadow of `boxShadow` itself, with a blur the SDKs cannot read: in a layer of its own on iOS, and in an `OutsetBoxShadowDrawable` on Android, found by its class name. The SDK MUST record each shadow outside the box as a `view` behind the view's children, from the shadow's color, offset, blur and spread: the React Native SDK reads them from React Native on iOS (rule 20), and the Android SDK reads them from the drawable's fields.
    - A shadow with no spread is a view at the box, with the box's corners and a `shadow` with the color, the offset and the blur.
    - A shadow with a spread is a view larger than the box by the spread on every side, moved by the offset, with a border as wide as the spread in the shadow's color, corners rounded by as much more, and a `shadow` with the color and the blur. The format has no spread.
    - On Android, a shadow with no blur is drawn as its shape, as the native rules say.
    - A shadow inside the box (`inset`) is not recorded: the format has no inner shadow.
    - The shadow layers and drawables themselves are never recorded as pictures.

### Views that are turned away

26. On iOS, a view with `backfaceVisibility: 'hidden'` has a layer with one side. While its own transform turns its back to the screen, React Native shows nothing of it, and the SDK MUST NOT record it or what it holds.

### Images of expo-image

27. expo-image is a library, not a part of React Native, and an Expo app shows its pictures with it. The SDKs MUST find its views by their class names, as they find React Native's (rule 1), and MUST NOT depend on expo-image.
    - On Android, an `expo.modules.image.ExpoImageView` is an `ImageView` and is read as one ([Android Views](/feature-specs/007-android-views)). It is inside an `expo.modules.image.ExpoImageViewWrapper`, which keeps its image views in a layout of its own: the wrapper is the view around the view around it. When it shows a picture and its `isPlaceholder` is false, the image MUST be recorded with the first of the wrapper's `sources` whose `uri` is an http or https address as its URL, unless the image URL marker gives one.
    - On iOS, the image view inside an `ExpoImage.ImageView` is a `UIImageView` and is read as one. When the picture it shows is not the view's `placeholderImage`, the image MUST be recorded with the first of the view's `sources` whose `uri` is an http or https address as its URL, unless the image URL marker gives one. The view is written in Swift, so the SDK reads these properties by their names with `Mirror`. It MUST keep what it read with the image view and read the properties again only when the image view shows another picture.
    - The sources of one view are one picture in several sizes, so the first address stands for them all.

### Icons of an icon font

28. A vector icon library, such as `@expo/vector-icons` or `react-native-vector-icons`, shows an icon as a `<Text>` with one letter of an icon font. Such a text MUST be recorded as a drawing of the letter's outline, in its color, on both platforms: [Android Views](/feature-specs/007-android-views), rule 44, and [UIKit](/feature-specs/009-uikit), rule 34. The SDKs know the text by its characters, not by the library or the font, and MUST NOT depend on either.

### Shapes of react-native-svg

29. react-native-svg is a library, not a part of React Native, and most apps draw their icons with it. On Android its `com.horcrux.svg.SvgView` draws its shapes into a bitmap of its own and gives Android that, so its `onDraw` says nothing about them. The SDK MUST run the method that fills the bitmap, `drawChildren(Canvas)`, into its own canvas, which writes the shapes down and draws nothing ([feature spec 007](/feature-specs/007-android-views), rule 29), and record them as one drawing with the view's box. A shape with a gradient is recorded in the gradient's first color, which the SDK reads from the library where Android does not let it read the shader. The SDK MUST leave the canvas the library keeps, `mCanvas`, as it was.
30. The letters of a text inside such a view are drawn as shapes. The SDK MUST NOT record them, since a text recorded as a shape could not be masked: it knows them by the path each `TSpanView` keeps, and leaves out what is drawn with that path. When a text makes its path anew while the library draws, or when the library mixes a layer in another way than over what is below it, as it does for a mask, the view is a placeholder labelled `drawing`. So it is when a shape is cut to the letters of a text: the outline of a `<ClipPath>` that holds a text MUST NOT be recorded. When a view inside the `<Svg>` is blocked, none of its shapes are recorded, since the library draws them all at once: the blocked view is a placeholder as anywhere else.
31. The library keeps its bitmap, `mBitmap`, until something changes. The SDK MUST read the shapes once for each bitmap and keep what it read, however often the screen is read. After three failures it does not run the library's code for that view again.

### Gradients of react-native-linear-gradient and expo-linear-gradient

32. The view of each library fills itself with a gradient that the native SDKs cannot read from what is drawn. The SDKs MUST find it by its class name, read what the app gave it and record it as a view with a `backgroundGradient`, and MUST NOT depend on either library.
    - On Android the classes are `com.BV.LinearGradient.LinearGradientView` and `expo.modules.lineargradient.LinearGradientView`. The fields are `mColors`, `mLocations`, `mStartPoint` and `mEndPoint`, or `mStartPos` and `mEndPos`, and `mBorderRadii`, which gives the view its `borderRadius`.
    - On iOS it is the view's layer, a `BVLinearGradientLayer`, read by key, or an `ExpoLinearGradient.LinearGradientLayer`, read with `Mirror`. The properties are `colors`, `locations`, `startPoint` and `endPoint`. The corners are the layer's own.
    - Colors with no places are spread evenly.
33. With `useAngle`, react-native-linear-gradient gives an angle in degrees, clockwise from a gradient that runs up, and a middle. The gradient's line goes through the middle and is as long as makes the first and the last color meet the corners of the view, as in CSS. A gradient that cannot be read, such as one with fewer than two colors, leaves the view to the native rules.

### Shapes of react-native-svg on iOS

34. On iOS the view of an `<Svg>` is an `RNSVGSvgView`, which draws its shapes in code. The library keeps a view for each shape and group in it, an `RNSVGNode`, with its outline and its colors. The SDK MUST read the shapes from these views, and MUST NOT run the library's drawing code or draw anything itself. It MUST record them as one drawing with the box of the `<Svg>`, and MUST NOT read the views inside it by the native rules. An `<Svg>` inside another is part of the outer one's drawing.
35. A shape is recorded as the library draws it:
    - Its outline is its `path`. It is placed by its own `matrix`, that of each group around it and the `viewBoxTransform` of the `<Svg>`.
    - A fill, an outline and their widths, ends, joins, rules and opacities are the shape's own when its `propList` names them, and those of the nearest group around it that names them otherwise. `currentColor` is the nearest `color` around the shape.
    - An outline with dashes is cut into its dashes.
    - A gradient is recorded as its first color, as on Android (rule 29).
    - The opacity of a shape and of each group around it is part of the shape's colors.
    - A `clipPath` cuts the shape or the group that has it, by the outline the library keeps for it.
    - A `<Use>` is what it points to, a `<Symbol>` included, at the place and in the colors the `<Use>` gives it. A shape in `<Defs>` that nothing uses is not recorded.
36. The letters of a text inside such a view MUST NOT be recorded, neither as shapes nor as the outline of a `<ClipPath>`, for the reason of rule 30. The other shapes of the view are recorded. A view with a shape cut to the letters of a text is a placeholder labelled `drawing`.
37. A view with a mask is a placeholder labelled `drawing`, as on Android, and so is one with a blocked view inside it. What is blocked is asked each time the screen is read, on both platforms, since it can change while the library draws nothing. A picture, a marker, a shape with a filter, a fill or an outline with a pattern, and a native view in a `<ForeignObject>` are left out of the drawing.
38. The SDK MUST read the shapes once for each time the library draws, and keep what it read, however often the screen is read. The library makes the `path` of the outermost groups anew when anything in them changes, so the drawing is the same while these paths, the `color`, the `viewBoxTransform` and the size of the `<Svg>` are. Between a change and the library's next drawing the SDK records what it kept. Before the first drawing the view shows nothing, and is recorded with its box only.
39. The library is found by its class names (rule 1). The SDK MUST make sure that a view has a member before it reads it, since reading one that is missing stops the app. When one is missing, the view is a placeholder labelled `drawing`.

### Shrunk apps

40. An Android app that shrinks its code with R8 is recorded like one that does not: the recorder's artifact carries the keep rules for every class and member these rules read by name, those of expo-image and the gradient libraries included. react-native-svg keeps its own. A test compares the rules with the names the recorder looks up.

## Format and API

- [React Native](/platforms/react-native): the identifiers and the markers.
- [Privacy](/api/privacy): selectors, keywords and patterns.
- [Wireframes](/format/wireframes): the text and image wireframes.

## Errors and edge cases

- A React Native release that renames a class or removes a member these rules read makes its views fall back to the native rules (rule 1). The tests of the native SDKs hold the names.
- A `PreparedLayoutTextView` with no prepared layout yet has no text: it is recorded as a view with its box.
- In a debug build, React Native loads the app's own pictures from the development server, at an http address. They are recorded with that address. A replay shows them only while the server runs and only where its address reaches it: an Android emulator's address for the computer, `10.0.2.2`, reaches nothing outside the emulator.
- An image's URL is recorded in full, unless `imageUrlParamsToRemove` names query parameters to take out of it ([React Native](/platforms/react-native#options-in-typescript), rule 4). The React Native SDK has no `transformImageUrlFn`. A token anywhere else in a URL, such as in its path, is recorded with it unless the app gives the image another URL with `<RRImageUrl>` ([React Native](/platforms/react-native#image-urls), rule 4).
- On Android the source is read through reflection, by the names `imageSource` and `getSource`. A release of React Native that renames them records the image with its box only (rule 1).
- On iOS the state is read with the headers of the React Native the app is built with. A release that renames the view's `_state` records the image with its box only.
- A release of expo-image that renames the classes or the properties of rule 27 records the picture as without the rule: with its box only on iOS, and as any `ImageView`'s picture on Android.
- While an expo-image view shows its placeholder, the image has no URL: the placeholder is not the picture at the address. On Android the placeholder is read as any `ImageView`'s picture, and on iOS it is an image with its box.
- An expo-image view whose `sources` change while it still shows the picture of the old ones is recorded with the old address on iOS until the new picture shows, and with the new one on Android.
- An `RCTParagraphComponentView` whose `attributedText` is empty is recorded as a view with its box.
- An app that uses the iOS SDK without the React Native SDK has no number of lines, no ellipsize mode and no shrinking for a paragraph, and no borders, gradients or shadows of React Native's own (rules 9, 20 and 25): a text cut at its start or its middle, or shrunk to fit, is recorded as cut at its end and at its full size.
- A paragraph shrunk to fit is laid out again by the SDK, so its size may differ a little from the one React Native chose.
- A view turned by a view around it, not by its own transform, is recorded though its back faces the screen (rule 26).
- A skew is not recorded: the format's transform has none. A skewed view is recorded with the turn and the scale of its transform.
- A release of React Native that renames the fields of its shadow drawable records a blurred shadow as its hard shape on Android (rule 1).
- React Native's border layer is told by its place: a plain `CALayer` with a picture, just above the background layer, at a `zPosition` of -1023. A release of React Native that moves it records the border as a picture again.
- A `testID` and a `nativeID` that are equal are one identifier.
- A release of react-native-svg or of a gradient library that renames what rules 29 to 39 read records the view by the native rules.
- On Android, a group inside an `<Svg>` that has an opacity of its own, a picture, and a shape with a filter are left out of its drawing: the library draws each into another bitmap first.
- On iOS, shapes that lie over each other in a group with an opacity of its own show through each other in a replay: the opacity is in the color of each (rule 35).

## Out of scope

- The old architecture of React Native.
- A box shadow inside the box (`inset`), on both platforms: the format has no inner shadow.
- React Native's other effects that draw with a mask filter on Android, such as `filter: blur`.
- The URL of a picture of the app's own, such as a resource, a file of the app or one from the development server's bundle in a release build: it is not an http or https address, and the image is recorded with its box only.
- Dashed and dotted borders and outlines, on both platforms: they are recorded solid.
- Views of libraries for React Native that no rule names, such as Skia's canvas or a video player. They are read by the native rules.
- The letters of a text inside an `<Svg>` as a text, on both platforms: they are left out.
- The URL of a picture of any image library but expo-image. `<RRImageUrl>` gives such a picture its URL ([React Native](/platforms/react-native#image-urls), rule 4).

## Acceptance checks

- [ ] An icon of a vector icon library, a `<Text>` with one letter of an icon font, is an `image` with a `vector` in the icon's color on Android and on iOS, and shows in a replay with no font of the app's.

- [ ] Given a `<Text>` with a nested bold span on React Native 0.89 on Android, the SDK emits a text wireframe with the whole text and a bold span, and no placeholder.
- [ ] Given the same `<Text>` on React Native 0.88 on Android, the SDK emits the same text wireframe.
- [ ] Given a `<Text>` on iOS, the SDK emits a text wireframe with its text, and no placeholder labelled `drawing`.
- [ ] Given a `<Text testID="account_number">`, the default keywords mask its text on both platforms.
- [ ] Given a `<View nativeID="card">` and `blockSelector: ['card']`, the view is a placeholder labelled `blocked` on both platforms.
- [ ] Given `<View testID="rr-mask">` on Android, its text is not masked.
- [ ] Given a `<View style={{ overflow: 'hidden' }}>` on Android with a child that reaches outside it, the child is clipped to the view's box.
- [ ] Given an `<Image>` on Android, the SDK emits an image wireframe with its box.
- [ ] Given an `<Image source={{ uri: 'https://…' }}>` on Android and on iOS, its image wireframe has that URL as its `src`.
- [ ] Given `imageUrlParamsToRemove: ['token']` and an `<Image>` whose URL ends in `?token=abc&w=200`, on Android and on iOS, its `src` ends in `?w=200`; with `['*']` it has no query.
- [ ] Given an `<Image source={require('./bag.png')}>` in a release build, its image wireframe has no `src`.
- [ ] Given an `<Image source="https://…">` of expo-image on Android and on iOS, once it shows its picture, its image wireframe has that URL as its `src`.
- [ ] Given an `<Image>` of expo-image with a `placeholder`, on Android and on iOS, its image wireframe has no http or https `src` while the placeholder shows.
- [ ] Given an `<Image>` of expo-image inside `<RRImageUrl url="https://cdn.example.com/bag.webp">`, on Android and on iOS, its image wireframe has the marker's URL as its `src`.
- [ ] Given a view with a border on one side only on iOS, the border is a drawing of that side in its color, and no image wireframe without a `vector` is emitted for it.
- [ ] Given a view with a 1 point border and a radius of 12 on iOS that does not clip, the SDK emits a view with `borderWidth` 1, its `borderColor` and `borderRadius` 12.
- [ ] Given a view with `outlineWidth: 2` and `outlineOffset: 4` on iOS, the SDK emits a view 6 points larger on every side with a 2 point border in the outline's color, and no image.
- [ ] Given a React Native view 0 points high on iOS that does not clip, the views it holds are recorded.
- [ ] Given a `<Text>` one line high on Android that holds an `<Image>` 45 points high, the text wireframe has `clip`.
- [ ] Given a `<Text numberOfLines={1} ellipsizeMode="head">` on iOS whose text does not fit, the text wireframe starts with an ellipsis and has the whole text as `wholeText`.
- [ ] Given a `<Text numberOfLines={1} adjustsFontSizeToFit>` on iOS in a box narrower than its text, the text wireframe has a smaller `fontSize` and the whole text.
- [ ] Given a `<Text>` on iOS whose text is not cut, its wireframe has no `clip`.
- [ ] Given a `<Text style={{ textDecorationLine: 'underline', textDecorationStyle: 'dotted', textDecorationColor: 'red' }}>` on Android with React Native 0.89 and on iOS, the text has `textDecoration` `underline`, `textDecorationStyle` `dotted` and the color.
- [ ] Given a nested `<Text onPress={…}>` on Android, its span has no `link`.
- [ ] Given a view with `boxShadow: '0 4 8 0 rgba(0,0,0,0.35)'` on Android and on iOS, the SDK emits a view at the box with a `shadow` of that color, offset and blur, and no image.
- [ ] Given a view with a `boxShadow` that has a spread of 3 on Android and on iOS, the SDK emits a view 3 points larger on every side with a 3 point border in the shadow's color.
- [ ] Given a view with `backgroundImage: 'linear-gradient(…)'` and a radius of 12 on iOS, the SDK emits a view with a `backgroundGradient` and `borderRadius` 12, and no image.
- [ ] Given a view with `backfaceVisibility: 'hidden'` turned by `rotateY: '180deg'` on iOS, it is not recorded; turned back, it is.
- [ ] Given a list on iOS that recycles its rows while it scrolls, a row given to another element gets a new wireframe ID.
- [ ] Given an `<Svg>` with a circle and a line on Android, the SDK emits one image whose `vector` has two paths, and runs the library's drawing code once until the library draws again.
- [ ] Given an `<Svg>` with a rectangle and a `<Text>` on Android, the drawing holds the rectangle and no letters.
- [ ] Given an `<Svg>` with a rectangle and a tick on iOS, the SDK emits one image whose `vector` has two paths in the app's colors, no placeholder, and no wireframe for the views inside it.
- [ ] Given a `<G stroke="red">` with a path that names no stroke and one that names `blue`, on iOS, the first path is red and the second blue.
- [ ] Given an `<Svg>` with a rectangle and a `<Text>` on iOS, the drawing holds the rectangle and no letters.
- [ ] Given a shape cut to a `<ClipPath>` that holds a `<Text>`, on Android and on iOS, the view is a placeholder labelled `drawing`, and nothing of the letters is recorded.
- [ ] Given an `<Svg>` with a shape that the app blocks, on Android and on iOS, no shape of the drawing is recorded.
- [ ] Given an `<Svg>` on iOS that does not change, its shapes are read once, however often the screen is read; given a new color, the next recorded drawing has it.
- [ ] Given a path with a `strokeDasharray` whose `strokeDashoffset` is animated on iOS, the recorded outline has only the dashes that show.
- [ ] Given a release of react-native-svg in which a member of rule 35 is missing, on iOS, the view is a placeholder labelled `drawing` and the app goes on.
- [ ] Given a gradient of react-native-linear-gradient and one of expo-linear-gradient, on Android and on iOS, the SDK emits a view with a `backgroundGradient` that has the app's colors, places and direction, and no placeholder.
- [ ] Given a release build of an Android app shrunk by R8, an `<Image>` and an `<Image>` of expo-image with an `https://…` address have it as their `src`, a `boxShadow` has its color, offset and blur, an underline keeps its style and its color, and a nested `<Text onPress={…}>` has no `link`, as in the unshrunk build.
