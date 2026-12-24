---
title: Install on Android
sidebarTitle: Install
description: What the Android SDK needs, how its two artifacts are added from Maven Central with Gradle, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on Android

The Android SDK is published to Maven Central: its first version is 0.1.0.

This guide uses the names of 0.2.0, the next version, which is not released yet. In 0.1.0 the artifacts are `recorder` and `uploader`, the uploader's types are `RRMobileUploader` and `UploaderOptions`, and its package is `io.rrmobile.android.uploader`.

## Requirements

| Requires        | Android 7 (API 24) and later                                                                  |
| --------------- | --------------------------------------------------------------------------------------------- |
| Jetpack Compose | Tested with Compose 1.10, 1.12 and 1.13. The minimum version is pending                       |
| Android Views   | Recorded by the same SDK from the version after 0.1.0 ([Views and XML](/guide/android/views)) |
| Web pages       | Pages inside a `WebView` are recorded with rrweb ([Web views](/features/004-web-views))       |

In 0.1.0, a View inside a Compose screen is recorded as a placeholder of its size, labelled with what it is, such as `map` or `video`. From the next version, Views are recorded as they are, and a screen that mixes Views and Compose is one screen.

The SDK brings no Compose, AppCompat or Material Components into an app: an app built with Views alone gets none of them.

## Add the SDK

The SDK comes as two artifacts with one version, released together:

| Artifact | What it is                                                                                         |
| -------- | -------------------------------------------------------------------------------------------------- |
| `record` | Records the UI and hands its events to the app. It holds the privacy modifiers, such as `rrMask()` |
| `upload` | Starts the recorder and sends its events to a backend. It brings `record` with it                  |

An app adds them in its module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation("io.rrmobile.android:record:0.2.0")
    implementation("io.rrmobile.android:upload:0.2.0")
}
```

- The artifacts come from Maven Central, which a new Android Studio project already lists among its repositories.
- The recorder's types are imported from `io.rrmobile.android`, and the uploader's from `io.rrmobile.android.upload`.
- An app that sends its events itself needs only `record`. See [Record without the uploader](/guide/android/record#record-without-the-uploader).
- An app shrunk with R8 needs no keep rules of its own: the recorder carries them.
- Recording web pages uses `androidx.webkit`, which the SDK brings with it.

## From a copy of the repo

The SDK can be used from the repo as a Gradle composite build, as the example app in `apps/android` does, for example to try a change before it is released. In the app's `settings.gradle.kts`, with the path to `sdks/android` in a copy of the repo:

```kotlin
includeBuild("path/to/rrmobile/sdks/android") {
    dependencySubstitution {
        substitute(module("io.rrmobile.android:record")).using(project(":record"))
        substitute(module("io.rrmobile.android:upload")).using(project(":upload"))
    }
}
```

And in the module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation("io.rrmobile.android:record")
    implementation("io.rrmobile.android:upload")
}
```

The version is left out: the copy in the repo takes the place of the published artifacts. The imports are the same as for the published SDK.

Next: [Record on Android](/guide/android/record).
