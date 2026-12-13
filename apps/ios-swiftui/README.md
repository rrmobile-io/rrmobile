# ios-swiftui

An iOS example app built with SwiftUI, for testing `sdks/ios`. It has two parts: a realistic shop flow, and a catalog of every SwiftUI element. It mirrors [`android`](../android/README.md): the same shop, the same catalog sections and the same element IDs wherever SwiftUI has an element with the same job.

**Status: batches 0 to 4 of 7.** The home screen, the settings sheet, the whole shop (eleven screens) and eight of the catalog's 16 sections are built. Builds with no compiler warnings, and all five batches were run on an iPhone 17 Pro simulator with iOS 26.5 on 2026-12-13. Nothing is recorded yet: `sdks/ios` does not exist, so the SDK panel is a set of stubs.

- Spec: [`specs/platforms/ios.md`](../../specs/platforms/ios.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app so far

| Part           | What works                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| -------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home           | Two entry cards: Shop and Catalog                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Shop           | All eleven screens: login (SHP-01), sign-up (SHP-02), forgot password (SHP-03), home (SHP-04), product listing (SHP-05), search with filters and search by photo (SHP-06), product details (SHP-07), bag (SHP-08), checkout (SHP-09), profile (SHP-10) and store locator (SHP-11). You can log in or continue as a guest, search, save products, fill the bag, use a promo code, and place an order with the test card. Nothing is charged or sent                                                                                              |
| Catalog        | The list of all 16 sections, and eight of them: Text (TXT, 17 rows), Text input (INP, 15), Buttons (BTN, 11), Selection controls (SEL, 8), Surfaces and containers (SRF, 14), Layout (LAY, 12), Lists and scrolling (SCR, 19) and Navigation and bars (NAV, 13). A row that needs a navigation bar of its own, such as a search field or a list of 1,000 rows, opens a screen; a row that needs the whole window, such as a tab bar or a split view, opens a full screen cover. The other 8 sections are listed with the batch that builds them |
| Settings sheet | Light, dark and system theme; right-to-left layout; text size. Opens from the button at the top of every screen                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| SDK panel      | In the settings sheet: the state of the recording and the start, pause, resume and stop buttons, all turned off, and a custom event button that does nothing yet                                                                                                                                                                                                                                                                                                                                                                                |

## Open and run

Open `RRMobileSwiftUI.xcodeproj` in Xcode, pick an iPhone simulator and run the `RRMobileSwiftUI` scheme.

### What you need

- Xcode 26 or newer. The project was written with Xcode 26.0.1 and Swift 6.2.
- An iOS simulator or device with iOS 17 or newer. Only iOS 26.5 has been checked.

The app needs no account and no key. The shop loads its photos from the network; see `App/Shop/Data/DemoImages.swift` for where they come from and how to change them.

### Permissions

| Permission | Asked when                                    | Why                                                                                                                                      |
| ---------- | --------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| Camera     | You tap "Allow camera" in the search by photo | The screen shows the camera's picture. No picture is taken or saved. A simulator has no camera: the screen says so, and the search works |

The store locator uses Apple's map and does not ask for your location. Its directions button opens the Maps app.

### Versions the project uses

| Setting           | Value                                                                                                 |
| ----------------- | ----------------------------------------------------------------------------------------------------- |
| Deployment target | iOS 17.0                                                                                              |
| Swift             | Language mode 6, main actor by default                                                                |
| Devices           | iPhone and iPad                                                                                       |
| Bundle identifier | `com.example.rrmobile.swiftui`                                                                        |
| Packages          | Kingfisher 8.17.1 and Lottie 4.6.1, with Swift Package Manager. The others come in with their batches |

## Building from the command line

From this folder:

```bash
xcodebuild -project RRMobileSwiftUI.xcodeproj -scheme RRMobileSwiftUI -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Launch arguments

For checking one screen or one condition without tapping through the app. Pass them in the scheme's Run settings, or after the bundle identifier with `xcrun simctl launch`.

| Argument      | Values                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  | What it does                                                                        |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `-startRoute` | `home`, `shop`, `shop/sign-up`, `shop/forgot-password`, `shop/home`, `shop/listing`, `shop/listing/shirts`, `shop/details/7`, `shop/search`, `shop/photo-search`, `shop/bag`, `shop/checkout`, `shop/profile`, `shop/stores`, `catalog`, `catalog/TXT` (or `INP`, `BTN`, `SEL`, `SRF`, `LAY`, `SCR`, `NAV`), `catalog/INP/INP-09` (a section, scrolled to that row), `catalog/INP/INP-12-always` (the screen a row opens; `CatalogDemos` in `App/Catalog/CatalogSections.swift` lists them), `settings` | Opens the app on that screen                                                        |
| `-signedIn`   | `YES`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | With a start route past the login, starts as the shop's customer and not as a guest |
| `-theme`      | `light`, `dark`, `system`                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | Sets the theme                                                                      |
| `-rtl`        | `YES`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | Turns right-to-left layout on                                                       |
| `-textSize`   | `0` to `11`, from extra small to the largest accessibility size                                                                                                                                                                                                                                                                                                                                                                                                                                         | Sets the text size instead of the phone's own                                       |

## Recording

Nothing is recorded yet. `App/SDK/Recording.swift` is the only file that will talk to the SDK; today every function in it does nothing. The screens already tell it their names (`home`, `shop/login`, `catalog/TXT`), so the SDK gets them as soon as it exists. The shop also sends it the `add-to-bag` and `order-placed` custom events.

Three places in the shop are where the app will mark content for the SDK, and a comment in the code says so at each: the promo code field in the bag (safe to record), and the address and the card on the checkout's review step (to mask).

## Layout of the code

```
RRMobileSwiftUI.xcodeproj   the project; the App folder follows the disk, so a new file needs no project change
App/
  RRMobileApp.swift         the entry point
  Navigation/               the router and the root view
  Home/                     the home screen
  Shop/                     the shop flow, one folder per screen, and Components/, Data/ and Resources/
  Components/               views the shop and the catalog share
  Catalog/                  the section list, one folder per section, and Components/
  Settings/                 the settings and the settings sheet
  SDK/                      Recording.swift, the only file that talks to the SDK
  Theme/                    colors, corner sizes and text styles
  Assets.xcassets           the app icon, the accent color and one custom symbol (SRF-08)
  Localizable.xcstrings     the strings of the localized-text row (TXT-56)
```

## Conventions

- Every catalog row is an `Element` with an ID such as `TXT-01`, and that ID is its accessibility identifier. Shop controls use `SHP-NN-name`.
- Every screen calls `.screenName(…)`.
- A catalog row that needs a screen of its own (a search field, a bottom bar) shows a `DemoLink`, and the screen is a `DemoPage` listed in `CatalogDemos`.
- A catalog row that needs the whole window (a tab bar, a split view, a stack of its own) shows a `CoverButton`, which opens a full screen cover. The cover closes with a `CloseCoverButton` that gets its action from the cover's root view: inside a `NavigationStack`, `dismiss` would only pop a screen.
- A `DemoPage` has an inline title unless it asks for a large one (`displayMode: .large`).
- A `List`, `Form` or `TabView` shown inside a catalog row sits in an `Embedded` box. From iOS 18 the box takes the height of the list's content; on iOS 17 it uses the height written in the code.
- A scroll view shown inside a catalog row sits in a `ScrollBox`, a box of a fixed height that keeps its own scrolling. Drag inside the box to scroll it, and outside it to scroll the page.
- Under the catalog's tint the system draws a destructive swipe action or toolbar button in that tint, not in red. Such a control sets `.tint(.red)` itself.
- The catalog's pages have the system's blue tint (`catalogTint()`), not the app's ink. Ink is near-white in the dark theme, and the system draws white on a tint: the label of a prominent button and the knob of a switch could not be seen. The shop draws its own buttons and keeps the ink.
- Each catalog row keeps the width of the screen, whatever its samples ask for (`OfferedWidth`). A sample that cannot shrink at the largest text sizes runs past the edge of its own row only.
- A system dialog about passwords can appear in the shop: iOS offers to save a password after a log-in and to make a strong one on sign-up, because the fields carry content types as a real app's do. Dismiss it; nothing is saved by the app.
- A sheet, cover or popover does not take the layout direction, text size or tint from the screen that shows it. Its content calls `.appEnvironment()`.
- Colors come from `Theme`, text styles from `.appFont(…)`. Both follow the theme and the text size.
- A field's text is never changed while the user types in it: no refused keys, no spaces or capitals put in. On iOS 26 the keys that follow such a change can be lost. A field takes what is typed and is checked when the user goes on ("Use 5 digits"); the card's picture, not the field, shows the number in groups of four.
- Fake data only. Email addresses use `example.com`, and the checkout's card is a test number that payment providers publish.
