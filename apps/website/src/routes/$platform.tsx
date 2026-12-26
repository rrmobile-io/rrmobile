import { createFileRoute, notFound } from "@tanstack/react-router";

import { PlatformPage } from "../components/PlatformPage.tsx";
import { platformMeta } from "../lib/pageMeta.ts";
import { platformBySlug, site } from "../site.config.ts";

export const Route = createFileRoute("/$platform")({
  loader: ({ params }) => {
    const platform = platformBySlug(params.platform);
    if (!platform) throw notFound();
    return { slug: platform.slug };
  },
  head: ({ loaderData }) => {
    const platform = loaderData ? platformBySlug(loaderData.slug) : undefined;
    return platform
      ? {
          meta: platformMeta(platform, platform.name, `/${platform.slug}`),
          links: [{ rel: "canonical", href: `${site.url}/${platform.slug}` }],
        }
      : {};
  },
  component: Page,
});

function Page() {
  const { slug } = Route.useLoaderData();
  return <PlatformPage slug={slug} />;
}
