---
name: security-review
description: Reviews a change for security before it is committed to rrmobile, and interviews the project owner about anything wrong before the commit is made. Covers secrets and personal data, privacy, abuse and cost, the supply chain, and the integrity of the SDKs, apps and site. Use before every commit, however it is asked for (a message or a commit button), and when asked for a security review.
---

# security-review

Every commit to rrmobile gets a security review before it is made. The repo is public: what a commit holds is public once it is pushed, and deleting it later does not take it back.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Run the repo check

```
pnpm check
```

Among other things it fails on a private key or a token in a known format in any file git would commit. Fix every error before going on.

## Step 2: Read the whole change

Read `git status`, `git diff` and `git diff --staged`, and every new file in full. Follow what the change reaches: a new dependency, a new public asset, a new route or a new place data goes.

## Step 3: Check it

Go through every group. Skip an item only when the change cannot touch it.

**Basics**

- No secret, key or token, and no private config such as `.env`, `local.properties`, a keystore or a real `google-services.json`. Public keys an app ships with are fine, and are treated as public.
- No personal data: real names, emails, phone numbers, addresses, device IDs or account data in code, fixtures, recordings or pictures. Apps and samples use fake data only. A recording added to the repo holds no typed values, IDs or metadata beyond what the SDK always sends.
- Nothing private about the owner's infrastructure: internal hostnames, cloud project or account IDs, bucket names, admin addresses or deploy details.
- Build output, caches and local files stay ignored by git.
- Code or assets copied in may be published under MIT, and name their source.

**Privacy**

- The SDKs keep the [principles](../../../specs/principles.md): no pixels, typed input masked by default, nothing sent anywhere the app did not configure. A change that records more, or sends more, is in an accepted spec first.
- The website keeps its promises: no cookies and no analytics before a visitor accepts them, declining as easy as accepting, and no third party beyond those the site names in the demo's privacy note, the footer and the question about Google Analytics, and all three stay true. No link of the page holds a demo's token, since Google Analytics reports the links a visitor follows to other sites.
- Wherever a token, key or recording travels (an address, a log, storage, a third party), only those meant to see it can.

**Abuse and cost**

- For every public route, upload, demo or job the change adds: who can call it, how often and with how much data, and what limits it.

**Supply chain**

- A new or updated dependency is needed, maintained, from the publisher you expect, and locked (`pnpm-lock.yaml`, Gradle or Swift Package Manager). It runs no install script unless `allowBuilds` in `pnpm-workspace.yaml` allows it. `minimumReleaseAge` there is never lowered.
- A workflow asks for the least `permissions` it needs, never checks out a pull request's code in `pull_request_target`, puts no untrusted `${{ }}` value inside `run:`, and deploys only from `main` of this repo. A new action comes from a publisher you know.
- A script loaded from a CDN carries a Subresource Integrity hash when its file is versioned.

**Integrity**

- No HTML is built from data: no `innerHTML` or `dangerouslySetInnerHTML` except with constants. Replayed content stays inside rrweb's player, whose iframe runs no scripts.
- The website keeps its Content-Security-Policy (`apps/website/scripts/add-csp.mjs`). A new inline script or third-party host is added to it on purpose, and the Security section of the website spec says so.
- A window or link to another site opens with no way back into the page: `noopener`, or the opener cleared.
- Server code checks every path and parameter it receives.
- Android: no newly exported component, no cleartext traffic, no logging of recorded content. A web view gets a JavaScript bridge only for the origins its app lists ([feature 004](../../../specs/feature-specs/004-web-views.md)).

## Step 4: Decide

- **Nothing found.** Say so in one line, such as "Security review: nothing found", and commit.
- **Anything wrong or uncertain.** Do not commit. Interview the project owner: for each finding say what it is, how severe it is and the fix you propose, and let them choose. Apply the fixes they choose, run Step 1 again, then commit. Never commit around a finding without the owner's answer, and never weaken a check to make a finding go away.

Severity:

| Severity | Meaning                                                                                                      |
| -------- | ------------------------------------------------------------------------------------------------------------ |
| High     | Exposes a secret or personal data, or lets someone run code or act as someone else. Fixed before any commit. |
| Medium   | Breaks a promise the project makes, or weakens a defense in a way someone could use.                         |
| Low      | Defense in depth and hygiene.                                                                                |

## Step 5: Record

- A rule a review settles goes into the spec of the area it protects, so the next review checks it.
- Findings stay in the conversation, never in the repo: a public list of open weaknesses helps only an attacker. Findings about systems outside this repo go to the owner the same way.
- Name the risks the owner accepted in the review's summary.
