#!/usr/bin/env node
// The size of the functions in the Kotlin code of the SDKs. detekt says which are too complex or too
// long. Those that were over a limit when this check came are in each detekt-baseline.xml, which only
// names them, so they could grow without end. complex-functions.json has the size each had, and none
// may grow.
//
//   node .agents/skills/repo-check/scripts/complex-functions.mjs             checks every function
//   node .agents/skills/repo-check/scripts/complex-functions.mjs <file>...   checks those of some files
//   node .agents/skills/repo-check/scripts/complex-functions.mjs --lower
//
// The last lowers the sizes in the list to what the functions have now, and takes out a function that is
// within the limits or gone. It never adds a function and never raises a size.
//
// detekt runs in ../kotlin, with the Gradle of the Android SDK. It needs a JDK, in JAVA_HOME, and builds
// nothing.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

export const LIST = '.agents/skills/repo-check/complex-functions.json'

const LOWER = 'node .agents/skills/repo-check/scripts/complex-functions.mjs --lower'
const BUILD = '.agents/skills/repo-check/kotlin'
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')

// How detekt says each size, and what the list calls it.
const SIZES = {
  CyclomaticComplexMethod: { name: 'complexity', says: /function (\S+) .*\(complexity: (\d+)\)/ },
  LongMethod: { name: 'lines', says: /function (\S+) is too long \((\d+)\)/ },
}

const ENTITIES = { '&apos;': "'", '&quot;': '"', '&lt;': '<', '&gt;': '>', '&amp;': '&', '&#39;': "'" }
const plain = (text) => text.replace(/&(?:apos|quot|lt|gt|amp|#39);/g, (one) => ENTITIES[one])

/**
 * The functions over a limit in detekt's report, by file and name, such as `{ 'a/B.kt': { read: { lines: 80 } } }`.
 * Of functions with one name in a file the largest has the name, the next is `read (2)`, and so on.
 */
export function sizesIn(report, folder = root) {
  const found = {}
  for (const [, file, errors] of report.matchAll(/<file name="([^"]*)">([\s\S]*?)<\/file>/g)) {
    const same = {}
    for (const [, message, rule] of errors.matchAll(/<error [^>]*message="([^"]*)"[^>]*source="detekt\.(\w+)"/g)) {
      const size = SIZES[rule]
      if (!size) continue
      const said = plain(message).match(size.says)
      // A new version of detekt may say it in other words. Without this the check would find nothing.
      if (!said) throw new Error(`detekt's words for ${rule} are not known: ${plain(message)}`)
      ;((same[said[1]] ??= {})[size.name] ??= []).push(Number(said[2]))
    }
    const functions = {}
    for (const [name, sizes] of Object.entries(same))
      for (const [size, values] of Object.entries(sizes)) values.sort((a, b) => b - a).forEach((value, at) => ((functions[at === 0 ? name : `${name} (${at + 1})`] ??= {})[size] = value))
    if (Object.keys(functions).length > 0) found[path.relative(folder, path.resolve(folder, plain(file))).split(path.sep).join('/')] = functions
  }
  return found
}

const entries = (list) => Object.entries(list).flatMap(([file, functions]) => Object.entries(functions).flatMap(([name, sizes]) => Object.entries(sizes).map(([size, value]) => ({ file, name, size, value }))))

/** What is wrong, from the sizes now and the list. `read` says whether a file of the list was looked at, and `exists` whether it is there. */
export function functionProblems(sizes, frozen, read = () => true, exists = () => true) {
  const problems = []
  for (const { file, name, size, value } of entries(sizes)) {
    const was = frozen[file]?.[name]?.[size]
    if (was === undefined)
      problems.push({ level: 'error', file, message: `The ${size} of ${name} is ${value}, which is over detekt's limit. Move a part of it to a function of its own. One that was only renamed or moved keeps its size in ${LIST} under its new name or path.` })
    else if (value > was) problems.push({ level: 'error', file, message: `The ${size} of ${name} is ${value}, and it was frozen at ${was}. It may not grow: move what you add, or as much of the rest, to a function of its own.` })
  }
  for (const { file, name, size, value } of entries(frozen)) {
    if (!read(file)) continue
    const now = sizes[file]?.[name]?.[size]
    if (!exists(file)) problems.push({ level: 'error', file: LIST, message: `Lists ${name} in ${file}, which is not there. Run ${LOWER}.` })
    else if (now === undefined || now < value) problems.push({ level: 'warning', file, message: `The ${size} of ${name} is ${now ?? 'within the limit'}, and ${LIST} still allows ${value}. Run ${LOWER}.` })
  }
  return problems
}

const inOrder = (object) => Object.fromEntries(Object.entries(object).sort(([a], [b]) => (a < b ? -1 : 1)))

/** The list with every size lowered to what the function has, without what is within the limits. */
export function lowered(sizes, frozen) {
  const kept = {}
  for (const { file, name, size, value } of entries(frozen)) {
    const now = sizes[file]?.[name]?.[size]
    if (now !== undefined) ((kept[file] ??= {})[name] ??= {})[size] = Math.min(now, value)
  }
  return inOrder(Object.fromEntries(Object.entries(kept).map(([file, functions]) => [file, inOrder(functions)])))
}

export const readFrozen = () => JSON.parse(fs.readFileSync(path.join(root, LIST), 'utf8'))
export const writeFrozen = (list) => fs.writeFileSync(path.join(root, LIST), `${JSON.stringify(list, null, 2)}\n`)

/** The sizes of the functions over a limit now, in all files or in some. */
export function measure(files = []) {
  const only = files.length > 0 ? [`-PlintFiles=${files.map((file) => path.join(root, file)).join(path.delimiter)}`] : []
  execFileSync(path.join(root, 'sdks/android/gradlew'), ['-p', path.join(root, BUILD), 'detektSizes', '--console=plain', '--quiet', ...only], { cwd: root, stdio: ['ignore', 'ignore', 'inherit'] })
  return sizesIn(fs.readFileSync(path.join(root, BUILD, 'build/sizes.xml'), 'utf8'))
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const files = process.argv.slice(2)
  if (files[0] === '--lower' && files.length === 1) {
    const before = readFrozen()
    const after = lowered(measure(), before)
    writeFrozen(after)
    for (const { file, name, size, value } of entries(before)) {
      const now = after[file]?.[name]?.[size]
      if (now !== value) console.log(`${file}: ${size} of ${name}: ${value} -> ${now ?? 'out of the list'}`)
    }
    console.log(`${entries(after).length} sizes over a limit.`)
  } else if (files.some((file) => file.startsWith('-'))) {
    console.error('Usage: complex-functions.mjs [--lower | <file>...]')
    process.exitCode = 2
  } else {
    const problems = functionProblems(measure(files), readFrozen(), (file) => files.length === 0 || files.includes(file), (file) => fs.existsSync(path.join(root, file)))
    for (const { level, file, message } of problems) console.log(`${level}: ${file}: ${message}`)
    const errors = problems.filter(({ level }) => level === 'error').length
    console.log(`complex-functions: ${errors} errors, ${problems.length - errors} warnings.`)
    if (errors > 0) process.exitCode = 1
  }
}
