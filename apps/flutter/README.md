# flutter

A Flutter example app, for testing `sdks/flutter`. Like [`android`](../android/README.md), [`ios`](../ios/README.md) and [`react-native`](../react-native/README.md), it has two parts: a realistic shop flow and a catalog of every element, with the same screens, sections and element IDs wherever Flutter has an element with the same job.

It is one app for all six platforms Flutter runs on: Android, iOS, the web, macOS, Windows and Linux. The shop and the catalog are each built twice, with Material and with Cupertino, and the home screen picks one.

**Status:** the frame is built: both roots, the home screen, the catalog's index, the settings and the links that open a screen. The catalog's sections and the shop are not built yet. The Flutter SDK does not exist yet, so the app records nothing.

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

On Android and iOS the scheme `rrmobiledemo` carries the path:

```bash
adb shell am start -a android.intent.action.VIEW -d rrmobiledemo://material/catalog/TXT
```

```bash
xcrun simctl openurl booted rrmobiledemo://cupertino/catalog/TXT
```

On the web the path is the URL's path. On desktop it is an argument: `--route=/material/catalog/TXT`.

## Layout

```
lib/
  main.dart, app.dart     the entry point and the root, Material or Cupertino
  catalog/                the row frame, the index, the section screen
  catalog/sections/       one file per section, with a folder of its rows; index.dart lists them
  data/                   the network pictures, by slot, the same as the other apps'
  home/  settings/  shop/
  navigation/             the routes and the screen names
  sdk/                    the only files that talk to the SDK
  shell/                  the page frame and the few controls the app's own screens need
  theme/                  the palette, the same as the other apps', and the themes made from it
assets/
  catalog/<code>/         what a section's rows show: pictures, a video, pages, an animation
  shop/                   the same, for the shop
  fonts/                  the font the text rows load
test/
  support/                the checks every section must pass, in both sets
  sections/               one test file per section
```

## What is copied in

- `assets/fonts/RobotoCondensed-*.ttf` is Roboto Condensed, from the fonts Flutter itself ships, under the Apache License 2.0. Its license is beside it.
- The pictures, the video, the animation file and the pages in `assets/catalog/` and `assets/shop/` are the other example apps' own, made for this repo.

## Notes on the build

- `android/gradle.properties` sets `android.r8.proguardAndroidTxt.disallowed=false`, because the Android part of `flutter_inappwebview` still names a ProGuard file the Android Gradle plugin now refuses. Take the line out when that package no longer needs it.
- The iOS project names no signing team. A simulator needs none; to run on a device, pick your team in Xcode and keep that change out of a commit.
