# android-compose

An Android example app built with Jetpack Compose, for testing `sdks/android`. It has two parts: a realistic shop flow, and a catalog of every Compose element.

**Status: batch 1, the first half of the shop.** Builds with no compiler warnings (checked with a build from nothing; batch 0 had 5 deprecation warnings that an earlier build hid, now fixed). Every part listed below was checked on 2026-12-11 on Android 17 (API 37.1) and Android 10 (API 29) emulators.

- What the app must contain: [`work/android-compose-app/elements.md`](../../work/android-compose-app/elements.md)
- Decisions, shop screens, photo plan and build batches: [`work/android-compose-app/app-plan.md`](../../work/android-compose-app/app-plan.md)
- Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app so far

| Part           | What works                                                                                                                                                                       |
| -------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home           | Two entry cards: Shop and Catalog                                                                                                                                                |
| Shop           | Login (SHP-01), sign-up (SHP-02), forgot password (SHP-03), shop home (SHP-04), product listing (SHP-05) and product details (SHP-07). Search, bag and profile arrive in batch 2 |
| Catalog        | The section list, and the Text section (TXT-01 to TXT-13)                                                                                                                        |
| Settings sheet | Light, dark and system theme; dynamic color; right-to-left layout; font scale                                                                                                    |
| SDK panel      | Placeholder only. It says "SDK not connected" until `sdks/android` exists                                                                                                        |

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

| Component                          | Version                                         |
| ---------------------------------- | ----------------------------------------------- |
| Android Gradle plugin              | 9.5.3                                           |
| Gradle                             | 9.6.0                                           |
| Kotlin and Compose compiler plugin | 2.4.10                                          |
| Compose BOM                        | 2026.12.00                                      |
| Navigation Compose                 | 2.10.2                                          |
| Navigation 3                       | 1.2.2                                           |
| Coil                               | 3.7.0                                           |
| Media3                             | 1.11.1                                          |
| Minimum Android version            | Android 7 (API 24)                              |
| Compile SDK                        | API 37.1. Compose 1.13, from this BOM, needs it |
| Target SDK                         | API 37                                          |

Kotlin support is built into the Android Gradle plugin, so the project does not apply the `org.jetbrains.kotlin.android` plugin. The Kotlin serialization plugin is applied because Navigation 3 saves the shop's back stack.

### Network

The shop loads its photos from the internet, so the app asks for the INTERNET permission. Nothing else uses the network. Every photo URL is in one file, `shop/data/DemoImages.kt`; change its base URL and paths to use your own photos.

On Android 10, if the shop's photos stay blank after you installed over an older build of this app, uninstall it and install again. That Android version applies a newly added permission only after a reinstall or a restart.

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
  MainActivity.kt, RrmobileApp.kt   entry point: settings, theme, navigation
  navigation/                       routes and the navigation host (Navigation Compose)
  home/                             home screen
  shop/                             the realistic shop flow, one package per screen; its
                                    screens use Navigation 3 (ShopNavigation.kt)
  shop/data/                        the fake shop data and DemoImages.kt, every image URL
  catalog/                          the section list, shared pieces, one package per section
  settings/                         app settings and the settings and SDK sheet
  ui/theme/, ui/components/         colors, type, shapes, shared components
```

## Conventions

- Every catalog element is wrapped in `Element(id = "TXT-01", ...)`. The ID matches a row in `elements.md` and is also the element's test tag.
- Shop screens use test tags that start with their screen ID, such as `SHP-01-email`.
- All data is fake and fixed. No real brands, people or card numbers. Shop data is in `shop/data/ShopData.kt`.
- The product video is a silent clip made for this app (`res/raw/product_clip.mp4`), and the size guide is a bundled page (`assets/size_guide.html`).
- Icons are vector drawables in `res/drawable`. The app does not depend on an icon library.
