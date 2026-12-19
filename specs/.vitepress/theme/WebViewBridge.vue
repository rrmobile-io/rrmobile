<!--
  The diagram on the feature page "Web pages in web views": the app holds the
  rrmobile SDK, the web page holds rrweb's recorder, and a bridge joins them.
  Plain SVG with the theme's colors, so it follows light and dark mode.
-->
<template>
  <figure class="bridge-diagram">
    <div class="scroll">
      <svg
        viewBox="0 0 680 352"
        role="img"
        aria-labelledby="bridge-title bridge-desc"
        xmlns="http://www.w3.org/2000/svg"
      >
        <title id="bridge-title">How a web page is recorded</title>
        <desc id="bridge-desc">
          The app holds the rrmobile SDK and a web view. The web page in the web view, of an allowed origin, holds rrweb's
          recorder and the rrmobile page script. A bridge joins the SDK and the page: the SDK sends start and stop, and the
          page sends its rrweb events. The SDK puts them in the recording, and the replay shows the page inside the web
          view's box.
        </desc>
        <defs>
          <marker id="bridge-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
            <path d="M 0 0 L 10 5 L 0 10 z" class="head" />
          </marker>
        </defs>

        <!-- The app -->
        <rect x="8" y="8" width="664" height="256" rx="14" class="app" />
        <text x="28" y="36" class="title">Your app</text>

        <!-- The rrmobile SDK -->
        <rect x="28" y="56" width="210" height="188" rx="10" class="sdk" />
        <text x="48" y="86" class="title">rrmobile SDK</text>
        <text x="48" y="116" class="line">records the app's screens</text>
        <text x="48" y="140" class="line">injects the page script</text>
        <text x="48" y="164" class="line">says when to start</text>
        <text x="48" y="184" class="line">and stop</text>
        <text x="48" y="208" class="line">adds the page's events</text>
        <text x="48" y="228" class="line">to the recording</text>

        <!-- The bridge -->
        <text x="313" y="98" class="title bridge" text-anchor="middle">Bridge</text>
        <line x1="242" y1="140" x2="384" y2="140" class="arrow" marker-end="url(#bridge-arrow)" />
        <text x="313" y="130" class="small" text-anchor="middle">start · stop</text>
        <line x1="384" y1="192" x2="242" y2="192" class="arrow" marker-end="url(#bridge-arrow)" />
        <text x="313" y="182" class="small" text-anchor="middle">rrweb events</text>
        <text x="313" y="222" class="small muted" text-anchor="middle">allowed origins only</text>

        <!-- The web view and its page -->
        <rect x="372" y="56" width="280" height="188" rx="10" class="webview" />
        <text x="392" y="86" class="title">Web view</text>
        <rect x="388" y="100" width="248" height="130" rx="8" class="page" />
        <text x="404" y="124" class="title page-title">Web page</text>
        <text x="482" y="124" class="small muted">https://shop.example.com</text>
        <rect x="404" y="138" width="216" height="34" rx="17" class="rrweb" />
        <text x="512" y="160" class="pill" text-anchor="middle">rrweb recorder</text>
        <rect x="404" y="182" width="216" height="34" rx="17" class="script" />
        <text x="512" y="204" class="pill" text-anchor="middle">rrmobile page script</text>

        <!-- The recording and the replay -->
        <line x1="133" y1="246" x2="133" y2="290" class="arrow" marker-end="url(#bridge-arrow)" />
        <rect x="28" y="294" width="210" height="50" rx="10" class="out" />
        <text x="48" y="315" class="title">Recording</text>
        <text x="48" y="334" class="small muted">app screens and page events</text>
        <line x1="242" y1="319" x2="368" y2="319" class="arrow" marker-end="url(#bridge-arrow)" />
        <text x="305" y="309" class="small" text-anchor="middle">converter</text>
        <rect x="372" y="294" width="280" height="50" rx="10" class="out" />
        <text x="392" y="315" class="title">Replay</text>
        <text x="392" y="334" class="small muted">the page inside the web view's box</text>
      </svg>
    </div>
  </figure>
</template>

<style scoped>
.bridge-diagram {
  margin: 24px 0;
}
.scroll {
  overflow-x: auto;
}
svg {
  display: block;
  width: 100%;
  min-width: 560px;
  height: auto;
  font-family: var(--vp-font-family-base);
}
.app {
  fill: var(--vp-c-bg-soft);
  stroke: var(--vp-c-divider);
}
.sdk {
  fill: var(--vp-c-brand-soft);
  stroke: var(--vp-c-brand-1);
}
.webview {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
}
.page {
  fill: var(--vp-c-bg-soft);
  stroke: var(--vp-c-divider);
}
.rrweb {
  fill: var(--vp-c-green-soft);
  stroke: var(--vp-c-green-1);
}
.script {
  fill: var(--vp-c-brand-soft);
  stroke: var(--vp-c-brand-1);
}
.out {
  fill: var(--vp-c-bg);
  stroke: var(--vp-c-divider);
}
.arrow {
  stroke: var(--vp-c-text-2);
  stroke-width: 1.5;
}
.head {
  fill: var(--vp-c-text-2);
}
.title {
  fill: var(--vp-c-text-1);
  font-size: 15px;
  font-weight: 600;
}
.page-title {
  font-size: 14px;
}
.bridge {
  fill: var(--vp-c-brand-1);
}
.line {
  fill: var(--vp-c-text-1);
  font-size: 13px;
}
.small {
  fill: var(--vp-c-text-1);
  font-size: 12px;
}
.muted {
  fill: var(--vp-c-text-2);
}
.pill {
  fill: var(--vp-c-text-1);
  font-size: 13px;
  font-weight: 500;
}
</style>
