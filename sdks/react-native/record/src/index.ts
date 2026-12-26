// @rrmobile/react-native-record: the React Native SDK's recorder (specs/platforms/react-native.md).

export {
  record,
  setScreenName,
  addCustomEvent,
  addAnnotation,
  takeFullSnapshot,
} from "./recorder";
export {
  RRBlock,
  RRIgnore,
  RRImageUrl,
  RRMask,
  RRUnmask,
  type ImageUrlProps,
  type MarkerProps,
} from "./markers";
export {
  recordScreenNames,
  useScreenName,
  type NavigationContainerLike,
  type ScreenNameOptions,
  type ScreenRoute,
} from "./screenNames";
export { RecordOptions } from "./recordOptions";
export type {
  Annotation,
  IdentifierMatcher,
  InputKind,
  JSONValue,
  RecordedEvent,
  RecordOptionsWithoutEmit,
  RecordPlugin,
  Sampling,
  TouchInteraction,
} from "./types";

// For @rrmobile/react-native-upload only: not part of the public API. Written as an import and an
// export, because React Native's Babel preset does not compile `export * as`.
import * as internal from "./internal";
export { internal };
