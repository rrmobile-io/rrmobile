---
title: Install on Flutter
sidebarTitle: Install
description: What the Flutter SDK needs, how its packages are added from pub.dev, what to set in the Android and iOS projects, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on Flutter

The Flutter SDK is two packages on pub.dev. The changelogs of [`rrmobile_record`](https://pub.dev/packages/rrmobile_record/changelog) and [`rrmobile_upload`](https://pub.dev/packages/rrmobile_upload/changelog) say what each version changes.

A coding assistant can add it for you, with [this prompt](/guide/assistant).

## Requirements

| Requires       | Flutter 3.44 and later. Tested with Flutter 3.50                                                    |
| -------------- | --------------------------------------------------------------------------------------------------- |
| Android        | Android 7 (API 24) and later. The app compiles against [Android 37.1](#android)                     |
| iOS            | [iOS 17 and later](#ios)                                                                            |
| macOS          | The app may [use the network](#macos)                                                               |
| Windows, Linux | Nothing more                                                                                        |
| The web        | A browser. Tested in Chromium ([Flutter on the web](/guide/flutter/web))                            |
| Widgets        | Material, Cupertino and widgets of the app's own ([Flutter screens](/features/011-flutter-screens)) |
| Web pages      | Pages inside a web view are recorded on Android and iOS ([Web views](/guide/flutter/web-views))     |

Flutter draws its screens itself, so the SDK reads them in Dart, the same way on every platform. On Android and iOS it works with the Android and iOS SDKs, which record what Flutter does not draw, such as a map or a native screen ([Android and iOS](/guide/flutter/native)).

## Add the packages

The SDK comes as two packages with one version, released together:

| Package           | What it is                                                                                 |
| ----------------- | ------------------------------------------------------------------------------------------ |
| `rrmobile_record` | Records the UI and hands its events to the app. It holds the markers, such as `RRMask`     |
| `rrmobile_upload` | Starts the recorder and sends its events to a backend. It brings `rrmobile_record` with it |

```sh
flutter pub add rrmobile_record rrmobile_upload
```

Or in `pubspec.yaml`:

```yaml
dependencies:
  rrmobile_record: ^0.2.0
  rrmobile_upload: ^0.2.0
```

- Use one version for both.
- Add both when the app uses the uploader: naming screens and the markers are calls of `rrmobile_record`.
- An app that sends its events itself leaves `rrmobile_upload` out. See [Record without the uploader](/guide/flutter/record#record-without-the-uploader).
- In Dart the packages depend on Flutter and on nothing else.
- On Android and iOS they bring the Android and iOS SDKs with them. The app adds neither.

### Android

The app compiles against Android 37.1. In `android/app/build.gradle.kts`, replace `compileSdk = flutter.compileSdkVersion` with:

```kotlin
compileSdk {
    version = release(37) {
        minorApiLevel = 1
    }
}
```

With an older one a release build stops, and says that a library requires the app "to compile against version 37.1 or later".

An app whose own Android code has screens built with Jetpack Compose adds one line to `android/gradle.properties`:

```properties
rrmobile.compose=true
```

Without it such a screen is a box labelled `compose` in the replay. An app with no Compose leaves the line out, and gets no Compose from the SDK.

### iOS

- Set the deployment target of the Runner project to iOS 17.0 in Xcode, or `IPHONEOS_DEPLOYMENT_TARGET` in `ios/Runner.xcodeproj/project.pbxproj`, for each configuration.
- The packages are Swift packages, with no podspec, so the app needs Flutter's support for Swift Package Manager.

### macOS

The uploader sends to a network, which a new Flutter app on macOS may not do. Add this to `macos/Runner/DebugProfile.entitlements` and to `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

### Windows, Linux and the web

These need no setup. On the web the SDK loads two scripts from public CDNs unless the app says otherwise: see [Where the scripts come from](/guide/flutter/web#where-the-scripts-come-from).

## From a copy of the repo

The SDK can be used from the repo by path, as the example app in `apps/flutter` does, for example to try a change before it is released. In `pubspec.yaml`, with the path to `sdks/flutter` in a copy of the repo:

```yaml
dependencies:
  rrmobile_record:
    path: path/to/rrmobile/sdks/flutter/rrmobile_record
  rrmobile_upload:
    path: path/to/rrmobile/sdks/flutter/rrmobile_upload

dependency_overrides:
  rrmobile_record:
    path: path/to/rrmobile/sdks/flutter/rrmobile_record
```

The override is there because the uploader names the recorder by its version on pub.dev.

On iOS the packages then use the iOS SDK of the same copy. On Android they use the Android SDK from Maven Central, unless the app takes that from the copy too: [Install on Android](/guide/android/install#from-a-copy-of-the-repo) shows the lines for `settings.gradle.kts`.

Next: [Record on Flutter](/guide/flutter/record).
