---
title: "0034: On Android and iOS the native SDK records a Flutter app"
description: On Android and iOS the native recorder owns a recording that has Flutter in it; the Flutter SDK is its guest, reads Flutter's own screen in Dart and hands over only what changed; this replaces point 3 of decision 0004.
status: draft
date: 2026-12-23
---

# 0034: On Android and iOS the native SDK records a Flutter app

This record replaces point 3 of [decision 0004](/architecture/decisions/0004-react-native-wraps-native), and adds a second exception to [decision 0002](/architecture/decisions/0002-no-shared-code). It answers what the [Flutter page](/platforms/flutter) left to be decided: native views and web views in a Flutter screen, and Flutter inside a native app.

## Context

Flutter draws its own UI, and no native code can read it: the Android and iOS SDKs see one empty view where the Flutter screen is. So the Flutter SDK reads Flutter's own tree itself, in Dart ([decision 0033](/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it)).

A Flutter app is not only Flutter. A map, a camera preview or a web view is a native view that Flutter gives a place on the screen. A plugin opens a native screen in front of the Flutter one. And a native app can hold Flutter screens. Dart cannot read any of that; the native SDKs can.

Two readers are needed, then, and one of them has to own the recording. The first draft of this record, of the same day, made the Flutter recording the owner and the native recorder its guest. The recorder and the uploader were built in Dart that way, for Flutter's own UI.

On 2026-12-23 the project owner looked at that build and chose the other direction for Android and iOS. An app with both kinds of screen must have one recorder, not two whose events are joined afterwards. The native SDK already owns a recording in a native app and in a React Native app, and it is the only one that can in a native app that holds Flutter. In the same talk the owner agreed to these points: a recording can start from Dart as well as from native code, a recording that native code started is joined with one call, Dart compares its own readings and hands over only what changed, and the Dart side uses no second isolate for now.

## Decision

1. On Android and iOS the native recorder owns a recording that has Flutter in it. It makes every event, keeps the clock, and calls `emit`; its uploader sends. It is the host, and the Flutter SDK is its guest.
2. The Flutter recorder and the Flutter uploader are Flutter plugins. On Android their native sides depend on the published Android recorder and uploader, and on iOS on the published iOS ones, as the React Native SDK does. This is the second exception to decision 0002, and the last sentence of decision 0004's point 3 no longer holds.
3. The guest still reads Flutter's own tree itself, by decision 0033. It reads on the isolate that runs the app's UI, masks what it read, and compares it with its reading before.
4. The guest hands the host only what changed, in the shapes of the wireframe format: wireframes added, removed and changed, and the scrolls, inputs and focus it found. A reading that changed nothing hands over nothing. The guest hands over its whole subtree when it joins, when a recording starts, and when the host asks for it.
5. The host emits what the guest hands it as events of its own recording, with its own clock, and places the guest's subtree under the wireframe of the native view that shows Flutter. It also keeps a copy of that subtree, masked as it was handed over, and changes the copy with each change, so that a full snapshot or a checkout holds the Flutter screen at once. The first draft of this point had no copy: the host asked the guest at every full snapshot and waited for the answer. When the Android side was built, on 2026-12-23, the project owner chose the copy, so that no snapshot waits for Dart.
6. Nothing unmasked leaves Dart: the guest masks before it hands over.
7. Each Flutter engine has a guest of its own, with a range of IDs of its own: the first from 1,000,000,001, the second from 2,000,000,001. An ID of a guest never meets one of the host or of another guest.
8. A recording starts from Dart or from native code. Started from Dart, the uploader's `start` starts the native uploader and recorder and joins them. Started from Kotlin or Swift, the app joins it from Dart with `RRMobile.attach()`. A Flutter view that no guest has joined is a placeholder labelled `flutter`.
9. The host owns the options and hands the guest the ones that are data. The options that are Dart functions hold for what the guest reads, and are never called for native content.
10. No event crosses from the native side to Dart. `RRMobile.record` with a Dart `emit`, and the stream, stay what they are on the other platforms: a recording made wholly in Dart, of Flutter's own UI only, with native content as placeholders. It and a host recording never run at once.
11. Native content needs no second mechanism. A native view inside a Flutter screen is read by the host itself and placed under the wireframe the guest names. A native screen in front of the Flutter one is part of the host's recording as in any native app. A web view is recorded when the app wraps it in `RRWebView`.
12. The meta event's `platform` follows who started the recording: `flutter` when Dart did, `android` or `ios` when native code did. Its `toolkit` names what is on the screen.
13. On macOS, Windows, Linux and the web there is no native SDK. The Dart recorder and the Dart uploader do everything there, and a native view is a placeholder.
14. Flutter inside a native app follows from the same points: the native app starts the recording and each Flutter screen joins it. Its example app and its checks come later.
15. The guest does all its work on the UI isolate. Whether a part of it moves to a second isolate is decided from measurements of a build, not before.

## Consequences

- An app with native and Flutter screens has one recorder and one stream of events. Nothing is joined afterwards.
- Every reading that changed something crosses from Dart to the native side. What that costs is not measured yet.
- The host holds the Flutter screen twice over the guest's own reading: once in Dart and once in its copy. The copy is the price of a full snapshot that waits for nothing.
- The native SDKs gain an entry that only a guest uses, and their specs gain rules for it ([feature spec 012](/feature-specs/012-flutter-on-android-and-ios)). A release of each native SDK with that entry comes before the Flutter SDK's first release.
- The Dart recorder keeps its comparing of readings on every platform. Its making of events and the Dart uploader are used on macOS, Windows, Linux and the web, and for a recording with a Dart `emit`.
- On Android and iOS the meta event gets the system's version, the device's model and the app's version from the native SDK, which Dart could not give.
- A Dart `eventProcessor` does not run in a host recording, as in the React Native SDK: the events are not made in Dart.
- A Flutter app on Android or iOS carries the native recorder, and with the uploader package the native uploader, in its build.
- `AGENTS.md` and the [Flutter page](/platforms/flutter) say what the Flutter SDK uses the Android and iOS SDKs for.
