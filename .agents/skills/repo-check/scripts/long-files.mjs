#!/usr/bin/env node
// The length of the SDKs' source files: 400 lines at most. The files that were longer when the limit
// came are in long-files.json with the length they had, and may not grow. check.mjs runs this.
//
// The TypeScript and JavaScript of the converter and of the React Native SDK are not checked here:
// ESLint has a rule for it, in the eslint.config.js of each. The tools for Kotlin, Swift and Dart
// have none.
//
//   node .agents/skills/repo-check/scripts/long-files.mjs --lower
//
// lowers the lengths in the list to what the files have now, and takes out a file that is within the
// limit or gone. It never adds a file and never raises a length.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

export const LIMIT = 400
export const LIST = '.agents/skills/repo-check/long-files.json'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')
const CODE = /\.(kt|java|swift|dart|tsx?|[cm]?jsx?|mm?|h|c|cpp)$/
// A folder of tests: test, tests, Tests, androidTest, jvmTest and so on.
const TESTS = /(^|\/)[A-Za-z0-9]*[tT]ests?\//

// What ESLint checks.
const LINTED = /^sdks\/(convert|react-native)\/.*\.(tsx?|[cm]?jsx?)$/

// Built from parts, which the limit holds for.
const BUILT = 'sdks/flutter/rrmobile_record/assets/rrmobile_flutter.js'

/** Whether the limit holds for a file here: the source of an SDK, not its tests, what is built or what ESLint checks. */
export const isSource = (file) => file.startsWith('sdks/') && CODE.test(file) && !TESTS.test(file) && !LINTED.test(file) && file !== BUILT

/** The lines of a text, as `wc -l` counts them, with a last line that does not end. */
export const lineCount = (text) => text.split('\n').length - (text === '' || text.endsWith('\n') ? 1 : 0)

/** What is wrong, from the length of each source file and the list of the frozen ones. */
export function longFileProblems(lengths, frozen) {
  const problems = []
  for (const [file, lines] of lengths) {
    const was = frozen[file]
    if (was === undefined) {
      if (lines > LIMIT)
        problems.push({ level: 'error', file, message: `${lines} lines. A source file of an SDK has ${LIMIT} at most: move a part of it to a file of its own.` })
    } else if (lines > was)
      problems.push({ level: 'error', file, message: `${lines} lines, and it was frozen at ${was} because it is over ${LIMIT}. It may not grow: move what you add, or as much of the rest, to a file of its own.` })
    else if (lines < was)
      problems.push({ level: 'warning', file, message: `${lines} lines, and ${LIST} still allows ${was}. Run node .agents/skills/repo-check/scripts/long-files.mjs --lower.` })
  }
  for (const file of Object.keys(frozen))
    if (!lengths.has(file))
      problems.push({ level: 'error', file: LIST, message: `Lists ${file}, which is not there. Run node .agents/skills/repo-check/scripts/long-files.mjs --lower. A file that only moved keeps its length under its new path.` })
  return problems
}

/** The list with every length lowered to what the file has, without the files that need no place in it. */
export function lowered(lengths, frozen) {
  const kept = Object.entries(frozen)
    .map(([file, was]) => [file, Math.min(was, lengths.get(file) ?? 0)])
    .filter(([, lines]) => lines > LIMIT)
  return Object.fromEntries(kept.sort(([a], [b]) => (a < b ? -1 : 1)))
}

export const readFrozen = () => JSON.parse(fs.readFileSync(path.join(root, LIST), 'utf8'))

/** The length of each source file, as the files are on disk. Files that git ignores are left out. */
export function sourceLengths() {
  const out = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard', '--', 'sdks'], { cwd: root, encoding: 'utf8', maxBuffer: 1 << 26 })
  const files = [...new Set(out.split('\0'))].filter((file) => isSource(file) && fs.existsSync(path.join(root, file)))
  return new Map(files.sort().map((file) => [file, lineCount(fs.readFileSync(path.join(root, file), 'utf8'))]))
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  if (process.argv[2] !== '--lower') {
    console.error('Usage: long-files.mjs --lower')
    process.exit(2)
  }
  const before = readFrozen()
  const after = lowered(sourceLengths(), before)
  fs.writeFileSync(path.join(root, LIST), `${JSON.stringify(after, null, 2)}\n`)
  for (const [file, was] of Object.entries(before)) if (after[file] !== was) console.log(`${file}: ${was} -> ${after[file] ?? 'out of the list'}`)
  console.log(`${Object.keys(after).length} files over ${LIMIT} lines.`)
}
