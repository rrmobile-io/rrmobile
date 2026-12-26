// Counts visits with Google Analytics, and only for a visitor who accepts.
//
// The website and the spec site under /docs both load this file, so a visitor is asked once for
// both, and it is plain JavaScript because it belongs to neither's build:
//
//   <script defer src="/analytics.js" data-measurement-id="G-..."></script>
//
// Until the visitor accepts, nothing is asked of Google and no cookie is set. The answer is kept
// in this browser's localStorage. Any element with the attribute `data-analytics-choice` opens the
// question again. Declining after accepting stops the counting and removes the cookies.
(() => {
  const id = document.currentScript?.dataset.measurementId ?? "";
  if (!/^G-[A-Z0-9]+$/.test(id)) return;

  const KEY = "analytics";
  /** How long Google's cookies last, in seconds: 13 months. The banner says so. */
  const COOKIE_SECONDS = 395 * 24 * 60 * 60;

  let loaded = false;
  let banner = null;

  /** 'accepted', 'declined', or null when the visitor has not answered. */
  function answer() {
    try {
      const kept = localStorage.getItem(KEY);
      return kept === "accepted" || kept === "declined" ? kept : null;
    } catch {
      return null;
    }
  }

  function keep(value) {
    try {
      localStorage.setItem(KEY, value);
    } catch {
      // A browser that keeps nothing asks again on the next page.
    }
  }

  function start() {
    // Google's own switch: its script sends nothing while this is true.
    window[`ga-disable-${id}`] = false;
    if (loaded) return;
    loaded = true;
    window.dataLayer = window.dataLayer || [];
    // Google's script reads the `arguments` object itself, so this cannot be an arrow function.
    window.gtag = function () {
      window.dataLayer.push(arguments);
    };
    // Counting visits is all the visitor accepted: nothing for ads.
    window.gtag("consent", "default", {
      analytics_storage: "granted",
      ad_storage: "denied",
      ad_user_data: "denied",
      ad_personalization: "denied",
    });
    // These come before `js`, and not with `config`: Google's script ignored them there on 2026-12-25,
    // and kept its cookies for two years on the whole domain.
    window.gtag("set", {
      allow_google_signals: false,
      allow_ad_personalization_signals: false,
      // This host only, so the cookies are not sent to the collector or to the web demos.
      cookie_domain: "none",
      cookie_expires: COOKIE_SECONDS,
      cookie_flags:
        location.protocol === "https:" ? "SameSite=Lax;Secure" : "SameSite=Lax",
    });
    window.gtag("js", new Date());
    window.gtag("config", id);
    const script = document.createElement("script");
    script.async = true;
    script.src = `https://www.googletagmanager.com/gtag/js?id=${id}`;
    document.head.append(script);
  }

  function stop() {
    window[`ga-disable-${id}`] = true;
    // This host, and each domain above it: Google's script chooses the domain when it ignores ours.
    const labels = location.hostname.split(".");
    const domains = [
      "",
      ...labels.map((_, index) => `; Domain=${labels.slice(index).join(".")}`),
    ];
    for (const cookie of document.cookie.split("; ")) {
      const name = cookie.split("=")[0];
      if (name !== "_ga" && !name.startsWith("_ga_")) continue;
      for (const domain of domains)
        document.cookie = `${name}=; Max-Age=0; Path=/${domain}`;
    }
  }

  function choose(value) {
    keep(value);
    close();
    if (value === "accepted") start();
    else stop();
  }

  function close() {
    banner?.remove();
    banner = null;
  }

  /** An element with its text set as text, never as HTML. */
  function element(tag, className, text) {
    const made = document.createElement(tag);
    made.className = className;
    if (text) made.textContent = text;
    return made;
  }

  function button(text, value) {
    const made = element("button", "rr-consent-button", text);
    made.type = "button";
    made.addEventListener("click", () => choose(value));
    return made;
  }

  function ask() {
    if (banner) return;
    if (!document.getElementById("rr-consent-style")) {
      const style = document.createElement("style");
      style.id = "rr-consent-style";
      style.textContent = STYLE;
      document.head.append(style);
    }
    banner = element("section", "rr-consent");
    banner.setAttribute("aria-labelledby", "rr-consent-title");
    banner.tabIndex = -1;
    const title = element("h2", "rr-consent-title", "May we count your visit?");
    title.id = "rr-consent-title";
    const text = element(
      "p",
      "rr-consent-text",
      "Google Analytics shows us which pages people read. It loads only if you accept: it then sets cookies for up to 13 months and tells Google which pages you open and in what browser. You can change your answer at the bottom of the page. ",
    );
    const more = element("a", "rr-consent-link", "How Google uses this data");
    more.href = "https://policies.google.com/technologies/partner-sites";
    more.target = "_blank";
    more.rel = "noopener noreferrer";
    text.append(more);
    // Two buttons that look the same: neither answer is pushed.
    const buttons = element("div", "rr-consent-buttons");
    buttons.append(button("Accept", "accepted"), button("Decline", "declined"));
    banner.append(title, text, buttons);
    document.body.append(banner);
  }

  // Both sites set the class `dark` on <html> for their dark scheme.
  const STYLE = `
.rr-consent {
  position: fixed; z-index: 100; right: 16px; bottom: 16px; left: 16px;
  box-sizing: border-box; max-width: 380px; max-height: calc(100vh - 32px); overflow: auto;
  margin-left: auto; padding: 16px 18px 18px; border: 1px solid #e2e8f0; border-radius: 20px;
  background: #fff; color: #475569; box-shadow: 0 20px 45px -15px rgb(15 23 42 / 0.35);
  font-size: 13px; line-height: 1.5; outline: none;
}
.rr-consent-title { margin: 0; color: #0f172a; font-size: 15px; font-weight: 600; line-height: 1.4; }
.rr-consent-text { margin: 6px 0 0; }
.rr-consent-link { color: #067e6f; text-decoration: underline; text-underline-offset: 2px; }
.rr-consent-buttons { display: flex; gap: 10px; margin-top: 12px; }
.rr-consent-button {
  flex: 1; padding: 9px 16px; border: 1px solid #cbd5e1; border-radius: 999px; background: #fff;
  color: #1e293b; font: inherit; font-weight: 600; line-height: 20px; cursor: pointer;
}
.rr-consent-button:hover { border-color: #94a3b8; background: #f8fafc; }
.rr-consent-button:focus-visible, .rr-consent-link:focus-visible { outline: 2px solid #06c4a5; outline-offset: 2px; }
html.dark .rr-consent { border-color: #334155; background: #0f172a; color: #cbd5e1; }
html.dark .rr-consent-title { color: #fff; }
html.dark .rr-consent-link { color: #52f5d2; }
html.dark .rr-consent-button { border-color: #475569; background: #1e293b; color: #f1f5f9; }
html.dark .rr-consent-button:hover { border-color: #64748b; background: #334155; }
@media print { .rr-consent { display: none; } }
`;

  document.addEventListener("click", (event) => {
    if (
      !(event.target instanceof Element) ||
      !event.target.closest("[data-analytics-choice]")
    )
      return;
    ask();
    banner.focus({ preventScroll: true });
  });

  // The answer given in another tab holds in this one too.
  window.addEventListener("storage", (event) => {
    if (event.key !== KEY && event.key !== null) return;
    const given = answer();
    if (given) close();
    if (given === "accepted") start();
    else stop();
  });

  const given = answer();
  if (given === "accepted") start();
  else if (given === null) ask();
})();
