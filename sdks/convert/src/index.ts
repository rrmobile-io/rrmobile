// @rrmobile/convert: wireframe-format events in, rrweb events out.
// Runs in a browser and in Node, and depends on nothing.

export {
  Converter,
  ConvertError,
  SUPPORTED_FORMAT_VERSIONS,
  convertEvents,
  rrwebIdOf,
} from "./converter.ts";
export type { ConvertOptions } from "./converter.ts";
export { styleSheet, styleSheetFor } from "./stylesheet.ts";
export {
  GUEST_CLASS,
  GUEST_HIDDEN_CLASS,
  GUEST_ID_BASE,
  GuestConverter,
  guestStyleSheet,
} from "./guest.ts";
export type { GuestConvertOptions, GuestPlace } from "./guest.ts";
export {
  COMPOSE_PLUGIN_NAME,
  composeGuest,
  composePlugin,
} from "./compose-plugin.ts";
export type {
  ComposeGuest,
  ComposeGuestOptions,
  ComposePlugin,
  ComposePluginOptions,
} from "./compose-plugin.ts";
export {
  EventType,
  IncrementalSource,
  MouseInteractions,
  NodeType,
} from "./types.ts";
export type {
  Attributes,
  Drawing,
  DrawingGroup,
  DrawingPath,
  ElementNode,
  InlineBox,
  RecordedEvent,
  RrwebEvent,
  RrwebMutationData,
  SerializedNode,
  TextNode,
  Wireframe,
  WireframeEvent,
  WireframeStyle,
} from "./types.ts";
