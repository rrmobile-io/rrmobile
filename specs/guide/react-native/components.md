---
title: Components and libraries on React Native
sidebarTitle: Components and libraries
description: What a replay shows of React Native's components, icons, images and lists, and of screens that native code and libraries draw, with what each of them needs from the app.
status: accepted
order: 3
---

# Components and libraries on React Native

React Native draws its components with native views, and so do most of its libraries. The Android and iOS SDKs record those views, so most of a screen needs nothing from the app. This page says what a replay shows of each kind, and where the app has to help.

## What a replay shows

- Every `Text`, with its colors, sizes and weights, its lines and its ellipsis.
- Every `View`, with its background, gradient, borders, rounded corners, `boxShadow` and clipping.
- Inputs, switches and other controls, as they looked.
- Icons of an icon font, such as `@expo/vector-icons` and `react-native-vector-icons`, as drawings of their shapes.
- Shapes and icons of `react-native-svg` on Android, as drawings. Comes in the next release.
- The gradients of `react-native-linear-gradient` and `expo-linear-gradient`. Comes in the next release.
- An `Image` from the web, as the picture at its address.
- Lists, such as `FlatList`, by the rows on the screen.
- Modals, sheets and native screens over the app, in their place.

[React Native views](/features/010-react-native-views) has the details.

## Images

| Image                                                     | What the app does                                   | What is recorded          |
| --------------------------------------------------------- | --------------------------------------------------- | ------------------------- |
| React Native's `Image` or expo-image's, from the web      | Nothing                                             | Its address               |
| Another library's, such as FastImage                      | Puts `<RRImageUrl>` around it                       | The address the app gives |
| A picture of the app's own, or one from a `data:` address | Nothing                                             | An empty box of its size  |
| A picture whose address is private                        | Puts `<RRImageUrl>` around it, with another address | The address the app gives |

```tsx
import { RRImageUrl } from "@rrmobile/react-native-record";

<RRImageUrl url={product.imageUrl}>
  <FastImage source={{ uri: product.signedImageUrl }} style={styles.photo} />
</RRImageUrl>;
```

- **Put it directly around one image.** It is a view, and takes a `style` as a `View` does.
- It works with any library that draws in the platform's own image view.
- Only an `http` or `https` address is recorded. With `null`, the image is recorded as without the component.
- Its address wins over the one the SDK reads itself.
- `imageUrlParamsToRemove` holds for it too.

The browser that plays the replay loads the pictures from their addresses. In a debug build the app's own pictures come from the development server, at an address that a replay elsewhere may not reach.

## Lists

As a list scrolls, React Native uses a view again for another row. The SDK records it as a new view each time, so a replay shows each row with its own content. There is nothing to set.

## Native screens and views

A screen or a view that native code draws, the app's own or a library's, is recorded as in a native app:

- Views, XML layouts and UIKit views need nothing.
- The markers around a native view, such as `<RRMask>`, hold for what is inside it.
- Inside native code, the markers of the [Android](/guide/android/views#privacy) and [iOS](/guide/ios/uikit) SDKs work too.
- A map, a camera preview, a video and a Skia canvas are boxes.

### Jetpack Compose

On Android some libraries draw with Jetpack Compose, such as react-native-pager-view 10, and so may the app's own native code. The SDK does not bring its reader of Compose unless the app asks for it. In `android/gradle.properties`:

```properties
rrmobile.compose=true
```

In an Expo app, the config plugin sets it:

```json
{
  "expo": {
    "plugins": [["@rrmobile/react-native-record", { "compose": true }]]
  }
}
```

- Without it, such a screen is a box labelled `compose` in the replay.
- The SDK reads Compose 1.10 and later. react-native-pager-view 10 uses 1.7.8 unless the app names another version, in its root `android/build.gradle`:

```groovy
buildscript {
    ext {
        composeVersion = "1.13.1"
    }
}
```

Compose 1.13 asks every library that uses it to compile against Android 37.1. When a library's build stops at that check, set it for all of them, as the example app does in its [`build.gradle`](https://github.com/rrmobile-io/rrmobile/blob/main/apps/react-native/android/build.gradle).

## Limits

- `resizeMode` `center` is replayed as `contain`, and `repeat` as a stretched picture.
- While an expo-image picture shows its placeholder, the replay shows no picture for it.
- Dashed and dotted borders are drawn solid.
- An inset `boxShadow` and a skew are left out.
- A view of the system's, such as a permission dialog or the share sheet, is not part of the app and is not recorded.
- React Native's old architecture is not supported.

Next: [Web views on React Native](/guide/react-native/web-views).
