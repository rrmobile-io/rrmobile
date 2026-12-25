// node --test .agents/skills/repo-check/scripts/title.test.mjs
import assert from 'node:assert/strict'
import test from 'node:test'
import { isGits, problem } from './title.mjs'

test('titles that are right', () => {
  for (const title of [
    'feat(kmp): a BOM for the artifacts',
    'fix(android,ios): keep the scroll position of a nested list',
    'feat(convert)!: rename the plugin',
    'ci: run every test on a pull request',
    'chore(react-native): release 0.2.2',
  ])
    assert.equal(problem(title), null, title)
})

test('titles that are wrong', () => {
  for (const title of [
    'Android 0.2.1: a shrunk release build works',
    'feature(ios): a marker',
    'fix(swift): a marker',
    'fix(): a marker',
    'fix(android, ios): a marker',
    'fix:no space',
    'fix(ios): a marker.',
    'fix(ios):  two spaces',
    '',
  ])
    assert.notEqual(problem(title), null, title)
})

test("git's own titles stay as they are", () => {
  for (const title of ["Merge branch 'main'", 'Revert "fix(ios): a marker"', 'fixup! fix(ios): a marker']) assert.ok(isGits(title), title)
})
