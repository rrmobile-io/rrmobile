---
title: Record on Flutter
sidebarTitle: Record
description: Start recording in a Flutter app, send the recordings to a backend, name screens, add events, keep private data out, and record images and web pages.
status: accepted
order: 2
---

# Record on Flutter

The recorder's types come from `package:rrmobile_record/rrmobile_record.dart`, and the uploader's from `package:rrmobile_upload/rrmobile_upload.dart`. To add them, see [Install on Flutter](/guide/flutter/install). The code below leaves the imports out after the first example.

## Start recording

The uploader starts the recorder and sends its events to a backend. Start it once, in `main`:

```dart
import 'package:flutter/material.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_upload/rrmobile_upload.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  RRMobileUpload.start(
    UploadOptions(
      serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
      publicApiKey: 'public_key_...',
      meta: {'appVersion': '2.4.0'},
    ),
  );
  runApp(const ShopApp());
}
```

| Option         | What it is                                                                                               |
| -------------- | -------------------------------------------------------------------------------------------------------- |
| `serverUrl`    | Your backend. The uploader puts the recording's ID in place of `{recordingId}`                           |
| `publicApiKey` | The key your backend knows the app by. It ships inside the app, so it is not a secret                    |
| `meta`         | Data about the whole recording, such as the app's version. Each value is a string, a number or a boolean |
| `record`       | The recorder's options, such as the [privacy](#privacy) settings: `record: RecordOptions(...)`           |

The uploader sends over a WebSocket and falls back to HTTP POST. It speaks the protocol of rrweb Cloud, the one rrweb's `@rrweb/browser-client` uses. The backend is yours; see [Replay](/guide/replay).

The same call works on every platform. Nothing wraps the app, and it needs no key. What differs is who makes the recording:

| Platform              | Who records and sends                                                                                     |
| --------------------- | --------------------------------------------------------------------------------------------------------- |
| Android and iOS       | The Android or iOS SDK, with the Flutter screens read in Dart ([Android and iOS](/guide/flutter/native))  |
| macOS, Windows, Linux | The Flutter SDK, in Dart                                                                                  |
| The web               | rrweb records the page, and the Flutter SDK adds its screens and sends ([On the web](/guide/flutter/web)) |

While it records:

```dart
RRMobileUpload.addMeta({'plan': 'pro'});
final id = RRMobileUpload.getRecordingId();
```

`getRecordingId()` returns the ID the recording is stored under, for example to put in a bug report. On Android and iOS the native SDK makes the ID, and it reaches Dart a moment after `start`: until then the call returns an empty string.

To stop:

```dart
RRMobileUpload.stop(resetRecordingId: true);
```

With `resetRecordingId: true` the next `start` begins a new recording. With `false`, the default, it carries on with the same one, as when recording is paused.

## Record without the uploader

An app that sends events itself uses the recorder alone. It hands each event to `emit`:

```dart
final stop = RRMobile.record(
  emit: (event, isCheckout) => queue.add(jsonEncode(event.toJson())),
  options: const RecordOptions(),
);

stop();
```

Or as a stream:

```dart
final subscription = RRMobile.recordAsStream().listen((recorded) {
  queue.add(jsonEncode(recorded.event.toJson()));
});

await subscription.cancel();
```

- **This recording is made wholly in Dart, on every platform.** It holds Flutter's own screens only. On Android and iOS a native view and a web view are boxes with a label, and a native screen in front of Flutter is not recorded. To handle the events yourself with native content in them, start the recorder in Kotlin or Swift: see [Your own handling of events](/guide/flutter/native#your-own-handling-of-events).
- The events arrive one at a time and in order, on the isolate that runs the UI, and never while Flutter builds or paints a frame.
- With the stream, listening starts the recording and cancelling the subscription stops it. No event is dropped while the subscription is paused.
- One recording runs at a time. An app that uses the uploader does not call `record` itself.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.

## Name screens

Flutter shows every screen in one activity or view controller, so the app names its screens. Give the observer to the app's navigator:

```dart
MaterialApp(
  navigatorObservers: [RRScreenObserver()],
  // ...
)
```

It names each screen by its route's `settings.name`. A route with no name, such as most dialogs and sheets, leaves the name as it is. `nameOf` gives another name, or `null` to keep the current one:

```dart
RRScreenObserver(nameOf: (route) => titles[route.settings.name])
```

A router takes it in its own list of observers, such as `observers` of a `GoRouter`. A navigator inside another one needs an observer of its own.

`RRMobile.setScreenName('Checkout')` works anywhere. The name holds until the next one.

On the web, where rrweb makes the recording, a screen's name is not in it yet: the page's address is ([Limits](/guide/flutter/web#limits)).

## Events and markers

```dart
RRMobileUpload.addCustomEvent('checkout-started', {'cartSize': 3});
RRMobileUpload.addAnnotation(const RRAnnotation.timelineMarker('Checkout started'));
RRMobileUpload.addAnnotation(const RRAnnotation.caption('Paying with a saved card'));
```

- A custom event carries a tag and any value that can be written as JSON. It is recorded as given, never masked, so keep private data out of it.
- A timeline marker is a point on the replay's timeline. A caption shows on the replay until the next one.
- Without the uploader, the same calls are on `RRMobile`.
- No call throws when nothing is recording. The uploader's calls may come before `start`: it keeps them and records them, with their own times, once its recording has begun. The recorder's calls add nothing then.

## Privacy

By default:

- What people type is masked in every input.
- Text outside inputs is masked when it looks private: an email address, a card number or a phone number, or a widget whose [identifier](#identifiers) holds a word such as `password`, `card`, `email`, `phone` or `address`.
- What is inside Flutter's own `SensitiveContent` widget is masked, when it says that its content is sensitive. Comes in the next release.
- The device's model is left out. `includePii: true` puts it in on Android and iOS. The user's language is recorded with and without it.

Masking happens in Dart, before an event leaves the recorder, so nothing that is masked reaches the app, the native SDKs or the backend.

Four widgets change what is recorded of their child and everything inside it:

```dart
RRBlock(child: AccountMap())
RRMask(child: Text(cardNumber))
RRUnmask(child: TextField(controller: city))
RRIgnore(child: TextField(controller: query))
```

| Widget     | What is recorded                                             |
| ---------- | ------------------------------------------------------------ |
| `RRBlock`  | Nothing: a placeholder of the same size takes its place      |
| `RRMask`   | The child, with its text and the values of its inputs masked |
| `RRUnmask` | The child, with text and values as they are                  |
| `RRIgnore` | An input, but not what is typed into it                      |

- Block wins over the others.
- A marker changes neither layout nor painting, and may wrap a sliver. `enabled: false` turns it off without changing the tree.
- A password field, one with `obscureText`, stays masked inside `RRUnmask` unless the field is alone in it. A label or a hint of the field's own counts as something else, and keeps it masked.

### Identifiers

The same controls apply by identifier, without a marker around the widget:

```dart
Text(account.number, key: const Key('account_number'));

const options = RecordOptions(
  blockSelector: ['account_map'],
  maskTextSelector: ['account_number'],
  ignoreSelector: ['search_field'],
);
```

A selector is a `String`, matched whole, or a `RegExp`, such as `RegExp('^payment_')`. A widget's identifier is the first of these it has:

1. the `identifier` of an `RRIdentifier` around it: `RRIdentifier(identifier: 'pay', child: ...)`;
2. the `identifier` of a `Semantics` widget around it;
3. a `Key` that holds a string, such as `Key('pay')`.

`maskTextKeywords` and `maskTextPatterns` replace the built-in words and patterns. `maskInputFn` and `maskTextFn` change how a value is masked.

## Images

The screen is never captured. A picture loaded with `Image.network`, `NetworkImage` or a provider that has a `url`, such as the one of `cached_network_image`, is recorded by its address, with nothing to add. Any other picture replays as an empty box of its size.

Where the SDK cannot read the address, `RRImageUrl` gives it:

```dart
RRImageUrl(url: product.imageUrl, child: ProductPhoto(product))
```

An address that carries a token can be cut before it is recorded. A function that returns `null` records a placeholder instead:

```dart
RecordOptions(transformImageUrlFn: (url, view) => url.split('?').first)
```

Icons of an icon font, such as Material Icons and Cupertino Icons, need nothing: they are recorded by their outlines. An icon whose outline cannot be read is recorded with its pixels when it is in one color and no larger than 36 points. `inlineIconSize` changes the size, and `0` turns it off.

## Web pages

A page inside a web view is recorded with rrweb on Android and iOS, when the app wraps the web view and lists the page's origin:

```dart
RRWebView(
  options: const WebViewOptions(allowedOrigins: ['https://shop.example.com']),
  onReady: () => controller.loadRequest(Uri.parse('https://shop.example.com/help')),
  child: WebViewWidget(controller: controller),
)
```

It works with a web view of any package. [Web views on Flutter](/guide/flutter/web-views) has the rest, and [Web views](/features/004-web-views) explains how it works.

## Errors

The SDK never throws into the app. What goes wrong is reported to `errorHandler`:

```dart
RecordOptions(errorHandler: (error) => debugPrint('replay: $error'))
```

With the uploader, set it in `record`. Without an `errorHandler`, the uploader writes its errors with `debugPrint`.

## Other options

| Option             | Default       | What it does                                                                           |
| ------------------ | ------------- | -------------------------------------------------------------------------------------- |
| `checkoutEveryNms` | none          | Takes a fresh snapshot of the screen this often, so a replay can start from there      |
| `checkoutEveryNth` | none          | The same, after this many events                                                       |
| `sampling`         | mostly 100 ms | How often UI changes, scrolling, typing and touch movement are recorded                |
| `plugins`          | none          | Plugins that add events of their own                                                   |
| `appVersion`       | none          | The app's version in the recording. On Android and iOS the native SDK knows it already |
| `appBuild`         | none          | The app's build number, the same way                                                   |

The next release can read options from remote settings: see [Options from data](/guide/flutter/api#options-from-data).

## Limits

- Text that painting code draws straight on a canvas, such as the labels of a chart, is left out.
- A list built from slivers, such as a `ListView`, is recorded by the rows on the screen, and scrolls in the replay in steps.
- A shader, a color filter and a blend mode are not recorded. What is under them is recorded without them.
- An app with more than one view, such as a desktop app with several windows, records the first.

[Flutter screens](/features/011-flutter-screens) lists everything a replay shows, and what it leaves out.
