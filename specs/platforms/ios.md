---
title: iOS
description: Scope and rules for the iOS SDK. Records SwiftUI and UIKit in v1, and reads SwiftUI from the list of what it last drew.
status: accepted
internal: true
order: 2
---

# iOS

## Scope

|                     |                                                                        |
| ------------------- | ---------------------------------------------------------------------- |
| Code                | `sdks/ios`                                                             |
| Language            | Swift                                                                  |
| Minimum iOS version | iOS 17                                                                 |
| iOS releases tested | 17.5, 18.5 and 26.5, on the simulator, with a prototype of the reading |
| v1 toolkits         | SwiftUI and UIKit                                                      |
| Build order         | After Android; exact position not decided                              |

The iOS SDK records SwiftUI and UIKit in one SDK. Most rules below are for SwiftUI, and for the UIKit views that SwiftUI itself puts on the screen. [UIKit screens](#uikit-screens) gives the rules for an app's own UIKit views, and a screen may mix the two.

This page is what the SDK is built to. Reading a screen into a full snapshot, recording what happens after it (UI changes, touches, scrolling, typing, the keyboard), the lifecycle events, the markers and identifiers for SwiftUI and UIKit views, the image URL marker, the rules for UIKit screens, record plugins, the events as an async sequence, blur, and the uploader are built; the rest is not built yet. The parts that no prototype has shown say so.

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps of the screen or of a view. The one picture it records with its pixels is a small one-color picture ([Images](#images)).
3. The public API SHOULD follow Swift conventions: `async`/`await` for async work.
4. `Package.swift` MUST live at the repo root and point into `sdks/ios`. Plain version tags such as `1.2.0` are iOS releases.

## How a screen is read

SwiftUI has no public tree of views. The SDK reads two things.

1. **The tree of UIKit views** in each of the app's windows. It is public. Every app has one: SwiftUI builds its bars, lists, scrolling views, text fields and most of its controls from UIKit views.
2. **SwiftUI's display list**: the list each SwiftUI hosting view keeps of what it last drew. It holds every text, shape, color and picture in draw order, each with its box, and the effects around them: clip, opacity, rotation, scale, shadow and blur.
3. SwiftUI does not hand its display list out. The SDK reads it with Swift's reflection (`Mirror`), by the names of stored properties. It calls no private function and no private selector. One kind of item, a drawing, it also asks for its `debugDescription`, which every object has ([Text](#text), rule 10).
4. Each hosting view has a display list of its own: the root of a window, each level of a `NavigationStack`, a sheet, each row of a `List`, each item of a toolbar. The SDK walks the UIKit views. Where it meets a hosting view it reads that view's display list, and where the display list holds a UIKit view it carries on with that view. A hosting view is known by its class: SwiftUI's hosting view, or a class that comes from it. From iOS 26 UIKit draws some controls of its own with SwiftUI, such as the stepper, in a hosting view of UIKit's. It is read the same way. It is part of one control: where its display list is not found, the control is missing from the recording, and the recording goes on.
5. The display list holds decoded pictures. The SDK reads a picture's size and tint. It reads the pixels of a small one-color picture only ([Images](#images)), and MUST NOT read those of any other.
6. The SDK MUST check that a display list has the form it expects before it reads it, and MUST NOT crash when it does not. A release of iOS whose display list the SDK cannot read stops the recording ([Recorder](/api/recorder#errors)).
7. The names the SDK reads by are kept in one place in its code, for each iOS release they were tested on. They differ between releases: a hosting view of iOS 17 holds its renderer itself, and a hosting view of iOS 18 or iOS 26 holds it in an object of UIKit's, at a different place in each.
8. The SDK does not read the accessibility tree. iOS builds it only while an assistive technology or a UI test is running, and turning it on from inside an app needs a private function.
9. A lazy stack or grid keeps an item that scrolled away so that it can use it again. Such an item stays in the display list, at a place where it is not, and is not drawn. The SDK MUST leave it out. On iOS 26.5 it is marked by a bit of the item's properties, the same set of bits that holds `privacySensitive()`.
10. The SDK reads those bits whatever their width. iOS 17 and 18 keep them in 8 bits, and iOS 26 in 32.

A prototype read the example app this way on iOS 26.5, and a test screen on iOS 17.5, 18.5 and 26.5. It found every text with its font and color, every shape, and the UIKit views among them, and the three releases gave the same list for the same screen. A screen of 82 items was read in 1.5 to 2 ms on a simulator.

The SDK reads the example app's screens this way, and was run in it on the simulators of the same three releases. Its full snapshots were replayed and compared with the screen by eye: the text, input, selection and picture sections of the catalog, and the shop's home screen.

## Swift API

This is how the [SDK API](/api/) looks in Swift. Every name is a working name until the package name is decided.

### Recording

```swift
let options = RecordOptions(
    checkoutEveryNms: 5 * 60_000,
    sampling: Sampling(scroll: 150, input: .last),
    maskTextSelector: ["account_number", .regex(paymentPattern)],
    errorHandler: { error in logger.warning("\(error)") }
)

let stop = RRMobile.record(options) { event, isCheckout in
    queue.add(event)
}

RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", payload: ["cartSize": 3])
RRMobile.addAnnotation(.timelineMarker("Checkout started"))
RRMobile.takeFullSnapshot()

stop()
```

1. `record` takes no argument that stands for the app. It finds the app's windows itself.
2. `emit` is the last argument of `record`, so it can be written as a trailing closure. It is not a property of `RecordOptions`. Leaving it out does not compile.
3. `RecordOptions` is a struct with one property per [option](/api/options) other than `emit`. Every property has a default. It is a value, so a copy can be changed without touching the original. Its initializer takes every option as a labelled argument, each with its default, so an app names only the ones it sets. `Sampling` has the same kind of initializer.
4. `record` returns a `StopHandle`. Calling it stops the recording.
5. `record` is bound to the main actor, so calling it from another thread does not compile. Code that gets past the compiler and calls it on another thread reports an error to `errorHandler` and starts nothing.
6. `stop`, `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` MAY be called from any thread. `stop` can therefore be called from inside `emit`.
7. An event is an `Event` value with `type`, `data` and `timestamp`. `data` is a `JSONValue`: a string, a number, a boolean, a list, a map or null. `json()` returns the event as one JSON object, and `Event` is `Encodable`.
8. An annotation is `.caption(text)` or `.timelineMarker(text)`. A caption's `text` may be `nil`.
9. `Event`, `RecordOptions` and every other value the API hands out or takes is `Sendable`. Every function an option takes is `@Sendable`.

### Uploader

The [uploader](/api/uploader) in Swift. It is its own library product, and brings the recorder with it.

```swift
RRMobileUpload.start(
    UploadOptions(
        serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey: "public_key_...",
        meta: ["environment": "production"],
        record: RecordOptions(includePii: true)
    )
)

RRMobileUpload.addMeta(["plan": "pro"])
RRMobileUpload.addAnnotation(.timelineMarker("Checkout started"))
let id = RRMobileUpload.getRecordingId()

RRMobileUpload.stop(resetRecordingId: false)
```

1. `start` is bound to the main actor, like `record`.
2. `UploadOptions` holds the uploader's own options. The record options are a `RecordOptions` in its `record` property, so `includePii` and `errorHandler` are set there.
3. The `emit` option has a third parameter, `sequenceId: Int64?`, because an `Event` has no place for another field. It is `nil` for a `recording-meta` event.
4. `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta` MAY be called from any thread.
5. `setScreenName` and `takeFullSnapshot` stay calls of `RRMobile`.
6. The uploader uses `URLSession` for its WebSocket and its requests. Neither the recorder nor the uploader depends on a library that is not Apple's.
7. Whether plain `http` is allowed is the app's own setting, in its `Info.plist`.
8. `domain` in the [recording's metadata](/api/uploader#recording-metadata) is the bundle ID. `visitor` is kept in the app's user defaults under the name `rrmobile-uploader.visitor`. `screenWidth` and `screenHeight` are the screen's size in points, and `devicePixelRatio` is its scale.
9. A request that failed is written to the unified log with the subsystem `rrmobile`.
10. `allowedRedirects` is `.any`, `.sameHost` or `.none`, of the type `AllowedRedirects`.
11. The uploader runs its timers on one queue of its own and its network work on `URLSession`'s. On the main thread it does only what `start` does, and it asks iOS for background time there.
12. When the app goes to the background the uploader asks iOS for background time, sends what the queue holds, and gives the time back when the queue is empty, when a request fails or when iOS takes it away. What is not sent by then waits in the queue until the app returns. It is lost if iOS ends the process first ([Uploader](/api/uploader#what-can-be-lost)).
13. An app adds the product `RRMobileUpload`, and the recorder comes with it. It imports `RRMobileUpload` for the uploader's calls, and `RRMobileRecord` for the recorder's own: `RecordOptions`, `Annotation`, `setScreenName` and `takeFullSnapshot`.
14. `meta`, `addMeta` and `addPageviewMeta` take `[String: MetaValue]`. A `MetaValue` is a string, a number or a boolean, and can be written as a literal. A number that is not finite is a wrong option.
15. What the uploader reports to `errorHandler` is an `RRMobileUploadError`: `.notOnMainThread`, `.invalidOption` or `.queueFull`. Without an `errorHandler` it is written to the unified log.
16. The personal details of the [recording's metadata](/api/uploader#recording-metadata) are read once, in `start`.
17. The uploader has a privacy manifest of its own. It says that the uploader keeps the visitor ID in user defaults, and that it tracks no one.

### Options in Swift

Where an [option](/api/options) has a type that Swift writes differently:

| Option                                                | In Swift                                                                                                  |
| ----------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| A number of milliseconds                              | `Int`                                                                                                     |
| `maskInputOptions`                                    | `[InputKind: Bool]`. `InputKind` has one case for each [input kind](/api/options#input-kinds)             |
| `maskInputFn`, `maskTextFn`                           | `(String, ViewInfo) -> String`                                                                            |
| `transformImageUrlFn`                                 | `(String, ViewInfo) -> String?`. `nil` records a placeholder                                              |
| `blockSelector`, `ignoreSelector`, `maskTextSelector` | `[IdentifierMatcher]`. A matcher is written as a string, or as `.regex(_:)` with an `NSRegularExpression` |
| `maskTextKeywords`                                    | `[String]`                                                                                                |
| `maskTextPatterns`                                    | `[NSRegularExpression]`                                                                                   |
| `sampling`                                            | A `Sampling` struct with one property for each key                                                        |
| `sampling.touchMove`                                  | `Int?`. `nil` records no touch movement, where the option table says `false`                              |
| `sampling.touchInteraction`                           | Two properties: `touchInteraction: Bool`, and `touchInteractions: [TouchInteraction: Bool]` for the map   |
| `sampling.input`                                      | `.all` or `.last`, of the type `InputSampling`                                                            |
| `plugins`                                             | `[RecordPlugin]`. A plugin is made with `RecordPlugin(name:options:observer:eventProcessor:)`             |
| `errorHandler`                                        | `(any Error) -> Void`                                                                                     |

`ViewInfo` is what the three functions receive where rrweb passes the DOM element ([Privacy](/api/privacy)). It has `kind` (input, text or image), `inputKind`, `isPassword` and `identifier`. It gives no access to the view.

`RecordOptions.from(settings, base:)` and `UploadOptions.from(settings, base:)` take a `String` or a `[String: Any]` ([Options from data](/api/options#options-from-data)).

### Record plugins

A [record plugin](/api/plugins) in Swift.

```swift
let taps = RecordPlugin(
    name: "example/taps@1",
    observer: { callback, application, options in
        let counter = TapCounter { count in callback(["count": .number(Double(count))]) }
        return { counter.stop() }
    },
    eventProcessor: { event in event }
)

let options = RecordOptions(plugins: [taps])
```

1. `observer` is `(callback, context, options) throws -> stop`. `callback` takes the payload as a `JSONValue`, `context` is the `UIApplication` ([Plugin context](#plugin-context)), and `options` is the plugin's `options`, an `Any?`, as it was given. `stop` is a function with no argument.
2. `eventProcessor` is `(Event) throws -> Event`. An `Event` has `type`, `data` and `timestamp` and no place for another field, so a processor adds what it adds inside `data`.
3. Both MAY throw. What they throw is reported to `errorHandler` as it is ([Plugins](/api/plugins#errors)).
4. A plugin with a reserved name is reported as `RRMobileError.reservedPluginName`.
5. `callback` does nothing once the recording has stopped.

### Events as an async sequence

The SDK also offers the events as an async sequence, next to the callback.

```swift
for await recorded in RRMobile.recordedEvents(options) {
    queue.add(recorded.event)
}
```

`recordedEvents` returns a `RecordedEvents`, an `AsyncSequence`. Each element is a `RecordedEvent`, which holds the `event` and `isCheckout`.

1. Asking the sequence for its first element starts the recording. Leaving the loop, or cancelling the task it runs in, stops it.
2. The sequence delivers the same events, in the same order, as `emit` would. It MUST NOT drop an event because the loop is slow.
3. The rule of one recording per process holds. A sequence that is started while a recording is active reports an error to `errorHandler` and ends at once.
4. Events the loop has not taken yet wait in memory, with no limit. A loop that never catches up uses more and more memory.
5. When the recording stops by itself ([Recorder](/api/recorder#errors)), the sequence gives the events that still wait and then ends.

### A guest

The entry another recorder uses to put its own UI into a recording of this SDK's. The Flutter SDK uses it from Swift, and the [Kotlin Multiplatform SDK](/platforms/kmp) through the [face for Objective-C](#for-the-kotlin-multiplatform-sdk).

1. The entry is behind `@_spi(Guest)` in the module `RRMobileRecord`. It is not part of the public API: an app that imports the module does not see it, and it MAY change in any release.
2. `GuestHost.join(_:traits:)` returns a `Guest`. A guest joins on the main thread, with or without a recording, and stays joined across recordings until `leave()`.
3. `Guest.idBase` is the first of the IDs the guest may give: 1,000,000,000 for the first guest of a process, 2,000,000,000 for the second, and so on. A guest that joins again gets a new one. The guests of one recorder may all give their IDs in the range of the first of them, when that recorder gives each ID once across them: the Kotlin Multiplatform SDK does, for the Compose views of one app.
4. `Guest.setView(_:)` names the view the guest draws into. The SDK records that view as a `view` wireframe at its box, does not read inside it, and puts the guest's subtree under it.
5. `Guest.tree(_:toolkit:)` hands over the guest's whole subtree, as one wireframe of the [wireframe format](/format/wireframes), already masked, placed in the guest's view in points. `Guest.change(_:)` hands over the `data` of one [UI change](/format/events#ui-change), [scroll](/format/events#scroll), [input](/format/events#input) or [touch](/format/events#touch). The SDK emits it with its own clock, and moves a touch by the place of the guest's view in the window. `Guest.plugin(_:payload:)` hands over a [plugin event](/format/events#plugin).
6. The SDK keeps a copy of the guest's subtree and changes it with each change, so a full snapshot holds the subtree without asking the guest. A change that does not fit the copy empties it, and the SDK asks for the whole subtree with `GuestListener.treeWanted()`.
7. `GuestListener.recordingChanged(_:)` is called on the main thread when a recording starts, with its options that are data, and with `nil` when it stops. `Guest.recording` holds the same. The guest hands over its whole subtree each time a recording starts. A regular expression among the options is handed over as its pattern, with the letters of what it was made with, so that a guest matches as this SDK does: `i` ignores case, `m` matches `^` and `$` at each line, and `s` lets `.` match the end of a line. A selector that is a pattern has them as `flags`, and `maskTextPatternFlags` has them for each pattern of `maskTextPatterns`.
8. A reading waits for the subtree of a guest that has joined, whose view is on the screen and that has handed over none yet in this recording, for at most 300 ms for each guest and recording. That holds for the first reading of a recording and for a guest that joins one that already runs.
9. A touch that starts on a guest's view is the guest's to hand over. The SDK does not record it itself, unless the guest leaves its touches to the SDK (rule 22).
10. `GuestHost.starting(platform:appVersion:appBuild:_:)` runs the closure that starts the recording. The meta event of a recording started inside it has that `platform`, `os: ios`, and the app's version and build as given.
11. The meta event's `toolkit` names the SDK's own toolkit and then each guest's, joined by `+`. A screen whose only view of the app's is a guest's view has the guest's toolkit alone.
12. A view of the class `FlutterView` that no guest named is a placeholder labelled `flutter`, and a view of Compose Multiplatform's class `CMPContainerView`, or of a class made from it, one labelled `compose`. Nothing inside such a view is read, a native view included. The SDK writes one warning to the log for each of the two toolkits, once such a view has been recorded for five seconds with no guest joined.
13. What a guest hands over while no recording runs, or after it left, is dropped.
14. A block on a guest's view, or around it, holds as for any view. A mask or an ignore of this SDK's does not reach what a guest reads. A guest's view that stands under a mask, by a marker, a selector or a sensitive view, or that carries an ignore, is a placeholder with the guest's label (rule 21): nothing the guest hands over is emitted for it, and the SDK writes one warning to the log for each label.
15. `Guest.setNativeViews(_:)` names, on the main thread, the native views inside what the guest shows, all of them: the list replaces the one before, and holds until the guest leaves. Each `GuestNativeView` has the `id` of the guest's wireframe that stands for the view, the view, and what the guest's own markers around it say: `mask` (true to mask, false to unmask, nil for neither) and `ignore`.
16. In each reading that records the guest's view, the SDK reads every named view that is in a window by the rules of any view, starting from that `mask`, and with every input inside it ignored when `ignore` is true. It puts what it read under the guest's wireframe with that `id`, at the start of it, for as long as its copy of the guest's subtree holds that wireframe: a native view goes with a wireframe the guest takes out, and is added again with a wireframe the guest adds again. A named view with no such wireframe is not recorded.
17. What changes inside a named view is emitted as the SDK's own [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input), after the changes of the reading itself. A full snapshot holds each named view as it was read last.
18. A `GuestNativeView` with `web` options is a web view to record. The SDK does not read it. It records the pages of the first `WKWebView` in it, the view itself or one inside it, by the rules of [Web views](#web-views), and each [web page event](/format/events#web-pages) carries the guest's `id`, whose wireframe the guest hands over as a [`web`](/format/wireframes#web). A `WKWebView` that is not found two seconds after the view was named is reported to `errorHandler` once. The pages are no longer recorded when the view is no longer named, when it is named with other options, when the guest leaves, and while the guest's view is hidden by rule 14. When the guest names such a view again with the same options, its page is recorded again from what it shows then, with no load in between.
19. `Guest.prepareWebView(in:options:)` has the pages of the first `WKWebView` in a view recorded before the guest names that view, with or without a recording: a page that starts to load after the call is recorded from its start. It returns false when the view holds no web view yet. Until the guest names the view with the same `web` options, what the page sends waits, since no wireframe is known for it; it is then emitted with the guest's `id`. A prepared web view the guest has not named two seconds after a reading held the guest's subtree is not recorded, as one in a blocked view is not. `Guest.forgetWebView(in:)` stops recording a prepared web view the guest has not named, and so does the guest's leaving.
20. `GuestTraits`, given when a guest joins, says what the guest's toolkit asks of the SDK. It has `label` and `hostRecordsTouches`. With none given, the traits are Flutter's: the label `flutter`, and touches the guest hands over itself.
21. `label` is the toolkit's name: `flutter` or `compose`. It labels the placeholder of rule 14, and its warning says how that toolkit's markers are used instead.
22. With `hostRecordsTouches`, rule 9 does not hold for the guest. The SDK records a touch on the guest's view as any touch of the app's, with its own pointer numbers, and finds the wireframe under it in its copy of the guest's subtree: the front one whose box holds the point, inside the box of every wireframe around it that clips, and moved by the scroll of the ones around it. A touch on a native view the guest named (rule 15) has the wireframe the SDK read for that view. Where the copy holds nothing at the point, the touch has the wireframe of the guest's view.

### Threads

1. The SDK reads the UI on the main thread and does everything else on one serial queue of its own.
2. `emit` is called on the queue given in `RecordOptions.emitQueue`. This option is iOS's own. Its default is the SDK's queue.
3. Whatever the queue, events reach `emit` one at a time and in order.
4. `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, a plugin's `observer` and `eventProcessor`, and `errorHandler` are called on the SDK's queue.
5. The two errors of the `record` call itself, a wrong thread and a recording that is already active, are the exception: they are reported before `record` returns, on the thread that called it.
6. The `callback` a plugin's `observer` receives MAY be called from any thread.

### How the UI is observed

SwiftUI does not tell the SDK what changed. The SDK looks.

1. The SDK looks at the UI at most once per `sampling.mutation`, on the main thread. A look reads no display list. It takes, for each hosting view, the time the view last drew, and for each UIKit view its place, its size, whether it shows, and what a reading would read from it: a label's text, an input's value and focus, a switch's and a slider's value, its colors.
2. The UI is read only when a look gives something else than the look before it. A screen that does not change is not read, and nothing is emitted for it.
3. A look takes every property of a UIKit view that a reading reads. A change it does not take is found only when something else changes. What a view draws itself in `draw(_:)` is not read, so the look does not watch it.
4. The SDK looks only while the main thread has work. It watches the main run loop: when the thread goes to sleep after doing something, a look is due. When the looks have found nothing for a short time, they stop until the thread works again. An app nobody touches and nothing draws on is not looked at.
5. Each hosting view keeps the time it last drew. On all three releases the prototype saw it stand still on a screen that did not change, and move on every frame while a view was animated. A hosting view whose time the SDK cannot find counts as drawn at every look.
6. The SDK's queue compares each reading with the one before it and emits the difference as [UI change](/format/events#ui-change), [scroll](/format/events#scroll) and [input](/format/events#input) events, and as focus and blur.
7. Scroll positions, input values and focus are found by the same reading. They are therefore never recorded more often than `sampling.mutation` allows, whatever `sampling.scroll` says ([open question 6](/open-questions#api)).
8. With `sampling.input` set to `all`, an input that changes twice between two readings produces one input event, with the later value.
9. With `sampling.input` set to `last`, the value of a text input is emitted when the input loses focus, just before the blur. A switch is emitted at once. A slider is emitted when its value has not changed for 300 ms.
10. A [checkout](/api/recorder#checkout) made by `checkoutEveryNth` or `checkoutEveryNms` is written from the last reading and has the timestamp of the event that caused it. It comes after all the events of one reading, never between them.
11. A reading that fails is reported to `errorHandler` and tried again at the next look. After five failures in a row, or a failure that cannot go away, the recording stops ([Recorder](/api/recorder#errors)).
12. A view that moves by an animation of UIKit's, such as a screen that slides in, is recorded where the animation ends. UIKit gives a view its last place when the animation starts, and the SDK does not read where the view is drawn on the way.
13. A custom, annotation or plugin event added before the first full snapshot is emitted right after it, so that the first two events are always the meta event and the full snapshot.

On a simulator with iOS 26.5 and a debug build, a look at the example app's shop took about 1 ms, and a reading of its 210 to 290 wireframes 6 to 15 ms. While a list scrolls, every look finds a change, so the UI is read ten times a second ([To be decided](#to-be-decided)).

### Wireframe IDs

1. A UIKit view keeps its `id` for as long as the view object lives.
2. Most items of a display list carry an identity that SwiftUI gives them. The prototype saw every identity stay the same across readings, and no identity used twice in one display list. An item keeps its `id` for as long as its hosting view shows an item with that identity.
3. An item with no identity of its own, such as the text inside a view, is known by the item around it and its place in it.

### Screen names

1. By default the name of a screen is the class name of the view controller in front, such as `CheckoutViewController`, when that class is the app's own.
2. A SwiftUI screen has no class of the app's own: its view controller is SwiftUI's. Such a screen has the name of the last screen that had one, or the app's name when none had.
3. `RRMobile.setScreenName(name)` replaces the name until the next call or until a view controller of the app's own comes to the front.
4. `rrScreenName(_:)` is a SwiftUI modifier that calls `setScreenName` each time its view appears, which is also when the user comes back to it.

```swift
CheckoutView()
    .rrScreenName("Checkout")
```

5. The view controller in front is found from the window's root: what is presented over it, the top of a navigation controller, the chosen tab.
6. The name is worked out at every look. A new name gives the meta event and the full snapshot at that look, so of several names set one after the other in less than `sampling.mutation`, only the last one is recorded.
7. The snapshot for a new name is read as the screen is at that moment, which can be before the new screen has come in. What comes in after it is recorded as UI changes.

### Window size

1. The root wireframe has the size of the app's key window. Every other window of the app in the same scene is placed in it.
2. Windows that iOS puts up itself, such as the keyboard's and the status bar's, are not recorded. The SDK knows them by the class of the window.
3. A key window as large as its scene is placed in the scene, and not at the start of the recording. An app can move such a window, by its frame or its transform, to make room for the keyboard. The wireframe of the window then moves in the root, and the other windows, the touches and the height of the keyboard are still measured from the top left corner of the scene. A key window that is smaller than its scene is the start of the recording wherever it is.
4. When that size changes, for example when the device is turned, the SDK emits a [viewport resize](/format/events#viewport-resize) and then a checkout. The size is compared at every look.
5. Before a release of iOS is listed as supported, the SDK MUST be run on it with the on-screen keyboard up. A recording made while typing on it holds no touch on a key and no key's text. iOS 17.5, 18.5 and 26.5 were checked this way on simulators.

### Lifecycle and keyboard

1. The app is in the background from `UIApplication.didEnterBackgroundNotification` to `UIApplication.willEnterForegroundNotification`. An app that is only inactive, for example under the app switcher or a permission alert, is not in the background.
2. In the background the SDK does not read the UI. A change made there is recorded after the app returns.
3. The checkout after the app's return is read at the first look after it, not in the notification. SwiftUI draws again only once the app is back. Until then its display list holds what it drew last in the background, for the pictures iOS takes of the app there, and that can be the screen in the other appearance, light or dark.
4. A recording that starts while the app is not in front, as one started in `application(_:didFinishLaunchingWithOptions:)` of an app with scenes is, begins when the app comes to the front: at `UIApplication.willEnterForegroundNotification` or `UIApplication.didBecomeActiveNotification`, whichever comes first. Its first full snapshot is read then, and no [lifecycle event](/format/events#plugin) is emitted for that first coming to the front.
5. The [keyboard event](/format/events#plugin) comes from the keyboard notifications of `UIResponder`. `height` is how much the keyboard's frame covers of the area the app's window takes, where the window is before the app moves it ([Window size](#window-size), rule 3), and `visible` is `false` when that is nothing. The event is emitted when the height or the language changes.
6. The event's `language` is the `primaryLanguage` of the `textInputMode` of the view that has the focus. The SDK reads it with each keyboard notification and at `UITextInputMode.currentInputModeDidChangeNotification`. While the emoji page or dictation is open, the language stays the one before it.

### Touches

1. The SDK adds a gesture recognizer of its own to each of the app's windows. It never recognizes a gesture, cancels and delays no touch, and runs alongside every other recognizer. It fails once the last finger is up or taken away, so that a recognizer that waits for it to fail, as React Native's touch handler waits for every recognizer outside its view, is never kept waiting. It is taken out when the recording stops.
2. A touch that lands outside the app's windows is not seen: on the keyboard, on a system alert, or in a screen that another process draws, such as the photo picker.
3. `pointerId` is the lowest number that no finger on the screen has, so the first finger is `0`. A pencil has `pointerType` 1, and a pointer moved by a mouse or a trackpad 0.
4. The wireframe under a finger is looked up in the last reading of the UI: the topmost wireframe whose box holds the point, looked for in a scrolling view's content at its scroll position, and never in what a view clips away.
5. A touch is measured from where the wireframes are: the top left corner of the scene, or of the key window where that is smaller ([Window size](#window-size), rule 3). That holds for a touch in any window of the app, and for one the app moved, turned or scaled.
6. A touch is given its timestamp on the main thread, when it happens. Touch positions are collected there and emitted as the [touch move](/format/events#touch-move) rules say; those still waiting when a finger leaves are emitted just before its touch end.
7. Focus and blur are not touches on iOS: the SDK finds them in the reading, as the input that is the first responder.

### Markers

The [privacy](/api/privacy) markers are SwiftUI modifiers.

```swift
AccountMap().rrBlock()
Text(cardNumber).rrMask()
TextField("City", text: $city).rrUnmask()
TextField("Search", text: $query).rrIgnore()
```

| Modifier     | Control |
| ------------ | ------- |
| `rrBlock()`  | Block   |
| `rrIgnore()` | Ignore  |
| `rrMask()`   | Mask    |
| `rrUnmask()` | Unmask  |

The names follow rrweb's class names `rr-block`, `rr-ignore` and `rr-mask`.

1. A marker puts two empty views of the SDK's own on the screen: one behind the marked view and one in front of it. The display list keeps draw order, so what it lists between the two is the marked view and everything inside it. The prototype found both, with the marked view's box and its content between them.
2. A marker draws nothing, takes no touch and does not change the layout.
3. A UIKit view is marked with the words of rrweb's class names, not with two views ([UIKit screens](#markers-of-a-uikit-view)).
4. The two views of one marker know each other, so a marker inside another one is told from it. Neither view is a wireframe.
5. A blocked view is a placeholder labelled `blocked` with the box of the marked view. Nothing the display list holds between the marker's two views is read.
6. A marker is on a view itself, and not around it, when that view is all that lies between the marker's two views: one item of the display list, or all that one other marker marks. That is the view that "carries" the marker in [Which control wins](/api/privacy#which-control-wins). `rrUnmask()` on a view itself decides before `maskTextSelector` and `privacySensitive()` on the same view do.
7. A password input carries `rrUnmask()` itself when the input is the only wireframe the marker marks. A stack that holds nothing but the input counts as the input, and so does a stack that holds nothing but one sensitive text in rule 6: the display list does not tell the two apart.
8. SwiftUI could put the two views of a marker into different lists. No prototype and no test has seen it. A marker that hides something then holds for more, never for less: with only its first view in a list it holds to the end of that list, or to the end of the marker around it, and with only its second view it holds for everything in the list before that view. `rrUnmask()` marks nothing then, and an identifier is not set.
9. A marker's view is found when its item of the display list is read, so a screen pays nothing for markers where it has none. A marker costs the reading of its two views and one more look at each item it marks, to find where it ends; a marker around all of a stack ends with the list, and that is looked at first. On a simulator, a screen of 300 texts was read in the same time with one marker as with none, and 30 markers on it added about one seventh.
10. `rrIgnore()` holds for every input and control in the marked view ([Ignore](/api/privacy#ignore), rule 4). The display list does not tell an input from a view around it, and a `Toggle` with a label is two items: its text and its switch. `ignoreSelector` holds the same way for the view its identifier is on, in SwiftUI and in UIKit.
11. Once an ignored input is recorded, everything it was recorded with stays as it was until the next full snapshot ([Ignore](/api/privacy#ignore), rule 5): its value, its track and thumb, its placeholder and what is inside it. Its place and size follow the view, and focus is still recorded. For a text field that holds something beside its text, such as the button that clears it, this holds for the box around the input too. It is the same in SwiftUI, in UIKit and for a native view inside what a guest shows. The inputs are the wireframes `input`, `switch` and `slider`.

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against:

1. On a UIKit view it is the view's `accessibilityIdentifier`.
2. On a SwiftUI view it is set with `rrIdentifier(_:)`. SwiftUI keeps an identifier set with `accessibilityIdentifier(_:)` for the accessibility tree only, where the SDK cannot read it ([How a screen is read](#how-a-screen-is-read), rule 8).
3. `rrIdentifier(_:)` also sets the accessibility identifier, so one call serves an app's UI tests and its recordings.
4. A SwiftUI view with no `rrIdentifier` has no identifier. No selector matches it, and no [keyword](/api/privacy#keywords-and-patterns) masks its text. [Patterns](/api/privacy#keywords-and-patterns) still do, because they are matched against the text itself.
5. An accessibility identifier that the system set is not an identifier: the name of a symbol, which UIKit gives the view that shows it, and the name of a class of SwiftUI's own, which SwiftUI gives some of its UIKit views.
6. `rrIdentifier(_:)` finds its view as a [marker](#markers) does. When the view is one wireframe, that wireframe has the identifier; for a text field that is a `view` holding the `input`, the input has it. When the view is more than one wireframe, or one that has an identifier of its own, they are recorded inside a `view` with the marked view's box, and that `view` has the identifier.
7. A keyword masks a text when the identifier is on the text itself, not on a `view` around it. A selector holds for everything inside the view it matches.
8. A view of React Native has two identifiers: its `testID`, which is its accessibility identifier and so the one `rrIdentifier(_:)` sets, and after it its `nativeID`. A selector matches either one, and a keyword masks the text of a `<Text>` when it is a word of either. How these, React Native's text, its borders, its images and the views it hands out again are read is [feature spec 010](/feature-specs/010-react-native-views).

```swift
Text(account.number)
    .rrIdentifier("account_number")
```

### The tree that is recorded

SwiftUI draws a background as an item of its own, not as a property of a view. The recorded tree follows the display list.

1. An item that draws is a wireframe with no children. An effect that holds items is a `view` with those items as its children.
2. A background is therefore a wireframe beside what is drawn on it, not around it.
3. An effect that changes nothing and holds one item is left out, and the item takes its place ([What is recorded](/format/wireframes#what-is-recorded)).
4. An item that is a UIKit view is recorded as that view ([UIKit views](#uikit-views)), at the item's place in the draw order.

| In the display list                                               | Recorded as                                                                                        |
| ----------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| A color                                                           | A `view` with `backgroundColor`                                                                    |
| A rectangle, rounded rectangle or circle with a color             | A `view` with `backgroundColor` and `borderRadius`                                                 |
| The same with a linear or radial gradient                         | A `view` with `backgroundGradient`                                                                 |
| Any other shape                                                   | An `image` whose [`vector`](/format/wireframes#drawings) holds the shape's path                    |
| A text                                                            | A `text`. See [Text](#text)                                                                        |
| A picture                                                         | An `image`. See [Images](#images)                                                                  |
| A clip to a rectangle or a rounded rectangle                      | A `view` with `clip`, and `borderRadius` for the corners                                           |
| A clip to any other shape                                         | A `view` with `clip`, cut at its box ([open question 8](/open-questions#format))                   |
| Opacity                                                           | A `view` with `opacity`                                                                            |
| Rotation and scale                                                | A `view` with `transform`. A move is recorded in `x` and `y`                                       |
| A shadow                                                          | `shadow` on the shape it holds, or `textShadow` on the text it holds                               |
| A text SwiftUI hands its renderer as a drawing                    | A `text`, read from what the drawing says about itself. See [Text](#text), rules 10 to 15          |
| What `Canvas` draws, and anything else SwiftUI hands its renderer | A placeholder labelled `drawing`                                                                   |
| A material                                                        | A `view` with `backdropBlur` and `backgroundColor`. See [Blur](#blur)                              |
| A blur, as `blur(radius:)` draws                                  | A `view` with `blur` that holds what is blurred. See [Blur](#blur)                                 |
| A shape drawn as glass, from iOS 26                               | A `view` with `backdropBlur`, `backgroundColor` and `borderRadius`. See [Blur](#blur)              |
| A blend mode, turning in three dimensions                         | Not recorded ([Not recorded in v1](/format/wireframes#not-recorded-in-v1)). What it holds still is |

5. SwiftUI says what shadow it draws, so the SDK records `shadow` and never `elevation`.
6. A shape's path is read from SwiftUI's `Path` value with its public API.
7. What `Canvas` draws reaches the display list in a form of SwiftUI's renderer that the SDK cannot read. [Drawings made in code](/features/003-drawings-made-in-code) are therefore placeholders on iOS for now.
8. An item of a kind the SDK does not know is left out. An effect it does not know is recorded as a plain `view`.

### Text

1. The display list holds a text as an attributed string, with the box it was laid out in. `text` is that string. The style of the whole text and its [spans](/format/wireframes#spans) come from the string's attributes: font, color, underline, strikethrough, letter spacing, background color and link.
2. `fontSize` is the size the text was drawn at, after the user's text size: the size of the font in the string, times the scale SwiftUI drew the text at. A text that may shrink to fit its box (`minimumScaleFactor`) keeps in its string the font the app set, and SwiftUI keeps the scale it used with its measurements of the text for that box. The SDK reads that scale, never one under the smallest the app allows, and records every font size, letter spacing and line height of the text times it. The line breaks are found at that size too. Where the scale cannot be read, the text is recorded at the size of its font. A `UILabel` that shrinks its one line to fit (`adjustsFontSizeToFitWidth`) does not say the scale it drew at. It draws the line as wide as itself, so the scale is the label's width over the width of the line at the size of its font, and never under the label's `minimumScaleFactor`.
3. `fontFamily` is `sans-serif` for the system font, `serif` for its serif design and `monospace` for its monospaced design. Any other font is recorded by its family name.
4. `textAlign` is the side the lines sit on: the text's alignment, turned around in a right-to-left layout.
5. The display list does not hold the lines. The SDK lays the text out again in the same box with the system's own text layout, and takes [`lineBreaks`](/format/wireframes#line-breaks) and the text that was shown, when it was cut short, from that. No prototype has shown yet that this matches the screen in every case. A text the layout finds on one line has an empty `lineBreaks`, so the replay keeps it on one line in a box of any height. Where the layout cannot be done, or disagrees with what SwiftUI says (rule 8), the text is recorded in full and without `lineBreaks`. A text that stays the same in the same box is laid out once.
6. A text that did not fit is recorded [as it was shown](/format/wireframes#text). A text has room for the lines its view allows (`lineLimit`, `numberOfLines`) and, in SwiftUI and in a `UILabel`, for the lines that fit the height of its box. Where the layout takes more lines, the last line there is room for holds the rest of its paragraph, cut where the system's own cutting of a line cuts it: at its end, at its start or in its middle, as the text or the label says. `text` is the letters that were shown, with an ellipsis (U+2026) where the cut is, in the style of the letters beside it. White space before an ellipsis at the end is left out. Spans and `lineBreaks` are offsets into that text.
7. A text that is cut with no ellipsis, as in a label that clips or wraps its text, keeps its letters and has `clip` set. A `UITextView` scrolls what does not fit its height, so its text is cut only at the number of lines it allows.
8. What SwiftUI says about a text comes before what the layout finds. SwiftUI's box of a text is as wide as the line it drew, so for a text on one line the cut whose line is as wide as the box is the one recorded. From iOS 26 SwiftUI says whether it cut the text short, and a text it did not cut is never recorded as cut. A text that fits because it shrank (rule 2) is not cut either.
9. A SwiftUI text whose letters may move closer before it is cut (`allowsTightening`) shows more letters than fit at their own width. SwiftUI does not say the spacing it used. For a text on one line that is cut at its end, the SDK records the letters of the line that is no narrower than the box, and a `letterSpacing` smaller by the difference, spread over the letters of the line.

10. A text in a style that takes its color from what is behind it is not in the display list as a string. That is the style of every text over a material unless the app gives it a color, and the levels `secondary`, `tertiary` and `quaternary` there. SwiftUI hands such a text to its renderer as a drawing: an object of the renderer's, with a box. The SDK asks that object for its `debugDescription`, a property every object has, and for nothing else. The description lists what the drawing draws: for a text, each row of glyphs with its font, its size, the names of its glyphs, and where each glyph stands.
11. The SDK makes the text from the description:
    - A glyph is turned back into its character. A name such as `uni0041` or `u1F600` says the character. Any other name is a name of the font's own, such as `eacute` or `Pe.cyrl`, or the number of the glyph, such as `gid208`: Core Text gives the glyph for it, and the character that glyph is drawn for. Where two characters share a glyph, the first is taken, and a character that stands in for another only when nothing else gives the glyph: a space and not a no-break space, the letter mu and not the micro sign.
    - `fontSize` is the size the glyphs are drawn at. The weight and the design of the system font come from the name the description gives it. Another font is recorded by its family, as in rule 3.
    - Rows of glyphs on one baseline are one line. [`lineBreaks`](/format/wireframes#line-breaks) are the lines as they were drawn, and a text that was cut short has the ellipsis that was drawn. A line that ends with no space and no hyphen was ended by the text itself, and a line break is put into `text` there.
    - A level line drawn under a line of text or through it is `underline` or `line-through` for the letters it runs along.
    - Letters that all stand a point or more further apart, or closer, than the font places them have that distance as `letterSpacing`.
    - `textAlign` is the side, or the middle, that two lines or more share. A text on one line sits in a box as wide as itself.
    - The box is the text's own: SwiftUI gives the drawing the part of that box with ink in it, and says how far into the text's box it begins.
12. The color is the color the glyphs are drawn in, changed by the effects around the drawing as SwiftUI changes it. An effect that multiplies the color multiplies it. An effect that makes the color from what is behind is applied to white in the light appearance and to black in the dark one: the SDK does not read what is behind. A one-color picture inside the same effects, such as the symbol of a `Label`, gets its color the same way.
13. Only a text whose glyphs are drawn one after the other in the order of the text is read: Latin, Greek, Cyrillic, Armenian and Georgian, signs and symbols, Chinese, Japanese and Korean, and emoji. A script that is written from right to left, or that joins or reorders its letters, is not: the description lists its glyphs as they are drawn, which is not the order of the text.
14. The SDK MUST NOT guess. A description that is not in the form the SDK knows, a font or a glyph it does not find, a glyph that does not stand on its line, a character outside rule 13, or anything else in the drawing but glyphs and the lines of rule 11, and the drawing is a placeholder labelled `drawing` as before. So is what `Canvas` draws.
15. Such a text is a text like any other: it is masked by the same rules ([Markers](#markers), [Sensitive data](#sensitive-data)). The SDK asks a drawing for its description once, and keeps what it read for as long as SwiftUI keeps the drawing. A description longer than 64,000 bytes is not a text, and that drawing is not asked again.
16. A `UILabel` is read from its `attributedText`. Some labels of UIKit's own keep their color or their font beside the string: the title of a segment, and from iOS 26 the title of a tab and a badge. Where the string has no color or no font, the label's `textColor` and `font` are recorded. A `textColor` that stands for the tint (`UIColor.tintColor`) is the label's own `tintColor`.
17. Beyond the attributes of rule 1, the SDK reads these from a string:
    - `tracking` is added to the kerning as `letterSpacing`.
    - The style of an underline or a strikethrough is `textDecorationStyle`: `double`, `dotted` for a dotted pattern and `dashed` for the other patterns. A thick one has `textDecorationThickness`, twice the font's own. Its color is `textDecorationColor`. An underline by word is drawn under the spaces too.
    - `baselineOffset`, divided by the size of the font it is drawn in, is `baselineShift`. A part raised or lowered so, such as a superscript, is a span, and a text raised or lowered all over has it in its own style. With no font there is no size, and nothing is recorded. UIKit and SwiftUI make a line taller for the letters they raise or lower in it, so such a text has `shiftGrowsLines`.
    - `strokeWidth` and `strokeColor` are `textStroke`, as wide as the percentage of the font's size that `strokeWidth` says. A positive width outlines the letters and does not fill them: their `color` has an alpha of 0.
    - A part drawn at a text scale, as SwiftUI's `textScale(.secondary)` draws it, is recorded in the font Core Text draws it in, which is smaller than the font in the string.
    - `obliqueness` slants the letters, which are recorded as italic. `expansion` and the width of the system font are `fontStretch`, and a font whose features draw small capitals has `fontVariant`.
    - A paragraph style's `lineSpacing`, `lineHeightMultiple` and minimum and maximum line height make `lineHeight`. A `UITextView` lays its lines out with TextKit, which adds the font's leading to each line, and a label does not: a text style's font has leading, so the text of a text view in it has a `lineHeight` that holds the leading. Its `paragraphSpacing` and its `firstLineHeadIndent` are `paragraphSpacing` and `textIndent`. Its `paragraphSpacingBefore`, `headIndent` and `tailIndent` are not recorded.
18. A `UITextView` draws its links in its `linkTextAttributes`, and in its tint color where those give none, whatever the string says. Its text is recorded in those colors.
19. A text attachment is an [inline box](/format/wireframes#inline-content) on its U+FFFC character, holding an `image` as large as the attachment's bounds, or as its picture where the bounds are empty. A picture in one color, such as a symbol, is recorded with its pixels as [Images](#images) says: an attachment of UIKit's in the color of the letters around it, SwiftUI's own attachment in the color it holds. Any other picture is an empty image box. An attachment that hangs below the baseline as far as the font's descender has `verticalAlign` `textBottom`. In a masked text the boxes stay and their pictures are empty image boxes; a token's text, masked as a value, keeps no box.
20. A text SwiftUI shows as a placeholder (`redacted(reason: .placeholder)`) is drawn as bars: each word is a character of the system font's own, U+100BB7, that draws a bar. Each one is recorded as an en space and a hair space, as long in UTF-16 as the character, with a span whose `backgroundColor` is the text's color. Checked in the simulator on iOS 26.5.
21. A fill cut to the letters of a text by a mask, which is how SwiftUI draws a text whose `foregroundStyle` is a gradient, is recorded as that text, with the gradient as its `colorGradient` and the gradient's first color as its `color`. This holds only when what the mask cuts is one fill of a color or a gradient, and the mask holds texts and nothing else that draws. Any other mask is a plain `view` of what it cuts.
22. A text written only in the letters of an icon font is not a `text`: it is an `image` with a [drawing](/format/wireframes#drawings) of the letters' outlines, in the colors of the letters, so the replay shows the icon without the font. The SDK knows such a text by its characters: every one is a private use character of Unicode (U+E000 to U+F8FF, U+F0000 to U+FFFFD or U+100000 to U+10FFFD). It lays the letters out in the text's box with the system's own text layout and takes each outline from the letter's font; a `UILabel` draws its lines in the middle of its height, and any other text from the top of its box. The image has the text's box, grown to hold a letter that reaches outside it. A masked text stays a `text` and is masked like any other, and so does a text with any other character, a text that was cut short, a letter its own font has no shape for, and a text whose outlines are longer than a drawing may be. The bars of rule 20 are not such letters.

The cuts were compared with the screen in the example app, in the simulator on iOS 17.5, 18.5 and 26.5, in the system font: one line cut at its end, at its start and in its middle, two lines cut at the end, and a line whose letters moved closer. The text recorded was the text on the screen, letter for letter. No device has run it.

Rules 10 to 15 were checked in the simulator on iOS 17.5, 18.5 and 26.5, where the description has the same form: texts over the six materials and in the three quieter levels, in the system font at several weights and designs and in a font of the app's, on one line and on several, cut short, underlined, and in Cyrillic, Greek, Chinese, Japanese and Korean. The description is what Apple prints to find faults in its renderer. Its form is no promise, and may change with any release of iOS.

### Images

1. A picture in the display list is an `image` with the box it was drawn in. Its `fit` is `fill`: the box is already the place the picture was drawn at.
2. SwiftUI draws an SF Symbol in one of two ways. A symbol that is large, bold or scaled is drawn as a path, and is recorded with `vector`. A symbol at its usual size and weight, which is how most icons are shown, is drawn from a decoded picture in one color: SwiftUI uses the picture's transparency and fills it with a tint. The prototype saw the same on all three releases: a symbol of 24 points was a path, and one of 17 points a picture. Nothing the SDK can read says which symbol a picture is, and iOS gives a symbol's outline to no public call.
3. A picture that is drawn in one color, and is no larger than `inlineIconSize` points on either side, is recorded with its pixels: its `src` is a PNG in a `data:` URL ([feature 005](/features/005-small-one-color-pictures)). The display list says of each picture whether it is filled with one color, and with which. A picture in full color has no such color and is never recorded. The size is that of the box the picture was drawn in, not of the picture itself.
4. The SDK makes the PNG from the picture the display list holds: it fills the picture's transparency with the tint in a bitmap of its own. The PNG has the picture's own pixels, three for each point on most iPhones. The SDK captures nothing from the screen or from a view.
5. `RecordOptions.inlineIconSize` is an `Int` of points. Its default is `36`, which takes in the icons of a tab bar: UIKit draws them 25 to 33 points wide. `0` records no picture with its pixels. The Android SDK has the same option, for the vector drawables of Android Views. `RecordOptions.maxInlineIconLength` and `RecordOptions.maxDrawingLength` are `Int`s of characters with the default `10_000`.
6. A `UIImageView` follows the same rule when UIKit draws its image as a template, in the view's tint color, as it does a symbol. The SDK makes the PNG from the view's `image` and `tintColor`, which are public. A picture that UIKit draws through a vibrancy effect is shown in another color than its tint ([Controls](#controls), rule 15).
7. Every other picture has no `src`, unless it carries the [image URL marker](#image-urls), and no `vector`. The replay shows an empty image box. The SDK MUST NOT read its pixels.
8. A symbol that SwiftUI draws in layers or in several colors is not one color. SwiftUI draws some of these in a form the SDK cannot read, and they are placeholders labelled `drawing`.
9. An opacity, a rotation or a shadow around a picture is recorded as it is around any other item ([The tree that is recorded](#the-tree-that-is-recorded)). The PNG holds none of them.
10. Some pictures in one color SwiftUI hands to its renderer as a drawing of filled paths, as it does a text in [Text](#text), rule 10: from iOS 26, a symbol in a glass button is one. The SDK reads the drawing's description the same way, and records a drawing that fills paths in one color and does nothing else as an `image` with `vector`, its color as `tint`. A path SwiftUI cuts out of another is a group whose `clip` is a box around the drawing with that path inside it, and whose `clipRule` is `evenodd`. Any other drawing stays a placeholder labelled `drawing`. Checked in the simulator on iOS 26.5.

A prototype made these PNGs on iOS 17.5, 18.5 and 26.5, from SwiftUI symbols, from an app's own template picture and from `UIImageView`s, and each matched what the screen showed. A symbol of 17 points was 42 to 59 pixels on a side. Its PNG was 0.5 to 1.4 KB, and its `data:` URL 750 to 1,850 characters; the largest, a gear in a `UIImageView`, was 4,150 characters. Making one took about 0.1 ms on a simulator.

### UIKit views

The UIKit views that SwiftUI puts on the screen, and the views inside them, are read from the tree of views.

| UIKit view                                                                                       | Recorded as                                                                                                            |
| ------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------- |
| `UILabel`                                                                                        | `text`                                                                                                                 |
| A `UITextView` that cannot be edited                                                             | A scrolling `view` that holds its `text`. See [UIKit screens](#text-views)                                             |
| `UIImageView`                                                                                    | `image`                                                                                                                |
| `UITextField`, and a `UITextView` that can be edited                                             | `input`. See [Inputs](#inputs)                                                                                         |
| `UISwitch`, `UISlider`, `UIProgressView`, `UIActivityIndicatorView`                              | A control. See [Controls](#controls)                                                                                   |
| `UISegmentedControl`, `ASAuthorizationAppleIDButton`, `UIStepper`, `UIPickerView`, `UIColorWell` | A `view` that holds what the control shows. See [Controls](#controls), rules 5, 6 and 9 to 11                          |
| `UIScrollView`                                                                                   | A scrolling `view`. See [Scrolling](#scrolling)                                                                        |
| `UIVisualEffectView` that blurs, and the views UIKit itself blurs with                           | A `view` with `backdropBlur`. See [Blur](#blur)                                                                        |
| `WKWebView`                                                                                      | `web` when its pages are recorded, otherwise a placeholder labelled `web`                                              |
| A hosting view                                                                                   | Its display list                                                                                                       |
| Any other view                                                                                   | A `view`, with what its layer says: background color, corner radius, border, opacity, clip, shadow, rotation and scale |

1. A view that is hidden, fully transparent or without size is left out together with everything inside it.
2. A view that paints nothing and has no children is left out. A view that paints nothing, does not scroll, has no identifier and is not a disabled control is no wireframe, whatever it holds: its children are recorded in the view around it, where they are on the screen ([What is recorded](/format/wireframes#what-is-recorded)). UIKit keeps a screen in such views, and keeps two screens in one while one takes the place of the other. A screen that was the only child of a wireframe at one moment and one of two at the next would change its parent, and be removed and added again.
3. A UIKit view that shows content with no structure is a placeholder, labelled by its class: `map` for an `MKMapView` or a class named `GMSMapView`, `video` for a view that shows an `AVPlayerLayer`, `camera` for one that shows an `AVCaptureVideoPreviewLayer`, and `drawing` for a `PKCanvasView`.
4. What a view draws in `draw(_:)`, and the layers an app adds itself, are recorded by the rules for [UIKit screens](#uikit-screens).
5. A view whose layer is blended into what is under it with a compositing filter, such as the view that cuts a hole in the tab bar of iOS 26, is left out together with everything inside it. It shows nothing of its own.
6. From iOS 26 a view's corners can be rounded without its layer's corner radius. There the SDK reads each corner with the view's `effectiveRadius(corner:)`. A view of UIKit's own that is rounded as far as it goes, such as the thumb of a switch, has a layer radius that is no number, and gives no radius there either. It is recorded with half its shorter side.
7. Rounded corners are recorded only on a view that has a background or a border, or that clips.
8. A color of UIKit's that has a light and a dark value is recorded with the value of the view's own appearance. That holds for the color of a label's text as for a background. A label whose string carries no color has its `textColor`.
9. A view that is turned in three dimensions, such as a row of a wheel, is recorded flat: with the move, the scale and the rotation its transform has in the plane of the screen. The format has no transform in three dimensions.
10. A layer can move its sublayers and look at them from a point (`sublayerTransform`), as each column of a wheel does to put its rows beside those of the next column. A view inside such a layer is recorded where its anchor point lands on the screen, and as large as it is drawn there: a view that stands further back is smaller, and nearer the point it is looked at from.

### UIKit screens

An app's own UIKit screens, made in code, in storyboards or in XIBs, are recorded by the rules above for UIKit views and by the rules below. [UIKit](/features/009-uikit) is their page for developers.

#### One tree

1. A hosting view on a UIKit screen is read as its display list, and a UIKit view inside SwiftUI in its place: a screen that mixes the two is one tree, and an `id` is unique across both. SwiftUI turns, scales and moves the view that hosts a UIKit view with that view's own transform, and its display list says the same, so the host's transform is not read again: a UIKit view inside a turned SwiftUI view is turned once.
2. A marker, a selector or an identifier on a UIKit view holds for the SwiftUI views inside it, and one on a SwiftUI view for the UIKit views inside it.
3. A view's children are recorded in the order they are drawn: the order of the sublayers of its layer, sorted by `zPosition`. A layer the app added can lie between two subviews.
4. A view from a storyboard or a XIB is recorded as the same view made in code. The SDK reads no storyboard.

#### Markers of a UIKit view

| Swift             | Interface Builder | Control |
| ----------------- | ----------------- | ------- |
| `view.rrBlock()`  | `rr-block`        | Block   |
| `view.rrIgnore()` | `rr-ignore`       | Ignore  |
| `view.rrMask()`   | `rr-mask`         | Mask    |
| `view.rrUnmask()` | `rr-unmask`       | Unmask  |

1. Each method adds rrweb's class name to the view's `rrClass`, a list of words, and takes `false` to take it off again, however it was set: `view.rrMask(false)`.
2. In Interface Builder the field **Rr Class** of the Attributes inspector, or the user-defined runtime attribute `rrClass`, holds the words, separated by spaces. The SDK declares `rrClass` as an inspectable property of `UIView` for it. A word that is not one of the four, or not in lowercase, is no marker.
3. A UIKit marker is a value on the view. It puts no views on the screen, and is on the view itself: it holds for everything inside it. Two words that conflict on one view are two markers on the view itself, and [Which control wins](/api/privacy#which-control-wins) decides between them.
4. A password input with `rr-unmask` on the input itself is recorded unmasked.
5. `view.rrIdentifier(_:)` sets the view's `accessibilityIdentifier`, its identifier ([Identifiers](#identifiers), rule 1), so one call serves UI tests and recordings.
6. `imageView.rrImageUrl(_:)` is the [image URL marker](#image-urls) of a `UIImageView`. It takes a `URL?` or a `String?`, and `nil` takes it off. It gives its URL to a picture that UIKit does not draw as a template. A template is drawn in one color and recorded with its pixels ([Images](#images), rule 6).
7. The rest of the API stays in Swift: only `rrClass` is visible to Objective-C, so that Interface Builder can set it.

#### Layers an app adds

1. A sublayer that is not the layer of a view is a layer the app added. The SDK reads such layers inside each view of the app's own that it records as a plain `view` (the last row of [UIKit views](#uikit-views)), and inside each layer it reads. A view of the app's own is a view of a class of the app's, the content view of a table cell, or a plain `UIView` that is not inside a `UIControl`, a `UIPickerView` or a bar (navigation bar, toolbar, tab bar, search bar), unless a view of a class of the app's lies between. UIKit builds those from plain views of its own: a wheel keeps its fade in a gradient layer of one. Inside any other view of Apple's the layers are UIKit's own, drawn as part of that view, and are not read. A class is the app's when its code is not in a framework of the system, which the runtime tells by the file the class was loaded from.
2. A layer is recorded by its class, or by the public class it comes from:

   | Layer                                                                                                                | Recorded as                                                                                                                                                                                                                                  |
   | -------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
   | `CALayer` with no `contents`, `CATransformLayer`, `CAScrollLayer`                                                    | A `view` with what the layer says, as a plain view. Its sublayers are its children                                                                                                                                                           |
   | `CAShapeLayer`                                                                                                       | An `image` whose [`vector`](/format/wireframes#drawings) holds the layer's path, with its fill color and rule, stroke color, line width, cap, join and miter limit, and `trim` from `strokeStart` and `strokeEnd`. A dashed outline is solid |
   | `CAGradientLayer`, axial or radial                                                                                   | A `view` with `backgroundGradient`                                                                                                                                                                                                           |
   | `CAGradientLayer`, conic                                                                                             | A `view` with `backgroundColor`, the first color                                                                                                                                                                                             |
   | `CATextLayer`                                                                                                        | A `text`, with the layer's string, font, size, color, alignment, wrapping and truncation                                                                                                                                                     |
   | A layer whose `contents` is a `CGImage`                                                                              | An `image` without its pixels, fitted by `contentsGravity`                                                                                                                                                                                   |
   | `AVPlayerLayer`, `AVCaptureVideoPreviewLayer`                                                                        | A placeholder labelled `video` or `camera`                                                                                                                                                                                                   |
   | `CAReplicatorLayer`, `CAEmitterLayer`, `CATiledLayer`, `CAMetalLayer`, `CAEAGLLayer`, and a layer that draws in code | A placeholder labelled `drawing`                                                                                                                                                                                                             |
   | A layer of a class of Apple's that is not public                                                                     | Left out together with everything inside it                                                                                                                                                                                                  |

3. A view of the app's own whose layer is one of these classes, by `layerClass`, is recorded with what that layer draws, behind its subviews. A view of Apple's whose layer is one of them is read the same way, without its contents.
4. A layer's `mask`, and a view's `mask`, is a `clip`. A mask that is a rectangle, a rounded rectangle or a circle over the whole box gives the clip its corner radius, and any other mask clips at the box.
5. A mask that is a `UILabel` or a `CATextLayer` with no background, over a view or a layer that shows only one color or an axial or radial gradient, cuts that fill to its letters. The masked view holds the text, with the fill as its `color` or its `colorGradient` in place of the text's own colors, and the gradient where it is on the screen. The masked view keeps its opacity, transform and blur, and loses its background, border, shadow and clip.
6. A layer that is hidden, fully transparent or without size is left out together with everything inside it. A layer is recorded at its model values: an animation on it is not.

#### Drawing in code

1. A view draws in code when its class, or a class between it and the first class of Apple's, has a `draw(_:)` of its own. A layer draws in code when its class has a `draw(in:)` of its own, or when its delegate is not a view and draws it in `draw(_:in:)`. A class made while the app runs, as Kotlin makes the ones an app writes in it, is the app's when a method of its own is code of the app's, and otherwise what its superclass is.
2. Such a view is recorded with a placeholder labelled `drawing` in its bounds, in front of its background and behind its subviews. It keeps its style, its layers and its subviews.
3. A `UILabel`, a `UIImageView` or another view read by a rule of its own is read by that rule, even when the app's class of it draws in `draw(_:)` or `drawText(in:)`.
4. The SDK MUST NOT call `draw(_:)`, `draw(in:)` or `draw(_:in:)` itself, and MUST NOT read the pixels a view or a layer drew.

#### Text views

1. A `UITextView` that cannot be edited and shows text is a `view` that scrolls, with the text view's own style. Its text is a `text` inside it, in the box its lines are laid out in: inside `textContainerInset`, and inside the `lineFragmentPadding` at each end of a line. An empty text view is a plain view.
2. A text container with `exclusionPaths` lays some lines out shorter, beside the shapes. Its text is then one `text` for each run of lines that begin and end in the same places, each with its own box and line breaks. The SDK lays the text out again on TextKit 1, in a text container of its own with the same size, exclusion paths, line padding and number of lines.
3. A text container that is one of several of one layout manager, as in text that runs on from one column into the next, shows only the characters the layout manager put in it. A text view on TextKit 2 has one text container, and the SDK does not ask it for its `layoutManager`, which would move it to TextKit 1.
4. The views the app put inside a text view are read as its children, over its text. The views UIKit puts there to draw the text and the selection are left out.
5. A `UILabel` subclass that draws more than its text in `drawText(in:)`, or moves its text in from its edges there, is recorded as its text in the label's box ([Drawing in code](#drawing-in-code), rules 3 and 4).

#### The toolkit

1. The meta event's `toolkit` is `swiftui` when a view read for the snapshot it opens is a hosting view of the app's SwiftUI inside the view controller in front ([Screen names](#screen-names), rule 5), and `uikit` otherwise. With none in front, every view read counts. A screen that is leaving, such as a SwiftUI screen popped off a UIKit one while it slides away, does not count. Nor does a hosting view that UIKit uses for a control of its own ([How a screen is read](#how-a-screen-is-read), rule 4).
2. Each meta event names the toolkit of the snapshot it opens. A SwiftUI view that comes onto a UIKit screen without a new meta event changes the toolkit at the next one.

### Blur

A view that blurs is recorded with the strength of its blur ([feature 006](/features/006-blur)). The SDK reads what SwiftUI and UIKit say about the view, and no pixel of it or of the screen.

1. SwiftUI's display list holds a material as an item of its own, with the filters it draws what is behind it through. The SDK records `backdropBlur` as twice the radius of the blur among them. A material that fills the shape it is clipped to is one wireframe, with the shape's `borderRadius`.
2. A material also changes the luminance of what is behind it: a curve moves every luminance towards its own values by an amount, and a brightness is added. The SDK records that as one `backgroundColor` drawn over the blur: a gray of the mean of the curve's values plus the brightness divided by the amount, as opaque as the amount. For the regular material this gives white at 75% in the light appearance, `#ffffffbf`, and `#282828bf` in the dark one.
3. A material whose blur the SDK cannot read is recorded with the radius of the regular material, 29.5 points. One whose curve it cannot read has no `backgroundColor`.
4. A view with `blur(radius:)` is a `view` with `blur`, twice the radius, that holds what is blurred. A radius of 0 is no blur.
5. A `UIVisualEffectView` whose `effect` is a `UIBlurEffect` is recorded with `backdropBlur` 59, twice the radius of SwiftUI's regular material, and the `backgroundColor` of rule 2 for its light or dark appearance. UIKit does not say which material the effect is, or how strong.
6. The navigation bar and the tab bar of iOS 17 and 18 draw their background in a `UIVisualEffectView` with no `effect`. It is recorded as in rule 5 while it holds a view whose layer has filters and a class name that ends in `BackdropLayer`.
7. An effect view with no effect and no such layer, and one whose effect only makes its content vibrant, does not blur and gets no `backdropBlur`.
8. Glass, from iOS 26, is recorded with `backdropBlur` 12 and the `backgroundColor` `#ffffff99` in the light appearance and `#33333399` in the dark one. It is a `UIVisualEffectView` whose `effect` is a `UIGlassEffect`, a shape that SwiftUI's display list holds in a glass style, as `glassEffect()` draws, with the `borderRadius` of that shape, or one of UIKit's own views of rule 10.
9. UIKit gives the views of a bar a dark appearance while dark content is under the bar, and draws the bar's glass and the glyphs on it as the window is. The SDK records the glass of a bar, and the pictures on it, in the window's appearance. The glass of a bar is a capsule where its view gives no corners.
10. From iOS 26 UIKit blurs with views of its own that have no public description. The SDK knows them by the name of their class: `_UINavigationBarPlatterGlassView`, the glass behind the buttons of a navigation bar, `_UITabBarPlatterView`, the glass of a tab bar, and `ScrollEdgeEffectView`, the edge of a scrolling view under a bar. UIKit also puts glass behind some of its views, such as a search field and the cancel button of a search bar, as a view of the class `_GlassGroupView` that is not among their subviews: its layer lies beside the view's own, in a layer that holds both. The SDK records that glass on the view itself, with the corners UIKit gives the view, or else the glass, by its public `effectiveRadius(corner:)`; where neither gives any, with the glass layer's `cornerRadius`, and where that is none, as a capsule. The same glass lies beside a view that only holds glass, such as the buttons of a navigation bar: it is the glass of those, which are recorded as glass themselves, and the view that holds them is not. The names are kept in one place in its code, with the iOS release they were tested on, 26.5. A release that names them differently records them as plain views, with no blur, and reports nothing.
11. The edge of a scrolling view is a `view` with a `backgroundGradient`: a color that is whole over the first 55% of the edge, counted from the bar, and gone at 80%. Where UIKit lightens the edge it draws the page's own background there, which the SDK cannot know: the color is white in the light appearance and black in the dark one, as opaque as UIKit draws it. Where UIKit darkens the edge, the color and its opacity are those of the view it darkens with. When the edge blurs, it holds one `view` with `backdropBlur` 12 over the 68% of the edge nearest the bar. Nothing else inside the edge is read. An edge that shows nothing is not recorded.
12. The edges of a SwiftUI scrolling view lie over what scrolls and do not scroll with it. A scrolling view that has an edge, shown or not, is held together with its edges in one `view`, so that it keeps its place in the tree when an edge appears.
13. A material inside a blocked view is not recorded. A masked view keeps its blur.
14. The numbers of rules 5, 8 and 11 that UIKit does not give were chosen by comparing replays with the screen by eye, in the example app on simulators of iOS 17.5, 18.5 and 26.5.

### Inputs

SwiftUI's text inputs are UIKit views on the screen. The prototype saw a `UITextField` for `TextField` and for `SecureField`; `TextEditor` is expected to be a `UITextView`. The SDK reads the value, the placeholder and the keyboard from the UIKit view.

| Input kind | A text input with                                                                                   |
| ---------- | --------------------------------------------------------------------------------------------------- |
| `email`    | The keyboard type `.emailAddress`                                                                   |
| `number`   | The keyboard type `.numberPad`, `.asciiCapableNumberPad`, `.decimalPad` or `.numbersAndPunctuation` |
| `tel`      | The keyboard type `.phonePad` or `.namePhonePad`                                                    |
| `url`      | The keyboard type `.URL` or `.webSearch`                                                            |
| `search`   | The return key `.search`, or the class `UISearchTextField`                                          |
| `textarea` | None of the above, and a `UITextView`                                                               |
| `text`     | None of the above, and a `UITextField`                                                              |

1. The first row that fits, from the top, is the kind.
2. A text input with `isSecureTextEntry`, or with the content type `.password` or `.newPassword`, is a [password input](/api/privacy#password-inputs), whatever the table says. Its `inputType` is `password`.
3. The value read is what was typed, not the dots a password field shows. It is masked before it leaves the recorder ([Privacy](/api/privacy)).
4. A placeholder that is shown is a `text` inside the input.
5. A text field that draws a border or a background of its own, or that holds a view beside its text, is a `view` that holds what it draws and the `input`. The input's box is where the field puts its text, so the value is replayed where it was. The identifier is on the input.
6. Which views are `select` inputs is not decided: a `Picker` shows a menu button, a wheel or a list of rows, by its style.
7. A `UISearchTextField` can hold tokens, which UIKit shows before the text. The background and the picture of each token are read as any other view, and its text is a `text` inside the field. That text is a part of what was typed, and is masked as the field's value is: by the same options, through `maskInputFn` where the app gave one, and by the markers and selectors around the field. A field that holds tokens shows no placeholder, and none is recorded.
8. Nothing that is recorded says how wide a typed text is.
   - The caret, a selection's highlight and its handles are not recorded, in an input and in any other view. The SDK knows them by UIKit's public protocols `UITextCursorView`, `UITextSelectionHighlightView` and `UITextSelectionHandleView`, and the glow and the signs UIKit puts beside the caret by the names of their classes.
   - UIKit draws a text field's text in a view that is as wide as the text and scrolls with it. That view, its scroll position and its content size are not recorded. Only the tokens of a search field (rule 7) are read in it, and not once it has scrolled, because their places would say how far.
9. What the keyboard looks like, where the kind does not say it, is in [`keyboard` and `enterKey`](/format/wireframes#input) of the input. Every other keyboard type and return key type records neither, and so does a password input.

| Recorded                        | A text input with                                                                 |
| ------------------------------- | --------------------------------------------------------------------------------- |
| `keyboard: "numbers-and-signs"` | The keyboard type `.numbersAndPunctuation`                                        |
| `keyboard: "text"`              | The keyboard type `.namePhonePad`                                                 |
| `keyboard: "web-search"`        | The keyboard type `.webSearch`                                                    |
| `enterKey: "search"`            | The return key `.search`, `.google` or `.yahoo`                                   |
| `enterKey` with the key's name  | The return key `.done`, `.go`, `.send`, `.next`, `.join`, `.route` or `.continue` |

### Controls

SwiftUI's `Toggle`, `Slider` and `ProgressView` are UIKit views on the screen in their standard styles. The prototype saw a `UISwitch`, a `UISlider` and, for the two shapes of `ProgressView`, two views of SwiftUI's own.

| Wireframe  | A UIKit view of the class                                                                                                                             |
| ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `switch`   | `UISwitch`. `checked` is `isOn`                                                                                                                       |
| `slider`   | `UISlider`, with its `value`, `minimumValue` and `maximumValue`                                                                                       |
| `progress` | `UIProgressView` or SwiftUI's own bar, with `shape` `linear`, and `UIActivityIndicatorView` or SwiftUI's own spinner, while it turns, with `circular` |

1. iOS has no checkbox and no radio button. The SDK emits neither `checkbox` nor `radio`.
2. A `switch`, a `slider` and a `progress` hold what they show as their children ([controls as they look](/features/002-controls-as-they-look)), by rules 7, 8, 12 and 13.
3. A control that SwiftUI draws itself, such as a `Toggle` with a style of the app's own, is recorded as what it draws: shapes, pictures and texts. It is not a control wireframe, and a change to it is a UI change, not an input event. SwiftUI says what a view is only to the accessibility tree.
4. A UIKit control that is not enabled has `disabled: true`.
5. A `UISegmentedControl`, which is SwiftUI's `Picker` in the segmented style, draws its track, the lines between its segments and, before iOS 26, its selected segment with stretched pictures. The SDK does not read their pixels, and leaves the pictures out. It records what the control says:
   - The control is a `view` with its rounded corners. Its background is its `backgroundColor`, and when it has none, the system color UIKit fills the track with, `tertiarySystemFill`.
   - The selected segment is a `view` under the titles, 2 points inside the frame of the segment that `selectedSegmentIndex` names, with corners 2 points smaller than the control's. Its background is `selectedSegmentTintColor`, and when the control has none, white in the light appearance and `systemGray2` in the dark one. A control with glass behind it ([Blur](#blur), rule 10), as the scope bar of a search bar has from iOS 26, shows its selection through a lens: the selected segment is then in the lens's color of rule 14.
   - Where UIKit keeps pictures for the lines, which it does before iOS 26, a line 1 point wide stands between two segments that are next to each other and of which neither is selected. It covers the middle 54 percent of the control's height, in `systemFill`.
   - The title or the picture of each segment is recorded as any label or image view.

   It is no control wireframe: a new selection is a UI change. A segmented control that the app gave a background picture of its own (`setBackgroundImage`) is recorded as any other view.

6. An `ASAuthorizationAppleIDButton`, which is SwiftUI's `SignInWithAppleButton`, is one picture that AuthenticationServices draws, with nothing inside to read. The SDK records what the button says:
   - The button is a `view` with its `cornerRadius`: black for the black style, white for the two white ones, and with a black border 1 point wide for the outlined one. The style is a stored field of the button, read by its name. Where it cannot be read, the button is black in the light appearance and white in the dark one.
   - Its title is a `text` in the middle of the button: the button's accessibility label, in the system font at semibold weight and 36 percent of the button's height, white on black and black on white. It is masked like any other text.
   - The Apple logo beside the title is a picture and is not recorded.

7. A `UISwitch` holds its track and its thumb.
   - The track is views with a background color and rounded corners: one in the color of a switch that is off, and over it, while the switch is on, one in its color when on, which is green, the control's tint or its `onTintColor`. They are read as any other view.
   - From iOS 26 the thumb is a view too, and is read as one. Before, it is a picture, which holds the thumb with its shadow and is larger than the switch. The SDK leaves the picture out, and records a circle where the middle of the picture is: 2 points inside the switch at the top and the bottom, in `thumbTintColor`, or white when the switch has none, with a soft shadow under it.
   - UIKit dims a switch that is not enabled. Its parts are dimmed the same way.

8. A `UISlider` holds its track, the part of it that is filled, and its thumb.
   - From iOS 26 all three are views with a background color, and are read as any other view. So are the marks of a slider with ticks.
   - Before, they are pictures. The SDK leaves them out and records what the slider says: a track at `trackRect(forBounds:)` in `maximumTrackTintColor`, or `systemFill` when the slider has none; over it the filled part, from the start of the track to the middle of the thumb, in `minimumTrackTintColor`, or the control's tint; and the thumb, a circle 1.5 points inside `thumbRect(forBounds:trackRect:value:)`, in `thumbTintColor` or white, with a soft shadow under it. The track and the filled part have round ends.
   - A slider that is not enabled is dimmed as UIKit dims it.

9. A `UIStepper` is a `view` that holds its two buttons. It is no control wireframe and no input: it has no value on the screen.
   - From iOS 26 UIKit draws it with SwiftUI, and it is read as a display list ([How a screen is read](#how-a-screen-is-read), rule 4): a background with round ends, the line between the buttons, and the minus and the plus as shapes.
   - Before, its background and the line between its buttons are stretched pictures. The SDK leaves them out, and records the stepper as it records a segmented control (rule 5): a `view` with the stepper's rounded corners in `tertiarySystemFill`, and a line 1 point wide between the buttons, over the middle 54 percent of the height, in `systemFill`. The minus and the plus are symbols, and are recorded as any other small one-color picture.

10. A `UIPickerView`, which is SwiftUI's `Picker` in the wheel style, is a `view` that holds its rows and the band behind the selected one.
    - The wheel keeps its rows in scrolling views, three times: once for the part above the band, once for the band and once for the part below. Those are read as views that do not scroll, with each row where it is on the screen, and each clipped to its part as UIKit clips it.
    - A row is turned in three dimensions and is recorded flat (UIKit views, rule 9), which makes it as low as the screen shows it.
    - A wheel with more than one column, such as a date picker in the wheel style, keeps every column in the middle and moves its rows to the side (UIKit views, rule 10). The rows are recorded where the screen shows them.
    - The wheel lets its rows fade towards the top and the bottom with a gradient laid over them. A row is recorded with the opacity the gradient has at the middle of the row.
    - It is no `select` input ([Inputs](#inputs), rule 6), and turning it sends no scroll event: a new place of the rows is a UI change.

11. A `UIColorWell`, which is SwiftUI's `ColorPicker`, is a `view` that holds the circle in the chosen color and the white ring around it, which are views. The ring in all colors around those is a picture. The SDK leaves it out, and gives the well round corners and a `linear` gradient from its left to its right through five colors of the ring. The format has no gradient that goes around a point.

12. A `UIProgressView`, which is SwiftUI's `ProgressView` in the linear style, holds its track and the part of it that is filled.
    - Both are stretched pictures. The SDK leaves them out and records a view where each one is: the track in `trackTintColor`, or `systemFill` when the bar has none, and over it the filled part in `progressTintColor`, or the bar's tint. Both have round ends in the default style and square ends in the bar style.
    - The filled part is where the bar shows it, also in a layout from right to left. A bar with no progress shows only its track, and holds only that.
    - The bar keeps its own style: a bar that the app scaled to make it thicker is recorded with that transform.
    - A bar with no value in SwiftUI is a `UIProgressView` with no progress. It is recorded with `value` 0, and stands still as on the screen.
    - A bar that the app gave a picture of its own (`trackImage` or `progressImage`) holds nothing, so the replay draws a bar of its own with the amount.

13. A `UIActivityIndicatorView`, which is SwiftUI's `ProgressView` in the circular style, is sixteen pictures that UIKit shows one after the other. The SDK reads none of them. While the spinner turns it holds one [drawing](/format/wireframes#drawings) in their place, where the pictures are:
    - Eight spokes around the middle, each a line with round ends, in the spinner's `color`. The one at the top has 85 percent of the color's opacity, the three behind it 71, 56 and 42 percent, and the other four 27 percent, as in UIKit's pictures.
    - UIKit has three sizes of spinner, 14, 20 and 37 points wide. Their spokes run from 2.9 to 7, from 3.3 to 9.95 and from 5.5 to 17.1 points from the middle, and are 2, 2.65 and 4.1 points wide. A spinner of another size gets the numbers of the nearest of the three, scaled to it.
    - The drawing is the same for as long as the spinner turns. A reading one second later finds no change ([feature spec 002](/feature-specs/002-controls-as-they-look), rule 4), and the spinner sends none while it turns. The replay turns it.
    - A spinner that stands still and stays on the screen (`hidesWhenStopped` is false) is a `view` that holds the same drawing, and no `progress`: a replay would turn it. A spinner that stands still and is hidden is not recorded.
    - SwiftUI shows a spinner for the circular style also when the `ProgressView` has a value. It is recorded as the spinner it is, with no `value`.
14. From iOS 26 a `UITabBar` keeps every item twice inside its glass: as it looks, and as it looks when it is chosen. UIKit shows the second copy only through a lens that lies on the chosen item, and cuts the first copy away under it. The SDK reads neither the lens nor the cut. It knows the three views by the name of their class, `_UILiquidLensView` and two classes whose names end in `SelectedContentView` and `ContentView`, and records:
    - The lens as a `view` where it lies, with round ends and a `backgroundColor` of the SDK's own: black at 7 percent opacity in the light appearance, and white at 15 percent in the dark one.
    - Every item once: the chosen copy of an item whose middle is inside the lens, and the other copy of every other item. While the lens is hidden, every item is the copy that is not chosen.
    - A tab bar that does not hold those three views is read as any other view. The names were tested on iOS 26.5.
15. Before iOS 26 a `UITabBar` tints the picture of an item that is not chosen white, and draws it through a `UIVibrancyEffect`, which turns it gray. UIKit does not say the color that comes out. A one-color picture whose layer has filters, inside the content view of a `UIVisualEffectView` with a `UIVibrancyEffect`, is recorded in the color of the first `UILabel` beside it, as the title of a tab is. Where there is no label it is recorded in `#929292`, the SDK's own number.
16. A `UIPasteControl` is drawn by the system in a process of its own, and holds one view with nothing in it the SDK can read. The SDK records what the control's `configuration` says, and never reads the clipboard:
    - The control is a `view` in `baseBackgroundColor`, or in the control's tint, which is blue unless the app changed it. Its corners are as a button's of the same `cornerStyle`: half its height for a capsule, 25, 17.5 and 12.5 percent of its height for the large, medium and small styles, `cornerRadius` for a fixed one, and as the medium style for the dynamic one.
    - Its title is a `text`: UIKit's own word for Paste, in the language the app runs in, in the body text style and in `baseForegroundColor`, or white. Its picture is the symbol `doc.on.clipboard` at the size of that text, in the same color, made into a PNG as a [small one-color picture](#images) is. The display mode says which of the two the control shows. With both, the picture stands before the title, 6 points apart, on its right in a layout from right to left, and the two are in the middle of the control. They are masked as any other text and picture.
    - UIKit dims the control while the clipboard holds nothing it can paste, by making the one view inside it less opaque. The control is recorded with that view's opacity.
    - The picture, the space and the sizes were compared with the screen of iOS 26.5 by eye.
17. A `UISearchBar` draws its background with a picture that UIKit makes. The SDK leaves it out. Where the app gave the bar a `barTintColor`, and its style is not minimal, the background is a `view` in that color. A background picture of the app's own (`backgroundImage`) is read as any other picture. UIKit knows the picture by the name of its class, `UISearchBarBackground`, tested on iOS 26.5; a release that names it differently records it as any other picture.

### Scrolling

1. A `UIScrollView` is a [scrolling wireframe](/format/wireframes#scrolling). `scrollX` and `scrollY` are its content offset, and its children are positioned in its content. `contentWidth` and `contentHeight` are its content size with its adjusted content insets at both ends, so the replay scrolls into the room under the last row as the device does. SwiftUI's `ScrollView` is one, and so is the scrolling view behind a `List`.
2. A lazy stack or a list creates its items as they come into view. Its items come and go as UI changes, at their places in the content, and its scrolling is still reported with scroll events: unlike a lazy list on Android, a `UIScrollView` always says how far it has scrolled.
3. What keeps its place on the screen while a view scrolls is not in the view's content: the pinned section header of a `List` or of a lazy stack, and the edge of a list. It is recorded after the scrolling wireframe, in the view around it, at its place on the screen. Scrolling then changes nothing of it, as the format asks ([Scrolling](/format/wireframes#scrolling), rule 3). A replay moves the content smoothly from one scroll event to the next. A header that was moved in the content with every reading jumped ahead of the content each time and was drawn back.
4. Neither UIKit nor SwiftUI says which child is pinned. The SDK knows it from two readings:
   - A child that moved in the content by as much as the view scrolled between them kept its place on the screen. It is recorded over the view from then on.
   - A child that kept its place in the content while the view scrolled is in the content. A header that the next header pushes away is in the content again.
   - A child that did neither, and every child while the view did not scroll, stays what it was. A child read for the first time is in the content.

   So a pinned header is in the content at first, and moves over the view once, as one removal and one addition, with the first reading after the view scrolled.

5. The bars that show how far a `UIScrollView` has scrolled are always recorded over it. They are known by the name of their class.
6. The scrolling wireframe keeps its parent, with and without something over it. A view that holds only the scrolling wireframe and what lies over it is no wireframe.

### Image URLs

The recorder learns a network image's URL from the image URL marker ([Privacy](/api/privacy#where-the-url-comes-from)).

```swift
AsyncImage(url: product.imageUrl)
    .rrImageUrl(product.imageUrl)
```

1. `rrImageUrl(_:)` is the image URL marker. It works with any image library, and with SwiftUI's own `AsyncImage`, whose URL the display list does not hold.
2. Modules that read the URL from an image library by themselves MAY follow. None exists.
3. The marker takes a `URL?` or a `String?`. `nil` marks nothing.
4. The marker is made as the [privacy markers](#markers) are, with two views, and is on everything the image library draws. The URL goes to the one picture in full color among what the marker marks. A shape, and a picture drawn in one color as an icon is, are not that picture: an app shows them while a picture loads, and when it failed.
5. With no picture in full color among what it marks, or with more than one, the marker records no URL. The same holds when the display list has only one of the marker's two views ([Markers](#markers), rule 8).
6. Only an address that starts with `http://` or `https://` and has a host is recorded. Any other, such as a `data:` URL or the address of a file, is left out, and the picture is recorded as if it had no marker. A URL never carries pixels into a recording ([Images](/format/wireframes#image), rule 5).
7. A picture for which `transformImageUrlFn` returns `nil` is a placeholder labelled `image`, with the picture's box ([Privacy](/api/privacy#image-urls), rule 3).
8. A small one-color picture is recorded with its pixels, not by a URL, also inside the marker ([Images](#images), rule 3).
9. A picture in a masked view is recorded without its URL, as an empty image box, and `transformImageUrlFn` is not called for it. A view is masked by `rrMask()`, by `maskTextSelector` or by `privacySensitive()`, on the picture or around it. `rrUnmask()` on the picture records the URL again.
10. What `transformImageUrlFn` returns is held to rule 6 as well. A value that is no `http` or `https` address is taken as `nil`, so the picture is a placeholder (rule 7).

### Sensitive data

A view that carries SwiftUI's `privacySensitive()` is masked as if it carried `rrMask()` ([Privacy](/api/privacy#how-a-control-is-applied)). `rrUnmask()` on the same view wins. The prototype found the mark in the display list, around what it marks.

### Web views

[Web views](/api/web-views) in Swift. [Feature spec 004](/feature-specs/004-web-views) has the rules.

```swift
let handle = RRMobile.recordWebView(
    webView,
    options: WebViewOptions(allowedOrigins: ["https://shop.example.com"])
)

handle.stop()
```

1. `recordWebView` takes a `WKWebView` and is bound to the main actor. It is called before the web view loads the page to record. A page that was already loaded is recorded from the next one.
2. The SDK adds a `WKUserScript` that runs at the start of each document, in every frame, in the page's own content world: rrweb is loaded by a `<script>` element of the page and runs there. `WKWebView` cannot limit a script to some origins, so the script first compares its document's origin with `allowedOrigins` and does nothing in any other document.
3. The bridge is two script message handlers that the SDK adds to the web view's `WKUserContentController`, named `rrmobileBridge` and `rrmobileEvents`. WebKit tells the SDK the origin of the frame each message comes from, which a page cannot forge. The SDK drops every message from an origin that is not listed, and accepts events only from the top frame.
4. The page sends its events and errors to `rrmobileEvents`, which answers nothing. The SDK never evaluates JavaScript in a page. To tell a page that a recording started or stopped, it answers a message: the script asks `rrmobileBridge` what to do when its document starts and after each answer, and the SDK answers when it has something to say. That handler is a `WKScriptMessageHandlerWithReply`.
5. The SDK answers a frame of another listed origin with the options only while the top frame's page is recorded, and only when every page around the frame is of a listed origin: a frame's rrweb hands its events to the page around it. The script reads those origins from `location.ancestorOrigins`, which WebKit fills in, and does nothing in a frame that has a page of another origin around it. A frame of the page's own origin sends no message: it follows the script of the page around it, whose rrweb records it.
6. Neither the script nor the handlers replace the app's navigation delegate or UI delegate.
7. Web views that share a `WKWebViewConfiguration` share its content controller. The SDK adds its handlers to a content controller once, and one script that lists the origins of all its recorded web views. Each web view's messages are still held to its own list, so a web view records only the origins it lists.
8. WebKit takes all user scripts off a content controller or none. When the SDK stops recording a web view, it takes all of them off and adds the app's own again, in their order. It takes its handlers off when no web view of that content controller is recorded any more. An app that takes all scripts off a content controller takes the SDK's off too, until the SDK next reads the screen: it then adds its script again, so the next page is recorded. An app that takes all message handlers off takes the SDK's off for good.
9. Each time the SDK looks at the UI, it reads the URL of each recorded web view. A URL whose origin is not listed means the page left. From then until a page of a listed origin starts in the web view, or its URL has a listed origin again, the SDK takes no event from it, so a page that is still on the screen while the next one loads does not come back into the recording.
10. A web view that is let go of left, as one that is destroyed does on Android. The SDK holds a recorded web view weakly.
11. A recorded web view inside a blocked view is not recorded: it is inside the placeholder, and the SDK drops its page's events. The block is `rrBlock()` around it in SwiftUI, or a `blockSelector` that matches the identifier of a view around it. The events of a web view wait until a reading of the UI has said whether it is blocked, at most 2,000 of them.
12. `RRWebView` is a `WKWebView` that records its own pages. Its initializer takes a `WebViewOptions`, and it is `open`, so an app can extend it. One that comes from a storyboard has no options and records nothing. `RecordedWebView` is a SwiftUI view that shows a `WKWebView` and records it. It takes `options`, and four closures: `factory` creates the web view, `onCreated` is called once its pages are recorded, where the app loads the first page, `update` is called when SwiftUI updates the view, and `onRelease` when SwiftUI lets go of it, after the recording of its pages stopped.
13. A page loaded from a string with no base URL, or from a file, has no origin that can be listed. An app gives such a page a base URL of a listed origin.
14. An error of a web view is reported as `RRMobileError.webView`: a call that cannot be followed, and what a page's script reports, such as a script that did not load. A page reports the same error once in a recording.
15. A regular expression reaches the page as its pattern and flags. The options of an `NSRegularExpression` that JavaScript has become flags: case insensitive `i`, anchors that match lines `m`, a dot that matches line separators `s`. Flags written at the very start of the pattern, such as `(?i)`, become flags too. Any other pattern that JavaScript cannot read masks the page ([Privacy in a page](/api/web-views#privacy-in-a-page), rule 5).
16. A `web` wireframe has the box of the `WKWebView`, and the SDK reads nothing inside it.
17. SwiftUI's own `WebView` of iOS 26 is not a `WKWebView` the app holds. It is not recorded, and stays a placeholder labelled `web`.

The example app's pages were replayed from simulators with iOS 17.5, 18.5 and 26.5, with rrweb loaded from its CDN: a page loaded from a string with a frame of its own origin, and https://example.com.

### Meta event

In the [meta event](/format/events#meta):

| Field             | Value on iOS                                                                              |
| ----------------- | ----------------------------------------------------------------------------------------- |
| `platform`        | `ios`. A guest's recording can name another: see [A guest](#a-guest), rule 10             |
| `toolkit`         | `swiftui` or `uikit`. See [UIKit screens](#the-toolkit), and [A guest](#a-guest), rule 11 |
| `appVersion`      | The app's `CFBundleShortVersionString`                                                    |
| `appBuild`        | The app's `CFBundleVersion`                                                               |
| `osVersion`       | The system version, such as `26.5`                                                        |
| `density`         | The screen's scale, such as `3`                                                           |
| `layoutDirection` | The layout direction of the key window                                                    |
| `fonts`           | See [Fonts](#fonts). Also without `includePii`                                            |
| `deviceModel`     | The hardware name, such as `iPhone17,1`. Only with `includePii`                           |
| `locale`          | The user's first preferred language. Also without `includePii`                            |

### Fonts

The meta event's [`fonts`](/format/events#fonts) names the font the device draws each family with. iOS draws its system font under private names, so the SDK records the names Apple publishes: `SF Pro` for `sans-serif`, `New York` for `serif` and `SF Mono` for `monospace`. iOS has no system font for `cursive`, which is left out.

### Plugin context

The `context` a [record plugin](/api/plugins#observer) receives is the `UIApplication`.

### For the Kotlin Multiplatform SDK

Built for the [Kotlin Multiplatform SDK](/platforms/kmp), with the [entry for a guest](#a-guest). [Feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios) has the rules.

1. Kotlin on iOS can call Objective-C and not Swift. The two products gain a face that Objective-C can see: starting and stopping the recorder and the uploader, the calls of a running recording, `recordWebView` and the entry for a guest, with options and events as dictionaries.
2. The face is not part of the API for apps. It MAY change in any release, and each of its calls does what the Swift call of the same name does.
3. An app with Compose Multiplatform screens adds this package itself. The Kotlin library does not hold it.
4. The face is part of the two products, and not a product of its own: such an app adds the package as any app does. Its classes have fixed names for Objective-C, and the Kotlin library finds them by those names when it runs.
5. The face over the API for apps came first. The entry for a guest was added to the face in a second step.
6. The face is one protocol and one class in each product: `RRMobileRecordFace` and its class `RRMobileRecordFaceImpl`, and `RRMobileUploadFace` and `RRMobileUploadFaceImpl`, by their Objective-C names. In Swift they are behind `@_spi(Face)`, so an app that imports the module does not see them.
7. Options cross as a dictionary of the options that are data, by their names. A regular expression is a dictionary with `pattern` and `flags`, where `i` ignores case and `m` matches `^` and `$` at each line. One that `NSRegularExpression` does not take is reported to `errorHandler` and written to the log, without the pattern, and one that matches everything stands in its place: it cannot say what is safe to record. An option the dictionary does not hold keeps its default.
8. `errorHandler`, `emit` and the caller's event processor, `process`, are blocks. `process` is called as the [event processor](/api/plugins#event-processor) of one more plugin, after the app's own: it gets each event as a dictionary and answers with the event to deliver, or with nothing to keep the one it was given. An answer that is no event is reported, and the event is kept. An error crosses as its text. An event crosses as a dictionary with `type`, `data` and `timestamp`, where a whole number is an integer and `null` is `NSNull`; the uploader's `emit` also gets the event's place in the recording.
9. `record` returns the block that stops the recording, or nothing when no recording was started. `record` and the uploader's `start` called off the main thread report that and start nothing, as the Swift calls do.
10. Each face has a number, `face`, which grows when a call changes in a way an older caller cannot use. It is 1: no release held the face before the entry for a guest was on it.
11. The recorder's face has the entry for a guest. `join` takes the traits as a dictionary, with `label` and `hostRecordsTouches`, and two blocks, for `recordingChanged` and `treeWanted`. It returns the guest as an object of the protocol `RRMobileGuestFace`: `idBase`, `recording`, `setView`, `tree`, `change`, `setNativeViews`, `plugin` and `leave`. A wireframe and an event's data cross as dictionaries, and a native view as a dictionary with `id`, `view`, `ignore` and, when a marker says so, `mask`. The options a guest is handed have texts as their keys, also where Swift has numbers.
12. The face does not have the calls of the entry for a web view inside a guest's view (rules 18 and 19 of [A guest](#a-guest)). A web view in a Compose screen is recorded when the app hands it to `recordWebView`.
13. `starting` on the recorder's face is `GuestHost.starting(platform:appVersion:appBuild:_:)`: it runs the block that starts the recording.

### Private structure and the App Store

1. The SDK MUST NOT call a private function or a private selector, and MUST NOT link a private framework.
2. It reads the stored properties of SwiftUI's own objects by name ([How a screen is read](#how-a-screen-is-read)), knows a few of UIKit's own views by the name of their class ([Blur](#blur), rule 10, [Controls](#controls), rules 5, 6, 14 and 17, [Inputs](#inputs), rules 7 and 8, and [Scrolling](#scrolling), rule 5), reads the display list of a hosting view of UIKit's ([How a screen is read](#how-a-screen-is-read), rule 4), reads one stored field of the Sign in with Apple button by name, knows the content view of a table cell by the name of its class ([UIKit screens](#layers-an-app-adds), rule 1), and reads what a drawing of SwiftUI's renderer says about itself in its `debugDescription` ([Text](#text), rule 10). Those names, and the form of that description, can change with any release of iOS. The SDK is tested on each release before it says it supports it.
3. The package carries a privacy manifest that says what the SDK reads and that it tracks no one.

## Name and package

The project's name is `rrmobile`, and the iOS SDK's names are these:

| Part     | Product and module | Type             | XCFramework                  |
| -------- | ------------------ | ---------------- | ---------------------------- |
| Recorder | `RRMobileRecord`   | `RRMobile`       | `RRMobileRecord.xcframework` |
| Uploader | `RRMobileUpload`   | `RRMobileUpload` | `RRMobileUpload.xcframework` |

1. The SDK is one Swift package, added from this repo, `https://github.com/rrmobile-io/rrmobile`, with Swift Package Manager. Its identity is `rrmobile`. It is not published to CocoaPods.
2. A release is a plain version tag on `main`. Each release also has the two XCFrameworks on its GitHub release, built for iOS devices and the simulator, for distribution. They are not signed.
3. The recorder and the uploader have one version number and are released together. The first version, `0.1.0`, was released on 2026-12-19, before the device check ([open question 1](/open-questions)), which is still to be done.
4. An app whose own type has the name of one of the SDK's names the SDK's by its module, such as `RRMobileRecord.Event`.
5. The example app uses the SDK by local path, never a published version.

## To be decided

- **Whether the reading works on a device as it does on the simulator.** The prototype ran on simulators only ([open question 1](/open-questions)).
- Whether App Review accepts an app whose SDK reads SwiftUI's private structure by reflection. It is no private API call, but it is not public API either. It is not known until an app with the SDK has been reviewed.
- A symbol in a `UIImageView` that was given colors of its own, such as palette colors ([Images](#images), rule 6). UIKit draws it in those colors, and the prototype recorded it in the view's tint color. Nothing public that the prototype tried tells such a symbol from a plain one.
- How much the pictures add to a recording. A screen with 30 icons adds about 45,000 characters to each full snapshot. Sending each picture once is not planned yet ([feature 005](/features/005-small-one-color-pictures)).
- The tab bar ([Controls](#controls), rules 14 and 15):
  - The color of the lens on the chosen item is the SDK's own. It was compared with the screen of an iPhone simulator on iOS 26.5, over a light and a dark page.
  - While the lens moves from one item to another, an item is chosen in the recording from the moment its middle is inside the lens. UIKit shows part of each copy on the way.
  - The tab bar of an iPad, which lies at the top from iOS 18, and a tab bar that has become smaller while the page scrolls, were not compared with a screen.
  - The gray of a picture that is drawn through a vibrancy effect with no label beside it was measured in a tab bar only.
- What SwiftUI hands its renderer as a drawing on iOS 26 where iOS 17 and 18 give a text or a path: in a toolbar, a text with letter spacing and a symbol with more than one layer. The symbol is a placeholder labelled `drawing` there. The text is read as a drawn text ([Text](#text), rules 10 to 15), which was not compared with the screen.
- A shape in a toolbar of iOS 26 whose color the display list does not give as it is on the screen: the first build recorded an orange badge as white.
- Whether a control an app draws itself can be recorded as a control ([Controls](#controls), rule 3), and which views are `select` inputs.
- Whether iOS 17 and 18 ever keep an item of a lazy stack in the display list to use it again ([How a screen is read](#how-a-screen-is-read), rule 9). The mark found on iOS 26.5 is a bit that does not fit the 8 bits those releases keep. The example app's shop was scrolled down and back on simulators of both, and no such item was recorded.
- How much a change of screen sends. The snapshot for the new name is read while both screens are on the screen ([Screen names](#screen-names), rule 7): about 80,000 characters for a push from the example shop's home, whose own snapshot is 36,000. The new screen is no longer sent a second time after it ([UIKit views](#uikit-views), rule 2). A view of UIKit's that is given a look of its own while a screen moves, such as an opacity, would still change the parent of what it holds; no check has seen one.
- Whether a marker can cost less than two views ([Markers](#markers), rule 1), and whether SwiftUI ever puts the two into different lists (rule 8).
- What a UIKit view draws in `draw(_:)`, as shapes rather than a placeholder ([Drawing in code](#drawing-in-code)). Core Graphics could draw into a context of the SDK's own that writes each call down.
- A layer an app adds to a view of UIKit's own, such as a gradient inside a `UIStackView` or a button. It is not recorded ([Layers an app adds](#layers-an-app-adds), rule 1), and the SDK does not tell it from the layers UIKit adds there.
- A picture in full color that an app shows in place of a network picture, while it loads or when it failed. It is recorded with the marker's URL ([Image URLs](#image-urls), rule 4), so the replay shows the network picture there.
- Whether a text laid out again breaks its lines where the screen did ([Text](#text), rule 5).
- Whether a text is cut on a device, and in a font that is not the system's, where the simulator cut it ([Text](#text), rule 6). On iOS 17 and 18 SwiftUI does not say whether it cut a text, so a text the layout here gives a line more than the screen did would be recorded as cut.
- A text on several lines that is cut at its start or in its middle: the last line is taken to hold the end of the text, and no screen was compared with it.
- Letters that moved closer in a text cut at its start or in its middle, in a text on several lines, and in a `UILabel` (`allowsDefaultTighteningForTruncation`): the text is recorded as if they had not moved. A `UILabel` on more than one line that shrinks its text is recorded at the size of its font.
- The look the SDK gives a segmented control and the Sign in with Apple button ([Controls](#controls), rules 5 and 6) is the SDK's own choice of colors and sizes. Those of the segmented control were measured on the screen of the example app, in the simulator on iOS 17.5, 18.5 and 26.5, in the light and the dark appearance. Those of the button were measured on iOS 26.5 in the light appearance, at a height of 44 points. Not compared: the soft shadow around the selected segment, a segment while it is pressed, a segmented control with colors of its own or of another height than 32 points, and a button of another height. The title of the button is in the middle, where the screen shows the logo and the title together, so it sits about 8 points to the left of its place on the screen.
- The look the SDK gives a switch, a slider and a stepper before iOS 26, and a color well ([Controls](#controls), rules 7 to 9 and 11), is the SDK's own choice of colors and sizes. They were measured on the screen of the example app in the simulator on iOS 18.5 in the light appearance. Not compared: the shadow under a thumb, a control with colors or pictures of its own (`setThumbImage`, `setMinimumTrackImage`, `setBackgroundImage`), a stepper button while it is pressed, a slider with a picture at each end (`minimumValueImage`), which is not recorded before iOS 26, and a slider that goes from the top to the bottom. The ring of a color well goes around on the screen and from the left to the right in the replay.
- A symbol in a `UIImageView` ([Images](#images), rule 6) is recorded over the whole box of the view. UIKit draws it at its own size inside that box, so the replay shows it larger than the screen did: the minus of a stepper before iOS 26, which is 13 points wide in a box of 18, is recorded wider and thicker.
- The wheel ([Controls](#controls), rule 10). Each row is recorded three times, once in each part of the wheel, and the parts clip them. A row is as low and as faint as the screen shows it, but its letters are not bent, and its fade is one opacity for the whole row. A date picker in the wheel style, with three columns, was compared with the screen on iOS 26.5 in the example app. A row away from the band is a little narrower on the screen than recorded, because its far edge is drawn smaller than its near one.
- A hosting view of UIKit's own ([How a screen is read](#how-a-screen-is-read), rule 4) was found in the stepper of iOS 26.5 only. Where else UIKit uses one was not looked for.
- What keeps its place in a scrolling view ([Scrolling](#scrolling), rules 3 and 4). Only a child of the scrolling view itself is looked at: a pinned header inside a group of SwiftUI's that has an effect of its own, such as an opacity, stays in the content. A child that moves at another speed than the content, such as a picture that scrolls half as fast, is moved with every reading as before. In the reading in which a header starts or stops being pinned it has moved part of the way, and is recorded once at a place between. Checked with the example app's two lists of 1,000 rows on iOS 26.5, scrolling down. A view that scrolls sideways was not checked.
- How a blur radius of SwiftUI and of a layer converts to the format's `blur`. The SDK takes the radius as the standard deviation, for a shadow and for a [blur](#blur).
- The numbers the SDK chooses for a blur that UIKit does not describe ([Blur](#blur), rule 14). They were compared with the screen by eye on simulators, with the example app's screens only.
- Glass that UIKit turns dark over dark content, in a light window. It is recorded light ([Blur](#blur), rule 9). The title of a bar, which UIKit turns white there, was still recorded dark.
- A text that SwiftUI hands its renderer as a drawing ([Text](#text), rules 10 to 15):
  - A text in a script the SDK does not read, such as Arabic, Hebrew, Thai or Hindi, is still a placeholder labelled `drawing`. So is a text with a letter the font draws as two glyphs, or one whose glyphs are moved off their line.
  - An emoji in such a text is in the text, and SwiftUI also draws it as a picture of its own, which is a placeholder labelled `drawing` behind it.
  - The color of the quieter levels is made from white or black, not from what is behind the text. Over a picture or a color the screen shows another color. A view that an app sets to the other appearance than its window gets the color of the window's.
  - The description is asked for on the main thread, once for each drawing. What it costs on a screen with many such texts, or with a `Canvas` that redraws, was not measured.
  - Whether App Review accepts reading a `debugDescription` of an object of Apple's was not asked.
- The edge of a scrolling view over a page that is not white or black ([Blur](#blur), rule 11), and an edge at the side of a scrolling view, as on an iPad.
- Web views ([Web views](#web-views)):
  - SwiftUI's own `WebView` of iOS 26 is not recorded (rule 17).
  - A frame of another listed origin (rule 5) was not run on iOS. The tests have a frame of the page's own origin and a frame of no listed origin.
  - A page that is zoomed, by two fingers or by iOS when an input with small text gets the focus, is replayed at its own size. rrweb records no zoom, and the SDK does not read the web view's.
  - A web view that lies under a bar or the home indicator lays its page out in the part that is not covered. The `web` wireframe has the whole box (rule 16), so a page that sizes itself by the height of its viewport is replayed a few points off.
  - A web view that is no longer blocked, or whose URL is listed again after a link that did not load, has no snapshot in the recording to build on: the SDK asks a page for none ([feature spec 004](/feature-specs/004-web-views), rule 10). Its page is replayed from its next snapshot, which is its next checkout or its next page.
  - An app that has a message handler named `rrmobileBridge` or `rrmobileEvents` of its own cannot record that web view. WebKit does not say which names are taken, and stops the app when a name is added twice.
- An app with more than one scene, as on an iPad: which one is recorded.
- Whether the API has an Objective-C form. Today it is Swift only.
- The rules for an app's own UIKit screens: markers, and what a view draws in `draw(_:)`.
- Progress ([Controls](#controls), rules 12 and 13). The bar and the spinner were compared with the screen in the example app on iOS 18.5 and 26.5, and are covered by tests on iOS 17.5.
  - The numbers of a spinner's spokes are the SDK's own, measured on UIKit's pictures once. A release of iOS that draws another spinner needs new ones.
  - UIKit turns a spinner in eight steps a second, and the replay turns it smoothly, once every 1.5 seconds.
  - The filled part of a bar is a little lighter at its top than at its bottom on the screen. It is recorded in one color.
  - A bar that the app made taller than UIKit's own was not compared with the screen.
  - A bar that the app animates to a new value is recorded at that value at once. A `UIProgressView` that follows a `Progress` object was not checked.
- The performance budget ([open question 5](/open-questions)). Reading by reflection costs time on the main thread: about 20 to 25 microseconds for each item on a simulator, and 6 to 15 ms for a whole screen of the example app's shop, ten times a second while it scrolls. Reading only the hosting views that drew is not built.
