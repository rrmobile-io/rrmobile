---
title: "017: The keyboard in the replay"
description: While the phone's keyboard is open, the converter draws a stand-in for it, with the keys that fit the field the user is in.
status: accepted
platforms: [android, ios, flutter, react-native, kmp]
---

# 017: The keyboard in the replay

The rules of [The keyboard in the replay](/features/017-keyboard-in-the-replay), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 017, rule 3".

## Purpose

The system draws the keyboard, not the app, so no SDK records it. An SDK records when it opens and closes and how high it is, and the converter draws nothing for that. A replay therefore shows an empty area where the keyboard was, or content the user could not see at that moment. This feature has the converter draw a stand-in at the right time and height, with keys that fit the field. That needs no change to an SDK, so recordings that were made before it get a keyboard too.

It is built in two steps, and the first does not wait for the second. Both are built:

1. **The keyboard**, rules 1 to 25: the converter draws it, with blank letter keys.
2. **Its language**, rules 26 to 38: the Android and iOS SDKs record the language of the keyboard, and the converter puts letters on the keys.
3. **What an input says of its keys**, rules 39 to 42: the Android and iOS SDKs record what the return key does, and which keys the keyboard has where the kind of input does not say it.

## Behavior

### When it is drawn

1. The converter MUST draw a keyboard from a [keyboard event](/format/events#plugin) `rrmobile/keyboard@1` with `visible` true and a `height` above 0, until one with `visible` false.
2. The change to the page MUST have the timestamp of the keyboard event and come directly after it. The keyboard event itself is still passed on, as before.
3. A keyboard event with another height changes the height of the keyboard that is drawn.
4. A full snapshot that comes while the keyboard is open MUST hold the keyboard, so that a player that starts at that snapshot shows it.
5. A keyboard event that comes before the first full snapshot is remembered, and the snapshot holds the keyboard.
6. Rules 1 to 25 MUST work with what an SDK already records.

### Where it is drawn

7. The keyboard is as wide as the app's window, has the event's `height`, and stands on the bottom edge of the window. A height above the window's is cut to the window's.
8. It MUST be drawn over every wireframe, those that a later UI change adds included.
9. It is no wireframe. No event of a recording can name it, and it takes no touch or click.
10. Its nodes MUST have the same rrweb IDs every time, below the first ID that a wireframe's element can have, so that a recording can still be converted in pieces ([rrweb mapping](/format/rrweb-mapping#ids)).

### Which keys it shows

11. The converter keeps the input that has the focus: the one the last `Focus` event names. A `Blur` event does not change the keys, because the keyboard stays open while the focus goes from one input to the next. Neither does a UI change that takes the input away.
12. The layout follows the `inputType` of that input:

    | `inputType`          | Layout                                                                                                                                                                   |
    | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
    | `text`, `textarea`   | Letters: three rows of letter keys, with shift and delete, and a row with a wide space key                                                                               |
    | `email`              | Letters, with `@` and `.` beside the space key                                                                                                                           |
    | `url`                | Letters, with `/` and `.` beside the space key, and on iOS `.`, `/` and `.com` in its place                                                                              |
    | `search`             | Letters, with a magnifying glass on the return key                                                                                                                       |
    | `number`             | Digits: 1 to 9 in three rows, and a row with 0. On iOS that row has delete. On Android it has `,` and `.`, and a fourth column has `-`, space, delete and the return key |
    | `tel`                | Digits, as for `number`, with `*`, `#` and `+`                                                                                                                           |
    | `password`, `select` | The plain box of rule 13                                                                                                                                                 |

    Where nothing else is said, Android has `,` and `.` beside the space key. Its last row of letters also has the key `?123` and an emoji key.

13. The plain box has the keyboard's size and background, no keys, and a small picture of a keyboard in its middle. It is drawn when no input is known to have the focus, for a kind that is not in the table, and for a keyboard lower than 120 points, which is most often a bar of shortcuts over a keyboard that is plugged in.
14. When the focus goes to another input while the keyboard is open, or a UI change gives the input another `inputType`, the layout changes with that event.
15. A full snapshot keeps the focused input when an input with the same ID is in it, and otherwise forgets it.
16. A letter key MUST NOT carry a letter unless the recording says which language the keyboard had (rule 33). An English keyboard in the replay of an app in Arabic would be wrong. Digits and the signs in the table are always drawn.

### How it looks

17. There are two looks, one for Android and one for iOS. The look follows `os` in the [meta event](/format/events#meta) when it is there, and otherwise `platform`. When neither says `android` or `ios`, the plain box is drawn.
18. The looks are the converter's own drawings. The Android look follows Gboard, the keyboard of most Android phones: white keys with round corners on a light background, special keys in a light blue, and the shape of a pill for the return key, the key `?123` and every key of the digits. The iOS look follows the keyboard of iOS 26: white keys with round corners on a light gray background whose upper corners are round, and a blue return key for a search. On an iPhone held upright it has the signs for the emoji page and for dictation under the letter keys. Neither MAY copy a picture, a logo or a font of a real keyboard, and the blank letter keys (rule 16) tell the stand-in from the real one.
19. Both looks are light. The recording does not say whether the keyboard was dark.
20. The keys fill the keyboard's box, whatever its height. The exception is an iPhone held upright, for a keyboard of 290 points or more: its keys keep one size and stand 78 points above the bottom edge, and the room that is left is over them, where iOS suggests words. An Android phone held upright, for a keyboard of 250 points or more, has room over the keys, where Gboard has its tools, and under them, where the system's bar is. For a keyboard of 336 points, the height Gboard has by default, that is 51 and 60 points, with 12 between two rows, and all of it grows with the keyboard. A key keeps its sign undistorted.
21. The keyboard is drawn with HTML and CSS that the converted events carry. The converter MUST NOT load anything from a network for it.

### Privacy

22. The keyboard MUST NOT show which key was pressed, by a highlight or in any other way, also when the text that was typed is not masked. No SDK records a touch on the keyboard.
23. It MUST NOT show the input's value, or words suggested from it.
24. A password input always gets the plain box. An input that is blocked, or lies in a blocked view, is not recorded and has no focus event, so it adds nothing to what the keyboard shows.

### The option

25. `ConvertOptions` gets `keyboard`, a boolean. The default is `true`. With `false` the converter draws no keyboard, and its output is what it was before this feature.

### The keyboard's language, in an SDK

26. The payload of `rrmobile/keyboard@1` gets an optional `language`, a string: the language the open keyboard types in, as a BCP 47 tag such as `ar` or `fr-FR`. It is sent only with `visible` true.
27. An SDK MUST leave `language` out when the system does not give one, or gives something that is no language tag. It MUST NOT fill it with the device's language: a user who has a phone in English often types in another language.
28. When the language changes while the keyboard is open, the SDK MUST emit a keyboard event with the new language and the height the keyboard has. An event without `language` says that the language is not known, also after one that had it.
29. The iOS SDK reads `primaryLanguage` of the `textInputMode` of the view that has the focus, and looks again when `UITextInputMode.currentInputModeDidChangeNotification` arrives. The values `emoji` and `dictation` are no language: while the emoji page or dictation is open the language stays the one before it.
30. The Android SDK reads `languageTag` of `InputMethodManager.getCurrentInputMethodSubtype()` when the keyboard opens, and every 500 ms while it is open, because Android does not say when the language changes. For a subtype whose tag is empty it reads the older `locale`, with `-` for `_`: Gboard gives only that one for the languages of its built-in list. No subtype, neither of the two, and the tags `zz`, `und`, `mul` and `zxx` are no language.
31. In a recording of the Flutter, React Native or Kotlin Multiplatform SDK on a phone, the language is the native SDK's, as the height is. An SDK that emits the keyboard event itself and cannot ask the system leaves `language` out.
32. An SDK reads the language only, and never the name or the maker of the keyboard, the list of the user's keyboards, or what is typed on it.

### The keyboard's language, in the converter

33. The converter draws letters on the letter keys when the last keyboard event has a `language` that it has a layout for. The two looks have their own letters, as Gboard and the keyboard of iOS 26 have them. The first layouts are:

    | Language | Android                             | iOS                     |
    | -------- | ----------------------------------- | ----------------------- |
    | `en`     | QWERTY                              | QWERTY                  |
    | `ar`     | Arabic, with ten letters at the end | Arabic, with nine       |
    | `fr`     | AZERTY                              | AZERTY                  |
    | `de`     | QWERTZ                              | QWERTZ, with ü, ö and ä |

34. The first part of the tag chooses the layout, so `en-GB` has the layout of `en`. The exceptions are tags whose keyboards are laid out differently: `fr-CA`, `fr-CH` and `de-CH`, and any tag that names a script other than the layout's, such as `ar-Latn`. They have no layout yet.
35. Without a `language`, or for one with no layout, the letter keys are blank. The converter MUST NOT choose letters from `locale` in the meta event.
36. A layout says how many keys each row of letters has, and whether there is a shift key. The keys are narrower when a row has more than ten letters. Everything else of rules 12 to 15 stays: the kind of input decides the kind of keys, and the language only which letters are on them. The plain box and the digits are the same in every language.
37. A keyboard event that changes only the language changes the letters at that time.
38. The letters are small ones, in both looks and at all times. They say nothing about whether shift was on.

### What an input says of its keys

39. An `input` wireframe gets an optional `enterKey`: what the return key does. The converter draws it so, in both looks:

    | `enterKey`            | In the iOS look                        | In the Android look   |
    | --------------------- | -------------------------------------- | --------------------- |
    | None                  | The bent arrow of a new line, on white | The same arrow        |
    | `done`                | A check mark, on blue                  | A check mark          |
    | `go`, `join`, `route` | An arrow to the right, on blue         | An arrow to the right |
    | `send`                | An arrow up, on blue                   | A paper plane         |
    | `search`              | A magnifying glass, on blue            | A magnifying glass    |
    | `next`, `continue`    | A small angle to the right, on white   | An arrow to a line    |

    In the Android look every return key has the color of the other special keys. An input of the kind `search` without `enterKey` has the magnifying glass. A value the converter does not know counts as none, and a layout without a return key does not get one.

40. An `input` gets an optional `keyboard`, for a keyboard whose keys are not those of its kind in rule 12:

    | `keyboard`          | Layout                                                                                                 |
    | ------------------- | ------------------------------------------------------------------------------------------------------ |
    | `numbers-and-signs` | Digits and signs: a row of ten digits, two rows of signs, and a row with a wide space key              |
    | `text`              | The letters of `text`                                                                                  |
    | `web-search`        | Letters, with `.` beside the space key, and the return key of `go` whatever `enterKey` says, as on iOS |
    | `date`, `time`      | The digits of `number`, and in the Android look `/` or `:` in the place of `,`                         |

    A value the converter does not know leaves the keys to `inputType`. The key that leads from the signs to the letters says `ABC` only when the recording names a language whose script has capitals, for the reason of rule 16.

41. The iOS SDK reads `enterKey` from `returnKeyType` and `keyboard` from `keyboardType`, as the table on the [iOS page](/platforms/ios#inputs) says. It leaves each out when there is nothing to say, so most inputs have neither.
42. A password input MUST NOT have `keyboard` or `enterKey`, and gets the plain box whatever they say.
43. The Android SDK reads `enterKey` from the input's keyboard action, as the [Android page](/platforms/android#the-keyboard-of-an-input) says. When the app chose none, it MUST record what Android or Compose chooses for it. In Views that depends on whether another view can take the focus after this one, so the SDK looks for that view only while the input has the focus, and without a call that makes the app lay out anything.
44. The Flutter SDK reads both from the text field, as Flutter itself asks the system for a keyboard, by the table on the [Flutter page](/platforms/flutter#inputs). When the app chose no action, it MUST record the one Flutter chooses. It writes neither where no keyboard event is emitted: in a browser and on a computer.
45. The Kotlin Multiplatform SDK reads both for Compose screens on iOS, by the [Kotlin Multiplatform page](/platforms/kmp#what-is-recorded-of-a-node). Compose leaves the plain return key where the app chose no action, so nothing is recorded for it. What the app sets for iOS only comes before the action, as it does in Compose. On Android the Android SDK reads the field (rule 43), and on the desktop and the web the SDK writes neither.

## Format and API

- The first step does not change the wireframe format. [Events](/format/events#plugin) already has the keyboard event.
- The second step adds `language` to the payload of that event. It is a new optional property, so the payload stays `rrmobile/keyboard@1` and the format's version stays 1 ([Versioning](/format/versioning#changes-that-keep-the-version)).
- [Android](/platforms/android#lifecycle-and-keyboard) and [iOS](/platforms/ios#lifecycle-and-keyboard): where the language comes from. The changelogs of the SDKs say that the language of the keyboard is recorded.
- `enterKey` and `keyboard` are new optional properties of an [input](/format/wireframes#input), so the format's version stays 1.
- There is no option to leave the language out. The device's language is sent in every recording already.
- [Meta](/format/events#meta): the row of `os` says that only the Kotlin Multiplatform SDK writes it. The Android and iOS SDKs also write it in a recording that another SDK starts, and the Flutter SDK writes it in its own. The row is put right in the change that builds this feature, because rule 17 depends on it.
- [rrweb mapping](/format/rrweb-mapping#events): the row of the plugin event says what the converter draws, and the page gets a section on the keyboard, with the IDs of rule 10.
- [rrweb parity](/api/rrweb-parity): `keyboard` joins the options that rrweb does not have. rrweb records no keyboard.
- The converter's README and changelog name the keyboard and the option. The changelog says that replays look different, and that `keyboard: false` keeps them as they were. `local-replay` shows the keyboard too, so its changelog says so.

## Errors and edge cases

- A keyboard event without a usable `height`, or with a `height` that is not above 0, draws no keyboard and takes away one that is drawn.
- A keyboard event of another version, such as `rrmobile/keyboard@2`, is passed on and draws nothing.
- A piece of a recording that starts while the keyboard is open has no keyboard until the next keyboard event. The SDKs send one only when something changes.
- A user can choose another layout for a language, such as QWERTY for French. The SDK records the language only, so the replay has the language's first layout.
- A keyboard app on Android that serves several languages with one setting can give no language, or one that is not the one in use. The replay then has blank keys, or the letters of the language it gave.
- A recording made before the SDKs send the language has blank letter keys.
- In a recording made before the iOS SDK sends `keyboard` and `enterKey`, a field has the keys of its kind and a plain return key: `.namePhonePad` gets the digits of `tel`, `.numbersAndPunctuation` those of `number`, and `.webSearch` the keys of `url`.
- Two keyboard types of iOS get the keys of another: `.decimalPad` those of `.numberPad`, without the decimal sign, and `.twitter` those of `.default`, without `@` and `#`.
- The action "previous" of Android gets a plain return key.
- An Android keyboard from another maker has its keys elsewhere, and the replay shows Gboard's.
- The signs of `numbers-and-signs` are those of the English keyboard. Some languages have another currency sign or other marks.
- Digits are drawn as 0 to 9, also where a keyboard in Arabic shows others.
- An app that turned focus events off with [`sampling`](/api/options) gets the plain box.
- A field that opens something else in the keyboard's place, such as a date picker given to a `UITextField` as its `inputView`, is recorded as an open keyboard. The replay shows the keys of the field's kind.
- On iOS the frame of the keyboard includes a bar the app puts on top of it (`inputAccessoryView`). The bar is in the keyboard's window, which is not recorded, so the stand-in covers its place too.
- On iOS a keyboard that closes while the app is in the background is not reported. It stays in the replay until the keyboard's height next changes.
- Before Android 11 the height is an estimate ([Android](/platforms/android#lifecycle-and-keyboard)), and so is the height of the stand-in.
- A keypad that the app draws itself, such as one for a PIN, is part of the app's screen. It is recorded as any other view and is not affected.
- The keyboard appears and goes at once, at the time of its event. The device slides it in and out.
- When the focus goes from an input of the app to a field in a web view and the keyboard stays open, the keys stay those of the app's input.

## Out of scope

- The keyboard's dark look, its emoji and symbol pages, one-handed and floating keyboards, and keyboards from other makers. No SDK records any of them.
- A password input that asks for digits, such as a PIN. The format says `password` and not which keys the field asked for. Saying so needs a new property in the format and a change in every SDK.
- The keys for a field inside a web view. It gets the plain box, or the keys of rule 11's last input.
- Letters for languages other than those of rule 33. Each is a new layout in the converter, and needs no change to an SDK.
- Keyboards for languages that are typed in another way, such as Chinese and Japanese.
- Keyboards on the desktop and on the web. No keyboard event is emitted there.
- The movement of the keyboard as it opens and closes.
- Options for the colors, the layout or the language of the stand-in.

## Acceptance checks

Each check maps to a conformance scenario of the converter: wireframe events in, rrweb events out.

- [ ] Given a keyboard event with `visible` true and `height` 300 in a window of 411 × 891, the replay shows a keyboard 411 wide and 300 high on the bottom edge, from the time of the event.
- [ ] Given a keyboard event with `visible` false after it, the replay shows no keyboard from that time.
- [ ] Given a second keyboard event with `height` 340, the keyboard is 340 high, and it is the same element.
- [ ] Given a full snapshot while the keyboard is open, a player sent to a time after that snapshot shows the keyboard.
- [ ] Given a UI change that adds a wireframe to the root while the keyboard is open, the keyboard is drawn over it.
- [ ] Given a focused input of each kind in rule 12, the replay shows that kind's layout, on Android and on iOS.
- [ ] Given a focus event that comes after the keyboard event, the layout changes from the plain box to the input's.
- [ ] Given the focus going from a `text` to a `number` input with the keyboard open, the layout changes to digits, and the plain box is not shown between the two.
- [ ] Given a password input, masked or not, the replay shows the plain box.
- [ ] Given no focus event, the replay shows the plain box.
- [ ] Given a keyboard with `height` 55, the replay shows a plain box 55 high.
- [ ] Given a meta event with `platform` `flutter` or `kmp` and `os` `ios`, the keyboard has the iOS look.
- [ ] Given a React Native app recorded on Android and on iOS, the keyboard has that system's look.
- [ ] Given a letters layout and a keyboard event without `language`, no key has a letter on it, whatever `locale` says.
- [ ] Given input events while the keyboard is open, no event changes the keyboard's nodes.
- [ ] Given a recording converted whole, and the same recording converted from its second full snapshot with the keyboard opening after it, the keyboard has the same rrweb IDs in both.
- [ ] Given `keyboard: false`, the output is the same as the output of the converter before this feature.
- [ ] Given a text field in a dialog on Android, recorded on a device, the replay shows the keyboard at the height it had.
- [ ] Given the device turned while the keyboard is open, the replay shows the keyboard at the new width and height, on the bottom edge.
- [ ] Given a keyboard event with `language` `ar`, `fr-FR`, `de-DE` or `en-US` and a focused `text` input, the letter keys have that language's letters in its order.
- [ ] Given `language` `ja`, `fr-CA` or `ar-Latn`, the letter keys are blank.
- [ ] Given a second keyboard event with the same height and another `language`, the letters change at its time.
- [ ] Given `language` `ar` and a password input, the replay shows the plain box.
- [ ] Given a keyboard in Arabic on a phone set to English, on Android and on iOS, the SDK emits `language` `ar` or a tag that starts with `ar-`.
- [ ] Given an input with each `enterKey` of rule 39, the return key has its sign and color, on Android and on iOS.
- [ ] Given an input with each `keyboard` of rule 40, the replay shows its layout.
- [ ] Given a field of each keyboard type and each return key type on iOS, recorded on a device, the replay has the keys the device showed, but for the differences named above.
- [ ] Given an input of Views and one of Compose with each keyboard action, and one with none, recorded on a device with Gboard, the return key in the replay is the one the device showed.
- [ ] Given a Flutter text field with each action, with none, and with a keyboard for a date and for a number with a sign, recorded on Android and on iOS, the replay has the keys the device showed.
- [ ] Given a text field of Compose on iOS with each action and with none, the return key in the replay is the one the device showed.
- [ ] Given a secure field on iOS or a password input on Android with a return key, the SDK emits neither `keyboard` nor `enterKey`.
- [ ] Given a user who changes the keyboard's language while it is open, on Android and on iOS, the SDK emits a keyboard event with the new language and the same height.
- [ ] Given the emoji page opened on iOS, the SDK does not emit `emoji` as a language.
- [ ] Given Gboard, Samsung Keyboard and SwiftKey on Android, each with two languages, what each gives as its language is written on the Android page.
- [ ] The project owner has seen every layout in both looks and agrees to them.
