<!--
  The diagram on the page "Packages": one box for each package this repo builds for release,
  colored by platform, a legend of the colors, and an arrow from a package to each package it
  depends on. Pointing at a box, or moving the keyboard's focus to it, shows only its own arrows;
  pointing at a platform in the legend shows its packages and everything they need. A click keeps
  them shown. Plain SVG, drawn the same on the server and in the browser. The table on the page
  says the same in text.
-->
<script setup lang="ts">
import { computed, ref } from 'vue'

interface Pack {
  /** The platform's color. */
  tone: 'teal' | 'blue' | 'amber' | 'purple' | 'green' | 'gray'
  name: string
  /** The platform, or where the converter runs, and where the package is published. */
  of: string
  x: number
  y: number
}

const W = 180
const H = 48

// Where each box is. The arrows are worked out from these, so moving a box here is the whole change.
const packs: Record<string, Pack> = {
  flU: { tone: 'blue', name: 'rrmobile_upload', of: 'Flutter, pub.dev', x: 680, y: 120 },
  flR: { tone: 'blue', name: 'rrmobile_record', of: 'Flutter, pub.dev', x: 350, y: 120 },
  rnU: { tone: 'teal', name: 'react-native-upload', of: 'React Native, npm', x: 680, y: 460 },
  rnR: { tone: 'teal', name: 'react-native-record', of: 'React Native, npm', x: 350, y: 460 },
  cv: { tone: 'amber', name: '@rrmobile/convert', of: 'Node.js, browser, npm', x: 0, y: 180 },
  kN: { tone: 'purple', name: 'record-navigation', of: 'Kotlin Multiplatform', x: 680, y: 190 },
  kC: { tone: 'purple', name: 'record-compose', of: 'Kotlin Multiplatform', x: 680, y: 260 },
  kL: { tone: 'purple', name: 'record-coil', of: 'Kotlin Multiplatform', x: 940, y: 260 },
  kU: { tone: 'purple', name: 'upload', of: 'Kotlin Multiplatform', x: 680, y: 330 },
  kR: { tone: 'purple', name: 'record', of: 'Kotlin Multiplatform', x: 350, y: 250 },
  aC: { tone: 'green', name: 'record-compose', of: 'Android, Maven', x: 350, y: 320 },
  aU: { tone: 'green', name: 'upload', of: 'Android, Maven', x: 350, y: 390 },
  aR: { tone: 'green', name: 'record', of: 'Android, Maven', x: 0, y: 320 },
  iU: { tone: 'gray', name: 'RRMobileUpload', of: 'iOS, Swift package', x: 350, y: 530 },
  iR: { tone: 'gray', name: 'RRMobileRecord', of: 'iOS, Swift package', x: 0, y: 460 },
}

// [the package, what it depends on]. The last one is not a declared dependency: the Flutter
// recorder loads the converter in the page, on the web.
const needs: [string, string][] = [
  ['rnU', 'rnR'], ['flU', 'flR'], ['kU', 'kR'], ['kN', 'kR'], ['kC', 'kR'], ['kL', 'kC'],
  ['aC', 'aR'], ['aU', 'aR'], ['iU', 'iR'],
  ['rnU', 'aU'], ['rnU', 'iU'], ['flU', 'aU'], ['flU', 'iU'], ['kU', 'aU'], ['kU', 'iU'],
  ['rnR', 'aR'], ['rnR', 'iR'], ['flR', 'aR'], ['flR', 'iR'], ['kR', 'aR'], ['kR', 'iR'],
  ['kC', 'aC'], ['kR', 'cv'],
]
const loads: [string, string][] = [['flR', 'cv']]

/** The legend, in the order of the platforms in the sidebar. `w` makes room for the name. */
const LEGEND_Y = 60
const LEGEND_H = 32
let nextX = 0
const legend = (
  [
    { tone: 'green', platform: 'Android', w: 96 },
    { tone: 'gray', platform: 'iOS', w: 68 },
    { tone: 'teal', platform: 'React Native', w: 128 },
    { tone: 'blue', platform: 'Flutter', w: 90 },
    { tone: 'purple', platform: 'Kotlin Multiplatform', w: 172 },
    { tone: 'amber', platform: 'Converter (Node.js, browser)', w: 236 },
  ] satisfies { tone: Pack['tone']; platform: string; w: number }[]
).map((entry) => {
  const x = nextX
  nextX += entry.w + 8
  return { ...entry, x }
})

const ids = Object.keys(packs)
const midX = (Math.min(...ids.map((id) => packs[id].x)) + Math.max(...ids.map((id) => packs[id].x)) + W) / 2

/** True when another box lies between two boxes that are one above the other. */
function blocked(a: string, b: string): boolean {
  const A = packs[a]
  const B = packs[b]
  const top = Math.min(A.y, B.y) + H
  const bottom = Math.max(A.y, B.y)
  const left = Math.min(A.x, B.x)
  const right = Math.max(A.x, B.x) + W
  return ids.some((id) => {
    if (id === a || id === b) return false
    const p = packs[id]
    return p.x < right && p.x + W > left && p.y < bottom && p.y + H > top
  })
}

/** The arrow from one box to another, and how far it reaches to the left and the right. */
function route(a: string, b: string): { d: string; left: number; right: number } {
  const A = packs[a]
  const B = packs[b]
  const ay = A.y + H / 2
  const by = B.y + H / 2
  const dx = B.x - A.x
  const dy = by - ay
  if (Math.abs(dx) < W * 0.75) {
    // One above the other: straight when nothing is between them, around the side when something is.
    if (!blocked(a, b)) {
      const x = Math.round((Math.max(A.x, B.x) + Math.min(A.x, B.x) + W) / 2)
      const down = dy > 0
      return { d: `M${x} ${down ? A.y + H : A.y} L${x} ${down ? B.y - 9 : B.y + H + 9}`, left: x, right: x }
    }
    const side = (A.x + B.x + W) / 2 < midX ? -1 : 1
    const from = side < 0 ? A.x : A.x + W
    const to = (side < 0 ? B.x : B.x + W) + side * 9
    const bulge = (26 + Math.abs(dy) * 0.1) * 1.6 * side
    const far = (from + to) / 2 + bulge * 0.75
    return {
      d: `M${from} ${ay} C${from + bulge} ${ay} ${to + bulge} ${by} ${to} ${by}`,
      left: Math.min(from, far),
      right: Math.max(from, far),
    }
  }
  // Side by side: from the edge that faces the other box, in an S.
  const rightward = dx > 0
  const from = rightward ? A.x + W : A.x
  const to = rightward ? B.x - 9 : B.x + W + 9
  const mid = (from + to) / 2
  return { d: `M${from} ${ay} C${mid} ${ay} ${mid} ${by} ${to} ${by}`, left: Math.min(from, to), right: Math.max(from, to) }
}

const arrows = [
  ...needs.map(([from, to]) => ({ from, to, loaded: false, ...route(from, to) })),
  ...loads.map(([from, to]) => ({ from, to, loaded: true, ...route(from, to) })),
]

const PAD = 16
const left = Math.min(...ids.map((id) => packs[id].x), ...arrows.map((arrow) => arrow.left)) - PAD
const right = Math.max(...ids.map((id) => packs[id].x + W), ...arrows.map((arrow) => arrow.right)) + PAD
const top = LEGEND_Y - PAD
const bottom = Math.max(...ids.map((id) => packs[id].y + H)) + PAD
const viewBox = `${left} ${top} ${right - left} ${bottom - top}`
// Never drawn so small that the names are hard to read: the figure scrolls sideways instead.
const minWidth = `${Math.round((right - left) * 0.8)}px`

// What is pointed at and what is kept: a box, by its key in `packs`, or a platform, by its color.
const pointed = ref<string | null>(null)
const kept = ref<string | null>(null)
const shown = computed(() => kept.value ?? pointed.value)

/** The arrows that are shown: a box's own, or those of a platform's packages and all they need. */
const litArrows = computed(() => {
  const key = shown.value
  if (!key) return []
  if (key in packs) return arrows.filter((arrow) => arrow.from === key || arrow.to === key)
  const tree = new Set(ids.filter((id) => packs[id].tone === key))
  // A set also walks through what is added on the way, so this reaches what a need needs.
  for (const id of tree) for (const arrow of arrows) if (arrow.from === id) tree.add(arrow.to)
  return arrows.filter((arrow) => tree.has(arrow.from))
})

/** The boxes that are shown: those at the ends of the arrows, and the one or the platform picked. */
const lit = computed(() => {
  const picked = ids.filter((id) => id === shown.value || packs[id].tone === shown.value)
  return new Set([...picked, ...litArrows.value.flatMap((arrow) => [arrow.from, arrow.to])])
})

/** The platforms of those boxes, for the legend. */
const litTones = computed(() => new Set<string>([...lit.value].map((id) => packs[id].tone)))

function keep(key: string) {
  kept.value = kept.value === key ? null : key
}
</script>

<template>
  <figure class="packages">
    <div class="scroll">
      <svg
        :viewBox="viewBox"
        :style="{ minWidth }"
        :class="{ showing: shown }"
        role="group"
        aria-labelledby="packages-title packages-desc"
        xmlns="http://www.w3.org/2000/svg"
        @click="kept = null"
        @keydown.esc="kept = null"
      >
        <title id="packages-title">How the packages depend on each other</title>
        <desc id="packages-desc">
          Fifteen packages, one box each, colored by platform as the legend at the top says, with an arrow from a
          package to each package it depends on. The table below the diagram lists the same.
        </desc>
        <defs>
          <marker id="packages-arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
            <path d="M2 1L8 5L2 9" class="head" />
          </marker>
        </defs>

        <g
          v-for="entry in legend"
          :key="entry.tone"
          class="entry"
          :class="[entry.tone, { on: litTones.has(entry.tone), kept: kept === entry.tone }]"
          :transform="`translate(${entry.x} ${LEGEND_Y})`"
          role="button"
          tabindex="0"
          :aria-pressed="kept === entry.tone"
          :aria-label="`${entry.platform}: its packages and what they need`"
          @mouseenter="pointed = entry.tone"
          @mouseleave="pointed = null"
          @focus="pointed = entry.tone"
          @blur="pointed = null"
          @click.stop="keep(entry.tone)"
          @keydown.enter.space.prevent="keep(entry.tone)"
        >
          <rect class="area" :width="entry.w" :height="LEGEND_H" rx="8" />
          <rect class="swatch" x="8" y="8" width="16" height="16" rx="4" />
          <text x="32" :y="LEGEND_H / 2">{{ entry.platform }}</text>
        </g>

        <path
          v-for="arrow in arrows"
          :key="arrow.from + arrow.to"
          :d="arrow.d"
          class="arrow"
          :class="{ loaded: arrow.loaded, on: litArrows.includes(arrow) }"
          marker-end="url(#packages-arrow)"
        />

        <g
          v-for="id in ids"
          :key="id"
          class="pack"
          :class="[packs[id].tone, { on: lit.has(id), kept: kept === id }]"
          :transform="`translate(${packs[id].x} ${packs[id].y})`"
          role="button"
          tabindex="0"
          :aria-pressed="kept === id"
          :aria-label="`${packs[id].name}, ${packs[id].of}`"
          @mouseenter="pointed = id"
          @mouseleave="pointed = null"
          @focus="pointed = id"
          @blur="pointed = null"
          @click.stop="keep(id)"
          @keydown.enter.space.prevent="keep(id)"
        >
          <rect :width="W" :height="H" rx="8" />
          <text :x="W / 2" y="15" class="name">{{ packs[id].name }}</text>
          <text :x="W / 2" y="33" class="of">{{ packs[id].of }}</text>
        </g>
      </svg>
    </div>
  </figure>
</template>

<style scoped>
.packages {
  margin: 24px 0;
}
.scroll {
  overflow-x: auto;
}
svg {
  display: block;
  width: 100%;
  height: auto;
  font-family: var(--vp-font-family-base);
}

/* One color for each platform: a pale fill, a strong edge, and text of the same color. */
.teal {
  --fill: #e1f5ee;
  --edge: #0f6e56;
  --name: #085041;
}
.blue {
  --fill: #e6f1fb;
  --edge: #185fa5;
  --name: #0c447c;
}
.amber {
  --fill: #faeeda;
  --edge: #854f0b;
  --name: #633806;
}
.purple {
  --fill: #eeedfe;
  --edge: #534ab7;
  --name: #3c3489;
}
.green {
  --fill: #eaf3de;
  --edge: #3b6d11;
  --name: #27500a;
}
.gray {
  --fill: #efefef;
  --edge: #5e5e5e;
  --name: #444444;
}
.dark .teal {
  --fill: #085041;
  --edge: #5dcaa5;
  --name: #9fe1cb;
}
.dark .blue {
  --fill: #0c447c;
  --edge: #85b7eb;
  --name: #b5d4f4;
}
.dark .amber {
  --fill: #633806;
  --edge: #ef9f27;
  --name: #fac775;
}
.dark .purple {
  --fill: #3c3489;
  --edge: #afa9ec;
  --name: #cecbf6;
}
.dark .green {
  --fill: #27500a;
  --edge: #97c459;
  --name: #c0dd97;
}
.dark .gray {
  --fill: #444444;
  --edge: #b3b3b3;
  --name: #d1d1d1;
}

.pack,
.entry {
  cursor: pointer;
  outline: none;
  transition: opacity 0.15s;
}
.pack rect {
  fill: var(--fill);
  stroke: var(--edge);
  stroke-width: 0.75;
}
.entry .area {
  fill: transparent;
}
.entry .swatch {
  fill: var(--fill);
  stroke: var(--edge);
}
.entry text {
  fill: var(--vp-c-text-1);
  font-size: 14px;
  dominant-baseline: central;
}
.entry.kept .area,
.entry:focus-visible .area {
  stroke: var(--edge);
  stroke-width: 2;
}
.pack.kept rect,
.pack:focus-visible rect {
  stroke-width: 2;
}
.pack text {
  text-anchor: middle;
  dominant-baseline: central;
}
.name {
  fill: var(--name);
  font-size: 14px;
  font-weight: 600;
}
.of {
  fill: var(--edge);
  font-size: 12px;
}

.arrow {
  fill: none;
  stroke: var(--vp-c-text-2);
  stroke-width: 1.5;
  stroke-linecap: round;
  transition: opacity 0.15s;
}
.arrow.loaded {
  stroke-dasharray: 5 4;
}
.head {
  fill: none;
  stroke: var(--vp-c-text-2);
  stroke-width: 1.5;
  stroke-linecap: round;
  stroke-linejoin: round;
}

/* While one box is shown, the rest steps back. */
.showing .arrow:not(.on) {
  opacity: 0.1;
}
.showing .pack:not(.on),
.showing .entry:not(.on) {
  opacity: 0.4;
}
</style>
