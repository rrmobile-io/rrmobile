import { createFileRoute, notFound } from '@tanstack/react-router'

import { PlatformPage } from '../components/PlatformPage.tsx'
import { platformBySlug, site } from '../site.config.ts'

export const Route = createFileRoute('/$platform')({
  loader: ({ params }) => {
    const platform = platformBySlug(params.platform)
    if (!platform) throw notFound()
    return { slug: platform.slug }
  },
  head: ({ loaderData }) => {
    const platform = loaderData ? platformBySlug(loaderData.slug) : undefined
    return platform
      ? {
          meta: [
            { title: `${platform.name} · ${site.name}` },
            { name: 'description', content: `${site.name} for ${platform.name}: ${platform.summary} ${platform.statusLabel}.` },
          ],
        }
      : {}
  },
  component: Page,
})

function Page() {
  const { slug } = Route.useLoaderData()
  return <PlatformPage slug={slug} />
}
