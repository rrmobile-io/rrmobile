import { LoaderCircle } from "lucide-react";

import { appetizeEmbedUrl } from "../../lib/appetize.ts";
import { WEB_DEMO_SANDBOX } from "../../lib/webDemo.ts";
import { appetize, platformBySlug } from "../../site.config.ts";
import type { PhoneApp, Platform } from "../../site.config.ts";
import { PhoneFrame } from "../PhoneFrame.tsx";
import { PlatformMark } from "../PlatformMark.tsx";
import { Screen, useSampleReplay } from "./Screen.tsx";
import type { Run } from "./state.ts";
import { Story } from "./Story.tsx";
import { usePhoneDemo } from "./usePhoneDemo.ts";

/**
 * The panel's columns: the story, then the app when it is in the page, then the replay. With a web
 * build the two phones stand side by side under the story until the window is wide enough for all three.
 */
const GRID: Record<Run, string> = {
  window: "lg:grid-cols-[1fr_auto]",
  embed: "lg:grid-cols-[1fr_auto_auto]",
  web: "lg:grid-cols-[auto_auto] lg:justify-center xl:grid-cols-[1fr_auto_auto] xl:justify-normal",
};

/**
 * A platform's live demo, with its example app on Appetize, or its web build in a frame of the page.
 * It tells the section when a demo is starting or recording.
 */
export function PhoneDemo({
  platform,
  app,
  onBusy,
  onWebDemo,
}: {
  platform: Platform;
  app: PhoneApp;
  onBusy: (busy: boolean) => void;
  /** The visitor chose a web demo over waiting for a phone. */
  onWebDemo: () => void;
}) {
  const {
    state,
    run,
    phone,
    webUrl,
    embed,
    instead,
    iframeId,
    frame,
    phoneOn,
    phoneUp,
    replay,
    webApp,
    start,
    reopen,
    cancel,
    stop,
    goToWeb,
    focusPhone,
    callbacks,
  } = usePhoneDemo({ platform, app, onBusy, onWebDemo });
  const sample = useSampleReplay(app.sample);

  return (
    <div className={`relative grid items-center gap-10 ${GRID[run]}`}>
      <div
        className={
          run === "web" ? "max-w-md lg:col-span-2 xl:col-span-1" : "max-w-md"
        }
      >
        <Story
          name={platform.name}
          run={run}
          fellBack={appetize.mode === "embed" && run === "window"}
          state={state}
          webDemo={
            instead ? (platformBySlug(instead.slug)?.name ?? null) : null
          }
          onStart={start}
          onWebDemo={goToWeb}
          onCancel={cancel}
          onStop={stop}
          onReopen={reopen}
          onFocus={focusPhone}
        />
      </div>
      {webUrl !== null ? (
        <div ref={webApp} className="scroll-my-24">
          <PhoneFrame
            width={phone.width}
            height={phone.height}
            inset={phone.inset}
            label={`The ${platform.name} app, running in your browser`}
          >
            {frame ? (
              // The frame is a phone's size to the app, and scaled to the replay's size on the page, so the
              // recording has the replay's shape. Keyed by its address, so each demo starts the app afresh.
              <iframe
                key={frame}
                title={`The ${platform.name} demo app`}
                src={frame}
                sandbox={WEB_DEMO_SANDBOX}
                referrerPolicy="no-referrer"
                className="origin-top-left border-0"
                style={{
                  width: app.screen.width,
                  height: app.screen.height,
                  transform: `scale(${phone.width / app.screen.width})`,
                }}
              />
            ) : (
              <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
                <PlatformMark
                  slug={platform.slug}
                  className="size-16 rounded-2xl text-xl"
                />
                <p className="text-sm text-slate-600">
                  {state.kind === "ended"
                    ? "The app has stopped."
                    : "Press Start, and the app runs here."}
                </p>
              </div>
            )}
          </PhoneFrame>
        </div>
      ) : null}
      {embed ? (
        <div ref={webApp} className="scroll-my-24">
          <PhoneFrame
            width={phone.width}
            height={phone.height}
            inset={phone.inset}
            label={`The ${platform.name} app, running in Appetize`}
          >
            {phoneOn ? (
              <>
                {/* Keyed by the demo's token, so each demo has a frame, and a phone, of its own. */}
                <iframe
                  key={phoneOn}
                  id={iframeId}
                  title={`The ${platform.name} demo app in Appetize`}
                  src={appetizeEmbedUrl(app, app.publicKey ?? "")}
                  className="size-full border-0"
                  allow="clipboard-write"
                />
                {/* Appetize's frame opens with a button of its own that starts a phone with no token. */}
                {phoneUp ? null : (
                  <div
                    className="absolute inset-0 flex items-center justify-center bg-slate-950/60"
                    role="status"
                  >
                    <LoaderCircle
                      className="size-8 animate-spin text-white"
                      aria-hidden
                    />
                    <span className="sr-only">The phone is starting.</span>
                  </div>
                )}
              </>
            ) : (
              <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
                <PlatformMark
                  slug={platform.slug}
                  className="size-16 rounded-2xl text-xl"
                />
                <p className="text-sm text-slate-600">
                  {state.kind === "ended"
                    ? "The phone is off."
                    : "Press Start, and the phone comes on here."}
                </p>
              </div>
            )}
          </PhoneFrame>
        </div>
      ) : null}
      <div ref={replay}>
        <Screen
          state={state}
          sample={sample}
          slug={app.sample ? null : platform.slug}
          phone={phone}
          web={run === "web"}
          callbacks={callbacks}
        />
      </div>
    </div>
  );
}
