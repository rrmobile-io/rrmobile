# Changelog

## Unreleased

### Added

- On Android and iOS a text field's recording says what the return key of its keyboard does, such as `next` or `search`, and which keys the keyboard has for a date and for a number with a sign. A replay made with the next release of `@rrmobile/convert` draws those keys. A password says neither. There is nothing to change.

## 0.3.0

### Added

- `RecordOptions.from` reads options from JSON text or a map, such as remote settings, so that you can change them without a release of your app. What the settings do not hold stays as it is in your own options. A setting that cannot be used is reported to `errorHandler` and left out. Settings can turn masking off, so set what must always hold on the result. Do not share patterns between platforms: each reads them with an engine of its own.
- `maxDrawingLength` and `maxInlineIconLength` in `RecordOptions`: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.

### Changed

- Uses the Android SDK 0.3.0 and the iOS SDK 0.3.0. What they bring is in their changelogs: [Android](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/android/CHANGELOG.md), [iOS](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/ios/CHANGELOG.md).

### Fixed

- On iOS, the caret, a text selection and how far a text field has scrolled are no longer recorded in native content. They ended where the typed text ended, so they showed how wide a masked text is.
- A page is replayed as its widgets while it opens and closes. With Material's page transition the whole page was an empty box with a cross for that time.
- On Android 15 and newer, a screen with a `SensitiveContent` widget is recorded, and what is inside the widget is masked. The whole screen was an empty box. On the other platforms what is inside it is masked now too.
- A web view inside `RRWebView` is recorded again after another screen covered it, without loading its page again. It stayed an empty box from then on.
- On iOS, a native slider, switch or text field inside `RRIgnore` keeps the look it was recorded with until the next full snapshot. Its thumb, its track and its placeholder still followed the value before.
- `RRIgnore` and `ignoreSelector` hold for a whole text field and for a `RangeSlider`. The label, the hint, the counter and the clear button of an ignored field stay as they were recorded until the next full snapshot, and so does its error text. If you need the error text in the replay, show it outside `RRIgnore`. The bubble with its value that an ignored slider shows while it is dragged is left out.

## 0.2.0

First version.
