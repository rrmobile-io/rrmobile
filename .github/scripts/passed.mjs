#!/usr/bin/env node
// Decides the job "Tests passed" of .github/workflows/pull-request.yml: reads how every other job of
// the run ended, and exits with 1 unless each one passed or was skipped because the pull request does
// not need it. No dependencies; runs with plain Node 20 or newer.
//
// One thing is let go, with a warning: a job for a Mac that GitHub never started, because it had no Mac
// free and gave up. A Mac job that did start has to pass like any other. The result GitHub gives in
// `needs` cannot tell these apart, and said nothing was wrong when three such jobs had not run, so the
// jobs are read from GitHub's API.

import { appendFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

const SELF = 'Tests passed'
/** What GitHub writes on a job that it never found a machine for. */
const NO_RUNNER = /^The job was not acquired by Runner/

const isMac = (job) => job.labels.some((label) => label.startsWith('macos'))
const neverStarted = (job) => !job.runner_name && job.steps.length === 0

/**
 * The jobs that stop the pull request, and the Mac jobs that never ran.
 * `notesOf` gives the messages GitHub wrote on a job.
 */
export async function judge(jobs, notesOf) {
  const wrong = []
  const letGo = []
  const others = jobs.filter((job) => job.name !== SELF)
  for (const job of others) {
    if (job.status === 'completed' && ['success', 'skipped'].includes(job.conclusion)) continue
    const gaveUp =
      job.status === 'completed' && isMac(job) && neverStarted(job) && (await notesOf(job)).some((note) => NO_RUNNER.test(note))
    ;(gaveUp ? letGo : wrong).push(job)
  }
  return { wrong, letGo, others: others.length }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { GITHUB_API_URL = 'https://api.github.com', GITHUB_REPOSITORY, GITHUB_RUN_ID, GITHUB_STEP_SUMMARY, GITHUB_TOKEN } = process.env
  const get = async (path) => {
    const response = await fetch(`${GITHUB_API_URL}/repos/${GITHUB_REPOSITORY}/${path}`, {
      headers: { accept: 'application/vnd.github+json', authorization: `Bearer ${GITHUB_TOKEN}` },
      signal: AbortSignal.timeout(30_000),
    })
    if (!response.ok) throw new Error(`GitHub answered ${response.status} for ${path}.`)
    return response.json()
  }

  const jobs = []
  for (let page = 1; ; page++) {
    const found = await get(`actions/runs/${GITHUB_RUN_ID}/jobs?filter=latest&per_page=100&page=${page}`)
    jobs.push(...found.jobs)
    if (found.jobs.length === 0 || jobs.length >= found.total_count) break
  }
  const { wrong, letGo, others } = await judge(jobs, async (job) =>
    (await get(`check-runs/${job.id}/annotations`)).map((note) => note.message ?? ''),
  )

  for (const job of letGo) {
    const text = `${job.name} did not run: GitHub had no Mac free. Run the failed jobs again to test it.`
    console.log(`::warning::${text}`)
    if (GITHUB_STEP_SUMMARY) appendFileSync(GITHUB_STEP_SUMMARY, `- ${text}\n`)
  }
  for (const job of wrong) console.log(`::error::${job.name}: ${job.conclusion ?? job.status}`)
  if (others === 0) console.log('::error::GitHub listed no jobs for this run.')
  if (wrong.length > 0 || others === 0) process.exit(1)
  console.log(`${others - letGo.length} jobs passed or were not needed, ${letGo.length} did not run.`)
}
