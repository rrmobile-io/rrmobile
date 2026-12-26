// Writes the record options as the JSON the native modules read. It imports nothing but types,
// so that its tests run in Node without React Native.
//
// A value of the wrong type is reported and left out, so the native SDK uses its default
// (specs/api/recorder.md, "Errors", rule 5). Ranges, such as a negative number, are checked by
// the native SDK, which reports them the same way.

import type {
  IdentifierMatcher,
  RecordOptionsWithoutEmit,
  Sampling,
} from "./types";

/** A RegExp as the native SDK compiles it (specs/platforms/react-native.md, "Options in TypeScript", rule 1). */
export type NativePattern = { pattern: string; flags: string };
export type NativeMatcher = { exact: string } | NativePattern;

/** The JSON of the record options. Every key is optional: a missing key is the native default. */
export type NativeRecordOptions = {
  checkoutEveryNth?: number;
  checkoutEveryNms?: number;
  maskAllInputs?: boolean;
  maskInputOptions?: Record<string, boolean>;
  maskTextKeywords?: string[];
  maskTextPatterns?: NativePattern[];
  blockSelector?: NativeMatcher[];
  ignoreSelector?: NativeMatcher[];
  maskTextSelector?: NativeMatcher[];
  includePii?: boolean;
  inlineIconSize?: number;
  maxInlineIconLength?: number;
  maxDrawingLength?: number;
  imageUrlParamsToRemove?: string[];
  sampling?: {
    touchMove?: number | false;
    touchMoveCallback?: number;
    touchInteraction?: boolean | Record<string, boolean>;
    scroll?: number;
    input?: "all" | "last";
    mutation?: number;
  };
  /** One entry per plugin, in order. The native SDK calls plugin `index` back by its number. */
  plugins?: { name: string; options: unknown }[];
};

const INPUT_KINDS = [
  "text",
  "textarea",
  "email",
  "number",
  "tel",
  "url",
  "search",
  "select",
];
const INTERACTIONS = ["TouchStart", "TouchEnd", "TouchCancel", "Focus", "Blur"];

/** The flags of a RegExp that both native engines keep: i, m and s. The others are dropped. */
export function nativePattern(regex: RegExp): NativePattern {
  const flags = [...regex.flags]
    .filter((flag) => flag === "i" || flag === "m" || flag === "s")
    .join("");
  return { pattern: regex.source, flags };
}

function isRegExp(value: unknown): value is RegExp {
  return Object.prototype.toString.call(value) === "[object RegExp]";
}

function isNumber(value: unknown): value is number {
  return typeof value === "number" && Number.isFinite(value);
}

/**
 * Writes `options` as the native modules read them. Each problem is passed to `report` as a
 * message, and the value is left out.
 */
export function nativeRecordOptions(
  options: RecordOptionsWithoutEmit,
  report: (message: string) => void,
): NativeRecordOptions {
  const out: NativeRecordOptions = {};
  const wrong = (name: string, expected: string) =>
    report(`The option ${name} must be ${expected}; its default is used.`);

  const number = (
    name:
      | "checkoutEveryNth"
      | "checkoutEveryNms"
      | "inlineIconSize"
      | "maxInlineIconLength"
      | "maxDrawingLength",
  ) => {
    const value = options[name];
    if (value === undefined) return;
    if (isNumber(value)) out[name] = value;
    else wrong(name, "a number");
  };
  const boolean = (name: "maskAllInputs" | "includePii") => {
    const value = options[name];
    if (value === undefined) return;
    if (typeof value === "boolean") out[name] = value;
    else wrong(name, "a boolean");
  };
  const matchers = (
    name: "blockSelector" | "ignoreSelector" | "maskTextSelector",
  ) => {
    const value = options[name];
    if (value === undefined) return;
    if (!Array.isArray(value))
      return wrong(name, "an array of strings and RegExps");
    const list: NativeMatcher[] = [];
    value.forEach((matcher: IdentifierMatcher) => {
      if (typeof matcher === "string") list.push({ exact: matcher });
      else if (isRegExp(matcher)) list.push(nativePattern(matcher));
      else
        report(
          `An entry of ${name} is neither a string nor a RegExp, and is left out.`,
        );
    });
    out[name] = list;
  };

  number("checkoutEveryNth");
  number("checkoutEveryNms");
  number("inlineIconSize");
  number("maxInlineIconLength");
  number("maxDrawingLength");
  boolean("maskAllInputs");
  boolean("includePii");
  matchers("blockSelector");
  matchers("ignoreSelector");
  matchers("maskTextSelector");

  if (options.maskInputOptions !== undefined) {
    const value = options.maskInputOptions;
    if (value === null || typeof value !== "object" || Array.isArray(value)) {
      wrong("maskInputOptions", "an object from input kind to boolean");
    } else {
      const kinds: Record<string, boolean> = {};
      for (const [kind, on] of Object.entries(value)) {
        if (!INPUT_KINDS.includes(kind))
          report(`maskInputOptions has no input kind ${kind}.`);
        else if (typeof on !== "boolean")
          report(`maskInputOptions.${kind} must be a boolean.`);
        else kinds[kind] = on;
      }
      out.maskInputOptions = kinds;
    }
  }

  if (options.maskTextKeywords !== undefined) {
    const value = options.maskTextKeywords;
    if (
      Array.isArray(value) &&
      value.every((word) => typeof word === "string")
    ) {
      out.maskTextKeywords = [...value];
    } else wrong("maskTextKeywords", "an array of strings");
  }

  if (options.imageUrlParamsToRemove !== undefined) {
    const value = options.imageUrlParamsToRemove;
    if (
      Array.isArray(value) &&
      value.every((name) => typeof name === "string" && name !== "")
    ) {
      out.imageUrlParamsToRemove = [...value];
    } else wrong("imageUrlParamsToRemove", "an array of parameter names");
  }

  if (options.maskTextPatterns !== undefined) {
    const value = options.maskTextPatterns;
    if (Array.isArray(value) && value.every(isRegExp))
      out.maskTextPatterns = value.map(nativePattern);
    else wrong("maskTextPatterns", "an array of RegExps");
  }

  if (options.sampling !== undefined) {
    const sampling = nativeSampling(options.sampling, report);
    if (sampling) out.sampling = sampling;
  }

  if (options.plugins !== undefined) {
    if (!Array.isArray(options.plugins))
      wrong("plugins", "an array of record plugins");
    else {
      out.plugins = options.plugins.map((plugin, index) => {
        const name =
          plugin && typeof plugin.name === "string"
            ? plugin.name
            : `plugin-${index}`;
        if (!plugin || typeof plugin.name !== "string")
          report(`Plugin ${index} has no name.`);
        if (plugin && "eventProcessor" in plugin) {
          report(
            `The plugin ${name} has an eventProcessor, which React Native does not run.`,
          );
        }
        return { name, options: plugin?.options ?? null };
      });
    }
  }

  for (const name of [
    "maskTextFn",
    "maskInputFn",
    "transformImageUrlFn",
  ] as const) {
    if (name in (options as object))
      report(
        `The option ${name} is not part of the React Native SDK, and is ignored.`,
      );
  }
  return out;
}

function nativeSampling(
  sampling: Sampling,
  report: (message: string) => void,
): NativeRecordOptions["sampling"] | undefined {
  if (sampling === null || typeof sampling !== "object") {
    report("The option sampling must be an object; its defaults are used.");
    return undefined;
  }
  const out: NonNullable<NativeRecordOptions["sampling"]> = {};
  const wrong = (key: string, expected: string) =>
    report(`sampling.${key} must be ${expected}; its default is used.`);
  for (const key of ["touchMoveCallback", "scroll", "mutation"] as const) {
    const value = sampling[key];
    if (value === undefined) continue;
    if (isNumber(value)) out[key] = value;
    else wrong(key, "a number");
  }
  if (sampling.touchMove !== undefined) {
    if (sampling.touchMove === false || isNumber(sampling.touchMove))
      out.touchMove = sampling.touchMove;
    else wrong("touchMove", "a number or false");
  }
  if (sampling.input !== undefined) {
    if (sampling.input === "all" || sampling.input === "last")
      out.input = sampling.input;
    else wrong("input", "'all' or 'last'");
  }
  const interaction = sampling.touchInteraction;
  if (interaction !== undefined) {
    if (typeof interaction === "boolean") out.touchInteraction = interaction;
    else if (
      interaction !== null &&
      typeof interaction === "object" &&
      !Array.isArray(interaction)
    ) {
      const map: Record<string, boolean> = {};
      for (const [name, on] of Object.entries(interaction)) {
        if (!INTERACTIONS.includes(name))
          report(`sampling.touchInteraction has no interaction ${name}.`);
        else if (typeof on !== "boolean")
          report(`sampling.touchInteraction.${name} must be a boolean.`);
        else map[name] = on;
      }
      out.touchInteraction = map;
    } else wrong("touchInteraction", "a boolean or an object");
  }
  return out;
}

/** Writes a custom event's payload, or reports why it cannot (specs/platforms/react-native.md, rule 9). */
export function payloadJSON(
  payload: unknown,
  report: (message: string) => void,
): string | undefined {
  try {
    const json = JSON.stringify(payload === undefined ? null : payload);
    if (json === undefined) {
      report("The payload cannot be written as JSON, so no event is added.");
      return undefined;
    }
    return json;
  } catch (error) {
    report(
      `The payload cannot be written as JSON, so no event is added: ${String(error)}`,
    );
    return undefined;
  }
}
