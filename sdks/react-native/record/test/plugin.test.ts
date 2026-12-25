// The Expo config plugin (specs/platforms/react-native.md, "Expo"). Expo's tools are not here,
// so the test gives the plugin a stand-in for expo/config-plugins that runs each change at once.
import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";

const plugin = createRequire(import.meta.url)("../app.plugin.js");

type Property = { type: string; key?: string; value?: string };

/** Runs the plugin on an app with these Podfile and Gradle properties, and returns what it left. */
function run(
  options: unknown,
  podfile: Record<string, string>,
  gradle: Property[],
) {
  const root = mkdtempSync(join(tmpdir(), "rrmobile-plugin-"));
  mkdirSync(join(root, "node_modules/expo"), { recursive: true });
  writeFileSync(
    join(root, "node_modules/expo/config-plugins.js"),
    `module.exports = {
      withPodfileProperties: (config, change) => (change({ modResults: config.podfile }), config),
      withGradleProperties: (config, change) => (change({ modResults: config.gradle }), config),
    };`,
  );
  plugin({ _internal: { projectRoot: root }, podfile, gradle }, options);
  return { podfile, gradle };
}

test("the iOS deployment target is raised to 17, and a newer one is kept (rule 1)", () => {
  assert.equal(run(undefined, {}, []).podfile["ios.deploymentTarget"], "17.0");
  assert.equal(
    run(undefined, { "ios.deploymentTarget": "15.1" }, []).podfile[
      "ios.deploymentTarget"
    ],
    "17.0",
  );
  assert.equal(
    run(undefined, { "ios.deploymentTarget": "18.2" }, []).podfile[
      "ios.deploymentTarget"
    ],
    "18.2",
  );
});

test("without the option compose, the Gradle properties are left alone (rule 2)", () => {
  const kept = [{ type: "property", key: "hermesEnabled", value: "true" }];
  assert.deepEqual(run(undefined, {}, [...kept]).gradle, kept);
  assert.deepEqual(run({}, {}, [...kept]).gradle, kept);
  assert.deepEqual(run({ compose: false }, {}, [...kept]).gradle, kept);
  assert.deepEqual(run({ compose: "true" }, {}, [...kept]).gradle, kept);
});

test("compose: true sets rrmobile.compose=true once (rule 2)", () => {
  const added = run({ compose: true }, {}, [
    { type: "property", key: "hermesEnabled", value: "true" },
  ]).gradle;
  assert.deepEqual(added, [
    { type: "property", key: "hermesEnabled", value: "true" },
    { type: "property", key: "rrmobile.compose", value: "true" },
  ]);
  const changed = run({ compose: true }, {}, [
    { type: "property", key: "rrmobile.compose", value: "false" },
  ]).gradle;
  assert.deepEqual(changed, [
    { type: "property", key: "rrmobile.compose", value: "true" },
  ]);
});
