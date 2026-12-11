---
title: Android
description: Scope and rules for the Android SDK. Built first; records Jetpack Compose in v1.
status: draft
order: 1
---

# Android

## Scope

|                         |                    |
| ----------------------- | ------------------ |
| Code                    | `sdks/android`     |
| Language                | Kotlin             |
| Minimum Android version | Android 7 (API 24) |
| v1 toolkit              | Jetpack Compose    |
| Later                   | Android Views      |
| Build order             | First              |

The Android SDK is built first. It proves the [wireframe format](/format/) and the converter before the other SDKs follow ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)).

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow Kotlin conventions: coroutines and Flow for async work.

## To be decided

- Minimum Compose version.
- How the SDK reads a Compose screen.
- How the SDK detects screen changes.
- How image URLs are obtained from image libraries.
- Package name and distribution.
