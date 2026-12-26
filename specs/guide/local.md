---
title: Watch your app on your computer
description: Run local-replay on your computer, point your app at it, and watch your own recordings replay, live and afterwards.
status: accepted
order: 2
---

# Watch your app on your computer

The quickest way to see rrmobile with your own app is **`local-replay`**: a small server for development that runs on your computer. It receives your app's recordings, keeps them in a folder and replays them in a browser. There is no backend to write.

You need an app with the SDK and its uploader added: install it on [Android](/guide/android/install), [iOS](/guide/ios/install), [React Native](/guide/react-native/install), [Flutter](/guide/flutter/install) or [Kotlin Multiplatform](/guide/kmp/install).

## 1. Start local-replay

With [Node.js](https://nodejs.org/) 22 or newer:

```sh
npx @rrmobile/local-replay --sample
```

Or with [Docker](https://www.docker.com/):

```sh
docker run --rm -p 127.0.0.1:4100:4100 -v rrmobile-recordings:/data ghcr.io/rrmobile-io/local-replay --sample
```

Open `http://localhost:4100`. With `--sample` the list holds a made-up recording, so you see a replay before you touch your app. Leave it out the next time.

## 2. Point your app at it

Give the uploader this address. Any key will do:

| Option         | Value                                                      |
| -------------- | ---------------------------------------------------------- |
| `serverUrl`    | `http://localhost:4100/recordings/{recordingId}/events/ws` |
| `publicApiKey` | `local`                                                    |

Leave `{recordingId}` as it is: the uploader puts the recording's ID there. Where the call goes is under Start recording on [Android](/guide/android/record#start-recording), [iOS](/guide/ios/record#start-recording), [React Native](/guide/react-native/record#start-recording), [Flutter](/guide/flutter/record#start-recording) and [Kotlin Multiplatform](/guide/kmp/record#start-recording).

### On an iPhone simulator

There is nothing more to do. The simulator reaches your computer as `localhost`.

### On Android

An emulator, or a phone connected by USB, needs two things.

**Forward the port,** so that `localhost` on the device is your computer. Do it again when the device restarts:

```sh
adb reverse tcp:4100 tcp:4100
```

**Allow plain HTTP in debug builds,** because `local-replay` has no HTTPS. In `src/debug/AndroidManifest.xml` of the app's module:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:usesCleartextTraffic="true" />
</manifest>
```

- When the file is already there, as in a Flutter app, add the `application` line to it.
- A React Native app allows plain HTTP in its debug builds already.
- An app with a network security configuration allows `localhost` there instead: Android then ignores the attribute above.

Release builds do not read this file, so they stay as they are.

### On an iPhone

The phone reaches `local-replay` over Wi-Fi, so start it with `--host`:

```sh
npx @rrmobile/local-replay --host
```

With Docker, write `-p 4100:4100` in place of `-p 127.0.0.1:4100:4100`.

`local-replay` prints your computer's address. Use it in place of `localhost`, such as `http://192.168.1.20:4100/recordings/{recordingId}/events/ws`. In the app's `Info.plist`, allow plain HTTP to local addresses:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
<key>NSLocalNetworkUsageDescription</key>
<string>Sends recordings to local-replay on your computer.</string>
```

iOS asks once whether the app may find devices on the local network. Allow it.

### On the desktop and the web

`localhost` is your computer already. A Flutter app on macOS also needs the `com.apple.security.network.client` entitlement, as it does for any request to a network.

## 3. Watch

Run the app and use it. The recording appears in the list within a few seconds. Open it while the app is running and it plays **Live**; open it later and play it from the start. The list beside the replay shows each event the SDK sent, and the rrweb events the converter made of them.

**Live devices** shows every app that is sending now, side by side.

## When no recording appears

- Open `http://localhost:4100` on your computer, to see that `local-replay` is running.
- On Android, run `adb reverse tcp:4100 tcp:4100` again, and look at the log under the tag `rrmobile`, or where the app's `errorHandler` writes. `CLEARTEXT communication to localhost not permitted` means the debug manifest does not allow plain HTTP yet.
- On an iPhone, check that `local-replay` was started with `--host`, that the phone and the computer are on the same Wi-Fi, and that the app has Local Network turned on in the phone's Settings.

## Where the recordings are

They stay on your computer, in the folder `.rrmobile/local-replay` of your home folder, one folder for each. `--data` names another place. With Docker they are in the volume `rrmobile-recordings`. Delete a recording in the browser, or delete its folder.

**`local-replay` is for development.** It has no login. Only your computer can open it until you start it with `--host`; then anyone on the same network can, so use that on a network you trust. For recordings of real users, send the events to a backend of your own: [Replay](/guide/replay) says what it receives and how to play it.
