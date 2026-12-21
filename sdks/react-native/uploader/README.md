# @rrmobile/react-native-uploader

The uploader of the React Native SDK. It starts the rrmobile uploader of Android and iOS, which records the app and sends each recording to a backend over a WebSocket, falling back to POST. Its networking, its queue and its timers are native, and its events cross into JavaScript only when the app passes `emit`. Specs: [`specs/api/uploader.md`](../../../specs/api/uploader.md) and [`specs/platforms/react-native.md`](../../../specs/platforms/react-native.md#uploader).

```ts
import * as Uploader from "@rrmobile/react-native-uploader";

Uploader.start({
  serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
  publicApiKey: "public_key_...",
});
```

An app adds both this package and [`@rrmobile/react-native-recorder`](../recorder/README.md): React Native links the native code only of the packages the app lists itself.

`test/` holds the tests run with Node: `pnpm --filter @rrmobile/react-native-uploader test`.
