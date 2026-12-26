package io.rrmobile.android.internal.web

/** The first part of [WebPageScript]: its constants and state, the bridge, and the options. */
internal object WebPageSetup {
    const val JS = """
(function () {
  'use strict';
  var BRIDGE = __RRM_BRIDGE__;
  var SCRIPT_URL = __RRM_SCRIPT_URL__;
  var SCRIPT_INTEGRITY = __RRM_SCRIPT_INTEGRITY__;
  var KEEP_DATA_URLS = __RRM_KEEP_DATA_URLS__;
  var KEY = Symbol.for('rrmobile.web');
  var BLOCK_MARK = 'data-rrm-block';
  var IGNORE_MARK = 'data-rrm-ignore';
  var BLOCK = 1, IGNORE = 2, MASK = 4, KEYWORD = 8;
  // Every input goes through maskInput, which applies the recording's rules.
  var EVERY_INPUT = { color: true, date: true, 'datetime-local': true, email: true, month: true, number: true, range: true, search: true, tel: true, text: true, time: true, url: true, week: true, textarea: true, select: true, password: true };
  var has = Object.prototype.hasOwnProperty;
  // Taken before the page's own scripts run, which may replace them.
  var stringify = JSON.stringify, parse = JSON.parse;
  var LETTER = /\p{L}/u, DIGIT = /\p{Nd}/u, UPPER = /\p{Lu}/u, LOWER = /\p{Ll}/u;
  var CSS_URL = /url\(\s*(?:"\s*(data|blob):[^"]*"|'\s*(data|blob):[^']*'|(data|blob):[^)]*)\s*\)/gi;

  var bridge = window[BRIDGE];
  if (!bridge || typeof bridge.postMessage !== 'function') return;
  if (has.call(window, KEY)) return;

  var isTop = window.top === window;
  // A frame is recorded only when every page around it is of a listed origin (feature spec 004, rule 4):
  // its rrweb hands its events to the page around it. The browser names those origins, and the SDK
  // compares them with the list.
  var around = [];
  if (!isTop) {
    var ancestors = window.location.ancestorOrigins;
    if (!ancestors || !ancestors.length) return;
    for (var a = 0; a < ancestors.length; a++) around.push(String(ancestors[a]));
  }
  var parentController = null;
  if (!isTop) {
    try { parentController = window.parent[KEY] || null; } catch (e) { parentController = null; }
  }

  var options = null;
  var lib = null;
  var loading = false;
  var next = null;
  var stopRecording = null;
  var observer = null;
  var children = [];

  var controller = {
    adopt: function (child) { children.push(child); if (options) child.start(options); },
    release: function (child) { var i = children.indexOf(child); if (i >= 0) children.splice(i, 1); },
    start: function (compiled) { start(compiled); },
    stop: function () { stop(); }
  };
  try { Object.defineProperty(window, KEY, { value: controller, configurable: true }); } catch (e) { return; }

  function post(message) {
    try { bridge.postMessage(stringify(message)); } catch (e) {}
  }

  function fail(message, left) {
    post({ t: 'error', m: message, left: left === true });
  }

  // ------------------------------------------------------------ options --

  function compile(o) {
    var unreadable = [];
    function regex(spec) {
      try { return new RegExp(spec.source, (spec.flags || '') + 'u'); } catch (e) { unreadable.push(spec.source); return null; }
    }
    function matcher(list) {
      var exact = [], patterns = [];
      (list || []).forEach(function (item) {
        if (typeof item === 'string') { exact.push(item); return; }
        if (item && typeof item.source === 'string') { var re = regex(item); if (re) patterns.push(re); }
      });
      return { exact: exact, patterns: patterns };
    }
    var compiled = {
      raw: o,
      maskAllInputs: o.maskAllInputs === true,
      maskedKinds: o.maskInputKinds || [],
      keywords: o.maskTextKeywords || [],
      patterns: [],
      block: matcher(o.blockSelector),
      ignore: matcher(o.ignoreSelector),
      mask: matcher(o.maskTextSelector),
      known: new Map(),
      everything: false
    };
    (o.maskTextPatterns || []).forEach(function (spec) { var re = regex(spec); if (re) compiled.patterns.push(re); });
    if (unreadable.length) {
      compiled.everything = true;
      fail('JavaScript cannot read these regular expressions, so the page masks every text and every input value: ' + unreadable.join(', '), false);
    }
    return compiled;
  }

"""
}
