---
title: rrmobile
description: Session replay for mobile apps that records UI structure, not pixels.
status: accepted
---

# rrmobile

rrmobile records what users see and do in a mobile app and replays it later, the way [rrweb](https://www.rrweb.io/) does for the web.

## What it is

- **Open-source SDKs** for Android, iOS, Flutter and React Native.
- **Structure, not pixels.** An SDK walks the app's UI tree and records views, text, positions and styles. It never takes screenshots.
- **One format.** Every SDK emits the same wireframe format. A converter turns it into rrweb events, so the rrweb player can replay a mobile session.
- **You own the data.** An SDK hands events to the app through a callback. Uploader plugins send them to a backend.

## Start here

| Page                                             | What it holds                                                                                |
| ------------------------------------------------ | -------------------------------------------------------------------------------------------- |
| [Overview](/guide/)                              | How rrmobile works, which platforms it supports, and where to start                          |
| [Install on Android](/guide/android/install)     | What the Android SDK needs, and how it is added                                              |
| [Record on Android](/guide/android/record)       | Recording, screens, events, privacy, images, web pages                                       |
| [Views and XML on Android](/guide/android/views) | Recording screens built with Views and XML layouts, and marking views in Kotlin, Java or XML |
| [Android API](/guide/android/api)                | Every public call, option and type of the Android SDK, with its signature and default        |
| [Install on iOS](/guide/ios/install)             | What the iOS SDK needs, and how it is added                                                  |
| [Record on iOS](/guide/ios/record)               | Recording, screens, events, privacy, images, web pages                                       |
| [UIKit on iOS](/guide/ios/uikit)                 | Recording UIKit screens, and marking views in Swift or Interface Builder                     |
| [iOS API](/guide/ios/api)                        | Every public call, option and type of the iOS SDK, with its signature and default            |
| [Replay](/guide/replay)                          | Where recordings go, and how they are played                                                 |

The [features](/features/001-vector-drawings) say in detail what a replay shows: vector drawings, controls as they look, drawings made in code, web pages, small one-color pictures, blur, Android Views and UIKit.
