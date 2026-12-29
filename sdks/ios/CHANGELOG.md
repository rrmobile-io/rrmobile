# Changelog

What changes for an app that uses the iOS SDK: `RRMobileRecord` and `RRMobileUpload`, which share one version.

## Unreleased

### Added

- The keyboard event, `rrmobile/keyboard@1`, says which language the user's keyboard types in: `language`, such as `ar` or `fr-FR`. A replay made with the next release of `@rrmobile/convert` puts that language's letters on its keyboard. It is left out when the phone does not say. There is nothing to change, and what the user types is not part of it.
- `compressRequests` in the uploader's options compresses the requests sent by POST with gzip. It is off by default, so there is nothing to change. Turn it on when your server reads a body with `Content-Encoding: gzip`: it helps where a network or a server allows no WebSocket. A server that answers 400 or 415 gets the same events again uncompressed, and `errorHandler` is told once.
- A text field's recording says what the return key of its keyboard does, such as `done` or `send`, and which keys the keyboard has for `.numbersAndPunctuation`, `.namePhonePad` and `.webSearch`. A replay made with the next release of `@rrmobile/convert` shows those keys. There is nothing to change.

### Fixed

- A field with the keyboard type `.asciiCapableNumberPad` is recorded as the input kind `number`. It was `text`. If you set `maskAllInputs` to `false` and name kinds in `maskInputOptions`, the field now follows `number`: check that it is masked as you want.
- When your app moves its own window, for example to make room for the keyboard, the replay moves with it, and the keyboard and the touches are in the right place. The screen stayed where it was, the keyboard was too low or missing, and touches were recorded below where they were. Moving a view inside the window was right before. There is nothing to change.
- A window that your app moves with a transform, such as a banner that slides in, is where the screen shows it. It was moved twice as far.

## 0.3.0

### Added

- `RecordOptions.from` and `UploadOptions.from` read options from JSON text or a dictionary, such as remote settings, so that you can change them without a release of your app. What the settings do not hold stays as it is in your own options. A setting that cannot be used is reported to `errorHandler` and left out. Settings can turn masking off, so set what must always hold on the result. Do not share patterns between platforms: each reads them with an engine of its own.
- Options for how the uploader sends: `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes` and `maxSocketMessageBytes`. The defaults are the numbers the uploader had, so there is nothing to change. If your server or a proxy before it takes only short WebSocket messages, set `maxSocketMessageBytes` to its limit.
- `maxDrawingLength` and `maxInlineIconLength` in the record options: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.

### Fixed

- An event too large for the WebSocket, such as the first picture of a screen with a lot on it, is sent again when its request fails. It was sent once, and a recording that lost it could not be replayed from there. Its size is now counted in bytes, and not in characters.
- A `sessionTimeout` or `maxQueueBytes` that is not allowed no longer stops the recording. It is reported to `errorHandler`, and the default is used.
- The caret, a text selection and how far a text field has scrolled are no longer recorded. They ended where the typed text ended, so they showed how wide a masked text is.
- An ignored slider, switch or text field keeps the look it was recorded with until the next full snapshot. Its thumb, its track and its placeholder still followed the value before.
- A `UIView` that an app writes in Kotlin and that draws itself is a box labelled `drawing` in the replay, as one written in Swift is, and the layers it adds are recorded. It was an empty box.

## 0.2.0

### Breaking

- The products and their modules have new names: `RRMobileRecorder` is `RRMobileRecord`, and `RRMobileUploader` is `RRMobileUpload`. Change the products in the app's target and the imports.
- The uploader's types follow: `RRMobileUploader` is `RRMobileUpload`, `UploaderOptions` is `UploadOptions`, and `RRMobileUploaderError` is `RRMobileUploadError`.

### Added

- An app's own UIKit screens are recorded, from code, storyboards or XIBs, alone or on one screen with SwiftUI. Before you update, check which of them show something to mask or block: their content is now recorded.
- Markers for UIKit views: `rrMask()`, `rrUnmask()`, `rrBlock()`, `rrIgnore()`, `rrIdentifier(_:)`, and `rrImageUrl(_:)` on an image view. In Interface Builder, the Rr Class field takes words such as `rr-mask`.
- More of how text looks is recorded: the style and color of underlines and strikethroughs, letter spacing, raised and lowered letters, outlines, line and paragraph spacing, pictures inside a text, and SwiftUI's gradient and redacted text.

## 0.1.0

First version. Records SwiftUI screens and the pages of web views, and sends the recordings to a backend.
