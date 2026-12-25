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

  private static let template = #"""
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

      // ------------------------------------------------------------ privacy --

      function identifierOf(el) {
        if (!el || el.nodeType !== 1 || typeof el.getAttribute !== 'function') return null;
        return el.getAttribute('data-testid') || el.getAttribute('id') || null;
      }

      function words(identifier) {
        var out = [], word = '', previous = ' ';
        function end() { if (word) { out.push(word.toLowerCase()); word = ''; } }
        for (var i = 0; i < identifier.length; i++) {
          var c = identifier[i];
          if (LETTER.test(c)) {
            if (DIGIT.test(previous) || (UPPER.test(c) && LOWER.test(previous))) end();
            word += c;
          } else if (DIGIT.test(c)) {
            if (LETTER.test(previous)) end();
            word += c;
          } else {
            end();
          }
          previous = c;
        }
        end();
        return out;
      }

      function matches(matcher, identifier) {
        if (matcher.exact.indexOf(identifier) >= 0) return true;
        for (var i = 0; i < matcher.patterns.length; i++) if (matcher.patterns[i].test(identifier)) return true;
        return false;
      }

      function flagsOf(el) {
        var identifier = identifierOf(el);
        if (identifier === null || !options) return 0;
        var flags = options.known.get(identifier);
        if (flags === undefined) {
          flags = 0;
          if (matches(options.block, identifier)) flags |= BLOCK;
          if (matches(options.ignore, identifier)) flags |= IGNORE;
          if (matches(options.mask, identifier)) flags |= MASK;
          if (options.keywords.length && words(identifier).some(function (w) { return options.keywords.indexOf(w) >= 0; })) flags |= KEYWORD;
          options.known.set(identifier, flags);
        }
        return flags;
      }

      // 1 when the element or the nearest element around it that says something about masking masks, -1 when it unmasks, 0 when none says.
      function scopeOf(el) {
        for (var node = el; node && node.nodeType === 1; node = node.parentElement) {
          var list = node.classList;
          if (list && list.contains('rr-mask')) return 1;
          if (list && list.contains('rrm-unmask')) return -1;
          if (flagsOf(node) & MASK) return 1;
        }
        return 0;
      }

      function hide(text) { return String(text).replace(/\S/g, '*'); }
      function stars(text) { return '*'.repeat(String(text).length); }

      function maskText(text, el) {
        var o = options;
        if (!o || o.everything) return hide(text);
        if (el) {
          var scope = scopeOf(el);
          if (scope === 1) return hide(text);
          if (scope === -1) return text;
          if (flagsOf(el) & KEYWORD) return hide(text);
        }
        for (var i = 0; i < o.patterns.length; i++) if (o.patterns[i].test(text)) return hide(text);
        return text;
      }

      function isPassword(el) {
        if (el.hasAttribute && el.hasAttribute('data-rr-is-password')) return true;
        return String(el.tagName).toLowerCase() === 'input' && String(el.type).toLowerCase() === 'password';
      }

      function kindOf(el) {
        var tag = String(el.tagName).toLowerCase();
        if (tag === 'textarea' || tag === 'select') return tag;
        return String(el.type || 'text').toLowerCase();
      }

      function maskInput(text, el) {
        var o = options;
        if (!o || o.everything || !el) return stars(text);
        var list = el.classList;
        if (isPassword(el)) return list && list.contains('rrm-unmask') && !list.contains('rr-mask') ? text : stars(text);
        var scope = scopeOf(el);
        if (scope === 1) return stars(text);
        if (scope === -1) return text;
        return o.maskAllInputs || o.maskedKinds.indexOf(kindOf(el)) >= 0 ? stars(text) : text;
      }

      // rrweb takes a CSS selector. An identifier matches it by attribute; one that a regular
      // expression matches gets a mark, while the page is recorded.
      function selector(matcher, mark) {
        var parts = [];
        matcher.exact.forEach(function (identifier) {
          var value = '"' + CSS.escape(identifier) + '"';
          parts.push('[data-testid=' + value + ']', '[id=' + value + ']:not([data-testid])', '[id=' + value + '][data-testid=""]');
        });
        if (matcher.patterns.length) parts.push('[' + mark + ']');
        return parts.length ? parts.join(',') : null;
      }

      function anyPattern(patterns, identifier) {
        for (var i = 0; i < patterns.length; i++) if (patterns[i].test(identifier)) return true;
        return false;
      }

      function toggle(el, name, on) {
        if (on) { if (!el.hasAttribute(name)) el.setAttribute(name, ''); } else if (el.hasAttribute(name)) el.removeAttribute(name);
      }

      function mark(el) {
        var identifier = identifierOf(el);
        toggle(el, BLOCK_MARK, identifier !== null && anyPattern(options.block.patterns, identifier));
        toggle(el, IGNORE_MARK, identifier !== null && anyPattern(options.ignore.patterns, identifier));
      }

      function markAll(root) {
        if (root.nodeType === 1) mark(root);
        if (typeof root.querySelectorAll !== 'function') return;
        var list = root.querySelectorAll('[id],[data-testid]');
        for (var i = 0; i < list.length; i++) mark(list[i]);
      }

      // Created before rrweb's observer, so a new element has its mark before rrweb reads it.
      function watch() {
        if (!options.block.patterns.length && !options.ignore.patterns.length) return;
        markAll(document);
        observer = new MutationObserver(function (records) {
          records.forEach(function (record) {
            if (record.type === 'attributes') { if (record.target.nodeType === 1) mark(record.target); return; }
            record.addedNodes.forEach(function (node) { if (node.nodeType === 1) markAll(node); });
          });
        });
        observer.observe(document, { childList: true, subtree: true, attributes: true, attributeFilter: ['id', 'data-testid'] });
      }

      function unwatch() {
        if (!observer) return;
        observer.disconnect();
        observer = null;
        var list = document.querySelectorAll('[' + BLOCK_MARK + '],[' + IGNORE_MARK + ']');
        for (var i = 0; i < list.length; i++) { list[i].removeAttribute(BLOCK_MARK); list[i].removeAttribute(IGNORE_MARK); }
      }

      // ---------------------------------------------------------- URLs --------

      function cleanUrl(value) {
        if (/^\s*blob:/i.test(value) || (!keepDataUrls && /^\s*data:/i.test(value))) return '';
        return value;
      }

      function cleanSrcset(value) {
        if (/(^|,)\s*blob:/i.test(value) || (!keepDataUrls && /(^|,)\s*data:/i.test(value))) return '';
        return value;
      }

      function cleanCss(value) {
        return value.replace(CSS_URL, function (all, a, b, c) {
          var scheme = String(a || b || c).toLowerCase();
          return scheme === 'blob' || !keepDataUrls ? 'url()' : all;
        });
      }

      // Used while the event is written as JSON, so rrweb's own objects stay as they are.
      function clean(key, value) {
        if (typeof value === 'string') return /url\(/i.test(value) ? cleanCss(value) : value;
        if (key === 'attributes' && value && typeof value === 'object' && !Array.isArray(value)) {
          var copy = {};
          for (var name in value) {
            if (!has.call(value, name)) continue;
            var item = value[name];
            if (typeof item === 'string') item = name === 'srcset' ? cleanSrcset(item) : cleanUrl(item);
            copy[name] = item;
          }
          return copy;
        }
        return value;
      }

      function send(event) {
        var json;
        try { json = stringify(event, clean); } catch (e) { return; }
        post('{"t":"event","e":' + json + '}');
      }

      // ---------------------------------------------------------- recording --

      function insert(script) {
        var parent = document.head || document.documentElement;
        if (parent) { parent.appendChild(script); return; }
        var waiting = new MutationObserver(function () {
          var root = document.head || document.documentElement;
          if (root) { waiting.disconnect(); root.appendChild(script); }
        });
        waiting.observe(document, { childList: true, subtree: true });
      }

      function load(done) {
        if (lib) { done(); return; }
        next = done;
        if (loading) return;
        loading = true;
        var from = scriptUrl;
        var had = has.call(window, 'rrwebRecord');
        var own = window.rrwebRecord;
        var script = document.createElement('script');
        script.async = true;
        script.crossOrigin = 'anonymous';
        script.referrerPolicy = 'no-referrer';
        script.integrity = scriptIntegrity;
        script.src = from;
        function finish(loaded) {
          var found = loaded ? window.rrwebRecord : undefined;
          if (loaded && found !== own) {
            if (had) window.rrwebRecord = own;
            else { try { delete window.rrwebRecord; } catch (e) { window.rrwebRecord = undefined; } }
          }
          if (script.parentNode) script.parentNode.removeChild(script);
          loading = false;
          var then = next;
          next = null;
          if (loaded && found !== own && found && typeof found.record === 'function') {
            lib = found;
            if (then) then();
          } else if (loaded) {
            fail('rrweb loaded from ' + from + ' but did not set rrwebRecord. The page may use an AMD loader such as RequireJS.', true);
          } else {
            fail('rrweb did not load from ' + from + '. The content security policy of the page, the network or the integrity hash stopped it.', true);
          }
        }
        script.addEventListener('load', function () { finish(true); });
        script.addEventListener('error', function () { finish(false); });
        insert(script);
      }

      function begin(compiled) {
        var raw = compiled.raw;
        var sampling = raw.sampling || {};
        var recordOptions = {
          emit: isTop ? send : function () {},
          maskAllInputs: false,
          maskInputOptions: EVERY_INPUT,
          maskInputFn: maskInput,
          maskTextFn: maskText,
          maskTextSelector: '*',
          blockSelector: selector(compiled.block, BLOCK_MARK),
          ignoreSelector: selector(compiled.ignore, IGNORE_MARK),
          sampling: { mousemove: false, mouseInteraction: false, scroll: sampling.scroll, input: sampling.input },
          recordCrossOriginIframes: true,
          recordCanvas: false,
          inlineImages: false,
          collectFonts: false
        };
        if (raw.checkoutEveryNth) recordOptions.checkoutEveryNth = raw.checkoutEveryNth;
        if (raw.checkoutEveryNms) recordOptions.checkoutEveryNms = raw.checkoutEveryNms;
        try {
          stopRecording = lib.record(recordOptions) || null;
        } catch (e) {
          stopRecording = null;
          fail('rrweb could not start in the page: ' + e, true);
          return;
        }
        if (!stopRecording) fail('rrweb did not start in the page.', true);
      }

      function start(compiled) {
        stop();
        options = compiled;
        watch();
        children.slice().forEach(function (child) { try { child.start(compiled); } catch (e) {} });
        // A frame of the same origin is recorded by the rrweb of the page around it.
        if (parentController) return;
        load(function () { if (options === compiled) begin(compiled); });
      }

      function stop() {
        next = null;
        if (stopRecording) { try { stopRecording(); } catch (e) {} stopRecording = null; }
        children.slice().forEach(function (child) { try { child.stop(); } catch (e) {} });
        unwatch();
        options = null;
      }

      if (parentController) {
        parentController.adopt(controller);
        window.addEventListener('pagehide', function () { parentController.release(controller); });
        return;
      }

      function follow(command) {
        if (command.t === 'start') {
          var source = command.s || {};
          scriptUrl = String(source.url || '');
          scriptIntegrity = String(source.integrity || '');
          keepDataUrls = source.keepDataUrls === true;
          var compiled;
          try { compiled = compile(command.o || {}); } catch (e) { fail('The options could not be used in the page: ' + e, true); return; }
          start(compiled);
        } else if (command.t === 'stop') {
          stop();
        }
      }

      function ask(message, mine) {
        var answer;
        // The SDK took its handlers away: it stopped recording this web view.
        try { answer = bridge.postMessage(stringify(message)); } catch (e) { asking++; stop(); return; }
        if (!answer || typeof answer.then !== 'function') { asking++; stop(); return; }
        answer.then(function (text) {
          if (mine !== asking) return;
          var command = null;
          try { command = parse(text); } catch (e) { command = null; }
          if (!command || command.t === 'end') { asking++; stop(); return; }
          follow(command);
          ask({ t: 'next', f: FRAME }, mine);
        }, function () {
          if (mine !== asking) return;
          asking++;
          stop();
        });
      }

      function hello() {
        asking++;
        ask({ t: 'hello', f: FRAME, a: around }, asking);
      }

      // A page that comes back from the browser's cache of pages runs no script at its start.
      window.addEventListener('pageshow', function (event) {
        if (!event.persisted) return;
        stop();
        hello();
      });
      hello();
    })();
    """#
}
