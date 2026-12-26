// Which names the collector answers to. It has no login, so a web page the developer has open must
// not be able to read it. A page of another site is held off by the browser, unless that site points
// its own name at this computer; then the browser sends that name in the Host header, and it is
// refused here. An address made of numbers cannot be pointed anywhere, so it is always fine.

import { isIP } from "node:net";
import { hostname } from "node:os";

/** Whether a request with this Host header is answered. [extra] holds the names the user allows. */
export function hostAllowed(
  header: string | undefined,
  extra: readonly string[] = [],
  own: string = hostname(),
): boolean {
  if (!header) return false;
  let name: string;
  try {
    name = new URL(`http://${header}`).hostname.toLowerCase();
  } catch {
    return false;
  }
  if (isIP(name.replace(/^\[|\]$/g, ""))) return true;
  if (name === "localhost" || name.endsWith(".localhost")) return true;
  const mine = own.toLowerCase();
  return [
    mine,
    `${mine}.local`,
    ...extra.map((item) => item.toLowerCase()),
  ].includes(name);
}

/**
 * Whether a page with this Origin header may send something. A web app in development is served from
 * this computer or by an address, so a page of any other site is refused. An app that is not a web
 * page sends no such header.
 */
export function originAllowed(
  header: string | undefined,
  extra: readonly string[] = [],
  own: string = hostname(),
): boolean {
  if (header === undefined) return true;
  try {
    return hostAllowed(new URL(header).host, extra, own);
  } catch {
    // `null`, which a page without a site of its own sends.
    return false;
  }
}
