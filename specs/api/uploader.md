---
title: Uploader
description: The uploader's calls and options, the recording ID, the events it adds, and how it sends events to a backend with the rrweb Cloud protocol.
status: accepted
order: 6
---

# Uploader

An uploader wraps the recorder and sends its events to a backend. It is a separate module, so an app can use the recorder alone. This page defines the uploader for the rrweb Cloud protocol.

The model is `@rrweb/browser-client` at the rrweb release that [rrweb parity](/api/rrweb-parity#tracked-release) tracks. The uploader has the same calls and options and sends the same messages, wherever they make sense in an app. [Differences from rrweb](#differences-from-rrweb) lists where it does not.

## Calls

| Call                           | What it does                                                               |
| ------------------------------ | -------------------------------------------------------------------------- |
| `start(options)`               | Starts the recorder and starts sending its events                          |
| `stop(resetRecordingId)`       | Stops the recorder and closes the recording                                |
| `getRecordingId()`             | Returns the [recording ID](#recording-id)                                  |
| `addCustomEvent(tag, payload)` | Adds a [custom event](/api/recorder#addcustomevent)                        |
| `addAnnotation(annotation)`    | Adds an [annotation](/api/recorder#addannotation)                          |
| `addMeta(payload)`             | Adds to the [recording's metadata](#recording-metadata)                    |
| `addPageviewMeta(payload)`     | Adds metadata for the current screen, as a custom event of `pageview-meta` |

### start

1. `start` MUST start the recorder with the [record options](#options) it was given and with its own `emit`.
2. When the uploader is already started, `start` MUST first stop it as `stop(false)` does, and then start again.
3. `start` MUST NOT throw. When it cannot start, for example because `serverUrl` is not a URL, it reports the error to `errorHandler` and records nothing.
4. An app that uses the uploader does not call the recorder's `record` itself. Only one recording can be active ([Recorder](/api/recorder#starting)).

### stop

1. `stop` MUST stop the recorder, send a [close event](#events-the-uploader-adds) and then send what is still in the [queue](#sending), once.
2. `stop(true)` forgets the recording ID. The next `start` begins a new recording, numbered from 0.
3. `stop(false)` keeps the recording ID and the numbering. The next `start` in the same process carries on with the same recording.
4. `stop` discards custom events and annotations that are still [waiting for the recording to start](#before-the-recording-starts). A call made after `stop` and before the next `start` is not kept either.
5. `stop` without a started uploader does nothing, except that `stop(true)` still forgets the recording ID.

### addCustomEvent and addAnnotation

1. While the recorder is recording, these calls are the recorder's own calls.
2. Before that, the uploader keeps them. See [Before the recording starts](#before-the-recording-starts).

### addMeta and addPageviewMeta

1. `payload` is a list of names with values. A value is a string, a number or a boolean.
2. `addMeta(payload)` is `addCustomEvent("recording-meta", payload)`. The backend merges the payload into the recording's metadata.
3. `addPageviewMeta(payload)` is `addCustomEvent("pageview-meta", payload)`. In an app it describes the current [screen](/api/recorder#screens).

## Options

`start` takes the uploader's own options and every [record option](/api/options).

| Option                  | Type                                     | Default    | What it does                                                                                                 |
| ----------------------- | ---------------------------------------- | ---------- | ------------------------------------------------------------------------------------------------------------ |
| `serverUrl`             | string                                   | required   | Where events are sent. See [Addresses](#addresses)                                                           |
| `publicApiKey`          | string                                   | required   | The backend's public, write-only key. Sent with every request                                                |
| `meta`                  | names with values                        | empty      | Added to the [recording's metadata](#recording-metadata) when the recording starts                           |
| `includePii`            | boolean                                  | `false`    | The recorder's [`includePii`](/api/options#metadata). It also decides what the uploader puts in the metadata |
| `emit`                  | `(event, isCheckout: boolean) → nothing` | none       | Also receives every event of the recorder, after the uploader has numbered it                                |
| `sessionTimeout`        | number of milliseconds                   | `1800000`  | Time in the background after which the app's return starts a new recording                                   |
| `maxQueueBytes`         | number of bytes                          | `10000000` | The most the [queue](#queue-limit) may hold                                                                  |
| `sendInterval`          | number of milliseconds                   | `5000`     | How long an event waits in the queue before the queue is sent by [POST](#post)                               |
| `maxRetryInterval`      | number of milliseconds                   | `60000`    | The wait doubles after each request that failed, up to this                                                  |
| `requestTimeout`        | number of milliseconds                   | `30000`    | A request with no answer by then has failed                                                                  |
| `maxRequestBytes`       | number of bytes                          | `65000`    | The most one request carries, but for a single event that is larger                                          |
| `maxSocketMessageBytes` | number of bytes                          | `1000000`  | An event larger than this is sent by POST, also while the [WebSocket](#websocket) is open                    |
| `compressRequests`      | boolean                                  | `false`    | Compresses the requests sent by [POST](#post) with gzip. See [Compressed requests](#compressed-requests)     |
| `allowedRedirects`      | `any`, `sameHost` or `none`              | `any`      | Which redirects the uploader follows. See [Redirects and cookies](#redirects-and-cookies)                    |

1. `emit` is optional here, because the uploader supplies the recorder's `emit` itself.
2. `allowedRedirects`, `compressRequests` and every option above that is a number are rrmobile's own.
3. Every other record option is passed to the recorder unchanged. Uploader errors go to the record option `errorHandler`.
4. A number below its least is reported to `errorHandler`, and its default is used. The uploader starts all the same. The least is 0 for `sessionTimeout`, 1,000 for `sendInterval`, `maxRetryInterval` and `requestTimeout`, and 1 for the options that are a number of bytes.
5. A `maxRetryInterval` below `sendInterval` counts as `sendInterval`.
6. `sendInterval`, `maxRetryInterval`, `requestTimeout` and `maxRequestBytes` are about POST. While the WebSocket is open and usable they change nothing, but for an event over `maxSocketMessageBytes`.

### Options from data

`UploadOptions.from(settings, base)` reads the uploader's options as [`RecordOptions.from`](/api/options#options-from-data) reads the recorder's, with the same rules. `base` is always needed.

1. The names and values are those of the table above. `allowedRedirects` is the text `any`, `sameHost` or `none`.
2. The record options are a map under `record`. A record option beside it, such as `includePii`, is not known there.
3. `meta` changes the base key by key. A value is a text, a number, `true` or `false`.
4. `serverUrl` and `publicApiKey` are not read, and are reported: who can change an app's settings could otherwise send its recordings elsewhere. `emit`, `domain` and `visitor` are not read either. The app sets them in the base.
5. Mistakes are reported to the `errorHandler` of the base's record options.

## Recording ID

1. The recording ID is a random UUID, written in lowercase with hyphens. The uploader makes it; the app cannot supply one.
2. `getRecordingId()` returns the current recording ID. When there is none it makes one, and the next `start` uses it.
3. The recording ID is kept in memory. A new process of the app always begins a new recording.
4. When the app returns to the foreground after more than `sessionTimeout` in the background, the uploader MUST begin a new recording before it sends anything else:
   1. it sends a `close-permanent` event to the old recording, with the time the app went to the background, and sends what the old recording's queue still holds, once;
   2. it makes a new recording ID and numbers its events from 0;
   3. it sends the [recording's metadata](#recording-metadata) again;
   4. the [lifecycle event](/api/recorder#app-lifecycle) for the return, and the checkout the recorder takes after it, are the first events of the new recording.
5. The uploader learns that the app went to the background, and that it returned, from the recorder's lifecycle events.

## Events the uploader adds

The uploader sends every event the recorder emits. It adds these, each a [custom event](/format/events#custom):

| Tag               | Payload                                         | When                                               |
| ----------------- | ----------------------------------------------- | -------------------------------------------------- |
| `recording-meta`  | The [recording's metadata](#recording-metadata) | First, each time `start` or a new recording begins |
| `close-permanent` | `{}`                                            | `stop(true)`, and a recording that timed out       |
| `close-temporary` | `{}`                                            | `stop(false)`                                      |

1. A close event is sent only when the recorder emitted at least one event since `start`.
2. The uploader's own events do not pass through record plugins and are not passed to the `emit` option, as in rrweb.

### Numbering

1. Every event the uploader sends carries a top-level `sequenceId`: its place in the recording, counting from 0 with no number left out.
2. A `recording-meta` event has no `sequenceId`, whether it comes from the uploader or from `addMeta`. A backend stores metadata apart from the recording's events.
3. An event is numbered before the `emit` option sees it and before anything is sent. The `emit` option receives the number with the event.
4. Numbering carries on after `stop(false)` and starts again from 0 for a new recording ID.
5. Numbers, not timestamps, give the order of a recording. Events can share a timestamp, and an upload that is tried again can arrive after newer events.

### Recording metadata

The payload of the first `recording-meta` event, in this order. A later entry replaces an earlier one with the same name.

| Name               | Value                                                                                                             | Sent                                    |
| ------------------ | ----------------------------------------------------------------------------------------------------------------- | --------------------------------------- |
| `domain`           | The app's ID: the application ID on Android, the bundle ID on iOS                                                 | Always                                  |
| `includePii`       | The `includePii` option                                                                                           | Always                                  |
| `recordingId`      | The recording ID                                                                                                  | When `serverUrl` has no `{recordingId}` |
| `visitor`          | A random UUID that the uploader keeps in the app's private storage                                                | With `includePii`                       |
| `timezone`         | The device's time zone, such as `Europe/Berlin`                                                                   | With `includePii`                       |
| `language`         | The user's first language, such as `en-US`                                                                        | Always                                  |
| `screenWidth`      | The screen's width in [points](/glossary)                                                                         | With `includePii`                       |
| `screenHeight`     | The screen's height in points                                                                                     | With `includePii`                       |
| `devicePixelRatio` | Pixels per point                                                                                                  | With `includePii`                       |
| the `meta` option  | Each of its entries                                                                                               | Always                                  |
| `recordVersion`    | The uploader's version                                                                                            | Always                                  |
| `eventFormat`      | What the recording's events are: `wireframe` for the [wireframe format](/format/), `rrweb` for rrweb's own events | Always                                  |

1. `includePii: false` tells the backend not to store the sender's network address or device details either.
2. The `visitor` value stays the same until the app's data is cleared. Without `includePii` the uploader MUST NOT create or read it.
3. `recordVersion` and `eventFormat` are the uploader's to say: an entry of the same name in the `meta` option does not replace them.
4. A backend reads `eventFormat` before any event, and converts only a `wireframe` recording. A recording whose metadata does not say is in the wireframe format.

### Before the recording starts

1. `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta` MAY be called before `start`, and after `start` while the recorder has not emitted its first full snapshot.
2. The uploader MUST keep each such call with the time of the call, and a copy of its payload as it was then.
3. Right after the recorder's first full snapshot the uploader MUST emit the kept events in the order of the calls, with their own timestamps. They are numbered and reach the `emit` option like any other event, but do not pass through record plugins.
4. The uploader keeps at most 1,000 calls. When one more is made, the oldest is dropped. An app that never starts the uploader therefore holds no more than that.
5. A call made after `stop` and before the next `start` MUST NOT be kept. An app stops the uploader when its user does not want to be recorded, and nothing from that time may be sent later.

## Sending

### Addresses

1. `{recordingId}` in `serverUrl` is replaced by the recording ID. When `serverUrl` has no `{recordingId}`, the uploader adds the query parameter `recordingId` instead.
2. The WebSocket address is `serverUrl` with `http` read as `ws` and `https` as `wss`, and with the query parameter `token` set to `publicApiKey`.
3. The POST address is `serverUrl` without a `/ws` at the end of its path, and without `token`.
4. The usual form is `https://host/recordings/{recordingId}/events/ws`.

### WebSocket

1. The uploader opens the WebSocket when the recorder emits its first event, not at `start`.
2. Each event is one text message: the event as JSON.
3. While the socket is not open, events wait in the queue. When it opens, the uploader sends the queue in order.
4. When the socket fails or is closed by the backend, the uploader opens it again after a wait. The first wait is between 0.5 and 1.5 seconds, chosen at random; each next wait is twice as long, up to 64 times the first.
5. When the backend sends a message that is JSON with `"type": "error"`, or with `"type": "upstream-result"` and no true `ok`, the uploader MUST stop sending over that socket. Events then wait in the queue and go out by POST. Any other message is ignored.
6. An event whose JSON has more than `maxSocketMessageBytes` bytes MUST NOT be sent over the socket. It is sent at once, in a POST of its own. When that fails, the event goes to the front of the queue and is sent by POST until it is accepted. The events behind it wait, also when the socket is open.
7. The uploader offers to compress its messages when it opens the socket, with `permessage-deflate` ([RFC 7692](https://www.rfc-editor.org/rfc/rfc7692)), on Android, on iOS and on the desktop with Kotlin Multiplatform. The backend decides: when it takes the offer, messages are compressed, and when it does not, they are sent as they are. An event is the same text either way, and `maxSocketMessageBytes` and `maxQueueBytes` count it as it is before it is compressed.

### POST

```text
POST <POST address>
Content-Type: application/x-ndjson
Authorization: Bearer <publicApiKey>

<event as JSON>
<event as JSON>
```

1. The uploader looks at the queue `sendInterval` after an event enters it, and again after each wait in rule 3. When the socket is open and usable, the queue is sent over it. Otherwise the queue is sent by POST.
2. One request carries events from the front of the queue, in order, up to `maxRequestBytes`. An event that is larger than that goes in a request of its own. Requests follow each other until the queue is empty; an event that enters the queue meanwhile goes out with them.
3. Any `2xx` answer means the events were accepted. Anything else, an error or no answer within `requestTimeout` means they were not: they go back to the front of the queue and the wait before the next look doubles, up to `maxRetryInterval`. A request that succeeds sets the wait back to `sendInterval`.
4. The defaults, 5 seconds, 60 seconds, 30 seconds and 65,000 bytes, are rrweb's numbers. A backend sees the same requests from an app that leaves them as from a web page.

### Compressed requests

A client cannot ask whether a backend reads a compressed request, so the app says it, with `compressRequests`.

1. With `compressRequests: true`, the uploader MUST send a request whose body has 1,024 bytes or more with its body compressed with gzip and with the header `Content-Encoding: gzip`. The other headers stay as they are. A shorter body is sent as it is, so a backend has to take both.
2. `maxRequestBytes`, `maxSocketMessageBytes` and `maxQueueBytes` count the events before they are compressed.
3. When the backend answers a compressed request with 400 or 415, the uploader MUST send the same events again at once, uncompressed, also after `stop`. It compresses nothing more until the next `start`, and reports this to `errorHandler` once. A backend that cannot read gzip then costs one request, and not the recording.
4. Any other answer, and no answer, is treated as for a request that is not compressed.
5. A redirect that keeps the body keeps the header with it.
6. The option changes nothing about the [WebSocket](#websocket).
7. It has no effect on the web. A page may send the header to another site only when that site allows it, and a request that is refused for this looks like one with no network, so rule 3 could not help.
8. The uploader MUST NOT compress on the thread that runs the UI.

### Redirects and cookies

1. `allowedRedirects` says what the uploader does when the backend answers a request, or the opening of the WebSocket, with a redirect. With `any`, the default, it follows the redirect, as rrweb's client does in a browser.
2. With `sameHost` it follows a redirect only to the same scheme, host and port as the address it asked. With `none` it follows no redirect.
3. A redirect that is not followed is an answer that is not `2xx`: the events were not accepted ([POST](#post), rule 3).
4. A request that follows a redirect carries `publicApiKey` only to the same scheme, host and port as the address the uploader asked. To any other it goes without the key, as a browser sends it for rrweb's client. A backend that redirects to another host cannot tell the sender there by the key.
5. The uploader MUST NOT store a cookie and MUST NOT send one. The backend knows the recording by its ID and the sender by `publicApiKey`.
6. The uploader does not set the headers its platform adds to every request, such as `User-Agent` and `Accept-Language`. They are not covered by `includePii`.

### Queue limit

rrweb's client has no limit. An app can be without a network for hours, so the uploader has one.

1. The queue MUST NOT hold more than `maxQueueBytes` of JSON. An event is always accepted into an empty queue, whatever its size.
2. An event that would take the queue over the limit is dropped, and so is every event after it. The uploader reports the loss to `errorHandler` once. What the queue already holds is kept: it is the recording up to the gap, and it can be replayed.
3. A `recording-meta` event is never dropped.
4. When the queue has been sent, the uploader asks the recorder for a full snapshot. It accepts events again from the next [meta event](/format/events#meta), so what is sent after the gap can be replayed too.
5. Dropped events keep their `sequenceId`, so the backend can see that events are missing.

### In the background

1. When the app goes to the background the uploader MUST send what the queue holds: over the socket when it is open and usable, otherwise by POST at once.
2. It then closes the socket. The uploader holds no WebSocket while the app is in the background.
3. It keeps sending by POST until the queue is empty, and then does nothing until the next event.
4. The socket is opened again with the first event after the app returns. A backend that stopped the socket (rule 5 of [WebSocket](#websocket)) is tried again then.

### What can be lost

1. Events in the queue when the app's process ends.
2. Events that were handed to a WebSocket that then broke. The protocol has no acknowledgment.
3. Events dropped by the [queue limit](#queue-limit), and what the one attempt after `stop` or after a timed-out recording could not send.

A queue on disk would close the first and the third. It is planned and not specified.

## Errors

1. The uploader MUST NOT throw into the app and MUST NOT crash it ([principle 5](/principles)).
2. A wrong option, a lost queue and a failure inside the uploader are reported to `errorHandler`.
3. A request that fails is not reported to `errorHandler`, because it is tried again. The uploader writes it to the platform's log, as rrweb writes it to the console.

## Differences from rrweb

| `@rrweb/browser-client`                                    | rrmobile                                                                                     |
| ---------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| `serverUrl` defaults to rrweb Cloud                        | Required. rrweb Cloud does not replay the wireframe format                                   |
| `autostart`, `jsSource`, `jsEntrypoint`                    | Not applicable. They belong to a script tag                                                  |
| `recordCommitHash`, `jsSource`, `jsEntrypoint` metadata    | Not sent                                                                                     |
| No `eventFormat` metadata: its events are always rrweb's   | Sent, so a backend knows which events to convert                                             |
| `domain` is the page's host name                           | The app's ID                                                                                 |
| `title` and `referrer` in the meta event                   | Not applicable. The meta event carries the [screen name](/format/events#meta)                |
| `page-hidden` and `page-visible` custom events             | Not sent. The recorder's [lifecycle events](/api/recorder#app-lifecycle) say the same        |
| Stops the recorder when the page is frozen                 | The recorder stops observing in the background by itself                                     |
| The recording ID lives as long as the browser tab          | As long as the process, and no longer than `sessionTimeout` in the background                |
| The visitor ID is a cookie that lasts a year               | A value in the app's private storage                                                         |
| No limit on the queue                                      | `maxQueueBytes`                                                                              |
| The waits and the size of a request are fixed              | The same by default, and [options](#options) of the uploader                                 |
| Compresses no request                                      | `compressRequests`, off by default                                                           |
| An event of over 1,000,000 characters is sent by POST once | `maxSocketMessageBytes`, in bytes, and the event is sent again when its POST fails           |
| A POST that takes over 30 seconds is left running          | It is cancelled after `requestTimeout`, 30 seconds by default, and its events are sent again |
| `emit` may be the name of a global function                | A function only                                                                              |
| Sets `slimDOMOptions`, `maskAllInputs`, `inlineStylesheet` | Not needed. The recorder's defaults already mask every input                                 |

## Not in this version

- A queue on disk, so that events survive the end of the process and a long time without a network.
- An option to send only on an unmetered network.
