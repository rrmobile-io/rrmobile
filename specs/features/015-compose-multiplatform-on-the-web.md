---
title: Compose Multiplatform on the web
description: A Compose Multiplatform app on the web is recorded with rrweb, and its canvas, which rrweb sees as an empty box, is replayed with its texts, controls and shapes.
status: draft
platforms: [kmp]
---

# Compose Multiplatform on the web

On the web, a Compose Multiplatform app draws on a canvas in a page. rrweb records pages, and it records that canvas as an empty box. With the Kotlin Multiplatform SDK the same rrweb recording also holds what the canvas shows. Its rules are in its spec, `specs/feature-specs/015-compose-multiplatform-on-the-web.md`.

**This feature is released, from version 0.2.0 of the Kotlin Multiplatform SDK.** It was checked with the example app in a Chromium browser.

## How it works

rrweb stays the recorder. It records the page, the mouse and everything else it records on any website. The Kotlin Multiplatform SDK adds the canvas:

1. It reads the Compose screen from inside the app, as it does on iOS and the desktop.
2. It masks what must be masked.
3. The rrmobile converter, running in the browser, turns that into rrweb events.
4. Those events go into rrweb's recording through an rrweb plugin, between rrweb's own events, at the place of the canvas.

The result is a plain rrweb recording. It plays in rrweb's player as it is, and no picture of the canvas is ever taken.

## Set it up

There are three ways. Use one.

**Send with rrweb's browser client, from Kotlin.** This is the shortest way. It starts rrweb for the whole page and sends the recording:

```kotlin
RRMobileUpload.start(
    UploadOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
    ),
)
```

rrmobile has no uploader of its own on the web: this call starts `@rrweb/browser-client`, which sends, numbers the events and keeps the recording's ID.

**Record from Kotlin and send yourself.** `emit` receives every event of the page, rrweb's and the canvas's:

```kotlin
val stop = RRMobile.record(options) { event, _ -> send(event.toJson()) }
```

An event is rrweb's own object, not a copy. `event.type` and `event.timestamp` can be read in Kotlin, and `event.toJson()` is the event as rrweb wrote it.

**Start rrweb in the page's JavaScript.** Use this when the page already uses rrweb, or needs an rrweb option that Kotlin does not offer. Add the plugin where rrweb is started, and attach from Kotlin:

```js
import { record } from "@rrweb/record";
import { composePlugin } from "@rrmobile/convert";

record({ emit, blockClass: "private", plugins: [composePlugin()] });
```

```kotlin
val detach = RRMobile.attach(options)
```

The page can start rrweb before the app's Kotlin code has loaded. The canvas is an empty box in the recording until Kotlin attaches. It works the same with rrweb's browser client started in JavaScript, and with `record` from the package `rrweb`.

A page that gives rrweb its own `blockClass` gives the plugin the same name: `composePlugin({ blockClass: "private" })`.

## rrweb's options for the page

The options given in Kotlin, and the markers, are for the canvas. The HTML around it follows rrweb's own options. When Kotlin starts rrweb, give them as `WebOptions`:

```kotlin
RRMobile.record(options, WebOptions {
    blockClass = "private"
    maskTextSelector = ".name"
}) { event, _ -> send(event.toJson()) }
```

`WebOptions` has rrweb's options that are plain values: the classes and selectors for blocking, ignoring and masking, and the options for how the page is captured. An option that is a function, and rrweb's own plugins, are given in JavaScript, with the third way above.

## Changing events in Kotlin

`WebOptions.eventProcessor` is a function that changes each event in Kotlin before it is delivered or sent, rrweb's own events and the Compose screen's alike. It gets rrweb's event and gives one back:

```kotlin
RRMobile.record(options, WebOptions { eventProcessor = { event -> scrub(event) } }) { event, _ -> send(event.toJson()) }
```

It cannot drop an event, as in rrweb. If it throws, the error goes to `errorHandler` and the event is recorded as it was, so a function that takes data out of events must not fail. A page that starts rrweb in JavaScript gives rrweb its function there.

## What a replay shows

- The page, as rrweb records it, with the Compose screen where the canvas is.
- The mouse, clicks, touches and scrolling, recorded by rrweb.
- HTML the app lays over the canvas, recorded by rrweb as HTML.

## Privacy

The options and the markers given in Kotlin hold for the canvas: `rrMask()`, `rrBlock()` and the others, and typed text is masked unless the app unmasks it. The HTML of the page follows rrweb's own options, such as its classes for blocking and masking.

Compose keeps a hidden copy of the screen as HTML beside its canvas: every text, for screen readers, and a field that takes what the user types. rrweb would record that HTML as it is, masked or not. The plugin makes rrweb block it, and so does every way to start from Kotlin, so the recording holds the screen only as the SDK read and masked it. On a page with a Compose canvas, always give rrweb the plugin.

The SDK never turns on rrweb's recording of canvases or of image data, and `WebOptions` has no option for either. A page that starts rrweb itself should leave `recordCanvas` off: with it on, rrweb records the pixels of every canvas, the Compose one included.

## Limits

- Until the canvas has joined the recording, it is an empty box.
- Start rrweb once: from Kotlin, or in the page's JavaScript, not both.
- rrmobile's selectors and keywords name Compose views, and rrweb's name HTML elements. Neither reaches the other's part of the page.
- A Kotlin plugin's function that changes events before they are delivered is not called on the web. A Kotlin plugin that adds events of its own works: they are rrweb plugin events under its name.
- `RRMobile.takeFullSnapshot()` works where `RRMobile.record` started rrweb. In a recording that the page's JavaScript or `RRMobileUpload.start` started, a full snapshot is asked for with rrweb's own call.
- A page with more than one Compose canvas has each of them recorded, when each has an `RRMobileRoot`.
- After a recording stops and a new one starts, call `setScreenName` again.
- A web app built with HTML needs rrweb only.
