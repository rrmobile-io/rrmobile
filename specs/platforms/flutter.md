---
title: Flutter
description: Scope and rules for the Flutter SDK, which reads Flutter's own UI on six platforms, as a guest of the native SDK's recording on Android and iOS and by itself elsewhere.
status: draft
order: 3
---

# Flutter

## Scope

|                 |                                                                                                                                 |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| Code            | `sdks/flutter`                                                                                                                  |
| Language        | Dart, with Kotlin and Swift for the plugins' native sides                                                                       |
| Platforms       | Android, iOS, macOS, Windows, Linux and the web                                                                                 |
| Minimum version | Flutter 3.44. On Android API 24, on iOS 17                                                                                      |
| v1 toolkit      | Flutter's own UI: Material, Cupertino and an app's own widgets                                                                  |
| Android and iOS | The Android or iOS SDK owns the recording, and the Flutter SDK is its guest: [Android and iOS](#android-and-ios)                |
| Packages        | `rrmobile_record` and `rrmobile_upload` ([decision 0036](/architecture/decisions/0036-flutter-packages-platforms-and-versions)) |

Flutter draws its own UI and does not use native views for it. The Flutter SDK reads that UI itself, in Dart, the same way on all six platforms ([decision 0033](/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it)). On Android and iOS the recording itself is the native SDK's, which the Flutter SDK brings with it: the Flutter SDK reads the Flutter screen and hands it what changed, and the native SDK reads what Flutter does not draw, a native view, a native screen or a web view, makes the events and sends them ([decision 0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app)). On macOS, Windows, Linux and the web the Flutter SDK does all of it in Dart.

## Rules

1. The SDK MUST NOT share code with any other SDK. On Android and iOS it depends on the published Android and iOS recorders and uploaders and calls them; it copies nothing from them.
2. The SDK MUST NOT capture screenshots or bitmaps. The one exception is a small icon of an icon font whose outline it cannot read ([feature spec 011](/feature-specs/011-flutter-screens), rule 36).
3. The public API SHOULD follow Dart conventions: named parameters, a `Stream` beside the callback, and widgets for markers.
4. The SDK MUST depend on `package:flutter` only. It MUST NOT import Material or Cupertino, from `package:flutter` or from the packages `material_ui` and `cupertino_ui`.
5. The SDK MUST NOT tell what a widget is by the name of its class. A build with `--obfuscate` is recorded like any other. The one exception is the meta event's `toolkit` ([Meta event](#meta-event)).

## Dart API

This is how the [SDK API](/api/) looks in Dart. It is a draft. The recorder's types come from `package:rrmobile_record/rrmobile_record.dart`, and the uploader's from `package:rrmobile_upload/rrmobile_upload.dart`.

### Android and iOS

[Flutter on Android and iOS](/features/012-flutter-on-android-and-ios) is the page for developers, and [feature spec 012](/feature-specs/012-flutter-on-android-and-ios) has the rules.

```dart
// In a Flutter app: start from Dart. The native SDK records and sends.
RRMobileUpload.start(UploadOptions(serverUrl: url, publicApiKey: key));

// In an app that started the SDK in Kotlin or Swift: join that recording.
final detach = RRMobile.attach(
  options: AttachOptions(maskTextFn: (text, view) => '*' * text.length),
);
```

1. On Android and iOS the native SDK owns the recording: it makes every event, calls `emit` and sends. The Flutter SDK is its guest. It reads the Flutter screen, masks it, compares it with its last reading and hands the native SDK what changed.
2. `RRMobileUpload.start` in Dart starts the native uploader and recorder and joins them. An app that started the native SDK in Kotlin or Swift joins from Dart with `RRMobile.attach()`.
3. `attach` returns a `StopHandle` that leaves the recording. It MAY be called before the native recording starts, and joins it when it does. `AttachOptions` holds the options that are Dart functions: `maskTextFn`, `maskInputFn`, `transformImageUrlFn`, `plugins` and `errorHandler`. Every other option is the native recording's.
4. A Flutter screen that has not joined is a placeholder labelled `flutter`.
5. `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` in Dart are calls of the native SDK's there.
6. No event comes back from the native side to Dart. `RRMobile.record` and `recordAsStream`, which hand events to Dart, make a recording of their own in Dart on every platform, of Flutter's own UI only ([Recording](#recording), rule 9).
7. Where a section below says that the SDK emits an event, in a recording of the native SDK's the Flutter SDK hands over what the event would hold, and the native SDK emits it. The lifecycle, the keyboard, the size of the window, checkouts and the meta event are the native SDK's there, by the [Android](/platforms/android) and [iOS](/platforms/ios) pages.
8. On macOS, Windows, Linux and the web there is no native SDK: `RRMobileUpload.start` records and sends in Dart, and `attach` does nothing on macOS, Windows and Linux. On the web, `RRMobileUpload.start` starts rrweb where the page has rrweb's record build and the converter, or `webScripts` names them, and the Dart uploader sends rrweb's events. `attach` joins a recording that the page started with rrweb and rrmobile's plugin.

For the web another way is drafted and partly built: rrweb records the page, and the Flutter SDK adds what Flutter draws to its recording ([feature spec 016](/feature-specs/016-flutter-on-the-web)). `attach` and `RRMobileUpload.start` work that way on the web, and that spec says what differs from this page in such a recording. `webScripts`, in the record options and in `attach`'s, names the scripts it needs where the page does not provide them. A script that is in neither place is loaded from its default address at an open CDN, with its integrity hash. Where a default script cannot be loaded, `RRMobileUpload.start` records in Dart; where one the app named cannot, the recording does not start and `errorHandler` is told. `RRMobile.record` with a Dart `emit` records in Dart too, and for a recording made in Dart every rule on this page holds for the web as it is written.

### Recording

```dart
import 'package:rrmobile_record/rrmobile_record.dart';

final stop = RRMobile.record(
  emit: (event, isCheckout) => queue.add(event),
  options: RecordOptions(
    checkoutEveryNms: 5 * 60000,
    sampling: const Sampling(scroll: 150, input: InputSampling.last),
    maskTextSelector: ['account_number', RegExp('^payment_')],
    errorHandler: (error) => debugPrint('replay: $error'),
  ),
);

RRMobile.setScreenName('Checkout');
RRMobile.addCustomEvent('checkout-started', {'cartSize': 3});
RRMobile.addAnnotation(const RRAnnotation.timelineMarker('Checkout started'));
RRMobile.takeFullSnapshot();

stop();
```

1. `record` needs nothing from the app but `emit`: no widget around the app, no navigator observer and no key. It MAY be called before `runApp`; the recording then begins with the first frame.
2. `emit` is a required named parameter of `record`. It is not a property of `RecordOptions`. Leaving it out does not compile.
3. `RecordOptions` is an immutable class with one property per [option](/api/options) other than `emit`. Every property has a default, and `copyWith` returns the options with some properties changed.
4. `record` returns a `StopHandle`. Calling it, or its `stop()`, stops the recording.
5. `record` MUST be called on the isolate that runs the app's UI, the root isolate. Called on another isolate it reports an error to `errorHandler` and starts nothing. Every other call belongs on that isolate too: Dart shares no objects between isolates, so on another isolate there is no recording to reach.
6. An event is an `RREvent` with `type`, `data` and `timestamp`. `data` is a map of strings, numbers, booleans, lists and maps. `toJson()` returns the event as a map that `jsonEncode` takes.
7. An annotation is `RRAnnotation.caption(text)` or `RRAnnotation.timelineMarker(text)`. A caption's text may be left out.
8. The types that could meet a name of the app's or of Flutter's carry the prefix `RR`: `RREvent`, `RRAnnotation` and the marker widgets.
9. A recording that `record` or `recordAsStream` starts is made wholly in Dart, on every platform. On Android and iOS it holds Flutter's own UI only: a native view is a placeholder labelled `native`, a web view a placeholder labelled `web`, and a native screen in front of the Flutter one is not recorded. It and a recording of the native SDK's MUST NOT run at once: starting the second reports an error and starts nothing.

### Events as a Stream

```dart
final subscription = RRMobile.recordAsStream(options).listen((recorded) {
  queue.add(recorded.event);
});
```

Each item is a `RecordedEvent`, which holds the `event` and `isCheckout`.

1. Listening starts the recording, and cancelling the subscription stops it. The stream takes one listener.
2. The stream delivers the same events, in the same order, as `emit` would. It MUST NOT drop an event because the listener is slow, also while the subscription is paused.
3. The rule of one recording per process holds. Listening while a recording is active reports the error to `errorHandler` and closes the stream.

### Options in Dart

Where an [option](/api/options) has a type that Dart writes differently:

| Option                                                | In Dart                                                                                                                                                                                                                                                                                                      |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `maskInputOptions`                                    | `Map<InputKind, bool>`. `InputKind` has one value for each [input kind](/api/options#input-kinds)                                                                                                                                                                                                            |
| `maskInputFn`, `maskTextFn`                           | `String Function(String text, ViewInfo view)`                                                                                                                                                                                                                                                                |
| `transformImageUrlFn`                                 | `String? Function(String url, ViewInfo view)`. `null` records a placeholder                                                                                                                                                                                                                                  |
| `maskTextKeywords`, `maskTextPatterns`                | A list of `String`, and a list of `RegExp`. `null`, the default, is the built-in list, and an empty list turns it off. The built-in email pattern is answered by looking at each `@` rather than by running the expression, which takes seconds on a long text with no address in it; the answer is the same |
| `blockSelector`, `ignoreSelector`, `maskTextSelector` | A list of `String` and `RegExp` values. Any other value is reported to `errorHandler` and left out                                                                                                                                                                                                           |
| `sampling`                                            | A `Sampling` object with one property for each key                                                                                                                                                                                                                                                           |
| `sampling.touchMove`                                  | `int?`. `null` records no touch movement, where the option table says `false`                                                                                                                                                                                                                                |
| `sampling.touchInteraction`                           | Two properties: `touchInteraction`, a `bool`, and `touchInteractions`, a `Map<TouchInteraction, bool>` for the map                                                                                                                                                                                           |
| `sampling.input`                                      | `InputSampling.all` or `InputSampling.last`                                                                                                                                                                                                                                                                  |
| `plugins`                                             | A list of `RecordPlugin(name:, options:, observer:, eventProcessor:)`                                                                                                                                                                                                                                        |
| `errorHandler`                                        | `void Function(Object error)`                                                                                                                                                                                                                                                                                |
| `inlineIconSize`                                      | Flutter's own, as on iOS and Android: an `int` of points with the default `36` ([Images](#images-and-icons))                                                                                                                                                                                                 |
| `maxInlineIconLength`, `maxDrawingLength`             | An `int` of characters each, with the default `10000`. A drawing includes an icon that is read from its font ([Images](#images-and-icons))                                                                                                                                                                   |

1. `ViewInfo` is what the three functions receive where rrweb passes the DOM element ([Privacy](/api/privacy)). It has `kind` (input, text or image), `inputKind`, `isPassword` and `identifier`. It gives no access to the widget.
2. The three functions are called for what the Flutter SDK reads, and never for native content ([Native content](#native-content)). Every other option holds there.
3. A plugin's `observer` is `void Function() Function(void Function(Object? payload) callback, Object? options)`: it gets the callback and the plugin's options, and returns the function that stops it. Flutter has no object like Android's `Application` to hand it, so there is no `context`.
4. A plugin's `eventProcessor` is called for a recording made in Dart. In a recording of the native SDK's on Android and iOS it is not called, and that is reported to `errorHandler` once.

`RecordOptions.from(settings, base)` and `UploadOptions.from(settings, base)` take a `String` or a `Map` ([Options from data](/api/options#options-from-data)). `scripts` and `webScripts` are not read from settings.

### Uploader

The [uploader](/api/uploader) in Dart. It is its own package, `rrmobile_upload`, and brings the recorder with it. On Android and iOS it is the native SDK's uploader, started from Dart; on macOS, Windows, Linux and the web it is written in Dart.

```dart
import 'package:rrmobile_upload/rrmobile_upload.dart';

RRMobileUpload.start(
  UploadOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
    meta: {'environment': 'production'},
    record: RecordOptions(includePii: true),
  ),
);

RRMobileUpload.addMeta({'plan': 'pro'});
RRMobileUpload.addAnnotation(const RRAnnotation.timelineMarker('Checkout started'));
final id = RRMobileUpload.getRecordingId();

RRMobileUpload.stop(resetRecordingId: false);
```

1. `UploadOptions` holds the uploader's own options. The record options are a `RecordOptions` in its `record` property, so `includePii` and `errorHandler` are set there.
2. The `emit` option has a third parameter, `int? sequenceId`, because an `RREvent` has no place for another field. It is `null` for a `recording-meta` event. On Android and iOS the events are made on the native side and `emit` is not called; giving one is reported to `errorHandler` once.
3. `setScreenName` and `takeFullSnapshot` stay calls of `RRMobile`.
4. On Android and iOS every call is a call of the native uploader's, and the [Android](/platforms/android) and [iOS](/platforms/ios) pages say how it sends, what it keeps and what its metadata holds. `getRecordingId` returns the ID the native uploader last told Dart, and the empty string before the first. Rules 5 to 12 are for the Dart uploader of the other four platforms, which uses `dart:io` for its WebSocket and its requests, and the browser's `WebSocket` and `fetch` on the web. It has no dependency but the recorder.
5. `domain` in the [recording's metadata](/api/uploader#recording-metadata) is what the app gives in `UploadOptions.domain`, such as its application ID. Dart cannot ask for it on every platform without a plugin; when it is left out, `domain` is left out. On the web it is the page's host.
6. `visitor` is kept only for the life of the process, unless the app gives one in `UploadOptions.visitor`: keeping it across starts needs storage that differs on each platform. On the web it is kept in `localStorage` under the name `rrmobile-uploader`.
7. `screenWidth` and `screenHeight` are the size of the app's view in logical pixels, and `devicePixelRatio` is the view's.
8. A request that failed is written with `debugPrint`, with the prefix `rrmobile`.
9. On the web a browser does not let code set the `Authorization` header of a WebSocket, which the uploader does not need, and follows redirects itself: `allowedRedirects` other than `any` is reported to `errorHandler` there and not applied.
10. `allowedRedirects` is `AllowedRedirects.any`, `AllowedRedirects.sameHost` or `AllowedRedirects.none`.
11. Off the web, the uploader reads no frame longer than 64 KiB from the backend's WebSocket, which only ever sends short messages: a longer one closes the socket, and events go by POST until it opens again. An opening that takes longer than 30 seconds is given up and tried again later. Only the first 200 characters of what a backend said when it refused are written to the log.
12. The recording's metadata has one more entry after `recordVersion`, `eventFormat`: `wireframe` for events in the wireframe format, and `rrweb` on the web where rrweb makes the recording ([feature spec 016](/feature-specs/016-flutter-on-the-web)). An entry of the same name in the `meta` option does not replace it. The Android and iOS uploaders send `wireframe`.

### One isolate

1. The SDK reads the UI, compares readings, masks and calls `emit`, or on Android and iOS hands over what changed, on the root isolate. Dart code of the app runs there too, so every function of the options is called there.
2. Events reach `emit` one at a time and in order. `emit` is called after the frame the events belong to was sent to be drawn, never while Flutter builds, lays out or paints.
3. `stop`, `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` MAY be called from inside `emit`.
4. The two errors of the `record` call itself, a wrong isolate and a recording that is already active, are reported before `record` returns.
5. The Dart uploader turns events into JSON and sends them on the root isolate as well. On Android and iOS the native SDK does that on a thread of its own. Moving a part of the Dart work to a second isolate is open ([To be decided](#to-be-decided)).

### How the UI is observed

Flutter draws a frame only when something changed. The SDK reads after frames.

1. The SDK reads the whole UI again after a frame was drawn, at most once per `sampling.mutation`. A frame that comes sooner is read when that time has passed, if no later frame was read by then. A screen that does not change draws no frame, is not read, and nothing is emitted for it.
2. A reading runs after the frame was handed to the engine, so it never delays the frame it reads. It does delay the start of the next one.
3. Each reading is compared with the one before it, and the difference is emitted as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events. On Android and iOS the difference is handed to the native SDK, which emits them; a reading that changed nothing hands over nothing.
4. Scroll positions, input values and focus are found by the same reading. They are therefore never recorded more often than `sampling.mutation` allows, whatever `sampling.scroll` says.
5. With `sampling.input` set to `all`, an input that changes twice between two readings produces one input event, with the later value.
6. With `sampling.input` set to `last`, the value of a text input is emitted when the input loses focus, just before the blur. A checkbox, a radio button and a switch are emitted at once. A slider is emitted when its value has not changed for 300 ms.
7. A [checkout](/api/recorder#checkout) made by `checkoutEveryNth` or `checkoutEveryNms` is written from the last reading and has the timestamp of the event that caused it.
8. A reading that fails is reported to `errorHandler` and tried again. After five failures in a row the recording stops ([Recorder](/api/recorder#errors)). A single render object whose painting fails is left out, and is no failed reading.
9. The meta event and the full snapshot are always the first two events of a recording.
10. The first reading waits for the fonts of the icons it found, for at most 300 ms, so that a recording does not begin with icons that have no picture yet.

### How a screen is read

[Flutter screens](/features/011-flutter-screens) is the page for developers, and [feature spec 011](/feature-specs/011-flutter-screens) has the rules.

1. The SDK asks Flutter to paint the screen into a recorder of its own, which writes down what is painted and draws nothing. What is painted becomes the wireframes, in the order it is painted. A route under another, a tab that is not shown and the part of a list beyond its edge are not painted, and not recorded.
2. A text, a text field, a box with a background or a border, a picture, a scrolling view, a clip, a transparency and a transform are read from Flutter's own render objects.
3. What any other widget draws, such as the tick of a checkbox, a chart or a `CustomPaint`, is recorded as a [drawing made in code](/features/003-drawings-made-in-code).
4. A [control](#controls) is found by what the widget tells accessibility.
5. Widgets that only lay out, such as `Padding`, `Row` and `Center`, show nothing and are left out. Their children take their place.

### Screen names

1. Flutter has no name for a screen that the SDK can rely on: an app has one activity or view controller, and a route need not have a name. `RRMobile.setScreenName(name)` gives the name. An app calls it on every navigation.
2. `RRScreenObserver` is a `NavigatorObserver` that calls it for the app: given to a `Navigator`, a `MaterialApp`, a `CupertinoApp` or a router, it names each screen by its route's `settings.name`, and leaves the name as it is for a route that has none.
3. Until the app sets a name, it is the app's title where the platform has one, and `flutter` where it has none.
4. A change of name is a [screen change](/api/recorder#screens).
5. A name set before the first reading is the name the recording starts with.

### Window size

1. The root wireframe has the size of the app's view in logical pixels. An app with more than one view records the first; the others are not recorded.
2. Flutter draws an app's dialogs, sheets, menus and tooltips in the same view, in an overlay. They are not windows of their own, and are recorded where they are painted, among the wireframes of the screen.
3. When the size of the view changes, for example when the device is turned or a desktop window is resized, the SDK emits a [viewport resize](/format/events#viewport-resize) and then a checkout.

### Lifecycle and keyboard

1. The app is in the background when Flutter says its lifecycle state is `hidden`, `paused` or `detached`. `inactive` is still the foreground.
2. In the background Flutter draws no frames and the SDK does not read. A change made there is recorded after the app returns, in the checkout that follows the foreground event. A recording that starts in the background emits nothing until the app is in front: its first events are the meta event and the full snapshot, with no lifecycle event before them.
3. The [keyboard event](/format/events#plugin) comes from the bottom inset of the view, which Flutter gives while a keyboard on the screen covers it. It is emitted on Android and iOS only. Its `height` is in logical pixels.

### Touches

1. The SDK listens to every pointer event Flutter receives, before any widget does, and changes none.
2. A touch is recorded on every platform. A mouse is recorded while a button is down: its `pointerType` is 0, a finger's is 2 and a pen's is 1. Moving a mouse with no button down is not recorded.
3. `pointerId` is the lowest number that no pointer on the screen has, so the first finger is `0`.
4. The wireframe under a pointer is looked up in the last reading of the UI. It is the frontmost recorded wireframe among the widgets Flutter's own hit test finds at that point, so a widget that lets touches through, such as one inside an `IgnorePointer`, is not it. When the hit test finds no recorded wireframe, it is the frontmost wireframe whose box holds the point, and then the root.
5. A touch on a native view inside the Flutter view reaches Flutter too, and is recorded by this rule. A touch on a native screen in front of Flutter does not; on Android and iOS the native SDK records it ([Native content](#native-content)).
6. In a recording of the native SDK's, the Flutter SDK hands it each touch on the Flutter view with the wireframe under it, and the native SDK emits it and records the touches everywhere else.

### Markers

The [privacy](/api/privacy) markers are widgets. Each takes one child and shows nothing itself.

```dart
RRBlock(child: AccountMap())
RRMask(child: Text(cardNumber))
RRUnmask(child: TextField(controller: city))
RRIgnore(child: TextField(controller: query))
```

| Widget     | Control |
| ---------- | ------- |
| `RRBlock`  | Block   |
| `RRIgnore` | Ignore  |
| `RRMask`   | Mask    |
| `RRUnmask` | Unmask  |

1. A marker holds for the first thing its child paints and everything inside that. A marker MAY wrap a sliver.
2. A marker is a widget in the tree and nothing more: it adds no render object, so it changes neither layout nor painting, and an app may add and remove one freely.
3. Each marker has an `enabled` property, `true` when left out. With `false` the marker does nothing, so an app can turn one off without changing its tree. The markers, `RRIdentifier`, `RRImageUrl` and `RRWebView` share the base class `RRMarker`.
4. `RRIgnore` on a text field or a control keeps everything recorded of it, what is inside it included, as it was until the next full snapshot ([Ignore](/api/privacy#ignore), rule 5). `ignoreSelector` holds the same way.
   - A text field is all that is inside the `TextFieldTapRegion` nearest to its `EditableText`, which Material and Cupertino put around the whole field: its label, its hint, its helper and error text, its counter, its icons and the button that clears it. The input's focus is still recorded.
   - A Material `RangeSlider` is no control by the table under [Controls](#controls), and is an input for ignore. It is known by the name of its class. Under another name, as in a build with `--obfuscate`, it is known by its shape: a render object with no children that is a semantics boundary and tells accessibility nothing about itself. Any other widget of that shape is kept in the same way, only inside an ignore marker.
   - What an ignored slider shows over the page while it is dragged, such as the bubble with its value, is not recorded: it stands where the value puts it. It is what the `OverlayPortal` nearest around the slider shows. A tooltip around the slider and a menu under the marker are recorded.
   - Everything else under the marker is recorded as without it, such as the other texts of a form.
5. Flutter has a mark of its own for sensitive content, the `SensitiveContent` widget. What is inside one whose `sensitivity` is `sensitive` is masked as if `RRMask` were around it, on every platform. The rest of the screen is recorded as it is.
6. A marker is a widget around a text field, never on it. `RRUnmask` is on a [password input](/api/privacy#password-inputs) itself, and shows it, only when the field is alone in the marker: besides the one field, everything recorded inside the marker is a box or a drawing, such as the field's border or an icon. A text inside the marker, the field's own label and hint included, another input, a picture or a placeholder keeps the password masked. So does a second text field inside the marker, and an `RRMask` nearer to the field.

### Identifiers

A wireframe's [`identifier`](/api/privacy#selectors) is the first of these that the widget has:

1. the `identifier` of an `RRIdentifier` widget around it: `RRIdentifier(identifier: 'pay', child: ...)`;
2. the `identifier` of a `Semantics` widget around it;
3. a `Key` that holds a string, such as `Key('pay')` or `ValueKey<String>('pay')`. A key that holds anything else, and a `GlobalKey`, is no identifier.

The identifier belongs to the first thing the widget paints. When that is a widget that only lays out, it is recorded as a `view` so that the identifier has a wireframe. When two widgets around the same wireframe have a string key, the outer one wins.

### Inputs

Every text field is an `input`: Flutter builds `TextField`, `CupertinoTextField`, `TextFormField` and `SearchBar` on one widget, `EditableText`.

| Input kind | A text field with                                                               |
| ---------- | ------------------------------------------------------------------------------- |
| `email`    | `TextInputType.emailAddress`                                                    |
| `number`   | `TextInputType.number` or a keyboard for numbers with a sign or a decimal point |
| `tel`      | `TextInputType.phone`                                                           |
| `url`      | `TextInputType.url` or `TextInputType.webSearch`                                |
| `search`   | `TextInputAction.search`                                                        |
| `textarea` | None of the above, and more than one line                                       |
| `text`     | None of the above, and a single line                                            |

1. The first row that fits, from the top, is the kind. Flutter has no input of the kind `select`: a dropdown is a button that opens a menu, and is recorded as what it shows.
2. A text field with `obscureText`, or with `TextInputType.visiblePassword`, is a [password input](/api/privacy#password-inputs), whatever the table says. Its `inputType` is `password`.
3. The value read is what was typed, not the dots a password field shows. It is masked before it reaches `emit` ([Privacy](/api/privacy)).
4. The `input` is the box of the typed text. The label, the hint, the outline and the icons of a field are ordinary wireframes beside it.
5. On Android and iOS an input says what its keyboard looks like where the kind does not, in [`keyboard` and `enterKey`](/format/wireframes#input). It is what Flutter asks the system for, so the keys can differ between the two. A password input has neither, and neither has an input on the web or on a computer.

| Recorded                        | A text field with                                                                                         |
| ------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `keyboard: "date"`              | `TextInputType.datetime`, on Android                                                                      |
| `keyboard: "numbers-and-signs"` | `TextInputType.datetime` or a keyboard for numbers with a sign, on iOS                                    |
| `keyboard: "web-search"`        | `TextInputType.webSearch`, on iOS                                                                         |
| `enterKey` with the key's name  | `TextInputAction.done`, `go`, `send`, `search`, `next`, `join` or `route`. `continueAction` is `continue` |
| `enterKey: "done"`              | No action, unless its keyboard is `TextInputType.multiline`, as that of a field of several lines is       |

### Controls

A control is found by what its render object tells accessibility, so a control an app builds itself is recorded like Material's and Cupertino's.

| Wireframe  | A widget that says                                                                                       |
| ---------- | -------------------------------------------------------------------------------------------------------- |
| `radio`    | It is checked or not, and is one of a group of which one is chosen                                       |
| `checkbox` | It is checked or not. A state that is neither is recorded as off                                         |
| `switch`   | It is toggled on or off                                                                                  |
| `slider`   | It is a slider                                                                                           |
| `progress` | It has the role of a progress bar or of a loading spinner. `shape` is `circular` when it is about square |

1. The first row that fits, from the top, is the type.
2. A control is one wireframe that holds what it shows ([feature 002](/features/002-controls-as-they-look)): what it draws in code and the wireframes of the widgets inside it.
3. A slider's `value` is its place on the track from 0 to 1, with `min` 0 and `max` 1: Flutter tells accessibility a text, such as `50%`, not the number. A slider that says something else has no `value`.
4. A progress indicator's `value` is the amount it says, from 0 to 1: a text such as `25%`, or a number between the least and the most it says. One that says none, and a loading spinner, shows no amount.
5. A progress indicator holds what it draws and keeps it while only its own animation moves ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).
6. A widget that says it is not enabled has `disabled: true`.

### Images and icons

1. A widget that shows a picture is an `image`. Its `fit` follows `BoxFit`: `cover`, `fitWidth` and `fitHeight` are `cover`, `fill` is `fill`, everything else is the default, `contain`.
2. A picture loaded from the network has its address as `src`, after `transformImageUrlFn`: a `NetworkImage`, and any other provider that gives a `url`, such as the one of `cached_network_image`. Any other picture has no `src`.
3. An icon of an icon font, such as Material Icons, is an `image` with [`vector`](/format/wireframes#drawings): the outline of its letter, read from the font file, with the icon's color as `tint` ([decision 0035](/architecture/decisions/0035-icon-fonts-in-flutter)).
4. An icon whose outline cannot be read is recorded with its pixels when it is in one color and no larger than `inlineIconSize` points on either side, as [small one-color pictures](/features/005-small-one-color-pictures) are on iOS. `inlineIconSize: 0` turns this off.
5. What a widget draws in code is an `image` with `vector` too ([How a screen is read](#how-a-screen-is-read)). A picture that such code draws, and a picture kept as a recording of drawing calls, such as an SVG that a library compiled, has no structure Dart can read: it is an image with no `src` and no `vector`.

### Image URLs

`RRImageUrl` gives an image an address when the SDK cannot read one.

```dart
RRImageUrl(url: product.photoUrl, child: FadeInImage(...))
```

1. The first image inside the marker has the marker's `url` as its `src`, after `transformImageUrlFn`.
2. The marker wins over an address the SDK reads itself.

### Scrolling

1. A view that lays its content out whole, such as `SingleChildScrollView`, is a [scrolling wireframe](/format/wireframes#scrolling).
2. A view that builds its content from slivers, such as `ListView`, `GridView`, `CustomScrollView`, `PageView` and a `TabBarView`, is an ordinary clipped `view`. Its items come, move and go as UI changes.

### Web views

[Web views](/api/web-views) in Flutter. [Feature spec 012](/feature-specs/012-flutter-on-android-and-ios) has the rules.

```dart
RRWebView(
  options: const WebViewOptions(allowedOrigins: ['https://help.example.com']),
  onReady: () => controller.loadRequest(Uri.parse('https://help.example.com/returns')),
  child: WebViewWidget(controller: controller),
)
```

1. `RRWebView` is a widget around the widget that shows a web view, of any library. It takes the [options](/api/web-views#options) of `recordWebView` as a `WebViewOptions`.
2. On Android and iOS, in a recording of the native SDK's, the native SDK finds the web view inside the widget and records its pages. The SDK needs no library of web views and depends on none.
3. The native SDK is told of the web view a moment after `RRWebView` is first on the screen, once Flutter has made the native view, with or without a recording. A page that starts to load after that is recorded from its start. A page the web view had already loaded by then is recorded from its next load ([feature spec 012](/feature-specs/012-flutter-on-android-and-ios), rule 42).
4. `onReady` is called once each time the widget is put in the tree, when the native SDK has the web view: an app loads the first page in it, so that page is recorded from its start. Where there is nothing to wait for it is called without waiting: on macOS, Windows, Linux and the web, in an app that has neither called `attach` nor started a recording, for a marker with `enabled: false`, for one inside `RRBlock`, and when no web view shows up inside the widget within two seconds (rules 52 to 54).
5. The Flutter SDK has no `recordWebView` function: Flutter has no one type for a web view to hand it.
6. A web view with no `RRWebView` around it is a placeholder labelled `web`. So is every web view on macOS, Windows, Linux and the web, and in a recording made in Dart.

### Native content

[Flutter on Android and iOS](/features/012-flutter-on-android-and-ios) is the page for developers, and [feature spec 012](/feature-specs/012-flutter-on-android-and-ios) has the rules.

1. On Android and iOS, in a recording of the native SDK's, a native view inside a Flutter screen, a platform view, is recorded in its place by the Android or iOS SDK, by that SDK's own rules. It needs nothing from the app.
2. A native screen in front of the Flutter one, such as an activity or a view controller that a plugin opens, is recorded by the native SDK as in a native app, and its touches with it.
3. The markers of the native SDKs hold inside native content. The Flutter markers around a platform view hold for it as a whole: a blocked one is a placeholder, a masked one is masked, and the inputs inside an ignored one are ignored.
4. A Flutter view inside a native app is recorded the same way: the native app starts the recording, and the Flutter screen joins it with `attach`.
5. On macOS, Windows, Linux and the web, and in a recording made in Dart, a native view is a placeholder labelled `native`.

### Meta event

In the [meta event](/format/events#meta):

| Field             | Value in Flutter                                                                                                                                                                                                                                                         |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `platform`        | `flutter` when Dart started the recording. `android` or `ios` when native code started it and Flutter joined                                                                                                                                                             |
| `toolkit`         | `material` or `cupertino` when the app's root widget is called `MaterialApp` or `CupertinoApp`, and `flutter` otherwise, as in a build with `--obfuscate`. On a screen that also has native views, the native SDK's toolkit comes first, joined by `+`: `views+material` |
| `os`              | Flutter's own field: `android`, `ios`, `macos`, `windows`, `linux` or `web`                                                                                                                                                                                              |
| `appVersion`      | What the app gives in `RecordOptions.appVersion`. When it gives none: the app's version on Android and iOS, from the native SDK, and left out elsewhere, where Dart cannot ask for it without a plugin                                                                   |
| `appBuild`        | What the app gives in `RecordOptions.appBuild`. When it gives none: the app's build on Android and iOS, and left out elsewhere                                                                                                                                           |
| `osVersion`       | On Android and iOS, from the native SDK. In a recording made in Dart, the system's version as Dart gives it: on iOS and macOS the number in it, such as `26.5`; left out on the web, and on Android, where Dart gives the ID of the system's build and not a version     |
| `density`         | The view's device pixel ratio                                                                                                                                                                                                                                            |
| `layoutDirection` | The direction of the app's first `Directionality`                                                                                                                                                                                                                        |
| `fonts`           | See [Fonts](#fonts). Also without `includePii`                                                                                                                                                                                                                           |
| `deviceModel`     | On Android and iOS, from the native SDK, with `includePii`. Left out in a recording made in Dart: Dart cannot ask for it without a plugin                                                                                                                                |
| `locale`          | The app's first locale. Also without `includePii`                                                                                                                                                                                                                        |

`href` is the [screen name](#screen-names).

### Fonts

1. A text's `fontFamily` is the family of its `TextStyle`. A family that is a system font under a private name, one that begins with a dot or with `CupertinoSystem`, and a text with no family, are recorded as `sans-serif`.
2. The meta event's [`fonts`](/format/events#fonts) names the font the platform draws `sans-serif` with: `Roboto` on Android, `SF Pro` on iOS and macOS, `Segoe UI` on Windows. On Linux and on the web the SDK cannot tell, and `fonts` is left out.
3. The SDK reads no font file for this, and names no other family.

## Name and package

1. The recorder is the package `rrmobile_record` and the uploader `rrmobile_upload`, both in `sdks/flutter`.
2. Both are published on pub.dev. A release is tagged `flutter-v<version>`, and the two packages share one version. A workflow publishes both from the tag, the recorder first, once the native SDKs they pin are released and the project owner has approved the run.
3. On Android the recorder's native side depends on `io.rrmobile.android:record` and the uploader's on `io.rrmobile.android:upload`, and on iOS on the Swift package products `RRMobileRecord` and `RRMobileUpload`. An app adds none of them itself.
4. A screen of the app's own Android code that is drawn with Jetpack Compose is read by the Android SDK's artifact for Compose, `io.rrmobile.android:record-compose` ([Android](/platforms/android#the-recorder-and-the-toolkits)). The packages do not bring it, so an app with no Compose gets none from them. An app with such screens sets the Gradle property `rrmobile.compose=true` in its `android/gradle.properties`, and the recorder package then adds `record-compose`, in the version of the Android SDK it pins. Without the property such a screen is a placeholder labelled `compose`.
5. The packages are licensed as the rest of rrmobile.

## To be decided

- Whether a part of the Dart work, such as masking, comparing readings, reading an icon's font or, off Android and iOS, turning events into JSON, moves to a second isolate. It is decided from measurements of a build. The web has no second isolate.
- What handing a reading's changes to the native SDK costs on a device, which the first build of it measures.
- An icon in the middle of a sentence, which v1 records as its letter.
- A real value for a slider, where the widget gives one.
- More than one view, as a desktop app with several windows has.
