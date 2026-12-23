---
title: Kotlin Multiplatform
description: Scope and rules for the Kotlin Multiplatform SDK, for apps on Android, iOS, the desktop and the web, which records through the Android and iOS SDKs on their platforms and reads Compose Multiplatform itself elsewhere.
status: draft
order: 5
---

# Kotlin Multiplatform

## Scope

|                 |                                                                                                                                        |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| Code            | `sdks/kmp`                                                                                                                             |
| Language        | Kotlin, with a little Objective-C interop on iOS                                                                                       |
| Targets         | Android, iOS (arm64 devices and simulators), the desktop (JVM) and the web (Wasm)                                                      |
| Apps            | An app whose UI is Compose Multiplatform, and an app that shares only logic under a native UI                                          |
| v1 toolkit      | Compose Multiplatform with Material 3                                                                                                  |
| Android and iOS | The Android or iOS SDK owns the recording: [Who records](#who-records)                                                                 |
| Minimum OS      | Android 7 (API 24) and iOS 17, those of the native SDKs                                                                                |
| Built against   | Kotlin 2.5 and Compose Multiplatform 1.13. The minimum of each is not chosen ([To be decided](#to-be-decided))                         |
| Example app     | `apps/kmp`                                                                                                                             |
| Artifacts       | `io.rrmobile.kmp:recorder` and `io.rrmobile.kmp:uploader` ([decision 0033](/architecture/decisions/0033-the-kotlin-multiplatform-sdk)) |

**Nothing of this SDK is built.** This page is the draft the build starts from. How the SDK reads Compose where there is no JVM is not proven ([open question 11](/open-questions#kotlin-multiplatform)), and a prototype comes first.

A Kotlin Multiplatform app shares Kotlin code between its targets. Some share the UI as well, with Compose Multiplatform; others share only logic and keep a native UI. The SDK serves both ([decision 0033](/architecture/decisions/0033-the-kotlin-multiplatform-sdk)). Where a native SDK exists, on Android and iOS, it owns the recording. Where none does, on the desktop and the web, this SDK does everything in Kotlin.

## Who records

| Target  | Compose screens are read by                                     | Events are made and sent by | Native content                                                          |
| ------- | --------------------------------------------------------------- | --------------------------- | ----------------------------------------------------------------------- |
| Android | The Android SDK: Compose Multiplatform is Jetpack Compose there | The Android SDK             | Recorded by the Android SDK: Views, other activities, web views         |
| iOS     | This SDK, as a guest of the iOS SDK                             | The iOS SDK                 | Recorded by the iOS SDK: SwiftUI and UIKit screens and views, web views |
| Desktop | This SDK                                                        | This SDK                    | A placeholder: a Swing component, a window of the system's              |
| Web     | This SDK                                                        | This SDK                    | A placeholder: an HTML element laid over the canvas                     |

[Compose Multiplatform screens](/features/013-compose-multiplatform-screens) and [Kotlin Multiplatform on Android and iOS](/features/014-kotlin-multiplatform-on-android-and-ios) are the pages for developers. [Feature spec 013](/feature-specs/013-compose-multiplatform-screens) and [feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios) have the rules.

## Rules

1. The SDK MUST NOT share code with any other SDK. On Android and iOS it depends on the published Android and iOS recorders and uploaders and calls them; it copies nothing from them.
2. The SDK MUST NOT capture screenshots or bitmaps, on any target.
3. The public API SHOULD follow Kotlin conventions, and SHOULD read as the Android SDK's does wherever the two offer the same thing: the same names, the same types and the same defaults.
4. Common code of the SDK MUST NOT start a recording. `record` and `start` exist only in the code of a target ([Recording](#recording)).
5. Nothing MAY start by itself: the SDK registers nothing that runs when the app starts, on any target.
6. The Compose reader MUST be common code: one reader for iOS, the desktop and the web. It MUST NOT use the JVM's reflection, on the desktop either, so that a screen is recorded the same on all three.
7. For the same screen the reader MUST record the wireframes the Android SDK records for it ([principle 6](/principles)). Where it cannot, the difference is listed in [What the reader does not give](#what-the-reader-does-not-give).
8. A call of the API MUST NOT throw into the app and MUST NOT crash it ([principle 5](/principles)).

## Kotlin API

This is how the [SDK API](/api/) looks in Kotlin Multiplatform. It is a draft. The types are in the package `io.rrmobile.kmp`, and the uploader's in `io.rrmobile.kmp.uploader`.

### Where a call is declared

| Call                                                                                                     | Declared in                         |
| -------------------------------------------------------------------------------------------------------- | ----------------------------------- |
| `RRMobile.record`, `RRMobile.recordAsFlow`, `RRMobileUploader.start`                                     | Each target, with its own arguments |
| `RRMobile.recordWebView`                                                                                 | Android and iOS                     |
| `RRMobile.attach`                                                                                        | iOS                                 |
| `setScreenName`, `addCustomEvent`, `addAnnotation`, `takeFullSnapshot`                                   | Common code                         |
| The uploader's `stop`, `getRecordingId`, `addMeta`, `addPageviewMeta`, `addCustomEvent`, `addAnnotation` | Common code                         |
| The markers, `RecordOptions`, `UploaderOptions`, `Event`, `Annotation` and the other types               | Common code                         |

1. A call that is declared for a target does not exist in common code: shared code that tries to start a recording does not compile.
2. The types are common, so an app MAY build its `RecordOptions` in shared code and hand them to the code of each target that starts the recording.
3. A common call does nothing while no recording is active, as the [recorder](/api/recorder#while-recording) says.

### Recording

```kotlin
// Android: in the Application, as with the Android SDK.
val stop = RRMobile.record(application, options) { event, isCheckout -> queue.add(event) }

// iOS, the desktop and the web: no first argument.
val stop = RRMobile.record(options) { event, isCheckout -> queue.add(event) }

// Common code, on every target.
RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
RRMobile.addAnnotation(Annotation.TimelineMarker("Checkout started"))
RRMobile.takeFullSnapshot()

stop()
```

1. On Android `record` takes the `Application` as its first argument, as the Android SDK's does ([Android](/platforms/android#recording)). On iOS, the desktop and the web it takes the options and `emit`.
2. `emit` is the last argument, so it can be written as a trailing lambda. It is not a property of `RecordOptions`. Leaving it out does not compile.
3. `RecordOptions` is an immutable class with one property per [option](/api/options) other than `emit`. Every property has a default, and `copy(...)` returns the options with some properties changed.
4. `record` returns a `StopHandle`. Calling it stops the recording.
5. `record` MUST be called on the thread that runs the app's UI: the main thread on Android and iOS, the event dispatch thread of AWT on the desktop, and the one thread the web has. Called on another thread it reports an error to `errorHandler` and starts nothing.
6. An event is an `Event` with `type`, `data` and `timestamp`. `data` is a map of strings, numbers, booleans, lists and maps. `toJson()` returns the event as one JSON object.
7. An annotation is `Annotation.Caption(text)` or `Annotation.TimelineMarker(text)`. A caption's `text` may be left out.
8. On Android and iOS the events are the native SDK's. Each one reaches `emit` as the same map the native SDK made: on Android with no copy, and on iOS after one crossing from Swift to Kotlin for each event. An app that sends its recordings with the [uploader](#uploader) gives no `emit`, and no event crosses.
9. On iOS a Kotlin function can be called from Swift: an app MAY write a function in its iOS source set that calls `record` or `start`, and call it from its `App` or its app delegate.

### Android

1. Every call is a call of the Android SDK's. `RecordOptions`, `UploaderOptions` and the functions in them are handed over as they are: Kotlin calls Kotlin, and nothing is left out.
2. The Android SDK reads the screen, Compose and Views alike, by the rules of the [Android page](/platforms/android). This SDK's reader does not run on Android.
3. A marker of this SDK's is the Android SDK's modifier of the same name ([Markers](#markers)).
4. An app MAY start the Android SDK itself, with `io.rrmobile.android.RRMobile`. The common calls reach that recording too.

### iOS

```kotlin
// Start from Kotlin: the iOS SDK records and sends, and the Compose screens join.
RRMobileUploader.start(UploaderOptions(serverUrl = url, publicApiKey = key))

// In an app that started the iOS SDK in Swift: join that recording.
val detach = RRMobile.attach(AttachOptions(maskTextFn = { text, _ -> "*".repeat(text.length) }))
```

1. The iOS SDK owns the recording: it makes every event, keeps the clock, calls `emit` and sends. This SDK is its guest. It reads the Compose screens, masks what it read, compares it with its last reading and hands the iOS SDK what changed.
2. `record` and `RRMobileUploader.start` in Kotlin start the iOS SDK's recorder or uploader with the same options, and join.
3. An app that started the iOS SDK in Swift joins from Kotlin with `RRMobile.attach()`. `attach` returns a `StopHandle` that leaves the recording. It MAY be called before the recording starts, and joins it when it does.
4. `AttachOptions` holds the options that are Kotlin functions: `maskTextFn`, `maskInputFn`, `transformImageUrlFn`, `plugins` and `errorHandler`. Every other option is the recording's own, set in Swift.
5. A Compose screen that has not joined is a placeholder labelled `compose`, where the iOS SDK can tell that the view is Compose's.
6. The functions given in Kotlin are called for what this SDK reads, a Compose screen, and never for native content. Functions given to the iOS SDK in Swift are called for native content, and never for a Compose screen.
7. A plugin's `observer` runs in Kotlin, and what it reports is handed to the iOS SDK, which emits the plugin event. A Kotlin `eventProcessor` is not called on iOS in v1: the events are made in Swift. One is reported to `errorHandler` once.
8. Where a section below says that the SDK emits an event, on iOS it hands over what the event would hold, and the iOS SDK emits it. The lifecycle, the keyboard, the size of the window, checkouts and the meta event are the iOS SDK's there, by the [iOS page](/platforms/ios).
9. The app adds the rrmobile Swift package itself, in Xcode. The Kotlin library does not hold the iOS SDK ([Name and package](#name-and-package)).

### Desktop and web

1. There is no native SDK. `record` reads the Compose screens of the app, makes the events and calls `emit`; `RRMobileUploader.start` also sends them.
2. Content that Compose does not draw is a placeholder ([Native content](#native-content)).
3. The web target is for an app drawn by Compose Multiplatform on a canvas. A web app built with HTML is recorded with rrweb itself, not with this SDK.

### Shared logic under a native UI

```kotlin
// Shared code. The native apps started the recording with the Android SDK and the iOS SDK.
class CheckoutViewModel {
    fun open() {
        RRMobile.setScreenName("Checkout")
        RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to cart.size))
    }
}
```

1. An app that shares only logic records with the Android SDK in its Android app and with the iOS SDK in its iOS app, as a native app does. Its screens are read by those SDKs.
2. The common calls of this SDK reach that recording: shared code names screens, adds events and annotations, and adds metadata.
3. Such an app does not need Compose Multiplatform. Which artifact gives it the calls without Compose is [open question 12](/open-questions#kotlin-multiplatform).
4. On the desktop and the web such an app has no screen this SDK can read. The calls do nothing there unless a recording was started, and a recording there holds no wireframes of a UI that is not Compose's.

### Uploader

The [uploader](/api/uploader) in Kotlin. It is its own artifact, `uploader`, and brings the recorder with it.

```kotlin
// Android
RRMobileUploader.start(application, uploaderOptions)

// iOS, the desktop and the web
RRMobileUploader.start(uploaderOptions)

// Common code
RRMobileUploader.addMeta(mapOf("plan" to "pro"))
RRMobileUploader.addAnnotation(Annotation.TimelineMarker("Checkout started"))
val id = RRMobileUploader.getRecordingId()
RRMobileUploader.stop(resetRecordingId = false)
```

1. `UploaderOptions` holds the uploader's own options. The record options are a `RecordOptions` in its `record` property, so `includePii` and `errorHandler` are set there.
2. The `emit` option has a third parameter, `sequenceId: Long?`, because an `Event` has no place for another field. It is `null` for a `recording-meta` event.
3. `setScreenName` and `takeFullSnapshot` stay calls of `RRMobile`.
4. On Android and iOS every call is a call of the native uploader's, and the [Android](/platforms/android#uploader) and [iOS](/platforms/ios#uploader) pages say how it sends, what it keeps and what its metadata holds. Rules 5 to 10 are for the uploader of the desktop and the web, which is written in Kotlin.
5. On the desktop it uses the JDK's own HTTP client and WebSocket. On the web it uses the browser's `WebSocket` and `fetch`. It has no dependency but the recorder and `kotlinx.coroutines`.
6. `domain` in the [recording's metadata](/api/uploader#recording-metadata) is the page's host on the web. On the desktop it is what the app gives in `UploaderOptions.domain`, and left out when it gives none: a desktop app has no application ID.
7. `visitor` is kept across starts: on the desktop in the user's preferences (`java.util.prefs`) under the node `rrmobile-uploader`, and on the web in `localStorage` under the name `rrmobile-uploader`.
8. `screenWidth` and `screenHeight` are the size of the screen the app's window is on, in dp, and `devicePixelRatio` is the window's density.
9. On the web a browser follows redirects itself: `allowedRedirects` other than `any` is reported to `errorHandler` there and not applied.
10. A request that failed is written to standard error on the desktop and to the console on the web, with the prefix `rrmobile`. Only the first 200 characters of what a backend said when it refused are written.
11. `allowedRedirects` is `AllowedRedirects.ANY`, `AllowedRedirects.SAME_HOST` or `AllowedRedirects.NONE`.

### Options in Kotlin

The options have the types of the [Android page](/platforms/android#options-in-kotlin): the same classes, properties and defaults, in the package `io.rrmobile.kmp`.

1. `ViewInfo` is what `maskInputFn`, `maskTextFn` and `transformImageUrlFn` receive. It has `kind`, `inputKind`, `isPassword` and `identifier`, and gives no access to the view.
2. A pattern or a selector is a `Regex` of Kotlin's. Each target runs it with its own engine: the JVM's on Android and the desktop, the browser's on the web, and Kotlin's own on iOS. On iOS a pattern is also handed to the iOS SDK for native content, as its text, and compiled there with `NSRegularExpression`. A pattern a target's engine does not take is reported to `errorHandler` and left out there.
3. `RecordOptions.emitExecutor` is Android's own option and is not in the common class. An Android app that needs it starts the Android SDK itself.
4. `inlineIconSize` holds for native content on Android and iOS, where the native SDKs record a [small one-color picture](/features/005-small-one-color-pictures) with its pixels. This SDK's reader records no pixels.
5. `appVersion` and `appBuild` are options of this SDK's own, for the [meta event](#meta-event) on the desktop and the web, where the system does not know them.

### Events as a Flow

```kotlin
RRMobile.recordAsFlow(options).collect { (event, isCheckout) -> queue.add(event) }
```

1. `recordAsFlow` is declared for each target as `record` is, with the `Application` first on Android. It returns a cold `Flow` of `RecordedEvent`: collecting it starts the recording, and cancelling the collector stops it.
2. The flow delivers the same events, in the same order, as `emit` would. It MUST NOT drop an event because the collector is slow.
3. Collecting the flow while a recording is active fails the flow with an error.
4. The SDK therefore depends on `kotlinx.coroutines`.

### Threads

1. On Android the threads are the Android SDK's ([Android](/platforms/android#threads)).
2. On iOS this SDK reads a Compose screen on the main thread, and masks and compares on one background thread of its own, before it hands anything over. The functions of `AttachOptions` are called on that thread. The rest is the iOS SDK's.
3. On the desktop the SDK reads on the thread that runs Compose and does everything else on one background thread of its own: masking, comparing, making events and calling `emit`.
4. The web has one thread. The SDK reads after a frame and does the rest in pieces between frames, so that no frame waits for a whole reading to be compared. What that costs is not measured ([To be decided](#to-be-decided)).
5. Events reach `emit` one at a time and in order, on every target.
6. `stop` and the common calls MAY be called from any thread.

### How the UI is observed

On Android and for native content on iOS, the native SDK observes ([Android](/platforms/android#how-the-ui-is-observed), [iOS](/platforms/ios#how-the-ui-is-observed)). The rules here are for this SDK's reader, on iOS, the desktop and the web.

1. Compose draws a frame only when something changed. The SDK reads the whole UI again after a frame was drawn, at most once per `sampling.mutation`. A screen that does not change draws no frame, is not read, and nothing is emitted for it.
2. Each reading is compared with the one before it, and the difference is emitted as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events. On iOS the difference is handed to the iOS SDK; a reading that changed nothing hands over nothing.
3. Scroll positions, input values and focus are found by the same reading. They are therefore never recorded more often than `sampling.mutation` allows, whatever `sampling.scroll` says.
4. `sampling.input` works as on [Android](/platforms/android#how-the-ui-is-observed), rules 4 and 5.
5. A [checkout](/api/recorder#checkout) made by `checkoutEveryNth` or `checkoutEveryNms` is written from the last reading and has the timestamp of the event that caused it.
6. A reading that fails is reported to `errorHandler` and tried again. After five failures in a row, or a failure that cannot go away, such as a Compose release the reader cannot read, the recording stops on the desktop and the web ([Recorder](/api/recorder#errors)). On iOS the guest leaves the recording, its screens become placeholders labelled `compose`, and the iOS SDK's recording goes on.

### How a screen is read

[Feature spec 013](/feature-specs/013-compose-multiplatform-screens) has the rules.

1. The reader walks Compose's own tree of laid-out nodes, in the order they are drawn, as the Android SDK does.
2. It reads through API that Compose offers on every target, with no reflection. Which API, and whether it gives all the format asks for, is [open question 11](/open-questions#kotlin-multiplatform).
3. A text, an input, a control and a scrolling view are found by what Compose says about a node for accessibility, as on Android.
4. What a node draws in code is recorded as a [drawing made in code](/features/003-drawings-made-in-code): the reader runs the drawing code into a canvas of its own that writes down each call and draws nothing.
5. Whether the app must put one composable of the SDK's around its content, so that the reader can reach the tree, is [open question 13](/open-questions#kotlin-multiplatform). On Android nothing is needed.

### Screen names

1. A Compose Multiplatform app has one activity, one view controller, one window or one canvas, so no name of the system's tells its screens apart. An app calls `RRMobile.setScreenName(name)` on every navigation, from shared code.
2. Until the app sets a name: on Android and iOS it is the native SDK's own name for the screen; on the desktop it is the title of the window; on the web it is the title of the document.
3. A change of name is a [screen change](/api/recorder#screens).
4. A name set before the first reading is the name the recording starts with.

### Window size

1. On Android and iOS the root wireframe and its size are the native SDK's.
2. On the desktop the root wireframe has the size of the content of the app's first window, in dp. Compose's own dialogs, popups and menus that are drawn inside that window are recorded where they are drawn.
3. Another window of the app, such as a second `Window` or a `DialogWindow`, is a window of the system's. How it is recorded is [open question 15](/open-questions#kotlin-multiplatform). Until it is answered such a window is not recorded.
4. A menu bar, a tray icon and a file dialog are drawn by the system and are not recorded.
5. On the web the root wireframe has the size of the canvas Compose draws on, in CSS pixels.
6. When the size changes, as when a window is resized, the SDK emits a [viewport resize](/format/events#viewport-resize) and then a checkout.

### Lifecycle and keyboard

1. On Android and iOS the lifecycle and the keyboard are the native SDK's.
2. On the desktop the app is in the background while its first window is minimized or hidden. A window that only lost the focus is still in front.
3. On the web the app is in the background while the document is hidden.
4. In the background the SDK does not read. A change made there is recorded after the app returns, in the checkout that follows the foreground event.
5. The [keyboard event](/format/events#plugin) is emitted on Android and iOS only.

### Touches and the mouse

1. On Android and iOS touches are the native SDK's. On iOS a touch that lands on a Compose screen is handed over by this SDK, with the wireframe under it, and the iOS SDK does not record it a second time.
2. On the desktop and the web the SDK sees every pointer event Compose receives, before any composable does, and changes none.
3. A finger has `pointerType` 2, a pen 1 and a mouse 0. `pointerId` is the lowest number that no pointer on the screen has.
4. A mouse is recorded while a button is down, as a touch is. Whether a mouse that moves with no button down is recorded, as rrweb records it, is [open question 14](/open-questions#kotlin-multiplatform).
5. The wheel of a mouse scrolls, and the scroll is found by the reading as any scroll is.
6. The wireframe under a pointer is looked up in the last reading of the UI.

### Markers

The [privacy](/api/privacy) markers are modifiers, with the names of the Android SDK's.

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

1. The modifiers are declared in common code. On Android each one is the Android SDK's modifier of the same name, and the Android SDK reads it.
2. A marker holds for the node it is on and everything inside it, on every target.
3. `rrIgnore()` on a text field or a control keeps everything recorded of it as it was until the next full snapshot ([Ignore](/api/privacy#ignore), rule 5).
4. A marker around a native view inside Compose holds for it as a whole: a blocked one is a placeholder labelled `blocked`, and a masked one is read masked by the native SDK ([Native content](#native-content)).

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against is the node's test tag, set with `Modifier.testTag`, as on Android.

### What is recorded of a node

The rules of the [Android page](/platforms/android) for Compose hold for this SDK's reader: [Inputs](/platforms/android#inputs), [Controls](/platforms/android#controls), [Images and placeholders](/platforms/android#images-and-placeholders), [Views that show nothing](/platforms/android#views-that-show-nothing), [Scrolling](/platforms/android#scrolling) and [Boxes of one view](/platforms/android#boxes-of-one-view). These differ:

1. Where a rule of that page says an Android view inside Compose is recorded as the view it is, [Native content](#native-content) holds here.
2. A picture comes from Compose's resources, not from Android's: a vector XML file and an SVG file are drawn from paths and recorded with [`vector`](/format/wireframes#drawings) where the reader can read the paths; a PNG, WebP or JPEG file is an image with no `vector`.
3. A text's `letterSpacing`, shadow and line height are read in points. The rules of the Android page that correct for how one Android version draws a text do not hold: Skia draws the text on every target here.
4. A scrollbar of the desktop is what its node draws, and is recorded as a drawing.

### What the reader does not give

These are left out where this SDK's reader reads, for now. The list grows or shrinks with the prototype.

- Everything the [Android page](/platforms/android#what-compose-does-not-give) lists for Compose.
- What the Android SDK reads through private fields, until the prototype shows another way: the size a text was fitted to, the letters a text was cut to, the graphics layer a layout modifier places its content in, and what a library's own drawing node draws inside a progress indicator ([Android](/platforms/android#boxes-of-one-view)).
- A small one-color picture's pixels. A picture with no paths to read and no address is an image with no `src`.

### Image URLs

```kotlin
AsyncImage(product.imageUrl, contentDescription = null, Modifier.rrImageUrl(product.imageUrl))
```

1. `Modifier.rrImageUrl(url)` is the image URL marker, in common code. It works with any image library.
2. A module that reads the address from an image library by itself, as the Android SDK's module for Coil does, is not part of v1 ([To be decided](#to-be-decided)).

### Sensitive data

A node that Compose marks with the `isSensitiveData` semantics property is masked as if it carried `rrMask()`, on every target. `rrUnmask()` on the same node wins.

### Native content

| Content                                                             | Android                     | iOS                                   | Desktop                         | Web                             |
| ------------------------------------------------------------------- | --------------------------- | ------------------------------------- | ------------------------------- | ------------------------------- |
| A native view inside a Compose screen                               | Recorded by the Android SDK | Recorded by the iOS SDK, in its place | A placeholder labelled `native` | A placeholder labelled `native` |
| A native screen in front of Compose: an activity, a view controller | Recorded by the Android SDK | Recorded by the iOS SDK               | Not recorded                    | Does not exist                  |
| A Compose view inside a native screen                               | Recorded by the Android SDK | Recorded by this SDK, once it joined  | Does not exist                  | Does not exist                  |
| A web view                                                          | [Web views](#web-views)     | [Web views](#web-views)               | Does not exist                  | A placeholder labelled `web`    |

1. On iOS a native view inside a Compose screen, shown with `UIKitView` or `UIKitViewController`, is a `view` at its box among this SDK's wireframes. This SDK tells the iOS SDK which native view it stands for, and the iOS SDK reads that view by its own rules and puts its wireframes inside.
2. On iOS Compose shows such a view through a hole in its own drawing: what Compose draws behind the view is not on the screen there. The `view` that stands for the native view therefore has, as its background, what is behind the Compose view, which the iOS SDK reads.
3. What Compose draws over a native view is recorded over it, by its place in the drawing order.
4. A SwiftUI view inside a Compose screen is a native view like any other: it arrives in a view controller.
5. The markers of the native SDKs hold inside native content. This SDK's markers around it hold for it as a whole ([Markers](#markers), rule 4).

### Web views

[Web views](/api/web-views) in Kotlin Multiplatform. [Feature spec 004](/feature-specs/004-web-views) has the rules.

```kotlin
// Android source set
RRMobile.recordWebView(webView, WebViewOptions(allowedOrigins = setOf("https://help.example.com")))

// iOS source set
RRMobile.recordWebView(wkWebView, WebViewOptions(allowedOrigins = setOf("https://help.example.com")))
```

1. `recordWebView` is declared for Android, where it takes a `WebView`, and for iOS, where it takes a `WKWebView`. An app shows a web view in a Compose screen from the code of that target, so it has the web view to hand over. `WebViewOptions` is a common type.
2. Each is the native SDK's `recordWebView`, with its rules ([Android](/platforms/android#web-views), [iOS](/platforms/ios#web-views)): it is called before the web view loads the page to record.
3. A web view that was not handed over is a placeholder labelled `web`.
4. The desktop has no web view in Compose Multiplatform. On the web a page inside an `<iframe>` is a placeholder labelled `web` in v1 ([To be decided](#to-be-decided)).

### Meta event

In the [meta event](/format/events#meta):

| Field             | Value                                                                                                                                                                                                                          |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `platform`        | `kmp` when a call of this SDK started the recording. `android` or `ios` when the app's native code started the native SDK itself                                                                                               |
| `toolkit`         | `compose` for a Compose screen. On a screen that also has native views, the native SDK's toolkit comes first, joined by `+`: `swiftui+compose`. On Android it is the Android SDK's own value                                   |
| `os`              | This SDK's own field: `android`, `ios`, `macos`, `windows`, `linux` or `web`                                                                                                                                                   |
| `appVersion`      | What the app gives in `RecordOptions.appVersion`. When it gives none: the app's version on Android and iOS, from the native SDK; on the desktop the version of a packaged app, where the JVM says it; otherwise the empty text |
| `appBuild`        | What the app gives in `RecordOptions.appBuild`. When it gives none: the app's build on Android and iOS, and the empty text elsewhere                                                                                           |
| `osVersion`       | On Android and iOS, from the native SDK. On the desktop the system's version as the JVM gives it. The empty text on the web                                                                                                    |
| `density`         | The density of the window                                                                                                                                                                                                      |
| `layoutDirection` | The layout direction of the root of the first Compose screen                                                                                                                                                                   |
| `fonts`           | See [Fonts](#fonts)                                                                                                                                                                                                            |
| `deviceModel`     | On Android and iOS, from the native SDK, with `includePii`. Left out on the desktop and the web                                                                                                                                |
| `locale`          | The app's first locale. Also without `includePii`                                                                                                                                                                              |

`href` is the [screen name](#screen-names).

### Fonts

1. A text's `fontFamily` is one of `sans-serif`, `serif`, `monospace` and `cursive`, as on Android. The name of any other font is not recorded.
2. On Android and iOS the meta event's [`fonts`](/format/events#fonts) is the native SDK's. On the desktop and the web the SDK cannot ask which font draws a family, and `fonts` is left out.

### Plugin context

The `context` a [record plugin](/api/plugins#observer) receives is the `Application` on Android. The other targets have nothing like it: the observer receives `null` there.

## Name and package

| Part     | Maven coordinates          | Kotlin package             | On Android it calls            | On iOS it calls    |
| -------- | -------------------------- | -------------------------- | ------------------------------ | ------------------ |
| Recorder | `io.rrmobile.kmp:recorder` | `io.rrmobile.kmp`          | `io.rrmobile.android:recorder` | `RRMobileRecorder` |
| Uploader | `io.rrmobile.kmp:uploader` | `io.rrmobile.kmp.uploader` | `io.rrmobile.android:uploader` | `RRMobileUploader` |

1. The artifacts are Kotlin Multiplatform libraries, published to Maven Central for the targets of [Scope](#scope). They share one version, and a release is tagged `kmp-v<version>`. Nothing is published yet.
2. On Android each artifact depends on the Android artifact of the table, at the version the release pins. An app adds no Android artifact itself.
3. On iOS the Kotlin library does not hold the iOS SDK. The app adds the rrmobile Swift package in Xcode, at the version the release names, and links it. The library is compiled against the Objective-C face of the iOS SDK ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)) and finds it when the app runs.
4. An app whose build uses Kotlin's own import of Swift packages MAY add the iOS SDK that way instead. It is experimental in Kotlin, and documented as a second way.
5. While the SDK is built in this repo, it uses the native SDKs from their sources: Gradle includes `sdks/android` as a build, and the example app's Xcode project adds the Swift package from the repo's root. The example app uses the SDK by local path.
6. The reader and the markers need Compose Multiplatform, and the calls do not. An app that shares only logic must not get Compose with them. Which artifact holds what is [open question 12](/open-questions#kotlin-multiplatform).

## To be decided

- How the reader reads Compose with no reflection, and what it cannot read ([open question 11](/open-questions#kotlin-multiplatform)). The prototype answers it.
- Which artifact gives an app with a native UI the calls without Compose ([open question 12](/open-questions#kotlin-multiplatform)).
- Whether an app puts a composable of the SDK's around its content, and whether a Compose screen on iOS then joins by itself, with no `attach` ([open question 13](/open-questions#kotlin-multiplatform)).
- A mouse that moves with no button down ([open question 14](/open-questions#kotlin-multiplatform)).
- More than one window on the desktop ([open question 15](/open-questions#kotlin-multiplatform)).
- The minimum Kotlin and Compose Multiplatform, and whether the SDK is also built for Kotlin/JS and for the iOS simulator of an Intel Mac ([open question 16](/open-questions#kotlin-multiplatform)).
- What one reading costs on the web, which has one thread, and what handing a reading's changes to the iOS SDK costs on a device. The first build measures both.
- Whether a Kotlin `eventProcessor` is called on iOS, where the events are made in Swift.
- A helper that names screens from Navigation Compose, as the React Native SDK names them from React Navigation.
- A module that reads an image's address from Coil by itself.
- A page inside an `<iframe>` on the web. A page of the app's own origin could be recorded with rrweb, as a web view's is.
- How the iOS SDK tells that a view is Compose's, to label a screen that has not joined.
