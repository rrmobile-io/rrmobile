# @rrmobile/react-native-upload

The uploader of the React Native SDK. It starts the rrmobile uploader of Android and iOS, which records the app and sends each recording to a backend over a WebSocket, falling back to POST. Its networking, its queue and its timers are native, and its events cross into JavaScript only when the app passes `emit`. What it sends, and when, is on the [Uploader](https://www.rrmobile.io/docs/api/uploader) page of the [rrmobile](https://www.rrmobile.io) docs.

```ts
import * as Uploader from "@rrmobile/react-native-upload";

Uploader.start({
  serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
  publicApiKey: "public_key_...",
});
```

An app adds both this package and [`@rrmobile/react-native-record`](https://www.npmjs.com/package/@rrmobile/react-native-record): React Native links the native code only of the packages the app lists itself. The app also compiles against Android 37.1 and targets iOS 17: the [recorder's page](https://www.npmjs.com/package/@rrmobile/react-native-record) says how.

## Source

The package is developed in the [rrmobile repository](https://github.com/rrmobile-io/rrmobile/tree/main/sdks/react-native), under the MIT license. What changed in each version is in its [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/react-native/CHANGELOG.md). Report a problem in its [issues](https://github.com/rrmobile-io/rrmobile/issues).
