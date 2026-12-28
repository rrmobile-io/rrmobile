# Collector service

A backend for development. It receives recordings from an SDK, stores them on disk, runs the converter from [`sdks/convert`](../../sdks/convert/README.md) and replays them in an admin UI. It is not an example app and not a production backend: it has no login. To use it with an app of your own, follow [Watch your app on your computer](../../specs/guide/local.md).

Built with TanStack Start, React, Vite, Tailwind CSS and lucide icons, the framework rrweb.com uses. Replay is the unmodified `rrweb-player`.

## Run

From the repo root, after `pnpm install`:

```sh
pnpm --filter collector-service dev
```

The admin UI is at `http://localhost:4100`. To see a recording without an SDK, send the made-up one:

```sh
pnpm --filter collector-service sample
```

This is Vite's dev server, for work on the collector itself. It listens on every network interface, and keeps recordings in `data/`.

## The published collector

People who use rrmobile get the collector without this repo, under the name `local-replay`, as an npm package or a Docker image. [`npm/README.md`](npm/README.md) is what they read. It is a small Node server instead of Vite, in one file with nothing to install beside it, and it differs from the dev server in four ways:

- It listens on this computer only, until it is started with `--host`.
- It keeps recordings in `~/.rrmobile/local-replay`, and the image in `/data`.
- It answers to `localhost`, to addresses and to this computer's name, and to no other name until `--allowed-host` names it. A web page therefore cannot read recordings by pointing a name of its own at this computer.
- It takes recordings from web pages with the same names only, so a site that is open in the browser cannot send it any.

```sh
pnpm --filter collector-service package
node apps/collector-service/build/package/local-replay.mjs --sample
```

`package` builds it in `build/package`, which git ignores, and `check:package` starts that build outside the repo and looks at what it answers. The image holds the same folder:

```sh
docker build -f apps/collector-service/Dockerfile -t local-replay apps/collector-service/build/package
docker run --rm -p 127.0.0.1:4100:4100 local-replay --sample
```

`npm/package.json` is the published one, and holds the name and the version. Everything the collector uses is built in, so an install brings no other package. `THIRD-PARTY-LICENSES.md`, which the build writes, carries their licenses, and the build fails when one has no text.

## Send events

```text
POST http://localhost:4100/recordings/{recordingId}/events
Content-Type: application/x-ndjson
Authorization: Bearer <any key>
```

The body is one event per line: wireframe-format events, or rrweb's own events when the recording's metadata says `eventFormat: rrweb`, which the service then replays as they are. This is the route `@rrweb/browser-client` posts to when it has no WebSocket. The body may be compressed, with `Content-Encoding: gzip`; it may have 32 MB after it is unpacked.

A recording that rrweb made itself is taken too when its metadata has no `eventFormat`: rrweb's browser client does not say it, so a page that starts the client itself sends such a recording. Its first meta event has no `rrmobile` object, which is how the service tells it from a recording in the wireframe format then. The web app of [`apps/kmp`](../kmp/README.md#recording) sends through the same client and says `eventFormat: rrweb`. It is stored and replayed as it is, with no conversion, and the admin UI shows its platform as unknown.

The WebSocket it tries first is here too: `ws://localhost:4100/recordings/{recordingId}/events/ws?token=<public API key>`, one event as JSON per text message. The service takes the client's offer to compress its messages (`permessage-deflate`); a message may have 4 MB after it is unpacked. An uploader that speaks the rrweb Cloud protocol can be pointed at this service with either address.

| From                        | Address                  |
| --------------------------- | ------------------------ |
| The same machine            | `http://localhost:4100`  |
| An Android emulator         | `http://10.0.2.2:4100`   |
| An iOS simulator            | `http://localhost:4100`  |
| A phone on the same network | `http://<this Mac>:4100` |

An Android app needs cleartext traffic allowed for the address, because the service has no HTTPS. An iOS app needs `NSAllowsLocalNetworking` in its `Info.plist` for the same reason.

## Read events

| Route                                          | Answer                                                |
| ---------------------------------------------- | ----------------------------------------------------- |
| `GET /api/recordings`                          | Every recording's summary, newest first               |
| `GET /api/recordings/{id}`                     | One recording's summary                               |
| `GET /api/recordings/{id}/events`              | The stored events, as they were sent                  |
| `GET /api/recordings/{id}/events?format=rrweb` | The events for rrweb's player, converted where needed |
| `GET /api/recordings/{id}/live`                | The same events as they arrive, as server-sent events |
| `GET /api/live`                                | Every recording that is receiving, in one such stream |
| `DELETE /api/recordings/{id}`                  | Deletes the recording                                 |

## Settings

Of the dev server. The published collector has options, and variables that start with `LOCAL_REPLAY_`.

| Variable             | Default  | Meaning                                                          |
| -------------------- | -------- | ---------------------------------------------------------------- |
| `PORT`               | `4100`   | The port the service listens on                                  |
| `COLLECTOR_DATA_DIR` | `./data` | Where recordings are stored                                      |
| `COLLECTOR_API_KEY`  | not set  | When set, the keys the ingest route accepts, separated by commas |

Recordings are kept in `data/`, which git ignores: one folder per recording, with `events.ndjson` and `meta.json`. Delete a folder to delete a recording.

## Fonts

The replay draws text in the fonts of a stock Android (Roboto, Noto Serif, Dancing Script), which the service carries as packages. `src/lib/replayFonts.ts` lists them. A recording made in another font is drawn in the browser's own font, and its lines can come out wider or narrower than on the device.

## Watch a recording live

Open a recording that is still arriving and choose **Live** above the player; a recording that got events in the last 30 seconds opens in Live by itself. The view shows the screen the app is on and follows it, less than a second behind. Events that arrive by POST are shown a batch at a time, up to 5 seconds late.

The view is rrweb's player in its own live mode. It shows one recording. When the app starts a new recording, open that one from the list.

## Watch every device live

**Live devices**, at `http://localhost:4100/live`, shows the screen of every device that is sending now, side by side, each in a live view. A device appears with its first events. It leaves when it has sent nothing for 30 seconds, or when its app pauses or stops the recording: an idle device is not shown. It comes back with its next events. Click a device to open its recording.

A device here is a recording that is receiving: the wireframe format has no ID for a device. An app that starts a new recording shows twice for a moment, until the old recording has been quiet for 30 seconds.

The page reads all the devices from one stream, `GET /api/live`, because a browser keeps only a few connections open to one address. The service knows which recordings are receiving from what it stored since it started, so after a restart a device shows again with its next events.

## Layout

```text
src/routes/                  pages, the ingest route and the read API
src/server/                  storage, ingest, conversion and the live stream; server only
src/lib/                     server functions and helpers the pages use, and the page's end of the stream of live devices
src/cli/                     the published collector: its command, its options and its server
src/components/              the player, the live player and the live view both live pages use, the event list
scripts/                     sends the made-up recording, and builds and checks the published collector
npm/                         the package.json and the README of the npm package
test/                        tests for parsing, ordering, the summary, the live views and the published collector's server
```

## Check

```sh
pnpm --filter collector-service test
pnpm --filter collector-service typecheck
```

## Lint and format

[ESLint](https://eslint.org) finds what is likely wrong in the code, with its recommended rules and those of [typescript-eslint](https://typescript-eslint.io) and [React Hooks](https://react.dev/reference/eslint-plugin-react-hooks), and [Prettier](https://prettier.io) lays the code out, with its defaults. CI runs both. From the repo root:

```sh
pnpm --filter collector-service format
pnpm --filter collector-service lint
```

`format` lays the code out, and `lint` checks it and changes nothing. The rules are in `eslint.config.js`. One is not a default: a file has at most 400 lines, tests aside. Where the code breaks one on purpose, a comment beside it turns the rule off and says why. `src/routeTree.gen.ts` is left out: TanStack Router writes it.

## Releases

A release is a tag such as `local-replay-v0.1.1` on `main`. The converter is built in, so a new converter reaches people with the collector's next version.

1. Change the version with `pnpm release:version local-replay <version>`, from the repo root. It also closes the [changelog](CHANGELOG.md). Merge the change to `main`.
2. The project owner pushes the tag. A tag is never moved or deleted.
3. The `local-replay-release` workflow checks the tag, runs the type check and the tests, builds the package and checks it. It then stages it on npm, and publishes the image to `ghcr.io/rrmobile-io/local-replay` for Intel and ARM.
4. The project owner approves the staged version on npmjs.com, as for the [converter](../../sdks/convert/DEVELOPMENT.md#releases), and publishes the draft of the GitHub release.

The first version needs two steps by hand, once:

- npm sets trusted publishing on a package that exists. The project owner publishes the first version from the release commit, before the tag: `pnpm --filter collector-service package`, then `npm publish` in `build/package`. Then they add the trusted publisher, `local-replay-release.yml`, as for the converter.
- GitHub makes a new image private. The project owner makes it public in the package's settings after the workflow's first run.
