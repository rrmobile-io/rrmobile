---
title: rrmobile
description: Session replay for mobile apps that records UI structure, not pixels.
status: accepted
---

# rrmobile

rrmobile records a mobile app's screens and interactions as UI structure and replays them later, the way [rrweb](https://www.rrweb.io/) does for the web.

## What it is

- **Open-source SDKs** for Android, iOS, React Native, Flutter and Kotlin Multiplatform.
- **Structure, not pixels.** An SDK walks the app's UI tree and records views, text, positions and styles. It never takes screenshots.
- **One format.** Every SDK emits the same wireframe format. A converter turns it into rrweb events, so the rrweb player can replay a mobile session.
- **You own the data.** An SDK hands events to the app through a callback. Uploader plugins send them to a backend.

## Start here

| Page                                                                       | What it holds                                                                                         |
| -------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| [Overview](/guide/)                                                        | How rrmobile works, which platforms it supports, and where to start                                   |
| [Install on Android](/guide/android/install)                               | What the Android SDK needs, and how it is added                                                       |
| [Record on Android](/guide/android/record)                                 | Recording, screens, events, privacy, images, web pages                                                |
| [Views and XML on Android](/guide/android/views)                           | Recording screens built with Views and XML layouts, and marking views in Kotlin, Java or XML          |
| [Android API](/guide/android/api)                                          | Every public call, option and type of the Android SDK, with its signature and default                 |
| [Install on iOS](/guide/ios/install)                                       | What the iOS SDK needs, and how it is added                                                           |
| [Record on iOS](/guide/ios/record)                                         | Recording, screens, events, privacy, images, web pages                                                |
| [UIKit on iOS](/guide/ios/uikit)                                           | Recording UIKit screens, and marking views in Swift or Interface Builder                              |
| [iOS API](/guide/ios/api)                                                  | Every public call, option and type of the iOS SDK, with its signature and default                     |
| [Install on React Native](/guide/react-native/install)                     | What the React Native SDK needs, and how it is added to a bare or an Expo app                         |
| [Record on React Native](/guide/react-native/record)                       | Recording, screens, events, privacy, images, web pages                                                |
| [Components and libraries on React Native](/guide/react-native/components) | What a replay shows of components, image libraries and native screens                                 |
| [React Native API](/guide/react-native/api)                                | Every public call, option, component and type of the React Native SDK, with its signature and default |
| [Install on Flutter](/guide/flutter/install)                               | What the Flutter SDK needs, and how it is added                                                       |
| [Record on Flutter](/guide/flutter/record)                                 | Recording, screens, events, privacy, images, web pages                                                |
| [Flutter on Android and iOS](/guide/flutter/native)                        | Native views and screens in a Flutter app, and Flutter screens in a native app                        |
| [Flutter on the web](/guide/flutter/web)                                   | Recording a Flutter app on the web with rrweb                                                         |
| [Flutter API](/guide/flutter/api)                                          | Every public call, option and type of the Flutter SDK, with its signature and default                 |
| [Install on Kotlin Multiplatform](/guide/kmp/install)                      | What the Kotlin Multiplatform SDK needs, and how it is added                                          |
| [Record on Kotlin Multiplatform](/guide/kmp/record)                        | Recording on each target, screens, events, privacy, images, web pages                                 |
| [Kotlin Multiplatform on Android and iOS](/guide/kmp/native)               | Compose and native screens in one recording, and apps that share only logic                           |
| [Kotlin Multiplatform on the web](/guide/kmp/web)                          | Recording a Compose Multiplatform app on the web with rrweb                                           |
| [Kotlin Multiplatform API](/guide/kmp/api)                                 | Every public call, option and type of the Kotlin Multiplatform SDK, with its signature and default    |
| [Replay](/guide/replay)                                                    | Where recordings go, and how they are played                                                          |

The [features](/features/001-vector-drawings) say in detail what a replay shows: vector drawings, controls as they look, drawings made in code, web pages, small one-color pictures, blur, Android Views and UIKit.
