---
title: Flutter on Android and iOS
description: On Android and iOS a Flutter app is recorded by the Android or iOS SDK, with the Flutter screens read by the Flutter SDK, so native views, native screens and web pages are in the same recording.
status: draft
platforms: [android, ios, flutter]
---

# Flutter on Android and iOS

A Flutter app shows things Flutter does not draw: a map or a web view placed in a Flutter screen, a native screen that a plugin opens over it, or a whole native app around a few Flutter screens. On Android and iOS all of it is in one recording, so a replay has no hole where the app left Flutter. Its rules are in its spec, `specs/feature-specs/012-flutter-on-android-and-ios.md`.

## How it works

1. The Flutter packages bring the Android and the iOS SDK with them. An app adds neither.
2. The Android or iOS SDK makes the recording and sends it. It reads everything native.
3. It cannot read what Flutter draws, so the Flutter SDK reads the Flutter screen and hands over what changed since its last reading. A screen that did not change hands over nothing.
4. Texts and typed values are masked in Dart, before they are handed over.
5. A native view inside a Flutter screen is read by the native SDK and shown in its place, and a native screen over the Flutter one is recorded as in a native app.

## Set it up

In a Flutter app, start the uploader from Dart. Nothing is written in Kotlin or Swift:

```dart
RRMobileUploader.start(
  UploaderOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
  ),
);
```

In a native app that shows Flutter screens, or one that starts the SDK in Kotlin or Swift for another reason, start it there as the native SDK's guide says, and join it from Dart:

```dart
RRMobile.attach();
```

Call it once, early. It also works before the native recording has started. A Flutter screen that has not joined is replayed as a box labelled `flutter`.

A web view is recorded when the app wraps it and says which origins it allows:

```dart
RRWebView(
  options: const WebViewOptions(allowedOrigins: ['https://help.example.com']),
  onReady: () => controller.loadRequest(Uri.parse('https://help.example.com/returns')),
  child: WebViewWidget(controller: controller),
)
```

Load the first page in `onReady`. The native SDK learns of the web view a moment after `RRWebView` first appears on the screen, and `onReady` is called when it has it, whether a recording is running or not. A page that starts to load after that is recorded from its start. A page that was loaded earlier is not recorded: the next page the web view loads is.

`onReady` is called once for a widget. Where there is nothing to wait for it is called right away: on the other platforms, and in an app that has not attached.

## What a replay shows

- The Flutter screens, as on every platform.
- A native view inside a Flutter screen as the native SDK records it: its texts, boxes, pictures and controls.
- A native screen over the Flutter one, such as an activity or a view controller of a plugin.
- The page of a web view, as a page.
- The device's model, the system's version and the app's version in the recording's details, which Dart alone cannot tell.

## Privacy

The markers work as on every platform, and Flutter's texts are masked before they leave Dart. `RRBlock` around a native view or a web view blocks it. `RRMask` and `RRUnmask` around a native view hold for the texts inside it, and `RRIgnore` around it for the inputs inside it. Around a web view they do not reach the page: a page is masked by its own markers and by the recording's options, as in a native app. Inside native code the markers of the native SDKs work as in a native app. A native mask or ignore marker around a Flutter view does not reach Flutter's texts: such a Flutter view is recorded as an empty placeholder, so put the markers on the widgets in Dart.

The functions `maskTextFn`, `maskInputFn` and `transformImageUrlFn` given in Dart are called for Flutter's own content. They are not called for native content.

## Your own handling of events

To handle the events yourself on Android and iOS, start the recorder in Kotlin or Swift with your own `emit` there, and call `RRMobile.attach()` in Dart.

`RRMobile.record` with an `emit` in Dart still works, and is the same on all six platforms: it records Flutter's own screens only, all in Dart. A native view is then a labelled box, and a native screen is not recorded.

## Limits

- On macOS, Windows, Linux and the web there is no native SDK. The Flutter SDK records and sends by itself there, and a native view or a web view is a labelled box.
- A plugin's `eventProcessor` written in Dart is not called on Android and iOS when the native SDK makes the recording.
- A view of the system's, such as a permission dialog or the share sheet, is not part of the app and is not recorded.
- A map, a camera preview and a video are boxes labelled by what they are, as in a native app.
- A change in a Flutter screen and a change in a native view at the same moment can be recorded a moment apart.
