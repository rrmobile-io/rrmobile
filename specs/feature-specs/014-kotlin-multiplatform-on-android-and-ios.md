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

On iOS the rules build on the entry for a guest, which the Flutter SDK's work added to the iOS SDK, in Swift only ([iOS](/platforms/ios#a-guest), [feature spec 012](/feature-specs/012-flutter-on-android-and-ios)). Where a rule here says "the guest entry", it means that entry as it is specified there. The rules here were written before that entry was in this repo's iOS SDK, and are aligned with it when the second step on iOS is built.

The project owner chose the order of the work on iOS. The Objective-C face and the calls that need nothing else come first, and are built. The Compose screens join in a second step, when the face shows the guest entry to Objective-C (rules 50 to 54), and are not built.

## Behavior

### Android

1. On Android the artifact `recorder` depends on the published Android recorder, and `uploader` on the published Android uploader, each at the version the release pins. `compose` reaches the Android SDK's markers through `recorder`.
2. Every call of this SDK on Android is a call of the Android SDK's. The options are handed over as they are, the functions in them included.
3. The Android SDK reads every screen, by its own rules. This SDK's reader MUST NOT run on Android.
4. A marker of this SDK's on Android is the Android SDK's modifier of the same name, so the Android SDK reads it as its own.
5. An event reaches a Kotlin `emit` as this SDK's `Event`, which holds the `data` the Android SDK made. The data is not copied.
6. A recording that the app started with the Android SDK's own API is reached by this SDK's common calls.
7. The Android SDK is not changed for this SDK, with one exception: a caller can name the `platform` of the recording it starts (rule 40). That is part of the guest entry, and not public.

### The host and its guest on iOS

8. On iOS the iOS recorder is the host. It owns the recording: it makes every event, keeps the clock and calls `emit`, and its uploader sends. The Kotlin Multiplatform recorder is its guest. While it is a guest it MUST NOT make an event or send anything to a server.
9. The guest reads each Compose view of the app by [feature spec 013](/feature-specs/013-compose-multiplatform-screens), and uses the guest entry of the iOS SDK to hand over what it read.
10. Each Compose view is a guest of its own, with a range of IDs of its own, as the guest entry gives them. A guest joins when its view is shown in a recording it attached to, and leaves when its view is destroyed, when the app detaches, or when the recording stops.
11. There is no recording made wholly in Kotlin on iOS or on Android. A recording there is always the native SDK's.

### The Objective-C face of the iOS SDK

12. The iOS SDK gains a face that Objective-C can see, in its products `RRMobileRecorder` and `RRMobileUploader`. It offers, with options and events as dictionaries: starting and stopping the recorder and the uploader, the calls of a running recording, `recordWebView`, and the guest entry. The [iOS page](/platforms/ios#for-the-kotlin-multiplatform-sdk) says what crosses it.
13. The face is not part of the iOS SDK's API for apps: it is for other SDKs, it MAY change in any release, and the iOS SDK's guide does not show it.
14. Each call of the face does what the Swift call of the same name does, by the rules of the [iOS page](/platforms/ios). The face adds no behavior.
15. The Kotlin library is compiled against a description of the face and holds no code of the iOS SDK. It finds the face when a call first needs it (rule 48), so an app links with or without the iOS SDK. The app adds the rrmobile Swift package itself and links it.
16. A release of this SDK names the iOS SDK versions it works with. The face carries a number, which grows when a call changes in a way an older caller cannot use. With an iOS SDK whose face has another number than the one this SDK was written for, `RRMobile.record`, `RRMobileUploader.start` and `RRMobile.attach` report it to `errorHandler` and start nothing, and every other call does nothing.
17. An app that uses Kotlin's own import of Swift packages MAY add the iOS SDK that way. The rules above hold unchanged.

### Starting and joining on iOS

18. `RRMobile.record` and `RRMobileUploader.start` in Kotlin start the host with the same options, and attach.
19. A recording that the app started in Swift is joined from Kotlin with `RRMobile.attach()`, and by nothing else: a Compose screen does not join because `RRMobileRoot` is around it. `attach` takes the options that are Kotlin code, `maskTextFn`, `maskInputFn`, `transformImageUrlFn`, `plugins` and `errorHandler`, and returns a handle that detaches. Every option that is data is the recording's own, set in Swift (rule 33).
20. `attach` MAY be called before the recording starts. Each Compose view then joins when the recording starts, and joins again each time a new one starts, until the handle is called.
21. A Compose view that no guest has joined is a placeholder labelled `compose` at the view's box, where the host can tell that the view is Compose's. The host writes one warning to the log once such a view has been recorded for five seconds.
22. A recording that Kotlin started stops when its `StopHandle` is called or the uploader's `stop` is. It does not stop because a Compose view was destroyed.

### What the guest hands over

23. The guest masks what it read before it hands anything over: no unmasked text, value or image address leaves the reader ([feature spec 013](/feature-specs/013-compose-multiplatform-screens), rule 20).
24. The guest compares each reading with the one before it and hands over only what changed: wireframes added, removed and changed, and the scrolls, input values and changes of focus it found. A reading that changed nothing hands over nothing.
25. The guest hands over its whole subtree when it joins, each time a recording starts, and when the host asks for it.
26. The host emits what it is handed as events of its recording, with its own clock, and keeps a copy of each guest's subtree so that a full snapshot holds the Compose screen without waiting for Kotlin. These are rules of the guest entry.
27. The root of a guest's subtree is a child of the wireframe of the native view that shows Compose, which the host records as a `view` at its box. The guest's wireframes are placed in that view, in points.
28. A block of the host's on a Compose view, or around it, holds as for any view. A mask or an ignore of the host's does not reach what the guest reads: a Compose view that stands under a mask of the host's, or that carries an ignore of the host's, is a placeholder labelled `compose`, and the host writes one warning to the log.
29. Kotlin and Swift run in one process. What crosses between them is made of the collections Objective-C has; its shape is the SDK's own, is no part of the format or of any API, and changes with the SDK.

### Touches, names and the rest on iOS

30. The host records the touches of the whole app. A touch whose target is a Compose view with a guest is recorded from what the guest hands over: the pointer, its place in the Compose view and the wireframe under it. The host does not record that touch a second time. The lifecycle, the keyboard, a change of the window's size, checkouts and the meta event are the host's.

### Options on iOS

31. The options that are functions, `maskTextFn`, `maskInputFn` and `transformImageUrlFn`, are Kotlin code when given in Kotlin. They are called for what the guest reads, and never for native content, whether Kotlin or Swift started the recording. Functions given to the iOS SDK in Swift are called for native content, and never for what a guest reads. In a recording that Kotlin started, native content follows the options that are data and no function: an app that needs one there starts the iOS SDK in Swift and attaches.
32. When Kotlin starts the recording, the host gets the options that are data from Kotlin. A pattern or a selector is handed over as its text and its options, and one that `NSRegularExpression` does not take is reported to `errorHandler` and left out for native content.
33. When Swift starts the recording, the host hands the guest the options that are data when it joins. A pattern that Kotlin's `Regex` does not take is reported to `errorHandler` and left out for what the guest reads.
34. A Kotlin plugin's `observer` runs in Kotlin, and what it reports is handed to the host, which emits the [plugin event](/format/events#plugin). A Kotlin `eventProcessor` is not called in v1, and is reported to `errorHandler` once.
35. A Kotlin `emit` receives each event of the host's after the host made it, as one map. With no `emit`, no event crosses to Kotlin.

### Native views and screens on iOS

36. A node that shows a native view, with `UIKitView` or `UIKitViewController`, is a `view` at its box in the guest's subtree. The guest tells the host which native view it stands for, and the host reads that view by its own rules and emits its wireframes as children of the guest's `view`.
37. Compose shows a native view through a hole in its own drawing, so nothing Compose draws behind the view is on the screen there. The host MUST give the guest's `view` the background of what is behind the Compose view at that place, so that a native view with a clear background is replayed over the color the screen showed.
38. What Compose draws over a native view is recorded over it, by its place in the drawing order. `rrBlock()` around a native view makes it a placeholder labelled `blocked`, and the host is not told of it. `rrMask()` and `rrUnmask()` around it are handed over as the mask the host's reading of it starts with. `rrIgnore()` around it holds for every input inside it.
39. A screen that Compose does not draw, such as a SwiftUI screen or a presented view controller, is recorded by the host as in a native app, with its touches. A Compose view inside such a screen is a guest like any other. A web view is recorded when the app hands it to `recordWebView` in the code of its target ([Kotlin Multiplatform](/platforms/kmp#web-views)).

### The meta event

40. `platform` is `kmp` when a call of this SDK started the recording, with this SDK's own field `os`. It is `android` or `ios` when the app's native code started the native SDK itself.
41. On iOS `toolkit` names the toolkits on the screen, joined by `+`, the host's first: `swiftui+compose`. A screen whose only view of the app's is a Compose view has `compose` alone. On Android it is the Android SDK's value.
42. Every other field is the native SDK's, by its platform's rules. `appVersion` and `appBuild` given in Kotlin win over what the platform says.

### Shared logic under a native UI

43. In an app that shares only logic, the native apps start the native SDKs themselves. The common calls of this SDK, `setScreenName`, `addCustomEvent`, `addAnnotation`, `takeFullSnapshot` and the uploader's calls, are calls of the native SDK's on that recording. They are in the artifacts `recorder` and `uploader`, which do not need Compose.
44. Such an app has no guest and needs no `attach`.
45. An app MAY have both: native screens started and recorded natively, and Compose screens that join.

### Until this SDK uses the Android SDK's guest entry

46. The Android SDK has an entry for a guest, through which a caller names the `platform` of the recording it starts ([Android](/platforms/android#a-guest)). This SDK does not use it yet. Until it does, it does not name the `platform` (rule 7): a recording it starts on Android says `platform: android`, and has no `os`.
47. Until then `appVersion` and `appBuild` given in Kotlin are not used on Android. The meta event holds what the Android SDK reads from the app's package.

### An iOS app without the iOS SDK

48. The face fixes the names of its classes for Objective-C, and the Kotlin library finds them by those names when a call first needs the iOS SDK. It names no symbol of the iOS SDK's that the linker must find.
49. In an app whose build has no rrmobile Swift package, `RRMobile.record`, `RRMobileUploader.start` and `RRMobile.attach` report that to `errorHandler`, once for each call, and start nothing. The handle they return does nothing. The first such report of a process is also written to the log, since an app can have no `errorHandler`. Every other call does nothing there, as it does while no recording runs: `getRecordingId` returns an empty string.

### Until the face has the guest entry

50. The first step on iOS is the face over the iOS SDK's API for apps, and in Kotlin `RRMobile.record`, `RRMobileUploader.start`, stopping, the common calls, `recordWebView` and `emit` (rule 35). That is all an app that shares only logic needs (rules 43 and 44).
51. In that step no Compose screen joins, and this SDK's reader reads for no recording on iOS. The iOS SDK records a Compose view as it records any view: nothing Compose draws is in the recording, and a native view inside the Compose screen is, read by the iOS SDK's own rules, as is a web view the app handed to `recordWebView`. A touch on the Compose view is the iOS SDK's own, with the ID of that view. This SDK's markers reach nothing in that step, also not around a native view (rule 38): such a view is recorded by the iOS SDK's defaults, and by a marker of the iOS SDK's that the native view itself carries. The project owner chose that over recording nothing inside a Compose view until the second step. `RRMobile.attach` reports to `errorHandler` that Compose screens are not recorded yet and returns a handle that does nothing, and the artifact `compose` writes one warning to the log the first time `RRMobileRoot` is shown, which says both.
52. The options that are Kotlin functions are called for nothing in that step, since nothing is read in Kotlin (rule 31). A Kotlin plugin is not run, and is reported to `errorHandler` once for each start.
53. Until then this SDK does not name the `platform` either (rule 40), as on Android (rule 46): a recording it starts on iOS says `platform: ios`, has no `os`, and `appVersion` and `appBuild` given in Kotlin are not used.
54. In the second step the face shows the guest entry of the iOS SDK to Objective-C, and every rule above holds.

## Format and API

- A placeholder MAY carry any short label ([Wireframes](/format/wireframes#placeholder)); this spec uses `compose`.
- The [meta event](/format/events#meta) gains the platform `kmp`.
- [Kotlin Multiplatform](/platforms/kmp): what a developer sees, `attach` and `recordWebView`.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): `attach` is rrmobile's own.
- [iOS](/platforms/ios#for-the-kotlin-multiplatform-sdk): the Objective-C face.

## Errors and edge cases

- An iOS app whose build has no iOS SDK builds, links and runs, and records nothing (rules 48 and 49). It MUST NOT crash the app.
- `attach` in an app where no recording ever starts: nothing happens, and nothing is reported.
- A recording that Swift starts while the app is launching begins before Kotlin has attached. Its first full snapshot holds the placeholder of rule 21, and the screen's wireframes follow as a UI change when the guest joins.
- A reading of the guest's that fails is reported and tried again. After five failures in a row the guest leaves, its view becomes the placeholder of rule 21, and the host's recording goes on.
- What a guest hands over after it left, or after the recording stopped, is dropped.
- A native view that the host cannot find stays an empty `view`.
- A change in a Compose view and a change in a native view that happen in the same frame can reach the recording one reading apart.
- On Android, an app that starts both this SDK's `record` and the Android SDK's: the second reports that a recording is already active, by the Android SDK's rule.

## Out of scope

- The desktop, which has no native SDK ([feature spec 013](/feature-specs/013-compose-multiplatform-screens)), and the web, where rrweb records ([feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web)).
- A second way to read Compose on Android.
- Views of the system's that are not in the app's process, such as a permission dialog.
- An Android app that hosts a Compose Multiplatform screen in a second process.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given the example app on Android started with this SDK's `RRMobileUploader.start(application, options)`, the backend receives one recording made by the Android SDK, whose meta event says `toolkit: compose`, and `platform: kmp` once rule 46 no longer holds.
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
- [ ] Given the example app on iOS built without the rrmobile Swift package, `RRMobileUploader.start` reports once to `errorHandler`, nothing is sent, and the app runs.
- [ ] Given the example app on iOS started from Kotlin before the second step is built, the backend receives one recording made by the iOS SDK, with the screen names, custom events and annotations of shared code, and a Kotlin `emit` receives each of its events.
