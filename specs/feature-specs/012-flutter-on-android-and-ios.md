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

6. On Android and iOS `RRMobileUpload.start` in Dart starts the native uploader with the same options, which starts the native recorder, and joins the guest of the engine it was called on. Its other calls, and `RRMobile.setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot`, are calls of the host's. Every call returns at once, and they reach the host in the order they were made.
7. The native uploader answers every call of Dart's with the recording's ID. Dart asks for it when the uploader is first used, when the Flutter screen's part of a recording begins, whoever started that recording, and when the app comes back to the front. `getRecordingId` answers at once in Dart, with the ID it was last told. Before the first answer it returns the empty string.
8. A recording that native code started, in Kotlin or Swift, is joined from Dart with `RRMobile.attach()`. `attach` takes the options that are Dart functions (rule 28), and returns a handle that leaves the recording.
9. `attach` MAY be called before the native recording starts. The guest then joins when it starts, and joins again each time a new one starts, until its handle is called.
10. A Flutter view that no guest has joined is a placeholder labelled `flutter`, at the view's box. The host writes one warning to the log once such a view has been recorded for five seconds with no guest joined: a recording that native code starts sees the view before Dart can attach.
11. A recording that Dart started stops when its engine is destroyed or Dart is restarted, as one that JavaScript started does in React Native. A recording that native code started goes on, with the Flutter view as the placeholder of rule 10 until a guest joins again.
12. On macOS, Windows, Linux and the web `attach` does nothing, and returns a handle that does nothing.

### What the guest hands over

13. The guest reads its Flutter view by [feature spec 011](/feature-specs/011-flutter-screens), after frames, on the isolate that runs the app's UI, at most once per the host's `sampling.mutation`.
14. The guest masks what it read before it hands anything over: no unmasked text, value or image address leaves Dart ([Privacy](/api/privacy)).
15. The guest compares each reading with the one before it and hands the host only what changed: the wireframes added, removed and changed, in the fields of a [UI change](/format/events#ui-change), and the scrolls, input values and changes of focus it found. A reading that changed nothing hands over nothing.
16. The host emits what it is handed as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events of its recording, with its own clock, in the order it was handed. `sampling.scroll` and `sampling.input` are applied by the guest, by the rules of the [Flutter page](/platforms/flutter#how-the-ui-is-observed).
17. The host keeps a copy of each guest's subtree, as it was handed over: masked. It changes the copy with every change the guest hands over, by the rules a reader of the events follows. The copy is the host's own, and it is dropped when the guest leaves or the recording stops.
18. A full snapshot holds each guest's subtree from the host's copy. The host asks the guest for nothing and waits for nothing. The one exception is a guest that has joined, whose view is on the screen and that has handed over no subtree yet in this recording: the host's readings wait for it, for at most 300 ms for each guest and recording. That holds at the start of a recording and when a guest joins one that already runs, so the full snapshot that follows `attach` holds the Flutter screen. A subtree that arrives later is emitted as a UI change.
19. The guest hands over its whole subtree when it joins, each time a recording of the host's starts, and when the host asks for it because a change did not fit its copy. The host then removes the subtree it had emitted for that guest and adds the new one. A view that is shown again after it was taken off the screen needs none: the copy still holds.
20. The root of a guest's subtree is a child of the wireframe of the native view that shows Flutter, which the host records as a `view` at its box. The guest's wireframes are placed in that view, in logical pixels, which are the host's points. A block of the host's on that view, or around it, holds as for any view. Flutter's own mark for sensitive content is not one of these (rule 55). A mask or an ignore of the host's does not reach what the guest reads: a Flutter view that stands under a mask of the host's, or that carries an ignore of the host's, is a placeholder labelled `flutter`, nothing the guest hands over for it is emitted, and the host writes one warning to the log. How the host's markers reach the guest is a rule of the work on Flutter inside a native app (Out of scope).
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
29. When Dart starts the recording, the host gets the options that are data from Dart. A pattern that the platform's regular expressions do not take is reported to `errorHandler` and matches everything for native content: in `maskTextPatterns` it masks every text, and in a selector it takes every view with an identifier. The report names the option and never quotes the pattern.
30. When native code starts the recording, the host hands the guest the options that are data when it joins: `maskAllInputs`, `maskInputOptions`, `maskTextKeywords`, `maskTextPatterns`, `blockSelector`, `ignoreSelector`, `maskTextSelector`, `inlineIconSize`, `maxInlineIconLength`, `maxDrawingLength`, `includePii` and `sampling`. A pattern or a selector that Dart's regular expressions do not take is reported to `errorHandler` and left out for what the guest reads.

### Native views in a Flutter screen

31. A render object that shows a native view, one that Flutter gives a platform view or a texture of a platform view, is a `view` at its box in the guest's subtree, and is not painted by the Flutter reading.
32. The guest tells the host which native view that wireframe stands for, and tells it again whenever the native views on the screen, or the markers around one, change. On Android the native view is the one Flutter holds for the platform view's ID. On iOS no API gives it: it is the view Flutter embeds under the name `platform_view[ID]`, and one whose name the app changed is found by its box in the Flutter view.
33. The host reads that native view by its own rules, in its own readings, and emits its wireframes as children of the guest's `view`, placed at the start of it. They are there for as long as the guest's subtree holds that `view`: taken out with it, and added again when the guest adds it again. What changes inside the native view is a UI change, a scroll or an input of the host's, with the host's IDs. A full snapshot holds the native view as the host read it last.
34. A Flutter widget painted over a native view is recorded over it, by its place in the painting order.
35. `RRBlock` around a native view makes it a placeholder labelled `blocked`, and the host is not told of it. `RRMask` and `RRUnmask` around it are handed over as the mask the host's reading of it starts with. `RRIgnore` around it holds for every input inside it.
36. On Android a platform view can be shown in three ways: in a texture, in a virtual display or in the view tree. The native view is the same in all three, and is read the same. The window Flutter makes for a virtual display is not on the screen and is not recorded as a window.

### Native screens

37. A window or a screen that Flutter does not draw, such as another activity, a dialog of the platform or a presented view controller, is recorded by the host as in a native app, with its touches. Nothing of it passes through Dart.
38. While the Flutter view is not on the screen, Flutter draws no frame and the guest hands over nothing.
39. A view of the system's that the app does not draw, such as a permission dialog, the share sheet or a system payment sheet, is not in the app's process and is not recorded.

### Web views

40. `RRWebView` marks the platform view inside it as a web view to record, with the [options](/api/web-views#options) of `recordWebView`.
41. The wireframe at the platform view's box is a `web`, made by the guest, with an ID of the guest's. The guest tells the host which native view it stands for, as in rule 32.
42. The host finds the first `WebView` or `WKWebView` inside that native view and records its pages by [feature spec 004](/feature-specs/004-web-views), emitting each of the page's events as a [`rrmobile/web@1`](/format/events#plugin) event with the `web` wireframe's ID. Nothing else inside the native view is read. When none is found within two seconds, that is reported to `errorHandler`. A page the web view had already loaded when the host first heard of it is recorded from the next page the web view loads ([feature spec 004](/feature-specs/004-web-views), rule 6); rules 52 to 54 say how an app has the first page recorded.
43. A web view inside `RRBlock` is not recorded, and neither is one in a Flutter view that the host's own mask or ignore hides (rule 20). When `RRWebView` leaves the tree, or its options change, the recording of its pages stops, or starts again with the new options. When a reading no longer names a web view that is still in the tree, as while another screen covers it, its pages are not recorded, and the host keeps what it was told about the web view. When the guest names it again with the same options, its page is recorded again from what it shows then, with no load in between.
44. A web view with no `RRWebView` around it is a placeholder labelled `web`.

### A recording made in Dart

45. `RRMobile.record`, which takes a Dart `emit`, and `RRMobile.recordAsStream` make a recording wholly in Dart on every platform, Android and iOS included, by the rules of the [Flutter page](/platforms/flutter). It holds Flutter's own UI only. No event of the native side reaches a Dart `emit`.
46. In such a recording a native view is a placeholder labelled `native`, a web view a placeholder labelled `web`, and a native screen in front of the Flutter one is not recorded.
47. `RRMobileUpload.start` with an `emit` in its options is a host recording all the same on Android and iOS. Its `emit` is not called there, which is reported to `errorHandler` once.

### The meta event

48. `platform` is `flutter` when Dart started the recording, with Flutter's own field `os`. It is `android` or `ios` when native code started it.
49. `toolkit` names the toolkits on the screen, joined by `+`, the host's first: `views+material`. A screen whose only native view is the Flutter view has the guest's toolkit alone: `material`, `cupertino` or `flutter`.
50. Every other field is the host's, by its platform's rules. `appVersion` and `appBuild` given in Dart win over what the platform says.

### Other platforms

51. On macOS, Windows, Linux and the web there is no host. The Flutter recorder makes the events and the Dart uploader sends them. A native view is a placeholder labelled `native`, and a web view a placeholder labelled `web`, with or without `RRWebView`. For the web, [feature spec 016](/feature-specs/016-flutter-on-the-web) drafts rrweb as the host; until it is built, this rule holds there.

### The first page of a web view

52. `RRWebView` tells the host of its web view as soon as Flutter has made the native view inside it, with or without a recording, and before a reading of the guest's names the view (rule 41). It gives Flutter's ID for the platform view and the options. The host records the pages of the first web view inside that native view from then on, by [feature spec 004](/feature-specs/004-web-views): a page that starts to load after that is recorded from its start, in the recording that is active then, or in one that starts while the page shows.
53. Until the guest names the view, the host knows no wireframe for the page, and what the page sends waits at the host. When the guest names it with the same options, the recording of its pages goes on, and what waited is emitted with the `web` wireframe's ID. A web view the guest has not named two seconds after a reading held the guest's subtree is one the guest does not record, such as one that `blockSelector` blocks: its pages are not recorded. Neither are they while the host's own mask or ignore hides the Flutter view (rule 20). When `RRWebView` leaves the tree before the guest named its view, the host stops recording that web view.
54. `RRWebView` takes `onReady`, a function it calls once each time the widget is put in the tree: when the host answered that it records the web view. An app loads the first page in it. It is called without waiting where there is nothing to wait for: on a platform with no host (rule 51), while the app has neither attached nor started a recording, for a marker with `enabled: false`, for one inside `RRBlock`, of which the host is not told, and when no web view shows up inside the widget within two seconds. A page that an app loads before `onReady` is recorded as rule 42 says.
55. While a `SensitiveContent` that says its content is sensitive is mounted, Flutter marks its whole view as sensitive with `View.setContentSensitivity` (Android 15 and newer). The guest masks that content itself ([feature spec 011](/feature-specs/011-flutter-screens), rule 60), so it tells the host that the mark is its toolkit's, before it hands over the reading that holds the content, and again when none is left. While it says so, the mark on its view MUST NOT hide what it shows. A mark that was on the view for a second with no word from the guest is the app's own, and hides the view as rule 20 says.

## Format and API

- The [wireframe format](/format/wireframes) gains the placeholder label `flutter`, beside `native`. Neither needs a new version ([Versioning](/format/versioning)).
- [Flutter](/platforms/flutter#android-and-ios): what a developer sees, `attach`, and `RRWebView` with `onReady`.
- [rrweb parity](/api/rrweb-parity): `attach` is rrmobile's own.
- [Web views](/api/web-views): the options, and what a page records.
- [Android](/platforms/android#a-guest) and [iOS](/platforms/ios#a-guest): the entry for a guest.

## Errors and edge cases

- A native recorder that is missing, because the app's build left it out: `RRMobileUpload.start` and `attach` report it to `errorHandler` and start nothing.
- A change that names a wireframe the host's copy does not hold: the host removes the guest's subtree from the recording, empties its copy and asks the guest for the whole subtree (rule 19).
- The app's UI is blocked and the guest does not read: the host goes on recording native content and touches, and the Flutter subtree stays as it was last handed over.
- A reading of the guest's that fails is reported and tried again. After five failures in a row the guest leaves the recording, its view becomes the placeholder of rule 10, and the host's recording goes on.
- What a guest hands over after it left, or after the recording stopped, is dropped.
- The host's word that a recording started can reach Dart before its answer to the guest's joining does. The guest joins that recording when the answer has come.
- A recording that Swift starts while the app is launching, before it is in front, begins when the app comes to the front ([iOS](/platforms/ios#lifecycle-and-keyboard)). The Flutter view has no guest then: the recording's first full snapshot holds the placeholder of rule 10, and the screen's wireframes are in the next one, after `attach`.
- A native view that the host cannot find, such as one Flutter has not put on the screen two seconds after the guest named it, stays an empty `view`.
- `RRMask` and `RRUnmask` around `RRWebView` do not reach the page, as a mask marker around a recorded web view does not in a native app: the page masks by its own markers and the recording's options ([Privacy in a page](/api/web-views#privacy-in-a-page)). Whether a marker should reach it is an [open question](/open-questions).
- A touch on a native view inside a Flutter screen is the guest's, as every touch on the Flutter view is (rule 23): its target is the guest's `view` or `web`, and not a wireframe inside the native view.
- A native view that shows something adds the host's toolkit to `toolkit` (rule 49) from the next meta event on: the meta event of a snapshot that was written before the host read the native view names the guest's toolkit alone.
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

- [ ] Given a Flutter app that calls `RRMobileUpload.start` on Android, the backend receives one recording whose meta event says `platform: flutter`, and whose full snapshot holds a `view` for the Flutter view with the screen's wireframes inside it, with IDs above 1,000,000,000.
- [ ] Given the same on iOS, the same.
- [ ] Given a text that changes in a Flutter screen, the host emits one UI change with that text's ID, and nothing for a frame that changed nothing.
- [ ] Given a recording started in Kotlin and no `attach`, the Flutter view is a placeholder labelled `flutter`; after `attach` it is replaced by the screen's wireframes.
- [ ] Given a full snapshot that the app asks for while a Flutter screen shows, the snapshot holds the screen's wireframes as they are now, and the guest was asked for nothing.
- [ ] Given a tap on a Flutter button, the host emits one touch start and one touch end, with the ID of the button's wireframe.
- [ ] Given a Flutter screen with an Android `TextView` as a platform view, the recording holds a view at its box with a text with the `TextView`'s words inside it, whose ID is the host's own.
- [ ] Given `RRBlock` around a platform view, the recording holds a placeholder labelled `blocked` and nothing inside it.
- [ ] Given a Flutter view inside a native view that carries the host's mask marker, the recording holds a placeholder labelled `flutter` at its box and no text of the Flutter screen.
- [ ] Given a native activity opened over the Flutter one, the recording holds its views and a touch on it, with no call from Dart.
- [ ] Given a `WebViewWidget` inside `RRWebView` with an allowed origin, the recording holds a `web` wireframe and `rrmobile/web@1` events with its ID.
- [ ] Given a `WebViewWidget` inside `RRWebView` whose first page the app loads in `onReady`, with no recording active, and a recording that starts afterwards, the recording holds that page's full snapshot in `rrmobile/web@1` events with the `web` wireframe's ID.
- [ ] Given `RRWebView` on macOS or the web, or in an app that has not attached, `onReady` is called in the frame the widget is built in.
- [ ] Given a text with a password in a Flutter screen, what crosses to the native side holds its mask and not its value.
- [ ] Given `RRMobile.record` with a Dart `emit` on Android, `emit` receives a recording of Flutter's own UI with a placeholder labelled `native` for a platform view, and starting the uploader meanwhile reports an error.
- [ ] Given a platform view on macOS or the web, the recording holds a placeholder labelled `native`.
