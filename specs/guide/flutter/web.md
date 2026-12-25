---
title: Flutter on the web
sidebarTitle: On the web
description: Record a Flutter app on the web with rrweb, from Dart or in a page that already runs rrweb, choose where the scripts come from, and keep private data out.
status: accepted
order: 4
---

# Flutter on the web

On the web a Flutter app draws on a canvas, and to rrweb a canvas is an empty box. With the Flutter SDK, rrweb records the page, and the SDK adds what Flutter draws. A replay shows the Flutter screens, the page around them and the mouse in one recording.

It was tried in Chromium. Safari, Firefox and a build to WebAssembly are not tried yet.

## Start recording

There are two ways. Use one.

### From Dart

`RRMobileUpload.start` is the same call as on every platform ([Start recording](/guide/flutter/record#start-recording)). On the web it starts rrweb and sends rrweb's events:

```dart
RRMobileUpload.start(
  UploadOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
  ),
);
```

### In a page that already runs rrweb

Such a page keeps its own recording and its own way of sending. It loads the SDK's script before it starts rrweb, lists the SDK's plugin, and the Flutter app joins:

```html
<script src="assets/packages/rrmobile_record/assets/rrmobile_flutter.js"></script>
```

```js
record({
  emit: (event) => send(event),
  plugins: [rrmobileFlutter()],
  blockSelector: rrmobileFlutter.blockSelector,
});
```

```dart
RRMobile.attach();
```

- Flutter puts the script at that address, below the app's base address, when it builds the app.
- Keep the `blockSelector` line. It keeps Flutter's hidden elements out of the recording ([Privacy](#privacy)). A page that has a selector of its own joins the two with a comma.
- The names in JavaScript, `rrmobileFlutter` and its `blockSelector`, are not final, and may change in a later version.
- Start rrweb once: from Dart, or in the page.

## The recording is rrweb's

A recording made on the web holds rrweb's own events, and plays in rrweb's player as it is. **Do not run the converter on it.**

A backend that also gets recordings from the other platforms tells them apart by `eventFormat` in the recording's metadata: `rrweb` for a recording like this one, and `wireframe` for one the converter has to turn into rrweb events ([Replay](/guide/replay)).

## Where the scripts come from

The SDK needs rrweb's recorder and the rrmobile converter in the page. For each it takes the first of these:

1. the script the app names in `webScripts`;
2. the one the page already has;
3. a fixed version from a public CDN, checked against its integrity hash: rrweb's from `cdn.rrweb.com`, and the converter's from `unpkg.com`.

To serve the files yourself, name each by its address and its integrity hash:

```dart
RecordOptions(
  webScripts: WebScripts(
    rrweb: WebScript(url: 'https://shop.example.com/js/rrweb-record.js', integrity: 'sha384-...'),
    converter: WebScript(url: 'https://shop.example.com/js/convert.js', integrity: 'sha384-...'),
  ),
)
```

- The page's content security policy must allow the addresses, in `script-src`.
- When a script from the CDN cannot be loaded, `RRMobileUpload.start` makes the recording in Dart instead, and says so once in the browser's log. That recording is in the `wireframe` format. It holds the Flutter screens, without the page around them.
- When a script the app named cannot be loaded, nothing is recorded, and `errorHandler` is told.
- With `attach`, rrweb is the page's own, and only the converter is looked for. `AttachOptions` takes `webScripts` too.

## What a replay shows

- The Flutter screens, as on every platform.
- The page around the Flutter app, when the app is a part of a page.
- HTML inside a Flutter screen, such as a map, a video or a frame, recorded by rrweb as the HTML it is.
- What Flutter draws over that HTML, over it.
- The mouse and the touches, recorded by rrweb.

## Privacy

Texts and typed values of a Flutter screen are masked in Dart. The markers and the options hold for everything Flutter draws ([Privacy](/guide/flutter/record#privacy)).

- **HTML inside a Flutter screen** follows rrweb's own options. `RRBlock`, `RRMask` and `RRIgnore` around it in Dart reach it. `RRUnmask` does not.
- **The page's own HTML** follows rrweb's own options. When Dart starts rrweb, its inputs are masked unless the app turns that off.
- **Selectors, keywords and patterns** given in Dart hold for what Flutter draws, and not for HTML.

Flutter keeps a hidden input in the page for typing and, when accessibility is on, a hidden copy of the screen's texts. The SDK keeps both out of rrweb's recording. When Dart starts rrweb there is nothing to do. A page that starts rrweb itself does two things:

- It passes `rrmobileFlutter.blockSelector`, as above. A page that changed rrweb's `blockClass` and leaves the selector out can record the copy of the screen's texts as it is.
- It leaves rrweb's masking of passwords on. The SDK marks Flutter's hidden input as a password, so that rrweb never records what is typed into it.

## Limits

- **A screen's name is not in the recording.** rrweb has no event for it, so `setScreenName` and `RRScreenObserver` add nothing. The page's address is recorded.
- `sessionTimeout` does not start a new recording in a recording that rrweb makes.
- `allowedRedirects` is not applied: the browser follows redirects itself.
- `RRWebView` does nothing on the web. A web view there is a frame, which rrweb records by its own rules.
- With `attach`, the Flutter screens are read with the default options and the functions given to `attach`.
- `RRMobile.record` with an `emit` in Dart makes a recording in Dart, in the `wireframe` format, of the Flutter screens only.

Next: [Web views on Flutter](/guide/flutter/web-views).
