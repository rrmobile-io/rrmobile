---
title: "015: Compose Multiplatform on the web"
description: On the web rrweb records the page, and the Kotlin Multiplatform SDK adds the Compose canvas to that recording through a record plugin of rrweb's, by reading it into wireframes that the converter turns into rrweb events in the browser.
status: draft
platforms: [kmp]
---

# 015: Compose Multiplatform on the web

The rules of [Compose Multiplatform on the web](/features/015-compose-multiplatform-on-the-web), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 015, rule 3".

## Purpose

A Compose Multiplatform app on the web is a page with a canvas that Compose draws on. rrweb records a page, and records such a canvas as one empty element: what Compose draws is pixels to it. The project owner chose that rrweb stays the recorder there, and that the Kotlin Multiplatform SDK's work is to put the right events into its recording ([decision 0033](/architecture/decisions/0033-the-kotlin-multiplatform-sdk)). These rules say how. Nothing of it is built.

A prototype with rrweb 2.4.0 and the converter in a page tried four ways to add the content. The owner first chose to put events between rrweb's own through the `emit` the SDK holds. That way does not work with rrweb's browser client, which starts rrweb itself with an `emit` of its own and takes no event made elsewhere, and the owner wants a web app to send with that client. So the owner chose the fourth way: a record plugin of rrweb's. It works whoever starts rrweb. In the prototype it played in rrweb's own player, with the page's own changes around it, numbered by a second plugin as the browser client numbers events, and with no warning.

## Behavior

### The host and its guest

1. On the web rrweb is the host. It records the page and makes its events. The Kotlin Multiplatform SDK is its guest, and MUST NOT make a recording of its own there.
2. The guest reads the Compose canvas into wireframes, by [feature spec 013](/feature-specs/013-compose-multiplatform-screens), and masks them before anything else is done with them.
3. The [converter](/format/rrweb-mapping) turns the wireframes into rrweb events, in the browser. The SDK MUST NOT hold a second way to make rrweb events from wireframes: the converter is the only one.
4. The guest's events enter rrweb's recording through a [record plugin](/api/plugins) of rrweb's, `composePlugin()`, which the converter's npm package holds. The guest hands the plugin a converted event. rrweb wraps it as a plugin event with its own clock, and the plugin's `eventProcessor` turns that plugin event into the event it carries, before `emit` receives it. No plugin event of the guest's reaches `emit`.
5. The plugin changes no event of rrweb's. It reads them as they pass, to follow the canvas and rrweb's full snapshots.
6. A replay shows the canvas's content where the canvas is on the page, at its size, over what is behind it and under what the page lays over it.
7. A recording made on the web is an rrweb recording. A player plays it with no converter, no plugin and no style of its own, and it holds no event in the wireframe format.
8. The pipeline keeps the picture rule: no pixel of the canvas is read. The SDK does not turn on rrweb's own recording of canvases or of image data, and its options for rrweb hold neither (rule 34).

### What is added to the stream

9. The guest's first reading is converted as a full snapshot's content, and each later reading as what changed: the converter is given events in the wireframe format, a full snapshot first and then UI changes, scrolls and inputs, as an SDK on another platform would emit them.
10. A full snapshot's content enters the stream as one UI change of rrweb's. It adds one element of the guest's directly after the canvas in the canvas's parent, at the canvas's place and size, and the converted elements inside it. rrweb adds each node by itself, so each element is an add of its own, a parent before what is inside it.
11. The converter's style sheet goes in with the content. Its rules MUST hold only inside the guest's element, so that they change nothing of the page.
12. Each later converted event enters the stream as it is, with its node IDs moved (rule 14).
13. rrweb's full snapshot holds the page, and nothing the guest added. The plugin sees each full snapshot of rrweb's as it passes, the first one and each checkout. After each, the guest adds the whole canvas again (rule 10), from a new reading.
14. The node IDs of the converted content MUST NOT meet rrweb's own, which count up from 1. The guest moves every converted ID up by one fixed amount that rrweb's IDs do not reach; the prototype used 2^42. A wireframe keeps its node ID for as long as it keeps its wireframe ID.
15. The guest needs the node IDs rrweb gave the canvas and its parent. It learns them from rrweb's own events as they pass the plugin, so that it does not need the page's copy of rrweb. How is settled by the first build ([Kotlin Multiplatform](/platforms/kmp#to-be-decided)).
16. Scrolling inside the canvas and what a user types into a Compose text field are found by the reading and converted. Typed text keeps the masking of the [privacy](/api/privacy) rules before it is converted.
17. rrweb counts the guest's events as plugin events. They do not count toward `checkoutEveryNth`.

### Starting

18. There are three ways to start, and the canvas is recorded in each:
    - `RRMobile.record(options, web, emit)` in Kotlin starts rrweb with the plugin, and joins.
    - `RRMobileUploader.start(options, web)` in Kotlin starts rrweb's browser client with the plugin, and joins (rules 43 to 47).
    - The page's JavaScript starts rrweb, or rrweb's browser client, with `composePlugin()` among its `plugins`, and Kotlin joins with `RRMobile.attach(options)`.
19. `composePlugin()` is JavaScript and needs no Kotlin, so a page MAY start rrweb before the app's Kotlin code has loaded.
20. `attach` takes a `RecordOptions`, whose options hold for the canvas, and returns a handle that leaves the recording. It MAY be called before rrweb starts. The canvas joins when a running rrweb has the plugin and `attach` was called, and joins again each time rrweb starts anew, until the handle is called.
21. Until the canvas has joined, it is the empty element rrweb records. The SDK adds nothing in its place. A page with the plugin whose Kotlin never attaches gets no event from the plugin.
22. `attach` on a page whose rrweb has no plugin does nothing, and nothing is reported: the SDK cannot tell that page from one that has not started rrweb yet.
23. `emit` in Kotlin receives every event of the stream, rrweb's and the guest's, each as an `RRWebEvent`: rrweb's own JavaScript object under a Kotlin type, not copied. `type` and `timestamp` are readable in Kotlin, `data` is the JavaScript object, and `toJson()` writes the event as rrweb's JSON.
24. `recordAsFlow(options, web)` gives the same events as a flow, each with `isCheckout`.
25. The handle that `record` returns stops rrweb.
26. An app MUST NOT start rrweb twice. With `record` or `start` in Kotlin on a page whose JavaScript also starts rrweb, the page has two recorders, and what that costs was not tried.

### Options

27. The options given in Kotlin hold for the canvas, all of them: the markers, the selectors, the keywords and patterns, the functions and the sampling of what the reader reads.
28. When Kotlin starts rrweb, the options that mean the same in rrweb are handed to it for the page: the checkouts, `sampling` (`touchMove` as `mousemove`, `touchMoveCallback` as `mousemoveCallback`, `touchInteraction` and `touchInteractions` as `mouseInteraction`, `scroll` and `input`), `maskAllInputs`, `maskInputOptions` for the kinds rrweb has, and `errorHandler`.
29. A selector, a keyword and a pattern of rrmobile's are not handed to rrweb: rrweb's selectors are CSS and name HTML elements.
30. rrweb's own options for the HTML of the page are given in one of two ways, and an app MAY use either: as `WebOptions` in Kotlin when Kotlin starts rrweb (rules 31 to 34), or as rrweb's own options in JavaScript when the page starts rrweb (rule 35).
31. `WebOptions` has one property for each record option of rrweb's that is plain data and records no pixel: `blockClass`, `blockSelector`, `ignoreClass`, `ignoreSelector`, `maskTextClass`, `maskTextSelector`, `maskInputOptions` with rrweb's own keys, `slimDOMOptions`, `ignoreCSSAttributes`, `inlineStylesheet`, `recordDOM`, `recordCrossOriginIframes`, `recordAfter`, `userTriggeredOnInput`, `collectFonts` and `sampling.media`.
32. A property left out is left to rrweb, or to rrweb's browser client, which has defaults of its own. A class is given as its name; rrweb also takes a pattern there, which a page gives in JavaScript.
33. `WebOptions.maskInputOptions` is merged over what rule 28 hands over, key by key.
34. `WebOptions` holds none of these: the options that are functions (`maskInputFn`, `maskTextFn`, `hooks`, `packFn`, `keepIframeSrcFn`), rrweb's JavaScript `plugins`, the options that record pixels (`recordCanvas`, `inlineImages`, `dataURLOptions`, `sampling.canvas`), and `mousemoveWait`, which rrweb replaced with `sampling.mousemove`.
35. A page that starts rrweb in JavaScript gives rrweb's options there, as rrweb documents them. The SDK does not see them. The options of `attach` hold for the canvas, and those that are for rrweb, such as the checkouts, are not used.
36. A Kotlin `eventProcessor` and a Kotlin plugin are not handed to rrweb in v1, and are reported to `errorHandler` once.
37. With `recordDOM` set to `false`, rrweb records no page, and the guest adds nothing.

### What rrweb records itself

38. The mouse, the touches, the scrolling of the page, its size and its address are rrweb's. The guest records no pointer. A click on the canvas is rrweb's click on the canvas element, at its place on the page.
39. An HTML element the app lays over the canvas, and a frame, are part of the page. rrweb records them by its own rules and options, and this SDK's markers do not reach them.
40. The meta event is rrweb's. It has no `platform` and none of rrmobile's fields.

### The calls

41. `addCustomEvent`, `addAnnotation` and `setScreenName` add their events through the plugin, in every way of starting: a custom event and an annotation as rrweb's own events of those kinds, and a screen change as a meta event with the name as its `href` and the page's own width and height.
42. `takeFullSnapshot` is rrweb's call of the same name where Kotlin started rrweb. In a recording that the page started, the SDK cannot reach the page's rrweb: the page calls rrweb's own, and the Kotlin call reports to `errorHandler` once.

### Sending

43. rrmobile has no uploader of its own on the web. `RRMobileUploader.start(options, web)` starts rrweb's browser client, `@rrweb/browser-client`, with the plugin. The client starts rrweb, sends, keeps the queue and the recording ID and numbers the events, by its own rules and not by those of the [uploader page](/api/uploader).
44. `serverUrl`, `publicApiKey`, `meta` and `record.includePii` are handed to the client. `serverUrl` is required in Kotlin, as on every target: the client's own default is rrweb's service.
45. `sessionTimeout`, `maxQueueBytes`, `allowedRedirects` and `domain` are not used on the web: the client has no such option, and a browser decides about redirects itself. `UploaderOptions.emit` is not called on the web in v1, and is reported to `errorHandler` once.
46. The uploader's common calls are the client's calls of the same names. `getRecordingId` returns the empty text while the client has no ID.
47. An app that starts the browser client in JavaScript adds `composePlugin()` to its `plugins`, which the client hands to rrweb, and attaches from Kotlin (rule 18).

### Packages

48. The artifact `recorder` depends on rrweb's npm package, `compose` on the converter's npm package, `@rrmobile/converter`, and `uploader` on `@rrweb/browser-client`. This is the one place where an SDK imports the converter.
49. `composePlugin()` is part of the converter's package and holds no Kotlin. The converter still imports no SDK: the guest finds the plugin in the page, and hands it wireframe events.
50. Each dependency is a range of versions that starts at the lowest one the release was tested with. The exact versions are in the app's own lock file.
51. The plugin leans on a record plugin's `eventProcessor` returning an event of another type than it was given, which rrweb 2.4.0 allows and its guide does not promise. A release of this SDK names the versions of rrweb it was tested with. With a version of rrweb, of the browser client or of the converter that the SDK cannot work with, starting reports it to `errorHandler`, and the canvas does not join.

## Format and API

- The wireframe format is not changed. On the web it does not leave the browser.
- [Kotlin Multiplatform](/platforms/kmp#web): `record`, `attach`, `WebOptions`, `RRWebEvent` and the uploader on the web.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): on the web every option that reaches rrweb is rrweb's own.
- The converter answers a full snapshot with a whole page of its own. For a guest it gains a way to answer with the elements to put under a parent in another page, with node IDs moved by an amount the caller gives, and with a style sheet that holds only inside that parent. It also gains `composePlugin()`, the record plugin of rule 4. Its spec says how when the web target is built.
- The collector service of this repo, an internal tool, keeps a recording whose meta event has no `rrmobile` field as it is, with no conversion, so that the example app's web recording can be sent to it and replayed.

## Errors and edge cases

- A reading or a conversion that fails is reported and tried again with the next frame. After five failures in a row the guest leaves, and the canvas is empty in the recording.
- The page takes the canvas out, or puts it back: the guest follows the element rrweb recorded, and hands over the whole canvas again when it returns.
- Two Compose canvases on one page are two guests, each with an element of its own and a range of node IDs of its own.
- A canvas inside a frame of another origin: rrweb's rules for frames hold, and the guest joins the rrweb of its own frame.
- The page is hidden: Compose draws no frame, and nothing is read.
- A Compose canvas that fills the page: the guest's element is as large, and in a replay it covers what the page has behind the canvas, as the canvas does.
- A long conversion on the one thread a page has delays a frame. The first build measures it.
- A page that starts rrweb in JavaScript and turns `recordCanvas` on has rrweb record the pixels of every canvas, the Compose one included. The SDK cannot see or change the options of a page's rrweb. The guide says not to turn it on, and that the SDK never does.
- A later rrweb that no longer lets a plugin's `eventProcessor` change an event's type: the guest's events would reach `emit` as plugin events, which a player does not show. Rule 51 is the guard, and the SDK's tests run against each rrweb release it names.
- rrweb's browser client was read, in its source, and not run: that the client and the SDK's own import of rrweb are one copy in a page built by Kotlin's Gradle plugin, which `takeFullSnapshot` needs, is checked by the first build.

## Out of scope

- A web app built with HTML, which rrweb records alone.
- Kotlin/JS, until [open question 12](/open-questions#kotlin-multiplatform) is answered.
- An uploader of rrmobile's own on the web: rrweb's browser client sends.
- Recording the canvas as pictures ([principle 2](/principles)).

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given the example app on the web started with `RRMobile.record`, `emit` receives rrweb's meta event and full snapshot first, and then a UI change that adds the screen's content directly after the canvas element.
- [ ] Given that recording in rrweb's player, with no converter, the screen's texts and buttons are shown where the canvas showed them.
- [ ] Given the recording, it holds no plugin event of the SDK's.
- [ ] Given a text that changes in the canvas, the stream gains one rrweb mutation, and nothing for a frame that changed nothing.
- [ ] Given a checkout of rrweb's during the recording, the stream holds the screen's whole content again, right after rrweb's full snapshot.
- [ ] Given a text the page itself changes while the canvas changes, the replay shows both changes.
- [ ] Given a page whose JavaScript started rrweb with `composePlugin()` before Kotlin loaded, the canvas is an empty element until `RRMobile.attach` is called, and holds the screen's content after it.
- [ ] Given the example app started with `RRMobileUploader.start`, the collector service receives one rrweb recording from rrweb's browser client, numbered without a gap, and replays the screen.
- [ ] Given `WebOptions(blockClass = "private")` and an HTML element with that class over the canvas, rrweb records that element blocked.
- [ ] Given a Kotlin `emit`, each event's `type` and `timestamp` are readable in Kotlin, and `toJson()` is the event as rrweb made it.
- [ ] Given a password typed into a Compose text field, no event holds it.
- [ ] Given `rrBlock()` on a node, the stream holds an empty box at its place.
- [ ] Given a click on a Compose button, the stream holds rrweb's own mouse events at that place, and none made by this SDK.
- [ ] Given an HTML element over the canvas, rrweb's snapshot holds it as the element it is.
- [ ] Given the recording, no event holds a picture of the canvas.
