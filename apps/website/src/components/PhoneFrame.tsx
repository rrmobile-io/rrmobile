import { useEffect, useMemo, useState } from "react";
import type { ReactNode } from "react";

/** A phone's screen in the recording's own units, when no app says otherwise: the Android app's Pixel. */
const DEFAULT_SCREEN = { width: 411.4, height: 914.3 };

/** A phone's screen on this page, and the room the phone keeps clear above and below it, when it keeps any. */
export interface PhoneSize {
  width: number;
  height: number;
  inset?: { top: number; bottom: number };
}

/**
 * The size of the phone's screen on this page, in the shape of `screen`, an app's screen in
 * the recording's own units: smaller on a narrow phone. It changes only between two sizes, so
 * a player is rarely built again. `inset`, in the same units, comes back at the page's scale.
 */
export function usePhoneSize(
  screen: { width: number; height: number } = DEFAULT_SCREEN,
  inset?: { top: number; bottom: number },
): PhoneSize {
  const ratio = screen.height / screen.width;
  const top = inset ? inset.top / screen.width : null;
  const bottom = inset ? inset.bottom / screen.width : null;
  const [width, setWidth] = useState(296);
  useEffect(() => {
    const pick = () => setWidth(window.innerWidth < 420 ? 248 : 296);
    pick();
    window.addEventListener("resize", pick);
    return () => window.removeEventListener("resize", pick);
  }, []);
  return useMemo(
    () => ({
      width,
      // With room around it the screen is rounded up, so a replay scaled to it fills its width, and
      // the fraction of a pixel it leaves bare is at the bottom, where PhoneFrame covers it.
      height:
        top !== null ? Math.ceil(width * ratio) : Math.round(width * ratio),
      inset:
        top !== null && bottom !== null
          ? { top: Math.round(width * top), bottom: Math.round(width * bottom) }
          : undefined,
    }),
    [width, ratio, top, bottom],
  );
}

/**
 * A phone around a replay. `extra` is room under the screen, for the player's controls. With
 * `inset` the screen starts below the phone's camera and ends above its lower corners, with black
 * above and below it, as a phone shows a page that has no status bar.
 */
export function PhoneFrame({
  width,
  height,
  extra = 0,
  inset,
  children,
  overlay,
  label,
}: {
  width: number;
  height: number;
  extra?: number;
  inset?: { top: number; bottom: number };
  children?: ReactNode;
  overlay?: ReactNode;
  label?: ReactNode;
}) {
  return (
    <figure className="relative mx-auto w-fit">
      <div className="rounded-[2.6rem] bg-slate-900 p-2.5 shadow-2xl shadow-brand-900/25 ring-1 ring-slate-900/10 dark:bg-slate-800 dark:ring-white/10">
        <div
          data-phone-screen
          data-phone-inset={inset ? "" : undefined}
          className={`relative overflow-hidden rounded-[2rem] ${inset ? "bg-black" : "bg-white dark:bg-slate-100"}`}
          style={{
            width,
            height: height + extra + (inset ? inset.top + inset.bottom : 0),
          }}
        >
          {inset ? (
            <>
              <div
                className="absolute inset-x-0 overflow-hidden"
                style={{ top: inset.top, height: height + extra }}
              >
                {/* The screen's own white stops a pixel short of its edges, where a replay scaled to a
                    fraction of a pixel does not reach and would leave a white line beside a dark app. */}
                <div
                  className="absolute inset-px bg-white dark:bg-slate-100"
                  aria-hidden
                />
                <div className="relative size-full">{children}</div>
              </div>
              {/* The same for the screen's last row. */}
              <div
                className="pointer-events-none absolute inset-x-0 bottom-0 bg-black"
                style={{ height: inset.bottom + 1 }}
                aria-hidden
              />
            </>
          ) : (
            children
          )}
          {overlay ? (
            <div className="absolute inset-0 flex items-center justify-center">
              {overlay}
            </div>
          ) : null}
          <div
            className="pointer-events-none absolute top-2 left-1/2 h-4 w-16 -translate-x-1/2 rounded-full bg-slate-900/90"
            aria-hidden
          />
        </div>
      </div>
      {label ? (
        <figcaption className="mt-3 text-center text-xs text-slate-500 dark:text-slate-400">
          {label}
        </figcaption>
      ) : null}
    </figure>
  );
}
