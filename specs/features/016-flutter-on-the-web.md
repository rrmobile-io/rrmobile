---
title: Flutter on the web
description: On the web a Flutter app is recorded by rrweb, with the Flutter screens added by the Flutter SDK, so the page around the app, the HTML inside it and the mouse are in the same recording. Drafted, partly built.
status: draft
platforms: [flutter]
---

# Flutter on the web

A Flutter app on the web draws on a canvas, and to rrweb a canvas is an empty box. With this feature rrweb records the page, and the Flutter SDK adds what Flutter draws, so a replay shows the Flutter screens, the page around them and the mouse in one recording. It is drafted and partly built. Starting a recording from Dart and joining one that the page started both work, on a page that has rrweb's record build and the converter. The package does not bring the two with it yet: on a page with neither, `RRMobileUploader.start` still records the web by itself, in Dart. Its rules are in its spec, `specs/feature-specs/016-flutter-on-the-web.md`.

## How it works

1. rrweb makes the recording. It records the page, the mouse and the HTML, as on any website.
2. The Flutter SDK reads the Flutter screen, as on every platform, and masks texts and typed values in Dart.
3. The converter turns what it read into rrweb events, in the browser, and they go into rrweb's recording where the Flutter app is on the page.
4. After the first reading only what changed is added. A screen that did not change adds nothing.
5. The recording is a plain rrweb recording. It plays in rrweb's player as it is.

## Set it up

Start the uploader from Dart, with the same call as on the other platforms. On the web it starts rrweb and sends its events:

```dart
RRMobileUploader.start(
  UploaderOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
  ),
);
```

A page that already runs rrweb keeps its own recording and its own way of sending. It adds rrmobile's plugin to its own rrweb call, and the Flutter app joins:

```js
// The page's own JavaScript. The names in code are not final.
record({
  emit: (event) => send(event),
  plugins: [rrmobileFlutter()],
  blockSelector: rrmobileFlutter.blockSelector,
});
```

```dart
RRMobile.attach();
```

The `blockSelector` line keeps Flutter's hidden elements out of the page's recording. A page that has a selector of its own joins the two with a comma.

The plugin is how the Flutter screens get into rrweb's recording. It leaves rrweb's own events as they are, with one exception: whatever rrweb recorded of the text in Flutter's hidden input becomes stars. It adds nothing until the Flutter app attaches.

rrweb and the converter are two scripts. The SDK loads each from an open CDN, a pinned version checked against its integrity hash, so there is nothing to add. An app that wants another version, or wants to serve the files itself, names each in the options, by its address and its integrity hash. An app that has the scripts in its page already, in its HTML or in its own bundle, needs no option: the SDK uses those.

## What a replay shows

- The Flutter screens, as on every platform.
- The page around the Flutter app, when the app is a part of a page.
- HTML inside a Flutter screen, such as a map, a video or a frame, as the HTML it is.
- What Flutter draws over that HTML, such as a dialog over a map, over it, as on the screen.
- The mouse and the touches, as rrweb records them.

## Privacy

Texts and typed values of a Flutter screen are masked in Dart, before the converter sees them. The markers and the options hold for everything Flutter draws.

Flutter keeps a hidden input in the page for typing, and, when accessibility is on, a copy of the screen's texts. The SDK keeps both out of rrweb's recording, from the moment the app starts, whether it records or not. Flutter's canvas is kept out too, so no picture of it is recorded even where the page turned that on in rrweb.

The SDK does that with the mark rrweb blocks by default, so a page that kept rrweb's defaults has nothing to do. A page that changed rrweb's `blockClass` has to pass the SDK's selector in `blockSelector`, as the setup above shows. Without it, what the user types into a Flutter field is still not recorded: the SDK marks Flutter's hidden input as a password field for rrweb, so rrweb records a star for each character, and the plugin puts stars over anything of it that rrweb read before that mark was on. But the copy of the screen's texts that Flutter keeps while accessibility is on is then recorded as it is. The plugin warns about the missing selector in the log, and the Flutter app does not join until it is set. A page that runs rrweb with another `blockClass` and without the plugin gets no warning. Where such a page started rrweb before the Flutter app, the text a field already holds is recorded when the field gets the focus.

A page that turned rrweb's masking of passwords off has to pass the selector or list the plugin: nothing else keeps what is typed out of its recording.

HTML inside a Flutter screen is recorded by rrweb, by rrweb's own options. `RRBlock`, `RRIgnore` and `RRMask` around it in Dart reach it; `RRUnmask` does not. The HTML is recorded only once the SDK has read the markers around it, so nothing of a blocked one is in the recording at any moment.

When Dart starts rrweb, the inputs of the page's own HTML are masked unless the app turns that off.

## Limits

- Partly built. rrweb is loaded from its CDN when the page lacks it. The converter has no address on a CDN yet: the page provides it, or the app names it in `webScripts`. On a page without it, `RRMobileUploader.start` records the web in Dart, and there HTML inside a Flutter screen is a box labelled `native`.
- A new recording after a long time in the background, which `sessionTimeout` gives elsewhere, is not started in a recording that rrweb makes.
- A screen's name is not in the recording yet. rrweb has no event for it, and what it becomes is not decided.
- With `attach`, the Flutter screens are read with the default options and the functions given to `attach`.
- `RRWebView` does nothing on the web: a web view there is a frame, which rrweb records by its own rules for frames.
- A page that started rrweb itself sends its recording itself, and can only be joined when its rrweb call lists rrmobile's plugin.
- When the recording starts with HTML already on the screen, that HTML comes into the replay a moment after the rest.
- `RRMobile.record` with a Dart `emit` still makes a recording in Dart, in rrmobile's own format, and not an rrweb recording.
- Showing what Flutter draws over HTML at the right place follows how Flutter builds its page. With a version of Flutter that builds it another way, the HTML is shown over everything Flutter drew until the SDK follows it.
- A backend that receives recordings from the Flutter uploader gets rrweb's events from the web and rrmobile's own format from the other platforms. The recording's metadata says which, in `eventFormat`.
- macOS, Windows and Linux are not changed.
