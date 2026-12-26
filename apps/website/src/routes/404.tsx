import { createFileRoute } from "@tanstack/react-router";

import { NotFound } from "../components/NotFound.tsx";

// Prerendered as 404.html, the page GitHub Pages serves for an unknown address.
export const Route = createFileRoute("/404")({
  head: () => ({
    meta: [
      { title: "Not found · rrmobile" },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: NotFound,
});
