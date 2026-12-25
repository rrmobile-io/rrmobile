package io.rrmobile.android.internal.web

/** The third part of [WebPageScript]: the addresses that are taken out, and the sending of an event. */
internal object WebPageUrls {
    const val JS = """  // ---------------------------------------------------------- URLs --------

  function cleanUrl(value) {
    if (/^\s*blob:/i.test(value) || (!KEEP_DATA_URLS && /^\s*data:/i.test(value))) return '';
    return value;
  }

  function cleanSrcset(value) {
    if (/(^|,)\s*blob:/i.test(value) || (!KEEP_DATA_URLS && /(^|,)\s*data:/i.test(value))) return '';
    return value;
  }

  function cleanCss(value) {
    return value.replace(CSS_URL, function (all, a, b, c) {
      var scheme = String(a || b || c).toLowerCase();
      return scheme === 'blob' || !KEEP_DATA_URLS ? 'url()' : all;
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
    try { bridge.postMessage('{"t":"event","e":' + json + '}'); } catch (e) {}
  }

"""
}
