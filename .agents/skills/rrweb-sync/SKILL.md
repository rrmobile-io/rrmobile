---
name: rrweb-sync
description: Checks the rrmobile SDK API specs against rrweb's recording interface and brings specs/api/rrweb-parity.md up to date when rrweb publishes a new release. Use when asked to check, follow or sync with rrweb, when the weekly rrweb-sync issue appears, or after changing an option, method or event in the SDK API specs.
---

# rrweb-sync

The SDK API follows rrweb's `record` API, and the specs track one named rrweb release (decision 0010). `specs/api/rrweb-parity.md` lists every part of rrweb's recording interface and what rrmobile does with it. This skill keeps that page true.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Run the script

From the repo root:

```
node .agents/skills/rrweb-sync/scripts/check.mjs
```

`pnpm rrweb:check` runs the same thing. Add `--json` for machine-readable output. The script needs Node 20 or newer and network access, and nothing else.

It reports two things:

- **Coverage.** Every option, sampling key, input kind, plugin field, method, event type, source, interaction and annotation type of the tracked rrweb release must be named on the parity page. So must every option and call of `@rrweb/browser-client`, the model for the uploader. A missing name is an error.
- **Drift.** When rrweb's latest release on npm is newer than the tracked one, it lists what was added to or removed from each of those lists, and from `@rrweb/browser-client`.

If coverage is complete and there is no drift, you are done. Say so.

## Step 2: Fix coverage

A missing name means the parity page is incomplete for the release it already tracks. Add a row for the name in the right table and give it a status. If you cannot tell what rrmobile should do with it, give it the status Open and add the question to `specs/open-questions.md`.

## Step 3: Follow a new release

The script cannot judge a change. For each change it lists:

1. Read what the new or changed thing does in rrweb. The script prints a link that compares the two releases. The files that matter are listed under "Tracked release" on the parity page.
2. Add or update its row on the parity page and give it a status: Same, Adapted, Later, Not applicable or Open.
3. If its name only fits a mouse or a web page, propose a mobile name and add it to the name map on the parity page.
4. A row with the status Same or Adapted is part of the rrmobile API. Change `specs/api/recorder.md`, `options.md`, `privacy.md` or `plugins.md` in the same change, and each platform page that shows the API in its own language.
5. Read rrweb's release notes for changes the lists cannot show, such as a changed default or changed behavior of an existing option. Treat each one the same way.
6. In `specs/api/web-views.md`, change the default `scriptUrl` to the new release's record build on `https://cdn.rrweb.com/record/<release>/dist/record.umd.min.cjs`, and `scriptIntegrity` to that file's `sha384-` hash. Do the same in each SDK that ships the default: the Android and iOS SDKs for a web view, and the Flutter SDK for the web (`DefaultScripts` in `sdks/flutter/rrmobile_record`). First check that rrweb's CDN has the file: a release can come there days later, and until then the default stays at the release it has. Check that the converter reads the new release's events, and list what differs in your report.
7. Update the "Tracked release" table at the top of the parity page: release, published date and the date you checked.
8. Run the script again, then run `pnpm check`.

## What needs the project owner

You may do, without asking:

- add rows with the status Later or Not applicable when the reason is plain, such as a new CSS option;
- update the tracked release once every change has a row.

Ask the project owner before you:

- add anything to the rrmobile API, which is any row with the status Same or Adapted;
- choose a mobile name;
- change the status of an existing row;
- change code under `sdks/` to match, including the default script URL and hash an SDK ships for web views.

Put what you could not decide in `specs/open-questions.md` and say so in your report.

## If the script cannot read rrweb

rrweb sometimes moves a file or rewrites a type. The script then says which file or list it could not read. Find where the interface went, update `FILES` or the parsing in `scripts/check.mjs`, and update the file table on the parity page.

## When it runs by itself

`.github/workflows/rrweb-sync.yml` runs the script every Monday. When rrweb has a newer release it opens an issue with the script's report, unless one is already open. A coverage error or a script that cannot run fails the workflow.
