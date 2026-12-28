---
title: Packages
description: Every package rrmobile releases, by platform, and which of them each one depends on.
status: accepted
aside: false
---

# Packages

This page helps you understand the dependency tree you get when you add rrmobile to your app. Point at your platform in the diagram and follow the arrows from the packages you add: they lead to the other rrmobile packages that yours need.

Everything an app adds from rrmobile is a package: an artifact on Maven Central, a product of the Swift package, or a package on npm or pub.dev. There are fifteen, and all of them are published. Each SDK has a version number of its own, and [Versions](/guide/#versions) says which ones belong together.

<PackageDependencies />

Each box is one package, in the color its platform has in the legend at the top. An arrow points from a package to a package it depends on. The dashed arrow is not a declared dependency: on the web, the Flutter recorder loads the converter in the page.

You use the converter where you replay the recordings, in Node.js or in the browser.

Point at a platform in the legend to see its packages and everything they need: the tree your app gets. Point at a box, or move to it with the Tab key, to see only its own arrows: what it depends on, and what depends on it. A click, or Enter, keeps either one shown; click it again, or anywhere beside it, to let go.

## What each package depends on

| Package                              | Platform                     | Published to      | Depends on                                                                                    |
| ------------------------------------ | ---------------------------- | ----------------- | --------------------------------------------------------------------------------------------- |
| `io.rrmobile.android:record`         | Android                      | Maven Central     | Nothing of rrmobile                                                                           |
| `io.rrmobile.android:record-compose` | Android                      | Maven Central     | `record`                                                                                      |
| `io.rrmobile.android:upload`         | Android                      | Maven Central     | `record`                                                                                      |
| `RRMobileRecord`                     | iOS                          | The Swift package | Nothing of rrmobile                                                                           |
| `RRMobileUpload`                     | iOS                          | The Swift package | `RRMobileRecord`                                                                              |
| `@rrmobile/convert`                  | Converter (Node.js, browser) | npm               | Nothing of rrmobile                                                                           |
| `@rrmobile/react-native-record`      | React Native                 | npm               | Android's `record`, and `RRMobileRecord`                                                      |
| `@rrmobile/react-native-upload`      | React Native                 | npm               | `@rrmobile/react-native-record`, Android's `upload`, and `RRMobileUpload`                     |
| `rrmobile_record`                    | Flutter                      | pub.dev           | Android's `record`, and `RRMobileRecord`. On the web it loads `@rrmobile/convert` in the page |
| `rrmobile_upload`                    | Flutter                      | pub.dev           | `rrmobile_record`, Android's `upload`, and `RRMobileUpload`                                   |
| `io.rrmobile.kmp:record`             | Kotlin Multiplatform         | Maven Central     | Android's `record`, `RRMobileRecord`, and on the web `@rrmobile/convert`                      |
| `io.rrmobile.kmp:record-compose`     | Kotlin Multiplatform         | Maven Central     | `io.rrmobile.kmp:record`, and Android's `record-compose`                                      |
| `io.rrmobile.kmp:upload`             | Kotlin Multiplatform         | Maven Central     | `io.rrmobile.kmp:record`, Android's `upload`, and `RRMobileUpload`                            |
| `io.rrmobile.kmp:record-navigation`  | Kotlin Multiplatform         | Maven Central     | `io.rrmobile.kmp:record`                                                                      |
| `io.rrmobile.kmp:record-coil`        | Kotlin Multiplatform         | Maven Central     | `io.rrmobile.kmp:record-compose`                                                              |

## What the diagram does not show

- **The two BOMs.** `io.rrmobile.android:bom` and `io.rrmobile.kmp:bom` hold no code: they let an app write one version for the artifacts of that SDK. Both are there from version 0.3.0 ([Android](/guide/android/install#one-version-for-all-of-them), [Kotlin Multiplatform](/guide/kmp/install#one-version-for-all-of-them)).
- **The Compose reader under React Native and Flutter.** Their recorders bring Android's `record-compose` only in an app that asks for it, with `rrmobile.compose=true` in `android/gradle.properties` ([React Native](/guide/react-native/components#jetpack-compose), [Flutter](/guide/flutter/install#android)).
- **How Kotlin Multiplatform holds the iOS SDK.** The arrows to `RRMobileRecord` and `RRMobileUpload` are calls: the Kotlin library does not hold the iOS SDK, and the app adds the Swift package itself ([Kotlin Multiplatform](/guide/kmp/install#ios)).
- **The targets with no native SDK.** On the desktop the Kotlin Multiplatform SDK records and sends itself, and so does the Flutter SDK on macOS, Windows and Linux. No package of rrmobile is under them there.
- **Libraries of others.** Compose, Kotlin's coroutines, OkHttp, Ktor, rrweb's packages and the like are left out.

The [guide](/guide/) says how the packages work together, and how to add them to an app.
