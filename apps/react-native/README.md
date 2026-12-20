# react-native

A bare React Native example app, for testing `sdks/react-native`. It is made with the Community CLI, not Expo; `apps/react-native-expo` will test the same SDK in an Expo app. Like [`android`](../android/README.md) and [`ios`](../ios/README.md), it will have two parts: a realistic shop flow and a catalog of every element, with the same screens, sections and element IDs wherever React Native has an element with the same job.

**Status: batch 0, the frame.** The home screen, the catalog's list of 16 sections, the settings sheet and the links that open a screen directly. No section and no shop screen is built yet. The app does not record: `sdks/react-native` is not built, and `src/sdk/Recording.ts` stands in for it.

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

The third-party libraries are the ones React Native apps commonly use, so the SDK is tested against their native views: React Navigation's stacks, tabs and drawer, react-native-pager-view, gesture-handler, Reanimated with react-native-worklets, react-native-svg, react-native-linear-gradient, @react-native-community/blur, react-native-webview, react-native-maps, react-native-video, lottie-react-native, react-native-vision-camera (with react-native-nitro-modules and react-native-nitro-image), @shopify/react-native-skia, @shopify/flash-list, @gorhom/bottom-sheet, react-native-gifted-charts, and the community slider, date picker, picker and segmented control. Their versions are in `package.json`.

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

### Metro

A debug build loads its JavaScript from Metro, which `run-android` and `run-ios` start. To start it alone: `pnpm start`. A phone reaches it through `adb reverse tcp:8081 tcp:8081` on Android, and on the same network on iOS.

## Links that open a screen

So that a check does not have to tap its way there, the scheme `rrmobiledemo` opens a screen directly: `rrmobiledemo://catalog`, `rrmobiledemo://catalog/TXT`, `rrmobiledemo://demo/<ID>`, `rrmobiledemo://shop` and `rrmobiledemo://settings`.

```bash
adb shell am start -a android.intent.action.VIEW -d rrmobiledemo://catalog/TXT
```

```bash
xcrun simctl openurl booted rrmobiledemo://catalog/TXT
```

## How the app is organized

- `src/App.tsx` sets up the providers and the navigation. `src/navigation/RootNavigator.tsx` holds the root stack, the links and the screen names.
- `src/catalog/` holds the catalog: `sections.ts` lists the sections, `sections/index.ts` the ones that are built, and `components/Element.tsx` the row every element sits in.
- `src/settings/` holds the settings: theme, right to left, and the state of the recording.
- `src/sdk/Recording.ts` is the only file that will talk to the SDK.
- Every catalog row carries its ID as its `testID`, such as `TXT-04`, and shows it in a small chip.
- Each screen has a name, which the recording will carry: `home`, `catalog`, `catalog/TXT`, `catalog/TXT/<ID>` for a row's own screen, `shop/...` and `settings`.

## Settings

- **Theme:** system, light or dark, with `Appearance.setColorScheme`, which native views follow too.
- **Right to left:** with `I18nManager.forceRTL`. React Native lays out in a new direction only from its next start, so a debug build reloads, and a release build asks to be opened again.
- **Text size:** React Native follows the phone's setting, and an app cannot set its own, so the sheet shows the phone's font scale only.

## Patches

`patches/` holds pnpm patches of third-party packages, listed under `patchedDependencies` in `pnpm-workspace.yaml`:

- `react-native-maps`: its Android code ships C++ that an older React Native generated. React Native 0.89 marks a call in it as deprecated and builds with warnings as errors, so the patch lets that one warning through for that one library.
