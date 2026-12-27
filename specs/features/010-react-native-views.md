---
title: React Native views
description: A React Native screen is replayed with its text, its identifiers, its clipping and its images, though React Native draws some of its views itself.
status: accepted
platforms: [android, ios, react-native]
---

# React Native views

React Native draws its screens with Android and iOS views, so the native SDKs record them. A few of its views are its own: its text draws itself, without the text views of the platform, and it keeps a view's `testID` and `nativeID` where the platform does not. The native SDKs know those views, so a React Native screen is replayed with its text and matched by its identifiers.

## How it works

The Android and iOS SDKs find React Native's views by the names of their classes. They do not depend on React Native: an app without it is not changed.

- **Text.** A `<Text>` is recorded as a text, with its spans, its lines and its box. On Android, React Native 0.88 draws it with a `TextView`, and 0.89 with a view of its own that the SDK reads too. On iOS the SDK reads the text React Native lays out, and lays it out again, with the number of lines, the ellipsis and the shrinking to fit the React Native SDK reads from React Native.
- **Boxes.** React Native draws some borders, gradients and shadows itself. On iOS the React Native SDK reads them from React Native; on Android the SDK reads a `boxShadow` from the object that draws it.
- **Identifiers.** A view's `testID` and its `nativeID` are both its identifiers. A selector matches either, and a keyword in either masks the view's text. A `nativeID` made only of digits is left out, since Reanimated gives its animated views numbers of its own: give a view a `testID`, or a `nativeID` with a letter in it.
- **Clipping.** On Android, a view with `overflow: 'hidden'` clips what is inside it in the replay, as it does on the screen.
- **Images.** An `<Image>` is recorded as an image with its box, and with its URL when its source is a web address. So is an `<Image>` of expo-image. For a picture of any other image library, or to record another URL than the one the picture was loaded from, put `<RRImageUrl>` around it.
- **Lists.** React Native hands a view out again for another element, as a list scrolls. The SDK records it as a new view each time.

## Set it up

Nothing. It is on in every recording of a React Native app made with the React Native SDK.

```tsx
<Text testID="account_number">{account.number}</Text>
<View nativeID="card_form">{/* … */}</View>
```

An image library the SDK does not read, such as FastImage, shows an empty box in the replay until you tell the SDK the picture's URL:

```tsx
import { RRImageUrl } from "@rrmobile/react-native-record";

<RRImageUrl url={product.imageUrl}>
  <FastImage source={{ uri: product.imageUrl }} style={styles.photo} />
</RRImageUrl>;
```

`<RRImageUrl>` is a view around the image, so it takes a `style` as a `View` does. Put it directly around one image.

## What a replay shows

- Every `<Text>`, with its colors, sizes and weights, where it was on the screen. Underlines and strike-throughs keep their style and their color, and a text keeps its shadow and its small capitals. A text cut with `numberOfLines` has its ellipsis where `ellipsizeMode` puts it, and one that shrinks to fit is shown at its smaller size.
- An icon of a vector icon library, such as `@expo/vector-icons` or `react-native-vector-icons`, as a drawing of its shape in its color. Such an icon is a letter of an icon font, which the replay does not have, so the SDK records the letter's outline. A masked icon stays a masked text.
- Views clipped as they were on the screen.
- Backgrounds, gradients, borders, rounded corners and outlines, a border whose sides differ included.
- The shapes and icons of `react-native-svg`, as drawings in their colors. A shape with a gradient has its first color, and the letters of a text inside the drawing are left out. A drawing with a mask, or one cut to the letters of a text, is a box.
- The gradients of `react-native-linear-gradient` and `expo-linear-gradient`, with their colors and their direction.
- A `boxShadow` outside its box, with its color, its offset, its blur and its spread.
- An `<Image>` from the web, React Native's or expo-image's, as the picture at its URL, loaded by the browser that plays the replay. A picture of the app's own, such as a `require('./bag.png')`, is a placeholder with its box.

## Privacy

A text is masked as any other text: by a marker around it, by a selector or a keyword on its `testID` or `nativeID`, and by a pattern on the text itself.

## Limits

- A picture of the app's own, and one from a `data:` address, has no web address, so the replay shows a placeholder where it was. In a debug build the development server serves the app's pictures, at an address that a replay elsewhere may not reach.
- `resizeMode` `center` and `repeat` are replayed as `contain` and as a stretched picture.
- An image's URL is recorded in full, with anything it carries, such as a token, unless the option `imageUrlParamsToRemove` names the query parameters to take out, such as `['token']`. To record another URL for a picture, such as one without a token in its path, put `<RRImageUrl url={…}>` around the image: its URL is recorded in place of the picture's own.
- While an expo-image picture shows its placeholder, the replay shows no picture from the web for it.
- Dashed and dotted borders and outlines are drawn solid in the replay.
- A `boxShadow` inside its box (`inset`) is not in the replay.
- A view with a skew is replayed without the skew.
- On iOS, a view with `backfaceVisibility: 'hidden'` is left out while its own transform turns it away; one turned away by a view around it is still shown.
- On iOS, a text that shrinks to fit is measured again by the SDK, so its size can differ a little from the screen's.
- Views of other libraries, such as a Skia canvas or a video player, are recorded as the native SDKs record any view of their kind.
- On Android, a library that draws with Jetpack Compose older than 1.10 is missing from the replay. react-native-pager-view 10 uses Compose 1.7.8 unless the app sets `ext.composeVersion = "1.13.1"` in its root `build.gradle`.
- React Native's old architecture is not supported.
