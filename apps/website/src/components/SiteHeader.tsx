import { Link } from "@tanstack/react-router";
import { ChevronDown, Menu, X } from "lucide-react";
import { useState } from "react";

import { GitHubMark } from "./GitHubMark.tsx";
import { PlatformMark } from "./PlatformMark.tsx";
import { Logo } from "./Logo.tsx";
import { ThemeSwitch } from "./ThemeSwitch.tsx";
import { docs, platforms, site } from "../site.config.ts";

const navLink =
  "rounded-full px-3 py-2 text-sm font-medium text-slate-600 transition hover:bg-slate-100 hover:text-slate-900 dark:text-slate-300 dark:hover:bg-slate-800 dark:hover:text-white";

export function SiteHeader() {
  const [open, setOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 border-b border-slate-200/70 bg-white/80 backdrop-blur-lg dark:border-slate-800/70 dark:bg-slate-950/80">
      <nav className="section flex h-16 items-center gap-2" aria-label="Main">
        <Link
          to="/"
          className="mr-4 shrink-0"
          aria-label="rrmobile home"
          onClick={() => setOpen(false)}
        >
          <Logo />
        </Link>

        <div className="hidden items-center gap-1 md:flex">
          <div className="group relative">
            <button
              type="button"
              className={`${navLink} flex items-center gap-1`}
              aria-haspopup="true"
            >
              Platforms
              <ChevronDown
                className="size-4 transition group-focus-within:rotate-180 group-hover:rotate-180"
                aria-hidden
              />
            </button>
            <div className="invisible absolute top-full left-0 pt-2 opacity-0 transition group-focus-within:visible group-focus-within:opacity-100 group-hover:visible group-hover:opacity-100">
              <ul className="card w-72 p-2 shadow-xl shadow-slate-900/10">
                {platforms.map((platform) => (
                  <li key={platform.slug}>
                    <Link
                      to="/$platform"
                      params={{ platform: platform.slug }}
                      className="flex items-center gap-3 rounded-2xl p-2.5 transition hover:bg-slate-50 dark:hover:bg-slate-800"
                    >
                      <PlatformMark
                        slug={platform.slug}
                        className="size-9 text-xs"
                      />
                      <span>
                        <span className="block text-sm font-semibold text-slate-900 dark:text-white">
                          {platform.name}
                        </span>
                        <span className="block text-xs text-slate-500 dark:text-slate-400">
                          {platform.statusLabel}
                        </span>
                      </span>
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          </div>
          <a href={docs.home} className={navLink}>
            Docs
          </a>
        </div>

        <div className="ml-auto flex items-center gap-1.5">
          <ThemeSwitch />
          {site.repoUrl ? (
            <a
              href={site.repoUrl}
              className="flex size-9 items-center justify-center gap-2 rounded-full text-slate-600 transition hover:bg-slate-100 hover:text-slate-900 sm:w-auto sm:border sm:border-slate-200 sm:px-3.5 sm:text-sm sm:font-semibold sm:text-slate-700 dark:text-slate-300 dark:hover:bg-slate-800 dark:hover:text-white sm:dark:border-slate-700 sm:dark:text-slate-200"
            >
              <GitHubMark className="size-[1.1rem] sm:size-4" />
              <span className="max-sm:sr-only">Star us</span>
              <span className="sr-only"> on GitHub</span>
            </a>
          ) : null}
          <a
            href="/#demo"
            className="button-primary hidden px-4 py-2 sm:inline-flex"
          >
            Try the demo
          </a>
          <button
            type="button"
            className="flex size-9 items-center justify-center rounded-full text-slate-700 hover:bg-slate-100 md:hidden dark:text-slate-200 dark:hover:bg-slate-800"
            aria-expanded={open}
            aria-controls="mobile-menu"
            aria-label={open ? "Close the menu" : "Open the menu"}
            onClick={() => setOpen(!open)}
          >
            {open ? (
              <X className="size-5" aria-hidden />
            ) : (
              <Menu className="size-5" aria-hidden />
            )}
          </button>
        </div>
      </nav>

      {open ? (
        <div
          id="mobile-menu"
          className="border-t border-slate-200 bg-white md:hidden dark:border-slate-800 dark:bg-slate-950"
        >
          <div className="section space-y-1 py-4">
            <p className="px-3 pt-1 pb-2 text-xs font-semibold tracking-wider text-slate-400 uppercase">
              Platforms
            </p>
            {platforms.map((platform) => (
              <Link
                key={platform.slug}
                to="/$platform"
                params={{ platform: platform.slug }}
                onClick={() => setOpen(false)}
                className="flex items-center gap-3 rounded-2xl px-3 py-2.5 hover:bg-slate-50 dark:hover:bg-slate-900"
              >
                <PlatformMark
                  slug={platform.slug}
                  className="size-8 text-[11px]"
                />
                <span className="text-sm font-medium text-slate-900 dark:text-white">
                  {platform.name}
                </span>
                <span className="ml-auto text-xs text-slate-500 dark:text-slate-400">
                  {platform.statusLabel}
                </span>
              </Link>
            ))}
            <div className="my-3 border-t border-slate-200 dark:border-slate-800" />
            <a
              href={docs.home}
              className="block rounded-2xl px-3 py-2.5 text-sm font-medium text-slate-900 hover:bg-slate-50 dark:text-white dark:hover:bg-slate-900"
            >
              Docs
            </a>
            {site.repoUrl ? (
              <a
                href={site.repoUrl}
                className="block rounded-2xl px-3 py-2.5 text-sm font-medium text-slate-900 hover:bg-slate-50 dark:text-white dark:hover:bg-slate-900"
              >
                GitHub
              </a>
            ) : null}
            <a
              href="/#demo"
              onClick={() => setOpen(false)}
              className="button-primary mt-3 w-full"
            >
              Try the demo
            </a>
          </div>
        </div>
      ) : null}
    </header>
  );
}
