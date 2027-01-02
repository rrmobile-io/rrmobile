import assert from 'node:assert/strict'
import test from 'node:test'
import { functionProblems, lowered, readFrozen, sizesIn } from './complex-functions.mjs'

const complex = (name, value) => `<error line="1" column="1" severity="error" message="The function ${name} appears to be too complex based on Cyclomatic Complexity (complexity: ${value}). The maximum allowed complexity for methods is set to &apos;14&apos;" source="detekt.CyclomaticComplexMethod" />`
const long = (name, value) => `<error line="1" column="1" severity="error" message="The function ${name} is too long (${value}). The maximum length is 60." source="detekt.LongMethod" />`
const other = '<error line="1" column="1" severity="error" message="Function read has 4 return statements which exceeds the limit of 2." source="detekt.ReturnCount" />'
const report = (...files) => `<checkstyle version="4.3">${files.map(([name, ...errors]) => `<file name="${name}">\n${errors.join('\n')}\n</file>`).join('\n')}</checkstyle>`

const levels = (...args) => functionProblems(...args).map(({ level, file }) => [level, file])

test('the sizes of a report are read by file and function, whether its paths are full or not', () => {
  const text = report(['/repo/a/B.kt', complex('read', 20), long('read', 80), other], ['a/C.kt', long('write', 61)], ['a/D.kt', other])
  assert.deepEqual(sizesIn(text, '/repo'), { 'a/B.kt': { read: { complexity: 20, lines: 80 } }, 'a/C.kt': { write: { lines: 61 } } })
})

test('functions of one name in a file are told apart by their size', () => {
  assert.deepEqual(sizesIn(report(['a/B.kt', complex('read', 15), complex('read', 30)]), '/repo'), { 'a/B.kt': { read: { complexity: 30 }, 'read (2)': { complexity: 15 } } })
})

test("detekt's words are not passed over when they change", () => {
  assert.throws(() => sizesIn(report(['a/B.kt', long('read', 80).replace('too long', 'very long')]), '/repo'), /are not known/)
})

test('a listed function may not grow, may stay, and is to be lowered when it is smaller', () => {
  const frozen = { a: { f: { lines: 80 } }, b: { f: { lines: 80 } }, c: { f: { lines: 80 } }, d: { f: { lines: 80 } } }
  assert.deepEqual(levels({ a: { f: { lines: 81 } }, b: { f: { lines: 80 } }, c: { f: { lines: 79 } } }, frozen), [['error', 'a'], ['warning', 'c'], ['warning', 'd']])
})

test('a function that is not listed stops at the limit, and so does the other size of a listed one', () => {
  assert.deepEqual(levels({ a: { f: { lines: 80, complexity: 15 }, g: { lines: 61 } } }, { a: { f: { lines: 80 } } }), [['error', 'a'], ['error', 'a']])
})

test('a file that is gone may not stay in the list, and one that was not read says nothing', () => {
  const frozen = { a: { f: { lines: 80 } } }
  assert.equal(levels({}, frozen, () => true, () => false)[0][0], 'error')
  assert.deepEqual(levels({}, frozen, () => false), [])
})

test('lowering never raises a size and never adds a function', () => {
  const sizes = { a: { grown: { lines: 90 }, smaller: { lines: 70, complexity: 15 }, fresh: { lines: 99 } }, b: { fresh: { lines: 99 } } }
  const frozen = { c: { gone: { lines: 80 } }, a: { smaller: { lines: 80 }, grown: { lines: 80 }, within: { lines: 80 } } }
  const after = lowered(sizes, frozen)
  assert.deepEqual(after, { a: { grown: { lines: 80 }, smaller: { lines: 70 } } })
  assert.deepEqual(Object.keys(after.a), ['grown', 'smaller'])
})

test('the list holds only sizes over the limits, in order', () => {
  const frozen = readFrozen()
  assert.deepEqual(Object.keys(frozen), Object.keys(frozen).sort())
  for (const [file, functions] of Object.entries(frozen))
    for (const [name, { complexity = 15, lines = 61, ...rest }] of Object.entries(functions)) assert.ok(complexity > 14 && lines > 60 && Object.keys(rest).length === 0, `${file} ${name}`)
})
