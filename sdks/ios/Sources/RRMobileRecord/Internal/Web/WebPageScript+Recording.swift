/// The parts of the script that run rrweb and follow what the SDK says.
extension WebPageScript {
  /// Loads rrweb, starts it and stops it.
  static let recording = #"""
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
    """#

  /// Asks the SDK what to do.
  static let following = #"""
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
