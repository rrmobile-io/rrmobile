#!/usr/bin/env node
// Reads the notices and warnings GitHub shows on the runs of `main`, such as "Gradle 9.6.0 is out of
// date", and opens an issue for each one that has none (.github/workflows/ci-notices.yml). No
// dependencies; runs with plain Node 20 or newer.
//
//   GITHUB_REPOSITORY=<owner>/<repo> GITHUB_TOKEN=$(gh auth token) node .github/scripts/notices.mjs
//
// This only prints what it would open. `--open` opens it, and `--days 14` looks further back than a week.

import { createHash } from 'node:crypto'
import { appendFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

export const LABEL = 'ci-notice'
/** One look opens no more than this. The rest is printed, and waits for the next look. */
export const MOST = 10
/** How many of the jobs that show a notice its issue links to. */
const LINKS = 5

/** Notices nobody here can do anything about. */
const IGNORED = [
  // GitHub is short of machines.
  /capacity constraints/i,
  /not acquired by Runner/i,
  // passed.mjs says so when a Mac job never ran.
  /GitHub had no Mac free/,
]

/** How long something took. */
const TIME = /\d+(\.\d+)?(?=\s*(ms|s|seconds?|minutes?)\b)/g

const textOf = (note) => [note.title, note.message].map((part) => (part ?? '').trim()).filter(Boolean).join('\n')

/** The same for a notice each time it is shown, also when it holds how long something took. */
export function keyOf(text) {
  const steady = text.replace(TIME, 'N').replace(/\s+/g, ' ')
  return createHash('sha256').update(steady).digest('hex').slice(0, 12)
}

/**
 * The notices, the one on the most jobs first. `shown` has an entry for each time GitHub showed one:
 * `{ level, title, message, job, workflow, url, at }`. What failed is left out: it is seen where it failed.
 * So is something that took long only once: GitHub's machines are not equally fast.
 */
export function group(shown) {
  const found = new Map()
  for (const note of shown) {
    const text = textOf(note)
    if (!['notice', 'warning'].includes(note.level) || !text || IGNORED.some((pattern) => pattern.test(text))) continue
    const key = keyOf(text)
    if (!found.has(key)) found.set(key, { key, text, title: note.title?.trim(), places: [] })
    found.get(key).places.push(note)
  }
  const notices = [...found.values()].filter(({ text, places }) => places.length > 1 || text.search(TIME) < 0)
  for (const notice of notices) notice.places.sort((a, b) => b.at.localeCompare(a.at))
  return notices.sort((a, b) => b.places.length - a.places.length)
}

/**
 * The notices that need an issue. One that is open is enough. After it was closed as done, a notice needs
 * a new one only when a later run shows it. Closed in any other way, such as "not planned", it is never
 * opened again.
 */
export function withoutIssue(notices, issues) {
  return notices.filter(({ key, places }) => {
    const own = issues.filter((issue) => issue.body?.includes(marker(key)))
    if (own.some((issue) => issue.state === 'open' || issue.state_reason !== 'completed')) return false
    return own.every((issue) => places.some((place) => place.at > issue.closed_at))
  })
}

const marker = (key) => `<!-- ${LABEL}: ${key} -->`

export function issueFor({ key, text, title, places }, days) {
  const line = (title || text).split('\n')[0]
  const ticks = Math.max(2, ...(text.match(/`+/g) ?? []).map((run) => run.length))
  const fence = '`'.repeat(ticks + 1)
  const jobs = places.length === 1 ? '1 job' : `${places.length} jobs`
  return {
    title: `CI notice: ${line.length > 100 ? `${line.slice(0, 99)}…` : line}`,
    labels: [LABEL],
    body: [
      `GitHub showed this on ${jobs} of \`main\` in the last ${days} days:`,
      '',
      `${fence}text`,
      text,
      fence,
      '',
      places.length > LINKS ? `The latest ${LINKS}:` : 'Where:',
      '',
      ...places.slice(0, LINKS).map((place) => `- [${place.workflow} / ${place.job}](${place.url}), ${place.at.slice(0, 10)}`),
      '',
      'Close this as completed when it is fixed: a new issue is opened if the notice comes back. Close it as not planned to never hear of it again.',
      '',
      marker(key),
    ].join('\n'),
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { GITHUB_API_URL = 'https://api.github.com', GITHUB_REPOSITORY, GITHUB_STEP_SUMMARY, GITHUB_TOKEN } = process.env
  if (!GITHUB_REPOSITORY || !GITHUB_TOKEN) throw new Error('GITHUB_REPOSITORY and GITHUB_TOKEN are needed.')
  const open = process.argv.includes('--open')
  const days = process.argv.includes('--days') ? Number(process.argv[process.argv.indexOf('--days') + 1]) : 7
  if (!Number.isInteger(days) || days < 1) throw new Error('--days takes a whole number of days.')

  const call = async (path, body) => {
    const response = await fetch(`${GITHUB_API_URL}/repos/${GITHUB_REPOSITORY}/${path}`, {
      method: body ? 'POST' : 'GET',
      headers: { accept: 'application/vnd.github+json', authorization: `Bearer ${GITHUB_TOKEN}` },
      body: body && JSON.stringify(body),
      signal: AbortSignal.timeout(30_000),
    })
    if (!response.ok) throw new Error(`GitHub answered ${response.status} for ${path}.`)
    return response.json()
  }
  /** Every page of a list, which GitHub gives as it is or under `name`. */
  const all = async (path, name) => {
    const found = []
    for (let page = 1; ; page++) {
      const answer = await call(`${path}${path.includes('?') ? '&' : '?'}per_page=100&page=${page}`)
      const items = name ? answer[name] : answer
      found.push(...items)
      if (items.length < 100) return found
    }
  }
  /** `work` on each item, a few at a time. */
  const each = async (items, work) => {
    const results = []
    for (let i = 0; i < items.length; i += 8) results.push(...(await Promise.all(items.slice(i, i + 8).map(work))))
    return results.flat()
  }

  const since = new Date(Date.now() - days * 86_400_000).toISOString().slice(0, 19) + 'Z'
  // A pull request from a fork can have a branch named main too. Its runs do not count.
  const runs = (await all(`actions/runs?branch=main&status=completed&created=${encodeURIComponent(`>=${since}`)}`, 'workflow_runs')).filter(
    (run) => !run.event.startsWith('pull_request') && run.head_repository?.full_name === GITHUB_REPOSITORY,
  )
  const jobs = await each(runs, async (run) =>
    (await all(`check-suites/${run.check_suite_id}/check-runs`, 'check_runs'))
      .filter((job) => job.output.annotations_count > 0)
      .map((job) => ({ id: job.id, job: job.name, url: job.html_url, workflow: run.name, at: run.created_at })),
  )
  const shown = await each(jobs, async ({ id, ...place }) =>
    (await all(`check-runs/${id}/annotations`)).map((note) => ({
      ...place,
      level: note.annotation_level,
      title: note.title,
      message: note.message,
    })),
  )

  const notices = group(shown)
  const fresh = withoutIssue(notices, await all(`issues?labels=${LABEL}&state=all`))
  const say = (line) => {
    console.log(line)
    if (GITHUB_STEP_SUMMARY) appendFileSync(GITHUB_STEP_SUMMARY, `${line}\n`)
  }
  say(`${runs.length} runs of main in ${days} days show ${notices.length} notices; ${fresh.length} have no issue.`)
  if (open && fresh.length > 0 && !(await all('labels')).some((label) => label.name === LABEL)) {
    await call('labels', { name: LABEL, color: 'fbca04', description: 'A notice GitHub shows on the runs of main' })
  }
  for (const notice of fresh.slice(0, MOST)) {
    const issue = issueFor(notice, days)
    if (open) say(`- opened ${(await call('issues', issue)).html_url}`)
    else say(`\n${issue.title}\n\n${issue.body}`)
  }
  if (fresh.length > MOST) say(`- ${fresh.length - MOST} more wait for the next look.`)
}
