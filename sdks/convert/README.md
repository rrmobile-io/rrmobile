# Converter

Turns the events of a mobile recording made with [rrmobile](https://www.rrmobile.io) into rrweb events, so the unmodified [rrweb](https://www.rrweb.io/) player can replay it. A TypeScript library with no dependencies; it runs in a browser and in Node. Specs: [rrweb mapping](https://github.com/rrmobile-io/rrmobile/blob/main/specs/format/rrweb-mapping.md), [decision 0003](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0003-wireframe-format-and-converter.md) and [decision 0013](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0013-converter-typescript-library.md).

The converter lives beside the SDKs and is not one of them: no SDK imports it, and it imports none. This README is also the package's page on npm, so its links are full addresses.

## Install

```sh
npm install @rrmobile/convert
```

The package is `@rrmobile/convert` on npm ([decision 0028](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0028-converter-on-npm.md)). It has this name from 0.2.0 ([decision 0039](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0039-packages-named-record-upload-and-convert.md)): 0.1.0 is on npm as `@rrmobile/converter`. Below 1.0 a new minor version may change the output or the API. The range npm writes, such as `^0.2.0`, takes only the fixes of that minor version.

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

The package also holds the converter as one file, `dist/rrmobile-converter.js`: a classic script that sets the global `rrmobileConverter` to everything the package exports. It is in the package from version 0.2.0.

```html
<script
  src="https://unpkg.com/@rrmobile/convert@VERSION/dist/rrmobile-converter.js"
  integrity="sha384-HASH"
  crossorigin="anonymous"
></script>
<script>
  const rrwebEvents = rrmobileConverter.convertEvents(wireframeEvents);
</script>
```

Name the version and give the file's hash, so the browser runs that file and no other. To make the hash of a version you have installed:

```sh
openssl dgst -sha384 -binary node_modules/@rrmobile/convert/dist/rrmobile-converter.js | openssl base64 -A
```

The file can be served from your own site as well. It is what the Flutter SDK loads on the web, where rrweb records the page.

### Notes

- `convert` answers with a list: usually one rrweb event, none for an event the replay cannot use, and two when the converter adds one, such as the click after a tap.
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

This part is in the source and in no release yet: `@rrmobile/converter` 0.1.0 on npm does not have it.

## What works so far

Everything on the [rrweb mapping](https://github.com/rrmobile-io/rrmobile/blob/main/specs/format/rrweb-mapping.md) page: every event, every wireframe type and every style property, taps, and the first finger of a touch. A web view's page ([feature 004](https://github.com/rrmobile-io/rrmobile/blob/main/specs/features/004-web-views.md)) is replayed in a frame inside its `web` wireframe, and put back, with new IDs, whenever the app's full snapshot or a UI change builds that wireframe again.

Not done:

- The look of placeholders, empty images and controls that hold nothing is the converter's own choice. The format has not designed it yet. A control that holds what the device showed is drawn as the device drew it, and a round progress indicator that shows no amount turns.
- `rrmobile/keyboard@1` and `rrmobile/lifecycle@1` pass through and draw nothing.

## Build and test

From the repo root, after `pnpm install`:

```sh
pnpm --filter @rrmobile/convert test
pnpm --filter @rrmobile/convert typecheck
```

Inside the repo the package is used from source: its `exports` point at `src/`. The web target of `sdks/kmp` is the exception. Kotlin's Gradle plugin installs npm packages itself, so it takes the package as it would be published: `pnpm --filter @rrmobile/convert pack:local` packs it and unpacks it into `build/package`, which is not committed. Run it again after a change here that the web app of `apps/kmp` is to see.

`pnpm pack` builds `dist/` afresh and writes the published `package.json`, with `exports`, `main`, `types` and `unpkg` taken from `publishConfig`. The tarball holds `dist/`, this README and the license.

`dist/` holds the modules that TypeScript writes, their type declarations, and the one file for a page. `scripts/build-global.mjs` makes that file from the same source with [esbuild](https://esbuild.github.io/), the package's one build tool besides TypeScript: `pnpm --filter @rrmobile/convert build` runs both. `test/global.test.mjs` builds the file, runs it as a page would, and compares what it converts with the source.

## Releases

A release is a tag such as `convert-v0.1.1` on `main` ([decision 0009](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0009-repo-tooling-and-releases.md)). npm takes each version once and never takes it back, so a mistake is fixed by the next version.

1. Change `version` in `package.json`, and merge the change to `main`.
2. The project owner pushes the tag. A tag is never moved or deleted.
3. The `convert-release` workflow checks that the tag names the version in `package.json` and points at a commit on `main`, runs the type check and the tests, packs the package and stages it on npm. Staged, it cannot be installed yet.
4. The project owner looks at the staged version and approves it on npmjs.com, under the package's Staged Packages, or with `npm stage list @rrmobile/convert` and `npm stage approve <stage-id>`. npm asks for their 2FA. Only then is the version published.

The workflow holds no npm token. npm trusts it through GitHub's OIDC token, by the repo `rrmobile-io/rrmobile` and the file `convert-release.yml`, and lets it stage and nothing else. Only its second job can ask for that token, and that job installs nothing: it stages the tarball the first job tested and packed. A version it stages carries provenance, which shows on npm that it was built by that workflow from that commit.

### The first version

npm sets trusted publishing on a package that already exists, so the first version of a package is published by hand, from the release commit, in the npm organization `rrmobile`, which owns the scope `@rrmobile`. It has no provenance, because the workflow did not build it. The workflow's run for that version's tag tests the commit, finds the version on npm and stages nothing.

The project owner published `@rrmobile/converter` 0.1.0 this way on 2026-12-19, with the tag `converter-v0.1.0`. `@rrmobile/convert` is a new package to npm, so its first version, 0.2.0, is published the same way, with the tag `convert-v0.2.0`.

Before the first release the workflow stages:

1. In the package's settings, under Publishing access, choose Require two-factor authentication and disallow tokens.
2. Right before that release's tag is pushed, add the trusted publisher. npm drops a trusted publisher that has not published within 2 days of being added:

   ```sh
   npm trust github @rrmobile/convert --repo rrmobile-io/rrmobile --file convert-release.yml --allow-stage-publish
   ```

   If it was dropped, remove it with `npm trust list` and `npm trust revoke`, then add it again.
