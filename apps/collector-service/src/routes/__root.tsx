import {
  HeadContent,
  Link,
  Outlet,
  Scripts,
  createRootRoute,
} from "@tanstack/react-router";
import { Radio } from "lucide-react";
import type { ReactNode } from "react";

import appCss from "../styles.css?url";

export const Route = createRootRoute({
  head: () => ({
    meta: [
      { charSet: "utf-8" },
      { name: "viewport", content: "width=device-width, initial-scale=1" },
      { title: "rrmobile local replay" },
    ],
    links: [{ rel: "stylesheet", href: appCss }],
  }),
  component: RootComponent,
  notFoundComponent: () => (
    <div className="mx-auto max-w-6xl px-6 py-16 text-center">
      <p className="text-lg font-medium">Nothing here.</p>
      <Link
        to="/"
        className="mt-2 inline-block text-sm text-indigo-600 hover:underline"
      >
        Back to the recordings
      </Link>
    </div>
  ),
});

function RootComponent() {
  return (
    <RootDocument>
      <header className="border-b border-slate-200 bg-white">
        <div className="mx-auto flex max-w-6xl items-center gap-3 px-6 py-3">
          <Link
            to="/"
            className="flex items-center gap-2 font-semibold tracking-tight"
          >
            <span className="flex size-7 items-center justify-center rounded-lg bg-indigo-600 text-white">
              <Radio className="size-4" aria-hidden />
            </span>
            rrmobile local replay
          </Link>
          <nav
            className="ml-auto flex items-center gap-1 text-sm"
            aria-label="Pages"
          >
            <NavLink to="/" exact>
              Recordings
            </NavLink>
            <NavLink to="/live">Live devices</NavLink>
          </nav>
        </div>
      </header>
      <main className="mx-auto max-w-6xl px-6 py-8">
        <Outlet />
      </main>
    </RootDocument>
  );
}

function NavLink({
  to,
  exact = false,
  children,
}: {
  to: "/" | "/live";
  exact?: boolean;
  children: ReactNode;
}) {
  return (
    <Link
      to={to}
      activeOptions={{ exact }}
      className="rounded-lg px-3 py-1.5 font-medium text-slate-500 hover:text-slate-900"
      activeProps={{ className: "bg-slate-100 text-slate-900" }}
    >
      {children}
    </Link>
  );
}

function RootDocument({ children }: Readonly<{ children: ReactNode }>) {
  return (
    <html lang="en">
      <head>
        <HeadContent />
      </head>
      <body>
        {children}
        <Scripts />
      </body>
    </html>
  );
}
