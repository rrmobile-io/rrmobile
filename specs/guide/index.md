---
title: Overview
description: What rrmobile records, how a recording goes from the app to a replay, which platforms it supports, and where to start on each.
status: accepted
---

# Overview

rrmobile records what people see and do in a mobile app, and replays it in [rrweb](https://www.rrweb.io/)'s player.

## How it works

1. **The SDK records structure, not screenshots.** It walks the app's UI and records each view: its position, size, style and text. It never takes a screenshot. An image from the network is recorded by its URL, and an icon by the paths it is drawn with. Where the SDK cannot read an icon's paths, as with SwiftUI's icons on iOS and vector drawables in Android Views, a small picture drawn in one color is recorded with its pixels, and no other picture is ([Small one-color pictures](/features/005-small-one-color-pictures)).
2. **The events go where you send them.** The recorder hands every event to a function in your app. The uploader, a separate module, sends them to a backend for you.
3. **The converter turns them into rrweb events.** Every SDK emits the same wireframe format. The converter turns it into rrweb events, and rrweb's own player replays the session in a browser.

What people type is masked before an event leaves the recorder, and so is text that looks private, such as an email address or a card number. See Privacy on [Android](/guide/android/record#privacy) and [iOS](/guide/ios/record#privacy).

## Platforms

Each platform has an SDK of its own, written in the platform's language. Every SDK emits the same wireframe format, so one converter and one player replay them all.

| Platform     | Records                                                | Language   | Status                                                   |
| ------------ | ------------------------------------------------------ | ---------- | -------------------------------------------------------- |
| Android      | Jetpack Compose and Android Views                      | Kotlin     | 0.1.0 is on Maven Central. Records Jetpack Compose       |
| iOS          | SwiftUI and UIKit                                      | Swift      | 0.1.0 is released. Records SwiftUI, tested in simulators |
| Flutter      | Flutter's own widget tree                              | Dart       | Planned                                                  |
| React Native | The Android Views and UIKit views React Native renders | TypeScript | Planned                                                  |

Android came first, and iOS was built after it. Android Views and an app's own UIKit screens are recorded on `main`, and come in the next release of each SDK: [Views and XML on Android](/guide/android/views) and [UIKit on iOS](/guide/ios/uikit). The order of the others is chosen once the Android SDK and the converter work.

- **Flutter:** an SDK in Dart that reads Flutter's own widget tree.
- **React Native:** an SDK that wraps the Android and iOS SDKs. React Native draws its screens with Android Views and UIKit views, which those SDKs record, so it follows them.

## Steps

1. Add the SDK to the app: [Install on Android](/guide/android/install) or [Install on iOS](/guide/ios/install).
2. Start recording: [Record on Android](/guide/android/record) or [Record on iOS](/guide/ios/record). For screens built with Views or UIKit, see [Views and XML on Android](/guide/android/views) or [UIKit on iOS](/guide/ios/uikit).
3. Watch the recordings: [Replay](/guide/replay).

## What a replay shows

Besides views, text and styles, a replay shows:

- Icons and other vector drawings, by their paths: [Vector drawings](/features/001-vector-drawings).
- Checkboxes, switches, sliders and other controls as they looked: [Controls as they look](/features/002-controls-as-they-look).
- What a view draws in code, such as a chart or a divider: [Drawings made in code](/features/003-drawings-made-in-code).
- Web pages inside the app, recorded with rrweb: [Web views](/features/004-web-views).
- Small icons in one color, with their pixels: [Small one-color pictures](/features/005-small-one-color-pictures).
- Blur behind a view: [Blur](/features/006-blur).
- Screens built with Android Views: [Android Views](/features/007-android-views).
- Screens built with UIKit: [UIKit](/features/009-uikit).
