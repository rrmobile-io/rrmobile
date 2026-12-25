package io.rrmobile.android.internal.web

/** The last part of [WebPageScript]: loading rrweb, starting and stopping it. */
internal object WebPageRecording {
    const val JS = """  // ---------------------------------------------------------- recording --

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
    var had = has.call(window, 'rrwebRecord');
    var own = window.rrwebRecord;
    var script = document.createElement('script');
    script.async = true;
    script.crossOrigin = 'anonymous';
    script.referrerPolicy = 'no-referrer';
    script.integrity = SCRIPT_INTEGRITY;
    script.src = SCRIPT_URL;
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
        fail('rrweb loaded from ' + SCRIPT_URL + ' but did not set rrwebRecord. The page may use an AMD loader such as RequireJS.', true);
      } else {
        fail('rrweb did not load from ' + SCRIPT_URL + '. The content security policy of the page, the network or the integrity hash stopped it.', true);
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

  bridge.addEventListener('message', function (event) {
    var message;
    try { message = parse(event.data); } catch (e) { return; }
    if (!message) return;
    if (message.t === 'start') {
      var compiled;
      try { compiled = compile(message.o || {}); } catch (e) { fail('The options could not be used in the page: ' + e, true); return; }
      start(compiled);
    } else if (message.t === 'stop') {
      stop();
    }
  });
  post({ t: 'hello', a: around });
})();
"""
}
