import { useEffect, useMemo, useState } from 'react'
import type { ReactNode } from 'react'

/** A phone's screen in the recording's own units, when no app says otherwise: the Android app's Pixel. */
const DEFAULT_SCREEN = { width: 411.4, height: 914.3 }

/**
 * The size of the phone's screen on this page, in the shape of `screen`, an app's screen in
 * the recording's own units: smaller on a narrow phone. It changes only between two sizes, so
 * a player is rarely built again.
 */
export function usePhoneSize(screen: { width: number; height: number } = DEFAULT_SCREEN): { width: number; height: number } {
  const ratio = screen.height / screen.width
  const [width, setWidth] = useState(296)
  useEffect(() => {
    const pick = () => setWidth(window.innerWidth < 420 ? 248 : 296)
    pick()
    window.addEventListener('resize', pick)
    return () => window.removeEventListener('resize', pick)
  }, [])
  return useMemo(() => ({ width, height: Math.round(width * ratio) }), [width, ratio])
}

/** A phone around a replay. `extra` is room under the screen, for the player's controls. */
export function PhoneFrame({
  width,
  height,
  extra = 0,
  children,
  overlay,
  label,
}: {
  width: number
  height: number
  extra?: number
  children?: ReactNode
  overlay?: ReactNode
  label?: ReactNode
}) {
  return (
    <figure className="relative mx-auto w-fit">
      <div className="rounded-[2.6rem] bg-slate-900 p-2.5 shadow-2xl shadow-brand-900/25 ring-1 ring-slate-900/10 dark:bg-slate-800 dark:ring-white/10">
        <div
          data-phone-screen
          className="relative overflow-hidden rounded-[2rem] bg-white dark:bg-slate-100"
          style={{ width, height: height + extra }}
        >
          {children}
          {overlay ? <div className="absolute inset-0 flex items-center justify-center">{overlay}</div> : null}
          <div className="pointer-events-none absolute top-2 left-1/2 h-4 w-16 -translate-x-1/2 rounded-full bg-slate-900/90" aria-hidden />
        </div>
      </div>
      {label ? <figcaption className="mt-3 text-center text-xs text-slate-500 dark:text-slate-400">{label}</figcaption> : null}
    </figure>
  )
}
