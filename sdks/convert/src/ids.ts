// The IDs of rrweb nodes in a converted recording.

// rrweb IDs. The nodes of the page itself have fixed IDs, and a wireframe's
// element always gets the same ID, so a recording can be converted in pieces.
// Nodes inside an element that no wireframe stands for, such as a text node,
// are numbered from INNER_ID_BASE, starting again at every full snapshot.
export const DOCUMENT_ID = 1;
export const DOCTYPE_ID = 2;
export const HTML_ID = 3;
export const HEAD_ID = 4;
export const STYLE_ID = 5;
export const STYLE_TEXT_ID = 6;
/** The stand-in for the phone's keyboard. It is no wireframe, and always has this ID. */
export const KEYBOARD_ID = 7;
const WIREFRAME_ID_BASE = 16;
// The nodes of recorded web pages (specs/format/rrweb-mapping.md#web-views).
// They are numbered from here on through the whole recording, so no two pages
// share an ID, also when a page is put back after a full snapshot of the app.
export const PAGE_ID_BASE = 2 ** 40;
// Above every wireframe ID: a guest of a native SDK, such as a Flutter or a
// Compose screen, numbers its wireframes from 1,000,000,000 on
// (specs/format/rrweb-mapping.md#ids, rule 7).
export const INNER_ID_BASE = 2 ** 41;

/** The rrweb ID of the element that stands for a wireframe. */
export const rrwebIdOf = (wireframeId: number): number =>
  WIREFRAME_ID_BASE + wireframeId;

export const isId = (value: unknown): value is number =>
  Number.isInteger(value) && (value as number) >= 1;
