---
title: Record on Kotlin Multiplatform
sidebarTitle: Record
description: Start recording in a Kotlin Multiplatform app on each target, send the recordings to a backend, name screens, add events, keep private data out, and record images and web pages.
status: accepted
order: 2
---

# Record on Kotlin Multiplatform

The recorder's types come from `io.rrmobile.kmp`, the composables and modifiers from `io.rrmobile.kmp.compose`, and the uploader's types from `io.rrmobile.kmp.upload`. To add them, see [Install on Kotlin Multiplatform](/guide/kmp/install). The code below leaves the imports out.

## Wrap the app's content

Put `RRMobileRoot` around what the app shows, once, in shared code:

```kotlin
@Composable
fun App() {
    RRMobileRoot {
        ShopApp()
    }
}
```

- It is how the SDK reaches the Compose screens on iOS, the desktop and the web. On Android it only shows its content.
- It changes neither layout nor drawing, and may stay while nothing is recorded.
- On iOS each Compose view of the app, one that `ComposeUIViewController` makes, needs its own. On the web, each canvas does.
- When it is missing, the recording holds no Compose screen, and `errorHandler` is told.

An app that shares only logic has no Compose screen to wrap, and leaves this step out.

## Start recording

The uploader starts the recorder and sends its events to a backend. Start it once, in the code of each target. Shared code cannot start a recording, but it can hold the options:

```kotlin
val uploadOptions = UploadOptions(
    serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
    publicApiKey = "public_key_...",
) {
    meta = mapOf("appVersion" to "2.4.0")
}
```

| Option         | What it is                                                                                               |
| -------------- | -------------------------------------------------------------------------------------------------------- |
| `serverUrl`    | Your backend. The uploader puts the recording's ID in place of `{recordingId}`                           |
| `publicApiKey` | The key your backend knows the app by. It ships inside the app, so it is not a secret                    |
| `meta`         | Data about the whole recording, such as the app's version. Each value is a string, a number or a boolean |
| `record`       | The recorder's options, such as the [privacy](#privacy) settings: `record = RecordOptions { ... }`       |

Options other than the first two are written in a block. In an app that comes from a version before 0.3.0, change them as [Options in a block](/guide/kmp/api#options-in-a-block) shows.

The uploader sends over a WebSocket and falls back to HTTP POST. It speaks the protocol of rrweb Cloud, the one rrweb's `@rrweb/browser-client` uses. The backend is yours; see [Replay](/guide/replay).

### Android

In the `Application`:

```kotlin
class ShopApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        RRMobileUpload.start(this, uploadOptions)
    }
}
```

### iOS

In a function in `iosMain`, here in the file `Recording.kt`:

```kotlin
fun startRecording() {
    RRMobileUpload.start(uploadOptions)
}
```

The Swift app calls it when it starts. `Shared` is the name of the shared framework:

```swift
import Shared
import SwiftUI

@main
struct ShopApp: App {
    init() {
        RecordingKt.startRecording()
    }

    var body: some Scene {
        WindowGroup { RootView() }
    }
}
```

### Desktop

On the thread that runs Compose, for example inside `application`:

```kotlin
fun main() = application {
    DisposableEffect(Unit) {
        RRMobileUpload.start(uploadOptions, VisitorStore.preferences("my-app"))
        onDispose { RRMobileUpload.stop(resetRecordingId = true) }
    }
    Window(onCloseRequest = ::exitApplication, title = "Shop") {
        App()
    }
}
```

- `VisitorStore` says where the visitor's ID is kept between starts of the app: `preferences(name)` in the user's preferences, or `file(folder)` in a folder of the app's. It is used only with `includePii = true`.
- A desktop app has no ID the system knows. Give one with `domain = "com.example.shop"` in its `UploadOptions`.
- An app counts as in the background while its window is hidden or minimized. `DesktopOptions { background = DesktopBackground.UNFOCUSED }`, a third argument of `start`, counts an app whose window lost the focus too.

### The web

In `main`, before the app is shown:

```kotlin
fun main() {
    RRMobileUpload.start(uploadOptions)
    ComposeViewport {
        App()
    }
}
```

On the web rrweb makes the recording, and the SDK adds the Compose screens to it: see [Kotlin Multiplatform on the web](/guide/kmp/web).

### While it records

These calls work in shared code, on every target:

```kotlin
RRMobileUpload.addMeta(mapOf("plan" to "pro"))
val id = RRMobileUpload.getRecordingId()
```

`getRecordingId()` returns the ID the recording is stored under, for example to put in a bug report.

To stop:

```kotlin
RRMobileUpload.stop(resetRecordingId = true)
```

With `resetRecordingId = true` the next `start` begins a new recording. With `false` it carries on with the same one, as when recording is paused.

## Record without the uploader

An app that sends events itself uses the recorder alone. It hands each event to `emit`:

```kotlin
// Android
val stop = RRMobile.record(application, options) { event, isCheckout ->
    queue.add(event.toJson())
}

// iOS, the desktop and the web
val stop = RRMobile.record(options) { event, isCheckout ->
    queue.add(event.toJson())
}

stop()
```

Or as a flow, with the same arguments but `emit`:

```kotlin
RRMobile.recordAsFlow(options).collect { recorded -> queue.add(recorded.event.toJson()) }
```

- `record` is called on the thread that runs the UI. With the flow, collecting starts the recording and cancelling the collector stops it. No event is dropped while the collector is busy.
- The events arrive one at a time and in order. On Android, iOS and the desktop, `emit` is not called on the main thread.
- One recording runs at a time. An app that uses the uploader does not call `record` itself.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.
- On the web an event is an `RRWebEvent`, rrweb's own object. It has `type`, `timestamp` and `toJson()` as well.

## Name screens

An app that keeps its screens in one activity, view controller or window names them itself. There are three ways, all in shared code.

**In the screen**, with any navigation library:

```kotlin
@Composable
fun CheckoutScreen() {
    RRScreenName("Checkout")
    // the screen's content
}
```

The name is set when the screen appears. A screen that stays in place under a dialog is not named again when the dialog closes: call `RRMobile.setScreenName` there when it matters.

**From Navigation Compose**, with the artifact `record-navigation` and one line beside the `NavHost`:

```kotlin
RRScreenNames(navController)
```

Each screen is named by its route as the app wrote it, such as `product/{id}`. The values of a route's arguments are never in the name. A function gives another name, or `null` to keep the current one:

```kotlin
RRScreenNames(navController) { entry ->
    if (entry.destination.route == "filters") null else entry.destination.route
}
```

**Anywhere**, with a call:

```kotlin
RRMobile.setScreenName("Checkout")
```

Without a name, a screen has the one the native SDK gives it on Android and iOS, the window's title on the desktop, and the page's address on the web.

## Events and markers

```kotlin
RRMobileUpload.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
RRMobileUpload.addAnnotation(Annotation.TimelineMarker("Checkout started"))
RRMobileUpload.addAnnotation(Annotation.Caption("Paying with a saved card"))
```

- A custom event carries a tag and any value that can be written as JSON. It is recorded as given, never masked, so keep private data out of it.
- A timeline marker is a point on the replay's timeline. A caption shows on the replay until the next one.
- Import `io.rrmobile.kmp.Annotation` by its name. With `io.rrmobile.kmp.*` alone, Kotlin takes its own `Annotation`.
- Without the uploader, the same calls are on `RRMobile`.
- No call throws when nothing is recording.

## Privacy

By default:

- What people type is masked in every input.
- Text outside inputs is masked when it looks private: an email address, a card number or a phone number, or a view whose test tag holds a word such as `password`, `card`, `email`, `phone` or `address`.
- A view that Compose marks as sensitive data is masked.
- The device's model is left out. `includePii = true` puts it in on Android and iOS. The user's language is recorded with and without it.

Masking happens before an event leaves the recorder, so nothing that is masked reaches the app or the backend.

Four modifiers change what is recorded of a view and everything inside it, on every target:

```kotlin
Box(Modifier.rrBlock()) { AccountMap() }
Text(cardNumber, Modifier.rrMask())
TextField(city, onCityChange, Modifier.rrUnmask())
TextField(query, onQueryChange, Modifier.rrIgnore())
```

| Modifier     | What is recorded                                            |
| ------------ | ----------------------------------------------------------- |
| `rrBlock()`  | Nothing: a placeholder of the same size takes its place     |
| `rrMask()`   | The view, with its text and the values of its inputs masked |
| `rrUnmask()` | The view, with text and values as they are                  |
| `rrIgnore()` | An input, but not what is typed into it                     |

Block wins over the others. For what Compose does not draw, such as a native view or the HTML of a page, see [Android and iOS](/guide/kmp/native#privacy) and [the web](/guide/kmp/web#privacy).

The same controls apply by test tag, set with `Modifier.testTag`, without another change to the view's code:

```kotlin
RecordOptions {
    blockSelector = listOf("account_map")
    maskTextSelector = listOf("account_number", Regex("^payment_"))
    ignoreSelector = listOf("search_field")
}
```

`maskTextKeywords` and `maskTextPatterns` replace the built-in words and patterns. `maskInputFn` and `maskTextFn` change how a value is masked.

## Images

An image is never recorded as pixels. One loaded from the network is recorded by its address when the app marks it; without an address it replays as an empty image:

```kotlin
Image(painter, contentDescription = null, Modifier.rrImageUrl(product.imageUrl))
```

An app that loads its images with Coil 3 adds the artifact `record-coil` and calls this once, in shared code:

```kotlin
RRMobileCoil.install()
```

The addresses of Coil's images are then recorded by themselves on iOS, the desktop and the web. On Android, `rrImageUrl` gives them.

An address that carries a token can be cut before it is recorded:

```kotlin
RecordOptions { transformImageUrlFn = { url, _ -> url.substringBefore('?') } }
```

Icons and other vector drawings need nothing: they are recorded by their paths ([Vector drawings](/features/001-vector-drawings)).

## Web pages

A page inside a web view is recorded with rrweb on Android and iOS, when the app wraps the web view and lists the page's origin:

```kotlin
RRWebView(
    WebViewOptions(allowedOrigins = setOf("https://shop.example.com")),
    onReady = { state.load("https://shop.example.com/help") },
) {
    HelpWebView(state)
}
```

It works with a web view composable of any library. [Web views on Kotlin Multiplatform](/guide/kmp/web-views) has the rest, and [Web views](/features/004-web-views) explains how it works.

## Errors

The SDK never throws into the app. What goes wrong is reported to `errorHandler`:

```kotlin
RecordOptions { errorHandler = { error -> println("replay: $error") } }
```

With the uploader, set it in `record`.

## Other options

| Option             | Default       | What it does                                                                           |
| ------------------ | ------------- | -------------------------------------------------------------------------------------- |
| `checkoutEveryNms` | none          | Takes a fresh snapshot of the screen this often, so a replay can start from there      |
| `checkoutEveryNth` | none          | The same, after this many events                                                       |
| `sampling`         | mostly 100 ms | How often UI changes, scrolling, typing and touch movement are recorded                |
| `plugins`          | none          | Plugins that add events of their own                                                   |
| `appVersion`       | none          | The app's version in the recording. On Android and iOS the native SDK knows it already |
| `appBuild`         | none          | The app's build number, the same way                                                   |

Options can also be read from data, such as remote settings: see [Options from data](/guide/kmp/api#options-from-data).

## Limits

- On the desktop the app's first window is recorded, with the dialogs it opens. A second window, the menu bar, the tray icon and a file dialog are not.
- On the desktop a Swing component inside a Compose screen is an empty box.
- On the desktop an app that ends right after `stop` can lose its last events.
- A font the app brings itself is replayed in the device's default font.

[Compose Multiplatform screens](/features/013-compose-multiplatform-screens) lists everything a replay shows, and what it leaves out.
