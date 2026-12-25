# Kotlin Multiplatform SDK

**Status: all four targets are built: Android, iOS, the desktop and the web. On Android the SDK hands every call to the Android SDK, which records and sends; on the desktop it records and sends itself; on the web rrweb records the page and the SDK adds the Compose canvas to rrweb's recording. On iOS it starts and stops the iOS SDK, which records and sends, and each Compose view joins that recording as its guest. Version 0.2.0 is on Maven Central.**

Spec: [`specs/platforms/kmp.md`](../../specs/platforms/kmp.md), with the feature specs 013, 014 and 015. They are drafts. The example app is [`apps/kmp`](../../apps/kmp/README.md), which uses this SDK by local path.

## The artifacts

| Module              | Artifact                            | What it is                                                                                                               |
| ------------------- | ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| `record`            | `io.rrmobile.kmp:record`            | The public API and the events. It has no Compose in it                                                                   |
| `record-compose`    | `io.rrmobile.kmp:record-compose`    | `RRMobileRoot`, the markers, and the reader that turns a Compose screen into wireframes                                  |
| `upload`            | `io.rrmobile.kmp:upload`            | Sends a recording to a backend with the rrweb Cloud protocol. It brings the recorder with it                             |
| `record-navigation` | `io.rrmobile.kmp:record-navigation` | Optional. Names screens from Navigation Compose. It brings the recorder and Navigation Compose                           |
| `record-coil`       | `io.rrmobile.kmp:record-coil`       | Optional. Reads the address of an image Coil 3 shows. It brings `record-compose` and Coil's `coil-compose-core`          |
| `bom`               | `io.rrmobile.kmp:bom`               | No code. One version for the five above, and the Android SDK's version. Not released yet: it comes with the next version |

All five are built for Android, iOS (arm64 and the simulator on arm64), the desktop (JVM) and the web (Wasm). They are built with Kotlin 2.4.21 and Compose Multiplatform 1.13.0, and the two optional ones with Navigation Compose 2.10.0 and Coil 3.6.0. That Kotlin is the lowest an iOS or web app can have, so raising it is a breaking change for apps ([Versions](../../specs/platforms/kmp.md#versions)). On the web `record` brings the npm packages `@rrweb/record` and `@rrmobile/convert`, and `upload` brings `@rrweb/browser-client`.

## What is built

- **Android**, as a thin layer over the Android SDK, which does the recording there (feature spec 014, rules 1 to 7):
  - `RRMobile.record(application, options, emit)`, `RRMobile.recordAsFlow(application, options)` and `RRMobileUpload.start(application, options)` start the Android SDK with the same options, the functions and the plugins in them included;
  - a recording they start says `platform: kmp` and `os: android`, with `appVersion` and `appBuild` from the options when the app gives them: the SDK tells the Android SDK who starts it, through that SDK's entry for a guest (feature spec 014, rules 46 and 47);
  - the shared calls of the recorder and of the uploader are the Android SDK's, and reach a recording that the app started with the Android SDK itself too;
  - `RRMobile.recordWebView(webView, WebViewOptions(...))` is the Android SDK's;
  - the markers `rrBlock`, `rrIgnore`, `rrMask`, `rrUnmask` and `rrImageUrl` are the Android SDK's modifiers, and `RRMobileRoot` does nothing: the SDK's own reader does not run on Android;
  - `record` and `upload` bring the Android SDK's artifacts, `io.rrmobile.android:record` and `io.rrmobile.android:upload`, and `record-compose` brings its reader of Compose, `io.rrmobile.android:record-compose`, so an app adds none itself and can still call them.
- **iOS**, over the iOS SDK, which does the recording there (feature spec 014, rules 8 to 45):
  - `RRMobile.record(options, emit)`, `RRMobile.recordAsFlow(options)` and `RRMobileUpload.start(options)` start the iOS SDK through its Objective-C face, with the options that are data. The recording's meta event says `platform: kmp` and `os: ios`, with the app's version and build when Kotlin gives them;
  - each Compose view with `RRMobileRoot` around its content is a guest of the iOS SDK's recording: the SDK's reader reads it, masks it, compares it with its last reading and hands the iOS SDK the whole screen first and what changed after that. A second Compose view, such as a card inside a SwiftUI screen, is a guest of its own;
  - `RRMobile.attach(options)` joins a recording that the app started in Swift. The options that are data are that recording's own, and `attach` takes the ones that are Kotlin code;
  - dialogs and popups, which Compose shows in a view of its own over the window, are one more guest, which stays joined between two dialogs, and the scrim behind a dialog is a view of the scrim's color;
  - a native view in a Compose screen, shown with `UIKitView` or `UIKitViewController`, is read by the iOS SDK and recorded in its place, with what `rrMask`, `rrUnmask` and `rrIgnore` around it say. `rrBlock` around it leaves a placeholder. A web view there is recorded when the app hands it to `RRMobile.recordWebView`;
  - touches are the iOS SDK's: it finds the wireframe under a touch on a Compose screen among the wireframes the SDK handed over;
  - the functions `maskTextFn`, `maskInputFn` and `transformImageUrlFn` given in Kotlin are called for Compose screens, a Kotlin plugin's `observer` runs and its events are emitted by the iOS SDK, and a Kotlin plugin's `eventProcessor` is called by the iOS SDK for every event of a recording that Kotlin started, before `emit` and before the uploader sends;
  - the shared calls of the recorder and of the uploader are the iOS SDK's, and reach a recording that the app started in Swift too;
  - an app whose build has no rrmobile Swift package builds and runs, and `record`, `start` and `attach` report that.
- **The recorder on the desktop.** `RRMobile.record(options, desktopOptions, emit)` and `RRMobile.recordAsFlow(options, desktopOptions)`, called on the thread that runs Compose. It emits the meta event, full snapshots, UI changes, scroll, input and viewport resize events, custom events and annotations, with checkouts, plugins and `errorHandler`.
- **The lifecycle on the desktop.** The app is in the background while its first window is minimized or hidden, or, with `DesktopOptions(background = DesktopBackground.UNFOCUSED)`, while none of its windows has the focus. The recorder emits the lifecycle events, reads nothing in the background and takes a checkout after the return.
- **The uploader on the desktop.** `RRMobileUpload.start(options, visitorStore, desktopOptions)` and the common calls `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta`. It sends over a WebSocket and by POST from a queue in memory, with Ktor's client, and keeps the rules of [`specs/api/uploader.md`](../../specs/api/uploader.md): the recording ID and the session timeout, the numbering, the metadata, the calls kept before the recording starts, the queue limit and the redirects. `VisitorStore.preferences(name)` and `VisitorStore.file(folder)` say where the visitor ID is kept.
- **Pointers on the desktop.** A press and a release of a mouse button are touch interactions, and the way of the mouse is a mouse move, with a button down or not, as rrweb records it, each with the wireframe under the pointer. The SDK listens to the mouse events of the window toolkit and changes none. `sampling.touchMove`, `sampling.touchMoveCallback` and `sampling.touchInteraction` hold. The converter writes a mouse as rrweb's mouse events, so a replay shows a cursor.
- **The web**, as a guest of rrweb, which records the page there (feature spec 015):
  - `RRMobile.record(options, web, emit)` and `RRMobile.recordAsFlow(options, web)` start rrweb with the converter's plugin. `emit` receives every event of the page, rrweb's and the canvas's, as an `RRWebEvent`: rrweb's own object under a Kotlin type;
  - `RRMobileUpload.start(options, web, emit)` starts rrweb's browser client with the plugin, which records and sends. The common calls of the uploader are the client's, and the recording's metadata says `eventFormat: rrweb`. `emit` is the client's own: it receives each event the client sends, as an `RRWebEvent`, with the number the client gave it;
  - `RRMobile.attach(options)` joins a recording that the page's own JavaScript started with `composePlugin()` from `@rrmobile/convert`;
  - `WebOptions` holds rrweb's own options for the HTML of the page that are plain data and record no pixel;
  - the canvas is read by the SDK's reader, masked, turned into rrweb events by the converter in the page, and added after the canvas element at its place and size. After each full snapshot of rrweb's the whole canvas is added again;
  - the HTML Compose keeps beside its canvas, with the screen's texts for screen readers and the field that takes typed text, is blocked in rrweb's recording;
  - a page with more than one Compose canvas has each of them recorded, as a guest with node IDs of its own, when each has an `RRMobileRoot`;
  - a Kotlin plugin's `observer` runs while rrweb records, in each way of starting, and what it reports is a plugin event of rrweb's under the plugin's name;
  - `addCustomEvent`, `addAnnotation` and `setScreenName` belong to the recording and to no canvas: an event added while no rrweb runs is kept, up to 1,000, and added when one starts.
- **The shared calls.** `takeFullSnapshot`, `setScreenName`, `addCustomEvent` and `addAnnotation` are in common Kotlin. They do their work on every target. On iOS they reach the iOS SDK's recording, also one that the app started in Swift. On the web `takeFullSnapshot` works where `RRMobile.record` started rrweb.
- **The reader**, in common Kotlin for iOS, the desktop and the web. It reads:
  - views with a background, a gradient, a border, rounded corners, also of different sizes, opacity, a clip, a rotation, a scale and an elevation, and the boxes of one node;
  - what a node draws in code with `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache`, as a drawing of paths;
  - texts with their style and line breaks, the parts that look different (spans), a link as a span with no address, inline content, a shadow, a text cut short as the screen showed it, and a text sized to fit its box;
  - text fields, with `text`, `textarea`, `search`, `password`, `email`, `number`, `tel`, `url` and `select` as kinds, from the keyboard the field asks for;
  - check boxes, switches, radio buttons, sliders and progress indicators, by what they say for accessibility, each holding what it draws; a `RangeSlider` as two sliders; a progress indicator with a still frame;
  - an image with the address `rrImageUrl` gives it, through `transformImageUrlFn`;
  - which text field has the focus: a change is a focus or a blur in the recording, on the desktop, on the web and on iOS, and `sampling.input` and `sampling.scroll` hold for what the reader finds;
  - scrolling views, and lazy lists as clipped views;
  - pictures drawn from paths, with their tint;
  - dialogs and popups, after the screen under them, and the scrim Compose draws behind a dialog, as a view of the scrim's color;
  - a Swing component as a placeholder labelled `native`.
- **Privacy**, in the reader. The markers `rrBlock`, `rrIgnore`, `rrMask` and `rrUnmask`, the selectors, the keywords and the patterns, the rule for passwords, and Compose's own mark for sensitive data.
- **The reading without text**, for a Compose release whose internal declarations the reader cannot use.

- **Screen names from the screen** (feature spec 013, rules 47 to 56). `RRScreenName(name)`, a composable of `record-compose`, names the screen when it enters the composition and when the name changes, on every target. The module `record-navigation` names each destination of a Navigation Compose controller by its route as the app declared it: `RRScreenNames(navController)` beside the `NavHost`, or `navController.recordScreenNames()` outside a composition. A `name` function gives another name, or `null` to keep the one the screen has.
- **Image addresses from Coil** (feature spec 013, rules 57 to 65). After `RRMobileCoil.install()`, of the module `record-coil`, the reader records the address of an `AsyncImage`, a `SubcomposeAsyncImage` and a painter from `rememberAsyncImagePainter`, on iOS, the desktop and the web. It reads the request through what Coil publishes. `rrImageUrl` wins where a picture has both, and on Android the marker gives the address.
- **A wrapper for web views** (feature spec 014, rules 57 to 69). `RRWebView(options, modifier, enabled, onReady) { content }`, a composable of `record-compose`, finds the `WebView` or `WKWebView` that the composable inside it shows, of any library, hands it to the native SDK's `recordWebView`, and calls `onReady` when the first page may load. It stops when it leaves the composition. On the desktop and the web it shows its content and calls `onReady` at once.
- **Changing events on the web** (feature spec 015, rules 66 to 72). `WebOptions.eventProcessor` takes each event as an `RRWebEvent`, rrweb's own and the canvas's, and returns one, before `emit` and before rrweb's browser client sends. When it throws, the error goes to `errorHandler` and the event is recorded unchanged. `RRWebEvent` has a public constructor and `RRWebEvent.fromJson`.

## What was checked

- 37 tests of the Android target, run on the development machine with no device. 28 are the recorder's common tests. The other 9 are of the layer over the Android SDK: every option, function, plugin, annotation and web view option that is handed to the Android SDK arrives as it was given, the defaults are the Android SDK's, and an event keeps the data the Android SDK made.
- The example app on an Android 10 emulator, started with `RRMobileUpload.start(application, options)`: the collector service received one recording made by the Android SDK and replayed it. It held the screens by the names shared code set, taps, typing, scrolls, a text masked by `rrMask`, images with the address `rrImageUrl` gave, a custom event, a timeline marker and a full snapshot asked for from shared code. Pause, resume, stop and a new start from shared code did what the Android uploader does. Its meta event said `platform: kmp`, `os: android` and `toolkit: compose`.
- The example app in a Chromium browser, on 2026-12-23, in each of the three ways to start:
  - with `RRMobileUpload.start`, the collector service received one rrweb recording from rrweb's browser client, numbered without a gap, and replayed the Compose screens at the place of the canvas: the home screen, the shop's login and the SDK section. It held the screen names shared code set, a custom event, a timeline marker, and a text masked by `rrMask` as stars. Pause and resume carried on under the same recording ID, and the canvas was added again after the new start;
  - an email and a password typed into Compose text fields were in Compose's own HTML in clear, and in no event of the recording;
  - with `RRMobile.record`, the app's log counted rrweb's events and the canvas's, and `takeFullSnapshot` gave rrweb's meta event and full snapshot and the canvas again;
  - with `RRMobile.attach` and a script of the page's own, bundled apart from the app with its own copy of the converter, the canvas joined rrweb's recording, and no plugin event reached `emit`.
- 27 tests of the converter's guest output and plugin, with a stand-in for rrweb and for a page, in `sdks/convert`.
- 145 unit tests on the desktop, 14 of them of the modules `record-navigation` and `record-coil`: the events and the comparing of readings, the pointer events and the wireframe under a point, the mouse of a real window, the privacy rules, the reader on real Compose screens, the lifecycle with a real window, the uploader's rules with a clock the test moves, and what the uploader really sends, to a backend on the same machine.
- The example app recorded on the desktop and replayed in the collector service: the shop's login screen and the catalog's graphics screen.
- The example app sent its recording to the collector service with the uploader, over the WebSocket. Minimizing its window gave the background event, the return gave the foreground event and a checkout, and quitting the app sent the close event before the process ended.
- The example app recorded a mouse that moved over its home screen, clicked the catalog's card and dragged over the catalog. The replay in the collector service showed the cursor's way and the click that opened the catalog, with rrweb's mouse events and no touch. The mouse events were made up by the check: no hand moved a mouse.
- The reader as a library of its own, used from the example app's build, reads the catalog's graphics screen in full on the iOS simulator and in a browser, with the same wireframes as on the desktop.
- The Android, iOS, desktop and web apps of `apps/kmp` build with the SDK in them.
- 45 tests of the iOS target, run in an iPhone simulator with no iOS SDK in them: what crosses to the iOS SDK and back, what a guest hands over (the whole screen first, then what changed, with the guest's ID range on every ID, and the native views with what the markers say), the options of a recording that Swift started, and attaching and detaching.
- On iOS, in a simulator on iOS 26.5, the example app started the iOS SDK's uploader from Kotlin and its recording reached the collector service: the meta event, full snapshots, the screen names shared code set, touches, a custom event, a timeline marker and a full snapshot asked for in Kotlin, a pause and a resume under the same recording ID, and each event at a Kotlin `emit`. Started in Swift instead, the recording took the screen names, the custom event and the marker from shared code.
- On iOS, in the same simulator, on 2026-12-23, with the Compose screens joined:
  - started from Kotlin, the recording said `platform: kmp` and `os: ios`, and the collector service replayed the Compose screens: the catalog's text screen, its SDK controls, its overlays and its screen of content with no structure;
  - started in Swift with `RRMobile.attach()` called in Kotlin, the first full snapshot held the Compose screen, the meta event said `toolkit: compose`, and a value typed into a Compose text field was masked by the options given in Swift;
  - a tap on a Compose text had the ID of its wireframe, a tap on a `UIView` inside the Compose screen the ID of the wireframe the iOS SDK read for it, and a drag gave scroll events for the Compose list;
  - a `UILabel` and a SwiftUI card inside a Compose screen were replayed in their places, with their texts;
  - `https://example.com` in a `WKWebView` inside a Compose screen, handed to `recordWebView`, was a `web` wireframe with the page's events;
  - an `AlertDialog` was recorded in front of its screen, a tap on its button had the ID of the button's wireframe, and the dialog left the recording when it closed;
  - a Compose card inside a SwiftUI screen was recorded between the SwiftUI views around it, and its text changed in the recording after a tap.

## What is not built yet

- **On iOS:**
  - a recording that starts while the app is launching can begin before Compose has drawn its first frame: the iOS SDK waits 300 ms for a guest. In the simulator, with a debug build, the Compose screen reached a recording that Kotlin started 15 to 50 ms after its first full snapshot, as a UI change, and the first meta event did not name `compose`. A release build on an iPhone is not measured;
  - the reader masks and compares on the main thread, where it also reads. What that costs on a device is not measured;
  - a web view in a Compose screen is recorded when it is inside `RRWebView` or the app hands it to `recordWebView`: the face does not have the iOS SDK's calls for a web view inside a guest's view. After its first two seconds `RRWebView` looks again on iOS only when it is laid out itself, so a web view that a library makes later than that, with no layout of the wrapper, is not found. The example app's bundled pages have a scheme of the app's own, which is no origin a recording can list, so the replay shows a placeholder for them;
  - a pattern or a selector that the other language's engine does not take matches everything there, and is reported and logged: a mask pattern masks every text, a selector takes everything that has an identifier;
  - a Kotlin `eventProcessor` is not called for a recording that Swift started, and is reported: such a recording's plugins are set in Swift;
  - a recording that Kotlin started and Swift code stopped leaves the Compose screens attached until Kotlin stops it too. A recording that Swift starts meanwhile is read with its own options;
  - an app outside this repo, with the iOS SDK's released Swift package, was not tried: the example app takes it from this repo;
  - not checked: an iPhone, iOS 17 and 18, a release build, `recordAsFlow`, a Kotlin plugin, `maskTextFn` given in Kotlin, a popup, `rrBlock`, `rrMask` and `rrIgnore` around a native view (the tests cover what is handed over), a right-to-left screen, a rotation, an iOS SDK whose face has another number, an Xcode project without the Swift package (the Kotlin tests run with none, and cover what the calls do then), and what crossing costs for a Kotlin `emit`.
- **On the web:**
  - an app outside this repo, with the converter from npm, was not tried: the example app takes it from `sdks/convert`;
  - `RRMobile.takeFullSnapshot` reports an error where rrweb's browser client or the page started rrweb: neither offers the call to the SDK;
  - a Kotlin plugin's `eventProcessor` is not called, and is reported: the events are rrweb's own objects, which `WebOptions.eventProcessor` takes. `UploadOptions.emit` is not called either: the web's `emit` is an argument of `start`;
  - the Kotlin tests of the web target run in Node, with the converter's real plugin and a stand-in for rrweb. No test runs rrweb's browser client, which does nothing without a page;
  - not checked: Firefox and Safari, a production build, a canvas that does not fill the page, a page that scrolls, an HTML element over the canvas, scrolling and dialogs inside the canvas, rrweb's checkouts by time or count, the browser client starting rrweb anew after the page was frozen, a tab opened in the background, `WebOptions` beyond its defaults, `recordAsFlow`, and what a reading and its conversion cost.
- **The uploader's own code** is common Kotlin with Ktor, in the source set `ktorMain`, and only the desktop uses it. On Android and iOS the native SDK's uploader sends.
- **On Android:**
  - `UploadOptions.domain` is not used: the Android SDK gives the app's ID;
  - an app outside this repo, with the Android SDK from Maven Central, was not tried: Gradle builds it from `sdks/android` here;
  - not checked: Android 17, a real device, a release build shrunk by R8, `recordWebView`, `recordAsFlow` and a plugin in a running app, and an app that starts the Android SDK itself and uses the shared calls.
- **On the desktop:** what the reader costs. A pointer in a dialog that is a window of its own, a real mouse in a hand, a touch screen and a pen were not checked. A dialog that is a window of its own, and a Swing component, are written and were not checked. `DesktopBackground.UNFOCUSED` is written and was not checked.
- **In the reader:**
  - drawing code that draws text or a bitmap, or that takes the platform's own canvas or a graphics layer: that part is left out, and a node that drew nothing else is a placeholder;
  - where a text that does not wrap was cut by its ellipsis: it is recorded in full and cut off at the edge of its box;
  - the graphics layer a layout modifier places its content in;
  - a shape that is no rounded rectangle is a rectangle, as on Android;
  - not checked in a running app: spans, inline content, the input kinds, `rrImageUrl` with an image library, a `RangeSlider`, and the still frame of a progress indicator on iOS and the web. The desktop tests cover them.
- **Not checked in the uploader:** a backend reached over TLS or through a proxy, a network that goes away and comes back while the app runs, and a packaged app.
- **In the four features built last:**
  - `RRScreenName` sets a name and takes none back: a screen that stayed composed under a dialog, a sheet or another screen is not named again when the user returns to it;
  - on Android `RRWebView` knows its web view by its place, the first one whose middle lies inside the wrapper, so with web views that overlap it can take one the app did not wrap: such an app calls `recordWebView` itself;
  - the Coil module reads nothing on Android, where the Android SDK reads the screen: the marker gives the address there;
  - not checked: `RRWebView` inside a node with `rrBlock`, with `enabled = false` and with options that change, in a running app (the desktop tests cover the wrapper with a stand-in for the web view); a web view of a library, such as a multiplatform web view composable, where the app's own was used; a Coil release other than 3.6.0 and 3.7.0; the Coil module on the desktop in a running app (its tests run the real reader there); `recordScreenNames` outside a composition and a route that is a class, in a running app; a processor with rrweb's browser client beyond the meta event.
- **A newer Compose,** on 2026-12-25: the example app on Compose Multiplatform 1.14.0-alpha01, with the SDK built with 1.13.0, was recorded in full on iOS, in a simulator, and on the web, one or two screens on each. On the desktop 67 of the 68 tests of the readers passed: the container of a Material text field was not found as a drawing. With a declaration taken away, the app kept running on all three and the recording had no text.
- **Not checked at all:** the catalog's rows compared with what the Android SDK records of them; a real device.

- The four features above, on 2026-12-23, in the example app, with the recordings read in the collector service:
  - `RRWebView` around the catalog's website row and its full page, on an Android 10 emulator and in a simulator on iOS 26.5: each web view was a `web` wireframe, `https://example.com` was recorded from its first page, loaded in `onReady`, and leaving the full page gave a web page event with `left: true`;
  - the screen names of Navigation Compose's routes, such as `catalog/no-structure/website`, and of the shop's screens, which name themselves with `RRScreenName`, on Android, iOS, the desktop and the web;
  - the shop's pictures, which Coil loads and which carry no marker outside Android, had their addresses in the recording on iOS (32 images) and on the web (12 addresses); on Android the marker gave them (30 images);
  - on the web, a processor that cuts the query string off the page's address in rrweb's meta events: no meta event held it, also after rrweb started anew with a made-up query string in the address.

## Build and test

From this folder, with Android Studio's JDK as `JAVA_HOME`:

```sh
./gradlew :record:jvmTest :record-compose:jvmTest :upload:jvmTest :record-navigation:jvmTest :record-coil:jvmTest
./gradlew :record:testAndroidHostTest :upload:testAndroidHostTest
./gradlew :record:iosSimulatorArm64Test :upload:iosSimulatorArm64Test
./gradlew :record-compose:compileKotlinIosSimulatorArm64 :record-compose:compileKotlinWasmJs :record-compose:compileAndroidMain :upload:compileKotlinIosSimulatorArm64 :upload:compileAndroidMain
./gradlew :record-navigation:compileKotlinIosSimulatorArm64 :record-navigation:compileKotlinWasmJs :record-navigation:compileAndroidMain :record-coil:compileKotlinIosSimulatorArm64 :record-coil:compileKotlinWasmJs :record-coil:compileAndroidMain
./gradlew :record:wasmJsNodeTest :upload:wasmJsNodeTest
```

The first runs the unit tests, on the desktop. Two of them open a window, and do nothing on a machine with no screen. The second runs the tests of the Android target, on the development machine and with no device. The third runs the tests of the iOS target in an iPhone simulator, on a Mac with Xcode: they have no iOS SDK in them, and test what is handed to it and what the calls do without it. The fourth and the fifth compile the other targets; `:record:compileKotlinWasmJs :upload:compileKotlinWasmJs` compiles the web target. The sixth runs the tests of the web target in Node, with no browser. It needs the converter of this repo packed first, `pnpm --filter @rrmobile/convert pack:local` from the repo root, which the build names in place of the unpublished release. `wasmJsTest` and `allTests` also run the tests in a browser, which needs Chrome. To see a recording, run the example app on Android, on iOS, on the desktop or on the web: [`apps/kmp/README.md`](../../apps/kmp/README.md#recording).

On Android the SDK names the Android SDK by its published address, `io.rrmobile.android`. `settings.gradle.kts` includes `sdks/android` as a build, so Gradle builds it from its sources in place of a release, here and in an app that includes this build.

## Lint and format

Two tools check the code of every module and every target, both with their defaults, and CI runs them:

- [ktlint](https://ktlint.github.io) says how the code and the build scripts are laid out. `./gradlew ktlintFormat` lays it out, and prints the few places it cannot fix itself.
- [detekt](https://detekt.dev) finds what is known to go wrong in Kotlin code, such as a function that is too complex. It reads the Kotlin code only, not the build scripts.

```sh
./gradlew ktlintFormat
./gradlew ktlintCheck detekt
```

What is not a default is in `.editorconfig` and `detekt.yml`: a composable function may have a name like a class, and only ktlint checks the length of a line.

What detekt found in the code when it was added is listed in the module's `detekt-baseline.xml`, and does not fail. Do not add to those lists: fix what a change brings, or suppress it in the code with `@Suppress("RuleName")` and a reason. After fixing something that is listed, take it out with `./gradlew detektBaseline`, and check that the list only got shorter.

## The public API

What an app can call is written in `api/` in each module: a file for Android, one for the desktop, and one, `*.klib.api`, for iOS and the web. `./gradlew checkKotlinAbi` fails when the code no longer matches. Run it on a Mac: Linux cannot build the iOS part, and fails. CI runs it on a Mac, and on Linux compares the files for Android and the desktop. After a change that is meant, write the files again on a Mac, which can build every target, and commit them with the change:

```sh
./gradlew updateKotlinAbi
```

What is marked `@RRMobileInternalApi` is left out of the files.

## Release

A release is a tag `kmp-v<version>` on `main`, for the five artifacts and the BOM at once. Maven Central never replaces a published version, so a mistake is fixed by the next version.

1. Release what the artifacts depend on, if it is not out: the Android SDK at `rrmobileAndroid` and the converter at `rrmobileConverter`, both in `gradle/libs.versions.toml`. Release the iOS SDK the release was checked with too: an app adds its Swift package itself.
2. Change the version with `pnpm release:version kmp <version>`, from the repo root. It also closes the [changelog](CHANGELOG.md). It is `VERSION_NAME` in `gradle.properties`, which Gradle also writes into the code. The command also pins the Android SDK's version in this repo. Merge the change to `main`.
3. The project owner pushes the tag. A tag is never moved or deleted.
4. The [`kmp-release`](../../.github/workflows/kmp-release.yml) workflow checks that the tag names the version and points at a commit on `main`, and that the Android SDK is on Maven Central and the converter on npm. It runs the tests of [`kmp-sdk`](../../.github/workflows/kmp-sdk.yml) and, for iOS, of [`kmp-ios`](../../.github/workflows/kmp-ios.yml), then builds the artifacts for the four targets on a Mac, signs them and uploads them to the Central Portal.
5. The project owner publishes the upload by hand in the Central Portal, under Deployments.

The workflow runs in the GitHub environment `maven-central`, with the secrets of the Android SDK's release ([`sdks/android/README.md`](../android/README.md#release)). In the repository's settings that environment is limited to tags, and takes `kmp-v*` beside `android-v*`.

To see what a release holds, publish into a folder of your own, unsigned:

```sh
./gradlew publishToMavenLocal -PsignAllPublications=false -Dmaven.repo.local=/tmp/rrmobile-kmp-maven
```

Each artifact is published as one module for common code and one for each target, such as `record-android`, `record-jvm`, `record-iosarm64`, `record-iossimulatorarm64` and `record-wasm-js`. Gradle picks the one an app's target needs.

## Add it to an app

```kotlin
// build.gradle.kts of the shared module
kotlin {
    sourceSets {
        commonMain.dependencies {
            // An app that shares only logic adds io.rrmobile.kmp:record in place of record-compose.
            implementation("io.rrmobile.kmp:record-compose:0.2.0")
            implementation("io.rrmobile.kmp:upload:0.2.0")
        }
    }
}
```

- **One version:** the next release comes with a BOM. An app then names the version once, and leaves it out of the other lines:

  ```kotlin
  implementation(project.dependencies.platform("io.rrmobile.kmp:bom:<version>"))
  implementation("io.rrmobile.kmp:record-compose")
  implementation("io.rrmobile.kmp:upload")
  ```

- **Versions:** an iOS or web app needs Kotlin 2.4.21 or newer. Gradle raises a Compose Multiplatform older than 1.13.0 to that.
- **Android:** the app compiles against Android 37.1:

  ```kotlin
  compileSdk {
      version = release(37) {
          minorApiLevel = 1
      }
  }
  ```

- **iOS:** the app targets iOS 17 or later. In Xcode, add the Swift package `https://github.com/rrmobile-io/rrmobile` at 0.2.0, with its products `RRMobileRecord` and `RRMobileUpload`. Without it the app runs, and the SDK reports that it found no iOS SDK and records nothing.
- **The desktop and the web** need nothing more.
- Put `RRMobileRoot` around the app's content, as the example for the web below does. On Android it does nothing.

## Using the SDK in an Android app

```kotlin
class MyApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        RRMobileUpload.start(
            this,
            UploadOptions(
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
    RRMobileUpload.start(
        UploadOptions(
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
- The SDK names its npm packages by a range. The app's own lock file, `kotlin-js-store/wasm/yarn.lock`, holds the exact versions. The SDK's own tests of the web target are locked the same way, by `sdks/kmp/kotlin-js-store/wasm/yarn.lock`: a build that would change it fails, and `./gradlew kotlinWasmUpgradeYarnLock` rewrites it.

## Using the uploader in a desktop app

```kotlin
// On the thread that runs Compose, for example in the content of the first window.
RRMobileUpload.start(
    UploadOptions(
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

Text, the order nodes are drawn in, a gradient's colors, a vector picture's paths and the keyboard a text field asks for are only in declarations that Compose marks `internal`. The build of `record-compose` names Compose's `ui` modules and `foundation` as friend modules, the compiler option that lets a module's tests use the module's internal declarations. No source file turns the compiler's visibility check off, and nothing is read by reflection.

Every such use is in one file, `record-compose/src/skikoMain/kotlin/io/rrmobile/kmp/compose/internal/ComposeInternals.kt`. A Compose release that changes one of those declarations is found there. When you build with another Compose Multiplatform, change `BUILT_WITH` in that file with the version catalog.

On the web the code that talks to JavaScript is in `record/src/wasmJsMain`: `internal/Rrweb.kt` and `internal/Converter.kt` name what is imported from the npm packages, and `internal/WebAttachment.kt` is the guest. It makes no rrweb event itself: the converter does, in JavaScript.

The reader is in the source set `skikoMain`, which the iOS, desktop and web targets share. Android has none of it: the Android SDK reads the screen there, and the markers of `androidMain` are the Android SDK's.

How the reader is laid out, in `record-compose/src/skikoMain/kotlin/io/rrmobile/kmp/compose/internal/`: `Reader.kt` walks the tree and makes a wireframe of each node, and `ReadState.kt` is what its parts share during a reading. Each folder reads one thing:

- `boxes/`: the boxes of a node's modifiers, their style, and pictures;
- `controls/`: checkboxes, switches, sliders and progress indicators, and how far a view is scrolled;
- `drawing/`: what drawing code draws, as shapes and paths;
- `text/`: texts, their styles, and inputs with what was typed in them.
