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

The package has this name from 0.2.0, the next version, which is not released yet. 0.1.0 is on npm as `@rrmobile/converter`, where `ConvertOptions` and `ConvertError` are `ConverterOptions` and `ConverterError`. Below 1.0 a new minor version may change the output or the API; the range npm writes, such as `^0.2.0`, takes only the fixes of that minor version.

## Where recordings go

rrmobile runs no service of its own: the recordings go to your backend.

- The **uploader** sends them to its `serverUrl`, with the protocol of rrweb Cloud that rrweb's `@rrweb/browser-client` uses. Your backend stores each recording's events under its recording ID. See Start recording on [Android](/guide/android/record#start-recording) and [iOS](/guide/ios/record#start-recording).
- With the **recorder alone**, the app gets every event and sends it however it likes. See Record without the uploader on [Android](/guide/android/record#record-without-the-uploader) and [iOS](/guide/ios/record#record-without-the-uploader).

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
