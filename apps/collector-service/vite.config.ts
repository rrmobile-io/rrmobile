import tailwindcss from "@tailwindcss/vite";
import { tanstackStart } from "@tanstack/react-start/plugin/vite";
import viteReact from "@vitejs/plugin-react";
import { defineConfig } from "vite";

import { ingestSocket } from "./src/server/socket.vite.ts";

const port = Number(process.env.PORT) || 4100;

export default defineConfig({
  // Every network interface, so an emulator or a phone on the same network can post to it.
  server: { port, strictPort: true, host: true },
  // The licenses of what is built in, for the published package.
  build: { license: { fileName: ".vite/license.json" } },
  plugins: [tailwindcss(), tanstackStart(), viteReact(), ingestSocket()],
});
