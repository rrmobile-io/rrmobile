# android-compose

An Android example app built with Jetpack Compose, for testing `sdks/android`. It has two parts: a realistic shop flow, and a catalog of every Compose element.

**Status: batch 0, the skeleton.** Builds with no warnings. Every part listed below was checked on 2026-12-11 on Android 17 (API 37.1) and Android 10 (API 29) emulators.

- What the app must contain: [`work/android-compose-app/elements.md`](../../work/android-compose-app/elements.md)
- Decisions, shop screens, photo plan and build batches: [`work/android-compose-app/app-plan.md`](../../work/android-compose-app/app-plan.md)
- Spec: [`specs/platforms/android.md`](../../specs/platforms/android.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in batch 0

| Part           | What works                                                                    |
| -------------- | ----------------------------------------------------------------------------- |
| Home           | Two entry cards: Shop and Catalog                                             |
| Shop           | Login screen (SHP-01) with validation, show/hide password and a fake log-in   |
| Catalog        | The section list, and the Text section (TXT-01 to TXT-13)                     |
| Settings sheet | Light, dark and system theme; dynamic color; right-to-left layout; font scale |
| SDK panel      | Placeholder only. It says "SDK not connected" until `sdks/android` exists     |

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
| Minimum Android version            | Android 7 (API 24)                              |
| Compile SDK                        | API 37.1. Compose 1.13, from this BOM, needs it |
| Target SDK                         | API 37                                          |

Kotlin support is built into the Android Gradle plugin, so the project does not apply the `org.jetbrains.kotlin.android` plugin.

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
  navigation/                       routes and the navigation host
  home/                             home screen
  shop/                             the realistic shop flow, one package per screen
  catalog/                          the section list, shared pieces, one package per section
  settings/                         app settings and the settings and SDK sheet
  ui/theme/, ui/components/         colors, type, shapes, shared components
```

## Conventions

- Every catalog element is wrapped in `Element(id = "TXT-01", ...)`. The ID matches a row in `elements.md` and is also the element's test tag.
- Shop screens use test tags that start with their screen ID, such as `SHP-01-email`.
- All data is fake and fixed. No real brands, people or card numbers.
- Icons are vector drawables in `res/drawable`. The app does not depend on an icon library.
