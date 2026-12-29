---
title: Events
description: Every event an rrmobile SDK emits, with its rrweb type number and what its data holds.
status: draft
order: 1
---

# Events

Every event has rrweb's envelope and rrweb's numbers ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)). An event that rrweb already has keeps rrweb's `data` shape. Where a field is rrmobile's own, this page says so.

## Envelope

```json
{
  "type": 3,
  "data": { "source": 3, "id": 12, "x": 0, "y": 480 },
  "timestamp": 1765432100950
}
```

| Field       | Type   | Meaning                                                          |
| ----------- | ------ | ---------------------------------------------------------------- |
| `type`      | number | The kind of event. One of rrweb's `EventType` numbers            |
| `data`      | object | What happened. Its shape depends on `type`                       |
| `timestamp` | number | Milliseconds since the Unix epoch, taken when the event happened |

1. An event is one JSON object. Text is UTF-8.
2. Events are emitted in order. An event's `timestamp` is never lower than the one before it.
3. An optional field with no value is left out. It is not written as `null`. The one exception is in [UI changes](#ui-change), where `null` removes a property.
4. Every position and size is a number of [points](/format/wireframes#units).

## The events

| `type` | `source` | Event                                   | rrweb name                                |
| ------ | -------- | --------------------------------------- | ----------------------------------------- |
| 4      |          | [Meta](#meta)                           | `Meta`                                    |
| 2      |          | [Full snapshot](#full-snapshot)         | `FullSnapshot`                            |
| 3      | 0        | [UI change](#ui-change)                 | `IncrementalSnapshot`, `Mutation`         |
| 3      | 2        | [Touch interaction](#touch-interaction) | `IncrementalSnapshot`, `MouseInteraction` |
| 3      | 6        | [Touch move](#touch-move)               | `IncrementalSnapshot`, `TouchMove`        |
| 3      | 1        | [Mouse move](#mouse-move)               | `IncrementalSnapshot`, `MouseMove`        |
| 3      | 3        | [Scroll](#scroll)                       | `IncrementalSnapshot`, `Scroll`           |
| 3      | 4        | [Viewport resize](#viewport-resize)     | `IncrementalSnapshot`, `ViewportResize`   |
| 3      | 5        | [Input](#input)                         | `IncrementalSnapshot`, `Input`            |
| 5      |          | [Custom](#custom)                       | `Custom`                                  |
| 8      |          | [Annotation](#annotation)               | `Annotation`                              |
| 6      |          | [Plugin](#plugin)                       | `Plugin`                                  |

An SDK MUST NOT emit any other `type` or `source`. [rrweb parity](/api/rrweb-parity#events) lists the rrweb events that rrmobile leaves out.

## Meta

Says which screen is showing, how large the app's window is and where the recording was made. A meta event always comes directly before a full snapshot.

```json
{
  "type": 4,
  "timestamp": 1765432100000,
  "data": {
    "href": "Checkout",
    "width": 411,
    "height": 891,
    "rrmobile": {
      "version": 1,
      "platform": "android",
      "toolkit": "compose",
      "sdk": "0.1.0",
      "appVersion": "2.3.0",
      "appBuild": "2030",
      "osVersion": "17",
      "density": 2.625,
      "layoutDirection": "ltr"
    }
  }
}
```

| Field             | Type   | Meaning                                                          |
| ----------------- | ------ | ---------------------------------------------------------------- |
| `href`            | string | The name of the current screen. rrweb puts the page address here |
| `width`, `height` | number | The size of the app's window                                     |
| `rrmobile`        | object | rrmobile's own. rrweb has no such field                          |

The fields of `rrmobile`:

| Field             | Type   | Required | Meaning                                                                                                                                                     |
| ----------------- | ------ | -------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `version`         | number | yes      | The [format version](/format/versioning)                                                                                                                    |
| `platform`        | string | yes      | `android`, `ios`, `flutter`, `react-native` or `kmp`                                                                                                        |
| `toolkit`         | string | yes      | The toolkit that was recorded, such as `compose`. A screen built with two has both, joined by `+`: `compose+views`                                          |
| `sdk`             | string | yes      | The version of the SDK that made the recording                                                                                                              |
| `appVersion`      | string | yes      | The app's version, as its users see it                                                                                                                      |
| `appBuild`        | string | yes      | The app's build number, written as text                                                                                                                     |
| `osVersion`       | string | yes      | The version of the operating system                                                                                                                         |
| `density`         | number | yes      | Screen pixels per point                                                                                                                                     |
| `layoutDirection` | string | yes      | `ltr` or `rtl`                                                                                                                                              |
| `deviceModel`     | string | no       | The model of the device, such as `Pixel 9`                                                                                                                  |
| `os`              | string | no       | The operating system, where `platform` does not say it: `android`, `ios`, `macos`, `windows` or `linux`. The Kotlin Multiplatform and Flutter SDKs write it |
| `locale`          | string | no       | The user's language, as a BCP 47 tag such as `en-US`                                                                                                        |
| `fonts`           | object | no       | The font the device draws each font family with. See [Fonts](#fonts)                                                                                        |

1. `deviceModel` is personal data. An SDK MUST leave it out unless the `includePii` [option](/api/options#metadata) is on. `locale` is sent with and without it.
2. The meta event carries nothing that identifies the user. A user ID is the uploader's business ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)).
3. A platform MAY add fields of its own to `rrmobile`. Its [platform page](/platforms/android) lists them.

### Fonts

A text's [`fontFamily`](/format/wireframes#for-text-and-inputs) is most often a family and not a font: `sans-serif`, which is also the default, `serif`, `monospace` or `cursive`. Which font that is depends on the device. `fonts` says it once for the recording, so the replay can draw a text in the font it was laid out in and its lines come out as wide as they were.

```json
"fonts": {
  "sans-serif": "Roboto",
  "serif": "Noto Serif",
  "monospace": "Droid Sans Mono",
  "cursive": "Dancing Script"
}
```

1. A key is a font family. A value is the family name of the font the device draws that family with, as the font file itself gives it.
2. An SDK SHOULD record `fonts`, and in it at least `sans-serif`. A family whose font the SDK cannot find is left out. When none is found, `fonts` is left out.
3. `fonts` is the same in every meta event of a recording.
4. `fonts` names fonts. It never carries a font file or a part of one.
5. A font the app brings itself is not listed here. Its name is the text's `fontFamily`.
6. `fonts` is not personal data. An SDK records it whether or not `includePii` is on. Where the user chose a system font of their own it says which, and that is accepted: the replay needs the font to lay text out as the device did.

## Full snapshot

Describes the whole UI at one moment.

```json
{
  "type": 2,
  "timestamp": 1765432100004,
  "data": {
    "node": {
      "id": 1,
      "type": "root",
      "width": 411,
      "height": 891,
      "children": []
    },
    "initialOffset": { "top": 0, "left": 0 }
  }
}
```

| Field           | Type      | Meaning                                                                     |
| --------------- | --------- | --------------------------------------------------------------------------- |
| `node`          | wireframe | The [root wireframe](/format/wireframes#root). rrweb puts the document here |
| `initialOffset` | object    | Always `{ "top": 0, "left": 0 }`. Kept because rrweb's event has it         |

1. A full snapshot MUST hold every wireframe the SDK records at that moment.
2. A full snapshot replaces everything before it. Wireframe IDs from before it stay valid only for wireframes that appear in it again.

## UI change

Says which wireframes were added, removed or changed since the last event that described the UI.

```json
{
  "type": 3,
  "timestamp": 1765432101200,
  "data": {
    "source": 0,
    "removes": [{ "parentId": 12, "id": 40 }],
    "adds": [
      {
        "parentId": 12,
        "nextId": null,
        "node": {
          "id": 57,
          "type": "text",
          "x": 16,
          "y": 300,
          "width": 120,
          "height": 20,
          "text": "3 items"
        }
      }
    ],
    "texts": [{ "id": 15, "value": "Total: 42.00" }],
    "attributes": [
      { "id": 14, "attributes": { "y": 220, "style": { "opacity": 0.5 } } }
    ]
  }
}
```

| Field        | Holds                                                                                                                                                            |
| ------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `removes`    | Wireframes that left. `parentId` is the wireframe they were in                                                                                                   |
| `adds`       | Wireframes that arrived. `node` is the new wireframe with everything inside it. `nextId` is the sibling drawn directly above it, or `null` when it is drawn last |
| `texts`      | New text for [text wireframes](/format/wireframes#text)                                                                                                          |
| `attributes` | Changed properties. `attributes` holds only the properties that changed, with their new values                                                                   |

1. All four lists are always present. A list with nothing in it is empty.
2. A reader applies `removes` first, then `adds`, then `texts`, then `attributes`. This is rrweb's order.
3. In `attributes`, a property set to `null` is removed from the wireframe. `style` is merged one key at a time: a key that is not named keeps its value.
4. `id` and `type` never change. A view that becomes a different type is removed and added.
5. A wireframe that moves to another parent, or to another place among its siblings, is removed and added with the same `id`.
6. rrweb adds each new node by itself. rrmobile adds a wireframe together with its children, which is simpler for an SDK. The converter takes them apart.
7. An SDK MUST NOT emit UI changes more often than `sampling.mutation` allows ([Options](/api/options#sampling)). Everything that changed since the last UI change goes into one event, and only the latest value of each property is sent.
8. When the text of a text wireframe changes, its new `lineBreaks` and `spans` go into `attributes` in the same event.
9. A change to an input's value is an [input](#input) event, not a UI change. A change to the position of a [scrolling wireframe](/format/wireframes#scrolling) is a [scroll](#scroll) event.

## Touch interaction

A finger goes down, comes up or is taken away by the system, or an input gains or loses focus.

```json
{
  "type": 3,
  "timestamp": 1765432100950,
  "data": {
    "source": 2,
    "type": 7,
    "id": 14,
    "x": 120,
    "y": 640,
    "pointerType": 2,
    "pointerId": 0
  }
}
```

| Field         | Type   | Meaning                                                                                   |
| ------------- | ------ | ----------------------------------------------------------------------------------------- |
| `type`        | number | The interaction. One of the numbers below                                                 |
| `id`          | number | The wireframe the interaction happened on                                                 |
| `x`, `y`      | number | Where, measured from the top left corner of the app's window. Left out for focus and blur |
| `pointerType` | number | `2` for a finger, `1` for a pen, `0` for a mouse. These are rrweb's `PointerTypes`        |
| `pointerId`   | number | rrmobile's own. Tells fingers apart: `0` for the first finger down, `1` for the next      |

| `type` | rrweb name    | When                            |
| ------ | ------------- | ------------------------------- |
| 7      | `TouchStart`  | A finger touches the screen     |
| 9      | `TouchEnd`    | A finger leaves the screen      |
| 10     | `TouchCancel` | The system takes the touch away |
| 5      | `Focus`       | An input gains focus            |
| 6      | `Blur`        | An input loses focus            |

1. `id` is the topmost recorded wireframe under the finger. Inside a blocked view it is the placeholder. If nothing is under the finger it is the root wireframe.
2. An SDK MUST NOT emit `Click`, `DblClick` or `ContextMenu`. The converter works a tap out from a touch start and a touch end that are close together. See [rrweb mapping](/format/rrweb-mapping).
3. `sampling.touchInteraction` turns interactions off ([Options](/api/options#sampling)).
4. On a platform with a mouse, a button of the mouse that goes down is a touch start and one that comes up is a touch end, with `pointerType` 0. The converter writes them as rrweb's `MouseDown` and `MouseUp` ([rrweb mapping](/format/rrweb-mapping#taps)).

## Touch move

Where the fingers went between a touch start and a touch end. Positions are collected and sent together.

```json
{
  "type": 3,
  "timestamp": 1765432101500,
  "data": {
    "source": 6,
    "positions": [
      { "x": 120, "y": 600, "id": 14, "timeOffset": -450 },
      { "x": 122, "y": 540, "id": 14, "timeOffset": -400 }
    ]
  }
}
```

| Field                    | Type   | Meaning                                                                                  |
| ------------------------ | ------ | ---------------------------------------------------------------------------------------- |
| `positions`              | list   | The positions, oldest first                                                              |
| `positions[].x`, `.y`    | number | Measured from the top left corner of the app's window                                    |
| `positions[].id`         | number | The wireframe under the finger                                                           |
| `positions[].timeOffset` | number | When the finger was there, in milliseconds before the event's `timestamp`. Zero or lower |
| `positions[].pointerId`  | number | rrmobile's own. Left out for the first finger                                            |

`sampling.touchMove` sets how often a position is taken, and `sampling.touchMoveCallback` sets how long positions are collected before the event is emitted ([Options](/api/options#sampling)).

## Mouse move

Where a mouse went, with a button down or not, as rrweb records it. Only an SDK on a platform with a mouse emits it: so far the [Kotlin Multiplatform SDK](/platforms/kmp#touches-and-the-mouse) on the desktop.

```json
{
  "type": 3,
  "timestamp": 1765432101500,
  "data": {
    "source": 1,
    "positions": [
      { "x": 120, "y": 600, "id": 14, "timeOffset": -450 },
      { "x": 180, "y": 540, "id": 9, "timeOffset": -400 }
    ]
  }
}
```

1. `positions` are those of a [touch move](#touch-move), without `pointerId`: there is one mouse.
2. The positions are taken and collected as a touch move's are, by `sampling.touchMove` and `sampling.touchMoveCallback`. With `sampling.touchMove: false` no mouse move is emitted.
3. A mouse never makes a touch move: between a touch start and a touch end with `pointerType` 0, its positions are mouse moves too.
4. A position is recorded only where something is recorded under the mouse.
5. The mouse move is part of format version 1. A converter that does not know it passes it on unchanged.

## Scroll

A scrolling wireframe moved its content.

```json
{
  "type": 3,
  "timestamp": 1765432101600,
  "data": { "source": 3, "id": 12, "x": 0, "y": 480 }
}
```

| Field    | Type   | Meaning                                                  |
| -------- | ------ | -------------------------------------------------------- |
| `id`     | number | The [scrolling wireframe](/format/wireframes#scrolling)  |
| `x`, `y` | number | How far its content has moved left and up from its start |

1. Scrolling of a scrolling wireframe MUST be reported with scroll events. The wireframes inside it keep their positions, so scrolling produces no UI change for them.
2. A lazily created list is not a scrolling wireframe and produces no scroll events. Its scrolling is reported with UI changes ([Wireframes](/format/wireframes#scrolling)).
3. `sampling.scroll` limits how often a scroll event is emitted for one wireframe ([Options](/api/options#sampling)). The last position of a scroll MUST be emitted.

## Viewport resize

The app's window changed size, for example when the device is turned or the app enters split screen.

```json
{
  "type": 3,
  "timestamp": 1765432102000,
  "data": { "source": 4, "width": 891, "height": 411 }
}
```

After a viewport resize the SDK MUST take a checkout, because the whole UI is laid out again.

## Input

The value of an input or a control changed.

```json
{
  "type": 3,
  "timestamp": 1765432102300,
  "data": { "source": 5, "id": 31, "text": "*****", "isChecked": false }
}
```

| Field       | Type    | Meaning                                                                                       |
| ----------- | ------- | --------------------------------------------------------------------------------------------- |
| `id`        | number  | The input or control                                                                          |
| `text`      | string  | Its new value. For a masked input, the masked value. For a slider, the number written as text |
| `isChecked` | boolean | For a checkbox, a radio button or a switch, whether it is on. `false` for everything else     |

1. Both `text` and `isChecked` are always present, as in rrweb.
2. A masked value MUST be masked here as well. The real value never appears in any event.
3. An ignored input produces no input events ([Privacy](/api/privacy#ignore)).
4. `sampling.input` chooses between every change and only the last one ([Options](/api/options#sampling)).

## Custom

An event the developer added with `addCustomEvent` ([Recorder](/api/recorder#addcustomevent)).

```json
{
  "type": 5,
  "timestamp": 1765432103000,
  "data": { "tag": "checkout-started", "payload": { "cartSize": 3 } }
}
```

## Annotation

A caption or a timeline marker the developer added with `addAnnotation` ([Recorder](/api/recorder#addannotation)).

```json
{
  "type": 8,
  "timestamp": 1765432103500,
  "data": { "type": "timelineMarker", "text": "Checkout started" }
}
```

`data.type` is `caption` or `timelineMarker`. A caption with no `text` clears the caption.

## Plugin

An event from a [record plugin](/api/plugins), or one of rrmobile's own events that rrweb has no place for.

```json
{
  "type": 6,
  "timestamp": 1765432104000,
  "data": {
    "plugin": "rrmobile/lifecycle@1",
    "payload": { "state": "background" }
  }
}
```

Plugin names that start with `rrmobile/` are reserved. These are all of them:

| Plugin name            | Payload                                                         | When                                                                                |
| ---------------------- | --------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `rrmobile/lifecycle@1` | `{ "state": "background" or "foreground" }`                     | The app goes to the background or returns ([Recorder](/api/recorder#app-lifecycle)) |
| `rrmobile/keyboard@1`  | `{ "visible": boolean, "height": number, "language"?: string }` | The on-screen keyboard opens, closes, or changes height or language                 |
| `rrmobile/web@1`       | See [Web pages](#web-pages)                                     | A recorded web page emits an event, or stops being recorded                         |

The number after `@` is the version of that payload. It goes up when the payload changes in a way an old reader cannot handle.

The keyboard is not part of the app's UI and is never recorded as wireframes. `height` is how much of the app's window it covers. `language` is the language the open keyboard types in, as a BCP 47 tag such as `ar` or `fr-FR`. It is left out when the keyboard is closed and when the system does not say which language it is. It is never filled with the device's language, which is the `locale` of the [meta event](#meta).

### Web pages

An event of the page inside a recorded web view ([feature 004](/features/004-web-views)).

```json
{
  "type": 6,
  "timestamp": 1765432105010,
  "data": {
    "plugin": "rrmobile/web@1",
    "payload": {
      "id": 31,
      "event": {
        "type": 3,
        "data": { "source": 5, "id": 48, "text": "*****", "isChecked": false },
        "timestamp": 1765432105002
      }
    }
  }
}
```

| Field   | Type        | Meaning                                                                         |
| ------- | ----------- | ------------------------------------------------------------------------------- |
| `id`    | number      | The `id` of the web view's [`web` wireframe](/format/wireframes#web)            |
| `event` | rrweb event | An event of the page, as rrweb's recorder in the page emitted it, after masking |
| `left`  | `true`      | The web view's page is no longer recorded. Present instead of `event`           |

1. `event` is in rrweb's own format, of the release in [rrweb parity](/api/rrweb-parity#tracked-release), not in the wireframe format. Its nodes are HTML, its positions are CSS pixels of the page, and its IDs are the page's own.
2. Each time a page starts being recorded, its events start with a meta event and a full snapshot of its own.
3. `left` is sent when the web view goes to a page that is not recorded, when the script in the page cannot load or start, and when the app stops recording the web view or the web view is destroyed.
4. The envelope's `timestamp` is when the SDK received the page's event, so events stay in order. `event.timestamp` is the page's own.
5. A web page event is a plugin event. It does not count for `checkoutEveryNth`, and `emit` receives it with `isCheckout` set to `false`.
