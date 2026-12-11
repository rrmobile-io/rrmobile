import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vitepress'
import llmstxt from 'vitepress-plugin-llms'
import { scanPages, hiddenPages, buildSidebar, ignoreLinksTo } from './pages.mjs'

// specs/ is both the source of truth and the site source.
const srcDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')

// `vitepress build` publishes; `vitepress dev` is the local preview.
// Drafts (status: draft) appear only in the preview.
const isBuild = process.argv.includes('build')

const pages = scanPages(srcDir)
const hidden = hiddenPages(pages, isBuild)

export default defineConfig({
  title: 'rrmobile',
  description: 'Session replay for mobile apps that records UI structure, not pixels.',
  srcExclude: hidden,
  ignoreDeadLinks: [ignoreLinksTo(hidden)],
  themeConfig: {
    sidebar: buildSidebar(pages, isBuild),
    outline: [2, 3],
    search: { provider: 'local' },
  },
  vite: {
    // Writes llms.txt, llms-full.txt and a Markdown copy of each page.
    plugins: [llmstxt({ ignoreFiles: hidden })],
  },
})
