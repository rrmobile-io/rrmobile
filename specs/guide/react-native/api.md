---
title: React Native API
sidebarTitle: API
description: Every public call, option, component and type of the React Native SDK 0.2.1, with its signature and default.
status: accepted
order: 5
---

# React Native API

The public API of the React Native SDK 0.2.1. The recorder is `@rrmobile/react-native-record`, and the uploader `@rrmobile/react-native-upload`. [Record on React Native](/guide/react-native/record) shows how they are used together.

- Every call returns at once. The native SDK does the work on the main thread, in the order of the calls.
- No call throws into the app. What goes wrong goes to `errorHandler`: see [Errors](#errors).
- Without the native code, as in Expo Go, the first call writes a warning to the console and every call does nothing.
- Below 1.0 the API can still change.

## Uploader

Starts the recorder, gives the recording an ID and sends its events to a backend. The [Uploader](/api/uploader) page has its protocol and what it adds to a recording.

```ts
import * as Uploader from "@rrmobile/react-native-upload";

function start(options: UploadOptions): void;
function stop(resetRecordingId: boolean): void;
function getRecordingId(): string;
function addCustomEvent(tag: string, payload?: JSONValue | object): void;
function addAnnotation(annotation: Annotation): void;
function addMeta(payload: Record<string, MetaValue>): void;
function addPageviewMeta(payload: Record<string, MetaValue>): void;
```

| Call              | What it does                                                                                                                                |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `start`           | Starts recording and sending. When the uploader is already started, it stops first, as `stop(false)` does                                   |
| `stop`            | Stops recording and closes the recording. With `true` the next `start` begins a new recording; with `false` it carries on with the same one |
| `getRecordingId`  | The recording's ID. When there is none yet, the ID the next `start` uses. An empty string without the native code                           |
| `addCustomEvent`  | Adds a custom event. Called before the recording has started, the event is kept with its own time and sent once it has                      |
| `addAnnotation`   | Adds a caption or a timeline marker, kept the same way                                                                                      |
| `addMeta`         | Adds to the recording's metadata                                                                                                            |
| `addPageviewMeta` | Adds metadata for the current screen                                                                                                        |

A `MetaValue` is a string, a finite number or a boolean. `setScreenName` and `takeFullSnapshot` are the [recorder's](#recorder).

### UploadOptions

| Option                  | Type                            | Default           | What it is                                                                                                                                                                               |
| ----------------------- | ------------------------------- | ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `serverUrl`             | `string`                        | required          | Where events are sent: an `http`, `https`, `ws` or `wss` URL. `{recordingId}` is replaced by the ID                                                                                      |
| `publicApiKey`          | `string`                        | required          | The backend's public, write-only key, sent with every request                                                                                                                            |
| `meta`                  | `Record<string, MetaValue>`     | empty             | Added to the recording's metadata when it starts                                                                                                                                         |
| `sessionTimeout`        | `number`                        | `1800000`, 30 min | Milliseconds in the background after which the app's return starts a new recording                                                                                                       |
| `maxQueueBytes`         | `number`                        | `10000000`        | The most the queue of unsent events holds, in bytes of JSON                                                                                                                              |
| `sendInterval`          | `number`                        | `5000`            | Milliseconds an event waits before it is sent by POST, while the WebSocket is not open. At least 1000. Comes in the next release                                                         |
| `maxRetryInterval`      | `number`                        | `60000`           | The wait doubles after each request that failed, up to this many milliseconds. At least 1000. Comes in the next release                                                                  |
| `requestTimeout`        | `number`                        | `30000`           | A request with no answer after this many milliseconds has failed, and is sent again. At least 1000. Comes in the next release                                                            |
| `maxRequestBytes`       | `number`                        | `65000`           | The most bytes of events in one request. A larger event has a request of its own. Comes in the next release                                                                              |
| `maxSocketMessageBytes` | `number`                        | `1000000`         | An event with more bytes than this is sent by POST, also while the WebSocket is open. Set it to what your server or proxy takes in one message. Comes in the next release                |
| `allowedRedirects`      | `"any" \| "sameHost" \| "none"` | `"any"`           | Which redirects are followed: all, those to the same scheme, host and port, or none                                                                                                      |
| `record`                | `RecordOptionsWithoutEmit`      | empty             | The [recorder's options](#recordoptions) other than `emit`. Its `errorHandler` also gets the uploader's errors                                                                           |
| `emit`                  | function                        | none              | `(event, isCheckout, sequenceId) => void`. Also gets every event, with its place in the recording, which is `null` for a `recording-meta` event. Each event then crosses into JavaScript |

The recorder's `includePii` also decides what the uploader puts in the recording's metadata.

## Recorder

An app that uses the uploader does not call `record` itself.

```ts
function record(options: RecordOptions): () => void;
function setScreenName(name: string): void;
function addCustomEvent(tag: string, payload?: JSONValue | object): void;
function addAnnotation(annotation: Annotation): void;
function takeFullSnapshot(isCheckout?: boolean): void;
```

| Call               | What it does                                                                             |
| ------------------ | ---------------------------------------------------------------------------------------- |
| `record`           | Starts a recording, and returns the function that stops it. One recording runs at a time |
| `setScreenName`    | Names the current screen, until the next call                                            |
| `addCustomEvent`   | Adds a custom event. `payload` is anything `JSON.stringify` writes                       |
| `addAnnotation`    | Adds a caption or a timeline marker                                                      |
| `takeFullSnapshot` | Records a meta event and the whole screen now. `isCheckout` is `false` when left out     |

`addCustomEvent`, `addAnnotation` and `takeFullSnapshot` do nothing when no recording is active.

### RecordOptions

`emit` is required for `record`: `(event, isCheckout) => void`. It gets every event, one at a time and in order, on the JavaScript thread. Every other option may be left out, and the uploader takes the same ones in `record`.

| Option                   | Type                                  | Default  | What it does                                                                                                                           |
| ------------------------ | ------------------------------------- | -------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| `plugins`                | `RecordPlugin[]`                      | empty    | Plugins that add events: see [RecordPlugin](#recordplugin)                                                                             |
| `errorHandler`           | `(error: Error) => void`              | none     | Gets every error the SDK catches                                                                                                       |
| `checkoutEveryNth`       | `number`                              | none     | Takes a full snapshot after this many incremental events                                                                               |
| `checkoutEveryNms`       | `number`                              | none     | Takes a full snapshot when this many milliseconds have passed since the last one                                                       |
| `maskAllInputs`          | `boolean`                             | `true`   | Masks the value of every input                                                                                                         |
| `maskInputOptions`       | `Partial<Record<InputKind, boolean>>` | empty    | Which kinds of input are masked, when `maskAllInputs` is `false`                                                                       |
| `maskTextKeywords`       | `string[]`                            | built-in | Masks a text when a word of its view's `testID` or `nativeID` is in the list. Empty turns this off                                     |
| `maskTextPatterns`       | `RegExp[]`                            | built-in | Masks a text that matches: email addresses, card numbers, phone numbers. Empty turns it off                                            |
| `blockSelector`          | `(string \| RegExp)[]`                | empty    | Blocks every view whose `testID` or `nativeID` matches                                                                                 |
| `ignoreSelector`         | `(string \| RegExp)[]`                | empty    | Ignores every input whose `testID` or `nativeID` matches                                                                               |
| `maskTextSelector`       | `(string \| RegExp)[]`                | empty    | Masks every view whose `testID` or `nativeID` matches, and every view inside it                                                        |
| `includePii`             | `boolean`                             | `false`  | Puts the device model in every meta event                                                                                              |
| `inlineIconSize`         | `number`                              | `36`     | A small picture in one color, no larger than this many points, is recorded with its pixels. `0` records none                           |
| `maxInlineIconLength`    | `number`                              | `10000`  | A picture recorded with its pixels is left out when its `data:` address is longer than this many characters. Comes in the next release |
| `maxDrawingLength`       | `number`                              | `10000`  | A drawing with more characters of path data than this is recorded without its paths. `0` records no paths. Comes in the next release   |
| `imageUrlParamsToRemove` | `string[]`                            | empty    | Takes these query parameters out of every image address, whatever their case. `["*"]` takes out the whole query and the fragment       |
| `sampling`               | `Sampling`                            | below    | How often each kind of event is recorded                                                                                               |

`InputKind` is `"text"`, `"textarea"`, `"email"`, `"number"`, `"tel"`, `"url"`, `"search"` or `"select"`.

### Sampling

Times are in milliseconds.

| Field               | Type                                                    | Default | What it does                                                                                                                     |
| ------------------- | ------------------------------------------------------- | ------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `touchMove`         | `number \| false`                                       | `50`    | At most one touch position per this many milliseconds. `false` records none                                                      |
| `touchMoveCallback` | `number`                                                | `500`   | Touch positions are collected this long, then recorded as one event                                                              |
| `touchInteraction`  | `boolean \| Partial<Record<TouchInteraction, boolean>>` | `true`  | `false` records no touch interactions. An object turns single ones off: `Focus`, `Blur`, `TouchStart`, `TouchEnd`, `TouchCancel` |
| `scroll`            | `number`                                                | `100`   | At most one scroll position per scrolling view per this many milliseconds                                                        |
| `input`             | `"all" \| "last"`                                       | `"all"` | `"all"` records every change to an input; `"last"` only its value when editing ends                                              |
| `mutation`          | `number`                                                | `100`   | At most one UI change event per this many milliseconds                                                                           |

## Options from data

In the next release `RecordOptions.from` and `UploadOptions.from` read options from data, such as remote settings, so that you can change them without a release of your app:

```ts
const own = {
  blockSelector: ["account_map"],
  errorHandler: (error: unknown) => console.warn(error),
};
const record = {
  ...RecordOptions.from(settings, own),
  maskAllInputs: true,
};
```

```json
{
  "maskTextKeywords": ["salary", "iban"],
  "maskTextPatterns": ["\\bCH\\d{2}\\b"],
  "blockSelector": ["account_map", { "pattern": "^payment_", "flags": "i" }],
  "sampling": { "scroll": 250, "input": "last" }
}
```

- `settings` is the text of a JSON object, or an object. `RecordOptions` is imported from `@rrmobile/react-native-record`, as a value and not with `import type`.
- The second argument is your own options. The settings change what they hold and leave the rest. Both calls need it.
- The names are those of every rrmobile SDK, so the same settings work in all your apps, except for their patterns. `sampling.touchMove` is `false` for none, `sampling.input` is `all` or `last`, and `sampling.touchInteraction` is `true`, `false` or a map such as `{ "Focus": false }`. `allowedRedirects` is `any`, `sameHost` or `none`.
- A regular expression is a map with `pattern` and `flags`, of which `i`, `m` and `s` are read. In `maskTextPatterns` plain text is a pattern too.
- **Do not share patterns between platforms**, in `maskTextPatterns` or in a selector. Each platform reads them with an engine of its own, so a pattern that works on one can fail on another, or match something else. JavaScript reads them first, and then Android or iOS. Load settings with patterns for each platform, by `Platform.OS`, and test them there. For example, `(?<card_number>\d{16})` is a pattern in JavaScript and not on iOS, where the name of a group has no `_`.
- A list replaces your list. `sampling`, `maskInputOptions` and `meta` are changed key by key.
- For `UploadOptions.from` the record options are in a map under `record`. `serverUrl`, `publicApiKey` and options that are code, such as `errorHandler`, are never read from settings: set them in your own options.
- Nothing is thrown. A setting that cannot be used is left out and reported to `errorHandler`, by name and without its value. A pattern that JavaScript cannot read matches everything. One that JavaScript reads and the phone does not is reported and matches everything too, as for a `RegExp` of yours.
- Settings can turn masking off, and a list they hold can lack an entry of yours. What must hold whatever they say, set afterwards, as `maskAllInputs` above.
- Settings that arrive while a recording runs hold from the next `start`.

## Components

```tsx
function RRBlock(props: MarkerProps): JSX.Element;
function RRMask(props: MarkerProps): JSX.Element;
function RRUnmask(props: MarkerProps): JSX.Element;
function RRIgnore(props: MarkerProps): JSX.Element;
function RRImageUrl(props: ImageUrlProps): JSX.Element;
```

| Component      | What is recorded                                                                                                             |
| -------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `<RRBlock>`    | Nothing: a placeholder of the same size takes its place                                                                      |
| `<RRMask>`     | The content, with its text and the values of its inputs masked                                                               |
| `<RRUnmask>`   | The content, with text and values as they are. A password stays masked                                                       |
| `<RRIgnore>`   | An input, but not the changes to its value                                                                                   |
| `<RRImageUrl>` | The image inside it, by its `url`, which is a `string`, `null` or `undefined`. Only an `http` or `https` address is recorded |

Each is a view around its children, and takes the props of a `View`.

## Screen names

```ts
function recordScreenNames(
  navigation: NavigationContainerLike,
  options?: { name?: (route: ScreenRoute) => string | undefined },
): () => void;

function useScreenName(name: string | null | undefined): void;
```

- `recordScreenNames` names each screen of a React Navigation or Expo Router container by its focused route, and returns the function that stops it. `name` gives another name, or `undefined` to keep the current one. A `ScreenRoute` has `name`, and may have `key`, `params` and `path`.
- `useScreenName` is a hook. It sets the name when the component mounts and each time it changes.

## Events

```ts
type RecordedEvent = {
  type: number;
  data: { [key: string]: JSONValue };
  timestamp: number;
};

type Annotation =
  | { type: "caption"; text?: string | null }
  | { type: "timelineMarker"; text: string };
```

- A `RecordedEvent` is in rrweb's envelope: `type` is one of rrweb's event type numbers, and `timestamp` is in milliseconds since the Unix epoch.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.
- A caption shows on the replay until the next one; no text clears it. A timeline marker is a point on the replay's timeline; one with empty text is ignored.

## RecordPlugin

```ts
type RecordPlugin<Options = unknown> = {
  name: string;
  options?: Options;
  observer?: (
    callback: (payload: JSONValue) => void,
    options: Options,
  ) => (() => void) | void;
};
```

- `name` is in every event the plugin adds. It must not start with `rrmobile/`, which is the SDK's own.
- `observer` is called once when the recording starts, with `options` as given. Each call of `callback` adds a plugin event with that payload. It may return the function that stops it.
- A plugin has no `eventProcessor`, because events do not pass through JavaScript.

## Web views

From `@rrmobile/react-native-record/webview`:

```tsx
type RRWebViewProps = WebViewProps & { recordOptions: WebViewRecordOptions };

type WebViewRecordOptions = {
  allowedOrigins: readonly string[];
  scriptUrl?: string;
  scriptIntegrity?: string;
  keepDataUrls?: boolean;
};
```

| Option            | What it is                                                                                                                      |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `allowedOrigins`  | The origins whose pages are recorded, such as `https://shop.example.com`. `*.` matches subdomains. Not empty, and not `*` alone |
| `scriptUrl`       | Where the page loads rrweb's recorder. Left out, rrweb 2.4.0 from rrweb's CDN. Set with `scriptIntegrity`                       |
| `scriptIntegrity` | The script's integrity hash, such as `sha384-…`                                                                                 |
| `keepDataUrls`    | Keeps `data:` URLs in the page's events. They can hold the page's image data                                                    |

`<RRWebView>` is the `WebView` of react-native-webview, with the same ref, whose pages are recorded. [Web views on React Native](/guide/react-native/web-views) shows how to use it, and [Web views](/features/004-web-views) explains how it works.

## Expo config plugin

`@rrmobile/react-native-record` in the `plugins` of the app's config raises the iOS deployment target to 17.

| Option    | Type      | Default | What it does                                                                                                                         |
| --------- | --------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `compose` | `boolean` | `false` | On Android, adds the SDK's reader of [Jetpack Compose](/guide/react-native/components#jetpack-compose), for an app with such screens |

## Errors

`errorHandler` is called on the JavaScript thread with an `Error` whose `name` is `RRMobileError`. Its `message` says what went wrong.

| What is reported                | When                                                                                                                                      |
| ------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| A recording is already active   | `record` is called while one runs. Nothing is started                                                                                     |
| A required option is missing    | `record` has no `emit`, or `start` no `serverUrl` or `publicApiKey`. Nothing is started                                                   |
| A value an option cannot have   | It has the wrong type, or is out of range. Its default is used. In the next release a pattern the platform cannot read matches everything |
| Something that is not used here | A plugin's `eventProcessor`, `maskInputFn`, `maskTextFn` or `transformImageUrlFn`                                                         |
| A value that cannot be JSON     | A payload that `JSON.stringify` cannot write. No event is added                                                                           |
| `emit` or a plugin threw        | The recording goes on                                                                                                                     |
| The upload queue is full        | Events are dropped until it has been sent                                                                                                 |
| An error of the native SDK's    | In its own words                                                                                                                          |

A send that fails is not reported: the uploader sends the events again.
