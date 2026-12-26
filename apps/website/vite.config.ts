import tailwindcss from "@tailwindcss/vite";
import { tanstackStart } from "@tanstack/react-start/plugin/vite";
import viteReact from "@vitejs/plugin-react";
import { defineConfig } from "vite";

import { demoAddresses } from "./src/lib/demos.ts";
import { platforms } from "./src/site.config.ts";

const port = Number(process.env.PORT) || 4200;

export default defineConfig({
  server: { port, strictPort: true },
  plugins: [
    tailwindcss(),
    tanstackStart({
      // Every page is rendered to static HTML when the site is built, for GitHub Pages.
      prerender: {
        enabled: true,
        crawlLinks: true,
        failOnError: true,
        // `/android` is written as `android.html`, which GitHub Pages serves at `/android` without a redirect.
        autoSubfolderIndex: false,
        // /docs is the spec site, built by VitePress and copied in by scripts/build-pages.mjs.
        filter: (page) =>
          !page.path.startsWith("/docs") && !page.path.includes("#"),
      },
      pages: [
        { path: "/" },
        ...platforms.map((platform) => ({ path: `/${platform.slug}` })),
        // The address of each demo, such as /flutter/web: no link leads to one, so each is named here.
        ...platforms.flatMap((platform) =>
          demoAddresses(platform.slug).map((address) => ({
            path: `/${platform.slug}/${address}`,
          })),
        ),
        { path: "/404", prerender: { enabled: true, outputPath: "/404.html" } },
      ],
    }),
    viteReact(),
  ],
});
