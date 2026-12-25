// What @rrmobile/react-native-upload uses of the recorder: its recordings are numbered and
// observed as the recorder's are, and its options written the same way. Not public API.

export {
  begin,
  deliverError,
  deliverEvent,
  end,
  observe,
  report,
  recorderError,
  type Session,
} from "./session";
export {
  nativeRecordOptions,
  payloadJSON,
  type NativeRecordOptions,
} from "./options";
export { nativeRecorder } from "./native/module";
