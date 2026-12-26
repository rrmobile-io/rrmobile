// Wakes the deployed collector, which stops when no one has used it for a while, so the
// visitor's demo does not wait for it to start. Sent once a page load, when the visitor scrolls
// to the demo (see Demo.tsx): only visitors who reach the demo reach the collector.

import { collectorUrl } from "../site.config.ts";

let sent = false;

export function wakeCollector(): void {
  if (sent) return;
  sent = true;
  // The answer is never read, so the request needs no CORS permission and carries no cookies.
  void fetch(`${collectorUrl}/demo/wake`, {
    mode: "no-cors",
    credentials: "omit",
    cache: "no-store",
  }).catch(() => undefined);
}
