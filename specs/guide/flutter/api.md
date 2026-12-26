---
title: Flutter API
sidebarTitle: API
description: Every public call, option and type of the Flutter SDK 0.2.0, with its signature and default.
status: accepted
order: 6
---

# Flutter API

The public API of the Flutter SDK 0.2.0. The recorder's types are in `package:rrmobile_record/rrmobile_record.dart`, and the uploader's in `package:rrmobile_upload/rrmobile_upload.dart`. [Record on Flutter](/guide/flutter/record) shows how they are used together.

- `RRMobileUpload` and `RRMobile` have only static members. Call them on the isolate that runs the UI.
- No call throws into the app. What goes wrong goes to `errorHandler`: see [Errors](#errors).
- Below 1.0 the API can still change.

## RRMobileUpload

Starts the recorder, gives the recording an ID and sends its events to a backend. The [Uploader](/api/uploader) page has its protocol and what it adds to a recording.

```dart
abstract final class RRMobileUpload {
  static const String version;
  static void start(UploadOptions options);
  static void stop({bool resetRecordingId = false});
  static String getRecordingId();
  static void addCustomEvent(String tag, [Object? payload]);
  static void addAnnotation(RRAnnotation annotation);
  static void addMeta(Map<String, Object> payload);
  static void addPageviewMeta(Map<String, Object> payload);
}
```

| Call              | What it does                                                                                                                                                                 |
| ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `start`           | Starts recording and sending. When the uploader is already started, it stops first, as `stop()` does. On Android and iOS it starts the native SDK, and on the web rrweb      |
| `stop`            | Stops recording and closes the recording. With `true` the next `start` begins a new recording; with `false` it carries on with the same one                                  |
| `getRecordingId`  | The recording's ID. When there is none yet, the ID the next `start` uses. On Android and iOS the native SDK makes it, and this is the empty string until it has reached Dart |
| `addCustomEvent`  | Adds a custom event. Called before the recording has started, the event is kept with its own time and sent once it has                                                       |
| `addAnnotation`   | Adds a caption or a timeline marker, kept the same way                                                                                                                       |
| `addMeta`         | Adds to the recording's metadata. Values are strings, numbers and booleans                                                                                                   |
| `addPageviewMeta` | Adds metadata for the current screen. Values are strings, numbers and booleans                                                                                               |

`version` is the version of the package. `RRMobile` has one too.

### UploadOptions

```dart
UploadOptions(
  serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
  publicApiKey: 'public_key_...',
)
```

| Option                  | Type                  | Default           | What it is                                                                                                                                                                          |
| ----------------------- | --------------------- | ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `serverUrl`             | `String`              | required          | Where events are sent: an `http`, `https`, `ws` or `wss` URL. `{recordingId}` is replaced by the ID                                                                                 |
| `publicApiKey`          | `String`              | required          | The backend's public, write-only key, sent with every request                                                                                                                       |
| `meta`                  | `Map<String, Object>` | empty             | Added to the recording's metadata when it starts                                                                                                                                    |
| `sessionTimeout`        | `int`                 | `1800000`, 30 min | Milliseconds in the background after which the app's return starts a new recording. Has no effect on the web while rrweb records                                                    |
| `maxQueueBytes`         | `int`                 | `10000000`        | The most the queue of unsent events holds, in bytes of JSON                                                                                                                         |
| `sendInterval`          | `int`                 | `5000`            | Milliseconds an event waits before it is sent by POST, while the WebSocket is not open. At least 1000. Comes in the next release                                                    |
| `maxRetryInterval`      | `int`                 | `60000`           | The wait doubles after each request that failed, up to this many milliseconds. At least 1000. Comes in the next release                                                             |
| `requestTimeout`        | `int`                 | `30000`           | A request with no answer after this many milliseconds has failed, and is sent again. At least 1000. Comes in the next release                                                       |
| `maxRequestBytes`       | `int`                 | `65000`           | The most bytes of events in one request. A larger event has a request of its own. Comes in the next release                                                                         |
| `maxSocketMessageBytes` | `int`                 | `1000000`         | An event with more bytes than this is sent by POST, also while the WebSocket is open. Set it to what your server or proxy takes in one message. Comes in the next release           |
| `allowedRedirects`      | `AllowedRedirects`    | `any`             | Which redirects are followed: `any`, `sameHost` (same scheme, host and port) or `none`. On the web only `any` applies                                                               |
| `record`                | `RecordOptions`       | `RecordOptions()` | The recorder's options. Its `errorHandler` also gets the uploader's errors                                                                                                          |
| `emit`                  | `UploaderEmit?`       | `null`            | Also gets every event, with its place in the recording. A `recording-meta` event has none. Not called on Android and iOS                                                            |
| `domain`                | `String?`             | `null`            | The app's ID for the recording's metadata, on macOS, Windows, Linux and the web. On the web the page's host when it is left out. On Android and iOS the native SDK gives it         |
| `visitor`               | `String?`             | `null`            | The visitor for the metadata, sent with `includePii` only, on the same platforms. Left out, it lasts as long as the process, or on the web as long as the browser keeps its storage |

`copyWith(...)` returns the options with some of them changed.

```dart
typedef UploaderEmit = void Function(RREvent event, bool isCheckout, int? sequenceId);
```

The recorder's `includePii` also decides what the uploader puts in the recording's metadata.

## RRMobile

The recorder. An app that uses the uploader does not call `record` or `recordAsStream` itself.

```dart
abstract final class RRMobile {
  static const String version;
  static StopHandle record({
    required RecordEmit emit,
    RecordOptions options = const RecordOptions(),
  });
  static Stream<RecordedEvent> recordAsStream([RecordOptions options = const RecordOptions()]);
  static StopHandle attach({AttachOptions options = const AttachOptions()});
  static void setScreenName(String name);
  static void addCustomEvent(String tag, [Object? payload]);
  static void addAnnotation(RRAnnotation annotation);
  static void takeFullSnapshot({bool isCheckout = false});
}
```

| Call               | What it does                                                                                                                                                                                |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `record`           | Starts a recording made in Dart, of Flutter's own screens. `emit` gets every event, one at a time and in order. One recording runs at a time                                                |
| `recordAsStream`   | The same as a stream with one listener: listening starts the recording, and cancelling the subscription stops it. It never drops an event                                                   |
| `attach`           | Joins a recording that Kotlin or Swift started, or on the web one that the page started with rrweb. It may be called before that recording starts. Does nothing on macOS, Windows and Linux |
| `setScreenName`    | Names the current screen, until the next call. With no recording, the next one uses it                                                                                                      |
| `addCustomEvent`   | Adds a custom event. `payload` is anything JSON can hold: strings, numbers, booleans, lists and maps with string keys                                                                       |
| `addAnnotation`    | Adds a caption or a timeline marker                                                                                                                                                         |
| `takeFullSnapshot` | Records a meta event and the whole screen now                                                                                                                                               |

`addCustomEvent`, `addAnnotation` and `takeFullSnapshot` do nothing when no recording is active.

### RecordOptions

Every option has a default. `copyWith(...)` returns the options with some of them changed.

| Option                | Type                                  | Default        | What it does                                                                                                                           |
| --------------------- | ------------------------------------- | -------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| `plugins`             | `List<RecordPlugin>`                  | empty          | Plugins that add events or change them before `emit`: see [RecordPlugin](#recordplugin)                                                |
| `errorHandler`        | `RecordErrorHandler?`                 | `null`         | Gets every error the recorder catches                                                                                                  |
| `checkoutEveryNth`    | `int?`                                | `null`         | Takes a full snapshot after this many incremental events                                                                               |
| `checkoutEveryNms`    | `int?`                                | `null`         | Takes a full snapshot when this many milliseconds have passed since the last one                                                       |
| `maskAllInputs`       | `bool`                                | `true`         | Masks the value of every input                                                                                                         |
| `maskInputOptions`    | `Map<InputKind, bool>`                | empty          | Which kinds of input are masked, when `maskAllInputs` is `false`                                                                       |
| `maskInputFn`         | `String Function(String, ViewInfo)?`  | `null`         | Makes an input's masked value. Without it, one `*` per character                                                                       |
| `maskTextFn`          | `String Function(String, ViewInfo)?`  | `null`         | Makes the masked form of other text. Without it, a `*` for each character but white space                                              |
| `maskTextKeywords`    | `List<String>?`                       | built-in       | Masks a text when a word of its widget's identifier is in the list. `null` is the built-in list, and empty turns it off                |
| `maskTextPatterns`    | `List<RegExp>?`                       | built-in       | Masks a text that matches: email addresses, card numbers, phone numbers. `null` and empty work the same way                            |
| `blockSelector`       | `List<Object>`                        | empty          | Blocks every widget whose identifier matches: a `String` equal to it, or a `RegExp`                                                    |
| `ignoreSelector`      | `List<Object>`                        | empty          | Ignores every input whose identifier matches                                                                                           |
| `maskTextSelector`    | `List<Object>`                        | empty          | Masks every widget whose identifier matches, and everything inside it                                                                  |
| `transformImageUrlFn` | `String? Function(String, ViewInfo)?` | `null`         | Changes the address recorded for a network image. `null` records a placeholder                                                         |
| `includePii`          | `bool`                                | `false`        | Puts the device model in every meta event, on Android and iOS                                                                          |
| `sampling`            | `Sampling`                            | `Sampling()`   | How often each kind of event is recorded                                                                                               |
| `inlineIconSize`      | `int`                                 | `36`           | An icon whose outline cannot be read, no larger than this many points, is recorded with its pixels. `0` records none                   |
| `maxInlineIconLength` | `int`                                 | `10000`        | A picture recorded with its pixels is left out when its `data:` address is longer than this many characters. Comes in the next release |
| `maxDrawingLength`    | `int`                                 | `10000`        | A drawing with more characters of path data than this is recorded without its paths. `0` records no paths. Comes in the next release   |
| `appVersion`          | `String?`                             | `null`         | The app's version for the meta event. On Android and iOS it replaces the one the system knows                                          |
| `appBuild`            | `String?`                             | `null`         | The app's build number for the meta event, the same way                                                                                |
| `webScripts`          | `WebScripts`                          | `WebScripts()` | On the web: where rrweb and the converter come from. See [Web scripts](#web-scripts)                                                   |

### AttachOptions

The options that are Dart code. Every other option is the one of the recording that `attach` joins.

| Option                | Type                                  | Default        | What it does                                                                |
| --------------------- | ------------------------------------- | -------------- | --------------------------------------------------------------------------- |
| `plugins`             | `List<RecordPlugin>`                  | empty          | Plugins whose `observer` runs in Dart. Their `eventProcessor` is not called |
| `errorHandler`        | `RecordErrorHandler?`                 | `null`         | Gets every error the Dart side catches                                      |
| `maskInputFn`         | `String Function(String, ViewInfo)?`  | `null`         | As in `RecordOptions`, for what Flutter draws                               |
| `maskTextFn`          | `String Function(String, ViewInfo)?`  | `null`         | As in `RecordOptions`, for what Flutter draws                               |
| `transformImageUrlFn` | `String? Function(String, ViewInfo)?` | `null`         | As in `RecordOptions`, for what Flutter draws                               |
| `webScripts`          | `WebScripts`                          | `WebScripts()` | On the web: where the converter comes from                                  |

### Sampling

Times are in milliseconds.

| Field               | Type                          | Default | What it does                                                                            |
| ------------------- | ----------------------------- | ------- | --------------------------------------------------------------------------------------- |
| `touchMove`         | `int?`                        | `50`    | At most one touch position per this many milliseconds. `null` records none              |
| `touchMoveCallback` | `int`                         | `500`   | Touch positions are collected this long, then recorded as one event                     |
| `touchInteraction`  | `bool`                        | `true`  | `false` records no touch interactions                                                   |
| `touchInteractions` | `Map<TouchInteraction, bool>` | empty   | Turns single interactions off: `focus`, `blur`, `touchStart`, `touchEnd`, `touchCancel` |
| `scroll`            | `int`                         | `100`   | At most one scroll position per scrolling view per this many milliseconds               |
| `input`             | `InputSampling`               | `all`   | `all` records every change to an input; `last` only its value when editing ends         |
| `mutation`          | `int`                         | `100`   | At most one UI change event per this many milliseconds                                  |

## Options from data

In the next release `RecordOptions.from` and `UploadOptions.from` read options from data, such as remote settings, so that you can change them without a release of your app:

```dart
final own = RecordOptions(
  blockSelector: ['account_map'],
  errorHandler: (error) => debugPrint('$error'),
);
final record = RecordOptions.from(settings, own).copyWith(maskAllInputs: true);
```

```json
{
  "maskTextKeywords": ["salary", "iban"],
  "maskTextPatterns": ["\\bCH\\d{2}\\b"],
  "blockSelector": ["account_map", { "pattern": "^payment_", "flags": "i" }],
  "sampling": { "scroll": 250, "input": "last" }
}
```

- `settings` is the text of a JSON object, or a map.
- The second argument is your own options. The settings change what they hold and leave the rest. `UploadOptions.from` always needs it; without it `RecordOptions.from` changes the defaults.
- The names are those of every rrmobile SDK, so the same settings work in all your apps, except for their patterns. `sampling.touchMove` is `false` for none, `sampling.input` is `all` or `last`, and `sampling.touchInteraction` is `true`, `false` or a map such as `{ "Focus": false }`. `allowedRedirects` is `any`, `sameHost` or `none`.
- A regular expression is a map with `pattern` and `flags`, of which `i`, `m` and `s` are read. In `maskTextPatterns` plain text is a pattern too.
- **Do not share patterns between platforms**, in `maskTextPatterns` or in a selector. Each platform reads them with an engine of its own, so a pattern that works on one can fail on another, or match something else. Dart reads them for Flutter's own screens, and Android and iOS for native content. Load settings with patterns for each platform, by `defaultTargetPlatform`, and test them there. For example, `(?<card_number>\d{16})` is a pattern in JavaScript and not on iOS, where the name of a group has no `_`.
- A list replaces your list. `sampling`, `maskInputOptions` and `meta` are changed key by key.
- For `UploadOptions.from` the record options are in a map under `record`. `serverUrl`, `publicApiKey` and options that are code, such as `errorHandler`, are never read from settings: set them in your own options.
- Nothing is thrown. A setting that cannot be used is left out and reported to `errorHandler`, by name and without its value. A pattern that Dart cannot read matches everything. For native content, one that Dart reads and the phone does not is reported and matches everything too, as for a `RegExp` of yours.
- Settings can turn masking off, and a list they hold can lack an entry of yours. What must hold whatever they say, set afterwards, as `maskAllInputs` above.
- Settings that arrive while a recording runs hold from the next `start`.

## Markers

Widgets that change what is recorded of their child. They share the base class `RRMarker`.

```dart
const RRBlock({Key? key, bool enabled = true, required Widget child});
const RRMask({Key? key, bool enabled = true, required Widget child});
const RRUnmask({Key? key, bool enabled = true, required Widget child});
const RRIgnore({Key? key, bool enabled = true, required Widget child});
const RRIdentifier({Key? key, bool enabled = true, required String identifier, required Widget child});
const RRImageUrl({Key? key, bool enabled = true, required String url, required Widget child});
```

| Widget         | What is recorded                                                                                              |
| -------------- | ------------------------------------------------------------------------------------------------------------- |
| `RRBlock`      | Nothing: a placeholder of the same size takes its place                                                       |
| `RRMask`       | The child, with its text and the values of its inputs masked                                                  |
| `RRUnmask`     | The child, with text and values as they are. A password stays masked unless its field is alone in the marker  |
| `RRIgnore`     | An input, but not the changes to its value                                                                    |
| `RRIdentifier` | The child, with this identifier for selectors and keywords. It wins over a `Semantics` identifier and a `Key` |
| `RRImageUrl`   | The first image inside it, with this address. It wins over an address the SDK reads itself                    |

- `enabled: false` makes a marker do nothing, without a change to the tree.
- `RRWebView` is a marker too: see [Web views](#web-views).

## RRScreenObserver

```dart
class RRScreenObserver extends NavigatorObserver {
  RRScreenObserver({String? Function(Route<dynamic> route)? nameOf});
}
```

Names each screen by its route. Give it to a `Navigator`, to an app's `navigatorObservers` or to a router. Without `nameOf` the name is the route's `settings.name`. A route with no name, or one that `nameOf` returns `null` for, keeps the current name.

## Events

```dart
class RREvent {
  final int type;
  final Map<String, Object?> data;
  final int timestamp;
  Map<String, Object?> toJson();
}
class RecordedEvent {
  final RREvent event;
  final bool isCheckout;
}
class StopHandle {
  void call();
  void stop();
}
class RRAnnotation {
  const RRAnnotation.caption([String? text]);
  const RRAnnotation.timelineMarker(String text);
}
typedef RecordEmit = void Function(RREvent event, bool isCheckout);
```

- An `RREvent` is in rrweb's envelope: `type` is one of rrweb's event type numbers, and `timestamp` is in milliseconds since the Unix epoch. `toJson()` returns a map that `jsonEncode` takes.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.
- `RecordedEvent` is an item of `recordAsStream`.
- Calling a `StopHandle`, or its `stop()`, stops its recording, or leaves the one that `attach` joined. A second call does nothing.
- A caption shows on the replay until the next one; no text clears it. A timeline marker is a point on the replay's timeline; one with empty text is ignored.

## ViewInfo

What `maskInputFn`, `maskTextFn` and `transformImageUrlFn` learn about the widget a value belongs to. It gives no access to the widget itself.

| Field        | Type         | What it is                                                                              |
| ------------ | ------------ | --------------------------------------------------------------------------------------- |
| `kind`       | `ViewKind`   | `input`, `text` or `image`                                                              |
| `inputKind`  | `InputKind?` | For an input: `text`, `textarea`, `email`, `number`, `tel`, `url`, `search` or `select` |
| `isPassword` | `bool`       | `true` for a password input                                                             |
| `identifier` | `String?`    | The widget's identifier, when it has one                                                |

`InputKind` is also the key of `maskInputOptions`.

## RecordPlugin

```dart
const RecordPlugin({
  required String name,
  Object? options,
  void Function() Function(void Function(Object? payload) callback, Object? options)? observer,
  RREvent Function(RREvent event)? eventProcessor,
});
```

- `name` is in every event the plugin adds. It must not start with `rrmobile/`, which is the SDK's own.
- `observer` is called once when the recording starts, with `options` as given. Each call of `callback` adds a plugin event with that payload. It returns the function that stops it.
- `eventProcessor` changes every event before it reaches `emit`, in a recording made in Dart. On Android and iOS it is not called in a recording of the native SDK's, and `errorHandler` is told once.

## Web views

```dart
const RRWebView({
  Key? key,
  bool enabled = true,
  required WebViewOptions options,
  VoidCallback? onReady,
  required Widget child,
});

const WebViewOptions({
  required List<String> allowedOrigins,
  String? scriptUrl,
  String? scriptIntegrity,
  bool keepDataUrls = false,
});
```

| Option            | What it is                                                                                                                      |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `allowedOrigins`  | The origins whose pages are recorded, such as `https://shop.example.com`. `*.` matches subdomains. Not empty, and not `*` alone |
| `scriptUrl`       | Where the page loads rrweb's recorder. `null` for rrweb 2.4.0 from rrweb's CDN. Set with `scriptIntegrity`                      |
| `scriptIntegrity` | The script's integrity hash, such as `sha384-…`                                                                                 |
| `keepDataUrls`    | Keeps `data:` URLs in the page's events. They can hold the page's image data                                                    |

- `RRWebView` records the pages of the first web view inside its child, on Android and iOS. Everywhere else it only shows its child.
- `onReady` is called once each time the widget is put in the tree, when the first page may load.

[Web views on Flutter](/guide/flutter/web-views) shows how to use them, and [Web views](/features/004-web-views) explains how it works.

## Web scripts

```dart
const WebScripts({WebScript? rrweb, WebScript? converter});
const WebScript({required String url, required String integrity});
```

| Field       | What it is                                                                                             |
| ----------- | ------------------------------------------------------------------------------------------------------ |
| `rrweb`     | rrweb's recorder, as a script that sets `rrweb` or `rrwebRecord` on the page                           |
| `converter` | The converter, as a script that sets `rrmobileConverter` on the page: `dist/convert.js` of its package |

One that is left out comes from the page, or else from its default address: [Where the scripts come from](/guide/flutter/web#where-the-scripts-come-from).

## Errors

```dart
typedef RecordErrorHandler = void Function(Object error);

class RRMobileError implements Exception {
  final String message;
  final Object? cause;
}
```

`errorHandler` gets an `RRMobileError` for what the SDK finds wrong itself, and otherwise what was thrown, for example by a function of the app's options. Without an `errorHandler`, the uploader writes its errors with `debugPrint`.

| What is reported                | When                                                                                                                                        |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| A recording is already active   | `record`, `recordAsStream`, `attach` or `RRMobileUpload.start` is called while a recording made in Dart runs. Nothing is started            |
| The wrong isolate               | `record` is called on an isolate that does not run the UI. Nothing is started                                                               |
| A value an option cannot have   | A `serverUrl` that is not a URL the uploader can use, a plugin name that starts with `rrmobile/`, or a selector that is no text or `RegExp` |
| Something that is not used here | `UploadOptions.emit` on Android and iOS, or `allowedRedirects` on the web                                                                   |
| The native SDK is missing       | The app's Android or iOS build left it out. Nothing is started                                                                              |
| A script could not be loaded    | On the web, a script the app named in `webScripts`. Nothing is recorded                                                                     |
| The upload queue is full        | Events are dropped until it has been sent                                                                                                   |
| An error of the native SDK's    | On Android and iOS, with the native SDK's own words in `message`                                                                            |

A send that fails is not reported: the uploader writes it to the log and sends the events again.
