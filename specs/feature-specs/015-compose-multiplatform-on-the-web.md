---
title: "015: Compose Multiplatform on the web"
description: On the web rrweb records the page, and the Kotlin Multiplatform SDK adds the Compose canvas to that recording, by reading it into wireframes that the converter turns into rrweb events in the browser.
status: draft
platforms: [kmp]
---

# 015: Compose Multiplatform on the web

The rules of [Compose Multiplatform on the web](/features/015-compose-multiplatform-on-the-web), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 015, rule 3".

## Purpose

A Compose Multiplatform app on the web is a page with a canvas that Compose draws on. rrweb records a page, and records such a canvas as one empty element: what Compose draws is pixels to it. The project owner chose that rrweb stays the recorder there, and that the Kotlin Multiplatform SDK's work is to put the right events into its recording ([decision 0033](/architecture/decisions/0033-the-kotlin-multiplatform-sdk)). These rules say how. Nothing of it is built, and how the events enter rrweb's stream is [open question 13](/open-questions#kotlin-multiplatform).

## Behavior

### The host and its guest

1. On the web rrweb is the host. It records the page, makes every event and calls `emit`. The Kotlin Multiplatform SDK is its guest, and MUST NOT make a recording of its own there.
2. The guest reads the Compose canvas into wireframes, by [feature spec 013](/feature-specs/013-compose-multiplatform-screens), and masks them before anything else is done with them.
3. The [converter](/format/rrweb-mapping) turns the wireframes into rrweb events, in the browser. The SDK MUST NOT hold a second way to make rrweb events from wireframes: the converter is the only one.
4. The converted events go into rrweb's stream, so that a replay shows the canvas's content where the canvas is on the page, at its size, over what is behind it and under what the page lays over it.
5. A recording made on the web is an rrweb recording. A player plays it with no converter, and it holds no event in the wireframe format.
6. The pipeline keeps the picture rule: no pixel of the canvas is read, and rrweb's own recording of canvases is not turned on by the SDK.

### What is converted

7. The guest's first reading is converted as a full snapshot's content, and each later reading as what changed: the converter is given events in the wireframe format, a full snapshot first and then UI changes, scrolls and inputs, as an SDK on another platform would emit them.
8. The guest hands over the whole canvas again when rrweb takes a full snapshot.
9. The node IDs of the converted content MUST NOT meet rrweb's own node IDs, and MUST stay the same for a wireframe for as long as its wireframe ID does.
10. Scrolling inside the canvas and what a user types into a Compose text field are found by the reading and converted. Typed text keeps the masking of the [privacy](/api/privacy) rules before it is converted.

### Starting and joining

11. `RRMobile.record(options, emit)` in Kotlin starts rrweb and joins. `emit` receives rrweb's events, each as an `Event` with rrweb's `type`, `data` and `timestamp`.
12. A page that started rrweb itself, in JavaScript, joins from Kotlin with `RRMobile.attach(options)`. `attach` MAY be called before rrweb starts, where the SDK can tell that it started.
13. With `attach`, the SDK uses the rrweb the page started. It MUST NOT start a second copy.
14. Until the canvas has joined, it is the empty element rrweb records. The SDK adds nothing in its place.
15. The handle that `record` returns stops rrweb. The handle that `attach` returns only leaves: rrweb goes on, and the canvas is empty in the recording from then on.

### Options

16. The options given in Kotlin hold for the canvas, all of them: the markers, the selectors, the keywords and patterns, the functions and the sampling of what the reader reads.
17. When Kotlin starts rrweb, the options that mean the same in rrweb are handed to it for the page: the checkouts, the sampling, `maskAllInputs` and `maskInputOptions`, and `errorHandler`. A selector, a keyword and a pattern of rrmobile's are not: rrweb's selectors are CSS and name HTML elements.
18. A page that needs rrweb's own options for its HTML starts rrweb itself, and Kotlin attaches.
19. A Kotlin `eventProcessor` and a Kotlin plugin are not handed to rrweb in v1, and are reported to `errorHandler` once.

### What rrweb records itself

20. The mouse, the touches, the scrolling of the page, its size and its address are rrweb's. The guest records no pointer. A click on the canvas is rrweb's click on the canvas element, at its place on the page.
21. An HTML element the app lays over the canvas, and a frame, are part of the page. rrweb records them by its own rules and options, and this SDK's markers do not reach them.
22. The meta event is rrweb's. It has no `platform` and none of rrmobile's fields.

### The calls

23. `addCustomEvent` and `takeFullSnapshot` are rrweb's calls of the same names.
24. `setScreenName` and `addAnnotation`, which rrweb does not have, add to rrweb's stream the events the converter makes of a screen change and of an annotation.
25. There is no uploader on the web. The app sends what `emit` receives, or what the page's own rrweb client receives.

### Packages

26. The artifact `recorder` depends on rrweb's npm package, and `compose` on the converter's npm package, `@rrmobile/converter`. This is the one place where an SDK imports the converter.
27. Each dependency is a range of versions that starts at the lowest one the release was tested with. The exact versions are in the app's own lock file.
28. With a version of rrweb or of the converter that the SDK cannot work with, `record` and `attach` report it to `errorHandler`, and the canvas does not join.

## Format and API

- The wireframe format is not changed. On the web it does not leave the browser.
- [Kotlin Multiplatform](/platforms/kmp#web): `record` and `attach` on the web.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): on the web every option that reaches rrweb is rrweb's own.
- The converter gains a way to be given wireframe events one at a time and to answer with rrweb events whose node IDs the caller keeps apart from another recording's. Its spec says how when the web target is built.

## Errors and edge cases

- rrweb is not on the page, or the page's copy cannot be found: `attach` reports it once, and nothing is added.
- A reading or a conversion that fails is reported and tried again with the next frame. After five failures in a row the guest leaves, and the canvas is empty in the recording.
- The page takes the canvas out, or puts it back: the guest follows the element rrweb recorded, and hands over the whole canvas again when it returns.
- Two Compose canvases on one page are two guests, each in its own element.
- A canvas inside a frame of another origin: rrweb's rules for frames hold, and the guest joins the rrweb of its own frame.
- The page is hidden: Compose draws no frame, and nothing is read.
- A long conversion on the one thread a page has delays a frame. The first build measures it.

## Out of scope

- A web app built with HTML, which rrweb records alone.
- Kotlin/JS, until [open question 12](/open-questions#kotlin-multiplatform) is answered.
- Sending a recording: rrweb leaves it to the page, and so does this SDK.
- Recording the canvas as pictures ([principle 2](/principles)).

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given the example app on the web started with `RRMobile.record`, `emit` receives rrweb's meta event and full snapshot first, and the full snapshot holds the canvas element with the screen's content inside or over it.
- [ ] Given that recording in rrweb's player, with no converter, the screen's texts and buttons are shown where the canvas showed them.
- [ ] Given a text that changes in the canvas, the stream gains one rrweb mutation, and nothing for a frame that changed nothing.
- [ ] Given a page that started rrweb in JavaScript and then `RRMobile.attach()`, the same stream gains the canvas's content, and no second rrweb is started.
- [ ] Given a password typed into a Compose text field, no event holds it.
- [ ] Given `rrBlock()` on a node, the stream holds an empty box at its place.
- [ ] Given a click on a Compose button, the stream holds rrweb's own mouse events at that place, and none made by this SDK.
- [ ] Given an HTML element over the canvas, rrweb's snapshot holds it as the element it is.
- [ ] Given the recording, no event holds a picture of the canvas.
