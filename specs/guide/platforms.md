---
title: Platforms
description: Which platforms and UI toolkits rrmobile records, and where each SDK stands.
status: accepted
order: 1
---

# Platforms

Each platform has an SDK of its own, written in the platform's language. Every SDK emits the same wireframe format, so one converter and one player replay them all.

| Platform     | Records                                                | Language   | Status                                           |
| ------------ | ------------------------------------------------------ | ---------- | ------------------------------------------------ |
| Android      | Jetpack Compose, then Android Views                    | Kotlin     | Records today. Not published yet                 |
| iOS          | SwiftUI and UIKit                                      | Swift      | Records SwiftUI in simulators. Not published yet |
| Flutter      | Flutter's own widget tree                              | Dart       | Planned                                          |
| React Native | The Android Views and UIKit views React Native renders | TypeScript | Planned, after Android Views and UIKit           |

Android came first, and iOS is being built after it. The order of the others is chosen once the Android SDK and the converter work.

## Android

| Requires        | Android 7 (API 24) and later                                                            |
| --------------- | --------------------------------------------------------------------------------------- |
| Jetpack Compose | Tested with Compose 1.10, 1.12 and 1.13. The minimum version is pending                 |
| Android Views   | Recorded by the same SDK in its first version. Not built yet                            |
| Web pages       | Pages inside a `WebView` are recorded with rrweb ([Web views](/features/004-web-views)) |

Until Android Views are built, a View inside a Compose screen is recorded as a placeholder of its size, labelled with what it is, such as `map` or `video`.

[Install](/guide/install#android) and [Record on Android](/guide/android).

## iOS

| Requires  | iOS 17 and later                                                                             |
| --------- | -------------------------------------------------------------------------------------------- |
| SwiftUI   | Tested on simulators of iOS 17.5, 18.5 and 26.5. Not checked on a device yet                 |
| UIKit     | The UIKit views SwiftUI puts on the screen are recorded. An app's own UIKit screens: pending |
| Web pages | Not built yet. A web view is recorded as a placeholder of its size                           |

SwiftUI has no public tree of views. The SDK reads what each SwiftUI screen last drew, and the UIKit views among it ([iOS](/platforms/ios#how-a-screen-is-read)). It records the screen, what changes on it, touches, scrolling, typing and the keyboard, and its uploader sends the events to a backend. A SwiftUI view is blocked, masked, unmasked or ignored with a modifier ([Markers](/platforms/ios#markers)).

A picture from the network is recorded by its URL when the view carries `rrImageUrl` ([Image URLs](/platforms/ios#image-urls)). Without it the replay shows an empty box of the picture's size.

A small picture drawn in one color, such as most icons, is recorded with its pixels, because SwiftUI keeps no path for it ([Small one-color pictures](/features/005-small-one-color-pictures)). No other picture is recorded with its pixels, and the screen is never captured.

[Install](/guide/install#ios). A page on recording with it is pending; until then the Swift API is on the [iOS](/platforms/ios#swift-api) page.

## Flutter

Planned: an SDK in Dart that reads Flutter's own widget tree. Install and integration: pending.

## React Native

Planned: an SDK that wraps the Android and iOS SDKs. React Native draws its screens with Android Views and UIKit views, which those SDKs record, so it follows them. Install and integration: pending.
