# Changelog

## Unreleased

### Added

- `maxDrawingLength` and `maxInlineIconLength` in `RecordOptions`: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.

## 0.2.0

First version.
