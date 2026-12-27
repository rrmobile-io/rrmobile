---
title: "014: Kotlin Multiplatform on Android and iOS"
description: On Android the Android SDK records a Kotlin Multiplatform app; on iOS the iOS SDK owns the recording and the Kotlin Multiplatform SDK is its guest, reached through an Objective-C face; shared code reaches the recording on both.
status: draft
platforms: [android, ios, kmp]
---

# 014: Kotlin Multiplatform on Android and iOS

The rules of [Kotlin Multiplatform on Android and iOS](/features/014-kotlin-multiplatform-on-android-and-ios), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 014, rule 3".

## Purpose

Android and iOS have SDKs that record native screens. A Kotlin Multiplatform app there can have Compose screens, native screens, native views inside Compose and web views, in one app. [Decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk) gives such an app one recorder on each platform: the native one. These rules say what the Kotlin Multiplatform SDK does beside it, what the native SDKs gain, and how shared code reaches the recording.

On iOS the rules build on the entry for a guest, which the Flutter SDK's work added to the iOS SDK, in Swift only ([iOS](/platforms/ios#a-guest), [feature spec 012](/feature-specs/012-flutter-on-android-and-ios)). Where a rule here says "the guest entry", it means that entry as it is specified there.

The project owner chose the order of the work on iOS. The Objective-C face and the calls that need nothing else came first. The Compose screens join since the second step, in which the face shows the guest entry to Objective-C (rules 50 to 54). Both are built.

## Behavior

### Android

1. On Android the artifact `record` depends on the published Android recorder, and `upload` on the published Android uploader, each at the version the release pins. `record-compose` depends on the Android SDK's artifact for Compose, `io.rrmobile.android:record-compose`, which holds the Android SDK's reader of Compose and its markers ([Android](/platforms/android#the-recorder-and-the-toolkits)): Compose is this SDK's UI, so an app gets the reader without adding it.
2. Every call of this SDK on Android is a call of the Android SDK's. The options are handed over as they are, the functions in them included.
3. The Android SDK reads every screen, by its own rules. This SDK's reader MUST NOT run on Android.
4. A marker of this SDK's on Android is the Android SDK's modifier of the same name, so the Android SDK reads it as its own.
5. An event reaches a Kotlin `emit` as this SDK's `Event`, which holds the `data` the Android SDK made. The data is not copied.
6. A recording that the app started with the Android SDK's own API is reached by this SDK's common calls.
7. The Android SDK is not changed for this SDK, with one exception: a caller can name the `platform` of the recording it starts (rule 40). That is part of the guest entry, and not public.

### The host and its guest on iOS

8. On iOS the iOS recorder is the host. It owns the recording: it makes every event, keeps the clock and calls `emit`, and its uploader sends. The Kotlin Multiplatform recorder is its guest. While it is a guest it MUST NOT make an event or send anything to a server.
9. The guest reads each Compose view of the app by [feature spec 013](/feature-specs/013-compose-multiplatform-screens), and uses the guest entry of the iOS SDK to hand over what it read.
10. Each Compose view is a guest of its own. It joins when the app is attached (rules 18 to 20) and a root composable of the view is on the screen, with or without a recording, stays joined across recordings as the guest entry has it, and leaves when the root composable leaves the screen or the app detaches. Compose shows the dialogs and popups of every screen in one view of its own, in front of the rest of the window: that view is one more guest. It joins with the first dialog or popup and stays joined until no Compose view is attached, with no view and no subtree while none is open: a guest that joins again takes a new range of IDs from the host, and this one would with every dialog. Every guest of this SDK's takes its wireframe IDs from one counter and adds the range the guest entry gave the first of them, so no two guests give the same ID, also when a dialog's wireframes are in another guest's subtree than its screen's.
11. There is no recording made wholly in Kotlin on iOS or on Android. A recording there is always the native SDK's.

### The Objective-C face of the iOS SDK

12. The iOS SDK gains a face that Objective-C can see, in its products `RRMobileRecord` and `RRMobileUpload`. It offers, with options and events as dictionaries: starting and stopping the recorder and the uploader, the calls of a running recording, `recordWebView`, and the guest entry. The [iOS page](/platforms/ios#for-the-kotlin-multiplatform-sdk) says what crosses it.
13. The face is not part of the iOS SDK's API for apps: it is for other SDKs, it MAY change in any release, and the iOS SDK's guide does not show it.
14. Each call of the face does what the Swift call of the same name does, by the rules of the [iOS page](/platforms/ios). The face adds no behavior.
15. The Kotlin library is compiled against a description of the face and holds no code of the iOS SDK. It finds the face when a call first needs it (rule 48), so an app links with or without the iOS SDK. The app adds the rrmobile Swift package itself and links it.
16. A release of this SDK names the iOS SDK versions it works with. The face carries a number, which grows when a call changes in a way an older caller cannot use. With an iOS SDK whose face has another number than the one this SDK was written for, `RRMobile.record`, `RRMobileUpload.start` and `RRMobile.attach` report it to `errorHandler` and start nothing, and every other call does nothing.
17. An app that uses Kotlin's own import of Swift packages MAY add the iOS SDK that way. The rules above hold unchanged.

### Starting and joining on iOS

18. `RRMobile.record` and `RRMobileUpload.start` in Kotlin start the host with the same options, and attach.
19. A recording that the app started in Swift is joined from Kotlin with `RRMobile.attach()`, and by nothing else: a Compose screen does not join because `RRMobileRoot` is around it. `attach` takes the options that are Kotlin code, `maskTextFn`, `maskInputFn`, `transformImageUrlFn`, `plugins` and `errorHandler`, and returns a handle that detaches. Every option that is data is the recording's own, set in Swift (rule 33).
20. `attach` MAY be called before the recording starts. Each Compose view then joins when the recording starts, and joins again each time a new one starts, until the handle is called.
21. A Compose view that no guest has joined is a placeholder labelled `compose` at the view's box. The host knows the view by the class Compose Multiplatform gives it, `CMPContainerView`. Nothing inside such a view is read, a native view included. The host writes one warning to the log once such a view has been recorded for five seconds.
22. A recording that Kotlin started stops when its `StopHandle` is called or the uploader's `stop` is. It does not stop because a Compose view was destroyed.

### What the guest hands over

23. The guest masks what it read before it hands anything over: no unmasked text, value or image address leaves the reader ([feature spec 013](/feature-specs/013-compose-multiplatform-screens), rule 20).
24. The guest compares each reading with the one before it and hands over only what changed: wireframes added, removed and changed, and the scrolls, the input values and the changes of focus it found, as the incremental events of the format. A reading that changed nothing hands over nothing. `sampling.scroll`, `sampling.input` and what `sampling` says of focus and blur are applied in Kotlin, as on the desktop ([Kotlin Multiplatform](/platforms/kmp#how-the-ui-is-observed), rules 3 and 4): the host emits what it is handed.
25. The guest hands over its whole subtree when it joins, each time a recording starts, and when the host asks for it.
26. The host emits what it is handed as events of its recording, with its own clock, and keeps a copy of each guest's subtree so that a full snapshot holds the Compose screen without waiting for Kotlin. These are rules of the guest entry.
27. The root of a guest's subtree is a child of the wireframe of the native view that shows Compose, which the host records as a `view` at its box. The root is a `view` of the size of that native view, with the screen inside it, or with the open dialogs and popups for the guest of rule 10 that shows those. The guest's wireframes are placed in that view, in points.
28. A block of the host's on a Compose view, or around it, holds as for any view. A mask or an ignore of the host's does not reach what the guest reads: a Compose view that stands under a mask of the host's, or that carries an ignore of the host's, is a placeholder labelled `compose`, and the host writes one warning to the log.
29. Kotlin and Swift run in one process. What crosses between them is made of the collections Objective-C has; its shape is the SDK's own, is no part of the format or of any API, and changes with the SDK.

### Touches, names and the rest on iOS

30. The host records the touches of the whole app, the ones on a Compose view included: this SDK's guests leave their touches to the host, and hand none over ([iOS](/platforms/ios#a-guest), rule 22). For a touch on a Compose view the host finds the wireframe under it in its copy of the guest's subtree. A tap on a Compose button has the ID of the button's wireframe, and a tap on a native view inside a Compose screen the ID of the wireframe the host read for that view. The pointers of the whole app are numbered by the host alone. The lifecycle, the keyboard, a change of the window's size, checkouts and the meta event are the host's.

### Options on iOS

31. The options that are functions, `maskTextFn`, `maskInputFn` and `transformImageUrlFn`, are Kotlin code when given in Kotlin. They are called for what the guest reads, and never for native content, whether Kotlin or Swift started the recording. Functions given to the iOS SDK in Swift are called for native content, and never for what a guest reads. In a recording that Kotlin started, native content follows the options that are data and no function: an app that needs one there starts the iOS SDK in Swift and attaches.
32. When Kotlin starts the recording, the host gets the options that are data from Kotlin. A pattern or a selector is handed over as its text and its options. One that `NSRegularExpression` does not take cannot say what is safe to record: for native content it matches everything, so a mask pattern masks every text, and a selector takes every view that has an identifier. It is reported to `errorHandler` and written to the log, without the pattern.
33. When Swift starts the recording, the host hands the guest the options that are data when the recording starts. A pattern comes with what it was made with, so that it ignores case in Kotlin where it does in Swift. A pattern that Kotlin's `Regex` does not take cannot say what is safe to record: for what the guest reads it matches everything, so a mask pattern masks every text, and a selector takes every node that has an identifier. It is reported to `errorHandler` and written to the log, without the pattern.
34. A Kotlin plugin's `observer` runs in Kotlin, and what it reports is handed to the host, which emits the [plugin event](/format/events#plugin). A Kotlin `eventProcessor` is called for a recording that Kotlin started: the plugins' processors cross the face as one block (rule 55). For a recording that Swift started it is not called, and is reported to `errorHandler` once for each `attach`: that recording's plugins were set in Swift when it began. The observers run while the app is attached and a recording runs, whether or not a Compose view is on the screen.
35. A Kotlin `emit` receives each event of the host's after the host made it, as one map. With no `emit`, no event crosses to Kotlin.

### Native views and screens on iOS

36. A node that shows a native view, with `UIKitView` or `UIKitViewController`, is a `view` at its box in the guest's subtree. The guest tells the host which native view it stands for, and the host reads that view by its own rules and emits its wireframes as children of the guest's `view`.
37. Compose shows a native view through a hole in its own drawing, so nothing Compose draws behind the view is on the screen there. The guest MUST give that `view` the background color of what is behind the Compose view: the color of the Compose view itself, or of the nearest native view around it that has one. A native view with a clear background is then replayed over the color the screen showed.
38. What Compose draws over a native view is recorded over it, by its place in the drawing order. `rrBlock()` around a native view makes it a placeholder labelled `blocked`, and the host is not told of it. `rrMask()` and `rrUnmask()` around it are handed over as the mask the host's reading of it starts with. `rrIgnore()` around it holds for every input inside it. A marker of the iOS SDK's that the native view itself carries holds too, by the host's rules.
39. A screen that Compose does not draw, such as a SwiftUI screen or a presented view controller, is recorded by the host as in a native app, with its touches. A Compose view inside such a screen is a guest like any other. A web view is recorded when the app hands it to `recordWebView` in the code of its target, or puts `RRWebView` around it (rules 57 to 69; [Kotlin Multiplatform](/platforms/kmp#web-views)).

### The meta event

40. `platform` is `kmp` when a call of this SDK started the recording, with this SDK's own field `os`. It is `android` or `ios` when the app's native code started the native SDK itself.
41. On iOS `toolkit` names the toolkits on the screen, joined by `+`, the host's first: `swiftui+compose`. A screen whose only view of the app's is a Compose view has `compose` alone. On Android it is the Android SDK's value.
42. Every other field is the native SDK's, by its platform's rules. `appVersion` and `appBuild` given in Kotlin win over what the platform says.

### Shared logic under a native UI

43. In an app that shares only logic, the native apps start the native SDKs themselves. The common calls of this SDK, `setScreenName`, `addCustomEvent`, `addAnnotation`, `takeFullSnapshot` and the uploader's calls, are calls of the native SDK's on that recording. They are in the artifacts `record` and `upload`, which do not need Compose.
44. Such an app has no guest and needs no `attach`.
45. An app MAY have both: native screens started and recorded natively, and Compose screens that join.

### Who started the recording, on Android

46. The Android SDK has an entry for a guest, through which a caller names the `platform` of the recording it starts ([Android](/platforms/android#a-guest)). Each call of this SDK that starts a recording on Android goes through it: `record`, `recordAsFlow` and the uploader's `start`. The recording then says `platform: kmp` and `os: android` (rule 40). This SDK joins no guest on Android: the Android SDK reads Compose itself.
47. `appVersion` and `appBuild` given in Kotlin go the same way, and win over what the Android SDK reads from the app's package (rule 42). An app that gives none gets the package's. The Android SDK takes these on the main thread, where a recording starts. A call from another thread starts nothing, and the Android SDK reports it. `recordAsFlow` is this SDK's own flow over the Android SDK's `record`, because that SDK's flow starts its recording where this SDK cannot name itself. It behaves as that flow does: collecting starts the recording, cancelling stops it, no event is dropped, and it fails when a recording is already active.

### An iOS app without the iOS SDK

48. The face fixes the names of its classes for Objective-C, and the Kotlin library finds them by those names when a call first needs the iOS SDK. It names no symbol of the iOS SDK's that the linker must find.
49. In an app whose build has no rrmobile Swift package, `RRMobile.record`, `RRMobileUpload.start` and `RRMobile.attach` report that to `errorHandler`, once for each call, and start nothing. The handle they return does nothing. The first such report of a process is also written to the log, since an app can have no `errorHandler`. Every other call does nothing there, as it does while no recording runs: `getRecordingId` returns an empty string.

### The two steps on iOS

50. The first step on iOS was the face over the iOS SDK's API for apps, and in Kotlin `RRMobile.record`, `RRMobileUpload.start`, stopping, the common calls, `recordWebView` and `emit` (rule 35). That is all an app that shares only logic needs (rules 43 and 44).
51. In that step no Compose screen joined, and the iOS SDK recorded a Compose view as it records any view. That is no longer so: a Compose view that no guest has joined is the placeholder of rule 21.
52. In the second step the face shows the guest entry of the iOS SDK to Objective-C, without its calls for a web view inside a guest's view: a web view in a Compose screen is recorded with `recordWebView` (rule 39). Every rule above holds since.
53. The face's number did not grow with the second step: no release of the iOS SDK held the face before.
54. A recording that Kotlin started is known to the Compose screens until its `StopHandle` is called or the uploader's `stop` is. When Swift code stops such a recording, the Compose screens stay attached until Kotlin stops it too. A recording that Swift starts meanwhile is read as rule 33 has it, with the options that recording hands over: the options Kotlin gave are used only while they block, ignore and mask what the running recording's options do.
55. The event processors of Kotlin's plugins are handed to the host when Kotlin starts a recording, as one block of the face's `record` and of the uploader's `start`. The host calls it with every event of the recording, native content included, already masked, on its own queue, after the processors of its own plugins and before `emit` and before the uploader sends. The event crosses as a dictionary. The block answers with the event to go on with, or with nothing when no processor changed the event, which then does not cross back. A processor that fails is reported to `errorHandler` and skipped for that event. An app whose plugins have no processor hands over no block, and no event crosses for one.
56. The scrim behind a dialog is read by the reader ([feature spec 013](/feature-specs/013-compose-multiplatform-screens), rule 36), and is one of the wireframes of the guest that shows the dialogs, under its dialog's own. On iOS Compose draws the scrim over the whole of the view that shows the dialogs, so there it has that view's size.

### A wrapper for a web view in Compose

The owner chose the wrapper on 2026-12-23, beside `recordWebView`, and it is built.

57. `RRWebView(options, modifier, enabled, onReady) { content }` is a composable of the artifact `record-compose`, in common code. An app puts it around the composable that shows a web view, of any library, as an app puts the Flutter SDK's `RRWebView` around a web view widget. `options` is a `WebViewOptions`, the [options](/api/web-views#options) of `recordWebView`.
58. On Android and iOS the SDK finds the first `WebView` or `WKWebView` among the native views that Compose shows inside the wrapper, a native view itself or the first web view inside one, and hands it to the native SDK's `recordWebView` with the options. From there on [feature spec 004](/feature-specs/004-web-views) and the native SDK's own rules hold, as for a web view the app handed over itself: the web view is a `web` wireframe in its place, and its pages are recorded with the app's allowed origins.
59. The SDK looks when the wrapper enters the composition, every 100 ms for the two seconds after that while it has found none, and after that each time a layout changes: on Android any layout of the window the wrapper is in, on iOS the wrapper's own. It looks with or without a recording, and with or without `RRMobileRoot` around it, and does not wait for a reading. A web view that Compose makes later, such as one a library creates after its first layout, is found then. On Android the web view is the first `WebView` under the view that hosts the composition whose middle lies inside the wrapper, except one that another wrapper has, and one that was in its place before the wrapper entered the composition and that no wrapper ever had; on iOS it is found among the native views of Compose's own tree under the wrapper.
60. A page that starts to load after the web view was handed over is recorded from its start. A page the web view had already loaded is recorded from the next page it loads ([feature spec 004](/feature-specs/004-web-views), rule 6).
61. `onReady` is called once each time the wrapper enters the composition: when the native SDK has the web view. An app loads the first page in it, so that page is recorded from its start. It is called without waiting where there is nothing to wait for: on the desktop and the web, with `enabled = false`, and when no web view shows up inside the wrapper within two seconds, which is also reported once: to the `errorHandler` of the recording that Kotlin started or joined last, and to the system log when there is none.
62. When the wrapper leaves the composition, the recording of the web view's pages stops, as `stop()` of the handle does. When its options change, it stops and starts again with the new options. When the web view inside it is replaced by another, the first one stops and the new one is handed over.
63. With `enabled = false` the wrapper hands nothing over and stops what it had handed over. The web view is then a placeholder labelled `web`.
64. A web view inside a blocked node is not recorded, by the native SDK's own rule for a recorded web view inside a blocked view: this SDK's `rrBlock()` on Android is the Android SDK's marker, and on iOS the reader names no native view inside a blocked node to the host, and the host emits the events of a web view in a guest's view only once the guest named it. `rrMask()` and `rrUnmask()` around the wrapper do not reach the page, as around a web view in a native app ([Privacy in a page](/api/web-views#privacy-in-a-page)).
65. Only the first web view inside a wrapper is handed over. An app with two web views puts a wrapper around each. On Android the wrapper knows a web view by its place (rule 59). While one screen opens over another, as during a transition, a web view of the screen below can lie in the same place: the wrapper MUST NOT take it, by the two exceptions of rule 59, and waits for its own. Two web views that come at the same time in the same place, with a wrapper around one of them, cannot be told apart. An app that has these hands each over with `RRMobile.recordWebView` instead. On iOS only a web view inside the wrapper is taken.
66. An app MAY still call `RRMobile.recordWebView` itself. A call for a web view that a wrapper handed over replaces the wrapper's, by the [rule for a second call](/api/web-views#calls), and the wrapper then leaves that web view alone until its own options change.
67. The wrapper changes nothing on screen: it draws nothing. It is one layout node, which holds its content as a `Box` does, and it takes a `modifier` for its size and place, as a `Box` does.
68. On the desktop and the web the wrapper shows its content and does nothing else. The desktop has no web view in Compose Multiplatform, and a frame on the web is rrweb's to record.
69. The wrapper needs nothing new from the native SDKs: it uses their `recordWebView`, on iOS through the face (rule 12). The guest entry's own calls for a web view stay off the face (rule 52).

## Format and API

- A placeholder MAY carry any short label ([Wireframes](/format/wireframes#placeholder)); this spec uses `compose`.
- The [meta event](/format/events#meta) gains the platform `kmp`.
- [Kotlin Multiplatform](/platforms/kmp): what a developer sees, `attach`, `recordWebView` and `RRWebView`.
- `RRWebView` is a new composable of `record-compose`. It adds no event and no wireframe type: a web view it finds is recorded as one the app handed over.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): `attach` is rrmobile's own.
- [iOS](/platforms/ios#for-the-kotlin-multiplatform-sdk): the Objective-C face.

## Errors and edge cases

- An iOS app whose build has no iOS SDK builds, links and runs, and records nothing (rules 48 and 49). It MUST NOT crash the app.
- `attach` in an app where no recording ever starts: nothing happens, and nothing is reported.
- A recording that Swift starts while the app is launching begins before Kotlin has attached. Its first full snapshot holds the placeholder of rule 21, and the screen's wireframes follow as a UI change when the guest joins.
- A recording that begins before Compose has drawn its first frame, as one started while the app is launching does: the host waits for a guest's subtree for 300 ms, by the guest entry. When Compose takes longer, the first full snapshot holds an empty `view` for the Compose view, the meta event's `toolkit` does not name `compose`, and the screen's wireframes follow as a UI change.
- A reading of the guest's that fails is reported and tried again with the next change. After five failures in a row the guest leaves, its view becomes the placeholder of rule 21, and the host's recording goes on.
- A Compose release whose declarations this SDK's reader cannot use is read without its text ([feature spec 013](/feature-specs/013-compose-multiplatform-screens), rule 7). The guest reports that to `errorHandler` once, and the recording holds the custom event `rrmobile-reader-limited`.
- A Compose release that keeps its native views, or its dialogs, in other classes than this SDK knows: a native view is a placeholder labelled `native`, and dialogs and popups are not recorded. One that keeps a dialog's scrim another way records the dialog without its scrim.
- What a guest hands over after it left, or after the recording stopped, is dropped.
- With `sampling.input` set to `last`, a full snapshot taken while a text is typed into a Compose field holds the value the guest last handed over, since the host's copy has no newer one. The typed value follows when the field loses the focus.
- A native view that the host cannot find stays an empty `view`.
- A web view library that draws its page itself, with no `WebView` or `WKWebView` of the system's: the wrapper finds none, reports it once after two seconds, calls `onReady`, and the content is recorded as Compose shows it.
- A web view on Android that the app did not wrap and that covers the wrapper's middle, with the wrapper's own web view not made yet: the wrapper takes it, and keeps it for as long as it is shown there (rule 65).
- `RRWebView` with options the native SDK refuses, such as no allowed origin: the native SDK reports it and records nothing, by the [rules of the options](/api/web-views#options).
- A wrapper in a Compose screen that is not on the screen yet, such as one in a pager's next page: it looks each time its content is laid out, and the two seconds start when it enters the composition.
- A change in a Compose view and a change in a native view that happen in the same frame can reach the recording one reading apart.
- On Android, an app that starts both this SDK's `record` and the Android SDK's: the second reports that a recording is already active, by the Android SDK's rule.

## Out of scope

- The desktop, which has no native SDK ([feature spec 013](/feature-specs/013-compose-multiplatform-screens)), and the web, where rrweb records ([feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web)).
- A second way to read Compose on Android.
- Views of the system's that are not in the app's process, such as a permission dialog.
- An Android app that hosts a Compose Multiplatform screen in a second process.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given the example app on Android started with this SDK's `RRMobileUpload.start(application, options)`, the backend receives one recording made by the Android SDK, whose meta event says `toolkit: compose`, and `platform: kmp` once rule 46 no longer holds.
- [ ] Given `Modifier.rrMask()` of this SDK on a text on Android, the Android SDK records the text masked.
- [ ] Given the example app on iOS started from Kotlin, the backend receives one recording whose full snapshot holds a `view` for the Compose view with the screen's wireframes inside it.
- [ ] Given a recording started in Swift and no `attach`, the Compose view is a placeholder labelled `compose`; after `attach` it is replaced by the screen's wireframes.
- [ ] Given a SwiftUI screen presented over the Compose one, the recording holds its views and a touch on it, with no call from Kotlin.
- [ ] Given a `UILabel` in a `UIKitView` with a clear background, the recording holds a view at its box, with the background of what is behind the Compose view, and a text with the label's words inside it.
- [ ] Given `rrBlock()` around a `UIKitView`, the recording holds a placeholder labelled `blocked` and nothing inside it.
- [ ] Given a tap on a Compose button on iOS, the host emits one touch start and one touch end, with the ID of the button's wireframe.
- [ ] Given a text with a password in a Compose screen on iOS, what crosses to the iOS SDK holds its mask and not its value.
- [ ] Given a `WKWebView` handed to `recordWebView` with an allowed origin, the recording holds a `web` wireframe and `rrmobile/web@1` events with its ID.
- [ ] Given shared code that calls `setScreenName` in an app whose Swift code started the iOS SDK, the recording holds a screen change with that name.
- [ ] Given a Kotlin `emit` on iOS, it receives the meta event and the full snapshot first, in order.
- [ ] Given the example app on iOS built without the rrmobile Swift package, `RRMobileUpload.start` reports once to `errorHandler`, nothing is sent, and the app runs.
- [ ] Given the example app on iOS started from Kotlin, the backend receives one recording made by the iOS SDK, whose meta event says `platform: kmp` and `os: ios`, with the screen names, custom events and annotations of shared code, and a Kotlin `emit` receives each of its events.
- [ ] Given a dialog opened from a Compose screen on iOS, the recording holds its wireframes in front of the screen's, and a tap on its button has the ID of the button's wireframe.
- [ ] Given a tap on a `UIKitView` inside a Compose screen, the host emits the touch with the ID of the wireframe it read for the native view.
- [ ] Given a web view composable inside `RRWebView` with an allowed origin, on Android and on iOS, the recording holds a `web` wireframe and `rrmobile/web@1` events with its ID, and the app called no `recordWebView`.
- [ ] Given the same wrapper whose first page the app loads in `onReady`, the recording holds that page's full snapshot.
- [ ] Given `RRWebView` inside a node with `rrBlock()`, the recording holds a placeholder labelled `blocked` and no `rrmobile/web@1` event.
- [ ] Given `RRWebView` that leaves the composition, the recording holds a web page event with `left: true`.
- [ ] Given `RRWebView` on the desktop or the web, or with `enabled = false`, `onReady` is called when the wrapper enters the composition.
