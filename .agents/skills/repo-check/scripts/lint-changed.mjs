#!/usr/bin/env node
// Runs the linters and formatters CI runs, on the changed files only. No dependencies; runs with
// plain Node 20 or newer.
//
//   node .agents/skills/repo-check/scripts/lint-changed.mjs            what differs from main, with what is not committed
//   node .agents/skills/repo-check/scripts/lint-changed.mjs --staged   what is staged, as .githooks/pre-commit asks for
//   node .agents/skills/repo-check/scripts/lint-changed.mjs --fix      lays the files out, and fixes what a tool can
//
// Each tool reads the files as they are on disk. A tool that is not installed is named and passed over,
// since nobody has the tools of every platform. CI reads all files, so what a change does to a file it
// does not touch shows there.

import { execFileSync, spawn } from 'node:child_process'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')
const at = (...parts) => path.join(root, ...parts)

/** The files each tool of CI reads, by the folder it runs in. A tool with no file has no entry. */
export function groups(files) {
  const found = { gradle: {}, nativeKotlin: [], functions: [], swift: [], clang: [], dartFormat: {}, dartAnalyze: {}, eslint: {}, prettier: {} }
  const add = (group, folder, file) => (group[folder] ??= []).push(file)
  for (const file of files) {
    const sdk = file.match(/^(sdks\/(?:android|kmp))\/.+\.kts?$/)
    if (sdk) add(found.gradle, sdk[1], file)

    if (/^sdks\/(flutter|react-native)\/.+\.kts?$/.test(file)) found.nativeKotlin.push(file)
    if (/^sdks\/.+\/src\/.+\.kt$/.test(file)) found.functions.push(file)

    if (file === 'Package.swift' || /^sdks\/(ios|flutter|react-native)\/.+\.swift$/.test(file)) found.swift.push(file)
    if (/^sdks\/react-native\/.+\.(h|mm)$/.test(file)) found.clang.push(file)

    const dart = file.match(/^(sdks\/flutter\/rrmobile_\w+|apps\/flutter)\/(.+\.dart)$/)
    if (dart) {
      add(found.dartAnalyze, dart[1], dart[2])
      if (dart[1] !== 'apps/flutter' && /^(lib|test|example)\//.test(dart[2])) add(found.dartFormat, dart[1], dart[2])
    }

    const script = file.match(/^(sdks\/(?:convert|react-native))\/(.+\.(?:[cm]?js|[cm]?ts|tsx))$/)
    if (script) {
      const [, folder, name] = script
      add(found.eslint, folder, name)
      const laidOut = folder === 'sdks/convert' ? /^(eslint\.config\.js$|(scripts|src|test)\/)/ : /^(eslint\.config\.js$|record\/app\.plugin\.js$|(record|upload)\/(src|test)\/)/
      if (laidOut.test(name)) add(found.prettier, folder, name)
    }

    const app = file.match(/^(apps\/(?:collector-service|website))\/((?:eslint\.config|vite\.config|scripts\/.+|src\/.+|test\/.+|public\/[^/]+)\.(?:[cm]?js|[cm]?ts|tsx|css))$/)
    if (app) {
      const [, folder, name] = app
      if (!name.endsWith('.css')) add(found.eslint, folder, name)
      add(found.prettier, folder, name)
    }
  }
  return found
}

const git = (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8' })
const names = (text) => text.split('\0').filter(Boolean)
const DIFF = ['diff', '--name-only', '-z', '--diff-filter=ACMR']

function changedFiles(staged) {
  if (staged) return names(git(...DIFF, '--cached'))
  const base = ['origin/main', 'main'].find((ref) => {
    try {
      return git('rev-parse', '--verify', '--quiet', `${ref}^{commit}`)
    } catch {
      return false
    }
  })
  const since = base ? git('merge-base', base, 'HEAD').trim() : 'HEAD'
  return [...new Set([...names(git(...DIFF, since)), ...names(git('ls-files', '-z', '--others', '--exclude-standard'))])]
}

// ------------------------------------------------------------ the tools ----

/** The lines of Gradle's output that name a place in a file, or all of it when none does, as when a build script is broken. */
export function gradleFindings(output) {
  const lines = output.split('\n').filter((line) => /\.kts?:\d+:\d+:? /.test(line))
  return lines.length > 0 ? [...new Set(lines.map((line) => line.trim().replace(/^e: /, '').replace(`${root}/`, '')))].join('\n') : output
}

const firstFolder = (...folders) => folders.find((folder) => folder && fs.existsSync(folder))

const javaHome = () => firstFolder(process.env.JAVA_HOME, '/Applications/Android Studio.app/Contents/jbr/Contents/Home')

/** What Gradle needs to build an SDK, or null. Android Studio brings both. */
function gradleSetup(folder) {
  const JAVA_HOME = javaHome()
  const ANDROID_HOME = firstFolder(process.env.ANDROID_HOME, process.env.ANDROID_SDK_ROOT, path.join(os.homedir(), 'Library/Android/sdk'), '/Library/Android/sdk', path.join(os.homedir(), 'Android/Sdk'))
  if (!JAVA_HOME || !(ANDROID_HOME || fs.existsSync(at(folder, 'local.properties')))) return null
  return { JAVA_HOME, ...(ANDROID_HOME && { ANDROID_HOME }) }
}

/** The Xcode CI uses. Another version lays some lines out in another way, and CI would then fail. */
function xcodeSetup() {
  const wanted = fs.readFileSync(at('.github/workflows/ios-tests.yml'), 'utf8').match(/DEVELOPER_DIR: (\S*Xcode_([\d.]+)\.app\S*)/)
  const version = wanted?.[2]
  const fits = (folder) => {
    try {
      const said = execFileSync('xcodebuild', ['-version'], { encoding: 'utf8', env: { ...process.env, DEVELOPER_DIR: folder }, stdio: ['ignore', 'pipe', 'ignore'] })
      return said.split('\n')[0] === `Xcode ${version}`
    } catch {
      return false
    }
  }
  const folder = [wanted?.[1], process.env.DEVELOPER_DIR, '/Applications/Xcode.app/Contents/Developer'].find((one) => one && fs.existsSync(one) && fits(one))
  return { version, env: folder && { DEVELOPER_DIR: folder } }
}

/** The commands for the changed files: `run` is a list of commands, one after the other. */
function jobs(found, fix) {
  const list = []
  const bin = (name) => at('node_modules/.bin', name)

  for (const [folder, files] of Object.entries(found.gradle)) {
    const env = gradleSetup(folder)
    const tasks = fix ? ['ktlintFormat', 'detekt'] : ['ktlintCheck', 'detekt']
    const only = `-PlintFiles=${files.map((file) => at(file)).join(path.delimiter)}`
    list.push({ name: `ktlint and detekt, ${folder}`, count: files.length, cwd: folder, env, missing: env ? null : 'a JDK and the Android SDK', run: [['./gradlew', ...tasks, '--continue', '--console=plain', only]], says: gradleFindings })
  }

  if (found.nativeKotlin.length > 0) {
    // Reads the code and builds nothing, so it needs no Android SDK.
    const JAVA_HOME = javaHome()
    const tasks = fix ? ['ktlintFormat', 'detekt'] : ['ktlintCheck', 'detekt']
    const only = `-PlintFiles=${found.nativeKotlin.map((file) => at(file)).join(path.delimiter)}`
    const run = [[at('sdks/android/gradlew'), '-p', at('.agents/skills/repo-check/kotlin'), ...tasks, '--continue', '--console=plain', only]]
    list.push({ name: 'ktlint and detekt, sdks/flutter and sdks/react-native', count: found.nativeKotlin.length, cwd: '.', env: { JAVA_HOME }, missing: JAVA_HOME ? null : 'a JDK', run, says: gradleFindings })
  }

  if (found.functions.length > 0) {
    const JAVA_HOME = javaHome()
    const run = [['node', at('.agents/skills/repo-check/scripts/complex-functions.mjs'), ...found.functions]]
    list.push({ name: 'the size of the functions, Kotlin', count: found.functions.length, cwd: '.', env: { JAVA_HOME }, missing: JAVA_HOME ? null : 'a JDK', run })
  }

  const { version, env } = found.swift.length + found.clang.length > 0 ? xcodeSetup() : {}
  const xcode = { cwd: '.', env, missing: env ? null : `Xcode ${version}` }
  if (found.swift.length > 0) {
    const check = ['xcrun', 'swift-format', 'lint', '--strict', '--parallel', ...found.swift]
    const format = ['xcrun', 'swift-format', 'format', '--in-place', '--parallel', ...found.swift]
    list.push({ name: 'swift-format', count: found.swift.length, ...xcode, run: fix ? [format, check] : [check] })
  }
  if (found.clang.length > 0) {
    const run = [['xcrun', 'clang-format', ...(fix ? ['-i'] : ['--dry-run', '--Werror']), ...found.clang]]
    list.push({ name: 'clang-format, sdks/react-native', count: found.clang.length, ...xcode, run })
  }

  for (const folder of Object.keys(found.dartAnalyze)) {
    const laidOut = found.dartFormat[folder] ?? []
    const format = fix ? ['fvm', 'dart', 'format', ...laidOut] : ['fvm', 'dart', 'format', '--output=none', '--set-exit-if-changed', ...laidOut]
    const analyze = ['fvm', 'flutter', 'analyze', '--no-pub', ...found.dartAnalyze[folder]]
    const ready = fs.existsSync(at(folder, '.dart_tool/package_config.json'))
    list.push({ name: `dart format and flutter analyze, ${folder}`, count: found.dartAnalyze[folder].length, cwd: folder, missing: ready ? null : `the packages of ${folder} (fvm flutter pub get)`, run: laidOut.length > 0 ? [format, analyze] : [analyze] })
  }

  for (const folder of new Set([...Object.keys(found.eslint), ...Object.keys(found.prettier)])) {
    const scripts = found.eslint[folder] ?? []
    const laidOut = found.prettier[folder] ?? []
    const lint = [bin('eslint'), '--no-warn-ignored', ...(fix ? ['--fix'] : []), ...scripts]
    const format = [bin('prettier'), fix ? '--write' : '--check', '--log-level', 'warn', ...laidOut]
    list.push({ name: `ESLint and Prettier, ${folder}`, count: new Set([...scripts, ...laidOut]).size, cwd: folder, missing: fs.existsSync(bin('eslint')) ? null : 'the packages of this repo (pnpm install)', run: [...(scripts.length > 0 ? [lint] : []), ...(laidOut.length > 0 ? [format] : [])] })
  }
  return list
}

// Git tells a hook where the repo is in variables such as GIT_DIR. Flutter asks git about its own folder,
// and would be told about this repo.
const cleanEnv = Object.fromEntries(Object.entries(process.env).filter(([name]) => !name.startsWith('GIT_')))

function command([program, ...args], { cwd, env }) {
  return new Promise((resolve) => {
    let output = ''
    const child = spawn(program, args, { cwd: at(cwd), env: { ...cleanEnv, ...env }, stdio: ['ignore', 'pipe', 'pipe'] })
    child.stdout.on('data', (data) => (output += data))
    child.stderr.on('data', (data) => (output += data))
    child.on('error', (error) => resolve({ missing: error.code === 'ENOENT' ? path.basename(program) : null, failed: true, output: String(error) }))
    child.on('close', (code) => resolve({ failed: code !== 0, output }))
  })
}

async function runJob(job) {
  if (job.missing) return { job, missing: job.missing }
  const results = []
  for (const one of job.run) results.push(await command(one, job))
  const missing = results.find((result) => result.missing)?.missing
  if (missing) return { job, missing }
  return { job, failed: results.some((result) => result.failed), output: results.filter((result) => result.failed).map((result) => (job.says ?? String)(result.output).trim()).join('\n') }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const fix = process.argv.includes('--fix')
  const list = jobs(groups(changedFiles(process.argv.includes('--staged'))), fix)
  const results = await Promise.all(list.map(runJob))
  for (const { job, missing, failed, output } of results) {
    const files = `${job.count} ${job.count === 1 ? 'file' : 'files'}`
    if (missing) console.log(`lint: ${job.name}: not checked here, CI does. It needs ${missing}.`)
    else console.log(`lint: ${job.name}: ${failed ? 'FAILED' : 'ok'}, ${files}`)
    if (failed) console.log(`\n${output}\n`)
  }
  if (list.length === 0) console.log('lint: no changed file has a linter.')
  if (results.some((result) => result.failed)) {
    console.log(fix ? 'lint: what is left has to be fixed by hand.' : 'lint: `pnpm lint:changed --fix` lays the files out and fixes what a tool can.')
    process.exit(1)
  }
}
