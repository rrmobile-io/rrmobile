---
title: React Native
description: Scope and rules for the React Native SDK, a thin wrapper over the Android and iOS SDKs.
status: draft
order: 4
---

# React Native

## Scope

|                 |                                      |
| --------------- | ------------------------------------ |
| Code            | `sdks/react-native`                  |
| Language        | TypeScript, plus thin native bridges |
| Records through | The Android and iOS SDKs             |
| Build order     | After Android and iOS                |

The React Native SDK is a thin wrapper. It depends on the Android and iOS SDKs and adds a JavaScript API and React Native-specific handling ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)).

::: warning Waits for Views and UIKit
React Native renders its screens as Android Views and UIKit views. The native SDKs record both in v1, and build them before this SDK ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)). Until they do, this SDK has nothing to record.
:::

## Rules

1. The SDK MUST NOT contain its own capture code. Capture belongs in the native SDKs.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow JavaScript conventions: Promises for async work.

## To be decided

- Minimum React Native version, and which React Native architectures are supported.
- What React Native-specific handling is needed, such as navigation libraries and component names.
- How `recordWebView` reaches the native web view behind a React Native web view component ([feature 004](/features/004-web-views)).
- Package name and distribution.
