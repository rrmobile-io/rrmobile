import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { defineConfig, type HeadConfig } from 'vitepress'
import llmstxt from 'vitepress-plugin-llms'
import { scanPages, hiddenPages, buildSidebar, unlinkHiddenPages } from './pages.mjs'

// specs/ is both the source of truth and the site source.
const srcDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')

// `vitepress build` publishes; `vitepress dev` is the local preview.
// Drafts (status: draft) appear only in the preview.
const isBuild = process.argv.includes('build')

const pages = scanPages(srcDir)
const hidden = hiddenPages(pages, isBuild)

// The website publishes the spec site under /docs/ (apps/website/scripts/build-pages.mjs).
// DOCS_BASE sets that base, and DOCS_HOME_URL adds a link back to the website's home page.
const base = process.env.DOCS_BASE ?? '/'
const homeUrl = process.env.DOCS_HOME_URL
const siteUrl = 'https://www.rrmobile.io'
const addressOf = (relativePath: string) => `${siteUrl}${base}${relativePath.replace(/(^|\/)index\.md$/, '$1').replace(/\.md$/, '')}`

// Published within the website, the docs count visits as the website does: its /analytics.js asks
// the visitor, and loads Google Analytics only when they accept.
const measurementId = process.env.VITE_GA_MEASUREMENT_ID ?? ''
const countsVisits = homeUrl !== undefined && /^G-[A-Z0-9]+$/.test(measurementId)

export default defineConfig({
  base,
  title: 'rrmobile',
  description: 'Session replay for mobile apps that records UI structure, not pixels.',
  // The website's favicon: specs/public/favicon.svg is a copy of apps/website/public/favicon.svg.
  // VitePress does not add the base to links in head.
  head: [
    ['link', { rel: 'icon', href: `${base}favicon.svg`, type: 'image/svg+xml' }],
    ...(countsVisits ? [['script', { defer: '', src: '/analytics.js', 'data-measurement-id': measurementId }] satisfies HeadConfig] : []),
  ],
  // Published within the website, a link to a page shows the website's picture beside the page's own
  // title. The picture is apps/website/public/social-card.png, as `site.card` in its site.config.ts.
  // A page answers with and without `.html`: the canonical address is the one without, and the
  // website's sitemap lists it (apps/website/scripts/add-sitemap.mjs).
  transformHead: ({ pageData, title, description }) =>
    homeUrl === undefined || pageData.isNotFound
      ? []
      : [
          ['link', { rel: 'canonical', href: addressOf(pageData.relativePath) }],
          ['meta', { property: 'og:site_name', content: 'rrmobile' }],
          ['meta', { property: 'og:type', content: 'website' }],
          ['meta', { property: 'og:title', content: title }],
          ['meta', { property: 'og:description', content: description }],
          ['meta', { property: 'og:url', content: addressOf(pageData.relativePath) }],
          ['meta', { property: 'og:image', content: `${siteUrl}/social-card.png` }],
          ['meta', { property: 'og:image:width', content: '1200' }],
          ['meta', { property: 'og:image:height', content: '630' }],
          ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
        ],
  srcExclude: hidden,
  // A link to a page left out shows as its text, so every link that remains must lead to a page.
  markdown: { config: (md) => md.use(unlinkHiddenPages(hidden)) },
  themeConfig: {
    nav: homeUrl ? [{ text: 'rrmobile.io', link: homeUrl, target: '_self' }] : [],
    sidebar: buildSidebar(pages, isBuild),
    outline: [2, 3],
    search: { provider: 'local' },
    socialLinks: [{ icon: 'github', link: 'https://github.com/rrmobile-io/rrmobile' }],
  },
  vite: {
    define: { __COUNTS_VISITS__: JSON.stringify(countsVisits) },
    // Writes llms.txt, llms-full.txt and a Markdown copy of each page. The website gives their links
    // full addresses and puts llms.txt at its top too (apps/website/scripts/add-llms.mjs).
    plugins: [
      llmstxt({
        ignoreFiles: hidden,
        domain: homeUrl === undefined ? undefined : siteUrl,
        description:
          'Open-source session replay for Android, iOS, Flutter, React Native and Kotlin Multiplatform apps. Records the UI as structure, never as screenshots, and replays it in rrweb.',
        details: `The source is at https://github.com/rrmobile-io/rrmobile, under the MIT license.${homeUrl === undefined ? '' : ` All of these pages in one file: ${siteUrl}${base}llms-full.txt`}`,
      }),
    ],
  },
})
