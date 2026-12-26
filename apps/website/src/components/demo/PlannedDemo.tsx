import { Link } from "@tanstack/react-router";
import { ArrowRight, CirclePlay } from "lucide-react";

import type { PhoneOs, Platform } from "../../site.config.ts";
import { PhoneFrame, usePhoneSize } from "../PhoneFrame.tsx";
import { PlatformMark } from "../PlatformMark.tsx";
import { OS_NAME } from "./names.ts";

/** A platform with no demo yet, or one of its apps: what its SDK records or will record, and a phone that waits for it. */
export function PlannedDemo({
  platform,
  maker,
  os,
  liveOn,
  screen,
  inset,
  onTryAndroid,
}: {
  platform: Platform;
  /** Who made the app this panel is for, such as Expo, when the platform has more than one. */
  maker?: string;
  /** The phone this panel is for, when the platform has an app for each. */
  os?: PhoneOs;
  /** The demo the button opens, when it is not the Android platform's: its button's words and the sentence's. */
  liveOn?: { label: string; does: string };
  screen?: { width: number; height: number };
  /** The room the phone keeps clear around the screen, when the app's screen has no status bar. */
  inset?: { top: number; bottom: number };
  onTryAndroid: () => void;
}) {
  const slug = platform.slug;
  const phone = usePhoneSize(screen, inset);
  const who = maker ?? platform.name;
  const name = os ? `${who} demo on ${OS_NAME[os]}` : `${who} demo`;
  return (
    <div className="relative grid items-center gap-10 lg:grid-cols-[1fr_auto]">
      <div className="max-w-md">
        <p className="eyebrow">{platform.statusLabel}</p>
        <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">
          The {name} is on its way.
        </h2>
        <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
          {platform.summary}{" "}
          {platform.status === "recording"
            ? "Its example app will run here"
            : "Once it records, its example app runs here"}
          , replayed as you use it,{" "}
          {liveOn ? liveOn.does : "as the Android one does today"}.
        </p>
        <div className="mt-8 flex flex-wrap gap-3">
          <button
            type="button"
            className="button-primary"
            onClick={onTryAndroid}
          >
            <CirclePlay className="size-4" aria-hidden />
            {liveOn ? `Try ${liveOn.label}` : "Try the Android demo"}
          </button>
          <Link
            to="/$platform"
            params={{ platform: slug }}
            className="button-secondary"
          >
            {platform.status === "recording"
              ? `More about ${platform.name}`
              : `${platform.name} plans`}
            <ArrowRight className="size-4" aria-hidden />
          </Link>
        </div>
      </div>
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        inset={phone.inset}
        label={`The ${platform.name} example app, once its demo is here`}
      >
        <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
          <PlatformMark slug={slug} className="size-16 rounded-2xl text-xl" />
          <p className="text-base font-semibold text-slate-800">
            {os ? `${who} on ${OS_NAME[os]}` : platform.name}
          </p>
          <p className="rounded-full bg-slate-200/70 px-3 py-1 text-xs font-medium text-slate-600">
            {platform.statusLabel}
          </p>
        </div>
      </PhoneFrame>
    </div>
  );
}
