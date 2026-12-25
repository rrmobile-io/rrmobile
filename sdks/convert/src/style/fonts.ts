// The fonts of a recording: which one the device drew each font family with.

const GENERIC_FONTS = new Set(["sans-serif", "serif", "monospace", "cursive"]);

/** Which font the device drew each font family with: `fonts` of the meta event. */
export type FontTable = Readonly<Record<string, string>>;

export const NO_FONTS: FontTable = {};

function fontName(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const name = value.replace(/["'\\;{}<>\n\r]/g, "").trim();
  return name && name.length <= 100 ? name : null;
}

/** The `fonts` of a meta event, with everything left out that is not a font family and a usable name. */
export function fontTable(value: unknown): FontTable {
  const table: Record<string, string> = {};
  if (!value || typeof value !== "object") return table;
  for (const [family, font] of Object.entries(
    value as Record<string, unknown>,
  )) {
    const name = fontName(font);
    if (GENERIC_FONTS.has(family) && name && !GENERIC_FONTS.has(name))
      table[family] = name;
  }
  return table;
}

/** A font family as CSS: the font the device drew it with, when the recording names it, then the family. */
export function familyCss(family: string, fonts: FontTable): string {
  const font = fonts[family];
  return font ? `"${font}", ${family}` : family;
}

export function fontFamily(value: unknown, fonts: FontTable): string | null {
  const name = fontName(value);
  if (!name) return null;
  if (GENERIC_FONTS.has(name)) return familyCss(name, fonts);
  return `"${name}", ${familyCss("sans-serif", fonts)}`;
}
