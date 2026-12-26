import assert from 'node:assert/strict'
import test from 'node:test'
import { MAP, PAGE, listAfter, readMap, readPage, readSources, rows, says, section, sharedNumberProblems, valueOf, valuesAfter } from './shared-numbers.mjs'

const values = (source, text, unit) => valuesAfter(source, { text, unit }).map((found) => found.value)

test('a cell gives its number, a time in milliseconds', () => {
  assert.deepEqual(['65,000 bytes', '300 ms', '5 seconds', '1 second', '0.5 seconds', '14', '`100`', '`true`', '`false`', 'required', 'none'].map(valueOf), [65000, 300, 5000, 1000, 500, 14, 100, true, false, null, null])
})

test('a value is read the way each language writes it', () => {
  assert.deepEqual(values('const val WAIT_MS = 5_000L', 'WAIT_MS'), [5000])
  assert.deepEqual(values('val postEvery: Long = 5_000,\nval postEveryMax: Long = 60_000,', 'postEvery'), [5000])
  assert.deepEqual(values('public var touchMove: Int? = 50\n  touchMove: Int? = 60,\n  self.touchMove = touchMove', 'touchMove'), [50, 60])
  assert.deepEqual(values('static let wait: CFTimeInterval = 0.3', 'wait', 'seconds'), [300])
  assert.deepEqual(values('this.scroll = 100,', 'this.scroll'), [100])
  assert.deepEqual(values('val sessionTimeout: Long = 30 * 60 * 1000L,', 'sessionTimeout'), [1800000])
  assert.deepEqual(values('var reconnectFirst = 500 + Int.random(in: 0...1_000)', 'reconnectFirst'), [500])
  assert.deepEqual(values('if (_failures >= 5) {', '_failures >= '), [5])
  assert.deepEqual(values('this.includePii = false', 'includePii'), [false])
  assert.deepEqual(values('MY_MAX = 1\nMAX_HELD = 2\nif (size < MAX) 3', 'MAX'), [])
})

test('a section ends at the next heading of its level, and says a number in digits or as a word', () => {
  const page = '# A\n## The queue\nup to 65,000 bytes\n### More\nafter five failures\n## End\n300 ms'
  assert.equal(says(section(page, 'the-queue'), '65,000 bytes'), true)
  assert.equal(says(section(page, 'the-queue'), '5'), true)
  assert.equal(says(section(page, 'the-queue'), '300 ms'), false)
  assert.equal(says('1,000,000 characters', '1,000 calls'), false)
  assert.equal(says('between 0.5 and 1.5 seconds', '0.5 seconds'), true)
  assert.equal(section(page, 'gone'), null)
})

test('tables and lists are read', () => {
  assert.deepEqual(rows('| A | B |\n| --- | --- |\n| 1 | 2 |\n\n| C |\n| --- |\n| 3 |'), [{ A: '1', B: '2' }, { C: '3' }])
  assert.deepEqual(listAfter('val Words: List<String> =\n  listOf(\n "pin",\n "card",\n )', 'val Words'), ['pin', 'card'])
  assert.deepEqual(listAfter("const List<String> words = <String>[\n 'pin',\n 'card',\n];", 'words'), ['pin', 'card'])
})

// The repo as it is, with one thing changed at a time.
const sources = readSources()
const map = readMap()
const problems = ({ code = {}, pages = {}, given = map } = {}) => {
  const change = (text, [from, to]) => {
    assert.ok(text.includes(from), from)
    return text.replace(from, to)
  }
  const changed = new Map(sources)
  for (const [end, edit] of Object.entries(code)) {
    const files = [...changed.keys()].filter((file) => file.endsWith(end) && changed.get(file).includes(edit[0]))
    assert.ok(files.length > 0, end)
    changed.set(files[0], change(changed.get(files[0]), edit))
  }
  return sharedNumberProblems(changed, given, (file) => (pages[file] === null ? null : pages[file] && readPage(file) ? change(readPage(file), pages[file]) : readPage(file)))
}

test('the repo is in order', () => {
  assert.deepEqual(problems(), [])
})

test('a number, a default, a word or an expression that differs in one SDK is an error in its file', () => {
  for (const [end, edit, says] of [
    ['RRMobileUpload/Internal/CheckedOptions.swift', ['leastWait = 1_000', 'leastWait = 2_000'], /Least of a time for sending is 2000 here and 1000/],
    ['UploadOptions.swift', ['maxRequestBytes: Int = 65_000', 'maxRequestBytes: Int = 64_000'], /default of maxRequestBytes is 64000 here and 65000/],
    ['Guests.swift', ['wait: CFTimeInterval = 0.3', 'wait: CFTimeInterval = 0.5'], /Wait for a guest is 500 here and 300/],
    ['lib/src/options.dart', ['this.maskAllInputs = true', 'this.maskAllInputs = false'], /default of maskAllInputs is false here and true/],
    ['kmp/Sampling.kt', ['scroll: Long = 100', 'scroll: Long = 200'], /default of sampling.scroll is 200/],
    ['mask_text_rules.dart', ["  'iban',\n", ''], /keywords lack iban/],
    ['RecordOptions.swift', ['{12,18}', '{12,19}'], /built-in pattern/],
  ]) {
    const found = problems({ code: { [end]: edit } })
    assert.equal(found.length, 1, end)
    assert.match(found[0].message, says)
    assert.ok(found[0].file.endsWith(end), found[0].file)
  }
})

test('a number changed on one page alone is an error', () => {
  const list = problems({ pages: { [PAGE]: ['1,000 calls', '2,000 calls'] } })
  assert.ok(list.some((p) => p.file === 'specs/api/uploader.md'))
  assert.equal(list.length, 5)
  assert.deepEqual(problems({ pages: { 'specs/api/uploader.md': ['keeps at most 1,000 calls', 'keeps at most 500 calls'] } }).map((p) => p.file), ['specs/api/uploader.md'])
  assert.equal(problems({ pages: { 'specs/api/options.md': ['`sampling.mutation` ', '`sampling.changes` '] } })[0].file, 'specs/api/options.md')
})

test('a name that is gone, and a row or an entry without the other, are errors', () => {
  const file = [...sources.keys()].find((name) => name.endsWith('internal/uploader.dart') || name.endsWith('src/uploader.dart'))
  assert.match(problems({ code: { [file]: ['int mostWaiting = 1000', 'int waitingLimit = 1000'] } })[0].message, /no value after "mostWaiting" in the Flutter source/)
  const { 'Redirects in a row': gone, ...rest } = map.numbers
  assert.ok(gone)
  assert.deepEqual(problems({ given: { ...map, numbers: rest } }).map((p) => p.file), [MAP])
  assert.deepEqual(problems({ given: { ...map, numbers: { ...map.numbers, New: { ios: ['new'] } } } }).map((p) => p.file), [MAP])
  assert.equal(problems({ pages: { [PAGE]: ['| Android, iOS, React Native,', '| Android, React Native,'] } }).length, 1)
})
