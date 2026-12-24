# @rrmobile/react-native-record

The recorder of the React Native SDK. It records the screens of a React Native app as structure, never as pixels, through the rrmobile Android and iOS SDKs. Spec: [`specs/platforms/react-native.md`](../../../specs/platforms/react-native.md).

```ts
import { record, setScreenName, RRMask } from "@rrmobile/react-native-record";

const stop = record({
  emit(event, isCheckout) {
    queue.push(event);
  },
});
```

An app that sends its recordings to a backend uses [`@rrmobile/react-native-upload`](../upload/README.md) instead, so that no event crosses into JavaScript.

## What is in it

- `record(options)`, which returns the function that stops it, with `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot`.
- The markers `<RRBlock>`, `<RRIgnore>`, `<RRMask>` and `<RRUnmask>`, a Fabric component that carries the native SDK's marker.
- `<RRImageUrl url>`, which records the image inside it by that URL, for an image library the SDK does not read or for a URL the app rewrote. React Native's `Image` and expo-image's need none.
- `<RRWebView>`, from `@rrmobile/react-native-record/webview`: react-native-webview's `WebView`, whose pages are recorded with rrweb inside them. It holds the first page back until the native SDK has the web view.
- `recordScreenNames(navigationRef)`, for React Navigation and Expo Router, and `useScreenName(name)`.
- An Expo config plugin, `app.plugin.js`, that raises the iOS deployment target to 17 and, with `compose: true`, sets `rrmobile.compose=true` in the Android project's Gradle properties. With that property the package adds the Android SDK's reader of Jetpack Compose, for an app with Compose screens.

## Files

| Path                                | What it is                                                                                              |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------- |
| `src/`                              | The TypeScript API. `src/native/` holds the codegen specs of the module and view                        |
| `android/`                          | The Turbo Module and the marker view in Kotlin                                                          |
| `ios/`                              | The Turbo Module and the marker view in Objective-C++, and the Swift class between them and the iOS SDK |
| `RRMobileReactNativeRecord.podspec` | The pod, which adds the iOS SDK's Swift package                                                         |
| `app.plugin.js`                     | The Expo config plugin                                                                                  |
| `test/`                             | Tests run with Node: `pnpm --filter @rrmobile/react-native-record test`                                 |
