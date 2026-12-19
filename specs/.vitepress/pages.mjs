// Scans the spec pages and derives the sidebar and the list of hidden pages
// from each page's frontmatter. Plain JavaScript with no dependencies, so it
// can be run and tested with `node` alone.

import fs from 'node:fs'
import path from 'node:path'

// Sidebar groups, in display order: [directory relative to specs/, label].
const GROUPS = [
  ['', 'Overview'],
  ['guide', 'Getting started'],
  ['guide/android', 'Android'],
  ['guide/ios', 'iOS'],
  ['features', 'Features'],
  ['architecture', 'Architecture'],
  ['architecture/decisions', 'Decisions'],
  ['format', 'Wireframe format'],
  ['api', 'SDK API'],
  ['platforms', 'Platforms'],
  ['conformance', 'Conformance'],
]

// Directories whose pages are internal: in the repo and the local preview, never published,
// whatever their status (decision 0022). A page elsewhere is internal with `internal: true`
// in its frontmatter (decision 0027).
const INTERNAL = ['architecture/decisions']

/** Reads top-level `key: value` pairs from a page's frontmatter. */
export function readFrontmatter(file) {
  const text = fs.readFileSync(file, 'utf8')
  const block = text.match(/^---\r?\n([\s\S]*?)\r?\n---/)
  const data = {}
  if (!block) return data
  for (const line of block[1].split(/\r?\n/)) {
    const pair = line.match(/^([A-Za-z_]+):\s*(.*?)\s*$/)
    if (pair) data[pair[1]] = pair[2].replace(/^(["'])(.*)\1$/, '$2')
  }
  return data
}

/** Lists every Markdown page under srcDir with the fields the site needs. */
export function scanPages(srcDir) {
  const pages = []
  const walk = (dir) => {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      if (entry.name.startsWith('.') || entry.name === 'node_modules') continue
      const full = path.join(dir, entry.name)
      if (entry.isDirectory()) {
        walk(full)
      } else if (entry.name.endsWith('.md')) {
        const rel = path.relative(srcDir, full).split(path.sep).join('/')
        const fm = readFrontmatter(full)
        const isIndex = entry.name === 'index.md'
        // A page with no status counts as a draft, so nothing is published by accident.
        const status = (fm.status || 'draft').split(/\s/)[0]
        const dir = path.posix.dirname(rel) === '.' ? '' : path.posix.dirname(rel)
        pages.push({
          rel,
          dir,
          title: fm.title || rel,
          // A shorter name for the sidebar, where the group already says what the page is about.
          sidebarTitle: fm.sidebarTitle || fm.title || rel,
          status,
          order: isIndex ? 0 : Number(fm.order) || 100,
          isTemplate: entry.name.startsWith('_'),
          isDraft: status === 'draft',
          isInternal:
            fm.internal === 'true' || INTERNAL.some((internal) => dir === internal || dir.startsWith(internal + '/')),
        })
      }
    }
  }
  walk(srcDir)
  return pages.sort((a, b) => a.order - b.order || a.rel.localeCompare(b.rel))
}

/** Pages left out of the site: templates always, drafts and internal pages only in a build. */
export function hiddenPages(pages, isBuild) {
  return pages.filter((p) => p.isTemplate || (isBuild && (p.isDraft || p.isInternal))).map((p) => p.rel)
}

function linkFor(rel) {
  return '/' + rel.replace(/(^|\/)index\.md$/, '$1').replace(/\.md$/, '')
}

/** Builds the sidebar from the pages that are visible in this mode. */
export function buildSidebar(pages, isBuild) {
  const hidden = new Set(hiddenPages(pages, isBuild))
  const visible = pages.filter((p) => !hidden.has(p.rel))
  const known = GROUPS.map(([dir]) => dir)
  const extra = [...new Set(visible.map((p) => p.dir))]
    .filter((dir) => !known.includes(dir))
    .sort()
    .map((dir) => [dir, dir])
  return [...GROUPS, ...extra]
    .map(([dir, text]) => ({
      text: INTERNAL.includes(dir) ? `${text} (internal)` : text,
      items: visible
        .filter((p) => p.dir === dir)
        .map((p) => ({
          // A group of internal pages says so once; an internal page in another group says so itself.
          text:
            p.sidebarTitle +
            (p.isDraft ? ' (draft)' : '') +
            (p.isInternal && !INTERNAL.includes(dir) ? ' (internal)' : ''),
          link: linkFor(p.rel),
        })),
    }))
    .filter((group) => group.items.length > 0)
}

function linkKey(url) {
  return url
    .replace(/[#?].*$/, '')
    .replace(/^(\.{0,2}\/)+/, '')
    .replace(/\.(md|html)$/, '')
    .replace(/(^|\/)index$/, '')
    .replace(/\/$/, '')
}

/**
 * Returns a matcher for VitePress's `ignoreDeadLinks`. A published page may
 * link to a draft that the build leaves out; those links are expected, so
 * they are ignored. Every other dead link still fails the build.
 */
export function ignoreLinksTo(hidden) {
  const keys = hidden.map(linkKey).filter(Boolean)
  return (url) => {
    const key = linkKey(url)
    if (!key) return false
    return keys.some((h) => key === h || key.endsWith('/' + h) || h.endsWith('/' + key))
  }
}
