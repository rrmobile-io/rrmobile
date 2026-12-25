// node --test .github/scripts/changed.test.mjs
import assert from 'node:assert/strict'
import fs from 'node:fs'
import test from 'node:test'
import { calledBy, matches, pathsOf } from './changed.mjs'

const workflow = (name) => fs.readFileSync(new URL(`../workflows/${name}.yml`, import.meta.url), 'utf8')

test('a pattern that begins with ! takes back what an earlier one matched', () => {
  const paths = ['Package.swift', 'sdks/ios/**', '!sdks/ios/**/*.md']
  assert.equal(matches('sdks/ios/Sources/A.swift', paths), true)
  assert.equal(matches('sdks/ios/.swiftformat', paths), true)
  assert.equal(matches('Package.swift', paths), true)
  assert.equal(matches('apps/ios/Package.swift', paths), false)
  assert.equal(matches('sdks/ios/README.md', paths), false)
  assert.equal(matches('sdks/ios/docs/a.md', paths), false)
})

test('** crosses folders and * does not', () => {
  assert.equal(matches('sdks/ios/Sources/RRMobileRecord/Face.swift', ['sdks/ios/Sources/**/Face.swift']), true)
  assert.equal(matches('a/b/c.ts', ['a/*.ts']), false)
})

test('every workflow a pull request calls can be called, and says which paths it is about', () => {
  const names = calledBy(workflow('pull-request'))
  assert.ok(names.length > 0)
  for (const name of names) {
    assert.match(workflow(name), /^ {2}workflow_call:$/m, name)
    assert.ok(pathsOf(workflow(name)).includes(`.github/workflows/${name}.yml`), name)
  }
})

test('the Mac job of Kotlin Multiplatform runs for every change that the SDK or the app runs for', () => {
  const ios = pathsOf(workflow('kmp-ios'))
  for (const name of ['kmp-sdk', 'kmp-app']) {
    const missing = pathsOf(workflow(name)).filter(
      (path) => path !== `.github/workflows/${name}.yml` && !ios.includes(path) && !matches(path, ios),
    )
    assert.deepEqual(missing, [], name)
  }
})

test('the gate waits for every workflow it calls', () => {
  const text = workflow('pull-request')
  const jobs = [...text.matchAll(/^ {2}([\w-]+):\n(?: {4}.*\n)*? {4}uses: \.\//gm)].map((m) => m[1])
  const needs = text.match(/^ {2}passed:\n(?: {4}.*\n)*? {4}needs: \[([^\]]+)\]/m)[1].split(',').map((n) => n.trim())
  assert.deepEqual(needs.sort(), ['changes', ...jobs].sort())
})
