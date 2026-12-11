# android-compose

An Android example app built with Jetpack Compose, for testing `sdks/android`. It has two parts: a realistic shop flow, and a catalog of every Compose element.

**Status: batch 4, the whole shop and eight of the 16 catalog sections.** Builds with no compiler warnings, checked with a build from nothing. Every part listed below was checked on 2026-12-11 on Android 17 (API 37.1) and Android 10 (API 29) emulators.

- What the app must contain: [`work/android-compose-app/elements.md`](../../work/android-compose-app/elements.md)
- Decisions, shop screens, photo plan and build batches: [`work/android-compose-app/app-plan.md`](../../work/android-compose-app/app-plan.md)
- Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app so far

| Part           | What works                                                                                                                                                                                                                                                                                                                                                                                    |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home           | Two entry cards: Shop and Catalog                                                                                                                                                                                                                                                                                                                                                             |
| Shop           | Every screen: login (SHP-01), sign-up (SHP-02), forgot password (SHP-03), home (SHP-04), product listing (SHP-05), search with filters and search by photo (SHP-06), product details (SHP-07), bag (SHP-08), checkout (SHP-09), profile and settings (SHP-10) and store locator (SHP-11). You can log in or continue as a guest                                                               |
| Catalog        | The section list, and eight sections: Text (TXT-01 to TXT-13), Text input (INP-01 to INP-14), Buttons (BTN-01 to BTN-11), Selection controls (SEL-01 to SEL-10), Surfaces and containers (SRF-01 to SRF-11), Layout (LAY-01 to LAY-15), Lists and scrolling (SCR-01 to SCR-15), and Navigation and app bars (NAV-01 to NAV-21). The other 8 sections are listed with the batch that adds them |
| Settings sheet | Light, dark and system theme; dynamic color; right-to-left layout; font scale                                                                                                                                                                                                                                                                                                                 |
| SDK panel      | Not working yet. It says "SDK not connected" until this app is connected to `sdks/android`                                                                                                                                                                                                                                                                                                    |

Log-in is pretend: any email with an @ and a password of 6 or more characters works, and the shop then shows the same fake customer. The bag starts with two items, so checkout can be tried at once. At payment, "Use the test card" fills the well-known test number 4242 4242 4242 4242. No order is sent anywhere.

## Open and run

1. Open the folder `apps/android-compose` in Android Studio. Open this folder, not the repo root.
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
| Coil                                               | 3.7.0                                           |
| Media3                                             | 1.11.1                                          |
| CameraX                                            | 1.7.0                                           |
| Lottie for Compose                                 | 6.7.1                                           |
| ConstraintLayout for Compose                       | 1.1.2                                           |
| Maps for Compose                                   | 9.0.1                                           |
| Minimum Android version                            | Android 7 (API 24)                              |
| Compile SDK                                        | API 37.1. Compose 1.13, from this BOM, needs it |
| Target SDK                                         | API 37                                          |

Kotlin support is built into the Android Gradle plugin, so the project does not apply the `org.jetbrains.kotlin.android` plugin. The Kotlin serialization plugin is applied because Navigation 3 saves the shop's back stack.

### Permissions

- **INTERNET.** The shop loads its photos from the internet. Every photo URL is in one file, `shop/data/DemoImages.kt`; change its base URL and paths to use your own photos.
- **CAMERA.** Search by photo shows a live camera preview. The app asks for the camera only on that screen, when you tap "Allow camera". No picture is taken or saved; the shutter returns fixed results.

On Android 10, if the shop's photos stay blank after you installed over an older build of this app, uninstall it and install again. That Android version applies a newly added permission only after a reinstall or a restart.

### Map key

The store locator shows a map only when a Google Maps key is set. Without one the app builds and runs, and the store locator shows a "no map key" notice above the list of stores. To show the map, add a Maps SDK for Android key to `apps/android-compose/local.properties`, which is never committed:

```properties
MAPS_API_KEY=your-key
```

Then build again. Gradle passes the key to the manifest and sets `BuildConfig.HAS_MAPS_KEY`; no code changes.

## Building from the command line

The folder has the Gradle wrapper, so no local Gradle install is needed. Run these from `apps/android-compose`. `JAVA_HOME` must point to JDK 17 or newer, and `local.properties` or `ANDROID_HOME` to the Android SDK. On a Mac, Android Studio's bundled JDK is at `/Applications/Android Studio.app/Contents/jbr/Contents/Home`.

```bash
./gradlew assembleDebug
```

```bash
./gradlew installDebug
```

`installDebug` installs the app on the running emulator or the connected phone. The APK is written to `app/build/outputs/apk/debug/app-debug.apk`.

## Layout of the code

```text
app/src/main/java/com/example/rrmobile/compose/
  MainActivity.kt, RrmobileApp.kt   entry point: settings, theme, navigation. AppFrame, in
                                    RrmobileApp.kt, is what every activity puts its content in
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
  settings/                         app settings and the settings and SDK sheet
  ui/theme/, ui/components/         colors, type, shapes, shared components
```

## Conventions

- Every catalog element is wrapped in `Element(id = "TXT-01", ...)`. The ID matches a row in `elements.md` and is also the element's test tag.
- A catalog section is one screen built with `SectionPage`, and its rows are in the order of `elements.md`. Parts inside a row have test tags that start with the row's ID, such as `BTN-05-small`.
- A row whose demo needs room of its own, such as a list, a drawer or a whole screen frame, draws it inside a `DemoFrame`: an outlined box of a fixed height. The other shared demo parts (`Block`, `ChoiceChips`, `DemoRow`, `DemoList`) are in `catalog/components/DemoParts.kt`.
- A row whose demo needs the whole window has an `OpenDemoButton` that opens the demo's own screen. These screens are routes under their section's route in `navigation/AppNavHost.kt`, such as `catalog/navigation/pane-scaffolds`. LAY-13, SCR-01, SCR-07, NAV-17, NAV-18 and NAV-19 work this way.
- The app has two activities. `MainActivity` holds everything except row NAV-21, which opens `SecondActivity` to show a screen change outside Compose navigation. Both put their content in `AppFrame`, and both read the settings from `AppSettingsHolder`, so the theme and the layout direction are the same in each. The settings are kept in memory and start again from their defaults in a new process.
- The catalog uses Navigation Compose and the shop uses Navigation 3 (decisions 6 and 12 in the plan). Row NAV-19 shows the same moves with each library: push, pop, replace, a stack per tab, a nested flow and a deep link. The deep link `rrmobile://demo/orders/7` is opened from a button; the manifest has no intent filter for it, so a link from outside the app does not open it.
- The carousels (SCR-09) and the long list (SCR-01) show the shop's product photos, so the catalog imports `ShopImage`, `DemoImages` and `ShopData` from the shop. No other catalog code depends on the shop.
- Deprecated and experimental Compose APIs are shown on purpose (decision 2 in the plan). Each deprecated use has its own `@Suppress("DEPRECATION")` with a comment, so the build stays free of warnings and a new deprecation still shows up.
- Shop screens use test tags that start with their screen ID, such as `SHP-01-email`.
- All data is fake and fixed. No real brands, people or card numbers. Products are in `shop/data/ShopData.kt`; the customer, orders, stores and promo codes are in `shop/data/ShopAccount.kt`.
- The promo code field is not masked, on purpose (decision 16 in the plan).
- The product video is a silent clip made for this app (`res/raw/product_clip.mp4`), the size guide is a bundled page (`assets/size_guide.html`), and the order confirmation animation is a Lottie file made for this app (`res/raw/order_confirmed.json`).
- Icons are vector drawables in `res/drawable`. The app does not depend on an icon library.
