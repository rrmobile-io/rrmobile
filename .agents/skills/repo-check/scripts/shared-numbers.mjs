// The numbers and words every SDK keeps in code of its own, since the SDKs share none. The specs
// hold their values: specs/architecture/shared-numbers.md the numbers, and the pages of the options
// and of privacy the defaults and the lists of masking. shared-numbers.json says where each SDK has
// them. check.mjs runs this.
//
// A place in the code is the text in front of the value, looked for in every source file of the SDK:
// a name, or "file" and "text" where the name alone is not enough. So a file can move and be split.
// "file" is a part of the file's path. "unit": "seconds" is for a time the code has in seconds; the
// others are in milliseconds. The "file" of the defaults is one for each SDK, or one for its "own"
// options and one for those of an option that holds others, such as "sampling".

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

export const PAGE = 'specs/architecture/shared-numbers.md'
export const MAP = '.agents/skills/repo-check/shared-numbers.json'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')
const CODE = /\.(kt|swift|dart|tsx?|mjs|js)$/
const TESTS = /(^|\/)[A-Za-z0-9]*[tT]ests?\//
export const NAMES = { android: 'Android', ios: 'iOS', 'react-native': 'React Native', flutter: 'Flutter', kmp: 'Kotlin Multiplatform', convert: 'converter' }

const WORDS = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten']
const escaped = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
const place = (given) => (typeof given === 'string' ? { text: given } : given)

/** The rows of the tables in a page, each as a map from the head of its column to its cell. */
export function rows(text) {
  const found = []
  let head = null
  for (const line of text.split('\n')) {
    if (!line.startsWith('|')) {
      head = null
      continue
    }
    const cells = line.replace(/^\||\|\s*$/g, '').split(/(?<!\\)\|/).map((cell) => cell.trim())
    if (!head) head = cells
    else if (!cells.every((cell) => /^:?-+:?$/.test(cell))) found.push(Object.fromEntries(head.map((name, i) => [name, cells[i] ?? ''])))
  }
  return found
}

/** What a cell such as `65,000 bytes`, `0.5 seconds` or `true` says. A time is in milliseconds. */
export function valueOf(cell) {
  const text = cell.replace(/`/g, '').trim()
  if (text === 'true' || text === 'false') return text === 'true'
  const [, number, unit] = text.match(/^(-?\d[\d,]*(?:\.\d+)?)(?:\s+(\w+))?/) ?? []
  if (number === undefined) return null
  return Math.round(Number(number.replaceAll(',', '')) * (/^seconds?$/.test(unit ?? '') ? 1000 : 1) * 1e6) / 1e6
}

/** Every value that follows the text of a place in a source: a number, a product of numbers, or true or false. */
export function valuesAfter(source, { text, unit }) {
  const between = /\w$/.test(text) ? '(?:\\s*:\\s*[\\w.]+\\??)?\\s*=\\s*' : ''
  const number = '-?\\d[\\d_]*(?:\\.\\d+)?[LfF]?'
  const pattern = new RegExp(`${/^\w/.test(text) ? '(?<!\\w)' : ''}${escaped(text)}${between}(true\\b|false\\b|${number}(?:\\s*\\*\\s*${number})*)`, 'g')
  return [...source.matchAll(pattern)].map((match) => {
    const line = source.slice(0, match.index).split('\n').length
    if (/^[tf]/.test(match[1])) return { line, value: match[1] === 'true' }
    const product = match[1].split('*').reduce((sum, part) => sum * Number(part.trim().replace(/[_LfF]/g, '')), 1)
    return { line, value: Math.round(product * (unit === 'seconds' ? 1000 : 1) * 1e6) / 1e6 }
  })
}

/** The part of a page under the heading an address such as `/api/uploader#post` names, or the page. */
export function section(text, anchor) {
  if (!anchor) return text
  const lines = text.split('\n')
  const slug = (line) => line.replace(/^#+\s*/, '').toLowerCase().replace(/[^\w\s-]/g, '').trim().replace(/\s+/g, '-')
  const start = lines.findIndex((line) => /^#+ /.test(line) && slug(line) === anchor)
  if (start === -1) return null
  const level = lines[start].match(/^#+/)[0].length
  const end = lines.findIndex((line, i) => i > start && /^#+ /.test(line) && line.match(/^#+/)[0].length <= level)
  return lines.slice(start, end === -1 ? undefined : end).join('\n')
}

/** Whether a text has the number of a cell, in digits or, up to ten, as a word. */
export function says(text, cell) {
  const number = cell.replace(/`/g, '').match(/^[\d,.]*\d/)?.[0] ?? cell
  const word = WORDS[Number(number)]
  return new RegExp(`(?<![\\d.,])${escaped(number)}(?![\\d]|[.,]\\d)${word ? `|\\b${word}\\b` : ''}`, 'i').test(text)
}

/** The words between quotes in the list that starts after a text. */
export function listAfter(source, text) {
  const start = source.indexOf(text)
  if (start === -1) return null
  const body = source.slice(start + text.length).match(/[([]\s*(["'][\s\S]*?)[)\]]/)?.[1] ?? ''
  return [...body.matchAll(/["']([^"']*)["']/g)].map((match) => match[1])
}

/**
 * What is wrong. `sources` has the text of each source file by its path, `map` is the JSON file, and
 * `page(file)` gives the text of a page or null.
 */
export function sharedNumberProblems(sources, map, page) {
  const problems = []
  const error = (file, message) => problems.push({ level: 'error', file, message })
  const files = (sdk, part = '') => [...sources].filter(([file]) => file.startsWith(`sdks/${sdk}/`) && file.includes(part))

  const compare = (what, spec, wanted, sdk, given) => {
    const at = place(given)
    let count = 0
    for (const [file, source] of files(sdk, at.file))
      for (const { line, value } of valuesAfter(source, at)) {
        count++
        if (value !== wanted) error(file, `Line ${line}: ${what} is ${value} here and ${wanted} in ${spec}. Every SDK has the same: change them all, or none.`)
      }
    if (count === 0) error(MAP, `${what}: no value after "${at.text}" in the ${NAMES[sdk]} source${at.file ? `, in a file with "${at.file}" in its path` : ''}. Say where it is now.`)
  }

  const list = page(PAGE)
  if (list === null) error(PAGE, 'The page with the shared numbers is not there.')
  const listed = new Map(rows(list ?? '').filter((row) => row.Number).map((row) => [row.Number, row]))
  for (const [name, row] of listed) {
    const places = map.numbers[name]
    if (!places) {
      error(MAP, `Does not say where the code has "${name}", which ${PAGE} lists.`)
      continue
    }
    const wanted = valueOf(row.Value)
    if (wanted === null) {
      error(PAGE, `"${name}" has no number as its value: ${row.Value}`)
      continue
    }
    const sdks = Object.keys(places).map((sdk) => NAMES[sdk])
    const said = row['Where'].split(',').map((sdk) => sdk.trim())
    if ([...sdks].sort().join() !== [...said].sort().join()) error(PAGE, `"${name}" is in ${sdks.join(', ')} by ${MAP}, and the page says ${said.join(', ')}.`)
    for (const [, address, anchor] of row.Rule.matchAll(/\]\((\/[^)#]*)(?:#([^)]+))?\)/g)) {
      const text = page(`specs${address}.md`)
      const part = text === null ? null : section(text, anchor)
      if (part === null) error(PAGE, `"${name}" links to ${address}${anchor ? `#${anchor}` : ''}, which is not there.`)
      else if (!says(part, row.Value)) error(`specs${address}.md`, `${anchor ? `The section #${anchor}` : 'The page'} does not say ${row.Value}, which is what ${PAGE} has for "${name}". Make them the same.`)
    }
    for (const [sdk, all] of Object.entries(places)) for (const given of all) compare(name, PAGE, wanted, sdk, given)
  }
  for (const name of Object.keys(map.numbers)) if (list !== null && !listed.has(name)) error(MAP, `Has "${name}", which ${PAGE} does not list.`)

  for (const [spec, { file, options }] of Object.entries(map.defaults)) {
    const all = rows(page(spec) ?? '')
    for (const option of options) {
      const row = all.find((r) => (r.Option ?? r.Key) === `\`${option}\``)
      const wanted = row ? valueOf(row.Default ?? '') : null
      if (wanted === null) error(spec, `Has no default for \`${option}\`.`)
      else for (const [sdk, part] of Object.entries(file)) {
        const [group, name] = option.includes('.') ? option.split('.') : ['own', option]
        compare(`The default of ${option}`, spec, wanted, sdk, { file: typeof part === 'string' ? part : part[group], text: name })
      }
    }
  }

  const { page: privacy, words, patterns } = map.masking
  const text = page(privacy) ?? ''
  const spans = (part) => [...(part ?? '').matchAll(/`([^`]+)`/g)].map((match) => match[1])
  const keywords = spans(section(text, 'built-in-keywords'))
  const expressions = rows(section(text, 'built-in-patterns') ?? '').flatMap((row) => spans(row.Expression))
  if (keywords.length === 0 || expressions.length === 0) error(privacy, 'The built-in keywords or patterns could not be read.')
  for (const [sdk, { file, text: start }] of Object.entries(words)) {
    const [at, source] = files(sdk, file).find(([, code]) => code.includes(start)) ?? []
    if (!at) {
      error(MAP, `The built-in keywords: no "${start}" in the ${NAMES[sdk]} source. Say where it is now.`)
      continue
    }
    const has = listAfter(source, start)
    const missing = keywords.filter((word) => !has.includes(word))
    const more = has.filter((word) => !keywords.includes(word))
    if (missing.length > 0) error(at, `The built-in keywords lack ${missing.join(', ')}, which ${privacy} has. A text named so is recorded unmasked.`)
    if (more.length > 0) error(at, `The built-in keywords have ${more.join(', ')}, which ${privacy} does not.`)
  }
  for (const [sdk, file] of Object.entries(patterns))
    for (const expression of expressions)
      if (!files(sdk, file).some(([, code]) => code.includes(expression))) error(files(sdk, file)[0]?.[0] ?? MAP, `Does not have the built-in pattern \`${expression}\` of ${privacy}.`)

  return problems
}

/** The text of each source file of the SDKs and the converter, without their tests. */
export function readSources() {
  const files = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard', 'sdks'], { cwd: root, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 }).split('\0')
  return new Map(files.filter((file) => CODE.test(file) && !TESTS.test(file) && fs.existsSync(path.join(root, file))).map((file) => [file, fs.readFileSync(path.join(root, file), 'utf8')]))
}

export const readMap = () => JSON.parse(fs.readFileSync(path.join(root, MAP), 'utf8'))
export const readPage = (file) => (fs.existsSync(path.join(root, file)) ? fs.readFileSync(path.join(root, file), 'utf8') : null)
