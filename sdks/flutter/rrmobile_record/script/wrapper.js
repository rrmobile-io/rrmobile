// rrmobile_record's script for the web (specs/feature-specs/016-flutter-on-the-web.md).
//
// On the web rrweb owns a recording, and the Flutter recorder is its guest. This script is how
// the guest's events enter rrweb's stream: it holds the rrweb record plugin `rrmobile/flutter@1`
// (rules 43 to 49), calls the converter, and places a frame for each layer of a Flutter view
// (rules 50 to 58). It reads nothing of the Flutter screen itself: the Dart recorder reads it,
// masks it and hands over wireframes, so nothing unmasked reaches this script (rule 3).
//
// A page that starts rrweb itself loads this script first, and lists the plugin:
//
//   record({ emit, plugins: [rrmobileFlutter()], blockSelector: rrmobileFlutter.blockSelector })
//
// The names in code are not final. `rrmobileFlutter.guest` is the Dart recorder's entry, and
// changes without notice.
(function (global) {
  'use strict'

  // A page that lists the plugin loads this script itself, and the Dart recorder loads it where
  // the page did not. The first copy stays: a second would be a second plugin, which the guest
  // does not talk to.
  if (typeof global.rrmobileFlutter === 'function' && global.rrmobileFlutter.guest) return

  // The parts, in the order of build.mjs.
})(typeof globalThis !== 'undefined' ? globalThis : self)
