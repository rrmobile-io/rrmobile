---
title: "0045: Options can come from data, such as remote settings"
description: On every platform `RecordOptions.from(settings, base)` and `UploadOptions.from(settings, base)` read options from JSON text or a map, so that an app can change them without a release. The app's own options are the base.
status: accepted
date: 2026-12-26
---

# 0045: Options can come from data, such as remote settings

## Context

An app may want to change what is recorded without a release: record fewer events, or mask one more text. Its settings arrive from a server as text or as a map, and today each app has to turn them into options itself. On 2026-12-26 the project owner chose to have the SDKs read them, on every platform.

The React Native, Flutter and Kotlin Multiplatform SDKs already hand options to the native SDKs as data, with one form for a regular expression: a map with `pattern` and `flags`. This decision uses the same form.

## Decision

```kotlin
val own = RecordOptions {
    blockSelector = listOf("account_map")
    errorHandler = { error -> Log.w("replay", error) }
}
val options = RecordOptions.from(settings, own)
```

```json
{
  "maskTextKeywords": ["salary", "iban"],
  "maskTextPatterns": ["\\bCH\\d{2}\\b"],
  "blockSelector": ["account_map", { "pattern": "^payment_", "flags": "i" }],
  "sampling": { "scroll": 250, "input": "last" }
}
```

### The call

| SDK                           | The call                              | `settings`                          |
| ----------------------------- | ------------------------------------- | ----------------------------------- |
| Android, Kotlin Multiplatform | `RecordOptions.from(settings, base)`  | `String`, or `Map<String, Any?>`    |
| iOS                           | `RecordOptions.from(settings, base:)` | `String`, or `[String: Any]`        |
| Flutter                       | `RecordOptions.from(settings, base)`  | `String`, or `Map<String, Object?>` |
| React Native                  | `RecordOptions.from(settings, base)`  | text, or an object                  |

1. `UploadOptions.from(settings, base)` is the same for the uploader. The record options are in the settings under `record`.
2. `base` is the app's own options. The settings change what they hold and leave the rest. For `RecordOptions` it may be left out, and is then the defaults, but in React Native, where it has the `emit` that a recording needs. `UploadOptions` always needs one.
3. A list in the settings replaces the list of the base. It is not added to it. In a map each key is changed by itself: `sampling`, `maskInputOptions`, `meta` and the map of `sampling.touchInteraction`.
4. What the app wants to decide whatever the settings say, it sets afterwards: `RecordOptions.from(settings, own).copy { includePii = false }`.
5. `from` never throws.

### What settings can hold

1. The names and values are those of [Options](/api/options) and [Uploader](/api/uploader#options), on every platform. One text therefore serves every app, except for its patterns (rule 2): `sampling.touchMove` is `false` for none, `sampling.input` is `all` or `last`, and `allowedRedirects` is `any`, `sameHost` or `none`.
2. A regular expression is a map with `pattern` and, where it has any, `flags`: `i` ignores case, `m` lets `^` and `$` match at each line, `s` lets `.` match a line's end. Other flags are ignored. In `maskTextPatterns` plain text is a pattern too. In the three selectors plain text is an identifier, matched whole. Each platform reads a pattern with an engine of its own, and one that another platform reads can fail here or match something else. An app therefore does not share patterns between platforms: it loads the ones written for the platform it runs on. The guides and the documentation of `from` say so.
3. An option that is code cannot come from settings: `emit`, `plugins`, `errorHandler`, `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, and `emitExecutor` or `emitQueue`. Nor can what says which app it is or belongs to its build: `appVersion`, `appBuild`, `webScripts`, `domain` and `visitor`. The app sets them in the base.
4. `serverUrl` and `publicApiKey` are not read from settings: who can change an app's settings could otherwise send its recordings elsewhere. An app that wants this reads them itself and puts them in the base.
5. A value that is `null` counts as not there.
6. A number is a whole one: `40.0` is, `36.5` is not.
7. React Native has `imageUrlParamsToRemove` where the others have a function, and reads it from settings too. It is data, and hides something. The other SDKs report it as not known.

### Settings with a mistake

Every problem is reported to the `errorHandler` of the base. A report names the option and never quotes the settings.

1. Text that is not a JSON object is not used at all: the options are the base.
2. A name that is not known, one that rule 3 or 4 above leaves out, and a value of the wrong kind are not used. The rest of the settings is. Settings can be newer than the app.
3. A list with one entry of the wrong kind is not used at all, and the base's stays. The rest of the list alone could mask less than either the settings or the app asked for. A map with a wrong entry keeps its other entries.
4. A pattern the platform cannot read matches everything in its place, so it masks or blocks more and not less. This is what the iOS SDK does for a pattern from another SDK. In React Native and Flutter it holds twice: for the language that reads the settings, and for the phone, which reads the pattern again.
5. A number below the least of its option is treated as [everywhere](/api/recorder#errors), when the recording starts.

### When they apply

Options are read when a recording starts. Settings that arrive later hold from the next start.

## Turned down

- **Annotations for a serialization library**, such as kotlinx.serialization's or Codable. An app would need that library, and each has a form of its own for the same options. An app that has its settings as such an object writes it as text first.
- **Settings that win over nothing, with the app's options applied after.** An app could then not give a default that the settings change, which is what most apps need. Rule 4 of the call covers the other order.
- **Recording nothing when the settings cannot be read.** One broken upload of settings would end every recording. What must always be hidden belongs in the base.
- **`WebViewOptions`, `DesktopOptions` and `WebOptions`.** `allowedOrigins` says which pages the SDK puts a script in, which belongs in the app. The other two can follow when someone needs them.

## Consequences

- Settings can turn masking off, since they can hold every privacy option. The page for developers says so, and shows rule 4 of the call.
- Every new option that is data gets its place in the settings in the same change.
- One list of settings and results, `specs/conformance/options-from-data.md`, tests the reader of every SDK.
- Android has a JSON reader in the system, and iOS, Dart and JavaScript have one in their libraries. The Kotlin Multiplatform SDK reads it with kotlinx.serialization, which its `record` then depends on. It takes only the JSON reader from it: the options carry no annotations.
- In the Android and Kotlin Multiplatform SDKs this comes after the block of [decision 0043](/architecture/decisions/0043-options-in-kotlin-are-built-in-a-block).
