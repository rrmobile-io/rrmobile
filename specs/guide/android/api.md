---
title: Android API
sidebarTitle: API
description: Every public call, option and type of the Android SDK 0.2.1, with its signature and default.
status: accepted
order: 5
---

# Android API

The public API of the Android SDK 0.2.1. The recorder's types are in `io.rrmobile.android`, and the uploader's in `io.rrmobile.android.upload`. The [modifiers](#modifiers) and `RecordedWebView` are in the artifact `record-compose`, in the package `io.rrmobile.android.compose`. [Record on Android](/guide/android/record) shows how they are used together.

- `RRMobileUpload` and `RRMobile` are objects. Java calls their functions as static methods.
- No call throws into the app. What goes wrong goes to `errorHandler`: see [Errors](#errors).
- Below 1.0 the API can still change.

## RRMobileUpload

Starts the recorder, gives the recording an ID and sends its events to a backend. The [Uploader](/api/uploader) page has its protocol and what it adds to a recording.

```kotlin
object RRMobileUpload {
    fun start(application: Application, options: UploadOptions)
    fun stop(resetRecordingId: Boolean)
    fun getRecordingId(): String
    fun addCustomEvent(tag: String, payload: Any? = null)
    fun addAnnotation(annotation: Annotation)
    fun addMeta(payload: Map<String, Any>)
    fun addPageviewMeta(payload: Map<String, Any>)
}
```

| Call              | What it does                                                                                                                                |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `start`           | Starts recording and sending. Called on the main thread. When the uploader is already started, it stops first, as `stop(false)` does        |
| `stop`            | Stops recording and closes the recording. With `true` the next `start` begins a new recording; with `false` it carries on with the same one |
| `getRecordingId`  | The recording's ID. When there is none yet, the ID the next `start` uses                                                                    |
| `addCustomEvent`  | Adds a custom event. Called before the recording has started, the event is kept with its own time and sent once it has                      |
| `addAnnotation`   | Adds a caption or a timeline marker, kept the same way                                                                                      |
| `addMeta`         | Adds to the recording's metadata. Values are strings, numbers and booleans                                                                  |
| `addPageviewMeta` | Adds metadata for the current screen. Values are strings, numbers and booleans                                                              |

### UploadOptions

```kotlin
UploadOptions(serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws", publicApiKey = "public_key_...")
```

| Option                  | Type                                 | Default           | What it is                                                                                                                                                                |
| ----------------------- | ------------------------------------ | ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `serverUrl`             | `String`                             | required          | Where events are sent: an `http`, `https`, `ws` or `wss` URL. `{recordingId}` is replaced by the ID                                                                       |
| `publicApiKey`          | `String`                             | required          | The backend's public, write-only key, sent with every request                                                                                                             |
| `meta`                  | `Map<String, Any>`                   | empty             | Added to the recording's metadata when it starts                                                                                                                          |
| `sessionTimeout`        | `Long`                               | `1800000`, 30 min | Milliseconds in the background after which the app's return starts a new recording                                                                                        |
| `maxQueueBytes`         | `Long`                               | `10000000`        | The most the queue of unsent events holds, in bytes of JSON                                                                                                               |
| `sendInterval`          | `Long`                               | `5000`            | Milliseconds an event waits before it is sent by POST, while the WebSocket is not open. At least 1000. Comes in the next release                                          |
| `maxRetryInterval`      | `Long`                               | `60000`           | The wait doubles after each request that failed, up to this many milliseconds. At least 1000. Comes in the next release                                                   |
| `requestTimeout`        | `Long`                               | `30000`           | A request with no answer after this many milliseconds has failed, and is sent again. At least 1000. Comes in the next release                                             |
| `maxRequestBytes`       | `Long`                               | `65000`           | The most bytes of events in one request. A larger event has a request of its own. Comes in the next release                                                               |
| `maxSocketMessageBytes` | `Long`                               | `1000000`         | An event with more bytes than this is sent by POST, also while the WebSocket is open. Set it to what your server or proxy takes in one message. Comes in the next release |
| `record`                | `RecordOptions`                      | `RecordOptions()` | The recorder's options. Its `errorHandler` also gets the uploader's errors                                                                                                |
| `emit`                  | `((Event, Boolean, Long?) -> Unit)?` | `null`            | Also gets every event, with its place in the recording. A `recording-meta` event has none                                                                                 |
| `allowedRedirects`      | `AllowedRedirects`                   | `ANY`             | Which redirects are followed: `ANY`, `SAME_HOST` (same scheme, host and port) or `NONE`                                                                                   |

The recorder's `includePii` also decides what the uploader puts in the recording's metadata.

## RRMobile

The recorder. An app that uses the uploader does not call `record` or `recordAsFlow` itself.

```kotlin
object RRMobile {
    fun record(
        application: Application,
        options: RecordOptions = RecordOptions(),
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle
    fun recordAsFlow(application: Application, options: RecordOptions = RecordOptions()): Flow<RecordedEvent>
    fun setScreenName(name: String)
    fun addCustomEvent(tag: String, payload: Any? = null)
    fun addAnnotation(annotation: Annotation)
    fun takeFullSnapshot(isCheckout: Boolean = false)
    fun recordWebView(webView: WebView, options: WebViewOptions): WebViewHandle
}
```

| Call               | What it does                                                                                                                        |
| ------------------ | ----------------------------------------------------------------------------------------------------------------------------------- |
| `record`           | Starts a recording, on the main thread. `emit` gets every event, one at a time and in order. One recording runs at a time           |
| `recordAsFlow`     | The same as a cold flow: collecting it starts the recording, and cancelling the collector stops it. It never drops an event         |
| `setScreenName`    | Names the current screen, until the next call or until another activity comes to the front. With no recording, the next one uses it |
| `addCustomEvent`   | Adds a custom event. `payload` is anything JSON can hold: strings, numbers, booleans, lists and maps with string keys               |
| `addAnnotation`    | Adds a caption or a timeline marker                                                                                                 |
| `takeFullSnapshot` | Records a meta event and the whole screen now                                                                                       |
| `recordWebView`    | Records the pages of a web view, on the main thread and before it loads the page: see [Web views](#web-views)                       |

`addCustomEvent`, `addAnnotation` and `takeFullSnapshot` do nothing when no recording is active.

### RecordOptions

Every option has a default. `copy(...)` returns the options with some of them changed.

| Option                | Type                               | Default      | What it does                                                                                                                           |
| --------------------- | ---------------------------------- | ------------ | -------------------------------------------------------------------------------------------------------------------------------------- |
| `plugins`             | `List<RecordPlugin>`               | empty        | Plugins that add events or change them before `emit`: see [RecordPlugin](#recordplugin)                                                |
| `errorHandler`        | `((Throwable) -> Unit)?`           | `null`       | Gets every error the recorder catches                                                                                                  |
| `checkoutEveryNth`    | `Int?`                             | `null`       | Takes a full snapshot after this many incremental events                                                                               |
| `checkoutEveryNms`    | `Long?`                            | `null`       | Takes a full snapshot when this many milliseconds have passed since the last one                                                       |
| `maskAllInputs`       | `Boolean`                          | `true`       | Masks the value of every input                                                                                                         |
| `maskInputOptions`    | `Map<InputKind, Boolean>`          | empty        | Which kinds of input are masked, when `maskAllInputs` is `false`                                                                       |
| `maskInputFn`         | `((String, ViewInfo) -> String)?`  | `null`       | Makes an input's masked value. Without it, one `*` per character                                                                       |
| `maskTextFn`          | `((String, ViewInfo) -> String)?`  | `null`       | Makes the masked form of other text. Without it, a `*` for each character but white space                                              |
| `maskTextKeywords`    | `List<String>`                     | built-in     | Masks a text when a word of its view's test tag is in the list. Empty turns this off                                                   |
| `maskTextPatterns`    | `List<Regex>`                      | built-in     | Masks a text that matches: email addresses, card numbers, phone numbers. Empty turns it off                                            |
| `blockSelector`       | `List<Any>`                        | empty        | Blocks every view whose test tag matches: a `String` equal to it, or a `Regex`                                                         |
| `ignoreSelector`      | `List<Any>`                        | empty        | Ignores every input whose test tag matches                                                                                             |
| `maskTextSelector`    | `List<Any>`                        | empty        | Masks every view whose test tag matches, and every view inside it                                                                      |
| `transformImageUrlFn` | `((String, ViewInfo) -> String?)?` | `null`       | Changes the address recorded for a network image. `null` records a placeholder                                                         |
| `includePii`          | `Boolean`                          | `false`      | Puts the device model and the user's language in every meta event                                                                      |
| `inlineIconSize`      | `Int`                              | `36`         | A vector drawable in one color in a View, no larger than this many points, is recorded with its pixels. `0` records none               |
| `maxInlineIconLength` | `Int`                              | `10000`      | A picture recorded with its pixels is left out when its `data:` address is longer than this many characters. Comes in the next release |
| `maxDrawingLength`    | `Int`                              | `10000`      | A drawing with more characters of path data than this is recorded without its paths. `0` records no paths. Comes in the next release   |
| `sampling`            | `Sampling`                         | `Sampling()` | How often each kind of event is recorded                                                                                               |
| `emitExecutor`        | `Executor?`                        | `null`       | Where `emit` is called. Without it, on the recorder's background thread                                                                |

The built-in lists are `RecordOptions.DefaultMaskTextKeywords`, with words such as `password`, `card`, `email`, `phone` and `address`, and `RecordOptions.DefaultMaskTextPatterns`.

### Sampling

Times are in milliseconds.

| Field               | Type                             | Default | What it does                                                                            |
| ------------------- | -------------------------------- | ------- | --------------------------------------------------------------------------------------- |
| `touchMove`         | `Long?`                          | `50`    | At most one touch position per this many milliseconds. `null` records none              |
| `touchMoveCallback` | `Long`                           | `500`   | Touch positions are collected this long, then recorded as one event                     |
| `touchInteraction`  | `Boolean`                        | `true`  | `false` records no touch interactions                                                   |
| `touchInteractions` | `Map<TouchInteraction, Boolean>` | empty   | Turns single interactions off: `Focus`, `Blur`, `TouchStart`, `TouchEnd`, `TouchCancel` |
| `scroll`            | `Long`                           | `100`   | At most one scroll position per scrolling view per this many milliseconds               |
| `input`             | `InputSampling`                  | `All`   | `All` records every change to an input; `Last` only its value when editing ends         |
| `mutation`          | `Long`                           | `100`   | At most one UI change event per this many milliseconds                                  |

## Options in a block

In the next release an app writes its options in a block, and not as arguments:

```kotlin
UploadOptions("https://replay.example.com/recordings/{recordingId}/events/ws", "public_key_...") {
    meta = mapOf("appVersion" to "2.4.0")
    record = RecordOptions {
        maskTextSelector = listOf("account_number")
        sampling = Sampling { scroll = 150 }
    }
}
```

| Now                                                  | In the next release                            |
| ---------------------------------------------------- | ---------------------------------------------- |
| `RecordOptions()`                                    | the same                                       |
| `RecordOptions(includePii = true)`                   | `RecordOptions { includePii = true }`          |
| `UploadOptions(serverUrl = url, publicApiKey = key)` | the same                                       |
| `UploadOptions(url, key, meta = meta)`               | `UploadOptions(url, key) { this.meta = meta }` |
| `options.copy(inlineIconSize = 0)`                   | `options.copy { inlineIconSize = 0 }`          |

- This holds for `RecordOptions`, `Sampling`, `UploadOptions` and `WebViewOptions`. Their options keep their names, types and defaults.
- In the fourth row `meta` is a variable of your function. `this.meta` is the option of that name.
- An option cannot be read in a block, so `includePii = includePii` does not compile. For a property of your class, write `includePii = this@Settings.includePii`.
- Java uses the class's `Builder`:

  ```java
  RecordOptions.Builder record = new RecordOptions.Builder();
  record.setIncludePii(true);
  UploadOptions.Builder upload = new UploadOptions.Builder(url, key);
  upload.setRecord(record.build());
  RRMobileUpload.start(application, upload.build());
  ```

## Options from data

In the next release `RecordOptions.from` and `UploadOptions.from` read options from data, such as remote settings, so that you can change them without a release of your app:

```kotlin
val own = RecordOptions {
    blockSelector = listOf("account_map")
    errorHandler = { error -> Log.w("replay", error) }
}
val record = RecordOptions.from(settings, own).copy { maskAllInputs = true }
```

```json
{
  "maskTextKeywords": ["salary", "iban"],
  "maskTextPatterns": ["\\bCH\\d{2}\\b"],
  "blockSelector": ["account_map", { "pattern": "^payment_", "flags": "i" }],
  "sampling": { "scroll": 250, "input": "last" }
}
```

- `settings` is the text of a JSON object, or a `Map<String, Any?>`. A `JSONObject` is passed as text, with `toString()`.
- The second argument is your own options. The settings change what they hold and leave the rest. `UploadOptions.from` always needs it; without it `RecordOptions.from` changes the defaults.
- The names are those of every rrmobile SDK, so the same settings work in all your apps, except for their patterns. `sampling.touchMove` is `false` for none, `sampling.input` is `all` or `last`, and `sampling.touchInteraction` is `true`, `false` or a map such as `{ "Focus": false }`. `allowedRedirects` is `any`, `sameHost` or `none`.
- A regular expression is a map with `pattern` and `flags`, of which `i`, `m` and `s` are read. In `maskTextPatterns` plain text is a pattern too.
- **Do not share patterns between platforms**, in `maskTextPatterns` or in a selector. Each platform reads them with an engine of its own, so a pattern that works on one can fail on another, or match something else. Write the patterns in these settings for Android, and test them there. For example, `(?<card_number>\d{16})` is a pattern in JavaScript and not on iOS, where the name of a group has no `_`.
- A list replaces your list. `sampling`, `maskInputOptions` and `meta` are changed key by key.
- For `UploadOptions.from` the record options are in a map under `record`. `serverUrl`, `publicApiKey` and options that are code, such as `errorHandler`, are never read from settings: set them in your own options.
- Nothing is thrown. A setting that cannot be used is left out and reported to `errorHandler`, by name and without its value. A pattern that cannot be read matches everything.
- Settings can turn masking off, and a list they hold can lack an entry of yours. What must hold whatever they say, set afterwards, as `maskAllInputs` above.
- Settings that arrive while a recording runs hold from the next `start`.

## Modifiers

Compose modifiers that change what is recorded of a view and everything inside it. They are in the artifact `record-compose`, and are imported from `io.rrmobile.android.compose`:

```kotlin
fun Modifier.rrBlock(): Modifier
fun Modifier.rrMask(): Modifier
fun Modifier.rrUnmask(): Modifier
fun Modifier.rrIgnore(): Modifier
fun Modifier.rrImageUrl(url: String?): Modifier
```

| Modifier     | What is recorded                                                                                           |
| ------------ | ---------------------------------------------------------------------------------------------------------- |
| `rrBlock`    | Nothing: a placeholder of the same size takes its place                                                    |
| `rrMask`     | The view, with its text and the values of its inputs masked                                                |
| `rrUnmask`   | The view, with text and values as they are                                                                 |
| `rrIgnore`   | An input, but not the changes to its value                                                                 |
| `rrImageUrl` | The network image the view shows, by its address. Without it an image is an empty box. `null` does nothing |

Selectors and keywords match a view's test tag, set with Compose's `Modifier.testTag`, or a View's identifier.

## Views

Functions on `View`. Java calls them as static methods of `RRViews`, such as `RRViews.rrBlock(view)`:

```kotlin
fun View.rrBlock(on: Boolean = true)
fun View.rrMask(on: Boolean = true)
fun View.rrUnmask(on: Boolean = true)
fun View.rrIgnore(on: Boolean = true)
fun View.rrImageUrl(url: String?)
fun View.rrIdentifier(name: String?)
```

| Function       | What it does                                                                                                           |
| -------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `rrBlock`      | What the `rrBlock` modifier does. `false` takes the marker off. The same holds for `rrMask`, `rrUnmask` and `rrIgnore` |
| `rrImageUrl`   | The network image the view shows, by its address. `null` takes it off                                                  |
| `rrIdentifier` | The identifier that selectors and keywords match, in place of the name of the view's `android:id`. `null` takes it off |

In XML, the same markers are words of `android:tag` (`rr-block`, `rr-mask`, `rr-unmask`, `rr-ignore`), or keyed tags inside the view with the resource IDs `rr_block`, `rr_mask`, `rr_unmask`, `rr_ignore`, `rr_identifier` and `rr_image_url`. A marker on a View holds for the composables inside it, and one on a composable for the Views inside it. [Views and XML on Android](/guide/android/views) shows them in use.

## Events

```kotlin
class Event(val type: Int, val data: Map<String, Any?>, val timestamp: Long) {
    fun toJson(): String
}
data class RecordedEvent(val event: Event, val isCheckout: Boolean)
class StopHandle {
    operator fun invoke()
}
sealed class Annotation {
    class Caption(val text: String? = null) : Annotation()
    class TimelineMarker(val text: String) : Annotation()
}
```

- An `Event` is in rrweb's envelope: `type` is one of rrweb's event type numbers, and `timestamp` is in milliseconds since the Unix epoch. `toJson()` returns it as one JSON object.
- `isCheckout` is `true` for the events that begin a fresh snapshot of the screen. A replay can start from any of them.
- `RecordedEvent` is an item of `recordAsFlow`.
- Calling a `StopHandle` stops its recording. A second call does nothing.
- A caption shows on the replay until the next one; no text clears it. A timeline marker is a point on the replay's timeline; one with empty text is ignored.

## ViewInfo

What `maskInputFn`, `maskTextFn` and `transformImageUrlFn` learn about the view a value belongs to. It gives no access to the view itself.

| Field        | Type         | What it is                                                                                                           |
| ------------ | ------------ | -------------------------------------------------------------------------------------------------------------------- |
| `kind`       | `ViewKind`   | `Input`, `Text` or `Image`                                                                                           |
| `inputKind`  | `InputKind?` | For an input that is not a password input: `Text`, `Textarea`, `Email`, `Number`, `Tel`, `Url`, `Search` or `Select` |
| `isPassword` | `Boolean`    | `true` for a password input                                                                                          |
| `identifier` | `String?`    | The view's test tag, when it has one                                                                                 |

`InputKind` is also the key of `maskInputOptions`.

## RecordPlugin

```kotlin
class RecordPlugin(
    val name: String,
    val options: Any? = null,
    val observer: ((callback: (payload: Any?) -> Unit, context: Application, options: Any?) -> (() -> Unit))? = null,
    val eventProcessor: ((event: Event) -> Event)? = null,
)
```

- `name` is in every event the plugin adds. It must not start with `rrmobile/`, which is the SDK's own.
- `observer` is called once when the recording starts, with `options` as given. Each call of `callback` adds a plugin event with that payload. It returns the function that stops it.
- `eventProcessor` changes every event before it reaches `emit`.

## Web views

```kotlin
class WebViewOptions(
    val allowedOrigins: Set<String>,
    val scriptUrl: String? = null,
    val scriptIntegrity: String? = null,
    val keepDataUrls: Boolean = false,
)

open class RRWebView(
    context: Context,
    options: WebViewOptions,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0,
) : WebView

@Composable
fun RecordedWebView(
    options: WebViewOptions,
    modifier: Modifier = Modifier,
    factory: (Context) -> WebView = { WebView(it) },
    onCreated: (WebView) -> Unit = {},
    onRelease: (WebView) -> Unit = { it.destroy() },
    update: (WebView) -> Unit = {},
)
```

| Option            | What it is                                                                                                                       |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `allowedOrigins`  | The origins whose pages are recorded, such as `https://shop.example.com`. `*.` matches subdomains. Not empty, and not `*` alone  |
| `scriptUrl`       | Where the page loads rrweb's recorder. `null` for `DEFAULT_SCRIPT_URL`, rrweb 2.4.0 from rrweb's CDN. Set with `scriptIntegrity` |
| `scriptIntegrity` | The script's integrity hash, such as `sha384-…`. `null` for the default script's, `DEFAULT_SCRIPT_INTEGRITY`                     |
| `keepDataUrls`    | Keeps `data:` URLs in the page's events. They can hold the page's image data                                                     |

- `RRMobile.recordWebView` returns a `WebViewHandle`. Its `stop()` ends the recording of that web view's pages.
- `RRWebView` is a `WebView` that records its own pages, and stops when it is destroyed. It is open, so an app can extend it.
- `RecordedWebView` shows a web view in Compose and records its pages. Load the first page in `onCreated`. The recording stops when the web view leaves the composition. It is in the artifact `record-compose`, and is imported from `io.rrmobile.android.compose`.

[Web views on Android](/guide/android/web-views) shows how to use them, and [Web views](/features/004-web-views) explains how it works.

## Errors

`errorHandler` gets a `Throwable`. Without one, the uploader writes its errors to the log.

| Error                           | When                                                                                                                                                                                                      |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `IllegalStateException`         | `record`, `recordWebView` or `RRMobileUpload.start` is called off the main thread, or `record` while a recording is active. Also when the upload queue is full: events are dropped until it has been sent |
| `IllegalArgumentException`      | An option has a value it cannot have, such as a `serverUrl` that is not a URL the uploader can use, or a plugin name that starts with `rrmobile/`                                                         |
| `UnsupportedOperationException` | A web view cannot run a script at the start of a page, so its pages cannot be recorded                                                                                                                    |

A send that fails is not reported: the uploader writes it to the log and sends the events again.
