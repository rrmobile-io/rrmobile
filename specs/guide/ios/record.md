---
title: Record on iOS
sidebarTitle: Record
description: Start recording in an iOS app, send the recordings to a backend, name screens, add events, keep private data out, and record images and web pages.
status: accepted
order: 2
---

# Record on iOS

The recorder's types come from `RRMobileRecord`, and the uploader's from `RRMobileUpload`. To add them, see [Install on iOS](/guide/ios/install). The code below leaves the imports out after the first example.

## Start recording

The uploader starts the recorder and sends its events to a backend. Start it once, on the main thread, when the app starts:

```swift
import RRMobileRecord
import RRMobileUpload
import SwiftUI

@main
struct ShopApp: App {
    init() {
        RRMobileUpload.start(
            UploadOptions(
                serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
                publicApiKey: "public_key_...",
                meta: ["appVersion": "2.4.0"]
            )
        )
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

| Option         | What it is                                                                                               |
| -------------- | -------------------------------------------------------------------------------------------------------- |
| `serverUrl`    | Your backend. The uploader puts the recording's ID in place of `{recordingId}`                           |
| `publicApiKey` | The key your backend knows the app by. It ships inside the app, so it is not a secret                    |
| `meta`         | Data about the whole recording, such as the app's version. Each value is a string, a number or a boolean |
| `record`       | The recorder's options, such as the [privacy](#privacy) settings: `record: RecordOptions(...)`           |

The uploader sends over a WebSocket and falls back to HTTP POST. It speaks the protocol of rrweb Cloud, the one rrweb's `@rrweb/browser-client` uses. The backend is yours; see [Replay](/guide/replay).

- A backend on plain `http` needs the app to allow it, in its `Info.plist`. `localhost` in a simulator does not.
- When the app goes to the background, the uploader asks iOS for time to send what it holds. What is not sent by then waits until the app comes back, and is lost if iOS ends the app first.

While it records:

```swift
RRMobileUpload.addMeta(["plan": "pro"])
let id = RRMobileUpload.getRecordingId()
```

`getRecordingId()` returns the ID the recording is stored under, for example to put in a bug report.

To stop:

```swift
RRMobileUpload.stop(resetRecordingId: true)
```

With `resetRecordingId: true` the next `start` begins a new recording. With `false` it carries on with the same one, as when recording is paused.

## Record without the uploader

An app that sends events itself uses the recorder alone. It hands each event to the closure given last:

```swift
let stop = RRMobile.record(RecordOptions()) { event, isCheckout in
    queue.add(event)
}

stop()
```

Or as an async sequence:

```swift
for await recorded in RRMobile.recordedEvents(RecordOptions()) {
    queue.add(recorded.event)
}
```

- `record` takes no argument for the app: it finds the app's windows itself. It is called on the main thread; a call from anywhere else does not compile.
- The events arrive one at a time and in order, on a queue of the SDK's own. `emitQueue` in `RecordOptions` picks another.
- An event is an `Event` with `type`, `data` and `timestamp`. `json()` returns it as one JSON object, and it is `Encodable`.
- With the async sequence, asking for the first event starts the recording, and leaving the loop or cancelling its task stops it. Events wait in memory until the loop takes them, so a loop that never catches up uses more and more memory.
- One recording runs at a time. An app that uses the uploader does not call `record` itself.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.

## Name screens

By default a screen is named after the view controller in front, such as `CheckoutViewController`, when its class is the app's own. A SwiftUI screen has no class of the app's own, so it keeps the name of the last screen that had one, or the app's name. A SwiftUI app names each screen itself:

```swift
CheckoutView()
    .rrScreenName("Checkout")
```

`rrScreenName` names the screen each time its view appears, which is also when the user comes back to it. `RRMobile.setScreenName("Checkout")` works from anywhere. The name holds until the next one, or until a view controller of the app's own comes to the front.

## Events and markers

```swift
RRMobileUpload.addCustomEvent("checkout-started", payload: ["cartSize": 3])
RRMobileUpload.addAnnotation(.timelineMarker("Checkout started"))
RRMobileUpload.addAnnotation(.caption("Paying with a saved card"))
```

- A custom event carries a tag and any value that can be written as JSON. It is recorded as given, never masked, so keep private data out of it.
- A timeline marker is a point on the replay's timeline. A caption shows on the replay until the next one.
- Without the uploader, the same calls are on `RRMobile`.
- No call fails when nothing is recording. The uploader's calls may come before `start`: it keeps them and records them, with their own times, once its recording has begun. The recorder's calls do nothing then.

## Privacy

By default:

- What people type is masked in every input.
- Text outside inputs is masked when it looks private: an email address, a card number or a phone number, or a view whose [identifier](#identifiers) holds a word such as `password`, `card`, `email`, `phone` or `address`.
- A view that carries SwiftUI's `privacySensitive()` is masked.
- The device's model is left out. `includePii: true` puts it in. The user's language is recorded with and without it.

Masking happens before an event leaves the recorder, so nothing that is masked reaches the app or the backend.

Four modifiers change what is recorded of a view and everything inside it:

```swift
AccountMap().rrBlock()
Text(cardNumber).rrMask()
TextField("City", text: $city).rrUnmask()
TextField("Search", text: $query).rrIgnore()
```

| Modifier     | What is recorded                                            |
| ------------ | ----------------------------------------------------------- |
| `rrBlock()`  | Nothing: a placeholder of the same size takes its place     |
| `rrMask()`   | The view, with its text and the values of its inputs masked |
| `rrUnmask()` | The view, with text and values as they are                  |
| `rrIgnore()` | An input, but not what is typed into it                     |

Block wins over the others. `rrUnmask()` on a view also wins over `privacySensitive()` on it.

A UIKit view takes the same four as methods, or in Interface Builder, where its **Rr Class** field in the Attributes inspector holds rrweb's class names, separated by spaces:

```swift
accountMap.rrBlock()
cardNumberLabel.rrMask()
cityField.rrUnmask()
searchField.rrIgnore()
```

| Method       | In Interface Builder |
| ------------ | -------------------- |
| `rrBlock()`  | `rr-block`           |
| `rrMask()`   | `rr-mask`            |
| `rrUnmask()` | `rr-unmask`          |
| `rrIgnore()` | `rr-ignore`          |

`rrMask(false)` takes a marker off again, however it was set. [UIKit on iOS](/guide/ios/uikit) shows the UIKit side in full.

### Identifiers

The same controls apply by identifier, without touching the view's code:

```swift
Text(account.number)
    .rrIdentifier("account_number")

let options = RecordOptions(
    blockSelector: ["account_map"],
    ignoreSelector: ["search_field"],
    maskTextSelector: ["account_number", .regex(try! NSRegularExpression(pattern: "^payment_"))]
)
```

- A SwiftUI view's identifier is set with `rrIdentifier(_:)`. It also sets the accessibility identifier, so the app's UI tests and its recordings share it. SwiftUI keeps an identifier set with `accessibilityIdentifier(_:)` alone where the SDK cannot read it.
- A UIKit view's identifier is its `accessibilityIdentifier`.
- A view with no identifier is not matched by a selector or a word. The patterns still mask its text, because they are matched against the text itself.

`maskTextKeywords` and `maskTextPatterns` replace the built-in words and patterns. `maskInputFn` and `maskTextFn` change how a value is masked.

## Images

The screen is never captured. A picture from the network is recorded by its address when the app marks it; without an address it replays as an empty box of its size:

```swift
AsyncImage(url: product.imageUrl)
    .rrImageUrl(product.imageUrl)
```

- `rrImageUrl` works with SwiftUI's own `AsyncImage` and with any image library. Only an `http` or `https` address is recorded.
- In UIKit, call it on the image view: `photoView.rrImageUrl(product.imageUrl)`.
- A picture inside a masked view is recorded without its address.
- A small picture drawn in one color, such as most icons, is recorded with its pixels, because SwiftUI keeps no path for it ([Small one-color pictures](/features/005-small-one-color-pictures)). No other picture is.

An address that carries a token can be cut before it is recorded. A function that returns `nil` records a placeholder instead:

```swift
let options = RecordOptions(transformImageUrlFn: { url, _ in
    String(url.prefix { $0 != "?" })
})
```

## Web pages

A page inside a web view is recorded with rrweb when its origin is listed. Use the SwiftUI view:

```swift
RecordedWebView(
    options: WebViewOptions(allowedOrigins: ["https://shop.example.com"]),
    onCreated: { webView in
        webView.load(URLRequest(url: URL(string: "https://shop.example.com/help")!))
    }
)
```

Or `RRWebView`, a `WKWebView` that records its own pages, or `RRMobile.recordWebView(webView, options:)` for a web view the app already has, on the main thread and before it loads the page.

- The page needs JavaScript. A page of an origin that is not listed is recorded as a placeholder.
- A page loaded from a string needs a base URL of a listed origin.
- SwiftUI's own `WebView` of iOS 26 is not recorded: it stays a placeholder.

[Web views on iOS](/guide/ios/web-views) shows each way to record a web view, and [Web views](/features/004-web-views) explains how it works.

## Errors

The SDK never throws into the app. What goes wrong is reported to `errorHandler`:

```swift
let options = RecordOptions(errorHandler: { error in print("replay: \(error)") })
```

With the uploader, set it in `record`. The recorder reports an `RRMobileError`, and the uploader an `RRMobileUploadError`. Without an `errorHandler`, the uploader writes its errors to the unified log.

## Other options

| Option             | Default         | What it does                                                                      |
| ------------------ | --------------- | --------------------------------------------------------------------------------- |
| `checkoutEveryNms` | none            | Takes a fresh snapshot of the screen this often, so a replay can start from there |
| `checkoutEveryNth` | none            | The same, after this many events                                                  |
| `sampling`         | mostly 100 ms   | How often UI changes, scrolling, typing and touch movement are recorded           |
| `plugins`          | none            | Plugins that add events of their own                                              |
| `emitQueue`        | the SDK's queue | The queue the recorder's closure is called on                                     |

Options can also be read from data, such as remote settings: see [Options from data](/guide/ios/api#options-from-data).
