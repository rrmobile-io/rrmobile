// The one style sheet every converted page carries. It sets the defaults of
// specs/format/wireframes.md#style and the look of placeholders, empty images,
// controls and the frames of web views. That look is the converter's own
// choice: the format does not design it yet. A web view's frame shows over
// white, as a web view draws before its page paints
// (specs/format/rrweb-mapping.md#web-views). A round progress indicator that shows no
// amount and holds what the device drew turns (specs/format/rrweb-mapping.md#controls):
// the individual `rotate` property adds to the box's own `transform`.
// Each line of a justified text is a block, and a line that is not the last of
// its paragraph is stretched to the box (specs/format/rrweb-mapping.md#text).
// A disabled switch is dimmed as Material and iOS dim one; the browser already
// dims a disabled checkbox, radio button and slider of its own
// (specs/format/rrweb-mapping.md#controls).
// A browser draws the `::before` of an <img> only when its picture did not
// load: there it covers the browser's sign for a broken picture with the look of
// an empty image box, opaque so that the sign does not show through
// (specs/format/rrweb-mapping.md#wireframes).
// A scrolling view that says how far its content reaches holds an invisible
// box of that size, so the browser lets it scroll that far
// (specs/format/rrweb-mapping.md#the-page). A box with no width or no height
// adds nothing to how far an element scrolls, so it is 1 pixel at least. An
// inline box does not take a paragraph's `text-indent` to what it holds.
// The stand-in for the phone's keyboard lies over every wireframe, those added
// after it included: no wireframe has a `z-index` (feature spec 017, rule 8).

import { familyCss } from "../style/fonts.ts";
import type { FontTable } from "../style/fonts.ts";

/** The style sheet of a recording that names no fonts. */
export const styleSheet = `
html { margin: 0; padding: 0; background: #ffffff; }
body.rrm-root { position: relative; margin: 0; padding: 0; overflow: hidden; box-sizing: border-box; border: 0 solid #000000; font: 400 14px/normal sans-serif; color: #000000; -webkit-text-size-adjust: 100%; text-size-adjust: 100%; }
.rrm { position: absolute; box-sizing: border-box; margin: 0; padding: 0; border: 0 solid #000000; }
.rrm-text { font: 400 14px/normal sans-serif; color: #000000; text-align: left; white-space: pre-wrap; overflow-wrap: break-word; }
.rrm-text.rrm-lines { white-space: pre; overflow-wrap: normal; }
.rrm-line { display: block; }
.rrm-justify { text-align-last: justify; }
.rrm-link { text-decoration: underline; }
.rrm-inline { text-indent: 0; }
.rrm-content-size::before { content: ""; position: absolute; left: 0; top: 0; width: max(1px, var(--rrm-content-width)); height: max(1px, var(--rrm-content-height)); visibility: hidden; pointer-events: none; }
.rrm-control { position: absolute; left: 0; top: 0; width: 100%; height: 100%; box-sizing: border-box; margin: 0; padding: 0; border: 0; border-radius: inherit; outline: 0; background: transparent; resize: none; -webkit-appearance: none; appearance: none; font: 400 14px/normal sans-serif; color: #000000; text-align: left; }
.rrm-control:disabled { opacity: 1; }
.rrm-image { object-fit: contain; }
img.rrm-image::before { content: ""; position: absolute; left: 0; top: 0; width: 100%; height: 100%; box-sizing: border-box; border: 1px solid rgba(127, 127, 127, 0.45); border-radius: inherit; background-color: #ededed; background-image: linear-gradient(to top right, transparent calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% + 0.5px), transparent calc(50% + 0.5px)), linear-gradient(to bottom right, transparent calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% + 0.5px), transparent calc(50% + 0.5px)); }
.rrm-image-empty { background-color: rgba(127, 127, 127, 0.14); background-image: linear-gradient(to top right, transparent calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% + 0.5px), transparent calc(50% + 0.5px)), linear-gradient(to bottom right, transparent calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% - 0.5px), rgba(127, 127, 127, 0.45) calc(50% + 0.5px), transparent calc(50% + 0.5px)); outline: 1px solid rgba(127, 127, 127, 0.45); outline-offset: -1px; }
.rrm-placeholder { display: flex; align-items: center; justify-content: center; overflow: hidden; background-color: rgba(127, 127, 127, 0.16); background-image: repeating-linear-gradient(45deg, transparent 0, transparent 8px, rgba(127, 127, 127, 0.16) 8px, rgba(127, 127, 127, 0.16) 16px); outline: 1px dashed rgba(127, 127, 127, 0.7); outline-offset: -1px; font: 600 11px/1.2 sans-serif; letter-spacing: 0.06em; text-transform: uppercase; color: #5f6368; }
.rrm-web-frame { position: absolute; left: 0; top: 0; width: 100%; height: 100%; box-sizing: border-box; margin: 0; padding: 0; border: 0; background: #ffffff; display: none; }
.rrm-web.rrm-web-shown { outline: none; background: #ffffff; }
.rrm-web.rrm-web-shown > .rrm-web-frame { display: block; }
.rrm-keyboard { position: absolute; left: 0; bottom: 0; width: 100%; z-index: 1; box-sizing: border-box; margin: 0; padding: 0; border: 0; background-size: 100% 100%; background-repeat: no-repeat; pointer-events: none; }
.rrm-widget { position: absolute; left: 0; top: 0; width: 100%; height: 100%; box-sizing: border-box; margin: 0; padding: 0; border-radius: inherit; }
.rrm-widget:not(:only-child) { opacity: 0; }
.rrm-checkbox, .rrm-radio { accent-color: #3b82f6; }
.rrm-switch { -webkit-appearance: none; appearance: none; border-radius: 999px; background: #c4c7c5; }
.rrm-switch::before { content: ""; position: absolute; top: 12%; left: 6%; height: 76%; aspect-ratio: 1; border-radius: 50%; background: #ffffff; box-shadow: 0 1px 2px rgba(0, 0, 0, 0.3); }
.rrm-switch:checked { background: #3b82f6; }
.rrm-switch:checked::before { left: auto; right: 6%; }
.rrm-switch:disabled:only-child { opacity: 0.38; }
.rrm-slider { accent-color: #3b82f6; }
.rrm-progress { accent-color: #3b82f6; }
.rrm-progress-circular { -webkit-appearance: none; appearance: none; border: 3px solid rgba(127, 127, 127, 0.3); border-top-color: #3b82f6; border-radius: 50%; background: transparent; }
.rrm-progress-circular::-webkit-progress-bar { background: transparent; }
.rrm-progress-circular::-webkit-progress-value { background: transparent; }
.rrm-progress-circular::-moz-progress-bar { background: transparent; }
.rrm-holder:has(> .rrm-progress-circular:indeterminate:not(:only-child)) { animation: rrm-turn 1.5s linear infinite; }
@keyframes rrm-turn { to { rotate: 360deg; } }
`.trim();

/**
 * The style sheet for a recording whose meta event names the device's fonts.
 * The default font family is `sans-serif`; with a font named for it, everything
 * that shows text starts from that font.
 */
export function styleSheetFor(fonts: FontTable): string {
  if (!fonts["sans-serif"]) return styleSheet;
  return `${styleSheet}body.rrm-root, .rrm-text, .rrm-control { font-family: ${familyCss("sans-serif", fonts)}; }\n`;
}
