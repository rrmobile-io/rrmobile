# website

The public site at www.rrmobile.io: a landing page in the spirit of rrweb.com, one page per platform, the spec site under `/docs` and a live demo of the example apps. Built with TanStack Start and prerendered to static files for GitHub Pages.

## Run it

From the repo root:

```shell
pnpm --filter website dev
```

This serves the site at `http://localhost:4200`. `/docs` is not served in dev; run `pnpm docs:dev` for the spec site.

Build what GitHub Pages serves, with the docs, and check every link:

```shell
pnpm --filter website build:pages
```

Then serve the build the way GitHub Pages does, at `http://localhost:4300`:

```shell
pnpm --filter website preview
```

`pnpm --filter website build` builds the website alone, with its security policy, and `pnpm --filter website typecheck` checks its types.

## Settings

Everything the site can be told lives in [`src/site.config.ts`](src/site.config.ts):

| Setting             | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `site.repoUrl`      | The GitHub repo. GitHub links stay hidden while it is `null`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| `collectorUrl`      | The collector the demo reads from. `VITE_COLLECTOR_URL` overrides it, for example to try the demo against a local one.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| `appetize.apps`     | Each platform's example apps on Appetize, one for each phone: its public key, phone, OS version, screen and sample replay. React Native has four, its bare app and its Expo app, each built for Android and for iOS, and its demo, on the tab React Native/Expo, has a switch between the two apps and one between the two phones. The keys come from `VITE_APPETIZE_PUBLIC_KEY_ANDROID`, `VITE_APPETIZE_PUBLIC_KEY_IOS`, `VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_ANDROID`, `VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_IOS`, `VITE_APPETIZE_PUBLIC_KEY_EXPO_ANDROID` and `VITE_APPETIZE_PUBLIC_KEY_EXPO_IOS`, which the website workflow takes from the repository variables of the same names without `VITE_`. Without its key, the Android demo stays off and its sample replay plays, and every other demo says it is on its way. |
| `appetize.mode`     | `window` opens the phone in a small window (Appetize's free plan); `embed` puts it in the page (a paid plan).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| `demo`              | The session length, when the page gives up waiting, and the retention it tells visitors.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| `platforms`, `docs` | The platform pages with their status, and the links into `/docs`. Link only to published spec pages: accepted, and never a decision, which is internal.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |

## How the build works

1. `vite build` prerenders `/`, each platform page and `404.html` into `dist/client`.
2. [`scripts/add-csp.mjs`](scripts/add-csp.mjs) writes a Content-Security-Policy into each of those pages, with the hashes of its inline scripts. `pnpm --filter website build` runs both steps. A new third-party host the site talks to goes into that script, and into the Security section of the spec.
3. [`scripts/build-pages.mjs`](scripts/build-pages.mjs) builds the spec site with `DOCS_BASE=/docs/`, builds the website and copies the docs into `dist/client/docs`.
4. [`scripts/check-links.mjs`](scripts/check-links.mjs) fails the build when a link or asset of the website leads nowhere, `/docs` included.
5. [`.github/workflows/website.yml`](../../.github/workflows/website.yml) runs that build on a push to `main` that changes the site or `specs/`, and deploys `dist/client` with GitHub's own Pages actions.

The sample replays are recordings of the shop flow, converted to rrweb events: `public/sample-replay.json` of `apps/android`, and `public/sample-replay-ios.json` of `apps/ios`. To replace one, record a new one with the collector service and save its events with `?format=rrweb`.
