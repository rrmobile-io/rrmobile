---
title: Install on Android
sidebarTitle: Install
description: What the Android SDK needs, how its artifacts are added from Maven Central with Gradle, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on Android

The Android SDK is on Maven Central. The [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/android/CHANGELOG.md) says what each version changes, and what to rename in an app that comes from 0.1.0.

A coding assistant can add it for you, with [this prompt](/guide/assistant).

## Requirements

| Requires        | Android 7 (API 24) and later. The app compiles against [Android 37.1](#compile-against-android-37-1)       |
| --------------- | ---------------------------------------------------------------------------------------------------------- |
| Jetpack Compose | Compose 1.10 and later. Tested with Compose 1.10, 1.12 and 1.13                                            |
| Android Views   | XML layouts, views made in code, AppCompat and Material Components ([Views and XML](/guide/android/views)) |
| Web pages       | Pages inside a `WebView` are recorded with rrweb ([Web views](/features/004-web-views))                    |

Views and Compose are recorded by the same SDK, and a screen that mixes the two is one screen.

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
    implementation("io.rrmobile.android:record:0.2.1")
    implementation("io.rrmobile.android:record-compose:0.2.1") // for an app with Compose screens
    implementation("io.rrmobile.android:upload:0.2.1")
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

### Compile against Android 37.1

The SDK needs an app that compiles against Android 37.1. This changes neither `minSdk` nor `targetSdk`. In the module's `build.gradle.kts`, replace the `compileSdk` line with:

```kotlin
compileSdk {
    version = release(37) {
        minorApiLevel = 1
    }
}
```

With an older one the build stops, and says that a library requires the app "to compile against version 37.1 or later".

### One version for all of them

The next version of the SDK comes with a BOM, `io.rrmobile.android:bom`. An app names the version there, and leaves it out of the other lines:

```kotlin
dependencies {
    implementation(platform("io.rrmobile.android:bom:<version>"))
    implementation("io.rrmobile.android:record")
    implementation("io.rrmobile.android:record-compose") // for an app with Compose screens
    implementation("io.rrmobile.android:upload")
}
```

The BOM only says which version each artifact has. It adds nothing to the app, and an app can go on without it.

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
