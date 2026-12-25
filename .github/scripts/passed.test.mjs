// node --test .github/scripts/passed.test.mjs
import assert from 'node:assert/strict'
import test from 'node:test'
import { judge } from './passed.mjs'

const GAVE_UP = 'The job was not acquired by Runner of type hosted even after multiple attempts'
const ran = (name, conclusion, labels = ['ubuntu-24.04']) => ({
  name, conclusion, labels, status: 'completed', runner_name: 'GitHub Actions 1', steps: [{}],
})
const neverRan = (name, labels) => ({ name, labels, conclusion: 'cancelled', status: 'completed', runner_name: '', steps: [] })
const names = (jobs) => jobs.map((job) => job.name)
const judged = async (jobs, notes = [GAVE_UP]) => {
  const { wrong, letGo } = await judge([ran('What changed', 'success'), ...jobs], async () => notes)
  return { wrong: names(wrong), letGo: names(letGo) }
}

test('jobs that passed or were not needed are fine, and the job itself does not count', async () => {
  const self = { ...ran('Tests passed', null), status: 'in_progress' }
  assert.deepEqual(await judged([ran('Android', 'success'), ran('iOS', 'skipped', []), self]), { wrong: [], letGo: [] })
})

test('a Mac job that GitHub never started is let go', async () => {
  assert.deepEqual(await judged([neverRan('iOS', ['macos-26'])]), { wrong: [], letGo: ['iOS'] })
})

test('a Mac job that started has to pass', async () => {
  for (const conclusion of ['failure', 'cancelled', 'timed_out'])
    assert.deepEqual(await judged([ran('iOS', conclusion, ['macos-26'])]), { wrong: ['iOS'], letGo: [] }, conclusion)
})

test('a Mac job that is still waiting or running is not let go', async () => {
  for (const status of ['queued', 'in_progress'])
    assert.deepEqual(await judged([{ ...neverRan('iOS', ['macos-26']), status, conclusion: null }]), { wrong: ['iOS'], letGo: [] }, status)
})

test('a Mac job that someone cancelled before it started is not let go', async () => {
  assert.deepEqual(await judged([neverRan('iOS', ['macos-26'])], ['The run was canceled by @someone.']), { wrong: ['iOS'], letGo: [] })
})

test('a job for another machine that never started stops the pull request', async () => {
  assert.deepEqual(await judged([neverRan('Android', ['ubuntu-24.04'])]), { wrong: ['Android'], letGo: [] })
})

test('one Mac job that failed is not hidden by one that never started', async () => {
  const jobs = [neverRan('iOS', ['macos-26']), ran('KMP', 'failure', ['macos-26'])]
  assert.deepEqual(await judged(jobs), { wrong: ['KMP'], letGo: ['iOS'] })
})

test('a run with no other job is not taken as passed', async () => {
  assert.equal((await judge([ran('Tests passed', null)], async () => [])).others, 0)
})
