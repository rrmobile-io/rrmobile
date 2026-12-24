# @rrmobile/react-native-record

The recorder of the React Native SDK. It records the screens of a React Native app as structure, never as pixels, through the rrmobile Android and iOS SDKs. It is part of [rrmobile](https://www.rrmobile.io), and needs React Native 0.87 or later with the New Architecture, or Expo SDK 58 or later in a development build.

```ts
import { record, setScreenName, RRMask } from "@rrmobile/react-native-record";

const stop = record({
  emit(event, isCheckout) {
    queue.push(event);
  },
});
```

An app that sends its recordings to a backend uses [`@rrmobile/react-native-upload`](https://www.npmjs.com/package/@rrmobile/react-native-upload) instead, so that no event crosses into JavaScript.

## What is in it

- `record(options)`, which returns the function that stops it, with `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot`.
- The markers `<RRBlock>`, `<RRIgnore>`, `<RRMask>` and `<RRUnmask>`, a Fabric component that carries the native SDK's marker.
- `<RRImageUrl url>`, which records the image inside it by that URL, for an image library the SDK does not read or for a URL the app rewrote. React Native's `Image` and expo-image's need none.
- `<RRWebView>`, from `@rrmobile/react-native-record/webview`: react-native-webview's `WebView`, whose pages are recorded with rrweb inside them. It holds the first page back until the native SDK has the web view.
- `recordScreenNames(navigationRef)`, for React Navigation and Expo Router, and `useScreenName(name)`.
- An Expo config plugin, `app.plugin.js`, that raises the iOS deployment target to 17 and, with `compose: true`, sets `rrmobile.compose=true` in the Android project's Gradle properties. With that property the package adds the Android SDK's reader of Jetpack Compose, for an app with Compose screens.

## Source

The package is developed in the [rrmobile repository](https://github.com/rrmobile-io/rrmobile/tree/main/sdks/react-native), under the MIT license. What changed in each version is in its [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/react-native/CHANGELOG.md). Report a problem in its [issues](https://github.com/rrmobile-io/rrmobile/issues).
