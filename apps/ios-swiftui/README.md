# ios-swiftui

An iOS example app built with SwiftUI, for testing `sdks/ios`. It has two parts: a realistic shop flow, and a catalog of every SwiftUI element. It mirrors [`android`](../android/README.md): the same shop, the same catalog sections and the same element IDs wherever SwiftUI has an element with the same job.

**Status: batch 0 of 7, the skeleton.** The home screen, the settings sheet, the shop's login screen and the catalog's Text section are built. Builds with no compiler warnings, checked with a build from nothing, and was run on an iPhone 17 Pro simulator with iOS 26.5 on 2026-12-13. Nothing is recorded yet: `sdks/ios` does not exist, so the SDK panel is a set of stubs.

- Spec: [`specs/platforms/ios.md`](../../specs/platforms/ios.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app so far

| Part           | What works                                                                                                                                                       |
| -------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home           | Two entry cards: Shop and Catalog                                                                                                                                |
| Shop           | Login (SHP-01) with validation, show and hide password, and a fake log-in. The buttons that lead further show a short message until batch 1                      |
| Catalog        | The list of all 16 sections, and the Text section (17 rows, TXT-01 to TXT-56). The other 15 sections are listed with the batch that builds them                  |
| Settings sheet | Light, dark and system theme; right-to-left layout; text size. Opens from the button at the top of every screen                                                  |
| SDK panel      | In the settings sheet: the state of the recording and the start, pause, resume and stop buttons, all turned off, and a custom event button that does nothing yet |

## Open and run

Open `RRMobileSwiftUI.xcodeproj` in Xcode, pick an iPhone simulator and run the `RRMobileSwiftUI` scheme.

### What you need

- Xcode 26 or newer. The project was written with Xcode 26.0.1 and Swift 6.2.
- An iOS simulator or device with iOS 17 or newer. Only iOS 26.5 has been checked.

The app needs no account, no key and no network in batch 0.

### Versions the project uses

| Setting           | Value                                  |
| ----------------- | -------------------------------------- |
| Deployment target | iOS 17.0                               |
| Swift             | Language mode 6, main actor by default |
| Devices           | iPhone and iPad                        |
| Bundle identifier | `com.example.rrmobile.swiftui`         |
| Packages          | None yet. Each comes in with its batch |

## Building from the command line

From this folder:

```bash
xcodebuild -project RRMobileSwiftUI.xcodeproj -scheme RRMobileSwiftUI -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Launch arguments

For checking one screen or one condition without tapping through the app. Pass them in the scheme's Run settings, or after the bundle identifier with `xcrun simctl launch`.

| Argument      | Values                                                          | What it does                                  |
| ------------- | --------------------------------------------------------------- | --------------------------------------------- |
| `-startRoute` | `home`, `shop`, `catalog`, `catalog/TXT`, `settings`            | Opens the app on that screen                  |
| `-theme`      | `light`, `dark`, `system`                                       | Sets the theme                                |
| `-rtl`        | `YES`                                                           | Turns right-to-left layout on                 |
| `-textSize`   | `0` to `11`, from extra small to the largest accessibility size | Sets the text size instead of the phone's own |

## Recording

Nothing is recorded yet. `App/SDK/Recording.swift` is the only file that will talk to the SDK; today every function in it does nothing. The screens already tell it their names (`home`, `shop/login`, `catalog/TXT`), so the SDK gets them as soon as it exists.

## Layout of the code

```
RRMobileSwiftUI.xcodeproj   the project; the App folder follows the disk, so a new file needs no project change
App/
  RRMobileApp.swift         the entry point
  Navigation/               the router and the root view
  Home/                     the home screen
  Shop/                     the shop flow, one folder per screen, and Components/
  Catalog/                  the section list, one folder per section, and Components/
  Settings/                 the settings and the settings sheet
  SDK/                      Recording.swift, the only file that talks to the SDK
  Theme/                    colors, corner sizes and text styles
  Assets.xcassets           the app icon and the accent color
  Localizable.xcstrings     the strings of the localized-text row (TXT-56)
```

## Conventions

- Every catalog row is an `Element` with an ID such as `TXT-01`, and that ID is its accessibility identifier. Shop controls use `SHP-NN-name`.
- Every screen calls `.screenName(…)`.
- A sheet, cover or popover does not take the layout direction, text size or tint from the screen that shows it. Its content calls `.appEnvironment()`.
- Colors come from `Theme`, text styles from `.appFont(…)`. Both follow the theme and the text size.
- Fake data only. Email addresses use `example.com`.
