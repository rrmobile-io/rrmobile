#!/usr/bin/env node
// Checks the title of a commit or of a pull request: type(scope): what changed. AGENTS.md, "Commits
// and pull requests", has the format. No dependencies; runs with plain Node 20 or newer.
//
//   node .agents/skills/repo-check/scripts/title.mjs --title "fix(ios): ..."   a title
//   node .agents/skills/repo-check/scripts/title.mjs --file <path>             a commit message
//
// It runs from .githooks/commit-msg, and on every pull request (.github/workflows/pr-title.yml).
// Exit code 1 when the title is wrong, otherwise 0.

import fs from 'node:fs'
import { pathToFileURL } from 'node:url'

export const TYPES = ['feat', 'fix', 'perf', 'refactor', 'docs', 'test', 'ci', 'build', 'style', 'chore', 'revert']
export const SCOPES = ['android', 'ios', 'flutter', 'react-native', 'kmp', 'convert', 'collector', 'website', 'specs', 'repo']

/** What is wrong with a title, or null. */
export function problem(title) {
  const m = title.match(/^([^\s(:!]+)(?:\(([^)]*)\))?!?: (.+)$/)
  if (!m) return 'It does not read type(scope): what changed.'
  const [, type, scopes, subject] = m
  if (!TYPES.includes(type)) return `"${type}" is not a type.`
  if (scopes !== undefined) {
    const unknown = scopes.split(',').find((scope) => !SCOPES.includes(scope))
    if (unknown !== undefined) return `"${unknown}" is not a scope.`
  }
  if (subject !== subject.trim() || subject.endsWith('.')) return 'It ends with a period or has a space too many.'
  return null
}

/** The titles git writes itself, which stay as they are. */
export const isGits = (title) => /^(Merge |Revert "|(fixup|squash|amend)! )/.test(title)

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [kind, value] = process.argv.slice(2)
  if (!['--title', '--file'].includes(kind) || value === undefined) {
    console.error('Usage: title.mjs --title <title> | --file <path>')
    process.exit(2)
  }
  const title =
    kind === '--title' ? value : (fs.readFileSync(value, 'utf8').split('\n').find((line) => line.trim() && !line.startsWith('#')) ?? '')
  // An empty commit message is git's to refuse.
  const wrong = kind === '--file' && (title === '' || isGits(title)) ? null : problem(title)
  if (wrong) {
    console.error(`title: ${JSON.stringify(title)}`)
    console.error(`title: ${wrong}`)
    console.error('title: Write type(scope): what changed, such as fix(android): keep the scroll position of a nested list')
    console.error(`title: types   ${TYPES.join(', ')}`)
    console.error(`title: scopes  ${SCOPES.join(', ')}; several as android,ios; none when the change is wider`)
    process.exit(1)
  }
}
