# android

The Android example app, for testing `sdks/android`. Its application ID is `io.rrmobile.demo`. It has two parts, a realistic shop flow and a catalog of every element, and each part is built twice: with Jetpack Compose, and with Android Views (XML layouts, AppCompat and Material Components). The home screen has a Compose and Views switch that picks the side. See [The Views side](#the-views-side).

**Status: all seven batches and the SDK: the whole shop, all 16 catalog sections, and recording with `sdks/android`.** Builds with no compiler warnings, checked with a build from nothing. Every part listed below was checked on Android 17 (API 37.1) and Android 10 (API 29) emulators: batches 0 to 4 on 2026-12-11, the four sections of batch 5 and the SDK on 2026-12-12, and the three sections of batch 6 on 2026-12-13.

- Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app

| Part           | What works                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Home           | Two entry cards: Shop and Catalog                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| Shop           | Every screen: login (SHP-01), sign-up (SHP-02), forgot password (SHP-03), home (SHP-04), product listing (SHP-05), search with filters and search by photo (SHP-06), product details (SHP-07), bag (SHP-08), checkout (SHP-09), profile and settings (SHP-10) and store locator (SHP-11). You can log in or continue as a guest                                                                                                                                                                                                                                                                                                            |
| Catalog        | The section list, and all 16 sections: Text (TXT-01 to TXT-13), Text input (INP-01 to INP-14), Buttons (BTN-01 to BTN-11), Selection controls (SEL-01 to SEL-10), Surfaces and containers (SRF-01 to SRF-11), Layout (LAY-01 to LAY-15), Lists and scrolling (SCR-01 to SCR-15), Navigation and app bars (NAV-01 to NAV-21), Overlays (OVL-01 to OVL-14), Progress and loading (PRG-01 to PRG-04), Images and graphics (GFX-01 to GFX-13), Animation (ANI-01 to ANI-10), Gestures and input (GES-01 to GES-11), Content with no structure (PLC-01 to PLC-10), Theme and conditions (THM-01 to THM-07), and SDK controls (SDK-01 to SDK-07) |
| Settings sheet | Light, dark and system theme; the expressive theme; dynamic color; right-to-left layout; font scale                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| SDK panel      | The state of the recording, with the pause, resume, stop and start buttons of SDK-01, a custom event button, and a button that opens the SDK controls section                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Recording      | The app records itself from the moment it starts and sends the recording to the collector service. See [Recording](#recording)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Demo mode      | Started by the website's live demo with a token: the app opens the shop, tags its recording with the token and stops after 30 seconds. See [Demo mode](#demo-mode)                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |

Log-in is pretend: any email with an @ and a password of 6 or more characters works, and the shop then shows the same fake customer. The bag starts with two items, so checkout can be tried at once. At payment, "Use the test card" fills the well-known test number 4242 4242 4242 4242. No order is sent anywhere.

## The Views side

The same shop and the same catalog, built with Views, so the SDK's recording of Views can be tried on what View apps really use. It was added on 2026-12-19 and is new: see what was checked at the end of this section.

| Part    | What it has                                                                                                                                                                                                                           |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Shop    | The eleven screens, SHP-01 to SHP-11, with the same fake data and the same flow as the Compose shop. It keeps its own bag, favorites and log-in, apart from the Compose shop's                                                        |
| Catalog | The same 16 sections with 271 rows. A row that is the counterpart of a Compose row has that row's ID, such as `TXT-04`. A row for a widget only Views have has a V in its ID, such as `TXT-V01`. Two Compose rows have no counterpart |

- **Stack:** AppCompat activities with fragments (plain fragment transactions, no Navigation component), Material Components with the Material 3 themes, XML layouts with view binding, `RecyclerView`, `ViewPager2` and `ConstraintLayout`. The catalog also shows the platform's own widgets and the deprecated ones old apps still have.
- **IDs:** a view's `android:id` is its row or screen ID in lowercase with underscores, such as `shp_01_email` and `txt_04_bold`. The SDK takes that name as the view's identifier.
- **Markers:** the privacy markers are written in XML as `android:tag="rr-mask"` and the like; row SDK-V03 shows all three ways to set one.
- **Images:** every network image is loaded by `ImageView.loadImage` in `views/ui/ViewsUi.kt`, which gives the SDK the image's address.
- **Settings:** the settings sheet is shared with the Compose side. A change of theme, direction or font scale builds the Views activities again, and every screen keeps its state.
- **Test links:** the Views activities are not exported. `adb shell am start -n io.rrmobile.demo/.MainActivity --es rrmobileOpen views/shop/home` opens a Views screen directly: `views/shop`, `views/shop/<screen>` or `views/catalog/<CODE>`, such as `views/catalog/TXT`. Only the screens in the app's own list are opened. `compose/catalog` and `compose/catalog/<CODE>` open the Compose catalog the same way.

What was checked on 2026-12-19: the app builds with no compiler warnings; every shop screen and catalog section was opened and scrolled through on Android 17 and Android 10 emulators while recording, with no crash and no error from the SDK; each screen was looked at by the one who built it, in light, dark and right-to-left, on one of the two Android versions.

## Open and run

1. Open the folder `apps/android` in Android Studio. Open this folder, not the repo root.
2. Let Gradle sync. Android Studio downloads Gradle and the libraries on the first sync.
3. Run the `app` configuration on an emulator or a phone with Android 7 or newer.

### What you need

| Tool                 | Version                                                                                                      |
| -------------------- | ------------------------------------------------------------------------------------------------------------ |
| Android Studio       | A release that supports Android Gradle plugin 9.5. If sync says the plugin is too new, update Android Studio |
| JDK                  | 17 or newer. Android Studio's bundled JDK is fine                                                            |
| Android SDK platform | API 37.1. If it is missing, Gradle installs it on the first build, as long as the SDK licenses are accepted  |

### Versions the project uses

Set in `gradle/libs.versions.toml`, `gradle/wrapper/gradle-wrapper.properties` and, for the SDK levels, `app/build.gradle.kts`.

| Component                                          | Version                                         |
| -------------------------------------------------- | ----------------------------------------------- |
| Android Gradle plugin                              | 9.5.3                                           |
| Gradle                                             | 9.6.0                                           |
| Kotlin and Compose compiler plugin                 | 2.4.10                                          |
| Compose BOM                                        | 2026.12.00                                      |
| Navigation Compose                                 | 2.10.2                                          |
| Navigation 3                                       | 1.2.2                                           |
| Material 3 adaptive navigation suite               | 1.5.0, set by the Compose BOM                   |
| Material 3 adaptive (adaptive, layout, navigation) | 1.3.0, set by the Compose BOM                   |
| Compose animation graphics                         | 1.13.1, set by the Compose BOM                  |
| Coil                                               | 3.7.0                                           |
| Media3                                             | 1.11.1                                          |
| CameraX                                            | 1.7.0                                           |
| Lottie for Compose                                 | 6.7.1                                           |
| ConstraintLayout for Compose                       | 1.1.2                                           |
| Maps for Compose                                   | 9.0.1                                           |
| Fragment Compose                                   | 1.9.1                                           |
| Compose UI view binding                            | 1.13.1, set by the Compose BOM                  |
| Vico (compose-m3)                                  | 3.4.0                                           |
| MPAndroidChart                                     | v4.0.1, from JitPack                            |
| Minimum Android version                            | Android 7 (API 24)                              |
| Compile SDK                                        | API 37.1. Compose 1.13, from this BOM, needs it |
| Target SDK                                         | API 37                                          |

Kotlin support is built into the Android Gradle plugin, so the project does not apply the `org.jetbrains.kotlin.android` plugin. The Kotlin serialization plugin is applied because Navigation 3 saves the shop's back stack.

MPAndroidChart is published on JitPack only. `settings.gradle.kts` adds JitPack for that one group, `com.github.PhilJay.MPAndroidChart`, so no other library can come from it. View binding is turned on for the XML layouts of PLC-02 and PLC-09.

### Permissions

- **INTERNET.** The shop loads its photos from the internet, and so do catalog rows GFX-03 and GFX-04. The SDK's uploader sends recordings to the collector service. Every photo URL is in one file, `shop/data/DemoImages.kt`; change its base URL and paths to use your own photos.
- **CAMERA.** Search by photo shows a live camera preview. The app asks for the camera on that screen, when you tap "Allow camera". No picture is taken or saved; the shutter returns fixed results. Catalog row OVL-14 asks for the same permission from its "Ask for the camera" button, only to show the system's permission dialog; it opens no camera. Catalog row PLC-06 asks for it from its "Start the camera" button and shows the live preview until "Stop the camera" or until the page is left.

On Android 10, if the shop's photos stay blank after you installed over an older build of this app, uninstall it and install again. That Android version applies a newly added permission only after a reinstall or a restart.

### Map key

The store locator shows a map only when a Google Maps key is set. Without one the app builds and runs, and the store locator shows a "no map key" notice above the list of stores. To show the map, add a Maps SDK for Android key to `apps/android/local.properties`, which is never committed:

```properties
MAPS_API_KEY=your-key
```

Then build again. Gradle passes the key to the manifest and sets `BuildConfig.HAS_MAPS_KEY`; no code changes.

## Recording

The app uses both modules of `sdks/android`: the recorder and the uploader. `settings.gradle.kts` includes the SDK's build by local path, so a change in `sdks/android` is in the next build of the app.

`RrmobileApplication` starts the uploader when the app starts, and the uploader starts the recorder. Every recording goes to the collector service of this repo. To see one:

1. Start the collector service on the development machine: `pnpm --filter collector-service dev`.
2. Give the emulator or the phone a way to reach it. Port 4100 of the machine becomes the device's own `localhost`:

   ```bash
   adb reverse tcp:4100 tcp:4100
   ```

3. Start the app and use it. Each event is sent as it is made, over the collector's WebSocket.
4. Open `http://localhost:4100` on the development machine and pick the recording. While it is arriving it opens in the **Live** view, which follows the app less than a second behind.

The forward lasts until the emulator restarts or `adb reverse --remove tcp:4100` is run. Without the collector service the app works as before: the uploader keeps up to 10 MB of events in memory, logs a warning under the tag `rrmobile`, and drops what does not fit.

To send recordings somewhere else, set the address in `apps/android/local.properties` and build again. The app adds `/recordings/{recordingId}/events/ws` to it.

```properties
COLLECTOR_URL=http://10.0.2.2:4100
```

`res/xml/network_security_config.xml` allows plain HTTP to `localhost`, `127.0.0.1` and `10.0.2.2` only. Any other address has to be HTTPS. On the Android 17 emulator an app cannot reach `10.0.2.2`, so use `adb reverse` there.

### What the app tells the SDK

All of it goes through one object, `sdk/Recording.kt`, or is a marker on a view, or is the SDK's `RecordedWebView` (PLC-03 and PLC-10). The app has no recording logic of its own.

| What                 | Where                                                                                                                                                                                                                                                                                                                                                                                                     |
| -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Screen names         | The recorder cannot see navigation inside one activity. `AppNavHost` gives it each route, such as `catalog/text`, and `ShopFlow` gives it each shop screen, such as `shop/bag`. `MainActivity` gives the name again when `SecondActivity` closes                                                                                                                                                          |
| Image addresses      | Every network image carries `rrImageUrl` with the address it was loaded from. On the Views side, `loadImage` takes it off when the load fails, so the replay shows an empty image box and not what the server answers.                                                                                                                                                                                    |
| Signed image address | `transformImageUrlFn` cuts the query string off every address, so the made-up token of GFX-04 is not recorded                                                                                                                                                                                                                                                                                             |
| Unmasked input       | The promo code field of the bag carries `rrUnmask` (decision 16). Every other input is masked, which is the SDK's default                                                                                                                                                                                                                                                                                 |
| Masked text          | The address and the card on the review step of the checkout carry `rrMask`. The profile's personal details carry no marker on purpose: only keyword and pattern masking can hide them                                                                                                                                                                                                                     |
| Blocked views        | The live event log (SDK-05) and the rates of the stress test (SDK-07) carry `rrBlock`. They change because of events, so recording them would add events without end                                                                                                                                                                                                                                      |
| Demo token           | In demo mode, `Recording.joinDemo` adds `demo` with the website's token to the recording's metadata ([Demo mode](#demo-mode))                                                                                                                                                                                                                                                                             |
| Custom events        | `add-to-bag` from the product page and `order-placed` from the checkout, and `demo-event` from the SDK controls                                                                                                                                                                                                                                                                                           |
| Web view             | The web view of PLC-03 is a `RecordedWebView` with `Recording.webViewOptions`, which lists the two origins of the bundled pages. The page and the frame inside it are recorded with rrweb. PLC-10 shows https://www.rrmobile.io with `Recording.websiteOptions`, which lists that origin only, so github.com, where its GitHub links go, is not recorded. The shop's size guide stays a `web` placeholder |
| Errors               | `errorHandler` writes the SDK's errors to the log under `rrmobile-app` and shows the last one in the SDK panel                                                                                                                                                                                                                                                                                            |

The API key the app sends, `public_key_android_compose`, is made up. The collector service stores it and does not check it.

### Demo mode

The live demo of www.rrmobile.io runs this app in Appetize, an emulator in the browser. The website passes the app a one-time token as the launch parameter `rrmobileDemo`, which Appetize hands to the app as a string extra on its launch intent. `sdk/DemoMode.kt` reads it in `MainActivity`:

1. A token is 32 lowercase hex characters. Any other value is ignored, and without the extra the app is unchanged.
2. With a token, the app opens the shop and puts the token in the recording's metadata as `demo`, through the uploader's `addMeta`. The website finds the visitor's own replay by it, and only the page that holds the token can.
3. After 30 seconds the app stops recording and says "Time's up. Your replay is on www.rrmobile.io." The visitor can go on using the app; nothing more is recorded. The website's config holds the same length, so a change to one changes both.
4. When the app starts again with the same token, as when the emulator restarts it, it records a new recording with that token.

To try it without the website, start the app with a token of your own:

```bash
adb shell am start -n io.rrmobile.demo/.MainActivity --es rrmobileDemo 0123456789abcdef0123456789abcdef
```

The demo build is the release build, made with `COLLECTOR_URL=https://collector.rrmobile.io`.

### Exporting a session

SDK-06 writes the current recording to a file, one wireframe-format event per line, which is what `sdks/convert` reads. The screen shows the path. Fetch it with:

```bash
adb pull /sdcard/Android/data/io.rrmobile.demo/files/
```

## Building from the command line

The folder has the Gradle wrapper, so no local Gradle install is needed. Run these from `apps/android`. `JAVA_HOME` must point to JDK 17 or newer, and `local.properties` or `ANDROID_HOME` to the Android SDK. On a Mac, Android Studio's bundled JDK is at `/Applications/Android Studio.app/Contents/jbr/Contents/Home`.

```bash
./gradlew assembleDebug
```

```bash
./gradlew installDebug
```

`installDebug` installs the app on the running emulator or the connected phone. The APK is written to `app/build/outputs/apk/debug/app-debug.apk`.

```bash
./gradlew assembleRelease
```

The release build is shrunk and optimized by R8, as an app in a store is, so the SDK is tried the way apps ship it. It is signed with the machine's debug key, so it installs anywhere; the app is never published. `./gradlew installRelease` installs it, and the APK is written to `app/build/outputs/apk/release/app-release.apk`. Checked on both emulators on 2026-12-14: the shop, the web view and the other rows of PLC, and the recording, with its styles and the page inside the web view.

## Layout of the code

```text
app/src/main/java/io/rrmobile/demo/
  MainActivity.kt, RrmobileApp.kt   entry point: settings, theme, navigation. AppFrame, in
                                    RrmobileApp.kt, is what every activity puts its content in
  RrmobileApplication.kt            starts recording when the app starts
  sdk/                              Recording.kt, the one place where the app calls the SDK
  navigation/                       routes and the navigation host (Navigation Compose)
  home/                             home screen
  shop/                             the realistic shop flow, one package per screen; its
                                    screens use Navigation 3 (ShopNavigation.kt)
  shop/data/                        the fake shop data, the fake account (ShopAccount.kt) and
                                    DemoImages.kt, every image URL
  shop/components/                  pieces shared by shop screens: tab bar, quantity stepper
  catalog/                          the section list, and one package per section
  catalog/components/               pieces every section uses: Element (one row), SectionPage
                                    (the page frame) and the demo parts in DemoParts.kt
  catalog/navigation/               the Navigation and app bars section. It also holds the
                                    app's second activity, SecondActivity.kt (row NAV-21)
  catalog/sdk/                      the SDK controls section and the stress test (SDK-07)
  catalog/gestures/                 the Gestures and input section
  catalog/unstructured/             the Content with no structure section: classic Views,
                                    a fragment, media and the two chart libraries
  catalog/theme/                    the Theme and conditions section
  settings/                         app settings and the settings and SDK sheet
  views/                            the Views side: its base activity, environment and test links
  views/ui/                         what its screens share: insets, loadImage, small helpers
  views/shop/                       the Views shop: one activity, one package per screen
  views/catalog/                    the Views catalog: one activity, one package per section
  views/catalog/components/         ElementView (one row), SectionFragment (the page frame)
  ui/theme/, ui/components/         colors, type, shapes, shared components
```

## Conventions

- Every catalog element is wrapped in `Element(id = "TXT-01", ...)`. The ID matches a row in `elements.md` and is also the element's test tag.
- A catalog section is one screen built with `SectionPage`, and its rows are in the order of `elements.md`. Parts inside a row have test tags that start with the row's ID, such as `BTN-05-small`.
- A row whose demo needs room of its own, such as a list, a drawer or a whole screen frame, draws it inside a `DemoFrame`: an outlined box of a fixed height. The other shared demo parts (`Block`, `ChoiceChips`, `DemoRow`, `DemoList`) are in `catalog/components/DemoParts.kt`.
- A row whose demo needs the whole window has an `OpenDemoButton` that opens the demo's own screen. These screens are routes under their section's route in `navigation/AppNavHost.kt`, such as `catalog/navigation/pane-scaffolds`. LAY-13, SCR-01, SCR-07, NAV-17, NAV-18 and NAV-19 work this way.
- The app has two activities. `MainActivity` holds everything except row NAV-21, which opens `SecondActivity` to show a screen change outside Compose navigation. Both put their content in `AppFrame`, and both read the settings from `AppSettingsHolder`, so the theme and the layout direction are the same in each. The settings are kept in memory and start again from their defaults in a new process.
- The catalog uses Navigation Compose and the shop uses Navigation 3 (decisions 6 and 12 in the plan). Row NAV-19 shows the same moves with each library: push, pop, replace, a stack per tab, a nested flow and a deep link. The deep link `rrmobile://demo/orders/7` is opened from a button; the manifest has no intent filter for it, so a link from outside the app does not open it.
- The carousels (SCR-09) and the long list (SCR-01) show the shop's product photos, so the catalog imports `ShopImage`, `DemoImages` and `ShopData` from the shop. The network pictures of GFX-03 and GFX-04 take their addresses from `DemoImages` too. No other catalog code depends on the shop.
- A row that opens something, such as a dialog, a menu, a sheet or a picker, writes what happened in a line of text under its buttons, such as "AlertDialog: Remove". The rows of the Animation section write their state the same way. These lines have test tags such as `OVL-01-result` and `ANI-01-state`.
- The four network pictures of the Images and graphics section are slots in `DemoImages.kt`: `catalog-photo-01`, `catalog-slow-01`, `catalog-missing-01` and `catalog-token-01`. GFX-03 loads its pictures with Coil's caches turned off, and the slow slot asks DummyJSON to hold the picture back for 3 seconds (`delay=3000` in its address), so the loading and placeholder states show on every load. The address of the missing slot does not exist, on purpose. The token and the user name in the address of `catalog-token-01` are made up, and the server ignores them.
- The bundled pictures of that section were made for this app: `res/drawable-nodpi/catalog_pattern.png` and `catalog_pattern_b.webp`, and the animated vectors `res/drawable/avd_check.xml` and `avd_plus_to_close.xml`.
- Everything that moves without end has a switch: the endless progress indicators and the waves of PRG-03 (one switch at the top of the Progress page), the loop of the animated vectors (GFX-06), the two external surfaces (GFX-13), the pulsing dot (ANI-06) and the loop of the Lottie animation (PLC-07). The video of PLC-05 plays and the camera of PLC-06 starts only when asked. With the switches off, a page changes only when it is touched.
- The `AndroidExternalSurface` of GFX-13 sits in a box with `clipToBounds()`. Without that clip the whole page is drawn blank on Android 10.
- Deprecated and experimental Compose APIs are shown on purpose (decision 2 in the plan). Each deprecated use has its own `@Suppress("DEPRECATION")` with a comment, so the build stays free of warnings and a new deprecation still shows up.
- Shop screens use test tags that start with their screen ID, such as `SHP-01-email`.
- All data is fake and fixed. No real brands, people or card numbers. Products are in `shop/data/ShopData.kt`; the customer, orders, stores and promo codes are in `shop/data/ShopAccount.kt`.
- The promo code field is not masked, on purpose (decision 16 in the plan): it carries `rrUnmask`.
- Only `sdk/Recording.kt` calls `RRMobile` and `RRMobileUpload`. Other code calls `Recording`, or puts a marker (`rrMask`, `rrUnmask`, `rrBlock`, `rrImageUrl`) on a view. A Compose screen imports the marker from `io.rrmobile.android.compose`, of the SDK's artifact `record-compose`, and a screen of Views from `io.rrmobile.android`. The one SDK composable in a screen is `RecordedWebView` (PLC-03 and PLC-10), also of `record-compose`, which takes its options from `Recording`. A new network image needs `rrImageUrl`, and a new screen gets its name from its route.
- The SDK controls section was built before the rest of batch 6, when the app was connected to the SDK. A view that shows what the recorder emits must carry `rrBlock`.
- The product video is a silent clip made for this app (`res/raw/product_clip.mp4`), the size guide is a bundled page (`assets/size_guide.html`), and the order confirmation animation is a Lottie file made for this app (`res/raw/order_confirmed.json`).
- Icons are vector drawables in `res/drawable`. The app does not depend on an icon library.
- `MainActivity` is a `FragmentActivity`, because `AndroidFragment` (PLC-02) needs one. The XML layouts of PLC-02 and PLC-09 are in `res/layout`, and the page of the web view (PLC-03) is `assets/catalog_page.html`, with a frame, `assets/catalog_frame.html`. `BundledPages` serves both with `WebViewAssetLoader` from two https origins, because the SDK records only pages of origins the app lists. The pages have no script of their own; the SDK's script loads rrweb from rrweb's CDN, the one thing they fetch from the network. PLC-10 loads https://www.rrmobile.io from the network, in its row and on a screen of its own (`catalog/no-structure/website`), where the page has the whole window to scroll in.
- `AppTheme` calls `MaterialExpressiveTheme` or `MaterialTheme` (THM-01) with one movable content (`movableContentOf`). Called at two places without it, the content would start again from nothing when the theme changes, and the app would go back to its home screen.
- The orientation buttons of THM-05 hold the orientation of `MainActivity` only while the Theme and conditions page is open. On Android 10 with rotation locked, the system moves the locked rotation along with a fixed orientation the app asks for: after "Landscape", "Follow the phone" stays in landscape until "Portrait" is pressed.
- With "Catch back on this page" on, GES-11 takes the system's back gesture and the Back button, and counts them; the arrow at the top still leaves the page. The switch is off when the page opens.
