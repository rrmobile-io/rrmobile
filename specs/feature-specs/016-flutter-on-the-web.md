---
title: "016: Flutter on the web"
description: On the web rrweb records the page, and the Flutter SDK adds what Flutter draws on its canvas to that recording, by reading it into wireframes that the converter turns into rrweb events in the browser.
status: draft
platforms: [flutter]
---

# 016: Flutter on the web

The rules of [Flutter on the web](/features/016-flutter-on-the-web), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 016, rule 3".

## Purpose

A Flutter app on the web is a page with a canvas that Flutter draws on. rrweb records a page, and records such a canvas as one empty element: what Flutter draws is pixels to it. Today the Flutter SDK makes the whole recording in Dart there, in the wireframe format, so the page around the canvas, the HTML inside a Flutter screen and the mouse are missing, and a page that already runs rrweb would be recorded twice. The project owner chose that rrweb is the recorder on the web, and that the Flutter SDK's work is to put the right events into its recording ([decision 0037](/architecture/decisions/0037-rrweb-records-a-flutter-app-on-the-web)).

Built and tested: the package's script, with the plugin and the frames; the Dart guest, which joins a recording that the page started (`RRMobile.attach`, rules 23 to 26) and hands over its layers; `RRMobileUploader.start` on the web, which starts rrweb and sends its events with `eventFormat` in the metadata (rules 22, 29 and 34 to 37); and the markers around HTML inside a Flutter screen (rules 17 and 18). The Android and iOS uploaders, which the React Native uploader uses, send `eventFormat` too, and the collector service reads it (rules 64 and 65). A script that the page lacks and the options do not name comes from a default address at an open CDN, with its integrity hash (rules 39 and 40): the project owner chose that on 2026-12-23, in place of copies in the package. Both defaults are built, and both files are at their addresses: a page with neither script, in an app that names none, is recorded through rrweb. Where a default cannot be loaded, `RRMobileUploader.start` makes the recording in Dart, as [feature spec 012](/feature-specs/012-flutter-on-android-and-ios), rule 51, says, which the project owner chose on 2026-12-23 over an error; a script that the options name and that cannot be loaded stays an error (rule 41). A screen's name adds nothing to rrweb's stream yet (rule 33). A prototype with the example app showed that a recording made this way plays in rrweb's player, and the project owner chose the way its events enter rrweb's stream from the three it tried: an rrweb record plugin (rules 43 to 49). A second prototype showed that a frame for each layer puts what Flutter draws over HTML over it in a replay, and the owner chose that over one frame (rules 50 to 58). The owner also chose how Flutter's own elements are kept out of a recording the page started, through the plugin (rules 59 to 63), and how a backend is told which events it receives, in the recording's metadata (rules 64 and 65).

## Behavior

### The host and its guest

1. On the web rrweb is the host. It records the page, makes every event, keeps the clock and calls `emit`. The Flutter recorder is its guest, and MUST NOT make events of its own in a host recording.
2. The guest reads the Flutter screen by [feature spec 011](/feature-specs/011-flutter-screens), masks what it read, and compares each reading with the one before it, as the guest of a native recorder does ([feature spec 012](/feature-specs/012-flutter-on-android-and-ios), rules 13 to 15). It hands over its whole subtree first, and then only what changed. A reading that changed nothing hands over nothing.
3. The guest MUST mask before anything else is done with a reading: no unmasked text, value or image address reaches the converter or rrweb ([Privacy](/api/privacy)).
4. The [converter](/format/rrweb-mapping) turns what the guest hands over into rrweb events, in the browser. The SDK MUST NOT hold a second way to make rrweb events from wireframes: the converter is the only one.
5. The converted events go into rrweb's stream (rules 43 to 58), so that a replay shows what Flutter drew where the Flutter view is on the page, at its size.
6. The node IDs of the converted content MUST NOT meet rrweb's own node IDs. Between two hand-overs of the whole subtree a wireframe keeps its node ID for as long as it keeps its wireframe ID. Each hand-over of the whole subtree MUST use node IDs that the recording has not used before: rrweb's player keeps the node it already has under an ID, with its old children.
7. A recording made this way is an rrweb recording. A player plays it with no converter, and it holds no event in the wireframe format.
8. The guest hands over its whole subtree again when rrweb takes a full snapshot, and when the Flutter view comes back to the page after it was taken out. It answers from the subtree it already holds, and does not wait for the next frame: until it has answered, a replay shows nothing where Flutter is.

### Flutter's own elements

9. Flutter keeps elements of its own in the page. Three kinds hold what the guest records already, or what must not be recorded: the canvases Flutter draws on, the input Flutter types into, which holds what the user typed as it is, and the elements Flutter writes for accessibility, which hold the screen's texts as they are.
10. The SDK MUST keep each of the three out of rrweb's recording: rrweb records nothing inside them, no change to them and no input of theirs. This also keeps the picture rule where a page turned on rrweb's recording of canvases: no pixel of Flutter's canvas is recorded ([principle 2](/principles)).
11. The SDK keeps them out from the moment the Flutter engine starts in a page whose app has the package, before the app attaches and before any recording, and it goes on after the guest leaves. A page's own rrweb that records before `attach` MUST NOT receive what a user types into a Flutter field. Rules 59 to 63 say how, and where the SDK cannot.
12. Where the SDK cannot tell Flutter's own elements apart, as with a version of Flutter that changed them, it keeps the whole Flutter view out of rrweb's recording. The HTML inside the Flutter screen is then not recorded either (rule 15), which is reported to `errorHandler` once.
13. What a user types into a Flutter text field is found by the guest's reading, masked by the [privacy](/api/privacy) rules, and converted.
14. The SDK MUST NOT turn on rrweb's recording of canvases.

### HTML inside a Flutter screen

15. An `HtmlElementView` is an element of the page. rrweb records it as the HTML it is, by its own rules and options: a frame, a video, a map. The guest reads nothing inside it and makes an empty `view` wireframe at its box.
16. A replay shows the HTML at its place among what Flutter drew: over what Flutter drew under it, and under what Flutter drew over it.
17. The markers around it in Dart reach it, and the selectors of the options as they reach any widget. An HTML view inside a blocked widget is not recorded. The texts and typed values of one inside a masked widget are recorded as stars. What is typed into one inside an ignored widget is not recorded. `RRUnmask` does not reach it: rrweb has no mark that unmasks. The guest says what it read on Flutter's own element for the view, `flt-platform-view`: the attribute `data-rrmobile-html` with the value `open` once it has read the markers and none blocks the view, `data-rrmobile-mask` and `data-rrmobile-ignore` beside it, and the value `closed` when a marker blocks the view later or the guest leaves. Nothing inside a view that is not open is recorded. The selector of rule 59 has rrweb block a view that nothing was said of, and the plugin takes what is inside a view that is not open out of every event of rrweb's before `emit` (rule 45), on any page: the nodes, their changes, what is typed and where the user clicks or scrolls in it. The plugin also puts the stars and leaves out the typed values itself, so both hold whatever the page set. A view that Flutter shows for the first time is read in the frame that shows it, whatever `sampling.mutation` says: Flutter puts the view's element into the page with that frame and rrweb reads it right after, so the word is there by then. A marker that the app turns on or off while an HTML view is shown is read in that frame too, since rrweb records what changes in the view without waiting for a reading. Where the word comes after rrweb read the view, or changes later, the plugin leaves the view out from that moment and asks rrweb for a full snapshot, not more than once a second, and the view is recorded as it then is from that snapshot on. It can ask where Dart started rrweb or the page has rrweb's `record` as a global; elsewhere the view is recorded from the page's next full snapshot.
18. A web view on the web is a frame in an `HtmlElementView`, and is recorded as rule 15 says, by rrweb's rules for frames. `RRWebView` adds nothing there, its options are not used, and its `onReady` is called without waiting.

### Pointers, scrolling and the page

19. The mouse, the touches, the scrolling of the page, its size and its address are rrweb's. The guest records no pointer on the web. A click on a Flutter button is rrweb's click on the Flutter view, at its place on the page.
20. Scrolling inside a Flutter screen, and which field has the focus, are found by the guest's reading and converted.
21. The meta event is rrweb's. It has no `platform` and none of rrmobile's fields.

### Starting and joining

22. `RRMobileUploader.start` in Dart starts rrweb, joins the Flutter view, and sends (rules 34 to 37). It stays the one call that records a Flutter app on every platform.
23. A page that started rrweb itself, in JavaScript, with rrmobile's plugin in the `plugins` of its `record` call (rule 43), is joined from Dart with `RRMobile.attach()`, as a recording that native code started is on Android and iOS. `attach` MAY be called before rrweb starts or after it: the plugin tells the SDK when rrweb started. A recording whose `record` call does not list the plugin cannot be joined. Nothing is added to it, and `attach` writes one warning to the log when no recording with the plugin has started five seconds after it was called.
24. With `attach` the SDK uses the rrweb the page started. It MUST NOT start a second copy, and it needs neither the page's `emit` nor rrweb's `record` function: rrweb calls the plugin.
25. Until the Flutter view has joined, it is what rrweb records of it: an element with nothing to show, since rule 11 holds from the start.
26. The handle that `RRMobileUploader.start` returns stops rrweb. The handle that `attach` returns only leaves: rrweb goes on, and the Flutter view shows nothing in the recording from then on.
27. `RRMobile.record` with a Dart `emit`, and `recordAsStream`, stay a recording made wholly in Dart, in the wireframe format, as on every platform ([feature spec 012](/feature-specs/012-flutter-on-android-and-ios), rule 45). It and a host recording never run at once: the second to start reports an error and starts nothing.

### Options

28. The record options given in Dart hold for what the guest reads, all of them: the markers, the selectors, the keywords and patterns, the functions and the sampling of the readings. With `attach` no record options are given in Dart, and the SDK cannot read the page's: the guest reads with the default options and with the functions given to `attach`. Whether `attach` takes the other options on the web is not decided.
29. When Dart starts rrweb, it gives rrweb the options that mean the same for the page: the checkouts, `sampling.scroll` and `sampling.input`, `maskAllInputs`, `maskInputOptions` and `errorHandler`. `maskAllInputs` is on unless the app turns it off, as in every rrmobile SDK, so the inputs of the page's own HTML are masked too. A selector, a keyword and a pattern of rrmobile's are not given: rrweb's selectors are CSS and name HTML elements.
30. A page that needs rrweb's own options for its HTML starts rrweb itself, and Dart attaches.
31. A Dart `eventProcessor` is not called in a host recording, as on Android and iOS. A Dart plugin's observer runs in the guest, and what it observes enters the stream as a plugin event of that plugin's name (rule 44), whoever started rrweb.

### The calls

32. `addCustomEvent` adds rrweb's custom event to the stream (rule 44). `takeFullSnapshot` calls rrweb's when Dart started rrweb. With `attach` the recording is the page's: the guest hands over its whole subtree again, and no snapshot of the page is taken.
33. `addAnnotation`, which rrweb does not have, adds to rrweb's stream the event the converter makes of an annotation (rule 44). `setScreenName` adds nothing yet. A screen change in the wireframe format is a meta event and a full snapshot. rrweb's player starts a replay from the last meta event before the time it is sent to, and expects a full snapshot of the page after it. In the first build a meta event with the screen's name, with no snapshot of the page after it, left a replay without Flutter's scene from that event on. What a screen's name becomes in rrweb's stream is [open question 10](/open-questions#format).

### Sending

34. When `RRMobileUploader.start` started rrweb, the Dart uploader sends rrweb's events, by the [uploader](/api/uploader)'s contract and the rules of the [Flutter page](/platforms/flutter#uploader) for the web.
35. The `emit` of `UploaderOptions` receives each of rrweb's events there, as an `RREvent` with rrweb's `type`, `data` and `timestamp`. The uploader numbers them, keeps the calls made before rrweb's first full snapshot and sends its own custom events as on every platform. No event has to cross to another runtime on the web, as it would on Android and iOS.
36. With `attach` the Dart uploader sends nothing: the page's own client for rrweb does.
37. `RRMobileUploader.start` on a page where rrweb already records reports an error and starts nothing, where the SDK can tell.

### The scripts

38. A host recording needs the SDK's own script, which holds the plugin (rule 43) and uses the converter, and two scripts that are not the SDK's: rrweb's record build and the converter. The SDK's own script ships in the `rrmobile_recorder` package. With `attach`, rrweb is the page's own (rule 24), and the page loads the SDK's script itself, before it starts rrweb, so that it can list the plugin.
39. The SDK finds each script in this order, the first that holds:
    1. The app named it in the options, by a URL and its integrity hash, set together as the `scriptUrl` and `scriptIntegrity` of a [web view](/api/web-views#options) are. The SDK loads that one. This is how an app chooses another version.
    2. The page has it already, because the app added it to its HTML or to its own bundle. The SDK uses that one and loads nothing.
    3. Otherwise the SDK loads the default one, from its address at an open CDN and with its integrity hash (rule 40). Where a default cannot be loaded, because its CDN cannot be reached or the page's content security policy forbids it, rrweb cannot record the page: `RRMobileUploader.start` makes the recording in Dart, in the wireframe format, and writes one warning to the browser's log, and `attach`, which has no recording in Dart to make, reports it to `errorHandler`. A script that the options name and that cannot be loaded is always an error (rule 41), and the default is not tried in its place.
40. The default of each script is one pinned version for each release of the package, as it was published: rrweb's record build at rrweb's own CDN, the file and the hash that a recorded [web view](/api/web-views#options) loads by default, and the build in one file of `@rrmobile/converter` at the project's static site, `https://static.rrmobile.io/sdks/converter/<version>/rrmobile-converter.js`, where a file under a version never changes. The package holds each address with the file's integrity hash, and the browser runs nothing from the address that does not match it. The package ships no copy of either script. The package's README names the versions and the addresses.
41. With a version of rrweb or of the converter that the SDK cannot work with, `RRMobileUploader.start` and `attach` report it to `errorHandler`, and the Flutter view does not join.
42. The SDK calls the converter. It MUST NOT copy the converter's code into Dart, and its default is the converter as it was published. This is the one place where an SDK uses the converter.

### The plugin and the frame

43. The SDK's events enter rrweb's stream through an rrweb record plugin of rrmobile's, named `rrmobile/flutter@1`, in the `plugins` of the `record` call. When Dart starts rrweb, the SDK lists it. A page that starts rrweb itself lists it (rule 23). One plugin serves every Flutter view of the page.
44. The plugin hands each of the SDK's events to the callback that rrweb gives its `observer`, and its `eventProcessor` replaces that plugin event with the event it carries, before `emit`. So the stream holds the snapshot, custom and plugin events themselves, each with the timestamp rrweb gave it, and no event of the plugin's own name.
45. The `eventProcessor` returns every event that is not the plugin's own as it is, but for the stars of rule 59 and what rule 17 keeps out of it. rrweb has no way to drop an event there, so an event that must not be recorded leaves as a change that changes nothing. It reads rrweb's events as they pass, and learns from them the node ID of the frame (rule 46), the node IDs of Flutter's elements that rule 55 names, and when rrweb took a full snapshot.
46. The SDK puts one empty `<iframe>` in the page for each Flutter view, under the view and at its box, for the view's lowest layer (rule 54), once Flutter's own view is in the page. It takes no pointer and no focus, and is hidden from assistive tools. On the live page it stays empty, so it shows nothing and costs no layout.
47. A hand-over of the whole subtree enters the stream as the frame's document, the way rrweb adds the document of a frame. The converter's document is used as it is made: its node IDs are moved (rule 6) and its meta event is dropped, and nothing else changes. Its style sheet stays inside the frame. A change enters as the converter's mutation, with its node IDs moved the same way. rrweb's player does not set the scroll positions that a document holds when it comes into a frame, so each scroll position of the subtree follows a hand-over of the whole subtree as a scroll event.
48. rrweb records the frame's own empty document after each of its full snapshots, and when the frame comes into the page. In a replay that empties the frame. The guest hands over its whole subtree after each (rule 8).
49. The plugin is the only way in. The SDK MUST NOT replace or wrap the page's `emit`, and MUST NOT send the messages that rrweb's recorders send each other between frames.

### Layers over HTML

50. A Flutter view that shows no HTML (rule 15) has one layer, in the frame of rule 46, and nothing of rules 51 to 58 is done for it.
51. A Flutter view that shows HTML is split into layers by draw order. The HTML views are numbered from 0 in the order Flutter draws them. Going through the subtree in draw order, a wireframe that draws something, and whose box on the screen meets the box of an HTML view drawn before it, goes into the layer above that view: view 0 has layer 1 above it. A wireframe never goes into a lower layer than the wireframe drawn before it, so two wireframes keep their order. Layer n is shown over the HTML views before view n and under the others.
52. A box on the screen is the part that is seen: after the scrolling, the cutting off and the transform of every parent. Of a wireframe that is rotated, it is the upright box around it. An HTML view that is scrolled out, or cut off at an edge, makes no layer for what it does not reach: Flutter cuts its element off the same way in the page, and rrweb records that.
53. A layer holds the subtree with only its own wireframes drawing. A wireframe that holds something of the layer and is not in it itself stays in the layer as a box that draws nothing: it keeps its place, its size, its cutting off, its scroll position, its opacity and its transform. A wireframe with nothing of the layer in it is left out.
54. Layer 0 goes into the frame under Flutter's view (rule 46). Every other layer goes into a frame that exists only in the recording: the plugin adds an `<iframe>` node to the stream, inside Flutter's own scene element and right after the element that shows the HTML view the layer is over, at the box of the Flutter view. Nothing is added to the live page for it. Its node ID is one of the SDK's own (rule 6).
55. The plugin learns the node IDs of Flutter's scene element and of the element of each HTML view from rrweb's events as they pass (rule 45). The guest tells it which HTML view is which, by the name Flutter gives the view's place in the page.
56. The document of a layer above 0 is clear, so what is under it shows: the plugin adds one style rule to the converter's document that takes its background away. That is the one change to it beside rule 47.
57. Each layer is compared with its own reading before, and handed over as rules 4 to 8 and 47 say, with node IDs of its own. A wireframe that moves to another layer is removed from the one and added to the other. A layer that holds nothing any more is removed with its frame, and a layer that is new gets a frame. After each full snapshot of rrweb's, the plugin adds the frames again and the guest hands over every layer (rule 48).
58. Where the plugin cannot find Flutter's scene element or the element of an HTML view, as with a version of Flutter that changed them, the whole subtree is layer 0, in one frame: the HTML is then shown over everything Flutter drew. That is reported to `errorHandler` once. Flutter puts the element of an HTML view into its scene with the frame that first shows it, and a hidden page draws no frame. So the guest looks once a second, and waits for as long as the page drew no frame since it last looked. It takes the one frame when rrweb recorded no scene element of Flutter's at all, or when the view's element was in no scene at five looks in a row with frames drawn between them.

### How Flutter's own elements are kept out

59. The SDK keeps Flutter's own elements out of rrweb's recording (rule 10) in three ways. From the moment the Flutter engine starts, it puts the mark that rrweb blocks by default, the class `rr-block`, on each of them, and on each that Flutter adds later. On every input and text area that Flutter types into, it also puts the attribute `data-rr-is-password`, which rrweb reads as a password field whatever the page named its classes: rrweb then records a star for each character of its value. And the SDK's script gives one CSS selector that names them all, for rrweb's `blockSelector` option; it also names an HTML view that the guest said nothing of yet (rule 17). The plugin adds to the second of these. An rrweb that started before Flutter reads a new input a moment before the attribute reaches it, with the text the field already holds. So in every event of rrweb's that passes it (rule 45), the plugin replaces whatever value or text rrweb recorded inside the element Flutter types into with a star for each character, before `emit`, whatever the page set for rrweb's masking. With rule 17 that is all it changes in an event of rrweb's own.
60. When Dart starts rrweb, the SDK gives rrweb that selector itself.
61. A page that starts rrweb itself gives it in the `blockSelector` of its `record` call, beside the plugin, joined with a selector of its own where it has one. The marks of rule 59 cover a page that kept rrweb's default `blockClass` without it. The selector also covers a page that changed that name.
62. The plugin checks what rrweb recorded, and not the page's options, which it cannot read. In each of rrweb's full snapshots that passes (rule 45), every one of Flutter's own elements has to be recorded as rrweb records a blocked element: with its size and nothing inside. Between two full snapshots, a node that rrweb adds inside one of them, in an event after the one that added the element itself, shows the same: rrweb adds nothing inside an element it blocks. Where one is recorded unblocked, the guest does not join, or leaves. That is reported to `errorHandler` once, and one warning in the log names the option of rule 61. On a page that started rrweb before Flutter and blocks by the class alone, rrweb reads each of Flutter's own elements a moment before the mark of rule 59 reaches it. That is not held against the page: in the first build rrweb read two empty canvases and the two empty elements Flutter announces through, and nothing that Flutter added later.
63. The SDK cannot keep Flutter's own elements out of the recording of a page that changed rrweb's `blockClass` and does not give the selector. What is typed is still masked there by rule 59: its text is in no event, and its length is, as stars. Where the page lists the plugin, the plugin sees to that, whatever else the page set. Where it does not, only the attribute does, and two things get past it. A page that turned rrweb's masking of passwords off records what is typed. And a page that started rrweb before Flutter records the text a field already holds when the field gets the focus, since its rrweb reads the new input a moment before the attribute reaches it. With or without the plugin, the texts that Flutter writes for accessibility are recorded there as they are while accessibility is on, since every mark of rrweb's for a text has a name the page can change. With the plugin, rule 62 tells the page. A page that records with rrweb and neither lists the plugin nor gives the selector is told by nothing: the SDK cannot see its rrweb. So rule 11 holds for every page that lists the plugin, kept rrweb's `blockClass` or gives the selector, and the rest of rule 10 for every page that kept rrweb's `blockClass` or gives the selector.

### What a backend is told

64. The [recording's metadata](/api/uploader#recording-metadata) gains one entry, `eventFormat`, that every uploader of rrmobile always sends: `wireframe` for events in the wireframe format, and `rrweb` for rrweb's events. The Flutter uploader sends `rrweb` on the web (rule 34) and `wireframe` on every other platform.
65. A backend reads it before any event, and runs the converter only on a `wireframe` recording. A recording whose metadata has no `eventFormat` comes from an uploader older than this rule, and is in the wireframe format.

## Format and API

- The wireframe format is not changed. In a host recording on the web it does not leave the browser.
- [Flutter](/platforms/flutter#android-and-ios): `RRMobileUploader.start` and `attach` on the web. `attach` is built.
- The option that names the scripts (rule 39) is `webScripts`, in `RecordOptions` and in `AttachOptions`: a `WebScripts` with `rrweb` and `converter`, each a `WebScript` with a `url` and an `integrity`, both required. A named script is loaded as a classic script with that hash. The SDK looks in the page for rrweb's `record` function, as `rrweb.record` or `rrwebRecord`, and for the converter as `rrmobileConverter`, an object with the converter's `Converter` and `rrwebIdOf`.
- The converter's package gains a build in one file, `dist/rrmobile-converter.js`: a classic script that sets `rrmobileConverter` to what the package exports, which a page loads with one integrity hash. The default of rule 40 and a converter named by rule 39 are that file. It is in the package from version 0.2.0, which is not published yet: version 0.1.0 on npm holds only the modules. The default of rule 40 is that file of 0.2.0, by its hash, and it is at its address.
- [Uploader](/api/uploader): on Flutter's web the events it sends are rrweb's. The recording's metadata gains `eventFormat` (rule 64), from every uploader, and the uploader's page says so.
- [rrweb parity](/api/rrweb-parity#in-the-flutter-sdk): on the web every option that reaches rrweb is rrweb's own.
- The converter is used as it is published: its document goes into a frame of the page's recording (rule 47), one for each layer (rule 56).
- The plugin, and the selector that comes with it (rule 59), are new public API for a page's JavaScript. Their names in code, and how a page that bundles its JavaScript gets them, such as a package on npm, are not decided.

## Errors and edge cases

- A default script is a request to its CDN, which learns the visitor's address when the file is not in the browser's cache. An app that does not want that serves the same files from its own origin and names them in the options, or adds them to its page. A recorded web view has the same default and the same way out.
- A page with a content security policy has to allow the address of each script the SDK loads, a default one or a named one. Where it does not, the browser refuses the script: a named one is reported as a script that could not be loaded, and a default one is handled as rule 39 says.
- A script that cannot be loaded, because the network failed, its integrity hash does not match or the page's content security policy forbids it: reported to `errorHandler`, and the Flutter view does not join.
- `attach` on a page whose rrweb does not list the plugin, or that runs no rrweb: nothing is added, and one warning is written to the log (rule 23).
- A page that lists the plugin, changed rrweb's `blockClass` and does not give the selector: the guest does not join, and the log names the option (rule 62). Until the page gives the selector, its rrweb records stars for what is typed into a Flutter field, and Flutter's accessibility texts as they are (rule 63).
- Flutter adds a canvas or another element of its own later: the SDK marks it as it comes (rule 59), and the selector names it from the start.
- The page lists the plugin and the Flutter app never attaches: the plugin adds nothing and changes no event.
- A reading or a conversion that fails is reported and tried again with the next frame. After five failures in a row the guest leaves, and the Flutter view shows nothing in the recording. Rule 11 still holds.
- A change the guest hands over that does not fit what was converted before: the guest hands over its whole subtree again.
- The page takes the Flutter view out, or puts it back: the guest follows the element rrweb recorded (rule 8).
- An app with several Flutter views on one page has one guest, with a subtree for each view, each in its own element.
- A Flutter app inside a frame joins the rrweb of its own frame. rrweb's rules for frames say whether the page around it holds that recording.
- A hot restart starts Dart anew: the guest leaves and joins again, and a recording that Dart started stops.
- When Dart starts rrweb with an HTML view already on the screen, the guest reads the markers after rrweb's first full snapshot, which is therefore without the view, and a second one follows at once (rule 17). Not decided whether the guest should read them before it starts rrweb.
- A marker or a selector that comes to hold for an open HTML view in another way than rule 17 names, such as a view that the app moves under another marker, or an identifier of Flutter's that changes, takes effect at the guest's next reading, at most `sampling.mutation` later.
- Where the plugin fails on an event of rrweb's, the event leaves with nothing of an HTML view in it, and so does every later one, until a full snapshot of rrweb's that it can read. It asks rrweb for one, as rule 17 says, after a change it could not read.
- While the page is hidden the guest reads nothing, so an HTML view that Flutter shows then is recorded once the page is seen again.
- A rule that a page adds to a style sheet inside an HTML view that is not open, which rrweb records by the sheet's ID and not by a node's, is not taken out.
- rrweb has no event for the app going to the background. In a recording that rrweb makes, the uploader therefore starts no new recording after a long time in the background, as its `sessionTimeout` has it do elsewhere. Not decided.
- The page is hidden: Flutter draws no frame, and nothing is read.
- A long conversion on the one thread a page has delays a frame. The first build measures it.
- A dialog, a menu or a sheet over an `HtmlElementView`: its wireframes, and the dimming behind it, go into the layer above the view (rule 51), and back when it closes.
- A parent with an opacity that has children in two layers: the opacity is applied to each layer's part by itself. Where the two parts lie over each other, a replay differs a little from the screen.
- An animation over an `HtmlElementView` changes its layer with every frame, as it changes the one subtree elsewhere: only what changed is handed over (rule 57).
- Flutter changes the order of its scene's elements, or makes a new element for an HTML view: the plugin sees rrweb record it, removes the layer's frame and adds it at the new place (rules 54 and 55).

## Out of scope

- macOS, Windows and Linux. The Dart recorder and the Dart uploader still do everything there.
- A web app built with HTML, which rrweb records alone.
- Sending for a page that started rrweb itself: its own client does.
- `RRUnmask` reaching the HTML inside a Flutter screen.
- Recording Flutter's canvas as pictures ([principle 2](/principles)).

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given the example app on the web started with `RRMobileUploader.start`, the backend receives rrweb's meta event and full snapshot first, and the full snapshot holds the Flutter view with the screen's content at its place.
- [ ] Given that recording in rrweb's player, with no converter, the screen's texts and buttons are shown where the canvas showed them.
- [ ] Given a text that changes in a Flutter screen, the stream gains one rrweb mutation, and nothing for a frame that changed nothing.
- [ ] Given a page that started rrweb in JavaScript with rrmobile's plugin and then `RRMobile.attach()`, the same stream gains the Flutter screen's content, and no second rrweb is started.
- [ ] Given a page that started rrweb in JavaScript without the plugin and then `RRMobile.attach()`, the stream gains nothing, and the log holds one warning.
- [ ] Given any recording with the plugin, no event of the stream has the plugin's own name, and every event of the Flutter screen has a timestamp that is not before the event ahead of it.
- [ ] Given rrweb takes a full snapshot, the stream holds the Flutter screen again after it, with node IDs the recording has not used before, and a player shows no old screen under the new one.
- [ ] Given a Flutter list that is scrolled and a full snapshot of rrweb's, a player shows the list at the same position after the snapshot as before it.
- [ ] Given a page that started rrweb in JavaScript with its default options and a Flutter app that has not attached, a text typed into a Flutter field is in no event.
- [ ] Given a page that started rrweb with another `blockClass`, the plugin and the SDK's selector in `blockSelector`, a text typed into a Flutter field is in no event, and the Flutter screen joins.
- [ ] Given a page that started rrweb with another `blockClass`, no plugin and no selector, a text typed into a Flutter text field, a password field and a field of several lines is in no event, and the events hold a star for each of its characters.
- [ ] Given a page that started rrweb with another `blockClass`, the plugin and no selector, the Flutter screen does not join, `errorHandler` was called once, and the log names `blockSelector`.
- [ ] Given `RRMobileUploader.start` on the web, the first `recording-meta` event holds `eventFormat` with the value `rrweb`; on another platform it holds `wireframe`.
- [ ] Given a password typed into a Flutter text field, no event holds it.
- [ ] Given accessibility turned on in the Flutter app, no event holds a text of the screen other than as the guest recorded it, masked.
- [ ] Given `RRBlock` around a widget, the stream holds an empty box at its place.
- [ ] Given a click on a Flutter button, the stream holds rrweb's own mouse events at that place, and none made by this SDK.
- [ ] Given an `HtmlElementView` with a paragraph in a Flutter screen, rrweb's snapshot holds the paragraph as the element it is, and `RRBlock` around the view leaves it out.
- [ ] Given a Flutter screen with no `HtmlElementView`, the stream holds one frame for the Flutter view and no frame that the plugin added.
- [ ] Given a Flutter dialog opened over an `HtmlElementView`, a player shows the dialog and its dimming over the HTML, and the HTML over the screen under it; given the dialog closed, the stream holds a removal of the layer's frame.
- [ ] Given a Flutter badge drawn over the edge of an `HtmlElementView`, a player shows the whole badge.
- [ ] Given an `HtmlElementView` scrolled half under a Flutter app bar, a player shows the app bar over it, and the stream holds no layer for the app bar.
- [ ] Given a full snapshot of rrweb's while a dialog is open over an `HtmlElementView`, a player shows the dialog over the HTML right after it.
- [ ] Given a page where Flutter's scene element cannot be found, the stream holds the Flutter screen in one frame, and `errorHandler` was called once.
- [ ] Given a page that turned on rrweb's recording of canvases, no event holds a picture of Flutter's canvas.
- [ ] Given no option for the scripts and a page that has neither, the SDK loads both from their default addresses, each with its integrity hash; given an option that names another address, that one is loaded; given a page that has both, nothing is loaded.
- [ ] Given `RRMobile.record` with a Dart `emit` on the web, `emit` receives a recording in the wireframe format, and rrweb is not started.
