// What an element of the replay is made of, before it has an ID.

import type { Attributes } from "../types.ts";

/** A node inside a wireframe's element that no wireframe stands for. */
export type InnerSpec =
  | { kind: "text"; text: string }
  | {
      kind: "element";
      tagName: string;
      attributes: Attributes;
      children: InnerSpec[];
      svg?: true;
    };

export interface Rendered {
  tagName: string;
  attributes: Attributes;
  /** Nodes the element holds before its child wireframes. */
  inner: InnerSpec[];
  /** True when `inner[0]` is the form control that input, focus and blur events go to. */
  hasControl: boolean;
}
