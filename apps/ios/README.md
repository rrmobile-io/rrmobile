# ios

An iOS example app for testing `sdks/ios`, with two sides: one built with SwiftUI and one built with UIKit only. Each side has two parts: a realistic shop flow, and a catalog of every element of its toolkit. The home screen of each side has a SwiftUI and UIKit switch. Both sides mirror [`android`](../android/README.md): the same shop, the same catalog sections and the same element IDs wherever the toolkit has an element with the same job.

**Status: all 7 batches, 0 to 6.** The home screen, the settings sheet, the whole shop (eleven screens) and all 16 sections of the catalog are built. Builds with no compiler warnings, and every batch was run on an iPhone 17 Pro simulator with iOS 26.5, the last one on 2026-12-14. The app records itself with the iOS SDK in [`sdks/ios`](../../sdks/ios/README.md): a meta event and a full snapshot for each screen, and the UI changes, touches, scrolling and typing after it. The SDK's uploader sends the recording to the collector service. Recording was run in the app on simulators with iOS 17.5, 18.5 and 26.5: scrolling the shop's home and typing in its login on all three, and the rest on the one with iOS 26.5.

**The UIKit side is built too:** its home screen, its settings and SDK panel, the whole shop and all 16 sections of its catalog, 230 rows. Builds with no compiler warnings, and was run on an iPhone 17 Pro simulator with iOS 26.5 on 2026-12-20. Only iOS 26.5 has been checked on this side.

- Spec: [`specs/platforms/ios.md`](../../specs/platforms/ios.md)
- Rules for example apps: [`apps/README.md`](../README.md)

## What is in the app

| Part           | What works                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| -------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home           | Two entry cards, Shop and Catalog, and the switch between the SwiftUI side and the UIKit side                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| Shop           | All eleven screens: login (SHP-01), sign-up (SHP-02), forgot password (SHP-03), home (SHP-04), product listing (SHP-05), search with filters and search by photo (SHP-06), product details (SHP-07), bag (SHP-08), checkout (SHP-09), profile (SHP-10) and store locator (SHP-11). You can log in or continue as a guest, search, save products, fill the bag, use a promo code, and place an order with the test card. Nothing is charged or sent                                                                                                                                                                                                                                                                                  |
| Catalog        | All 16 sections: Text (TXT, 17 rows), Text input (INP, 15), Buttons (BTN, 11), Selection controls (SEL, 8), Surfaces and containers (SRF, 14), Layout (LAY, 12), Lists and scrolling (SCR, 19), Navigation and bars (NAV, 13), Overlays (OVL, 16), Progress and loading (PRG, 5), Images and graphics (GFX, 16), Animation (ANI, 10), Gestures and input (GES, 13), Content with no structure (PLC, 13), Theme and conditions (THM, 9) and SDK controls (SDK, 7). A row that needs a navigation bar of its own, such as a search field or a list of 1,000 rows, opens a screen; a row that needs the whole window, such as a tab bar or a split view, opens a full screen cover                                                     |
| Settings sheet | Light, dark and system theme; right-to-left layout; text size. Opens from the button at the top of every screen                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| SDK panel      | In the settings sheet: the state of the recording, the start, pause, resume and stop buttons, and a custom event button. The catalog's SDK section has the rest: where recordings are sent and the recording's ID, the event log, the marker rows, the export and the stress test                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Demo mode      | Started by the website's live demo with a token: the app opens the shop, tags its recording with the token and stops after 30 seconds. See [Demo mode](#demo-mode)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| UIKit shop     | The same eleven screens built with UIKit, under a tab bar controller: the login is a storyboard and the product cell a XIB. Its control IDs, texts, custom events and pictures are the SwiftUI shop's, and its screen names start with `uikit/`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| UIKit catalog  | The same 16 sections built with UIKit: Text (TXT, 19 rows), Text input (INP, 19), Buttons (BTN, 13), Selection controls (SEL, 8), Surfaces and containers (SRF, 15), Layout (LAY, 15), Lists and scrolling (SCR, 22), Navigation and bars (NAV, 15), Overlays (OVL, 21), Progress and loading (PRG, 5), Images and graphics (GFX, 20), Animation (ANI, 12), Gestures and input (GES, 15), Content with no structure (PLC, 13), Theme and conditions (THM, 10) and SDK controls (SDK, 8). A row keeps the SwiftUI row's ID where UIKit has an element with the same job; a row of UIKit's own has a `U` number, such as TXT-U04, a text layer. A few SwiftUI rows have no UIKit element, such as GroupBox (SRF-02), and are left out |

## Open and run

Open `RRMobileDemo.xcodeproj` in Xcode, pick an iPhone simulator and run the `RRMobileDemo` scheme.

### What you need

- Xcode 26 or newer. The project was written with Xcode 26.0.1 and Swift 6.2.
- Xcode's Metal Toolchain, which Xcode 26 downloads separately: `xcodebuild -downloadComponent MetalToolchain` (about 700 MB). It compiles the shaders of one catalog row. See "The Metal Toolchain" below for building without it.
- An iOS simulator or device with iOS 17 or newer. Only iOS 26.5 has been checked.

The app needs no account, and no key but one that is optional: the Google map of the catalog row PLC-04 needs a Google Maps key, and shows a notice without it. See "The Google Maps key" below. The shop and the catalog's image rows load their pictures from the network; see `App/Shop/Data/DemoImages.swift` for where they come from and how to change them.

### Permissions

| Permission    | Asked when                                                                                                 | Why                                                                                                                                                    |
| ------------- | ---------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Camera        | You tap "Allow camera" in the search by photo, or "Show the camera's picture" in the catalog row PLC-06    | Both show the camera's picture. No picture is taken or saved. A simulator has no camera: both say so, without asking, and the search works             |
| Notifications | You tap "Ask to send notifications" in the catalog row OVL-14                                              | The row shows the system's permission alert. The app sends no notification, whatever the answer. iOS asks once; to see the alert again, delete the app |
| Local network | On a phone, the first time a recording is sent to the collector service at an address on the local network | The uploader sends the recording there. A simulator does not ask, and neither does a phone that sends to an address on the internet                    |

The store locator uses Apple's map and does not ask for your location. Its directions button opens the Maps app. The photo pickers of OVL-14 and PLC-51 need no permission: the app gets only the photos that are picked, and does not load them. The first time, the picker of PLC-51 shows the system's note that says so.

### The Google Maps key

The catalog row PLC-04 shows two maps: Apple's, which needs nothing, and Google's, which needs a key of your own. Without a key the row shows a "No map key" notice in the Google map's place, and everything else works.

To see the Google map, make a file named `Secrets.xcconfig` in this folder with one line:

```
GOOGLE_MAPS_API_KEY = your-key
```

Git ignores the file, so the key stays out of the repo. `Config.xcconfig` includes it when it is there, the build writes the value into the app's `Info.plist` as `GoogleMapsAPIKey`, and `GoogleMapsKey` in `App/Catalog/Unstructured/WebAndMaps.swift` reads it. The key must have the Maps SDK for iOS turned on. The Google map has not been checked: no key was used while the app was written.

### The Metal Toolchain

Xcode 26 does not come with the tool that compiles `.metal` files, and the build stops at `App/Catalog/Graphics/CatalogShaders.metal` without it ("cannot execute tool 'metal' due to missing Metal Toolchain"). The file holds the three shaders of the catalog row GFX-52. The project was built with Metal Toolchain 17A324.

To build the app without the tool, take the file out of the app target: clear its target membership box in Xcode. The app then builds, and the row GFX-52 says that its shaders are not in the build. Do not commit that change.

The Metal view of GFX-13 does not need the tool: its two shaders are a string in the Swift code, and Metal compiles them when the row appears.

### Versions the project uses

| Setting           | Value                                                                                                                                                                     |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Deployment target | iOS 17.0                                                                                                                                                                  |
| Swift             | Language mode 6, main actor by default                                                                                                                                    |
| Devices           | iPhone and iPad                                                                                                                                                           |
| Bundle identifier | `io.rrmobile.demo`                                                                                                                                                        |
| Packages          | Kingfisher 8.17.1, Lottie 4.6.1, DGCharts 5.1.0 and the Google Maps SDK 11.4.0, with Swift Package Manager, and both products of the iOS SDK from this repo by local path |

## Building from the command line

From this folder:

```bash
xcodebuild -project RRMobileDemo.xcodeproj -scheme RRMobileDemo -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Launch arguments

For checking one screen or one condition without tapping through the app. Pass them in the scheme's Run settings, or after the bundle identifier with `xcrun simctl launch`.

| Argument      | Values                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | What it does                                                                        |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------- |
| `-startRoute` | `home`, `shop`, `shop/sign-up`, `shop/forgot-password`, `shop/home`, `shop/listing`, `shop/listing/shirts`, `shop/details/7`, `shop/search`, `shop/photo-search`, `shop/bag`, `shop/checkout`, `shop/profile`, `shop/stores`, `catalog`, `catalog/TXT` (or `INP`, `BTN`, `SEL`, `SRF`, `LAY`, `SCR`, `NAV`, `OVL`, `PRG`, `GFX`, `ANI`, `GES`, `PLC`, `THM`, `SDK`), `catalog/INP/INP-09` (a section, scrolled to that row), `catalog/INP/INP-12-always` (the screen a row opens; `CatalogDemos` in `App/Catalog/CatalogSections.swift` lists them), `settings`, and the same routes after `uikit/` for the UIKit side, such as `uikit/shop/details/7` or `uikit/catalog/GFX/GFX-07` | Opens the app on that screen                                                        |
| `-signedIn`   | `YES`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                | With a start route past the login, starts as the shop's customer and not as a guest |
| `-theme`      | `light`, `dark`, `system`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | Sets the theme                                                                      |
| `-rtl`        | `YES`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                | Turns right-to-left layout on                                                       |
| `-textSize`   | `0` to `11`, from extra small to the largest accessibility size                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | Sets the text size instead of the phone's own                                       |
| `-record`     | `NO`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | The app does not start recording when it starts. Start in the SDK panel still does  |

## Recording

`App/SDK/Recording.swift` is the only file that talks to the SDK. The app uses the package at the repo root by local path, as the products `RRMobileRecorder` and `RRMobileUploader`.

- The app records itself from the moment it starts: `RRMobileApp` starts the uploader, and the uploader starts the recorder. The SDK panel and the catalog's SDK section (SDK-01) pause, resume, stop and start it. Launched with the argument `-record NO`, the app records nothing until Start is tapped.
- Every recording goes to the [collector service](../collector-service/README.md) of this repo, each event as it is made, over the collector's WebSocket. SDK-01 shows the address and the recording's ID, which is the recording's name in the collector.
- Pause stops the uploader and keeps the recording's ID, and Resume carries on under the same recording, which begins again with a meta event and a full snapshot. Stop ends the recording, and the next Start begins a new one.
- The uploader also hands every event to the app, which writes it to `tmp/rrmobile-recording.ndjson` in the app's own folder, one wireframe-format event per line. Export (SDK-06) shows where the file is and offers to share it.
- The screens tell the SDK their names (`home`, `shop/login`, `catalog/TXT`; on the UIKit side `uikit/shop/login`, `uikit/catalog/TXT`), and each new name gives a meta event and a full snapshot. A UIKit screen gives its name as it starts to come in, in `UKController`. The shop sends the `add-to-bag` and `order-placed` custom events, on both sides.
- The meta event says which toolkit drew the screen in front: `swiftui` or `uikit`. NAV-21 pushes a SwiftUI screen on the UIKit side's stack, and PLC-09 puts SwiftUI views inside a UIKit screen.
- `recordingMarker(_:)` puts the SDK's marker on a view: `rrMask()`, `rrUnmask()` or `rrBlock()`. The rows SDK-02 and SDK-03 use the app's own names, Mask, Unmask and Block, and pass the choice to it. The live event log (SDK-05) and the stress test's counter (SDK-07) are blocked. A UIKit view has the same call, in an extension of `UIView` in `Recording.swift`.
- A UIKit view in a storyboard takes the SDK's markers in its Rr Class field, the SDK's `rrClass`, as rrweb's class names: `rr-block`, `rr-ignore`, `rr-mask` or `rr-unmask`. SDK-U01 shows five boxes from `UKSDKMarkers.storyboard` marked that way.
- `Recording.recordPages(of:origin:)` has the recorder record the pages of a web view with rrweb, inside the page (`RRMobile.recordWebView`). The `WKWebView` of PLC-03 is given the made-up origin `Recording.pageOrigin` as the base URL of its bundled page, so the page and the frame inside it are recorded. PLC-10 lists https://example.com only, so iana.org, where its link goes, is not recorded. SwiftUI's own `WebView` of PLC-03 and the shop's size guide stay `web` placeholders.
- Every network picture carries `recordingImageURL(_:)`, which gives the SDK the address the picture was loaded from (`rrImageUrl`), in a SwiftUI view and in a UIKit image view alike. The recorder reads no pixels of it. `transformImageUrlFn` cuts the query string off every address, so the made-up token of GFX-04 is not recorded.

To see a recording:

1. Start the collector service on the development machine: `pnpm --filter collector-service dev`.
2. Start the app in a simulator, which reaches the service at `localhost`, and use it.
3. Open `http://localhost:4100` and pick the recording.

To compare every row of the catalog with its replay, on both sides and in light, dark and right-to-left, follow [`ios-catalog-audit`](../../.agents/skills/ios-catalog-audit/SKILL.md).

Without the collector service the app works as before: the uploader keeps up to 10 MB of events in memory, writes a warning to the unified log under the subsystem `rrmobile`, and drops what does not fit.

A phone does not reach the development machine at `localhost`. Give the app the machine's address on the local network with one line in `Secrets.xcconfig`, written with `/$()/` because two slashes start a comment in that file:

```text
COLLECTOR_URL = http:/$()/192.168.1.20:4100
```

The build writes the value into the app's `Info.plist` as `CollectorURL`. The service has no HTTPS, so the `Info.plist` allows plain `http` to local addresses, and to no others, with `NSAllowsLocalNetworking`. On a phone, iOS asks once whether the app may find devices on the local network; the recording is sent only when that is allowed.

The API key the app sends, `public_key_ios`, is made up. The collector service stores it and does not check it.

The file of events can also be sent to the collector service by hand:

```sh
curl -X POST http://localhost:4100/recordings/my-recording/events \
  -H "Content-Type: application/x-ndjson" -H "Authorization: Bearer local" \
  --data-binary @rrmobile-recording.ndjson
```

From a simulator, the file is under the folder that `xcrun simctl get_app_container booted io.rrmobile.demo data` prints.

Three places in the shop are where the app will mark content for the SDK, and a comment in the code says so at each: the promo code field in the bag (safe to record), and the address and the card on the checkout's review step (to mask).

### Demo mode

The live demo of www.rrmobile.io runs this app in Appetize, a simulator in the browser. The website passes the app a one-time token as the launch parameter `rrmobileDemo`, which Appetize puts in the app's standard user defaults. `App/SDK/DemoMode.swift` reads it when the app starts:

1. A token is 32 lowercase hex characters. Any other value is ignored, and without the token the app is unchanged.
2. With a token, the app opens the shop and puts the token in the recording's metadata as `demo`, through the uploader's `addMeta`. The website finds the visitor's own replay by it, and only the page that holds the token can.
3. After 30 seconds the app stops recording and says "Time's up. Your replay is on www.rrmobile.io." The visitor can go on using the app; nothing more is recorded. The website's config holds the same length, so a change to one changes both.
4. When the app starts again with the same token, as when the simulator restarts it, it records a new recording with that token.

To try it without the website, start the app with a token of your own:

```bash
xcrun simctl launch booted io.rrmobile.demo -rrmobileDemo 0123456789abcdef0123456789abcdef
```

The demo build is the Release build for the simulator, made with `COLLECTOR_URL=https://collector.rrmobile.io` and no Google Maps key.

## Layout of the code

```
RRMobileDemo.xcodeproj   the project; the App folder follows the disk, so a new file needs no project change
Config.xcconfig             the build settings of the Google Maps key and the collector's address; includes Secrets.xcconfig, which git ignores
Info.plist                  the Info.plist keys the build settings cannot write: the Google Maps key, the collector's address, plain http to local addresses
App/
  RRMobileApp.swift         the entry point
  Navigation/               the router and the root view
  Home/                     the home screen
  Shop/                     the shop flow, one folder per screen, and Components/, Data/ and Resources/
  Components/               views the shop and the catalog share
  Catalog/                  the section list, one folder per section, and Components/
  Settings/                 the settings and the settings sheet
  SDK/                      Recording.swift, the only file that talks to the SDK, and DemoMode.swift, the website's live demo
  UIKit/                    the UIKit side: UKRouter.swift, UKEnvironment.swift (theme, right-to-left and text size on the window), Components/, Home/, Settings/, Shop/ (one folder per screen) and Catalog/ (one folder per section, and Components/)
  Theme/                    colors, corner sizes and text styles
  Assets.xcassets           the app icon, the accent color, one custom symbol (SRF-08), and the two images and the color of the catalog's graphics rows (GFX-01, GFX-53)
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
- A sheet, cover or popover a catalog row opens calls `.presentedInCatalog()`, which is `appEnvironment()` and the catalog's tint together.
- An `inspector` is attached to the screen, not to the row that opens it: inside a scroll view's row it turns the row into a column of its own.
- The destructive item of a `Menu` or a `contextMenu` also sets `.tint(.red)`: without it the text is red and the icon keeps the tint.
- The small labelled samples of the graphics and animation sections are `Tile`s, and most of them change the same picture, `Swatch`. Both are in `App/Catalog/Graphics/GraphicsSectionScreen.swift`.
- The four network pictures of GFX-03 and GFX-04 are slots in `DemoImages.swift`: `catalog-photo-01`, `catalog-slow-01` (held back for 3 seconds by `delay=3000` in its address, and loaded from a new address on every "Load again"), `catalog-missing-01` and `catalog-token-01`, as in the Android app. The server answers the missing slot with status 404 and a picture of its own, which `AsyncImage` draws and Kingfisher refuses. A fifth slot, `catalog-notimage-01`, answers 404 with JSON, so both loaders show their error view.
- A sample that takes touches of its own in the gestures section sits in a `GesturePad`, a box with an outline. A drag that starts in it belongs to the sample, not to the page.
- Content the app does not draw view by view (a UIKit view, a web view, a map, a player, a game view) gets its size and outline from `.contentFrame(height:)`. A `ContentNotice` stands in its place when it cannot be shown: no camera, no map key.
- A view that is to carry an SDK marker calls `.recordingMarker(…)`, which is in `Recording.swift` with the rest of the SDK calls. A view whose identifier the recording is to carry calls `.recordingIdentifier(…)` there, in place of `.accessibilityIdentifier(…)`: the marked views of SDK-02, SDK-03 and SDK-05 do.
- Colors come from `Theme`, text styles from `.appFont(…)`. Both follow the theme and the text size.
- A field's text is never changed while the user types in it: no refused keys, no spaces or capitals put in. On iOS 26 the keys that follow such a change can be lost. A field takes what is typed and is checked when the user goes on ("Use 5 digits"); the card's picture, not the field, shows the number in groups of four.
- Fake data only. Email addresses use `example.com`, and the checkout's card is a test number that payment providers publish.

### The UIKit side

- Every type of the UIKit side starts with `UK`, and a section's own types with its code too, such as `UKGFXChartCanvas`. The UIKit side uses no SwiftUI, but for the rows that show SwiftUI inside UIKit (NAV-21, PLC-09) and SwiftUI's `DynamicTypeSize`.
- Every screen is a `UKController` and sets `screenName`. A catalog section is a `UKSectionController` that adds one `UKElementRow` for each row, and lists the screens its rows open in its own `demos`, so sections never share a file.
- A row that needs a screen of its own shows a `UKDemoLink`, which pushes the screen. A row that needs the whole window shows a `UKCoverButton`, and its screen closes with `UKCloseButton`.
- A table, a collection or a scroll view inside a row sits in a `UKEmbedded` or a `UKScrollBox`, as in SwiftUI.
- A control of the app's own that is not a button sends its action on a tap, as a button does: `UKPressableControl` sends the primary action, and a plain `UIControl` listens for the touch up. A plain `UIControl` sends no primary action on a tap.
- Storyboards and XIBs: the shop's login (`UKShopLogin.storyboard`) and product cell (`UKShopProductCell.xib`), and in the catalog NAV-U02 (`UKNAVFlow.storyboard`), SRF-51 (`UKSRFForm.storyboard`), LAY-U01 (`UKLAYCard.xib` and `UKLAYEmbedded.storyboard`) and SDK-U01 (`UKSDKMarkers.storyboard`). Each sits in the folder of the screen or section that uses it.
- Right-to-left layout is set view by view, with each view's `semanticContentAttribute`. A screen pushed while the app runs keeps a back chevron that points left; the shop turns it itself.
