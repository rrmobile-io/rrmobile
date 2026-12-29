// The wireframe format the converter reads (specs/format/) and the rrweb
// shapes it writes. Only what the converter needs is typed.

// ------------------------------------------------------------- events ------

/** rrweb's envelope. A wireframe-format event and an rrweb event both have it. */
export interface RecordedEvent {
  type: number;
  data: unknown;
  timestamp: number;
  [key: string]: unknown;
}

/** A wireframe-format event, as an SDK emits it. */
export type WireframeEvent = RecordedEvent;

/** An rrweb event, as the rrweb player reads it. */
export type RrwebEvent = RecordedEvent;

/** rrweb's `EventType` numbers. */
export const EventType = {
  FullSnapshot: 2,
  IncrementalSnapshot: 3,
  Meta: 4,
  Custom: 5,
  Plugin: 6,
  Annotation: 8,
} as const;

/** rrweb's `IncrementalSource` numbers that the format uses. */
export const IncrementalSource = {
  Mutation: 0,
  MouseMove: 1,
  MouseInteraction: 2,
  Scroll: 3,
  ViewportResize: 4,
  Input: 5,
  TouchMove: 6,
} as const;

/** rrweb's `MouseInteractions` numbers that the format or the converter uses. */
export const MouseInteractions = {
  MouseUp: 0,
  MouseDown: 1,
  Click: 2,
  Focus: 5,
  Blur: 6,
  TouchStart: 7,
  TouchEnd: 9,
  TouchCancel: 10,
} as const;

// --------------------------------------------------------- wireframes ------

export interface Gradient {
  type?: string;
  stops?: { offset?: number; color?: string }[];
  from?: number[];
  to?: number[];
  center?: number[];
  radius?: number;
}

export interface Shadow {
  color?: string;
  offsetX?: number;
  offsetY?: number;
  blur?: number;
}

/** A line along the edge of every letter (specs/format/wireframes.md#outlined-letters). */
export interface TextStroke {
  width?: number;
  color?: string;
}

export interface Transform {
  rotation?: number;
  scaleX?: number;
  scaleY?: number;
  originX?: number;
  originY?: number;
}

export interface WireframeStyle {
  backgroundColor?: string;
  opacity?: number;
  borderWidth?: number;
  borderColor?: string;
  borderRadius?: number | number[];
  clip?: boolean;
  backgroundGradient?: Gradient;
  shadow?: Shadow;
  elevation?: number;
  transform?: Transform;
  backdropBlur?: number;
  blur?: number;
  color?: string;
  fontSize?: number;
  fontWeight?: number;
  fontStyle?: string;
  fontFamily?: string;
  textAlign?: string;
  lineHeight?: number;
  letterSpacing?: number;
  textDecoration?: string;
  textDecorationStyle?: string;
  textDecorationColor?: string;
  textDecorationThickness?: number;
  textShadow?: Shadow;
  textStroke?: TextStroke;
  fontStretch?: number;
  fontVariant?: string;
  baselineShift?: number;
  textIndent?: number;
  paragraphSpacing?: number;
  colorGradient?: Gradient;
  [key: string]: unknown;
}

export interface TextSpan {
  start: number;
  end: number;
  style?: WireframeStyle;
  link?: boolean;
}

export interface Wireframe {
  id: number;
  type: string;
  x?: number;
  y?: number;
  width?: number;
  height?: number;
  identifier?: string;
  style?: WireframeStyle;
  disabled?: boolean;
  children?: Wireframe[];
  scrollX?: number;
  scrollY?: number;
  contentWidth?: number;
  contentHeight?: number;
  text?: string;
  masked?: boolean;
  lineBreaks?: number[];
  spans?: TextSpan[];
  /** The device made a line taller for the letters it raised or lowered in it. */
  shiftGrowsLines?: boolean;
  inputType?: string;
  /** The keys of the input's keyboard, when they are not those of its kind. */
  keyboard?: string;
  /** What the return key of the input's keyboard does. */
  enterKey?: string;
  value?: string | number;
  checked?: boolean;
  min?: number;
  max?: number;
  shape?: string;
  src?: string;
  fit?: string;
  vector?: Drawing;
  inline?: InlineBox[];
  label?: string;
  [key: string]: unknown;
}

/** A box among a text's letters that holds other wireframes (specs/format/wireframes.md#inline-content). */
export interface InlineBox {
  offset: number;
  width: number;
  height: number;
  verticalAlign?: string;
  children?: Wireframe[];
}

/** A picture described as paths (specs/format/wireframes.md#drawings). */
export interface Drawing {
  width: number;
  height: number;
  tint?: string;
  children: (DrawingGroup | DrawingPath)[];
}

export interface DrawingGroup {
  type: "group";
  transform?: number[];
  clip?: string;
  clipRule?: string;
  children: (DrawingGroup | DrawingPath)[];
}

export interface DrawingPath {
  type: "path";
  d: string;
  fill?: string;
  fillRule?: string;
  stroke?: string;
  strokeWidth?: number;
  lineCap?: string;
  lineJoin?: string;
  miterLimit?: number;
  trim?: number[];
}

// --------------------------------------------------------- rrweb nodes -----

/** rrweb's `NodeType` numbers. */
export const NodeType = {
  Document: 0,
  DocumentType: 1,
  Element: 2,
  Text: 3,
} as const;

export type Attributes = Record<string, string | number | true>;

export interface DocumentNode {
  type: 0;
  id: number;
  childNodes: SerializedNode[];
}

export interface DocumentTypeNode {
  type: 1;
  id: number;
  name: string;
  publicId: string;
  systemId: string;
}

export interface ElementNode {
  type: 2;
  id: number;
  tagName: string;
  attributes: Attributes;
  childNodes: SerializedNode[];
  isSVG?: true;
}

export interface TextNode {
  type: 3;
  id: number;
  textContent: string;
  isStyle?: true;
}

export type SerializedNode =
  DocumentNode | DocumentTypeNode | ElementNode | TextNode;

// ------------------------------------------------------ rrweb mutations ----

export interface RrwebRemove {
  parentId: number;
  id: number;
}

export interface RrwebAdd {
  parentId: number;
  nextId: number | null;
  node: SerializedNode;
}

export interface RrwebTextChange {
  id: number;
  value: string;
}

export interface RrwebAttributeChange {
  id: number;
  attributes: Record<string, string | number | true | null>;
}

export interface RrwebMutationData {
  source: 0;
  removes: RrwebRemove[];
  adds: RrwebAdd[];
  texts: RrwebTextChange[];
  attributes: RrwebAttributeChange[];
}
