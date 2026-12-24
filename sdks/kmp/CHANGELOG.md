# Changelog

What changes for an app that uses the Kotlin Multiplatform SDK: `record`, `record-compose`, `upload`, `record-navigation` and `record-coil`, which share one version.

## 0.2.0

First version. Records Compose Multiplatform apps on Android, iOS, the desktop and the web, and sends the recordings to a backend.

- An iOS or web app needs Kotlin 2.4.21 or newer. Compose Multiplatform is 1.13 or newer: Gradle raises an older one.
- With a Compose release the SDK cannot read in full, the recording has the boxes of a screen and no text, and `errorHandler` is told once.
- What a reading costs on a real device is not measured yet.
- Uses the Android SDK 0.2.1. On iOS the app adds the iOS SDK's Swift package itself.
