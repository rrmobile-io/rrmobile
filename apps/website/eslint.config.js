import js from "@eslint/js";
import { defineConfig, globalIgnores } from "eslint/config";
import reactHooks from "eslint-plugin-react-hooks";
import globals from "globals";
import tseslint from "typescript-eslint";

export default defineConfig(
  // What the build writes, and the list of routes, which TanStack Router writes.
  globalIgnores(["dist/", ".output/", "src/routeTree.gen.ts"]),
  js.configs.recommended,
  tseslint.configs.recommended,
  reactHooks.configs.flat.recommended,
  // A warning by default, and CI passes with a warning.
  { rules: { "react-hooks/exhaustive-deps": "error" } },
  { rules: { "max-lines": ["error", 400] } },
  { files: ["scripts/**"], languageOptions: { globals: globals.node } },
  // Loaded by the page as it is, and not as a module.
  {
    files: ["public/**"],
    languageOptions: { sourceType: "script", globals: globals.browser },
  },
);
