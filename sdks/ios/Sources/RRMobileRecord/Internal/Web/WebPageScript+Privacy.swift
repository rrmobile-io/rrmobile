/// The parts of the script that apply the recording's privacy rules in the page.
extension WebPageScript {
  /// Makes the recording's options ready for use.
  static let options = #"""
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
    """#

  /// What is masked, blocked and ignored.
  static let privacy = #"""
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
    """#

  /// Takes `data:` and `blob:` URLs out of the events.
  static let urls = #"""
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
    """#
}
