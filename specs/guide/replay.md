---
title: Replay
description: Where the recordings go, and how the converter and rrweb's player replay them, after the fact and live.
status: accepted
order: 1
---

# Replay

A recording is a list of events in rrmobile's wireframe format. To watch it, the converter turns the events into rrweb events, and rrweb's own player plays them.

The converter is a TypeScript library with no dependencies, for the browser and Node. It is the npm package `@rrmobile/convert`:

```sh
npm install @rrmobile/convert
```

The [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/convert/CHANGELOG.md) says what each version changes. 0.1.0 was published as `@rrmobile/converter`, which gets no more versions. Below 1.0 a new minor version may change the output or the API; the range npm writes, with a `^`, takes only the fixes of the minor version you installed.

## Where recordings go

rrmobile runs no service of its own: the recordings go to your backend. To try it before you have one, [watch your app on your computer](/guide/local).

- The **uploader** sends them to its `serverUrl`, with the protocol of rrweb Cloud that rrweb's `@rrweb/browser-client` uses. Your backend stores each recording's events under its recording ID. See Start recording on [Android](/guide/android/record#start-recording), [iOS](/guide/ios/record#start-recording), [React Native](/guide/react-native/record#start-recording), [Flutter](/guide/flutter/record#start-recording) and [Kotlin Multiplatform](/guide/kmp/record#start-recording).
- **Turn on compression in your WebSocket server.** The Android and iOS uploaders offer it with `permessage-deflate`, and use it when your server agrees. A recording then takes about an eighth of the data, and the app needs no change. In Node's `ws` it is the option `perMessageDeflate`. Set the server's limit for a message too, `maxPayload` there: it counts the message after it is unpacked.
- With the **recorder alone**, the app gets every event and sends it however it likes. See Record without the uploader on [Android](/guide/android/record#record-without-the-uploader), [iOS](/guide/ios/record#record-without-the-uploader), [React Native](/guide/react-native/record#record-without-the-uploader), [Flutter](/guide/flutter/record#record-without-the-uploader) and [Kotlin Multiplatform](/guide/kmp/record#record-without-the-uploader).

### Recordings from the web

A Flutter or Kotlin Multiplatform app on the web is recorded by rrweb, and the SDK adds the app's screens to that recording. Its events are rrweb events already. **Give them to the player as they are, and not to the converter.**

A backend tells the two apart by `eventFormat` in the recording's metadata, the payload of its `recording-meta` event: `rrweb` for these, and `wireframe` for the ones to convert. A recording without it is in the wireframe format. See [Flutter on the web](/guide/flutter/web) and [Kotlin Multiplatform on the web](/guide/kmp/web).

## Play a recording

Convert the whole recording and give it to [rrweb-player](https://github.com/rrweb-io/rrweb/tree/master/packages/rrweb-player):

```ts
import { convertEvents } from "@rrmobile/convert";
import rrwebPlayer from "rrweb-player";
import "rrweb-player/dist/style.css";

new rrwebPlayer({
  target: document.getElementById("replay")!,
  props: { events: convertEvents(wireframeEvents) },
});
```

The converter has no dependencies and runs in the browser and in Node, so a backend can also convert a recording once and store the rrweb events.

## A recording, step by step

The demo below is a recording of the Android example app, a short trip through its shop. It shows the recording three ways: the wireframe events the SDK sent, the rrweb events the converter makes of each of them, and the replay rrweb's player draws from those. The converter runs in your browser, as in the code above.

Choose an event to see it before and after the converter, and the replay goes to that moment. Play the replay, and the list follows it.

<ReplayDemo />

## Play live

To replay a recording while it is still being made, keep one converter for it and give it the events in order, as they arrive:

```ts
import { Converter } from "@rrmobile/convert";

const converter = new Converter({
  onWarning: (message) => console.warn(message),
});

for (const event of arrivingEvents) {
  player.addEvent(...converter.convert(event));
}
```

- `convert` returns a list: usually one rrweb event, none for an event the replay does not use, and two when the converter adds one, such as the click after a tap.
- A piece of a recording can be converted on its own when it starts with a fresh snapshot of the screen.
- A recording in a format version the converter does not read throws a `ConvertError`.

The live demo on [rrmobile.io](https://www.rrmobile.io/#demo) replays this way.
