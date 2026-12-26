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

test('the code of the Android SDK does not need a Mac, and its build files do', () => {
  const ios = pathsOf(workflow('kmp-ios'))
  const code = 'sdks/android/record/src/main/java/io/rrmobile/android/RRMobile.kt'
  assert.equal(matches(code, ios), false)
  assert.equal(matches('sdks/android/upload/src/test/java/A.kt', ios), false)
  for (const file of ['build.gradle.kts', 'settings.gradle.kts', 'gradle/libs.versions.toml', 'record/build.gradle.kts'])
    assert.equal(matches(`sdks/android/${file}`, ios), true, file)
  for (const file of ['sdks/kmp/record/src/commonMain/kotlin/A.kt', 'sdks/ios/Sources/RRMobileRecord/Face.swift', 'apps/kmp/shared/src/A.kt'])
    assert.equal(matches(file, ios), true, file)
  // What Linux runs for it, the API of the SDK's Android target included.
  for (const name of ['android-sdk', 'kmp-sdk', 'kmp-app']) assert.equal(matches(code, pathsOf(workflow(name))), true, name)
})

test('the code of the iOS SDK runs the build of the Kotlin Multiplatform app on a Mac, and not the tests of that SDK', () => {
  for (const file of ['sdks/ios/Sources/RRMobileRecord/Face.swift', 'sdks/ios/Sources/RRMobileRecord/RRMobile.swift', 'Package.swift']) {
    assert.equal(matches(file, pathsOf(workflow('kmp-ios'))), true, file)
    assert.equal(matches(file, pathsOf(workflow('kmp-sdk'))), false, file)
  }
})

test('the converter does not need a Mac: only the web target of Kotlin Multiplatform uses it', () => {
  for (const file of ['sdks/convert/src/converter.ts', 'sdks/convert/package.json']) {
    assert.equal(matches(file, pathsOf(workflow('kmp-ios'))), false, file)
    for (const name of ['kmp-sdk', 'kmp-app']) assert.equal(matches(file, pathsOf(workflow(name))), true, `${name}: ${file}`)
  }
})

const optionCases = 'specs/conformance/options-from-data.md'

test('the cases of options from data run the tests of every SDK, and no Mac for Kotlin Multiplatform: its desktop tests read them', () => {
  for (const name of ['android-sdk', 'ios-tests', 'kmp-sdk', 'flutter-sdk', 'packages'])
    assert.equal(matches(optionCases, pathsOf(workflow(name))), true, name)
  assert.equal(matches(optionCases, pathsOf(workflow('kmp-ios'))), false)
})

test('the Mac job of Kotlin Multiplatform runs for every other change that the SDK or the app runs for', () => {
  const ios = pathsOf(workflow('kmp-ios'))
  for (const name of ['kmp-sdk', 'kmp-app']) {
    const missing = pathsOf(workflow(name)).filter(
      (path) =>
        path !== `.github/workflows/${name}.yml` &&
        !/^!?sdks\/convert\//.test(path) &&
        path !== optionCases &&
        !ios.includes(path) &&
        !matches(path, ios),
    )
    assert.deepEqual(missing, [], name)
  }
})

test('the Kotlin code of Flutter and React Native is checked without a Mac, and their Swift code without Gradle', () => {
  const runs = (file) => ['native-kotlin', 'native-swift'].filter((name) => matches(file, pathsOf(workflow(name))))
  assert.deepEqual(runs('sdks/flutter/rrmobile_record/android/src/main/kotlin/A.kt'), ['native-kotlin'])
  assert.deepEqual(runs('sdks/react-native/record/ios/A.mm'), ['native-swift'])
  assert.deepEqual(runs('sdks/flutter/rrmobile_upload/ios/rrmobile_upload/Package.swift'), ['native-swift'])
  for (const file of ['sdks/flutter/rrmobile_record/lib/a.dart', 'sdks/react-native/record/src/a.ts']) assert.deepEqual(runs(file), [], file)
})

test('the gate waits for every workflow it calls', () => {
  const text = workflow('pull-request')
  const jobs = [...text.matchAll(/^ {2}([\w-]+):\n(?: {4}.*\n)*? {4}uses: \.\//gm)].map((m) => m[1])
  const needs = text.match(/^ {2}passed:\n(?: {4}.*\n)*? {4}needs: \[([^\]]+)\]/m)[1].split(',').map((n) => n.trim())
  assert.deepEqual(needs.sort(), ['changes', ...jobs].sort())
})
