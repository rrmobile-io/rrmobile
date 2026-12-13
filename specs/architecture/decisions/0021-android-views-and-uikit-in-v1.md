---
title: "0021: Android Views and UIKit are recorded in v1"
description: v1 records both toolkits on each native platform, Jetpack Compose and Android Views on Android, SwiftUI and UIKit on iOS; the Android SDK stays one SDK, and Views and UIKit are built before React Native.
status: accepted
date: 2026-12-13
---

# 0021: Android Views and UIKit are recorded in v1

## Context

[Decision 0008](/architecture/decisions/0008-v1-scope-and-order) gave v1 the declarative toolkits only: Jetpack Compose on Android and SwiftUI on iOS. It left Android Views and UIKit out.

React Native renders its screens as Android Views and UIKit views, and its SDK wraps the native SDKs ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)). Without Views and UIKit, the React Native SDK has nothing to record ([Open questions](/open-questions)). Many apps are also built with Views and UIKit, or mix them with Compose and SwiftUI.

On 2026-12-13 the project owner chose to record Android Views as well, and answered the questions around it the same day.

## Decision

1. v1 records both toolkits on each native platform: Jetpack Compose and Android Views on Android, SwiftUI and UIKit on iOS.
2. This replaces point 2 of decision 0008 and takes Android Views and UIKit off its "Not in v1" list. The rest of 0008 stands.
3. The Android SDK stays one SDK: one recorder for both toolkits, beside the uploader. It is split into a module for each toolkit only if a need shows.
4. Android Views and UIKit are each built before the React Native SDK, which records through them. Where they come in relation to iOS and Flutter is still open.

## Consequences

- The React Native SDK has something to record in v1: the Android Views and UIKit views that React Native renders, through the native SDKs.
- A screen can mix the two toolkits of its platform: Compose inside a View and a View inside Compose, SwiftUI inside UIKit and UIKit inside SwiftUI. A recording of such a screen is one tree of wireframes. An Android View inside Compose is a placeholder today ([Android](/platforms/android)); that changes for the Views the SDK records.
- A web view stays one box whose page is recorded with rrweb, or a placeholder labelled `web` ([decision 0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb)).
- The wireframe format was shaped by Compose (decision 0008). What Views and UIKit need beyond it is added to the [format](/format/) the usual way.
- Views and UIKit need markers and identifiers of their own, like `rrMask` and the test tag in Compose. Each platform's feature spec defines them.
- The recorder depends on Compose UI today, so an app built only with Views, such as a React Native app, gets Compose with it. The feature spec for Views decides whether the SDK keeps that dependency or reads Compose only when the app has it.
- UIKit has a public view tree, which SwiftUI lacks ([Open questions](/open-questions)).
- Each toolkit gets example apps of its own, such as `apps/android-views`, named as `apps/README.md` asks.
