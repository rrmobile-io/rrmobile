// Reads the settings a build is given in its environment: what is not what it should be counts as not set.

/** A key from the build's environment, or null when it is not set. */
export function key(value: unknown): string | null {
  return typeof value === "string" && value !== "" ? value : null;
}

/**
 * The address of an example app's web build, or null when it is not set or is not one: `https`, or
 * `http` on this machine, for a build served while the site is developed. It ends with a `/`.
 */
export function webAddress(value: unknown): string | null {
  if (typeof value !== "string" || value === "") return null;
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    return null;
  }
  const local =
    url.protocol === "http:" &&
    (url.hostname === "localhost" || url.hostname === "127.0.0.1");
  if (url.protocol !== "https:" && !local) return null;
  if (
    url.username !== "" ||
    url.password !== "" ||
    url.search !== "" ||
    url.hash !== ""
  )
    return null;
  return url.href.endsWith("/") ? url.href : `${url.href}/`;
}

/** A Google Analytics 4 measurement ID, or null when the value is not one. */
export function measurementId(value: unknown): string | null {
  return typeof value === "string" && /^G-[A-Z0-9]+$/.test(value)
    ? value
    : null;
}

/** Where a demo's phone runs: in a small window of its own, or in a frame of the page. */
export type AppetizeMode = "window" | "embed";

/**
 * The mode a build was told: `embed` when the value says so, and `window` for anything else,
 * so a build that was told nothing works on every Appetize plan.
 */
export function appetizeMode(value: unknown): AppetizeMode {
  return value === "embed" ? "embed" : "window";
}
