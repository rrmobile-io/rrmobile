---
title: Plugins
description: The record plugin interface, which lets a plugin add events to a recording or change events before emit, and how uploaders differ from it.
status: draft
order: 4
---

# Plugins

A record plugin extends the recorder without changing it. The interface is rrweb's `RecordPlugin`. A developer passes plugins in the `plugins` [option](/api/options#delivery).

In rrweb, console logs and network requests are recorded by plugins. rrmobile leaves both out of v1 ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)); when they come, they come as record plugins.

## A record plugin

| Field            | Type                                  | Required | Meaning                                                          |
| ---------------- | ------------------------------------- | -------- | ---------------------------------------------------------------- |
| `name`           | string                                | yes      | Identifies the plugin. It appears in every event the plugin adds |
| `observer`       | `(callback, context, options) → stop` | no       | Starts watching something and reports what it sees               |
| `eventProcessor` | `(event) → event`                     | no       | Changes an event before it reaches `emit`                        |
| `options`        | any value                             | no       | Passed to `observer` unchanged                                   |

rrweb's `getMirror` field is not part of v1.

## Names

1. A plugin's `name` MUST NOT start with `rrmobile/`. Those names are reserved for the events the recorder itself emits as plugin events, such as `rrmobile/lifecycle@1` ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)).
2. A plugin with a reserved name is left out of the recording, and the recorder reports an error to `errorHandler`.

## Observer

1. The recorder MUST call each plugin's `observer` once, when the recording starts.
2. Each time the observer calls `callback(payload)`, the recorder MUST emit a plugin event that carries the plugin's `name` and the `payload`.
3. `payload` is any value that can be written as JSON. The recorder MUST NOT mask or change it.
4. The observer returns a `stop` handle. The recorder MUST call it when the recording stops.
5. `context` is what the plugin needs from the platform to do its work. In rrweb it is the page's `window`. Each [platform page](/platforms/android) defines it.

## Event processor

1. Before an event reaches `emit`, the recorder MUST pass it through the `eventProcessor` of every plugin, in the order the plugins were given.
2. An event processor returns the event to deliver. It MAY add fields to it. rrweb's sequential-ID plugin works this way.
3. An event processor MUST NOT be used to undo masking. It only ever sees events that are already masked.

## Errors

If an `observer` or an `eventProcessor` throws, the recorder reports the error to `errorHandler` and carries on. A failed event processor is skipped for that event.

## Uploaders are not record plugins

[Decision 0005](/architecture/decisions/0005-callback-and-uploader-plugins) gives uploading to uploader plugins. An uploader is not passed in `plugins`. It is a separate module that wraps the recorder, the way `@rrweb/browser-client` wraps `record` ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)):

- it has its own start and stop calls and supplies `emit` itself;
- it creates the recording ID and starts a new one after a cold start or a long absence;
- it keeps custom events and annotations added before the recording starts;
- it sends events with the rrweb Cloud protocol.

**The uploader's API page is not written yet.** See [Open questions](/open-questions).
