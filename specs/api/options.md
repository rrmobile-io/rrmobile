---
title: Options
description: Every option the record call accepts, with its type, its default and how it differs from the same option in rrweb.
status: draft
order: 2
---

# Options

`record(options)` takes one options value. An option carried over from rrweb keeps rrweb's type and default unless this page says otherwise, and keeps rrweb's name unless that name only fits a mouse or a web page ([decision 0010](/architecture/decisions/0010-api-follows-rrweb-record)). [rrweb parity](/api/rrweb-parity) has the table of changed names, and lists every rrweb option that is missing here with the reason.

Only `emit` is required.

## Delivery

| Option         | Type                                     | Default  | Meaning                                                                               |
| -------------- | ---------------------------------------- | -------- | ------------------------------------------------------------------------------------- |
| `emit`         | `(event, isCheckout: boolean) → nothing` | required | Receives every event. See [Recorder](/api/recorder#emit)                              |
| `plugins`      | list of [record plugins](/api/plugins)   | empty    | Plugins that add events to the recording or change events before `emit`               |
| `errorHandler` | `(error) → nothing`                      | none     | Called when something inside the recorder fails. See [Recorder](/api/recorder#errors) |

## Checkout

| Option             | Type                   | Default | Meaning                                                                |
| ------------------ | ---------------------- | ------- | ---------------------------------------------------------------------- |
| `checkoutEveryNth` | whole number           | not set | Take a full snapshot after this many incremental events                |
| `checkoutEveryNms` | number of milliseconds | not set | Take a full snapshot when this much time has passed since the last one |

The rules are in [Recorder](/api/recorder#checkout).

## Privacy

[Privacy](/api/privacy) defines what these options do and which one wins. [Web views](/api/web-views#rrweb-options-in-the-page) says how they apply in a recorded web page.

### Inputs

| Option             | Type                            | Default               | Meaning                                                                    |
| ------------------ | ------------------------------- | --------------------- | -------------------------------------------------------------------------- |
| `maskAllInputs`    | boolean                         | `true`                | Mask the value of every input. **rrweb's default is `false`**              |
| `maskInputOptions` | map from input kind to boolean  | all `false`           | Which kinds of input are masked. Used only when `maskAllInputs` is `false` |
| `maskInputFn`      | `(text: string, node) → string` | one `*` per character | Produces the masked value of an input                                      |

`maskAllInputs` defaults to `true` because [decision 0007](/architecture/decisions/0007-default-masking) masks typed input by default. rrweb's own cloud client, `@rrweb/browser-client`, sets the same default.

A password input is always masked by these options. `maskInputOptions` has no `password` key, where rrweb's has one that can be set to `false`. See [Privacy](/api/privacy#password-inputs).

### Input kinds

The keys of `maskInputOptions`. rrweb's keys follow the HTML `type` attribute; rrmobile keeps the ones a mobile input can be.

| Key        | A mobile input of this kind                   |
| ---------- | --------------------------------------------- |
| `text`     | A single-line input with an ordinary keyboard |
| `textarea` | A multi-line input                            |
| `email`    | An input with an email keyboard               |
| `number`   | An input with a number keyboard               |
| `tel`      | An input with a phone keyboard                |
| `url`      | An input with a URL keyboard                  |
| `search`   | An input with a search action                 |
| `select`   | A control that picks one value from a list    |

How each toolkit's inputs map to these kinds belongs to the [platform pages](/platforms/android). rrweb's other keys (`color`, `date`, `datetime-local`, `month`, `range`, `time`, `week`) are not text inputs on mobile and are not part of v1.

### Text

| Option             | Type                            | Default                                         | Meaning                                                                    |
| ------------------ | ------------------------------- | ----------------------------------------------- | -------------------------------------------------------------------------- |
| `maskTextFn`       | `(text: string, node) → string` | `*` for every character that is not white space | Produces the masked form of text outside inputs                            |
| `maskTextKeywords` | list of words                   | a built-in list                                 | Mask a text when one of the words of its view's identifier is in this list |
| `maskTextPatterns` | list of regular expressions     | a built-in list                                 | Mask a text when the text itself matches one of these expressions          |

`maskTextKeywords` and `maskTextPatterns` are rrmobile's own. They are the keyword masking of [decision 0007](/architecture/decisions/0007-default-masking). An empty list turns that kind of matching off. The built-in lists are described in [Privacy](/api/privacy#keywords-and-patterns).

### Selectors

| Option             | Type                        | Default | Meaning                                                  |
| ------------------ | --------------------------- | ------- | -------------------------------------------------------- |
| `blockSelector`    | list of identifier matchers | empty   | [Block](/api/privacy#block) every matching view          |
| `ignoreSelector`   | list of identifier matchers | empty   | [Ignore](/api/privacy#ignore) every matching input       |
| `maskTextSelector` | list of identifier matchers | empty   | [Mask](/api/privacy#mask-and-unmask) every matching view |

In rrweb each of these is a CSS selector. A mobile UI has no CSS, so in rrmobile each is a list of matchers that are compared with a view's identifier. A matcher is either a string, which matches an identifier that is exactly equal to it, or a regular expression. [Privacy](/api/privacy#selectors) has the rules.

### Images

| Option                | Type                                      | Default | Meaning                                                                                                                    |
| --------------------- | ----------------------------------------- | ------- | -------------------------------------------------------------------------------------------------------------------------- |
| `transformImageUrlFn` | `(url: string, node) → string or nothing` | none    | Changes the URL recorded for a network image. Returning nothing records a placeholder                                      |
| `inlineIconSize`      | whole number of points                    | `36`    | The largest side of a one-color picture that is recorded with its pixels. `0` records none                                 |
| `maxInlineIconLength` | number of characters                      | `10000` | A one-color picture whose `data:` URL is longer than this is left out                                                      |
| `maxDrawingLength`    | number of characters                      | `10000` | A [drawing](/format/wireframes#drawings) with more path data than this is recorded without its paths. `0` records no paths |

`transformImageUrlFn` is rrmobile's own. Without it, the full URL is recorded. See [Privacy](/api/privacy#image-urls).

`inlineIconSize` is rrmobile's own. It is about small pictures in one color, such as most icons, which are the only pixels an SDK records ([Small one-color pictures](/features/005-small-one-color-pictures)).

`maxInlineIconLength` is rrmobile's own, and holds where `inlineIconSize` does. An app that raises `inlineIconSize` may need to raise it too.

`maxDrawingLength` is rrmobile's own. It holds for every drawing: a vector image, what an app draws in code, and an icon read from a font. It counts the characters of all paths and clips of one drawing. A plain background or border is a style of its view, and no drawing.

## Metadata

| Option       | Type    | Default | Meaning                                                         |
| ------------ | ------- | ------- | --------------------------------------------------------------- |
| `includePii` | boolean | `false` | Put the device model in every [meta event](/format/events#meta) |

`includePii` is rrmobile's own as a recorder option. The name comes from `@rrweb/browser-client`, which uses it for the same kind of data. Without it, the device model does not reach `emit`. The user's language is in every meta event, with and without it.

## Sampling

`sampling` is one value with the keys below. Each key limits how often one kind of event is recorded.

| Key                          | rrweb key           | Type                                        | Default | Meaning                                                                                         |
| ---------------------------- | ------------------- | ------------------------------------------- | ------- | ----------------------------------------------------------------------------------------------- |
| `sampling.touchMove`         | `mousemove`         | `false` or number of milliseconds           | `50`    | Record at most one touch position per this many milliseconds. `false` records no touch movement |
| `sampling.touchMoveCallback` | `mousemoveCallback` | number of milliseconds                      | `500`   | Collect touch positions for this long, then emit them as one event                              |
| `sampling.touchInteraction`  | `mouseInteraction`  | boolean, or map from interaction to boolean | `true`  | `false` records no touch interactions. A map turns single interactions off                      |
| `sampling.scroll`            | `scroll`            | number of milliseconds                      | `100`   | Record at most one scroll position per scrolling view per this many milliseconds                |
| `sampling.input`             | `input`             | `'all'` or `'last'`                         | `'all'` | `'all'` records every change to an input. `'last'` records only its value when editing ends     |
| `sampling.mutation`          | none                | number of milliseconds                      | `100`   | Emit at most one UI change event per this many milliseconds                                     |

The keys of a `touchInteraction` map are rrweb's interaction names, such as `TouchStart`, limited to the interactions the [wireframe format](/format/) records.

`sampling.mutation` is rrmobile's own. rrweb emits a change as soon as the page reports it. An app can change a view on every frame, so rrmobile limits how often a [UI change](/format/events#ui-change) is emitted. Changes inside the interval are collected, and the latest state is always emitted.

rrweb's `sampling.media` and `sampling.canvas` are not part of v1.

## Options from data

`RecordOptions.from(settings, base)` returns options read from data, such as an app's remote settings ([decision 0045](/architecture/decisions/0045-options-from-data)). `settings` is the text of a JSON object, or the map a platform makes of one. `base` is the app's own options; without one it is the defaults, but in React Native, where it is required. The uploader has the same call: [Uploader](/api/uploader#options-from-data).

```json
{
  "maskTextKeywords": ["salary", "iban"],
  "maskTextPatterns": ["\\bCH\\d{2}\\b"],
  "blockSelector": ["account_map", { "pattern": "^payment_", "flags": "i" }],
  "sampling": { "scroll": 250, "input": "last" }
}
```

What the settings hold:

1. The names and values are those of this page, on every platform, whatever the option is called there. One text serves every app, except for its patterns.
2. A regular expression is a map with `pattern` and, where it has any, `flags`: `i` ignores case, `m` lets `^` and `$` match at each line, `s` lets `.` match a line's end. Other flags are ignored. In `maskTextPatterns` plain text is a pattern too. In the selectors plain text is an identifier, matched whole. Each platform reads a pattern with an engine of its own, so an app does not share patterns between platforms: it loads the ones written for the platform it runs on. The guide of every platform and the documentation of `from` in every SDK say so.
3. A number is a whole one. `40.0` is, `36.5` is not.
4. A value that is `null` counts as not there.
5. An option that is code is not read: `emit`, `plugins`, `errorHandler`, `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, `emitExecutor` and `emitQueue`. Nor are `appVersion`, `appBuild` and `webScripts`. The app sets them in the base.
6. React Native also reads its own `imageUrlParamsToRemove`.

What they do to the base:

1. The settings change what they hold and leave the rest.
2. A list replaces the list of the base.
3. A map changes the base key by key: `sampling`, `maskInputOptions` and the map of `sampling.touchInteraction`. `touchInteraction` as `true` or `false` holds for every interaction, and as a map it turns the ones it does not name on, unless the base turns them off by name.

A mistake in the settings never throws. Each one is reported to the `errorHandler` of the base. A report names the option, and never says what its value was.

1. Settings that are not a JSON object are not used: the options are the base.
2. A name that is not known, one that rule 5 leaves out and a value of the wrong kind are not used. The rest of the settings is.
3. A list with an entry of the wrong kind is not used at all, and the base's list stays: the rest of it alone could hide less than was meant. A map with a wrong entry keeps its other entries.
4. A pattern that cannot be read matches everything in its place.
5. A number below the least of its option is read, and treated [as everywhere](/api/recorder#errors) when the recording starts.

Options are read when a recording starts, so settings that arrive later hold from the next start. Settings can turn masking off. What the app decides whatever they say, it sets on the result.
