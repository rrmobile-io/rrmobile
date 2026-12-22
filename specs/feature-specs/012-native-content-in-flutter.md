---
title: "012: Native content in Flutter"
description: On Android and iOS the Flutter recorder has the native recorder read native views inside a Flutter screen and native screens in front of it, and record the pages of web views, as a guest of the Flutter recording; elsewhere native content is a placeholder.
status: draft
platforms: [android, ios, flutter]
---

# 012: Native content in Flutter

The rules of [Native content in Flutter](/features/012-native-content-in-flutter), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 012, rule 3".

## Purpose

A Flutter app shows things Flutter does not draw: a map, a camera preview or a web view placed in a Flutter screen, and a native screen that a plugin opens over it. The Flutter SDK's own reading sees a box, or nothing. [Decision 0034](/architecture/decisions/0034-flutter-records-native-content-through-the-native-sdks) lets the Android and iOS SDKs read that content for it. These rules say what the Flutter recorder does, and what the native recorders gain.

## Behavior

### The host and its guest

1. On Android and iOS the Flutter recorder is a plugin whose native side depends on the published native recorder. On the other platforms it has no native side.
2. The native recorder gains an entry for a host. It is not part of the native SDK's public API: an app that uses the native SDK does not see it. On Android it is in a package of its own and is marked as internal; on iOS it is behind an `@_spi` attribute, as the entry for React Native is.
3. Through that entry the native recorder MUST NOT start a recording, emit an event or call a function of the app's. It reads when the host asks, and hands back what it read.
4. The host hands over the options that are data: `maskAllInputs`, `maskInputOptions`, `maskTextKeywords`, `maskTextPatterns`, `blockSelector`, `ignoreSelector`, `maskTextSelector`, `inlineIconSize` and `includePii`. A pattern or a selector that the platform's regular expressions do not take is reported to `errorHandler` and left out there.
5. The native recorder reads and masks by its own rules: the [Android page](/platforms/android) and the [iOS page](/platforms/ios), and the feature specs they name. `maskTextFn`, `maskInputFn` and `transformImageUrlFn` are not called for what it reads: a text it masks has the built-in mask, and an image's address is recorded as it is.
6. The IDs of what the native recorder reads are 1,000,000,000 more than the IDs it would give in a recording of its own. A native view keeps its ID for as long as it lives, across readings.
7. A host session and a recording of the native SDK's own MUST NOT run at once. Starting the second reports an error and starts nothing.

### Native views in a Flutter screen

8. A render object that shows a native view, one that Flutter gives a platform view or a texture of a platform view, is a `view` at its box, and is not painted by the Flutter reading.
9. On Android and iOS the Flutter recorder asks the native recorder for the wireframes of that native view, by the platform view's ID on Android and by its box in the window on iOS, and puts them inside the `view` as its children, positioned in it.
10. The native view is read again whenever the Flutter recorder reads while it is on the screen, and also once per `sampling.mutation` while it is, since a native view can change with no Flutter frame.
11. Until the first answer arrives the `view` is empty. What arrives is sent as a UI change.
12. A Flutter widget painted over a native view is recorded over it, by its place in the painting order.
13. `RRBlock` around a native view makes it a placeholder labelled `blocked`, and the native recorder is not asked. `RRMask` and `RRUnmask` around it are handed over as the mask the native reading starts with. `RRIgnore` around it holds for every input inside it.
14. On macOS, Windows, Linux and the web the `view` is a placeholder labelled `native`.

### Native screens in front

15. While a window or a screen that Flutter does not draw is in front of the Flutter view, such as another activity, a dialog of the platform or a presented view controller, the native recorder reads it by its own rules and hands its wireframes to the host, at most once per `sampling.mutation` and only when it changed.
16. The Flutter recorder puts each such window under the root, after the view of the Flutter screen, in the order the platform draws them, at its place relative to the Flutter view.
17. When the Flutter view is not on the screen at all, because another activity covers it, its wireframe stays as it was last read, under the native window.
18. The native recorder hands the touches that land on such a window to the host, with the pointer's place in the root. The host looks up the wireframe under it in its last tree and emits the touch.
19. The screen name does not change by itself when a native screen comes to the front. The app calls `setScreenName`.
20. A view of the system's that the app does not draw, such as a permission dialog, the share sheet or a system payment sheet, is not in the app's process and is not recorded.

### Web views

21. `RRWebView` marks the platform view inside it as a web view to record, with the [options](/api/web-views#options) of `recordWebView`.
22. On Android and iOS the native side finds the first `WebView` or `WKWebView` inside that platform view's native view and has the native recorder record its pages by [feature spec 004](/feature-specs/004-web-views). When none is found within two seconds, that is reported to `errorHandler`.
23. The wireframe at the platform view's box is a `web`, made by the Flutter recorder, with an ID of the Flutter recording. The native recorder hands each event of the page to the host, which emits it as a [`rrmobile/web@1`](/format/events#plugin) event with that ID.
24. The native recorder applies the options of rule 4 to the page, as it does in a recording of its own. `transformImageUrlFn` is not applied to a page.
25. A web view inside `RRBlock` is not recorded, and its events are dropped.
26. When `RRWebView` leaves the tree, or its options change, the recording of its pages stops, or starts again with the new options.
27. A web view with no `RRWebView` around it is a placeholder labelled `web`, on every platform. With one, on macOS, Windows, Linux and the web, it is a placeholder labelled `web` too.

## Format and API

- The [wireframe format](/format/wireframes) gains the placeholder label `native`, which needs no new version ([Versioning](/format/versioning)).
- [Flutter](/platforms/flutter#native-content): what a developer sees, and `RRWebView`.
- [Web views](/api/web-views): the options, and what a page records.
- The Android and iOS pages gain a section on the entry for a host when it is built.

## Errors and edge cases

- A native recorder that is missing, because the app's build left it out, makes every native view a placeholder labelled `native`. It is reported to `errorHandler` once.
- A native view that the native recorder cannot find, such as one whose box on iOS matches no view, stays an empty `view`.
- On Android a platform view can be shown in three ways: in a texture, in a virtual display or in the view tree. The native view is the same in all three, and is read the same.
- A native view that is itself a Flutter view is not read: it is a placeholder labelled `native`.
- An answer that arrives after its native view left the screen is dropped.
- When the recording stops, the host session ends, and every web view it recorded stops being recorded.

## Out of scope

- Flutter inside a native app, add-to-app. It needs the native recorder to own the recording.
- Native content on macOS, Windows and Linux, and HTML elements on the web.
- The three functions of the options inside native content.
- Views of the system's that are not in the app's process.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a Flutter screen with an Android `TextView` as a platform view, the SDK emits a view at its box that holds a text with the `TextView`'s words, with an ID above 1,000,000,000.
- [ ] Given the same on iOS with a `UILabel`, the SDK emits the same.
- [ ] Given a native view that changes its text while Flutter draws no frame, the SDK emits a UI change within two readings.
- [ ] Given `RRBlock` around a platform view, the SDK emits a placeholder labelled `blocked` and asks the native recorder nothing.
- [ ] Given a native activity opened over the Flutter one, the SDK emits its views as a window under the root, a touch on it with the ID of the view under the finger, and removes the window when it closes.
- [ ] Given a `WebViewWidget` inside `RRWebView` with an allowed origin, the SDK emits a `web` wireframe and `rrmobile/web@1` events with its ID.
- [ ] Given a `WebViewWidget` with no `RRWebView`, the SDK emits a placeholder labelled `web`.
- [ ] Given a platform view on macOS or the web, the SDK emits a placeholder labelled `native`.
- [ ] Given a recording of the native SDK's own that is active, starting a Flutter recording reports an error for native content and records Flutter's own UI.
