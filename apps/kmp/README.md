# kmp

The Kotlin Multiplatform example app. Like [`android`](../android/README.md), [`ios`](../ios/README.md) and [`react-native`](../react-native/README.md), it has two parts: a realistic shop flow and a catalog of every element, with the same screens, sections and element IDs as the Compose side of `android` wherever Compose Multiplatform has an element with the same job.

It is one app for the four targets Compose Multiplatform runs on: Android, iOS, the desktop (JVM) and the web (Wasm). The screens are written once, in Kotlin, with Compose Multiplatform and Material 3. The iOS app starts in SwiftUI and also has a few SwiftUI screens of its own, so both kinds of Kotlin Multiplatform app are here: shared UI, and shared logic under a native UI.

**Status: the app is built, and it is recorded on every target.** The SDK for Kotlin Multiplatform, [`sdks/kmp`](../../sdks/kmp/README.md), records on the desktop itself, through the Android SDK on Android, through rrweb on the web and through the iOS SDK on iOS, where the Compose screens join that SDK's recording. See [Recording](#recording).

- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app

| Part           | What it has                                                                                                                                                                                                                             |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home           | Two entry cards: Shop and Catalog. The headline names the target the app runs on                                                                                                                                                        |
| Shop           | The eleven screens, SHP-01 to SHP-11, with the same fake data and the same flow as the shop of `android`                                                                                                                                |
| Catalog        | The same 16 sections, with 195 rows. A row that `android` has keeps its ID, such as `TXT-04`. A row only this app has carries a K, such as `NAV-K01`. A row a target cannot show stays in the list and says why, in a "Not on …" notice |
| Settings sheet | Light, dark and system theme; the expressive theme; dynamic color (Android only); right-to-left layout; font scale                                                                                                                      |
| SwiftUI (iOS)  | The app's root, a screen with a Compose card between SwiftUI views (NAV-K02), the bag drawn in SwiftUI from the shared shop data (NAV-K03), the native screen of NAV-21, and a SwiftUI card inside a Compose screen (PLC-K01)           |

Log-in is pretend: any email with an @ and a password of 6 or more characters works, and the shop then shows the same fake customer. At payment, "Use the test card" fills the well-known test number 4242 4242 4242 4242. No order is sent anywhere.

### What differs from `android`

- **Rows only this app has:** PLC-K01 (a SwiftUI view inside Compose), PLC-K02 (Compose resources: vector XML, PNG, SVG), NAV-K01 to NAV-K03 (Compose and SwiftUI in one app), NAV-K04 (desktop windows, menu bar and tray), NAV-K05 (the browser's address and back button), SCR-K01 (desktop scrollbars), OVL-K01 and OVL-K02 (desktop context menu and tooltip) and GES-K01 (mouse hover, right click and wheel).
- **Rows left out:** PLC-02 (an XML layout with view binding) and PLC-09 (a fragment). They are Android View rows with no counterpart here.
- **Rows on Android only:** LAY-15 (ConstraintLayout), GFX-06 (animated vector drawable), GFX-13 (external surfaces) and GES-11 (system gesture areas). The other targets show a notice.
- **Content with no structure** uses each target's own view: an Android View, a UIKit view, a Swing component or an HTML element (PLC-01); `WebView`, `WKWebView` or an `<iframe>` (PLC-03, PLC-10); Google Maps or Apple Maps (PLC-04); Media3, `AVPlayer` or `<video>` (PLC-05); CameraX or `AVCaptureVideoPreviewLayer` (PLC-06). The desktop has no web view, map, video or camera, and the web has no map or camera: those rows show a notice.

## Layout of the code

```text
shared/        the whole app: catalog, shop, settings, theme. One Gradle module for all four targets
  src/commonMain     the screens, and the Compose resources (icons, pictures, bundled pages, the video clip)
  src/androidMain    what only Android has: Views, WebView, Media3, CameraX, Google Maps
  src/iosMain        what only iOS has: UIKit views, WKWebView, AVPlayer, MapKit, and what the SwiftUI shell calls
  src/jvmMain        what only the desktop has: Swing views, scrollbars, tooltips, context menus
  src/wasmJsMain     what only the web has: HTML elements, the browser's address
androidApp/    the Android application: activity, manifest, launcher icon
iosApp/        the Xcode project: the SwiftUI app around the shared code
desktopApp/    the desktop application: windows, menu bar, tray icon
webApp/        the web application: index.html and the entry point
```

A file with code for one target is named after its common file: `Video.kt` in `commonMain`, and `Video.android.kt`, `Video.ios.kt`, `Video.jvm.kt` and `Video.wasmJs.kt` beside it in the target folders.

The application ID is `io.rrmobile.demo.kmp` on Android and iOS, which differs from the other example apps', so all of them can be installed on one device.

## Versions

Set in `gradle/libs.versions.toml` and `gradle/wrapper/gradle-wrapper.properties`.

| Component                          | Version                                             |
| ---------------------------------- | --------------------------------------------------- |
| Kotlin and Compose compiler plugin | 2.5.0                                               |
| Compose Multiplatform              | 1.13.0, with Material 3                             |
| Android Gradle plugin              | 9.5.3                                               |
| Gradle                             | 9.6.0                                               |
| Navigation Compose, Navigation 3   | 2.10.0 and 1.2.0, the multiplatform builds          |
| Material 3 adaptive                | 1.3.0                                               |
| Coil, over Ktor                    | 3.7.0 and 3.6.3                                     |
| Vico (charts), Compottie (Lottie)  | 3.4.0 and 2.4.0                                     |
| Media3, CameraX, Maps for Compose  | 1.11.2, 1.7.0 and 9.0.1, on Android only            |
| Minimum Android version            | Android 7 (API 24); compiled against API 37.1       |
| Minimum iOS version                | iOS 17, on arm64 devices and Apple silicon machines |

Kotlin is newer here than in `sdks/android` and `apps/android`, which use 2.4.10. Compose Multiplatform 1.13 needs Kotlin 2.4.20 or newer for the web, and Coil 3.7.0 is built with Kotlin 2.5.0. The SDK in `sdks/kmp` is built with Kotlin 2.4.21 and Coil 3.6.0, so that apps on Kotlin 2.4 can use it.

## Build and run

The folder has the Gradle wrapper. Run every command from `apps/kmp`. `JAVA_HOME` must point to JDK 17 or newer; on a Mac, Android Studio's JDK is at `/Applications/Android Studio.app/Contents/jbr/Contents/Home`. The first build downloads the Kotlin/Native compiler and, for the web, Node.js and the web build tools.

### Android

Needs the Android SDK, from `local.properties` or `ANDROID_HOME`.

```bash
./gradlew :androidApp:installDebug
```

`:androidApp:assembleDebug` only builds; the APK is written to `androidApp/build/outputs/apk/debug/`. `:androidApp:assembleRelease` builds the release APK, to `androidApp/build/outputs/apk/release/`. It is signed with the machine's debug key, so it installs anywhere; the app is never published. It is not shrunk by R8.

The store locator and PLC-04 show a map only when a Google Maps key is set. Without one the app builds and runs, and they show a "No map key" notice. To show the map, add a Maps SDK for Android key to `apps/kmp/local.properties`, which is never committed:

```properties
MAPS_API_KEY=your-key
```

### iOS

Needs a Mac with Xcode 26. Open `iosApp/iosApp.xcodeproj` and run the `iosApp` scheme on a simulator. The project's first build phase runs Gradle to build the shared code as a framework, so there is no step to do by hand. Xcode does not pass the shell's `JAVA_HOME` on; the build phase falls back to Android Studio's JDK. The project takes the iOS SDK from this repo as a local Swift package, the `Package.swift` at the repo root, and links its product `RRMobileUpload`.

From the command line:

```bash
xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

The project has no signing team. To run on a phone, pick your team in Xcode and do not commit it. The link step warns about one duplicate symbol in the Lottie library and about ICU data built for a newer simulator; both come from libraries and the app runs.

### Desktop

```bash
./gradlew :desktopApp:run
```

The window opens in a phone's shape and can be resized. `:desktopApp:assemble` only builds.

### Web

```bash
./gradlew :webApp:wasmJsBrowserDevelopmentRun
```

This serves the app and opens it in a browser. `:webApp:wasmJsBrowserDevelopmentExecutableDistribution` writes the files to `webApp/build/dist/wasmJs/developmentExecutable/`, which any static server can serve. The app needs a browser with WebAssembly garbage collection: a current Chrome, Firefox or Safari.

The web app needs the converter of this repo, packed as it would be published. Before the first build, and after a change in `sdks/convert`, run from the repo root:

```bash
pnpm install
```

```bash
pnpm --filter @rrmobile/convert pack:local
```

The app uses the converter as it is in this repo, not the one on npm: `build.gradle.kts` points Yarn at `sdks/convert/build/package`, and a build without it stops and says so.

Two of the Kotlin libraries bring an npm package each, and the SDK brings rrweb's recorder, rrweb's browser client and the converter. Kotlin's Gradle plugin installs them with the Yarn it brings. `kotlin-js-store/wasm/yarn.lock` locks them and is committed; a build that would change it fails. After a library update changes what is needed, `./gradlew kotlinWasmUpgradeYarnLock` rewrites the file.

### Test links

A check can open one screen directly: `shop`, `catalog`, or `catalog/<CODE>` with a section's code, such as `catalog/TXT`. Only these names are accepted; anything else opens the home screen.

| Target  | How                                                                                                                                         |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| Android | `adb shell am start -n io.rrmobile.demo.kmp/.MainActivity --es rrmobileOpen catalog/TXT`, or the link `rrmobiledemo-kmp://catalog/TXT`      |
| iOS     | `xcrun simctl launch booted io.rrmobile.demo.kmp -rrmobileOpen catalog/TXT`, or the link `rrmobiledemo-kmp://catalog/TXT`                   |
| Desktop | `./gradlew :desktopApp:run --args="catalog/TXT"`                                                                                            |
| Web     | Load the page with the name after the `#`, such as `http://localhost:8080/#catalog/TXT`. Changing the `#` of an open page does not navigate |

## Recording

The app uses the SDK from `sdks/kmp` by local path: `settings.gradle.kts` includes its build, so Gradle builds the SDK with the app.

On Android, on the desktop and on the web the app records from its start and sends the recording to the [collector service](../collector-service/README.md) at `http://localhost:4100`, with the SDK's uploader. Start the service first, run the app, and the recording appears in the service's admin UI.

A build can name another collector service for every target, with the Gradle property `COLLECTOR_URL`:

```bash
./gradlew :webApp:wasmJsBrowserDistribution -PCOLLECTOR_URL=https://collector.example.com
```

The address is `http` or `https`, a host and at most a port, with no path. `shared/build.gradle.kts` writes it into the app, and `sdk/Recording.kt` reads it. On Android it wins over `COLLECTOR_URL` in `local.properties`, and `-PMAPS_API_KEY=` in the same way builds an app with no map key. Xcode hands it to Gradle from the build setting of the same name, such as `COLLECTOR_URL=https://collector.example.com` at the end of the `xcodebuild` command.

On Android the SDK hands every call to the Android SDK, which Gradle builds from `sdks/android`. `AndroidRecorder` in `androidApp/` is the one place that starts the uploader. An emulator or a phone reaches the service through `adb reverse tcp:4100 tcp:4100`, which makes port 4100 of the development machine the device's own `localhost`. `COLLECTOR_URL` in `local.properties` names another address, such as `http://10.0.2.2:4100`; `res/xml/network_security_config.xml` allows plain HTTP to `localhost`, `127.0.0.1` and `10.0.2.2` only. The exported session is a file in the app's cache.

On the desktop `DesktopRecorder` in `desktopApp/` is the one place that starts the uploader. Three system properties change a run, for checks:

| Property              | What it does                                                                                                     |
| --------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `rrmobile.server`     | Where the events go, in place of `http://localhost:4100/recordings/{recordingId}/events/ws`                      |
| `rrmobile.includePii` | `true` records with `includePii`, which adds the visitor ID, the time zone and the screen's size to the metadata |
| `rrmobile.sessions`   | The folder of the exported session, in place of `rrmobile-kmp` under the system's folder for temporary files     |

The exported session is a file of one event per line, which is what the converter reads.

On the web rrweb records the page, and the SDK adds the Compose canvas to rrweb's recording. `WebRecorder` in `webApp/` is the one place that starts it. The SDK has three ways to start there, and the page's address picks one, for checks:

| Address                            | What it does                                                                                                                                         |
| ---------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| no `way`                           | `RRMobileUpload.start`: rrweb's browser client records the page and sends it to the collector service                                                |
| `?way=record`                      | `RRMobile.record`: the events stay in the page and feed the app's counters and its log (SDK-05). A full snapshot can be asked for (SDK-04)           |
| `?way=attach`                      | `RRMobile.attach`: the app waits for an rrweb that the page's own JavaScript starts with the converter's `composePlugin()`. A check adds that script |
| `?collector=http://localhost:4110` | Sends to another collector service on this machine than the one on port 4100. Any other address is not taken                                         |

The app's own navigation takes the `?` part out of the address once the page has loaded, so a reload needs it again. The recording's metadata says `eventFormat: rrweb`, so the collector service keeps it as it is and replays it with no conversion.

On iOS the iOS SDK records and sends, and the SDK for Kotlin Multiplatform starts it: `RrmobileKmpApp` calls `startRecording` in the shared code's `IosRecorder.kt`, which calls `RRMobileUpload.start`. A simulator reaches the collector service on the Mac as `localhost`. Two launch arguments change that for a check:

```bash
xcrun simctl launch booted io.rrmobile.demo.kmp -rrmobileCollector http://localhost:4110 -rrmobileWay swift
```

`-rrmobileCollector` names a collector on this machine at another port; any other address is not taken. With `-rrmobileWay swift` the shell starts the iOS SDK's uploader in Swift, as an app that shares only logic does, the shared code calls `RRMobile.attach()` so that the Compose screens join that recording, and its screen names, custom events and markers go there too. Either way the Compose screens are in the recording, with the native views inside them in their places. The website of PLC-10 is handed to `RRMobile.recordWebView` and recorded. The bundled pages of PLC-03 are not: on iOS they have a scheme of the app's own, which is no origin a recording can list, so the replay shows a placeholder for them. The live event log (SDK-05) counts what a Kotlin `emit` receives, so it stays empty when Swift started the recording.

What is in place on every target:

- **One place per target to start recording.** `KmpApplication` on Android, `RrmobileKmpApp` in `iosApp/` on iOS, and `main` in `desktopApp/` and `webApp/`. Each calls the SDK's `start` of its target. Shared code never starts a recording.
- **One object for everything else.** The screens talk to `sdk/Recording.kt` in the shared code: custom events, pause, resume, stop, markers on the timeline and the exported session. It calls the SDK's shared calls, which do their work on every target.
- **The root and the markers.** `RRMobileRoot` is around the app's content in `RrmobileApp.kt`. `rrMask`, `rrUnmask`, `rrBlock` and `rrImageUrl` in `sdk/Markers.kt` are the SDK's modifiers. On Android they are the Android SDK's. The screens carry them where `android` does.
- **Screen names.** `sdk/ScreenNames.kt` names the screens with the SDK's two helpers: `RRScreenNames` beside the `NavHost` names each destination of Navigation Compose by its route, and the shop, on Navigation 3, names each screen from inside it with `RRScreenName`.
- **Pictures from Coil.** `Recording` calls `RRMobileCoil.install()` once, so the SDK reads the address of the shop's pictures from Coil by itself on iOS, the desktop and the web. On Android the marker still gives it (`rrCoilImageUrl` in `sdk/Markers.kt`), and the catalog's pictures carry `rrImageUrl` on every target.
- **The web view.** The catalog's website row (PLC-10) and its full page are inside the SDK's `RRWebView`, through `sdk/WebViews.kt`, and load their first page when it says it is ready. On the desktop and the web the wrapper only shows its content.
- **An event processor on the web.** `WebRecorder` gives `WebOptions` a processor that cuts the query string off the page's address in rrweb's meta events, and a demo token off its fragment.

### Demo mode

The live demo of www.rrmobile.io runs this app on a phone in the browser, and its web build in a frame of the page. The website passes the app a one-time token, `rrmobileDemo`:

| Target  | Where the token is                                   | Who reads it                                        |
| ------- | ---------------------------------------------------- | --------------------------------------------------- |
| Android | A string extra of the launch intent                  | `MainActivity`                                      |
| iOS     | A user default                                       | `startRecording` in `IosRecorder.kt`, in Kotlin     |
| Web     | The fragment of the address, `#rrmobileDemo=<token>` | `main` in `webApp`, before the recording is started |

`sdk/DemoMode.kt` in the shared code then does what the other example apps do:

1. A token is 32 lowercase hex characters. Any other value is ignored, and without one the app is unchanged.
2. With a token, the app opens the shop and puts the token in the recording's metadata as `demo`, through the uploader's `addMeta`. The website finds the visitor's own replay by it. On the web the token is taken out of the page's address before rrweb reads it, so the recording does not hold it there.
3. After 30 seconds on a phone, and 2 minutes on the web, where no phone is rented for the visitor, the app stops recording and says "Time's up. Your replay is on www.rrmobile.io." (`ui/components/DemoNotice.kt`). The website's config holds the same two lengths, so a change to one changes both.

The desktop app has no demo mode. To try it without the website, start the app with a token of your own:

```bash
adb shell am start -n io.rrmobile.demo.kmp/.MainActivity --es rrmobileDemo 0123456789abcdef0123456789abcdef
```

```bash
xcrun simctl launch booted io.rrmobile.demo.kmp -rrmobileDemo 0123456789abcdef0123456789abcdef
```

On the web, open the app with the token after a `#`, such as `http://localhost:8080/#rrmobileDemo=0123456789abcdef0123456789abcdef`.

The catalog's notes say what the SDK is to do with each row, as they do in `android`; read them as the plan, not as what happens now. [`sdks/kmp/README.md`](../../sdks/kmp/README.md) lists what the SDK records today.

## What was checked

On 2026-12-23, by the one who built it. Every target builds from the command line with no warning from the Kotlin compiler.

| Target  | Where                                                   | What                                                                                                                                                                                                                                        |
| ------- | ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Android | An Android 10 (API 29) emulator                         | All 16 catalog sections opened and scrolled to the end, with no crash; a look at every screen of five of them (text, text input, layout, navigation, content with no structure). Shop: home, product, bag, profile and search               |
| iOS     | An iPhone simulator on iOS 18.5                         | All 16 catalog sections opened, with no crash. Scrolled through: content with no structure (native views, web view, map, video, chart, website, SwiftUI card). The two SwiftUI screens. Shop: home, product, bag, checkout address, typing  |
| Desktop | macOS, in a window whose painting was saved to pictures | All 16 catalog sections opened and scrolled, and the shop's log-in screen, with no error. Looked at: content with no structure and navigation. The app's own window with its menu bar, tray icon and extra windows started without an error |
| Web     | A Chromium browser                                      | All 16 catalog sections opened by their link, with no error in the console. Looked at: content with no structure (HTML elements and the frame), navigation, and the shop's log-in and home screens                                          |

Not checked: Android 17 and tablets; an iPhone, and iOS 17 and 26; the desktop app on Windows and Linux; the desktop's menu bar, tray icon, extra windows, tooltips and context menu by hand; Firefox and Safari; dark theme, right-to-left and font scale on each target; the camera, which simulators do not have; the map with a real Google key; drag and drop, the share sheet and the file dialog; most of the shop beyond the screens named above on iOS, desktop and web.
