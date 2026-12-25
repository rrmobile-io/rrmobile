# Developing the converter

How the converter in this folder is built, tested and released. [`README.md`](README.md) is the package's page on npm: it is written for people who install the package, so its links are full addresses, to published pages only, and it names no decision and no feature spec. The repo check holds it to that.

The converter lives beside the SDKs and is not one of them: no SDK imports it, and it imports none. Specs: [rrweb mapping](../../specs/format/rrweb-mapping.md), [decision 0003](../../specs/architecture/decisions/0003-wireframe-format-and-converter.md), [decision 0013](../../specs/architecture/decisions/0013-converter-typescript-library.md), and for the package and its name [decision 0028](../../specs/architecture/decisions/0028-converter-on-npm.md) and [decision 0039](../../specs/architecture/decisions/0039-packages-named-record-upload-and-convert.md).

## The source

`src/index.ts` is what the package exports, and the only file an app can import. `converter.ts` turns the events of a recording into rrweb events, and `guest.ts` does it for a recording that joins another page's. The rest is in four folders:

- `recording/`: the converter's copy of the screen, and what each kind of event does to it.
- `render/`: a wireframe as an HTML element, with what is inside it, and the style sheet of the page.
- `style/`: the style of a wireframe as CSS.
- `compose/`: the rrweb plugin for a Compose Multiplatform canvas, and its guests.

## Build and test

From the repo root, after `pnpm install`:

```sh
pnpm --filter @rrmobile/convert test
pnpm --filter @rrmobile/convert typecheck
```

Inside the repo the package is used from source: its `exports` point at `src/`. The web target of `sdks/kmp` is the exception. Kotlin's Gradle plugin installs npm packages itself, so it takes the package as it would be published: `pnpm --filter @rrmobile/convert pack:local` packs it and unpacks it into `build/package`, which is not committed. Run it again after a change here that the web app of `apps/kmp` is to see.

`pnpm pack` builds `dist/` afresh and writes the published `package.json`, with `exports`, `main`, `types` and `unpkg` taken from `publishConfig`. The tarball holds `dist/`, the README and the license.

`dist/` holds the modules that TypeScript writes, their type declarations, and the one file for a page. `scripts/build-global.mjs` makes that file from the same source with [esbuild](https://esbuild.github.io/), the package's one build tool besides TypeScript: `pnpm --filter @rrmobile/convert build` runs both. `test/global.test.mjs` builds the file, runs it as a page would, and compares what it converts with the source.

## Lint and format

[ESLint](https://eslint.org) finds what is likely wrong in the code, with its recommended rules and those of [typescript-eslint](https://typescript-eslint.io), and [Prettier](https://prettier.io) lays the code out, with its defaults. CI runs both. From the repo root:

```sh
pnpm --filter @rrmobile/convert format
pnpm --filter @rrmobile/convert lint
```

`format` lays the code out, and `lint` checks it and changes nothing. The rules are in `eslint.config.js`. One is not a default: a file of the source has at most 400 lines. Where the code breaks one on purpose, a comment beside it turns the rule off and says why. typescript-eslint cannot read TypeScript 7 yet, which the converter is built with, so ESLint uses the TypeScript 6 in the root `package.json`.

## Releases

A release is a tag such as `convert-v0.1.1` on `main` ([decision 0009](../../specs/architecture/decisions/0009-repo-tooling-and-releases.md)). npm takes each version once and never takes it back, so a mistake is fixed by the next version.

1. Change the version with `pnpm release:version convert <version>`, from the repo root. It also closes the [changelog](CHANGELOG.md). Merge the change to `main`.
2. The project owner pushes the tag. A tag is never moved or deleted.
3. The `convert-release` workflow checks that the tag names the version in `package.json` and points at a commit on `main`, runs the type check and the tests, packs the package and stages it on npm. Staged, it cannot be installed yet.
4. The project owner looks at the staged version and approves it on npmjs.com, under the package's Staged Packages, or with `npm stage list @rrmobile/convert` and `npm stage approve <stage-id>`. npm asks for their 2FA. Only then is the version published.

The workflow holds no npm token. npm trusts it through GitHub's OIDC token, by the repo `rrmobile-io/rrmobile` and the file `convert-release.yml`, and lets it stage and nothing else. Only its second job can ask for that token, and that job installs nothing: it stages the tarball the first job tested and packed. A version it stages carries provenance, which shows on npm that it was built by that workflow from that commit.

### The first version

npm sets trusted publishing on a package that already exists, so the first version of a package is published by hand, from the release commit, in the npm organization `rrmobile`, which owns the scope `@rrmobile`. It has no provenance, because the workflow did not build it. The workflow's run for that version's tag tests the commit, finds the version on npm and stages nothing.

The project owner published `@rrmobile/converter` 0.1.0 this way on 2026-12-19, with the tag `converter-v0.1.0`. They published `@rrmobile/convert` 0.2.0, the first version under the new name, the same way.

Before the first release the workflow stages:

1. In the package's settings, under Publishing access, choose Require two-factor authentication and disallow tokens.
2. Right before that release's tag is pushed, add the trusted publisher. npm drops a trusted publisher that has not published within 2 days of being added:

   ```sh
   npm trust github @rrmobile/convert --repo rrmobile-io/rrmobile --file convert-release.yml --allow-stage-publish
   ```

   If it was dropped, remove it with `npm trust list` and `npm trust revoke`, then add it again.
