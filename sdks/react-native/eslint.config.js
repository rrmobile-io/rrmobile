import js from "@eslint/js";
import { defineConfig, globalIgnores } from "eslint/config";
import globals from "globals";
import tseslint from "typescript-eslint";

export default defineConfig(
  globalIgnores(["*/android/", "*/ios/"]),
  js.configs.recommended,
  tseslint.configs.recommended,
  { ignores: ["*/test/**"], rules: { "max-lines": ["error", 400] } },
  // Expo's tools load the config plugin with `require`.
  {
    files: ["**/app.plugin.js"],
    languageOptions: { sourceType: "commonjs", globals: globals.node },
    rules: { "@typescript-eslint/no-require-imports": "off" },
  },
);
