# Android SDK

Records Jetpack Compose screens as wireframe events. Android Views follow in the same SDK ([decision 0021](../../specs/architecture/decisions/0021-android-views-and-uikit-in-v1.md)). Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md).

The artifacts are `io.rrmobile.android:recorder` and `io.rrmobile.android:uploader`, on Maven Central ([decision 0025](../../specs/architecture/decisions/0025-android-names-and-maven-central.md)). The first version, 0.1.0, was released on 2026-12-19.

## Modules

| Module     | What it is                                                                                                                                                      |
| ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `recorder` | The recorder: reads the UI and hands events to the app's callback.                                                                                              |
| `uploader` | The uploader: wraps the recorder and sends its events to a backend with the rrweb Cloud protocol. Spec: [`specs/api/uploader.md`](../../specs/api/uploader.md). |

## What works so far

The whole recorder API of [`specs/api/`](../../specs/api/recorder.md):

- `RRMobile.record` and `recordAsFlow`, the stop handle, `takeFullSnapshot`, `setScreenName`, `addCustomEvent` and `addAnnotation`.
- A meta event and a full snapshot of every window, then UI change, scroll, input, touch, touch move and viewport resize events, and the lifecycle and keyboard plugin events.
- Every wireframe type: `view`, `text`, `input`, `checkbox`, `radio`, `switch`, `slider`, `progress`, `image`, `web` and `placeholder`.
- Style: background color, linear and radial gradients, border, corner radius, clip, opacity, elevation, rotation and scale. A clip drawn as a rounded rectangle path, such as the mask of a Material carousel item, keeps its corners and the part of the box it leaves.
- Vector drawings, such as icons, as their paths, colors and tint ([feature 001](../../specs/features/001-vector-drawings.md)), also when they sit among the letters of a text.
- What a view draws in code, such as a divider, a chart or the track of a slider, as paths ([feature 003](../../specs/features/003-drawings-made-in-code.md)).
- Controls as they look: a checkbox, switch, slider or other control keeps its state and holds what it shows ([feature 002](../../specs/features/002-controls-as-they-look.md)).
- Text: color, size, weight, italic, generic font family, alignment, line height, letter spacing, decoration, shadow, gradient fill, line breaks, spans and links. A text that is sized to fit its box has the size it was drawn at, and a text that was cut short is recorded as the screen showed it, ellipsis included. The meta event names the font the device draws each family with.
- Web views ([feature 004](../../specs/features/004-web-views.md)): `RRMobile.recordWebView`, `RRWebView` and the `RecordedWebView` composable record the page with rrweb, which the SDK's script loads into each page of a listed origin. The page needs JavaScript. Any other WebView is a `web` placeholder.
- Privacy: the `rrBlock`, `rrIgnore`, `rrMask` and `rrUnmask` modifiers, selectors, keywords, patterns, password inputs, the mask functions and `rrImageUrl` with `transformImageUrlFn`.
- Every option: checkouts, sampling, record plugins, `errorHandler`, `emitExecutor` and `includePii`.

The whole uploader API of [`specs/api/uploader.md`](../../specs/api/uploader.md): `RRMobileUploader.start`, `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta`. It sends over a WebSocket and falls back to POST, from a queue in memory. `allowedRedirects` says which redirects it follows, and it stores and sends no cookie.

Not built: the Coil module that reads an image's URL by itself, and the uploader's queue on disk. Android Views are not recorded in v1. What Compose cannot supply, and what is not recorded yet, is listed in the spec.

## Build and test

Use Android Studio's JDK:

```sh
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
./gradlew :recorder:assembleDebug
./gradlew :recorder:testDebugUnitTest
./gradlew :recorder:connectedDebugAndroidTest
./gradlew :uploader:testDebugUnitTest
./gradlew :uploader:connectedDebugAndroidTest
```

The `connected` commands need a running emulator or a connected device, and run on all of them. Set `ANDROID_SERIAL` to run on one. The tests send real touches and turn the screen off and on, so nothing else should be using the device.

The uploader's unit tests run it against a backend on this machine, with a made-up recorder. Its device tests use the real recorder. One of them sends a recording to the [collector service](../../apps/collector-service/README.md) when it is given the address:

```sh
adb reverse tcp:4100 tcp:4100
./gradlew :uploader:connectedDebugAndroidTest -Pandroid.testInstrumentationRunnerArguments.collectorUrl=http://localhost:4100
```

`adb reverse` makes the service reachable as `localhost` on the device. The emulator's usual address for the development machine, `10.0.2.2`, did not work from an app on Android 17: the connection timed out, though it worked from the device's shell and on Android 10.

`MeasureTest` writes what recording costs on a busy screen to logcat under the tag `rrmobile-measure`.

## Release

A release is published to Maven Central by [`android-release.yml`](../../.github/workflows/android-release.yml) when a tag `android-v<version>` is pushed. The version is `VERSION_NAME` in `gradle.properties`: change it there first, then tag a commit on `main`. The workflow stops when the tag names another version or a commit that is not on `main`. It runs the unit tests, then signs the artifacts and uploads them to the Central Portal, where the upload is published by hand under Deployments. Maven Central never replaces a published version.

The workflow runs in the GitHub environment `maven-central`, which holds its secrets:

| Secret                   | What it is                                       |
| ------------------------ | ------------------------------------------------ |
| `MAVEN_CENTRAL_USERNAME` | The name of a user token from the Central Portal |
| `MAVEN_CENTRAL_PASSWORD` | That token's password                            |
| `SIGNING_KEY`            | The GPG private key, ASCII-armored               |
| `SIGNING_KEY_PASSWORD`   | The key's passphrase                             |

To see what a release holds, publish into a folder of your own, unsigned:

```sh
./gradlew publishToMavenLocal -PsignAllPublications=false -Dmaven.repo.local=/tmp/rrmobile-maven
```

## Compose internals

Compose's public API reaches only the views that have semantics. The recorder reads every layout node through Compose's internal `LayoutNode`, from one file: `recorder/src/main/java/io/rrmobile/android/internal/ComposeInternals.java`. It is checked against Compose UI 1.13.1.

Style is not in any public API either. `background`, `border`, `graphicsLayer` and `shadow` keep their values in private fields of internal classes, which `StyleReader.kt` reads by class name and field name. The scrolling box, a painter, a drawing modifier, a text field's keyboard type, the graphics layer a layout modifier places its content in, and the list of a view's modifier nodes, where a progress indicator's own drawing node is found, are read the same way. `recorder/consumer-rules.pro` keeps those names when an app is shrunk with R8.

The tests pass with Compose 1.10, 1.12 and 1.13. The SDK does not compile against Compose 1.9 or older.
