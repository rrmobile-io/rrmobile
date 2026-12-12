// The rrweb player in its live mode, unmodified. rrweb's replayer takes
// `liveMode`, `startLive` and `addEvent` for this; the page only hands it the
// events the service sends while the recording arrives.

import 'rrweb-player/dist/style.css'

import { useEffect, useRef, useState } from 'react'

import { replayFontRules } from '../lib/replayFonts.ts'
import type { RecordedEvent } from '../lib/types.ts'
import { playerSize } from './Player.tsx'

interface LivePlayerInstance {
  addEvent: (event: never) => void
  addEventListener: (event: string, handler: (params: unknown) => unknown) => void
  getReplayer: () => { startLive: (baselineTime?: number) => void }
  $destroy: () => void
}

interface Batch {
  events: RecordedEvent[]
  closed: boolean
  /** The newest event's time minus the time the service stored it, or null. */
  lead: number | null
}

/**
 * How far behind the app the live view plays, in milliseconds. rrweb shows an
 * event when the event's own time has come, so the view runs a little behind:
 * an event that arrives after its time is shown at once, and a run of them
 * loses its rhythm. Over the WebSocket an event takes well under 100 ms to
 * arrive. Events that come by POST are up to 5 seconds old; they are shown as
 * they arrive, a batch at a time.
 */
const BEHIND_MS = 500

const FULL_SNAPSHOT = 2

type Status = 'connecting' | 'waiting' | 'live' | 'closed' | 'lost' | 'failed'

const STATUS_TEXT: Record<Status, string> = {
  connecting: 'Connecting',
  waiting: 'Waiting for the first full snapshot',
  live: 'Live, less than a second behind the app',
  closed: 'The app paused or stopped this recording. The view carries on if it resumes',
  lost: 'The connection to the service was lost. Trying again',
  failed: 'The converter refused an event',
}

export function LivePlayer({
  recordingId,
  viewport,
}: {
  recordingId: string
  viewport: { width: number; height: number } | null
}) {
  const target = useRef<HTMLDivElement>(null)
  const [status, setStatus] = useState<Status>('connecting')
  const [detail, setDetail] = useState<string | null>(null)
  const [count, setCount] = useState(0)
  const { width, height } = playerSize(viewport)

  useEffect(() => {
    const element = target.current
    if (!element) return
    let gone = false
    // Set once the player has built its first full snapshot. Until then events wait.
    let player: LivePlayerInstance | undefined
    let created: LivePlayerInstance | undefined
    // Events that arrived before the player could take them: before the first full snapshot,
    // while the player's code loads, or while the player builds that snapshot.
    let waiting: RecordedEvent[] = []
    let starting = false
    // How far the device's clock is ahead of this one, as far as the batches so far tell.
    // Each batch gives a value that is too low by the time it took to arrive, so the highest is the best.
    let lead: number | null = null

    const reset = () => {
      created?.$destroy()
      created = undefined
      player = undefined
      waiting = []
      starting = false
      lead = null
      element.replaceChildren()
    }

    const take = (batch: Batch) => {
      if (batch.lead !== null) lead = lead === null ? batch.lead : Math.max(lead, batch.lead)
      setCount((before) => before + batch.events.length)
      if (player) {
        for (const event of batch.events) player.addEvent(event as never)
      } else {
        waiting.push(...batch.events)
        start()
      }
      setStatus(batch.closed ? 'closed' : player || starting ? 'live' : 'waiting')
    }

    // The player starts from a full snapshot, with the meta event in front of it when there is one.
    const start = () => {
      if (starting) return
      const snapshot = waiting.findIndex((event) => event.type === FULL_SNAPSHOT)
      if (snapshot < 0) return
      starting = true
      void import('rrweb-player').then(({ default: RRwebPlayer }) => {
        if (gone || !starting) return
        const first = waiting.slice(0, snapshot + 1)
        waiting = waiting.slice(snapshot + 1)
        const mine = new RRwebPlayer({
          target: element,
          props: {
            events: first as never,
            liveMode: true,
            // The replayer's virtual DOM is for jumping to another time: events in the past
            // go into it and are drawn at the end of the jump. A live view never jumps, and
            // an event that arrives late would stay in it unseen. With this off, every
            // event is applied to the page itself.
            useVirtualDom: false,
            autoPlay: false,
            // The controller is a timeline, and a live view has none.
            showController: false,
            width,
            height,
            // A finger leaves no trail on a phone.
            mouseTail: false,
            // The fonts of the device the recording was made on, where the replay has them.
            insertStyleRules: replayFontRules(window.location.origin),
          },
        }) as unknown as LivePlayerInstance
        created = mine
        // The replayer builds its first full snapshot a moment after it is made. An event
        // added before that would be applied to an empty page and lost.
        mine.addEventListener('fullsnapshot-rebuilded', () => {
          if (gone || created !== mine || player === mine) return
          player = mine
          starting = false
          const late = waiting
          waiting = []
          for (const event of late) mine.addEvent(event as never)
        })
        // rrweb's baseline is a time on the clock the events were stamped with: the device's.
        mine.getReplayer().startLive(Date.now() + (lead ?? 0) - BEHIND_MS)
      })
    }

    const source = new EventSource(`/api/recordings/${encodeURIComponent(recordingId)}/live`)
    source.addEventListener('start', (message) => {
      // The first answer, and the first one after the connection came back: begin again from it.
      reset()
      setCount(0)
      setDetail(null)
      take(JSON.parse((message as MessageEvent<string>).data) as Batch)
    })
    source.addEventListener('events', (message) => take(JSON.parse((message as MessageEvent<string>).data) as Batch))
    source.addEventListener('failure', (message) => {
      setDetail((JSON.parse((message as MessageEvent<string>).data) as { error: string }).error)
      setStatus('failed')
      source.close()
    })
    source.onerror = () => {
      if (source.readyState !== EventSource.CLOSED) setStatus('lost')
    }

    return () => {
      gone = true
      source.close()
      reset()
    }
  }, [recordingId, width, height])

  return (
    <div style={{ width }}>
      <div ref={target} style={{ width, minHeight: height }} />
      <p className="mt-3 flex items-center gap-2 text-xs text-slate-500" role="status">
        <span
          className={`size-1.5 shrink-0 rounded-full ${status === 'live' ? 'animate-pulse bg-emerald-500' : status === 'failed' || status === 'lost' ? 'bg-rose-500' : 'bg-slate-300'}`}
        />
        <span>
          {STATUS_TEXT[status]}
          {detail ? `: ${detail}` : ''}
          {status === 'live' || status === 'closed' ? ` · ${count} rrweb events since this view opened` : ''}
        </span>
      </p>
    </div>
  )
}
