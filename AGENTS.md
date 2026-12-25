# rrmobile

Session replay for mobile apps. Four independent SDKs (Android, iOS, Flutter, React Native) record the UI as structure, never as pixels, and emit one shared wireframe format. A converter turns that format into rrweb events for replay. A collector service receives recordings and replays them while the SDKs are built.

`specs/` is the source of truth. Code must match it.

## Before you write code

1. Read `specs/principles.md`.
2. Read the spec for what you are changing:
   - anything an SDK emits: `specs/format/`
   - a public SDK API: `specs/api/`
   - platform rules: `specs/platforms/<platform>.md`
   - a feature: its spec in `specs/feature-specs/`, and its page for developers in `specs/features/`
3. Read `specs/open-questions.md`. If your task depends on an open question, stop and ask the project owner. Do not pick an answer yourself.

## Rules

- New feature: copy `specs/feature-specs/_template.md` to `specs/feature-specs/NNN-name.md` and `specs/features/_template.md` to `specs/features/NNN-name.md`, both with `status: draft`, and get them approved before building. The spec holds the rules and acceptance checks, and is internal. The feature page is for developers: plain words, no MUST and no rule numbers. Code and tests cite a rule as "feature spec 004, rule 19".
- If behavior, the wireframe format or a public API changes, update the spec in the same change.
- When a change makes a difference to an app that uses an SDK or the converter, say so in that one's `CHANGELOG.md` in the same change, under `## Unreleased` at the top (add the heading if it is not there). Write for the app's developer: what is different, and what to do about it. Use the headings `### Breaking`, `### Added`, `### Changed` and `### Fixed`, name nothing internal, and never write under a version that has a tag. A change no app notices gets no entry.
- The guide in `specs/guide/` describes the released SDK. Where it describes something that is not out, it says that it comes in the next release, and the SDK's changelog has it under `## Unreleased`. The release takes those words out: `pnpm check` fails while they are there and nothing is under `Unreleased`.
- The public API of the Android and Kotlin Multiplatform SDKs is written in the `api/` folder of each module, and CI compares it with the code. When a change to it is meant, run `./gradlew updateKotlinAbi` from `sdks/android` or `sdks/kmp` and commit the files in the same change. A changed line there that you did not mean is a mistake in the code: fix the code, not the file.
- The SDK API follows rrweb's `record` API. When you add or change an option, method or event, update `specs/api/rrweb-parity.md` in the same change, and follow `.agents/skills/rrweb-sync/SKILL.md` when rrweb publishes a new release.
- The SDKs share no code. Never import from one SDK into another. The three exceptions are `sdks/react-native`, `sdks/flutter` and `sdks/kmp`, which depend on the published Android and iOS SDKs: React Native for everything it records, and Flutter and Kotlin Multiplatform, on Android and iOS, for the recording itself and for native content, while Flutter reads Flutter's own screens itself, and Kotlin Multiplatform reads Compose screens itself where no native SDK does.
- The converter lives in `sdks/convert`, beside the SDKs. It is not an SDK: no SDK imports it, and it imports none. There are two exceptions, both on the web. The web target of `sdks/kmp` depends on the published converter. And, drafted and partly built, the Flutter SDK loads the published converter in the page, and the tests of its script for the web use the converter's source (`specs/feature-specs/016-flutter-on-the-web.md`).
- SDKs never capture screenshots or bitmaps. The one exception is on iOS and in Android Views: a small one-color picture, such as most icons, is recorded with its pixels (`specs/feature-specs/005-small-one-color-pictures.md`). In Flutter the same holds for an icon of an icon font, and only when its outline cannot be read (`specs/feature-specs/011-flutter-screens.md`, rule 36).
- Each SDK builds with its platform's own tool: Gradle, Swift Package Manager, Flutter, pnpm. Do not add Turborepo, Nx, Bazel or wrapper `package.json` files around native projects.
- The iOS `Package.swift` lives at the repo root. Plain version tags such as `1.2.0` are iOS releases; every other component uses a prefixed tag such as `android-v1.2.0`. Never create or push a tag unless asked.
- Example apps live in `apps/` and follow `apps/README.md`. An app uses its SDK from `sdks/` by local path and never contains SDK logic.
- `apps/website` is the public site at www.rrmobile.io, not an example app. It links only to published spec pages: accepted, and not internal, like the decisions.
- `apps/collector-service` is an internal tool, not an example app. It receives recordings, runs the converter from `sdks/convert` and shows them in an admin UI. No SDK may depend on the service.
- Plans, task lists, research and notes are not kept in this repo. Never add them, in `specs/` or in a folder of their own; ask the project owner where they go.
- Only the project owner changes a spec's `status` from `draft` to `accepted`.
- A published spec page, one that is accepted and not internal, never names a decision, by a link or by its number: the decisions are internal. Say what the page needs in its own words. A draft may name decisions; they come out before it is accepted.
- A package's README is its page on npm or pub.dev: `sdks/convert/README.md`, and the README of each package in `sdks/react-native` and `sdks/flutter`. It is written for people who install the package. Its links are full addresses, to published pages only, and it names no decision and no feature spec. What is about this repo, such as how the package is built, tested and released, goes in the README of the SDK's folder, or in `sdks/convert/DEVELOPMENT.md` for the converter.
- Spec pages are plain Markdown (`.md`) with the frontmatter shown in `specs/features/_template.md`. Every page needs `title`, `description` and `status`.

## Keeping the repo clean

- Before you finish any change, run `pnpm check` (or `node .agents/skills/repo-check/scripts/check.mjs`) and fix what it reports.
- Before every commit, however it is asked for (a message or a commit button), review the change for security with `.agents/skills/security-review/SKILL.md`. When something is wrong or uncertain, interview the project owner on each finding and its fix before you commit. Never commit around a finding, and keep findings out of the repo: it is public.
- Markdown files are formatted with Prettier. The pre-commit hook formats the staged `.md` files and stages the result; `pnpm format` formats all of them.
- For a full review of structure and drift between documents, follow `.agents/skills/repo-check/SKILL.md`.
- The same script runs from the git hooks in `.githooks/`: before every commit, after the Markdown is formatted (errors stop the commit), after every commit on `main` (report only) and before a push to `main` (errors stop the push). It also runs in CI on every push to `main` and every pull request through `.github/workflows/repo-check.yml`, together with `pnpm format:check`.
- When a hook stops you, fix the error. Do not use `--no-verify`, and do not turn the hooks or the workflow off. If a problem is reported after your commit, fix it in a follow-up commit.
- After you commit to `main` a change that touched `specs/`, this file or a README, do Step 2 of that skill for the pages you touched.
- This file is the only place for agent instructions, whatever tool or model you are. Do not add tool-specific instruction files such as `CLAUDE.md`, `GEMINI.md` or `.cursorrules`. If a tool needs one, it may contain only a pointer to this file.
- Do not add files or folders at the repo root. Everything belongs in one of the folders below.

## Commits and pull requests

The title of a commit and of a pull request reads `type(scope): what changed`, as most of rrweb's do ([Conventional Commits](https://www.conventionalcommits.org)). For example: `fix(android): keep the scroll position of a nested list`.

- Types: `feat` for something new for the people who use rrmobile, `fix`, `perf`, `refactor`, `docs`, `test`, `ci`, `build`, `style` for formatting only, `chore` for the rest, such as a release, and `revert`.
- Scopes: `android`, `ios`, `flutter`, `react-native`, `kmp`, `convert`, `collector`, `website`, `specs`, and `repo` for the checks, skills and hooks. An example app has the scope of its SDK. Name several as `android,ios`, and leave the scope out when the change is wider.
- `!` before the colon marks a change that breaks the public API or the wireframe format, such as `feat(convert)!: ...`.
- Say what changed for the reader, in plain words, with no period at the end. Aim for 72 characters or fewer. The body says why, when the title does not.
- A pull request is merged by squash, so its title becomes the title of the commit on `main`. Its description says what changed, how it was checked and what is not done.
- The check "Tests passed" lets a Mac job go only when GitHub never started it, and warns about it. When a change touches iOS code, run the failed jobs again until they have run.
- `.githooks/commit-msg` checks each commit's title, and `.github/workflows/pr-title.yml` each pull request's, both with `.agents/skills/repo-check/scripts/title.mjs`, which holds the types and scopes. Commits from before this rule keep their titles.

## Layout

```
specs/          source of truth, and the source of the docs site (VitePress)
  guide/                    getting started, platforms, install and integration, for people who use rrmobile
  principles.md             rules that never bend
  open-questions.md         undecided things; check before building
  architecture/             overview, the packages and what they depend on, and decision records; the decisions are internal and never published
  format/                   the wireframe format every SDK emits
  api/                      public SDK API contract
  platforms/                per-platform rules and scope
  features/                 one page per feature, for developers
  feature-specs/            the rules and acceptance checks of each feature; internal
  conformance/              shared test scenarios
sdks/           android/  ios/  flutter/  react-native/  kmp/ (records on Android, the desktop and the web, and through the iOS SDK on iOS, where its Compose screens join that SDK's recording)  and convert/ (wireframe format -> rrweb events)
apps/           example apps for testing the SDKs, one folder per platform or <platform>-<variant>, plus collector-service/ and website/
.agents/        skills any coding agent can follow; skills/repo-check keeps this repo clean, skills/security-review checks every commit, skills/rrweb-sync follows rrweb releases, skills/release-version changes the version of an SDK or the converter, skills/catalog-audit compares the Android app's catalog with its replay, skills/ios-catalog-audit compares every row of the iOS app's catalog with its replay, skills/react-native-catalog-audit compares every row of the React Native app's catalog with its replay on Android and iOS
.githooks/      local git hooks that format Markdown, run the repo check and check the title of a commit: pre-commit, commit-msg, post-commit, pre-push
.github/        CI; runs the repo check and the Markdown format check on pushes to main and pull requests, checks the title of a pull request, runs the tests a pull request needs (`pull-request.yml`, whose job "Tests passed" speaks for all of them), the rrweb check once a week, deploys the website, publishes the Android SDK on an android-v tag, puts each release's changelog in its GitHub release, tests the Android SDK, tests the converter, the React Native SDK and the collector service, tests the iOS SDK, builds its XCFrameworks for a GitHub release on a plain version tag, stages the converter on npm on a convert-v tag, checks the Flutter example app and builds it for Linux and Windows, analyzes and tests the Flutter SDK, builds the Kotlin Multiplatform example app for its four targets, tests the Kotlin Multiplatform SDK, stages the React Native SDK on npm on a react-native-v tag, publishes the Flutter SDK to pub.dev on a flutter-v tag, and uploads the Kotlin Multiplatform SDK to Maven Central on a kmp-v tag
```

## Commands

- This repo uses pnpm. Do not use npm or yarn, and do not commit a `package-lock.json` or `yarn.lock`. The two exceptions are `apps/kmp/kotlin-js-store/wasm/yarn.lock` and `sdks/kmp/kotlin-js-store/wasm/yarn.lock`, which Kotlin's Gradle plugin writes for the web target of `apps/kmp` and for the web target's tests of `sdks/kmp`. pnpm installs no version published less than a day ago (`minimumReleaseAge` in `pnpm-workspace.yaml`); wait a day for a new release rather than lowering it.
- In a fresh clone, or right after `git init`, turn the git hooks on before your first commit: `git config core.hooksPath .githooks`. `pnpm install` also does this. Git does not do it by itself, and until it is done no commit is checked.
- `pnpm install` once, then `pnpm docs:dev` to preview the spec site with drafts included.
- `pnpm docs:build` builds the publishable site. Pages with `status: draft`, the decisions in `specs/architecture/decisions/` and pages marked `internal: true` are left out.
- `pnpm format` formats all Markdown files with Prettier; `pnpm format:check` only reports them.
- `pnpm release:version <sdk> <version>` gives an SDK or the converter a new version, everywhere it is written; without arguments it lists the versions. Never change one by hand. `.agents/skills/release-version/SKILL.md` has the rest.
- `pnpm rrweb:check` compares `specs/api/rrweb-parity.md` with rrweb's recording interface and reports a newer rrweb release. It needs network access.
- Android SDK, from `sdks/android`, with Android Studio's JDK as `JAVA_HOME`: `./gradlew :record:assembleDebug` builds it, `./gradlew :record:testDebugUnitTest` runs the unit tests, and `./gradlew :record:connectedDebugAndroidTest` runs the instrumented tests, of Views and of Compose, on every connected device or emulator. The reader of Compose is the module `:record-compose`, with `assembleDebug` and `testDebugUnitTest`, and the uploader is the module `:upload`, with the same three tasks as the recorder. `./gradlew ktlintFormat` lays the code out, and `./gradlew ktlintCheck detekt` checks it, as CI does. `./gradlew publishToMavenLocal -PsignAllPublications=false` builds the three artifacts as they would be published; `sdks/android/README.md` says how a release is made.
- Converter: `pnpm --filter @rrmobile/convert test` runs its tests and `pnpm --filter @rrmobile/convert typecheck` checks its types. `pnpm pack` in `sdks/convert` builds the package as it is published, and `pnpm --filter @rrmobile/convert pack:local` unpacks that into `sdks/convert/build/package` for the web target of `sdks/kmp`; `sdks/convert/DEVELOPMENT.md` says how a release is made.
- Catalog audit: `node .agents/skills/catalog-audit/scripts/audit.mjs run --toolkit views` (or `compose`) walks the catalog of the Android app on a device and lists where its recording differs from the screen. `.agents/skills/catalog-audit/SKILL.md` has the rest.
- Collector service: `pnpm --filter collector-service dev` starts it at `http://localhost:4100`, and `pnpm --filter collector-service sample` sends it a made-up recording. `apps/collector-service/README.md` has the rest.
- Website: `pnpm --filter website dev` starts it at `http://localhost:4200`, `pnpm --filter website build:pages` builds what GitHub Pages serves, the spec site under `/docs` included, and checks its links, and `pnpm --filter website preview` serves that build at `http://localhost:4300`. `apps/website/README.md` has the rest.
- iOS SDK, from the repo root, with Xcode: `xcodebuild -scheme rrmobile-Package -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build` builds it, and the same command with `test` in place of `build` runs the unit tests in that simulator. The recorder is the product `RRMobileRecord` and the uploader the second product of the same package, `RRMobileUpload`; the scheme builds and tests both. `xcrun swift-format format --in-place --recursive --parallel Package.swift sdks/ios` lays the code out, and `xcrun swift-format lint --strict --recursive --parallel Package.swift sdks/ios` checks it, as CI does. `sdks/ios/scripts/test.sh` runs the unit tests on an iPhone simulator, as CI does, and `sdks/ios/scripts/build-xcframeworks.sh` builds the XCFrameworks, as a release does. `sdks/ios/README.md` has the rest, and how a release is made.
- React Native SDK, the packages `@rrmobile/react-native-record` and `@rrmobile/react-native-upload` in `sdks/react-native`: `pnpm --filter @rrmobile/react-native-record --filter @rrmobile/react-native-upload typecheck` checks their types against React Native 0.87, and the same command with `test` runs their tests in Node. Their native code is built by an app that uses them, `apps/react-native` or `apps/react-native-expo`, whose READMEs say how. `sdks/react-native/README.md` has the rest.
- Flutter example app, from `apps/flutter`, with [FVM](https://fvm.app), which reads the Flutter version from `.fvmrc`: `fvm flutter analyze` checks it and `fvm flutter test` runs its tests. `apps/flutter/README.md` has the rest.
- Flutter SDK, the packages `rrmobile_record` and `rrmobile_upload` in `sdks/flutter`, with FVM as for the app: in a package's folder, `fvm flutter analyze` checks it and `fvm flutter test` runs its tests. The uploader's tests also run in a browser with `fvm flutter test --platform chrome`. The recorder's script for the web, `rrmobile_record/assets/rrmobile_flutter.js`, has tests that run in Node, from the repo root: `node --test sdks/flutter/rrmobile_record/test/script/plugin.test.mjs`. Their Kotlin code, in each package's `android/` folder, and their Swift code, in each package's `ios/` folder, are built by an app that uses them, `apps/flutter`. `sdks/flutter/README.md` has the rest.
- Kotlin Multiplatform example app, from `apps/kmp`, with Android Studio's JDK as `JAVA_HOME`: `./gradlew :androidApp:assembleDebug` builds the Android app, `./gradlew :desktopApp:run` runs the desktop app, `./gradlew :webApp:wasmJsBrowserDevelopmentRun` serves the web app, which needs `pnpm --filter @rrmobile/convert pack:local` run from the repo root first, and `xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build` builds the iOS app, which builds the shared code through Gradle itself. `apps/kmp/README.md` has the rest.
- Kotlin Multiplatform SDK, from `sdks/kmp`, with Android Studio's JDK as `JAVA_HOME`: `./gradlew :record:jvmTest :record-compose:jvmTest :upload:jvmTest :record-navigation:jvmTest :record-coil:jvmTest` runs the unit tests, on the desktop, `./gradlew :record:testAndroidHostTest :upload:testAndroidHostTest` runs the tests of the Android target, on this machine, `./gradlew :record:iosSimulatorArm64Test :upload:iosSimulatorArm64Test` runs the tests of the iOS target, in an iPhone simulator, and `./gradlew :record-compose:compileKotlinIosSimulatorArm64 :record-compose:compileKotlinWasmJs :record-compose:compileAndroidMain :upload:compileKotlinIosSimulatorArm64 :upload:compileAndroidMain` compiles the other targets, the same three tasks of `:record-navigation` and of `:record-coil` compile those two, and `./gradlew :record:compileKotlinWasmJs :upload:compileKotlinWasmJs` the web target, whose tests `./gradlew :record:wasmJsNodeTest :upload:wasmJsNodeTest` runs in Node, after `pnpm --filter @rrmobile/convert pack:local` from the repo root. The recorder is the module `:record`, the Compose reader the module `:record-compose` and the uploader the module `:upload`; two optional modules, `:record-navigation` and `:record-coil`, name screens from Navigation Compose and read image addresses from Coil. On Android the SDK calls the Android SDK, which Gradle builds from `sdks/android`; on the desktop it records and sends itself; on the web rrweb records the page and the SDK adds the Compose canvas through the converter's plugin; on iOS it calls the iOS SDK through that SDK's Objective-C face, `Face.swift` in each of its two products, which the app adds as the Swift package, and each Compose view joins the iOS SDK's recording as its guest. `sdks/kmp/README.md` says what is built and what is not.
