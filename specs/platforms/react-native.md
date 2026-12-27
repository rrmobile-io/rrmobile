---
title: React Native
description: Scope and rules for the React Native SDK, two npm packages that wrap the Android and iOS SDKs, with its TypeScript API, markers, image URLs, identifiers, screen names and the Expo config plugin.
status: draft
order: 4
---

# React Native

## Scope

|                 |                                                                            |
| --------------- | -------------------------------------------------------------------------- |
| Code            | `sdks/react-native/record` and `sdks/react-native/upload`                  |
| Language        | TypeScript, with Kotlin on Android and Swift and Objective-C++ on iOS      |
| Records through | The Android and iOS SDKs                                                   |
| React Native    | 0.87 and later, the New Architecture only; tested with 0.87, 0.88 and 0.89 |
| Expo            | SDK 58 and later, in a development build                                   |
| Minimum OS      | Android 7 (API 24) and iOS 17, those of the native SDKs                    |
| Example apps    | `apps/react-native`, a bare app, and `apps/react-native-expo`, an Expo app |

The React Native SDK is a thin wrapper. It depends on the Android and iOS SDKs and adds a JavaScript API and the handling React Native needs ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)). How it is packaged and how it reaches the native SDKs is [decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges).

React Native draws its screens with Android Views and UIKit views, which the native SDKs record ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)). What they need to know of React Native's own views is [feature spec 010](/feature-specs/010-react-native-views).

## Rules

1. The SDK MUST NOT contain its own capture code. Capture belongs in the native SDKs.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow JavaScript conventions: Promises for async work.
4. Neither package MAY depend on Expo, React Navigation or Expo Router. The helpers for those take what the app hands them.
5. A call of the API MUST NOT throw into the app and MUST NOT crash it ([principle 5](/principles)). Without the native module, as in Expo Go, every call does nothing.

## TypeScript API

This is how the [SDK API](/api/) looks in TypeScript.

### Recording

```ts
import {
  record,
  setScreenName,
  addCustomEvent,
  addAnnotation,
  takeFullSnapshot,
} from "@rrmobile/react-native-record";

const stop = record({
  emit(event, isCheckout) {
    queue.push(event);
  },
  checkoutEveryNms: 5 * 60_000,
  sampling: { scroll: 150, input: "last" },
  maskTextSelector: ["account_number", /^card-/],
  errorHandler(error) {
    console.warn(error);
  },
});

setScreenName("Checkout");
addCustomEvent("checkout-started", { cartSize: 3 });
addAnnotation({ type: "timelineMarker", text: "Checkout started" });
takeFullSnapshot();

stop();
```

1. `record(options)` takes the options as one object, as rrweb's `record` does, and returns a function that stops the recording. `emit` is a property of the options, and its type is required: leaving it out does not compile.
2. Every call returns at once. The native SDK starts the recording on the main thread, a moment later. The calls reach it in the order they were made.
3. An event is a plain object with `type`, `data` and `timestamp`, as rrweb's events are. It is read from the JSON the native SDK writes, so `data` holds only JSON values.
4. `emit` is called on the JavaScript thread, one event at a time and in order. After `stop()` returns it is not called again, even for an event the native SDK had already sent.
5. Each event crosses from the native SDK into JavaScript, which costs time on the JavaScript thread for every event. An app that sends its recordings to a backend uses the [uploader](#uploader) with no `emit`, and no event crosses.
6. A second `record` while one is active starts nothing, reports an error to its `errorHandler` and returns a function that does nothing ([Recorder](/api/recorder#starting), rule 3).
7. `errorHandler(error)` is called on the JavaScript thread after the error happened in the native SDK. The error is an `Error` named `RRMobileError`.
8. `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` do nothing while no recording is active, as the [recorder](/api/recorder#while-recording) says.
9. `addCustomEvent(tag, payload)` takes any value that `JSON.stringify` writes. A value it cannot write is reported to the recording's `errorHandler`, and no event is added.
10. An annotation is `{ type: 'caption', text? }` or `{ type: 'timelineMarker', text }`.
11. When React Native tears down its instance, as on a reload of the JavaScript, every recording and the uploader that JavaScript started stop. Recording goes on only when the new JavaScript starts it again.

### Options in TypeScript

Where an [option](/api/options) has a type that TypeScript writes differently:

| Option                                                | In TypeScript                                                    |
| ----------------------------------------------------- | ---------------------------------------------------------------- |
| `blockSelector`, `ignoreSelector`, `maskTextSelector` | An array of strings and `RegExp`s                                |
| `maskTextPatterns`                                    | An array of `RegExp`s                                            |
| `maskInputOptions`                                    | An object from [input kind](/api/options#input-kinds) to boolean |
| `sampling.touchInteraction`                           | `true`, `false`, or an object from interaction name to boolean   |
| `sampling.input`                                      | `'all'` or `'last'`                                              |
| `maskTextKeywords`, `maskTextPatterns` left out       | The native SDK's built-in lists                                  |
| `inlineIconSize`                                      | The native SDKs' own option, passed on to both                   |
| `maxInlineIconLength`, `maxDrawingLength`             | The native SDKs' own options, passed on to both                  |
| `imageUrlParamsToRemove`                              | An array of query parameter names, or `'*'`                      |

1. A `RegExp` is handed to the native SDK as its source and its flags, and compiled there: with `java.util.regex` on Android and `NSRegularExpression` on iOS. The flags `i`, `m` and `s` are kept. `g`, `y` and `d` change nothing for a match and are dropped. `u` and `v` are dropped too, and a pattern that needs them may match differently. A pattern the platform cannot compile is reported to `errorHandler` and matches everything in its place: in `maskTextPatterns` it masks every text, and in a selector it takes every view with an identifier. It cannot say what is safe to record, so it hides more and not less. The report names the option and never quotes the pattern.
2. `maskTextFn`, `maskInputFn` and `transformImageUrlFn` are not options of the React Native SDK ([decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges)). The native SDK reads the screen on the main thread and cannot wait there for JavaScript. Masked text is always the native default: one `*` per character of an input, and `*` for every character that is not white space in a text. In place of `transformImageUrlFn`, `imageUrlParamsToRemove` (rule 4) cuts image URLs without JavaScript.
3. A value of the wrong type, such as a string for a number, is reported to `errorHandler` and replaced by its default ([Recorder](/api/recorder#errors), rule 5).
4. `imageUrlParamsToRemove` names the query parameters taken out of every http or https image URL before it is recorded, such as `['token', 'sig']`. A name matches a parameter whatever its case, once its percent-encoding is decoded. `'*'` takes out the whole query and the fragment. The rest of the URL, and the parameters kept, stay as they were written, and any other URL, such as a `data:` one, is not changed. The SDK hands the native SDKs a `transformImageUrlFn` of its own, written in native code, that does this on the main thread, so it applies wherever the native function does: to every network image, the image addresses of a recorded web page included ([Privacy](/api/privacy#image-urls)). Left out or empty, every image URL is recorded in full.

`RecordOptions.from(settings, base)` and `UploadOptions.from(settings, base)` take text or an object ([Options from data](/api/options#options-from-data)). Both need a base. `RecordOptions.from` returns the type of its base, with the `emit` it has. JavaScript reads the settings first, and a pattern that only the native SDK cannot compile matches everything there too (rule 1).

### Record plugins

```ts
const batteryPlugin: RecordPlugin = {
  name: "example/battery@1",
  options: { every: 60_000 },
  observer(callback, options) {
    const timer = setInterval(
      () => callback({ level: readLevel() }),
      options.every,
    );
    return () => clearInterval(timer);
  },
};

record({ emit, plugins: [batteryPlugin] });
```

1. A plugin has a `name`, `options` and an `observer`, as in [Plugins](/api/plugins). `observer(callback, options)` is called in JavaScript when the recording starts, and the function it returns when the recording stops.
2. Each `callback(payload)` adds a plugin event with the plugin's name and `payload`, written as JSON.
3. A plugin has no `eventProcessor` ([decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges)). A plugin with one is reported to `errorHandler`, and its observer still runs.

### Uploader

```ts
import * as Uploader from "@rrmobile/react-native-upload";

Uploader.start({
  serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
  publicApiKey: "public_key_...",
  meta: { environment: "production" },
  record: { includePii: true },
});

Uploader.addMeta({ plan: "pro" });
Uploader.addAnnotation({ type: "timelineMarker", text: "Checkout started" });
const id = Uploader.getRecordingId();

Uploader.stop(false);
```

1. The [uploader](/api/uploader) is the package `@rrmobile/react-native-upload`. It needs `@rrmobile/react-native-record` as a peer, so an app adds both: React Native links the native code only of the packages an app lists itself. The native uploader brings the native recorder with it.
2. The uploader's networking, its queue and its timers are the native uploader's. Its events do not cross into JavaScript.
3. `record` holds the record options other than `emit`, as on Android and iOS.
4. The `emit` option is `(event, isCheckout, sequenceId) => void`. With it, every event crosses into JavaScript, as `emit` of `record` does. `sequenceId` is `null` for a `recording-meta` event.
5. `getRecordingId()` returns the ID at once, as a string. It is a synchronous call into the native uploader.
6. `meta`, `addMeta` and `addPageviewMeta` take an object whose values are strings, finite numbers and booleans.
7. `setScreenName` and `takeFullSnapshot` stay calls of the recorder package.
8. What the native uploader does in the background, where it keeps the visitor ID and what it reports, is what the [Android](/platforms/android) and [iOS](/platforms/ios#uploader) pages say.

### Markers

```tsx
import { RRBlock, RRIgnore, RRMask, RRUnmask } from '@rrmobile/react-native-record';

<RRBlock><AccountMap /></RRBlock>
<RRMask><Text>{cardNumber}</Text></RRMask>
<RRUnmask><TextInput placeholder="City" /></RRUnmask>
<RRIgnore><TextInput placeholder="Search" /></RRIgnore>
```

| Component    | Control |
| ------------ | ------- |
| `<RRBlock>`  | Block   |
| `<RRIgnore>` | Ignore  |
| `<RRMask>`   | Mask    |
| `<RRUnmask>` | Unmask  |

1. Each marker is a native view of the SDK's own, a Fabric component, around its children. It takes the props of a `View`, so it can be styled and laid out as one.
2. The native view carries the marker as the native SDK's own markers do: on Android the tag of [Android Views](/platforms/android), and on iOS the word in `rrClass` of a [UIKit view](/platforms/ios#markers-of-a-uikit-view). The marker holds for everything inside it.
3. React Native never flattens a marker away, as it may flatten a `View` that draws nothing. A marker that draws nothing is still a view on the screen, and costs one view.
4. A marker is a view around the input, not on it: `<RRUnmask>` around a `<TextInput secureTextEntry>` does not unmask the password ([Password inputs](/api/privacy#password-inputs)).

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against:

1. A view has the identifiers React Native gives it: its `testID` and its `nativeID`. Either one, or both, may be set. A `nativeID` made only of digits is not an identifier: Reanimated gives its animated views such a `nativeID` of its own ([feature spec 010](/feature-specs/010-react-native-views), rule 12).
2. A selector matches a view when it matches either identifier. A keyword masks a text when it is one of the words of either identifier.
3. How the native SDKs find the two is [feature spec 010](/feature-specs/010-react-native-views).

```tsx
<Text testID="account_number">{account.number}</Text>
```

### Screen names

1. The native SDKs name a screen by the class of the activity or view controller in front ([Android](/platforms/android), [iOS](/platforms/ios#screen-names)). React Native puts most screens in one activity and in view controllers of its own and of its navigation libraries, so those names say little. An app names its screens from JavaScript.
2. `setScreenName(name)` names the current screen, as in [Recorder](/api/recorder#screens).
3. `recordScreenNames(navigationRef, options?)` names each screen of a React Navigation container by the name of its focused route, each time the container's state changes, and returns a function that stops it. Expo Router's `useNavigationContainerRef()` returns such a container, so the same call serves Expo Router.
4. `options.name(route)` returns the name for a route, such as its path; the default is the route's `name`. Returning `undefined` keeps the current name.
5. `useScreenName(name)` is a hook that sets the name when the component mounts and each time `name` changes. In an Expo Router layout, `useScreenName(usePathname())` names each screen by its path.
6. Neither helper imports React Navigation or Expo Router: `recordScreenNames` uses only the container's `addListener('state', …)` and `getCurrentRoute()`.

### Image URLs

```tsx
import { RRImageUrl } from "@rrmobile/react-native-record";

<RRImageUrl url={product.imageUrl}>
  <FastImage source={{ uri: product.signedImageUrl }} style={styles.photo} />
</RRImageUrl>;
```

1. An `Image` of React Native's records the URL of its `source` when that is an http or https address: the Android SDK reads it from the image view, and on iOS this SDK gives the image view the iOS SDK's image URL marker ([feature spec 010](/feature-specs/010-react-native-views), rules 18 and 19).
2. An `Image` of expo-image's records the URL of its source in the same way. Both native SDKs read it from expo-image's view, found by its class name, and depend on expo-image in no way ([feature spec 010](/feature-specs/010-react-native-views), rule 27).
3. The URL is recorded in full unless `imageUrlParamsToRemove` names parameters to take out of it ([Options in TypeScript](#options-in-typescript), rule 4). The React Native SDK has no `transformImageUrlFn`: an app that needs a URL rewritten in any other way gives the image the rewritten URL with `<RRImageUrl>`.
4. `<RRImageUrl url>` is the image URL marker. It is a native view around its children, made as the [markers](#markers) are (rules 1 and 3 there). It gives `url` to every image view inside it with the native SDK's own image URL marker: an `ImageView` on Android and a `UIImageView` on iOS, so it works with any image library that draws in one. Only an http or https address is given. With any other `url`, `null` or none, the images inside are recorded as they are without the marker.
5. The URL of `<RRImageUrl>` wins over the URL the SDK reads itself (rules 1 and 2). `imageUrlParamsToRemove` holds for it too.
6. The marker looks for the image views inside it when it is mounted, when its `url` changes and when one of its own children is added or removed, and once more after React Native has finished the mount it is in. It takes its URL off an image view that is no longer inside it. An image view that comes deeper inside it later, with no change to the marker's own children, is not found until one of these happens: the marker goes directly around the image.
7. A marker inside another marker keeps its own image views.
8. Without the native module, as in Expo Go, `<RRImageUrl>` is a plain `View`.

### Web views

[Web views](/api/web-views) in React Native. [Feature spec 004](/feature-specs/004-web-views) has the rules.

```tsx
import { RRWebView } from "@rrmobile/react-native-record/webview";

<RRWebView
  recordOptions={{ allowedOrigins: ["https://help.example.com"] }}
  source={{ uri: "https://help.example.com/returns" }}
/>;
```

1. `RRWebView` is the `WebView` of react-native-webview with one more prop, `recordOptions`: the [options](/api/web-views#options) of `recordWebView`, as an object with `allowedOrigins` and, when wanted, `scriptUrl`, `scriptIntegrity` and `keepDataUrls`. It takes every prop of `WebView`, and its ref is the `WebView`'s.
2. It comes from its own path, `@rrmobile/react-native-record/webview`. react-native-webview 14 or later is an optional peer dependency of the recorder package: an app that does not import that path does not need it.
3. React Native loads a web view's first page as the view is mounted, before JavaScript can reach the native view. `RRWebView` mounts the `WebView` without its `source`, hands the native view to the native SDK's `recordWebView`, and passes the `source` on once the native SDK has it: the first page is recorded. It starts loading a moment later than in a plain `WebView`.
4. `RRWebView` lays the `WebView` out inside a view of its own, which takes the `WebView`'s `containerStyle`, or `{ flex: 1, overflow: 'hidden' }` when there is none.
5. When the native module is missing, or the native SDK cannot record the web view, `RRWebView` passes the `source` on all the same, and the page is not recorded. An error of the native SDK, such as an origin that cannot be read, goes where [Web views](/api/web-views#calls), rule 4, says. When no web view comes inside `RRWebView`'s view within two seconds, that is reported to the `errorHandler` of the recording started last, if there is one.
6. A change of `recordOptions` records the web view again with the new options ([Web views](/api/web-views#calls), rule 2). When `RRWebView` unmounts, the recording of its pages stops.
7. The React Native SDK has no `recordWebView` function in TypeScript: a `WebView` mounted without `RRWebView` has loaded its first page by the time JavaScript can name it. Such a web view is a placeholder labelled `web`.
8. On iOS react-native-webview takes every user script off its web view when some of its props change, such as `injectedJavaScript` or `onMessage`. The iOS SDK adds its own again the next time it reads the screen ([iOS](/platforms/ios#web-views), rule 8), and the next page is recorded.

### Expo

```json
{
  "expo": {
    "plugins": [["@rrmobile/react-native-record", { "compose": true }]]
  }
}
```

1. The recorder package has an Expo config plugin. It sets the iOS deployment target to 17 at least, in the Podfile's properties.
2. Its one option is `compose`, `false` when left out. With `true` it sets `rrmobile.compose=true` in the Gradle properties of the Android project, for an app with Compose screens ([Name and package](#name-and-package), rule 5). The plugin changes nothing else.
3. The SDK records in a development build. In Expo Go there is no native module: the first call writes one warning, and every call does nothing.
4. The uploader package needs no plugin of its own.

## Name and package

| Part     | npm package                     | Android artifact             | iOS product      |
| -------- | ------------------------------- | ---------------------------- | ---------------- |
| Recorder | `@rrmobile/react-native-record` | `io.rrmobile.android:record` | `RRMobileRecord` |
| Uploader | `@rrmobile/react-native-upload` | `io.rrmobile.android:upload` | `RRMobileUpload` |

1. Each package pins the version of the native SDK it was released with, on both platforms. The first release pins 0.2.0, the first native release that records Android Views and UIKit.
2. On iOS the recorder's pod adds the native SDK with React Native's `spm_dependency`, from `https://github.com/rrmobile-io/rrmobile`, and the uploader's pod adds the product `RRMobileUpload` to the recorder's pod. React Native builds each pod with a Swift package in one shared folder, where two pods with Swift modules of their own clash, so one pod holds the package. An app does not add the Swift package itself.
3. While the SDK is built in this repo, it uses the native SDKs from their sources. On Android the app's `settings.gradle` includes `sdks/android` as a build, which takes the place of the artifacts, `record-compose` included. On iOS the environment variable `RRMOBILE_IOS_SDK_PATH`, set in the app's `Podfile`, names the repo's root, and the pod adds the Swift package from there.
4. The Android SDK is written for Kotlin 2.2 and its standard library, which React Native 0.87 and later compile with or above, and it asks an app to compile against Android 37.1, for Compose 1.13. An app on React Native compiles against Android 37 by default and raises it to 37.1. The two packages compile against 37.1 or newer themselves, whatever the app sets: a release build checks every library that depends on the Android SDK.
5. A screen that is drawn with Jetpack Compose, by a library for React Native or by the app's own native code, is read by the Android SDK's artifact for Compose, `io.rrmobile.android:record-compose` ([Android](/platforms/android#the-recorder-and-the-toolkits)). The packages do not bring it, so an app with no Compose gets none from them:
   1. An app with such screens sets the Gradle property `rrmobile.compose=true` in its `android/gradle.properties`. The recorder package then adds `record-compose`, in the version of the Android SDK it pins.
   2. Without the property such a screen is a placeholder labelled `compose`, and the Android SDK writes one warning to the log.
   3. `record-compose` depends on Compose UI 1.10, the lowest Compose it reads, so the build moves an older one up. react-native-pager-view 10 draws its pages with Compose, 1.7.8 unless the app sets `composeVersion` in its root `build.gradle`; the example apps set `ext.composeVersion = "1.13.1"`.
6. A release of both packages is tagged `react-native-v` and its version, such as `react-native-v0.2.0`. The pods take their sources from that tag. A workflow stages both packages on npm from the tag, once the native SDKs they pin are released, and the project owner approves each staged version before it can be installed.

## To be decided

- React Native's experimental Swift Package Manager mode, with no CocoaPods ([decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges)).
- Whether the time each event costs on the JavaScript thread with `emit` needs events sent in batches. Each crosses alone today.
- Views of libraries that draw in a way the native SDKs do not read, such as Skia's canvas, are placeholders. react-native-svg, on Android, and the gradients of react-native-linear-gradient and expo-linear-gradient are read. Which other ones get rules of their own is not decided.
