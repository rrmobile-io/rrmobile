---
title: Install on Android
sidebarTitle: Install
description: What the Android SDK needs, how its two artifacts are added with Gradle, and how to use it from a copy of the repo until it is published.
status: accepted
order: 1
---

# Install on Android

::: warning Pending
The Android SDK is not published yet. Its first version, 0.1.0, is to be published to Maven Central. Until then, use it from a copy of the repo: see [From a copy of the repo](#from-a-copy-of-the-repo).
:::

## Requirements

| Requires        | Android 7 (API 24) and later                                                            |
| --------------- | --------------------------------------------------------------------------------------- |
| Jetpack Compose | Tested with Compose 1.10, 1.12 and 1.13. The minimum version is pending                 |
| Android Views   | Recorded by the same SDK in its first version. Not built yet                            |
| Web pages       | Pages inside a `WebView` are recorded with rrweb ([Web views](/features/004-web-views)) |

Until Android Views are built, a View inside a Compose screen is recorded as a placeholder of its size, labelled with what it is, such as `map` or `video`.

## Add the SDK

The SDK comes as two artifacts with one version, released together:

| Artifact   | What it is                                                                                         |
| ---------- | -------------------------------------------------------------------------------------------------- |
| `recorder` | Records the UI and hands its events to the app. It holds the privacy modifiers, such as `rrMask()` |
| `uploader` | Starts the recorder and sends its events to a backend. It brings `recorder` with it                |

Once they are published, an app adds them in its module's `build.gradle.kts`:

```kotlin
dependencies {
    // Pending: 0.1.0 is not published yet.
    implementation("io.rrmobile.android:recorder:0.1.0")
    implementation("io.rrmobile.android:uploader:0.1.0")
}
```

- The artifacts come from Maven Central, which a new Android Studio project already lists among its repositories.
- The recorder's types are imported from `io.rrmobile.android`, and the uploader's from `io.rrmobile.android.uploader`.
- An app that sends its events itself needs only `recorder`. See [Record without the uploader](/guide/android/record#record-without-the-uploader).
- An app shrunk with R8 needs no keep rules of its own: the recorder carries them.
- Recording web pages uses `androidx.webkit`, which the SDK brings with it.

## From a copy of the repo

The SDK can be used from the repo as a Gradle composite build, as the example app in `apps/android` does. In the app's `settings.gradle.kts`, with the path to `sdks/android` in a copy of the repo:

```kotlin
includeBuild("path/to/rrmobile/sdks/android") {
    dependencySubstitution {
        substitute(module("io.rrmobile.android:recorder")).using(project(":recorder"))
        substitute(module("io.rrmobile.android:uploader")).using(project(":uploader"))
    }
}
```

And in the module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation("io.rrmobile.android:recorder")
    implementation("io.rrmobile.android:uploader")
}
```

The version is left out: the copy in the repo takes the place of the published artifacts. The imports are the same as for the published SDK.

Next: [Record on Android](/guide/android/record).
