// node --test .github/scripts/notices.test.mjs
import assert from 'node:assert/strict'
import test from 'node:test'
import { group, issueFor, keyOf, withoutIssue } from './notices.mjs'

const GRADLE = { level: 'notice', title: 'Out-of-date Gradle version', message: 'Gradle 9.6.0 is out of date.' }
const shown = (note, at = '2026-12-20T10:00:00Z', job = 'Unit tests') => ({
  ...note, at, job, workflow: 'android-sdk', url: `https://github.com/o/r/runs/${job.length}`,
})
const OLD_NODE = { level: 'warning', title: '', message: 'Node.js 20 actions are deprecated.' }
const slow = (seconds) => ({ level: 'warning', title: '', message: `Slow: LookTests/testA() took ${seconds} seconds, more than 10` })
const issue = (notice, more) => ({ body: issueFor(notice, 7).body, state: 'open', state_reason: null, closed_at: null, ...more })

test('a notice shown on many jobs is one, and the one on the most jobs is first', () => {
  const notices = group([shown(OLD_NODE), shown(GRADLE), shown(GRADLE, '2026-12-22T10:00:00Z', 'Lint')])
  assert.deepEqual(notices.map((notice) => notice.places.length), [2, 1])
  assert.deepEqual(notices[0].places.map((place) => place.job), ['Lint', 'Unit tests'])
})

test('how long something took does not make it another notice, and a version does', () => {
  assert.equal(group([shown(slow(12.5)), shown(slow(60))]).length, 1)
  assert.notEqual(keyOf('Gradle 9.6.0 is out of date.'), keyOf('Gradle 9.9.4 is out of date.'))
  assert.notEqual(keyOf(slow(12).message), keyOf(slow(12).message.replace('testA', 'testB')))
})

test('something that took long only once is the machine, and is left out', () => {
  assert.deepEqual(group([shown(slow(10.9)), shown({ ...slow(11), message: slow(11).message.replace('testA', 'testB') })]), [])
})

test('what failed, what is empty and what only GitHub can change are left out', () => {
  const left = [
    { level: 'failure', title: '', message: 'Process completed with exit code 1.' },
    { level: 'warning', title: null, message: ' ' },
    { level: 'notice', title: '', message: 'Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times.' },
    { level: 'warning', title: '', message: 'iOS SDK did not run: GitHub had no Mac free. Run the failed jobs again to test it.' },
  ]
  assert.deepEqual(group(left.map((note) => shown(note))), [])
})

test('a notice with an open issue gets no second one, and one without gets one', () => {
  const notices = group([shown(GRADLE), shown(OLD_NODE)])
  assert.deepEqual(withoutIssue(notices, []), notices)
  assert.deepEqual(withoutIssue(notices, [issue(notices[0])]), [notices[1]])
  assert.deepEqual(withoutIssue(notices, [{ body: null, state: 'open' }]), notices)
})

test('after an issue was completed, only a later run opens a new one', () => {
  const notices = group([shown(GRADLE, '2026-12-20T10:00:00Z')])
  const done = (closed_at) => issue(notices[0], { state: 'closed', state_reason: 'completed', closed_at })
  assert.deepEqual(withoutIssue(notices, [done('2026-12-21T00:00:00Z')]), [])
  assert.deepEqual(withoutIssue(notices, [done('2026-12-19T00:00:00Z')]), notices)
  assert.deepEqual(withoutIssue(notices, [done('2026-12-19T00:00:00Z'), done('2026-12-21T00:00:00Z')]), [])
})

test('an issue closed as not planned is never opened again', () => {
  const notices = group([shown(GRADLE)])
  const refused = issue(notices[0], { state: 'closed', state_reason: 'not_planned', closed_at: '2026-12-01T00:00:00Z' })
  assert.deepEqual(withoutIssue(notices, [refused]), [])
})

test('the issue names the notice, links to the latest jobs and keeps its text apart', () => {
  const many = [1, 2, 3, 4, 5, 6, 7].map((day) => shown(GRADLE, `2026-12-0${day}T10:00:00Z`))
  const { title, body, labels } = issueFor(group(many)[0], 7)
  assert.equal(title, 'CI notice: Out-of-date Gradle version')
  assert.deepEqual(labels, ['ci-notice'])
  assert.match(body, /on 7 jobs of `main` in the last 7 days/)
  assert.equal(body.match(/^- \[/gm).length, 5)
  assert.ok(body.includes('2026-12-07') && !body.includes('2026-12-02'))

  const odd = issueFor(group([shown({ level: 'warning', title: '', message: `@someone ${'x'.repeat(200)}\n\`\`\`\nout` })])[0], 7)
  assert.ok(odd.title.length < 120 && !odd.title.includes('\n'))
  assert.match(odd.body, /^````text$/m)
})
