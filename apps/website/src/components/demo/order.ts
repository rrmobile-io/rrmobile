import { platforms } from "../../site.config.ts";
import type { PlatformSlug } from "../../site.config.ts";

/** A platform's place among the tabs. */
export const order = (slug: PlatformSlug) =>
  platforms.findIndex((platform) => platform.slug === slug);
