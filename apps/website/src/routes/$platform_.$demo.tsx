import { createFileRoute, notFound } from '@tanstack/react-router'

import { PlatformPage } from '../components/PlatformPage.tsx'
import { demoAddresses, demoTitle, platformBySlug, site } from '../site.config.ts'

/**
 * The address of one demo: `/flutter/web`, `/react-native/expo-ios`, or `/android/demo` for a
 * platform's first. It is the platform's page, opened at its demo with that app chosen.
 */
export const Route = createFileRoute('/$platform_/$demo')({
  loader: ({ params }) => {
    const platform = platformBySlug(params.platform)
    if (!platform || !demoAddresses(platform.slug).includes(params.demo)) throw notFound()
    return { slug: platform.slug, demo: params.demo }
  },
  head: ({ loaderData }) => {
    const platform = loaderData ? platformBySlug(loaderData.slug) : undefined
    return platform && loaderData
      ? {
          meta: [
            { title: `${demoTitle(platform.slug, loaderData.demo)} · ${site.name}` },
            { name: 'description', content: `${site.name} for ${platform.name}: ${platform.summary} ${platform.statusLabel}.` },
          ],
          // The same page as the platform's own, which is the one to index.
          links: [{ rel: 'canonical', href: `${site.url}/${platform.slug}` }],
        }
      : {}
  },
  component: Page,
})

function Page() {
  const { slug, demo } = Route.useLoaderData()
  return <PlatformPage slug={slug} demo={demo} />
}
