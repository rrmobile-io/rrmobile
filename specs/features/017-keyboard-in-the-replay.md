---
title: The keyboard in the replay
description: While the phone's keyboard is open, a replay shows a simple keyboard in its place, with keys that fit the field the user is in.
status: accepted
platforms: [android, ios, flutter, react-native, kmp]
---

# The keyboard in the replay

When a user types, the phone's keyboard covers the lower part of the screen. The phone draws it, not your app, so rrmobile does not record it. The replay draws a simple keyboard in its place, so you see when it was open, how much of the screen it covered and what kind of keys the user had.

## How it works

1. **The SDK records when the keyboard opens and closes, how high it is and which language it types in.** It never records the keyboard itself or a touch on it.
2. **The converter draws a stand-in** at the bottom of the screen, at that time and that height.
3. **The keys follow the field the user is in.** The recording says what kind of input a field is:

| The field              | What the replay shows                            |
| ---------------------- | ------------------------------------------------ |
| Text                   | Letter keys                                      |
| Email                  | Letter keys, with `@` and `.`                    |
| Web address            | Letter keys, with `/` and `.`, and on iOS `.com` |
| Search                 | Letter keys, with a magnifying glass             |
| Number, date or time   | Digits                                           |
| Phone number           | Digits, with `*`, `#` and `+`                    |
| Password, or not known | A plain box with a small keyboard sign           |

4. **The letters are those of the keyboard's language.** The replay has letters for English, Arabic, French and German. For another language, and where the phone does not say which one it is, the letter keys are blank: the wrong letters would mislead.
5. **It has a look for Android and one for iOS.** Both are simple drawings, so that nobody takes them for a recording of the real keyboard.

## Set it up

Nothing in your app: the SDKs record what it needs, and recordings you already have show the keyboard too, with blank letter keys. It comes in the next release of the converter, `@rrmobile/convert`. The letters and the sign on the return key come with the next release of the SDKs, which record the keyboard's language and what the field asks for.

To leave the keyboard out, turn it off where you convert a recording:

```js
import { convertEvents } from "@rrmobile/convert";

const events = convertEvents(recording, { keyboard: false });
```

`new Converter({ keyboard: false })` does the same for a recording that arrives in pieces.

## What a replay shows

- A keyboard while the user's keyboard was open, over the same part of the screen.
- Other keys when the user goes from one kind of field to another, and other letters when the user changes the keyboard's language.
- The typed text in the field itself, masked or not, as your privacy options say.

## Privacy

- The replay never shows which key was pressed. The SDKs do not record touches on the keyboard.
- No suggested words are shown.
- A password field always gets the plain box.

## Limits

- The keyboard's dark look and its emoji page are not recorded, and neither is the look of a keyboard from another maker, such as Gboard on an iPhone. The replay shows the same keyboard for all of them.
- The return key shows what it does, such as a check mark for done or an arrow for go. Recordings from an older SDK show a plain return key.
- The letters are where each language's usual keyboard has them. A user who chose another arrangement, such as QWERTY for French, saw them elsewhere.
- A PIN field is recorded as a password field, so it gets the plain box and not digits.
- When a field opens something else in the keyboard's place, such as a date picker, the replay shows a keyboard.
- A bar your app puts on top of the iOS keyboard is not recorded. The keyboard in the replay covers its place.
- Before Android 11 the phone does not say how high its keyboard is. The height is worked out from how much of the screen is covered.
- The keyboard appears and goes at once. The phone slides it in and out.
- A field in a web page inside your app gets the plain box, or the keys of the field the user was in before.
