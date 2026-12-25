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
);
