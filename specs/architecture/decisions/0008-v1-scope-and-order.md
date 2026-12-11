---
title: "0008: v1 scope and build order"
description: v1 records Jetpack Compose and SwiftUI plus four kinds of interaction; the Android SDK is built first.
status: accepted
date: 2026-12-11
---

# 0008: v1 scope and build order

## Context

The first SDK built has to prove the wireframe format and the converter before the others follow. The scope of v1 decides how much has to work before anything ships.

## Decision

1. The first real release covers four SDKs: Android, iOS, Flutter and React Native.
2. On the native platforms, v1 records the declarative toolkits: Jetpack Compose on Android and SwiftUI on iOS.
3. Besides the UI tree, v1 records:
   - touches and gestures;
   - scrolling;
   - screen changes and app lifecycle;
   - custom events added by the developer.
4. The Android SDK is built first.

## Not in v1

- Android Views and UIKit.
- Network requests, logs and crashes.

## Consequences

- Jetpack Compose is the first toolkit recorded, and it shapes the first version of the wireframe format.
- SwiftUI has no public view tree to walk. The iOS approach needs a prototype.
- The React Native SDK depends on Android Views and UIKit support, which v1 leaves out. See [Open questions](/open-questions).
- The order of iOS, Flutter and React Native after Android is not decided.
