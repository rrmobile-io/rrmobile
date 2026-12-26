# Changelog

## Unreleased

### Added

- `UploadOptions.from` reads options from JSON text or a map, such as remote settings, so that you can change them without a release of your app. The record options are under `record`. `serverUrl` and `publicApiKey` are never read from settings.
- Options for how the uploader sends: `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes` and `maxSocketMessageBytes`. The defaults are the numbers the uploader had, so there is nothing to change. If your server or a proxy before it takes only short WebSocket messages, set `maxSocketMessageBytes` to its limit.

### Fixed

- An event too large for the WebSocket, such as the first picture of a screen with a lot on it, is sent again when its request fails. It was sent once, and a recording that lost it could not be replayed from there. Its size is now counted in bytes, and not in characters.
- A `sessionTimeout` or `maxQueueBytes` that is not allowed no longer stops the recording. It is reported to `errorHandler`, and the default is used.
- On Android, a request may take as long as `requestTimeout` says, 30 seconds by default. A server that needed more than 10 seconds to answer counted as failed, and got the same events again.

## 0.2.0

First version.
