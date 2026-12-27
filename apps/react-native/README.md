# react-native

A bare React Native example app, for testing `sdks/react-native`. It is made with the Community CLI, not Expo; [`react-native-expo`](../react-native-expo/README.md) is the same app made the Expo way. Like [`android`](../android/README.md) and [`ios`](../ios/README.md), it has two parts: a realistic shop flow and a catalog of every element, with the same screens, sections and element IDs wherever React Native has an element with the same job.

**Status:** the shop's eleven screens, SHP-01 to SHP-11, and all 16 sections of the catalog, 213 elements, are built and checked on Android and on iOS 26, the three rows that need native code of the app's own included. The app records itself with the React Native SDK, from `sdks/react-native` by local path, and sends each recording to the [collector service](../collector-service/README.md).

- Spec: [`specs/platforms/react-native.md`](../../specs/platforms/react-native.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## Stack

| Part             | Version                                                       |
| ---------------- | ------------------------------------------------------------- |
| React Native     | 0.89.1, New Architecture (Fabric, bridgeless), Hermes         |
| React            | 19.3                                                          |
| TypeScript       | 6.0                                                           |
| Navigation       | React Navigation 7, with react-native-screens                 |
| iOS dependencies | CocoaPods                                                     |
| Minimum iOS      | 17, the iOS SDK's own minimum. React Native's default is 15.1 |
| Minimum Android  | Android 7 (API 24), compile and target SDK 37                 |
| Application ID   | `io.rrmobile.demo.reactnative` on both platforms              |

The app ID differs from the Android and iOS apps' `io.rrmobile.demo`, so all of them can be installed on one device.

The third-party libraries are the ones React Native apps commonly use, so the SDK is tested against their native views: React Navigation's stacks, tabs and drawer, react-native-pager-view, gesture-handler, Reanimated with react-native-worklets, react-native-svg, react-native-linear-gradient, @react-native-community/blur, react-native-webview, react-native-maps, react-native-video, lottie-react-native, react-native-vision-camera (with react-native-nitro-modules and react-native-nitro-image), @shopify/react-native-skia, @shopify/flash-list, @gorhom/bottom-sheet, react-native-gifted-charts, @react-native-menu/menu for native menus, react-native-keyboard-controller, the Ionicons and Material Design Icons fonts of @react-native-vector-icons (on iOS listed under `UIAppFonts` in `Info.plist`, which they need to draw), and the community slider, date picker, picker and segmented control. On Android the app adds Fresco's animated GIF and WebP modules, which React Native's `Image` needs to play them. Their versions are in `package.json`.

## Open and run

The app is a pnpm project of its own, apart from the repo's pnpm workspace, with its packages hoisted (`pnpm-workspace.yaml` in this folder). Run every command from this folder.

```bash
pnpm install
```

### Android

With Android Studio's JDK as `JAVA_HOME`, and an emulator or a phone with Android 7 or newer:

```bash
pnpm exec react-native run-android
```

The build compiles native code for `arm64-v8a` only, which phones and the emulators of Apple silicon Macs run. To build for other devices, change `reactNativeArchitectures` in `android/gradle.properties`. The first build installs the NDK and the build tools it needs, if the SDK licenses are accepted.

### iOS

With Xcode 26.6 or newer:

```bash
cd ios && pod install && cd ..
```

```bash
pnpm exec react-native run-ios
```

Or open `ios/RRMobileDemo.xcworkspace` in Xcode and run the `RRMobileDemo` scheme. CocoaPods needs a UTF-8 locale: if `pod install` fails with an encoding error, set `LANG=en_US.UTF-8` first.

### The map

On iOS the maps are Apple's, which need no key. On Android they are Google's, which need one: put `MAPS_API_KEY=your-key` in `android/local.properties`, which is never committed, set `androidMapsKeyIsSet` to `true` in `src/config/maps.ts`, and build again. Without a key, the map rows and the store locator show a "No map key" notice in the map's place.

### Metro

A debug build loads its JavaScript from Metro, which `run-android` and `run-ios` start. To start it alone: `pnpm start`. A phone reaches it through `adb reverse tcp:8081 tcp:8081` on Android, and on the same network on iOS.

## Links that open a screen

So that a check does not have to tap its way there, the scheme `rrmobiledemo` opens a screen directly: `rrmobiledemo://catalog`, `rrmobiledemo://catalog/TXT`, `rrmobiledemo://catalog/TXT/TXT-04`, which scrolls that row to the top, `rrmobiledemo://demo/<ID>` for a row's own screen, such as `demo/SCR-01-list`, `rrmobiledemo://shop`, a shop screen such as `rrmobiledemo://shop/details/7` (the list is in `src/shop/linking.ts`), and `rrmobiledemo://settings`.

```bash
adb shell am start -a android.intent.action.VIEW -d rrmobiledemo://catalog/TXT
```

```bash
xcrun simctl openurl booted rrmobiledemo://catalog/TXT
```

To compare every row of the catalog with its replay, on Android and iOS and in light, dark and right-to-left, follow [`react-native-catalog-audit`](../../.agents/skills/react-native-catalog-audit/SKILL.md).

### Another collector

To send recordings somewhere other than the collector service on this machine, set its address and build again. The app adds `/recordings/{recordingId}/events/ws` to it. On Android it is `COLLECTOR_URL` in `android/local.properties`, or the Gradle property of that name, which wins:

```properties
COLLECTOR_URL=https://collector.example.com
```

On iOS it is the build setting `COLLECTOR_URL`, such as `xcodebuild … COLLECTOR_URL=https://collector.example.com build`, which `Info.plist` reads. `MainActivity` and `SceneDelegate` hand the address to the app's root, `src/App.tsx`. A release build sends to HTTPS addresses only.

### Demo mode

The live demo of www.rrmobile.io runs the example apps in Appetize, a phone in the browser. The website passes the app a one-time token as the launch parameter `rrmobileDemo`: on Android a string extra of the launch intent, which `MainActivity` reads, and on iOS a user default, which `SceneDelegate` reads. Both hand it to the app's root, and `src/sdk/DemoMode.ts` does what the Android and iOS apps do:

1. A token is 32 lowercase hex characters. Any other value is ignored, and without one the app is unchanged.
2. With a token, the app opens the shop and puts the token in the recording's metadata as `demo`, through the uploader's `addMeta`. The website finds the visitor's own replay by it.
3. After 30 seconds the app stops recording and says "Time's up. Your replay is on www.rrmobile.io." The website's config holds the same length, so a change to one changes both.

To try it without the website, start the app with a token of your own:

```bash
adb shell am start -n io.rrmobile.demo.reactnative/.MainActivity --es rrmobileDemo 0123456789abcdef0123456789abcdef
```

```bash
xcrun simctl launch booted io.rrmobile.demo.reactnative -rrmobileDemo 0123456789abcdef0123456789abcdef
```

The demo build is the release build, made with `COLLECTOR_URL=https://collector.rrmobile.io` and no Google Maps key, for arm64 and x86_64 on Android.

## The SDK from this repo

The app uses the React Native SDK's two packages, `@rrmobile/react-native-record` and `@rrmobile/react-native-upload`, by local path (`link:` in `package.json`), and through them the Android and iOS SDKs from their sources:

- `metro.config.js` watches `sdks/react-native` and resolves the packages' imports, such as `react-native`, from the app's own `node_modules`.
- `android/settings.gradle` includes `sdks/android` as a build, in place of the published `io.rrmobile.android` artifacts. Gradle allows one version of the Android Gradle plugin in a build, so the app takes the SDK's, 9.5.3, with Gradle 9.6.0, and compiles against Android 37.1, as the SDK asks.
- `android/build.gradle` moves react-native-pager-view to Compose 1.13.1. The library draws its pages with Compose, 1.7.8 unless the app says otherwise, and the Android recorder reads Compose from 1.10. Compose 1.13.1 asks a library that uses it to be compiled against Android 37.1, so the same file has every library of the app compiled against 37.1, as the app is.
- `ios/Podfile` sets `RRMOBILE_IOS_SDK_PATH` to the repo's root, so the SDK's pods add the Swift package from there.
- The collector service is reached at `http://localhost:4100`: the iOS simulator reaches it as it is, and an Android emulator through `adb reverse tcp:4100 tcp:4100`. [Another collector](#another-collector) says how to send elsewhere.

## How the app is organized

- `src/App.tsx` sets up the providers and the navigation. `src/navigation/RootNavigator.tsx` holds the root stack, the links and the screen names.
- `src/catalog/` holds the catalog: `sections.ts` lists the sections, `components/Element.tsx` is the row every element sits in, and each section is a module of its own, `sections/<CODE>.tsx`, with its rows in the folder of the same name in lower case.
- `src/shop/` holds the shop: its navigators, its links and screen names, its fake data in `data/`, and one folder per screen.
- `src/data/demoImages.ts` holds every photo's URL, by the same slots as the Android and iOS apps.
- `src/settings/` holds the settings: theme, right to left, and the state of the recording.
- `src/sdk/Recording.ts` and `src/sdk/Markers.tsx` are the only files that talk to the SDK. `Recording.ts` starts the uploader, which sends each recording to the collector service, and counts the events for the SDK section. `DemoMode.ts` is the website's live demo ([Demo mode](#demo-mode)). `Markers.tsx` passes on the SDK's `RRBlock`, `RRIgnore`, `RRMask` and `RRUnmask`.
- `src/native/` holds the specs of the app's own native code, which codegen reads through `codegenConfig` in `package.json`: two components for PLC-01, a text view and a view that draws itself, and a Turbo Module that opens the native screens of PLC-09 and NAV-21. The native side is in `android/app/src/main/java/io/rrmobile/demo/reactnative/nativerows/` and `ios/RRMobileDemo/NativeRows/`. PLC-09's screen starts a second React Native root, `RRMobileDemoEmbedded`, which `index.js` registers. The same `codegenConfig` lists `VibrancyView` of `@react-native-community/blur` for iOS, since React Native does not find that view by itself. It then hosts it as a view of the old architecture, and a debug build stops when a screen that shows it closes, such as SRF.
- Every catalog row carries its ID as its `testID`, such as `TXT-04`, and shows it in a small chip.
- Each screen has a name, which the recording carries: `home`, `catalog`, `catalog/TXT`, `catalog/TXT/<ID>` for a row's own screen, followed by the route a navigator inside it shows, `shop/<screen>` with the iOS app's names, and `settings`.

## Settings

- **Theme:** system, light or dark, with `Appearance.setColorScheme`, which native views follow too.
- **Right to left:** with `I18nManager.forceRTL`. React Native lays out in a new direction only from its next start, so a debug build reloads, and a release build asks to be opened again.
- **Text size:** React Native follows the phone's setting, and an app cannot set its own, so the sheet shows the phone's font scale only.

## Patches

`patches/` holds pnpm patches of third-party packages, listed under `patchedDependencies` in `pnpm-workspace.yaml`:

- `react-native-maps`: its Android code ships C++ that an older React Native generated. React Native 0.89 marks a call in it as deprecated and builds with warnings as errors, so the patch lets that one warning through for that one library.
