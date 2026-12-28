---
title: iOS API
sidebarTitle: API
description: Every public call, option and type of the iOS SDK 0.3.0, with its signature and default.
status: accepted
order: 5
---

# iOS API

The public API of the iOS SDK 0.3.0. The recorder's types come from the module `RRMobileRecord`, and the uploader's from `RRMobileUpload`. [Record on iOS](/guide/ios/record) shows how they are used together.

- `RRMobileUpload` and `RRMobile` are enums with static members only. Each has a `version`, the SDK's.
- No call throws into the app. What goes wrong goes to `errorHandler`: see [Errors](#errors).
- Below 1.0 the API can still change.

## RRMobileUpload

Starts the recorder, gives the recording an ID and sends its events to a backend. The [Uploader](/api/uploader) page has its protocol and what it adds to a recording.

```swift
public enum RRMobileUpload {
    @MainActor static func start(_ options: UploadOptions)
    static func stop(resetRecordingId: Bool)
    static func getRecordingId() -> String
    static func addCustomEvent(_ tag: String, payload: JSONValue = .null)
    static func addAnnotation(_ annotation: Annotation)
    static func addMeta(_ payload: [String: MetaValue])
    static func addPageviewMeta(_ payload: [String: MetaValue])
}
```

| Call              | What it does                                                                                                                                    |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| `start`           | Starts recording and sending, on the main thread. When the uploader is already started, it stops first, as `stop(resetRecordingId: false)` does |
| `stop`            | Stops recording and closes the recording. With `true` the next `start` begins a new recording; with `false` it carries on with the same one     |
| `getRecordingId`  | The recording's ID. When there is none yet, the ID the next `start` uses                                                                        |
| `addCustomEvent`  | Adds a custom event. Called before the recording has started, the event is kept with its own time and sent once it has                          |
| `addAnnotation`   | Adds a caption or a timeline marker, kept the same way                                                                                          |
| `addMeta`         | Adds to the recording's metadata                                                                                                                |
| `addPageviewMeta` | Adds metadata for the current screen                                                                                                            |

A `MetaValue` is a string, a number or a boolean, and is written as a literal: `["plan": "pro", "seats": 3]`.

### UploadOptions

```swift
UploadOptions(serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws", publicApiKey: "public_key_...")
```

| Option                  | Type                               | Default           | What it is                                                                                                                                                 |
| ----------------------- | ---------------------------------- | ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `serverUrl`             | `String`                           | required          | Where events are sent: an `http`, `https`, `ws` or `wss` URL. `{recordingId}` is replaced by the ID                                                        |
| `publicApiKey`          | `String`                           | required          | The backend's public, write-only key, sent with every request                                                                                              |
| `meta`                  | `[String: MetaValue]`              | `[:]`             | Added to the recording's metadata when it starts                                                                                                           |
| `sessionTimeout`        | `Int`                              | `1800000`, 30 min | Milliseconds in the background after which the app's return starts a new recording                                                                         |
| `maxQueueBytes`         | `Int`                              | `10_000_000`      | The most the queue of unsent events holds, in bytes of JSON                                                                                                |
| `sendInterval`          | `Int`                              | `5_000`           | Milliseconds an event waits before it is sent by POST, while the WebSocket is not open. At least 1000                                                      |
| `maxRetryInterval`      | `Int`                              | `60_000`          | The wait doubles after each request that failed, up to this many milliseconds. At least 1000                                                               |
| `requestTimeout`        | `Int`                              | `30_000`          | A request with no answer after this many milliseconds has failed, and is sent again. At least 1000                                                         |
| `maxRequestBytes`       | `Int`                              | `65_000`          | The most bytes of events in one request. A larger event has a request of its own                                                                           |
| `maxSocketMessageBytes` | `Int`                              | `1_000_000`       | An event with more bytes than this is sent by POST, also while the WebSocket is open. Set it to what your server or proxy takes in one message             |
| `compressRequests`      | `Bool`                             | `false`           | Compresses the requests sent by POST with gzip, from 1,024 bytes on. Turn it on when your server reads `Content-Encoding: gzip`. Comes in the next release |
| `allowedRedirects`      | `AllowedRedirects`                 | `.any`            | Which redirects are followed: `.any`, `.sameHost` (same scheme, host and port) or `.none`                                                                  |
| `record`                | `RecordOptions`                    | `RecordOptions()` | The recorder's options. Its `errorHandler` also gets the uploader's errors                                                                                 |
| `emit`                  | `((Event, Bool, Int64?) -> Void)?` | `nil`             | Also gets every event, with its place in the recording. A `recording-meta` event has none                                                                  |

The recorder's `includePii` also decides what the uploader puts in the recording's metadata.

## RRMobile

The recorder. An app that uses the uploader does not call `record` or `recordedEvents` itself.

```swift
public enum RRMobile {
    @MainActor @discardableResult
    static func record(
        _ options: RecordOptions = RecordOptions(),
        emit: @escaping @Sendable (Event, Bool) -> Void
    ) -> StopHandle
    static func recordedEvents(_ options: RecordOptions = RecordOptions()) -> RecordedEvents
    static func setScreenName(_ name: String)
    static func addCustomEvent(_ tag: String, payload: JSONValue = .null)
    static func addAnnotation(_ annotation: Annotation)
    static func takeFullSnapshot(isCheckout: Bool = false)
    @MainActor @discardableResult
    static func recordWebView(_ webView: WKWebView, options: WebViewOptions) -> WebViewHandle
}
```

| Call               | What it does                                                                                                                                                 |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `record`           | Starts a recording, on the main thread. It finds the app's windows itself. `emit` gets every event, one at a time and in order. One recording runs at a time |
| `recordedEvents`   | The same as an async sequence of `RecordedEvent`: asking for the first one starts the recording, and leaving the loop or cancelling its task stops it        |
| `setScreenName`    | Names the current screen, until the next name or until a view controller of the app's own comes to the front                                                 |
| `addCustomEvent`   | Adds a custom event. `payload` is any `JSONValue`                                                                                                            |
| `addAnnotation`    | Adds a caption or a timeline marker                                                                                                                          |
| `takeFullSnapshot` | Records a meta event and the whole screen now                                                                                                                |
| `recordWebView`    | Records the pages of a web view, before it loads the page: see [Web views](#web-views)                                                                       |

`addCustomEvent`, `addAnnotation` and `takeFullSnapshot` do nothing when no recording is active.

### RecordOptions

Every option has a default, and every one is a `var`.

| Option                | Type                               | Default           | What it does                                                                                                |
| --------------------- | ---------------------------------- | ----------------- | ----------------------------------------------------------------------------------------------------------- |
| `checkoutEveryNth`    | `Int?`                             | `nil`             | Takes a full snapshot after this many incremental events                                                    |
| `checkoutEveryNms`    | `Int?`                             | `nil`             | Takes a full snapshot when this many milliseconds have passed since the last one                            |
| `sampling`            | `Sampling`                         | `Sampling()`      | How often each kind of event is recorded                                                                    |
| `maskAllInputs`       | `Bool`                             | `true`            | Masks the value of every input                                                                              |
| `maskInputOptions`    | `[InputKind: Bool]`                | `[:]`             | Which kinds of input are masked, when `maskAllInputs` is `false`                                            |
| `maskInputFn`         | `((String, ViewInfo) -> String)?`  | `nil`             | Makes an input's masked value. Without it, one `*` per character                                            |
| `maskTextFn`          | `((String, ViewInfo) -> String)?`  | `nil`             | Makes the masked form of other text. Without it, a `*` for each character but white space                   |
| `maskTextKeywords`    | `[String]`                         | `builtInKeywords` | Masks a text when a word of its view's identifier is in the list                                            |
| `maskTextPatterns`    | `[NSRegularExpression]`            | `builtInPatterns` | Masks a text that matches: email addresses, card numbers, phone numbers                                     |
| `blockSelector`       | `[IdentifierMatcher]`              | `[]`              | Blocks every view whose identifier matches                                                                  |
| `ignoreSelector`      | `[IdentifierMatcher]`              | `[]`              | Ignores every input whose identifier matches, and every input in a view whose identifier matches            |
| `maskTextSelector`    | `[IdentifierMatcher]`              | `[]`              | Masks every view whose identifier matches                                                                   |
| `transformImageUrlFn` | `((String, ViewInfo) -> String?)?` | `nil`             | Changes the address recorded for a network picture. `nil` records a placeholder                             |
| `includePii`          | `Bool`                             | `false`           | Puts the device model in every meta event. The user's language is there with and without it                 |
| `inlineIconSize`      | `Int`                              | `36`              | A one-color picture no larger than this many points a side is recorded with its pixels. `0` records none    |
| `maxInlineIconLength` | `Int`                              | `10_000`          | A picture recorded with its pixels is left out when its `data:` address is longer than this many characters |
| `maxDrawingLength`    | `Int`                              | `10_000`          | A drawing with more characters of path data than this is recorded without its paths. `0` records no paths   |
| `plugins`             | `[RecordPlugin]`                   | `[]`              | Plugins that add events or change them before `emit`: see [RecordPlugin](#recordplugin)                     |
| `emitQueue`           | `DispatchQueue?`                   | `nil`             | The queue `emit` is called on. Without it, a queue of the SDK's own                                         |
| `errorHandler`        | `((any Error) -> Void)?`           | `nil`             | Gets every error the recorder catches                                                                       |

The closures are `@Sendable`. `RecordOptions.builtInKeywords` holds words such as `password`, `card`, `email`, `phone` and `address`. An `IdentifierMatcher` is `.exact(String)`, also written as a string literal, or `.regex(NSRegularExpression)`.

### Sampling

Times are in milliseconds.

| Field               | Type                       | Default | What it does                                                                                 |
| ------------------- | -------------------------- | ------- | -------------------------------------------------------------------------------------------- |
| `touchMove`         | `Int?`                     | `50`    | At most one touch position per this many milliseconds. `nil` records none                    |
| `touchMoveCallback` | `Int`                      | `500`   | Touch positions are collected this long, then recorded as one event                          |
| `touchInteraction`  | `Bool`                     | `true`  | `false` records no touch interactions                                                        |
| `touchInteractions` | `[TouchInteraction: Bool]` | `[:]`   | Turns single interactions off: `.touchStart`, `.touchEnd`, `.touchCancel`, `.focus`, `.blur` |
| `scroll`            | `Int`                      | `100`   | At most one scroll position per scrolling view per this many milliseconds                    |
| `input`             | `InputSampling`            | `.all`  | `.all` records every change to an input; `.last` only its value when editing ends            |
| `mutation`          | `Int`                      | `100`   | At most one UI change event per this many milliseconds                                       |

## Options from data

`RecordOptions.from` and `UploadOptions.from` read options from data, such as remote settings, so that you can change them without a release of your app:

```swift
let own = RecordOptions(
  blockSelector: ["account_map"],
  errorHandler: { error in print(error) })
var record = RecordOptions.from(settings, base: own)
record.maskAllInputs = true
```

```json
{
  "maskTextKeywords": ["salary", "iban"],
  "maskTextPatterns": ["\\bCH\\d{2}\\b"],
  "blockSelector": ["account_map", { "pattern": "^payment_", "flags": "i" }],
  "sampling": { "scroll": 250, "input": "last" }
}
```

- `settings` is the text of a JSON object, or a `[String: Any]`.
- The second argument is your own options. The settings change what they hold and leave the rest. `UploadOptions.from` always needs it; without it `RecordOptions.from` changes the defaults.
- The names are those of every rrmobile SDK, so the same settings work in all your apps, except for their patterns. `sampling.touchMove` is `false` for none, `sampling.input` is `all` or `last`, and `sampling.touchInteraction` is `true`, `false` or a map such as `{ "Focus": false }`. `allowedRedirects` is `any`, `sameHost` or `none`.
- A regular expression is a map with `pattern` and `flags`, of which `i`, `m` and `s` are read. In `maskTextPatterns` plain text is a pattern too.
- **Do not share patterns between platforms**, in `maskTextPatterns` or in a selector. Each platform reads them with an engine of its own, so a pattern that works on one can fail on another, or match something else. Write the patterns in these settings for iOS, and test them there. For example, `(?<card_number>\d{16})` is a pattern in JavaScript and not on iOS, where the name of a group has no `_`.
- A list replaces your list. `sampling`, `maskInputOptions` and `meta` are changed key by key.
- For `UploadOptions.from` the record options are in a map under `record`. `serverUrl`, `publicApiKey` and options that are code, such as `errorHandler`, are never read from settings: set them in your own options.
- Nothing is thrown. A setting that cannot be used is left out and reported to `errorHandler`, by name and without its value. A pattern that cannot be read matches everything.
- Settings can turn masking off, and a list they hold can lack an entry of yours. What must hold whatever they say, set afterwards, as `maskAllInputs` above.
- Settings that arrive while a recording runs hold from the next `start`.

## Modifiers

SwiftUI modifiers on `View`:

```swift
func rrBlock() -> some View
func rrMask() -> some View
func rrUnmask() -> some View
func rrIgnore() -> some View
func rrIdentifier(_ identifier: String) -> some View
func rrImageUrl(_ url: URL?) -> some View
func rrImageUrl(_ url: String?) -> some View
func rrScreenName(_ name: String) -> some View
```

| Modifier       | What it does                                                                                                         |
| -------------- | -------------------------------------------------------------------------------------------------------------------- |
| `rrBlock`      | Records nothing of the view: a placeholder of the same size takes its place                                          |
| `rrMask`       | Masks the view's text and the values of its inputs                                                                   |
| `rrUnmask`     | Records text and values as they are. A password input is unmasked only when the modifier is on the input itself      |
| `rrIgnore`     | Records the inputs in the view, but not the changes to their values                                                  |
| `rrIdentifier` | Gives the view the identifier that selectors and keywords match. It is also its accessibility identifier             |
| `rrImageUrl`   | Records the view's picture by the address it was loaded from. Only `http` and `https` addresses; `nil` marks nothing |
| `rrScreenName` | Names the screen each time the view appears                                                                          |

The first four apply to the view and everything inside it. A UIKit view's identifier is its `accessibilityIdentifier`.

## UIKit

Methods on `UIView` and `UIImageView`, and a field for Interface Builder:

```swift
extension UIView {
    @IBInspectable var rrClass: String?
    func rrBlock(_ on: Bool = true)
    func rrMask(_ on: Bool = true)
    func rrUnmask(_ on: Bool = true)
    func rrIgnore(_ on: Bool = true)
    func rrIdentifier(_ identifier: String)
}
extension UIImageView {
    func rrImageUrl(_ url: URL?)
    func rrImageUrl(_ url: String?)
}
```

| Member         | What it does                                                                                                                                                                     |
| -------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rrClass`      | rrweb's class names on the view, separated by spaces: `rr-block`, `rr-ignore`, `rr-mask` and `rr-unmask`. Interface Builder shows it as **Rr Class** in the Attributes inspector |
| `rrBlock`      | Adds `rr-block` to `rrClass`, or with `false` takes it off. The same holds for `rrMask`, `rrUnmask` and `rrIgnore`, which do what the modifiers of the same name do              |
| `rrIdentifier` | Sets the view's `accessibilityIdentifier`, the identifier that selectors and keywords match                                                                                      |
| `rrImageUrl`   | Records the image view's picture by the address it was loaded from. Only `http` and `https` addresses; `nil` takes it off                                                        |

A marker on a UIKit view applies to the view and everything inside it, SwiftUI views included.

## Events

```swift
public struct Event: Sendable, Equatable, Encodable {
    public let type: Int
    public let data: JSONValue
    public let timestamp: Int64
    public func json() -> String
}
public struct RecordedEvent: Sendable, Equatable {
    public let event: Event
    public let isCheckout: Bool
}
public struct StopHandle: Sendable {
    public func stop()
    public func callAsFunction()
}
public enum Annotation: Sendable, Equatable {
    case caption(String?)
    case timelineMarker(String)
}
public enum JSONValue: Sendable, Equatable {
    case string(String), number(Double), bool(Bool), array([JSONValue]), object([String: JSONValue]), null
}
```

- An `Event` is in rrweb's envelope: `type` is one of rrweb's event type numbers, and `timestamp` is in milliseconds since the Unix epoch. `json()` returns it as one JSON object.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.
- `RecordedEvent` is an element of `recordedEvents`.
- `stop()`, or calling the handle, stops its recording. A second call does nothing.
- A caption shows on the replay until the next one; `nil` or an empty text clears it. A timeline marker is a point on the replay's timeline; one with empty text is ignored.
- A `JSONValue` is written as a literal: `["cartSize": 3, "express": true]`. Its `json()` returns it as JSON.

## ViewInfo

What `maskInputFn`, `maskTextFn` and `transformImageUrlFn` learn about the view a value belongs to. It gives no access to the view itself.

| Field        | Type            | What it is                                                                                                                   |
| ------------ | --------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `kind`       | `ViewInfo.Kind` | `.input`, `.text` or `.image`                                                                                                |
| `inputKind`  | `InputKind?`    | For an input that is not a password input: `.text`, `.textarea`, `.email`, `.number`, `.tel`, `.url`, `.search` or `.select` |
| `isPassword` | `Bool`          | `true` for a password input                                                                                                  |
| `identifier` | `String?`       | The view's identifier, when it has one                                                                                       |

`InputKind` is also the key of `maskInputOptions`.

## RecordPlugin

```swift
public struct RecordPlugin {
    public typealias Callback = @Sendable (JSONValue) -> Void
    public typealias Stop = @Sendable () -> Void
    public typealias Observer = @Sendable (_ callback: @escaping Callback, _ context: UIApplication, _ options: Any?) throws -> Stop
    public typealias EventProcessor = @Sendable (Event) throws -> Event

    public init(name: String, options: Any? = nil, observer: Observer? = nil, eventProcessor: EventProcessor? = nil)
}
```

- `name` is in every event the plugin adds. It must not start with `rrmobile/`, which is the SDK's own.
- `observer` is called once when the recording starts, with `options` as given. Each call of `callback` adds a plugin event with that payload. It returns the function that stops it.
- `eventProcessor` changes every event before it reaches `emit`.

## Web views

```swift
public struct WebViewOptions: Sendable, Equatable {
    public init(allowedOrigins: [String], scriptUrl: String? = nil, scriptIntegrity: String? = nil, keepDataUrls: Bool = false)
}

open class RRWebView: WKWebView {
    public init(frame: CGRect = .zero, configuration: WKWebViewConfiguration = WKWebViewConfiguration(), options: WebViewOptions)
}

public struct RecordedWebView: UIViewRepresentable {
    public init(
        options: WebViewOptions,
        factory: @escaping @MainActor () -> WKWebView = { WKWebView(frame: .zero, configuration: WKWebViewConfiguration()) },
        onCreated: @escaping @MainActor (WKWebView) -> Void = { _ in },
        onRelease: @escaping @MainActor (WKWebView) -> Void = { _ in },
        update: @escaping @MainActor (WKWebView) -> Void = { _ in }
    )
}
```

| Option            | What it is                                                                                                                                   |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| `allowedOrigins`  | The origins whose pages are recorded, such as `https://shop.example.com`                                                                     |
| `scriptUrl`       | Where the page loads rrweb's recorder. `nil` for `WebViewOptions.defaultScriptUrl`, rrweb 2.4.0 from rrweb's CDN. Set with `scriptIntegrity` |
| `scriptIntegrity` | The script's integrity hash, such as `sha384-…`. `nil` for the default script's, `WebViewOptions.defaultScriptIntegrity`                     |
| `keepDataUrls`    | Keeps `data:` URLs in the page's events. They can hold the page's image data                                                                 |

- `RRMobile.recordWebView` returns a `WebViewHandle`. Its `stop()`, or calling it, ends the recording of that web view's pages.
- `RRWebView` is a `WKWebView` that records its own pages, and stops when it is let go of. It is open, so an app can extend it.
- `RecordedWebView` shows a web view in SwiftUI and records its pages. Load the first page in `onCreated`.

[Web views on iOS](/guide/ios/web-views) shows how to use them, and [Web views](/features/004-web-views) explains how it works.

## Errors

`errorHandler` gets the recorder's `RRMobileError` and the uploader's `RRMobileUploadError`. Without one, the uploader writes its errors to the unified log.

| Error                                 | When                                                                                                                                                                                                  |
| ------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `RRMobileError.notOnMainThread`       | `record` is called off the main thread. Nothing is started                                                                                                                                            |
| `RRMobileError.alreadyRecording`      | `record` is called while a recording is active. No second one is started                                                                                                                              |
| `RRMobileError.invalidOption`         | An option has a value it cannot have. Its default is used                                                                                                                                             |
| `RRMobileError.readFailed`            | The UI could not be read this time. The recorder tries again                                                                                                                                          |
| `RRMobileError.unreadableSystem`      | This release of iOS keeps its UI in a form the SDK cannot read. The recording stops                                                                                                                   |
| `RRMobileError.reservedPluginName`    | A plugin's name starts with `rrmobile/`. The plugin is left out                                                                                                                                       |
| `RRMobileError.webView`               | A web view cannot be recorded as asked, or a recorded page reported a failure                                                                                                                         |
| `RRMobileUploadError.notOnMainThread` | `start` is called off the main thread. Nothing is started                                                                                                                                             |
| `RRMobileUploadError.invalidOption`   | An option has a value it cannot have. A number gets its default, and with any other option nothing is started. In the next release also when your server answers a compressed request with 400 or 415 |
| `RRMobileUploadError.queueFull`       | The queue of unsent events is full. Events are dropped until it has been sent                                                                                                                         |

Each error's `description` says what happened. A send that fails is not reported: the uploader sends the events again.
