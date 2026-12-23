---
title: "0033: The Kotlin Multiplatform SDK"
description: A fifth SDK, sdks/kmp, for Kotlin Multiplatform apps on Android, iOS, the desktop and the web; the Android and iOS SDKs own the recording on their platforms, a Compose reader of its own reads Compose Multiplatform elsewhere, and record is declared per target.
status: draft
date: 2026-12-23
---

# 0033: The Kotlin Multiplatform SDK

This record adds an SDK for Kotlin Multiplatform. It adds an exception to [decision 0002](/architecture/decisions/0002-no-shared-code), beside the one of [decision 0004](/architecture/decisions/0004-react-native-wraps-native): the new SDK depends on the Android and iOS SDKs.

The records of the Flutter SDK were written earlier the same day on another branch, and take the numbers from 0033. This record gets the next free number when the two branches meet.

## Context

A Kotlin Multiplatform app shares Kotlin code between Android, iOS, the desktop and the web. There are two kinds. One shares its UI too, written with Compose Multiplatform. The other shares only its logic and keeps a native UI: Jetpack Compose or Views on Android, SwiftUI or UIKit on iOS.

On Android, Compose Multiplatform is Jetpack Compose, which the Android SDK records. On iOS, the desktop and the web it draws its own screen, as Flutter does, and no native code can read it: the iOS SDK sees one empty view where a Compose screen is.

The Android SDK reads part of Compose through private fields, by the reflection of the JVM ([Android](/platforms/android#boxes-of-one-view)). The desktop runs on a JVM. iOS and the web do not, and have no such reflection.

Kotlin on iOS can call Objective-C, and not Swift. The iOS SDK's API is Swift only ([iOS](/platforms/ios)).

Decision 0002 named Kotlin Multiplatform as a way to write one core for every SDK, and chose against it. This record does not change that: the new SDK is the SDK of one more kind of app, as the React Native SDK is, and the other SDKs take no code from it.

On 2026-12-23 the project owner answered an interview on the SDK. The same day they chose, for the Flutter SDK, that the native SDK owns a recording on Android and iOS and that the toolkit which draws its own screen is its guest. Points 4, 5 and 12 below follow that answer and were told to the owner, not asked again.

## Decision

1. rrmobile gets a fifth SDK, in `sdks/kmp`, for apps built with Kotlin Multiplatform. It serves both kinds of app: one whose UI is Compose Multiplatform, and one that shares only logic under a native UI.
2. It supports Android, iOS, the desktop (JVM) and the web (Wasm).
3. On Android the Android SDK records. The Kotlin Multiplatform SDK depends on the published Android recorder and uploader and calls them. The Android SDK is not changed for it, and no code moves between the two.
4. On iOS the iOS SDK owns the recording: it makes every event, keeps the clock and sends. The Kotlin Multiplatform SDK is its guest. It reads the Compose screen itself and hands over what changed. A SwiftUI or UIKit screen, a native view inside a Compose screen and a web view are read by the iOS SDK.
5. On the desktop and the web there is no native SDK. The Kotlin Multiplatform SDK reads the screen, makes the events and sends them, all in Kotlin. Content that Compose does not draw is a placeholder there.
6. The SDK has a Compose reader of its own, written once in common Kotlin, for iOS, the desktop and the web. It shares no code with the Android SDK's reader, and records the same wireframes for the same screen.
7. `record`, and the uploader's `start`, are declared for each target and not in common code. On Android they take the `Application` first, as the Android SDK's do. On the other targets they take the options, and what else that target needs. Shared code never starts a recording.
8. Common code has the calls of a running recording: the screen name, custom events, annotations, a full snapshot and the uploader's calls, with the markers for Compose. In an app that shares only logic they reach the recording the native SDK made, whoever started it.
9. Nothing starts by itself. The SDK does not use AndroidX App Startup, or anything like it on another target.
10. On iOS the Kotlin library reaches the iOS SDK through Objective-C. The iOS SDK gains a small face that Objective-C can see. The app adds the rrmobile Swift package itself, the Kotlin library is compiled against that face, and the two are linked when the app is built. Kotlin's own import of Swift packages, experimental since Kotlin 2.4, is documented as a second way.
11. The names: the folder `sdks/kmp`, the example app `apps/kmp`, the artifacts `io.rrmobile.kmp:recorder` and `io.rrmobile.kmp:uploader` on Maven Central, and the tag `kmp-v<version>` for a release. The artifacts share one version.
12. The meta event's `platform` follows who started the recording: `kmp` when a call of this SDK did, and `android` or `ios` when the app's native code started the native SDK itself.
13. The order of work is the example app, the draft specs and then the SDK. The example app is one Compose Multiplatform app for the four targets, whose iOS app also has SwiftUI screens on the shared code.

## Consequences

- An app on Android has one reader, the Android SDK's. The Kotlin Multiplatform SDK is thin there.
- An iOS app with Compose and SwiftUI screens has one recorder and one stream of events.
- The iOS SDK gains two things that no app sees: the Objective-C face, and the entry for a guest that the Flutter SDK's work also needs. A release of the iOS SDK with both comes before the first release of this SDK. The Android SDK gains nothing but the way to name `platform`.
- How the reader reads Compose with no reflection is not proven. It is [open question 11](/open-questions#kotlin-multiplatform), and a prototype on iOS and the web comes before the SDK is built. The owner chose the example app before the prototype, and accepted that risk.
- The same screen must be recorded the same by two readers, the Android SDK's and this SDK's. Only the specs and a comparison of the example app's catalog on every target keep them together.
- The rules are on the [Kotlin Multiplatform page](/platforms/kmp), in [feature spec 013](/feature-specs/013-compose-multiplatform-screens) and in [feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios).
- `AGENTS.md` names the React Native SDK as the one SDK that depends on another. It names this SDK too once `sdks/kmp` holds code.
