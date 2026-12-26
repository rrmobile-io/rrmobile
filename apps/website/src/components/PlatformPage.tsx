import { Link } from "@tanstack/react-router";
import { ArrowLeft, Check, Minus } from "lucide-react";
import { useEffect } from "react";

import { platformDetails } from "../lib/content.ts";
import { appSlugAt, hasPhoneDemo } from "../lib/demos.ts";
import { platformBySlug, platforms, site } from "../site.config.ts";
import type { PlatformSlug } from "../site.config.ts";
import { Demo } from "./demo/Demo.tsx";
import { PlatformMark } from "./PlatformMark.tsx";

/**
 * The top of each platform's page is in the platform's own color, with text that reads on it
 * at 4.5:1 or more. Text there is never dimmed, and the facts sit on a wash that keeps that contrast.
 */
const HERO: Record<PlatformSlug, { section: string; fact: string }> = {
  android: { section: "bg-android text-android-ink", fact: "bg-white/30" },
  ios: {
    section: "bg-gradient-to-b from-white to-ios text-ios-ink",
    fact: "bg-white/70",
  },
  flutter: { section: "bg-flutter text-flutter-ink", fact: "bg-black/15" },
  "react-native": {
    section: "bg-react-native text-react-native-ink",
    fact: "bg-white/30",
  },
  kmp: { section: "bg-kmp text-kmp-ink", fact: "bg-black/15" },
};

/**
 * A platform's page. With `demo`, one of the platform's demo addresses such as `web` in
 * `/flutter/web`, the page opens at its demo, with that app chosen.
 */
export function PlatformPage({
  slug,
  demo,
}: {
  slug: PlatformSlug;
  demo?: string;
}) {
  const platform = platformBySlug(slug);

  // An address of a demo lands at the demo, as a link to `#demo` does.
  useEffect(() => {
    if (demo) document.getElementById("demo")?.scrollIntoView();
  }, [slug, demo]);

  if (!platform) return null;
  const details = platformDetails[slug];

  return (
    <>
      <section className={`${HERO[slug].section} border-b border-black/5`}>
        <div className="section py-14 sm:py-20">
          <Link
            to="/"
            className="inline-flex items-center gap-1.5 text-sm font-medium underline-offset-4 hover:underline"
          >
            <ArrowLeft className="size-4" aria-hidden />
            All platforms
          </Link>
          <div className="mt-8 flex flex-col gap-6 sm:flex-row sm:items-center">
            <PlatformMark
              slug={slug}
              className="size-16 text-xl shadow-lg ring-4 ring-white/40"
            />
            <div>
              <p className="text-sm font-semibold tracking-wide uppercase">
                {platform.statusLabel}
              </p>
              <h1 className="mt-1 text-4xl font-semibold tracking-tight sm:text-6xl">
                {site.name} for {platform.name}
              </h1>
            </div>
          </div>
          <p className="mt-6 max-w-2xl text-lg leading-relaxed">
            {platform.summary}
          </p>
          <dl className="mt-10 grid max-w-3xl gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {details.facts.map((fact) => (
              <div
                key={fact.label}
                className={`rounded-2xl px-4 py-3 ring-1 ring-black/5 ${HERO[slug].fact}`}
              >
                <dt className="text-xs font-semibold tracking-wide uppercase">
                  {fact.label}
                </dt>
                <dd className="mt-1 text-[0.95rem]">{fact.value}</dd>
              </div>
            ))}
          </dl>
        </div>
      </section>

      <section className="section py-16 sm:py-20">
        {details.note ? (
          <p className="mx-auto mb-12 max-w-3xl rounded-2xl border border-slate-200 bg-slate-50 px-5 py-4 text-sm text-slate-700 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-300">
            {details.note}
          </p>
        ) : null}
        <div className="mx-auto grid max-w-5xl gap-5 md:grid-cols-2">
          <div className="card p-7">
            <h2 className="text-xl font-semibold text-slate-900 dark:text-white">
              {platform.status === "recording"
                ? "What it records"
                : "What it will record"}
            </h2>
            <ul className="mt-5 space-y-3.5">
              {details.records.map((line) => (
                <li
                  key={line}
                  className="flex gap-3 text-sm leading-relaxed text-slate-600 dark:text-slate-300"
                >
                  <Check
                    className="mt-0.5 size-4 shrink-0 text-brand-600 dark:text-brand-400"
                    aria-hidden
                  />
                  {line}
                </li>
              ))}
            </ul>
          </div>
          <div className="card p-7">
            <h2 className="text-xl font-semibold text-slate-900 dark:text-white">
              What it does not record
            </h2>
            <ul className="mt-5 space-y-3.5">
              {details.doesNot.map((line) => (
                <li
                  key={line}
                  className="flex gap-3 text-sm leading-relaxed text-slate-600 dark:text-slate-300"
                >
                  <Minus
                    className="mt-0.5 size-4 shrink-0 text-slate-400"
                    aria-hidden
                  />
                  {line}
                </li>
              ))}
            </ul>
          </div>
        </div>
        {site.repoUrl ? (
          <p className="mt-10 text-center text-sm text-slate-600 dark:text-slate-400">
            The code lives in{" "}
            <a
              href={`${site.repoUrl}/tree/main/sdks/${slug}`}
              className="font-medium text-brand-700 hover:underline dark:text-brand-300"
            >
              sdks/{slug}
            </a>{" "}
            on GitHub.
          </p>
        ) : null}
      </section>

      {hasPhoneDemo(slug) ? (
        <section className="section pb-20">
          {/* Keyed by the address, so another address starts from its own app. */}
          <Demo
            key={demo ?? ""}
            initial={slug}
            app={demo ? appSlugAt(slug, demo) : undefined}
          />
        </section>
      ) : null}

      <section className="border-t border-slate-200 py-14 dark:border-slate-800">
        <div className="section">
          <h2 className="text-center text-sm font-semibold text-slate-900 dark:text-white">
            Other platforms
          </h2>
          <ul className="mx-auto mt-6 flex max-w-3xl flex-wrap justify-center gap-3">
            {platforms
              .filter((other) => other.slug !== slug)
              .map((other) => (
                <li key={other.slug}>
                  <Link
                    to="/$platform"
                    params={{ platform: other.slug }}
                    className="flex items-center gap-3 rounded-full border border-slate-200 py-1.5 pr-4 pl-1.5 text-sm font-medium text-slate-800 transition hover:border-brand-300 dark:border-slate-800 dark:text-slate-200 dark:hover:border-brand-700"
                  >
                    <PlatformMark
                      slug={other.slug}
                      className="size-8 text-[11px]"
                    />
                    {other.name}
                  </Link>
                </li>
              ))}
          </ul>
        </div>
      </section>
    </>
  );
}
