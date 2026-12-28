---
title: Shared numbers
description: The fixed numbers that every SDK keeps in its own code and that have to be the same in all of them, with their values and the rules they come from.
status: accepted
internal: true
---

# Shared numbers

The SDKs share no code, so each has its own copy of the numbers below. This page has their values. `pnpm check` compares it with the code of every SDK that is named under "Where", and fails when one differs.

## How to change one

1. Change the value here, on the page its rule is on, and in every SDK, in one pull request. A number that is only in one SDK does not belong here.
2. The check finds a number by its name, in any file of the SDK. When a name changes, or a number is added to this page, say where the code has it in `.agents/skills/repo-check/shared-numbers.json`.
3. The defaults of options are not here. [Options](/api/options) and the [uploader's options](/api/uploader#options) have them, and the check compares those with the code in the same way: every default that is a number, `maskAllInputs`, `includePii` and `sampling.touchInteraction`.
4. The words and expressions of [masking](/api/privacy#keywords-and-patterns) are not here either. The check compares the two built-in lists of that page with the code.

Where the rule says "This page", no other page has the number.

## Recording

| Number                              | Value    | What it is                                                                     | Rule                                                        | Where                                                  |
| ----------------------------------- | -------- | ------------------------------------------------------------------------------ | ----------------------------------------------------------- | ------------------------------------------------------ |
| Format version                      | 1        | The version of the wireframe format in every meta event                        | [Versioning](/format/versioning#the-version-number), rule 1 | Android, iOS, Flutter, Kotlin Multiplatform, converter |
| ID of the root                      | 1        | The ID of the wireframe that holds all others                                  | This page                                                   | Android, iOS, Flutter, Kotlin Multiplatform            |
| Failed readings in a row            | 5        | After this many the recording stops, or the guest leaves it                    | [iOS](/platforms/ios#how-the-ui-is-observed), rule 11       | Android, iOS, Flutter, Kotlin Multiplatform, converter |
| Slider at rest                      | 300 ms   | With `sampling.input` set to `last`, how long a slider's value has to stay     | [iOS](/platforms/ios#how-the-ui-is-observed), rule 9        | Android, iOS, Flutter, Kotlin Multiplatform            |
| Second look at a progress indicator | 1 second | When an indicator that moves by itself is read a second time, and then no more | [Android](/platforms/android#controls), rule 4              | Android, Flutter, Kotlin Multiplatform                 |

iOS has no second look: it records a spinner by a drawing of its own, which does not change while it turns.

## Pictures and texts

| Number                   | Value        | What it is                                                                        | Rule                                                 | Where                                         |
| ------------------------ | ------------ | --------------------------------------------------------------------------------- | ---------------------------------------------------- | --------------------------------------------- |
| Default text size        | 14           | A text of this size is recorded without `fontSize`, and the converter draws it so | [Wireframes](/format/wireframes#for-text-and-inputs) | Android, iOS, Kotlin Multiplatform, converter |
| Largest `inlineIconSize` | 1,024 points | A larger value of the option counts as this one                                   | This page                                            | Android, iOS                                  |

Flutter always records `fontSize`.

## Guests and web views

| Number                     | Value          | What it is                                                                                | Rule                                   | Where                                            |
| -------------------------- | -------------- | ----------------------------------------------------------------------------------------- | -------------------------------------- | ------------------------------------------------ |
| IDs of one guest           | 1,000,000,000  | How far apart the first IDs of two guests are                                             | [iOS](/platforms/ios#a-guest), rule 3  | Android, iOS                                     |
| Wait for a guest           | 300 ms         | How long a reading waits for the first subtree of a guest                                 | [iOS](/platforms/ios#a-guest), rule 8  | Android, iOS                                     |
| Report of a missing guest  | 5 seconds      | How long a view of a guest's toolkit is recorded with no guest before a report            | [iOS](/platforms/ios#a-guest), rule 12 | Android, iOS                                     |
| Wait for a web view        | 2 seconds      | How long an SDK looks for the web view inside a view before it reports that none is there | [iOS](/platforms/ios#a-guest), rule 18 | Android, iOS, React Native, Kotlin Multiplatform |
| Events held for a web view | 2,000 events   | The most events of a page that are kept until its wireframe is known                      | This page                              | Android, iOS                                     |
| Errors held for a web view | 20 errors      | The most errors that are kept while nothing records                                       | This page                              | Android, iOS                                     |
| Errors told of a web view  | 50 errors      | The most different errors of a page that one recording tells the app                      | This page                              | Android, iOS                                     |
| Text of such an error      | 500 characters | A longer text is cut                                                                      | This page                              | Android, iOS                                     |

## Uploader

Kotlin Multiplatform has none of these on the web, where rrweb's browser client sends.

| Number                                         | Value       | What it is                                                                                            | Rule                                                             | Where                                       |
| ---------------------------------------------- | ----------- | ----------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------- | ------------------------------------------- |
| Least of a time for sending                    | 1 second    | A smaller `sendInterval`, `maxRetryInterval` or `requestTimeout` is reported, and the default is used | [Options](/api/uploader#options), rule 4                         | Android, iOS, Flutter, Kotlin Multiplatform |
| Shortest wait before the WebSocket opens again | 0.5 seconds | Up to a second more is added, at random                                                               | [WebSocket](/api/uploader#websocket), rule 4                     | Android, iOS, Flutter, Kotlin Multiplatform |
| Doublings of that wait                         | 6           | The longest wait is 64 times the first, as in [WebSocket](/api/uploader#websocket), rule 4            | This page                                                        | Android, iOS, Flutter, Kotlin Multiplatform |
| Calls kept before the start                    | 1,000 calls | When one more is made, the oldest is dropped                                                          | [Uploader](/api/uploader#before-the-recording-starts), rule 4    | Android, iOS, Flutter, Kotlin Multiplatform |
| Redirects in a row                             | 20          | A request that is redirected more often has failed                                                    | This page                                                        | Android, Flutter, Kotlin Multiplatform      |
| Shortest body that is compressed               | 1,024 bytes | With `compressRequests`, a shorter one is sent as it is                                               | [Compressed requests](/api/uploader#compressed-requests), rule 1 | Android, iOS, Flutter, Kotlin Multiplatform |

On iOS the system counts the redirects, and the SDK has no number of its own.

## Not on this page

- The numbers of rrweb's event types and incremental sources, which are on [Events](/format/events).
- A number one SDK has for its own toolkit, such as the inset of a switch's thumb on iOS.
