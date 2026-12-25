import assert from 'node:assert/strict'
import test from 'node:test'
import { LIMIT, isSource, lineCount, longFileProblems, lowered, readFrozen } from './long-files.mjs'

const levels = (lengths, frozen) => longFileProblems(new Map(Object.entries(lengths)), frozen).map((p) => [p.level, p.file])

test('the limit holds for the source of the SDKs, and not for tests, apps, other files, what is built or what ESLint checks', () => {
  for (const file of ['sdks/ios/Sources/RRMobileRecord/Face.swift', 'sdks/react-native/record/ios/RRMobileMarkerView.mm', 'sdks/kmp/record/src/jvmMain/kotlin/A.kt', 'sdks/flutter/rrmobile_record/script/page.js'])
    assert.equal(isSource(file), true, file)
  for (const file of ['sdks/ios/Tests/RRMobileRecordTests/A.swift', 'sdks/android/record/src/androidTest/java/A.kt', 'sdks/kmp/record/src/jvmTest/kotlin/A.kt', 'sdks/convert/test/converter.test.ts', 'sdks/convert/src/render/render.ts', 'sdks/react-native/record/src/webview.tsx', 'sdks/react-native/record/app.plugin.js', 'apps/ios/A.swift', 'sdks/convert/README.md', 'sdks/android/record/api/record.api', 'sdks/flutter/rrmobile_record/assets/rrmobile_flutter.js'])
    assert.equal(isSource(file), false, file)
})

test('lines are counted as wc -l does, with a last line that does not end', () => {
  assert.deepEqual(['', 'a', 'a\n', 'a\nb', 'a\nb\n', '\n'].map(lineCount), [0, 1, 1, 2, 2, 1])
})

test('a new file stops at the limit', () => {
  assert.deepEqual(levels({ a: LIMIT, b: LIMIT + 1 }, {}), [['error', 'b']])
})

test('a frozen file may not grow, may stay, and is to be lowered when it is shorter', () => {
  assert.deepEqual(levels({ a: 901, b: 900, c: 899, d: 10 }, { a: 900, b: 900, c: 900, d: 900 }), [['error', 'a'], ['warning', 'c'], ['warning', 'd']])
})

test('a file that is gone may not stay in the list', () => {
  assert.equal(levels({}, { a: 900 })[0][0], 'error')
})

test('lowering never raises a length and never adds a file', () => {
  const lengths = new Map(Object.entries({ grown: 950, shorter: 700, short: LIMIT, fresh: 999 }))
  assert.deepEqual(lowered(lengths, { grown: 900, shorter: 900, short: 900, gone: 900 }), { grown: 900, shorter: 700 })
})

test('the list holds only files over the limit, in order', () => {
  const frozen = readFrozen()
  assert.deepEqual(Object.keys(frozen), Object.keys(frozen).sort())
  for (const [file, lines] of Object.entries(frozen)) assert.ok(lines > LIMIT && isSource(file), file)
})
