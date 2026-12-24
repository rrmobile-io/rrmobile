// VitePress's default theme, with the components the spec pages use.
import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'
import { h } from 'vue'
import AnalyticsChoice from './AnalyticsChoice.vue'
import PackageDependencies from './PackageDependencies.vue'
import ReplayDemo from './ReplayDemo.vue'
import WebViewBridge from './WebViewBridge.vue'

/** Whether this build counts visits, from config.mts. */
declare const __COUNTS_VISITS__: boolean

export default {
  extends: DefaultTheme,
  Layout: () => h(DefaultTheme.Layout, null, { 'doc-after': () => (__COUNTS_VISITS__ ? h(AnalyticsChoice) : null) }),
  enhanceApp({ app }) {
    // The demo on the guide's Replay page.
    app.component('ReplayDemo', ReplayDemo)
    // The diagram on the feature page Web pages in web views.
    app.component('WebViewBridge', WebViewBridge)
    // The diagram on the architecture page Packages.
    app.component('PackageDependencies', PackageDependencies)
  },
} satisfies Theme
