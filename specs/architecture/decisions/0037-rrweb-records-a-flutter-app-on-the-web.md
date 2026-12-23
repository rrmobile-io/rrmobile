---
title: "0037: On the web rrweb records a Flutter app"
description: On the web rrweb owns the recording of a Flutter app; the Flutter SDK is its guest, and the converter turns what it reads into rrweb events in the browser; the Dart uploader still sends, HTML inside a Flutter screen is rrweb's, and the scripts come from the options, the page or the package.
status: draft
date: 2026-12-23
---

# 0037: On the web rrweb records a Flutter app

This record replaces point 13 of [decision 0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app) for the web, and adds an exception to the rule that no SDK imports the converter ([decision 0013](/architecture/decisions/0013-converter-typescript-library)). Nothing of it is built.

## Context

On the web Flutter draws every widget on a canvas. rrweb, which records a page by its elements, sees one empty canvas. So the Flutter SDK was built to record the web by itself: the Dart recorder reads the screen and makes events in the wireframe format, and the Dart uploader sends them (decision 0034, point 13).

That leaves three things out. The page around the Flutter app and the HTML inside a Flutter screen are not recorded. The mouse is recorded only as Flutter sees it. And a page that already runs rrweb gets a second recording, in another format, that has to be joined with the first.

It is the same question that Android and iOS raised, where the project owner chose that one recorder owns the recording and the Flutter SDK is its guest. On the web that recorder exists already: rrweb. On 2026-12-23 the owner said that this is how another SDK of the project that draws on a canvas will record the web: rrweb is used on the page, the canvas is read into wireframes, the converter turns them into rrweb events, and those go into rrweb's recording. The owner asked how Flutter should do it, and chose the same.

## Decision

1. On the web rrweb owns a recording that has Flutter in it. It makes every event, keeps the clock and calls `emit`. The Flutter recorder is its guest: it reads Flutter's screen in Dart, masks it, compares it with its reading before, and hands over only what changed.
2. The converter turns what the guest hands over into rrweb events, in the browser. The recording is a plain rrweb recording, and needs no converter afterwards. The other way was put to the owner the same day: to carry the wireframe events inside rrweb's recording as custom events and convert them at replay, as the page of a web view is carried in a native recording. It needs only rrweb's public calls and no converter in the page, but a player with no converter would show an empty box where Flutter is. The owner kept the conversion in the browser.
3. `RRMobileUploader.start` stays the one call for every platform. On the web it starts rrweb, joins, and the Dart uploader sends rrweb's events. The owner chose this over having no uploader on the web.
4. A page that started rrweb itself is joined with `RRMobile.attach()`, when its rrweb call lists rrmobile's plugin (point 11), and sends its recording itself.
5. HTML inside a Flutter screen is recorded by rrweb, as the HTML it is. The owner chose this over a placeholder.
6. Flutter's own elements that hold typed text, the screen's texts or the canvas are kept out of rrweb's recording, from the moment the app starts.
7. The two scripts, rrweb and the converter, come from the first of three places that has them: the options, where an app names a version by its address and integrity hash; the page, where the app added them itself; and a default address at an open CDN, which the package holds for a pinned version of each with its integrity hash. The owner first chose a copy of each in the package, asked that an app can change the version of each from the options, and that an app that adds the scripts itself works too, and confirmed the order of the three. On 2026-12-23 the owner changed the third place from the copy to an open CDN, the same for rrweb and for the converter, with an app still free to name its own address and hash.
8. The Flutter SDK uses the published converter on the web. It calls it and copies nothing from it.
9. `RRMobile.record` with a Dart `emit` stays a recording made wholly in Dart, in the wireframe format, on the web as elsewhere. This is the drafter's call, for one meaning of `record` on every platform.
10. macOS, Windows and Linux are not changed.
11. The converted events enter rrweb's stream through an rrweb record plugin of rrmobile's. Its callback adds each event, and its `eventProcessor` replaces the plugin event with the event it carries, so the stream holds plain rrweb events. The screen goes into an empty frame that the SDK puts under Flutter's view. A prototype with the example app tried three ways, and rrweb's player played each as it is: the SDK holding `emit`, which only works for a recording Dart started; the plugin; and messages to the window as a frame of another origin sends them, which use a format of rrweb's that is not documented. The owner chose the plugin on 2026-12-23: it uses only rrweb's public API, and it is one mechanism for a recording Dart started and for one the page started.
12. What Flutter draws over HTML is shown over it in a replay, with a frame for each layer. With the one frame of point 11, under Flutter's whole view, every HTML view is over everything Flutter drew: a second prototype showed two HTML boxes covering a Flutter dialog. So the guest splits its subtree by draw order, and what is drawn over an HTML view goes into a layer above it. The lowest layer stays in the frame under Flutter's view. Each other layer goes into a frame that exists only in the recording: the plugin adds it to rrweb's stream inside Flutter's own scene element, right after the element of the HTML view it is over, and nothing is added to the live page. The prototype, with the SDK's Dart recorder, showed a dialog, its dimming and a badge over HTML at the right places in rrweb's player as it is. On 2026-12-23 the owner chose this over one frame with the limit written down, and over one frame with a covered HTML view not shown.
13. Flutter's own elements are kept out of a recording the page started through the plugin. The SDK puts the mark rrweb blocks by default on them, which covers a page that kept rrweb's defaults. For a page that changed them, the SDK's script gives a selector that the page passes to rrweb beside the plugin, and the plugin checks in rrweb's own snapshots that the elements were blocked: where they were not, the Flutter view does not join and the log says what to set. The owner then asked what is left for a page that changed the marks and does neither, and chose a third guard for it: the SDK marks the input Flutter types into as a password field for rrweb, with an attribute whose name a page cannot change, so what is typed is recorded as stars there too. A check on a live page showed it for a text field, a password field and a field of several lines. On 2026-12-23 the owner chose this over `attach` taking the page's names, and over joining only a recording whose marks the SDK can tell. The first build showed that an rrweb started before Flutter reads a new input a moment before that attribute reaches it, with the text the field already holds. So the plugin also replaces whatever rrweb recorded of the text inside the element Flutter types into with stars, before `emit`: the one change it makes to an event of rrweb's own. On 2026-12-23 the owner chose that over only writing the limit down, and over wrapping the calls of Flutter's own elements so the mark lands first, which a try showed to follow the engine's internals.
14. A backend is told which events a recording holds by its metadata: an entry that every uploader always sends, with one value for the wireframe format and one for rrweb's events. On 2026-12-23 the owner chose this over leaving it to the first event, where an rrweb meta event is known only by what it lacks.

## Consequences

- A Flutter app in a page has one recorder and one stream of events, with the page, the HTML and the mouse in it.
- The converter runs in the browser, on the thread that draws. What that costs is not measured.
- The converted events need node IDs of a range of their own, new at each hand-over of the whole screen.
- A page that starts rrweb itself has to list rrmobile's plugin, and so has to load the SDK's script before it starts rrweb. A page that does not cannot be joined.
- The plugin is public API for a page's JavaScript, beside the Dart API.
- A backend that receives recordings from the Flutter uploader gets rrweb events from the web and wireframe events from the other platforms, and tells them apart by the recording's metadata. The entry is new in every uploader, so the Android, iOS and React Native uploaders change too.
- A page that changed rrweb's `blockClass`, runs rrweb without the plugin and has a Flutter app in it records what is typed into a Flutter field as stars, and, while accessibility is on, the screen's texts as they are. Where that rrweb started before Flutter, it also records the text a field already holds when the field gets the focus. The SDK cannot see that rrweb, and cannot warn.
- The `rrmobile_recorder` package ships a script of its own, with the plugin. The two scripts that are not its own it loads from a CDN by default, so a release of it names their versions, addresses and hashes, and an app's page asks that CDN for them unless the app serves them itself.
- A Flutter view that shows HTML has a subtree and a comparison for each layer, and a frame for each. A view that shows none has one.
- The placing of the layers follows Flutter's own elements in the page. A version of Flutter that changes them puts everything back into one frame, with the HTML over it, until the SDK follows.
- The converter's document is white, and the SDK makes it clear in every layer but the lowest.
- `AGENTS.md` names the exception for the converter.
- The Dart recorder's making of events and the Dart uploader's sending of wireframe events are used on macOS, Windows and Linux, and for a recording with a Dart `emit`.
