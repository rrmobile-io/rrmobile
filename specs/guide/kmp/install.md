---
title: Install on Kotlin Multiplatform
sidebarTitle: Install
description: What the Kotlin Multiplatform SDK needs, how its artifacts are added from Maven Central, what each target needs besides, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on Kotlin Multiplatform

The Kotlin Multiplatform SDK is on Maven Central. The [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/kmp/CHANGELOG.md) says what each version changes.

A coding assistant can add it for you, with [this prompt](/guide/assistant).

## Requirements

| Requires              | Kotlin 2.4.21 and later for an app with an iOS or a web target                                    |
| --------------------- | ------------------------------------------------------------------------------------------------- |
| Compose Multiplatform | 1.13 and later, for an app that shares its UI. An app on an older one is moved up by Gradle       |
| Android               | Android 7 (API 24) and later. The app compiles against [Android 37.1](#android)                   |
| iOS                   | iOS 17 and later, on `iosArm64` and `iosSimulatorArm64`, with the [Swift package](#ios)           |
| Desktop               | The JVM                                                                                           |
| The web               | Wasm, the target `wasmJs`. Tested in Chromium ([Kotlin Multiplatform on the web](/guide/kmp/web)) |
| Web pages             | Pages inside a web view are recorded on Android and iOS ([Web views](/guide/kmp/web-views))       |

- There is no version for Kotlin/JS or for a simulator on an Intel Mac.
- With a newer Compose that the SDK cannot read in full, a recording has the boxes of a screen and no text, and `errorHandler` is told once.

An app that shares only logic, under a native UI, uses the SDK too: see [An app that shares only logic](/guide/kmp/native#an-app-that-shares-only-logic).

## Add the SDK

The SDK comes as artifacts with one version, released together:

| Artifact            | What it is                                                                                                                                                       |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `record`            | Records the UI and hands its events to the app. It needs no Compose                                                                                              |
| `record-compose`    | Reads Compose screens for the recorder. It holds `RRMobileRoot`, the privacy modifiers, such as `Modifier.rrMask()`, and `RRWebView`. It brings `record` with it |
| `upload`            | Starts the recorder and sends its events to a backend. It brings `record` with it                                                                                |
| `record-navigation` | Optional. [Names screens](/guide/kmp/record#name-screens) from Navigation Compose 2.10                                                                           |
| `record-coil`       | Optional. Reads the [addresses of images](/guide/kmp/record#images) that Coil 3.6 or later loads                                                                 |

Add them to the shared module's `build.gradle.kts`:

```kotlin
kotlin {
    sourceSets {
        commonMain.dependencies {
            implementation("io.rrmobile.kmp:record-compose:0.2.0")
            implementation("io.rrmobile.kmp:upload:0.2.0")
            implementation("io.rrmobile.kmp:record-navigation:0.2.0") // optional
            implementation("io.rrmobile.kmp:record-coil:0.2.0") // optional
        }
    }
}
```

- The artifacts come from Maven Central: list `mavenCentral()` among the project's repositories.
- A module that starts the recording, such as the Android app or the desktop app, needs `upload` too when it is not the shared module.
- An app that shares only logic adds `io.rrmobile.kmp:record` in place of `record-compose`, and gets no Compose from the SDK.
- An app that sends its events itself leaves `upload` out. See [Record without the uploader](/guide/kmp/record#record-without-the-uploader).
- Use one version for all of them.
- The recorder's types are imported from `io.rrmobile.kmp`, and the others from `io.rrmobile.kmp.compose`, `io.rrmobile.kmp.upload`, `io.rrmobile.kmp.navigation` and `io.rrmobile.kmp.coil`.

### One version for all of them

The next version of the SDK comes with a BOM, `io.rrmobile.kmp:bom`. An app names the version there, and leaves it out of the other lines:

```kotlin
commonMain.dependencies {
    implementation(project.dependencies.platform("io.rrmobile.kmp:bom:<version>"))
    implementation("io.rrmobile.kmp:record-compose")
    implementation("io.rrmobile.kmp:upload")
}
```

The BOM only says which version each artifact has. It adds nothing to the app, and an app can go on without it.

### Android

The SDK brings the Android SDK with it. The app compiles against Android 37.1, in the `build.gradle.kts` of the Android app:

```kotlin
compileSdk {
    version = release(37) {
        minorApiLevel = 1
    }
}
```

### iOS

The app adds the iOS SDK itself, as a Swift package. The Kotlin library works with it and does not bring it. In Xcode, choose File > Add Package Dependencies and enter `https://github.com/rrmobile-io/rrmobile`. Take version 0.2.0, and add the products `RRMobileRecord` and `RRMobileUpload` to the app's target. [Install on iOS](/guide/ios/install#add-the-package) has the steps, and [Versions](/guide/#versions) the version that belongs to each release.

An app without the package still builds and runs. The SDK reports to `errorHandler` that it found no iOS SDK, and records nothing.

### Desktop

The uploader can keep a visitor ID in the user's preferences. An app that is packaged with Compose's Gradle plugin adds the JDK's module for it:

```kotlin
compose.desktop {
    application {
        nativeDistributions {
            modules("java.prefs")
        }
    }
}
```

### The web

This needs no setup. Gradle adds rrweb and the rrmobile converter to the app's npm packages, and they are part of the app's own bundle. A project that keeps Kotlin's `yarn.lock` updates it with `./gradlew kotlinWasmUpgradeYarnLock`.

## From a copy of the repo

The SDK can be used from the repo as a Gradle composite build, as the example app in `apps/kmp` does, for example to try a change before it is released. In the app's `settings.gradle.kts`, with the path to `sdks/kmp` in a copy of the repo:

```kotlin
includeBuild("path/to/rrmobile/sdks/kmp") {
    dependencySubstitution {
        substitute(module("io.rrmobile.kmp:record")).using(project(":record"))
        substitute(module("io.rrmobile.kmp:record-compose")).using(project(":record-compose"))
        substitute(module("io.rrmobile.kmp:upload")).using(project(":upload"))
        substitute(module("io.rrmobile.kmp:record-navigation")).using(project(":record-navigation"))
        substitute(module("io.rrmobile.kmp:record-coil")).using(project(":record-coil"))
    }
}
```

In the module's `build.gradle.kts` the version is then left out, such as `implementation("io.rrmobile.kmp:record-compose")`. The imports are the same as for the published SDK.

- On iOS, add the copy of the repo to the app in Xcode as a local package, in place of the address.
- For the web target, build the converter once, from the root of the copy: `pnpm --filter @rrmobile/convert pack:local`.

Next: [Record on Kotlin Multiplatform](/guide/kmp/record).
