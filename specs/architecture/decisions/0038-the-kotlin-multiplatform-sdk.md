---
title: "0038: The Kotlin Multiplatform SDK"
description: A fifth SDK, sdks/kmp, for Kotlin Multiplatform apps on Android, iOS, the desktop and the web; the Android SDK, the iOS SDK and rrweb own the recording where they exist, a Compose reader of its own reads what they cannot, and record is declared per target.
status: draft
date: 2026-12-23
---

# 0038: The Kotlin Multiplatform SDK

The names of the artifacts in point 13 are replaced by [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert): `io.rrmobile.kmp:record`, `record-compose`, `upload`, `record-navigation` and `record-coil`.

This record adds an SDK for Kotlin Multiplatform. It adds an exception to [decision 0002](/architecture/decisions/0002-no-shared-code), beside those of [decision 0004](/architecture/decisions/0004-react-native-wraps-native) and [decision 0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app): the new SDK depends on the Android and iOS SDKs. It adds a second one: on the web the new SDK depends on the converter, which no SDK imported before.

## Context

A Kotlin Multiplatform app shares Kotlin code between Android, iOS, the desktop and the web. There are two kinds. One shares its UI too, written with Compose Multiplatform. The other shares only its logic and keeps a native UI: Jetpack Compose or Views on Android, SwiftUI or UIKit on iOS.

On Android, Compose Multiplatform is Jetpack Compose, which the Android SDK records. On iOS, the desktop and the web it draws its own screen, as Flutter does, and no native code can read it: the iOS SDK sees one empty view where a Compose screen is.

The Android SDK reads part of Compose through private fields, by the reflection of the JVM ([Android](/platforms/android#boxes-of-one-view)). The desktop runs on a JVM. iOS and the web do not, and have no such reflection.

Kotlin on iOS can call Objective-C, and not Swift. The iOS SDK's API is Swift only ([iOS](/platforms/ios)).

Decision 0002 named Kotlin Multiplatform as a way to write one core for every SDK, and chose against it. This record does not change that: the new SDK is the SDK of one more kind of app, as the React Native SDK is, and the other SDKs take no code from it.

rrweb records a web page, and records the canvas Compose draws on as one empty element. The converter of this repo is a TypeScript library, and runs in a browser.

On 2026-12-23 the project owner answered an interview on the SDK, and a second one on its draft specs. The same day they chose, for the Flutter SDK, that the native SDK owns a recording on Android and iOS and that the toolkit which draws its own screen is its guest. Points 4 and 14 below follow that answer and were told to the owner, not asked again. In an interview on iOS, the same day, the owner chose the order of the work there and how the Kotlin library finds the iOS SDK (point 12), and kept `attach` and the split of the options as drafted.

## Decision

1. rrmobile gets a fifth SDK, in `sdks/kmp`, for apps built with Kotlin Multiplatform. It serves both kinds of app: one whose UI is Compose Multiplatform, and one that shares only logic under a native UI.
2. It supports Android, iOS, the desktop (JVM) and the web (Wasm).
3. On Android the Android SDK records. The Kotlin Multiplatform SDK depends on the published Android recorder and uploader and calls them. The Android SDK is not changed for it, and no code moves between the two.
4. On iOS the iOS SDK owns the recording: it makes every event, keeps the clock and sends. The Kotlin Multiplatform SDK is its guest. It reads the Compose screen itself and hands over what changed. A SwiftUI or UIKit screen, a native view inside a Compose screen and a web view are read by the iOS SDK.
5. On the web rrweb owns the recording, and the SDK's work is to put the right events into it. The SDK reads the Compose canvas into wireframes, the converter turns them into rrweb events in the browser, and those go into rrweb's stream. The recording is an rrweb recording. The mouse and everything else of the page is rrweb's. rrmobile has no uploader of its own there: rrweb's browser client sends, started from Kotlin or by the page.
6. On the web the SDK depends on rrweb, on rrweb's browser client and on the published converter. That is the one place where an SDK imports the converter. The SDK's events enter rrweb's stream through a record plugin of rrweb's, which the converter's package holds. The owner first chose to put them in through the `emit` the SDK holds; that does not work with rrweb's browser client, which starts rrweb itself, so the owner chose the plugin. It works whoever starts rrweb: Kotlin, or the page's JavaScript, which Kotlin then joins with `attach`.
7. On the desktop there is no other recorder. The SDK reads the screen, makes the events and sends them, all in Kotlin. A Swing component inside Compose is a placeholder there.
8. The SDK has a Compose reader of its own, written once in common Kotlin, for iOS, the desktop and the web. It shares no code with the Android SDK's reader, and records the same wireframes for the same screen. The app puts one composable of the SDK's around its content: the reader needs it to find the tree, and the dialogs opened under it.
9. `record`, and the uploader's `start`, are declared for each target and not in common code. On Android they take the `Application` first, as the Android SDK's do. On the other targets they take the options, and what else that target needs. Shared code never starts a recording.
10. Common code has the calls of a running recording: the screen name, custom events, annotations, a full snapshot and the uploader's calls. In an app that shares only logic they reach the recording the native SDK made, whoever started it, so that shared view models can add events and metadata without importing a native SDK. Such an app gets every call.
11. Nothing starts by itself. The SDK does not use AndroidX App Startup, or anything like it on another target.
12. On iOS the Kotlin library reaches the iOS SDK through Objective-C. The iOS SDK gains a small face that Objective-C can see. The face is part of the iOS SDK's two products. The app adds the rrmobile Swift package itself, and the Kotlin library is compiled against a description of that face and finds it by name when the app runs: an app without the package builds and runs, and the SDK reports it. The face and the calls that need only it are built first, and Compose screens join once the iOS SDK has the entry for a guest. Kotlin's own import of Swift packages, experimental since Kotlin 2.4, is documented as a second way.
13. The names: the folder `sdks/kmp`, the example app `apps/kmp`, and the tag `kmp-v<version>` for a release. There are three artifacts on Maven Central, with one version: `io.rrmobile.kmp:recorder` and `io.rrmobile.kmp:uploader`, which need no Compose, and `io.rrmobile.kmp:compose`, with the reader and the markers. An app that shares only logic does not add the third, and gets no Compose.
14. The meta event's `platform` follows who started the recording: `kmp` when a call of this SDK did, and `android` or `ios` when the app's native code started the native SDK itself. On the web the meta event is rrweb's.
15. On the desktop a mouse is recorded as rrweb records it, also while it moves with no button down. The format gains a mouse move for that.
16. On the desktop the app's first window is recorded with the dialogs it opens, each placed in it. A second window is not recorded in v1.
17. The order of work is the example app, the draft specs and then the SDK. The example app is one Compose Multiplatform app for the four targets, whose iOS app also has SwiftUI screens on the shared code.

## Consequences

- An app on Android has one reader, the Android SDK's. The Kotlin Multiplatform SDK is thin there.
- An iOS app with Compose and SwiftUI screens has one recorder and one stream of events. So has a web page with a Compose canvas and HTML around it.
- The wireframe format does not leave the browser on the web. A backend that takes rrweb recordings of websites takes these with no change.
- The iOS SDK gains two things that no app sees: the Objective-C face, and the entry for a guest that the Flutter SDK's work also needs. A release of the iOS SDK with both comes before the first release of this SDK. The Android SDK gains nothing but the way to name `platform`.
- The converter gains a use inside a page: wireframe events in, one at a time, and rrweb events out that add to another page, with node IDs that stay apart from rrweb's own. A prototype with rrweb 2.4.0 played such a recording in rrweb's own player.
- A page that starts rrweb itself, in JavaScript, adds the SDK's plugin, and Kotlin attaches. The plugin leans on something rrweb allows and does not promise: a plugin that changes the type of an event. A release of rrweb can break it, so each release of the SDK names the rrweb versions it was tested with.
- On the web Compose keeps every text of the screen, and the field that takes typed text, as invisible HTML beside its canvas, for screen readers. rrweb would record that HTML in clear, whatever the app masks. The owner chose that the SDK's plugin makes rrweb block it, and that every way to start from Kotlin does the same, over masking its text or leaving it to each app's rrweb options ([feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web)).
- On the web `emit` in Kotlin receives rrweb's own event object under a Kotlin type, and not the `Event` of the other targets: copying every event of a page into Kotlin would cost the page's one thread.
- A prototype read the example app's catalog on iOS, the desktop and the web with one reader and no reflection. Text and the order of drawing are only in declarations Compose keeps internal, so the reader depends on them, and a Compose release can break it. The owner chose that the SDK's build names Compose's modules as friend modules to use them. What the reader does with a Compose it was not built with is [open question 11](/open-questions#kotlin-multiplatform).
- The same screen must be recorded the same by two readers, the Android SDK's and this SDK's. Only the specs and a comparison of the example app's catalog on every target keep them together.
- The rules are on the [Kotlin Multiplatform page](/platforms/kmp) and in feature specs [013](/feature-specs/013-compose-multiplatform-screens), [014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios) and [015](/feature-specs/015-compose-multiplatform-on-the-web).
- `AGENTS.md` names both exceptions: this SDK depends on the Android and iOS SDKs, and its web target on the converter.
