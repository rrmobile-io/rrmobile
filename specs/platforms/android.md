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
| Compose releases tested | 1.10, 1.12 and 1.13               |
| v1 toolkits             | Jetpack Compose and Android Views |
| Build order             | First                             |

The Android SDK is built first. It proves the [wireframe format](/format/) and the converter before the other SDKs follow ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)). It records Android Views too, in the same SDK, and Views are built before the React Native SDK, which records through them ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)). The rules for Views are not written yet, so the rules below are for Compose.

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow Kotlin conventions: coroutines and Flow for async work.

## Kotlin API

This is how the [SDK API](/api/) looks in Kotlin. It is a draft. The recorder's types are in the package `io.rrmobile.android`, and the uploader's in `io.rrmobile.android.uploader` ([Name and package](#name-and-package)).

### Recording

```kotlin
val options = RecordOptions(
    checkoutEveryNms = 5 * 60_000,
    sampling = Sampling(scroll = 150, input = InputSampling.Last),
    maskTextSelector = listOf("account_number", Regex("^payment_")),
    errorHandler = { error -> Log.w("replay", error) },
)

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
3. `RecordOptions` is an immutable class with one property per [option](/api/options) other than `emit`. Every property has a default.
4. `record` returns a `StopHandle`. Calling it stops the recording.
5. `record` MUST be called on the main thread. Called on another thread, it reports an error to `errorHandler` and starts nothing.
6. `stop`, `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` MAY be called from any thread. `stop` can therefore be called from inside `emit`.
7. An event is an `Event` object with `type`, `data` and `timestamp`. `data` is a map of strings, numbers, booleans, lists and maps. `toJson()` returns the event as one JSON object.
8. An annotation is `Annotation.Caption(text)` or `Annotation.TimelineMarker(text)`. A caption's `text` may be left out.

### Uploader

The [uploader](/api/uploader) in Kotlin. It is its own artifact, `uploader`, and brings the recorder with it.

```kotlin
RRMobileUploader.start(
    application,
    UploaderOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
        meta = mapOf("environment" to "production"),
        record = RecordOptions(includePii = true, errorHandler = { error -> Log.w("replay", error) }),
    ),
)

RRMobileUploader.addMeta(mapOf("plan" to "pro"))
RRMobileUploader.addAnnotation(Annotation.TimelineMarker("Checkout started"))
val id = RRMobileUploader.getRecordingId()

RRMobileUploader.stop(resetRecordingId = false)
```

1. `start` takes the `Application` as its first argument and MUST be called on the main thread, like `record`. Called on another thread, it reports an error to `errorHandler` and starts nothing.
2. `UploaderOptions` holds the uploader's own options. The record options are a `RecordOptions` in its `record` property, so `includePii` and `errorHandler` are set there.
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
2. `RecordOptions.copy(...)` returns the options with some properties changed.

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
6. When the SDK reads the UI, it reads the URL of each recorded WebView. A URL whose origin is not listed means the page left.
7. `RRWebView` is a `WebView` that records its own pages. Its constructor takes a `WebViewOptions`, and it is `open`, so an app can extend it. `RecordedWebView` is a composable that shows a WebView through `AndroidView` and records it. It records the WebView before it calls `onCreated`, where the app loads the first page, and stops recording it when the composable leaves.
8. A page loaded from `file:///android_asset/` has no origin that can be listed. An app serves such pages with `WebViewAssetLoader`, whose origin is `https://appassets.androidplatform.net`.
9. The SDK depends on `androidx.webkit`.
10. A `web` wireframe has the WebView's own box, where the page is drawn: inside any padding that modifiers put around the WebView ([Boxes of one view](#boxes-of-one-view), rule 2).

### Threads

1. The SDK reads the UI on the main thread and does everything else on one background thread of its own.
2. `emit` is called on the executor given in `RecordOptions.emitExecutor`. This option is Android's own. Its default is the SDK's background thread.
3. Whatever the executor, events reach `emit` one at a time and in order.
4. `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, a plugin's `observer` and `eventProcessor`, and `errorHandler` are called on the SDK's background thread.
5. The two errors of the `record` call itself, a wrong thread and a recording that is already active, are the exception: they are reported before `record` returns, on the thread that called it.
6. The `callback` a plugin's `observer` receives MAY be called from any thread.

### How the UI is observed

Compose does not tell the SDK what changed. The SDK looks.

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
3. Another activity coming to the front is a [screen change](/api/recorder#screens). Navigation inside one activity is not: the SDK does not see it, so without `setScreenName` every Compose screen of an activity has the activity's name.
4. A name set on the main thread holds at once. An app that names its first screen while it builds that screen, before the SDK has read the UI for the first time, starts its recording with that name and not with the activity's.
5. A name belongs to the activity that is resumed when it is set. When an activity closes, the one below it is resumed while the closing one is still on the screen for a moment. A name set in that moment, such as from `onResume`, takes effect when its activity is in front, and holds from then on.
6. The SDK does not keep a name for an activity that is not in front. An app that opens a second activity and comes back calls `setScreenName` again, or its first activity has its class name.

### Window size

1. The root wireframe has the size of the window of the activity in front. Every other window, such as a dialog, is placed in it.
2. When that size changes, for example when the device is turned, the SDK emits a [viewport resize](/format/events#viewport-resize) and then a checkout.

### Lifecycle and keyboard

1. The app is in the background when none of its activities is started. An activity that Android builds again for a new configuration does not count.
2. In the background the SDK does not read the UI. A change made there is recorded after the app returns.
3. The [keyboard event](/format/events#plugin) comes from the window's insets on Android 11 (API 30) and newer. Older versions do not say where the keyboard is: there it is taken to be whatever covers more than an eighth of the bottom of the window beyond the navigation bar.

### Touches

1. Android hands every touch to the callback of the window it lands in. The SDK puts its own callback around that one, passes every call on unchanged, and takes it out again when the recording stops.
2. Activities and dialogs have such a callback. A popup window, such as `Popup`, `DropdownMenu` or a tooltip, has none: what it shows is recorded, touches on it are not.
3. `pointerId` is the lowest number that no finger on the screen has, so the first finger is `0`. A pen has `pointerType` 1 and a mouse 0.
4. The wireframe under a finger is looked up in the last reading of the UI.

### Markers

The [privacy](/api/privacy) markers are Compose modifiers.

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
3. A `RangeSlider` is recorded as two sliders, one for each thumb, each holding its thumb. The track is a drawing of the view around them.
4. A progress indicator holds what it draws, also with no amount, and keeps it while only its own animation moves: it is read when it appears, once more one second later, and whenever its value or size changes, and one that leaves the screen is read again when it comes back ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)). Inside a progress indicator, a drawing node of a library's own is run like drawing code: Material draws its wavy indicators that way. Compose pairs each modifier with its node in the same order, and the SDK reads that list of nodes through private fields.
5. Material's `Checkbox`, `TriStateCheckbox` and `RadioButton` with a `null` callback tell Compose nothing about being a control. Each is recorded as its drawing.
6. A view that Compose marks as disabled has `disabled: true`.

### Images and placeholders

1. A view that paints a picture (`Image`, `Icon`, `Modifier.paint`), carries the [image URL marker](#image-urls) or has the `Image` role is an `image`. When it has children, it is a `view` with the image as its first child.
2. `ContentScale.Crop`, `FillWidth` and `FillHeight` are recorded as `fit: "cover"`, `FillBounds` as `"fill"`. Everything else is the default, `contain`.
3. An Android view inside Compose is a placeholder, labelled by its class: `web` for a `WebView` whose pages are not recorded (a recorded one is a [`web`](/format/wireframes#web) wireframe; see [Web views](#web-views)), `camera` for CameraX's `PreviewView`, `map` for a class named `MapView`, `video` for a `SurfaceView`, `TextureView`, `VideoView` or a class named `PlayerView`, and `view` for anything else.
4. What a view draws with `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache` is recorded as a [drawing made in code](/features/003-drawings-made-in-code), whether Material or the app wrote the code. The SDK runs the modifier's drawing code into a canvas of its own that writes down each call and draws nothing. For `drawWithCache` it builds the drawing again from the modifier's code and runs it; a build that asks for a graphics layer fails, and that drawing is left out.
5. What `drawWithContent` draws before it calls `drawContent` is behind the view's children, and what it draws after is over them.
6. Compose's text fields draw their letters, cursor and selection in code, in a view that has a child. The input records its value instead, so inside an input only views with no children are recorded with their drawing. Material draws the container and the indicator line of a `TextField` that way.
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
2. A lazy layout, such as `LazyColumn`, `LazyRow`, a lazy grid or a pager, is an ordinary clipped `view`. Its items come, move and go as UI changes.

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
- A shape that is not a rectangle or a rounded rectangle. It is recorded as a rectangle: the format can cut a view off only at a rounded rectangle ([open question 9](/open-questions#format)).
- The `shadow` style property. Compose gives the height a view is raised to, which is recorded as `elevation`.
- What a modifier node of a library's own draws, rather than `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache`, outside a progress indicator. The line under Material's filled `TextField` is one.

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against is the view's test tag, set with `Modifier.testTag`.

### Image URLs

The recorder learns a network image's URL in two ways ([Privacy](/api/privacy#where-the-url-comes-from)).

```kotlin
Image(painter, contentDescription = null, Modifier.rrImageUrl(product.imageUrl))
```

1. `Modifier.rrImageUrl(url)` is the image URL marker. It works with any image library.
2. An optional module reads the URL from Coil's `AsyncImage` by itself. It is a separate artifact, so the recorder does not depend on Coil.
3. Modules for other image libraries MAY follow. Until one exists, an image from such a library needs the marker.

### Sensitive data

A view that Compose marks with the `isSensitiveData` semantics property is masked as if it carried `rrMask()` ([Privacy](/api/privacy#how-a-control-is-applied)). `rrUnmask()` on the same view wins.

### Meta event

In the [meta event](/format/events#meta):

| Field         | Value on Android                                           |
| ------------- | ---------------------------------------------------------- |
| `appVersion`  | The app's `versionName`                                    |
| `appBuild`    | The app's `versionCode`, written as text                   |
| `osVersion`   | `Build.VERSION.RELEASE`, such as `17`                      |
| `apiLevel`    | Android's own field: `Build.VERSION.SDK_INT`, such as `37` |
| `fonts`       | See [Fonts](#fonts). Also without `includePii`             |
| `deviceModel` | `Build.MODEL`. Only with `includePii`                      |
| `locale`      | The app's first locale. Also without `includePii`          |

### Fonts

The meta event's [`fonts`](/format/events#fonts) names the font the device draws `sans-serif`, `serif`, `monospace` and `cursive` with. A stock Android answers Roboto, Noto Serif, Droid Sans Mono and Dancing Script.

1. The SDK finds the fonts once in a process, when the first meta event is made, and reads only names.
2. On Android 12 and newer (API 31) it asks the system which font file draws a letter in each family (`TextRunShaper`), and reads the family name from that file's `name` table. `sans-serif` is asked as the default typeface, which is what a text with no family of its own is drawn with.
3. On older versions the system cannot be asked. The SDK reads the system's list of fonts, `/system/etc/fonts.xml`, takes the regular font of each family and reads its name the same way. Every app can read this list, but it is not a public API: where it is missing or reads differently, the family is left out. A font that a device maker's settings put in place of the default is not in the list, so on such a device below Android 12 the name can be wrong.
4. A font the app brings itself is not found; see [What Compose does not give](#what-compose-does-not-give).

### Plugin context

The `context` a [record plugin](/api/plugins#observer) receives is the `Application`.

### Shrunk apps

1. The recorder reads some of Compose through private fields. Its artifact carries the keep rules for them, so an app that is shrunk with R8 needs no rules of its own.
2. A shrunk app is recorded like an unshrunk one.

## Name and package

The project's name is `rrmobile` ([decision 0020](/architecture/decisions/0020-name-and-public-site)). The Android SDK's names are chosen in [decision 0025](/architecture/decisions/0025-android-names-and-maven-central):

| Artifact | Maven coordinates              | Kotlin package                 |
| -------- | ------------------------------ | ------------------------------ |
| Recorder | `io.rrmobile.android:recorder` | `io.rrmobile.android`          |
| Uploader | `io.rrmobile.android:uploader` | `io.rrmobile.android.uploader` |

1. The SDK is published to Maven Central. Its first version, `0.1.0`, was released with the tag `android-v0.1.0` on 2026-12-19.
2. The recorder and the uploader are separate artifacts with one version number, released together.
3. The example app uses the SDK by local path, never a published version.

## To be decided

- Minimum Compose version. The SDK is built against Compose 1.13, and its tests pass with 1.10 and 1.12. It does not compile against 1.9 or older without changes. The published artifacts depend on the Compose BOM the SDK is built with, so as built they move an app to Compose 1.13 ([decision 0025](/architecture/decisions/0025-android-names-and-maven-central)). The project owner chooses the minimum.
- The performance budget ([open question 5](/open-questions)).
- Whether `sampling.scroll` and `sampling.input` should work apart from `sampling.mutation` ([How the UI is observed](#how-the-ui-is-observed), rules 3 and 4). This is [open question 7](/open-questions).
- How the Coil module reads the URL from `AsyncImage`.
- Whether the format can cut a view to any shape, so a clip that is not a rounded rectangle is no longer recorded as a rectangle ([open question 9](/open-questions#format)).
- Whether `rrMask` and `rrUnmask` around a recorded WebView reach into its page ([open question 8](/open-questions#api)).
