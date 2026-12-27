---
title: "0043: Options in Kotlin are built in a block"
description: An app writes the options of the Android and Kotlin Multiplatform SDKs in a block, `RecordOptions { includePii = true }`, so that a new option never breaks code that is already compiled. The constructor with every option is removed.
status: accepted
date: 2026-12-26
---

# 0043: Options in Kotlin are built in a block

## Context

In the Android and Kotlin Multiplatform SDKs, a class of options has one constructor that takes every option, and `RecordOptions` has a `copy` that does too. Adding an option replaces both with longer ones. Source code still compiles. Code that is already compiled asks for the old ones, and stops with `NoSuchMethodError`.

The published Kotlin Multiplatform SDK is such code: its `record` builds the Android SDK's `RecordOptions`. Tried on 2026-12-26, with its version 0.2.0 as it is on Maven Central:

| The Android SDK it runs with                  | Building the options |
| --------------------------------------------- | -------------------- |
| 0.2.1, as published                           | works                |
| One option added to the constructor           | `NoSuchMethodError`  |
| The block below, with the constructor kept    | works                |
| The same, and one more option                 | works                |
| The block below, with the constructor removed | `NoSuchMethodError`  |

More options are planned, for sending and for drawings. On 2026-12-26 the project owner chose to replace the constructor with a builder before they are added, and to remove the constructor in the same release.

## Decision

1. An app writes options in a block. What an option needs from the start stays an argument in front of it.

   ```kotlin
   RRMobileUpload.start(
       application,
       UploadOptions("https://replay.example.com/recordings/{recordingId}/events/ws", "public_key_...") {
           meta = mapOf("environment" to "production")
           record = RecordOptions {
               maskTextSelector = listOf("account_number", Regex("^payment_"))
               sampling = Sampling { scroll = 150 }
               errorHandler = { error -> Log.w("replay", error) }
           }
       },
   )
   ```

2. The classes are `RecordOptions`, `Sampling`, `UploadOptions(serverUrl, publicApiKey)` and `WebViewOptions(allowedOrigins)` in both SDKs, and `DesktopOptions`, `WebOptions`, `WebSampling` and `AttachOptions` in the Kotlin Multiplatform SDK. The names, types and defaults of the options do not change.
3. Without a block, every option has its default: `RecordOptions()`.
4. A copy with some options changed is a block too: `options.copy { inlineIconSize = 0 }`.
5. The options stay immutable. The block works on a `Builder`, a class inside each of them, and what comes out of it cannot be changed.
6. Java uses the `Builder`: `new RecordOptions.Builder()`, its setters, and `build()`.
7. A block sets the options of its own object only. Setting a record option inside `Sampling { }` does not compile.
8. An option can be set in a block and not read there. `includePii = includePii`, in a class that has a property of that name, would otherwise set the option to itself, with no warning, and a `blockSelector` lost that way would record what it was to block. It does not compile, and the error says to write `this@Settings.includePii`.
9. The constructor with every option, and `copy` with every option, are removed in the release that brings the block. Code in the old form does not compile with it. The changelogs list this under "Breaking", with the table below.
10. A new option is added in three places of its class: the property, the `Builder` and the function that duplicates the options. A unit test sets every property of each `Builder` and looks for it in the options and in a copy of them.
11. The iOS, Flutter and React Native SDKs do not change. In Swift an app can already write `var options = RecordOptions()` and set its properties. Flutter's and React Native's options are compiled with the app.

## What an app changes

| Today                                                  | With this decision                                        |
| ------------------------------------------------------ | --------------------------------------------------------- |
| `RecordOptions()`                                      | the same                                                  |
| `RecordOptions(includePii = true, inlineIconSize = 0)` | `RecordOptions { includePii = true; inlineIconSize = 0 }` |
| `UploadOptions(serverUrl = url, publicApiKey = key)`   | the same                                                  |
| `UploadOptions(url, key, meta = meta)`                 | `UploadOptions(url, key) { this.meta = meta }`            |
| `options.copy(inlineIconSize = 0)`                     | `options.copy { inlineIconSize = 0 }`                     |

An app that sets no options changes nothing. Every other app changes its code when it updates, and the compiler points at each place.

In the fourth row `meta` is a variable of the function, and Kotlin takes it before the option of the same name. `this.meta` names the option.

## Turned down

- **Keep each old constructor, hidden, whenever an option is added.** Apps change nothing. The SDK then carries one more constructor and `copy` for each release that adds options, and forgetting one breaks compiled code again.
- **`@IntroducedAt`, with which Kotlin 2.4 writes those old constructors itself.** It is experimental, and the Android SDK is compiled for Kotlin 2.2, which does not have it.
- **Only say that versions must match.** An app that misses it stops when a recording starts.
- **Functions in place of properties, `includePii(true)`.** They have no trap to close (point 8), and read less like the options of the other SDKs.
- **Keep the old form, with a warning, until 1.0.** No app would have to change its code at once. The SDK would have two ways to write the same options for that time, and the old one would lack every new option.

## Consequences

- An option can be added in any release without breaking compiled code.
- Code that is compiled against an earlier version and builds options stops with `NoSuchMethodError` one last time. The published Kotlin Multiplatform SDK 0.2.0 does, tried with a trial of this decision, when an app adds a newer Android SDK beside it. The two SDKs are therefore released together, and both changelogs say which versions go together.
- Java code changes too, from the constructors to the `Builder`.
- A list cannot be added to in a block with `+=`. `RecordOptions.DefaultMaskTextKeywords + "salary"` gives the built-in keywords and one more.
- The pages for Android and Kotlin Multiplatform, the example apps and both changelogs show the new form in the change that builds it. The guide keeps the released form in its examples and says in one section what the next release changes. The release rewrites the examples.
- The Android code of the Flutter and React Native SDKs builds options too, and changes in the same change: the example apps build it with the Android SDK of this repo. The next release of each needs the Android SDK that has the block, so Android is released first. The versions that are out were made for the Android SDK 0.2.1, and do not compile beside a newer one.
