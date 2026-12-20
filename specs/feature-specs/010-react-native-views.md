---
title: "010: React Native views"
description: The Android and iOS SDKs read the views React Native draws itself, by their class names and with no dependency on React Native — its text, its two identifiers, its clipping, its images, its border layer and the views it recycles.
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
7. The text is drawn at the view's padding, moved down by the `verticalOffset` of the prepared layout when it has one. The box of the text wireframe is that of the lines.
8. A `PreparedLayoutTextView` is not a drawing: its `onDraw` MUST NOT be read into a drawing, and it MUST NOT be recorded as a placeholder labelled `drawing`.
9. On iOS, an `RCTParagraphComponentView` MUST be recorded as a text. The text and its attributes are its `attributedText`, read by key-value coding, and they are laid out again, as the iOS SDK lays out a `UILabel`'s text, in the frame the content view draws its text in, its `drawingFrame`, which leaves out the paragraph's padding. Without a `drawingFrame`, the content view's bounds are used.
10. The content view of an `RCTParagraphComponentView`, an `RCTParagraphTextView`, is not a drawing: the SDK MUST NOT record it as a placeholder labelled `drawing`. Views inside the paragraph, such as an image inside a text, are read as its children.
11. A text recorded by rules 5 or 9 is masked, and matched by keywords and patterns, as any other text ([Privacy](/api/privacy)).

### Identifiers

12. A React Native view has two identifiers: its `testID` and its `nativeID`. A selector matches the view when it matches either one, and a keyword masks its text when the keyword is a word of either one ([React Native](/platforms/react-native#identifiers)).
13. On Android, the `testID` is the view's tag under the ID resource `react_test_id`, and the `nativeID` its tag under `view_tag_native_id`. The SDK finds both IDs by their names in the app's resources.
14. On Android, React Native also sets a view's plain tag to its `testID`. A plain tag that equals the view's `testID` is not read for the words of a [marker](/platforms/android): a `testID` that contains `rr-mask` is not a mask marker.
15. On iOS, the `testID` is the view's `accessibilityIdentifier`, which is already its identifier ([iOS](/platforms/ios#identifiers)), and the `nativeID` is the `nativeId` of an `RCTViewComponentView`, read by key-value coding.
16. The identifiers of rules 13 and 15 come after the SDK's own identifier marker where there is one ([Android](/platforms/android), [iOS](/platforms/ios#identifiers)): an identifier the app set with the SDK is matched too.

### Clipping

17. On Android, a `com.facebook.react.views.view.ReactViewGroup` whose `getOverflow()` returns `hidden` or `scroll` clips its children to its box, rounded by its border radius where it has one, though its `clipChildren` is `false`.

### Images

18. On Android, a `com.facebook.react.views.image.ReactImageView` MUST be recorded as an image with the view's box, as an image the SDK cannot read is. The pictures it draws are not read into a drawing.
19. On iOS, the image view inside an `RCTImageComponentView` is a `UIImageView` and is read as one.

### Borders on iOS

20. On iOS, React Native draws a border that is not the same all around, or not the same at every corner, as a picture in a layer of its own, which the SDK cannot read as a border. That layer MUST NOT be recorded as an image. The view is recorded without that border.

### Recycling

21. React Native gives each of its views a number, its tag: the view's `tag` on iOS and its `id` on Android. When React Native hands a view out again for another element, it gets another tag.
22. When the tag of a React Native view changes between two readings, the SDK MUST record it as a new view, with a new wireframe ID: the old one is removed and the new one added.

## Format and API

- [React Native](/platforms/react-native): the identifiers and the markers.
- [Privacy](/api/privacy): selectors, keywords and patterns.
- [Wireframes](/format/wireframes): the text and image wireframes.

## Errors and edge cases

- A React Native release that renames a class or removes a member these rules read makes its views fall back to the native rules (rule 1). The tests of the native SDKs hold the names.
- A `PreparedLayoutTextView` with no prepared layout yet has no text: it is recorded as a view with its box.
- An `RCTParagraphComponentView` whose `attributedText` is empty is recorded as a view with its box.
- The number of lines, the ellipsize mode and the shrinking of a paragraph are not readable by key-value coding. The SDK keeps the lines that fit the height React Native laid the text out in, and a cut text ends with an ellipsis: a text cut at its start or its middle, or shrunk to fit, is recorded as cut at its end and at its full size.
- React Native's border layer is told by its place: a plain `CALayer` with a picture, just above the background layer, at a `zPosition` of -1023. A release of React Native that moves it records the border as a picture again.
- A `testID` and a `nativeID` that are equal are one identifier.
- Not decided: Reanimated gives every animated view without a `nativeID` one of its own, a number counted from 0 at launch, such as `"0"`. The SDKs record it as the view's identifier, though the developer did not choose it and it can differ from one launch to the next. Leaving out a `nativeID` made only of digits would drop it, and with it a developer's own such `nativeID`.

## Out of scope

- The old architecture of React Native.
- A box shadow's blur on Android, and React Native's other effects that draw with a mask filter.
- Reading the URL of a React Native image. The SDK records the image's box only.
- A border that is not the same all around on iOS (rule 20).
- Views of libraries for React Native, such as Skia's canvas or a video player. They are read by the native rules.

## Acceptance checks

- [ ] Given a `<Text>` with a nested bold span on React Native 0.89 on Android, the SDK emits a text wireframe with the whole text and a bold span, and no placeholder.
- [ ] Given the same `<Text>` on React Native 0.88 on Android, the SDK emits the same text wireframe.
- [ ] Given a `<Text>` on iOS, the SDK emits a text wireframe with its text, and no placeholder labelled `drawing`.
- [ ] Given a `<Text testID="account_number">`, the default keywords mask its text on both platforms.
- [ ] Given a `<View nativeID="card">` and `blockSelector: ['card']`, the view is a placeholder labelled `blocked` on both platforms.
- [ ] Given `<View testID="rr-mask">` on Android, its text is not masked.
- [ ] Given a `<View style={{ overflow: 'hidden' }}>` on Android with a child that reaches outside it, the child is clipped to the view's box.
- [ ] Given an `<Image>` on Android, the SDK emits an image wireframe with its box.
- [ ] Given a view with a border on one side only on iOS, no image wireframe is emitted for the border.
- [ ] Given a list on iOS that recycles its rows while it scrolls, a row given to another element gets a new wireframe ID.
