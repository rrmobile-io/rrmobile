# Changelog

## Unreleased

### Added

- `RecordOptions.from` reads options from JSON text or a map, such as remote settings, so that you can change them without a release of your app. What the settings do not hold stays as it is in your own options. A setting that cannot be used is reported to `errorHandler` and left out. Settings can turn masking off, so set what must always hold on the result. Do not share patterns between platforms: each reads them with an engine of its own.
- `maxDrawingLength` and `maxInlineIconLength` in `RecordOptions`: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.

## 0.2.0

First version.
