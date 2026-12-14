---
title: Platforms
description: Which platforms and UI toolkits rrmobile records, and where each SDK stands.
status: accepted
order: 1
---

# Platforms

Each platform has an SDK of its own, written in the platform's language. Every SDK emits the same wireframe format, so one converter and one player replay them all.

| Platform     | Records                                                | Language   | Status                                 |
| ------------ | ------------------------------------------------------ | ---------- | -------------------------------------- |
| Android      | Jetpack Compose, then Android Views                    | Kotlin     | Records today. Not published yet       |
| iOS          | SwiftUI and UIKit                                      | Swift      | Planned                                |
| Flutter      | Flutter's own widget tree                              | Dart       | Planned                                |
| React Native | The Android Views and UIKit views React Native renders | TypeScript | Planned, after Android Views and UIKit |

Android comes first. The order of the others is chosen once the Android SDK and the converter work.

## Android

| Requires        | Android 7 (API 24) and later                                                            |
| --------------- | --------------------------------------------------------------------------------------- |
| Jetpack Compose | Tested with Compose 1.10, 1.12 and 1.13. The minimum version is pending                 |
| Android Views   | Recorded by the same SDK in its first version. Not built yet                            |
| Web pages       | Pages inside a `WebView` are recorded with rrweb ([Web views](/features/004-web-views)) |

Until Android Views are built, a View inside a Compose screen is recorded as a placeholder of its size, labelled with what it is, such as `map` or `video`.

[Install](/guide/install#android) and [Record on Android](/guide/android).

## iOS

Planned: an SDK in Swift that records SwiftUI and UIKit. How the SDK reads a SwiftUI screen, which has no public view tree, is worked out with a prototype first. Install and integration: pending.

## Flutter

Planned: an SDK in Dart that reads Flutter's own widget tree. Install and integration: pending.

## React Native

Planned: an SDK that wraps the Android and iOS SDKs. React Native draws its screens with Android Views and UIKit views, which those SDKs record, so it follows them. Install and integration: pending.
