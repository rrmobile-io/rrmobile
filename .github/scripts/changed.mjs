#!/usr/bin/env node
// Says which workflows a pull request needs, for .github/workflows/pull-request.yml. No
// dependencies; runs with plain Node 20 or newer.
//
//   node .github/scripts/changed.mjs [base]    base is HEAD^1, the base branch of a pull request's
//                                              merge commit, when it is left out
//
// Prints a line <workflow>=true or <workflow>=false for each workflow that pull-request.yml calls.
// The paths a workflow is about are written once, under `push: paths:` in its own file, and are read
// from there the way GitHub reads them: a path counts when the last pattern that matches it does not
// begin with `!`. A change to pull-request.yml or to this script needs every workflow.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..')
const GATE = '.github/workflows/pull-request.yml'
const ALL = [GATE, '.github/scripts/changed.mjs']

/** A GitHub path pattern as a regular expression: `**` crosses folders, `*` does not. */
export function toRegExp(pattern) {
  const source = pattern
    .split(/(\*\*\/|\*\*|\*)/)
    .map((part) => ({ '**/': '(?:.*/)?', '**': '.*', '*': '[^/]*' })[part] ?? part.replace(/[.+?^${}()|[\]\\]/g, '\\$&'))
    .join('')
  return new RegExp(`^${source}$`)
}

export function matches(file, patterns) {
  let matched = false
  for (const pattern of patterns) {
    const not = pattern.startsWith('!')
    if (toRegExp(not ? pattern.slice(1) : pattern).test(file)) matched = !not
  }
  return matched
}

/** The patterns under `push: paths:` in a workflow. */
export function pathsOf(text) {
  const push = text.match(/^ {2}push:\n((?: {4}.*\n|\s*\n)+)/m)?.[1] ?? ''
  const list = push.match(/^ {4}paths:\n((?: {6}.*\n)+)/m)?.[1] ?? ''
  return [...list.matchAll(/^ {6}- '([^']+)'$/gm)].map((m) => m[1])
}

/** The workflows that a workflow calls. */
export function calledBy(text) {
  return [...text.matchAll(/^ {4}uses: \.\/\.github\/workflows\/([\w-]+)\.yml$/gm)].map((m) => m[1])
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const read = (file) => fs.readFileSync(path.join(root, file), 'utf8')
  const base = process.argv[2] ?? 'HEAD^1'
  const changed = execFileSync('git', ['diff', '--name-only', '--no-renames', '-z', base, 'HEAD'], { cwd: root, encoding: 'utf8' })
    .split('\0')
    .filter(Boolean)
  const all = changed.some((file) => ALL.includes(file))
  for (const name of calledBy(read(GATE))) {
    const paths = pathsOf(read(`.github/workflows/${name}.yml`))
    if (paths.length === 0) throw new Error(`${name}.yml has no push: paths: to read.`)
    console.log(`${name}=${all || changed.some((file) => matches(file, paths))}`)
  }
}
