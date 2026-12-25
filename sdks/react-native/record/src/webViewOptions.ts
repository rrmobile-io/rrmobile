// The options of RRWebView (specs/platforms/react-native.md, "Web views", rule 1), as the native
// module reads them. Kept apart from webview.tsx so that it is tested without react-native-webview.

/** The options of `recordWebView` ([Web views](/api/web-views#options)). */
export type WebViewRecordOptions = {
  /** The origins whose pages and frames are recorded, such as `https://help.example.com`. */
  allowedOrigins: readonly string[];
  /** Where the page loads rrweb's record build. Set together with `scriptIntegrity`. */
  scriptUrl?: string;
  /** The integrity hash of the script at `scriptUrl`, such as `sha384-…`. */
  scriptIntegrity?: string;
  /** Keep `data:` URLs in the page's events. */
  keepDataUrls?: boolean;
};

/**
 * The JSON the native module reads. The same options always give the same text, so that RRWebView
 * records its web view again only when they change (rule 6). The native SDK checks the origins.
 */
export function webViewOptionsJSON(options: WebViewRecordOptions): string {
  const out: Record<string, unknown> = {
    allowedOrigins: Array.isArray(options.allowedOrigins)
      ? options.allowedOrigins.filter((origin) => typeof origin === "string")
      : [],
  };
  if (typeof options.scriptUrl === "string") out.scriptUrl = options.scriptUrl;
  if (typeof options.scriptIntegrity === "string")
    out.scriptIntegrity = options.scriptIntegrity;
  if (options.keepDataUrls === true) out.keepDataUrls = true;
  return JSON.stringify(out);
}
