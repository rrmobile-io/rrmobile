#!/usr/bin/env node
// Mechanical checks for the rrmobile repo: structure, naming, frontmatter,
// links and the lists that must stay in sync. No dependencies; runs with
// plain Node 20 or newer.
//
//   node .agents/skills/repo-check/scripts/check.mjs                 human-readable
//   node .agents/skills/repo-check/scripts/check.mjs --json          machine-readable
//   node .agents/skills/repo-check/scripts/check.mjs --commit HEAD   also check what that commit changed
//
// Exit code 1 when there is at least one error, otherwise 0.
// When a new structural rule is added to the repo, add its check here.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { changelogsToCheck, versionProblems } from '../../release-version/scripts/version.mjs'
import { docListProblems } from './doc-lists.mjs'
import { longFileProblems, readFrozen, sourceLengths } from './long-files.mjs'
import { MAP, readMap, readPage, readSources, sharedNumberProblems } from './shared-numbers.mjs'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')

// ---------------------------------------------------------------- rules ----

// Everything that may sit at the repo root.
const ROOT_ALLOWED = new Set([
  '.agents', '.git', '.github', '.githooks', '.gitignore', '.gitattributes',
  'AGENTS.md', 'README.md', 'LICENSE',
  'package.json', 'pnpm-lock.yaml', 'pnpm-workspace.yaml',
  'Package.swift', 'justfile',
  'specs', 'work', 'sdks', 'apps',
])

// Local files that are not part of the repo and are not checked.
const ROOT_IGNORED = new Set(['node_modules', '.idea', '.vscode', '.claude', '.DS_Store', '.swiftpm', '.build'])

const ROOT_FORBIDDEN = {
  'package-lock.json': 'This repo uses pnpm. Delete package-lock.json.',
  'yarn.lock': 'This repo uses pnpm. Delete yarn.lock.',
  'turbo.json': 'No monorepo framework (decision 0009). Remove Turborepo.',
  'nx.json': 'No monorepo framework (decision 0009). Remove Nx.',
  'WORKSPACE': 'No monorepo framework (decision 0009). Remove Bazel.',
}

// Agent instructions live in AGENTS.md only, so every tool reads the same rules.
const TOOL_INSTRUCTION_FILES = ['CLAUDE.md', 'GEMINI.md', '.cursorrules', '.windsurfrules', '.clinerules']

const STATUSES = new Set(['draft', 'accepted', 'implemented', 'deprecated'])
const CONTENT_DIRS = ['specs', 'sdks', 'apps']
const PLATFORMS = ['android', 'ios', 'flutter', 'react-native', 'kmp']
// Folders in sdks/ that are not an SDK for one platform, so they have no platform page.
const SDK_TOOLS = ['convert']
// Folders in apps/ that are not an example app for one platform.
const APP_SERVICES = ['collector-service', 'website']
const KEBAB = '[a-z0-9]+(?:-[a-z0-9]+)*'

// -------------------------------------------------------------- helpers ----

const findings = []
const error = (file, message) => findings.push({ level: 'error', file, message })
const warn = (file, message) => findings.push({ level: 'warning', file, message })

const abs = (rel) => path.join(root, rel)
const exists = (rel) => fs.existsSync(abs(rel))
const isDir = (rel) => exists(rel) && fs.statSync(abs(rel)).isDirectory()
const read = (rel) => fs.readFileSync(abs(rel), 'utf8')
const toPosix = (p) => p.split(path.sep).join('/')

function list(rel) {
  return isDir(rel) ? fs.readdirSync(abs(rel), { withFileTypes: true }) : []
}

function walk(rel, skip = () => false) {
  const out = []
  for (const entry of list(rel)) {
    const child = rel ? `${rel}/${entry.name}` : entry.name
    if (skip(entry.name, child)) continue
    if (entry.isDirectory()) out.push(...walk(child, skip))
    else out.push(child)
  }
  return out
}

function frontmatter(text) {
  const block = text.match(/^---\r?\n([\s\S]*?)\r?\n---/)
  if (!block) return null
  const data = {}
  for (const line of block[1].split(/\r?\n/)) {
    const pair = line.match(/^([A-Za-z_]+):\s*(.*?)\s*$/)
    if (pair) data[pair[1]] = pair[2].replace(/^(["'])(.*)\1$/, '$2')
  }
  return data
}

// Removes fenced code blocks and inline code, so examples are not checked as links.
function withoutCode(text) {
  return text.replace(/^```[\s\S]*?^```/gm, '').replace(/`[^`\n]*`/g, '')
}

function linksIn(text) {
  const links = []
  for (const m of withoutCode(text).matchAll(/\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g)) {
    const target = m[1]
    if (/^(https?:|mailto:|#)/.test(target)) continue
    links.push(target.replace(/[#?].*$/, ''))
  }
  return links.filter(Boolean)
}

// Resolves a link the way the docs site does: /x, /x/, x.md, x/index.md.
function resolveSpecLink(fromFile, target) {
  const base = target.startsWith('/')
    ? `specs${target}`
    : toPosix(path.posix.normalize(`${path.posix.dirname(fromFile)}/${target}`))
  const clean = base.replace(/\/$/, '')
  const candidates = target.endsWith('/')
    ? [`${clean}/index.md`]
    : [clean, `${clean}.md`, `${clean}/index.md`]
  return candidates.find((c) => exists(c) && !isDir(c)) || null
}

// ------------------------------------------------------------ 1. root ------

for (const entry of list('')) {
  const name = entry.name
  if (ROOT_FORBIDDEN[name]) error(name, ROOT_FORBIDDEN[name])
  else if (TOOL_INSTRUCTION_FILES.includes(name))
    warn(name, 'Tool-specific instruction file. Keep agent instructions in AGENTS.md; this file may only point to it.')
  else if (!ROOT_ALLOWED.has(name) && !ROOT_IGNORED.has(name))
    error(name, 'Unexpected item at the repo root. Move it into the right folder, or add it to ROOT_ALLOWED in the check script if it belongs here.')
}

for (const name of ['AGENTS.md', 'README.md', 'package.json', 'pnpm-workspace.yaml', ...CONTENT_DIRS]) {
  if (!exists(name)) error(name, 'Missing from the repo root.')
}

// Git never turns on hooks from a repo by itself, so every clone has to do it
// once. Without this, commits are not checked at all. CI has no hooks to turn on.
if (exists('.git') && isDir('.githooks') && !process.env.CI) {
  let hooksPath = ''
  try {
    hooksPath = execFileSync('git', ['config', '--get', 'core.hooksPath'], {
      cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'],
    }).trim()
  } catch {
    // Not set, or git is not installed.
  }
  if (hooksPath.replace(/\/$/, '') !== '.githooks')
    error('.githooks', 'The git hooks are not turned on in this clone, so commits are not being checked. Run: git config core.hooksPath .githooks')
}

// --------------------------------------------------------- 2. spec pages ---

const specFiles = walk('specs', (name) => name === '.vitepress' || name === 'node_modules')
const pages = new Map() // rel -> frontmatter

for (const file of specFiles) {
  if (file.startsWith('specs/public/')) continue
  if (!file.endsWith('.md')) {
    error(file, 'Only plain .md pages belong in specs/. Put images in specs/public/.')
    continue
  }
  const fm = frontmatter(read(file))
  if (!fm) {
    error(file, 'Missing frontmatter. Every spec page needs title, description and status.')
    continue
  }
  pages.set(file, fm)
  for (const key of ['title', 'description', 'status']) {
    if (!fm[key]) error(file, `Frontmatter is missing "${key}".`)
  }
  const status = (fm.status || '').split(/\s/)[0]
  if (fm.status && !STATUSES.has(status))
    error(file, `Unknown status "${fm.status}". Use draft, accepted, implemented or deprecated.`)
  if (fm.internal !== undefined && fm.internal !== 'true')
    error(file, `"internal" is either "true" or left out, not "${fm.internal}".`)
}

// -------------------------------------------------------------- 3. links ---

for (const [file, fm] of pages) {
  for (const target of linksIn(read(file))) {
    const hit = resolveSpecLink(file, target)
    if (!hit) {
      error(file, `Broken link: ${target}`)
      continue
    }
    const from = (fm.status || '').split(/\s/)[0]
    const to = (pages.get(hit)?.status || '').split(/\s/)[0]
    if ((from === 'accepted' || from === 'implemented') && to === 'deprecated')
      warn(file, `Links to a deprecated page: ${target}`)
  }
}

const otherDocs = [
  'AGENTS.md',
  'README.md',
  '.github/CONTRIBUTING.md',
  '.github/SECURITY.md',
  ...walk('.agents').filter((f) => f.endsWith('.md')),
  ...['apps', 'sdks', 'work'].flatMap((dir) =>
    walk(dir, (name) => ['node_modules', 'build', 'dist', 'Pods', '.gradle', '.dart_tool', '.output', '.tanstack', 'data'].includes(name))
      .filter((f) => ['README.md', 'DEVELOPMENT.md'].includes(path.posix.basename(f))),
  ),
].filter(exists)

for (const file of otherDocs) {
  for (const target of linksIn(read(file))) {
    if (target.startsWith('/')) {
      error(file, `Use a relative link here, not a site link: ${target}`)
      continue
    }
    const resolved = toPosix(path.posix.normalize(`${path.posix.dirname(file)}/${target}`))
    if (!exists(resolved)) error(file, `Broken link: ${target}`)
  }
}

// A published page names no decision, by a link or by its number: the decisions
// are internal, and the published docs leave them out (decisions 0022 and 0029).
// A page is published unless it is a draft, internal or a template, as in
// specs/.vitepress/pages.mjs. A draft may name decisions until it is accepted.
// The folders whose pages are internal, as INTERNAL in specs/.vitepress/pages.mjs.
const INTERNAL_DIRS = ['specs/architecture/decisions/', 'specs/feature-specs/']
const DECISION_NAME = /\bdecisions? \d{4}\b/i
for (const [file, fm] of pages) {
  const status = (fm.status || 'draft').split(/\s/)[0]
  const internal = fm.internal === 'true' || INTERNAL_DIRS.some((dir) => file.startsWith(dir))
  if (status === 'draft' || internal || path.posix.basename(file).startsWith('_')) continue
  const text = read(file)
  const linked = linksIn(text).find((target) =>
    (resolveSpecLink(file, target) || '').startsWith('specs/architecture/decisions/'),
  )
  const named = withoutCode(text).match(DECISION_NAME)
  if (linked || named)
    error(
      file,
      `A published page names no decision, which is internal: take out "${linked || named[0]}", and say what the page needs in its own words.`,
    )
}

// A package's README is its page on npm or pub.dev, and its changelog is its release
// notes: both are read by people who install the package and never see this repo. Its links are full addresses, since a relative
// link leads nowhere there, and it names nothing internal: no decision and no
// feature spec, by a link or by its number. What is about the repo itself is in
// the README of the SDK's folder, or in DEVELOPMENT.md beside the package.
const PACKAGE_PAGES = [
  'sdks/convert/README.md',
  'apps/collector-service/npm/README.md',
  'sdks/react-native/record/README.md',
  'sdks/react-native/upload/README.md',
  'sdks/flutter/rrmobile_record/README.md',
  'sdks/flutter/rrmobile_upload/README.md',
  // Read in GitHub's releases, and on pub.dev.
  'sdks/android/CHANGELOG.md',
  'sdks/ios/CHANGELOG.md',
  'sdks/convert/CHANGELOG.md',
  'apps/collector-service/CHANGELOG.md',
  'sdks/react-native/CHANGELOG.md',
  'sdks/kmp/CHANGELOG.md',
  'sdks/flutter/rrmobile_record/CHANGELOG.md',
  'sdks/flutter/rrmobile_upload/CHANGELOG.md',
]
const INTERNAL_NAME = /\b(decisions? \d{4}|feature specs? \d{3})\b/i
const INTERNAL_ADDRESS = /specs\/(architecture\/decisions|feature-specs)\//
for (const file of PACKAGE_PAGES) {
  if (!exists(file)) {
    error(file, 'Missing. People who use the package read it where the package is published.')
    continue
  }
  const text = withoutCode(read(file))
  for (const m of text.matchAll(/\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g)) {
    const target = m[1]
    if (!/^(https?:|mailto:|#)/.test(target))
      error(file, `A package's page is read outside this repo: give "${target}" as a full address, or take the link out.`)
    else if (INTERNAL_ADDRESS.test(target))
      error(file, `A package's page links to nothing internal: take out "${target}".`)
  }
  const named = text.match(INTERNAL_NAME)
  if (named)
    error(file, `A package's page names no decision and no feature spec, which are internal: take out "${named[0]}", and say what the page needs in its own words.`)
}

// ---------------------------------------------------------- 4. decisions ---

const decisionsDir = 'specs/architecture/decisions'
const decisionFiles = list(decisionsDir)
  .map((e) => e.name)
  .filter((n) => n.endsWith('.md') && n !== 'index.md')
  .sort()
const decisionIndex = exists(`${decisionsDir}/index.md`) ? read(`${decisionsDir}/index.md`) : ''
if (!decisionIndex) error(`${decisionsDir}/index.md`, 'Missing decisions index.')

let expected = 1
for (const name of decisionFiles) {
  const file = `${decisionsDir}/${name}`
  const m = name.match(new RegExp(`^(\\d{4})-${KEBAB}\\.md$`))
  if (!m) {
    error(file, 'Decision files are named NNNN-short-name.md, in lowercase with hyphens.')
    continue
  }
  const number = Number(m[1])
  if (number !== expected)
    error(file, `Decision numbers must run without gaps or repeats. Expected ${String(expected).padStart(4, '0')}.`)
  expected = number + 1
  const fm = pages.get(file) || {}
  if (fm.title && !fm.title.startsWith(`${m[1]}:`)) error(file, `Title must start with "${m[1]}:".`)
  if (!/^\d{4}-\d{2}-\d{2}$/.test(fm.date || '')) error(file, 'Frontmatter needs "date: YYYY-MM-DD".')
  const slug = name.replace(/\.md$/, '')
  if (decisionIndex && !decisionIndex.includes(`/architecture/decisions/${slug})`))
    error(`${decisionsDir}/index.md`, `Decision ${m[1]} is not listed in the index table.`)
}

// ----------------------------------------------------------- 5. features ---

// Each feature has a page for developers in specs/features/ and a spec, internal,
// in specs/feature-specs/, with the same name (decision 0030).
const featureNames = {}
for (const dir of ['specs/features', 'specs/feature-specs']) {
  const numbers = new Map()
  featureNames[dir] = new Set()
  for (const entry of list(dir)) {
    const name = entry.name
    if (!name.endsWith('.md') || name === 'index.md' || name.startsWith('_')) continue
    const file = `${dir}/${name}`
    const m = name.match(new RegExp(`^(\\d{3})-${KEBAB}\\.md$`))
    if (!m) {
      error(file, 'Feature pages and feature specs are named NNN-short-name.md, in lowercase with hyphens.')
      continue
    }
    if (numbers.has(m[1])) error(file, `Feature number ${m[1]} is already used by ${numbers.get(m[1])}.`)
    numbers.set(m[1], name)
    featureNames[dir].add(name)
  }
}
for (const name of featureNames['specs/features'])
  if (!featureNames['specs/feature-specs'].has(name))
    error(`specs/features/${name}`, `The feature has no spec. Add specs/feature-specs/${name} from its template.`)
for (const name of featureNames['specs/feature-specs'])
  if (!featureNames['specs/features'].has(name))
    error(`specs/feature-specs/${name}`, `The spec has no feature page. Add specs/features/${name} from its template.`)

// A feature page is for developers: its rules, with MUST, SHOULD and MAY, are in its spec.
for (const name of featureNames['specs/features']) {
  const file = `specs/features/${name}`
  const word = withoutCode(read(file)).match(/\b(MUST|SHOULD|MAY)\b/)
  if (word) error(file, `A feature page has no ${word[1]}: rules go in its spec, specs/feature-specs/${name}.`)
}

// ------------------------------------------------- 6. platforms and SDKs ---

const platformPages = list('specs/platforms')
  .map((e) => e.name)
  .filter((n) => n.endsWith('.md') && n !== 'index.md')
  .map((n) => n.replace(/\.md$/, ''))
const sdkDirs = list('sdks').filter((e) => e.isDirectory()).map((e) => e.name)

for (const name of sdkDirs) {
  if (SDK_TOOLS.includes(name)) {
    if (!exists(`sdks/${name}/README.md`)) warn(`sdks/${name}`, 'Missing README.md.')
    continue
  }
  if (!platformPages.includes(name)) error(`sdks/${name}`, `No platform spec at specs/platforms/${name}.md.`)
  if (!exists(`sdks/${name}/README.md`)) warn(`sdks/${name}`, 'Missing README.md.')
}
for (const name of platformPages) {
  if (!sdkDirs.includes(name)) error(`specs/platforms/${name}.md`, `No SDK folder at sdks/${name}.`)
}
for (const name of SDK_TOOLS) {
  if (!isDir(`sdks/${name}`)) error(`sdks/${name}`, 'Missing. The converter lives here.')
}
if (exists('converter') || exists('sdks/converter')) error('converter', 'The converter lives in sdks/convert. Move it there.')

// --------------------------------------------------------------- 7. apps ---

const appDirs = list('apps').filter((e) => e.isDirectory()).map((e) => e.name)
const appsReadme = exists('apps/README.md') ? read('apps/README.md') : ''
if (isDir('apps') && !appsReadme) error('apps/README.md', 'Missing. It lists the apps and their rules.')

const appName = new RegExp(`^(${PLATFORMS.join('|')})(-${KEBAB})?$`)
const listedApps = [...appsReadme.matchAll(/^\|\s*`([^`]+)`\s*\|/gm)].map((m) => m[1])

for (const name of appDirs) {
  if (!appName.test(name) && !APP_SERVICES.includes(name))
    error(`apps/${name}`, `App folders are named <platform>-<variant>, where platform is one of: ${PLATFORMS.join(', ')}. A service is listed in APP_SERVICES in the check script.`)
  if (!exists(`apps/${name}/README.md`)) error(`apps/${name}`, 'Missing README.md saying what the app tests and how to run it.')
  if (appsReadme && !listedApps.includes(name)) error('apps/README.md', `App "${name}" is not listed in the table.`)
}
for (const name of listedApps) {
  if (!appDirs.includes(name)) error('apps/README.md', `The table lists "${name}", but apps/${name} does not exist.`)
}

// ------------------------------------------------- 8. lists kept in sync ---

if (exists('AGENTS.md')) {
  const agents = read('AGENTS.md')
  // Every folder the repo must have is in the Layout section. Any other folder
  // at the root is already an error unless ROOT_ALLOWED lists it.
  for (const name of CONTENT_DIRS) {
    if (!agents.includes(`${name}/`)) error('AGENTS.md', `The Layout section does not mention ${name}/.`)
  }
}

// The sections table is on the internal page "How to read these specs" (decision 0027).
const readingPage = 'specs/reading-the-specs.md'
if (!exists(readingPage)) error(readingPage, 'Missing the page "How to read these specs", which lists every section.')
else {
  const home = read(readingPage)
  const sections = new Set()
  for (const file of pages.keys()) {
    const rel = file.replace(/^specs\//, '')
    if (rel === 'index.md' || rel === 'reading-the-specs.md' || path.posix.basename(rel).startsWith('_')) continue
    const top = rel.split('/')[0]
    sections.add(rel.includes('/') ? `/${top}/` : `/${top.replace(/\.md$/, '')}`)
  }
  for (const section of sections) {
    const linked = section.endsWith('/') ? home.includes(`(${section}`) : home.includes(`(${section})`)
    if (!linked) error(readingPage, `The sections table does not link to ${section}.`)
  }
}

if (exists('specs/open-questions.md')) {
  const numbers = [...withoutCode(read('specs/open-questions.md')).matchAll(/^(\d+)\.\s/gm)].map((m) => Number(m[1]))
  numbers.forEach((n, i) => {
    if (n !== i + 1) error('specs/open-questions.md', `Questions must be numbered 1, 2, 3 without gaps. Found ${n} where ${i + 1} was expected.`)
  })
}

// Each SDK's version is written in several places, which `pnpm release:version` changes together.
for (const problem of versionProblems()) error(problem.file, problem.message)

// ------------------------------------------------------------- 9. work/ ----

for (const file of walk('work', (name) => name === 'node_modules')) {
  if (!file.endsWith('.md')) continue
  const fm = frontmatter(read(file))
  if (fm && fm.status && STATUSES.has(fm.status.split(/\s/)[0]))
    warn(file, 'This looks like a spec page. Specs belong in specs/, not work/.')
}

// ----------------------------------------------------------- 10. secrets ----
// A file git would commit must not hold a private key or a token in a format a
// known service issues: once pushed to a public repo it is public, and deleting
// it later does not take it back. A line that only looks like one, such as a
// made-up test value, is allowed with `repo-check: not a secret` on that line.

const SECRET_PATTERNS = [
  ['a private key', /-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY(?: BLOCK)?-----/],
  ['a GitHub token', /\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{50,})/],
  ['an AWS access key', /\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/],
  ['a Google API key', /\bAIza[0-9A-Za-z_-]{35}/],
  ['a Stripe secret key', /\b[rs]k_live_[0-9A-Za-z]{20,}/],
  ['a Slack token', /\bxox[abprs]-[0-9A-Za-z-]{10,}/],
  ['an npm token', /\bnpm_[A-Za-z0-9]{36}\b/],
  ['an Anthropic or OpenAI key', /\bsk-(?:ant|proj)-[A-Za-z0-9_-]{20,}/],
]
const NOT_A_SECRET = 'repo-check: not a secret'
const SCAN_MAX_BYTES = 5 * 1024 * 1024

let committable = []
try {
  committable = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard'], {
    cwd: root,
    encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'ignore'],
    maxBuffer: 64 * 1024 * 1024,
  })
    .split('\0')
    .filter(Boolean)
} catch {
  warn('.git', 'Could not list the files git would commit, so the secret scan was skipped.')
}
for (const file of committable) {
  let stat
  try {
    stat = fs.statSync(abs(file))
  } catch {
    continue // deleted in the working tree
  }
  if (!stat.isFile() || stat.size > SCAN_MAX_BYTES) continue
  const bytes = fs.readFileSync(abs(file))
  if (bytes.includes(0)) continue // binary
  const lines = bytes.toString('utf8').split('\n')
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].includes(NOT_A_SECRET)) continue
    const hit = SECRET_PATTERNS.find(([, pattern]) => pattern.test(lines[i]))
    if (!hit) continue
    error(file, `Line ${i + 1} looks like ${hit[0]}. Take it out, and revoke it if it is real. A value that only looks like one may carry "${NOT_A_SECRET}" on its line.`)
    break
  }
}

// ------------------------------------------- 11. length of source files ----

try {
  for (const { level, file, message } of longFileProblems(sourceLengths(), readFrozen())) (level === 'error' ? error : warn)(file, message)
} catch (cause) {
  error('.agents/skills/repo-check/long-files.json', `The length of the source files could not be checked: ${cause.message}`)
}

// ------------------------------------------ 12. numbers the SDKs share ----

try {
  for (const { file, message } of sharedNumberProblems(readSources(), readMap(), readPage)) error(file, message)
} catch (cause) {
  error(MAP, `The numbers the SDKs share could not be checked: ${cause.message}`)
}

// ------------------------------- 13. lists that fall behind the code ----

try {
  for (const { file, message } of docListProblems()) error(file, message)
} catch (cause) {
  error('.agents/skills/repo-check/scripts/doc-lists.mjs', `The lists in the documents could not be checked: ${cause.message}`)
}

// ------------------------------------------- 14. one commit (--commit) -----
// Looks at what a single commit changed and flags the changes that most often
// break the shared context. These are warnings: a person or an agent has to
// read the change to know whether anything is actually wrong.

const commitFlag = process.argv.indexOf('--commit')
if (commitFlag !== -1) {
  const next = process.argv[commitFlag + 1]
  const ref = next && !next.startsWith('--') ? next : 'HEAD'
  const git = (...args) =>
    execFileSync('git', args, { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
  const parse = (out) =>
    out.split('\n').filter(Boolean).map((line) => {
      const cells = line.split('\t')
      return { kind: cells[0][0], file: cells[cells.length - 1] }
    })

  let changes = null
  try {
    changes = parse(git('diff', '--name-status', `${ref}^`, ref))
  } catch {
    try {
      // The first commit in a repo has no parent.
      changes = parse(git('diff-tree', '--no-commit-id', '--name-status', '-r', '--root', ref))
    } catch {
      warn('.git', `Could not read commit ${ref}, so the commit checks were skipped.`)
    }
  }

  if (changes) {
    const statusOf = (text) => ((frontmatter(text) || {}).status || '').split(/\s/)[0]
    const before = (file) => {
      try {
        return git('show', `${ref}^:${file}`)
      } catch {
        return null
      }
    }

    for (const { kind, file } of changes) {
      if (!file.startsWith('specs/') || !file.endsWith('.md')) continue
      if (kind === 'D') {
        warn(file, 'This commit deleted a spec page. Pages are marked deprecated, not deleted.')
        continue
      }
      if (kind !== 'M' || !exists(file)) continue
      const old = before(file)
      if (old === null) continue
      const was = statusOf(old)
      const now = statusOf(read(file))
      if (was !== now)
        warn(file, `This commit changed the status from "${was}" to "${now}". Only the project owner may change a status.`)
      const isDecision = file.startsWith(`${decisionsDir}/`) && !file.endsWith('/index.md')
      if (isDecision && (was === 'accepted' || was === 'implemented'))
        warn(file, 'This commit edited an accepted decision. Check that its meaning did not change; a changed decision needs a new record.')
    }

    const isCode = (f) =>
      f.startsWith('sdks/') && !['README.md', 'CHANGELOG.md'].includes(path.posix.basename(f))
    const touchedCode = changes.filter((c) => isCode(c.file))
    const touchedSpecs = changes.some((c) => c.file.startsWith('specs/'))
    if (touchedCode.length > 0 && !touchedSpecs)
      warn(touchedCode[0].file, `This commit changed code in ${touchedCode.length} file(s) under sdks/ and no spec. Check that the code still matches the accepted specs.`)

    for (const changelog of changelogsToCheck(changes.map((c) => c.file)))
      warn(changelog, 'This commit changed what an app gets of this SDK, and not its changelog. If an app would notice, say so under "## Unreleased".')
  }
}

// --------------------------------------------------------------- output ----

const errors = findings.filter((f) => f.level === 'error')
const warnings = findings.filter((f) => f.level === 'warning')

if (process.argv.includes('--json')) {
  console.log(JSON.stringify({ errors: errors.length, warnings: warnings.length, findings }, null, 2))
} else {
  const plural = (n, word) => `${n} ${word}${n === 1 ? '' : 's'}`
  console.log(`repo-check: ${plural(errors.length, 'error')}, ${plural(warnings.length, 'warning')}`)
  for (const f of [...errors, ...warnings]) {
    console.log(`\n${f.level === 'error' ? 'ERROR' : 'WARN '}  ${f.file}\n       ${f.message}`)
  }
  if (findings.length === 0) console.log('The structure is clean and the lists are in sync.')
}

process.exit(errors.length > 0 ? 1 : 0)
