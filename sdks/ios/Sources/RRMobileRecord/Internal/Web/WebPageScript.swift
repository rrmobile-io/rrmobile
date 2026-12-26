import Foundation

/// The script the SDK adds to a recorded web view (feature 004, specs/platforms/ios.md#web-views).
/// WebKit runs it at the start of every document, in every frame. It does nothing in a document whose
/// origin is not listed. In any other it asks the SDK what to do, loads rrweb's record build when the
/// SDK says a recording started, and runs it with the recording's privacy rules.
///
/// The page talks to the SDK through two message handlers of `window.webkit.messageHandlers`:
/// - `bridge` takes `{"t":"hello","f":…,"a":…}` when the document starts, and `{"t":"next","f":…}`
///   after each answer. `f` names the document, and `a` holds the origins of the pages around a frame.
///   The SDK answers when it has something to say:
///   `{"t":"start","o":…,"s":…}` with the recording's options and where rrweb is loaded from,
///   `{"t":"stop"}`, or `{"t":"end"}` when it will say nothing more to this document. WebKit has no
///   other public way to send a message to one frame of a page.
/// - `events` takes `{"t":"event","e":…}` for each rrweb event of the top frame, and
///   `{"t":"error","m":…,"left":…}` when something fails. Nothing is answered.
///
/// A frame of the same origin as the page around it is recorded by that page's rrweb, so it sends no
/// message: it finds the script of the page around it and follows it. A frame of another listed origin
/// runs its own rrweb, which sends its events to the page around it.
enum WebPageScript {
  /// The names of the two message handlers in the page.
  static let bridge = "rrmobileBridge"
  static let events = "rrmobileEvents"

  /// The script for a web view whose listed origins are these.
  static func source(origins: [WebOrigins.Rule]) -> String {
    template
      .replacingOccurrences(of: "__RRM_BRIDGE__", with: JSONValue.string(bridge).json())
      .replacingOccurrences(of: "__RRM_EVENTS__", with: JSONValue.string(events).json())
      .replacingOccurrences(
        of: "__RRM_ORIGINS__", with: JSONValue.array(origins.map(\.json)).json())
  }

  /// The parts are one function in the page, so their order counts.
  private static let template = [
    beginning, options, privacy, urls, recording, following,
  ].joined(separator: "\n\n")

  /// Whether the document is recorded at all, and what the script keeps.
  private static let beginning = #"""
    (function () {
      'use strict';
      var BRIDGE = __RRM_BRIDGE__;
      var EVENTS = __RRM_EVENTS__;
      var ORIGINS = __RRM_ORIGINS__;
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

      function listed(text) {
        var origin;
        try { origin = new URL(text); } catch (e) { return false; }
        var scheme = origin.protocol.replace(':', '').toLowerCase();
        var host = origin.hostname.toLowerCase().replace(/^\[|\]$/g, '');
        var port = origin.port ? Number(origin.port) : (scheme === 'https' ? 443 : scheme === 'http' ? 80 : -1);
        return ORIGINS.some(function (rule) {
          if (rule.scheme !== scheme || rule.port !== port) return false;
          return rule.subdomains ? host.endsWith('.' + rule.host) : host === rule.host;
        });
      }
      if (!listed(self.origin)) return;

      var handlers = window.webkit && window.webkit.messageHandlers;
      var bridge = handlers && handlers[BRIDGE];
      var events = handlers && handlers[EVENTS];
      // The SDK takes its handlers away when it stops recording a web view.
      if (!bridge || typeof bridge.postMessage !== 'function' || !events || typeof events.postMessage !== 'function') return;
      if (has.call(window, KEY)) return;

      var FRAME = Math.random().toString(36).slice(2) + Date.now().toString(36);
      var isTop = window.top === window;
      // A frame is recorded only when every page around it is of a listed origin (feature spec 004, rule 4):
      // its rrweb hands its events to the page around it. The browser names those origins, not the pages.
      var around = [];
      if (!isTop) {
        var ancestors = window.location.ancestorOrigins;
        if (!ancestors || !ancestors.length) return;
        for (var a = 0; a < ancestors.length; a++) {
          if (!listed(ancestors[a])) return;
          around.push(String(ancestors[a]));
        }
      }
      var parentController = null;
      if (!isTop) {
        try { parentController = window.parent[KEY] || null; } catch (e) { parentController = null; }
      }

      var scriptUrl = '';
      var scriptIntegrity = '';
      var keepDataUrls = false;
      var options = null;
      var lib = null;
      var loading = false;
      var next = null;
      var stopRecording = null;
      var observer = null;
      var children = [];
      // Each time the document asks the SDK anew, the answers to what it asked before are dropped.
      var asking = 0;

      var controller = {
        adopt: function (child) { children.push(child); if (options) child.start(options); },
        release: function (child) { var i = children.indexOf(child); if (i >= 0) children.splice(i, 1); },
        start: function (compiled) { start(compiled); },
        stop: function () { stop(); }
      };
      try { Object.defineProperty(window, KEY, { value: controller, configurable: true }); } catch (e) { return; }

      function post(text) {
        try { events.postMessage(text); } catch (e) {}
      }

      function fail(message, left) {
        post(stringify({ t: 'error', m: message, left: left === true }));
      }
    """#
}
