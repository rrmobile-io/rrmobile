---
title: Kotlin Multiplatform
description: Scope and rules for the Kotlin Multiplatform SDK, for apps on Android, iOS, the desktop and the web, which records through the Android SDK, the iOS SDK and rrweb where they exist, and does everything itself on the desktop.
status: draft
order: 5
---

# Kotlin Multiplatform

## Scope

|             |                                                                                                                                 |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------- |
| Code        | `sdks/kmp`                                                                                                                      |
| Language    | Kotlin, with a little Objective-C interop on iOS and JavaScript interop on the web                                              |
| Targets     | Android, iOS (arm64 devices and simulators), the desktop (JVM) and the web (Wasm)                                               |
| Apps        | An app whose UI is Compose Multiplatform, and an app that shares only logic under a native UI                                   |
| v1 toolkit  | Compose Multiplatform with Material 3                                                                                           |
| Who records | The Android SDK on Android, the iOS SDK on iOS, rrweb on the web, and this SDK on the desktop: [Who records](#who-records)      |
| Minimum OS  | Android 7 (API 24) and iOS 17, those of the native SDKs                                                                         |
| Versions    | Built with Kotlin 2.4.21 and Compose Multiplatform 1.13, the lowest an app can have: [Versions](#versions)                      |
| Example app | `apps/kmp`                                                                                                                      |
| Artifacts   | `io.rrmobile.kmp:record`, `io.rrmobile.kmp:upload` and `io.rrmobile.kmp:record-compose` ([Name and package](#name-and-package)) |

**All four targets are built: Android, iOS, the desktop and the web. On iOS the SDK starts and stops the iOS SDK, and the Compose screens join its recording.** This page is a draft, and the README in `sdks/kmp` lists what is built and what was checked. A prototype read Compose on iOS, the desktop and the web with one reader in common Kotlin. It needs declarations that Compose keeps internal, so a Compose release can break it. What the SDK does with a Compose it was not built with is under [Versions](#versions).

A Kotlin Multiplatform app shares Kotlin code between its targets. Some share the UI as well, with Compose Multiplatform; others share only logic and keep a native UI. The SDK serves both ([decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk)). Where a recorder exists already, it owns the recording: the Android SDK, the iOS SDK, and rrweb on the web. On the desktop there is none, and this SDK does everything in Kotlin.

## Who records

| Target  | Compose screens are read by                                     | Events are made by | Content Compose does not draw                                           |
| ------- | --------------------------------------------------------------- | ------------------ | ----------------------------------------------------------------------- |
| Android | The Android SDK: Compose Multiplatform is Jetpack Compose there | The Android SDK    | Recorded by the Android SDK: Views, other activities, web views         |
| iOS     | This SDK, as a guest of the iOS SDK                             | The iOS SDK        | Recorded by the iOS SDK: SwiftUI and UIKit screens and views, web views |
| Web     | This SDK, as a guest of rrweb                                   | rrweb              | Recorded by rrweb: the page around the canvas and the HTML over it      |
| Desktop | This SDK                                                        | This SDK           | A placeholder: a Swing component                                        |

On the web the SDK reads the canvas into wireframes, as everywhere, and the converter turns them into rrweb events in the browser, which go into rrweb's recording of the page ([Web](#web)).

[Compose Multiplatform screens](/features/013-compose-multiplatform-screens), [Kotlin Multiplatform on Android and iOS](/features/014-kotlin-multiplatform-on-android-and-ios) and [Compose Multiplatform on the web](/features/015-compose-multiplatform-on-the-web) are the pages for developers. Feature specs [013](/feature-specs/013-compose-multiplatform-screens), [014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios) and [015](/feature-specs/015-compose-multiplatform-on-the-web) have the rules.

## Rules

1. The SDK MUST NOT share code with any other SDK. On Android and iOS it depends on the published Android and iOS recorders and uploaders and calls them. On the web it depends on rrweb and on the published converter, and calls them. It copies nothing from any of them.
2. The SDK MUST NOT capture screenshots or bitmaps, on any target.
3. The public API SHOULD follow Kotlin conventions, and SHOULD read as the Android SDK's does wherever the two offer the same thing: the same names, the same types and the same defaults.
4. Common code of the SDK MUST NOT start a recording. `record` and `start` exist only in the code of a target ([Recording](#recording)).
5. Nothing MAY start by itself: the SDK registers nothing that runs when the app starts, on any target.
6. The Compose reader MUST be common code: one reader for iOS, the desktop and the web. It MUST NOT use the JVM's reflection, on the desktop either, so that a screen is recorded the same on all three.
7. For the same screen the reader MUST record the wireframes the Android SDK records for it ([principle 6](/principles)). Where it cannot, the difference is listed in [What the reader does not give](#what-the-reader-does-not-give).
8. A call of the API MUST NOT throw into the app and MUST NOT crash it ([principle 5](/principles)).

## Kotlin API

This is how the [SDK API](/api/) looks in Kotlin Multiplatform. It is a draft. The types are in the package `io.rrmobile.kmp`, and the uploader's in `io.rrmobile.kmp.upload`.

### Where a call is declared

| Call                                                                                                     | Declared in                                     |
| -------------------------------------------------------------------------------------------------------- | ----------------------------------------------- |
| `RRMobile.record`, `RRMobile.recordAsFlow`                                                               | Each target, with its own arguments             |
| `RRMobileUpload.start`                                                                                   | Each target, with its own arguments             |
| `RRMobile.recordWebView`                                                                                 | Android and iOS                                 |
| `RRMobile.attach`                                                                                        | iOS and the web                                 |
| `setScreenName`, `addCustomEvent`, `addAnnotation`, `takeFullSnapshot`                                   | Common code                                     |
| The uploader's `stop`, `getRecordingId`, `addMeta`, `addPageviewMeta`, `addCustomEvent`, `addAnnotation` | Common code                                     |
| `RecordOptions`, `UploadOptions`, `Event`, `Annotation` and the other types                              | Common code                                     |
| The markers                                                                                              | Common code of the artifact `record-compose`    |
| `RRScreenName`, `RRWebView`                                                                              | Common code of the artifact `record-compose`    |
| `RRScreenNames`, `recordScreenNames`                                                                     | Common code of the artifact `record-navigation` |
| `RRMobileCoil.install`                                                                                   | Common code of the artifact `record-coil`       |

1. A call that is declared for a target does not exist in common code: shared code that tries to start a recording does not compile.
2. The types are common, so an app MAY build its `RecordOptions` in shared code and hand them to the code of each target that starts the recording.
3. A common call does nothing while no recording is active, as the [recorder](/api/recorder#while-recording) says.
4. The artifacts `record` and `upload` do not need Compose. The reader and the markers are in the artifact `record-compose`, which an app with Compose screens adds as well ([Name and package](#name-and-package)).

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
3. `RecordOptions` is an immutable class with one property per [option](/api/options) other than `emit`. Every property has a default, an app sets the others in a block, and `copy { }` returns the options with some of them changed ([Options in Kotlin](#options-in-kotlin)).
4. `record` returns a `StopHandle`. Calling it stops the recording.
5. `record` MUST be called on the thread that runs the app's UI: the main thread on Android and iOS, the event dispatch thread of AWT on the desktop, and the one thread the web has. Called on another thread it reports an error to `errorHandler` and starts nothing.
6. An event is an `Event` with `type`, `data` and `timestamp`. `data` is a map of strings, numbers, booleans, lists and maps. `toJson()` returns the event as one JSON object. On the web `emit` receives an `RRWebEvent` instead, rrweb's own object ([Web](#web), rule 6).
7. An annotation is `Annotation.Caption(text)` or `Annotation.TimelineMarker(text)`. A caption's `text` may be left out.
8. On Android and iOS the events are the native SDK's. Each one reaches `emit` as the same map the native SDK made: on Android with no copy, and on iOS after one crossing from Swift to Kotlin for each event. An app that sends its recordings with the [uploader](#uploader) gives no `emit`, and no event crosses. On the web the events are rrweb's own ([Web](#web)).
9. On iOS a Kotlin function can be called from Swift: an app MAY write a function in its iOS source set that calls `record` or `start`, and call it from its `App` or its app delegate.

### Android

1. Every call is a call of the Android SDK's. `RecordOptions`, `UploadOptions` and the functions in them are handed over as they are: Kotlin calls Kotlin, and nothing is left out.
2. The Android SDK reads the screen, Compose and Views alike, by the rules of the [Android page](/platforms/android). This SDK's reader does not run on Android.
3. A marker of this SDK's is the Android SDK's modifier of the same name ([Markers](#markers)).
4. An app MAY start the Android SDK itself, with `io.rrmobile.android.RRMobile`. The common calls reach that recording too.
5. An event that reaches `emit` is this SDK's `Event`, with the `data` the Android SDK made.
6. A recording that this SDK starts on Android says `platform: kmp` and `os: android`, and takes `appVersion` and `appBuild` from the options when the app gives them ([Meta event](#meta-event)). This SDK tells the Android SDK so when it starts the recording, on the main thread. A recording that the app starts with the Android SDK itself says `android` ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)).

### iOS

```kotlin
// Start from Kotlin: the iOS SDK records and sends, and the Compose screens join.
RRMobileUpload.start(UploadOptions(serverUrl = url, publicApiKey = key))

// In an app that started the iOS SDK in Swift: join that recording.
val detach = RRMobile.attach(AttachOptions { maskTextFn = { text, _ -> "*".repeat(text.length) } })
```

1. The iOS SDK owns the recording: it makes every event, keeps the clock, calls `emit` and sends. This SDK is its guest. It reads the Compose screens, masks what it read, compares it with its last reading and hands the iOS SDK what changed.
2. `record` and `RRMobileUpload.start` in Kotlin start the iOS SDK's recorder or uploader with the same options, and join.
3. An app that started the iOS SDK in Swift joins from Kotlin with `RRMobile.attach()`, and nothing joins by itself: until then a Compose screen is the placeholder of rule 5. `attach` returns a `StopHandle` that leaves the recording. It MAY be called before the recording starts, and joins it when it does. A Compose screen joins when `RRMobileRoot` is around it: each Compose view of the app, a view controller that `ComposeUIViewController` makes, needs one of its own.
4. `AttachOptions` holds the options that are Kotlin code: `maskTextFn`, `maskInputFn`, `transformImageUrlFn`, `plugins` and `errorHandler`. Every other option is the recording's own, set in Swift, and holds for the Compose screens too. That differs from the web, where `attach` takes every option, since the canvas has no others.
5. A Compose screen that has not joined is a placeholder labelled `compose`, with nothing inside it, a native view included. The iOS SDK writes one warning to the log when it has recorded one for five seconds.
6. The functions given in Kotlin are called for what this SDK reads, a Compose screen, and never for native content. Functions given to the iOS SDK in Swift are called for native content, and never for a Compose screen. In a recording that Kotlin started, native content therefore has no function and follows the options that are data. That differs from Android, where the Android SDK calls the Kotlin functions for everything.
7. A plugin's `observer` runs in Kotlin, and what it reports is handed to the iOS SDK, which emits the plugin event. A Kotlin `eventProcessor` is called for every event of a recording that Kotlin started, native content included, on the iOS SDK's queue, where the event crosses to Kotlin and, when a processor changed it, back. For a recording that Swift started it is not called, and is reported to `errorHandler` once: that recording's plugins were set in Swift.
8. Where a section below says that the SDK emits an event, on iOS it hands over what the event would hold, and the iOS SDK emits it. The lifecycle, the keyboard, the size of the window, checkouts and the meta event are the iOS SDK's there, by the [iOS page](/platforms/ios).
9. The app adds the rrmobile Swift package itself, in Xcode. The Kotlin library does not hold the iOS SDK ([Name and package](#name-and-package)). It finds the iOS SDK when a call first needs it. In an app without the package, `record`, `RRMobileUpload.start` and `attach` report that to `errorHandler` and start nothing, every other call does nothing, and the app builds and runs.
10. iOS was built in two steps ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios), rules 50 to 54). The first started and stopped the iOS SDK from Kotlin, handed `emit` its events and had the common calls and `recordWebView`, which is all an app that shares only logic needs. The second added the Compose screens, as guests of the iOS SDK's recording.
11. The dialogs and popups of a Compose screen are recorded in front of everything else in the window, where Compose shows them. The scrim Compose draws behind a dialog is a `view` of the scrim's color under the dialog.

### Desktop

1. There is no native SDK. `record` reads the Compose screens of the app, makes the events and calls `emit`; `RRMobileUpload.start` also sends them.
2. Content that Compose does not draw is a placeholder ([Native content](#native-content)).
3. A mouse is recorded as rrweb records one, also while no button is down ([Touches and the mouse](#touches-and-the-mouse)).
4. The desktop's `record` and `start` take an optional argument, `DesktopOptions`, for what only the desktop has: `record` as its second argument, and `start` as its third, after the visitor store. `DesktopOptions { background = DesktopBackground.UNFOCUSED }` changes when the app counts as in the background ([Lifecycle and keyboard](#lifecycle-and-keyboard)).

### Web

```kotlin
// rrweb's browser client records the page and sends, and the Compose canvas joins.
RRMobileUpload.start(UploadOptions(serverUrl = url, publicApiKey = key))

// Or: rrweb records the page, and the app sends what emit receives.
val stop = RRMobile.record(options, WebOptions { blockClass = "private" }) { event, isCheckout -> send(event.toJson()) }

// Or, on a page whose JavaScript started rrweb with the SDK's plugin: join that recording.
val detach = RRMobile.attach(options)
```

[Feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web) has the rules.

1. On the web rrweb owns the recording. It records the page, makes every event and calls `emit`. This SDK is its guest: it reads the Compose canvas, which rrweb sees as one empty element, and adds what the canvas shows to rrweb's recording.
2. The SDK reads the canvas into wireframes, as on every target. The [converter](/format/rrweb-mapping) turns them into rrweb events in the browser. They enter rrweb's recording through a record plugin of rrweb's, `composePlugin()`, which is JavaScript in the converter's npm package, so that a replay shows them at the place of the canvas.
3. `record` in Kotlin starts rrweb with the plugin, and joins. `RRMobileUpload.start` starts rrweb's browser client with the plugin, and joins ([Uploader](#uploader), rule 17).
4. A page MAY start rrweb, or rrweb's browser client, in its own JavaScript instead, with `composePlugin()` among its `plugins`. Kotlin then joins with `RRMobile.attach(options)`, which returns a `StopHandle` that leaves the recording. `attach` MAY be called before rrweb starts. Until the canvas has joined, it is the empty element rrweb records.
5. A recording made on the web is an rrweb recording: its events are rrweb's, its meta event is rrweb's, and it needs no converter afterwards.
6. `emit` receives each event as an `RRWebEvent`: rrweb's own JavaScript object under a Kotlin type, not copied. `type` and `timestamp` are readable in Kotlin, `data` is the JavaScript object, and `toJson()` writes rrweb's JSON. `recordAsFlow` gives the same events.
7. The options given in Kotlin hold for the canvas. When Kotlin starts rrweb, the ones that mean the same in rrweb are handed to it for the page, and rrweb's own options for the HTML are a `WebOptions`, the second argument of `record` and of `start`: one property for each record option of rrweb's that is plain data and records no pixel. An option that is a function, and rrweb's own plugins, are given in JavaScript, by a page that starts rrweb itself.
8. rrweb records the mouse, the touches, the scrolling of the page and its size. This SDK records no pointer on the web.
9. `addCustomEvent`, `addAnnotation` and `setScreenName` add their events through the plugin. `takeFullSnapshot` is rrweb's call of the same name where `RRMobile.record` started rrweb. In a recording that the page or `RRMobileUpload.start` started it reports to `errorHandler` once, and a page calls rrweb's own.
10. The web target is for an app drawn by Compose Multiplatform on a canvas. A web app built with HTML is recorded with rrweb alone.
11. Compose keeps the texts of the screen and what a user types as invisible HTML beside the canvas. The plugin, and every way to start from Kotlin, makes rrweb block that HTML, so that the recording holds the screen only as the reader read and masked it.
12. Each Compose canvas of a page that has an `RRMobileRoot` on it joins, as a guest of its own, with node IDs of its own. Where a Compose release does not let the SDK tell which canvas a root composable draws on, the first Compose canvas of the page joins, and no other.
13. A Kotlin plugin's `observer` runs while an rrweb with the SDK's plugin records, in each way of starting, and what it reports is a plugin event of rrweb's under its name. A Kotlin `eventProcessor` is not called on the web, and is reported to `errorHandler` once: the events are rrweb's own objects, and a page gives rrweb an `eventProcessor` in JavaScript.
14. `WebOptions.eventProcessor` changes an event in Kotlin before `emit` receives it and before rrweb's browser client sends it: it takes an `RRWebEvent` and returns one, for rrweb's own events and the canvas's, with `record` and with `start`. When it throws, the error is reported and the event is recorded unchanged. A Kotlin plugin's `eventProcessor` is not called on the web ([feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web), rules 66 to 72).

### Shared logic under a native UI

```kotlin
// Shared code. The native apps started the recording with the Android SDK and the iOS SDK.
class CheckoutViewModel {
    fun open() {
        RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to cart.size))
        RRMobileUpload.addMeta(mapOf("plan" to plan.name))
    }
}
```

1. An app that shares only logic records with the Android SDK in its Android app and with the iOS SDK in its iOS app, as a native app does. Its screens are read by those SDKs.
2. Shared code cannot import the Android SDK or the iOS SDK. The common calls of this SDK reach the recording those made: shared code adds events, annotations and metadata, and MAY name screens.
3. Such an app adds `record`, and `upload` when it uses the uploader. It does not add `record-compose`, and gets no Compose with them.
4. Every common call is there, the same as in an app with Compose screens.
5. On the web the calls reach rrweb's recording of the page. On the desktop such an app has no screen this SDK can read, and a recording there holds no wireframes of a UI that is not Compose's.

### Uploader

The [uploader](/api/uploader) in Kotlin. It is its own artifact, `upload`, and brings the recorder with it. On the web it is rrweb's browser client (rule 17).

```kotlin
// Android
RRMobileUpload.start(application, uploaderOptions)

// iOS
RRMobileUpload.start(uploaderOptions)
// The desktop: where the visitor ID is kept is given too
RRMobileUpload.start(uploaderOptions, VisitorStore.preferences("my-app"))

// The web: rrweb's browser client
RRMobileUpload.start(uploaderOptions)

// Common code
RRMobileUpload.addMeta(mapOf("plan" to "pro"))
RRMobileUpload.addAnnotation(Annotation.TimelineMarker("Checkout started"))
val id = RRMobileUpload.getRecordingId()
RRMobileUpload.stop(resetRecordingId = false)
```

1. `UploadOptions` holds the uploader's own options. The record options are a `RecordOptions` in its `record` property, so `includePii` and `errorHandler` are set there.
2. The `emit` option has a third parameter, `sequenceId: Long?`, because an `Event` has no place for another field. It is `null` for a `recording-meta` event.
3. `setScreenName` and `takeFullSnapshot` stay calls of `RRMobile`.
4. On Android and iOS every call is a call of the native uploader's, and the [Android](/platforms/android#uploader) and [iOS](/platforms/ios#uploader) pages say how it sends, what it keeps and what its metadata holds. Rules 5 to 9 are for the uploader of the desktop, which is written in Kotlin.
5. It is written with Ktor's client, in common Kotlin where it can be, so that another target could use it later. Only the desktop uses it: on Android and iOS the calls stay the native uploaders'.
6. `domain` in the [recording's metadata](/api/uploader#recording-metadata) is what the app gives in `UploadOptions.domain`, and left out when it gives none: a desktop app has no application ID. On Android the option is not used: there `domain` is the application ID, from the Android SDK.
7. `visitor` is kept across starts, where the app says. The desktop's `start` takes a `VisitorStore` as its second argument: `VisitorStore.preferences(name)` keeps it in the user's preferences (`java.util.prefs`) under the node `rrmobile-uploader/<name>`, so that two apps of one user do not share it, and `VisitorStore.file(folder)` keeps it in a small file in a folder the app gives.
8. `screenWidth` and `screenHeight` are the size of the screen the app's window is on, in dp, and `devicePixelRatio` is the window's density.
9. A request that failed is written to standard error with the prefix `rrmobile`. Only the first 200 characters of what a backend said when it refused are written.
10. `allowedRedirects` is `AllowedRedirects.ANY`, `AllowedRedirects.SAME_HOST` or `AllowedRedirects.NONE`.
11. The desktop's `start` MUST be called on the event dispatch thread of AWT, like `record`. Called on another thread, it reports an error to `errorHandler` and starts nothing. Its third argument is the optional `DesktopOptions` ([Desktop](#desktop), rule 4). `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta` MAY be called from any thread.
12. The uploader of the desktop does its work on one thread of its own, never on the thread that runs the UI. The `emit` option and `errorHandler` are called on that thread. Its network threads are daemon threads, so an open WebSocket does not keep an app from ending.
13. Ktor's engine on the desktop is OkHttp. The client follows no redirect by itself and stores no cookie: the uploader follows a redirect of a request itself, by the [rules for redirects](/api/uploader#redirects-and-cookies).
14. The opening of the WebSocket follows no redirect on the desktop, whatever `allowedRedirects` says, as a browser follows none there. A backend that answers the opening with a redirect has no socket, and gets the events by POST.
15. `VisitorStore.file(folder)` keeps the visitor ID in the file `rrmobile-visitor`, which it makes readable for the user who runs the app and no one else. When the place a `VisitorStore` names cannot be read or written, the uploader reports the error to `errorHandler` and the metadata has no `visitor`. A packaged app needs the JDK's module `java.prefs` in its runtime for `VisitorStore.preferences`.
16. What the desktop's log holds of a failure never holds `publicApiKey`, also when an error quotes the WebSocket's address, and is one line.
17. On the web rrmobile has no uploader of its own. `start(options, web)` starts rrweb's browser client, `@rrweb/browser-client`, with the SDK's plugin: the client starts rrweb, sends, keeps the queue and the recording ID and numbers the events, by its own rules. `serverUrl`, `publicApiKey`, `meta` and `record.includePii` are handed to it. `sessionTimeout`, `maxQueueBytes`, `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes`, `maxSocketMessageBytes`, `compressRequests`, `allowedRedirects`, `domain` and `UploadOptions.emit` are not used there. `start(options, web, emit)` takes an `emit` for the web instead, the client's own: it receives each event the client sends as an `RRWebEvent`, with the number the client gave it. The common calls are the client's calls of the same names ([feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web)).
18. The [recording's metadata](/api/uploader#recording-metadata) says what the recording's events are, as `eventFormat`, on every target. The desktop's uploader sends `wireframe`, as the native uploaders do on Android and iOS. On the web the SDK adds `rrweb` to the metadata it hands rrweb's browser client, which sends none by itself. An entry of that name in `meta` does not replace it, and neither does one named `recordVersion`.

### Options in Kotlin

The options have the types of the [Android page](/platforms/android#options-in-kotlin): the same classes, properties and defaults, in the package `io.rrmobile.kmp`. They are written in a block by the same rules, as are `DesktopOptions`, `AttachOptions`, `WebOptions` and `WebSampling`.

1. `ViewInfo` is what `maskInputFn`, `maskTextFn` and `transformImageUrlFn` receive. It has `kind`, `inputKind`, `isPassword` and `identifier`, and gives no access to the view.
2. A pattern or a selector is a `Regex` of Kotlin's. Each target runs it with the engine Kotlin has there, and the engines differ a little. On iOS a pattern is also handed to the iOS SDK for native content, as its text, and compiled there with `NSRegularExpression`. On iOS a pattern that one of the two engines does not take cannot say what is safe to record: there it matches everything, so a mask pattern masks every text and a selector takes everything that has an identifier, and it is reported to `errorHandler` and written to the log.
3. `RecordOptions.emitExecutor` is Android's own option and is not in the common class. An Android app that needs it starts the Android SDK itself.
4. `inlineIconSize` and `maxInlineIconLength` hold for native content on Android and iOS, where the native SDKs record a [small one-color picture](/features/005-small-one-color-pictures) with its pixels. This SDK's reader records no pixels. `maxDrawingLength` holds for native content and, on every platform, for what this SDK's reader reads.
5. `appVersion` and `appBuild` are options of this SDK's own, for the [meta event](#meta-event). The desktop does not know them, and on Android and iOS an app MAY say another value than the system's.
6. On the web a selector, a keyword and a pattern hold for the canvas. rrweb's own selectors are CSS and name HTML elements. How a page gives them for its HTML is [to be decided](#to-be-decided).

`RecordOptions.from(settings, base)` and `UploadOptions.from(settings, base)` take a `String` or a `Map<String, Any?>`, in common code ([Options from data](/api/options#options-from-data)). `DesktopOptions` and `WebOptions` are not read from settings. `record` depends on `kotlinx-serialization-json`, which reads the text. The SDK turns down what that library lets through and JSON does not, such as a word without quotes, and text nested more than 100 levels deep, which could stop an app on iOS.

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
2. On iOS this SDK reads a Compose screen on the main thread, and masks it and compares it with its last reading there too, before it hands anything over. The functions of `AttachOptions` are called on the main thread. The rest is the iOS SDK's. Whether the comparing moves to a thread of its own waits for a measurement on a device ([To be decided](#to-be-decided)).
3. On the desktop the SDK reads on the thread that runs Compose and does everything else on one background thread of its own: masking, comparing, making events and calling `emit`.
4. The web has one thread. The SDK reads after a frame, and compares and converts in pieces between frames, so that no frame waits for a whole reading. What that costs is not measured ([To be decided](#to-be-decided)).
5. Events reach `emit` one at a time and in order, on every target.
6. `stop` and the common calls MAY be called from any thread.

### How the UI is observed

On Android and for native content on iOS, the native SDK observes ([Android](/platforms/android#how-the-ui-is-observed), [iOS](/platforms/ios#how-the-ui-is-observed)). The rules here are for this SDK's reader, on iOS, the desktop and the web.

1. Compose draws a frame only when something changed. The SDK reads the whole UI again after a frame was drawn, at most once per `sampling.mutation`. A screen that does not change draws no frame, is not read, and nothing is emitted for it.
2. Each reading is compared with the one before it, and the difference is emitted as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events. On iOS the difference is handed to the iOS SDK, and on the web it is converted and added to rrweb's recording. A reading that changed nothing adds nothing.
3. Scroll positions, input values and focus are found by the same reading. They are therefore never recorded more often than `sampling.mutation` allows, whatever `sampling.scroll` says. A scroll position is emitted at most once per `sampling.scroll`, and the last one is not lost. A text field that takes the focus is a focus and one that loses it a blur, both [touch interactions](/format/events#touch-interaction), unless `sampling` leaves them out.
4. `sampling.input` works as on [Android](/platforms/android#how-the-ui-is-observed), rules 4 and 5.
5. A [checkout](/api/recorder#checkout) made by `checkoutEveryNth` or `checkoutEveryNms` is written from the last reading and has the timestamp of the event that caused it.
6. A reading that fails is reported to `errorHandler` and tried again. After five failures in a row the recording stops on the desktop ([Recorder](/api/recorder#errors)). On iOS and the web the guest leaves the recording, and the host's recording goes on: a Compose screen is then a placeholder labelled `compose` on iOS, and the empty canvas on the web.
7. A Compose release whose internal declarations the reader cannot use is no such failure. The reader then records what Compose's public declarations give: the boxes and their styles, with no text. `errorHandler` is told once, and the recording gains one custom event with the tag `rrmobile-reader-limited`, so that someone who watches the replay can be told ([feature spec 013](/feature-specs/013-compose-multiplatform-screens)).
8. A window that is opening or being resized has a new size many times a second, and every new size is a full snapshot ([Window size](#window-size)). So a reading whose size differs from the reading before it is not emitted: the SDK reads again one `sampling.mutation` later, and emits once two readings in a row have the same size.

### How a screen is read

[Feature spec 013](/feature-specs/013-compose-multiplatform-screens) has the rules.

1. The reader walks Compose's own tree of laid-out nodes, in the order they are drawn, as the Android SDK does.
2. It reads with no reflection. Compose's public declarations give the nodes, their modifiers and what a modifier says about itself. The order nodes are drawn in, what a node says for accessibility, a gradient's colors, a graphics layer set in a block, a vector picture's paths, the keyboard a text field asks for and the size a text was laid out at are in declarations Compose keeps internal. The SDK's own build names Compose's modules as friend modules to use them, and an app adds nothing for it. A prototype read them so on the three targets.
3. A text, an input, a control and a scrolling view are found by what Compose says about a node for accessibility, as on Android.
4. What a node draws in code is recorded as a [drawing made in code](/features/003-drawings-made-in-code): the reader runs the drawing code into a canvas of its own that writes down each call and draws nothing.
5. The app puts one composable of the SDK's around its content, such as `RRMobileRoot { App() }`. It changes nothing on screen. The reader finds the tree through it, and through it the dialogs and popups opened under it, which Compose keeps as trees of their own. Compose's public declarations give no other way to either. On Android it does nothing: the Android SDK reads.
6. A recording that starts while no such composable is on screen starts all the same. It holds no screen, and `errorHandler` is told once. The screen joins as soon as the composable is there.

### Screen names

1. A Compose Multiplatform app has one activity, one view controller, one window or one canvas, so no name of the system's tells its screens apart. An app calls `RRMobile.setScreenName(name)` on every navigation, from shared code.
2. Until the app sets a name: on Android and iOS it is the native SDK's own name for the screen, and on the desktop it is the title of the window. On the web rrweb records the page's address itself.
3. A change of name is a [screen change](/api/recorder#screens).
4. A name set before the first reading is the name the recording starts with.
5. `RRScreenName(name)`, a composable of `record-compose`, names the screen from inside its content: when it enters the composition and each time `name` changes. When it leaves, the name stays as it is, as with the React Native SDK's `useScreenName`: a screen that is composed again when the one over it closes names itself again, and one that stayed composed under it does not. It works with any navigation library ([feature spec 013](/feature-specs/013-compose-multiplatform-screens), rules 47 to 50).
6. The optional artifact `record-navigation` names screens from Navigation Compose: `RRScreenNames(navController)` beside the `NavHost`, or `navController.recordScreenNames()`, which returns a handle to stop it. The name is the destination's route as the app declared it, such as `product/{id}`, never with the values of its arguments, and a `name` function MAY give another or keep the current one (rules 51 to 56 there).

```kotlin
// In a screen, with any navigation library
RRScreenName("Checkout")

// With Navigation Compose, once, beside the NavHost
RRScreenNames(navController)
```

### Window size

1. On Android and iOS the root wireframe and its size are the native SDK's. On the web the page and its size are rrweb's, and what the SDK reads has the size of the canvas, in CSS pixels.
2. On the desktop the root wireframe has the size of the content of the app's first window, in dp. Compose's own dialogs, popups and menus that are drawn inside that window are recorded where they are drawn.
3. A dialog that is a window of its own, such as a `DialogWindow`, is recorded when the first window opened it or owns it. It is placed in the root by where it stands on the screen, after the root's content, as the Android SDK places the other windows of an app ([Android](/platforms/android#window-size)). The part of it that stands outside the first window is recorded where it is, outside the root's box.
4. A second window that is no dialog of the first is not recorded in v1.
5. A menu bar, a tray icon and a file dialog are drawn by the system and are not recorded.
6. When the size of the first window changes, the SDK emits a [viewport resize](/format/events#viewport-resize) and then a checkout.

### Lifecycle and keyboard

1. On Android and iOS the lifecycle and the keyboard are the native SDK's.
2. On the desktop the app is in the background while its first window is minimized or hidden. A window that only lost the focus is still in front, and is still read. An app that wants losing the focus to count as well sets `DesktopOptions.background` to `DesktopBackground.UNFOCUSED`; the default is `DesktopBackground.HIDDEN`.
3. In the background the SDK does not read. A change made there is recorded after the app returns, in the checkout that follows the foreground event.
4. On the web the SDK does not read while the document is hidden. rrweb has no event for it, and none is added.
5. The [keyboard event](/format/events#plugin) is emitted on Android and iOS only.

### Touches and the mouse

1. On Android and iOS touches are the native SDK's. On iOS the iOS SDK records a touch on a Compose screen as any touch, and finds the wireframe under it among the wireframes this SDK handed over: a tap on a Compose button has the ID of the button's wireframe.
2. On the web rrweb records the mouse and the touches of the whole page, the canvas included. This SDK records none.
3. On the desktop the SDK sees every pointer event Compose receives, before any composable does, and changes none.
4. A finger has `pointerType` 2, a pen 1 and a mouse 0. `pointerId` is the lowest number that no pointer on the screen has.
5. A press and a release are [touch interactions](/format/events#touch-interaction), for a mouse too. The positions of a finger or a pen between them are [touch moves](/format/events#touch-move).
6. A mouse that moves is recorded as rrweb records it, with a button down or not: its positions are collected by `sampling.touchMove` and `sampling.touchMoveCallback` and emitted as a [mouse move](/format/events#mouse-move), which the format gains for this ([feature spec 013](/feature-specs/013-compose-multiplatform-screens)). A replay shows the cursor.
7. The wheel of a mouse scrolls, and the scroll is found by the reading as any scroll is.
8. The wireframe under a pointer is looked up in the last reading of the UI.
9. On the desktop every pointer reaches Compose as a mouse event of the window toolkit, a finger on a touch screen and a pen too. The SDK listens to those events where the toolkit hands them out, so `pointerType` is 0 on the desktop.
10. A press is the first button of the mouse that goes down, whichever it is, and a release is the last one that comes up. The wheel is no button.
11. A pointer is recorded only in a window that the recording shows. A press at a point where nothing is recorded is left out, and so is a mouse that moves there with no button down. A pointer that went down on the recorded screen is followed until it comes up, out of the window too, where the wireframe under it is the root.
12. Between two recorded positions the latest place of a pointer is kept, so that where it came to rest is recorded. A press and a release wait for nothing: the positions collected so far are emitted directly before them.
13. A pointer that is down when the app goes to the background is recorded as a touch cancel.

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

1. The modifiers are declared in common code, in the artifact `record-compose`. On Android each one is the Android SDK's modifier of the same name, and the Android SDK reads it.
2. A marker holds for the node it is on and everything inside it, on every target.
3. `rrIgnore()` on a text field or a control, a `RangeSlider` included, keeps everything recorded of it as it was until the next full snapshot ([Ignore](/api/privacy#ignore), rule 5).
4. A marker around a native view inside Compose holds for it as a whole: a blocked one is a placeholder labelled `blocked`, and a masked one is read masked by the native SDK ([Native content](#native-content)).

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against is the node's test tag, set with `Modifier.testTag`, as on Android.

### What is recorded of a node

A text field that shows one sign for every letter typed, as a field with `PasswordVisualTransformation` does, is a [password input](/api/privacy#password-inputs), also when it does not tell Compose that it is one. An expression of `maskTextPatterns` that fails on a text masks that text.

The rules of the [Android page](/platforms/android) for Compose hold for this SDK's reader: [Inputs](/platforms/android#inputs), [Controls](/platforms/android#controls), [Images and placeholders](/platforms/android#images-and-placeholders), [Views that show nothing](/platforms/android#views-that-show-nothing), [Scrolling](/platforms/android#scrolling) and [Boxes of one view](/platforms/android#boxes-of-one-view). These differ:

1. Where a rule of that page says an Android view inside Compose is recorded as the view it is, [Native content](#native-content) holds here.
2. A picture comes from Compose's resources, not from Android's: a vector XML file and an SVG file are drawn from paths and recorded with [`vector`](/format/wireframes#drawings) where the reader can read the paths; a PNG, WebP or JPEG file is an image with no `vector`.
3. A text's `letterSpacing`, shadow and line height are read in points. The rules of the Android page that correct for how one Android version draws a text do not hold: Skia draws the text on every target here.
4. A scrollbar of the desktop is what its node draws, and is recorded as a drawing.
5. [The keyboard of an input](/platforms/android#the-keyboard-of-an-input) is recorded on iOS only, as Compose asks iOS for it. `enterKey` is the action the app chose: `done`, `go`, `next`, `search` or `send`. Without one the return key is plain, also for a single line, and `enterKey` is left out. What the app sets in `PlatformImeOptions` comes first: its `returnKeyType` and its `keyboardType` are recorded by the table on the [iOS page](/platforms/ios#inputs). The kind of the input is still that of Compose's own keyboard type.

### What the reader does not give

These are left out where this SDK's reader reads, for now.

- Everything the [Android page](/platforms/android#what-compose-does-not-give) lists for Compose.
- The opacity, clip, shadow, turn and scale of the graphics layer a layout modifier places its content in, which the Android SDK reads through a private field ([Android](/platforms/android#boxes-of-one-view)). A layer that only moves its content, as Material's carousels do with their items, is read.
- Where a text that does not wrap was cut by its ellipsis. The layout Compose hands out for such a text is not the one on the screen, so the text is recorded in full and cut off at the edge of its box.
- The kind of an input, `email`, `number`, `tel` or `url`, in a Compose release whose text fields keep their keyboard another way than this SDK knows. The input is then a `text`, a `textarea` or a `search`.
- Drawing code that draws text, or that takes the platform's own canvas or a graphics layer. It cannot run in the reader's canvas, and what it draws is left out: a node that drew nothing else is a placeholder labelled `drawing`. A text composable is not drawing code: it is read from what the node says for accessibility.
- A small one-color picture's pixels. A picture with no paths to read and no address is an image with no `src`.

### Image URLs

```kotlin
AsyncImage(product.imageUrl, contentDescription = null, Modifier.rrImageUrl(product.imageUrl))
```

1. `Modifier.rrImageUrl(url)` is the image URL marker, in common code. It works with any image library.
2. The optional artifact `record-coil` reads the address of an image Coil 3 shows by itself, on iOS, the desktop and the web, once the app called `RRMobileCoil.install()`. The marker wins where both give an address, and on Android the marker gives it ([feature spec 013](/feature-specs/013-compose-multiplatform-screens), rules 57 to 65).
3. On Android it is the Android SDK's marker of the same name.
4. On the other targets the reader records a node with the marker as an image with that address, and calls `transformImageUrlFn` for it ([Privacy](/api/privacy#image-urls)). Only an address that starts with `http://` or `https://` counts. With any other address the node is read as if it had no marker.

### Sensitive data

A node that Compose marks with the `isSensitiveData` semantics property is masked as if it carried `rrMask()`, on every target. `rrUnmask()` on the same node wins.

### Native content

| Content                                                             | Android                     | iOS                                   | Desktop                         | Web                                  |
| ------------------------------------------------------------------- | --------------------------- | ------------------------------------- | ------------------------------- | ------------------------------------ |
| A native view inside a Compose screen                               | Recorded by the Android SDK | Recorded by the iOS SDK, in its place | A placeholder labelled `native` | An HTML element, recorded by rrweb   |
| A native screen in front of Compose: an activity, a view controller | Recorded by the Android SDK | Recorded by the iOS SDK               | Not recorded                    | The page, recorded by rrweb          |
| A Compose view inside a native screen                               | Recorded by the Android SDK | Recorded by this SDK, once it joined  | Does not exist                  | Recorded by this SDK, once it joined |
| A web view                                                          | [Web views](#web-views)     | [Web views](#web-views)               | Does not exist                  | A frame, recorded by rrweb           |

1. On iOS a native view inside a Compose screen, shown with `UIKitView` or `UIKitViewController`, is a `view` at its box among this SDK's wireframes. This SDK tells the iOS SDK which native view it stands for, and the iOS SDK reads that view by its own rules and puts its wireframes inside.
2. On iOS Compose shows such a view through a hole in its own drawing: what Compose draws behind the view is not on the screen there. The `view` that stands for the native view therefore has, as its background, the color behind the Compose view: the color of the Compose view itself, or of the nearest native view around it that has one.
3. What Compose draws over a native view is recorded over it, by its place in the drawing order.
4. A SwiftUI view inside a Compose screen is a native view like any other: it arrives in a view controller.
5. The markers of the native SDKs hold inside native content. This SDK's markers around it hold for it as a whole ([Markers](#markers), rule 4).
6. On the desktop a Swing component inside Compose, shown with `SwingPanel`, is a placeholder labelled `native` at its box.
7. On the web an HTML element laid over the canvas is part of the page, and rrweb records it by its own rules and options. This SDK's markers do not reach it: the page marks it as rrweb asks, with a class or a selector.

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
4. The desktop has no web view in Compose Multiplatform. On the web a page inside an `<iframe>` is rrweb's to record, by its rules for frames.
5. `recordWebView` returns a `WebViewHandle`, a common type, whose `stop()` ends the recording of that web view.
6. `RRWebView(options, modifier, enabled, onReady) { content }`, a composable of `record-compose` in common code, does the call for the app: it finds the first `WebView` or `WKWebView` among the native views Compose shows inside it and hands it to the native SDK, so a web view of a library that keeps the native view to itself is recorded too. `onReady` says when the first page may load, so that it is recorded from its start. On Android it knows the web view by its place, and leaves one alone that was there before it or that another `RRWebView` has, such as one on the screen below while a new screen opens. An app that puts two web views in one place at the same time calls `recordWebView` for each instead. On the desktop and the web it shows its content and does nothing else ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios), rules 57 to 69).

```kotlin
// Common code, around a web view composable of any library
RRWebView(WebViewOptions(allowedOrigins = setOf("https://help.example.com")), onReady = { state.load(helpUrl) }) {
    HelpWebView(state)
}
```

### Meta event

In the [meta event](/format/events#meta), on Android, iOS and the desktop. On the web the meta event is rrweb's own, with the page's address and size and none of these fields.

| Field             | Value                                                                                                                                                                                                                          |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `platform`        | `kmp` when a call of this SDK started the recording. `android` or `ios` when the app's native code started the native SDK itself.                                                                                              |
| `toolkit`         | `compose` for a Compose screen. On a screen that also has native views, the native SDK's toolkit comes first, joined by `+`: `swiftui+compose`. On Android it is the Android SDK's own value                                   |
| `os`              | This SDK's own field: `android`, `ios`, `macos`, `windows` or `linux`. Not written on Android yet                                                                                                                              |
| `appVersion`      | What the app gives in `RecordOptions.appVersion`. When it gives none: the app's version on Android and iOS, from the native SDK; on the desktop the version of a packaged app, where the JVM says it; otherwise the empty text |
| `appBuild`        | What the app gives in `RecordOptions.appBuild`. When it gives none: the app's build on Android and iOS, and the empty text elsewhere                                                                                           |
| `osVersion`       | On Android and iOS, from the native SDK. On the desktop the system's version as the JVM gives it                                                                                                                               |
| `density`         | The density of the window                                                                                                                                                                                                      |
| `layoutDirection` | The layout direction of the root of the first Compose screen                                                                                                                                                                   |
| `fonts`           | See [Fonts](#fonts)                                                                                                                                                                                                            |
| `deviceModel`     | On Android and iOS, from the native SDK, with `includePii`. Left out on the desktop                                                                                                                                            |
| `locale`          | The app's first locale. Also without `includePii`                                                                                                                                                                              |

`href` is the [screen name](#screen-names).

### Fonts

1. A text's `fontFamily` is one of `sans-serif`, `serif`, `monospace` and `cursive`, as on Android. The name of any other font is not recorded.
2. On Android and iOS the meta event's [`fonts`](/format/events#fonts) is the native SDK's. On the desktop the SDK cannot ask which font draws a family, and `fonts` is left out.

### Plugin context

The `context` a [record plugin](/api/plugins#observer) receives is the `Application` on Android. The other targets have nothing like it: the observer receives `null` there.

## Name and package

| Artifact                         | Holds                                                                       | Targets                       | Needs Compose |
| -------------------------------- | --------------------------------------------------------------------------- | ----------------------------- | ------------- |
| `io.rrmobile.kmp:record`         | `record` for each target, the common calls, the options and the other types | Android, iOS, desktop and web | No            |
| `io.rrmobile.kmp:upload`         | The uploader. Brings `record`                                               | Android, iOS, desktop and web | No            |
| `io.rrmobile.kmp:record-compose` | The Compose reader and the markers. Brings `record`                         | Android, iOS, desktop and web | Yes           |

| On      | `record` calls                                         | `upload` calls               | `record-compose` calls               |
| ------- | ------------------------------------------------------ | ---------------------------- | ------------------------------------ |
| Android | `io.rrmobile.android:record`                           | `io.rrmobile.android:upload` | `io.rrmobile.android:record-compose` |
| iOS     | `RRMobileRecord`                                       | `RRMobileUpload`             | The guest entry of `RRMobileRecord`  |
| Web     | `@rrweb/record` and the converter, `@rrmobile/convert` | `@rrweb/browser-client`      | Nothing                              |
| Desktop | Nothing                                                | Nothing                      | Nothing                              |

The Kotlin packages are `io.rrmobile.kmp`, `io.rrmobile.kmp.upload` and `io.rrmobile.kmp.compose`. [Packages](/architecture/packages) draws these artifacts among every package of rrmobile, with what each depends on.

Two more artifacts are optional: `io.rrmobile.kmp:record-navigation`, which names screens from Navigation Compose and brings `record` and Navigation Compose, and `io.rrmobile.kmp:record-coil`, which reads image addresses from Coil 3 and brings `record-compose` and Coil's `coil-compose-core`. Both are built for the four targets. Their packages are `io.rrmobile.kmp.navigation` and `io.rrmobile.kmp.coil`. `record`, `upload` and `record-compose` depend on neither library.

1. The artifacts are Kotlin Multiplatform libraries, published to Maven Central. They share one version, and a release is tagged `kmp-v<version>`. A workflow uploads the artifacts to Maven Central from the tag, once the Android SDK and the converter they depend on are released, and the project owner publishes the upload by hand.
2. An app with Compose screens adds `record-compose`, and `upload` when it uses the uploader. An app that shares only logic adds `record`, and `upload` when it uses it, and gets no Compose.
3. On Android each artifact depends on the Android artifact of the table, at the version the release pins. An app adds no Android artifact itself. `io.rrmobile.android:record-compose` is the Android SDK's reader of Compose, with its markers ([Android](/platforms/android#the-recorder-and-the-toolkits)): an app with Compose screens gets it with `record-compose`, and an app that shares only logic, which adds `record` alone, gets no Compose.
4. On iOS the Kotlin library does not hold the iOS SDK. The app adds the rrmobile Swift package in Xcode, at the version the release names, and links it. The library is compiled against the Objective-C face of the iOS SDK ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)) and finds it when the app runs.
5. An app whose build uses Kotlin's own import of Swift packages MAY add the iOS SDK that way instead. It is experimental in Kotlin, and documented as a second way.
6. On the web `record` depends on rrweb's recorder, the npm package `@rrweb/record`, and on the converter's package, and `upload` on `@rrweb/browser-client`. Each is named as a range of versions, the lowest one the release was tested with, and not as one exact version: the app's own lock file, which Kotlin's Gradle plugin writes, holds the exact versions.
7. The web target is the one place where an SDK imports the converter. The converter imports no SDK.
8. While the SDK is built in this repo, it uses the native SDKs and the converter from their sources: Gradle includes `sdks/android` as a build, the example app's Xcode project adds the Swift package from the repo's root, and the web build takes the converter from `sdks/convert`, packed as it would be published. The example app uses the SDK by local path.
9. `io.rrmobile.kmp:bom` is a BOM: it names the five artifacts in its own version, and the Android SDK's three in the version the release pins. It holds no code and is released with the artifacts, first with 0.3.0. An app MAY use it to write the version once.
10. The reader in `record-compose` learns of a recording that `record` started through the composable around the app's content ([How a screen is read](#how-a-screen-is-read), rule 5). Nothing registers itself when the app starts.

## Versions

1. The SDK is built with Kotlin 2.4.21. On iOS and the web an app MUST have that Kotlin or a newer one: Kotlin cannot use a library there that was built with a newer Kotlin than the app's own. Kotlin 2.5.0 is tested too.
2. The SDK is built with Compose Multiplatform 1.13.0. Gradle raises an older one in an app to that.
3. An app MAY have a newer Compose than the SDK was built with. Where the reader finds every declaration it needs, it reads as before: 1.14.0-alpha01 was tested on iOS, the desktop and the web. Where one is gone, the app keeps running, and the recording has the boxes and their styles with no text, one report to `errorHandler` and one custom event with the tag `rrmobile-reader-limited` ([When it cannot read](/feature-specs/013-compose-multiplatform-screens)).
4. `record-coil` is built with Coil 3.6.0, because Coil 3.7.0 needs Kotlin 2.5.0. An app MAY have 3.7.0.
5. Kotlin/JS and the iOS simulator of an Intel Mac are not in v1.

## To be decided

- What one reading costs on a real device, on any target; what a reading and its conversion cost on the web, which has one thread; and what handing a reading's changes to the iOS SDK costs. None is measured yet. Version 0.2.0 was released without these numbers, and its changelog says so.
