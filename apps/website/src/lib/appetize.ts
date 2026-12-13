// Appetize, the emulator the demo runs the Android app in. The page passes the
// demo token as a launch parameter, which reaches the app as the intent extra
// `rrmobileDemo`.

import { appetize } from '../site.config.ts'

/** The window the Free plan's demo opens in. A fixed name, so a second Start reuses it. */
export const WINDOW_NAME = 'rrmobile-demo'

/**
 * The window is the size of the replay's screen on this page, and Appetize shows the phone's
 * screen alone in it, so the phone and its replay look the same size. The Pixel's screen and
 * the recording have the same shape.
 */
function windowFeatures(screen: { width: number; height: number }): string {
  return `popup,width=${screen.width},height=${screen.height}`
}

/**
 * Opens `url` in the demo's window with no link back to this page: Appetize's page
 * runs third-party scripts, and through `window.opener` any of them could send this
 * tab elsewhere. `noopener` would do the same but return no handle, and the page
 * needs one to close the window when the demo is over. So the window opens blank, while
 * it is still on this origin its opener is cleared, and then it goes to Appetize.
 * Returns null when the browser blocked the window.
 */
export function openPhoneWindow(url: string, screen: { width: number; height: number }): Window | null {
  const opened = window.open('about:blank', WINDOW_NAME, windowFeatures(screen))
  if (!opened) return null
  try {
    opened.opener = null
  } catch {
    // A window left on Appetize by an earlier Start is on another origin, and its opener was cleared then.
  }
  opened.location.replace(url)
  return opened
}

function launchParams(token: string): string {
  return JSON.stringify({ rrmobileDemo: token })
}

/**
 * The phone alone, for window mode: Appetize's embed page, opened as a window of its own. Its
 * app page would show Appetize's settings and menus around the phone. The Free plan does not
 * allow the embed page in another site's frame, but it runs as a window.
 */
export function appetizeWindowUrl(publicKey: string, token: string): string {
  const url = new URL(`https://appetize.io/embed/${encodeURIComponent(publicKey)}`)
  url.searchParams.set('device', appetize.device)
  url.searchParams.set('screenOnly', 'true')
  url.searchParams.set('scale', 'auto')
  url.searchParams.set('centered', 'both')
  url.searchParams.set('autoplay', 'true')
  url.searchParams.set('params', launchParams(token))
  return url.href
}

/** The emulator in an <iframe>, for embed mode. The session is started through the JavaScript SDK. */
export function appetizeEmbedUrl(publicKey: string): string {
  const url = new URL(`https://appetize.io/embed/${encodeURIComponent(publicKey)}`)
  url.searchParams.set('device', appetize.device)
  url.searchParams.set('scale', 'auto')
  url.searchParams.set('centered', 'both')
  return url.href
}

export interface AppetizeSession {
  end: () => Promise<void>
  on: (event: 'end', handler: () => void) => void
}

export interface AppetizeClient {
  startSession: (config: { params: Record<string, string> }) => Promise<AppetizeSession>
  on: (event: string, handler: (data: unknown) => void) => void
}

declare global {
  interface Window {
    appetize?: { getClient: (selector: string) => Promise<AppetizeClient> }
  }
}

let sdk: Promise<void> | undefined

/** Loads Appetize's JavaScript SDK once, for embed mode. */
export function loadAppetizeSdk(): Promise<void> {
  sdk ??= new Promise<void>((resolve, reject) => {
    const script = document.createElement('script')
    script.src = 'https://js.appetize.io/embed.js'
    script.async = true
    script.onload = () => resolve()
    script.onerror = () => {
      sdk = undefined
      reject(new Error('Appetize did not load'))
    }
    document.head.append(script)
  })
  return sdk
}

export function startParams(token: string): { params: Record<string, string> } {
  return { params: { rrmobileDemo: token } }
}
