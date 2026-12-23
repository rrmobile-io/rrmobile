# Kotlin Multiplatform SDK

**Status: the desktop is built: it records there and sends the recording. Nothing is recorded on the other targets yet, and nothing is published.**

Spec: [`specs/platforms/kmp.md`](../../specs/platforms/kmp.md), with the feature specs 013, 014 and 015. They are drafts. The example app is [`apps/kmp`](../../apps/kmp/README.md), which uses this SDK by local path.

## The artifacts

| Module     | Artifact                   | What it is                                                                                   |
| ---------- | -------------------------- | -------------------------------------------------------------------------------------------- |
| `recorder` | `io.rrmobile.kmp:recorder` | The public API and the events. It has no Compose in it                                       |
| `compose`  | `io.rrmobile.kmp:compose`  | `RRMobileRoot`, the markers, and the reader that turns a Compose screen into wireframes      |
| `uploader` | `io.rrmobile.kmp:uploader` | Sends a recording to a backend with the rrweb Cloud protocol. It brings the recorder with it |

`recorder` and `compose` are built for Android, iOS (arm64 and the simulator on arm64), the desktop (JVM) and the web (Wasm); `uploader` for all of these but the web, which has no uploader. They are built with Kotlin 2.5.0 and Compose Multiplatform 1.13.0 only.

## What is built

- **The recorder on the desktop.** `RRMobile.record(options, desktopOptions, emit)` and `RRMobile.recordAsFlow(options, desktopOptions)`, called on the thread that runs Compose. It emits the meta event, full snapshots, UI changes, scroll, input and viewport resize events, custom events and annotations, with checkouts, plugins and `errorHandler`.
- **The lifecycle on the desktop.** The app is in the background while its first window is minimized or hidden, or, with `DesktopOptions(background = DesktopBackground.UNFOCUSED)`, while none of its windows has the focus. The recorder emits the lifecycle events, reads nothing in the background and takes a checkout after the return.
- **The uploader on the desktop.** `RRMobileUploader.start(options, visitorStore, desktopOptions)` and the common calls `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta`. It sends over a WebSocket and by POST from a queue in memory, with Ktor's client, and keeps the rules of [`specs/api/uploader.md`](../../specs/api/uploader.md): the recording ID and the session timeout, the numbering, the metadata, the calls kept before the recording starts, the queue limit and the redirects. `VisitorStore.preferences(name)` and `VisitorStore.file(folder)` say where the visitor ID is kept.
- **Pointers on the desktop.** A press and a release of a mouse button are touch interactions, the way between them a touch move, and the way of a mouse with no button down a mouse move, each with the wireframe under the pointer. The SDK listens to the mouse events of the window toolkit and changes none. `sampling.touchMove`, `sampling.touchMoveCallback` and `sampling.touchInteraction` hold. The converter writes a mouse as rrweb's mouse events, so a replay shows a cursor.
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

- 77 unit tests on the desktop: the events and the comparing of readings, the pointer events and the wireframe under a point, the mouse of a real window, the privacy rules, the reader on real Compose screens, the lifecycle with a real window, the uploader's rules with a clock the test moves, and what the uploader really sends, to a backend on the same machine.
- The example app recorded on the desktop and replayed in the collector service: the shop's login screen and the catalog's graphics screen.
- The example app sent its recording to the collector service with the uploader, over the WebSocket. Minimizing its window gave the background event, the return gave the foreground event and a checkout, and quitting the app sent the close event before the process ended.
- The example app recorded a mouse that moved over its home screen, clicked the catalog's card and dragged over the catalog. The replay in the collector service showed the cursor's way and the click that opened the catalog, with rrweb's mouse events and no touch. The mouse events were made up by the check: no hand moved a mouse.
- The reader as a library of its own, used from the example app's build, reads the catalog's graphics screen in full on the iOS simulator and in a browser, with the same wireframes as on the desktop.
- The Android, iOS, desktop and web apps of `apps/kmp` build with the SDK in them.

## What is not built yet

- **Android, iOS and the web.** There is no `record` on these targets, and no `attach` on iOS. The reader runs there, and nothing takes what it reads. `RRMobileRoot` and the markers do nothing on Android.
- **The uploader on Android and iOS**, where it will be the native SDK's. Its calls do nothing there yet. The uploader's own code is common Kotlin with Ktor, in the source set `ktorMain`, and only the desktop uses it.
- **On the desktop:** what the reader costs. A pointer in a dialog that is a window of its own, a real mouse in a hand, a touch screen and a pen were not checked. A dialog that is a window of its own, and a Swing component, are written and were not checked. `DesktopBackground.UNFOCUSED` is written and was not checked.
- **In the reader:**
  - a drawing made in code beyond rectangles, circles and straight lines. Material draws the marks of its check boxes and radio buttons, and its progress indicators, that way: the replay draws its own control for them;
  - parts of a text that look different (spans), inline content, a text's shadow, a text cut short with an ellipsis as the screen showed it, and a text sized to fit its box;
  - the input kinds `email`, `number`, `tel` and `url`;
  - the image URL marker: a picture that is not drawn from paths is an empty image box;
  - a border with corners of different sizes, and a shape that is a free path;
  - the still frame of a progress indicator, and a `RangeSlider` as two sliders.
- **Not checked in the uploader:** a backend reached over TLS or through a proxy, a network that goes away and comes back while the app runs, and a packaged app.
- **Not checked at all:** an app whose Compose is newer than 1.13.0 ([open question 11](../../specs/open-questions.md)); the catalog's rows compared with what the Android SDK records of them; a real device.

## Build and test

From this folder, with Android Studio's JDK as `JAVA_HOME`:

```sh
./gradlew :recorder:jvmTest :compose:jvmTest :uploader:jvmTest
./gradlew :compose:compileKotlinIosSimulatorArm64 :compose:compileKotlinWasmJs :compose:compileAndroidMain :uploader:compileKotlinIosSimulatorArm64 :uploader:compileAndroidMain
```

The first runs the unit tests, on the desktop. Two of them open a window, and do nothing on a machine with no screen. The second compiles the other targets. To see a recording, run the example app on the desktop: [`apps/kmp/README.md`](../../apps/kmp/README.md#recording).

## Using the uploader in a desktop app

```kotlin
// On the thread that runs Compose, for example in the content of the first window.
RRMobileUploader.start(
    UploaderOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
        domain = "com.example.app",
    ),
    VisitorStore.preferences("my-app"),
)
```

- The uploader depends on Ktor's client with its OkHttp engine. The recorder and the reader do not.
- The visitor ID is read and made only with `includePii`. `VisitorStore.preferences` uses `java.util.prefs`: an app packaged with Compose's Gradle plugin adds `modules("java.prefs")` to its `nativeDistributions`.
- Ktor logs through SLF4J. An app with no SLF4J provider sees SLF4J's note about that on standard error, once.
- An app that ends right after `stop` can lose the last events: the queue is in memory, and what is still in it when the process ends is not sent.

## How the reader reaches Compose

Text, the order nodes are drawn in, a gradient's colors and a vector picture's paths are only in declarations that Compose marks `internal`. The build of `compose` names Compose's `ui` and `ui-graphics` as friend modules, the compiler option that lets a module's tests use the module's internal declarations. No source file turns the compiler's visibility check off, and nothing is read by reflection.

Every such use is in one file, `compose/src/skikoMain/kotlin/io/rrmobile/kmp/compose/internal/ComposeInternals.kt`. A Compose release that changes one of those declarations is found there. When you build with another Compose Multiplatform, change `BUILT_WITH` in that file with the version catalog.

The reader is in the source set `skikoMain`, which the iOS, desktop and web targets share. Android has none of it: the Android SDK reads the screen there.
