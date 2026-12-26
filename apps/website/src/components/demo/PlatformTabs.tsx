import { useLayoutEffect, useRef, useState } from "react";

import { platforms } from "../../site.config.ts";
import type { PlatformSlug } from "../../site.config.ts";
import { PlatformMark } from "../PlatformMark.tsx";
import { order } from "./order.ts";

/** The tabs of the platform switch, with a pill that slides to the chosen one. */
export function PlatformTabs({
  current,
  busy,
  onChoose,
}: {
  current: PlatformSlug;
  busy: boolean;
  onChoose: (slug: PlatformSlug) => void;
}) {
  const list = useRef<HTMLDivElement | null>(null);
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  const [pill, setPill] = useState<{ left: number; width: number } | null>(
    null,
  );

  useLayoutEffect(() => {
    const measure = () => {
      const tab = tabs.current[order(current)];
      if (tab) setPill({ left: tab.offsetLeft, width: tab.offsetWidth });
    };
    measure();
    // Tab widths change when the font arrives and when the window narrows.
    const observer = new ResizeObserver(measure);
    if (list.current) observer.observe(list.current);
    return () => observer.disconnect();
  }, [current]);

  const move = (from: number, step: number) => {
    if (busy) return;
    const next = (from + step + platforms.length) % platforms.length;
    const platform = platforms[next];
    if (!platform) return;
    onChoose(platform.slug);
    tabs.current[next]?.focus();
  };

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
        const selected = platform.slug === current;
        const locked = busy && !selected;
        return (
          <button
            key={platform.slug}
            ref={(element) => {
              tabs.current[index] = element;
            }}
            type="button"
            role="tab"
            id={`demo-tab-${platform.slug}`}
            aria-selected={selected}
            aria-controls={selected ? `demo-panel-${platform.slug}` : undefined}
            tabIndex={selected ? 0 : -1}
            disabled={locked}
            title={locked ? "Finish or cancel the demo first" : undefined}
            onClick={() => onChoose(platform.slug)}
            onKeyDown={(event) => {
              if (event.key === "ArrowRight" || event.key === "ArrowLeft") {
                event.preventDefault();
                move(index, event.key === "ArrowRight" ? 1 : -1);
              }
            }}
            className={`relative flex shrink-0 items-center gap-2 rounded-full px-3 py-1.5 text-sm font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50 ${
              selected
                ? "text-slate-900 dark:text-white"
                : "text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white"
            } ${selected && !pill ? "bg-white shadow-sm dark:bg-slate-950" : ""}`}
          >
            <PlatformMark
              slug={platform.slug}
              className="size-5 rounded-md text-[0.55rem]"
            />
            {/* On a narrow screen only the chosen tab shows its name; the others keep it for screen readers. */}
            <span className={selected ? undefined : "max-sm:sr-only"}>
              {platform.tabName ?? platform.name}
            </span>
          </button>
        );
      })}
    </div>
  );
}
