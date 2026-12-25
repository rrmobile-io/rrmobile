// One wireframe -> one HTML element, as specs/format/rrweb-mapping.md says.
// Nothing here knows about IDs or events: `render` says which element a
// wireframe becomes and which nodes it holds beside its child wireframes.

import { inputControl, widget } from "./controls.ts";
import { css, isNumber } from "../style/css.ts";
import { drawingSvg } from "./drawing.ts";
import type { FontTable } from "../style/fonts.ts";
import type { InnerSpec, Rendered } from "./rendered.ts";
import {
  boxDeclarations,
  contentSizeDeclarations,
  surfaceDeclarations,
} from "../style/style.ts";
import { textInner } from "./text.ts";
import { isOneLine } from "./text-lines.ts";
import { textDeclarations } from "../style/text-style.ts";
import type { Attributes, Wireframe } from "../types.ts";

export const isScrolling = (wireframe: Wireframe): boolean =>
  wireframe.type === "view" &&
  (isNumber(wireframe.scrollX) || isNumber(wireframe.scrollY));

const CONTROLS = new Set(["checkbox", "radio", "switch", "slider", "progress"]);

export const canHaveChildren = (wireframe: Wireframe): boolean =>
  wireframe.type === "root" ||
  wireframe.type === "view" ||
  wireframe.type === "input" ||
  CONTROLS.has(wireframe.type);

/**
 * The element a wireframe becomes.
 *
 * @param parentBorderWidth the border width of the wireframe's parent; 0 for the root
 * @param fonts the font the device drew each font family with; from the meta event
 * @param pageShown for a `web` wireframe: whether a page of it is shown
 */
export function render(
  wireframe: Wireframe,
  parentBorderWidth: number,
  isRoot: boolean,
  fonts: FontTable = {},
  pageShown = false,
): Rendered {
  const scrolls = isScrolling(wireframe);
  const box = [
    ...boxDeclarations(wireframe, parentBorderWidth, isRoot),
    ...surfaceDeclarations(wireframe, scrolls),
  ];
  const attributes: Attributes = {};
  const classes: string[] = isRoot ? ["rrm-root"] : ["rrm"];
  if (typeof wireframe.identifier === "string" && wireframe.identifier) {
    attributes["data-rrm-identifier"] = wireframe.identifier;
  }
  let tagName = "div";
  let inner: InnerSpec[] = [];
  let hasControl = false;

  if (isRoot) {
    tagName = "body";
  } else {
    switch (wireframe.type) {
      case "view": {
        classes.push("rrm-view");
        if (scrolls) {
          // rrweb's names for the scroll position of an element in a snapshot.
          const left = isNumber(wireframe.scrollX) ? wireframe.scrollX : 0;
          const top = isNumber(wireframe.scrollY) ? wireframe.scrollY : 0;
          if (left) attributes.rr_scrollLeft = left;
          if (top) attributes.rr_scrollTop = top;
          // The style sheet sizes an invisible box to the content, so the view scrolls as far as the device's did.
          const size = contentSizeDeclarations(wireframe);
          if (size.length) {
            classes.push("rrm-content-size");
            box.push(...size);
          }
        }
        break;
      }
      case "text": {
        classes.push("rrm-text");
        const built = textInner(wireframe, fonts);
        inner = built.inner;
        // The lines are known: the SDK recorded them, or the box has room for one line only.
        if (built.linesKnown || isOneLine(wireframe)) classes.push("rrm-lines");
        if (wireframe.masked === true) classes.push("rrm-masked");
        // Letters filled with a gradient take the box's background, so a box with a background of its own keeps its first color.
        const style = wireframe.style;
        const fill =
          style?.backgroundColor === undefined &&
          style?.backgroundGradient === undefined
            ? wireframe
            : undefined;
        box.push(...textDeclarations(style, false, fonts, fill));
        break;
      }
      case "input": {
        // An HTML input cannot hold children, and an input wireframe can. The
        // wireframe becomes a box that holds the control and the children.
        classes.push("rrm-input");
        if (wireframe.masked === true) classes.push("rrm-masked");
        inner = [inputControl(wireframe, fonts)];
        hasControl = true;
        break;
      }
      case "checkbox":
      case "radio":
      case "switch":
      case "slider":
      case "progress": {
        // A control can hold what it shows. The wireframe becomes a box that
        // holds the form element, which input events change, and the children.
        classes.push("rrm-holder");
        inner = [widget(wireframe)];
        hasControl = true;
        break;
      }
      case "image": {
        classes.push("rrm-image");
        const src =
          typeof wireframe.src === "string" && isDrawableSrc(wireframe.src)
            ? wireframe.src
            : null;
        if (src) {
          tagName = "img";
          attributes.src = src;
          attributes.alt = "";
          const fit =
            wireframe.fit === "cover" || wireframe.fit === "fill"
              ? wireframe.fit
              : "contain";
          if (fit !== "contain") box.push(`object-fit: ${fit}`);
        } else {
          const svg = drawingSvg(wireframe.vector, wireframe.fit, wireframe.id);
          if (svg) inner = [svg];
          else classes.push("rrm-image-empty");
        }
        break;
      }
      case "web": {
        // A web view whose page is recorded (specs/format/rrweb-mapping.md#web-views).
        // The page goes into the frame, which stays the first inner node so a
        // page can be put back in it. Until a page is shown it is a placeholder.
        classes.push("rrm-placeholder", "rrm-web");
        if (pageShown) classes.push("rrm-web-shown");
        attributes["data-rrm-label"] = "web";
        inner = [
          {
            kind: "element",
            tagName: "iframe",
            attributes: { class: "rrm-web-frame" },
            children: [],
          },
          { kind: "text", text: "web" },
        ];
        break;
      }
      case "placeholder":
      default: {
        // A type the converter does not know is drawn as a placeholder of
        // the same position and size (specs/format/versioning.md).
        classes.push("rrm-placeholder");
        const label =
          wireframe.type === "placeholder" &&
          typeof wireframe.label === "string"
            ? wireframe.label
            : "";
        if (label) {
          attributes["data-rrm-label"] = label;
          inner = [{ kind: "text", text: label }];
        }
        break;
      }
    }
  }

  attributes.class = classes.join(" ");
  attributes.style = css(box);
  return { tagName, attributes, inner, hasControl };
}

/**
 * True for a `src` the replay draws: an http or https address, or a PNG
 * `data:` URL made of Base64 letters only, which is how a small one-color
 * picture is recorded (specs/features/005-small-one-color-pictures.md).
 * Any other `data:` URL, and any other scheme, is not drawn.
 */
function isDrawableSrc(src: string): boolean {
  return (
    /^https?:\/\//i.test(src) ||
    /^data:image\/png;base64,[A-Za-z0-9+/]+={0,2}$/.test(src)
  );
}
