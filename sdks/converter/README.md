# Converter

Turns wireframe-format events into rrweb events, so the unmodified rrweb player can replay a mobile recording. A TypeScript library with no dependencies; it runs in a browser and in Node. Specs: [`specs/format/rrweb-mapping.md`](../../specs/format/rrweb-mapping.md), [decision 0003](../../specs/architecture/decisions/0003-wireframe-format-and-converter.md) and [decision 0013](../../specs/architecture/decisions/0013-converter-typescript-library.md).

The converter lives beside the SDKs and is not one of them: no SDK imports it, and it imports none. `@rrmobile/converter` is a working name, and nothing is published.

## Use

```ts
import { convertEvents } from "@rrmobile/converter";

const rrwebEvents = convertEvents(wireframeEvents);
```

To convert events as they arrive, keep one converter per recording and give it the events in order:

```ts
import { Converter } from "@rrmobile/converter";

const converter = new Converter({
  onWarning: (message) => console.warn(message),
});
for (const event of wireframeEvents)
  player.addEvent(...converter.convert(event));
```

- `convert` answers with a list: usually one rrweb event, none for an event the replay cannot use, and two when the converter adds one, such as the click after a tap.
- A converter keeps a copy of the wireframe tree. A piece of a recording can be converted by itself when it starts at a full snapshot.
- A recording in a format version the converter does not read throws a `ConverterError`.
- `onWarning` is called when an event names a wireframe that is not on the screen. Such an event is converted as far as it can be, or left out.

## What works so far

Everything on the [rrweb mapping](../../specs/format/rrweb-mapping.md) page except web views: every other event, every other wireframe type and every style property, taps, and the first finger of a touch.

Not done:

- Web views ([feature 004](../../specs/features/004-web-views.md)). A `web` wireframe is drawn as a placeholder with no label, as for any type the converter does not know, and `rrmobile/web@1` events pass through.
- The look of placeholders, empty images and controls that hold nothing is the converter's own choice. The format has not designed it yet. A control that holds what the device showed is drawn as the device drew it, and a round progress indicator that shows no amount turns.
- `rrmobile/keyboard@1` and `rrmobile/lifecycle@1` pass through and draw nothing.

## Build and test

From the repo root, after `pnpm install`:

```sh
pnpm --filter @rrmobile/converter test
pnpm --filter @rrmobile/converter typecheck
```

The package is used from source inside this repo. `pnpm --filter @rrmobile/converter build` writes `dist/` for publishing.
