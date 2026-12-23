# Kotlin Multiplatform SDK

**Status: Android, the desktop and the web are built, and the first of two steps on iOS. On Android the SDK hands every call to the Android SDK, which records and sends; on the desktop it records and sends itself; on the web rrweb records the page and the SDK adds the Compose canvas to rrweb's recording. On iOS it starts and stops the iOS SDK, which records and sends, and Compose screens are not in the recording yet. Nothing is published.**

Spec: [`specs/platforms/kmp.md`](../../specs/platforms/kmp.md), with the feature specs 013, 014 and 015. They are drafts. The example app is [`apps/kmp`](../../apps/kmp/README.md), which uses this SDK by local path.

## The artifacts

| Module     | Artifact                   | What it is                                                                                   |
| ---------- | -------------------------- | -------------------------------------------------------------------------------------------- |
| `recorder` | `io.rrmobile.kmp:recorder` | The public API and the events. It has no Compose in it                                       |
| `compose`  | `io.rrmobile.kmp:compose`  | `RRMobileRoot`, the markers, and the reader that turns a Compose screen into wireframes      |
| `uploader` | `io.rrmobile.kmp:uploader` | Sends a recording to a backend with the rrweb Cloud protocol. It brings the recorder with it |

All three are built for Android, iOS (arm64 and the simulator on arm64), the desktop (JVM) and the web (Wasm). They are built with Kotlin 2.5.0 and Compose Multiplatform 1.13.0 only. On the web `recorder` brings the npm packages `@rrweb/record` and `@rrmobile/converter`, and `uploader` brings `@rrweb/browser-client`.

## What is built

- **Android**, as a thin layer over the Android SDK, which does the recording there (feature spec 014, rules 1 to 7):
  - `RRMobile.record(application, options, emit)`, `RRMobile.recordAsFlow(application, options)` and `RRMobileUploader.start(application, options)` start the Android SDK with the same options, the functions and the plugins in them included;
  - the shared calls of the recorder and of the uploader are the Android SDK's, and reach a recording that the app started with the Android SDK itself too;
  - `RRMobile.recordWebView(webView, WebViewOptions(...))` is the Android SDK's;
  - the markers `rrBlock`, `rrIgnore`, `rrMask`, `rrUnmask` and `rrImageUrl` are the Android SDK's modifiers, and `RRMobileRoot` does nothing: the SDK's own reader does not run on Android;
  - `recorder` and `uploader` bring the Android SDK's artifacts, `io.rrmobile.android:recorder` and `io.rrmobile.android:uploader`, so an app adds none itself and can still call them.
- **The recorder on the desktop.** `RRMobile.record(options, desktopOptions, emit)` and `RRMobile.recordAsFlow(options, desktopOptions)`, called on the thread that runs Compose. It emits the meta event, full snapshots, UI changes, scroll, input and viewport resize events, custom events and annotations, with checkouts, plugins and `errorHandler`.
- **The lifecycle on the desktop.** The app is in the background while its first window is minimized or hidden, or, with `DesktopOptions(background = DesktopBackground.UNFOCUSED)`, while none of its windows has the focus. The recorder emits the lifecycle events, reads nothing in the background and takes a checkout after the return.
- **The uploader on the desktop.** `RRMobileUploader.start(options, visitorStore, desktopOptions)` and the common calls `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta`. It sends over a WebSocket and by POST from a queue in memory, with Ktor's client, and keeps the rules of [`specs/api/uploader.md`](../../specs/api/uploader.md): the recording ID and the session timeout, the numbering, the metadata, the calls kept before the recording starts, the queue limit and the redirects. `VisitorStore.preferences(name)` and `VisitorStore.file(folder)` say where the visitor ID is kept.
- **Pointers on the desktop.** A press and a release of a mouse button are touch interactions, and the way of the mouse is a mouse move, with a button down or not, as rrweb records it, each with the wireframe under the pointer. The SDK listens to the mouse events of the window toolkit and changes none. `sampling.touchMove`, `sampling.touchMoveCallback` and `sampling.touchInteraction` hold. The converter writes a mouse as rrweb's mouse events, so a replay shows a cursor.
- **The web**, as a guest of rrweb, which records the page there (feature spec 015):
  - `RRMobile.record(options, web, emit)` and `RRMobile.recordAsFlow(options, web)` start rrweb with the converter's plugin. `emit` receives every event of the page, rrweb's and the canvas's, as an `RRWebEvent`: rrweb's own object under a Kotlin type;
  - `RRMobileUploader.start(options, web)` starts rrweb's browser client with the plugin, which records and sends. The common calls of the uploader are the client's, and the recording's metadata says `eventFormat: rrweb`;
  - `RRMobile.attach(options)` joins a recording that the page's own JavaScript started with `composePlugin()` from `@rrmobile/converter`;
  - `WebOptions` holds rrweb's own options for the HTML of the page that are plain data and record no pixel;
  - the canvas is read by the SDK's reader, masked, turned into rrweb events by the converter in the page, and added after the canvas element at its place and size. After each full snapshot of rrweb's the whole canvas is added again;
  - the HTML Compose keeps beside its canvas, with the screen's texts for screen readers and the field that takes typed text, is blocked in rrweb's recording.
- **The shared calls.** `takeFullSnapshot`, `setScreenName`, `addCustomEvent` and `addAnnotation` are in common Kotlin. They do their work on every target. On iOS they reach the iOS SDK's recording, also one that the app started in Swift. On the web `takeFullSnapshot` works where `RRMobile.record` started rrweb.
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
- **Privacy**, in the reader. The markers `rrBlock`, `rrIgnore`, `rrMask` and `rrUnmask`, the selectors, the keywords and the patterns, the rule for passwords, and Compose's own mark for sensitive data.
- **The reading without text**, for a Compose release whose internal declarations the reader cannot use.

## What was checked

- 24 tests of the Android target, run on the development machine with no device. 15 are the recorder's common tests. The other 9 are of the layer over the Android SDK: every option, function, plugin, annotation and web view option that is handed to the Android SDK arrives as it was given, the defaults are the Android SDK's, and an event keeps the data the Android SDK made.
- The example app on an Android 10 emulator, started with `RRMobileUploader.start(application, options)`: the collector service received one recording made by the Android SDK and replayed it. It held the screens by the names shared code set, taps, typing, scrolls, a text masked by `rrMask`, images with the address `rrImageUrl` gave, a custom event, a timeline marker and a full snapshot asked for from shared code. Pause, resume, stop and a new start from shared code did what the Android uploader does.
- The example app in a Chromium browser, on 2026-12-23, in each of the three ways to start:
  - with `RRMobileUploader.start`, the collector service received one rrweb recording from rrweb's browser client, numbered without a gap, and replayed the Compose screens at the place of the canvas: the home screen, the shop's login and the SDK section. It held the screen names shared code set, a custom event, a timeline marker, and a text masked by `rrMask` as stars. Pause and resume carried on under the same recording ID, and the canvas was added again after the new start;
  - an email and a password typed into Compose text fields were in Compose's own HTML in clear, and in no event of the recording;
  - with `RRMobile.record`, the app's log counted rrweb's events and the canvas's, and `takeFullSnapshot` gave rrweb's meta event and full snapshot and the canvas again;
  - with `RRMobile.attach` and a script of the page's own, bundled apart from the app with its own copy of the converter, the canvas joined rrweb's recording, and no plugin event reached `emit`.
- 20 tests of the converter's guest output and plugin, with a stand-in for rrweb and for a page, in `sdks/converter`.
- 77 unit tests on the desktop: the events and the comparing of readings, the pointer events and the wireframe under a point, the mouse of a real window, the privacy rules, the reader on real Compose screens, the lifecycle with a real window, the uploader's rules with a clock the test moves, and what the uploader really sends, to a backend on the same machine.
- The example app recorded on the desktop and replayed in the collector service: the shop's login screen and the catalog's graphics screen.
- The example app sent its recording to the collector service with the uploader, over the WebSocket. Minimizing its window gave the background event, the return gave the foreground event and a checkout, and quitting the app sent the close event before the process ended.
- The example app recorded a mouse that moved over its home screen, clicked the catalog's card and dragged over the catalog. The replay in the collector service showed the cursor's way and the click that opened the catalog, with rrweb's mouse events and no touch. The mouse events were made up by the check: no hand moved a mouse.
- The reader as a library of its own, used from the example app's build, reads the catalog's graphics screen in full on the iOS simulator and in a browser, with the same wireframes as on the desktop.
- The Android, iOS, desktop and web apps of `apps/kmp` build with the SDK in them.
- On iOS, in a simulator on iOS 26.5, the example app started the iOS SDK's uploader from Kotlin and its recording reached the collector service: the meta event, full snapshots, the screen names shared code set, touches, a custom event, a timeline marker and a full snapshot asked for in Kotlin, a pause and a resume under the same recording ID, and each event at a Kotlin `emit`. Started in Swift instead, the recording took the screen names, the custom event and the marker from shared code. With `recordWebView` called from Kotlin for a web view inside a Compose screen, the recording held the `web` wireframe and the page's events.

## What is not built yet

- **On iOS**, the second step (feature spec 014, rules 50 to 54):
  - Compose screens do not join the iOS SDK's recording, and the reader does not run for a recording: a Compose view is in the recording as an empty view, with the native views inside it, which the iOS SDK reads itself. `RRMobileRoot` says so once in the log, and `attach` reports it and does nothing. It waits for the face to offer the iOS SDK's entry for a guest, which that SDK has in Swift;
  - the markers do nothing on iOS, also not around a native view inside a Compose screen: that view is recorded by the iOS SDK's own rules, and hidden only by the iOS SDK's marker on the native view itself;
  - the options that are Kotlin functions are called for nothing, and a Kotlin plugin is not run and is reported;
  - a recording says `platform: ios` and has no `os`, and `appVersion` and `appBuild` given in Kotlin are not used;
  - the iOS SDK that has the Objective-C face is not released: release 0.1.0 has none. In this repo the example app takes the iOS SDK from the repo's own Swift package;
  - not checked: an iPhone, iOS 17 and 18, a release build, `recordAsFlow`, an iOS SDK whose face has another number, an Xcode project without the Swift package (the Kotlin tests run with none, and cover what the calls do then), and what crossing costs for a Kotlin `emit`.
- **On the web:**
  - the converter the SDK needs, 0.2.0, is not published: npm has 0.1.0. In this repo the example app takes it from `sdks/converter`, and the web target cannot be released before that version is;
  - one canvas joins, the first of the page. Two canvases on one page are not built;
  - `RRMobile.takeFullSnapshot` reports an error where rrweb's browser client or the page started rrweb, and `UploaderOptions.emit`, a Kotlin plugin and a Kotlin `eventProcessor` are not used;
  - the web target has no tests in Kotlin: it was checked in a browser, and the converter's part has tests;
  - not checked: Firefox and Safari, a production build, a canvas that does not fill the page, a page that scrolls, an HTML element over the canvas, scrolling and dialogs inside the canvas, rrweb's checkouts by time or count, the browser client starting rrweb anew after the page was frozen, a tab opened in the background, `WebOptions` beyond its defaults, `recordAsFlow`, and what a reading and its conversion cost.
- **The uploader's own code** is common Kotlin with Ktor, in the source set `ktorMain`, and only the desktop uses it. On Android and iOS the native SDK's uploader sends.
- **On Android:**
  - a recording says `platform: android` and has no `os`, and `appVersion` and `appBuild` given in Kotlin are not used: the Android SDK cannot be told yet which SDK started it (feature spec 014, rules 46 and 47);
  - `UploaderOptions.domain` is not used: the Android SDK gives the app's ID;
  - the Android SDK is pinned at 0.2.0, which is not published yet: Maven Central has 0.1.0. In this repo Gradle builds it from `sdks/android`, and the Android target cannot be released before that version is;
  - not checked: Android 17, a real device, a release build shrunk by R8, `recordWebView`, `recordAsFlow` and a plugin in a running app, and an app that starts the Android SDK itself and uses the shared calls.
- **On the desktop:** what the reader costs. A pointer in a dialog that is a window of its own, a real mouse in a hand, a touch screen and a pen were not checked. A dialog that is a window of its own, and a Swing component, are written and were not checked. `DesktopBackground.UNFOCUSED` is written and was not checked.
- **In the reader:**
  - a drawing made in code beyond rectangles, circles and straight lines. Material draws the marks of its check boxes and radio buttons, and its progress indicators, that way: the replay draws its own control for them;
  - parts of a text that look different (spans), inline content, a text's shadow, a text cut short with an ellipsis as the screen showed it, and a text sized to fit its box;
  - the input kinds `email`, `number`, `tel` and `url`;
  - the image URL marker: `rrImageUrl` is declared and changes nothing on iOS, the desktop and the web, where a picture that is not drawn from paths is an empty image box;
  - a border with corners of different sizes, and a shape that is a free path;
  - the still frame of a progress indicator, and a `RangeSlider` as two sliders.
- **Not checked in the uploader:** a backend reached over TLS or through a proxy, a network that goes away and comes back while the app runs, and a packaged app.
- **Not checked at all:** an app whose Compose is newer than 1.13.0 ([open question 11](../../specs/open-questions.md)); the catalog's rows compared with what the Android SDK records of them; a real device.

## Build and test

From this folder, with Android Studio's JDK as `JAVA_HOME`:

```sh
./gradlew :recorder:jvmTest :compose:jvmTest :uploader:jvmTest
./gradlew :recorder:testAndroidHostTest :uploader:testAndroidHostTest
./gradlew :recorder:iosSimulatorArm64Test :uploader:iosSimulatorArm64Test
./gradlew :compose:compileKotlinIosSimulatorArm64 :compose:compileKotlinWasmJs :compose:compileAndroidMain :uploader:compileKotlinIosSimulatorArm64 :uploader:compileAndroidMain
```

The first runs the unit tests, on the desktop. Two of them open a window, and do nothing on a machine with no screen. The second runs the tests of the Android target, on the development machine and with no device. The third runs the tests of the iOS target in an iPhone simulator, on a Mac with Xcode: they have no iOS SDK in them, and test what is handed to it and what the calls do without it. The fourth compiles the other targets; `:recorder:compileKotlinWasmJs :uploader:compileKotlinWasmJs` compiles the web target. To see a recording, run the example app on Android, on iOS, on the desktop or on the web: [`apps/kmp/README.md`](../../apps/kmp/README.md#recording).

On Android the SDK names the Android SDK by its published address, `io.rrmobile.android`. `settings.gradle.kts` includes `sdks/android` as a build, so Gradle builds it from its sources in place of a release, here and in an app that includes this build.

## Using the SDK in an Android app

```kotlin
class MyApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        RRMobileUploader.start(
            this,
            UploaderOptions(
                serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
                publicApiKey = "public_key_...",
            ),
        )
    }
}
```

- This is the Android SDK's uploader: [`sdks/android/README.md`](../android/README.md) and [`specs/platforms/android.md`](../../specs/platforms/android.md) say how it records and sends.
- Shared code calls `RRMobile.setScreenName(name)` on every navigation, and puts the markers of `io.rrmobile.kmp.compose` on what is private.
- `RecordOptions.emitExecutor` is the Android SDK's own option. An app that needs it starts the Android SDK itself, and the shared calls still reach that recording.

## Using the SDK in a web app

```kotlin
fun main() {
    RRMobileUploader.start(
        UploaderOptions(
            serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
            publicApiKey = "public_key_...",
        ),
    )
    ComposeViewport { RRMobileRoot { App() } }
}
```

- This starts rrweb's browser client, `@rrweb/browser-client`, which records the whole page and sends by its own rules: [`specs/feature-specs/015-compose-multiplatform-on-the-web.md`](../../specs/feature-specs/015-compose-multiplatform-on-the-web.md).
- `RRMobile.record(options, WebOptions()) { event, isCheckout -> ... }` records without sending, and `RRMobile.attach(options)` joins an rrweb that the page's JavaScript started with `composePlugin()`. Start rrweb once.
- The markers and the options given in Kotlin hold for the canvas. The HTML around it follows rrweb's own options, which `WebOptions` holds.
- The SDK names its npm packages by a range. The app's own lock file, `kotlin-js-store/wasm/yarn.lock`, holds the exact versions.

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

On the web the code that talks to JavaScript is in `recorder/src/wasmJsMain`: `internal/Rrweb.kt` and `internal/Converter.kt` name what is imported from the npm packages, and `internal/WebRecording.kt` is the guest. It makes no rrweb event itself: the converter does, in JavaScript.

The reader is in the source set `skikoMain`, which the iOS, desktop and web targets share. Android has none of it: the Android SDK reads the screen there, and the markers of `androidMain` are the Android SDK's.
