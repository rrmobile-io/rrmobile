import js from "@eslint/js";
import { defineConfig, globalIgnores } from "eslint/config";
import globals from "globals";
import tseslint from "typescript-eslint";

export default defineConfig(
  globalIgnores(["build/", "dist/"]),
  js.configs.recommended,
  tseslint.configs.recommended,
  // What runs in Node: the build script and the test of its file.
  { files: ["**/*.mjs"], languageOptions: { globals: globals.node } },
  { ignores: ["test/**"], rules: { "max-lines": ["error", 400] } },
  // Longer when the limit came: each is held to the length it had, until it is split.
  { files: ["src/compose-plugin.ts"], rules: { "max-lines": ["error", 867] } },
  { files: ["src/converter.ts"], rules: { "max-lines": ["error", 1041] } },
  { files: ["src/render.ts"], rules: { "max-lines": ["error", 727] } },
  { files: ["src/style.ts"], rules: { "max-lines": ["error", 451] } },
);
