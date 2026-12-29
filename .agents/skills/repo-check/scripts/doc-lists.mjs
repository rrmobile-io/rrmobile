// Lists in the documents that fall behind when only the code changes. check.mjs runs this.
//
// Two kinds are checked. A README that lists the source files of an SDK lists every one of them, and
// none that is gone. And the tables of features say what a feature is, not how far it is built: a
// feature's own page says that, so that there is one place to change when more of it is built.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')

/**
 * The lists of files. `heading` is the section a list is in, `base` the folder its names are in, and
 * `covers` the folders of which every file has to be in it. A list is a tree in a `text` block, or a
 * table with the names in its first column. A README that gets such a list gets a line here.
 */
export const FILE_LISTS = [
  { readme: 'sdks/ios/README.md', heading: '## Layout', base: 'sdks/ios', covers: ['sdks/ios/Sources', 'sdks/ios/Tests', 'sdks/ios/api', 'sdks/ios/scripts'] },
  { readme: 'sdks/flutter/README.md', heading: '## How the recorder is laid out', base: 'sdks/flutter/rrmobile_record/lib/src', covers: ['sdks/flutter/rrmobile_record/lib/src'] },
  { readme: 'sdks/flutter/README.md', heading: '## How the uploader is laid out', base: 'sdks/flutter/rrmobile_upload', covers: ['sdks/flutter/rrmobile_upload/lib', 'sdks/flutter/rrmobile_upload/test'] },
]

export const FEATURE_TABLES = ['specs/features/index.md', 'specs/feature-specs/index.md']

/** The section of a page that starts with `heading`, up to the next one of its level. Null when it is not there. */
export function sectionOf(text, heading) {
  const lines = text.split('\n')
  const start = lines.indexOf(heading)
  if (start < 0) return null
  const rest = lines.slice(start + 1)
  const end = rest.findIndex((line) => line.startsWith('## '))
  return (end < 0 ? rest : rest.slice(0, end)).join('\n')
}

/** The names in a section's tree or table, as paths from the folder the list is of. */
export function listedNames(section) {
  const tree = section.match(/^```text\n([\s\S]*?)^```/m)
  if (tree) {
    const names = []
    const open = []
    for (const line of tree[1].split('\n')) {
      // Two spaces for each folder a name is in, and two at least before what is said about it.
      const m = line.match(/^((?: {2})*)(\S+)(?: {2,}|$)/)
      if (!m) continue
      open.length = m[1].length / 2
      open.push(m[2].replace(/\/$/, ''))
      names.push(open.join('/'))
    }
    return names
  }
  // The first two lines of a table are its headings, which can name the folder, and the line under them.
  return section
    .split('\n')
    .filter((line) => line.startsWith('|'))
    .slice(2)
    .flatMap((line) => [...line.split('|')[1].matchAll(/`([^`]+)`/g)].map((m) => m[1].replace(/\/$/, '')))
}

/** What is wrong with one list, given every file of the repo. A folder that is listed alone stands for all in it. */
export function fileListProblems({ readme, heading, base, covers }, section, files) {
  if (section === null) return [{ file: readme, message: `The section "${heading}" is gone. It lists source files: bring it back, or take its line out of FILE_LISTS in doc-lists.mjs.` }]
  const listed = new Set(listedNames(section).map((name) => path.posix.normalize(`${base}/${name}`)))
  const problems = []
  for (const name of listed)
    if (!files.some((file) => file === name || file.startsWith(`${name}/`)))
      problems.push({ file: readme, message: `"${heading}" lists ${name}, which is not there. Take it out, or give it its new name.` })
  const isOpen = (folder) => [...listed].some((name) => name.startsWith(`${folder}/`))
  for (const file of files) {
    if (!covers.some((folder) => file.startsWith(`${folder}/`)) || listed.has(file)) continue
    let folder = path.posix.dirname(file)
    while (folder !== '.' && !listed.has(folder)) folder = path.posix.dirname(folder)
    if (folder === '.' || isOpen(folder))
      problems.push({ file: readme, message: `"${heading}" does not list ${file}. Add it, and say what it holds.` })
  }
  return problems
}

// "Screens built with UIKit" says what a feature is. "Built on Android" says how far it is.
const PROGRESS = /\b(?:not (?:yet )?(?:built|published|released)|(?:partly|half) built|planned|drafted|so far)\b|(?:^|[.;:,] )built\b/i

/** The rows of a table of features that say how far a feature is built. */
export function featureTableProblems(file, text) {
  return text.split('\n').flatMap((line) => {
    const row = line.match(/^\|\s*\[(\d{3})\]\([^)]*\)\s*\|(.*)\|\s*$/)
    const said = row && row[2].match(PROGRESS)
    if (!said) return []
    return [{ file, message: `The row of feature ${row[1]} says how far it is built ("${said[0].replace(/^[.;:,] /, '')}"). Take that out: it belongs on the feature's own page, and this table says what the feature is.` }]
  })
}

/** Every file git has or would add, that is on disk. */
function repoFiles() {
  const out = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard', '--', 'sdks'], { cwd: root, encoding: 'utf8', maxBuffer: 1 << 26 })
  return [...new Set(out.split('\0'))].filter((file) => file && fs.existsSync(path.join(root, file)))
}

export function docListProblems() {
  const read = (file) => fs.readFileSync(path.join(root, file), 'utf8')
  const files = repoFiles()
  return [
    ...FILE_LISTS.flatMap((list) => fileListProblems(list, sectionOf(read(list.readme), list.heading), files)),
    ...FEATURE_TABLES.flatMap((file) => featureTableProblems(file, read(file))),
  ]
}
