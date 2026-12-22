---
title: Native content in Flutter
description: On Android and iOS, a native view inside a Flutter screen, a native screen in front of it and the page of a web view are replayed with the rest of the Flutter recording.
status: draft
platforms: [android, ios, flutter]
---

# Native content in Flutter

A Flutter app shows things Flutter does not draw: a map or a web view placed in a Flutter screen, or a native screen that a plugin opens over it. On Android and iOS these are recorded too, in their place, so a replay has no hole where the app left Flutter. Its rules are in its spec, `specs/feature-specs/012-native-content-in-flutter.md`.

## How it works

1. The Flutter recorder brings the Android and the iOS recorder with it. An app adds neither.
2. When the Flutter reading meets a native view, it asks the native recorder to read that one view, and puts what comes back in the view's place.
3. When a native screen is in front of the Flutter one, the native recorder reads it and hands it over, with the touches on it.
4. For a web view inside `RRWebView`, native code finds the web view and records its pages as on Android and iOS.
5. The Flutter recording stays the one recording: it makes every event, in one tree.

## Set it up

Native views and native screens need nothing.

A web view is recorded when the app wraps it and says which origins it allows:

```dart
RRWebView(
  options: const WebViewOptions(allowedOrigins: ['https://help.example.com']),
  child: WebViewWidget(controller: controller),
)
```

Build `RRWebView` before the web view loads its first page, or that page is not recorded.

## What a replay shows

- A native view inside a Flutter screen as the native SDK records it: its texts, boxes, pictures and controls.
- A native screen over the Flutter one, such as an activity or a view controller of a plugin, with the Flutter screen under it.
- The page of a web view, as a page.

## Privacy

`RRBlock` around a native view or a web view blocks it. `RRMask` and `RRUnmask` around a native view hold for the texts inside it. Inside native code the markers of the native SDKs work as in a native app, and so do the selectors, keywords and patterns of the options. A page masks by its own markers and the recording's options.

The functions `maskTextFn`, `maskInputFn` and `transformImageUrlFn` are Dart code. They are not called for native content.

## Limits

- On macOS, Windows, Linux and the web a native view is a labelled box, and so is a web view.
- A view of the system's, such as a permission dialog or the share sheet, is not part of the app and is not recorded.
- A map, a camera preview and a video are boxes labelled by what they are, as in a native app.
- A Flutter view inside a native app is not recorded yet.
- A native view can change without Flutter drawing a frame. Such a change is recorded a moment later than it happened.
