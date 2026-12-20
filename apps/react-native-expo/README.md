# react-native-expo

An Expo example app, for testing `sdks/react-native` in an app made the Expo way. It is the same app as the bare [`react-native`](../react-native/README.md) app, a realistic shop flow and a catalog of every element, with the same screens, sections and element IDs. The difference is how it is made: Expo's development build and continuous native generation, Expo Router for the navigation, and Expo's own libraries wherever one does the job. The SDK meets the native views those libraries draw, which are not the same as the community libraries' in the bare app.

**Status:** the shop's eleven screens and all 16 sections of the catalog are built, with the rows that need native code of the app's own. The app records itself with the React Native SDK, from `sdks/react-native` by local path, and sends each recording to the [collector service](../collector-service/README.md).

- Spec: [`specs/platforms/react-native.md`](../../specs/platforms/react-native.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## Stack

| Part            | Version                                                             |
| --------------- | ------------------------------------------------------------------- |
| Expo SDK        | 58, with a development build (`expo-dev-client`)                    |
| React Native    | 0.88, New Architecture (Fabric, bridgeless), Hermes                 |
| React           | 19.3                                                                |
| Navigation      | Expo Router, with its own React Navigation and react-native-screens |
| Native projects | Made by `expo prebuild` from `app.json`, and never committed        |
| Minimum iOS     | 17, the iOS SDK's own minimum                                       |
| Minimum Android | Expo SDK 58's own minimum                                           |
| Application ID  | `io.rrmobile.demo.reactnative.expo` on both platforms               |

The app ID differs from the other example apps', so all of them can be installed on one device.

Where Expo has a library for a job, the app uses it in place of the bare app's: expo-image for every photo, expo-video, expo-camera, expo-maps (Apple's map on iOS, Google's on Android), expo-blur, expo-linear-gradient, and the icon fonts of @expo/vector-icons. The rest are the libraries Expo apps commonly use, at the versions Expo SDK 58 pins: react-native-pager-view, gesture-handler, Reanimated with react-native-worklets, react-native-svg, react-native-webview, lottie-react-native, @shopify/react-native-skia, @shopify/flash-list, @gorhom/bottom-sheet, react-native-gifted-charts, @react-native-menu/menu, react-native-keyboard-controller, react-native-tab-view for the top tabs, and the community slider, date picker, picker and segmented control. Their versions are in `package.json`.

## Open and run

The app is a pnpm project of its own, apart from the repo's pnpm workspace, with its packages hoisted (`pnpm-workspace.yaml` in this folder). Run every command from this folder.

```bash
pnpm install
```

`android/` and `ios/` are made from `app.json` and `app.config.js` and are not committed. `expo run:android` and `expo run:ios` make them when they are missing. After a change to the config, a plugin or a native library, make them again:

```bash
pnpm exec expo prebuild --clean
```

### Android

With Android Studio's JDK as `JAVA_HOME`, and an emulator or a phone:

```bash
pnpm android
```

The build compiles native code for `arm64-v8a` only, which phones and the emulators of Apple silicon Macs run (`expo-build-properties` in `app.json`).

### iOS

With Xcode 26.6 or newer:

```bash
pnpm ios
```

CocoaPods needs a UTF-8 locale: if `pod install` fails with an encoding error, set `LANG=en_US.UTF-8` first.

### The map

On iOS the maps are Apple's, which need no key. On Android they are Google's, which need one: put `GOOGLE_MAPS_API_KEY=your-key` in `.env.local`, which is never committed, set `androidMapsKeyIsSet` to `true` in `src/config/maps.ts`, and build again. Without a key, the map rows and the store locator show a "No map key" notice in the map's place.

### Metro

A development build loads its JavaScript from Metro, which `pnpm android` and `pnpm ios` start. To start it alone: `pnpm start`, on port 8081. The bare app's Metro uses that port too; to run both, start this one on another, such as `pnpm start --port 8082`. The app's launcher lists the servers it finds; on Android an emulator reaches one through `adb reverse`, such as `adb reverse tcp:8082 tcp:8082`.

The development build's own tools stay out of the way of the screens: `app.json` turns off its floating tools button, its first-run sheet and the menu it shows at launch. The menu still opens by shaking the phone, with Cmd+D in the iOS Simulator, or with `adb shell input keyevent 82` on Android.

## Links that open a screen

The scheme `rrmobiledemoexpo` opens a screen directly, as the bare app's does: `rrmobiledemoexpo://catalog`, `rrmobiledemoexpo://catalog/TXT`, `rrmobiledemoexpo://demo/<ID>` for a row's own screen, such as `demo/SCR-01-list`, `rrmobiledemoexpo://shop/login`, a shop screen such as `rrmobiledemoexpo://shop/details/7`, and `rrmobiledemoexpo://settings`. With Expo Router every route has a link, from its file in `src/app/`.

```bash
adb shell am start -a android.intent.action.VIEW -d rrmobiledemoexpo://catalog/TXT
```

```bash
xcrun simctl openurl booted rrmobiledemoexpo://catalog/TXT
```

## The SDK from this repo

The app uses the React Native SDK's two packages, `@rrmobile/react-native-recorder` and `@rrmobile/react-native-uploader`, by local path (`link:` in `package.json`), and through them the Android and iOS SDKs from their sources:

- `app.json` lists the SDK's config plugin, `@rrmobile/react-native-recorder`, which sets the iOS deployment target to 17.
- `plugins/withLocalRRMobileSdk.js`, a config plugin of the app's own, points the native builds at the sources. On Android it includes `sdks/android` as a build in `settings.gradle`, and takes the SDK's Android Gradle plugin and Gradle, read from `sdks/android`, and its compile SDK, Android 37.1. On iOS it sets `RRMOBILE_IOS_SDK_PATH` to the repo's root in the `Podfile`. Run `npx expo prebuild` after changing it.
- `expo-build-properties` sets Kotlin 2.4.10: the Android SDK is compiled with Kotlin 2.4, which Expo SDK 58's own Kotlin, 2.2, cannot read.
- `metro.config.js` watches `sdks/react-native` and resolves the packages' imports, such as `react-native`, from the app's own `node_modules`.
- The collector service is reached at `http://localhost:4100`: the iOS simulator reaches it as it is, and an Android emulator through `adb reverse tcp:4100 tcp:4100`.

## How the app is organized

- `src/app/` holds the routes, one file each, as Expo Router reads them. `_layout.tsx` sets up the providers, the root stack and the screen names. The shop's routes are in `src/app/shop/`: a stack for signing in, then four tabs, each with a stack of its own. A route file only names its screen, which lives in `src/catalog/` or `src/shop/`, as in the bare app. A row's screen with a navigator inside, such as NAV-06's tabs or NAV-10's drawer, is a folder of its own, `src/app/demo/<ID>/`, with a `_layout.tsx` for the navigator and a file for each of its screens: Expo Router takes a navigator's screens from files only.
- `index.ts` is the app's entry. It loads Expo Router and registers the second React Native root of PLC-09, `RRMobileDemoEmbedded`.
- `src/catalog/` and `src/shop/` hold the same screens as the bare app's, with links in place of React Navigation's calls: `src/navigation/routes.ts` for the catalog and `src/shop/navigation.ts` for the shop.
- `modules/demo-native/` is a local Expo module, written with the Expo Modules API, which autolinking finds by itself: two views for PLC-01, a text view and a view that draws itself, and a module that opens the native screens of PLC-09 and NAV-21. Its Kotlin is in `android/`, its Swift in `ios/`.
- `src/sdk/Recording.ts` and `src/sdk/Markers.tsx` are the only files that talk to the SDK. `Recording.ts` starts the uploader, which sends each recording to the collector service at `http://localhost:4100`, and counts the events for the SDK section. `Markers.tsx` passes on the SDK's `RRBlock`, `RRIgnore`, `RRMask` and `RRUnmask`.
- Every catalog row carries its ID as its `testID`, such as `TXT-04`, and shows it in a small chip.
- Each screen has a name, which the recording carries, the same as the bare app's: `home`, `catalog`, `catalog/TXT`, `catalog/TXT/<ID>` for a row's own screen, followed by the route a navigator inside it shows, `shop/<screen>`, and `settings`.

## The header on iOS 26

With Liquid Glass, Expo Router's header is the system's glass bar, with the screen running under it, where the bare app's header is opaque. Home, the catalog and its sections keep the glass bar: they scroll, and a list moves clear of the bar by itself. A row's own screen gets the bare app's opaque header (`demoOptions` in `src/app/_layout.tsx`), since some of them, such as NAV-13's tabs, do not scroll and would be covered.

## Settings

The same as the bare app's: theme, right to left, and the phone's text size. The theme uses `Appearance.setColorScheme`, which native views follow too, and right to left uses `I18nManager.forceRTL`, which takes effect from the next start.
