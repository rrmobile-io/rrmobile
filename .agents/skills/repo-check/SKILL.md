---
name: repo-check
description: Checks that the rrmobile repo structure is clean and that the specs, decisions, READMEs and AGENTS.md agree with each other, then fixes mechanical drift and reports the rest. Use after changing any spec or the folder structure, before finishing a task, on a schedule, or when asked to check, audit, tidy or sync the repo.
---

# repo-check

Keeps the rrmobile repo clean and its documents in sync. It has two parts: a script that checks what a machine can check, and a review that needs judgment.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Run the script

From the repo root:

```
node .agents/skills/repo-check/scripts/check.mjs
```

`pnpm check` runs the same thing. Add `--json` for machine-readable output. The script needs Node 20 or newer and nothing else.

To also check what one commit changed, add `--commit` and the commit:

```
node .agents/skills/repo-check/scripts/check.mjs --commit HEAD
```

This adds warnings when the commit changed a page's status, edited an accepted decision, deleted a spec page, or changed code under `sdks/`, which includes the converter, without changing any spec. Each warning is a place to look in Step 2, not proof that something is wrong.

It checks:

- nothing unexpected sits at the repo root, and no npm or yarn lockfile exists;
- the git hooks are turned on in this clone;
- every spec page is plain `.md` with `title`, `description` and a valid `status`, and `internal` is `true` where it is set;
- every link in the specs, `AGENTS.md`, the READMEs, `.github/CONTRIBUTING.md` and each `DEVELOPMENT.md` points at something that exists;
- each SDK's version is the same everywhere it is written, the guide and its changelog's newest version included, no page of the guide says that something is not released while the changelog has nothing under `Unreleased`, and so is each native SDK a package pins (the list is in `.agents/skills/release-version/scripts/version.mjs`);
- no published spec page, one that is not a draft, internal or a template, names a decision by a link or by its number;
- no package's page on npm or pub.dev, the README of the converter and of each React Native and Flutter package, has a relative link, or names a decision or a feature spec by a link or by its number;
- decisions are named and numbered without gaps, carry a date, and are all listed in the decisions index;
- feature pages and feature specs are named and numbered correctly, every feature has a spec with the same name and every spec a feature, and a feature page has no MUST, SHOULD or MAY;
- every SDK folder has a platform spec, and every platform spec has an SDK folder;
- every app follows the naming rule or is a known service, has a README and is listed in `apps/README.md`;
- `AGENTS.md` mentions every top-level folder, and the internal page `specs/reading-the-specs.md` links to every section;
- open questions are numbered without gaps;
- no source file of an SDK is over 400 lines, tests and what ESLint checks aside (the TypeScript and JavaScript of the converter and of the React Native SDK), and none of those in `long-files.json`, which were longer when the limit came, has grown. A file that got shorter is a warning until `node .agents/skills/repo-check/scripts/long-files.mjs --lower` lowers its number;
- every number on `specs/architecture/shared-numbers.md`, the defaults of the options and the built-in lists of masking are the same in the code of each SDK as in the specs. `.agents/skills/repo-check/shared-numbers.json` says where the code has them, by name;
- a README that lists the source files of an SDK, as `sdks/ios/README.md` and `sdks/flutter/README.md` do, lists every one and none that is gone. A folder listed alone stands for all in it. `FILE_LISTS` in `scripts/doc-lists.mjs` names the lists;
- the tables in `specs/features/index.md` and `specs/feature-specs/index.md` do not say how far a feature is built;
- no file git would commit holds a private key or a token in a known format (GitHub, AWS, Google, Stripe, Slack, npm, Anthropic, OpenAI). A made-up value that only looks like one may carry `repo-check: not a secret` on its line.

It does not measure functions, which needs a JDK. `node .agents/skills/repo-check/scripts/complex-functions.mjs` does: no Kotlin function of an SDK in `complex-functions.json`, which was over detekt's limit for complexity or length when the check came, has grown. The check before a commit and the workflow `native-kotlin` run it. A function that got smaller is a warning until the same script with `--lower` lowers its number.

## Step 2: Review what the script cannot check

Read the pages involved and compare them. Look for:

1. **Contradictions with decisions.** Does any spec page, README or `AGENTS.md` say something an accepted decision rules out? Check scope, toolkits, build order, masking, delivery, images and tooling.
2. **Decisions that did not spread.** For each decision, do the pages it affects reflect it? The "Fixed by decisions" lists in `specs/format/index.md` and `specs/api/index.md`, the platform pages, `specs/architecture/overview.md`, `specs/principles.md` and `apps/README.md` are the usual places.
3. **Stale open questions.** Is any question in `specs/open-questions.md` already answered by a decision or a spec? Does any page say "not decided" about something that has been decided?
4. **Missing open questions.** Does any page raise something undecided that is not in `specs/open-questions.md`?
5. **Terms.** Is every term used the way `specs/glossary.md` defines it? Does a page introduce a term the glossary lacks?
6. **Wrong place.** Are there plans, task lists or notes anywhere in the repo, `specs/` included? Is there spec content in a README or `AGENTS.md` that exists nowhere in `specs/`?
7. **Stale placeholders.** Does a README say "Not started" for a folder that now has code?
8. **Code against specs.** Once SDK or converter code exists: does the public API or the emitted format differ from the accepted specs?
9. **What a change made untrue.** Search `specs/`, the READMEs and the changelogs under `Unreleased` for the names of what changed: the feature, the event, the option, the class and the file. Read each hit as it stands now. A sentence that was right before the change can be wrong or lack something after it, such as a list of what an event says, or "not built" for what is built now.

When two pages disagree, accepted decisions win over everything else, and an accepted page wins over a draft.

## Step 3: Fix what is safe to fix

You may fix, without asking:

- broken links, wrong numbering and missing entries in index tables and lists;
- a page or README that plainly lags behind an accepted decision, when the fix only restates the decision;
- an open question that a decision has clearly answered: remove it, and renumber the rest;
- a missing glossary entry for a term the specs already define;
- formatting and frontmatter problems the script reports.

You must not:

- change any page's `status`;
- change the meaning of a decision, or edit an accepted decision's Decision section. A changed decision is a new decision record;
- choose between two pages that disagree when no accepted decision settles it;
- delete, move or rename files;
- add tool-specific instruction files. Agent instructions live in `AGENTS.md` only.

Anything in the second list goes in the report for the project owner.

After fixing, run the script again and confirm it reports no new errors.

## Step 4: Report

Give a short report with these parts, in this order:

1. **Result:** how many errors and warnings the script reported before and after your fixes.
2. **Fixed:** each change you made, with the file.
3. **Needs the owner:** each thing you could not fix, with the files involved and the question to answer.
4. **Nothing found:** say so plainly when that is the case.

When you run unattended, such as on a schedule, put the date at the top of the report and send it where the run was set up to send it, never as a file in this repo. Do not ask questions; put them under "Needs the owner".

## When it runs by itself

The script runs in four places, with no agent involved. The first three are local git hooks in `.githooks/`, turned on per clone by `git config core.hooksPath .githooks`, which `pnpm install` runs.

| When                                           | Where                              | What it does                                                                                                                                             |
| ---------------------------------------------- | ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Before every commit, on any branch             | `.githooks/pre-commit`             | Formats the staged Markdown files with Prettier, lints the staged code with `scripts/lint-changed.mjs`, then runs the script. An error stops the commit. |
| After every commit on `main`                   | `.githooks/post-commit`            | Runs the script with `--commit HEAD` and prints the findings, including the commit warnings. Never blocks.                                               |
| Before a push to `main`                        | `.githooks/pre-push`               | Runs the script. An error stops the push.                                                                                                                |
| On every push to `main` and every pull request | `.github/workflows/repo-check.yml` | Runs the script with `--commit HEAD`, and `pnpm format:check` in a separate job. An error fails the run.                                                 |

Warnings never stop a commit or a push. Do not use `--no-verify` to get past an error; fix the error.

The title of a commit is checked too, by `.githooks/commit-msg`, and that of a pull request by `.github/workflows/pr-title.yml`, both with `scripts/title.mjs`. `AGENTS.md` has the format.

None of these can do the review in Step 2. After a commit to `main` that touched `specs/`, `AGENTS.md` or a README, the agent that made the commit does Step 2 for the pages it touched and fixes what it finds in a follow-up commit.

## Keeping this skill current

When the repo gains a new structural rule, such as a new top-level folder, a new naming convention or a new list that must stay in sync, add a check for it to `scripts/check.mjs` and a line to Step 1 in the same change.
