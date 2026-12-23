---
title: "015: Compose Multiplatform on the web"
description: On the web rrweb records the page, and the Kotlin Multiplatform SDK adds the Compose canvas to that recording, by reading it into wireframes that the converter turns into rrweb events in the browser.
status: draft
platforms: [kmp]
---

# 015: Compose Multiplatform on the web

The rules of [Compose Multiplatform on the web](/features/015-compose-multiplatform-on-the-web), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 015, rule 3".

## Purpose

A Compose Multiplatform app on the web is a page with a canvas that Compose draws on. rrweb records a page, and records such a canvas as one empty element: what Compose draws is pixels to it. The project owner chose that rrweb stays the recorder there, and that the Kotlin Multiplatform SDK's work is to put the right events into its recording ([decision 0033](/architecture/decisions/0033-the-kotlin-multiplatform-sdk)). These rules say how. Nothing of it is built. A prototype with rrweb 2.4.0 and the converter in a page tried three ways to add the content, and the owner chose this one: it played in rrweb's own player, with the page's own changes around it, and with no warning.

## Behavior

### The host and its guest

1. On the web rrweb is the host. It records the page and makes its events. The Kotlin Multiplatform SDK is its guest, and MUST NOT make a recording of its own there.
2. The guest reads the Compose canvas into wireframes, by [feature spec 013](/feature-specs/013-compose-multiplatform-screens), and masks them before anything else is done with them.
3. The [converter](/format/rrweb-mapping) turns the wireframes into rrweb events, in the browser. The SDK MUST NOT hold a second way to make rrweb events from wireframes: the converter is the only one.
4. The guest holds the `emit` that rrweb was started with. It passes rrweb's events on, and puts the converted events between them, in the order of their timestamps.
5. A replay shows the canvas's content where the canvas is on the page, at its size, over what is behind it and under what the page lays over it.
6. A recording made on the web is an rrweb recording. A player plays it with no converter, no plugin and no style of its own, and it holds no event in the wireframe format.
7. The pipeline keeps the picture rule: no pixel of the canvas is read, and rrweb's own recording of canvases is not turned on by the SDK.

### What is added to the stream

8. The guest's first reading is converted as a full snapshot's content, and each later reading as what changed: the converter is given events in the wireframe format, a full snapshot first and then UI changes, scrolls and inputs, as an SDK on another platform would emit them.
9. A full snapshot's content enters the stream as one UI change of rrweb's. It adds one element of the guest's directly after the canvas in the canvas's parent, at the canvas's place and size, and the converted elements inside it. rrweb adds each node by itself, so each element is an add of its own, a parent before what is inside it.
10. The converter's style sheet goes in with the content. Its rules MUST hold only inside the guest's element, so that they change nothing of the page.
11. Each later converted event enters the stream as it is, with its node IDs moved (rule 13).
12. rrweb's full snapshot holds the page, and nothing the guest added. After every full snapshot of rrweb's, the first one and each checkout, the guest adds the whole canvas again (rule 9), from a new reading.
13. The node IDs of the converted content MUST NOT meet rrweb's own, which count up from 1. The guest moves every converted ID up by one fixed amount that rrweb's IDs do not reach; the prototype used 2^42. A wireframe keeps its node ID for as long as it keeps its wireframe ID.
14. The guest asks rrweb for the node ID of the canvas's parent each time it adds the content, through the mirror rrweb publishes.
15. Scrolling inside the canvas and what a user types into a Compose text field are found by the reading and converted. Typed text keeps the masking of the [privacy](/api/privacy) rules before it is converted.

### Starting

16. `RRMobile.record(options, emit)` in Kotlin starts rrweb and joins. `emit` receives every event of the stream, rrweb's and the guest's, each as an `Event` with rrweb's `type`, `data` and `timestamp`.
17. Only `record` in Kotlin makes a recording that holds the canvas. There is no `attach` on the web. Where a page started rrweb itself, the SDK does not hold `emit`, and rrweb gives a page no other way to add a UI change to its stream: its custom events and its plugins add events of their own kind, which a player does not show.
18. Until the canvas has joined, it is the empty element rrweb records. The SDK adds nothing in its place.
19. The handle that `record` returns stops rrweb.

### Options

20. The options given in Kotlin hold for the canvas, all of them: the markers, the selectors, the keywords and patterns, the functions and the sampling of what the reader reads.
21. The options that mean the same in rrweb are handed to it for the page: the checkouts, the sampling, `maskAllInputs` and `maskInputOptions`, and `errorHandler`. A selector, a keyword and a pattern of rrmobile's are not: rrweb's selectors are CSS and name HTML elements.
22. How a page gives rrweb's own options for its HTML, such as its CSS selectors, is to be decided ([Kotlin Multiplatform](/platforms/kmp#to-be-decided)).
23. A Kotlin `eventProcessor` and a Kotlin plugin are not handed to rrweb in v1, and are reported to `errorHandler` once.

### What rrweb records itself

24. The mouse, the touches, the scrolling of the page, its size and its address are rrweb's. The guest records no pointer. A click on the canvas is rrweb's click on the canvas element, at its place on the page.
25. An HTML element the app lays over the canvas, and a frame, are part of the page. rrweb records them by its own rules and options, and this SDK's markers do not reach them.
26. The meta event is rrweb's. It has no `platform` and none of rrmobile's fields.

### The calls

27. `addCustomEvent` and `takeFullSnapshot` are rrweb's calls of the same names.
28. `setScreenName` and `addAnnotation`, which rrweb does not have, add to the stream the events the converter makes of a screen change and of an annotation.
29. There is no uploader on the web. The app sends what `emit` receives.

### Packages

30. The artifact `recorder` depends on rrweb's npm package, and `compose` on the converter's npm package, `@rrmobile/converter`. This is the one place where an SDK imports the converter.
31. Each dependency is a range of versions that starts at the lowest one the release was tested with. The exact versions are in the app's own lock file.
32. With a version of rrweb or of the converter that the SDK cannot work with, `record` reports it to `errorHandler`, and the canvas does not join.

## Format and API

- The wireframe format is not changed. On the web it does not leave the browser.
- [Kotlin Multiplatform](/platforms/kmp#web): `record` on the web.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): on the web every option that reaches rrweb is rrweb's own.
- The converter answers a full snapshot with a whole page of its own. For a guest it gains a way to answer with the elements to put under a parent in another page, with node IDs moved by an amount the caller gives, and with a style sheet that holds only inside that parent. Its spec says how when the web target is built.

## Errors and edge cases

- A page that also starts rrweb itself has two recorders. Only the one Kotlin started holds the canvas. What two recorders on one page cost was not tried.
- A reading or a conversion that fails is reported and tried again with the next frame. After five failures in a row the guest leaves, and the canvas is empty in the recording.
- The page takes the canvas out, or puts it back: the guest follows the element rrweb recorded, and hands over the whole canvas again when it returns.
- Two Compose canvases on one page are two guests, each with an element of its own and a range of node IDs of its own.
- A canvas inside a frame of another origin: rrweb's rules for frames hold, and the guest joins the rrweb of its own frame.
- The page is hidden: Compose draws no frame, and nothing is read.
- A Compose canvas that fills the page: the guest's element is as large, and in a replay it covers what the page has behind the canvas, as the canvas does.
- A long conversion on the one thread a page has delays a frame. The first build measures it.

## Out of scope

- A web app built with HTML, which rrweb records alone.
- Kotlin/JS, until [open question 12](/open-questions#kotlin-multiplatform) is answered.
- Sending a recording: rrweb leaves it to the page, and so does this SDK.
- Recording the canvas as pictures ([principle 2](/principles)).

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given the example app on the web started with `RRMobile.record`, `emit` receives rrweb's meta event and full snapshot first, and then a UI change that adds the screen's content directly after the canvas element.
- [ ] Given that recording in rrweb's player, with no converter, the screen's texts and buttons are shown where the canvas showed them.
- [ ] Given a text that changes in the canvas, the stream gains one rrweb mutation, and nothing for a frame that changed nothing.
- [ ] Given a checkout of rrweb's during the recording, the stream holds the screen's whole content again, right after rrweb's full snapshot.
- [ ] Given a text the page itself changes while the canvas changes, the replay shows both changes.
- [ ] Given a password typed into a Compose text field, no event holds it.
- [ ] Given `rrBlock()` on a node, the stream holds an empty box at its place.
- [ ] Given a click on a Compose button, the stream holds rrweb's own mouse events at that place, and none made by this SDK.
- [ ] Given an HTML element over the canvas, rrweb's snapshot holds it as the element it is.
- [ ] Given the recording, no event holds a picture of the canvas.
