---
title: Compose Multiplatform on the web
description: A Compose Multiplatform app on the web is recorded with rrweb, and its canvas, which rrweb sees as an empty box, is replayed with its texts, controls and shapes.
status: draft
platforms: [kmp]
---

# Compose Multiplatform on the web

On the web, a Compose Multiplatform app draws on a canvas in a page. rrweb records pages, and it records that canvas as an empty box. With the Kotlin Multiplatform SDK the same rrweb recording also holds what the canvas shows. Its rules are in its spec, `specs/feature-specs/015-compose-multiplatform-on-the-web.md`.

**This feature is planned, not built.**

## How it works

rrweb stays the recorder. It records the page, the mouse and everything else it records on any website. The Kotlin Multiplatform SDK adds the canvas:

1. It reads the Compose screen from inside the app, as it does on iOS and the desktop.
2. It masks what must be masked.
3. The rrmobile converter, running in the browser, turns that into rrweb events.
4. Those events go into rrweb's recording, between rrweb's own, at the place of the canvas.

The result is a plain rrweb recording. It plays in rrweb's player as it is, and no picture of the canvas is ever taken.

## Set it up

Start the recording from Kotlin, in the web app's own code. This starts rrweb for the whole page:

```kotlin
val stop = RRMobile.record(options) { event, _ -> send(event) }
```

The app sends the events the way it sends rrweb's events today. There is no rrmobile uploader on the web.

## What a replay shows

- The page, as rrweb records it, with the Compose screen where the canvas is.
- The mouse, clicks, touches and scrolling, recorded by rrweb.
- HTML the app lays over the canvas, recorded by rrweb as HTML.

## Privacy

The options and the markers given in Kotlin hold for the canvas: `rrMask()`, `rrBlock()` and the others, and typed text is masked unless the app unmasks it. The HTML of the page follows rrweb's own options, such as its classes for blocking and masking.

## Limits

- Until the canvas has joined the recording, it is an empty box.
- The recording must be started from Kotlin. On a page that starts rrweb itself, in JavaScript, the canvas stays an empty box.
- rrmobile's selectors and keywords name Compose views, and rrweb's name HTML elements. Neither reaches the other's part of the page.
- A Kotlin function that changes events before they are delivered is not called on the web.
- A web app built with HTML needs rrweb only.
