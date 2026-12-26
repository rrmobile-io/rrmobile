import { site } from "../site.config.ts";
import type { Platform } from "../site.config.ts";

/** What a platform's page says of itself: to a search engine, and beside a link to it on another site. */
export function platformMeta(platform: Platform, title: string, path: string) {
  const description = `${site.name} for ${platform.name}: ${platform.summary} ${platform.statusLabel}.`;
  return [
    { title: `${title} · ${site.name}` },
    { name: "description", content: description },
    { property: "og:title", content: `${title} · ${site.name}` },
    { property: "og:description", content: description },
    { property: "og:url", content: `${site.url}${path}` },
  ];
}
