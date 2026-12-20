---
title: React Native views
description: A React Native screen is replayed with its text, its identifiers, its clipping and its images, though React Native draws some of its views itself.
status: draft
platforms: [android, ios, react-native]
---

# React Native views

React Native draws its screens with Android and iOS views, so the native SDKs record them. A few of its views are its own: its text draws itself, without the text views of the platform, and it keeps a view's `testID` and `nativeID` where the platform does not. The native SDKs know those views, so a React Native screen is replayed with its text and matched by its identifiers. Its rules are in its spec, `specs/feature-specs/010-react-native-views.md`.

## How it works

The Android and iOS SDKs find React Native's views by the names of their classes. They do not depend on React Native: an app without it is not changed.

- **Text.** A `<Text>` is recorded as a text, with its spans, its lines and its box. On Android, React Native 0.88 draws it with a `TextView`, and 0.89 with a view of its own that the SDK reads too. On iOS the SDK reads the text React Native lays out, and lays it out again.
- **Identifiers.** A view's `testID` and its `nativeID` are both its identifiers. A selector matches either, and a keyword in either masks the view's text. A `nativeID` made only of digits is left out, since Reanimated gives its animated views numbers of its own: give a view a `testID`, or a `nativeID` with a letter in it.
- **Clipping.** On Android, a view with `overflow: 'hidden'` clips what is inside it in the replay, as it does on the screen.
- **Images.** An `<Image>` is recorded as an image with its box.
- **Lists.** React Native hands a view out again for another element, as a list scrolls. The SDK records it as a new view each time.

## Set it up

Nothing. It is on in every recording of a React Native app made with the React Native SDK.

```tsx
<Text testID="account_number">{account.number}</Text>
<View nativeID="card_form">{/* … */}</View>
```

## What a replay shows

- Every `<Text>`, with its colors, sizes and weights, where it was on the screen.
- Views clipped as they were on the screen.
- An `<Image>` as a placeholder with its box.

## Privacy

A text is masked as any other text: by a marker around it, by a selector or a keyword on its `testID` or `nativeID`, and by a pattern on the text itself.

## Limits

- An image is recorded without its URL, so the replay shows a placeholder where it was.
- On iOS, a border that is not the same all around the view, or at every corner, is not in the replay.
- On Android, a shadow's blur is not in the replay.
- Views of other libraries, such as a Skia canvas or a video player, are recorded as the native SDKs record any view of their kind.
- React Native's old architecture is not supported.
