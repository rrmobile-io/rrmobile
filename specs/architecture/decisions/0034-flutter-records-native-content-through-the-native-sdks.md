---
title: "0034: The Flutter SDK records native content through the native SDKs"
description: On Android and iOS the Flutter recorder depends on the published native recorder, which reads native views inside a Flutter screen, native screens in front of it and the pages of web views, as a guest of the Flutter recording; this replaces point 3 of decision 0004.
status: draft
date: 2026-12-23
---

# 0034: The Flutter SDK records native content through the native SDKs

This record replaces point 3 of [decision 0004](/architecture/decisions/0004-react-native-wraps-native), and adds a second exception to [decision 0002](/architecture/decisions/0002-no-shared-code). It answers two things the [Flutter page](/platforms/flutter) left to be decided: native views and web views in a Flutter screen.

## Context

Flutter draws its own UI, but a Flutter app is not only Flutter. A map, a camera preview, an ad or a web view is a native view that Flutter gives a place on the screen, a platform view. A plugin can open a native screen in front of the Flutter one, such as a payment sheet or a document scanner. The Flutter SDK's reading ([decision 0033](/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it)) sees a platform view only as a box, and a native screen not at all.

The Android and iOS SDKs already read native views, and record the page of a web view ([feature spec 004](/feature-specs/004-web-views)). Writing that again in a Flutter plugin would be the same code twice.

On 2026-12-23 the project owner answered an interview on the Flutter SDK: native views are recorded by the native SDKs inside the Flutter SDK, web views are found by native code, and native views inside a Flutter screen and native screens in front of it are in scope now. Flutter inside a native app, add-to-app, is built later.

## Decision

1. The Flutter recorder is a Flutter plugin. On Android its native side depends on the published Android recorder, and on iOS on the published iOS recorder, as the React Native SDK does. This is the second exception to decision 0002, and the last sentence of decision 0004's point 3 no longer holds: the Flutter SDK reads Flutter's own tree itself, and native content through the native SDKs.
2. The Flutter recording owns the recording. It makes every event, keeps the one tree of wireframes, compares readings and calls `emit`. The native recorder is its guest: it starts no recording of its own, emits nothing, and only answers.
3. Each native recorder gains an entry for a host, which is not part of its public API. Through it the host:
   - asks for the wireframes of one native view, by the view Flutter placed;
   - is told when native windows or screens are in front of the Flutter view, and gets their wireframes;
   - is handed the touches that land on such a window, which Flutter never sees;
   - has the page of a web view recorded, and gets the page's events.
4. The native recorder reads and masks that content by its own rules, with the recording's options that can be handed over as data: the selectors, the keywords and patterns, and the options for inputs. The functions `maskTextFn`, `maskInputFn` and `transformImageUrlFn` are Dart code and are not called for native content.
5. The IDs the native recorder gives are in a range of their own, from 1,000,000,001 up, so they never meet an ID of the Flutter recording.
6. A web view in a Flutter screen is recorded when the app wraps it in the SDK's `RRWebView` widget, with the origins it allows. Native code finds the web view inside the platform view. The Flutter recording makes the `web` wireframe and wraps the page's events.
7. On macOS, Windows, Linux and the web there is no native recorder. A native view is a placeholder there, labelled `native`, and a web view a placeholder labelled `web`.
8. Flutter inside a native app is not in this record. It needs the native recorder to own the recording and the Flutter one to be the guest, and is decided when it is built.

## Consequences

- Native capture code is still written once. The Flutter SDK's releases on Android and iOS follow the native SDKs' releases, as React Native's do.
- The native SDKs gain code that only a host uses, and their specs gain rules for it ([feature spec 012](/feature-specs/012-native-content-in-flutter)).
- A Flutter app on Android or iOS carries the native recorder in its build.
- Inside native content the three functions of the options do not run, as in the React Native SDK. Masking by marker, selector, keyword and pattern does.
- `AGENTS.md` and the [Flutter page](/platforms/flutter) say that the Flutter SDK depends on the published Android and iOS SDKs.
