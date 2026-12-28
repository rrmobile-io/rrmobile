# Changelog

## Unreleased

### Added

- `compressRequests` in the uploader's options compresses the requests sent by POST with gzip. It is off by default, so there is nothing to change. Turn it on when your server reads a body with `Content-Encoding: gzip`: it helps where a network or a server allows no WebSocket. A server that answers 400 or 415 gets the same events again uncompressed, and `errorHandler` is told once. It is not used on the web.

## 0.3.0

### Added

- `UploadOptions.from` reads options from JSON text or a map, such as remote settings, so that you can change them without a release of your app. The record options are under `record`. `serverUrl` and `publicApiKey` are never read from settings. Do not share patterns between platforms: each reads them with an engine of its own.
- Options for how the uploader sends: `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes` and `maxSocketMessageBytes`. The defaults are the numbers the uploader had, so there is nothing to change. If your server or a proxy before it takes only short WebSocket messages, set `maxSocketMessageBytes` to its limit.

### Changed

- Uses the Android SDK 0.3.0 and the iOS SDK 0.3.0, as the recorder does.
- A `RegExp` that Dart reads and Android or iOS does not, such as `RegExp(r'(?<card_number>\d{16})')`, matches everything in native content on that platform. It was left out, so what it should hide was recorded. In `maskTextPatterns` it now masks every text of the native content, and in a selector it takes every native view with an identifier. `errorHandler` is told which option it is in, and no longer gets the pattern: look there, and write one that the platform reads.

### Fixed

- An event too large for the WebSocket, such as the first picture of a screen with a lot on it, is sent again when its request fails. It was sent once, and a recording that lost it could not be replayed from there. Its size is now counted in bytes, and not in characters.
- A `sessionTimeout` or `maxQueueBytes` that is not allowed no longer stops the recording. It is reported to `errorHandler`, and the default is used.
- On Android, a request may take as long as `requestTimeout` says, 30 seconds by default. A server that needed more than 10 seconds to answer counted as failed, and got the same events again.

## 0.2.0

First version.
