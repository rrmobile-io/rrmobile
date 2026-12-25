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

What people type is masked before an event leaves the recorder, and so is text that looks private, such as an email address or a card number. See Privacy on [Android](/guide/android/record#privacy), [iOS](/guide/ios/record#privacy), [React Native](/guide/react-native/record#privacy), [Flutter](/guide/flutter/record#privacy) and [Kotlin Multiplatform](/guide/kmp/record#privacy).

## Platforms

Each platform has an SDK of its own, written in the platform's language. Every SDK emits the same wireframe format, so one converter and one player replay them all.

| Platform             | Records                                                         | Language   | Status                                                                 |
| -------------------- | --------------------------------------------------------------- | ---------- | ---------------------------------------------------------------------- |
| Android              | Jetpack Compose and Android Views                               | Kotlin     | On Maven Central                                                       |
| iOS                  | SwiftUI and UIKit                                               | Swift      | Released as a Swift package. Tested in simulators, not on a device yet |
| React Native         | The Android Views and UIKit views React Native renders          | TypeScript | On npm                                                                 |
| Flutter              | Flutter's own widget tree                                       | Dart       | On pub.dev                                                             |
| Kotlin Multiplatform | Compose Multiplatform, on Android, iOS, the desktop and the web | Kotlin     | On Maven Central. Not tried on a real device yet                       |

The Android SDK also records [Views and XML](/guide/android/views), and the iOS SDK an app's own [UIKit](/guide/ios/uikit) screens.

- **React Native:** an SDK that wraps the Android and iOS SDKs. React Native draws its screens with Android Views and UIKit views, which those SDKs record, so it follows them. Its packages are [`@rrmobile/react-native-record`](https://www.npmjs.com/package/@rrmobile/react-native-record) and [`@rrmobile/react-native-upload`](https://www.npmjs.com/package/@rrmobile/react-native-upload). [Install on React Native](/guide/react-native/install) says how to add them, to a bare app and to an Expo app.
- **Flutter:** an SDK in Dart that reads Flutter's own widget tree. Its packages are [`rrmobile_record`](https://pub.dev/packages/rrmobile_record) and [`rrmobile_upload`](https://pub.dev/packages/rrmobile_upload). [Install on Flutter](/guide/flutter/install) says how to add them. The SDK also records the [native parts](/guide/flutter/native) of a Flutter app, and Flutter apps [on the web](/guide/flutter/web).
- **Kotlin Multiplatform:** an SDK that reads Compose Multiplatform screens on iOS, the desktop and the web, and records through the Android SDK, the iOS SDK and, on the web, rrweb. Its artifacts are `io.rrmobile.kmp:record`, `record-compose` and `upload`, and [Install on Kotlin Multiplatform](/guide/kmp/install) says how to add them. What differs by target is under [Android and iOS](/guide/kmp/native) and [the web](/guide/kmp/web).

## Versions

Each SDK has a version number of its own, so the numbers differ. These are the newest versions, and the native SDKs that belong to each:

| SDK                  | Version | Android SDK | iOS SDK |
| -------------------- | ------- | ----------- | ------- |
| Android              | 0.2.1   |             |         |
| iOS                  | 0.2.0   |             |         |
| React Native         | 0.2.1   | 0.2.1       | 0.2.0   |
| Flutter              | 0.2.0   | 0.2.1       | 0.2.0   |
| Kotlin Multiplatform | 0.2.0   | 0.2.1       | 0.2.0   |
| Converter            | 0.2.1   |             |         |

- React Native, Flutter and Kotlin Multiplatform bring the Android SDK with them, and React Native and Flutter bring the iOS SDK too. An app adds neither.
- **Kotlin Multiplatform on iOS** is the exception: the app adds the iOS SDK's Swift package in Xcode itself. Add the version in the table.
- The converter here replays the recordings of every SDK here.

## Steps

1. Add the SDK to the app: install it on [Android](/guide/android/install), [iOS](/guide/ios/install), [React Native](/guide/react-native/install), [Flutter](/guide/flutter/install) or [Kotlin Multiplatform](/guide/kmp/install).
2. Start recording: record on [Android](/guide/android/record), [iOS](/guide/ios/record), [React Native](/guide/react-native/record), [Flutter](/guide/flutter/record) or [Kotlin Multiplatform](/guide/kmp/record). For screens built with Views or UIKit, see [Views and XML on Android](/guide/android/views) or [UIKit on iOS](/guide/ios/uikit).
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
