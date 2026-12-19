<script setup lang="ts">
// The demo on the guide's Replay page. One recording of the Android example app is shown three ways:
// the wireframe events the SDK sent, the rrweb events the converter makes of each of them, and the
// replay rrweb's own player draws from those. The converter runs here, in the reader's browser, on
// the recording in specs/public/demo/. Nothing is sent anywhere.
import { computed, onBeforeUnmount, onMounted, ref, shallowRef, watch } from 'vue'
import { withBase } from 'vitepress'
import 'rrweb-player/dist/style.css'
import { replayFontRules } from './replayFonts'

interface RecordedEvent {
  type: number
  timestamp: number
  data?: any
}

interface Player {
  goto: (offset: number, play?: boolean) => void
  addEventListener: (event: string, handler: (params: { payload: any }) => unknown) => void
  $destroy: () => void
}

const RECORDING = '/demo/android-shop-wireframe.json'
/** The most characters of an event shown before "Show all": a full snapshot runs to hundreds of KB. */
const SHOWN = 30_000
/** The replay's size. rrweb's player scales the phone's screen to fit it, and puts its controls under it. */
const WIDTH = 300
const HEIGHT = 560

// The names the wireframe format gives its events (specs/format/events.md).
const WIREFRAME_SOURCES: Record<number, string> = {
  0: 'UI change',
  2: 'Touch',
  3: 'Scroll',
  4: 'Viewport resize',
  5: 'Input',
  6: 'Touch move',
}
const TOUCHES: Record<number, string> = { 5: 'focus', 6: 'blur', 7: 'start', 9: 'end', 10: 'cancel' }

// rrweb's names for its own events.
const RRWEB_TYPES: Record<number, string> = {
  0: 'DomContentLoaded',
  1: 'Load',
  2: 'FullSnapshot',
  3: 'IncrementalSnapshot',
  4: 'Meta',
  5: 'Custom',
  6: 'Plugin',
}
const RRWEB_SOURCES: Record<number, string> = {
  0: 'Mutation',
  1: 'MouseMove',
  2: 'MouseInteraction',
  3: 'Scroll',
  4: 'ViewportResize',
  5: 'Input',
  6: 'TouchMove',
}

const state = ref<'loading' | 'ready' | 'failed'>('loading')
const wireframe = shallowRef<RecordedEvent[]>([])
/** For each wireframe event, the rrweb events the converter made of it. */
const converted = shallowRef<RecordedEvent[][]>([])
const selected = ref(0)
const whole = ref({ wireframe: false, rrweb: false })
const host = ref<HTMLDivElement | null>(null)
const list = ref<HTMLOListElement | null>(null)
let player: Player | undefined
let start = 0

function wireframeLabel(event: RecordedEvent): string {
  switch (event.type) {
    case 4:
      return 'Meta'
    case 2:
      return 'Full snapshot'
    case 3: {
      const source = event.data?.source
      if (source === 2) return `Touch ${TOUCHES[event.data?.type] ?? event.data?.type}`
      return WIREFRAME_SOURCES[source] ?? `Source ${source}`
    }
    case 5:
      return `Custom: ${event.data?.tag}`
    case 6:
      return `Plugin: ${event.data?.plugin}`
    case 8:
      return 'Annotation'
    default:
      return `Type ${event.type}`
  }
}

function detail(event: RecordedEvent): string {
  const data = event.data ?? {}
  if (event.type === 3 && data.source === 0) {
    const parts = [
      data.adds?.length ? `${data.adds.length} added` : '',
      data.removes?.length ? `${data.removes.length} removed` : '',
      data.attributes?.length || data.texts?.length
        ? `${(data.attributes?.length ?? 0) + (data.texts?.length ?? 0)} changed`
        : '',
    ]
    return parts.filter(Boolean).join(', ')
  }
  if (event.type === 4) return `${data.href}, ${data.width} × ${data.height}`
  if (event.type === 3 && data.source === 2 && data.x !== undefined) return `at ${Math.round(data.x)}, ${Math.round(data.y)}`
  return ''
}

function rrwebLabel(event: RecordedEvent): string {
  const type = RRWEB_TYPES[event.type] ?? `Type ${event.type}`
  if (event.type === 3) return `${type} · ${RRWEB_SOURCES[event.data?.source] ?? `source ${event.data?.source}`}`
  if (event.type === 5) return `${type} · ${event.data?.tag}`
  return type
}

function seconds(event: RecordedEvent): string {
  return `${((event.timestamp - start) / 1000).toFixed(1)} s`
}

function kilobytes(characters: number): string {
  return `${Math.round(characters / 1024)} KB`
}

function shown(value: unknown, all: boolean) {
  const text = JSON.stringify(value, null, 2) ?? ''
  const cut = !all && text.length > SHOWN
  return { text: cut ? `${text.slice(0, SHOWN)}\n…` : text, size: text.length, cut }
}

const current = computed(() => wireframe.value[selected.value])
const made = computed(() => converted.value[selected.value] ?? [])
const wireframeJson = computed(() => shown(current.value, whole.value.wireframe))
const rrwebJson = computed(() => shown(made.value.length === 1 ? made.value[0] : made.value, whole.value.rrweb))

watch(selected, (index) => {
  whole.value = { wireframe: false, rrweb: false }
  // Keep the chosen event in view while the replay plays.
  const item = list.value?.children[index] as HTMLElement | undefined
  const box = list.value
  if (item && box && (item.offsetTop < box.scrollTop || item.offsetTop + item.offsetHeight > box.scrollTop + box.clientHeight))
    box.scrollTo({ top: item.offsetTop - box.clientHeight / 2, behavior: 'smooth' })
})

/** The last wireframe event at or before a time. An event that shares its time with the chosen one keeps the choice. */
function indexAt(time: number): number {
  let index = 0
  for (let i = 0; i < wireframe.value.length; i++) {
    if (wireframe.value[i]!.timestamp <= time) index = i
    else break
  }
  const chosen = wireframe.value[selected.value]
  return chosen && chosen.timestamp === wireframe.value[index]!.timestamp ? selected.value : index
}

function choose(index: number) {
  selected.value = index
  // One millisecond on, so that the replay shows the chosen event done.
  player?.goto(wireframe.value[index]!.timestamp - start + 1, false)
}

onMounted(async () => {
  try {
    const response = await fetch(withBase(RECORDING))
    if (!response.ok) throw new Error(`The recording answered ${response.status}`)
    const events = (await response.json()) as RecordedEvent[]
    const { Converter } = await import('@rrmobile/converter')
    const converter = new Converter()
    converted.value = events.map((event) => converter.convert(event as never) as RecordedEvent[])
    wireframe.value = events
    const all = converted.value.flat()
    start = all[0]?.timestamp ?? events[0]!.timestamp
    state.value = 'ready'

    const { default: RRwebPlayer } = await import('rrweb-player')
    if (!host.value) return
    player = new RRwebPlayer({
      target: host.value,
      props: {
        events: all as never,
        width: WIDTH,
        height: HEIGHT,
        autoPlay: false,
        showController: true,
        speedOption: [1, 2, 4],
        skipInactive: true,
        // A finger leaves no trail on a phone.
        mouseTail: false,
        // The fonts of the device the recording was made on.
        insertStyleRules: replayFontRules(window.location.origin),
      },
    }) as unknown as Player
    player.addEventListener('ui-update-current-time', ({ payload }) => {
      const index = indexAt(start + Number(payload))
      if (index !== selected.value) selected.value = index
    })
  } catch {
    state.value = 'failed'
  }
})

onBeforeUnmount(() => {
  player?.$destroy()
  player = undefined
})
</script>

<template>
  <div class="replay-demo">
    <p v-if="state === 'loading'" class="status">Loading the recording…</p>
    <p v-else-if="state === 'failed'" class="status">The recording could not be loaded.</p>

    <div v-show="state === 'ready'" class="row">
      <section class="pane">
        <h4><span class="step">1</span> Wireframe events, as the SDK sent them</h4>
        <ol ref="list" class="events">
          <li v-for="(event, index) in wireframe" :key="index">
            <button type="button" :class="{ chosen: index === selected }" @click="choose(index)">
              <span class="time">{{ seconds(event) }}</span>
              <span class="what">
                <span class="label">{{ wireframeLabel(event) }}</span>
                <span v-if="detail(event)" class="detail">{{ detail(event) }}</span>
              </span>
              <span class="made" :title="`${converted[index]?.length ?? 0} rrweb events`">→ {{ converted[index]?.length ?? 0 }}</span>
            </button>
          </li>
        </ol>
      </section>
      <section class="pane replay">
        <h4><span class="step">3</span> rrweb's player</h4>
        <div ref="host" class="player" />
      </section>
    </div>

    <div v-if="state === 'ready' && current" class="row json">
      <section class="pane">
        <h4>
          <span class="step">1</span> Event {{ selected + 1 }}: {{ wireframeLabel(current) }}
          <span class="size">{{ kilobytes(wireframeJson.size) }}</span>
        </h4>
        <pre><code>{{ wireframeJson.text }}</code></pre>
        <button v-if="wireframeJson.cut" type="button" class="all" @click="whole.wireframe = true">Show all</button>
      </section>
      <section class="pane">
        <h4>
          <span class="step">2</span> The converter made {{ made.length === 1 ? 'one rrweb event' : `${made.length} rrweb events` }}
          <span class="size">{{ kilobytes(rrwebJson.size) }}</span>
        </h4>
        <p class="kinds">{{ made.map(rrwebLabel).join(', ') || 'None: the replay has no use for this event' }}</p>
        <pre><code>{{ rrwebJson.text }}</code></pre>
        <button v-if="rrwebJson.cut" type="button" class="all" @click="whole.rrweb = true">Show all</button>
      </section>
    </div>

    <p class="note">
      A recording of the Android example app's shop, with made-up data. The converter runs in your browser, and the
      replay loads the app's product photos from dummyjson.com.
    </p>
  </div>
</template>

<style scoped>
.replay-demo {
  margin: 24px 0;
  font-size: 14px;
}

.status {
  padding: 24px;
  border: 1px solid var(--vp-c-divider);
  border-radius: 8px;
  color: var(--vp-c-text-2);
  text-align: center;
}

.row {
  display: grid;
  gap: 16px;
  grid-template-columns: minmax(0, 1fr) auto;
}

.row.json {
  margin-top: 16px;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
}

@media (max-width: 720px) {
  .row,
  .row.json {
    grid-template-columns: minmax(0, 1fr);
  }
}

.pane {
  display: flex;
  flex-direction: column;
  min-width: 0;
  border: 1px solid var(--vp-c-divider);
  border-radius: 8px;
  background: var(--vp-c-bg-soft);
  overflow: hidden;
}

.vp-doc .pane h4 {
  display: flex;
  gap: 8px;
  align-items: center;
  margin: 0;
  padding: 8px 12px;
  border-bottom: 1px solid var(--vp-c-divider);
  font-size: 13px;
  line-height: 20px;
}

.step {
  display: inline-grid;
  place-items: center;
  flex: none;
  width: 20px;
  height: 20px;
  border-radius: 50%;
  background: var(--vp-c-brand-soft);
  color: var(--vp-c-brand-1);
  font-size: 12px;
}

.size {
  margin-left: auto;
  color: var(--vp-c-text-3);
  font-weight: 400;
}

.vp-doc ol.events {
  /* Its items' offsetTop is measured from it, to keep the chosen one in view. */
  position: relative;
  flex: 1;
  max-height: 640px;
  margin: 0;
  padding: 4px;
  list-style: none;
  overflow-y: auto;
}

.vp-doc ol.events li {
  margin: 0;
}

.events button {
  display: flex;
  gap: 10px;
  align-items: baseline;
  width: 100%;
  padding: 6px 8px;
  border-radius: 6px;
  text-align: left;
  line-height: 18px;
}

.events button:hover {
  background: var(--vp-c-default-soft);
}

.events button.chosen {
  background: var(--vp-c-brand-soft);
}

.time {
  flex: none;
  width: 44px;
  color: var(--vp-c-text-3);
  font-family: var(--vp-font-family-mono);
  font-size: 12px;
  text-align: right;
}

.what {
  display: flex;
  flex: 1;
  flex-wrap: wrap;
  gap: 0 8px;
  min-width: 0;
}

.label {
  font-weight: 500;
}

.detail {
  color: var(--vp-c-text-2);
}

.made {
  flex: none;
  color: var(--vp-c-text-3);
  font-family: var(--vp-font-family-mono);
  font-size: 12px;
}

.replay {
  align-items: center;
}

.player {
  padding: 12px;
}

.vp-doc .pane pre {
  /* 200px high, and as high as the pane beside it when that one is higher. */
  flex: 1 1 auto;
  height: 200px;
  margin: 0;
  padding: 10px 12px;
  overflow: auto;
  background: transparent;
  font-size: 12px;
  line-height: 1.5;
}

.vp-doc .pane pre code {
  padding: 0;
  background: none;
  font-size: inherit;
  color: var(--vp-c-text-1);
}

.kinds {
  margin: 0;
  padding: 6px 12px;
  border-bottom: 1px solid var(--vp-c-divider);
  color: var(--vp-c-text-2);
  font-size: 12px;
  line-height: 18px;
}

.all {
  margin: 0 12px 10px;
  align-self: flex-start;
  color: var(--vp-c-brand-1);
  font-size: 13px;
  font-weight: 500;
}

.note {
  margin: 12px 0 0;
  color: var(--vp-c-text-2);
  font-size: 13px;
}
</style>
