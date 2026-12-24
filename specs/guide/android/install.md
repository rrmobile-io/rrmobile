---
title: Install on Android
sidebarTitle: Install
description: What the Android SDK needs, how its artifacts are added from Maven Central with Gradle, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on Android

The Android SDK is published to Maven Central: its first version is 0.1.0.

This guide uses the names of 0.2.0, the next version, which is not released yet. In 0.1.0 the artifacts are `recorder` and `uploader`, the uploader's types are `RRMobileUploader` and `UploaderOptions`, and its package is `io.rrmobile.android.uploader`. In 0.1.0 there is no `record-compose` either: what it holds is inside `recorder`, in the package `io.rrmobile.android`.

## Requirements

| Requires        | Android 7 (API 24) and later                                                                  |
| --------------- | --------------------------------------------------------------------------------------------- |
| Jetpack Compose | Compose 1.10 and later, from 0.2.0. Tested with Compose 1.10, 1.12 and 1.13                   |
| Android Views   | Recorded by the same SDK from the version after 0.1.0 ([Views and XML](/guide/android/views)) |
| Web pages       | Pages inside a `WebView` are recorded with rrweb ([Web views](/features/004-web-views))       |

In 0.1.0, a View inside a Compose screen is recorded as a placeholder of its size, labelled with what it is, such as `map` or `video`. From the next version, Views are recorded as they are, and a screen that mixes Views and Compose is one screen.

The recorder and the uploader bring no Compose, AppCompat or Material Components into an app: an app built with Views alone gets none of them. Compose comes only with the artifact for Compose screens, `record-compose`.

## Add the SDK

The SDK comes as three artifacts with one version, released together:

| Artifact         | What it is                                                                                                                                             |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `record`         | Records the UI and hands its events to the app. It records Android Views, and holds their privacy markers, such as `View.rrMask()`                     |
| `record-compose` | Reads Compose screens for the recorder. It holds the privacy modifiers, such as `Modifier.rrMask()`, and `RecordedWebView`. It brings `record` with it |
| `upload`         | Starts the recorder and sends its events to a backend. It brings `record` with it                                                                      |

An app adds them in its module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation("io.rrmobile.android:record:0.2.0")
    implementation("io.rrmobile.android:record-compose:0.2.0") // for an app with Compose screens
    implementation("io.rrmobile.android:upload:0.2.0")
}
```

- The artifacts come from Maven Central, which a new Android Studio project already lists among its repositories.
- An app with Compose screens adds `record-compose`. It depends on Compose UI 1.10, so an app on an older Compose is moved up to 1.10, and an app on a newer one keeps its own.
- An app built with Views alone leaves `record-compose` out.
- Without `record-compose`, a Compose screen is a box labelled `compose` in the replay, and the recorder writes one warning to the log that names the artifact.
- Use one version for all three. The recorder does not use a `record-compose` of another version, and says so in the log.
- The recorder's types are imported from `io.rrmobile.android`, the Compose modifiers and `RecordedWebView` from `io.rrmobile.android.compose`, and the uploader's types from `io.rrmobile.android.upload`.
- An app that sends its events itself leaves `upload` out. See [Record without the uploader](/guide/android/record#record-without-the-uploader).
- An app shrunk with R8 needs no keep rules of its own: the artifacts carry them.
- Recording web pages uses `androidx.webkit`, which the SDK brings with it.

## From a copy of the repo

The SDK can be used from the repo as a Gradle composite build, as the example app in `apps/android` does, for example to try a change before it is released. In the app's `settings.gradle.kts`, with the path to `sdks/android` in a copy of the repo:

```kotlin
includeBuild("path/to/rrmobile/sdks/android") {
    dependencySubstitution {
        substitute(module("io.rrmobile.android:record")).using(project(":record"))
        substitute(module("io.rrmobile.android:record-compose")).using(project(":record-compose"))
        substitute(module("io.rrmobile.android:upload")).using(project(":upload"))
    }
}
```

And in the module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation("io.rrmobile.android:record")
    implementation("io.rrmobile.android:record-compose")
    implementation("io.rrmobile.android:upload")
}
```

The version is left out: the copy in the repo takes the place of the published artifacts. The imports are the same as for the published SDK.

Next: [Record on Android](/guide/android/record).
