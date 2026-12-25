// @rrmobile/convert: wireframe-format events in, rrweb events out.
// Runs in a browser and in Node, and depends on nothing.

export {
  Converter,
  ConvertError,
  SUPPORTED_FORMAT_VERSIONS,
  convertEvents,
} from "./converter.ts";
export type { ConvertOptions } from "./converter.ts";
export { rrwebIdOf } from "./ids.ts";
export { styleSheet, styleSheetFor } from "./render/stylesheet.ts";
export {
  GUEST_CLASS,
  GUEST_HIDDEN_CLASS,
  GUEST_ID_BASE,
  GuestConverter,
  guestStyleSheet,
} from "./guest.ts";
export type { GuestConvertOptions, GuestPlace } from "./guest.ts";
export { composeGuest } from "./compose/guest.ts";
export type { ComposeGuest, ComposeGuestOptions } from "./compose/guest.ts";
export { COMPOSE_PLUGIN_NAME, composePlugin } from "./compose/plugin.ts";
export type { ComposePlugin, ComposePluginOptions } from "./compose/plugin.ts";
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
