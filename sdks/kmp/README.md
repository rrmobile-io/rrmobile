# Kotlin Multiplatform SDK

**Status: the first part is built. It records on the desktop only, and nothing is published.**

Spec: [`specs/platforms/kmp.md`](../../specs/platforms/kmp.md), with the feature specs 013, 014 and 015. They are drafts. The example app is [`apps/kmp`](../../apps/kmp/README.md), which uses this SDK by local path.

## The artifacts

| Module     | Artifact                   | What it is                                                                              |
| ---------- | -------------------------- | --------------------------------------------------------------------------------------- |
| `recorder` | `io.rrmobile.kmp:recorder` | The public API and the events. It has no Compose in it                                  |
| `compose`  | `io.rrmobile.kmp:compose`  | `RRMobileRoot`, the markers, and the reader that turns a Compose screen into wireframes |
| none yet   | `io.rrmobile.kmp:uploader` | Not started                                                                             |

Both are built for Android, iOS (arm64 and the simulator on arm64), the desktop (JVM) and the web (Wasm), with Kotlin 2.5.0 and Compose Multiplatform 1.13.0 only.

## What is built

- **The recorder on the desktop.** `RRMobile.record(options, emit)` and `RRMobile.recordAsFlow(options)`, called on the thread that runs Compose. It emits the meta event, full snapshots, UI changes, scroll, input and viewport resize events, custom events and annotations, with checkouts, plugins and `errorHandler`.
- **The shared calls.** `takeFullSnapshot`, `setScreenName`, `addCustomEvent` and `addAnnotation` are in common Kotlin. They do their work on the desktop and nothing on the other targets yet.
- **The reader**, in common Kotlin for iOS, the desktop and the web. It reads:
  - views with a background, a gradient, a border, rounded corners, opacity, a clip, a rotation, a scale and an elevation, and the boxes of one node;
  - rectangles, circles and straight lines that a node draws in code;
  - texts with their style and line breaks;
  - text fields, with `text`, `textarea`, `search` and `password` as kinds;
  - check boxes, switches, radio buttons, sliders and progress indicators, by what they say for accessibility;
  - scrolling views, and lazy lists as clipped views;
  - pictures drawn from paths, with their tint;
  - dialogs and popups, after the screen under them;
  - a Swing component as a placeholder labelled `native`.
- **Privacy.** The markers `rrBlock`, `rrIgnore`, `rrMask` and `rrUnmask`, the selectors, the keywords and the patterns, the rule for passwords, and Compose's own mark for sensitive data.
- **The reading without text**, for a Compose release whose internal declarations the reader cannot use.

## What was checked

- 30 unit tests on the desktop: the events and the comparing of readings, the privacy rules, and the reader on real Compose screens.
- The example app recorded on the desktop and replayed in the collector service: the shop's login screen and the catalog's graphics screen.
- The reader as a library of its own, used from the example app's build, reads the catalog's graphics screen in full on the iOS simulator and in a browser, with the same wireframes as on the desktop.
- The Android, iOS, desktop and web apps of `apps/kmp` build with the SDK in them.

## What is not built yet

- **Android, iOS and the web.** There is no `record` on these targets, and no `attach` on iOS. The reader runs there, and nothing takes what it reads. `RRMobileRoot` and the markers do nothing on Android.
- **The uploader**, on every target.
- **On the desktop:** presses, releases and moves of a pointer; the lifecycle and `DesktopOptions`; what the reader costs. A dialog that is a window of its own, and a Swing component, are written and were not checked.
- **In the reader:**
  - a drawing made in code beyond rectangles, circles and straight lines. Material draws the marks of its check boxes and radio buttons, and its progress indicators, that way: the replay draws its own control for them;
  - parts of a text that look different (spans), inline content, a text's shadow, a text cut short with an ellipsis as the screen showed it, and a text sized to fit its box;
  - the input kinds `email`, `number`, `tel` and `url`;
  - the image URL marker: a picture that is not drawn from paths is an empty image box;
  - a border with corners of different sizes, and a shape that is a free path;
  - the still frame of a progress indicator, and a `RangeSlider` as two sliders.
- **Not checked at all:** an app whose Compose is newer than 1.13.0 ([open question 11](../../specs/open-questions.md)); the catalog's rows compared with what the Android SDK records of them; a real device.

## Build and test

From this folder, with Android Studio's JDK as `JAVA_HOME`:

```sh
./gradlew :recorder:jvmTest :compose:jvmTest
./gradlew :compose:compileKotlinIosSimulatorArm64 :compose:compileKotlinWasmJs :compose:compileAndroidMain
```

The first runs the unit tests, on the desktop. The second compiles the other targets. To see a recording, run the example app on the desktop: [`apps/kmp/README.md`](../../apps/kmp/README.md#recording).

## How the reader reaches Compose

Text, the order nodes are drawn in, a gradient's colors and a vector picture's paths are only in declarations that Compose marks `internal`. The build of `compose` names Compose's `ui` and `ui-graphics` as friend modules, the compiler option that lets a module's tests use the module's internal declarations. No source file turns the compiler's visibility check off, and nothing is read by reflection.

Every such use is in one file, `compose/src/skikoMain/kotlin/io/rrmobile/kmp/compose/internal/ComposeInternals.kt`. A Compose release that changes one of those declarations is found there. When you build with another Compose Multiplatform, change `BUILT_WITH` in that file with the version catalog.

The reader is in the source set `skikoMain`, which the iOS, desktop and web targets share. Android has none of it: the Android SDK reads the screen there.
