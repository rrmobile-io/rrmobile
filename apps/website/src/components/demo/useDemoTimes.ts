import { useEffect } from "react";
import type { Dispatch, RefObject, SetStateAction } from "react";

import { embedFailure } from "../../lib/appetize.ts";
import { demo } from "../../site.config.ts";
import type { Run, State } from "./state.ts";

/** Ends a demo by the clock: a phone that never comes, a demo that has run its length, and a window the visitor closed. */
export function useDemoTimes({
  state,
  setState,
  run,
  alive,
  popup,
  closePhone,
}: {
  state: State;
  setState: Dispatch<SetStateAction<State>>;
  run: Run;
  alive: RefObject<boolean>;
  popup: RefObject<Window | null>;
  closePhone: () => void;
}) {
  // Starting: a hint about Appetize's queue, then give up.
  const startingToken = state.kind === "starting" ? state.token : null;
  useEffect(() => {
    if (startingToken === null) return;
    const token = startingToken;
    const hint = window.setTimeout(
      () =>
        setState((before) =>
          before.kind === "starting" && before.token === token
            ? { ...before, queueHint: true }
            : before,
        ),
      demo.queueHintSeconds * 1000,
    );
    const giveUp = window.setTimeout(() => {
      // A frame that never answered may never answer: the next try opens the phone in the window.
      if (run === "embed" && !alive.current) embedFailure.mark();
      closePhone();
      setState((before) =>
        before.kind === "starting" && before.token === token
          ? { kind: "unavailable", reason: "no-phone" }
          : before,
      );
    }, demo.giveUpSeconds * 1000);
    return () => {
      window.clearTimeout(hint);
      window.clearTimeout(giveUp);
    };
    // A phone that moves from the page to the window gets the whole wait again.
  }, [startingToken, run, closePhone, alive, setState]);

  // Live: five seconds after the demo length, the page ends the phone's session.
  useEffect(() => {
    if (state.kind !== "live") return;
    const { token, endsAt } = state;
    const timer = window.setTimeout(
      () => {
        closePhone();
        setState((before) =>
          before.kind === "live" && before.token === token
            ? { kind: "ended", token }
            : before,
        );
      },
      endsAt + 5000 - Date.now(),
    );
    return () => window.clearTimeout(timer);
  }, [state, closePhone, setState]);

  // The visitor may close the window sooner.
  useEffect(() => {
    if (state.kind !== "starting" && state.kind !== "live") return;
    const timer = window.setInterval(() => {
      if (!popup.current?.closed) return;
      popup.current = null;
      setState((before) => {
        if (before.kind === "starting") return { kind: "ready" };
        if (before.kind === "live")
          return { kind: "ended", token: before.token };
        return before;
      });
    }, 1000);
    return () => window.clearInterval(timer);
  }, [state.kind, popup, setState]);
}
