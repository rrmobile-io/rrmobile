---
title: Record on React Native
sidebarTitle: Record
description: Start recording in a React Native or Expo app, send the recordings to a backend, name screens, add events, keep private data out, and record images and web pages.
status: accepted
order: 2
---

# Record on React Native

The recorder's calls and components come from `@rrmobile/react-native-record`, and the uploader's from `@rrmobile/react-native-upload`. To add them, see [Install on React Native](/guide/react-native/install).

## Start recording

The uploader starts the recorder and sends its events to a backend. Start it once, when the app's JavaScript starts, such as in `index.js` or at the top of an Expo Router root layout:

```ts
import * as Uploader from "@rrmobile/react-native-upload";

Uploader.start({
  serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
  publicApiKey: "public_key_...",
  meta: { appVersion: "2.4.0" },
});
```

| Option         | What it is                                                                                               |
| -------------- | -------------------------------------------------------------------------------------------------------- |
| `serverUrl`    | Your backend. The uploader puts the recording's ID in place of `{recordingId}`                           |
| `publicApiKey` | The key your backend knows the app by. It ships inside the app, so it is not a secret                    |
| `meta`         | Data about the whole recording, such as the app's version. Each value is a string, a number or a boolean |
| `record`       | The recorder's options, such as the [privacy](#privacy) settings: `record: { ... }`                      |

The uploader sends over a WebSocket and falls back to HTTP POST. It speaks the protocol of rrweb Cloud, the one rrweb's `@rrweb/browser-client` uses. The backend is yours; see [Replay](/guide/replay).

Recording and sending are done in native code, by the Android and iOS SDKs. No event crosses into JavaScript.

While it records:

```ts
Uploader.addMeta({ plan: "pro" });
const id = Uploader.getRecordingId();
```

`getRecordingId()` returns the ID the recording is stored under, for example to put in a bug report.

To stop:

```ts
Uploader.stop(true);
```

With `true` the next `start` begins a new recording. With `false` it carries on with the same one, as when recording is paused.

A reload of the JavaScript, as while developing, stops the recording. It starts again when the new JavaScript calls `start`.

## Record without the uploader

An app that sends events itself uses the recorder alone. It hands each event to `emit`:

```ts
import { record } from "@rrmobile/react-native-record";

const stop = record({
  emit(event, isCheckout) {
    queue.push(event);
  },
});

stop();
```

- The options and `emit` are one object, as in rrweb's `record`.
- An event is a plain object with `type`, `data` and `timestamp`, which `JSON.stringify` writes as it is.
- The events arrive one at a time and in order, on the JavaScript thread.
- **Each event crosses from native code into JavaScript,** which costs time on the JavaScript thread. An app that only sends its recordings to a backend is better off with the uploader.
- One recording runs at a time. An app that uses the uploader does not call `record` itself.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.

## Name screens

React Native shows most screens in one activity or view controller, so the app names them.

**With React Navigation,** give the container's ref to `recordScreenNames`, once:

```tsx
import {
  NavigationContainer,
  useNavigationContainerRef,
} from "@react-navigation/native";
import { recordScreenNames } from "@rrmobile/react-native-record";
import { useEffect } from "react";

export function App() {
  const navigation = useNavigationContainerRef();
  useEffect(() => recordScreenNames(navigation), [navigation]);

  return (
    <NavigationContainer ref={navigation}>
      <RootStack />
    </NavigationContainer>
  );
}
```

Each screen is named by its route. A function gives another name, or `undefined` to keep the current one:

```ts
recordScreenNames(navigation, {
  name: (route) => (route.name === "Filters" ? undefined : route.name),
});
```

**With Expo Router,** name each screen by its path, in the root layout:

```tsx
import { useScreenName } from "@rrmobile/react-native-record";
import { Stack, usePathname } from "expo-router";

export default function RootLayout() {
  useScreenName(usePathname());
  return <Stack />;
}
```

A path holds the values of its parameters, such as `/product/42`. To record the route alone, give Expo Router's `useNavigationContainerRef()` to `recordScreenNames` instead.

**Anywhere,** `setScreenName("Checkout")` names the current screen. The name holds until the next one.

## Events and markers

```ts
Uploader.addCustomEvent("checkout-started", { cartSize: 3 });
Uploader.addAnnotation({ type: "timelineMarker", text: "Checkout started" });
Uploader.addAnnotation({ type: "caption", text: "Paying with a saved card" });
```

- A custom event carries a tag and any value that can be written as JSON. It is recorded as given, never masked, so keep private data out of it.
- A timeline marker is a point on the replay's timeline. A caption shows on the replay until the next one.
- Without the uploader, import the same calls from `@rrmobile/react-native-record`.
- No call throws when nothing is recording. The uploader's calls may come before `start`: it keeps them and records them, with their own times, once its recording has begun. The recorder's calls do nothing then.

## Privacy

By default:

- What people type is masked in every input.
- Text outside inputs is masked when it looks private: an email address, a card number or a phone number, or a view whose [identifier](#identifiers) holds a word such as `password`, `card`, `email`, `phone` or `address`.
- The device's model is left out. `includePii: true` puts it in. The user's language is recorded with and without it.

Masking happens in native code, before an event leaves the recorder, so nothing that is masked reaches JavaScript or the backend.

Four components change what is recorded of everything inside them:

```tsx
import {
  RRBlock,
  RRIgnore,
  RRMask,
  RRUnmask,
} from "@rrmobile/react-native-record";

<RRBlock><AccountMap /></RRBlock>
<RRMask><Text>{cardNumber}</Text></RRMask>
<RRUnmask><TextInput placeholder="City" /></RRUnmask>
<RRIgnore><TextInput placeholder="Search" /></RRIgnore>
```

| Component    | What is recorded                                               |
| ------------ | -------------------------------------------------------------- |
| `<RRBlock>`  | Nothing: a placeholder of the same size takes its place        |
| `<RRMask>`   | The content, with its text and the values of its inputs masked |
| `<RRUnmask>` | The content, with text and values as they are                  |
| `<RRIgnore>` | An input, but not what is typed into it                        |

- Block wins over the others.
- **Each marker is a view around its children,** so it takes part in the layout. It takes the props of a `View`, such as `style`.
- A password input, one with `secureTextEntry`, stays masked inside `<RRUnmask>`.

### Identifiers

The same controls apply by identifier, without a component around the view. A view's identifiers are its `testID` and its `nativeID`:

```tsx
<Text testID="account_number">{account.number}</Text>
```

```ts
Uploader.start({
  serverUrl,
  publicApiKey,
  record: {
    blockSelector: ["account_map"],
    maskTextSelector: ["account_number", /^payment_/],
    ignoreSelector: ["search_field"],
  },
});
```

- A selector is a string, matched whole, or a `RegExp`. It matches a view when it matches either identifier.
- A `nativeID` made only of digits is not an identifier: animation libraries set such ones themselves.
- `maskTextKeywords` and `maskTextPatterns` replace the built-in words and patterns.
- **A `RegExp` runs in native code,** with the platform's own engine. The flags `i`, `m` and `s` are kept, and the others are dropped. In the next release a pattern the platform cannot read is reported to `errorHandler` and matches everything, so that nothing it should hide is recorded: it masks every text, or blocks, ignores or masks every view with an identifier.

Masked text is always one `*` for each character. The options that are functions on the other platforms, `maskInputFn`, `maskTextFn` and `transformImageUrlFn`, do not exist here: the screen is read in native code, which cannot wait for JavaScript.

## Images

The screen is never captured. An `Image` of React Native or of expo-image that is loaded from the web is recorded by its address, with nothing to add. A picture of the app's own, such as `require("./bag.png")`, replays as an empty box of its size.

For any other image library, `<RRImageUrl>` gives the address:

```tsx
<RRImageUrl url={product.imageUrl}>
  <FastImage source={{ uri: product.imageUrl }} style={styles.photo} />
</RRImageUrl>
```

An address is recorded in full, with a token it may carry. `imageUrlParamsToRemove` takes query parameters out of every address first, and `["*"]` takes out all of them:

```ts
record: {
  imageUrlParamsToRemove: ["token", "sig"];
}
```

[Components and libraries](/guide/react-native/components#images) has the rest.

## Web pages

A page inside a web view is recorded with rrweb when the app uses `RRWebView`, the `WebView` of react-native-webview with one more prop:

```tsx
import { RRWebView } from "@rrmobile/react-native-record/webview";

<RRWebView
  recordOptions={{ allowedOrigins: ["https://shop.example.com"] }}
  source={{ uri: "https://shop.example.com/help" }}
/>;
```

[Web views on React Native](/guide/react-native/web-views) has the rest, and [Web views](/features/004-web-views) explains how it works.

## Errors

The SDK never throws into the app. What goes wrong is reported to `errorHandler`:

```ts
Uploader.start({
  // ...
  record: { errorHandler: (error) => console.warn("replay", error) },
});
```

With the uploader, set it in `record`. **Without an `errorHandler` most errors show nowhere,** so set one while you add the SDK.

## Other options

| Option             | Default       | What it does                                                                      |
| ------------------ | ------------- | --------------------------------------------------------------------------------- |
| `checkoutEveryNms` | none          | Takes a fresh snapshot of the screen this often, so a replay can start from there |
| `checkoutEveryNth` | none          | The same, after this many events                                                  |
| `sampling`         | mostly 100 ms | How often UI changes, scrolling, typing and touch movement are recorded           |
| `plugins`          | none          | Plugins that add events of their own                                              |

The next release can read options from remote settings: see [Options from data](/guide/react-native/api#options-from-data).

The [React Native API](/guide/react-native/api) lists every option.

Next: [Components and libraries on React Native](/guide/react-native/components).
