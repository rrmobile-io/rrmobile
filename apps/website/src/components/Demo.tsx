// The demo section: a platform switch, and each platform's demo. A platform with an
// example app on Appetize has the live demo; the others say theirs is on its way. A
// platform with more than one app, as React Native has, switches between them with
// smaller switches: React Native or Expo, then Android or iOS. The
// visitor presses Start, the page makes a token and opens the platform's app in Appetize
// with it, and the collector's demo stream for that token plays the visitor's session
// live. After the demo length the page closes the window and plays the whole recording.

import { ArrowRight, CirclePlay, ExternalLink, LoaderCircle, RotateCcw, ShieldCheck, Smartphone, X } from 'lucide-react'
import { Link } from '@tanstack/react-router'
import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react'
import type { ReactNode } from 'react'

import { WINDOW_NAME, appetizeEmbedUrl, appetizeWindowUrl, besideReplay, loadAppetizeSdk, openPhoneWindow, startParams } from '../lib/appetize.ts'
import type { AppetizeClient, AppetizeSession } from '../lib/appetize.ts'
import { makeToken } from '../lib/token.ts'
import { wakeCollector } from '../lib/wake.ts'
import { anyDemoIsOn, appDemoIsOn, appHasPhoneDemo, appetize, collectorUrl, demo, hasPhoneDemo, phoneApps, platforms } from '../site.config.ts'
import type { AppFlavor, PhoneApp, PhoneOs, Platform, PlatformSlug } from '../site.config.ts'
import { LivePlayer } from './LivePlayer.tsx'
import { PhoneFrame, usePhoneSize } from './PhoneFrame.tsx'
import { PlatformMark } from './PlatformMark.tsx'
import { CONTROLLER_HEIGHT, ReplayPlayer } from './ReplayPlayer.tsx'
import type { ReplayEvent } from './ReplayPlayer.tsx'

type State =
  | { kind: 'ready' }
  | { kind: 'starting'; token: string; url: string | null; blocked: boolean; queueHint: boolean; queuePosition: number | null }
  | { kind: 'live'; token: string; endsAt: number }
  | { kind: 'ended'; token: string }
  | { kind: 'unavailable'; reason: 'off' | 'no-phone' }

function useSampleReplay(url: string | null): ReplayEvent[] | null {
  const [events, setEvents] = useState<ReplayEvent[] | null>(null)
  useEffect(() => {
    if (!url) return
    let cancelled = false
    fetch(url)
      .then((response) => (response.ok ? (response.json() as Promise<ReplayEvent[]>) : null))
      .then((loaded) => {
        if (!cancelled) setEvents(loaded)
      })
      .catch(() => undefined)
    return () => {
      cancelled = true
    }
  }, [url])
  return events
}

function useSeconds(until: number | null): number {
  const [now, setNow] = useState(() => Date.now())
  useEffect(() => {
    if (until === null) return
    const timer = window.setInterval(() => setNow(Date.now()), 250)
    return () => window.clearInterval(timer)
  }, [until])
  return until === null ? 0 : Math.max(0, Math.ceil((until - now) / 1000))
}

/**
 * The longest the panel that slides out stays, in milliseconds: it goes when its slide ends, and
 * this is for a slide that never ends, as in a tab in the background. styles.css holds the slide's length.
 */
const SLIDE_LIMIT_MS = 1500

type Motion = 'enter-next' | 'enter-previous' | 'exit-next' | 'exit-previous'
type Slide = { slug: PlatformSlug; motion: Motion | null }

const order = (slug: PlatformSlug) => platforms.findIndex((platform) => platform.slug === slug)

/**
 * The demo section, on `initial`'s demo. With `switchable`, tabs above it switch between the
 * platforms, and the panels slide sideways in the tabs' order: the old one leaves on one side as
 * the new one comes in from the other. The tabs do not switch while a demo is starting or recording.
 */
export function Demo({ switchable = false, initial = 'android' }: { switchable?: boolean; initial?: PlatformSlug }) {
  const root = useRef<HTMLDivElement | null>(null)
  const [shown, setShown] = useState<Slide>({ slug: initial, motion: null })
  const [leaving, setLeaving] = useState<Slide | null>(null)
  const [busy, setBusy] = useState(false)

  // When the visitor scrolls to the demo, the collector is woken, so it is up by the time of Start.
  // The demo has to reach the top half of the window: on the landing page its top edge already
  // shows under the hero, and that alone does not mean the visitor came for it.
  useEffect(() => {
    const element = root.current
    if (!anyDemoIsOn() || !element) return
    const observer = new IntersectionObserver(
      (entries) => {
        if (!entries.some((entry) => entry.isIntersecting)) return
        wakeCollector()
        observer.disconnect()
      },
      { rootMargin: '0px 0px -50% 0px' },
    )
    observer.observe(element)
    return () => observer.disconnect()
  }, [])

  // The panel that slides out goes when its slide ends, or after the limit.
  useEffect(() => {
    if (!leaving) return
    const timer = window.setTimeout(() => setLeaving(null), SLIDE_LIMIT_MS)
    return () => window.clearTimeout(timer)
  }, [leaving])

  const choose = useCallback(
    (slug: PlatformSlug) => {
      if (slug === shown.slug || busy) return
      const forward = order(slug) > order(shown.slug)
      setLeaving({ slug: shown.slug, motion: forward ? 'exit-next' : 'exit-previous' })
      setShown({ slug, motion: forward ? 'enter-next' : 'enter-previous' })
    },
    [shown.slug, busy],
  )

  // Keyed by platform, so the panel that leaves is the same one that was shown, with its state.
  const slides = leaving ? [leaving, shown] : [shown]

  return (
    <div id="demo" ref={root} className="card relative scroll-mt-24 overflow-hidden p-5 sm:p-8 lg:p-10">
      <div className="pointer-events-none absolute -top-24 -right-24 size-72 rounded-full bg-brand-300/30 blur-3xl dark:bg-brand-500/15" aria-hidden />
      {switchable ? <PlatformTabs current={shown.slug} busy={busy} onChoose={choose} /> : null}
      <div className="relative">
        {slides.map((slide) => {
          const gone = slide === leaving
          return (
            <div
              key={slide.slug}
              id={switchable ? `demo-panel-${slide.slug}` : undefined}
              role={switchable ? 'tabpanel' : undefined}
              aria-labelledby={switchable ? `demo-tab-${slide.slug}` : undefined}
              aria-hidden={gone || undefined}
              inert={gone || undefined}
              onAnimationEnd={(event) => {
                if (gone && event.target === event.currentTarget) setLeaving(null)
              }}
              className={`${gone ? 'pointer-events-none absolute inset-x-0 top-0' : 'relative'} ${slide.motion ? `demo-slide-${slide.motion}` : ''}`}
            >
              <PlatformDemo slug={slide.slug} onBusy={setBusy} onTryAndroid={() => choose('android')} />
            </div>
          )
        })}
      </div>
    </div>
  )
}

/** The tabs of the platform switch, with a pill that slides to the chosen one. */
function PlatformTabs({ current, busy, onChoose }: { current: PlatformSlug; busy: boolean; onChoose: (slug: PlatformSlug) => void }) {
  const list = useRef<HTMLDivElement | null>(null)
  const tabs = useRef<(HTMLButtonElement | null)[]>([])
  const [pill, setPill] = useState<{ left: number; width: number } | null>(null)

  useLayoutEffect(() => {
    const measure = () => {
      const tab = tabs.current[order(current)]
      if (tab) setPill({ left: tab.offsetLeft, width: tab.offsetWidth })
    }
    measure()
    // Tab widths change when the font arrives and when the window narrows.
    const observer = new ResizeObserver(measure)
    if (list.current) observer.observe(list.current)
    return () => observer.disconnect()
  }, [current])

  const move = (from: number, step: number) => {
    if (busy) return
    const next = (from + step + platforms.length) % platforms.length
    const platform = platforms[next]
    if (!platform) return
    onChoose(platform.slug)
    tabs.current[next]?.focus()
  }

  return (
    <div
      ref={list}
      role="tablist"
      aria-label="Platform"
      className="relative mb-8 flex w-fit max-w-full gap-1 overflow-x-auto rounded-full bg-slate-100 p-1 ring-1 ring-slate-200 dark:bg-slate-800/70 dark:ring-slate-700"
    >
      {pill ? (
        <span
          className="absolute top-1 bottom-1 rounded-full bg-white shadow-sm ring-1 ring-slate-200 transition-[left,width] duration-[450ms] ease-[cubic-bezier(0.22,1,0.36,1)] motion-reduce:transition-none dark:bg-slate-950 dark:ring-slate-700"
          style={{ left: pill.left, width: pill.width }}
          aria-hidden
        />
      ) : null}
      {platforms.map((platform, index) => {
        const selected = platform.slug === current
        const locked = busy && !selected
        return (
          <button
            key={platform.slug}
            ref={(element) => {
              tabs.current[index] = element
            }}
            type="button"
            role="tab"
            id={`demo-tab-${platform.slug}`}
            aria-selected={selected}
            aria-controls={selected ? `demo-panel-${platform.slug}` : undefined}
            tabIndex={selected ? 0 : -1}
            disabled={locked}
            title={locked ? 'Finish or cancel the demo first' : undefined}
            onClick={() => onChoose(platform.slug)}
            onKeyDown={(event) => {
              if (event.key === 'ArrowRight' || event.key === 'ArrowLeft') {
                event.preventDefault()
                move(index, event.key === 'ArrowRight' ? 1 : -1)
              }
            }}
            className={`relative flex shrink-0 items-center gap-2 rounded-full px-3 py-1.5 text-sm font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50 ${
              selected ? 'text-slate-900 dark:text-white' : 'text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white'
            } ${selected && !pill ? 'bg-white shadow-sm dark:bg-slate-950' : ''}`}
          >
            <PlatformMark slug={platform.slug} className="size-5 rounded-md text-[0.55rem]" />
            {/* On a narrow screen only the chosen tab shows its name; the others keep it for screen readers. */}
            <span className={selected ? undefined : 'max-sm:sr-only'}>{platform.tabName ?? platform.name}</span>
          </button>
        )
      })}
    </div>
  )
}

/** The platform's panel: its phone demo when it has one, otherwise the panel that says it is on its way. */
function PlatformDemo({ slug, onBusy, onTryAndroid }: { slug: PlatformSlug; onBusy: (busy: boolean) => void; onTryAndroid: () => void }) {
  const platform = platforms[order(slug)]
  const apps = phoneApps(slug)
  if (!platform) return null
  if (!hasPhoneDemo(slug)) return <PlannedDemo platform={platform} screen={apps[0]?.screen} onTryAndroid={onTryAndroid} />
  if (apps.length > 1) return <PhoneSwitch platform={platform} apps={apps} onBusy={onBusy} />
  return apps[0] ? <PhoneDemo platform={platform} app={apps[0]} onBusy={onBusy} /> : null
}

const OS_NAME: Record<PhoneOs, string> = { android: 'Android', ios: 'iOS' }
const FLAVOR_NAME: Record<AppFlavor, string> = { bare: 'React Native', expo: 'Expo' }

/** What the panels call an app's maker: its flavor when the platform has more than one, otherwise the platform. */
function makerName(platform: Platform, app: PhoneApp, flavors: number): string {
  return flavors > 1 && app.flavor ? FLAVOR_NAME[app.flavor] : platform.name
}

/** One small switch of a platform's apps: React Native or Expo, or Android or iOS. */
function AppTabs<T extends string>({
  label,
  idPrefix,
  options,
  current,
  busy,
  panel,
  onChoose,
}: {
  label: string
  idPrefix: string
  options: { value: T; name: string }[]
  current: T
  busy: boolean
  panel: string
  onChoose: (value: T) => void
}) {
  const tabs = useRef<(HTMLButtonElement | null)[]>([])
  const move = (from: number, step: number) => {
    if (busy) return
    const next = (from + step + options.length) % options.length
    const option = options[next]
    if (!option) return
    onChoose(option.value)
    tabs.current[next]?.focus()
  }
  return (
    <div role="tablist" aria-label={label} className="flex w-fit gap-1 rounded-full bg-slate-100 p-1 ring-1 ring-slate-200 dark:bg-slate-800/70 dark:ring-slate-700">
      {options.map((option, index) => {
        const selected = option.value === current
        const locked = busy && !selected
        return (
          <button
            key={option.value}
            ref={(element) => {
              tabs.current[index] = element
            }}
            type="button"
            role="tab"
            id={`${idPrefix}-${option.value}`}
            aria-selected={selected}
            aria-controls={selected ? panel : undefined}
            tabIndex={selected ? 0 : -1}
            disabled={locked}
            title={locked ? 'Finish or cancel the demo first' : undefined}
            onClick={() => onChoose(option.value)}
            onKeyDown={(event) => {
              if (event.key === 'ArrowRight' || event.key === 'ArrowLeft') {
                event.preventDefault()
                move(index, event.key === 'ArrowRight' ? 1 : -1)
              }
            }}
            className={`rounded-full px-3.5 py-1 text-xs font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50 ${
              selected
                ? 'bg-white text-slate-900 shadow-sm ring-1 ring-slate-200 dark:bg-slate-950 dark:text-white dark:ring-slate-700'
                : 'text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white'
            }`}
          >
            {option.name}
          </button>
        )
      })}
    </div>
  )
}

/**
 * A platform with more than one example app: small switches above the chosen app's demo, one between its
 * apps (React Native or Expo) when it has more than one, and one between Android and iOS. Switching
 * apps keeps the phone. An app with no demo yet says it is on its way. The switches do not switch while a
 * demo is starting or recording, and switching ends the other app's demo, as switching platforms does.
 */
function PhoneSwitch({ platform, apps, onBusy }: { platform: Platform; apps: PhoneApp[]; onBusy: (busy: boolean) => void }) {
  const flavors = [...new Set(apps.map((each) => each.flavor ?? 'bare'))]
  const [choice, setChoice] = useState(() => {
    const first = apps.find(appHasPhoneDemo) ?? apps[0]
    return { flavor: first?.flavor ?? 'bare', os: first?.os ?? 'android' } as { flavor: AppFlavor; os: PhoneOs }
  })
  const [busy, setBusy] = useState(false)
  const flavorOf = (each: PhoneApp) => each.flavor ?? 'bare'
  const ofFlavor = apps.filter((each) => flavorOf(each) === choice.flavor)
  const app = ofFlavor.find((each) => each.os === choice.os) ?? ofFlavor[0] ?? apps[0]

  const report = useCallback(
    (value: boolean) => {
      setBusy(value)
      onBusy(value)
    },
    [onBusy],
  )

  if (!app) return null
  // The demo a panel without one points to: the same app on the other phone first, then any.
  const other = ofFlavor.find((each) => each !== app && appHasPhoneDemo(each)) ?? apps.find((each) => each !== app && appHasPhoneDemo(each))
  const panel = `demo-${platform.slug}-panel-${flavorOf(app)}-${app.os}`
  const choose = (next: { flavor: AppFlavor; os: PhoneOs }) => {
    if (busy) return
    setChoice(next)
  }

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-center gap-2">
        {flavors.length > 1 ? (
          <AppTabs
            label={`${platform.name} app`}
            idPrefix={`demo-${platform.slug}-app`}
            options={flavors.map((flavor) => ({ value: flavor, name: FLAVOR_NAME[flavor] }))}
            current={flavorOf(app)}
            busy={busy}
            panel={panel}
            onChoose={(flavor) => choose({ flavor, os: app.os })}
          />
        ) : null}
        {ofFlavor.length > 1 ? (
          <AppTabs
            label={`${makerName(platform, app, flavors.length)} on`}
            idPrefix={`demo-${platform.slug}-os`}
            options={ofFlavor.map((each) => ({ value: each.os, name: OS_NAME[each.os] }))}
            current={app.os}
            busy={busy}
            panel={panel}
            onChoose={(os) => choose({ flavor: flavorOf(app), os })}
          />
        ) : null}
      </div>
      <div id={panel} role="tabpanel" aria-labelledby={`demo-${platform.slug}-os-${app.os}`}>
        {appHasPhoneDemo(app) ? (
          // Keyed by app, so a switch starts the other app's demo afresh and ends this one's.
          <PhoneDemo key={panel} platform={platform} app={app} onBusy={report} />
        ) : (
          <PlannedDemo
            key={panel}
            platform={platform}
            maker={makerName(platform, app, flavors.length)}
            os={app.os}
            liveOn={
              other
                ? flavorOf(other) === flavorOf(app)
                  ? { label: `it on ${OS_NAME[other.os]}`, does: `as it does on ${OS_NAME[other.os]}` }
                  : {
                      label: `${FLAVOR_NAME[flavorOf(other)]} on ${OS_NAME[other.os]}`,
                      does: `as ${FLAVOR_NAME[flavorOf(other)]} does on ${OS_NAME[other.os]}`,
                    }
                : undefined
            }
            screen={app.screen}
            onTryAndroid={() => (other ? choose({ flavor: flavorOf(other), os: other.os }) : undefined)}
          />
        )}
      </div>
    </div>
  )
}

/** A platform with no demo yet, or one of its apps: what its SDK records or will record, and a phone that waits for it. */
function PlannedDemo({
  platform,
  maker,
  os,
  liveOn,
  screen,
  onTryAndroid,
}: {
  platform: Platform
  /** Who made the app this panel is for, such as Expo, when the platform has more than one. */
  maker?: string
  /** The phone this panel is for, when the platform has an app for each. */
  os?: PhoneOs
  /** The demo the button opens, when it is not the Android platform's: its button's words and the sentence's. */
  liveOn?: { label: string; does: string }
  screen?: { width: number; height: number }
  onTryAndroid: () => void
}) {
  const slug = platform.slug
  const phone = usePhoneSize(screen)
  const who = maker ?? platform.name
  const name = os ? `${who} demo on ${OS_NAME[os]}` : `${who} demo`
  return (
    <div className="relative grid items-center gap-10 lg:grid-cols-[1fr_auto]">
      <div className="max-w-md">
        <p className="eyebrow">{platform.statusLabel}</p>
        <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">The {name} is on its way.</h2>
        <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
          {platform.summary} {platform.status === 'recording' ? 'Its example app will run here' : 'Once it records, its example app runs here'}, replayed as you
          use it, {liveOn ? liveOn.does : 'as the Android one does today'}.
        </p>
        <div className="mt-8 flex flex-wrap gap-3">
          <button type="button" className="button-primary" onClick={onTryAndroid}>
            <CirclePlay className="size-4" aria-hidden />
            {liveOn ? `Try ${liveOn.label}` : 'Try the Android demo'}
          </button>
          <Link to="/$platform" params={{ platform: slug }} className="button-secondary">
            {platform.status === 'recording' ? `More about ${platform.name}` : `${platform.name} plans`}
            <ArrowRight className="size-4" aria-hidden />
          </Link>
        </div>
      </div>
      <PhoneFrame width={phone.width} height={phone.height} label={`The ${platform.name} example app, once its demo is here`}>
        <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
          <PlatformMark slug={slug} className="size-16 rounded-2xl text-xl" />
          <p className="text-base font-semibold text-slate-800">{os ? `${who} on ${OS_NAME[os]}` : platform.name}</p>
          <p className="rounded-full bg-slate-200/70 px-3 py-1 text-xs font-medium text-slate-600">{platform.statusLabel}</p>
        </div>
      </PhoneFrame>
    </div>
  )
}

/** A platform's live demo, with its example app on Appetize. It tells the section when a demo is starting or recording. */
function PhoneDemo({ platform, app, onBusy }: { platform: Platform; app: PhoneApp; onBusy: (busy: boolean) => void }) {
  const on = appDemoIsOn(app)
  const [state, setState] = useState<State>(() => (on ? { kind: 'ready' } : { kind: 'unavailable', reason: 'off' }))
  const sample = useSampleReplay(app.sample)
  const phone = usePhoneSize(app.screen)
  const replay = useRef<HTMLDivElement | null>(null)
  const popup = useRef<Window | null>(null)
  const client = useRef<AppetizeClient | null>(null)
  const session = useRef<AppetizeSession | null>(null)
  const embed = appetize.mode === 'embed' && on
  const iframeId = `appetize-demo-${platform.slug}-${app.flavor ?? 'app'}-${app.os}`

  const closePhone = useCallback(() => {
    popup.current?.close()
    popup.current = null
    void session.current?.end().catch(() => undefined)
    session.current = null
  }, [])

  // Where the phone's window goes: beside the replay's screen, which is where the live replay plays.
  const spot = useCallback(() => {
    const screen = replay.current?.querySelector('[data-phone-screen]')
    return screen ? besideReplay(screen.getBoundingClientRect(), phone) : null
  }, [phone])

  const start = useCallback(async () => {
    const publicKey = app.publicKey
    if (!publicKey) return
    closePhone()
    const token = makeToken()
    if (embed) {
      setState({ kind: 'starting', token, url: null, blocked: false, queueHint: false, queuePosition: null })
      try {
        await loadAppetizeSdk()
        client.current ??= (await window.appetize?.getClient(`#${iframeId}`)) ?? null
        const mine = client.current
        if (!mine) throw new Error('Appetize did not start')
        mine.on('queue', (data) => {
          const position = (data as { position?: number }).position ?? null
          setState((before) => (before.kind === 'starting' && before.token === token ? { ...before, queuePosition: position } : before))
        })
        const started = await mine.startSession(startParams(token))
        session.current = started
        started.on('end', () => setState((before) => (before.kind === 'live' && before.token === token ? { kind: 'ended', token } : before)))
      } catch {
        setState({ kind: 'unavailable', reason: 'no-phone' })
      }
      return
    }
    // Window mode: the click opens the window, so the browser does not block it.
    const url = appetizeWindowUrl({ ...app, publicKey }, token)
    popup.current = openPhoneWindow(url, phone, spot())
    setState({ kind: 'starting', token, url, blocked: popup.current === null, queueHint: false, queuePosition: null })
  }, [app, closePhone, embed, iframeId, phone, spot])

  // The link shown when the browser blocked the window: a click of the visitor's own may open it.
  const reopen = useCallback(() => {
    if (state.kind !== 'starting' || !state.url) return false
    popup.current = openPhoneWindow(state.url, phone, spot())
    if (!popup.current) return false
    setState({ ...state, blocked: false })
    return true
  }, [state, phone, spot])

  const cancel = useCallback(() => {
    closePhone()
    setState({ kind: 'ready' })
  }, [closePhone])

  // Starting: a hint about Appetize's queue, then give up.
  useEffect(() => {
    if (state.kind !== 'starting') return
    const { token } = state
    const hint = window.setTimeout(
      () => setState((before) => (before.kind === 'starting' && before.token === token ? { ...before, queueHint: true } : before)),
      demo.queueHintSeconds * 1000,
    )
    const giveUp = window.setTimeout(() => {
      closePhone()
      setState((before) => (before.kind === 'starting' && before.token === token ? { kind: 'unavailable', reason: 'no-phone' } : before))
    }, demo.giveUpSeconds * 1000)
    return () => {
      window.clearTimeout(hint)
      window.clearTimeout(giveUp)
    }
  }, [state.kind, state.kind === 'starting' ? state.token : null, closePhone])

  // Live: five seconds after the demo length, the page ends the phone's session.
  useEffect(() => {
    if (state.kind !== 'live') return
    const { token, endsAt } = state
    const timer = window.setTimeout(() => {
      closePhone()
      setState((before) => (before.kind === 'live' && before.token === token ? { kind: 'ended', token } : before))
    }, endsAt + 5000 - Date.now())
    return () => window.clearTimeout(timer)
  }, [state, closePhone])

  // The visitor may close the window sooner.
  useEffect(() => {
    if (state.kind !== 'starting' && state.kind !== 'live') return
    const timer = window.setInterval(() => {
      if (!popup.current?.closed) return
      popup.current = null
      setState((before) => {
        if (before.kind === 'starting') return { kind: 'ready' }
        if (before.kind === 'live') return { kind: 'ended', token: before.token }
        return before
      })
    }, 1000)
    return () => window.clearInterval(timer)
  }, [state.kind])

  const busy = state.kind === 'starting' || state.kind === 'live'
  useEffect(() => {
    onBusy(busy)
    return () => onBusy(false)
  }, [busy, onBusy])

  // When the demo has ended, however it ended, the phone goes, which ends its Appetize session.
  // The recording usually closes before the timer above, and Ended stops that timer.
  useEffect(() => {
    if (state.kind === 'ended') closePhone()
  }, [state.kind, closePhone])

  // When the visitor leaves the page, or this panel goes because they switched platforms, the
  // phone goes too: after that nothing on the page could close it.
  useEffect(() => {
    window.addEventListener('pagehide', closePhone)
    return () => {
      window.removeEventListener('pagehide', closePhone)
      closePhone()
    }
  }, [closePhone])

  const token = state.kind === 'starting' || state.kind === 'live' ? state.token : null
  const callbacks = {
    onFirstEvents: () =>
      setState((before) =>
        before.kind === 'starting' && before.token === token ? { kind: 'live', token: before.token, endsAt: Date.now() + demo.seconds * 1000 } : before,
      ),
    onClosed: () =>
      setState((before) => (before.kind === 'live' && before.token === token ? { kind: 'ended', token: before.token } : before)),
    onFailure: () => {
      if (state.kind === 'starting') closePhone()
      setState((before) => {
        if (before.kind === 'live' && before.token === token) return { kind: 'ended', token: before.token }
        if (before.kind === 'starting' && before.token === token) return { kind: 'unavailable', reason: 'no-phone' }
        return before
      })
    },
  }

  return (
    <div className={`relative grid items-center gap-10 ${embed ? 'lg:grid-cols-[1fr_auto_auto]' : 'lg:grid-cols-[1fr_auto]'}`}>
      <div className="max-w-md">
        <Story name={platform.name} state={state} onStart={start} onCancel={cancel} onReopen={reopen} onFocus={() => popup.current?.focus()} />
      </div>
      {embed ? (
        <PhoneFrame width={phone.width} height={phone.height} label={`The ${platform.name} app, running in Appetize`}>
          <iframe
            id={iframeId}
            title={`The ${platform.name} demo app in Appetize`}
            src={appetizeEmbedUrl(app, app.publicKey ?? '')}
            className="size-full border-0"
            allow="clipboard-write"
          />
        </PhoneFrame>
      ) : null}
      <div ref={replay}>
        <Screen state={state} sample={sample} slug={app.sample ? null : platform.slug} phone={phone} callbacks={callbacks} />
      </div>
    </div>
  )
}

/** The replay's screen. `slug` names the platform when its app has no sample replay: the screen then waits for Start. */
function Screen({
  state,
  sample,
  slug,
  phone,
  callbacks,
}: {
  state: State
  sample: ReplayEvent[] | null
  slug: PlatformSlug | null
  phone: { width: number; height: number }
  callbacks: Parameters<typeof LivePlayer>[0]['callbacks']
}) {
  const seconds = useSeconds(state.kind === 'live' ? state.endsAt : null)

  if (state.kind === 'starting' || state.kind === 'live') {
    return (
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        label={state.kind === 'live' ? 'Your session, replayed live' : 'Waiting for your phone'}
        overlay={
          state.kind === 'starting' ? (
            <div className="flex flex-col items-center gap-3 px-6 text-center text-sm text-slate-600">
              <LoaderCircle className="size-7 animate-spin text-brand-600" aria-hidden />
              Starting the phone…
            </div>
          ) : (
            <span className="absolute top-8 right-3 flex items-center gap-1.5 rounded-full bg-rose-600 px-2.5 py-1 text-[11px] font-semibold tracking-wide text-white shadow">
              <span className="size-1.5 animate-pulse rounded-full bg-white" aria-hidden />
              LIVE · {seconds}s
            </span>
          )
        }
      >
        <LivePlayer streamUrl={`${collectorUrl}/demo/${state.token}/live`} width={phone.width} height={phone.height} callbacks={callbacks} />
      </PhoneFrame>
    )
  }

  if (state.kind === 'ended') return <EndedReplay token={state.token} phone={phone} />

  if (slug) {
    return (
      <PhoneFrame width={phone.width} height={phone.height} label="Your replay plays here">
        <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
          <PlatformMark slug={slug} className="size-16 rounded-2xl text-xl" />
          <p className="text-sm text-slate-600">Press Start, and your session replays here.</p>
        </div>
      </PhoneFrame>
    )
  }

  return (
    <PhoneFrame width={phone.width} height={phone.height} label="A sample replay, recorded with the same app">
      {sample ? (
        <ReplayPlayer events={sample} width={phone.width} height={phone.height} loop />
      ) : (
        <div className="flex size-full items-center justify-center">
          <LoaderCircle className="size-6 animate-spin text-brand-600" aria-hidden />
        </div>
      )}
    </PhoneFrame>
  )
}

function EndedReplay({ token, phone }: { token: string; phone: { width: number; height: number } }) {
  const [events, setEvents] = useState<ReplayEvent[] | null>(null)
  const [failed, setFailed] = useState(false)
  useEffect(() => {
    let cancelled = false
    fetch(`${collectorUrl}/demo/${token}`)
      .then((response) => (response.ok ? (response.json() as Promise<{ events: ReplayEvent[] }>) : Promise.reject(new Error(String(response.status)))))
      .then((body) => {
        if (!cancelled) setEvents(body.events)
      })
      .catch(() => {
        if (!cancelled) setFailed(true)
      })
    return () => {
      cancelled = true
    }
  }, [token])

  return (
    <PhoneFrame width={phone.width} height={phone.height} extra={CONTROLLER_HEIGHT} label="Your whole session">
      {events ? (
        <ReplayPlayer events={events} width={phone.width} height={phone.height} controls />
      ) : (
        <div className="flex size-full items-center justify-center px-6 text-center text-sm text-slate-600">
          {failed ? 'Your replay could not be loaded.' : <LoaderCircle className="size-6 animate-spin text-brand-600" aria-hidden />}
        </div>
      )}
    </PhoneFrame>
  )
}

function Story({
  name,
  state,
  onStart,
  onCancel,
  onReopen,
  onFocus,
}: {
  name: string
  state: State
  onStart: () => void
  onCancel: () => void
  onReopen: () => boolean
  onFocus: () => void
}) {
  const embed = appetize.mode === 'embed'
  const privacy = (
    <p className="mt-6 flex gap-2 text-xs leading-relaxed text-slate-500 dark:text-slate-400">
      <ShieldCheck className="mt-0.5 size-4 shrink-0 text-brand-600 dark:text-brand-400" aria-hidden />
      <span>
        {demo.seconds} seconds. Your taps in the app are recorded and kept for {demo.keptDays} days, and what you type is masked. The phone runs on Appetize, under
        Appetize's own privacy policy, and the key to your replay passes through it. The app's product photos load from dummyjson.com.
      </span>
    </p>
  )

  switch (state.kind) {
    case 'ready':
      return (
        <>
          <p className="eyebrow">Live demo</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">Use the app. Watch the replay.</h2>
          <ol className="mt-6 space-y-3 text-sm text-slate-600 dark:text-slate-300">
            <Step n={1}>{embed ? 'Press Start: the phone beside this text comes on.' : 'Press Start: a phone opens in a new window.'}</Step>
            <Step n={2}>Shop around in the example app for {demo.seconds} seconds.</Step>
            <Step n={3}>Your session replays here as you go, then plays in full.</Step>
          </ol>
          <div className="mt-8 flex flex-wrap items-center gap-3">
            <button type="button" className="button-primary" onClick={onStart}>
              <CirclePlay className="size-4" aria-hidden />
              Start the demo
            </button>
            {!embed ? <span className="text-xs text-slate-500 sm:hidden dark:text-slate-400">Easier on a computer.</span> : null}
          </div>
          {privacy}
        </>
      )
    case 'starting':
      return (
        <>
          <p className="eyebrow">Starting</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">Your phone is on its way.</h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            {state.blocked
              ? 'Your browser blocked the window. Open it with the link below.'
              : embed
                ? 'The phone beside this text is starting the app.'
                : 'The app is starting in the new window. Your replay appears here as soon as it records.'}
          </p>
          {state.queuePosition !== null ? (
            <p className="mt-3 text-sm text-slate-600 dark:text-slate-300">You are number {state.queuePosition} in Appetize's queue.</p>
          ) : state.queueHint ? (
            <p className="mt-3 text-sm text-slate-600 dark:text-slate-300">Still waiting: Appetize may have put you in a queue.</p>
          ) : null}
          <div className="mt-8 flex flex-wrap gap-3">
            {state.blocked && state.url ? (
              <a
                className="button-primary"
                href={state.url}
                target={WINDOW_NAME}
                // Followed only when the script could not open the window: then with no link back either.
                rel="noopener"
                onClick={(event) => {
                  if (onReopen()) event.preventDefault()
                }}
              >
                <ExternalLink className="size-4" aria-hidden />
                Open the demo phone
              </a>
            ) : !embed ? (
              <button type="button" className="button-secondary" onClick={onFocus}>
                <Smartphone className="size-4" aria-hidden />
                Show the phone
              </button>
            ) : null}
            <button type="button" className="button-secondary" onClick={onCancel}>
              <X className="size-4" aria-hidden />
              Cancel
            </button>
          </div>
          {privacy}
        </>
      )
    case 'live':
      return (
        <>
          <p className="eyebrow">Recording</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">This is you, live.</h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            {embed
              ? 'Tap around in the phone. Every screen and tap shows up in the replay, recorded as structure, not as video.'
              : 'Use the app in the other window. Every screen and tap shows up here, recorded as structure, not as video.'}
          </p>
          {!embed ? (
            <div className="mt-8">
              <button type="button" className="button-secondary" onClick={onFocus}>
                <Smartphone className="size-4" aria-hidden />
                Show the phone
              </button>
            </div>
          ) : null}
          {privacy}
        </>
      )
    case 'ended':
      return (
        <>
          <p className="eyebrow">Done</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">Here is your whole session.</h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            Play it, skip through it, speed it up. It was rebuilt from the app's structure: nothing on the phone was filmed.
          </p>
          <div className="mt-8">
            <button type="button" className="button-primary" onClick={onStart}>
              <RotateCcw className="size-4" aria-hidden />
              Try again
            </button>
          </div>
          {privacy}
        </>
      )
    case 'unavailable':
      return state.reason === 'off' ? (
        <>
          <p className="eyebrow">Live demo</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">A replay, rebuilt from structure.</h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            This replay was recorded with the {name} SDK in its example app: a short trip through a shop. The live demo, where you use the app yourself, opens
            soon.
          </p>
        </>
      ) : (
        <>
          <p className="eyebrow">Not right now</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">The demo phone did not start.</h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            Appetize may be busy. Try again later; meanwhile, here is a replay recorded with the same app.
          </p>
          <div className="mt-8">
            <button type="button" className="button-secondary" onClick={onStart}>
              <RotateCcw className="size-4" aria-hidden />
              Try again
            </button>
          </div>
        </>
      )
  }
}

function Step({ n, children }: { n: number; children: ReactNode }) {
  return (
    <li className="flex gap-3">
      <span className="flex size-6 shrink-0 items-center justify-center rounded-full bg-brand-100 text-xs font-semibold text-brand-800 dark:bg-brand-900/60 dark:text-brand-200">
        {n}
      </span>
      <span className="pt-0.5">{children}</span>
    </li>
  )
}
