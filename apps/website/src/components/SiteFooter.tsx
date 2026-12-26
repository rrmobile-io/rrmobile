import { Link } from "@tanstack/react-router";

import { Logo } from "./Logo.tsx";
import { WEB_DEMO_LOADS } from "../lib/webDemo.ts";
import { webDemoHosts, webDemoPlatforms } from "../lib/demos.ts";
import { analytics, demo, docs, platforms, site } from "../site.config.ts";

const heading =
  "text-xs font-semibold tracking-wider text-slate-900 uppercase dark:text-white";
const item =
  "text-sm text-slate-600 transition hover:text-brand-700 dark:text-slate-400 dark:hover:text-brand-300";

export function SiteFooter() {
  const webHosts = webDemoHosts();
  // What each web build loads from other sites, one sentence for each platform that has one.
  const webLoads = webDemoPlatforms()
    .map((platform) =>
      WEB_DEMO_LOADS[platform.slug]
        ? ` ${platform.name}'s loads ${WEB_DEMO_LOADS[platform.slug]}.`
        : "",
    )
    .join("");
  return (
    <footer className="border-t border-slate-200 bg-slate-50/60 dark:border-slate-800 dark:bg-slate-900/40">
      <div className="section grid gap-10 py-14 sm:grid-cols-2 lg:grid-cols-[1.4fr_1fr_1fr_1fr]">
        <div className="max-w-xs">
          <Logo />
          <p className="mt-4 text-sm leading-relaxed text-slate-600 dark:text-slate-400">
            Session replay for mobile apps. Records the screen's structure,
            never its pixels, and replays it in rrweb's player.
          </p>
        </div>
        <div>
          <h2 className={heading}>Platforms</h2>
          <ul className="mt-4 space-y-2.5">
            {platforms.map((platform) => (
              <li key={platform.slug}>
                <Link
                  to="/$platform"
                  params={{ platform: platform.slug }}
                  className={item}
                >
                  {platform.name}
                </Link>
              </li>
            ))}
          </ul>
        </div>
        <div>
          <h2 className={heading}>Docs</h2>
          <ul className="mt-4 space-y-2.5">
            <li>
              <a href={docs.start} className={item}>
                Getting started
              </a>
            </li>
            <li>
              <a href={docs.install} className={item}>
                Install
              </a>
            </li>
            <li>
              <a href={docs.webViews} className={item}>
                Web views
              </a>
            </li>
            <li>
              <a href={docs.masking} className={item}>
                Default masking
              </a>
            </li>
          </ul>
        </div>
        <div>
          <h2 className={heading}>Project</h2>
          <ul className="mt-4 space-y-2.5">
            {site.repoUrl ? (
              <li>
                <a href={site.repoUrl} className={item}>
                  GitHub
                </a>
              </li>
            ) : null}
            <li>
              <span className="text-sm text-slate-600 dark:text-slate-400">
                Open source, MIT license
              </span>
            </li>
            <li>
              <Link to="/" hash="demo" className={item}>
                Live demo
              </Link>
            </li>
          </ul>
        </div>
      </div>
      <div className="border-t border-slate-200 dark:border-slate-800">
        <div className="section flex flex-col gap-2 py-6 text-xs text-slate-500 sm:flex-row sm:justify-between dark:text-slate-400">
          <p>© {new Date().getFullYear()} rrmobile contributors.</p>
          <p>
            {analytics.measurementId ? (
              <>
                This site counts visits with Google Analytics, and sets its
                cookies, only if you accept.{" "}
                <button
                  type="button"
                  data-analytics-choice
                  className="cursor-pointer underline underline-offset-2 hover:text-brand-700 dark:hover:text-brand-300"
                >
                  Change your choice
                </button>
                .
              </>
            ) : (
              "This site sets no cookies."
            )}{" "}
            Replays load the example app's product photos from dummyjson.com,
            and the live demo's phone runs on Appetize.
            {webHosts.length > 0
              ? ` A demo on the web runs in your own browser, from ${webHosts.join(" and ")}.${webLoads}`
              : ""}{" "}
            The demo records your taps in the app and keeps them for{" "}
            {demo.keptDays} days; what you type is masked.
          </p>
        </div>
      </div>
    </footer>
  );
}
