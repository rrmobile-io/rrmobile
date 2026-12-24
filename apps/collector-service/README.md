# Collector service

An internal backend for development. It receives recordings from an SDK, stores them on disk, runs the converter from [`sdks/convert`](../../sdks/convert/README.md) and replays them in an admin UI. It is not an example app, not a production backend and not part of what the project publishes.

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

The service runs as a dev server only. `pnpm --filter collector-service build` checks that it builds; there is no production start command.

## Send events

```text
POST http://localhost:4100/recordings/{recordingId}/events
Content-Type: application/x-ndjson
Authorization: Bearer <any key>
```

The body is one event per line: wireframe-format events, or rrweb's own events when the recording's metadata says `eventFormat: rrweb`, which the service then replays as they are. This is the route `@rrweb/browser-client` posts to when it has no WebSocket.

A recording that rrweb made itself is taken too when its metadata has no `eventFormat`: rrweb's browser client does not say it, so a page that starts the client itself sends such a recording. Its first meta event has no `rrmobile` object, which is how the service tells it from a recording in the wireframe format then. The web app of [`apps/kmp`](../kmp/README.md#recording) sends through the same client and says `eventFormat: rrweb`. It is stored and replayed as it is, with no conversion, and the admin UI shows its platform as unknown.

The WebSocket it tries first is here too: `ws://localhost:4100/recordings/{recordingId}/events/ws?token=<public API key>`, one event as JSON per text message. An uploader that speaks the rrweb Cloud protocol can be pointed at this service with either address.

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
src/components/              the player, the live player and the live view both live pages use, the event list
scripts/send-sample.mjs      sends a made-up recording
test/                        tests for parsing, ordering, the summary and the live views
```

## Check

```sh
pnpm --filter collector-service test
pnpm --filter collector-service typecheck
```
