#!/usr/bin/env node
// The version of each SDK, of the converter and of local-replay: every place it is written, and the one command that
// changes them all. No dependencies; runs with plain Node 20 or newer.
//
//   node .agents/skills/release-version/scripts/version.mjs                    what each one carries
//   node .agents/skills/release-version/scripts/version.mjs android 0.2.1      give one a new version
//   node .agents/skills/release-version/scripts/version.mjs --tag android-v0.2.1   check a release tag
//   node .agents/skills/release-version/scripts/version.mjs --notes android-v0.2.1 what changed in it
//
// The repo check (../../repo-check/scripts/check.mjs) fails when two places disagree, or when a place
// listed here is gone. When a version is written in a new place, add the place here.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')

/** A version in `file`: the one that follows `before`, a regular expression that matches once. */
const at = (file, before) => ({ file, pattern: new RegExp(`(?<=${before})\\d+\\.\\d+\\.\\d+(?![\\w-]|\\.\\w)`, 'gm') })

const lockedPackage = (file, name) => at(file, `^  ${name}:\\n(?:    .*\\n)*?    version: "`)
/** A cell of the version table in the guide's overview: 1 is the SDK's own version, 2 its Android SDK, 3 its iOS SDK. */
const cell = (sdk, column) => at('specs/guide/index.md', `^\\| ${sdk} +(?:\\| +[\\d.]+ +){${column - 1}}\\| +`)
const yarnConverter = (file) => at(file, '^"@rrmobile/convert@[^\\n]*:\\n  version "')

// `tag`     what a release tag has in front of the version.
// `places`  where its own version is written. The first is the one the others are compared with.
// `pins`    the native SDKs it is released with. A new version pins what this repo has at that time.
// `byHand`  what it needs of the converter. A person changes it, because the new one has to be tested
//           first, and in Flutter because the file's hash stands beside it.
// `changelogs`  where what changed is written. A pull request adds to the section `Unreleased`, at the
//           top, and a new version gives that section its number.
// `docs`    where the published docs name the version, such as the line an app copies to install it.
// `guide`   its pages for developers. They may say that something comes in the next release only while
//           the changelog has something under `Unreleased`.
// `shipped`  the files an app gets. A change to one usually belongs in the changelog.
const COMPONENTS = {
  android: {
    tag: 'android-v',
    // Gradle writes it into the code.
    places: [at('sdks/android/gradle.properties', '^VERSION_NAME=')],
    changelogs: ['sdks/android/CHANGELOG.md'],
    docs: [
      at('specs/guide/android/install.md', '^    implementation\\("io\\.rrmobile\\.android:record:'),
      at('specs/guide/android/install.md', '^    implementation\\("io\\.rrmobile\\.android:record-compose:'),
      at('specs/guide/android/install.md', '^    implementation\\("io\\.rrmobile\\.android:upload:'),
      at('specs/guide/android/install.md', 'platform\\("io\\.rrmobile\\.android:bom:'),
      cell('Android', 1),
      at('README.md', '^implementation\\("io\\.rrmobile\\.android:record-compose:'),
      at('README.md', '^implementation\\("io\\.rrmobile\\.android:upload:'),
      at('specs/guide/android/api.md', '^description: .* Android SDK '),
      at('specs/guide/android/api.md', '^The public API of the Android SDK '),
    ],
    guide: 'specs/guide/android',
    shipped: /^sdks\/android\/(record|record-compose|upload)\/(src\/main\/|consumer-rules\.pro$)/,
  },
  ios: {
    tag: '',
    places: [at('sdks/ios/Sources/RRMobileRecord/RRMobile.swift', '^ +public static let version = "')],
    changelogs: ['sdks/ios/CHANGELOG.md'],
    docs: [
      at('specs/guide/ios/install.md', '\\.upToNextMinor\\(from: "'),
      at('specs/guide/ios/install.md', '^\\t\\tminimumVersion = '),
      cell('iOS', 1),
      at('specs/guide/ios/api.md', '^description: .* iOS SDK '),
      at('specs/guide/ios/api.md', '^The public API of the iOS SDK '),
    ],
    guide: 'specs/guide/ios',
    shipped: /^(sdks\/ios\/Sources\/|Package\.swift$)/,
  },
  convert: {
    tag: 'convert-v',
    places: [
      at('sdks/convert/package.json', '^  "version": "'),
      // The web targets of Kotlin Multiplatform take the converter from this repo.
      yarnConverter('sdks/kmp/kotlin-js-store/wasm/yarn.lock'),
      yarnConverter('apps/kmp/kotlin-js-store/wasm/yarn.lock'),
    ],
    changelogs: ['sdks/convert/CHANGELOG.md'],
    docs: [cell('Converter', 1)],
    guide: 'specs/guide/replay.md',
    shipped: /^sdks\/convert\/src\//,
  },
  // The collector service as it is published, to npm and as a Docker image. The converter is built into it.
  'local-replay': {
    tag: 'local-replay-v',
    places: [at('apps/collector-service/npm/package.json', '^  "version": "')],
    changelogs: ['apps/collector-service/CHANGELOG.md'],
    guide: 'specs/guide/local.md',
    shipped: /^apps\/collector-service\/(src\/|npm\/|Dockerfile$)/,
  },
  'react-native': {
    tag: 'react-native-v',
    places: [
      at('sdks/react-native/record/package.json', '^  "version": "'),
      at('sdks/react-native/upload/package.json', '^  "version": "'),
      at('sdks/react-native/upload/package.json', '^    "@rrmobile/react-native-record": "'),
    ],
    changelogs: ['sdks/react-native/CHANGELOG.md'],
    docs: [
      cell('React Native', 1),
      at('specs/guide/react-native/api.md', '^description: .* React Native SDK '),
      at('specs/guide/react-native/api.md', '^The public API of the React Native SDK '),
    ],
    guide: 'specs/guide/react-native',
    shipped: /^sdks\/react-native\/(record|upload)\/((src|android|ios)\/|[^/]+\.podspec$|app\.plugin\.js$)/,
    pins: {
      android: [
        at('sdks/react-native/record/android/build.gradle', '^def rrmobileAndroidVersion = "'),
        at('sdks/react-native/upload/android/build.gradle', '^def rrmobileAndroidVersion = "'),
        cell('React Native', 2),
      ],
      ios: [
        at('sdks/react-native/record/RRMobileReactNativeRecord.podspec', '^rrmobile_ios_version = "'),
        at('sdks/react-native/upload/RRMobileReactNativeUpload.podspec', '^rrmobile_ios_version = "'),
        cell('React Native', 3),
      ],
    },
  },
  flutter: {
    tag: 'flutter-v',
    places: [
      at('sdks/flutter/rrmobile_record/pubspec.yaml', '^version: '),
      at('sdks/flutter/rrmobile_upload/pubspec.yaml', '^version: '),
      at('sdks/flutter/rrmobile_upload/pubspec.yaml', '^  rrmobile_record: '),
      at('sdks/flutter/rrmobile_record/android/build.gradle.kts', '^version = "'),
      at('sdks/flutter/rrmobile_upload/android/build.gradle.kts', '^version = "'),
      at('sdks/flutter/rrmobile_record/lib/src/rrmobile.dart', "^  static const String version = '"),
      // The script for the web, and the part it is built from.
      at('sdks/flutter/rrmobile_record/assets/rrmobile_flutter.js', "^  var VERSION = '"),
      at('sdks/flutter/rrmobile_record/script/state.js', "^var VERSION = '"),
      lockedPackage('sdks/flutter/rrmobile_upload/pubspec.lock', 'rrmobile_record'),
      lockedPackage('apps/flutter/pubspec.lock', 'rrmobile_record'),
      lockedPackage('apps/flutter/pubspec.lock', 'rrmobile_upload'),
    ],
    // pub.dev shows each package its own.
    changelogs: ['sdks/flutter/rrmobile_record/CHANGELOG.md', 'sdks/flutter/rrmobile_upload/CHANGELOG.md'],
    docs: [
      cell('Flutter', 1),
      at('specs/guide/flutter/install.md', '^  rrmobile_record: \\^'),
      at('specs/guide/flutter/install.md', '^  rrmobile_upload: \\^'),
      at('specs/guide/flutter/api.md', '^description: .* Flutter SDK '),
      at('specs/guide/flutter/api.md', '^The public API of the Flutter SDK '),
    ],
    guide: 'specs/guide/flutter',
    shipped: /^sdks\/flutter\/rrmobile_(record|upload)\/(lib|assets|android|ios)\//,
    pins: {
      android: [
        at('sdks/flutter/rrmobile_record/android/build.gradle.kts', '^val rrmobileAndroidVersion = "'),
        at('sdks/flutter/rrmobile_upload/android/build.gradle.kts', '^val rrmobileAndroidVersion = "'),
        at('apps/flutter/android/app/build.gradle.kts', '"io\\.rrmobile\\.android:record:'),
        at('apps/flutter/android/app/build.gradle.kts', '"io\\.rrmobile\\.android:upload:'),
        cell('Flutter', 2),
      ],
      ios: [
        at('sdks/flutter/rrmobile_record/ios/rrmobile_record/Package.swift', '^let rrmobileIOSVersion: Version = "'),
        at('sdks/flutter/rrmobile_upload/ios/rrmobile_upload/Package.swift', '^let rrmobileIOSVersion: Version = "'),
        cell('Flutter', 3),
      ],
    },
    byHand: {
      convert: [at('sdks/flutter/rrmobile_record/lib/src/internal/web/web_port.dart', 'unpkg\\.com/@rrmobile/convert@')],
    },
  },
  kmp: {
    tag: 'kmp-v',
    // Gradle writes it into the code.
    places: [at('sdks/kmp/gradle.properties', '^VERSION_NAME=')],
    changelogs: ['sdks/kmp/CHANGELOG.md'],
    docs: [
      cell('Kotlin Multiplatform', 1),
      at('sdks/kmp/README.md', '^            implementation\\("io\\.rrmobile\\.kmp:record-compose:'),
      at('sdks/kmp/README.md', '^            implementation\\("io\\.rrmobile\\.kmp:upload:'),
      at('sdks/kmp/README.md', 'platform\\("io\\.rrmobile\\.kmp:bom:'),
      at('sdks/kmp/README.md', 'joins that recording as its guest\\. Version '),
      at('specs/guide/kmp/install.md', '^            implementation\\("io\\.rrmobile\\.kmp:record-compose:'),
      at('specs/guide/kmp/install.md', '^            implementation\\("io\\.rrmobile\\.kmp:upload:'),
      at('specs/guide/kmp/install.md', '^            implementation\\("io\\.rrmobile\\.kmp:record-navigation:'),
      at('specs/guide/kmp/install.md', '^            implementation\\("io\\.rrmobile\\.kmp:record-coil:'),
      at('specs/guide/kmp/install.md', 'platform\\("io\\.rrmobile\\.kmp:bom:'),
      at('specs/guide/kmp/api.md', '^description: .* Kotlin Multiplatform SDK '),
      at('specs/guide/kmp/api.md', '^The public API of the Kotlin Multiplatform SDK '),
    ],
    guide: 'specs/guide/kmp',
    shipped: /^sdks\/kmp\/[^/]+\/src\/\w*Main\//,
    pins: {
      android: [at('sdks/kmp/gradle/libs.versions.toml', '^rrmobileAndroid = "'), cell('Kotlin Multiplatform', 2)],
      // The app adds the Swift package itself, so only the docs name the version.
      ios: [cell('Kotlin Multiplatform', 3), at('sdks/kmp/README.md', 'add the Swift package `https://github\\.com/rrmobile-io/rrmobile` at '), at('specs/guide/kmp/install.md', '^The app adds the iOS SDK itself.* Take version ')],
    },
    byHand: { convert: [at('sdks/kmp/gradle/libs.versions.toml', '^rrmobileConverter = "\\^')] },
  },
}

const UNRELEASED = 'Unreleased'

const read = (file) => fs.readFileSync(path.join(root, file), 'utf8')
const full = (file) => path.join(root, file)

/** The version at a place, or null when the file or the line is not there, or is there twice. */
function versionAt({ file, pattern }) {
  if (!fs.existsSync(full(file))) return null
  const found = read(file).match(pattern) ?? []
  return found.length === 1 ? found[0] : null
}

const versionOf = (name) => versionAt(COMPONENTS[name].places[0])

/** The sections of a changelog, the newest first: `Unreleased`, when there is one, and one for each version. */
function sectionsOf(file) {
  if (!fs.existsSync(full(file))) return []
  return read(file)
    .split(/^(?=## )/m)
    .slice(1)
    .map((section) => {
      const end = section.indexOf('\n')
      return { title: section.slice(3, end === -1 ? undefined : end).trim(), text: end === -1 ? '' : section.slice(end).trim() }
    })
}
const unreleased = (file) => sectionsOf(file).find((section) => section.title === UNRELEASED)
const released = (file) => sectionsOf(file).find((section) => section.title !== UNRELEASED)

/** The changelogs to look at when these files changed: those of an SDK whose code changed and whose changelogs did not. */
export function changelogsToCheck(files) {
  return Object.values(COMPONENTS)
    .filter(({ shipped, changelogs }) => files.some((file) => shipped.test(file)) && !files.some((file) => changelogs.includes(file)))
    .map(({ changelogs }) => changelogs[0])
}

/** Words that say something is not out: true until a release, and wrong after it. */
const NOT_OUT = /\b(not|nothing is|nothing)( been| yet)? (released|published)\b( yet)?|\bunpublished\b|\bnot on (npm|pub\.dev|maven central)\b|\bnext (version|release)\b|\bversions? after \d+\.\d+\.\d+/gi

/** The lines under these paths that match, with the words that do. The changelogs are left out. */
function linesAbout(pattern, paths) {
  const files = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard', '--', ...paths], { cwd: root, encoding: 'utf8' })
  return files
    .split('\0')
    .filter((file) => /\.(md|ts|tsx)$/.test(file) && !file.endsWith('CHANGELOG.md') && fs.existsSync(full(file)))
    .flatMap((file) =>
      read(file).split('\n').flatMap((text, i) => [...text.matchAll(pattern)].map((hit) => ({ file, line: i + 1, text: hit[0] }))),
    )
}

/** What is wrong with the versions of one component, or of all of them. */
export function versionProblems(names = Object.keys(COMPONENTS)) {
  const problems = []
  const compare = (places, wanted, what) => {
    for (const place of places) {
      const found = versionAt(place)
      if (found === null) problems.push({ file: place.file, message: `The version of ${what} is not where it was. Update the list in .agents/skills/release-version/scripts/version.mjs.` })
      else if (wanted !== null && found !== wanted) problems.push({ file: place.file, message: `Says ${found} for ${what}, and another place says ${wanted}. \`pnpm release:version\` changes every place at once.` })
    }
  }
  for (const name of names) {
    const { places, changelogs, docs = [], guide, pins = {}, byHand = {} } = COMPONENTS[name]
    compare([...places, ...docs], versionOf(name), name)
    if (guide && !changelogs.some((file) => unreleased(file)?.text)) {
      for (const { file, line, text } of linesAbout(NOT_OUT, [guide]))
        problems.push({ file, message: `Line ${line} says that something is not released ("${text}"), and nothing of ${name} is under ${UNRELEASED}. Say what holds in ${versionOf(name)}, or add what is coming to the changelog.` })
    }
    for (const file of changelogs) {
      const newest = released(file)
      if (newest?.title !== versionOf(name)) problems.push({ file, message: `The newest version here is ${newest?.title ?? 'missing'}, and ${name} is at ${versionOf(name)}.` })
      else if (!newest.text) problems.push({ file, message: `The section ${newest.title} does not say what changed.` })
      if (unreleased(file) && sectionsOf(file)[0].title !== UNRELEASED) problems.push({ file, message: `The section ${UNRELEASED} goes above every version.` })
    }
    for (const [of, pinned] of Object.entries({ ...pins, ...byHand })) compare(pinned, versionAt(pinned[0]), `${of}, which ${name} uses`)
  }
  return problems
}

function fail(...lines) {
  for (const line of lines) console.error(line)
  process.exit(1)
}

function show() {
  for (const [name, { pins = {}, byHand = {} }] of Object.entries(COMPONENTS)) {
    const uses = Object.entries({ ...pins, ...byHand }).map(([of, places]) => `${of} ${versionAt(places[0])}`)
    console.log(`${name.padEnd(14)}${versionOf(name)}${uses.length ? `   uses ${uses.join(', ')}` : ''}`)
  }
  const problems = versionProblems()
  if (problems.length) fail('', ...problems.map((p) => `${p.file}\n  ${p.message}`))
}

const isNewer = (a, b) => {
  const [x, y] = [a, b].map((v) => v.split('.').map(Number))
  const i = x.findIndex((n, k) => n !== y[k])
  return i !== -1 && x[i] > y[i]
}

function set(name, version) {
  const component = COMPONENTS[name]
  if (!component) fail(`There is no "${name}". Choose one of: ${Object.keys(COMPONENTS).join(', ')}.`)
  if (!/^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/.test(version ?? '')) fail(`Give the version as three numbers, such as 0.2.1. Got "${version ?? ''}".`)
  const old = versionOf(name)
  if (old !== null && !isNewer(version, old)) fail(`${name} is at ${old}, and ${version} is not newer.`)

  const edits = [...component.places, ...(component.docs ?? [])].map((place) => ({ place, to: version }))
  for (const [native, places] of Object.entries(component.pins ?? {})) {
    for (const place of places) edits.push({ place, to: versionOf(native) })
  }
  // Nothing is written unless every place is there.
  const lost = edits.filter(({ place, to }) => to === null || versionAt(place) === null)
  if (lost.length) fail('Nothing was changed. These versions are not where they were:', ...lost.map(({ place }) => `  ${place.file}`))

  if (!component.changelogs.some((file) => unreleased(file)?.text))
    fail(`Nothing was changed. Say what changes for an app first, under "## ${UNRELEASED}" at the top of:`, ...component.changelogs.map((file) => `  ${file}`))

  const changed = new Set()
  const write = (file, text) => {
    if (text === read(file)) return
    fs.writeFileSync(full(file), text)
    changed.add(file)
  }
  for (const { place, to } of edits) write(place.file, read(place.file).replace(place.pattern, to))
  for (const file of component.changelogs) {
    const text = read(file)
    const mine = unreleased(file)
    // Packages with one version are released together, also when only one of them changed.
    if (!mine) write(file, text.replace(/^(?=## )/m, `## ${version}\n\nNo changes in this package.\n\n`))
    else write(file, text.replace(/^## Unreleased[^\S\n]*$/m, mine.text ? `## ${version}` : `## ${version}\n\nNo changes in this package.`))
  }

  console.log(`${name} ${old} -> ${version}\n`)
  for (const file of changed) console.log(`  ${file}`)
  const pins = Object.keys(component.pins ?? {})
  if (pins.length) console.log(`\nIt pins ${pins.map((native) => `${native} ${versionOf(native)}`).join(' and ')}, which must be released first.`)
  // What a page says about a release in words is for a person to read.
  const about = [`sdks/${name}/*.md`, component.guide ?? `specs/platforms/${name}.md`, 'README.md', 'specs/guide/index.md', 'apps/website/src']
  const list = (title, lines) => {
    if (lines.length) console.log(`\n${title}\n${[...new Set(lines.map(({ file, line, text }) => `  ${file}:${line}  ${text}`))].join('\n')}`)
  }
  if (old) list(`Pages that still name ${old}, for you to look at:`, linesAbout(new RegExp(`(?<![\\w.])${old.replaceAll('.', '\\.')}(?![\\w-]|\\.\\w)`, 'g'), about))
  list('Pages that say something is not released, for you to look at:', linesAbout(NOT_OUT, about))
}

/** The component and the version a release tag names. */
function parseTag(tag) {
  const match = /^(.*?)(\d+\.\d+\.\d+)$/.exec(tag ?? '')
  const name = match && Object.keys(COMPONENTS).find((key) => COMPONENTS[key].tag === match[1])
  if (!name) fail(`::error::"${tag ?? ''}" is not a release tag.`)
  return { name, version: match[2] }
}

/** For the release workflows: fails unless the tag names the version, and prints the versions as step outputs. */
function checkTag(tag) {
  const { name, version } = parseTag(tag)
  const { changelogs, pins = {}, byHand = {} } = COMPONENTS[name]
  const errors = versionProblems([name]).map((p) => `::error file=${p.file}::${p.message}`)
  if (versionOf(name) !== version) errors.unshift(`::error::The tag ${tag} does not match the version of ${name}, ${versionOf(name)}.`)
  for (const file of changelogs) {
    if (unreleased(file)) errors.push(`::error file=${file}::The release holds what is under ${UNRELEASED}. Move it to ${version}, or give ${name} a new version.`)
  }
  if (errors.length) fail(...errors)
  console.log(`version=${version}`)
  for (const [of, places] of Object.entries({ ...pins, ...byHand })) console.log(`${of}=${versionAt(places[0])}`)
}

/** For the release workflows: what the changelogs say about the version a tag names, in Markdown. */
function notes(tag) {
  const { name, version } = parseTag(tag)
  const { changelogs } = COMPONENTS[name]
  const parts = changelogs.map((file) => {
    const section = sectionsOf(file).find(({ title }) => title === version)
    if (!section?.text) fail(`::error file=${file}::Nothing is written about ${version}.`)
    return changelogs.length === 1 ? section.text : `## ${path.posix.basename(path.posix.dirname(file))}\n\n${section.text}`
  })
  console.log(parts.join('\n\n'))
}

if (process.argv[1] && import.meta.url === pathToFileURL(fs.realpathSync(process.argv[1])).href) {
  const args = process.argv.slice(2)
  if (args.length === 0) show()
  else if (args[0] === '--tag' && args.length === 2) checkTag(args[1])
  else if (args[0] === '--notes' && args.length === 2) notes(args[1])
  else if (args.length === 2) set(...args)
  else fail('Usage: pnpm release:version [<sdk> <version>]', `  <sdk> is one of: ${Object.keys(COMPONENTS).join(', ')}`)
}
