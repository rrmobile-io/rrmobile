# Android SDK

Records Jetpack Compose screens as wireframe events. Being built in batches; the plan is in [`work/android-sdk/plan.md`](../../work/android-sdk/plan.md). Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md).

`rrmobile` and the package `com.example.rrmobile` are working names. Nothing here is published.

## Modules

| Module     | What it is                                                         |
| ---------- | ------------------------------------------------------------------ |
| `recorder` | The recorder: reads the UI and hands events to the app's callback. |

## What works so far

The whole recorder API of [`specs/api/`](../../specs/api/recorder.md):

- `RRMobile.record` and `recordAsFlow`, the stop handle, `takeFullSnapshot`, `setScreenName`, `addCustomEvent` and `addAnnotation`.
- A meta event and a full snapshot of every window, then UI change, scroll, input, touch, touch move and viewport resize events, and the lifecycle and keyboard plugin events.
- Every wireframe type: `view`, `text`, `input`, `checkbox`, `radio`, `switch`, `slider`, `progress`, `image` and `placeholder`.
- Style: background color, linear and radial gradients, border, corner radius, clip, opacity, elevation, rotation and scale.
- Text: color, size, weight, italic, generic font family, alignment, line height, decoration, line breaks, spans and links.
- Privacy: the `rrBlock`, `rrIgnore`, `rrMask` and `rrUnmask` modifiers, selectors, keywords, patterns, password inputs, the mask functions and `rrImageUrl` with `transformImageUrlFn`.
- Every option: checkouts, sampling, record plugins, `errorHandler`, `emitExecutor` and `includePii`.

Not built: the Coil module that reads an image's URL by itself, and the uploader. Android Views are not recorded in v1. What Compose cannot supply, and what is not recorded yet, is listed in the spec.

## Build and test

Use Android Studio's JDK:

```sh
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
./gradlew :recorder:assembleDebug
./gradlew :recorder:testDebugUnitTest
./gradlew :recorder:connectedDebugAndroidTest
```

The last command needs a running emulator or a connected device, and runs on all of them. Set `ANDROID_SERIAL` to run on one. The tests send real touches and turn the screen off and on, so nothing else should be using the device.

`MeasureTest` writes what recording costs on a busy screen to logcat under the tag `rrmobile-measure`.

## Compose internals

Compose's public API reaches only the views that have semantics. The recorder reads every layout node through Compose's internal `LayoutNode`, from one file: `recorder/src/main/java/com/example/rrmobile/internal/ComposeInternals.java`. It is checked against Compose UI 1.13.1.

Style is not in any public API either. `background`, `border`, `graphicsLayer` and `shadow` keep their values in private fields of internal classes, which `StyleReader.kt` reads by class name and field name. The scrolling box, a painter, a drawing modifier and a text field's keyboard type are read the same way. `recorder/consumer-rules.pro` keeps those names when an app is shrunk with R8.

The tests pass with Compose 1.10, 1.12 and 1.13. The SDK does not compile against Compose 1.9 or older.
