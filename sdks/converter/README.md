# Converter

Turns the events of a mobile recording made with [rrmobile](https://www.rrmobile.io) into rrweb events, so the unmodified [rrweb](https://www.rrweb.io/) player can replay it. A TypeScript library with no dependencies; it runs in a browser and in Node. Specs: [rrweb mapping](https://github.com/rrmobile-io/rrmobile/blob/main/specs/format/rrweb-mapping.md), [decision 0003](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0003-wireframe-format-and-converter.md) and [decision 0013](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0013-converter-typescript-library.md).

The converter lives beside the SDKs and is not one of them: no SDK imports it, and it imports none. This README is also the package's page on npm, so its links are full addresses.

## Install

```sh
npm install @rrmobile/converter
```

The package is `@rrmobile/converter` on npm ([decision 0028](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0028-converter-on-npm.md)). Its first version, 0.1.0, is to be published. Below 1.0 a new minor version may change the output or the API. The range npm writes, `^0.1.0`, takes only the fixes of 0.1.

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

Everything on the [rrweb mapping](https://github.com/rrmobile-io/rrmobile/blob/main/specs/format/rrweb-mapping.md) page: every event, every wireframe type and every style property, taps, and the first finger of a touch. A web view's page ([feature 004](https://github.com/rrmobile-io/rrmobile/blob/main/specs/features/004-web-views.md)) is replayed in a frame inside its `web` wireframe, and put back, with new IDs, whenever the app's full snapshot or a UI change builds that wireframe again.

Not done:

- The look of placeholders, empty images and controls that hold nothing is the converter's own choice. The format has not designed it yet. A control that holds what the device showed is drawn as the device drew it, and a round progress indicator that shows no amount turns.
- `rrmobile/keyboard@1` and `rrmobile/lifecycle@1` pass through and draw nothing.

## Build and test

From the repo root, after `pnpm install`:

```sh
pnpm --filter @rrmobile/converter test
pnpm --filter @rrmobile/converter typecheck
```

Inside the repo the package is used from source: its `exports` point at `src/`. `pnpm pack` builds `dist/` afresh and writes the published `package.json`, with `exports`, `main` and `types` taken from `publishConfig`. The tarball holds `dist/`, this README and the license.

## Releases

A release is a tag such as `converter-v0.1.1` on `main` ([decision 0009](https://github.com/rrmobile-io/rrmobile/blob/main/specs/architecture/decisions/0009-repo-tooling-and-releases.md)). npm takes each version once and never takes it back, so a mistake is fixed by the next version.

1. Change `version` in `package.json`, and merge the change to `main`.
2. The project owner pushes the tag. A tag is never moved or deleted.
3. The `converter-release` workflow checks that the tag names the version in `package.json` and points at a commit on `main`, runs the type check and the tests, packs the package and stages it on npm. Staged, it cannot be installed yet.
4. The project owner looks at the staged version and approves it on npmjs.com, under the package's Staged Packages, or with `npm stage list @rrmobile/converter` and `npm stage approve <stage-id>`. npm asks for their 2FA. Only then is the version published.

The workflow holds no npm token. npm trusts it through GitHub's OIDC token, by the repo `rrmobile-io/rrmobile` and the file `converter-release.yml`, and lets it stage and nothing else. Only its second job can ask for that token, and that job installs nothing: it stages the tarball the first job tested and packed. A version it stages carries provenance, which shows on npm that it was built by that workflow from that commit.

### The first version

npm sets trusted publishing on a package that already exists, so 0.1.0 is published by hand, by the project owner:

1. On npmjs.com, with 2FA turned on, create the free organization `rrmobile`, which owns the scope `@rrmobile`.
2. In a clean copy of `main` at the release commit, with `npm login` done:

   ```sh
   pnpm install --frozen-lockfile
   pnpm --filter @rrmobile/converter typecheck
   pnpm --filter @rrmobile/converter test
   cd sdks/converter
   pnpm pack --pack-destination "$TMPDIR"
   npm publish "$TMPDIR/rrmobile-converter-0.1.0.tgz"
   ```

   npm asks for 2FA. 0.1.0 has no provenance, because it is not built by the workflow.

3. Push the tag `converter-v0.1.0`. The workflow tests that commit, finds 0.1.0 on npm and stages nothing.
4. In the package's settings, under Publishing access, choose Require two-factor authentication and disallow tokens.
5. Right before the first release the workflow stages, add the trusted publisher. npm drops a trusted publisher that has not published within 2 days of being added:

   ```sh
   npm trust github @rrmobile/converter --repo rrmobile-io/rrmobile --file converter-release.yml --allow-stage-publish
   ```

   If it was dropped, remove it with `npm trust list` and `npm trust revoke`, then add it again.
