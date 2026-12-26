---
title: Kotlin Multiplatform API
sidebarTitle: API
description: Every public call, option and type of the Kotlin Multiplatform SDK 0.2.0, with its signature, its default and the targets that have it.
status: accepted
order: 6
---

# Kotlin Multiplatform API

The public API of the Kotlin Multiplatform SDK 0.2.0. [Record on Kotlin Multiplatform](/guide/kmp/record) shows how it is used.

| Artifact            | Package                      | What is in it                                                                               |
| ------------------- | ---------------------------- | ------------------------------------------------------------------------------------------- |
| `record`            | `io.rrmobile.kmp`            | `RRMobile`, the options, events and other types                                             |
| `record-compose`    | `io.rrmobile.kmp.compose`    | [`RRMobileRoot`, the modifiers](#composables-and-modifiers), `RRScreenName` and `RRWebView` |
| `upload`            | `io.rrmobile.kmp.upload`     | `RRMobileUpload`, `UploadOptions`, `VisitorStore`                                           |
| `record-navigation` | `io.rrmobile.kmp.navigation` | [`RRScreenNames` and `recordScreenNames`](#screen-names)                                    |
| `record-coil`       | `io.rrmobile.kmp.coil`       | [`RRMobileCoil`](#images-from-coil)                                                         |

- A call that starts a recording exists only in the code of a target. Everything else is in common code, unless this page says otherwise.
- No call throws into the app. What goes wrong goes to `errorHandler`: see [Errors](#errors).
- Below 1.0 the API can still change.

## RRMobileUpload

Starts the recorder, gives the recording an ID and sends its events to a backend. The [Uploader](/api/uploader) page has its protocol and what it adds to a recording.

```kotlin
// Common code
object RRMobileUpload {
    fun stop(resetRecordingId: Boolean)
    fun getRecordingId(): String
    fun addCustomEvent(tag: String, payload: Any? = null)
    fun addAnnotation(annotation: Annotation)
    fun addMeta(payload: Map<String, Any>)
    fun addPageviewMeta(payload: Map<String, Any>)
}
```

`start` has the arguments of its target:

```kotlin
// Android
fun start(application: Application, options: UploadOptions)

// iOS
fun start(options: UploadOptions)

// The desktop
fun start(
    options: UploadOptions,
    visitorStore: VisitorStore,
    desktop: DesktopOptions = DesktopOptions(),
)

// The web
fun start(
    options: UploadOptions,
    web: WebOptions = WebOptions(),
    emit: ((event: RRWebEvent, sequenceId: Long?) -> Unit)? = null,
)
```

| Call              | What it does                                                                                                                                     |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `start`           | Starts recording and sending. Called on the thread that runs the UI. When the uploader is already started, it stops first, as `stop(false)` does |
| `stop`            | Stops recording and closes the recording. With `true` the next `start` begins a new recording; with `false` it carries on with the same one      |
| `getRecordingId`  | The recording's ID. When there is none yet, the ID the next `start` uses. An empty string on iOS in an app without the iOS SDK                   |
| `addCustomEvent`  | Adds a custom event                                                                                                                              |
| `addAnnotation`   | Adds a caption or a timeline marker                                                                                                              |
| `addMeta`         | Adds to the recording's metadata. Values are strings, numbers and booleans                                                                       |
| `addPageviewMeta` | Adds metadata for the current screen. Values are strings, numbers and booleans                                                                   |

### UploadOptions

```kotlin
UploadOptions(serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws", publicApiKey = "public_key_...")
```

| Option                  | Type                                 | Default           | What it is                                                                                                                                                                                |
| ----------------------- | ------------------------------------ | ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `serverUrl`             | `String`                             | required          | Where events are sent: an `http`, `https`, `ws` or `wss` URL. `{recordingId}` is replaced by the ID                                                                                       |
| `publicApiKey`          | `String`                             | required          | The backend's public, write-only key, sent with every request                                                                                                                             |
| `meta`                  | `Map<String, Any>`                   | empty             | Added to the recording's metadata when it starts                                                                                                                                          |
| `sessionTimeout`        | `Long`                               | `1800000`, 30 min | Milliseconds in the background after which the app's return starts a new recording. Not on the web                                                                                        |
| `maxQueueBytes`         | `Long`                               | `10000000`        | The most the queue of unsent events holds, in bytes of JSON. Not on the web                                                                                                               |
| `sendInterval`          | `Long`                               | `5000`            | Milliseconds an event waits before it is sent by POST, while the WebSocket is not open. At least 1000. Comes in the next release. Not on the web                                          |
| `maxRetryInterval`      | `Long`                               | `60000`           | The wait doubles after each request that failed, up to this many milliseconds. At least 1000. Comes in the next release. Not on the web                                                   |
| `requestTimeout`        | `Long`                               | `30000`           | A request with no answer after this many milliseconds has failed, and is sent again. At least 1000. Comes in the next release. Not on the web                                             |
| `maxRequestBytes`       | `Long`                               | `65000`           | The most bytes of events in one request. A larger event has a request of its own. Comes in the next release. Not on the web                                                               |
| `maxSocketMessageBytes` | `Long`                               | `1000000`         | An event with more bytes than this is sent by POST, also while the WebSocket is open. Set it to what your server or proxy takes in one message. Comes in the next release. Not on the web |
| `record`                | `RecordOptions`                      | `RecordOptions()` | The recorder's options. Its `errorHandler` also gets the uploader's errors                                                                                                                |
| `emit`                  | `((Event, Boolean, Long?) -> Unit)?` | `null`            | Also gets every event, with its place in the recording. A `recording-meta` event has none. On the web, `start` takes one of its own                                                       |
| `allowedRedirects`      | `AllowedRedirects`                   | `ANY`             | Which redirects are followed: `ANY`, `SAME_HOST` (same scheme, host and port) or `NONE`. Not on the web                                                                                   |
| `domain`                | `String?`                            | `null`            | The desktop only: the app's ID for the recording's metadata, such as `com.example.shop`                                                                                                   |

The recorder's `includePii` also decides what the uploader puts in the recording's metadata.

### VisitorStore

Where the uploader keeps the visitor's ID between starts of a desktop app. It is read and made only with `includePii`.

| Call                                     | Where the ID is kept                                                                                                            |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `VisitorStore.preferences(name: String)` | In the user's preferences, under the app's own name. A packaged app needs the [module `java.prefs`](/guide/kmp/install#desktop) |
| `VisitorStore.file(folder: File)`        | In a file in a folder of the app's                                                                                              |

## RRMobile

The recorder. An app that uses the uploader does not call `record` or `recordAsFlow` itself.

```kotlin
// Common code
object RRMobile {
    fun setScreenName(name: String)
    fun addCustomEvent(tag: String, payload: Any? = null)
    fun addAnnotation(annotation: Annotation)
    fun takeFullSnapshot(isCheckout: Boolean = false)
}
```

The other calls are in the code of a target:

```kotlin
// Android
fun record(application: Application, options: RecordOptions = RecordOptions(), emit: (event: Event, isCheckout: Boolean) -> Unit): StopHandle
fun recordAsFlow(application: Application, options: RecordOptions = RecordOptions()): Flow<RecordedEvent>
fun recordWebView(webView: WebView, options: WebViewOptions): WebViewHandle

// iOS
fun record(options: RecordOptions = RecordOptions(), emit: (event: Event, isCheckout: Boolean) -> Unit): StopHandle
fun recordAsFlow(options: RecordOptions = RecordOptions()): Flow<RecordedEvent>
fun recordWebView(webView: WKWebView, options: WebViewOptions): WebViewHandle
fun attach(options: AttachOptions = AttachOptions()): StopHandle

// The desktop
fun record(options: RecordOptions = RecordOptions(), desktop: DesktopOptions = DesktopOptions(), emit: (event: Event, isCheckout: Boolean) -> Unit): StopHandle
fun recordAsFlow(options: RecordOptions = RecordOptions(), desktop: DesktopOptions = DesktopOptions()): Flow<RecordedEvent>

// The web
fun record(options: RecordOptions = RecordOptions(), web: WebOptions = WebOptions(), emit: (event: RRWebEvent, isCheckout: Boolean) -> Unit): StopHandle
fun recordAsFlow(options: RecordOptions = RecordOptions(), web: WebOptions = WebOptions()): Flow<RecordedRRWebEvent>
fun attach(options: RecordOptions = RecordOptions()): StopHandle
```

| Call               | What it does                                                                                                                            |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------- |
| `record`           | Starts a recording, on the thread that runs the UI. `emit` gets every event, one at a time and in order. One recording runs at a time   |
| `recordAsFlow`     | The same as a cold flow: collecting it starts the recording, and cancelling the collector stops it. It never drops an event             |
| `attach`           | Joins a recording that Swift started, or on the web one that the page started with rrweb. It may be called before that recording starts |
| `recordWebView`    | Records the pages of a web view, on the main thread and before it loads the page: see [Web views](#web-views)                           |
| `setScreenName`    | Names the current screen, until the next call. With no recording, the next one uses it                                                  |
| `addCustomEvent`   | Adds a custom event. `payload` is anything JSON can hold: strings, numbers, booleans, lists and maps with string keys                   |
| `addAnnotation`    | Adds a caption or a timeline marker                                                                                                     |
| `takeFullSnapshot` | Records a meta event and the whole screen now. On the web, only in a recording that `RRMobile.record` started                           |

On Android and iOS the common calls also reach a recording that the app started with the native SDK. With no recording, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` do nothing, except that the web keeps custom events and annotations for the next one.

### RecordOptions

Every option has a default. `copy(...)` returns the options with some of them changed.

| Option                | Type                               | Default      | What it does                                                                                                                                                                |
| --------------------- | ---------------------------------- | ------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `plugins`             | `List<RecordPlugin>`               | empty        | Plugins that add events or change them before `emit`: see [RecordPlugin](#recordplugin)                                                                                     |
| `errorHandler`        | `((Throwable) -> Unit)?`           | `null`       | Gets every error the recorder catches                                                                                                                                       |
| `checkoutEveryNth`    | `Int?`                             | `null`       | Takes a full snapshot after this many incremental events                                                                                                                    |
| `checkoutEveryNms`    | `Long?`                            | `null`       | Takes a full snapshot when this many milliseconds have passed since the last one                                                                                            |
| `maskAllInputs`       | `Boolean`                          | `true`       | Masks the value of every input                                                                                                                                              |
| `maskInputOptions`    | `Map<InputKind, Boolean>`          | empty        | Which kinds of input are masked, when `maskAllInputs` is `false`                                                                                                            |
| `maskInputFn`         | `((String, ViewInfo) -> String)?`  | `null`       | Makes an input's masked value. Without it, one `*` per character                                                                                                            |
| `maskTextFn`          | `((String, ViewInfo) -> String)?`  | `null`       | Makes the masked form of other text. Without it, a `*` for each character but white space                                                                                   |
| `maskTextKeywords`    | `List<String>`                     | built-in     | Masks a text when a word of its view's test tag is in the list. Empty turns this off                                                                                        |
| `maskTextPatterns`    | `List<Regex>`                      | built-in     | Masks a text that matches: email addresses, card numbers, phone numbers. Empty turns it off                                                                                 |
| `blockSelector`       | `List<Any>`                        | empty        | Blocks every view whose test tag matches: a `String` equal to it, or a `Regex`                                                                                              |
| `ignoreSelector`      | `List<Any>`                        | empty        | Ignores every input whose test tag matches                                                                                                                                  |
| `maskTextSelector`    | `List<Any>`                        | empty        | Masks every view whose test tag matches, and every view inside it                                                                                                           |
| `transformImageUrlFn` | `((String, ViewInfo) -> String?)?` | `null`       | Changes the address recorded for a network image. `null` records a placeholder                                                                                              |
| `includePii`          | `Boolean`                          | `false`      | Puts the device model in every meta event, on Android and iOS                                                                                                               |
| `sampling`            | `Sampling`                         | `Sampling()` | How often each kind of event is recorded                                                                                                                                    |
| `inlineIconSize`      | `Int`                              | `36`         | For native views on Android and iOS: an icon in one color, no larger than this many points, is recorded with its pixels. `0` records none                                   |
| `maxInlineIconLength` | `Int`                              | `10000`      | For native views on Android and iOS: a picture recorded with its pixels is left out when its `data:` address is longer than this many characters. Comes in the next release |
| `maxDrawingLength`    | `Int`                              | `10000`      | A drawing with more characters of path data than this is recorded without its paths. `0` records no paths. Comes in the next release                                        |
| `appVersion`          | `String?`                          | `null`       | The app's version for the meta event. On Android and iOS it replaces the one the system knows                                                                               |
| `appBuild`            | `String?`                          | `null`       | The app's build number for the meta event, the same way                                                                                                                     |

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

### AttachOptions

iOS only: the options that are Kotlin code. Every other option is the one of the recording that `attach` joins. On the web `attach` takes `RecordOptions`.

| Option                | Type                               | Default | What it does                                                                  |
| --------------------- | ---------------------------------- | ------- | ----------------------------------------------------------------------------- |
| `maskTextFn`          | `((String, ViewInfo) -> String)?`  | `null`  | As in `RecordOptions`, for Compose screens                                    |
| `maskInputFn`         | `((String, ViewInfo) -> String)?`  | `null`  | As in `RecordOptions`, for Compose screens                                    |
| `transformImageUrlFn` | `((String, ViewInfo) -> String?)?` | `null`  | As in `RecordOptions`, for Compose screens                                    |
| `plugins`             | `List<RecordPlugin>`               | empty   | Plugins whose `observer` runs in Kotlin. Their `eventProcessor` is not called |
| `errorHandler`        | `((Throwable) -> Unit)?`           | `null`  | Gets every error the Kotlin side catches                                      |

### DesktopOptions

The desktop only.

| Option       | Type                | Default  | What it does                                                                                                                                       |
| ------------ | ------------------- | -------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `background` | `DesktopBackground` | `HIDDEN` | When the app counts as in the background: `HIDDEN` when its window is hidden or minimized, `UNFOCUSED` also when none of its windows has the focus |

### WebOptions

The web only: [rrweb's own options](https://github.com/rrweb-io/rrweb/blob/main/guide.md) for the page around the canvas. Each is `null` by default, which leaves rrweb's own default.

| Option                                                                      | Type                            | What it is                                                                                                      |
| --------------------------------------------------------------------------- | ------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `blockClass`, `ignoreClass`, `maskTextClass`                                | `String?`                       | The classes that block, ignore and mask an element                                                              |
| `blockSelector`, `ignoreSelector`, `maskTextSelector`                       | `String?`                       | The same by CSS selector                                                                                        |
| `maskInputOptions`                                                          | `Map<String, Boolean>?`         | Which inputs are masked, by rrweb's own keys, such as `"password"`                                              |
| `slimDOMOptions`                                                            | `SlimDOMOptions?`               | What is left out of the page: `All`, `Common` or `Custom(options)`                                              |
| `ignoreCSSAttributes`                                                       | `Set<String>?`                  | CSS properties whose changes are not recorded                                                                   |
| `inlineStylesheet`, `collectFonts`, `recordDOM`, `recordCrossOriginIframes` | `Boolean?`                      | What of the page is recorded                                                                                    |
| `recordAfter`                                                               | `RecordAfter?`                  | When rrweb starts: `DOMContentLoaded` or `Load`                                                                 |
| `userTriggeredOnInput`                                                      | `Boolean?`                      | Marks input events that the user caused                                                                         |
| `sampling`                                                                  | `WebSampling?`                  | `WebSampling(media)`: milliseconds between two events of a video or sound. The rest is `RecordOptions.sampling` |
| `eventProcessor`                                                            | `((RRWebEvent) -> RRWebEvent)?` | Changes every event before it is delivered or sent. It cannot drop one                                          |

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

- This holds for `RecordOptions`, `Sampling`, `UploadOptions`, `WebViewOptions`, `AttachOptions`, `DesktopOptions`, `WebOptions` and `WebSampling`. Their options keep their names, types and defaults.
- In the fourth row `meta` is a variable of your function. `this.meta` is the option of that name.
- An option cannot be read in a block, so `includePii = includePii` does not compile. For a property of your class, write `includePii = this@Settings.includePii`.

## Options from data

In the next release `RecordOptions.from` and `UploadOptions.from` read options from data, such as remote settings, so that you can change them without a release of your app:

```kotlin
val own = RecordOptions {
    blockSelector = listOf("account_map")
    errorHandler = { error -> println(error) }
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

- `settings` is the text of a JSON object, or a `Map<String, Any?>`.
- The second argument is your own options. The settings change what they hold and leave the rest. `UploadOptions.from` always needs it; without it `RecordOptions.from` changes the defaults.
- The names are those of every rrmobile SDK, so the same settings work in all your apps, except for their patterns. `sampling.touchMove` is `false` for none, `sampling.input` is `all` or `last`, and `sampling.touchInteraction` is `true`, `false` or a map such as `{ "Focus": false }`. `allowedRedirects` is `any`, `sameHost` or `none`.
- A regular expression is a map with `pattern` and `flags`, of which `i`, `m` and `s` are read. In `maskTextPatterns` plain text is a pattern too.
- **Do not share patterns between platforms**, in `maskTextPatterns` or in a selector. Each platform reads them with an engine of its own, so a pattern that works on one can fail on another, or match something else. An app for several targets loads settings with patterns for each one, and tests them there. For example, `(?<card_number>\d{16})` is a pattern in JavaScript and not on iOS, where the name of a group has no `_`.
- A list replaces your list. `sampling`, `maskInputOptions` and `meta` are changed key by key.
- For `UploadOptions.from` the record options are in a map under `record`. `serverUrl`, `publicApiKey` and options that are code, such as `errorHandler`, are never read from settings: set them in your own options.
- Nothing is thrown. A setting that cannot be used is left out and reported to `errorHandler`, by name and without its value. A pattern that cannot be read matches everything.
- Settings can turn masking off, and a list they hold can lack an entry of yours. What must hold whatever they say, set afterwards, as `maskAllInputs` above.
- Settings that arrive while a recording runs hold from the next `start`.

## Composables and modifiers

They are in the artifact `record-compose`, and are imported from `io.rrmobile.kmp.compose`:

```kotlin
@Composable
fun RRMobileRoot(content: @Composable () -> Unit)

@Composable
fun RRScreenName(name: String)

fun Modifier.rrBlock(): Modifier
fun Modifier.rrMask(): Modifier
fun Modifier.rrUnmask(): Modifier
fun Modifier.rrIgnore(): Modifier
fun Modifier.rrImageUrl(url: String?): Modifier
```

| Name           | What it does                                                                                                           |
| -------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `RRMobileRoot` | Lets the SDK read the Compose screens inside it, on iOS, the desktop and the web. On Android it only shows its content |
| `RRScreenName` | Names the screen when it appears and when the name changes                                                             |
| `rrBlock`      | Records nothing of the view: a placeholder of the same size takes its place                                            |
| `rrMask`       | Records the view with its text and the values of its inputs masked                                                     |
| `rrUnmask`     | Records the view with text and values as they are                                                                      |
| `rrIgnore`     | Records an input, but not the changes to its value                                                                     |
| `rrImageUrl`   | Records the network image the view shows by its address. Without it an image is an empty box. `null` does nothing      |

Selectors and keywords match a view's test tag, set with Compose's `Modifier.testTag`. `RRWebView` is under [Web views](#web-views).

## Screen names

From Navigation Compose, in the artifact `record-navigation`:

```kotlin
@Composable
fun RRScreenNames(navController: NavController, name: (NavBackStackEntry) -> String? = /* the route */)

fun NavController.recordScreenNames(name: (NavBackStackEntry) -> String? = /* the route */): StopHandle
```

`RRScreenNames` names each screen while it is in the composition. `recordScreenNames` does the same outside a composable, until its handle is called. Without `name`, a screen is named by its route as the app declared it. `null` keeps the current name.

## Images from Coil

In the artifact `record-coil`:

```kotlin
object RRMobileCoil {
    fun install()
}
```

Reads the addresses of the images Coil 3 loads, on iOS, the desktop and the web. Call it once. Only `http` and `https` addresses are recorded, and the address of `rrImageUrl` wins.

## Events

```kotlin
class Event(val type: Int, val data: Map<String, Any?>, val timestamp: Long) {
    fun toJson(): String
}
data class RecordedEvent(val event: Event, val isCheckout: Boolean)
fun interface StopHandle {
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
- Calling a `StopHandle` stops its recording, or leaves the one that `attach` joined. A second call does nothing.
- A caption shows on the replay until the next one; no text clears it. A timeline marker is a point on the replay's timeline; one with empty text is ignored.

On the web an event is rrweb's own object:

```kotlin
class RRWebEvent(val raw: JsAny) {
    val type: Int
    val timestamp: Long
    val data: JsAny?
    fun toJson(): String

    companion object {
        fun fromJson(json: String): RRWebEvent
    }
}
class RecordedRRWebEvent(val event: RRWebEvent, val isCheckout: Boolean)
```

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
    val observer: ((callback: (payload: Any?) -> Unit, context: Any?, options: Any?) -> (() -> Unit))? = null,
    val eventProcessor: ((event: Event) -> Event)? = null,
)
```

- `name` is in every event the plugin adds. It must not start with `rrmobile/`, which is the SDK's own.
- `observer` is called once when the recording starts, with `options` as given. `context` is the `Application` on Android, and `null` on the other targets. Each call of `callback` adds a plugin event with that payload. It returns the function that stops it.
- `eventProcessor` changes every event before it reaches `emit`. It is not called on the web, where [`WebOptions`](#weboptions) has one, nor in a recording that Swift started.

## Web views

```kotlin
class WebViewOptions(
    val allowedOrigins: Set<String>,
    val scriptUrl: String? = null,
    val scriptIntegrity: String? = null,
    val keepDataUrls: Boolean = false,
)

@Composable
fun RRWebView(
    options: WebViewOptions,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    onReady: () -> Unit = {},
    content: @Composable () -> Unit,
)
```

| Option            | What it is                                                                                                                      |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `allowedOrigins`  | The origins whose pages are recorded, such as `https://shop.example.com`. `*.` matches subdomains. Not empty, and not `*` alone |
| `scriptUrl`       | Where the page loads rrweb's recorder. `null` for rrweb 2.4.0 from rrweb's CDN. Set with `scriptIntegrity`                      |
| `scriptIntegrity` | The script's integrity hash, such as `sha384-…`                                                                                 |
| `keepDataUrls`    | Keeps `data:` URLs in the page's events. They can hold the page's image data                                                    |

- `RRWebView` records the pages of the web view inside its content, on Android and iOS. On the desktop and the web it only shows its content. `onReady` is called when the first page may load.
- `RRMobile.recordWebView`, on Android and iOS, returns a `WebViewHandle`. Its `stop()` ends the recording of that web view's pages.

[Web views on Kotlin Multiplatform](/guide/kmp/web-views) shows how to use them, and [Web views](/features/004-web-views) explains how it works.

## Errors

`errorHandler` gets a `Throwable`. Without one, the uploader on the desktop writes its errors to standard error, and on Android and iOS the native SDK writes its own to the log.

| Error                      | When                                                                                                                                                                                                                                                                                                                                                               |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `IllegalStateException`    | A recording is started off the thread that runs the UI, or while one is active. No `RRMobileRoot` is around the app's content. The app has no iOS SDK. `RRWebView` found no web view. The Compose release cannot be read in full. Five readings in a row failed, which ends the recording. The upload queue is full, and events are dropped until it has been sent |
| `IllegalArgumentException` | An option has a value it cannot have, such as a `serverUrl` that is not a URL the uploader can use, or a plugin name that starts with `rrmobile/`. An option is given that its target does not use, such as `UploadOptions.emit` on the web                                                                                                                        |
| Another `Throwable`        | What a function of the app's own threw, and on Android and iOS an error of the native SDK's                                                                                                                                                                                                                                                                        |

A send that fails is not reported: the uploader sends the events again.
