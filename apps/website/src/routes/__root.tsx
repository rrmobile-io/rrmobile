import {
  HeadContent,
  Outlet,
  Scripts,
  createRootRoute,
} from "@tanstack/react-router";
import type { ReactNode } from "react";

import { NotFound } from "../components/NotFound.tsx";
import { SiteFooter } from "../components/SiteFooter.tsx";
import { SiteHeader } from "../components/SiteHeader.tsx";
import { THEME_SCRIPT } from "../components/ThemeSwitch.tsx";
import { analytics, site } from "../site.config.ts";
import appCss from "../styles.css?url";

const description =
  "Open-source session replay for Android, iOS, Flutter, React Native and Kotlin Multiplatform apps. Records the UI as structure, never as screenshots, and replays it in rrweb.";

export const Route = createRootRoute({
  head: () => ({
    meta: [
      { charSet: "utf-8" },
      { name: "viewport", content: "width=device-width, initial-scale=1" },
      { title: `${site.name}: ${site.tagline.toLowerCase()}` },
      { name: "description", content: description },
      { name: "theme-color", content: "#1fe0bd" },
      { property: "og:site_name", content: site.name },
      {
        property: "og:title",
        content: `${site.name}: ${site.tagline.toLowerCase()}`,
      },
      { property: "og:description", content: description },
      { property: "og:url", content: site.url },
      { property: "og:type", content: "website" },
      { property: "og:image", content: `${site.url}${site.card.path}` },
      { property: "og:image:width", content: String(site.card.width) },
      { property: "og:image:height", content: String(site.card.height) },
      { property: "og:image:alt", content: site.card.alt },
      { name: "twitter:card", content: "summary_large_image" },
    ],
    links: [
      { rel: "stylesheet", href: appCss },
      { rel: "icon", href: "/favicon.svg", type: "image/svg+xml" },
    ],
  }),
  component: RootComponent,
  notFoundComponent: NotFound,
});

function RootComponent() {
  return (
    <RootDocument>
      <SiteHeader />
      <main>
        <Outlet />
      </main>
      <SiteFooter />
    </RootDocument>
  );
}

function RootDocument({ children }: Readonly<{ children: ReactNode }>) {
  return (
    // The theme script sets a class on <html> before React starts.
    <html lang="en" suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: THEME_SCRIPT }} />
        <HeadContent />
        {/* Asks the visitor, and loads Google Analytics only when they accept. The docs load the same file. */}
        {analytics.measurementId ? (
          <script
            defer
            src="/analytics.js"
            data-measurement-id={analytics.measurementId}
          />
        ) : null}
      </head>
      <body>
        {children}
        <Scripts />
      </body>
    </html>
  );
}
