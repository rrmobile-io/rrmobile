---
title: Android
description: Scope and rules for the Android SDK. Built first; records Jetpack Compose and Android Views in v1.
status: draft
order: 1
---

# Android

## Scope

|                         |                                   |
| ----------------------- | --------------------------------- |
| Code                    | `sdks/android`                    |
| Language                | Kotlin                            |
| Minimum Android version | Android 7 (API 24)                |
| Kotlin of an app        | 2.2 or newer                      |
| Compile SDK of an app   | Android 37.1                      |
| Minimum Compose         | 1.10                              |
| Compose releases tested | 1.10, 1.12 and 1.13               |
| View libraries tested   | AppCompat 1.8 and Material 1.14   |
| v1 toolkits             | Jetpack Compose and Android Views |
| Build order             | First                             |

The Android SDK is built first. It proves the [wireframe format](/format/) and the converter before the other SDKs follow ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)). It records Android Views too, in the same SDK, and Views are built before the React Native SDK, which records through them ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)). Most sections below give the rules for Compose. [Android Views](#android-views) gives the rules for Views, and a screen may mix the two.

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps. The one exception is a small vector drawable in one color in an Android View: the SDK draws a copy of it into a bitmap of its own and records it with its pixels ([Drawables](#drawables)).
3. The public API SHOULD follow Kotlin conventions: coroutines and Flow for async work.

## Kotlin API

This is how the [SDK API](/api/) looks in Kotlin. It is a draft. The recorder's types are in the package `io.rrmobile.android`, what it has for Compose alone, the markers and `RecordedWebView`, in `io.rrmobile.android.compose`, and the uploader's in `io.rrmobile.android.upload` ([Name and package](#name-and-package)).

### Recording

```kotlin
val options = RecordOptions {
    checkoutEveryNms = 5 * 60_000
    sampling = Sampling {
        scroll = 150
        input = InputSampling.Last
    }
    maskTextSelector = listOf("account_number", Regex("^payment_"))
    errorHandler = { error -> Log.w("replay", error) }
}

val stop = RRMobile.record(application, options) { event, isCheckout ->
    queue.add(event)
}

RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
RRMobile.addAnnotation(Annotation.TimelineMarker("Checkout started"))
RRMobile.takeFullSnapshot()

stop()
```

1. `record` takes the `Application` as its first argument. rrweb needs nothing like it; the SDK needs it to follow activities and the app's lifecycle.
2. `emit` is the last argument of `record`, so it can be written as a trailing lambda. It is not a property of `RecordOptions`. Leaving it out does not compile.
3. `RecordOptions` is an immutable class with one property per [option](/api/options) other than `emit`. Every property has a default, and an app sets the others in a block ([Options in Kotlin](#options-in-kotlin)).
4. `record` returns a `StopHandle`. Calling it stops the recording.
5. `record` MUST be called on the main thread. Called on another thread, it reports an error to `errorHandler` and starts nothing.
6. `stop`, `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` MAY be called from any thread. `stop` can therefore be called from inside `emit`.
7. An event is an `Event` object with `type`, `data` and `timestamp`. `data` is a map of strings, numbers, booleans, lists and maps. `toJson()` returns the event as one JSON object.
8. An annotation is `Annotation.Caption(text)` or `Annotation.TimelineMarker(text)`. A caption's `text` may be left out.

### Uploader

The [uploader](/api/uploader) in Kotlin. It is its own artifact, `upload`, and brings the recorder with it.

```kotlin
RRMobileUpload.start(
    application,
    UploadOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
    ) {
        meta = mapOf("environment" to "production")
        record = RecordOptions {
            includePii = true
            errorHandler = { error -> Log.w("replay", error) }
        }
    },
)

RRMobileUpload.addMeta(mapOf("plan" to "pro"))
RRMobileUpload.addAnnotation(Annotation.TimelineMarker("Checkout started"))
val id = RRMobileUpload.getRecordingId()

RRMobileUpload.stop(resetRecordingId = false)
```

1. `start` takes the `Application` as its first argument and MUST be called on the main thread, like `record`. Called on another thread, it reports an error to `errorHandler` and starts nothing.
2. `UploadOptions` holds the uploader's own options. The record options are a `RecordOptions` in its `record` property, so `includePii` and `errorHandler` are set there.
3. The `emit` option has a third parameter, `sequenceId: Long?`, because an `Event` has no place for another field. It is `null` for a `recording-meta` event.
4. `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta` MAY be called from any thread.
5. `setScreenName` and `takeFullSnapshot` stay calls of `RRMobile`.
6. The uploader depends on OkHttp for its WebSocket and its requests ([decision 0015](/architecture/decisions/0015-uploader-transport-and-queue)). The recorder does not.
7. The uploader's manifest asks for the `INTERNET` permission. Whether plain `http` is allowed is the app's own setting.
8. `domain` in the [recording's metadata](/api/uploader#recording-metadata) is the application ID. `visitor` is kept in the app's shared preferences under the name `rrmobile-uploader`. `screenWidth` and `screenHeight` are the display's size in dp, and `devicePixelRatio` is its density.
9. A request that failed is written to logcat as a warning with the tag `rrmobile`.
10. The uploader runs its timers on one thread of its own and its network work on OkHttp's threads. It does no work on the main thread.
11. `allowedRedirects` is `AllowedRedirects.ANY`, `AllowedRedirects.SAME_HOST` or `AllowedRedirects.NONE`.

### Options in Kotlin

Where an [option](/api/options) has a type that Kotlin writes differently:

| Option                                                | In Kotlin                                                                                                        |
| ----------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `maskInputOptions`                                    | `Map<InputKind, Boolean>`. `InputKind` has one value for each [input kind](/api/options#input-kinds)             |
| `maskInputFn`, `maskTextFn`                           | `(String, ViewInfo) -> String`                                                                                   |
| `transformImageUrlFn`                                 | `(String, ViewInfo) -> String?`. `null` records a placeholder                                                    |
| `blockSelector`, `ignoreSelector`, `maskTextSelector` | A list of `String` and `Regex` values. Any other value is reported to `errorHandler` and left out                |
| `sampling`                                            | A `Sampling` object with one property for each key                                                               |
| `sampling.touchMove`                                  | `Long?`. `null` records no touch movement, where the option table says `false`                                   |
| `sampling.touchInteraction`                           | Two properties: `touchInteraction: Boolean`, and `touchInteractions: Map<TouchInteraction, Boolean>` for the map |
| `sampling.input`                                      | `InputSampling.All` or `InputSampling.Last`                                                                      |
| `plugins`                                             | A list of `RecordPlugin(name, options, observer, eventProcessor)`                                                |

1. `ViewInfo` is what the three functions receive where rrweb passes the DOM element ([Privacy](/api/privacy)). It has `kind` (input, text or image), `inputKind`, `isPassword` and `identifier`. It gives no access to the view.
2. An app writes options in a block: `RecordOptions { includePii = true }`, `Sampling { }`, `UploadOptions(serverUrl, publicApiKey) { }` and `WebViewOptions(allowedOrigins) { }`. What the SDK cannot start without is an argument in front of the block. Without a block every option has its default.
3. The block works on a `Builder`, a class inside each of them. What comes out of it is immutable. Java uses the `Builder` itself: its constructor, its setters and `build()`.
4. `copy { }`, on each of these classes, returns the options with those the block sets changed.
5. An option is set in a block and cannot be read there, so `includePii = includePii` does not compile. To set an option from a property of the same name, name the property's object: `includePii = this@Settings.includePii`. A variable or an argument of the same name comes before the option: there `this.includePii = includePii` sets it.
6. A block sets the options of its own object only: setting a record option inside `Sampling { }` does not compile.
7. No constructor or function of these classes takes every option. A new option MUST NOT change the signature of anything an app has compiled against.

`RecordOptions.from(settings, base)` and `UploadOptions.from(settings, base)` take a `String` or a `Map<String, Any?>` ([Options from data](/api/options#options-from-data)). Java calls them as static methods.

### Events as a Flow

The SDK also offers the events as a `Flow`, next to the callback.

```kotlin
RRMobile.recordAsFlow(application, options).collect { (event, isCheckout) ->
    queue.add(event)
}
```

Each item of the flow is a `RecordedEvent`, which holds the `event` and `isCheckout`.

1. `recordAsFlow` returns a cold `Flow`. Collecting it starts the recording, and cancelling the collector stops it.
2. The flow delivers the same events, in the same order, as `emit` would. It MUST NOT drop an event because the collector is slow.
3. The rule of one recording per process holds. Collecting the flow while a recording is active fails the flow with an error.
4. The SDK therefore depends on `kotlinx.coroutines`.

### Web views

[Web views](/api/web-views) in Kotlin. [Feature spec 004](/feature-specs/004-web-views) has the rules.

```kotlin
val handle = RRMobile.recordWebView(
    webView,
    WebViewOptions(allowedOrigins = setOf("https://shop.example.com")),
)

handle.stop()
```

1. `recordWebView` MUST be called on the main thread, before the web view loads the page to record. A page that was already loaded is recorded from the next one.
2. The SDK uses two features of `androidx.webkit`. `WebViewCompat.addDocumentStartJavaScript` runs the SDK's script at the start of each document of a listed origin, before the page's own scripts. `WebViewCompat.addWebMessageListener` is the bridge, and only documents of the same origins can use it. Neither replaces the app's `WebViewClient` or `WebChromeClient`.
3. A WebView whose `WebViewFeature.isFeatureSupported` is false for `DOCUMENT_START_SCRIPT` or `WEB_MESSAGE_LISTENER` is not recorded. The call reports an error.
4. `allowedOrigins` are passed to both calls as their origin rules, so they follow `androidx.webkit`'s rules for origins.
5. The bridge accepts events only from the top frame. It answers a frame of a listed origin with the options only while the top frame's page is recorded, and only when every page around the frame is of a listed origin: a frame's rrweb hands its events to the page around it. The script reads those origins from `location.ancestorOrigins`, which the WebView fills in, and the SDK compares them with `allowedOrigins`.
6. When the SDK reads the UI, it reads the URL of each recorded WebView. A URL whose origin is not listed means the page left, unless the WebView had that URL when the page that is showing started: only a page of a listed origin starts. A page loaded from a string with `loadDataWithBaseURL` has the URL `about:blank`, or its history URL, whatever its base URL, as React Native's `WebView` loads its `html`.
7. `RRWebView` is a `WebView` that records its own pages. Its constructor takes a `WebViewOptions`, and it is `open`, so an app can extend it. `RecordedWebView` is a composable that shows a WebView through `AndroidView` and records it. It is in the artifact for Compose, `record-compose`. It records the WebView before it calls `onCreated`, where the app loads the first page, and stops recording it when the composable leaves.
8. A page loaded from `file:///android_asset/` has no origin that can be listed. An app serves such pages with `WebViewAssetLoader`, whose origin is `https://appassets.androidplatform.net`.
9. The SDK depends on `androidx.webkit`.
10. A `web` wireframe has the WebView's own box, where the page is drawn: inside any padding that modifiers put around the WebView ([Boxes of one view](#boxes-of-one-view), rule 2).

### A guest

The entry another recorder uses to put its own UI into a recording of this SDK's. The Flutter SDK uses it ([feature spec 012](/feature-specs/012-flutter-on-android-and-ios)). The Kotlin Multiplatform SDK uses one part of it, `starting`, to say that it started a recording, and joins no guest ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)).

1. The entry is the package `io.rrmobile.android.guest`. It is not part of the public API: every name in it carries `@RRMobileGuestApi`, which a caller MUST opt in to, and it MAY change in any release.
2. `GuestHost.join(listener)` returns a `Guest`. A guest joins on the main thread, with or without a recording, and stays joined across recordings until `leave()`.
3. `Guest.idBase` is the first of the IDs the guest may give: 1,000,000,000 for the first guest of a process, 2,000,000,000 for the second, and so on. A guest that joins again gets a new one.
4. `Guest.setView(view)` names the view the guest draws into. The SDK records that view as a `view` wireframe at its box, does not read inside it, and puts the guest's subtree under it.
5. `Guest.tree(node, toolkit)` hands over the guest's whole subtree, as one wireframe of the [wireframe format](/format/wireframes), already masked, placed in the guest's view in points. `Guest.change(data)` hands over the `data` of one [UI change](/format/events#ui-change), [scroll](/format/events#scroll), [input](/format/events#input) or [touch](/format/events#touch). The SDK emits it with its own clock, and moves a touch by the place of the guest's view in the window. `Guest.plugin(name, payload)` hands over a [plugin event](/format/events#plugin).
6. The SDK keeps a copy of the guest's subtree and changes it with each change, so a full snapshot holds the subtree without asking the guest. A change that does not fit the copy empties it, and the SDK asks for the whole subtree with `GuestListener.onTreeWanted()`.
7. `GuestListener.onRecording(options)` is called on the main thread when a recording starts, with its options that are data, and with `null` when it stops. `Guest.recording` holds the same. The guest hands over its whole subtree each time a recording starts.
8. A reading waits for the subtree of a guest that has joined, whose view is on the screen and that has handed over none yet in this recording, for at most 300 ms for each guest and recording. That holds for the first reading of a recording and for a guest that joins one that already runs.
9. A touch that starts on a guest's view is the guest's to hand over. The SDK does not record it itself.
10. `GuestHost.starting(platform, appVersion, appBuild) { ... }` runs the block that starts the recording. The meta event of a recording started inside it has that `platform`, `os: android`, and the app's version and build as given.
11. The meta event's `toolkit` names the SDK's own toolkit and then each guest's, joined by `+`. A screen whose only view of the app's is a guest's view has the guest's toolkit alone.
12. A view of the class `io.flutter.embedding.android.FlutterView` that no guest named is a placeholder labelled `flutter`. The SDK writes one warning to the log once such a view has been recorded for five seconds with no guest joined.
13. What a guest hands over while no recording runs, or after it left, is dropped.
14. A block on a guest's view, or around it, holds as for any view. A mask or an ignore of this SDK's does not reach what a guest reads. A guest's view that stands under a mask, by a marker, a selector or a sensitive view, or that carries an ignore, is a placeholder labelled `flutter`: nothing the guest hands over is emitted for it, and the SDK writes one warning to the log. A toolkit that marks its whole view as sensitive for one part of what it shows, as Flutter does, has its guest say so with `Guest.setSensitiveContent(true)`: the guest masks that part itself, and the mark does not hide the rest.
15. `Guest.setNativeViews(views)` names, on the main thread, the native views inside what the guest shows, all of them: the list replaces the one before, and holds until the guest leaves. Each `GuestNativeView` has the `id` of the guest's wireframe that stands for the view, the view, and what the guest's own markers around it say: `mask` (true to mask, false to unmask, null for neither) and `ignore`.
16. In each reading that records the guest's view, the SDK reads every named view that is attached to a window by the rules of any view, starting from that `mask`, and with every input inside it ignored when `ignore` is true. It puts what it read under the guest's wireframe with that `id`, at the start of it, for as long as its copy of the guest's subtree holds that wireframe: a native view goes with a wireframe the guest takes out, and is added again with a wireframe the guest adds again. A named view with no such wireframe is not recorded.
17. What changes inside a named view is emitted as the SDK's own [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input), after the changes of the reading itself. A full snapshot holds each named view as it was read last. A window that holds a named view and is not the window of the guest's view, as the one Flutter makes for a virtual display, is not recorded as a window.
18. A `GuestNativeView` with `web` options is a web view to record. The SDK does not read it. It records the pages of the first `WebView` in it, the view itself or one inside it, by the rules of [Web views](#web-views), and each [web page event](/format/events#web-pages) carries the guest's `id`, whose wireframe the guest hands over as a [`web`](/format/wireframes#web). A `WebView` that is not found two seconds after the view was named is reported to `errorHandler` once. The pages are no longer recorded when the view is no longer named, when it is named with other options, when the guest leaves, and while the guest's view is hidden by rule 14. When the guest names such a view again with the same options, its page is recorded again from what it shows then, with no load in between.
19. `Guest.prepareWebView(view, options)` has the pages of the first `WebView` in a view recorded before the guest names that view, with or without a recording: a page that starts to load after the call is recorded from its start. It returns false when the view holds no web view yet. Until the guest names the view with the same `web` options, what the page sends waits, since no wireframe is known for it; it is then emitted with the guest's `id`. A prepared web view the guest has not named two seconds after a reading held the guest's subtree is not recorded, as one in a blocked view is not. `Guest.forgetWebView(view)` stops recording a prepared web view the guest has not named, and so does the guest's leaving.

### Threads

1. The SDK reads the UI on the main thread and does everything else on one background thread of its own.
2. `emit` is called on the executor given in `RecordOptions.emitExecutor`. This option is Android's own. Its default is the SDK's background thread.
3. Whatever the executor, events reach `emit` one at a time and in order.
4. `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, a plugin's `observer` and `eventProcessor`, and `errorHandler` are called on the SDK's background thread.
5. The two errors of the `record` call itself, a wrong thread and a recording that is already active, are the exception: they are reported before `record` returns, on the thread that called it.
6. The `callback` a plugin's `observer` receives MAY be called from any thread.

### How the UI is observed

Neither Compose nor Views tell the SDK what changed. The SDK looks.

1. Every window tells the SDK when it draws a frame. A timer on the main thread reads the whole UI again when something drew since the last reading, and at most once per `sampling.mutation`. A screen that does not change is not read, and nothing is emitted for it.
2. The background thread compares each reading with the one before it and emits the difference as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events.
3. Scroll positions, input values and focus are found by the same reading. They are therefore never recorded more often than `sampling.mutation` allows, whatever `sampling.scroll` says.
4. With `sampling.input` set to `all`, an input that changes twice between two readings produces one input event, with the later value.
5. With `sampling.input` set to `last`, the value of a text input is emitted when the input loses focus, just before the blur. A checkbox, a radio button and a switch are emitted at once. A slider is emitted when its value has not changed for 300 ms.
6. A [checkout](/api/recorder#checkout) made by `checkoutEveryNth` or `checkoutEveryNms` is written from the last reading and has the timestamp of the event that caused it.
7. A reading that fails is reported to `errorHandler` and tried again. After five failures in a row, or a failure that cannot go away, such as a Compose release whose internals the SDK cannot read, the recording stops ([Recorder](/api/recorder#errors)).

### Screen names

1. By default the name of a screen is the simple class name of the activity in front, such as `CheckoutActivity`.
2. `RRMobile.setScreenName(name)` replaces it until the next call or until another activity comes to the front. An app with one activity and many Compose screens calls it on every navigation.
3. Another activity coming to the front is a [screen change](/api/recorder#screens). Navigation inside one activity is not: the SDK does not see it, so without `setScreenName` every Compose screen and every fragment of an activity has the activity's name.
4. A name set on the main thread holds at once. An app that names its first screen while it builds that screen, before the SDK has read the UI for the first time, starts its recording with that name and not with the activity's.
5. A name belongs to the activity that is resumed when it is set. When an activity closes, the one below it is resumed while the closing one is still on the screen for a moment. A name set in that moment, such as from `onResume`, takes effect when its activity is in front, and holds from then on.
6. The SDK does not keep a name for an activity that is not in front. An app that opens a second activity and comes back calls `setScreenName` again, or its first activity has its class name.

### Window size

1. The root wireframe has the size of the window of the activity in front. Every other window the user can see, such as a dialog, is placed in it. The window of an activity that is stopped, because another covers it, is not recorded.
2. When that size changes, for example when the device is turned, the SDK emits a [viewport resize](/format/events#viewport-resize) and then a checkout.
3. Android can push a window up to keep the focused input above the keyboard, as `adjustPan` asks for. The root wireframe stays where it is, and the window's wireframe moves up in it by as much. Touches and the keyboard's height are measured from the window's place without the push.

### Lifecycle and keyboard

1. The app is in the background when none of its activities is started. An activity that Android builds again for a new configuration does not count.
2. In the background the SDK does not read the UI. A change made there is recorded after the app returns.
3. The [keyboard event](/format/events#plugin) comes from the window's insets on Android 11 (API 30) and newer. Older versions do not say where the keyboard is: there it is taken to be whatever covers more than an eighth of the bottom of the window beyond the navigation bar.
4. The event's `language` is the `languageTag` of `InputMethodManager.getCurrentInputMethodSubtype()`, or, where that is empty, its older `locale` with `-` for `_`. The SDK asks when the keyboard opens and every 500 ms while it is open, because Android does not say when the language changes. A keyboard that names no language, or gives `zz`, `und`, `mul` or `zxx`, has none in the event.

### Touches

1. Android hands every touch to the callback of the window it lands in. The SDK puts its own callback around that one, passes every call on unchanged, and takes it out again when the recording stops.
2. Activities and dialogs have such a callback. A popup window, such as `Popup`, `DropdownMenu`, a tooltip or a `PopupWindow` of Views, has none: what it shows is recorded, touches on it are not.
3. `pointerId` is the lowest number that no finger on the screen has, so the first finger is `0`. A pen has `pointerType` 1 and a mouse 0.
4. The wireframe under a finger is looked up in the last reading of the UI.

### Android Views

Views are the toolkit of XML layouts: the platform's widgets, AppCompat and Material Components. [Android Views](/features/007-android-views) is their page for developers. The SDK records them in the same tree as Compose.

#### One tree

1. Every window is recorded from its root view. Each view becomes wireframes by the rules below, and the views inside it become their children, in the order the view draws them. A drawing order of the view's own is read on Android 10 and newer. A view that fails when asked for it, such as AndroidX's `ViewPager` with no page transformer, has none, and its children are in the order it holds them.
2. A Compose tree inside a view (`ComposeView`) is recorded in its place by the Compose rules, and an Android view inside Compose (`AndroidView`) by these. An `id` is unique across both.
3. A marker or selector on a view holds for a Compose tree inside it, and one on a composable for an Android view inside it.
4. A view that is `INVISIBLE` or `GONE`, fully transparent or without size is left out with everything inside it. Views that show nothing are left out as in Compose ([Views that show nothing](#views-that-show-nothing)); a view with an identifier is always recorded.

#### Boxes of a view

1. A view's box is its bounds, moved by `translationX` and `translationY`. Its turn and scale are a [`transform`](/format/wireframes#rotation-and-scale) around its pivot, its `alpha` is `opacity`, and `elevation` plus `translationZ` is `elevation` when the view's outline casts a shadow. A view whose ambient and spot shadow colors are both transparent casts none, from Android 9 on.
2. A view that shows one thing only, and has no style of its own, is that thing: a text, an image, a styled `view`. Otherwise it is a `view` that holds what it shows, from back to front: its background, what it draws in code, its content and children, its foreground. The view's identifier is on that `view`.
3. A view that clips to its outline has `clip` and the outline's corner radius. A view whose children reach outside it while it clips them has `clip`. A view that clips its children to its padding while they reach into the padding holds them in a `view` of the padding box with `clip`; a scrolling view or list with such padding always has that box, and the box is what scrolls.
4. A view with clip bounds holds everything it shows in a `view` of those bounds with `clip`.
5. Material's `ShapeableImageView` holds what it shows in a `view` of its padding box, and the carousel's `MaskableFrameLayout` its children in a `view` of its mask, with `clip` and the radius of each corner of the shape; a cut corner is recorded rounded. The outline a `ShapeableImageView` draws along its shape is a `view` with a border over it.

#### Drawables

A background, a foreground, a compound drawable of a text and the parts of a control are drawables. The SDK reads one by running its drawing code into a canvas of its own that writes each call down and draws nothing ([Drawings made in code](/features/003-drawings-made-in-code)).

1. A drawable that draws one rectangle, rounded rectangle or oval that fills its bounds, with at most one outline along the same edge, is style: `backgroundColor`, `borderRadius`, `borderWidth`, `borderColor`. A `GradientDrawable` filled with a linear or radial gradient is `backgroundGradient`, and so is a box of another drawable whose paint has a gradient shader, where Android lets the shader be read ([Gradients of a shader](#gradients-of-a-shader)).
2. Any other drawable that draws shapes is an image with [`vector`](/format/wireframes#drawings), in the drawable's bounds.
3. A drawable made of others (a layer list, an inset, a state list, a ripple) is read part by part: the state that is showing of a state list, the layers of a ripple without its mask. Android draws a vector drawable without a call to the canvas, so one that another drawable or a view's drawing code draws is not seen. Material's `ChipDrawable` is read for the icon, check mark and close icon it draws, each where the chip draws it.
4. A tint that fills a shape with one color (`SRC_IN` or `SRC_ATOP`) is recorded as that color.
5. A picture (a bitmap, a nine-patch, a vector drawable, an animated vector drawable) is never drawn into that canvas: see [What Views do not give](#what-views-do-not-give).
6. A vector drawable (`VectorDrawable`, `AnimatedVectorDrawable`, and AndroidX's `VectorDrawableCompat` and `AnimatedVectorDrawableCompat`, not a class that extends one) that is drawn in one color and no larger than `inlineIconSize` points on either side is recorded with its pixels ([Small one-color pictures](/features/005-small-one-color-pictures)). The SDK draws a copy of that one drawable, which its constant state makes, with the drawable's state, level, transparency, layout direction, color filter and tint, into a bitmap of its own, as large as the view draws it. When every pixel that is not fully transparent has the same color, the bitmap is the PNG of an image's `src`; otherwise it is thrown away. The app's drawable is never drawn, sized or tinted. It is never done inside a masked or a blocked view.
7. Such a picture is recorded wherever a view shows a drawable: in an `ImageView`, beside a text, in an `ImageSpan`, as a background or a foreground, in a layer list, a state list or an inset on its own, and as a part of a control. Inside a drawable that changes how it draws, such as a clip, scale, rotate or transition drawable, it is not. Every other picture, a bitmap above all, is never read, whatever its size and tint.
8. A drawable is drawn once for each look: its size, state, level, transparency, color filter and the tint its view gives it. Drawables that show the same, such as one icon in many rows, share one PNG. Android does not say what tint a drawable has, so a tint set on the drawable itself, and not through its view, is seen when another part of its look changes, or at a full snapshot that `takeFullSnapshot` asks for. An animated vector drawable is drawn once while it runs, and shows what it showed when it started; at rest it is drawn at every reading.
9. `RecordOptions.inlineIconSize` is an `Int` of points. Its default is `36`, as on [iOS](/platforms/ios#images). `0` records no picture with its pixels. A value below 0 is reported to `errorHandler`, and the default is used. It holds for Android Views only: Compose's icons are recorded by their paths. `RecordOptions.maxInlineIconLength` and `RecordOptions.maxDrawingLength` are `Int`s of characters with the default `10_000`, and a value below 0 is treated in the same way.

#### Text of a view

1. A `TextView` is a text in the box its letters were laid out in. `text` is the text as shown, after a transformation such as all caps and with the ellipsis the device put in. `lineBreaks` are where the device began each line. A text has `clip` only when its letters reach outside the room inside the view's padding, or it has more lines than the room shows.
2. Its style is the color, size, weight, slant, family, alignment, line height, letter spacing, underline, strike-through and shadow the view draws with. Letters that a linear or radial gradient shader on the view's paint fills are `colorGradient`, where Android lets the shader be read ([Gradients of a shader](#gradients-of-a-shader)).
3. Spans come from the text's character styles (`CharacterStyle`), whatever their class: the text is cut where they change, and each piece that differs from the whole is a span with what differs. A piece under a `ClickableSpan` has `link`. A piece whose style gives the paint a gradient shader has the gradient's first color.
4. A span that draws in place of letters (`ReplacementSpan`, such as `ImageSpan`) is an [inline box](/format/wireframes#inline-content). An `ImageSpan` holds its drawable; any other span holds what its drawing code draws, as a drawing, without the letters it draws.
5. Compound drawables are recorded where the view draws them. A hint that shows because the text is empty is a text in the hint's color.
6. A `CheckedTextView` is a text, not a control. Its check mark is an image over the text, where the view draws it: at its end, inside the padding, placed up and down by its gravity. The platform's marks are small vector drawables in one color, recorded with their PNG, and checking a row is a UI change with the new mark.
7. A text with a paragraph style that places, aligns or spaces its lines (a `LeadingMarginSpan` such as `BulletSpan`, `QuoteSpan` or `LeadingMarginSpan.Standard`, an `AlignmentSpan` or a `LineHeightSpan`) is a `view` in the box of its letters that holds a text for each paragraph, where the layout put its lines, with its own alignment and line height. A paragraph whose first lines start at another place than the rest is two texts. The dot of a `BulletSpan` and the stripe of a `QuoteSpan` are `view`s in their color, where Android draws them. A margin span of any other class takes its room, and what it draws is not recorded. Every paragraph is masked as the whole text would be. A text whose paragraphs sit on different sides with no such span, as paragraphs in opposite directions do when the alignment follows them, is recorded the same way.
8. A text written only in the letters of an icon font is not a `text`: it is an `image` with a [drawing](/format/wireframes#drawings) of the letters' outlines, in the colors of the letters, so the replay shows the icon without the font. The SDK knows such a text by its characters: every one is a private use character of Unicode (U+E000 to U+F8FF, U+F0000 to U+FFFFD or U+100000 to U+10FFFD). The image has the text's box, grown to hold a letter that reaches outside it. A masked text stays a `text` and is masked like any other, and so does a text with any other character, a text that was cut short, and a text whose outlines are longer than a drawing may be. A text in Compose is not recorded this way.

#### Gradients of a shader

Android has no getter for the colors of a paint's shader. The SDK reads those of a `LinearGradient` and a `RadialGradient` from the shader's private fields, by name, as each Android version lays them out, and its matrix from `Shader.getLocalMatrix`.

1. Up to Android 9 the fields can be read, and the gradient is recorded: on the letters of a text as `colorGradient`, on a plain box as `backgroundGradient`, and on a path of a drawing as the gradient's first color.
2. From Android 10 on, Android keeps a shader's colors in a field it hides from every app, and the SDK does not get around that: no shader is read. A text keeps the color of its text, and a shape filled with such a gradient is recorded with no fill. Nothing is reported.
3. A `SweepGradient`, a `BitmapShader` and a `ComposeShader` are not read. A radial gradient that starts from a circle of its own or from another point is recorded as its first color. A gradient that repeats past its ends is recorded as one that does not.

#### Inputs of a view

An `EditText` or a subclass is an `input`, in the box its letters are typed in. Its kind is the first row that fits:

| Input kind | An editor with                                                                |
| ---------- | ----------------------------------------------------------------------------- |
| `select`   | No way to type: an input type of none, as in Material's exposed dropdown menu |
| `email`    | An email input type                                                           |
| `number`   | A number input type                                                           |
| `tel`      | A phone input type                                                            |
| `url`      | A URI input type                                                              |
| `search`   | The search action as its keyboard action, or a place inside a `SearchView`    |
| `textarea` | None of the above, and more than one line                                     |
| `text`     | None of the above, and a single line                                          |

1. An editor with a password input type (text, web, visible or number password) or a password transformation is a [password input](/api/privacy#password-inputs), whatever the table says. It stays one while the user makes it visible, and for as long as the view lives.
2. An `EditText` written in XML with no input type takes several lines on Android, so it is a `textarea`.
3. A `Spinner` is an `input` of kind `select` whose value is the text of the item it shows.
4. An input has the `textAlign` of the side the editor puts its first line on, so a centered editor, such as the one in a `NumberPicker`, has its value centered.

5. The input says what [its keyboard](#the-keyboard-of-an-input) looks like.

#### Controls of a view

A control is found by its class:

| Wireframe  | A view that is                                                                                                     |
| ---------- | ------------------------------------------------------------------------------------------------------------------ |
| `switch`   | A `Switch`, a `SwitchCompat` or a subclass, such as `MaterialSwitch`                                               |
| `radio`    | A `RadioButton` or a subclass                                                                                      |
| `checkbox` | Any other `CompoundButton`, such as `CheckBox` and `ToggleButton`. A Material `Chip` only when it is checkable     |
| `slider`   | A `SeekBar` or another `AbsSeekBar` whose value the user can set, or Material's `Slider`                           |
| `progress` | Any other `ProgressBar`, and a `RatingBar` that only shows a rating. `shape` is `circular` when it is about square |

1. A control holds what it shows ([feature 002](/features/002-controls-as-they-look)): its button, track and thumb drawables and what it draws in code. A small vector drawable in one color, such as most check marks, is read as an image with its PNG. When a part of it cannot be read, such as a thumb that is a vector drawable in two colors, the control holds nothing and the replay draws a control of its own.
2. A control with a label, such as a `CheckBox` with a text, stays a `view` that holds the control, in the box of its button, and the text.
3. A progress indicator keeps a still frame, as in Compose. A view that is not enabled has `disabled: true`.

#### Images of a view

1. An `ImageView` is an image in the box where the picture is drawn: where its scale type puts the drawable, inside the padding, with `fit: "fill"`. When the picture is larger than the view shows, the box is the part the view shows and `fit` is `cover`.
2. `src` is the URL of the image URL marker, `imageView.rrImageUrl(url)`. With no marker, a drawable that draws shapes is recorded as a drawable, a small vector drawable in one color has its PNG as `src` ([Drawables](#drawables), rule 6), and any other picture is an image with no `src`.

#### Drawing code of a view

1. A view's own drawing code (`onDraw`) is run into the SDK's canvas and recorded as a [drawing made in code](/features/003-drawings-made-in-code), behind the view's children, for every view whose class has drawing code of its own and is not a class of Android itself. A `TextView` and an `ImageView` are read by the rules above instead. A custom view's drawing is recorded as paths: block a view that draws something private, such as a signature.
2. Text drawn in code is left out. Two texts that Material draws itself are the exception: the label of a `TextInputLayout` and the title of a `CollapsingToolbarLayout` are recorded as texts, and masked like any other.

#### Scrolling views

1. A `ScrollView`, a `HorizontalScrollView` and a `NestedScrollView` are [scrolling wireframes](/format/wireframes#scrolling). Any other view becomes one when its scroll position first leaves 0.
2. When one of these three scrolls past the end of its child, by its padding at the end while it does not clip to its padding or by a margin of the child of a `NestedScrollView`, it holds an empty `view` from the end of the child to the end of its content, so that a replay scrolls as far.
3. A `RecyclerView`, a `ListView`, a `GridView` and a `ViewPager2` are ordinary clipped `view`s. Their items come, move and go as UI changes. A recycled item view keeps its `id`.

#### Views with no structure

A `SurfaceView`, a `TextureView` or a `VideoView` is a placeholder labelled `video`. A view of a class named `MapView` is one labelled `map`, CameraX's `PreviewView` one labelled `camera`, and a `WebView` whose pages are not recorded one labelled `web` ([Web views](#web-views)). Nothing inside them is recorded.

#### Markers of a view

Each privacy control has a marker for a view, set in one of three ways that mean the same.

```kotlin
accountMap.rrBlock()
cardNumber.rrMask()
cityField.rrUnmask()
searchField.rrIgnore()
```

```xml
<TextView android:id="@+id/card_number" android:tag="rr-mask" ... />

<LinearLayout ...>
    <tag android:id="@id/rr_block" android:value="true" />
</LinearLayout>
```

| Control | In Kotlin or Java | A word of `android:tag` | A keyed tag     |
| ------- | ----------------- | ----------------------- | --------------- |
| Block   | `view.rrBlock()`  | `rr-block`              | `@id/rr_block`  |
| Ignore  | `view.rrIgnore()` | `rr-ignore`             | `@id/rr_ignore` |
| Mask    | `view.rrMask()`   | `rr-mask`               | `@id/rr_mask`   |
| Unmask  | `view.rrUnmask()` | `rr-unmask`             | `@id/rr_unmask` |

1. `android:tag` may hold several words, separated by spaces. A keyed tag with the value `false` is no marker.
2. Each function takes `false` to take its marker off again. That takes off what code or a keyed tag set; a word in `android:tag` stays.
3. From Java the functions are static methods of `RRViews`.
4. Ignore, by marker or by `ignoreSelector`, holds for a view that takes input: an editor, a `Spinner`, a view that can be checked (`Checkable`: a check box, a radio button, a switch, a toggle button, a chip, a `CheckedTextView`, a checkable Material button or card), a bar the user can set, any of Material's sliders, `RangeSlider` included, and a `NumberPicker`, `DatePicker`, `TimePicker` or `CalendarView`, each one input with everything inside it. Ignore on the editor of a Material `TextInputLayout` holds for the whole field, whose label, counter, icons and messages change with what is typed. On any other view it has no effect.
5. Once an ignored input is recorded, everything it was recorded with stays as it was until the next full snapshot ([Ignore](/api/privacy#ignore), rule 5): its value, its track, thumb and marks, its texts and what is inside it. Its place and size follow the view, and focus is still recorded.

#### Identifier of a view

1. A view's identifier is the name of its `android:id` in the app's resources, such as `account_number` for `@+id/account_number`. An ID that a library brings into the app's resources counts, such as AppCompat's `search_src_text`.
2. An ID of the platform itself, such as `android:id/content`, and an ID with no name are no identifier.
3. `view.rrIdentifier(name)`, or the keyed tag `@id/rr_identifier` in XML, gives a view an identifier that wins over its `android:id`.
4. A view of React Native has its `testID` and its `nativeID` as identifiers, after the one `rrIdentifier` gives, and its `android:id` is React Native's tag for it, not a resource. How these, React Native's text, its clipping and its images are read is [feature spec 010](/feature-specs/010-react-native-views).

#### The recorder and the toolkits

1. The recorder does not bring Compose into an app that has none. Everything that reads Compose is in an artifact of its own, `io.rrmobile.android:record-compose`: the reader of a Compose tree, the [markers](#markers) for Compose, `RecordedWebView` and the keep rules for Compose ([decision 0040](/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact)). An app with Compose screens adds it.
2. The recorder's artifact does not depend on Compose or on `record-compose`, and nothing in it reads Compose. `record-compose` depends on the recorder and on Compose UI 1.10.0, so Gradle moves an app on an older Compose up to 1.10, and an app on a newer one keeps its own.
3. The recorder looks for the reader once, when recording starts, by the name of its class. It uses a reader of its own version only.
4. In an app with no reader, or with one of another version, a view that hosts a Compose tree is a [placeholder](/format/wireframes#placeholder) labelled `compose`, with nothing of what it shows, and the meta event's `toolkit` does not count it as Compose. The recorder writes one warning to the log, which names the artifact to add, or the two versions it found.
5. What the reader needs of the recorder is public in bytecode and is not part of the API: it is in the package `io.rrmobile.android.internal`, behind an annotation that a Kotlin caller must opt in to.
6. The recorder does not depend on AppCompat or Material Components either. It knows their classes by name and reads them only in an app that has them.

#### What Views do not give

- The paths of a vector drawable. Android keeps them from apps. A small one in one color is recorded with its pixels ([Drawables](#drawables), rule 6); any other vector icon in a View is an image box with nothing in it.
- A picture as a background, such as a nine-patch.
- What a view draws over its children in code, such as the line under the selected tab of a `TabLayout`, and what is drawn in a view's overlay, such as a Material badge.
- The colors of a gradient shader on a paint, from Android 10 on ([Gradients of a shader](#gradients-of-a-shader)). A `GradientDrawable` says its own.
- The dimming behind a dialog, which the system draws.
- What an app's own paragraph span draws beside a text (its room is recorded), a tab stop and a line background.
- Superscript and subscript letters are recorded at their size, on the line.
- Fragments as screen names: a screen's name is the activity's, or the one `setScreenName` gives.

### Markers

In Compose the [privacy](/api/privacy) markers are modifiers. They are in the artifact for Compose, `record-compose`, in the package `io.rrmobile.android.compose`. A view has markers of its own, in Kotlin and in XML ([Android Views](#markers-of-a-view)), which are in the recorder.

```kotlin
Box(Modifier.rrBlock()) { AccountMap() }
Text(cardNumber, Modifier.rrMask())
TextField(city, onCityChange, Modifier.rrUnmask())
TextField(query, onQueryChange, Modifier.rrIgnore())
```

| Modifier     | Control |
| ------------ | ------- |
| `rrBlock()`  | Block   |
| `rrIgnore()` | Ignore  |
| `rrMask()`   | Mask    |
| `rrUnmask()` | Unmask  |

The names follow rrweb's class names `rr-block`, `rr-ignore` and `rr-mask`.

`rrIgnore()` on a text field or a control keeps everything recorded of it, what is inside it included, as it was until the next full snapshot ([Ignore](/api/privacy#ignore), rule 5).

### Inputs

Every Compose text field is an `input`: `BasicTextField`, `TextField`, `OutlinedTextField` and the secure text fields, made from a value and a callback or from a `TextFieldState`.

| Input kind | A text field with                               |
| ---------- | ----------------------------------------------- |
| `select`   | The `DropdownList` role                         |
| `email`    | `KeyboardType.Email`                            |
| `number`   | `KeyboardType.Number` or `KeyboardType.Decimal` |
| `tel`      | `KeyboardType.Phone`                            |
| `url`      | `KeyboardType.Uri`                              |
| `search`   | `ImeAction.Search`                              |
| `textarea` | None of the above, and more than one line       |
| `text`     | None of the above, and a single line            |

1. The first row that fits, from the top, is the kind.
2. A text field with the password semantics property or a password keyboard is a [password input](/api/privacy#password-inputs), whatever the table says. Its `inputType` is `password`.
3. The value read is what was typed, not the dots a password field shows. It is masked before it leaves the recorder ([Privacy](/api/privacy)).
4. A text inside a text field, such as its label, prefix or supporting text, is recorded as any other text, and only when it is drawn: when Compose has a text layout for it. A text that a view inside the field only says to a screen reader is not recorded, because it can be what was typed. Material 3 says the typed text once more that way, on a box between the prefix and the suffix.
5. A text inside a text field that repeats what was typed is masked when the field's value is, as in a code entry that draws a box for each digit. Every other text there, such as a label, is recorded by the rules for text.
   - A text repeats the value when it is the value or a part of it, when it holds the value as words of its own (`Age: 48.`), or when its letters and digits are those of the value (`12/34` for `1234`). For a value with four letters and digits or more it is enough that they are among the text's, one after the other. Capitals make no difference. A label that repeats the value by chance is masked too.
   - What was typed and what the field shows for it are both compared.
   - A text that repeated the value stays masked for as long as it is the same text, also after the value has changed: a deleted digit can still be fading out.
   - Such a text is masked with the built-in mask. `maskTextFn` and `maskInputFn` are not called for it: they are written for a whole value, and one that leaves the last sign would show every digit.
   - An unmask marker on the text, or around it inside the field, shows it. In a password input only the marker on the field itself does.
   - A text beside the field is not inside it, and is masked only by the rules for text. Put `rrMask()` on it.
6. The input is the box the field's letters are seen through, as in [Android Views](#inputs-of-a-view). It sits in a `view` that stands for the whole field and holds everything else in it: the background, the outline, the label, the hint and the icons. The view has the field's identifier and its look, and the input has the value, the letters' style, the focus and the disabled state. A field with nothing but its letters is the input alone, and has the identifier itself.
7. An input of one line is as high as its letters, also in a field that is higher, because the replay centers the value in the input. A `textarea` has the height the field gives its letters.
8. The SDK finds the letters by their size: every text field of Compose shows them in a view that holds an empty view as large as the text's layout. A field that shows its value its own way, such as a code entry with a box for each digit, has no such view. Its input is the whole field and holds what the field shows.
9. A block marker inside the field, around its letters, blocks the input: the value is not recorded. An ignore marker on the field holds for all of it ([Ignore](/api/privacy#ignore)).

### The keyboard of an input

An input of Views or of Compose says in [`enterKey`](/format/wireframes#input) what the return key of its keyboard does:

| `enterKey`                     | The keyboard action     |
| ------------------------------ | ----------------------- |
| `done`, `go`, `next` or `send` | The action of that name |
| `search`                       | The search action       |
| Left out                       | None, or any other      |

1. When the app chose no action, the SDK records the one the system chooses. In Compose that is `done` for a single line. In Views it is `next` when another view can take the focus after this one, and otherwise `done`. That is known once the input has had the focus, and is left out before.
2. An input of several lines has a key for a new line, and no `enterKey`. In Compose it has one when the app chose an action for it.
3. An `EditText` with a date or a time as its input type has `keyboard: "date"` or `keyboard: "time"`, because its keyboard has digits. Its kind stays `text`. No other input has `keyboard`.
4. A password input and a `select` have neither.

### Controls

A control is found by what Compose says about a view for accessibility, so a control an app builds itself is recorded like Material's.

| Wireframe  | A view with                                                                               |
| ---------- | ----------------------------------------------------------------------------------------- |
| `checkbox` | The `Checkbox` role and an on/off state. A state that is neither is recorded as off       |
| `switch`   | The `Switch` role and an on/off state                                                     |
| `radio`    | The `RadioButton` role                                                                    |
| `slider`   | A progress range whose value can be set                                                   |
| `progress` | A progress range whose value cannot be set. `shape` is `circular` when it is about square |

1. A control with no text inside it is one wireframe that holds what it shows ([feature 002](/features/002-controls-as-they-look)): what Compose draws for it in code, recorded as [drawings](#images-and-placeholders), and the views inside it. Material's `Checkbox`, `TriStateCheckbox`, `RadioButton` and slider tracks draw in code. A `Switch` and the thumb of a slider are backgrounds and borders. The control keeps its own background and border. A control that shows itself only that way, such as a colour swatch, holds its box as a child instead, because the replay draws its own control for one with no children.
2. A row that is a control together with its label, such as a row with a checkbox and a text that toggles as one, stays a `view`. The part of it that holds no text and shows more than a picture becomes the control: the last such part for a switch, the first for anything else. When no part does, as in a toggle button with an icon and a label, the whole row is the control. A part that shows nothing never becomes the control.
3. A `RangeSlider` is recorded as two sliders, one for each thumb, each holding its thumb. The track is a drawing of the view around them. An ignore marker on it holds for all of it: an ignored view that holds two sliders, and beside them no text and no input, is taken for a `RangeSlider`.
4. A progress indicator holds what it draws, also with no amount, and keeps it while only its own animation moves: it is read when it appears, once more one second later, and whenever its value or size changes, and one that leaves the screen is read again when it comes back ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)). Inside a progress indicator, a drawing node of a library's own is run like drawing code: Material draws its wavy indicators that way. Compose pairs each modifier with its node in the same order, and the SDK reads that list of nodes through private fields.
5. Material's `Checkbox`, `TriStateCheckbox` and `RadioButton` with a `null` callback tell Compose nothing about being a control. Each is recorded as its drawing.
6. A view that Compose marks as disabled has `disabled: true`.

### Images and placeholders

1. A view that paints a picture (`Image`, `Icon`, `Modifier.paint`), carries the [image URL marker](#image-urls) or has the `Image` role is an `image`. When it has children, it is a `view` with the image as its first child.
2. `ContentScale.Crop`, `FillWidth` and `FillHeight` are recorded as `fit: "cover"`, `FillBounds` as `"fill"`. Everything else is the default, `contain`.
3. An Android view inside Compose (`AndroidView`) is recorded in its place as the view it is, by the rules of [Android Views](#android-views). A view with no structure is a placeholder there, labelled by its class ([Views with no structure](#views-with-no-structure)).
4. What a view draws with `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache` is recorded as a [drawing made in code](/features/003-drawings-made-in-code), whether Material or the app wrote the code. The SDK runs the modifier's drawing code into a canvas of its own that writes down each call and draws nothing. For `drawWithCache` it builds the drawing again from the modifier's code and runs it; a build that asks for a graphics layer fails, and that drawing is left out.
5. What `drawWithContent` draws before it calls `drawContent` is behind the view's children, and what it draws after is over them.
6. Compose's text fields draw their letters, cursor and selection in code, in a view that has a child. The input records its value instead, so inside a text field only views with no children are recorded with their drawing. Material draws the container and the indicator line of a `TextField` that way.
7. A picture that Compose draws from paths is recorded with [`vector`](/format/wireframes#drawings): `Icon` and `Image` with an `ImageVector`, and a vector drawable loaded with `painterResource` or `rememberAnimatedVectorPainter`. All of them draw with a `VectorPainter`. The SDK reads its groups and paths from private fields.
8. Compose gives a drawing's tint in two places: the color filter of the paint modifier, which Material's `Icon` sets from its `tint`, and the drawing's own tint (`android:tint` in a vector drawable, `tintColor` of an `ImageVector`). The modifier's wins. Only a tint (`ColorFilter.tint` with `BlendMode.SrcIn`, its default) is recorded; another color filter is left out.
9. A `VectorPainter` with `autoMirror` is recorded mirrored in a right-to-left layout.
10. Any other painter, such as the `BitmapPainter` of a PNG, WebP or JPEG file, is an image with no `vector`.

### Views that show nothing

Compose builds a screen from many views that draw nothing. Recording each one would make every event several times larger.

1. A view with no identifier and no children that paints nothing (no background, gradient, border or elevation) is left out.
2. A view with no identifier, no style and exactly one child is left out, and the child takes its place.
3. A view with a test tag is always recorded. So is the root of each window, and every view inside a control.

### Scrolling

1. A view with `verticalScroll` or `horizontalScroll` is a [scrolling wireframe](/format/wireframes#scrolling).
2. A lazy layout, such as `LazyColumn`, `LazyRow`, a lazy grid or a pager, is an ordinary clipped `view`. Its items come, move and go as UI changes, each where the screen shows it. How far such a layout has scrolled is not recorded: Compose gives only an estimate of it.

### Boxes of one view

One Compose view can draw in several boxes: `background(a).padding(4.dp).background(b)` draws `a` in a larger box than `b`.

1. Each box that draws something is a wireframe, nested from the outside in. Boxes of the same size are one wireframe where that looks the same.
2. The view's ID and identifier belong to the innermost box that draws something. A view that draws nothing is one wireframe with its outermost box, padding included.
3. A text is recorded with the box it was laid out in. A background around a text's padding is a `view` with the text inside it.
4. A text's `lineBreaks` are where the lines began on the screen, and an empty list for a text on one line. A text that does not wrap (`softWrap = false`) has a line break only after a newline character: the layout Compose hands out for such a text is made again at the width of the box and wraps there, which the screen does not.
5. A text's `fontSize` is the size it was drawn at. For a text that is sized to fit its box (`autoSize`), that is the size Compose chose, not the size in its style. Compose does not hand that size out: the SDK reads it from the layout the text's node keeps, through private fields. Where it cannot be read, the text keeps the size in its style.
6. The `lineHeight` of a text of one line is the height of that line on the screen. Compose does not make the only line of a text lower than its letters, so a line height in the style that is smaller than the letters need is not what the screen shows. A text of several lines keeps the line height of its style, which is the distance between its lines; its first and last line can be higher than that on the screen.
7. A text the device cut short is recorded as the screen showed it. With an ellipsis at the end, at the start or in the middle, `text` is the letters that were shown with the ellipsis among them. A text that may have only so many lines (`maxLines`) and has no ellipsis stops at the end of its last line. Line breaks and spans are offsets into the text that was shown, and a span that lies in what was left out is dropped. Compose does not hand the shown text out, and makes an ellipsis at the start or in the middle in two ways, by Android version. So the SDK reads it from Android's own layout of the text, which the text's node keeps, through private fields. Where it cannot be read, or the text has more than one paragraph style, the text is recorded in full.
8. A text that is larger than its box and is cut at the edge of the box (`TextOverflow.Clip`, the default) keeps its letters and has `clip` set. A text that is drawn past its box (`TextOverflow.Visible`) has not.
9. A shadow in a text's style or in a span's (`Shadow`) is recorded as `textShadow`. Compose gives its offset and blur radius in pixels; the SDK records points. Android draws a blur radius `r` with a standard deviation of `0.57735 × r + 0.5` pixels, so the `blur` that is recorded is twice that.
10. A text filled with a linear or radial gradient (`TextStyle.brush`) is recorded as `colorGradient`. Compose spreads the gradient over the area the text was laid out in, which is the text's box; the SDK reads that area from the layout the text's node keeps, so a position that Compose places at the far edge is recorded at the edge of the box. A gradient that sweeps around a point is recorded as `color`, its first color, and so is a gradient in a span.
11. A text's `letterSpacing`, and a span's, is in points: a value in `sp` times the user's font scale, a value in `em` times the font size of that text or span. Material's type styles give every style one, from −0.25 to 0.5 `sp`. Android 10 also adds half the letter spacing before the first letter of a line and after the last, which the replay does not. Android 17 adds none at the edges of a line, as the replay does.
12. Inline content (`InlineTextContent`) is recorded as [inline boxes](/format/wireframes#inline-content). Compose keeps the alternate text in the string and draws the composable in its place; the SDK records U+FFFC in place of the alternate text. Each box's place and size come from the text's layout (`TextLayoutResult.placeholderRects`, which has no rectangle for a place the device did not show), and its children are the composables Compose placed there. `PlaceholderVerticalAlign.AboveBaseline` is `baseline`, `Top` is `top`, `Bottom` is `bottom`, `Center` is `center`, `TextTop` is `textTop`, `TextBottom` is `textBottom` and `TextCenter` is `textCenter`.
13. A shape is read from the outline Compose makes for it. An outline that is a path counts as a rounded rectangle when the path is one, with straight sides along its bounds and a curve in each corner, as a `GenericShape` that adds a rounded rectangle makes. Any other shape is a rectangle.
14. A clip whose shape covers only part of its box, such as the mask Material's carousels put on their items, makes the box that part: its wireframe has the place and size of the part, and what it holds stays where it was on the screen. Around a text or an image, which keep their size, that part is a `view` of its own.
15. A layout modifier can place what is inside it in a graphics layer of its own, as Material's carousels and `carouselParallaxScrollEffect` do. That layer's opacity, clip and shadow are recorded as a `graphicsLayer`'s are, and its move, turn and scale are already in the place of what it holds. Compose keeps the layer only in a private field of the box (`layerBlock`), which the SDK reads by name. A layer that a view's parent places it in is not read.

### What Compose does not give

These parts of the [wireframe format](/format/wireframes) are left out on Android for now:

- The name of a font that is not one of `sans-serif`, `serif`, `monospace` and `cursive`.
- A shape that is not a rectangle or a rounded rectangle. It is recorded as a rectangle: the format can cut a view off only at a rounded rectangle ([open question 8](/open-questions#format)).
- The `shadow` style property. Compose gives the height a view is raised to, which is recorded as `elevation`.
- What a modifier node of a library's own draws, rather than `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache`, outside a progress indicator. The line under Material's filled `TextField` is one.

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against is the view's test tag, set with `Modifier.testTag`. An Android view's identifier is the name of its `android:id` ([Android Views](#identifier-of-a-view)).

### Image URLs

The recorder learns a network image's URL in two ways ([Privacy](/api/privacy#where-the-url-comes-from)).

```kotlin
Image(painter, contentDescription = null, Modifier.rrImageUrl(product.imageUrl))
```

1. `Modifier.rrImageUrl(url)` is the image URL marker. It works with any image library.
2. An optional module reads the URL from Coil's `AsyncImage` by itself. It is a separate artifact, so the recorder does not depend on Coil.
3. Modules for other image libraries MAY follow. Until one exists, an image from such a library needs the marker.

### Sensitive data

A view that Compose marks with the `isSensitiveData` semantics property is masked as if it carried `rrMask()` ([Privacy](/api/privacy#how-a-control-is-applied)). So is an Android view that is marked as sensitive with `View.setContentSensitivity` (Android 15 and newer). `rrUnmask()` on the same view wins.

### Meta event

In the [meta event](/format/events#meta):

| Field         | Value on Android                                                                                                                                                                                        |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `toolkit`     | `compose`, `views` or `compose+views`: what the screen that was read is built with. A screen counts as Views when a view, and not a composable, shows text, a picture, an input, a control or a drawing |
| `appVersion`  | The app's `versionName`                                                                                                                                                                                 |
| `appBuild`    | The app's `versionCode`, written as text                                                                                                                                                                |
| `osVersion`   | `Build.VERSION.RELEASE`, such as `17`                                                                                                                                                                   |
| `apiLevel`    | Android's own field: `Build.VERSION.SDK_INT`, such as `37`                                                                                                                                              |
| `fonts`       | See [Fonts](#fonts). Also without `includePii`                                                                                                                                                          |
| `deviceModel` | `Build.MODEL`. Only with `includePii`                                                                                                                                                                   |
| `locale`      | The app's first locale. Also without `includePii`                                                                                                                                                       |

### Fonts

The meta event's [`fonts`](/format/events#fonts) names the font the device draws `sans-serif`, `serif`, `monospace` and `cursive` with. A stock Android answers Roboto, Noto Serif, Droid Sans Mono and Dancing Script.

1. The SDK finds the fonts once in a process, when the first meta event is made, and reads only names.
2. On Android 12 and newer (API 31) it asks the system which font file draws a letter in each family (`TextRunShaper`), and reads the family name from that file's `name` table. `sans-serif` is asked as the default typeface, which is what a text with no family of its own is drawn with.
3. On older versions the system cannot be asked. The SDK reads the system's list of fonts, `/system/etc/fonts.xml`, takes the regular font of each family and reads its name the same way. Every app can read this list, but it is not a public API: where it is missing or reads differently, the family is left out. A font that a device maker's settings put in place of the default is not in the list, so on such a device below Android 12 the name can be wrong.
4. A font the app brings itself is not found; see [What Compose does not give](#what-compose-does-not-give).

### Plugin context

The `context` a [record plugin](/api/plugins#observer) receives is the `Application`.

### Shrunk apps

1. The reader reads some of Compose through private fields, and the recorder knows some classes of AppCompat, Material Components, React Native, expo-image, the gradient libraries of React Native and Flutter by their names. Each artifact carries the keep rules for what it reads, `record-compose` for Compose and the recorder for the rest, so an app that is shrunk with R8 needs no rules of its own.
2. A shrunk app is recorded like an unshrunk one.

## Name and package

The project's name is `rrmobile` ([decision 0020](/architecture/decisions/0020-name-and-public-site)). The Android SDK's names are chosen in [decision 0025](/architecture/decisions/0025-android-names-and-maven-central), and the artifact for Compose in [decision 0040](/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact):

| Artifact             | Maven coordinates                    | Kotlin package                |
| -------------------- | ------------------------------------ | ----------------------------- |
| Recorder             | `io.rrmobile.android:record`         | `io.rrmobile.android`         |
| Recorder for Compose | `io.rrmobile.android:record-compose` | `io.rrmobile.android.compose` |
| Uploader             | `io.rrmobile.android:upload`         | `io.rrmobile.android.upload`  |

1. The SDK is published to Maven Central. Its first version, `0.1.0`, was released with the tag `android-v0.1.0` on 2026-12-19.
2. The three are separate artifacts with one version number, released together. `record-compose` is new in 0.2.0: in 0.1.0 its part was inside the recorder.
3. The example app uses the SDK by local path, never a published version.
4. `io.rrmobile.android:bom` is a BOM: it names the three artifacts in its own version and holds no code. It is released with them, first with 0.3.0. An app MAY use it to write the version once ([decision 0041](/architecture/decisions/0041-a-bom-for-android-and-kotlin-multiplatform)).

## To be decided

- The performance budget ([open question 5](/open-questions)).
- Whether `sampling.scroll` and `sampling.input` should work apart from `sampling.mutation` ([How the UI is observed](#how-the-ui-is-observed), rules 3 and 4). This is [open question 6](/open-questions).
- How the Coil module reads the URL from `AsyncImage`.
- Whether the format can cut a view to any shape, so a clip that is not a rounded rectangle is no longer recorded as a rectangle ([open question 8](/open-questions#format)).
- Whether `rrMask` and `rrUnmask` around a recorded WebView reach into its page ([open question 7](/open-questions#api)).
