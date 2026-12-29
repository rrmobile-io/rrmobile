# Converter

Turns the events of a mobile recording made with [rrmobile](https://www.rrmobile.io) into rrweb events, so the unmodified [rrweb](https://www.rrweb.io/) player can replay it. A TypeScript library with no dependencies; it runs in a browser and in Node. The guide's [Replay](https://www.rrmobile.io/docs/guide/replay) page shows a replay page built with it.

## Install

```sh
npm install @rrmobile/convert
```

The package has this name from 0.2.0: 0.1.0 is on npm as `@rrmobile/converter`. Below 1.0 a new minor version may change the output or the API. The range npm writes, with a `^`, takes only the fixes of the minor version you installed.

## Use

```ts
import { convertEvents } from "@rrmobile/convert";

const rrwebEvents = convertEvents(wireframeEvents);
```

To convert events as they arrive, keep one converter per recording and give it the events in order:

```ts
import { Converter } from "@rrmobile/convert";

const converter = new Converter({
  onWarning: (message) => console.warn(message),
});
for (const event of wireframeEvents)
  player.addEvent(...converter.convert(event));
```

### In a page, without a bundler

The package also holds the converter as one file, `dist/convert.js`: a classic script that sets the global `rrmobileConverter` to everything the package exports.

```html
<script
  src="https://unpkg.com/@rrmobile/convert@VERSION/dist/convert.js"
  integrity="sha384-HASH"
  crossorigin="anonymous"
></script>
<script>
  const rrwebEvents = rrmobileConverter.convertEvents(wireframeEvents);
</script>
```

Name the version and give the file's hash, so the browser runs that file and no other. To make the hash of a version you have installed:

```sh
openssl dgst -sha384 -binary node_modules/@rrmobile/convert/dist/convert.js | openssl base64 -A
```

The file can be served from your own site as well. It is what the Flutter SDK loads on the web, where rrweb records the page.

### Notes

- `convert` answers with a list: usually one rrweb event, none for an event the replay cannot use, and two when the converter adds one, such as the click after a tap or the keyboard when it opens.
- A converter keeps a copy of the wireframe tree. A piece of a recording can be converted by itself when it starts at a full snapshot.
- A recording in a format version the converter does not read throws a `ConvertError`.
- `onWarning` is called when an event names a wireframe that is not on the screen. Such an event is converted as far as it can be, or left out.

## A Compose Multiplatform canvas in an rrweb recording

On the web, a Compose Multiplatform app draws on a canvas, which rrweb records as an empty element. The package holds the rrweb record plugin that adds what the canvas shows, for a page that uses the rrmobile Kotlin Multiplatform SDK:

```js
import { record } from "@rrweb/record";
import { composePlugin } from "@rrmobile/convert";

record({ emit, plugins: [composePlugin()] });
```

- The app's Kotlin code joins with `RRMobile.attach(options)`. Until it does, the plugin adds no event.
- The plugin also makes rrweb block the HTML Compose keeps beside its canvas, which holds the screen's texts and what a user types. With another `blockClass` than rrweb's default, give the plugin the same name: `composePlugin({ blockClass: "private" })`.
- `composeGuest` and `GuestConverter` are what the SDK calls. An app does not need them.
- It is built with rrweb 2.4 and leans on a plugin's `eventProcessor` returning an event of another type, which rrweb allows and does not promise.

## What it converts

Every event of the wireframe format, every wireframe type and every style property, taps, and the first finger of a touch. A [web view's page](https://www.rrmobile.io/docs/features/004-web-views) is replayed in a frame inside its `web` wireframe, and put back, with new IDs, whenever the app's full snapshot or a UI change builds that wireframe again.

- The look of placeholders, empty images and controls that hold nothing is the converter's own choice. A control that holds what the device showed is drawn as the device drew it, and a round progress indicator that shows no amount turns.
- While the phone's keyboard was open, the replay shows a simple keyboard in its place, with keys that fit the field the user was in, and letters when the recording says which language the keyboard had. It is the converter's own drawing: the keyboard itself is never recorded. `new Converter({ keyboard: false })` and `convertEvents(events, { keyboard: false })` leave it out.
- `rrmobile/keyboard@1` and `rrmobile/lifecycle@1` pass through.

## Source

The converter is developed in the [rrmobile repository](https://github.com/rrmobile-io/rrmobile/tree/main/sdks/convert), under the MIT license. What changed in each version is in its [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/convert/CHANGELOG.md). Report a problem in its [issues](https://github.com/rrmobile-io/rrmobile/issues).
