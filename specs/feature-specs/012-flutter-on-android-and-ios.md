---
title: "012: Flutter on Android and iOS"
description: On Android and iOS the native recorder owns a recording with Flutter in it; the Flutter recorder is its guest, reads Flutter's own screen, hands over what changed, and names where native views and web views go.
status: draft
platforms: [android, ios, flutter]
---

# 012: Flutter on Android and iOS

The rules of [Flutter on Android and iOS](/features/012-flutter-on-android-and-ios), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 012, rule 3".

## Purpose

No native code can read what Flutter draws, and Dart cannot read a native view, a native screen or the page of a web view. An app on Android or iOS can have all of them. [Decision 0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app) gives such an app one recorder: the native one owns the recording, and the Flutter recorder is its guest. These rules say what the guest does, and what the native recorders gain.

## Behavior

### The host and its guest

1. On Android and iOS the Flutter recorder is a plugin whose native side depends on the published native recorder, and the Flutter uploader a plugin whose native side depends on the published native uploader. On the other platforms neither has a native side.
2. The native recorder is the host. It owns the recording: it makes every event, keeps the clock and calls `emit`, and its uploader sends. The Flutter recorder is its guest. While it is a guest it MUST NOT make an event, call a Dart `emit` or send anything to a server.
3. The native recorder gains an entry for a guest. It is not part of the native SDK's public API: an app that uses the native SDK does not see it. On Android it is in a package of its own and is marked as internal; on iOS it is behind an `@_spi` attribute, as the entry for React Native is.
4. Each Flutter engine has one guest. A guest joins the host's recording by rule 6 or rule 8, and leaves it when its engine is destroyed, when Dart is restarted, or when the recording stops.
5. A host recording and a [recording made in Dart](#a-recording-made-in-dart) MUST NOT run at once. Starting the second reports an error and starts nothing.

### Starting and joining

6. On Android and iOS `RRMobileUploader.start` in Dart starts the native uploader with the same options, which starts the native recorder, and joins the guest of the engine it was called on. Its other calls, and `RRMobile.setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot`, are calls of the host's. Every call returns at once, and they reach the host in the order they were made.
7. The host tells the guest the recording's ID when it joins and whenever it changes, so `getRecordingId` answers at once in Dart. Before the first answer it returns the empty string.
8. A recording that native code started, in Kotlin or Swift, is joined from Dart with `RRMobile.attach()`. `attach` takes the options that are Dart functions (rule 28), and returns a handle that leaves the recording.
9. `attach` MAY be called before the native recording starts. The guest then joins when it starts, and joins again each time a new one starts, until its handle is called.
10. A Flutter view that no guest has joined is a placeholder labelled `flutter`, at the view's box. The host writes one warning to the log the first time it records one.
11. A recording that Dart started stops when its engine is destroyed or Dart is restarted, as one that JavaScript started does in React Native. A recording that native code started goes on, with the Flutter view as the placeholder of rule 10 until a guest joins again.
12. On macOS, Windows, Linux and the web `attach` does nothing, and returns a handle that does nothing.

### What the guest hands over

13. The guest reads its Flutter view by [feature spec 011](/feature-specs/011-flutter-screens), after frames, on the isolate that runs the app's UI, at most once per the host's `sampling.mutation`.
14. The guest masks what it read before it hands anything over: no unmasked text, value or image address leaves Dart ([Privacy](/api/privacy)).
15. The guest compares each reading with the one before it and hands the host only what changed: the wireframes added, removed and changed, in the fields of a [UI change](/format/events#ui-change), and the scrolls, input values and changes of focus it found. A reading that changed nothing hands over nothing.
16. The host emits what it is handed as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events of its recording, with its own clock, in the order it was handed. `sampling.scroll` and `sampling.input` are applied by the guest, by the rules of the [Flutter page](/platforms/flutter#how-the-ui-is-observed).
17. The host MUST NOT keep a copy of the guest's tree.
18. When the host makes a full snapshot, it asks every guest for its whole subtree and waits for the answers, for at most 300 ms. The subtree of a guest that did not answer in time is left out of the snapshot, and is emitted as a UI change when it arrives.
19. The guest also hands over its whole subtree when it joins, and when its view is shown again after it was taken off the screen. The host then removes the subtree it had emitted for that guest and adds the new one.
20. The root of a guest's subtree is a child of the wireframe of the native view that shows Flutter, which the host records as a `view` at its box. The guest's wireframes are placed in that view, in logical pixels, which are the host's points.
21. The IDs of the first guest of a process are 1,000,000,000 more than the IDs the Flutter recorder would give in a recording of its own, those of the second 2,000,000,000 more, and so on. A widget keeps its ID across readings, as in feature spec 011.
22. What crosses between Dart and the native side is an encoding of the SDK's own, in binary. It is not part of the wireframe format or of any API, and it changes with the SDK.

### Touches, names and the rest

23. The host records the touches of the whole app by its own rules. A touch whose native target is a Flutter view with a guest is recorded from what the guest hands over: the pointer, its place in the Flutter view, and the wireframe under it by [Touches](/platforms/flutter#touches), rule 4. The host does not record that touch a second time.
24. The lifecycle, the keyboard, a change of the window's size, checkouts and the meta event are the host's, by its own platform's rules. The guest hands over none of them.
25. A screen name set from Dart, also by `RRScreenObserver`, is a name set on the host. The host's own names for native screens hold as in a native app.
26. A Dart plugin's `observer` runs in Dart, and what it reports is handed to the host, which emits the [plugin event](/format/events#plugin). A Dart `eventProcessor` is not called in a host recording: the events are not made in Dart. It is reported to `errorHandler` once.
27. An error in the guest is reported to the Dart `errorHandler`. When Dart started the recording, an error of the host is also reported there, after it happened.

### Options

28. The options that are functions, `maskTextFn`, `maskInputFn` and `transformImageUrlFn`, are Dart code when given in Dart. They are called for what the guest reads, and never for native content. Functions given to the native SDK in Kotlin or Swift are called for native content, and never for what a guest reads.
29. When Dart starts the recording, the host gets the options that are data from Dart. A pattern or a selector that the platform's regular expressions do not take is reported to `errorHandler` and left out for native content.
30. When native code starts the recording, the host hands the guest the options that are data when it joins: `maskAllInputs`, `maskInputOptions`, `maskTextKeywords`, `maskTextPatterns`, `blockSelector`, `ignoreSelector`, `maskTextSelector`, `inlineIconSize`, `includePii` and `sampling`. A pattern or a selector that Dart's regular expressions do not take is reported to `errorHandler` and left out for what the guest reads.

### Native views in a Flutter screen

31. A render object that shows a native view, one that Flutter gives a platform view or a texture of a platform view, is a `view` at its box in the guest's subtree, and is not painted by the Flutter reading.
32. The guest tells the host which native view that wireframe stands for: by the platform view's ID on Android, and by its box in the window on iOS.
33. The host reads that native view by its own rules, in its own readings, and emits its wireframes as children of the guest's `view`.
34. A Flutter widget painted over a native view is recorded over it, by its place in the painting order.
35. `RRBlock` around a native view makes it a placeholder labelled `blocked`, and the host is not told of it. `RRMask` and `RRUnmask` around it are handed over as the mask the host's reading of it starts with. `RRIgnore` around it holds for every input inside it.
36. On Android a platform view can be shown in three ways: in a texture, in a virtual display or in the view tree. The native view is the same in all three, and is read the same.

### Native screens

37. A window or a screen that Flutter does not draw, such as another activity, a dialog of the platform or a presented view controller, is recorded by the host as in a native app, with its touches. Nothing of it passes through Dart.
38. While the Flutter view is not on the screen, Flutter draws no frame and the guest hands over nothing.
39. A view of the system's that the app does not draw, such as a permission dialog, the share sheet or a system payment sheet, is not in the app's process and is not recorded.

### Web views

40. `RRWebView` marks the platform view inside it as a web view to record, with the [options](/api/web-views#options) of `recordWebView`.
41. The wireframe at the platform view's box is a `web`, made by the guest, with an ID of the guest's. The guest tells the host which native view it stands for, as in rule 32.
42. The host finds the first `WebView` or `WKWebView` inside that native view and records its pages by [feature spec 004](/feature-specs/004-web-views), emitting each of the page's events as a [`rrmobile/web@1`](/format/events#plugin) event with the `web` wireframe's ID. When none is found within two seconds, that is reported to `errorHandler`.
43. A web view inside `RRBlock` is not recorded. When `RRWebView` leaves the tree, or its options change, the recording of its pages stops, or starts again with the new options.
44. A web view with no `RRWebView` around it is a placeholder labelled `web`.

### A recording made in Dart

45. `RRMobile.record`, which takes a Dart `emit`, and `RRMobile.recordAsStream` make a recording wholly in Dart on every platform, Android and iOS included, by the rules of the [Flutter page](/platforms/flutter). It holds Flutter's own UI only. No event of the native side reaches a Dart `emit`.
46. In such a recording a native view is a placeholder labelled `native`, a web view a placeholder labelled `web`, and a native screen in front of the Flutter one is not recorded.
47. `RRMobileUploader.start` with an `emit` in its options is a host recording all the same on Android and iOS. Its `emit` is not called there, which is reported to `errorHandler` once.

### The meta event

48. `platform` is `flutter` when Dart started the recording, with Flutter's own field `os`. It is `android` or `ios` when native code started it.
49. `toolkit` names the toolkits on the screen, joined by `+`, the host's first: `views+material`. A screen whose only native view is the Flutter view has the guest's toolkit alone: `material`, `cupertino` or `flutter`.
50. Every other field is the host's, by its platform's rules. `appVersion` and `appBuild` given in Dart win over what the platform says.

### Other platforms

51. On macOS, Windows, Linux and the web there is no host. The Flutter recorder makes the events and the Dart uploader sends them. A native view is a placeholder labelled `native`, and a web view a placeholder labelled `web`, with or without `RRWebView`.

## Format and API

- The [wireframe format](/format/wireframes) gains the placeholder label `flutter`, beside `native`. Neither needs a new version ([Versioning](/format/versioning)).
- [Flutter](/platforms/flutter#android-and-ios): what a developer sees, `attach` and `RRWebView`.
- [rrweb parity](/api/rrweb-parity): `attach` is rrmobile's own.
- [Web views](/api/web-views): the options, and what a page records.
- The Android and iOS pages gain a section on the entry for a guest when it is built.

## Errors and edge cases

- A native recorder that is missing, because the app's build left it out: `RRMobileUploader.start` and `attach` report it to `errorHandler` and start nothing.
- The app's UI is blocked and the guest does not read: the host goes on recording native content and touches, and the Flutter subtree stays as it was last handed over.
- A reading of the guest's that fails is reported and tried again. After five failures in a row the guest leaves the recording, its view becomes the placeholder of rule 10, and the host's recording goes on.
- What a guest hands over after it left, or after the recording stopped, is dropped.
- A native view that the host cannot find, such as one whose box on iOS matches no view, stays an empty `view`.
- A native view inside a Flutter screen that is itself a Flutter view is a placeholder labelled `flutter` unless its own engine's guest has joined.
- A Flutter engine with no view, as one that runs a background task has, has nothing to read and joins nothing.
- A change in a Flutter view and a change in a native view that happen in the same frame can reach the recording one reading apart.

## Out of scope

- An example app for Flutter inside a native app, and the checks for it. The rules above hold for it; it is checked when that app exists.
- A second isolate for a part of the guest's work.
- Native content on macOS, Windows and Linux, and HTML elements on the web.
- Views of the system's that are not in the app's process.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a Flutter app that calls `RRMobileUploader.start` on Android, the backend receives one recording whose meta event says `platform: flutter`, and whose full snapshot holds a `view` for the Flutter view with the screen's wireframes inside it, with IDs above 1,000,000,000.
- [ ] Given the same on iOS, the same.
- [ ] Given a text that changes in a Flutter screen, the host emits one UI change with that text's ID, and nothing for a frame that changed nothing.
- [ ] Given a recording started in Kotlin and no `attach`, the Flutter view is a placeholder labelled `flutter`; after `attach` it is replaced by the screen's wireframes.
- [ ] Given a tap on a Flutter button, the host emits one touch start and one touch end, with the ID of the button's wireframe.
- [ ] Given a Flutter screen with an Android `TextView` as a platform view, the recording holds a view at its box with a text with the `TextView`'s words inside it, whose ID is the host's own.
- [ ] Given `RRBlock` around a platform view, the recording holds a placeholder labelled `blocked` and nothing inside it.
- [ ] Given a native activity opened over the Flutter one, the recording holds its views and a touch on it, with no call from Dart.
- [ ] Given a `WebViewWidget` inside `RRWebView` with an allowed origin, the recording holds a `web` wireframe and `rrmobile/web@1` events with its ID.
- [ ] Given a text with a password in a Flutter screen, what crosses to the native side holds its mask and not its value.
- [ ] Given `RRMobile.record` with a Dart `emit` on Android, `emit` receives a recording of Flutter's own UI with a placeholder labelled `native` for a platform view, and starting the uploader meanwhile reports an error.
- [ ] Given a platform view on macOS or the web, the recording holds a placeholder labelled `native`.
