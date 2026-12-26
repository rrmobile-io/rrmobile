---
title: Set up with a coding assistant
description: A prompt that has a coding assistant add rrmobile to your app and check that a recording arrives, and the steps the assistant follows.
status: accepted
order: 3
---

# Set up with a coding assistant

Open your app's folder in Claude Code, Codex, Cursor or another coding assistant, and give it this prompt:

```text
Add rrmobile session replay to this app.
Read https://www.rrmobile.io/docs/guide/assistant.md in full
and follow the steps in it.
```

It works for Android, iOS, React Native, Flutter and Kotlin Multiplatform. The assistant adds the SDK, starts it in debug builds, sends the recording to [`local-replay`](/guide/local) on your computer and tells you what it changed. It asks you before it raises a version your app supports.

The rest of this page is what the assistant follows.

## Steps for the assistant

Work through these in order. The pages they name are the source for every version, name and option: read them in full, as Markdown, and do not fill in the SDK's API from memory.

### 1. Find the platform

| The project has                                                          | Read                                                                                  |
| ------------------------------------------------------------------------ | ------------------------------------------------------------------------------------- |
| `react-native` in `package.json`                                         | [Install](/guide/react-native/install.md) and [Record](/guide/react-native/record.md) |
| `flutter` in `pubspec.yaml`                                              | [Install](/guide/flutter/install.md) and [Record](/guide/flutter/record.md)           |
| The Kotlin Multiplatform plugin in a Gradle file                         | [Install](/guide/kmp/install.md) and [Record](/guide/kmp/record.md)                   |
| An Android app in Gradle, and none of the above                          | [Install](/guide/android/install.md) and [Record](/guide/android/record.md)           |
| An Xcode project or a `Package.swift` with an app, and none of the above | [Install](/guide/ios/install.md) and [Record](/guide/ios/record.md)                   |

Go from the top: a React Native or a Flutter app also holds an Android and an iOS project, and uses its own SDK, not theirs.

### 2. Compare the requirements

Build the app once before you change anything, so that you know what worked. Then compare it with the Requirements of its Install page. Ask the user first when the app has to drop an operating system version it supports today, or needs a new major version of its framework. When the user says no, change nothing and end here, because the SDK does not work without it. A newer `compileSdk` drops no device, so it needs no question.

### 3. Add the SDK

Add the recorder and the uploader as the Install page says, with the version it names, or the newest published one when it names none. Take the published packages, not a copy of the repo and not a version the page calls the next one. Write the options as the released version takes them, not as the page says the next release will. Make the other changes that page asks for, such as `compileSdk`, and no more: update no other dependency.

- Follow the way the app already lists its dependencies, such as a version catalog.
- An app with an Xcode project gets the Swift package through its `project.pbxproj`: [In the project file](/guide/ios/install.md#in-the-project-file) shows the lines.

### 4. Start the uploader

Start it once, where the Record page says, with these values:

| Option         | Value                                                      |
| -------------- | ---------------------------------------------------------- |
| `serverUrl`    | `http://localhost:4100/recordings/{recordingId}/events/ws` |
| `publicApiKey` | `local`                                                    |

- Leave `{recordingId}` as it is. The uploader fills it in.
- This address is the developer's own computer, so start the uploader **in debug builds only**, and leave a comment that says where the address of the app's backend goes. The table below has the check for each platform.
- When the user has already given the address and the key of a backend, use those, in every build.
- On Android, allow plain HTTP in debug builds: [Watch your app on your computer](/guide/local.md) has the file. A React Native app allows it already.
- Set `errorHandler` in the option `record` to write to the app's debug log, as the Errors part of the Record page shows. Without it a mistake may show nowhere.
- An iPhone simulator needs no change to `Info.plist` for this address.
- A web build is a debug build only when it is made as one, such as with `flutter run` or `flutter build web --debug`.

| Platform             | Debug builds only                                                                                                                                                                                                 |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Android              | `if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0)`, in the `Application`                                                                                                                       |
| iOS                  | `#if DEBUG`                                                                                                                                                                                                       |
| React Native         | `if (__DEV__)`                                                                                                                                                                                                    |
| Flutter              | `if (kDebugMode)`, from `package:flutter/foundation.dart`                                                                                                                                                         |
| Kotlin Multiplatform | As Android in the Android app, and `#if DEBUG` in the Swift code that calls the shared code. A desktop app has no debug build: start it only when a system property is set, and set that on the Gradle task `run` |

A Kotlin Multiplatform app that shares its UI also needs `RRMobileRoot` around its content, as the Record page shows. Without it the recording holds no Compose screen on iOS, the desktop or the web.

An Android app without an `Application` class gets one, named in the manifest with `android:name` on `<application>`.

### 5. Leave privacy as it is

What users type is masked by default, in every input. Do not turn that off, do not set `includePii`, and put no name, email address or other personal data in `meta`.

Then look through the app's screens for private text that is shown and not typed, such as a name, a balance, an address or a message. The SDK masks some of it already: an email address, a card number and a phone number. List the other places for the user, with the marker for each: mask for a text, block for a whole part of the screen, such as a map or a chat. Add the markers only when the user agrees, and none when you cannot ask.

### 6. Build

Make a debug build for each platform the app has and this computer can build. Fix what the change broke, and leave what failed before it as it was.

### 7. Check that a recording arrives

1. Start `local-replay` in the background, with Node.js 22 or newer: `npx -y @rrmobile/local-replay`. When `http://localhost:4100` already shows it, use that one.
2. For an Android emulator or a phone connected by USB, run `adb reverse tcp:4100 tcp:4100`.
3. Run the app in a simulator, an emulator or on the desktop, and open a screen or two. A React Native debug build also needs its development server, `npx react-native start`. When you cannot run the app, ask the user to.
4. Read `http://localhost:4100/api/recordings`. It answers with a list, the newest first. Find this app's recording: its `createdAt` is later than the moment you started the app, and on Android and iOS `recordingMeta.domain` is the app's ID. The list may hold older recordings and those of other apps. The setup works when `fullSnapshots` is 1 or more. Type made-up text into a field, and check in the recording's events, at `/api/recordings/<id>/events`, that it is not there.

When none arrives, go through [When no recording appears](/guide/local.md#when-no-recording-appears).

### 8. Tell the user

- The files you changed, and why.
- Whether a recording arrived. When you did not see one yourself, say that.
- Where to watch it: `http://localhost:4100`.
- The private text you found in step 5.
- How to name the app's screens, from the Record page, when the recording shows the same name for every screen.
- That a phone on Wi-Fi needs a few more steps, which [Watch your app on your computer](/guide/local.md#on-an-iphone) has.
- What is left before a release: release builds hold the SDK but do not start it, so they record nothing until the app has a backend of their own, which [Replay](/guide/replay.md) describes, and its address in place of `localhost`.
