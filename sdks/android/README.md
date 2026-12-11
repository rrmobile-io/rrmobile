# Android SDK

Records Jetpack Compose screens as wireframe events. Being built in batches; the plan is in [`work/android-sdk/plan.md`](../../work/android-sdk/plan.md). Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md).

`rrmobile` and the package `com.example.rrmobile` are working names. Nothing here is published.

## Modules

| Module     | What it is                                                         |
| ---------- | ------------------------------------------------------------------ |
| `recorder` | The recorder: reads the UI and hands events to the app's callback. |

## What works so far

- `RRMobile.record`, the stop handle and `RRMobile.takeFullSnapshot`.
- A meta event and a full snapshot of every window, with `view` and `text` wireframes, positions, sizes and identifiers.

Style, controls, images, masking, UI changes and touches are not built yet. **Text is recorded unmasked**, so do not record real data with this build.

## Build and test

Use Android Studio's JDK:

```sh
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
./gradlew :recorder:assembleDebug
./gradlew :recorder:testDebugUnitTest
./gradlew :recorder:connectedDebugAndroidTest
```

The last command needs a running emulator or a connected device, and runs on all of them.

## Compose internals

Compose's public API reaches only the views that have semantics. The recorder reads every layout node through Compose's internal `LayoutNode`, from one file: `recorder/src/main/java/com/example/rrmobile/internal/ComposeInternals.java`. It is checked against Compose UI 1.13.1.
