#!/usr/bin/env node
// Builds the package's script for the web, assets/rrmobile_flutter.js, from the parts beside this
// file. A page loads the script with one tag, so it is one file, and the package holds it as it is
// built here. The parts are put one after the other inside wrapper.js, as they are: they share one
// scope, and none of them runs on its own.
//
//   node sdks/flutter/rrmobile_record/script/build.mjs
//
// Run it after every change to a part. test/script/plugin.test.mjs fails when that was forgotten.

import { readFileSync, writeFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'

/** The parts, in the order they run. */
const PARTS = ['state', 'page', 'typed', 'html', 'layers', 'view', 'guest', 'plugin']
const PLACE = '  // The parts, in the order of build.mjs.\n'
const NOTE = '// Built by script/build.mjs from the parts in script/. Change those, and not this file.\n//\n'

const read = (name) => readFileSync(new URL(`${name}.js`, import.meta.url), 'utf8')

export const BUILT = fileURLToPath(new URL('../assets/rrmobile_flutter.js', import.meta.url))

/** The script as the parts make it now. */
export function build() {
  const [before, after] = read('wrapper').split(PLACE)
  const parts = PARTS.map((name) => read(name).replace(/^(?=.)/gm, '  '))
  return NOTE + before + parts.join('\n') + after
}

if (process.argv[1] === fileURLToPath(import.meta.url)) writeFileSync(BUILT, build())
