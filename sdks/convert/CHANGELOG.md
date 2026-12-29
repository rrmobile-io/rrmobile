# Changelog

What changes for a page or a service that uses `@rrmobile/convert`.

## Unreleased

### Added

- A replay shows a simple keyboard while the phone's keyboard was open, at the height it had, with keys that fit the field: letters, digits, or a plain box for a password. Recordings you already have show it too, so their replays look different. To keep them as they were, turn it off with the new option `keyboard`: `new Converter({ keyboard: false })` or `convertEvents(events, { keyboard: false })`.
- The keyboard in a replay has the letters of the user's keyboard, in English, Arabic, French and German, when the recording says which language it had. The next release of the Android and iOS SDKs records that. In other recordings the letter keys are blank.
- The return key in a replay shows what it does, such as done, go, send or next, and a field for digits and signs has those keys, when the recording says so. The next release of the Android and iOS SDKs records that.
- While the keyboard is open, `convert` can answer with an event more than before, and a full snapshot holds one more element, a `div` with the class `rrm-keyboard`.

## 0.3.0

### Changed

- The README says what the converter converts, and the package is found under the keywords `react-native` and `flutter` on npm. The code is in smaller files and converts a recording as 0.2.1 does. The number follows the SDKs, which are at 0.3.0 too. There is nothing to change in your code: a range such as `^0.2.1` does not take this version, so raise it to `^0.3.0`.

## 0.2.1

### Changed

- The README is shorter and says only what a page or a service needs. The code is the same as in 0.2.0.
- npm shows the provenance of the package: the workflow and the commit it was built from.

## 0.2.0

### Breaking

- The package has a new name: `@rrmobile/converter` is `@rrmobile/convert`.
- `ConverterOptions` is `ConvertOptions`, and `ConverterError` is `ConvertError`. `Converter` and `convertEvents` keep their names.

### Added

- `dist/convert.js`, the converter in one file for a page without a bundler. It sets the global `rrmobileConverter`.
- `composePlugin`, a plugin for rrweb's recorder that adds a Compose canvas to the recording of a web page. The Kotlin Multiplatform SDK uses it.
- `GuestConverter`, which makes a converted recording a part of rrweb's own recording of a page.
- Recordings with a mouse replay with a mouse pointer.
- The replay shows what the Android and iOS SDKs record from 0.2.0, such as raised and lowered letters, letter spacing and paragraph spacing.

## 0.1.0

First version, on npm as `@rrmobile/converter`. Turns the events of a recording into rrweb events, for rrweb's own player.
