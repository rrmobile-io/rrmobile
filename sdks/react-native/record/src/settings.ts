// Options from data (specs/api/options.md, "Options from data"): settings that an app loaded from
// somewhere, read over the app's own options. It imports nothing but types, so that its tests run in
// Node without React Native.

import type {
  IdentifierMatcher,
  InputKind,
  RecordOptionsWithoutEmit,
  Sampling,
  TouchInteraction,
} from "./types";

type Values = { [name: string]: unknown };
type Report = (message: string) => void;

/** What only the app sets, on any platform: code, and what says which app it is. */
const APP_ONLY = [
  "emit",
  "plugins",
  "errorHandler",
  "maskInputFn",
  "maskTextFn",
  "transformImageUrlFn",
  "emitExecutor",
  "emitQueue",
  "appVersion",
  "appBuild",
  "webScripts",
];
const INPUT_KINDS: readonly InputKind[] = [
  "text",
  "textarea",
  "email",
  "number",
  "tel",
  "url",
  "search",
  "select",
];
const INTERACTIONS: readonly TouchInteraction[] = [
  "TouchStart",
  "TouchEnd",
  "TouchCancel",
  "Focus",
  "Blur",
];

function isMap(value: unknown): value is Values {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function whole(value: unknown): number | undefined {
  return Number.isSafeInteger(value) ? (value as number) : undefined;
}

/**
 * Reads one map of settings. A value of the wrong kind is reported and read as missing. A report names
 * the option and never says what its value was.
 */
export class SettingsReader {
  private readonly settings: Values;
  /** What stands before the name of an option in a report, such as `sampling.`. */
  private readonly prefix: string;
  private readonly report: Report;
  private readonly asked = new Set<string>();

  constructor(settings: Values, prefix: string, report: Report) {
    this.settings = settings;
    this.prefix = prefix;
    this.report = report;
  }

  /** What `take` makes of the value under `name`, which is reported when that is `undefined`. */
  read<T>(
    name: string,
    expected: string,
    take: (value: unknown) => T | undefined,
  ): T | undefined {
    this.asked.add(name);
    // A name such as `constructor` is on every object, and is no setting there.
    const own = Object.prototype.hasOwnProperty.call(this.settings, name);
    const value = own ? this.settings[name] : undefined;
    if (value === undefined || value === null) return undefined;
    const taken = take(value);
    if (taken === undefined)
      this.tell(name, `is not ${expected}, and is not used`);
    return taken;
  }

  boolean(name: string): boolean | undefined {
    return this.read(name, "true or false", (value) =>
      typeof value === "boolean" ? value : undefined,
    );
  }

  number(name: string): number | undefined {
    return this.read(name, "a whole number", whole);
  }

  /** One of a few words. */
  word<T extends string>(name: string, words: readonly T[]): T | undefined {
    return this.read(name, `one of ${words.join(", ")}`, (value) =>
      words.find((word) => word === value),
    );
  }

  /** The settings under `name`, for a reader of their own. */
  inner(name: string): SettingsReader | undefined {
    return this.read(name, "a map", (value) =>
      isMap(value)
        ? new SettingsReader(value, `${this.prefix}${name}.`, this.report)
        : undefined,
    );
  }

  /** Every value under one of `names` that is true or false. The others are reported. */
  switches<T extends string>(names: readonly T[]): Partial<Record<T, boolean>> {
    const out: Partial<Record<T, boolean>> = {};
    for (const name of names) {
      const on = this.boolean(name);
      if (on !== undefined) out[name] = on;
    }
    this.reportOthers();
    return out;
  }

  /** Every value that metadata can hold. The others are reported. */
  metadata(): Record<string, string | number | boolean> {
    const found: [string, string | number | boolean][] = [];
    for (const name of Object.keys(this.settings)) {
      const value = this.read(name, "a text, a number, true or false", (it) =>
        typeof it === "string" ||
        typeof it === "boolean" ||
        (typeof it === "number" && Number.isFinite(it))
          ? it
          : undefined,
      );
      if (value !== undefined) found.push([name, value]);
    }
    return Object.fromEntries(found);
  }

  texts(name: string): string[] | undefined {
    return this.list(name, "a list of texts", (value) =>
      typeof value === "string" ? value : undefined,
    );
  }

  /** Each entry is the text of a pattern, or a map with `pattern` and `flags`. */
  patterns(name: string): RegExp[] | undefined {
    return this.list(name, "a list of patterns", (value, at) =>
      typeof value === "string"
        ? this.regExp(value, "", at)
        : this.pattern(value, at),
    );
  }

  /** Each entry is an identifier, or a map with `pattern` and `flags`. */
  matchers(name: string): IdentifierMatcher[] | undefined {
    return this.list<IdentifierMatcher>(
      name,
      "a list of identifiers and patterns",
      (value, at) =>
        typeof value === "string" ? value : this.pattern(value, at),
    );
  }

  /** Reports every name that was not asked for: one of `appOnly`, or one that is not known. */
  reportOthers(appOnly: readonly string[] = []): void {
    for (const [name, value] of Object.entries(this.settings)) {
      if (value === undefined || value === null || this.asked.has(name))
        continue;
      const why = appOnly.includes(name)
        ? "can only be set by the app"
        : "is not known";
      this.tell(name, `${why}, and is not used`);
    }
  }

  /**
   * A list of which every entry is of the right kind. One with a wrong entry is not used at all: with
   * the rest of it alone, it could hide less than either the settings or the app asked for.
   */
  private list<T>(
    name: string,
    expected: string,
    take: (value: unknown, at: string) => T | undefined,
  ): T[] | undefined {
    return this.read(name, expected, (value) => {
      if (!Array.isArray(value)) return undefined;
      const taken = value
        .map((entry, index) => take(entry, `${name}[${index}]`))
        .filter((entry) => entry !== undefined);
      return taken.length === value.length ? taken : undefined;
    });
  }

  private pattern(value: unknown, at: string): RegExp | undefined {
    if (!isMap(value) || typeof value.pattern !== "string") return undefined;
    const flags = value.flags ?? "";
    return typeof flags === "string"
      ? this.regExp(value.pattern, flags, at)
      : undefined;
  }

  /** A pattern that cannot be read cannot say what is safe to record: one that matches everything takes its place. */
  private regExp(pattern: string, flags: string, at: string): RegExp {
    const known = ["i", "m", "s"].filter((flag) => flags.includes(flag));
    try {
      return new RegExp(pattern, known.join(""));
    } catch {
      this.tell(
        at,
        "is not a pattern that can be read here, and matches everything",
      );
      return /[\s\S]*/;
    }
  }

  /** Reports the option `name`. `problem` says what is wrong with its value, and never what the value is. */
  private tell(name: string, problem: string): void {
    this.report(`The setting ${this.prefix}${name} ${problem}.`);
  }
}

/**
 * `base` as `change` makes it with `settings`, which are an object or the text of a JSON object. It
 * never throws: what goes wrong is told to `report`.
 */
export function applySettings<T>(
  settings: unknown,
  base: T,
  report: Report,
  change: (settings: SettingsReader) => T,
): T {
  try {
    const map: unknown =
      typeof settings === "string" ? JSON.parse(settings) : settings;
    if (isMap(map)) return change(new SettingsReader(map, "", report));
  } catch {
    // Reported below.
  }
  report("The settings cannot be read as a JSON object, and are not used.");
  return base;
}

/** The options of `base` with those of `changes` that are set. */
export function changed<T extends object>(base: T, changes: Partial<T>): T {
  const set = Object.entries(changes).filter(
    ([, value]) => value !== undefined,
  );
  return { ...base, ...Object.fromEntries(set) };
}

/** The record options that settings hold, over the app's own. A new option that is data gets its line here. */
export function recordSettings<T extends RecordOptionsWithoutEmit>(
  settings: SettingsReader,
  base: T,
): T {
  const kinds = settings.inner("maskInputOptions");
  const sampling = settings.inner("sampling");
  const changes: RecordOptionsWithoutEmit = {
    checkoutEveryNth: settings.number("checkoutEveryNth"),
    checkoutEveryNms: settings.number("checkoutEveryNms"),
    maskAllInputs: settings.boolean("maskAllInputs"),
    maskInputOptions: kinds && {
      ...base.maskInputOptions,
      ...kinds.switches(INPUT_KINDS),
    },
    maskTextKeywords: settings.texts("maskTextKeywords"),
    maskTextPatterns: settings.patterns("maskTextPatterns"),
    blockSelector: settings.matchers("blockSelector"),
    ignoreSelector: settings.matchers("ignoreSelector"),
    maskTextSelector: settings.matchers("maskTextSelector"),
    includePii: settings.boolean("includePii"),
    inlineIconSize: settings.number("inlineIconSize"),
    maxInlineIconLength: settings.number("maxInlineIconLength"),
    maxDrawingLength: settings.number("maxDrawingLength"),
    imageUrlParamsToRemove: settings.texts("imageUrlParamsToRemove"),
    sampling: sampling && samplingSettings(sampling, base.sampling ?? {}),
  };
  settings.reportOthers(APP_ONLY);
  return changed<RecordOptionsWithoutEmit>(base, changes) as T;
}

function samplingSettings(settings: SettingsReader, base: Sampling): Sampling {
  const touches = settings.read(
    "touchInteraction",
    "true, false or a map",
    (value) => (typeof value === "boolean" || isMap(value) ? value : undefined),
  );
  const changes: Sampling = {
    touchMove: settings.read("touchMove", "false or a whole number", (value) =>
      value === false ? value : whole(value),
    ),
    touchMoveCallback: settings.number("touchMoveCallback"),
    // A map turns single interactions off, so the others are recorded.
    touchInteraction: isMap(touches)
      ? {
          ...(isMap(base.touchInteraction) ? base.touchInteraction : {}),
          ...settings.inner("touchInteraction")?.switches(INTERACTIONS),
        }
      : touches,
    scroll: settings.number("scroll"),
    input: settings.word("input", ["all", "last"]),
    mutation: settings.number("mutation"),
  };
  settings.reportOthers();
  return changed(base, changes);
}
