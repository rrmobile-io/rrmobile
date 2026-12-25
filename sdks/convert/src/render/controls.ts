// The form elements of the controls: an input, and a checkbox, radio button,
// switch, slider or progress indicator.

import { css, isNumber } from "../style/css.ts";
import type { FontTable } from "../style/fonts.ts";
import type { InnerSpec } from "./rendered.ts";
import { textDeclarations } from "../style/text-style.ts";
import type { Attributes, Wireframe } from "../types.ts";

const INPUT_TYPES = new Set([
  "text",
  "email",
  "tel",
  "url",
  "search",
  "password",
]);

export function inputControl(
  wireframe: Wireframe,
  fonts: FontTable,
): InnerSpec {
  const kind =
    typeof wireframe.inputType === "string" ? wireframe.inputType : "text";
  const value =
    wireframe.value === undefined || wireframe.value === null
      ? ""
      : String(wireframe.value);
  const attributes: Attributes = { class: "rrm-control" };
  const declarations = css(textDeclarations(wireframe.style, false, fonts));
  if (declarations) attributes.style = declarations;
  if (wireframe.disabled === true) attributes.disabled = true;

  if (kind === "select") {
    attributes.value = value;
    return {
      kind: "element",
      tagName: "select",
      attributes,
      children: [
        {
          kind: "element",
          tagName: "option",
          attributes: { value, selected: true },
          children: value ? [{ kind: "text", text: value }] : [],
        },
      ],
    };
  }
  if (kind === "textarea") {
    attributes.value = value;
    return { kind: "element", tagName: "textarea", attributes, children: [] };
  }
  // A number input shows nothing for a value that is not a number, and a
  // masked value is not one. It is drawn as a text input.
  attributes.type = INPUT_TYPES.has(kind) ? kind : "text";
  attributes.value = value;
  return { kind: "element", tagName: "input", attributes, children: [] };
}

/**
 * The form element of a checkbox, radio button, switch, slider or progress
 * indicator. The style sheet hides it when the control holds children, which
 * show what the device showed.
 */
export function widget(wireframe: Wireframe): InnerSpec {
  const classes = ["rrm-widget", `rrm-${wireframe.type}`];
  const attributes: Attributes = {};
  let tagName = "input";
  switch (wireframe.type) {
    case "slider": {
      attributes.type = "range";
      attributes.min = isNumber(wireframe.min) ? wireframe.min : 0;
      attributes.max = isNumber(wireframe.max) ? wireframe.max : 1;
      attributes.step = "any";
      const value = Number(wireframe.value);
      attributes.value = Number.isFinite(value) ? value : 0;
      break;
    }
    case "progress": {
      tagName = "progress";
      if (wireframe.shape === "circular") classes.push("rrm-progress-circular");
      attributes.max = 1;
      if (isNumber(wireframe.value))
        attributes.value = Math.min(1, Math.max(0, wireframe.value));
      break;
    }
    default: {
      attributes.type = wireframe.type === "radio" ? "radio" : "checkbox";
      if (wireframe.checked === true) attributes.checked = true;
    }
  }
  if (wireframe.disabled === true && tagName === "input")
    attributes.disabled = true;
  attributes.class = classes.join(" ");
  return { kind: "element", tagName, attributes, children: [] };
}
