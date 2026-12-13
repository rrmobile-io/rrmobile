---
title: Recorder
description: How a recording is started and stopped, the calls available while recording, and how events reach the emit callback.
status: draft
order: 1
---

# Recorder

The recorder is the core of every SDK. It matches rrweb's `record` function: one call starts a recording and returns the way to stop it. Differences from rrweb are marked on this page and listed in [rrweb parity](/api/rrweb-parity).

## Calls

| Call                                     | rrweb                         | What it does                                                        |
| ---------------------------------------- | ----------------------------- | ------------------------------------------------------------------- |
| `record(options) → stop`                 | `record(options)`             | Starts a recording                                                  |
| `stop()`                                 | the function `record` returns | Stops the recording                                                 |
| `addCustomEvent(tag, payload)`           | `record.addCustomEvent`       | Adds a custom event                                                 |
| `addAnnotation(annotation)`              | `record.addAnnotation`        | Adds a caption or a timeline marker                                 |
| `takeFullSnapshot(isCheckout?: boolean)` | `record.takeFullSnapshot`     | Emits a meta event and a full snapshot now                          |
| `setScreenName(name)`                    | none                          | Names the current screen                                            |
| `recordWebView(webView, options)`        | none                          | Records the page inside a web view. See [Web views](/api/web-views) |

rrweb's `record.freezePage` and `record.mirror` are not part of v1. See [rrweb parity](/api/rrweb-parity).

## Starting

1. `record(options)` MUST start a recording and return a `stop` handle. The options are defined in [Options](/api/options).
2. `options.emit` is required. Where the language allows it, leaving `emit` out MUST be a compile-time error. rrweb reports it at run time.
3. One app process has at most one active recording. A call to `record` while a recording is active MUST NOT start a second one. It reports an error to the `errorHandler` passed in that call and returns a `stop` handle that does nothing.
4. The first two events of a recording MUST be a meta event followed by a full snapshot. If the app shows no UI when `record` is called, the recorder waits and emits them when a UI appears.
5. Every recording starts fresh. A wireframe ID from an earlier recording has no meaning in a new one.
6. The recorder has no recording ID and no idea of a session. Those belong to the uploader ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)).

## Emit

1. The recorder MUST deliver every event by calling `emit(event, isCheckout)`.
2. Events MUST be delivered one at a time and in the order they happened. `emit` is never called twice at the same moment.
3. Every event has rrweb's envelope: `type`, `data` and `timestamp` ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)). `timestamp` is milliseconds since the Unix epoch, taken when the event happened. What `data` holds is defined in [Events](/format/events).
4. `isCheckout` is `true` for the meta event and the full snapshot produced by a [checkout](#checkout), by a [screen change](#screens) or by `takeFullSnapshot(true)`. It is `false` for every other event.
5. Blocking and masking MUST be applied before an event reaches `emit` ([decision 0007](/architecture/decisions/0007-default-masking)).
6. Each plugin's `eventProcessor` runs on the event before `emit` receives it. See [Plugins](/api/plugins).
7. The recorder does not keep an event after `emit` returns and never delivers it again. Storing and sending events is the job of the app or an uploader.
8. If `emit` throws, the recorder reports the error to `errorHandler` and carries on.
9. `emit` SHOULD return quickly. Each [platform page](/platforms/android) says which thread calls it.

## Checkout

A checkout is a new full snapshot taken in the middle of a recording, so that a replay can start from that point without the events before it. The rules are rrweb's.

1. With `checkoutEveryNth` set to N, the recorder MUST take a checkout when N incremental events have been emitted since the last full snapshot. Custom, plugin and annotation events are not counted.
2. With `checkoutEveryNms` set to N, the recorder MUST take a checkout when an incremental event is emitted more than N milliseconds after the last full snapshot.
3. A checkout emits a meta event and then a full snapshot, both with `isCheckout` set to `true`.
4. With neither option set, the recorder takes no checkouts of this kind.

## Stopping

1. `stop()` MUST end the recording. `emit` MUST NOT be called after `stop` returns.
2. `stop` MAY be called from inside `emit`.
3. Calling `stop` a second time does nothing.
4. `stop` emits no closing event. rrweb emits none either.
5. After `stop`, `record` may be called again to start a new recording.

## While recording

### addCustomEvent

`addCustomEvent(tag: string, payload: JSON value)` emits a custom event that carries `tag` and `payload`.

1. `payload` is any value that can be written as JSON.
2. The SDK MUST NOT mask or change `payload`. What goes into it is the developer's responsibility.
3. When no recording is active, the call MUST do nothing and MUST NOT throw. rrweb throws here. An uploader keeps such calls for later ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)); the recorder does not.

### addAnnotation

`addAnnotation(annotation)` emits an annotation event. An annotation is one of:

| Type             | Fields | Meaning                                                                                                    |
| ---------------- | ------ | ---------------------------------------------------------------------------------------------------------- |
| `caption`        | `text` | Shows `text` as a caption during replay until the next caption. Empty or missing `text` clears the caption |
| `timelineMarker` | `text` | Puts a marker with `text` on the replay timeline. `text` MUST NOT be empty                                 |

1. `text` is plain text. It MAY contain line breaks.
2. A timeline marker with empty `text` MUST be ignored.
3. When no recording is active, the call MUST do nothing and MUST NOT throw. rrweb throws here.

### takeFullSnapshot

`takeFullSnapshot(isCheckout?: boolean)` emits a meta event and a full snapshot now. `isCheckout` defaults to `false` and is passed on to `emit`. When no recording is active, the call MUST do nothing and MUST NOT throw. rrweb throws here.

## Screens

rrweb names a page by its address and starts over when the page changes. An app has screens, and the recorder has to learn their names. rrweb has no call for this.

1. Every meta event carries the name of the current screen, where rrweb puts the page address.
2. Each SDK names screens automatically from what its platform offers. Each [platform page](/platforms/android) says how.
3. `setScreenName(name: string)` sets the name of the current screen. The name holds until the next call or until the platform reports a new screen.
4. When the name of the current screen changes, the recorder MUST emit a meta event and then a full snapshot, both with `isCheckout` set to `true`.
5. Setting the name the screen already has does nothing.
6. When no recording is active, `setScreenName` MUST NOT throw. The name is kept and used by the next recording until the platform reports a new screen.

## App lifecycle

rrweb has nothing like this, because a web page is not sent to the background the way an app is.

1. When the app goes to the background, the recorder MUST emit a lifecycle event and stop observing the UI.
2. When the app returns to the foreground, the recorder MUST emit a lifecycle event and then take a checkout.
3. Going to the background does not end the recording.
4. A lifecycle event is a plugin event with the reserved plugin name `rrmobile/lifecycle@1` ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)). Its payload is defined in [Events](/format/events#plugin).

## Errors

1. The recorder MUST NOT throw into the app and MUST NOT crash it ([principle 5](/principles)).
2. When something inside the recorder fails, the recorder MUST call `errorHandler(error)` if one was supplied.
3. rrweb throws the error again unless `errorHandler` returns `true`. rrmobile never throws it again, so `errorHandler` returns nothing.
4. After an error it cannot recover from, the recorder reports it and then stops, as if `stop` had been called.
5. An option with an invalid value, such as a negative number, is reported to `errorHandler` and replaced by its default.
