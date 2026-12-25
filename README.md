# rrmobile

[![Android version](https://img.shields.io/maven-metadata/v?metadataUrl=https%3A%2F%2Frepo1.maven.org%2Fmaven2%2Fio%2Frrmobile%2Fandroid%2Frecord%2Fmaven-metadata.xml&label=Android&logo=android&logoColor=white&color=3DDC84)](https://central.sonatype.com/artifact/io.rrmobile.android/record)
[![iOS version](https://img.shields.io/github/v/tag/rrmobile-io/rrmobile?filter=!*-*&label=iOS&logo=apple&logoColor=white&color=000000)](https://github.com/rrmobile-io/rrmobile/releases)
[![React Native version](https://img.shields.io/npm/v/%40rrmobile%2Freact-native-record?label=React%20Native&logo=react&logoColor=white&color=61DAFB)](https://www.npmjs.com/package/@rrmobile/react-native-record)
[![Flutter version](https://img.shields.io/pub/v/rrmobile_record?label=Flutter&logo=flutter&logoColor=white&color=02569B)](https://pub.dev/packages/rrmobile_record)
[![Kotlin Multiplatform version](https://img.shields.io/maven-metadata/v?metadataUrl=https%3A%2F%2Frepo1.maven.org%2Fmaven2%2Fio%2Frrmobile%2Fkmp%2Frecord%2Fmaven-metadata.xml&label=Kotlin%20Multiplatform&logo=kotlin&logoColor=white&color=7F52FF)](https://central.sonatype.com/artifact/io.rrmobile.kmp/record)
[![License: MIT](https://img.shields.io/github/license/rrmobile-io/rrmobile?label=License&color=0f766e)](LICENSE)

**Open-source session replay for mobile apps. It records the UI as structure, never as screenshots, and replays it in [rrweb](https://www.rrweb.io/)'s player.**

For Android, iOS, React Native, Flutter and Kotlin Multiplatform, with SwiftUI and Jetpack Compose included.

[**Try the live demo**](https://www.rrmobile.io/#demo) · [Docs](https://www.rrmobile.io/docs/guide/) · [Install](#add-it-to-your-app)

[![A shopping app used on an Android phone, its live replay in a browser beside it, and the recorded events the replay is drawn from: screens, taps, scrolls and changes](apps/website/public/replay.gif)](https://www.rrmobile.io/#demo)

In the demo you use an example app in your browser, and your own session replays beside it as you go. There is nothing to install and no account to make.

## Why rrmobile

- **Structure, not screenshots.** The SDK reads each view's position, size, style and text. It never takes a screenshot; only a [small one-color icon](https://www.rrmobile.io/docs/features/005-small-one-color-pictures) may be kept as a picture.
- **Private by default.** What users type is masked before it leaves the recorder, and so is text that looks like an email address, a phone number or a card number.
- **Your data, your backend.** The events go to a function in your app, or to the server you name. rrmobile runs no service of its own.
- **One player for every platform.** Every SDK emits the same format. A converter turns it into rrweb events, so rrweb's unmodified player replays them all.
- **Web views too.** A page inside a web view you choose is recorded with rrweb, and replays in its place in the app.

## What users type stays masked

Here an email and a password are typed at login on an iPhone. The replay shows asterisks in their place, because the text is masked before it leaves the recorder.

![A SwiftUI shopping app on an iPhone, its live replay in a browser beside it, and the recorded events: the email and the password typed at login are asterisks in the replay and in the events](apps/website/public/replay-ios.gif)

Every text field is masked by default. To hide more, or to show a field that is safe to show, mark the view: [Android](https://www.rrmobile.io/docs/guide/android/record#privacy), [iOS](https://www.rrmobile.io/docs/guide/ios/record#privacy), [React Native](https://www.rrmobile.io/docs/guide/react-native/record#privacy), [Flutter](https://www.rrmobile.io/docs/guide/flutter/record#privacy) and [Kotlin Multiplatform](https://www.rrmobile.io/docs/guide/kmp/record#privacy).

## Add it to your app

| Platform             | Records                                                         | Start here                                                         |
| -------------------- | --------------------------------------------------------------- | ------------------------------------------------------------------ |
| Android              | Jetpack Compose and Android Views                               | [Install](https://www.rrmobile.io/docs/guide/android/install)      |
| iOS                  | SwiftUI and UIKit                                               | [Install](https://www.rrmobile.io/docs/guide/ios/install)          |
| React Native         | Bare and Expo apps, on Android and iOS                          | [Install](https://www.rrmobile.io/docs/guide/react-native/install) |
| Flutter              | Material, Cupertino and your own widgets                        | [Install](https://www.rrmobile.io/docs/guide/flutter/install)      |
| Kotlin Multiplatform | Compose Multiplatform, on Android, iOS, the desktop and the web | [Install](https://www.rrmobile.io/docs/guide/kmp/install)          |

Each install page lists the versions it needs and any build setting to change. Then start recording once, when the app starts. The code below leaves some imports out.

<details open>
<summary><b>Android</b></summary>

```kotlin
// build.gradle.kts
implementation("io.rrmobile.android:record-compose:0.2.1") // for an app with Compose screens
implementation("io.rrmobile.android:upload:0.2.1")
```

```kotlin
// In your Application's onCreate
RRMobileUpload.start(
    this,
    UploadOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
    ),
)
```

</details>

<details>
<summary><b>iOS</b></summary>

In Xcode, choose File, Add Package Dependencies, and enter `https://github.com/rrmobile-io/rrmobile`. Add both products to the app.

```swift
// In your App's init
RRMobileUpload.start(
    UploadOptions(
        serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey: "public_key_..."
    )
)
```

</details>

<details>
<summary><b>React Native</b></summary>

```sh
npm install @rrmobile/react-native-record @rrmobile/react-native-upload
```

```ts
import * as Uploader from "@rrmobile/react-native-upload";

Uploader.start({
  serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
  publicApiKey: "public_key_...",
});
```

</details>

<details>
<summary><b>Flutter</b></summary>

```sh
flutter pub add rrmobile_record rrmobile_upload
```

```dart
// In main, before runApp
WidgetsFlutterBinding.ensureInitialized();
RRMobileUpload.start(
  UploadOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
  ),
);
```

</details>

<details>
<summary><b>Kotlin Multiplatform</b></summary>

Compose Multiplatform apps wrap their content once, and start the recording in the code of each target. [Record on Kotlin Multiplatform](https://www.rrmobile.io/docs/guide/kmp/record) shows both.

</details>

To send the events yourself, use the recorder without the uploader: it hands every event to your own function.

## Watch a recording

Convert the events and give them to [rrweb-player](https://github.com/rrweb-io/rrweb/tree/master/packages/rrweb-player):

```sh
npm install @rrmobile/convert rrweb-player
```

```ts
import { convertEvents } from "@rrmobile/convert";
import rrwebPlayer from "rrweb-player";
import "rrweb-player/dist/style.css";

new rrwebPlayer({
  target: document.getElementById("replay")!,
  props: { events: convertEvents(wireframeEvents) },
});
```

It works live as well, while the recording is still being made. [Replay](https://www.rrmobile.io/docs/guide/replay) has both, and what your backend receives.

## How it works

```mermaid
flowchart LR
  app["Your app"] --> sdk["rrmobile SDK<br/>reads the UI"]
  sdk -->|wireframe events| backend["Your backend"]
  backend --> convert["@rrmobile/convert"]
  convert -->|rrweb events| player["rrweb's player"]
```

The [overview](https://www.rrmobile.io/docs/guide/) explains each step, and lists what a replay shows.

## Contributing

Bug reports and ideas are welcome in the [issues](https://github.com/rrmobile-io/rrmobile/issues). To work on the code, start with the [contributing guide](.github/CONTRIBUTING.md): it says how to run everything in this repo.

If rrmobile is useful to you, a star helps other mobile developers find it.

## Versions and license

Below 1.0 the API and the recording format can still change. Each SDK's changelog says what its versions change: [Android](sdks/android/CHANGELOG.md), [iOS](sdks/ios/CHANGELOG.md), [React Native](sdks/react-native/CHANGELOG.md), [Flutter](sdks/flutter/rrmobile_record/CHANGELOG.md), [Kotlin Multiplatform](sdks/kmp/CHANGELOG.md) and the [converter](sdks/convert/CHANGELOG.md).

[MIT](LICENSE), the license rrweb uses.
