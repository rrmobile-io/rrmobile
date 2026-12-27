---
title: Record on Android
sidebarTitle: Record
description: Start recording in an Android app, send the recordings to a backend, name screens, add events, keep private data out, and record images and web pages.
status: accepted
order: 2
---

# Record on Android

The recorder's types come from `io.rrmobile.android`, the Compose modifiers and `RecordedWebView` from `io.rrmobile.android.compose`, and the uploader's types from `io.rrmobile.android.upload`. To add them, see [Install on Android](/guide/android/install). The code below leaves the imports out.

## Start recording

The uploader starts the recorder and sends its events to a backend. Start it once, on the main thread, when the app starts:

```kotlin
class App : Application() {
    override fun onCreate() {
        super.onCreate()
        RRMobileUpload.start(
            this,
            UploadOptions(
                serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
                publicApiKey = "public_key_...",
            ) {
                meta = mapOf("appVersion" to BuildConfig.VERSION_NAME)
            },
        )
    }
}
```

| Option         | What it is                                                                                         |
| -------------- | -------------------------------------------------------------------------------------------------- |
| `serverUrl`    | Your backend. The uploader puts the recording's ID in place of `{recordingId}`                     |
| `publicApiKey` | The key your backend knows the app by. It ships inside the app, so it is not a secret              |
| `meta`         | Data about the whole recording, such as the app's version                                          |
| `record`       | The recorder's options, such as the [privacy](#privacy) settings: `record = RecordOptions { ... }` |

Options other than the first two are written in a block. In an app that comes from a version before 0.3.0, change them as [Options in a block](/guide/android/api#options-in-a-block) shows.

`BuildConfig` is there when the module sets `buildFeatures { buildConfig = true }`.

The uploader sends over a WebSocket and falls back to HTTP POST. It speaks the protocol of rrweb Cloud, the one rrweb's `@rrweb/browser-client` uses. The backend is yours; see [Replay](/guide/replay).

While it records:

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

An app that sends events itself uses the recorder alone. It hands each event to the function given last:

```kotlin
val stop = RRMobile.record(application, RecordOptions()) { event, isCheckout ->
    queue.add(event)
}

stop()
```

Or as a Flow:

```kotlin
RRMobile.recordAsFlow(application, RecordOptions()).collect { (event, isCheckout) ->
    queue.add(event)
}
```

- `record` is called on the main thread. The events arrive one at a time and in order, on a background thread of the SDK. `emitExecutor` in `RecordOptions` picks another thread.
- One recording runs at a time. An app that uses the uploader does not call `record` itself.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.

## Name screens

By default a screen is named after the activity in front, such as `CheckoutActivity`. The SDK does not see navigation inside an activity, so an app with Compose navigation, or with fragments, names each screen itself:

```kotlin
navController.addOnDestinationChangedListener { _, destination, _ ->
    destination.route?.let(RRMobile::setScreenName)
}
```

`RRMobile.setScreenName("Checkout")` works anywhere on the main thread. The name holds until the next call or until another activity comes to the front.

## Events and markers

```kotlin
RRMobileUpload.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
RRMobileUpload.addAnnotation(Annotation.TimelineMarker("Checkout started"))
RRMobileUpload.addAnnotation(Annotation.Caption("Paying with a saved card"))
```

- A custom event carries a tag and any value that can be written as JSON. It is recorded as given, never masked, so keep private data out of it.
- A timeline marker is a point on the replay's timeline. A caption shows on the replay until the next one.
- Without the uploader, the same calls are on `RRMobile`.
- No call throws when nothing is recording. The uploader's calls may come before `start`: it keeps them and records them, with their own times, once its recording has begun. The recorder's calls do nothing then.

## Privacy

By default:

- What people type is masked in every input.
- Text outside inputs is masked when it looks private: an email address, a card number or a phone number, or a view whose test tag holds a word such as `password`, `card`, `email`, `phone` or `address`.
- A view that Compose marks as sensitive data is masked.
- The device's model is left out. `includePii = true` puts it in. The user's language is recorded with and without it.

Masking happens before an event leaves the recorder, so nothing that is masked reaches the app or the backend.

Four modifiers change what is recorded of a view and everything inside it:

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

Block wins over the others. A screen built with Views takes the same four as functions on the view, or as tags in XML: see [Views and XML on Android](/guide/android/views#privacy).

The same controls apply by test tag, set with `Modifier.testTag`, or by the name of a View's `android:id`, without touching the view's code:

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

An address that carries a token can be cut before it is recorded:

```kotlin
RecordOptions { transformImageUrlFn = { url, _ -> url.substringBefore('?') } }
```

In Views, call `rrImageUrl` on the image view: `photo.rrImageUrl(product.imageUrl)`.

Icons and other vector drawings in Compose need nothing: they are recorded by their paths ([Vector drawings](/features/001-vector-drawings)). In Views, a vector drawable in one color, up to 36 points, is recorded with its pixels ([Images](/guide/android/views#images)). A module that reads the address from Coil's `AsyncImage` by itself is pending.

## Web pages

A page inside a web view is recorded with rrweb when its origin is listed. Use the composable:

```kotlin
RecordedWebView(
    WebViewOptions(allowedOrigins = setOf("https://shop.example.com")),
    onCreated = { it.loadUrl("https://shop.example.com/help") },
)
```

Or `RRWebView`, a `WebView` that records its own pages, or `RRMobile.recordWebView(webView, options)` for a web view the app already has, on the main thread and before it loads the page. The page needs JavaScript. A page of an origin that is not listed is recorded as a placeholder. [Web views on Android](/guide/android/web-views) shows each way to record a web view, and [Web views](/features/004-web-views) explains how it works.

## Errors

The SDK never throws into the app. What goes wrong is reported to `errorHandler`:

```kotlin
RecordOptions { errorHandler = { error -> Log.w("replay", error) } }
```

## Other options

| Option             | Default | What it does                                                                      |
| ------------------ | ------- | --------------------------------------------------------------------------------- |
| `checkoutEveryNms` | none    | Takes a fresh snapshot of the screen this often, so a replay can start from there |
| `checkoutEveryNth` | none    | The same, after this many events                                                  |
| `sampling`         | 100 ms  | How often UI changes, scrolling, typing and touch movement are recorded           |
| `plugins`          | none    | Plugins that add events of their own                                              |

Options can also be read from data, such as remote settings: see [Options from data](/guide/android/api#options-from-data).
