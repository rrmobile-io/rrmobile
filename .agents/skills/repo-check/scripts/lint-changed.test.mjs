import assert from 'node:assert/strict'
import fs from 'node:fs'
import path from 'node:path'
import { test } from 'node:test'
import { fileURLToPath } from 'node:url'

import { gradleFindings, groups } from './lint-changed.mjs'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')
const none = { gradle: {}, nativeKotlin: [], functions: [], swift: [], clang: [], dartFormat: {}, dartAnalyze: {}, eslint: {}, prettier: {} }

test('each file goes to the tools CI reads it with, in the folder they run in', () => {
  assert.deepEqual(groups(['sdks/android/record/src/A.kt', 'sdks/android/build.gradle.kts', 'sdks/kmp/upload/src/B.kt']).gradle, {
    'sdks/android': ['sdks/android/record/src/A.kt', 'sdks/android/build.gradle.kts'],
    'sdks/kmp': ['sdks/kmp/upload/src/B.kt'],
  })
  assert.deepEqual(groups(['Package.swift', 'sdks/ios/Sources/A.swift']).swift, ['Package.swift', 'sdks/ios/Sources/A.swift'])
  assert.deepEqual(groups(['sdks/convert/src/index.ts', 'sdks/convert/vite.config.ts']), { ...none, eslint: { 'sdks/convert': ['src/index.ts', 'vite.config.ts'] }, prettier: { 'sdks/convert': ['src/index.ts'] } })
  assert.deepEqual(groups(['sdks/react-native/record/src/types.ts', 'sdks/react-native/eslint.config.js']).prettier, { 'sdks/react-native': ['record/src/types.ts', 'eslint.config.js'] })
})

test('the native code of Flutter and React Native has its own tools, and none of it goes to another SDK', () => {
  const kotlin = ['sdks/react-native/record/android/src/A.kt', 'sdks/flutter/rrmobile_record/android/build.gradle.kts']
  const swift = ['sdks/react-native/record/ios/A.swift', 'sdks/flutter/rrmobile_upload/ios/rrmobile_upload/Package.swift']
  const clang = ['sdks/react-native/record/ios/A.mm', 'sdks/react-native/upload/ios/A.h']
  assert.deepEqual(groups([...kotlin, ...swift, ...clang]), { ...none, nativeKotlin: kotlin, functions: [kotlin[0]], swift, clang })
})

test('the functions of every SDK in Kotlin are measured, and not those of a build script or an app', () => {
  const kotlin = ['sdks/android/record/src/main/java/A.kt', 'sdks/kmp/record/src/commonMain/kotlin/B.kt', 'sdks/flutter/rrmobile_record/android/src/main/kotlin/C.kt']
  assert.deepEqual(groups([...kotlin, 'sdks/android/build.gradle.kts', 'apps/kmp/shared/src/commonMain/kotlin/D.kt']).functions, kotlin)
})

test('the example app of Flutter is analyzed, and its layout is not checked', () => {
  const found = groups(['sdks/flutter/rrmobile_upload/lib/a.dart', 'apps/flutter/lib/main.dart'])
  assert.deepEqual(found.dartAnalyze, { 'sdks/flutter/rrmobile_upload': ['lib/a.dart'], 'apps/flutter': ['lib/main.dart'] })
  assert.deepEqual(found.dartFormat, { 'sdks/flutter/rrmobile_upload': ['lib/a.dart'] })
})

test('a file no linter of CI reads has no tool', () => {
  assert.deepEqual(groups(['README.md', 'apps/android/app/A.kt', 'apps/ios/A.swift', 'sdks/react-native/record/android/build.gradle', 'apps/website/public/sample-replay.json', 'apps/react-native/src/a.ts']), none)
})

test('the collector and the website are linted, and their styles only laid out', () => {
  const found = groups(['apps/website/src/a.tsx', 'apps/website/src/styles.css', 'apps/website/public/analytics.js', 'apps/collector-service/src/styles.css', 'apps/collector-service/vite.config.ts'])
  assert.deepEqual(found.eslint, { 'apps/website': ['src/a.tsx', 'public/analytics.js'], 'apps/collector-service': ['vite.config.ts'] })
  assert.deepEqual(found.prettier, { 'apps/website': ['src/a.tsx', 'src/styles.css', 'public/analytics.js'], 'apps/collector-service': ['src/styles.css', 'vite.config.ts'] })
})

test('the two workflows that check Swift use one Xcode', () => {
  const [ios, native] = ['ios-tests', 'native-swift'].map((name) => fs.readFileSync(path.join(root, `.github/workflows/${name}.yml`), 'utf8').match(/DEVELOPER_DIR: \S*Xcode_[\d.]+\.app\S*/)?.[0])
  assert.ok(ios)
  assert.equal(native, ios)
})

test('of what Gradle says, only the places are shown, and all of it when there is none', () => {
  assert.equal(gradleFindings(`> Task :a\n  ${root}/sdks/android/A.kt:3:1 Unexpected indentation\ne: ${root}/sdks/android/A.kt:4:2 Empty catch block [EmptyCatchBlock]\nBUILD FAILED`), 'sdks/android/A.kt:3:1 Unexpected indentation\nsdks/android/A.kt:4:2 Empty catch block [EmptyCatchBlock]')
  assert.equal(gradleFindings(`sdks/flutter/A.kt:60:141: Exceeded max line length (standard:max-line-length)\nBUILD FAILED`), 'sdks/flutter/A.kt:60:141: Exceeded max line length (standard:max-line-length)')
  assert.equal(gradleFindings('What went wrong: no JDK'), 'What went wrong: no JDK')
})
