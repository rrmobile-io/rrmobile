# iOS SDK

The recorder for iOS apps and its uploader, written in Swift. Spec: [`specs/platforms/ios.md`](../../specs/platforms/ios.md) and [`specs/api/uploader.md`](../../specs/api/uploader.md).

The recorder reads a screen into a meta event and a full snapshot, and records what happens after it: UI changes, touches, scrolling, typing and the keyboard. An app blocks, masks, unmasks and ignores its views with markers, and gives a network picture its address with one. Record plugins add events and change them. A web view's pages are recorded with rrweb, inside the page. The uploader sends what the recorder emits to a backend. iOS 17 and newer.

The Swift package has two library products, as the Android SDK has two modules:

| Product          | What it is                                                                                                |
| ---------------- | --------------------------------------------------------------------------------------------------------- |
| `RRMobileRecord` | The recorder. An app that sends its events itself, from `emit`, needs only this one                       |
| `RRMobileUpload` | The uploader. It wraps the recorder and brings it along. It has the networking, and the recorder has none |

Both have one version number and are released together. Apps add the package from this repo with Swift Package Manager, and each release also has the two modules as XCFrameworks ([decision 0026](../../specs/architecture/decisions/0026-ios-names-and-releases.md)). The [changelog](CHANGELOG.md) says what each version changes. The reading has not been checked on a device yet.

## What is built

| Part                      | What it does today                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `RRMobile.record`         | Starts the one recording of the process and returns the handle that stops it. Emits a meta event and a full snapshot once the app shows a window                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Full snapshots            | Also emitted when the screen's name changes, when the window changes size, by `checkoutEveryNth` and `checkoutEveryNms`, and when the app calls `takeFullSnapshot`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| UI changes                | The SDK looks at the UI at most once per `sampling.mutation`, and only while the main thread has work. It reads the UI when a look found a change, and emits the difference from the reading before: wireframes added, removed and moved, new texts, new properties                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Touches                   | Touch start, end and cancel with the wireframe under the finger, and touch moves in batches, from a gesture recognizer on each window that takes no touch from the app                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Scrolling and typing      | Scroll events for every `UIScrollView`, input events for text inputs, switches and sliders, focus and blur, with `sampling.scroll` and `sampling.input`. A pinned section header, and whatever else keeps its place while a view scrolls, is recorded over the scrolling view and not in its content                                                                                                                                                                                                                                                                                                                                                                                                                                |
| Keyboard                  | A keyboard event when the on-screen keyboard opens, closes, or changes height or language. An input says what its return key does, and which keys its keyboard has where its kind does not say it                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Reading a screen          | The UIKit views of the app's windows, and SwiftUI's display list inside each hosting view: texts with their style, spans and line breaks, at the size they were drawn at and cut short where the screen cut them, a text over a material (read from what SwiftUI's drawing of it says about itself, for the scripts the spec lists), shapes, gradients, shadows, transforms, clips, blur (materials, glass and the background of a bar, by the strength of the blur and never by pixels), scrolling views, pictures. On a UIKit screen, the layers the app adds (shape, gradient and text layers, and pictures by their box), a placeholder for what a view draws in `draw(_:)`, and the meta event's toolkit, `uikit` or `swiftui` |
| Inputs and controls       | `UITextField` and `UITextView` as inputs, `UISwitch`, `UISlider`, `UIProgressView` and `UIActivityIndicatorView` as controls. A switch and a slider hold their track and thumb, a progress bar its track and its filled part, and a spinner a drawing of its spokes, so the replay shows them as the screen did. A segmented control, a stepper, a wheel, a color well and the Sign in with Apple button are views that hold what each shows; where UIKit draws a part with a picture, the SDK records what the control says of it. A tab bar holds each item once, with the lens of iOS 26 on the chosen one                                                                                                                       |
| Pictures                  | A small one-color picture is recorded as a PNG (`inlineIconSize`, 36 points unless set, 0 turns it off). A picture with `rrImageUrl` is recorded by its address, after `transformImageUrlFn` has seen it. Every other picture is an empty image box                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Privacy                   | Inputs masked unless turned off, passwords unless `rrUnmask()` is on the field itself, keywords and patterns, the markers `rrBlock`, `rrMask`, `rrUnmask` and `rrIgnore` on SwiftUI and UIKit views, and rrweb's class names in a UIKit view's `rrClass`, from code or Interface Builder, `rrIdentifier`, `blockSelector`, `ignoreSelector` and `maskTextSelector` on identifiers, SwiftUI's `privacySensitive()`, `maskInputFn` and `maskTextFn`                                                                                                                                                                                                                                                                                   |
| Other calls               | `setScreenName` and the `rrScreenName` modifier, `addCustomEvent`, `addAnnotation`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| App lifecycle             | A lifecycle event when the app goes to the background and when it returns, and a checkout after the return. The UI is not read in the background. A recording that starts before the app is in front, as one started while the app launches is, begins when it comes to the front                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| A guest                   | An entry behind `@_spi(Guest)`: another recorder puts its own UI into a recording of this SDK's, and names the native views inside it, which this SDK reads and places there, web views included. The Flutter SDK uses it for Flutter's screens, and the Kotlin Multiplatform SDK for Compose screens, whose touches this SDK records itself ([feature spec 012](../../specs/feature-specs/012-flutter-on-android-and-ios.md), and the section "A guest" of the platform page). A Flutter or a Compose view that no guest joined is a placeholder. It is not part of the public API                                                                                                                                                 |
| `RRMobileUpload`          | Every call and option of the [uploader spec](../../specs/api/uploader.md): the recording ID, numbered events, the recording's metadata, a WebSocket with POST behind it, the queue and its limit, a new recording after a long time in the background, and `allowedRedirects`. It stores and sends no cookie. It asks iOS for background time to send what waits                                                                                                                                                                                                                                                                                                                                                                    |
| Record plugins            | A plugin's `observer` adds plugin events to the recording, and its `eventProcessor` sees every event before `emit`, after masking. A name that starts with `rrmobile/` is refused                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Web views                 | `RRMobile.recordWebView` records the pages a `WKWebView` shows, for the origins the app lists: the SDK's script loads rrweb in the page, with the recording's privacy rules, and the page's events are carried in the recording. `RRWebView` and the SwiftUI view `RecordedWebView` call it for themselves. A web view on any other page, and one inside a blocked view, is a placeholder                                                                                                                                                                                                                                                                                                                                           |
| `RRMobile.recordedEvents` | The events as an async sequence, next to `record`. Asking for the first event starts the recording, and leaving the loop or cancelling its task stops it. No event is dropped for a slow loop                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| Options                   | `errorHandler`, `includePii`, `emitQueue`, `checkoutEveryNth`, `checkoutEveryNms`, `sampling`, `plugins`, and the privacy options above. `RecordOptions` and `Sampling` take each as a labelled argument                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| The Objective-C face      | For rrmobile's Kotlin Multiplatform SDK, which cannot call Swift: `RRMobileRecordFace` and `RRMobileUploadFace`, with options and events as dictionaries, and the entry for a guest as `RRMobileGuestFace`. It is not part of the API for apps, is behind `@_spi(Face)` in Swift, and changes without notice ([iOS](../../specs/platforms/ios.md#for-the-kotlin-multiplatform-sdk))                                                                                                                                                                                                                                                                                                                                                 |
| `PrivacyInfo.xcprivacy`   | A privacy manifest in each product                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |

## Limits

- A `WKWebView` is recorded. In place of SwiftUI's own `WebView` of iOS 26, use `RecordedWebView`.
- A network picture needs `rrImageUrl` to be recorded with its address.
- The uploader keeps its queue in memory.

## Use it

The package is the `Package.swift` at the repo root. The example app [`apps/ios`](../../apps/ios/README.md) uses it by local path.

```swift
import RRMobileRecord

let stop = RRMobile.record { event, isCheckout in
    store(event.json())
}

RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", payload: ["cartSize": 3])

stop()
```

A web view's pages are recorded when the app lists their origins, before the web view loads the first one:

```swift
import WebKit

let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
RRMobile.recordWebView(webView, options: WebViewOptions(allowedOrigins: ["https://shop.example.com"]))
webView.load(URLRequest(url: URL(string: "https://shop.example.com/cart")!))
```

The page loads rrweb's record build from rrweb's CDN unless `scriptUrl` and `scriptIntegrity` name another place ([Web views](../../specs/api/web-views.md)).

The options are the first argument, each one a labelled argument with a default:

```swift
let options = RecordOptions(
    sampling: Sampling(scroll: 150, input: .last),
    transformImageUrlFn: { url, _ in String(url.prefix { $0 != "?" }) },
    errorHandler: { error in print(error) }
)
```

The same events as an async sequence. Leaving the loop stops the recording:

```swift
for await recorded in RRMobile.recordedEvents(options) {
    store(recorded.event.json())
}
```

A network picture is recorded by its address when the view says what it is:

```swift
AsyncImage(url: product.imageUrl)
    .rrImageUrl(product.imageUrl)
```

With the uploader, the app does not call `record` itself:

```swift
import RRMobileRecord
import RRMobileUpload

RRMobileUpload.start(
    UploadOptions(
        serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey: "public_key_...",
        meta: ["environment": "production"]
    )
)

RRMobile.setScreenName("Checkout")
RRMobileUpload.addCustomEvent("checkout-started", payload: ["cartSize": 3])

RRMobileUpload.stop(resetRecordingId: true)
```

A backend that is reached with plain `http`, such as the collector service of this repo, needs that allowed in the app's `Info.plist`.

## Build and test

From the repo root, with Xcode 26 or newer:

```sh
xcodebuild -scheme rrmobile-Package -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
xcodebuild -scheme rrmobile-Package -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

`rrmobile-Package` is the scheme Xcode makes for a package with more than one product. It builds both products and runs the tests of both. The schemes `RRMobileRecord` and `RRMobileUpload` build one product each.

`scripts/test.sh` runs the same tests on the first iPhone simulator of the newest iOS installed, or on the one it is given by name or ID, as the `ios-tests` workflow does on every pull request and push to `main` that changes the SDK:

```sh
sdks/ios/scripts/test.sh
sdks/ios/scripts/test.sh "iPhone 17 Pro"
```

Each test should take less than 10 seconds. The script shows each test as it starts and ends, with its time, and stops a test that runs for three minutes, which leaves room for a Mac on GitHub Actions that stalls. At the end it lists the tests it skipped, the tests that took more than 10 seconds and the message of each failure.

On GitHub Actions the web view tests that show a page are skipped, flagged with their reason: on the runner the first web views of a run stay blank for minutes, so those tests failed there and passed on a Mac. They run everywhere else. The three web view tests that need no page run on GitHub Actions too.

The tests run in a simulator, because the recorder's read real UIKit views and SwiftUI screens, and watch one change. They pass on simulators with iOS 17.5, 18.5 and 26.5. Use the name of any simulator that is installed. The uploader's tests put a made-up recorder, network and clock behind it, and need no server.

## Lint and format

[swift-format](https://github.com/swiftlang/swift-format), Apple's own tool, says how the Swift code is laid out, with its defaults: two spaces, and lines of up to 100 characters. It comes with Xcode, so there is nothing to install. From the repo root, the first command lays the code out, and the second checks it, as the `ios-tests` workflow does:

```sh
xcrun swift-format format --in-place --recursive --parallel Package.swift sdks/ios
xcrun swift-format lint --strict --recursive --parallel Package.swift sdks/ios
```

It also reports a few things it does not fix itself, such as `forEach` where a `for` loop would do. The workflow uses Xcode 26.6. An older Xcode can put an import that begins with `@_spi` in another place. `pnpm lint:changed`, which also runs before every commit, picks Xcode 26.6 by itself when it is installed.

## The public API

What an app can call is written in `api/`, in a file for each product. `scripts/check-api.sh` fails when the code no longer matches, and the `ios-tests` workflow runs it. It takes about 10 seconds and needs no simulator. After a change that is meant, write the files again and commit them with it:

```sh
sdks/ios/scripts/check-api.sh --update
```

A file is the interface the Swift compiler writes for the module, default values included, with its declarations sorted, so moving one to another file changes nothing. What is marked `@_spi` is in the files too, although it is not API for apps: the Flutter, React Native and Kotlin Multiplatform SDKs call it and are released apart from this one, so a change there can break them. The script uses Xcode 26.6, as the workflow does, when it is installed. Another version can write some lines in another way.

## Release

A release is a plain version tag on `main`, such as `0.1.0` ([decision 0026](../../specs/architecture/decisions/0026-ios-names-and-releases.md)). Swift Package Manager reads the tag as soon as it is pushed, and nothing can take it back, so a release goes in this order:

1. Change the version with `pnpm release:version ios <version>`, from the repo root. It also closes the [changelog](CHANGELOG.md). It is `RRMobile.version` in `Sources/RRMobileRecord/RRMobile.swift`, and the uploader reads it from there.
2. Merge the change to `main` and wait for the `ios-tests` workflow to pass. It runs the unit tests and builds the XCFrameworks.
3. The project owner pushes the tag. A tag is never moved or deleted: a mistake is fixed by the next version.

The `ios-release` workflow then checks that the tag names the version and points at a commit on `main`, runs the tests, builds the XCFrameworks and creates the tag's GitHub release with them, and with each zip's SHA-256 checksum in its notes. It needs no secret but GitHub's own token.

0.1.0 was released on 2026-12-19, before the device check, which is still to be done ([open question 1](../../specs/open-questions.md)): the reading shown on an iPhone, and the time a reading takes on the main thread measured in a release build there.

To build the XCFrameworks as a release does, with the Xcode the workflows use (26.6):

```sh
DEVELOPER_DIR=/Applications/Xcode_26.6.app/Contents/Developer sdks/ios/scripts/build-xcframeworks.sh
```

They are written to `.build/xcframeworks` at the repo root, which git ignores, with a zip of each and `checksums.txt`. Each framework is built for iOS devices and the simulator, for distribution (library evolution), with its Swift interface, its privacy manifest and its debug symbols. The uploader's framework is built against the recorder's and links to it, so an app embeds both. Their interfaces name modules by aliases, because the module `RRMobileUpload` holds a type of the same name. They are not signed (decision 0026).

## Layout

```text
Sources/RRMobileRecord/
  RRMobile.swift          the public calls, and the events as an async sequence
  RecordOptions.swift     the options, a record plugin, and the small types they use
  Markers.swift           the markers: block, mask, unmask, ignore, identifier, image URL
  UIKitMarkers.swift      the same markers on a UIKit view: rrClass, the methods, the image URL of an image view
  WebViews.swift          recordWebView, its options and handle, RRWebView and RecordedWebView
  Event.swift             an event and its JSON
  DrawnBox.swift          what the React Native SDK read of a box that React Native draws itself, behind @_spi(ReactNative)
  Guest.swift             the entry for a guest, behind @_spi(Guest): another recorder's UI in this SDK's recording
  Face.swift              the Objective-C face for the Kotlin Multiplatform SDK
  FaceValues.swift        what crosses that face, turned into this SDK's types and back
  PrivacyInfo.xcprivacy   the privacy manifest
  Internal/
    Recording/                     the recording: threads, order, errors
      Recorder.swift               starting and stopping, the screen's name, and handing events to `emit`
      Recorder+Options.swift       checks the options, and hands a guest those that are data
      Recorder+Observers.swift     the plugins' observers, the touches and the app's lifecycle
      Recorder+Keyboard.swift      when the keyboard opens and closes, how high it is and which language it types in
      Recorder+Reading.swift       a snapshot, a look, and the view controller in front
      Recorder+WebViews.swift      the events of recorded pages
      Recorder+Guests.swift        what guests hand over
      Look.swift                   the cheap look that says whether the UI may have changed, and when to look
      Meta.swift                   the meta event
    Settings/                      options from data, which an app loaded from somewhere
      RecordSettings.swift         the record options such settings hold, over the app's own
      SettingsReader.swift         reads one map of settings, and reports a value of the wrong kind
    Tree/                          reads the app's windows into wireframes
      TreeReader.swift             the reader: its windows, and what it keeps from one reading to the next
      TreeReader+Views.swift       one UIKit view: its markers, its identifier, and what kind of view it is
      TreeReader+Children.swift    what is inside a view, and how it joins the wireframe around it
      TreeReader+Text.swift        the texts of UIKit views and of React Native
      TreeReader+Pictures.swift    pictures, those among the letters of a text too
      TreeReader+Guests.swift      views that a guest's toolkit draws in, and the native views inside them
      TreeReader+WebViews.swift    recorded web views in what a marker blocks
      KeptPlaces.swift             what does not scroll with a scrolling view
      WindowPlace.swift            where the app's windows are, also after the app moved one
      Geometry.swift               the turn and the scale of a transform
      Reflection.swift             reading by name, and the names SwiftUI and UIKit's own views are read by, in one place
      ReactNative.swift            React Native's own views, found by the names of their classes
      LibraryGradient.swift        the gradients of two libraries that React Native apps use
      ReactSvg/                    the shapes of react-native-svg, read from the views it keeps for them
        SvgReader.swift            reads one <Svg>, or says that it shows nothing or is a placeholder
        SvgDrawing.swift           turns its views into the paths of a drawing
        SvgNode.swift              the names the library's classes are read by, in one place
      Controls/                    inputs, buttons, bars, spinners and the other controls of UIKit's
      Layers/                      a view's layer, the layers an app adds to its views, and what a view draws in code
      SwiftUI/                     what a hosting view last drew: SwiftUI's display list
        TreeReader+HostingViews.swift  the views that keep such a list, and where it is
        TreeReader+Markers.swift   the items of a list, with what the markers among them mark
        TreeReader+Items.swift     one item: a color, a text, a picture, a UIKit view, a material
        TreeReader+Shapes.swift    a shape, and what it is filled with
        TreeReader+Effects.swift   an effect: opacity, a clip, a transform, a filter, a scrolling view
        DrawingReader.swift        a text or a picture SwiftUI hands its renderer as a drawing
    Text/
      TextReader.swift             gives a text wireframe its text, style, spans and line breaks
      TextReader+Style.swift       the style of letters, from the attributes of their string
      TextReader+Shown.swift       the text the screen showed when it was cut short, and where its lines break
      TextReader+Scaling.swift     texts that are drawn smaller than their fonts say
      TextReader+Blocks.swift      text that flows around a shape
      TextReader+IconFonts.swift   the outlines of an icon font's letters
      TextReader+Cache.swift       the texts that were laid out last
      DrawnText.swift              a text SwiftUI hands its renderer as a drawing, such as a text over a material
      DrawnText+Description.swift  what the description of such a drawing says
      DrawnText+Fonts.swift        the fonts it names, and the characters its glyphs stand for
    Drawing/
      Blur.swift                   a material, glass and the views UIKit blurs with: the strength of the blur and its color
      Pictures.swift               the PNG of a small one-color picture, and path data
      DrawnPaths.swift             a picture SwiftUI hands its renderer as paths, such as a symbol in a glass button
      Colors.swift                 colors as the format writes them
    Wireframe/
      Wireframe.swift              a wireframe and how it is written
      WireframeStyle.swift         its style: colors, borders, gradients, shadows, transforms
      IDStore.swift                the ID of each wireframe
    Events/
      Pipeline.swift               turns readings into events, with sampling, checkouts and event processors
      Pipeline+Guests.swift        what guests show, in those events
      Pipeline+Touches.swift       the events of touches
      Differ.swift                 what changed between two readings, and the wireframe under a point
      Privacy.swift                masking, and the URL of a network picture
      Ignored.swift                keeps an ignored input as it was recorded
      TouchRecorder.swift          the gesture recognizer that sees touches, finger numbers, touch moves
    Guests/
      Guests.swift                 the guests that joined, their views, and what they hand over
      Guests+WebViews.swift        the web views inside what a guest shows
      GuestTree.swift              the copy of a guest's subtree, changed as a reader of the events would
    Web/
      WebViewRegistry.swift        the recorded web views
      WebViewRegistry+Entry.swift  what is kept of a web view and of each document in it
      WebViewRegistry+Controller.swift  the script and the message handlers, added and taken away
      WebViewRegistry+Messages.swift    what the pages say, and what they are answered
      WebPageScript.swift          the script that runs in a recorded page, and how it begins
      WebPageScript+Privacy.swift  its part that masks, blocks and ignores
      WebPageScript+Recording.swift     its part that starts rrweb and follows the SDK
      WebPages.swift               the options a page takes, and the image addresses in a page's events
      WebOrigins.swift             the list of origins a web view records
Sources/RRMobileUpload/
  RRMobileUpload.swift    the public calls, and what is read from the app and the device
  UploadOptions.swift     the options, a metadata value, the errors
  Face.swift              the uploader's Objective-C face
  PrivacyInfo.xcprivacy   the privacy manifest
  Internal/
    Uploader.swift        the recording ID, the numbering, the metadata, events kept before the start
    Transport.swift       the queue and its limit, the WebSocket and POST, the waits
    Outgoing.swift        one event on its way
    CheckedOptions.swift  the default in place of a number that is too low
    UploadSettings.swift  the uploader's options from data, over the app's own
    Compression.swift     whether requests are compressed
    Scheduler.swift       the uploader's times, and its timers
    Network.swift         the WebSocket and the requests, with URLSession
    Addresses.swift       the two addresses of a recording
Tests/RRMobileRecordTests/  the recorder's unit tests
Tests/RRMobileUploadTests/  the uploader's unit tests
api/                    what an app can call, a file for each product
scripts/
  check-api.sh            compares the public API with the files in api/, as CI does
  test.sh                 runs the unit tests on an iPhone simulator, as CI does
  build-xcframeworks.sh   builds the two XCFrameworks, as a release does
```
