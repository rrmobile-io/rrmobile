# flutter

A Flutter example app, for testing `sdks/flutter`. Like [`android`](../android/README.md), [`ios`](../ios/README.md) and [`react-native`](../react-native/README.md), it has two parts: a realistic shop flow and a catalog of every element, with the same screens, sections and element IDs wherever Flutter has an element with the same job.

It is one app for all six platforms Flutter runs on: Android, iOS, the web, macOS, Windows and Linux. The shop and the catalog are each built twice, with Material and with Cupertino, and the home screen picks one.

**Status:** the app is built: the catalog's 16 sections and the shop's 11 screens, each with Material and with Cupertino, and the native views and the native screen of the app's own on Android, iOS, macOS and the web. The app records itself with the Flutter SDK, from `sdks/flutter` by local path, and sends each recording to the [collector service](../collector-service/README.md). On Android and iOS the app's native code starts the recording and the native SDK owns it, so the native screen and the native views inside Flutter are recorded there, and the catalog's web views are inside `RRWebView` and load their page when it says it is ready, so the page is recorded from its start. On the other platforms the recording is made in Dart, and all three are placeholders or left out. The maps of Google need a key the app does not have, so those rows say so.

- Spec: [`specs/platforms/flutter.md`](../../specs/platforms/flutter.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## Stack

| Part                   | Version                                                     |
| ---------------------- | ----------------------------------------------------------- |
| Flutter                | 3.50.4, pinned in `.fvmrc`                                  |
| Dart                   | 3.14                                                        |
| Material and Cupertino | The packages `material_ui` and `cupertino_ui`               |
| Navigation             | `go_router`                                                 |
| Application ID         | `io.rrmobile.demo.flutter` on Android, iOS, macOS and Linux |
| Dart package           | `rrmobile_demo`                                             |

The app ID differs from the other example apps', so all of them can be installed on one device.

From Flutter 3.47, Material and Cupertino are packages: `package:flutter/material.dart` and `package:flutter/cupertino.dart` are deprecated copies inside Flutter. The app uses the packages, as a new Flutter app does.

## Two widget sets

The home screen switches between Material and Cupertino. The app's root is then a `MaterialApp` or a `CupertinoApp`, never both: under the Cupertino root there is no Material widget on any screen, so the SDK meets Cupertino as an app made only with it would show it.

A catalog row is a function that is given the set and returns the row's sample. A row made only of Flutter's base widgets is the same code in both catalogs; a row with a Material and a Cupertino form builds one or the other; a row that one set has no widget for is left out of that set's catalog. The row frame, in `lib/catalog/row.dart`, is made of base widgets only.

## Open and run

Flutter is installed with [FVM](https://fvm.app), which reads the version from `.fvmrc`. Run every command from this folder.

```bash
fvm install
```

```bash
fvm flutter pub get
```

Then run the app on a device, a simulator, the desktop or a browser:

```bash
fvm flutter run -d <device>
```

`fvm flutter devices` lists what is connected. `-d macos`, `-d windows` and `-d linux` run the desktop app on the machine it is built on, and `-d chrome` runs the web app.

- **Android** needs the Android SDK and a JDK: `fvm flutter config --android-sdk <path> --jdk-dir <path>`.
- **iOS and macOS** need Xcode.
- **Windows** needs Visual Studio with the desktop C++ workload, and **Linux** needs GTK 3 and the usual build tools. Flutter's own install guide lists them.

### Checks

```bash
fvm flutter analyze
```

```bash
fvm flutter test
```

## Recording

The app starts a recording when it starts, through `rrmobile_upload`, and sends it to the collector service at `http://localhost:4100`: `pnpm --filter collector-service dev` from the repo root starts that. The iOS simulator, a desktop build and the web reach it as it is; an Android emulator reaches it through `adb reverse tcp:4100 tcp:4100`. The SDK section of the catalog and the settings screen show the server and the recording's ID.

On the web rrweb makes the recording, and the SDK loads rrweb and the converter from their default addresses. Where one cannot be loaded, the SDK makes the recording in Dart, as on desktop, and says so in the browser's console.

On Android and iOS the app's native code starts the recording, before any Dart code runs, and Dart joins it with `RRMobile.attach()`:

| Platform | Where the recording starts                                        |
| -------- | ----------------------------------------------------------------- |
| Android  | `DemoApplication.kt`, which calls `DemoRecording.kt`              |
| iOS      | `AppDelegate.swift`, which calls `ios/Runner/DemoRecording.swift` |
| Dart     | `lib/sdk/recording.dart` attaches, and starts it everywhere else  |

That recording's meta event says `platform: android` or `ios`. The start, pause, resume and stop buttons of the SDK section go to the native code over a channel of the app's own, `io.rrmobile.demo/recording`. The native SDK makes the events on both platforms, so the app shows no count of them. The native SDKs are built from this repo with the app: `android/settings.gradle.kts` includes the build of `sdks/android`, and the Xcode project has the Swift package at the repo's root.

To start the recording in Dart on Android and iOS too, as an app with no native code of its own does, build with `--dart-define=RECORDING_START=dart`. The native SDK still records, and the meta event says `platform: flutter`.

To send recordings somewhere else, give the address when you build or run, without a trailing `/`. The app adds `/recordings/{recordingId}/events/ws` to it:

```sh
fvm flutter run --dart-define=COLLECTOR_URL=https://collector.example.com
```

A release build sends to HTTPS addresses only, so it records nothing until it is built with such an address. On iOS that holds for every build that is not a debug build, a profile build too. On Android and iOS the native code reads the same address: Gradle puts it in `BuildConfig.COLLECTOR_URL`, and `Info.plist` keeps Flutter's defines as `DartDefines`.

`lib/sdk/recording.dart` and `lib/sdk/markers.dart` are the only Dart files that talk to the SDK, and `DemoRecording.kt` and `DemoRecording.swift` the only native ones. The app's tests keep the SDK out, with `test/flutter_test_config.dart`, so that no test opens a connection.

### Demo mode

The live demo of www.rrmobile.io runs this app on a phone in the browser, and its web build in a frame of the page. The website passes the app a one-time token, `rrmobileDemo`:

| Platform | Where the token is                                   | Who reads it                                            |
| -------- | ---------------------------------------------------- | ------------------------------------------------------- |
| Android  | A string extra of the launch intent                  | `MainActivity`, which hands it to Dart over the channel |
| iOS      | A user default                                       | `DemoRecording.swift`, the same way                     |
| Web      | The fragment of the address, `#rrmobileDemo=<token>` | Dart, before the app's routes read the address          |

`lib/sdk/demo_mode.dart` then does what the other example apps do:

1. A token is 32 lowercase hex characters. Any other value is ignored, and without one the app is unchanged.
2. With a token, the app opens the shop, Material's on Android and on the web and Cupertino's on iOS, and puts the token in the recording's metadata as `demo`, through the uploader's `addMeta`. The website finds the visitor's own replay by it. On Android and iOS the recording is already running when the token is read, and the uploader hands the token to the native one.
3. After 30 seconds on a phone, and 2 minutes on the web, where no phone is rented for the visitor, the app stops recording and says "Time's up. Your replay is on www.rrmobile.io." The website's config holds the same two lengths, so a change to one changes both.

The desktop apps have no demo mode. To try it without the website, start the app with a token of your own:

```bash
adb shell am start -n io.rrmobile.demo.flutter/.MainActivity --es rrmobileDemo 0123456789abcdef0123456789abcdef
```

```bash
xcrun simctl launch booted io.rrmobile.demo.flutter -rrmobileDemo 0123456789abcdef0123456789abcdef
```

On the web, open the app with the token after a `#`, such as `http://localhost:8080/#rrmobileDemo=0123456789abcdef0123456789abcdef`.

## Links that open a screen

So that a check does not have to tap its way there, a path opens a screen directly. Its first part is the widget set:

| Path                           | Screen                                         |
| ------------------------------ | ---------------------------------------------- |
| `/material`, `/cupertino`      | Home                                           |
| `/material/catalog`            | The catalog's index                            |
| `/material/catalog/TXT`        | A section                                      |
| `/material/catalog/TXT/TXT-04` | A section, with that row scrolled to the top   |
| `/material/demo/<ID>`          | A row's own screen, such as `demo/SCR-01-list` |
| `/cupertino/shop`              | The shop                                       |
| `/material/settings`           | The settings                                   |

On Android, iOS and macOS a link carries the path. The app answers to two schemes: `rrmobiledemo`, which the other example apps share, and `rrmobiledemo-flutter`, which only this app has. Where another example app is installed too, the system picks which one a shared link opens, so use the app's own:

```bash
adb shell am start -a android.intent.action.VIEW -d rrmobiledemo-flutter://material/catalog/TXT
```

```bash
xcrun simctl openurl booted rrmobiledemo-flutter://cupertino/catalog/TXT
```

On the web the path is the URL's path. On desktop it is an argument: `--route=/material/catalog/TXT`.

## Layout

```
lib/
  main.dart, app.dart     the entry point and the root, Material or Cupertino
  catalog/                the row frame, the index, the section screen
  catalog/sections/       one file per section, with a folder of its rows; index.dart lists them
  data/                   the network pictures, by slot, the same as the other apps'
  home/  settings/
  shop/                   the shop: data, state, routes, shared parts, one folder per screen
  navigation/             the routes and the screen names
  sdk/                    the only files that talk to the SDK, and the demo mode
  shell/                  the page frame and the few controls the app's own screens need
  theme/                  the palette, the same as the other apps', and the themes made from it
android/  ios/  macos/     each holds the app's own native views and native screen, beside Flutter's runner
shaders/                  the two fragment shaders of the row GFX-52
assets/
  catalog/<code>/         what a section's rows show: pictures, a video, pages, an animation
  shop/                   the same, for the shop
  fonts/                  the font the text rows load
test/
  support/                the checks every section must pass, in both sets
  sections/               one test file per section
  shop/                   one test file per screen of the shop, and its state, routes and parts
```

## Native code of the app's own

A few catalog rows show what Flutter does not draw: a native view inside a Flutter screen (PLC-01, PLC-02, PLC-F01, SDK-F03) and a native screen in front of Flutter (NAV-21). Their native side is ordinary app code, with no SDK logic:

| Platform | Files                                                             | What it holds                                                                     |
| -------- | ----------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| Android  | `NativeViews.kt` and `NativeScreens.kt`, beside `MainActivity.kt` | A text view, a view that draws circles, a Compose screen in a view, an activity   |
| iOS      | `ios/Runner/NativeViews.swift`                                    | A label, a view that draws circles, a SwiftUI screen in a view, a full screen one |
| macOS    | `macos/Runner/NativeViews.swift`                                  | A label, a view that draws circles, a SwiftUI sheet                               |
| Web      | `lib/catalog/sections/plc/native_web.dart`                        | A `<div>` and a `<canvas>`                                                        |

Windows and Linux have no native view in a Flutter screen, so those rows show a note there.

## What is copied in

- `assets/fonts/RobotoCondensed-*.ttf` is Roboto Condensed, from the fonts Flutter itself ships, under the Apache License 2.0. Its license is beside it.
- The pictures, the video, the animation file and the pages in `assets/catalog/` and `assets/shop/` are the other example apps' own, made for this repo.

## Notes on the build

- `android/settings.gradle.kts` and the Gradle wrapper use the Android Gradle plugin and the Gradle version of `sdks/android`, because the two are one build.
- `android/gradle.properties` sets `android.r8.proguardAndroidTxt.disallowed=false`, because the Android part of `flutter_inappwebview` still names a ProGuard file the Android Gradle plugin now refuses. Take the line out when that package no longer needs it.
- `android/app/build.gradle.kts` adds Jetpack Compose, for the Compose view and the native screen, and compiles against the Android SDK Compose needs, which is newer than Flutter's default. The main activity is a `FlutterFragmentActivity`, because a Compose view needs an activity that owns a lifecycle.
- `android/app/build.gradle.kts` also depends on the Android recorder and uploader, which `DemoRecording.kt` starts, and reads Flutter's `dart-defines` for the collector's address. `AndroidManifest.xml` names `DemoApplication` as the application class.
- `android/app/src/main/res/xml/network_security_config.xml` lets the app reach the collector service on this machine over plain HTTP, as `localhost` through `adb reverse` or at the emulator's address for it, as the Android example app's does. Everything else stays HTTPS.
- The iOS project builds for iOS 17 and later, as the iOS SDK does, and has the Swift package at the repo's root as a local package, for `DemoRecording.swift`. `Info.plist` lets the app reach servers on the local network over HTTP, as the iOS example app's does, for the collector service on this machine.
- The iOS project names no signing team. A simulator needs none; to run on a device, pick your team in Xcode and keep that change out of a commit.
