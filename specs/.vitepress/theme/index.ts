// VitePress's default theme, with the components the spec pages use.
import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'
import ReplayDemo from './ReplayDemo.vue'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    // The demo on the guide's Replay page.
    app.component('ReplayDemo', ReplayDemo)
  },
} satisfies Theme
