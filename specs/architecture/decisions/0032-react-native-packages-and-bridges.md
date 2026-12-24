---
title: "0032: The React Native SDK's packages, and how it reaches the native SDKs"
description: The React Native SDK is two npm packages, @rrmobile/react-native-recorder and @rrmobile/react-native-uploader, each a Turbo Module over the native SDK, with Fabric components for the markers and a config plugin for Expo; it supports React Native 0.87 and Expo SDK 58 and later.
status: draft
date: 2026-12-20
---

# 0032: The React Native SDK's packages, and how it reaches the native SDKs

The names in point 1 are replaced by [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert): the packages are `@rrmobile/react-native-record` and `@rrmobile/react-native-upload`.

For the React Native SDK, this record answers [open question 6](/open-questions) and replaces point 2 of [decision 0020](/architecture/decisions/0020-name-and-public-site). It builds on [decision 0004](/architecture/decisions/0004-react-native-wraps-native): the SDK wraps the native SDKs and has no capture code of its own.

## Context

React Native draws its screens with Android Views and UIKit views, which the native SDKs record ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)). What the React Native SDK adds is a JavaScript API, markers for React components, and whatever the native SDKs need to read React Native's own views.

From React Native 0.82 the New Architecture is the only one: a native module is a Turbo Module and a native view is a Fabric component. An Expo app can use such a library in a development build. Expo Go holds a fixed set of native modules, so a library of its own cannot run there.

The iOS SDK's API is Swift only ([iOS](/platforms/ios)), and a Turbo Module on iOS is written in Objective-C++. React Native's CocoaPods support can add a Swift package to a pod with `spm_dependency`, by a URL or by a local path.

The native SDKs released as 0.1.0 predate the recording of Android Views and of UIKit, so they record nothing of a React Native screen.

On 2026-12-20 the project owner answered an interview on the SDK.

## Decision

1. The SDK is two npm packages, as the native SDKs are two parts: `@rrmobile/react-native-recorder`, the recorder, and `@rrmobile/react-native-uploader`, the uploader, which depends on the recorder. They live in `sdks/react-native/recorder` and `sdks/react-native/uploader`.
2. Each package is a Turbo Module made with React Native's codegen. The recorder also has four Fabric components, the markers `RRBlock`, `RRIgnore`, `RRMask` and `RRUnmask`: each is a native view that carries its marker for the views inside it. Neither package depends on Expo.
3. On iOS each package has a thin Swift class, visible to Objective-C, between its Turbo Module and the Swift API of the iOS SDK.
4. A pod gets the iOS SDK with `spm_dependency`, from the package `https://github.com/rrmobile-io/rrmobile` at the version the release pins. Neither the XCFrameworks nor a copy of the sources is used.
5. On Android each package depends on `io.rrmobile.android:recorder` or `io.rrmobile.android:uploader` at the version the release pins.
6. While the SDK is built in this repo, both get the native SDK from its sources: Gradle includes `sdks/android` as a build, and the pod gives `spm_dependency` the repo's root as a local path. A change of React Native's that needs a change in a native SDK lands in the same commit. The example apps use the packages by local path.
7. A native SDK release that records Android Views and UIKit, 0.2.0, comes before the React Native SDK's first release, which pins it.
8. The recorder package has an Expo config plugin. It raises the iOS deployment target to 17 and makes the rest of the setup a development build needs. In Expo Go the JavaScript API finds no native module: each call does nothing, and the first one writes one warning.
9. The SDK supports React Native 0.87 and later, the New Architecture only, and Expo SDK 58 and later. It is tested with React Native 0.87, 0.88 and 0.89. This answers [open question 4](/open-questions) for React Native.
10. Events reach JavaScript only when the app asks for them with `emit`. An app that sends its recordings with the uploader passes no `emit`, and no event crosses into JavaScript. The guide steers apps to the uploader.
11. The options that are functions called for each view, `maskTextFn`, `maskInputFn` and `transformImageUrlFn`, and a plugin's `eventProcessor`, are not part of the React Native SDK: they would have to wait for JavaScript on the thread that reads the screen. A record plugin may have an observer. `errorHandler` is called in JavaScript, after the error.
12. React Native's own views are read by the native SDKs, by class name and without depending on React Native, by the rules of [feature spec 010](/feature-specs/010-react-native-views).

## Consequences

- Two packages keep the uploader's networking out of an app that only records, as on Android and iOS. An app that uploads adds one package, and the recorder comes with it.
- A package cannot be used in Expo Go. The guide says so, and the plugin cannot change it.
- The pinned native version is written in three places in each package: its `build.gradle`, its podspec and its `package.json`. A release changes all three, and the repo check could compare them later.
- Swift Package Manager downloads the whole rrmobile repo to build the iOS SDK in an app ([decision 0026](/architecture/decisions/0026-ios-names-and-releases)). For a React Native app it is the same download.
- A React Native app that does not use CocoaPods, with React Native's experimental Swift Package Manager mode, is not covered yet. The package's own `Package.swift` for that mode is left for when the mode is stable.
- React Native views that the native SDKs do not read are recorded by the native rules, as any other view of that class. Teaching the native SDKs a view of React Native's is a change to them, so a release of the React Native SDK can need a release of the native SDKs.
- The four functions left out are listed in [rrweb parity](/api/rrweb-parity). An app that needs one can record with the native SDK in its own native code.
