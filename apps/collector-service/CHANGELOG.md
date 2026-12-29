# Changelog

What changes for someone who runs `local-replay`, from npm or as a Docker image.

## Unreleased

### Added

- A request may come compressed with `Content-Encoding: gzip`, as the uploader's option `compressRequests` sends it. The limit of 32 MB counts it after it is unpacked.
- A replay shows a simple keyboard while the phone's keyboard was open, with keys that fit the field the user was in, and the letters of its language when the SDK recorded that. Recordings you already have show it too.

### Changed

- Your app's recording arrives compressed over the WebSocket, with about an eighth of the data, where the SDK offers it: on Android and iOS, and on the desktop with Kotlin Multiplatform. There is nothing to change in your app.

### Fixed

- A live view no longer takes the keyboard when a field in your app gets the focus.

## 0.1.2

### Changed

- Recordings are played with rrweb's player 2.4.2. A recorded web page with large style sheets opens faster.

## 0.1.1

### Fixed

- The package no longer holds the paths of its source files on the machine that built it.
- npm shows the provenance of the package: the workflow and the commit it was built from.

## 0.1.0

First version. Receives the recordings of the Android, iOS, React Native, Flutter and Kotlin Multiplatform SDKs, and replays them in the browser, live and afterwards.
