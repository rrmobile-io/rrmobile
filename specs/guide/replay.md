---
title: Replay
description: Where the recordings go, and how the converter and rrweb's player replay them, after the fact and live.
status: accepted
order: 1
---

# Replay

A recording is a list of events in rrmobile's wireframe format. To watch it, the converter turns the events into rrweb events, and rrweb's own player plays them.

The converter is a TypeScript library with no dependencies, for the browser and Node. It is the npm package `@rrmobile/converter`:

```sh
npm install @rrmobile/converter
```

::: warning Pending
The converter's first version, 0.1.0, is to be published to npm. Until then, use it from source in `sdks/converter` in a copy of the repo.
:::

## Where recordings go

rrmobile runs no service of its own: the recordings go to your backend.

- The **uploader** sends them to its `serverUrl`, with the protocol of rrweb Cloud that rrweb's `@rrweb/browser-client` uses. Your backend stores each recording's events under its recording ID. See Start recording on [Android](/guide/android/record#start-recording) and [iOS](/guide/ios/record#start-recording).
- With the **recorder alone**, the app gets every event and sends it however it likes. See Record without the uploader on [Android](/guide/android/record#record-without-the-uploader) and [iOS](/guide/ios/record#record-without-the-uploader).

## Play a recording

Convert the whole recording and give it to [rrweb-player](https://github.com/rrweb-io/rrweb/tree/master/packages/rrweb-player):

```ts
import { convertEvents } from "@rrmobile/converter";
import rrwebPlayer from "rrweb-player";
import "rrweb-player/dist/style.css";

new rrwebPlayer({
  target: document.getElementById("replay")!,
  props: { events: convertEvents(wireframeEvents) },
});
```

The converter has no dependencies and runs in the browser and in Node, so a backend can also convert a recording once and store the rrweb events.

## Play live

To replay a recording while it is still being made, keep one converter for it and give it the events in order, as they arrive:

```ts
import { Converter } from "@rrmobile/converter";

const converter = new Converter({
  onWarning: (message) => console.warn(message),
});

for (const event of arrivingEvents) {
  player.addEvent(...converter.convert(event));
}
```

- `convert` returns a list: usually one rrweb event, none for an event the replay does not use, and two when the converter adds one, such as the click after a tap.
- A piece of a recording can be converted on its own when it starts with a fresh snapshot of the screen.
- A recording in a format version the converter does not read throws a `ConverterError`.

The live demo on [rrmobile.io](https://www.rrmobile.io/#demo) replays this way.
