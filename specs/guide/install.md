---
title: Install
description: How each SDK and the converter are added to a project, what is still pending before the first release, and how to use the Android SDK from source until then.
status: accepted
order: 2
---

# Install

::: warning Pending
Nothing is published yet. The package names, where each package is published and the first version are chosen before the first release, so this page shows them as `<pending>`.
:::

| Part         | Added with            | Status                                      |
| ------------ | --------------------- | ------------------------------------------- |
| Android SDK  | Gradle                | Pending. Can be used from source, see below |
| iOS SDK      | Swift Package Manager | Pending. Can be used from source, see below |
| Flutter SDK  | pub                   | Pending: planned                            |
| React Native | npm                   | Pending: planned                            |
| Converter    | npm                   | Pending. Can be used from source            |

## Android

The SDK comes as two artifacts with one version, released together:

| Artifact   | What it is                                                                                         |
| ---------- | -------------------------------------------------------------------------------------------------- |
| `recorder` | Records the UI and hands its events to the app. It holds the privacy modifiers, such as `rrMask()` |
| `uploader` | Starts the recorder and sends its events to a backend. It brings `recorder` with it                |

Once they are published, an app adds them in its module's `build.gradle.kts`:

```kotlin
dependencies {
    // Pending: the group, the repository and the version are chosen before the first release.
    implementation("<pending>:recorder:<pending>")
    implementation("<pending>:uploader:<pending>")
}
```

- The app needs Android 7 (API 24) or later and Jetpack Compose. The SDK is tested with Compose 1.10, 1.12 and 1.13; the minimum version is pending.
- An app that sends its events itself needs only `recorder`. See [Record without the uploader](/guide/android#record-without-the-uploader).
- An app shrunk with R8 needs no keep rules of its own: the recorder carries them.
- Recording web pages uses `androidx.webkit`, which the SDK brings with it.

### Until it is published

The SDK can be used from the repo as a Gradle composite build, as the example app in `apps/android` does. In the app's `settings.gradle.kts`, with the path to `sdks/android` in a copy of the repo:

```kotlin
includeBuild("path/to/rrmobile/sdks/android") {
    dependencySubstitution {
        substitute(module("com.example.rrmobile:recorder")).using(project(":recorder"))
        substitute(module("com.example.rrmobile:uploader")).using(project(":uploader"))
    }
}
```

And in the module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation("com.example.rrmobile:recorder")
    implementation("com.example.rrmobile:uploader")
}
```

`com.example.rrmobile` is a placeholder. It is also the package to import from, and it changes before the first release.

## iOS

The SDK is one Swift package with two library products and one version, released together:

| Product            | What it is                                                                          |
| ------------------ | ----------------------------------------------------------------------------------- |
| `RRMobile`         | Records the UI and hands its events to the app                                      |
| `RRMobileUploader` | Starts the recorder and sends its events to a backend. It brings `RRMobile` with it |

Once it is published, an app adds the package in Xcode, or in its own `Package.swift`:

```swift
dependencies: [
    // Pending: the address and the version are chosen before the first release.
    .package(url: "<pending>", from: "<pending>"),
]
```

- The app needs iOS 17 or later. The SDK is tested on simulators of iOS 17.5, 18.5 and 26.5, and not on a device yet.
- An app that sends its events itself needs only `RRMobile`.
- The SDK depends on no library that is not Apple's, and each product carries a privacy manifest.

### Until it is published

The SDK can be used from a copy of the repo, as the example app in `apps/ios-swiftui` does. In Xcode, choose File, Add Package Dependencies, Add Local, and pick the repo's root folder, which holds the `Package.swift`. Then add `RRMobile` and `RRMobileUploader` to the app's target.

`RRMobile` and `RRMobileUploader` are working names. They change with the package's name before the first release.

## Flutter

Pending: the Flutter SDK is planned. See [Platforms](/guide/platforms#flutter).

## React Native

Pending: the React Native SDK is planned. See [Platforms](/guide/platforms#react-native).

## Converter

The converter is a TypeScript library with no dependencies, for the browser and Node, planned as one npm package. Its name and its release are pending, with `@rrmobile/converter` as the working name. Until then it is used from source in `sdks/converter`. See [Replay](/guide/replay).
